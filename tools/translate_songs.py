#!/usr/bin/env python3
"""Adds RU/EN/ZH song translations to the offline seed database.

The app itself never calls the network for lyrics: every translation is
pre-generated here and shipped inside ``assets/seed/songs.sqlite``.

Translations are produced by the public Chrome dictionary endpoint
(``clients5.google.com/translate_a/t``), which is the same Google Translate
engine used by the browser.  Results are cached by text hash so the job can be
interrupted and resumed without repeating requests.

Run:
    python3 tools/translate_songs.py --db app/assets/seed/songs.sqlite
"""

from __future__ import annotations

import argparse
import hashlib
import json
import random
import sqlite3
import threading
import time
import urllib.parse
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

import requests

TARGETS = ("ru", "en", "zh")
API_URL = "https://clients5.google.com/translate_a/t"
USER_AGENT = (
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
    "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
)
MAX_URL_BYTES = 6800
MAX_ITEMS = 20
WORKERS = 3
MIN_INTERVAL = 0.22

_print_lock = threading.Lock()
_rate_lock = threading.Lock()
_next_request = [0.0]
_session = threading.local()


def log(message: str) -> None:
    with _print_lock:
        print(message, flush=True)


def session() -> requests.Session:
    value = getattr(_session, "value", None)
    if value is None:
        value = requests.Session()
        value.headers.update({"User-Agent": USER_AGENT})
        _session.value = value
    return value


def text_key(src: str, tgt: str, text: str) -> str:
    digest = hashlib.sha1(text.encode("utf-8")).hexdigest()
    return f"{src}|{tgt}|{digest}"


def throttle() -> None:
    with _rate_lock:
        now = time.monotonic()
        wait = _next_request[0] - now
        if wait > 0:
            time.sleep(wait)
        _next_request[0] = max(now, _next_request[0]) + MIN_INTERVAL


def parse_payload(payload: object, expected: int) -> list[str]:
    if isinstance(payload, str):
        payload = [payload]
    if not isinstance(payload, list) or len(payload) != expected:
        raise ValueError(f"unexpected payload shape: {type(payload)}")
    result: list[str] = []
    for item in payload:
        if isinstance(item, list):
            item = item[0] if item else ""
        if not isinstance(item, str):
            raise ValueError("translation is not a string")
        result.append(item)
    return result


def request_batch(
    src: str,
    tgt: str,
    texts: list[str],
    *,
    attempts: int = 5,
) -> list[str]:
    params: list[tuple[str, str]] = [
        ("client", "dict-chrome-ex"),
        ("sl", src),
        ("tl", "zh-CN" if tgt == "zh" else tgt),
    ]
    params.extend(("q", text) for text in texts)

    for attempt in range(attempts):
        throttle()
        try:
            response = session().get(API_URL, params=params, timeout=60)
            if response.status_code == 429 or response.status_code >= 500:
                raise ValueError(f"http {response.status_code}")
            if response.status_code != 200:
                raise ValueError(f"http {response.status_code}: {response.text[:120]}")
            result = parse_payload(response.json(), len(texts))
            if any(
                not value.strip() and text.strip()
                for value, text in zip(result, texts)
            ):
                raise ValueError("empty translation in batch")
            return result
        except Exception as error:  # noqa: BLE001 - retried below
            if attempt == attempts - 1:
                raise
            delay = min(30.0, 1.5 * (2**attempt)) + random.random()
            log(f"  retry {src}->{tgt} ({len(texts)} items): {error}; {delay:.1f}s")
            time.sleep(delay)
    raise RuntimeError("unreachable")


def chunk_texts(texts: list[str]) -> list[list[str]]:
    chunks: list[list[str]] = []
    current: list[str] = []
    current_bytes = 0
    overhead = len(urllib.parse.urlencode([("client", "dict-chrome-ex"), ("sl", "xx"), ("tl", "xx")]))
    for text in texts:
        encoded = len(urllib.parse.quote_plus(text)) + 3
        if current and (current_bytes + encoded > MAX_URL_BYTES or len(current) >= MAX_ITEMS):
            chunks.append(current)
            current = []
            current_bytes = 0
        current.append(text)
        current_bytes += encoded
    if current:
        chunks.append(current)
    return chunks


def split_long(text: str, limit: int = 900) -> list[str]:
    """Splits an over-long stanza on line boundaries for the URL-limited API."""
    if len(text) <= limit:
        return [text]
    chunks: list[str] = []
    current: list[str] = []
    size = 0
    for line in text.split("\n"):
        addition = len(line) + 1
        if current and size + addition > limit:
            chunks.append("\n".join(current))
            current = []
            size = 0
        current.append(line)
        size += addition
    if current:
        chunks.append("\n".join(current))
    return chunks


def translate_text(src: str, tgt: str, text: str) -> str:
    if len(text) <= 900:
        return request_batch(src, tgt, [text])[0]
    parts = split_long(text)
    translated = request_batch(src, tgt, parts)
    return "\n".join(translated)


def load_units(db: sqlite3.Connection):
    songs = db.execute(
        "SELECT number, language, title FROM song ORDER BY number"
    ).fetchall()
    stanza_rows = db.execute(
        "SELECT song_id, text FROM stanza ORDER BY song_id, position"
    ).fetchall()
    stanzas: dict[int, list[str]] = {}
    for song_id, text in stanza_rows:
        stanzas.setdefault(song_id, []).append(text)

    units: dict[str, tuple[str, str, str]] = {}
    plan: list[tuple[int, str, str, list[str]]] = []
    for number, language, title in songs:
        for tgt in TARGETS:
            if tgt == language:
                continue
            title_key = text_key(language, tgt, title)
            units.setdefault(title_key, (language, tgt, title))
            stanza_keys: list[str] = []
            for text in stanzas.get(number, []):
                key = text_key(language, tgt, text)
                units.setdefault(key, (language, tgt, text))
                stanza_keys.append(key)
            plan.append((number, tgt, title_key, stanza_keys))
    return units, plan


