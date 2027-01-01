#!/usr/bin/env python3
"""Check that no ELF file in a directory needs a glibc symbol newer than a limit.

usage: check-glibc.py <dir> <max-version>   (e.g. 2.28)
Fails (exit 1) and lists the offenders otherwise.
"""
import re
import subprocess
import sys
from pathlib import Path


def version_key(v: str):
    return tuple(int(x) for x in v.split("."))


def main() -> int:
    root = Path(sys.argv[1])
    limit = sys.argv[2]
    worst = None
    offenders = []
    for path in root.rglob("*"):
        if not path.is_file() or path.is_symlink():
            continue
        with open(path, "rb") as f:
            if f.read(4) != b"\x7fELF":
                continue
        proc = subprocess.run(
            ["readelf", "--dyn-syms", "--wide", str(path)],
            capture_output=True, text=True)
        if proc.returncode != 0:
            print(f"OFFENDER: readelf failed on {path}: {proc.stderr.strip()}", file=sys.stderr)
            return 1
        vers = re.findall(r"GLIBC_(\d+(?:\.\d+)+)", proc.stdout)
        if not vers:
            continue
        top = max(vers, key=version_key)
        if worst is None or version_key(top) > version_key(worst):
            worst = top
        if version_key(top) > version_key(limit):
            offenders.append((str(path), top))
    print(f"newest glibc symbol needed in {root}: {worst} (limit {limit})")
    if offenders:
        for p, v in offenders[:30]:
            print(f"OFFENDER: {p} needs GLIBC_{v}")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
