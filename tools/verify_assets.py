#!/usr/bin/env python3
"""Verify local private assets against docs/assets.manifest.json.

All paths in the manifest are relative to the repository root, so this works on
any machine after the collaborator places the private assets locally.

Usage:
    python tools/verify_assets.py             # required runtime assets
    python tools/verify_assets.py --all       # also check optional / legacy assets
    python tools/verify_assets.py --inputs    # also check private content inputs
"""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_MANIFEST = ROOT / "docs" / "assets.manifest.json"


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def check_file(item: dict, *, check_hash: bool = True) -> list[str]:
    path = ROOT / item["path"]
    problems: list[str] = []
    if not path.is_file():
        return [f"MISSING {item['path']}"]
    size = path.stat().st_size
    if "bytes" in item and size != item["bytes"]:
        problems.append(f"SIZE {item['path']} expected={item['bytes']} actual={size}")
    if check_hash and item.get("sha256"):
        actual = sha256_file(path)
        if actual != item["sha256"]:
            problems.append(
                f"SHA256 {item['path']} expected={item['sha256']} actual={actual}"
            )
    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    parser.add_argument("--all", action="store_true", help="check optional and legacy assets too")
    parser.add_argument("--inputs", action="store_true", help="check private content inputs too")
    parser.add_argument("--no-hash", action="store_true", help="check existence and size only")
    args = parser.parse_args()

    manifest_path = args.manifest if args.manifest.is_absolute() else ROOT / args.manifest
    if not manifest_path.is_file():
        print(f"ERROR: manifest not found: {manifest_path}")
        return 2
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))

    statuses = {"required"}
    if args.all:
        statuses |= {"optional", "legacy"}

    targets = [item for item in manifest.get("assets", []) if item.get("status") in statuses]
    checked = 0
    problems: list[str] = []
    for item in targets:
        if item.get("status") != "required" and not (ROOT / item["path"]).exists():
            continue
        checked += 1
        problems.extend(check_file(item, check_hash=not args.no_hash))

    if args.inputs:
        for item in manifest.get("private_content_inputs", []):
            if item.get("type") == "file":
                checked += 1
                problems.extend(check_file(item, check_hash=not args.no_hash))
            elif not (ROOT / item["path"]).exists():
                problems.append(f"MISSING {item['path']}")

    if problems:
        for problem in problems:
            print(problem)
        print(f"ASSET CHECK FAILED: {len(problems)} problem(s), checked={checked}")
        return 1
    print(f"ASSET CHECK OK: checked={checked}, statuses={','.join(sorted(statuses))}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
