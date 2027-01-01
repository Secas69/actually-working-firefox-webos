#!/usr/bin/env python3
"""Pack an assembled webOS app directory into an IPK.

usage: pack-ipk.py <app-dir> <out.ipk>

The directory <app-dir> is installed as
/usr/palm/applications/<appinfo id>/ on the device.
"""
import gzip
import io
import json
import os
import sys
import tarfile
import time
from pathlib import Path


def ar_header(name: str, size: int) -> bytes:
    fields = [
        name.encode().ljust(16),
        str(int(time.time())).encode().ljust(12),
        b"0".ljust(6),
        b"0".ljust(6),
        b"100644".ljust(8),
        str(size).encode().ljust(10),
        b"`\n",
    ]
    header = b"".join(fields)
    if len(header) != 60:
        raise SystemExit(f"ar header for {name} is {len(header)} bytes")
    return header


SKIP_NAMES = {".DS_Store", "env", "marionette", "wayland-debug"}
SKIP_SUFFIXES = {".log"}


def add_tree(tar: tarfile.TarFile, root: Path, prefix: str) -> int:
    total = 0
    def walk(dir_path: Path, arc: str):
        nonlocal total
        st = dir_path.stat()
        info = tarfile.TarInfo(arc)
        info.type = tarfile.DIRTYPE
        info.mode = 0o777 if dir_path.name == "profile" else 0o755
        info.mtime = int(st.st_mtime)
        tar.addfile(info)
        for child in sorted(dir_path.iterdir()):
            rel = child.relative_to(root).as_posix()
            arc_child = f"{prefix}/{rel}"
            if child.name in SKIP_NAMES or ".bak" in child.name:
                continue
            if child.suffix in SKIP_SUFFIXES:
                continue
            if child.is_symlink():
                if not child.exists():
                    continue
                info = tarfile.TarInfo(arc_child)
                info.type = tarfile.SYMTYPE
                info.linkname = os.readlink(child)
                info.mtime = int(child.lstat().st_mtime)
                tar.addfile(info)
            elif child.is_dir():
                walk(child, arc_child)
            else:
                data = child.read_bytes()
                info = tarfile.TarInfo(arc_child)
                info.size = len(data)
                info.mtime = int(child.stat().st_mtime)
                if child.name in ("profile",) or child.suffix in (".sh",) or child.name in ("geckotv", "gpuprobe", "firefox", "firefox-bin"):
                    info.mode = 0o755
                else:
                    info.mode = 0o755 if (child.stat().st_mode & 0o100) else 0o644
                tar.addfile(info, io.BytesIO(data))
                total += len(data)
    walk(root, prefix)
    return total


def main() -> int:
    if len(sys.argv) != 3:
        raise SystemExit("usage: pack-ipk.py <app-dir> <out.ipk>")
    app = Path(sys.argv[1]).resolve()
    out = Path(sys.argv[2])
    info = json.loads((app / "appinfo.json").read_text())
    app_id = info["id"]
    version = info["version"]

    data_buf = io.BytesIO()
    installed = 0
    with tarfile.open(fileobj=data_buf, mode="w", format=tarfile.USTAR_FORMAT) as tar:
        now = int(time.time())
        # Parent directories and the package registry entry
        # (usr/palm/packages/<id>/packageinfo.json), as ares-package writes it.
        for d in ("usr", "usr/palm", "usr/palm/applications",
                  "usr/palm/packages", f"usr/palm/packages/{app_id}"):
            ti = tarfile.TarInfo(d)
            ti.type = tarfile.DIRTYPE
            ti.mode = 0o755
            ti.mtime = now
            tar.addfile(ti)
        pkg = (json.dumps({"id": app_id, "version": version, "app": app_id}, indent=2) + "\n").encode()
        ti = tarfile.TarInfo(f"usr/palm/packages/{app_id}/packageinfo.json")
        ti.size = len(pkg)
        ti.mode = 0o644
        ti.mtime = now
        tar.addfile(ti, io.BytesIO(pkg))
        installed = add_tree(tar, app, f"usr/palm/applications/{app_id}")
    data_gz = gzip.compress(data_buf.getvalue(), mtime=0)

    control = (
        f"Package: {app_id}\n"
        f"Version: {version}\n"
        "Section: misc\n"
        "Priority: optional\n"
        "Architecture: arm\n"
        f"Installed-Size: {installed}\n"
        "Maintainer: N/A <nobody@example.com>\n"
        f"Description: {info.get('appDescription', info.get('title', 'webOS app'))}\n"
        "webOS-Package-Format-Version: 2\n"
        "webOS-Packager-Version: github-actions\n"
    ).encode()
    ctl_buf = io.BytesIO()
    with tarfile.open(fileobj=ctl_buf, mode="w", format=tarfile.USTAR_FORMAT) as tar:
        ti = tarfile.TarInfo("control")
        ti.size = len(control)
        ti.mode = 0o644
        ti.mtime = int(time.time())
        tar.addfile(ti, io.BytesIO(control))
    control_gz = gzip.compress(ctl_buf.getvalue(), mtime=0)

    out.parent.mkdir(parents=True, exist_ok=True)
    with open(out, "wb") as f:
        f.write(b"!<arch>\n")
        for name, blob in (
            ("debian-binary", b"2.0\n"),
            ("control.tar.gz", control_gz),
            ("data.tar.gz", data_gz),
        ):
            f.write(ar_header(name, len(blob)))
            f.write(blob)
            if len(blob) % 2:
                f.write(b"\n")
    print(f"packed {out} ({out.stat().st_size} bytes, installed {installed} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
