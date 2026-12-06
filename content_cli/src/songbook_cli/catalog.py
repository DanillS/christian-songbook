"""Catalog loading and validation."""

from __future__ import annotations

import json
from dataclasses import dataclass, field
from pathlib import Path

VALID_STANZA_TYPES = {"stanza", "refrain", "bridge"}


class CatalogError(ValueError):
    pass


@dataclass
class Stanza:
    type: str
    lines: list[str]


@dataclass
class Song:
    number: int
    title: str
    key: str
    tempo: int
    meter: str
    tags: list[str]
    chords: list[str]
    stanzas: list[Stanza] = field(default_factory=list)
    idx: str | None = None
    credit: str | None = None
    sheet: str | None = None
    audio: str | None = None
    book_id: int | None = None
    language: str = "ru"

    @property
    def body(self) -> str:
        return "\n".join("\n".join(s.lines) for s in self.stanzas)

    @property
    def full_text(self) -> str:
        return f"{self.title}\n{self.body}"


@dataclass
class Catalog:
    collection_id: int
    title: str
    prefix: str
    description: str
    songs: list[Song]

    @property
    def idx(self) -> str:
        return f"{self.prefix}-{self.collection_id:03d}"


def load_catalog(path: Path) -> Catalog:
    raw = json.loads(path.read_text(encoding="utf-8"))
    if raw.get("schema") != 1:
        raise CatalogError(f"Unsupported schema: {raw.get('schema')!r}")

    coll = raw.get("collection") or {}
    for key in ("id", "title", "prefix"):
        if not coll.get(key):
            raise CatalogError(f"collection.{key} is required")

    songs: list[Song] = []
    seen_numbers: set[int] = set()
    seen_idx: set[str] = set()

    for i, item in enumerate(raw.get("songs") or []):
        where = f"songs[{i}]"
        number = item.get("number")
        if not isinstance(number, int) or number < 1:
            raise CatalogError(f"{where}.number must be a positive int")
        if number in seen_numbers:
            raise CatalogError(f"{where}.number duplicated: {number}")
        seen_numbers.add(number)

        title = (item.get("title") or "").strip()
        if not title:
            raise CatalogError(f"{where}.title is required")

        stanzas: list[Stanza] = []
        for j, raw_stanza in enumerate(item.get("stanzas") or []):
            st_type = raw_stanza.get("type", "stanza")
            if st_type not in VALID_STANZA_TYPES:
                raise CatalogError(f"{where}.stanzas[{j}].type invalid: {st_type}")
            lines = [str(line).strip() for line in raw_stanza.get("lines") or []]
            if not lines:
                raise CatalogError(f"{where}.stanzas[{j}].lines is empty")
            stanzas.append(Stanza(type=st_type, lines=lines))

        if not stanzas:
            raise CatalogError(f"{where}.stanzas is empty")

        songs.append(
            Song(
                number=number,
                title=title,
                key=str(item.get("key") or "C"),
                tempo=int(item.get("tempo") or 70),
                meter=str(item.get("meter") or "4/4"),
                tags=[str(t).strip() for t in item.get("tags") or [] if str(t).strip()],
                chords=[str(c).strip() for c in item.get("chords") or [] if str(c).strip()],
                stanzas=stanzas,
                idx=str(item["idx"]).strip() if item.get("idx") else None,
                credit=str(item["credit"]).strip() if item.get("credit") else None,
                sheet=str(item["sheet"]).strip() if item.get("sheet") else None,
                audio=str(item["audio"]).strip() if item.get("audio") else None,
            )
        )

        song = songs[-1]
        if song.idx:
            if song.idx in seen_idx:
                raise CatalogError(f"{where}.idx duplicated: {song.idx}")
            seen_idx.add(song.idx)

    songs.sort(key=lambda s: s.number)
    return Catalog(
        collection_id=int(coll["id"]),
        title=str(coll["title"]),
        prefix=str(coll.get("prefix") or "SB"),
        description=str(coll.get("description") or ""),
        songs=songs,
    )
