"""Pack manifest generation (delta-ready, content-addressed)."""

from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path

from .build import SCHEMA_VERSION, sha256_file


def build_manifest(
    files: list[Path],
    *,
    pack_id: str,
    kind: str = "texts",
    version: str | None = None,
    root: Path | None = None,
) -> dict:
    entries = []
    for path in files:
        rel = path.relative_to(root) if root else path.name
        entries.append(
            {
                "path": str(rel).replace("\\", "/"),
                "sha256": sha256_file(path),
                "bytes": path.stat().st_size,
            }
        )

    digest = "".join(entry["sha256"] for entry in entries)
    computed = version or digest[:12]
    return {
        "id": pack_id,
        "kind": kind,
        "version": computed,
        "schema": SCHEMA_VERSION,
        "created_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "bytes": sum(entry["bytes"] for entry in entries),
        "files": entries,
        "ai": {
            "model": "tfidf-local",
            "version": "1.0.0",
            "note": "Sparse TF-IDF weights live in songs.sqlite (song_term/term_idf). "
            "ONNX encoder can be plugged in later without changing the format.",
        },
    }


def write_manifest(manifest: dict, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
