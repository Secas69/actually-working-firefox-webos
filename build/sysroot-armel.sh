#!/bin/bash
# Builds the 32-bit ARM (armel) sysroot for the Firefox/LibreWolf cross build.
# Base: Debian 10 (buster) armel, glibc 2.28 (matches LG webOS 6.3.2);
# C++ headers and libstdc++ from Debian 12 (bookworm, GCC 11) because the
# Gecko 153 sources need them. Run as root in the build environment.
set -euo pipefail

SR=${SR:-/work/sysroot-armel}
export DEBIAN_FRONTEND=noninteractive

# Base system packages needed for the GTK 3 / Wayland / GLib stack.
PKGS="libc6-dev,libstdc++-8-dev,libgcc-8-dev,linux-libc-dev,libgtk-3-dev,libglib2.0-dev,libpango1.0-dev,libcairo2-dev,libgdk-pixbuf2.0-dev,libatk1.0-dev,libfontconfig1-dev,libfreetype6-dev,libwayland-dev,libxkbcommon-dev,libdrm-dev,libgbm-dev,libegl1-mesa-dev,libgles2-mesa-dev,libpulse-dev,libasound2-dev,libdbus-1-dev,libffi-dev,libx11-xcb-dev,libxrandr-dev,libxtst-dev,libxcomposite-dev,libxdamage-dev,libxfixes-dev,libxext-dev,libxt-dev,xkb-data"

rm -rf "$SR"
mmdebstrap --mode=fakechroot --variant=extract --architectures=armel \
    --keyring=/usr/share/keyrings/debian-archive-keyring.gpg \
    --aptopt='Acquire::Check-Valid-Until "false"' \
    --include="$PKGS" buster "$SR" http://archive.debian.org/debian

# GCC 11 C++ headers and compiler support from Debian 12 (source compatible
# with Gecko 153; GCC 8's libstdc++ headers are too old).
G11=$(mktemp -d)
mmdebstrap --mode=fakechroot --variant=extract --architectures=armel \
    --keyring=/usr/share/keyrings/debian-archive-keyring.gpg \
    --include=libstdc++-11-dev,libgcc-11-dev,libstdc++6 bookworm "$G11" http://deb.debian.org/debian
mkdir -p "$SR/usr/include/c++"
cp -a "$G11"/usr/include/c++/11 "$SR"/usr/include/c++/
mkdir -p "$SR/usr/include/arm-linux-gnueabi/c++"
cp -a "$G11"/usr/include/arm-linux-gnueabi/c++/11 "$SR"/usr/include/arm-linux-gnueabi/c++/
mkdir -p "$SR/usr/lib/gcc/arm-linux-gnueabi"
cp -a "$G11"/usr/lib/gcc/arm-linux-gnueabi/11 "$SR"/usr/lib/gcc/arm-linux-gnueabi/
# The Debian 12 libstdc++ headers were configured against glibc 2.36 and use
# pthread_*_clock* functions that glibc 2.28 does not have; turn those off.
CFG="$SR/usr/include/arm-linux-gnueabi/c++/11/bits/c++config.h"
sed -i -e 's/^#define _GLIBCXX_USE_PTHREAD_COND_CLOCKWAIT 1/\/* glibc 2.28 target: disabled *\//' "$CFG"
sed -i -e 's/^#define _GLIBCXX_USE_PTHREAD_MUTEX_CLOCKLOCK 1/\/* glibc 2.28 target: disabled *\//' "$CFG"
sed -i -e 's/^#define _GLIBCXX_USE_PTHREAD_RWLOCK_CLOCKLOCK 1/\/* glibc 2.28 target: disabled *\//' "$CFG"
grep -c "_GLIBCXX_USE_PTHREAD_.*CLOCK" "$CFG" || true
# Shared libstdc++ for configure/link tests (GCC 11 symbols); the runtime
# links libstdc++ statically, so the TV never needs it.
STDCXX_SO=$(ls "$G11"/usr/lib/arm-linux-gnueabi/libstdc++.so.6.* 2>/dev/null | head -1 || true)
if [ -n "$STDCXX_SO" ]; then
    base=$(basename "$STDCXX_SO")
    cp -L "$STDCXX_SO" "$SR/usr/lib/arm-linux-gnueabi/$base"
    ln -sf "$base" "$SR/usr/lib/arm-linux-gnueabi/libstdc++.so.6"
    ln -sf libstdc++.so.6 "$SR/usr/lib/arm-linux-gnueabi/libstdc++.so"
fi
rm -rf "$G11"

# Debian 10 EGL headers lack PFNEGLGETPROCADDRESSPROC (used by gpuprobe).
EGL_H="$SR/usr/include/EGL/egl.h"
EGL_EXT="$SR/usr/include/EGL/eglext.h"
if [ -f "$EGL_H" ] && ! grep -q PFNEGLGETPROCADDRESSPROC "$EGL_H" "$EGL_EXT" 2>/dev/null; then
    printf '\n/* missing in Debian 10 EGL headers (used by gpuprobe) */\n#ifndef WEBOS_PFNEGLGETPROCADDRESSPROC\n#define WEBOS_PFNEGLGETPROCADDRESSPROC\ntypedef __eglMustCastToProperFunctionPointerType (EGLAPIENTRYP PFNEGLGETPROCADDRESSPROC)(const char *procname);\n#endif\n' >> "$EGL_H"
fi

python3 "$(dirname "$0")/relink-sysroot.py" "$SR"
strings "$SR/lib/arm-linux-gnueabi/libc.so.6" | grep -m1 "GNU C Library" || true
echo SYSROOT_DONE "$SR"
