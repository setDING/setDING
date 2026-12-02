#!/usr/bin/env python3
"""Prints a fingerprint of a git checkout's state (issue #1423).

The test gate (tool/check.sh) takes it before and after its jobs: when the
checkout changed in between (another session fast-forwarded the shared project
folder, or a file was edited), the jobs saw a mix of two states and their
result says nothing about either. The fingerprint covers the commit, the
changes to tracked files and the untracked files with their content; ignored
files (build outputs) do not count.

Usage: tree_state.py [DIR]
"""

import hashlib
import subprocess
import sys
from pathlib import Path


def _git(root: Path, *args: str) -> bytes:
    return subprocess.run(
        ["git", "-C", str(root), *args],
        check=True,
        capture_output=True,
    ).stdout


def fingerprint(root: Path) -> str:
    """The fingerprint of the checkout at [root]."""
    h = hashlib.sha256()
    h.update(_git(root, "rev-parse", "HEAD"))
    h.update(_git(root, "diff", "HEAD", "--binary"))
    untracked = _git(
        root, "ls-files", "-z", "--others", "--exclude-standard"
    ).split(b"\0")
    for name in sorted(n for n in untracked if n):
        h.update(name + b"\0")
        path = root / name.decode()
        if path.is_file():
            h.update(hashlib.sha256(path.read_bytes()).digest())
    return h.hexdigest()


if __name__ == "__main__":
    print(fingerprint(Path(sys.argv[1] if len(sys.argv) > 1 else ".")))
