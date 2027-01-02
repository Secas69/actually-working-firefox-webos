# Build (GitHub Actions)

`.github/workflows/release.yml` builds LibreWolf 153 (Firefox ESR 153 base) for
webOS TV on a hosted `ubuntu-24.04` runner and publishes the IPK, Homebrew
manifest and `apps.json` as GitHub release assets.

Triggers: tag push `v*` or manual `workflow_dispatch` with a tag input.

What the workflow does (`build/build.sh`, run as root):

1. Frees disk space on the runner (removes preinstalled SDKs).
2. Installs clang-19 / lld-19, Meson/Ninja, wayland tools, mmdebstrap and
   friends.
3. Builds the 32-bit ARM (armel) sysroot from Debian 10 buster (glibc 2.28)
   with GCC 11 C++ headers/libstdc++ from Debian 12
   (`build/sysroot-armel.sh`, `build/relink-sysroot.py`).
4. Fetches the community Firefox webOS port (`gprot42/webos-firefox`, pinned
   commit) and the prebuilt buildroot-nc4 SDK (for the launcher binary); neither
   is stored in this repository.
5. Fetches the LibreWolf source release (`153.0.3-1`, SHA-256 checked),
   applies the port patches and installs the hardware decoder module from
   `decoder/` (`decoder/scripts/apply-to-gecko.sh`).
6. Applies the adapter patches from `adapter/patches/` and the decoder's hole
   patch to the port's Wayland adapter and rebuilds it (`build-adapter.sh` of
   the port).
7. Compiles the static libstdc++ support object, installs Rust (target
   `armv7-unknown-linux-gnueabi`) and cbindgen, then runs `./mach configure`,
   `./mach build`, `./mach package` with the port's arm32 mozconfig.
8. Assembles the runtime (`assemble-runtime.sh` of the port, arm32 layout),
   builds the webOS launcher with the nc4 SDK and copies the package files from
   `packaging/` (appinfo, icons, prefs, policies).
9. Builds the minimal FFmpeg 6.1.2 runtime libraries (`build/ffmpeg-mini.sh`,
   H.264/AAC/MP3 decoders).
10. Packs the IPK (`build/pack-ipk.py`) and writes the manifest, `apps.json`
    and checksum (`build/make-release-artifacts.py`); the workflow uploads
    `out/*` to the GitHub release.

## Status

The build script has produced the published release `v1.0.0` in CI (run 10).
The Phase 1 result (hardware video must use `StarfishMediaAPIs` with an
exported `wl_webos_foreign` video window) is not yet implemented in the decoder
module - the module builds with its current NDL DirectMedia backend and the NDL
pref defaults to disabled until the rework.
