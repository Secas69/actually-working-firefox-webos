#!/bin/bash
# Release build: LibreWolf 153 (Firefox ESR 153 base) for webOS TV with the
# webOS port patches, the NDL decoder module, the patched Wayland adapter,
# packaging defaults, IPK, Homebrew manifest and index.
# Runs as root on ubuntu-24.04 (GitHub Actions) with /src and /work on disk.
set -euo pipefail
export HOME=/root

REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK:-/work}
SRC=${SRC:-/src}
TAG=${TAG:-v1.0.1}
REPO_FULL=${GITHUB_REPOSITORY:-Secas69/actually-working-firefox-webos}
BRANCH=${BRANCH:-main}
OUT="$REPO_ROOT/out"
APP_ID=de.secas69.librewolf
PORT_ID_RE='com\.github\.gprot42\.geckotv'

PORT_URL=https://github.com/gprot42/webos-firefox.git
PORT_COMMIT=0e2693762504ddc9a482647d2b3b55baee7138c8
NC4_URL=https://github.com/openlgtv/buildroot-nc4/releases/download/2026.11-webos/arm-webos-linux-gnueabi_sdk-buildroot-x86_64.tar.gz
NC4_SHA256=6037927d651a0ee7721337af5ee23f015cde5cfac298cd457db9d5f3df6c56f6
LW_URL=https://codeberg.org/api/packages/librewolf/generic/librewolf-source/153.0.3-1/librewolf-153.0.3-1.source.tar.gz
LW_SHA256=ab4283ce8eb6765e9df0f4586b2f4fb0a05de186398f2b944f6f5c791541321f

phase() { echo; echo "===== $(date -Is) $* ====="; df -h /work /mnt 2>/dev/null | tail -3 || true; free -m | head -3 || true; }
apply_patch_series() {
    local dir=$1; shift
    cd "$dir"
    for p in "$@"; do
        echo "-- $(basename "$p")"
        if ! patch -p1 --forward --no-backup-if-mismatch < "$p"; then
            patch -p1 --reverse --dry-run < "$p" >/dev/null 2>&1 \
                || { echo "PATCH DOES NOT APPLY: $p" >&2; exit 1; }
            echo "   already applied"
        fi
    done
}
mkdir -p "$WORK" "$SRC" "$OUT"
df -h / "$WORK" | tail -2

# 1. Debian armel sysroot (glibc 2.28)
if [ ! -f "$WORK/sysroot-armel/lib/arm-linux-gnueabi/libc.so.6" ]; then
  phase "sysroot"
  bash "$REPO_ROOT/build/sysroot-armel.sh"
fi

# 2. Community port at the pinned commit (fetched, not stored in this repo)
phase "port $PORT_COMMIT"
if [ ! -d "$SRC/.git" ]; then
  git clone "$PORT_URL" "$SRC"
fi
git -C "$SRC" fetch -q origin "$PORT_COMMIT" || true
git -C "$SRC" checkout -q "$PORT_COMMIT"

# 3. buildroot-nc4 SDK (prebuilt) for the webOS launcher
phase "nc4 sdk"
if [ ! -x "$WORK/nc4/out/host/bin/arm-webos-linux-gnueabi-gcc" ]; then
  mkdir -p "$WORK/nc4/out"
  curl -fsSL --max-time 900 --retry 3 -o /tmp/nc4.tgz "$NC4_URL"
  echo "$NC4_SHA256  /tmp/nc4.tgz" | sha256sum -c -
  rm -rf /tmp/nc4 && mkdir -p /tmp/nc4
  tar -xzf /tmp/nc4.tgz -C /tmp/nc4
  mv /tmp/nc4/arm-webos-linux-gnueabi_sdk-buildroot "$WORK/nc4/out/host"
  if [ -x "$WORK/nc4/out/host/relocate-sdk.sh" ]; then
    "$WORK/nc4/out/host/relocate-sdk.sh" || true
  fi
  rm -rf /tmp/nc4 /tmp/nc4.tgz
fi

