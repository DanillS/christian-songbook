"""Unit tests for the offline content pipeline (standard library only)."""

from __future__ import annotations

import hashlib
import json
import sqlite3
import tempfile
import unittest
from pathlib import Path

from songbook_cli.audio import build_audio
from songbook_cli.build import build_seed, db_stats
from songbook_cli.catalog import CatalogError, load_catalog
from songbook_cli.library import load_library
from songbook_cli.pack import build_manifest
from songbook_cli.text import normalize, stem, tokenize


def _song(number: int, title: str, *, chords: list[str] | None = None, **extra) -> dict:
    return {
        "number": number,
        "idx": f"PV-{number:03d}",
        "title": title,
        "key": "G",
        "tempo": 72,
        "meter": "4/4",
        "tags": ["хвала"],
        "chords": chords or [],
        "stanzas": [
            {"type": "stanza", "lines": ["Свет утра встаёт", "Над землёй"]},
            {"type": "refrain", "lines": ["Пойте все вместе"]},
        ],
        **extra,
    }


def _catalog(songs: list[dict]) -> dict:
    return {
        "schema": 1,
        "collection": {
            "id": 4,
            "title": "Тестовый сборник",
            "prefix": "PV",
            "description": "Только для тестов",
        },
        "songs": songs,
    }


def _write_catalog(directory: Path, data: dict) -> Path:
    path = directory / "catalog.json"
    path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    return path


class TextTests(unittest.TestCase):
    def test_normalize_folds_case_and_yo(self) -> None:
        self.assertEqual(normalize("Ёлка ЁЖ"), "елка еж")

    def test_tokenize_drops_stopwords_and_stems(self) -> None:
        self.assertEqual(stem("надежды"), "надежд")
        tokens = tokenize("Надежды и радости")
        self.assertEqual(tokens, ["надежд", "радост"])
        self.assertNotIn("и", tokens)

    def test_tokenize_can_keep_stopwords(self) -> None:
        self.assertEqual(tokenize("свет потому мир"), ["свет", "мир"])
        self.assertEqual(
            tokenize("свет потому мир", keep_stopwords=True),
            ["свет", "потом", "мир"],
        )


