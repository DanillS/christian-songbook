"""Multi-book library loading.

A *library* manifest lists several catalogs (one per hymn book).  Every book
gets a stable internal number range so song ids stay unique across books while
the printed number is still derived from ``idx`` (``PU-042`` -> 42).
"""

from __future__ import annotations

import json
from dataclasses import dataclass, field
from pathlib import Path

from .catalog import Catalog, CatalogError, Song, load_catalog


@dataclass
class Book:
    id: int
    title: str
    prefix: str
    language: str
    description: str
    sort_order: int
    catalog: Path
    number_base: int


@dataclass
class Library:
    books: list[Book]
    songs: list[Song] = field(default_factory=list)
    catalogs: list[Catalog] = field(default_factory=list)

    @property
    def title(self) -> str:
        return "Сборники христиан"

    def as_catalog(self) -> Catalog:
        """Aggregate catalog consumed by the existing seed builder."""
        return Catalog(
            collection_id=0,
            title=self.title,
            prefix="ALL",
            description="",
            songs=self.songs,
        )


def load_library(path: Path) -> Library:
    path = Path(path)
    raw = json.loads(path.read_text(encoding="utf-8"))
    if raw.get("schema") != 1:
        raise CatalogError(f"Unsupported library schema: {raw.get('schema')!r}")

    books: list[Book] = []
    songs: list[Song] = []
    catalogs: list[Catalog] = []
    seen_ids: set[int] = set()
    seen_prefixes: set[str] = set()

    entries = raw.get("books") or []
    if not entries:
        raise CatalogError("library.books is empty")

    for position, item in enumerate(entries, 1):
        book_id = int(item.get("id") or position)
        if book_id in seen_ids:
            raise CatalogError(f"library book id duplicated: {book_id}")
        seen_ids.add(book_id)

        prefix = str(item.get("prefix") or "").strip().upper()
        if not prefix:
            raise CatalogError(f"library book {book_id} has no prefix")
        if prefix in seen_prefixes:
            raise CatalogError(f"library book prefix duplicated: {prefix}")
        seen_prefixes.add(prefix)

        catalog_path = (path.parent / str(item["catalog"])).resolve()
        catalog = load_catalog(catalog_path)

        base = int(item.get("number_base", position * 1000))
        language = str(item.get("language") or "ru")
        book = Book(
            id=book_id,
            title=str(item.get("title") or catalog.title),
            prefix=prefix,
            language=language,
            description=str(item.get("description") or catalog.description),
            sort_order=int(item.get("sort_order") or position),
            catalog=catalog_path,
            number_base=base,
        )

        for rank, song in enumerate(catalog.songs, 1):
            song.number = base + rank
            song.idx = f"{prefix}-{rank:03d}"
            song.book_id = book.id
            song.language = language

        books.append(book)
        catalogs.append(catalog)
        songs.extend(catalog.songs)

    return Library(books=books, songs=songs, catalogs=catalogs)
