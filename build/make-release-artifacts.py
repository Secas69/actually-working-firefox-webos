#!/usr/bin/env python3
"""Create the Homebrew manifest and repository index for a release.

usage: make-release-artifacts.py --ipk <file> --app-dir <dir> --appinfo <json>
                                 --tag <tag> --repo <owner/name> --out <dir>
                                 --branch <branch>
"""
import argparse
import hashlib
import json
from pathlib import Path


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--ipk", required=True)
    ap.add_argument("--app-dir", required=True)
    ap.add_argument("--appinfo", required=True)
    ap.add_argument("--tag", required=True)
    ap.add_argument("--repo", required=True)
    ap.add_argument("--branch", default="main")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()

    info = json.loads(Path(a.appinfo).read_text())
    app_id = info["id"]
    version = info["version"]
    ipk = Path(a.ipk)
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    sha = hashlib.sha256(ipk.read_bytes()).hexdigest()
    ipk_size = ipk.stat().st_size
    app_dir = Path(a.app_dir)
    installed = sum(p.stat().st_size for p in app_dir.rglob("*") if p.is_file() and not p.is_symlink())
    ipk_name = ipk.name
    base = f"https://github.com/{a.repo}/releases/download/{a.tag}"
    raw_base = f"https://raw.githubusercontent.com/{a.repo}/{a.branch}"
    icon_uri = f"{raw_base}/packaging/largeIcon.png"

    manifest = {
        "id": app_id,
        "version": version,
        "type": "native",
        "title": info.get("title", app_id),
        "appDescription": info.get("appDescription", ""),
        "iconUri": icon_uri,
        "sourceUrl": f"https://github.com/{a.repo}",
        "rootRequired": False,
        "ipkUrl": f"{base}/{ipk_name}",
        "ipkHash": {"sha256": sha},
        "ipkSize": ipk_size,
        "installedSize": installed,
    }
    (out / f"{app_id}.manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")

    index = {
        "pools": [
            {"id": "main", "title": "Main", "description": "Main repository"}
        ],
        "packages": [
            {
                "id": app_id,
                "title": info.get("title", app_id),
                "iconUri": icon_uri,
                "manifestUrl": f"{base}/{app_id}.manifest.json",
                "pool": "main",
                "shortDescription": info.get("appDescription", ""),
            }
        ],
    }
    (out / "apps.json").write_text(json.dumps(index, indent=2) + "\n")
    (out / f"{ipk_name}.sha256").write_text(f"{sha}  {ipk_name}\n")
    print(f"artifacts: {app_id}.manifest.json, apps.json, {ipk_name}.sha256")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