class CatalogTests(unittest.TestCase):
    def test_valid_catalog_is_sorted_by_number(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = _write_catalog(Path(tmp), _catalog([_song(2, "Второй"), _song(1, "Первый")]))
            catalog = load_catalog(path)

        self.assertEqual([song.number for song in catalog.songs], [1, 2])
        self.assertEqual(catalog.idx, "PV-004")

    def test_duplicate_number_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = _write_catalog(Path(tmp), _catalog([_song(1, "Один"), _song(1, "Снова")]))
            with self.assertRaises(CatalogError):
                load_catalog(path)

    def test_duplicate_idx_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = _write_catalog(
                Path(tmp),
                _catalog([_song(1, "Один"), _song(2, "Два", idx="PV-001")]),
            )
            with self.assertRaises(CatalogError):
                load_catalog(path)

    def test_empty_stanzas_are_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            broken = _song(1, "Пустая")
            broken["stanzas"] = []
            path = _write_catalog(Path(tmp), _catalog([broken]))
            with self.assertRaises(CatalogError):
                load_catalog(path)


class BuildTests(unittest.TestCase):
    def test_build_seed_writes_songs_and_search_index(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            catalog = load_catalog(_write_catalog(root, _catalog([_song(1, "Свет утра")])))
            db_path = build_seed(catalog, root / "seed")

            self.assertTrue(db_path.exists())
            stats = db_stats(db_path)
            self.assertEqual(stats["songs"], 1)
            self.assertEqual(stats["stanzas"], 2)
            self.assertEqual(stats["tags"], 1)
            self.assertEqual(stats["embeddings"], 0)
            self.assertEqual(stats["sheets"], 0)
            self.assertGreater(stats["terms"], 0)

            conn = sqlite3.connect(db_path)
            try:
                self.assertEqual(conn.execute("PRAGMA integrity_check").fetchone()[0], "ok")
                found = conn.execute(
                    "SELECT rowid FROM song_fts WHERE song_fts MATCH 'свет'"
                ).fetchall()
                self.assertEqual(found, [(1,)])
                self.assertEqual(
                    conn.execute("SELECT idx, title FROM song").fetchone(),
                    ("PV-001", "Свет утра"),
                )
            finally:
                conn.close()

    def test_rebuild_keeps_generated_translations(self) -> None:
        """`song_translation` is written by tools/translate_songs.py, so a
        rebuild of the same output directory must not silently drop it."""
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            catalog = load_catalog(_write_catalog(root, _catalog([_song(1, "Свет утра")])))
            db_path = build_seed(catalog, root / "seed")

            conn = sqlite3.connect(db_path)
            try:
                conn.execute(
                    "INSERT INTO song_translation"
                    "(song_id, locale, title, body, engine, updated_at)"
                    " VALUES (1, 'en', 'Morning light', ?, 'test', 0)",
                    (json.dumps(["Morning light"]),),
                )
                conn.commit()
            finally:
                conn.close()

            build_seed(catalog, root / "seed")

            conn = sqlite3.connect(db_path)
            try:
                rows = conn.execute(
                    "SELECT song_id, locale, title FROM song_translation"
                ).fetchall()
            finally:
                conn.close()
            self.assertEqual(rows, [(1, "en", "Morning light")])

    def test_manifest_is_content_addressed(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            catalog = load_catalog(_write_catalog(root, _catalog([_song(1, "Свет утра")])))
            db_path = build_seed(catalog, root / "seed")
            manifest = build_manifest([db_path], pack_id="texts-test", root=root / "seed")
            digest = hashlib.sha256(db_path.read_bytes()).hexdigest()

        entry = manifest["files"][0]
        self.assertEqual(entry["sha256"], digest)
        self.assertEqual(entry["path"], "songs.sqlite")
        self.assertEqual(manifest["version"], digest[:12])
        self.assertEqual(manifest["schema"], 2)

    def test_audio_is_generated_only_for_songs_with_chords(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            catalog = load_catalog(
                _write_catalog(
                    root,
                    _catalog(
                        [
                            _song(1, "С аккордами", chords=["G", "D"]),
                            _song(2, "Без аккордов"),
                        ]
                    ),
                )
            )
            files = build_audio(catalog, root / "audio")

            self.assertEqual([path.name for path in files], ["sb-001.wav"])
            data = files[0].read_bytes()
            self.assertEqual(data[:4], b"RIFF")
            self.assertGreater(len(data), 44)


class LibraryTests(unittest.TestCase):
    def test_library_assigns_unique_numbers_ids_and_books(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            first = _catalog([_song(1, "Первый")])
            second = _catalog([_song(1, "Второй")])
            second["collection"] = {
                "id": 2,
                "title": "Второй сборник",
                "prefix": "SB",
                "description": "",
            }
            (root / "a.json").write_text(json.dumps(first, ensure_ascii=False), encoding="utf-8")
            (root / "b.json").write_text(json.dumps(second, ensure_ascii=False), encoding="utf-8")
            manifest = {
                "schema": 1,
                "books": [
                    {"id": 1, "title": "Первый", "prefix": "PV", "catalog": "a.json", "number_base": 10},
                    {"id": 2, "title": "Второй", "prefix": "SB", "catalog": "b.json", "number_base": 1000},
                ],
            }
            manifest_path = root / "library.json"
            manifest_path.write_text(json.dumps(manifest, ensure_ascii=False), encoding="utf-8")

            library = load_library(manifest_path)

            self.assertEqual([book.id for book in library.books], [1, 2])
            self.assertEqual([song.number for song in library.songs], [11, 1001])
            self.assertEqual([song.idx for song in library.songs], ["PV-001", "SB-001"])
            self.assertEqual([song.book_id for song in library.songs], [1, 2])

            db_path = build_seed(library.as_catalog(), root / "seed", books=library.books)
            self.assertEqual(db_stats(db_path)["books"], 2)

            conn = sqlite3.connect(db_path)
            try:
                rows = conn.execute(
                    "SELECT b.title, s.idx, s.book_id FROM song s "
                    "JOIN book b ON b.id = s.book_id ORDER BY s.number"
                ).fetchall()
                self.assertEqual(rows, [("Первый", "PV-001", 1), ("Второй", "SB-001", 2)])
            finally:
                conn.close()


if __name__ == "__main__":
    unittest.main()
