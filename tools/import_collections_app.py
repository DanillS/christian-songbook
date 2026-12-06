#!/usr/bin/env python3
"""Import hymn texts from a disassembled "Сборники христиан" React Native app.

The macOS App Store build ships a Hermes bytecode bundle.  Dump it with
``hbc-disassembler`` (P1sec/hermes-dec) and pass the resulting text file here.
Only the offline texts are imported; audio/sheets are not part of that bundle.

Usage:
    python3 tools/import_collections_app.py --hasm /tmp/collections.hasm \
        --out-dir content/collections --skip 1

Book metadata below matches the collections shown by the source app.
"""

from __future__ import annotations

import argparse
import ast
import json
import re
from pathlib import Path

BOOKS = [
    # id, title, prefix, language, slug
    (1, "Песнь Возрождения", "PV", "ru", "01-pesn-vozrozhdeniya"),
    (2, "Прекрасный удел", "PU", "ru", "02-prekrasnyi-udel"),
    (3, "Тебе пою о мой Спаситель", "TS", "ru", "03-tebe-poyu-o-moy-spasitel"),
    (4, "Держись Христа", "DH", "ru", "04-derzhis-hrista"),
    (5, "Песни Юности. Том 1", "PY", "ru", "05-pesni-yunosti-tom-1"),
    (6, "Юность Иисусу", "YI", "ru", "06-yunost-iisusu"),
    (7, "Тукэ гилябарав Дэйвла", "TG", "os", "07-tuke-gilyabarav-deyvla"),
    (8, "Нэйвэ гиля", "NG", "os", "08-neyve-gilya"),
    (9, "Утро жизни", "UL", "ru", "09-utro-zhizni"),
    (10, "Пісні спасенних", "PS", "uk", "10-pisni-spasennyh"),
    (11, "Razele Cerului", "RC", "ro", "11-razele-cerului"),
    (12, "Мої джерела - у Христі", "MD", "uk", "12-moi-dzherela-u-hristi"),
    (13, "Осетинский сборник", "OS", "os", "13-osetinskiy-sbornik"),
]

OBJ_RE = re.compile(r"# Object: (\{.*\})\s*$")
MARKER_RE = re.compile(r"^\s*(припев|приспів|chorus|refrain)\b[\s:.\-–—]*", re.I)
VERSE_RE = re.compile(r"^\s*(verse|куплет|купл\.?)\s*\d+\b[\s:.\-–—]*", re.I)
NUM_RE = re.compile(r"^\s*\d+\s*[.)]\s*")
REF_RE = re.compile(r"^\s*\(\s*(?:П\.?\s*В\.?|P\.?\s*V\.?)\s*\d+\s*\)\s*$", re.I)
CHORD_RE = re.compile(r"\[([^\]\n]{1,24})\]")
CHORD_VALUE_RE = re.compile(r"[A-Ha-h][#b]?[A-Za-z0-9#/+\-()]*")
SPLIT_BEFORE_RE = re.compile(
    r"\n(?=\s*(?:\d+\s*[.)]|припев|приспів|chorus|refrain|verse\s*\d|куплет\s*\d))",
    re.I,
)


def normalize_key(raw: str | None) -> str:
    if not raw:
        return "C"
    key = raw.strip().replace("Н", "H")
    key = re.sub(r"[- ]?(dur|moll|major|minor)$", "", key, flags=re.I).strip()
    return key or "C"


def parse_text(text: str) -> list[dict[str, object]]:
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    text = SPLIT_BEFORE_RE.sub("\n\n", text)
    chords: list[str] = []

    def drop_chord(match: re.Match[str]) -> str:
        value = match.group(1).strip().strip("()")
        if value and CHORD_VALUE_RE.fullmatch(value) and value not in chords:
            chords.append(value)
        return ""

    text = CHORD_RE.sub(drop_chord, text)

    stanzas: list[dict[str, object]] = []
    for block in re.split(r"\n[ \t]*\n+", text.strip()):
        lines = [line.strip() for line in block.split("\n")]
        lines = [line for line in lines if line]
        while lines and REF_RE.match(lines[0]):
            lines.pop(0)
        if not lines:
            continue

        kind = "stanza"
        first = lines[0]
        marker = MARKER_RE.match(first)
        if marker:
            kind = "refrain"
            rest = first[marker.end():].strip()
            lines = ([rest] if rest else []) + lines[1:]
        else:
            verse = VERSE_RE.match(first)
            if verse:
                rest = first[verse.end():].strip()
                lines = ([rest] if rest else []) + lines[1:]

        if lines:
            number = NUM_RE.match(lines[0])
            if number:
                lines[0] = lines[0][number.end():].strip()
        lines = [line for line in lines if line]
        if lines:
            stanzas.append({"type": kind, "lines": lines})

    # Inline chord annotations are discarded: the app models one chord
    # progression per song and would synthesise audio for every chorded song.
    return stanzas


def load_songs(hasm: Path) -> dict[int, list[dict[str, object]]]:
    books: list[tuple[int, dict[str, object]]] = []
    songs: list[tuple[int, dict[str, object]]] = []
    with hasm.open(encoding="utf-8", errors="replace") as handle:
        for line_number, line in enumerate(handle, 1):
            match = OBJ_RE.search(line)
            if not match:
                continue
            try:
                obj = ast.literal_eval(match.group(1))
            except (ValueError, SyntaxError):
                continue
            if not isinstance(obj, dict):
                continue
            if "bookName" in obj and "bookId" in obj:
                books.append((line_number, obj))
            elif "songNumber" in obj:
                songs.append((line_number, obj))

    books.sort(key=lambda item: item[0])
    by_book: dict[int, list[dict[str, object]]] = {int(b["bookId"]): [] for _, b in books}
    for line_number, song in songs:
        for book_line, book in books:
            if book_line > line_number:
                by_book[int(book["bookId"])].append(song)
                break
    return by_book


def export_book(book_id: int, title: str, prefix: str, language: str, songs: list[dict]) -> dict:
    exported = []
    for index, song in enumerate(songs, 1):
        stanzas = parse_text(str(song.get("songText") or ""))
        if not stanzas:
            continue
        exported.append(
            {
                "number": index,
                "title": str(song.get("songTitle") or "").strip() or f"{title} #{index}",
                "key": normalize_key(song.get("songTonality")),
                "tempo": 70,
                "meter": "4/4",
                "tags": [],
                "chords": [],
                "stanzas": stanzas,
            }
        )
    return {
        "schema": 1,
        "collection": {
            "id": book_id,
            "title": title,
            "prefix": prefix,
            "language": language,
            "description": f"Тексты сборника «{title}».",
        },
        "source": {
            "app": "Сборники христиан",
            "note": "Импортировано из локального приложения по запросу владельца.",
        },
        "songs": exported,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hasm", required=True, type=Path)
    parser.add_argument("--out-dir", required=True, type=Path)
    parser.add_argument("--skip", type=int, nargs="*", default=[1])
    args = parser.parse_args()

    by_book = load_songs(args.hasm)
    args.out_dir.mkdir(parents=True, exist_ok=True)
    total = 0
    for book_id, title, prefix, language, slug in BOOKS:
        if book_id in args.skip:
            continue
        songs = by_book.get(book_id, [])
        data = export_book(book_id, title, prefix, language, songs)
        path = args.out_dir / f"{slug}.json"
        path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        total += len(data["songs"])
        print(f"{path}: {len(data['songs'])} songs")
    print(f"total exported: {total}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
