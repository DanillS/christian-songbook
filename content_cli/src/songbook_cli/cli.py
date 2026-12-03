"""Command line interface: songbook build | validate | stats."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from .build import build_seed, db_stats
from .catalog import CatalogError, load_catalog
from .pack import build_manifest, write_manifest


def _cmd_validate(args: argparse.Namespace) -> int:
    catalog = load_catalog(Path(args.catalog))
    print(
        f"OK: {len(catalog.songs)} songs, collection '{catalog.title}' "
        f"({catalog.prefix}-{catalog.collection_id:03d})"
    )
    return 0


def _cmd_build(args: argparse.Namespace) -> int:
    catalog = load_catalog(Path(args.catalog))
    out_dir = Path(args.out)

    audio_names: dict[int, str] = {}
    extra_files: list[Path] = []
    if args.audio_out:
        from .audio import build_audio

        audio_dir = Path(args.audio_out)
        for path in build_audio(catalog, audio_dir):
            number = int(path.stem.split("-")[1])
            audio_names[number] = f"assets/audio/{path.name}"
            extra_files.append(path)

    db_path = build_seed(catalog, out_dir, audio_names=audio_names)

    manifest = build_manifest(
        [db_path, *extra_files],
        pack_id=args.pack_id,
        kind="texts+audio" if extra_files else "texts",
        version=args.version,
        root=out_dir.parent.parent if extra_files else out_dir,
    )
    manifest_path = Path(args.manifest) if args.manifest else out_dir / "pack.json"
    write_manifest(manifest, manifest_path)

    stats = db_stats(db_path)
    print(
        json.dumps(
            {"db": str(db_path), "manifest": str(manifest_path), "audio": len(extra_files), **stats},
            ensure_ascii=False,
        )
    )
    return 0


def _cmd_stats(args: argparse.Namespace) -> int:
    print(json.dumps(db_stats(Path(args.db)), ensure_ascii=False))
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="songbook", description="Christian songbook content pipeline")
    sub = parser.add_subparsers(dest="command", required=True)

    p_validate = sub.add_parser("validate", help="validate the JSON catalog")
    p_validate.add_argument("--catalog", required=True)
    p_validate.set_defaults(func=_cmd_validate)

    p_build = sub.add_parser("build", help="build the seed SQLite database and pack manifest")
    p_build.add_argument("--catalog", required=True)
    p_build.add_argument("--out", required=True)
    p_build.add_argument("--pack-id", default="texts-ru-demo")
    p_build.add_argument("--version", default=None)
    p_build.add_argument("--manifest", default=None)
    p_build.add_argument("--audio-out", default=None, help="generate offline demo audio into this directory")
    p_build.set_defaults(func=_cmd_build)

    p_stats = sub.add_parser("stats", help="print database statistics")
    p_stats.add_argument("--db", required=True)
    p_stats.set_defaults(func=_cmd_stats)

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
