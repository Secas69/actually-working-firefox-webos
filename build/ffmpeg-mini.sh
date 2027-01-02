#!/bin/bash
# Minimal FFmpeg 6.1.2 for the runtime: H.264, AAC, MP3 decoders only.
# Firefox' FFmpegRuntimeLinker dlopens libavcodec.so.60 for audio (and
# software video fallback). Cross compiled for ARMv7 softfp against the armel
# sysroot.
set -euo pipefail

SR=${SR:-/work/sysroot-armel}
OUT=${OUT:-/work/app/firefox-runtime}
V=6.1.2
W=$(mktemp -d)
cd "$W"
FFMPEG_SHA256=3b624649725ecdc565c903ca6643d41f33bd49239922e45c9b1442c63dca4e38
curl -fsSL --max-time 300 --retry 3 -o ff.tar.xz "https://ffmpeg.org/releases/ffmpeg-$V.tar.xz"
echo "$FFMPEG_SHA256  ff.tar.xz" | sha256sum -c -
tar xf ff.tar.xz
cd "ffmpeg-$V"

CFLAGS="--target=arm-linux-gnueabi --sysroot=$SR -march=armv7-a -mthumb -mfpu=neon -mfloat-abi=softfp"
CC="clang-19 $CFLAGS"
./configure \
    --enable-cross-compile --target-os=linux --arch=arm --cpu=armv7-a \
    --cc="$CC" --ld="clang-19 $CFLAGS -fuse-ld=lld" \
    --ar=llvm-ar-19 --ranlib=llvm-ranlib-19 --strip=llvm-strip-19 \
    --extra-cflags="-march=armv7-a -mthumb -mfpu=neon -mfloat-abi=softfp" \
    --prefix="$W/out" --enable-shared --disable-static --disable-programs --disable-doc \
    --disable-everything --disable-avdevice --disable-avformat --disable-avfilter \
    --disable-swscale --disable-postproc \
    --enable-decoder=h264,aac,aac_latm,mp3,mp3float \
    --enable-parser=h264,aac,aac_latm,mpegaudio \
    --enable-bsf=h264_mp4toannexb,aac_adtstoasc \
    --disable-network --disable-debug --enable-pic > "$W/conf.log" 2>&1 || { tail -40 "$W/conf.log"; exit 1; }
make -j"$(nproc)" > "$W/make.log" 2>&1 || { tail -40 "$W/make.log"; exit 1; }
make install > "$W/inst.log" 2>&1 || { tail -20 "$W/inst.log"; exit 1; }
mkdir -p "$OUT"
for f in libavcodec.so.60 libavutil.so.58 libswresample.so.4; do
    cp -L "$W/out/lib/$f" "$OUT/$f"
done
chmod 755 "$OUT"/libavcodec.so.60 "$OUT"/libavutil.so.58 "$OUT"/libswresample.so.4
rm -rf "$W"
echo FFMPEG_MINI_DONE
