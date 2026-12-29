#!/usr/bin/env python3
"""Keep every Triebwerk package on the version in VERSION."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VERSION_FILE = ROOT / "VERSION"
PUBSPECS = [
    ROOT / "pubspec.yaml",
    ROOT / "example" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_narrative_session" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_narrative_actors" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_npc_sheet" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_flora" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_aquatic" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_meadow" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_world_map" / "pubspec.yaml",
    ROOT / "packages" / "triebwerk_traffic_sim" / "pubspec.yaml",
]
INTERNAL = [
    "triebwerk",
    "triebwerk_narrative_session",
    "triebwerk_narrative_actors",
    "triebwerk_npc_sheet",
    "triebwerk_flora",
    "triebwerk_aquatic",
    "triebwerk_meadow",
    "triebwerk_world_map",
    "triebwerk_traffic_sim",
]


def main() -> int:
    check = "--check" in sys.argv
    version = VERSION_FILE.read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?", version):
        print(f"Invalid VERSION: {version}", file=sys.stderr)
        return 1

    constraint = f"^{version}"
    dirty = False
    for path in PUBSPECS:
        original = path.read_text(encoding="utf-8")
        updated = re.sub(r"(?m)^version:\s*.*$", f"version: {version}", original, count=1)
        for name in INTERNAL:
            updated = re.sub(
                rf"(?m)^(\s*{re.escape(name)}:\s*)\^[^\s]+$",
                rf"\g<1>{constraint}",
                updated,
            )
        if updated != original:
            dirty = True
            if check:
                print(f"{path.relative_to(ROOT)} is not on {version}")
            else:
                path.write_text(updated, encoding="utf-8")
                print(f"Updated {path.relative_to(ROOT)} to {version}")
    if check and dirty:
        return 1
    if not dirty:
        print(f"All packages are on {version}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
