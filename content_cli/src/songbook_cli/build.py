"""Builds the offline seed database (content + TF-IDF index + FTS5)."""

from __future__ import annotations

import hashlib
import json
import math
import sqlite3
from collections import Counter
from pathlib import Path

from .catalog import Catalog
from .text import normalize, tokenize

SCHEMA_VERSION = 1
FIXED_TS = 1_700_000_000  # deterministic builds

SCHEMA_SQL = """
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS meta (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS song (
  id         INTEGER PRIMARY KEY,
  idx        TEXT     NOT NULL UNIQUE,
  number     INTEGER  NOT NULL,
  title      TEXT     NOT NULL,
  title_norm TEXT     NOT NULL,
  song_key   TEXT     NOT NULL,
  tempo      INTEGER  NOT NULL,
  meter      TEXT     NOT NULL,
  chords     TEXT     NOT NULL DEFAULT '[]',
  audio      TEXT,
  sheet      TEXT,
  language   TEXT     NOT NULL DEFAULT 'ru',
  created_at INTEGER  NOT NULL,
  updated_at INTEGER  NOT NULL,
  revision   INTEGER  NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS stanza (
  song_id  INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
  position INTEGER NOT NULL,
  type     TEXT    NOT NULL,
  text     TEXT    NOT NULL,
  PRIMARY KEY (song_id, position)
);

CREATE TABLE IF NOT EXISTS tag (
  id    INTEGER PRIMARY KEY AUTOINCREMENT,
  slug  TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS song_tag (
  song_id INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
  tag_id  INTEGER NOT NULL REFERENCES tag(id) ON DELETE CASCADE,
  PRIMARY KEY (song_id, tag_id)
);

CREATE TABLE IF NOT EXISTS song_term (
  song_id INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
  term    TEXT    NOT NULL,
  weight  REAL    NOT NULL,
  PRIMARY KEY (song_id, term)
);
CREATE INDEX IF NOT EXISTS song_term_term_idx ON song_term(term);

CREATE TABLE IF NOT EXISTS term_idf (
  term TEXT PRIMARY KEY,
  idf  REAL NOT NULL,
  df   INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS song_norm (
  song_id INTEGER PRIMARY KEY REFERENCES song(id) ON DELETE CASCADE,
  norm    REAL NOT NULL
);

CREATE VIRTUAL TABLE IF NOT EXISTS song_fts USING fts5(
  title,
  body,
  tokenize = 'unicode61 remove_diacritics 2'
);

-- user-space tables (empty in the seed; mirrored by the app migrations)
CREATE TABLE IF NOT EXISTS favorite (
  song_id    INTEGER PRIMARY KEY,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS collection (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  title      TEXT NOT NULL,
  is_public  INTEGER NOT NULL DEFAULT 0,
  share_slug TEXT
);

CREATE TABLE IF NOT EXISTS collection_item (
  collection_id INTEGER NOT NULL REFERENCES collection(id) ON DELETE CASCADE,
  song_id       INTEGER NOT NULL,
  position      INTEGER NOT NULL,
  key_override  TEXT,
  PRIMARY KEY (collection_id, song_id)
);

CREATE TABLE IF NOT EXISTS note (
  song_id    INTEGER PRIMARY KEY,
  text       TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS submission (
  id                INTEGER PRIMARY KEY AUTOINCREMENT,
  type              TEXT NOT NULL,
  payload           TEXT NOT NULL,
  status            TEXT NOT NULL DEFAULT 'draft',
  moderator_comment TEXT,
  created_at        INTEGER NOT NULL,
  updated_at        INTEGER NOT NULL
);
"""


def _slug(tag: str) -> str:
    return normalize(tag).replace(" ", "-")


