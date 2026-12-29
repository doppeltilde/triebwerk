#!/usr/bin/env python3
"""Publish Triebwerk packages to pub.dev in dependency order."""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MODULES = [
    ROOT / "packages" / "triebwerk_narrative_session",
    ROOT / "packages" / "triebwerk_npc_sheet",
    ROOT / "packages" / "triebwerk_flora",
    ROOT / "packages" / "triebwerk_aquatic",
    ROOT / "packages" / "triebwerk_meadow",
    ROOT / "packages" / "triebwerk_world_map",
    ROOT / "packages" / "triebwerk_traffic_sim",
    ROOT / "packages" / "triebwerk_narrative_actors",
]
ROOT_PUBIGNORE = ROOT / ".pubignore"
ROOT_PUBIGNORE_HOLD = ROOT / ".pubignore.publish-hold"


def run(command: list[str], cwd: Path) -> None:
    label = "." if cwd == ROOT else str(cwd.relative_to(ROOT))
    print(f"+ ({label}) {' '.join(command)}")
    subprocess.run(command, cwd=cwd, check=True)


def publish(package: Path, dry_run: bool, force: bool) -> None:
    command = ["dart", "pub", "publish"]
    if dry_run:
        command.append("--dry-run")
    if force:
        command.append("--force")
    run(command, package)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    run([sys.executable, str(ROOT / "tool" / "sync_version.py"), "--check"], ROOT)

    # The umbrella package lives at the repo root, so its .pubignore hides
    # packages/. Pub also applies that file to workspace members, so module
    # publishes run while the root ignore file is held aside.
    if ROOT_PUBIGNORE.exists():
        ROOT_PUBIGNORE.rename(ROOT_PUBIGNORE_HOLD)
    try:
        for package in MODULES:
            publish(package, args.dry_run, args.force)
    finally:
        if ROOT_PUBIGNORE_HOLD.exists():
            ROOT_PUBIGNORE_HOLD.rename(ROOT_PUBIGNORE)

    publish(ROOT, args.dry_run, args.force)
    return 0


if __name__ == "__main__":
    sys.exit(main())
