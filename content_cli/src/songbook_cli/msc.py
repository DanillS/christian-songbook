"""Importer for the mscmusic.org collection API.

The project owner confirmed that the collection may be used in this app. The
importer is intentionally a build-time tool: the app only ships the generated
JSON/SQLite/PDF assets and never talks to mscmusic.org at runtime.

Usage:
    python -m songbook_cli.cli import-msc \
        --out-catalog ../content/msc/catalog.json \
        --sheets ../app/assets/sheets
"""

from __future__ import annotations

import json
import re
import shutil
import ssl
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

BASE_URL = "https://mscmusic.org"
DEFAULT_COLLECTION = 4
USER_AGENT = "songbook-content-importer/1.0 (offline songbook; permission confirmed)"

_SSL_CONTEXT: ssl.SSLContext | None = None


def _context() -> ssl.SSLContext:
    global _SSL_CONTEXT
    if _SSL_CONTEXT is None:
        try:
            import certifi

            _SSL_CONTEXT = ssl.create_default_context(cafile=certifi.where())
        except ImportError:  # pragma: no cover - macOS system Python fallback
            _SSL_CONTEXT = ssl.create_default_context()
    return _SSL_CONTEXT


def _read(url: str, *, retries: int = 5, timeout: int = 60) -> bytes:
    last: Exception | None = None
    for attempt in range(retries):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(
                request, timeout=timeout, context=_context()
            ) as response:
                return response.read()
        except Exception as exc:  # noqa: BLE001 - retry any network error
            last = exc
            if attempt + 1 == retries:
                break
            time.sleep(min(8.0, 1.5 * (attempt + 1)))
    raise RuntimeError(f"download failed: {url}: {last}")


def _cached_bytes(url: str, path: Path) -> bytes:
    if path.exists() and path.stat().st_size > 0:
        return path.read_bytes()
    data = _read(url)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return data


def _cached_json(url: str, path: Path) -> dict:
    data = _cached_bytes(url, path)
    return json.loads(data.decode("utf-8"))


def fetch_collection(
    collection_id: int,
    cache_dir: Path,
    *,
    workers: int = 4,
) -> list[dict]:
    """Returns detail records for every work in the collection."""
    first = _cached_json(
        f"{BASE_URL}/api/works?pageNum=1&pageSize=300&collection={collection_id}"
        "&sortBy=titleLower&sortDir=ASC",
        cache_dir / "lists" / f"{collection_id}-1.json",
    )
    total_pages = int(first.get("totalPages") or 1)
    listed: dict[str, dict] = {}
    for page in range(1, total_pages + 1):
        payload = (
            first
            if page == 1
            else _cached_json(
                f"{BASE_URL}/api/works?pageNum={page}&pageSize=300&collection={collection_id}"
                "&sortBy=titleLower&sortDir=ASC",
                cache_dir / "lists" / f"{collection_id}-{page}.json",
            )
        )
        for work in payload.get("content") or []:
            listed[work["idx"]] = work
    expected = int(first.get("totalElements") or len(listed))
    if len(listed) != expected:
        raise RuntimeError(f"collection has {expected} works, listed {len(listed)}")
    print(f"msc: {len(listed)} works in collection {collection_id}", flush=True)

    def fetch_detail(work: dict) -> dict:
        idx = work["idx"]
        return _cached_json(
            f"{BASE_URL}/api/works/{urllib.parse.quote(idx)}",
            cache_dir / "details" / f"{idx}.json",
        )

    details: list[dict] = []
    with ThreadPoolExecutor(max_workers=workers) as executor:
        futures = [executor.submit(fetch_detail, work) for work in listed.values()]
        for done, future in enumerate(as_completed(futures), 1):
            details.append(future.result())
            if done % 100 == 0:
                print(f"msc: details {done}/{len(futures)}", flush=True)
    details.sort(key=_source_number)
    return details


def _source_number(work: dict) -> int:
    match = re.search(r"(\d+)\s*$", work.get("idx") or "")
    return int(match.group(1)) if match else 10**9


def _title_key(title: str) -> str:
    value = unicodedata.normalize("NFKC", title).lower().replace("ё", "е")
    return re.sub(r"[^0-9a-zа-я]+", "", value)


def _clean_line(value: str) -> str:
    return re.sub(r"[ \t\u00a0]+", " ", str(value)).strip()