def open_cache(path: Path) -> sqlite3.Connection:
    cache = sqlite3.connect(path)
    cache.execute(
        "CREATE TABLE IF NOT EXISTS cache("
        " key TEXT PRIMARY KEY, value TEXT NOT NULL, updated INTEGER NOT NULL)"
    )
    cache.commit()
    return cache


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--db", type=Path, required=True)
    parser.add_argument(
        "--cache",
        type=Path,
        default=Path("/private/tmp/songbook_translate_cache.sqlite"),
    )
    parser.add_argument("--workers", type=int, default=WORKERS)
    parser.add_argument("--limit", type=int, default=0, help="debug: translate N units")
    args = parser.parse_args()

    db = sqlite3.connect(args.db)
    db.execute("PRAGMA journal_mode = WAL")
    units, plan = load_units(db)
    cache = open_cache(args.cache)
    cached = {
        row[0]
        for row in cache.execute("SELECT key FROM cache")
    }
    missing = [(key, *value) for key, value in units.items() if key not in cached]
    if args.limit:
        missing = missing[: args.limit]
    log(
        f"songs={len(plan)} texts={len(units)} cached={len(cached)} "
        f"to_translate={len(missing)}"
    )

    # Group units by language pair so each request has a single source/target.
    groups: dict[tuple[str, str], list[tuple[str, str]]] = {}
    for key, src, tgt, text in missing:
        groups.setdefault((src, tgt), []).append((key, text))

    jobs: list[tuple[str, str, list[tuple[str, str]]]] = []
    for (src, tgt), items in groups.items():
        texts = [text for _, text in items]
        keys = [key for key, _ in items]
        offset = 0
        for chunk in chunk_texts(texts):
            jobs.append(
                (src, tgt, list(zip(keys[offset : offset + len(chunk)], chunk)))
            )
            offset += len(chunk)

    total = len(jobs)
    log(f"batches={total} workers={args.workers}")

    done = 0
    failures = 0
    started = time.monotonic()

    def run(job):
        src, tgt, items = job
        texts = [text for _, text in items]
        try:
            translations = request_batch(src, tgt, texts)
            return items, translations
        except Exception:
            # A single bad item must not discard the rest of the batch.
            return items, [request_batch(src, tgt, [text])[0] for _, text in items]

    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = [pool.submit(run, job) for job in jobs]
        for future in as_completed(futures):
            done += 1
            try:
                items, translations = future.result()
            except Exception as error:  # noqa: BLE001
                failures += 1
                log(f"failed batch: {error}")
                continue
            now = int(time.time())
            cache.executemany(
                "INSERT OR REPLACE INTO cache(key, value, updated) VALUES (?, ?, ?)",
                [(key, value, now) for (key, _), value in zip(items, translations)],
            )
            if done % 20 == 0 or done == total:
                cache.commit()
                elapsed = time.monotonic() - started
                rate = done / elapsed if elapsed else 0
                remaining = (total - done) / rate if rate else 0
                log(
                    f"{done}/{total} batches · {rate:.1f}/s · "
                    f"eta {remaining / 60:.1f} min · failures={failures}"
                )
    cache.commit()

    # Assemble per-song rows from the cache.
    log("writing song_translation table")
    db.execute(
        """
        CREATE TABLE IF NOT EXISTS song_translation (
          song_id    INTEGER NOT NULL REFERENCES song(id) ON DELETE CASCADE,
          locale     TEXT    NOT NULL,
          title      TEXT    NOT NULL,
          body       TEXT    NOT NULL,
          engine     TEXT    NOT NULL DEFAULT 'google',
          updated_at INTEGER NOT NULL,
          PRIMARY KEY (song_id, locale)
        )
        """
    )
    db.execute(
        "CREATE INDEX IF NOT EXISTS song_translation_locale_idx "
        "ON song_translation(locale, song_id)"
    )
    db.execute("DELETE FROM song_translation")
    rows: list[tuple[int, str, str, str, int]] = []
    missing_songs: dict[str, int] = {tgt: 0 for tgt in TARGETS}
    now = int(time.time())
    values_by_key = dict(cache.execute("SELECT key, value FROM cache"))
    for number, tgt, title_key, stanza_keys in plan:
        title = values_by_key.get(title_key)
        if title is None:
            missing_songs[tgt] += 1
            continue
        values = []
        ok = True
        for key in stanza_keys:
            row = values_by_key.get(key)
            if row is None:
                ok = False
                break
            values.append(row)
        if not ok:
            missing_songs[tgt] += 1
            continue
        rows.append(
            (number, tgt, title, json.dumps(values, ensure_ascii=False), now)
        )
    db.executemany(
        "INSERT OR REPLACE INTO song_translation"
        "(song_id, locale, title, body, engine, updated_at) VALUES (?, ?, ?, ?, 'google', ?)",
        rows,
    )
    db.execute(
        "INSERT OR REPLACE INTO meta(key, value) VALUES "
        "('translations_built_at', ?), ('translation_engine', 'google')",
        (str(now),),
    )
    db.commit()
    db.execute("VACUUM")
    db.close()

    log(f"written rows={len(rows)} missing={missing_songs} failures={failures}")
    log("done")


if __name__ == "__main__":
    main()