# 4. LibreWolf source tree + port patches + decoder module
phase "librewolf source"
if [ ! -d "$WORK/firefox/dom/media/platforms" ]; then
  curl -fsSL --max-time 1800 --retry 3 -o "$WORK/lw.tar.gz" "$LW_URL"
  echo "$LW_SHA256  $WORK/lw.tar.gz" | sha256sum -c -
  tar -xzf "$WORK/lw.tar.gz" -C "$WORK"
  mv "$WORK/librewolf-153.0.3-1" "$WORK/firefox"
  rm -f "$WORK/lw.tar.gz"
fi
phase "port patches"
apply_patch_series "$WORK/firefox" "$SRC"/build/patches/*.patch
phase "decoder module"
sh "$REPO_ROOT/decoder/scripts/apply-to-gecko.sh" "$WORK/firefox"

# 5. adapter patches on the port source and adapter build
phase "adapter"
apply_patch_series "$SRC" "$REPO_ROOT"/adapter/patches/*.patch \
  "$REPO_ROOT"/decoder/gecko/patches-adapter-webos-xdg-hole.patch
sed -i "s/$PORT_ID_RE/$APP_ID/g" "$SRC/src/webos-xdg.c" "$SRC/src/gpuprobe.c"
# default CROSS=arm32 uses $SRC/build/arm32-cross.ini -> /work/sysroot-armel, clang-19
OUT="$SRC/app/firefox-runtime" bash build/build-adapter.sh

# 6. static libstdc++ support objects (port support.c + glibc-2.28 shims)
phase "stdcxx support"
mkdir -p "$WORK/stdcxx-static"
CXX_SUPPORT_FLAGS="--target=arm-linux-gnueabi --sysroot=$WORK/sysroot-armel -march=armv7-a -mthumb -mfpu=neon -mfloat-abi=softfp -fPIC -O2"
clang-19 $CXX_SUPPORT_FLAGS -c "$SRC/build/stdcxx-static/support.c" -o "$WORK/stdcxx-static/support.o"
clang-19 $CXX_SUPPORT_FLAGS -c "$REPO_ROOT/build/webos-glibc-shims.c" -o "$WORK/stdcxx-static/webos-shims.o"
if ! grep -q 'webos-shims.o' "$SRC/build/mozconfig-arm32"; then
  sed -i "s|/work/stdcxx-static/support.o|/work/stdcxx-static/support.o /work/stdcxx-static/webos-shims.o|" "$SRC/build/mozconfig-arm32"
fi

# 7. Rust toolchain + cbindgen
phase "rust"
export RUSTUP_HOME="$WORK/rustup" CARGO_HOME="$WORK/cargo" MOZBUILD_STATE_PATH="$WORK/mozbuild"
export PATH="$CARGO_HOME/bin:$PATH"
mkdir -p "$RUSTUP_HOME" "$CARGO_HOME" "$MOZBUILD_STATE_PATH"
if [ ! -x "$CARGO_HOME/bin/rustup" ]; then
  curl -fsSL https://sh.rustup.rs | sh -s -- -y --default-toolchain stable --no-modify-path
fi
rustup target add armv7-unknown-linux-gnueabi
if ! command -v cbindgen >/dev/null 2>&1; then
  cargo install cbindgen --version 0.29.4
fi
cbindgen --version

# 8. Firefox build (LibreWolf tree, arm32 sysroot)
phase "configure"
# LibreWolf branding (display name LibreWolf); keep the executable name
# "firefox" so the launcher and runtime assembly stay unchanged.
sed -i 's/^MOZ_APP_NAME=librewolf$/MOZ_APP_NAME=firefox/' \
  "$WORK/firefox/browser/branding/librewolf/configure.sh"
grep -qx 'MOZ_APP_NAME=firefox' "$WORK/firefox/browser/branding/librewolf/configure.sh" || {
  echo "branding configure.sh: MOZ_APP_NAME not rewritten" >&2; exit 1; }
if ! grep -q '^ac_add_options --with-branding=' "$SRC/build/mozconfig-arm32"; then
  echo 'ac_add_options --with-branding=browser/branding/librewolf' >> "$SRC/build/mozconfig-arm32"
fi
if ! grep -q '^ac_add_options --host=' "$SRC/build/mozconfig-arm32"; then
  echo 'ac_add_options --host=x86_64-unknown-linux-gnu' >> "$SRC/build/mozconfig-arm32"
fi
cd "$WORK/firefox"
export MOZCONFIG="$SRC/build/mozconfig-arm32"
./mach configure
phase "build"
./mach build -j 3
phase "package"
./mach package

# 9. runtime assembly (port script, arm32 layout)
phase "assemble runtime"
TOOLCHAIN=arm32 OUT="$WORK/app/firefox-runtime" PACK=0 bash "$SRC/build/assemble-runtime.sh"

# 9b. replace the port's hardcoded app id in runtime caches and launcher source
sed -i "s/com\.github\.gprot42\.geckotv/$APP_ID/g" \
  "$WORK/app/firefox-runtime/gdk-pixbuf/loaders.cache" \
  "$WORK/app/firefox-runtime/gtk-immodules/immodules.cache"

# 10. launcher + packaging files
phase "packaging"
APP="$WORK/app"
cp "$SRC/app/geckotv.sh" "$SRC/app/diagnose.sh" "$APP/"
sed -i "s/$PORT_ID_RE/$APP_ID/g" "$APP/diagnose.sh"
cp "$SRC/src/geckotv.c" "$WORK/geckotv.c"
sed -i "s/$PORT_ID_RE/$APP_ID/g" "$WORK/geckotv.c"
NC4="$WORK/nc4/out/host"
"$NC4/bin/arm-webos-linux-gnueabi-gcc" --sysroot="$NC4/arm-webos-linux-gnueabi/sysroot" \
  -O2 -Wall -Wextra -std=c11 -o "$APP/geckotv" "$WORK/geckotv.c" -ldl
chmod 755 "$APP/geckotv" "$APP/geckotv.sh" "$APP/diagnose.sh"
cp "$REPO_ROOT/packaging/appinfo.json" "$APP/appinfo.json"
cp "$REPO_ROOT/packaging/icon.png" "$REPO_ROOT/packaging/largeIcon.png" "$APP/"
mkdir -p "$APP/firefox-runtime/defaults/pref" "$APP/firefox-runtime/distribution"
cp "$REPO_ROOT"/packaging/prefs/*.js "$APP/firefox-runtime/defaults/pref/"
cp "$REPO_ROOT/packaging/policies.json" "$APP/firefox-runtime/distribution/policies.json"
cp "$REPO_ROOT/packaging/env.template" "$APP/env.template"
rm -rf "$APP/profile" && mkdir -p "$APP/profile" && chmod 777 "$APP/profile"

# 11. minimal FFmpeg runtime libraries (audio decoding, software fallback)
phase "ffmpeg mini"
SR="$WORK/sysroot-armel" OUT="$APP/firefox-runtime" bash "$REPO_ROOT/build/ffmpeg-mini.sh"
chmod -R a+rX "$APP"
python3 "$REPO_ROOT/build/check-glibc.py" "$APP" 2.28

# 12. IPK + release artifacts
phase "ipk"
VERSION=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$APP/appinfo.json")
IPK="$OUT/${APP_ID}_${VERSION}_arm.ipk"
python3 "$REPO_ROOT/build/pack-ipk.py" "$APP" "$IPK"
python3 "$REPO_ROOT/build/make-release-artifacts.py" \
  --ipk "$IPK" --app-dir "$APP" --appinfo "$APP/appinfo.json" \
  --tag "$TAG" --repo "$REPO_FULL" --branch "$BRANCH" --out "$OUT"
# Licence texts and source offer for the LGPL FFmpeg binaries in the runtime.
cp "$REPO_ROOT/NOTICE.md" "$OUT/NOTICE.md"
cp "$REPO_ROOT/LICENSE" "$OUT/LICENSE"
curl -fsSL --max-time 60 --retry 3 -o "$OUT/COPYING.LGPLv2.1" https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt
test -s "$OUT/COPYING.LGPLv2.1"
echo "FFmpeg 6.1.2 source: https://ffmpeg.org/releases/ffmpeg-6.1.2.tar.xz (sha256 3b624649725ecdc565c903ca6643d41f33bd49239922e45c9b1442c63dca4e38)" > "$OUT/FFMPEG-SOURCE-OFFER.txt"
ls -la "$OUT"
echo BUILD_DONE