def _stanzas(work: dict) -> list[dict]:
    result: list[dict] = []
    for raw in (work.get("lyrics") or {}).get("stanzas") or []:
        kind = (raw.get("type") or "stanza").strip().lower()
        if kind == "chorus":
            kind = "refrain"
        if kind not in {"stanza", "refrain", "bridge"}:
            kind = "stanza"
        lines = [_clean_line(line) for line in raw.get("lines") or []]
        lines = [line for line in lines if line]
        if lines:
            result.append({"type": kind, "lines": lines})
    return result


def _unique_names(entries: list[dict] | None) -> list[str]:
    names: list[str] = []
    for entry in entries or []:
        name = _clean_line(entry.get("fullName") or "")
        if name and name not in names:
            names.append(name)
    return names


def _credit(work: dict) -> str | None:
    parts: list[str] = []
    for key, label in (
        ("lyricists", "Слова"),
        ("composers", "Музыка"),
        ("translators", "Перевод"),
        ("arrangers", "Аранжировка"),
    ):
        names = _unique_names(work.get(key))
        if names:
            parts.append(f"{label}: {', '.join(names)}")
    return ". ".join(parts) if parts else None


def _pdf_files(work: dict) -> list[dict]:
    return sorted(
        (item for item in work.get("files") or [] if item.get("format") == "pdf"),
        key=lambda item: item.get("location") or item.get("name") or "",
    )


def _audio_files(work: dict) -> list[dict]:
    return sorted(
        (item for item in work.get("files") or [] if item.get("format") == "mp3"),
        key=lambda item: item.get("location") or item.get("name") or "",
    )


def _file_url(idx: str, location: str) -> str:
    return f"{BASE_URL}/files/{urllib.parse.quote(idx)}/{urllib.parse.quote(location, safe='')}"


def _cache_file(cache_dir: Path, idx: str, location: str, *, expected: bytes | None = None) -> Path:
    name = Path(location).name or "file"
    path = cache_dir / "files" / idx / name
    if path.exists() and path.stat().st_size > 0:
        if expected is None or path.read_bytes().startswith(expected):
            return path
    data = _read(_file_url(idx, location))
    if expected is not None and not data.startswith(expected):
        raise RuntimeError(f"unexpected file content: {idx}/{name}")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return path


def download_pdfs(
    details: list[dict],
    cache_dir: Path,
    sheets_dir: Path,
    *,
    workers: int = 5,
) -> dict[str, Path]:
    """Downloads and merges per-work PDFs into one file per song."""

    def download(work: dict) -> tuple[str, list[Path]]:
        paths: list[Path] = []
        for item in _pdf_files(work):
            location = item.get("location") or ""
            if not location:
                continue
            paths.append(
                _cache_file(cache_dir, work["idx"], location, expected=b"%PDF")
            )
        return work["idx"], paths

    cached: dict[str, list[Path]] = {}
    with ThreadPoolExecutor(max_workers=workers) as executor:
        futures = [executor.submit(download, work) for work in details]
        for done, future in enumerate(as_completed(futures), 1):
            idx, paths = future.result()
            cached[idx] = paths
            if done % 100 == 0:
                print(f"msc: pdfs {done}/{len(futures)}", flush=True)

    sheets_dir.mkdir(parents=True, exist_ok=True)
    result: dict[str, Path] = {}
    for work in details:
        paths = cached.get(work["idx"]) or []
        if not paths:
            continue
        out = sheets_dir / f"{work['idx']}.pdf"
        if out.exists() and out.stat().st_size > 0:
            result[work["idx"]] = out
            continue
        try:
            _write_sheet(paths, out, work)
            result[work["idx"]] = out
        except Exception as exc:  # noqa: BLE001 - keep the rest of the import alive
            print(f"msc: could not build sheet for {work['idx']}: {exc}", flush=True)
    print(f"msc: {len(result)} sheets", flush=True)
    return result


