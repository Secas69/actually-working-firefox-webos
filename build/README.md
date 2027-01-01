# Build recipe (outline, completed in Phase 2)

Builds Firefox ESR 153 for webOS TV with the webOS hardware video decoder
module (reworked to `StarfishMediaAPIs` + exported video window per Phase 1, see
`docs/plan.md`). Everything is built on a Linux x86_64 host (native Linux, WSL2
or a container); nothing is built on the repository checkout itself.

## Host requirements

* x86_64 Linux with a POSIX shell, `git`, `curl`, `xz`
* Docker or Podman (Firefox cross build container) or an equivalent setup
* 60 GB or more free disk, 16 GB or more RAM
* 32-bit ARMv7 softfp cross toolchain for webOS (buildroot-nc4 SDK), glibc
  compatible with the TV (<= 2.28 for webOS 6)
* The community Firefox webOS port and Gecko ESR 153 sources are fetched into
  a work directory outside this repository at build time (see `NOTICE.md`)

## Steps

1. Fetch Gecko ESR 153 and the community webOS port into a work directory.
2. Copy the decoder module from this repository's submodule into the Gecko
   tree and apply the decoder patches:
   `third_party/webos-gecko-ndl-decoder/scripts/apply-to-gecko.sh <gecko tree>`.
3. Apply the adapter patches from `adapter/` and rebuild the Wayland adapter
   library (`libwayland-client.so.0`) for ARMv7 softfp.
4. Build the minimal FFmpeg 6.1.2 runtime libraries (H.264, AAC, MP3 decoders)
   for ARMv7 softfp (glibc <= 2.28).
5. Assemble the runtime directory, copy the files from `packaging/` into it
   (`defaults/pref/`, `distribution/policies.json`).
6. Pack the IPK with `packaging/appinfo.json` and the icons.
7. Publish the IPK, manifest and `apps.json` with `tools/` (Phase 5).

Exact commands and scripts are added with the build integration (Phase 2).
