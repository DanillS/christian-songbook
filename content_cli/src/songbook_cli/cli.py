"""Command line interface: songbook build | validate | stats."""

from __future__ import annotations

import argparse
import importlib.util
import json
import sys
from pathlib import Path

from .build import build_seed, db_stats
from .catalog import CatalogError, load_catalog
from .library import load_library
from .pack import build_manifest, write_manifest


def _load_input(args: argparse.Namespace):
    """Returns ``(catalog, books)`` for a single catalog or a full library."""
    if getattr(args, "library", None):
        library = load_library(Path(args.library))
        return library.as_catalog(), library.books
    if getattr(args, "catalog", None):
        return load_catalog(Path(args.catalog)), None
    raise CatalogError("either --catalog or --library is required")


def _cmd_validate(args: argparse.Namespace) -> int:
    catalog, books = _load_input(args)
    if books:
        print(
            f"OK: {len(catalog.songs)} songs in {len(books)} books: "
            + ", ".join(f"{book.title} ({book.prefix})" for book in books)
        )
    else:
        print(
            f"OK: {len(catalog.songs)} songs, collection '{catalog.title}' "
            f"({catalog.prefix}-{catalog.collection_id:03d})"
        )
    return 0


def _cmd_build(args: argparse.Namespace) -> int:
    catalog, books = _load_input(args)
    out_dir = Path(args.out)

    model_path = Path(args.model) if args.model else None
    vocab_path = Path(args.vocab) if args.vocab else None
    if model_path is not None and vocab_path is None:
        sibling = model_path.with_name("vocab.txt")
        if sibling.exists():
            vocab_path = sibling
    if model_path is not None and (not model_path.exists() or vocab_path is None or not vocab_path.exists()):
        print(
            f"warning: embeddings skipped (model={model_path}, vocab={vocab_path})",
            file=sys.stderr,
        )
        model_path = None
        vocab_path = None
    if model_path is not None and (
        importlib.util.find_spec("onnxruntime") is None
        or importlib.util.find_spec("numpy") is None
    ):
        print(
            "warning: embeddings skipped, install content_cli[semantic] "
            "(onnxruntime + numpy)",
            file=sys.stderr,
        )
        model_path = None
        vocab_path = None

    audio_names: dict[int, str] = {}
    extra_files: list[Path] = []
    if args.audio_out:
        from .audio import build_audio

        audio_dir = Path(args.audio_out)
        for path in build_audio(catalog, audio_dir):
            number = int(path.stem.split("-")[1])
            audio_names[number] = f"assets/audio/{path.name}"
            extra_files.append(path)

    # Sheet PDFs live next to the app assets, not next to the SQLite seed.
    asset_root = out_dir.parent.parent
    sheet_files: list[Path] = []
    for song in catalog.songs:
        if not song.sheet:
            continue
        path = asset_root / song.sheet
        if path.exists():
            sheet_files.append(path)
        else:
            print(f"warning: sheet not found: {path}", file=sys.stderr)
    extra_files.extend(sheet_files)

    db_path = build_seed(
        catalog,
        out_dir,
        audio_names=audio_names,
        model_path=model_path,
        vocab_path=vocab_path,
        embedding_length=args.embedding_length,
        books=books,
    )

    manifest = build_manifest(
        [db_path, *extra_files],
        pack_id=args.pack_id,
        kind="texts+audio+sheets" if audio_names and sheet_files
        else "texts+sheets" if sheet_files
        else "texts+audio" if audio_names
        else "texts",
        version=args.version,
        root=out_dir.parent.parent if extra_files else out_dir,
        ai_model="rubert-tiny2-int8" if model_path else "tfidf-local",
        ai_dim=312 if model_path else None,
    )
    manifest_path = Path(args.manifest) if args.manifest else out_dir / "pack.json"
    write_manifest(manifest, manifest_path)

    stats = db_stats(db_path)
    print(
        json.dumps(
            {
                "db": str(db_path),
                "manifest": str(manifest_path),
                "audio": len(audio_names),
                "sheets": len(sheet_files),
                **stats,
            },
            ensure_ascii=False,
        )
    )
    return 0


def _cmd_stats(args: argparse.Namespace) -> int:
    print(json.dumps(db_stats(Path(args.db)), ensure_ascii=False))
    return 0


def _cmd_import_msc(args: argparse.Namespace) -> int:
    from .msc import import_collection

    import_collection(
        collection_id=args.collection,
        out_catalog=Path(args.out_catalog),
        sheets_dir=Path(args.sheets),
        cache_dir=Path(args.cache),
        with_audio=args.with_audio,
        audio_dir=Path(args.audio_dir) if args.audio_dir else None,
        workers=args.workers,
    )
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="songbook", description="Christian songbook content pipeline")
    sub = parser.add_subparsers(dest="command", required=True)

    p_validate = sub.add_parser("validate", help="validate the JSON catalog or library")
    p_validate.add_argument("--catalog", default=None)
    p_validate.add_argument("--library", default=None)
    p_validate.set_defaults(func=_cmd_validate)

    p_build = sub.add_parser("build", help="build the seed SQLite database and pack manifest")
    p_build.add_argument("--catalog", default=None)
    p_build.add_argument("--library", default=None)
    p_build.add_argument("--out", required=True)
    p_build.add_argument("--pack-id", default="texts-ru-msc")
    p_build.add_argument("--version", default=None)
    p_build.add_argument("--manifest", default=None)
    p_build.add_argument("--audio-out", default=None, help="generate offline synthesized audio into this directory")
    p_build.add_argument("--model", default=None, help="int8 ONNX sentence encoder (enables semantic search)")
    p_build.add_argument("--vocab", default=None, help="WordPiece vocab.txt for the encoder")
    p_build.add_argument("--embedding-length", type=int, default=160, help="tokens per song embedding")
    p_build.set_defaults(func=_cmd_build)

    p_stats = sub.add_parser("stats", help="print database statistics")
    p_stats.add_argument("--db", required=True)
    p_stats.set_defaults(func=_cmd_stats)

    p_import = sub.add_parser(
        "import-msc", help="import a collection from mscmusic.org (build-time only)"
    )
    p_import.add_argument("--collection", type=int, default=4)
    p_import.add_argument("--out-catalog", required=True)
    p_import.add_argument("--sheets", required=True)
    p_import.add_argument("--cache", required=True)
    p_import.add_argument("--with-audio", action="store_true")
    p_import.add_argument("--audio-dir", default=None)
    p_import.add_argument("--workers", type=int, default=4)
    p_import.set_defaults(func=_cmd_import_msc)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return int(args.func(args))
    except CatalogError as exc:
        print(f"catalog error: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