def _write_sheet(paths: list[Path], out: Path, work: dict) -> None:
    if len(paths) == 1:
        shutil.copyfile(paths[0], out)
        return

    from pypdf import PdfReader, PdfWriter

    writer = PdfWriter()
    pages = 0
    for path in paths:
        try:
            for page in PdfReader(str(path)).pages:
                writer.add_page(page)
                pages += 1
        except Exception as exc:  # noqa: BLE001 - try the remaining parts
            print(f"msc: broken PDF part {path.name}: {exc}", flush=True)
    if pages == 0:
        raise RuntimeError("no readable PDF pages")
    metadata = {"/Title": work.get("title") or work["idx"]}
    credit = _credit(work)
    if credit:
        metadata["/Author"] = credit
    writer.add_metadata(metadata)
    temporary = out.with_suffix(".tmp")
    with temporary.open("wb") as handle:
        writer.write(handle)
    temporary.replace(out)


def import_collection(
    *,
    collection_id: int = DEFAULT_COLLECTION,
    out_catalog: Path,
    sheets_dir: Path,
    cache_dir: Path,
    demo_catalog: Path,
    with_audio: bool = False,
    audio_dir: Path | None = None,
    workers: int = 4,
) -> dict[str, int]:
    details = fetch_collection(collection_id, cache_dir, workers=workers)
    sheets = download_pdfs(details, cache_dir, sheets_dir, workers=max(2, workers))

    demo = json.loads(demo_catalog.read_text(encoding="utf-8"))
    demo_songs = demo.get("songs") or []
    demo_titles = {_title_key(item["title"]) for item in demo_songs}

    songs: list[dict] = []
    for item in demo_songs:
        song = dict(item)
        song["idx"] = f"SB-{int(item['number']):03d}"
        songs.append(song)

    number = max(int(item["number"]) for item in demo_songs) + 1
    skipped: list[str] = []
    no_sheet = 0
    for work in details:
        if _title_key(work.get("title") or "") in demo_titles:
            skipped.append(work["idx"])
            continue
        stanzas = _stanzas(work)
        if not stanzas:
            continue
        tags: list[str] = []
        for topic in work.get("topics") or []:
            title = _clean_line(topic.get("title") or "")
            if title and title not in tags:
                tags.append(title)
        sheet = sheets.get(work["idx"])
        if sheet is None:
            no_sheet += 1
        item = {
            "number": number,
            "idx": work["idx"],
            "title": _clean_line(work.get("title") or ""),
            "key": "C",
            "tempo": 70,
            "meter": "4/4",
            "tags": tags,
            "chords": [],
            "stanzas": stanzas,
            "credit": _credit(work),
        }
        if sheet is not None:
            item["sheet"] = f"assets/sheets/{sheet.name}"
        if with_audio and audio_dir is not None:
            audio_files = _audio_files(work)
            if audio_files:
                item["audio"] = _download_audio(
                    work, audio_files[0], cache_dir, audio_dir
                )
        songs.append(item)
        number += 1

    catalog = {
        "schema": 1,
        "collection": {
            "id": collection_id,
            "title": "Песни Христиан, Том 1 (Песнь Возрождения)",
            "prefix": "PV",
            "description": (
                "Нотный сборник духовных песен. Издание второе, переработанное и "
                "дополненное. 800 песен. Музыкально-хоровой отдел МСЦ ЕХБ. "
                "© 2002 Издательство «Христианин» МСЦ ЕХБ. "
                "Источник: https://mscmusic.org/collections/4"
            ),
        },
        "source": {
            "url": f"{BASE_URL}/collections/{collection_id}",
            "imported_at": "2026-12-03",
            "note": "Imported with permission of the project owner; see content/msc/README.md.",
        },
        "songs": songs,
    }
    out_catalog.parent.mkdir(parents=True, exist_ok=True)
    out_catalog.write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    stats = {
        "imported": len(songs) - len(demo_songs),
        "demo": len(demo_songs),
        "total": len(songs),
        "sheets": len(sheets),
        "skipped_duplicates": len(skipped),
        "without_sheet": no_sheet,
    }
    print(json.dumps(stats, ensure_ascii=False), flush=True)
    return stats


def _download_audio(
    work: dict, item: dict, cache_dir: Path, audio_dir: Path
) -> str:
    location = item.get("location") or ""
    path = _cache_file(cache_dir, work["idx"], location)
    audio_dir.mkdir(parents=True, exist_ok=True)
    out = audio_dir / f"{work['idx']}{path.suffix.lower() or '.mp3'}"
    if not out.exists():
        shutil.copyfile(path, out)
    return f"assets/audio/msc/{out.name}"

