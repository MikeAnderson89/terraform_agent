#!/usr/bin/env python3
"""Score an output directory in a fresh sandbox container. Run this on the host.

    python scorer\\run_scorer.py --out <dir> --cloud gcp|azure [--manifest <file>] [--json <file>]

It copies <dir>, then starts a new container with no network and mounts:
  - the copy (read-write: terraform init writes a lock file into it),
  - this repo's policies/ and scorer/ (read-only: the scorer's own copy of the rules),
  - the manifest (read-only; it is never mounted into the agents' sandbox).
Exit code 0 means all five gates passed, 1 means they did not, 2 means the scorer could not run.
"""
from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "sandbox"))
from runner import IMAGE, SANDBOX_FLAGS  # noqa: E402  (the same container limits the agents run under)


def _skip(directory: str, names: list[str]) -> list[str]:
    return [name for name in names if name == ".terraform" or (Path(directory) / name).is_symlink()]


def main() -> int:
    parser = argparse.ArgumentParser(description="Score an output directory in a fresh sandbox container.")
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--cloud", required=True, choices=("gcp", "azure"))
    parser.add_argument("--manifest", type=Path)
    parser.add_argument("--json", type=Path, help="write the result as JSON to this file")
    parser.add_argument("--image", default=IMAGE)
    args = parser.parse_args()
    if not args.out.is_dir():
        print(f"not a directory: {args.out}", file=sys.stderr)
        return 2

    with tempfile.TemporaryDirectory(prefix="tfscore-") as tmp:
        copy = Path(tmp) / "out"
        shutil.copytree(args.out, copy, ignore=_skip)
        command = ["docker", "run", "--rm", *SANDBOX_FLAGS,
                   "-v", f"{copy}:/work/out:rw",
                   "-v", f"{REPO / 'policies'}:/policies:ro",
                   "-v", f"{REPO / 'scorer'}:/scorer:ro"]
        inner = ["python3", "/scorer/score.py", "--out", "/work/out", "--cloud", args.cloud, "--json", "-"]
        if args.manifest:
            command += ["-v", f"{args.manifest.resolve()}:/manifest/manifest.json:ro"]
            inner += ["--manifest", "/manifest/manifest.json"]
        proc = subprocess.run([*command, args.image, *inner], stdout=subprocess.PIPE, text=True)

    if proc.returncode not in (0, 1) or not proc.stdout.strip():
        print(f"the scorer did not run (docker exit {proc.returncode})", file=sys.stderr)
        return 2
    if args.json:
        args.json.write_text(proc.stdout, encoding="utf-8")
    return proc.returncode


if __name__ == "__main__":
    sys.exit(main())