def tfidf_tables(conn: sqlite3.Connection, catalog: Catalog) -> None:
    docs: list[tuple[int, Counter[str]]] = []
    df: Counter[str] = Counter()

    for song in catalog.songs:
        tokens = tokenize(song.full_text)
        counts = Counter(tokens)
        docs.append((song.number, counts))
        df.update(counts.keys())

    total = len(docs)
    idf = {term: math.log((total + 1) / (count + 1)) + 1.0 for term, count in df.items()}

    conn.executemany(
        "INSERT OR REPLACE INTO term_idf(term, idf, df) VALUES (?, ?, ?)",
        [(term, round(value, 6), df[term]) for term, value in sorted(idf.items())],
    )

    for song_id, counts in docs:
        weight_sum = 0.0
        rows: list[tuple[int, str, float]] = []
        for term, count in counts.items():
            weight = (1.0 + math.log(count)) * idf[term]
            rows.append((song_id, term, round(weight, 6)))
            weight_sum += weight * weight
        conn.executemany(
            "INSERT OR REPLACE INTO song_term(song_id, term, weight) VALUES (?, ?, ?)",
            rows,
        )
        conn.execute(
            "INSERT OR REPLACE INTO song_norm(song_id, norm) VALUES (?, ?)",
            (song_id, round(math.sqrt(weight_sum), 6) or 1.0),
        )


def build_seed(
    catalog: Catalog,
    out_dir: Path,
    *,
    db_name: str = "songs.sqlite",
    audio_names: dict[int, str] | None = None,
) -> Path:
    out_dir.mkdir(parents=True, exist_ok=True)
    db_path = out_dir / db_name
    if db_path.exists():
        db_path.unlink()

    conn = sqlite3.connect(db_path)
    try:
        conn.executescript(SCHEMA_SQL)

        conn.execute(
            "INSERT INTO meta(key, value) VALUES ('schema', ?), ('collection_id', ?),"
            " ('collection_title', ?), ('prefix', ?), ('built_at', ?)",
            (
                str(SCHEMA_VERSION),
                str(catalog.collection_id),
                catalog.title,
                catalog.prefix,
                str(FIXED_TS),
            ),
        )

        tag_ids: dict[str, int] = {}
        for song in catalog.songs:
            idx = f"{catalog.prefix}-{song.number:03d}"
            audio = (audio_names or {}).get(song.number)
            conn.execute(
                "INSERT INTO song(id, idx, number, title, title_norm, song_key, tempo, meter,"
                " chords, audio, language, created_at, updated_at, revision)"
                " VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ru', ?, ?, 1)",
                (
                    song.number,
                    idx,
                    song.number,
                    song.title,
                    normalize(song.title),
                    song.key,
                    song.tempo,
                    song.meter,
                    json.dumps(song.chords, ensure_ascii=False),
                    audio,
                    FIXED_TS,
                    FIXED_TS,
                ),
            )

            for position, stanza in enumerate(song.stanzas):
                conn.execute(
                    "INSERT INTO stanza(song_id, position, type, text) VALUES (?, ?, ?, ?)",
                    (song.number, position, stanza.type, "\n".join(stanza.lines)),
                )

            for tag in song.tags:
                tag_id = tag_ids.get(tag)
                if tag_id is None:
                    cur = conn.execute(
                        "INSERT OR IGNORE INTO tag(slug, title) VALUES (?, ?)",
                        (_slug(tag), tag),
                    )
                    tag_id = cur.lastrowid or conn.execute(
                        "SELECT id FROM tag WHERE slug = ?", (_slug(tag),)
                    ).fetchone()[0]
                    tag_ids[tag] = tag_id
                conn.execute(
                    "INSERT OR IGNORE INTO song_tag(song_id, tag_id) VALUES (?, ?)",
                    (song.number, tag_id),
                )

            conn.execute(
                "INSERT INTO song_fts(rowid, title, body) VALUES (?, ?, ?)",
                (song.number, song.title, song.body),
            )

        tfidf_tables(conn, catalog)
        conn.commit()
        conn.execute("VACUUM")
    finally:
        conn.close()

    return db_path


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 256), b""):
            digest.update(chunk)
    return digest.hexdigest()


def db_stats(db_path: Path) -> dict[str, int]:
    conn = sqlite3.connect(db_path)
    try:
        return {
            "songs": conn.execute("SELECT COUNT(*) FROM song").fetchone()[0],
            "stanzas": conn.execute("SELECT COUNT(*) FROM stanza").fetchone()[0],
            "tags": conn.execute("SELECT COUNT(*) FROM tag").fetchone()[0],
            "terms": conn.execute("SELECT COUNT(*) FROM term_idf").fetchone()[0],
        }
    finally:
        conn.close()
