# actually-working-firefox-webos

LibreWolf (LibreWolf 153, based on Firefox ESR 153) for LG webOS TVs
(homebrew), targeting hardware video decoding through the TV's media pipeline
(`StarfishMediaAPIs` with an exported video window, per
`docs/phase1-results.md`) instead of CPU decoding (this release still decodes
in software, see Status).

Target device: LG OLED TV (2021), webOS 6.3.2, glibc 2.28, 32-bit ARMv7 softfp,
2.6 GB RAM. Other webOS 5 or newer TVs (webOS 5, 6 and 22-26) are
intended to work the same way as far as
the underlying Firefox port allows; webOS 3.x/4.x compositors lack
`wl_webos_foreign` video windows (and NDL v2), so hardware video is not
available there.

## Installation (webOS Homebrew Channel)

The app is published through the Homebrew repository index
(`https://secas69.github.io/apps.json`, which aggregates the release
`apps.json` of this repository through `apps.txt` in
`Secas69/Secas69.github.io`) and the release asset itself
(`https://github.com/Secas69/actually-working-firefox-webos/releases/latest/download/apps.json`).
Releases are built and published by GitHub Actions. The index served to the
Homebrew Channel is:

```
https://secas69.github.io/apps.json
```

In the Homebrew Channel: **Settings -> Add repository** -> paste that URL ->
refresh the app list -> install **LibreWolf**.

## What the build is configured to ship with

Target configuration (defaults live in `packaging/`, no manual setup on the TV;
releases are built and published by GitHub Actions, see Status):

* **4K video with hardware decoding (target)**: video streams are to be
  decoded and drawn by the TV's hardware video plane through
  `StarfishMediaAPIs` and an exported video window (`wl_webos_foreign`) in
  `decoder/`, not by the CPU. Audio stays with Firefox' FFmpeg decoder as
  fallback (Starfish audio AAC/OPUS decision in Phase 2).
* **Panel resolution by default**: the browser window follows the panel
  resolution from the compositor output (`wl_output` mode; adapter patch
  0003), capped at 1920x1080 because software WebRender is slow at 3840x2160
  on webOS 5/6; `WEBOS_XDG_SIZE` overrides the size.
* **Dark mode by default** (`browser.theme.*-theme`, `prefers-color-scheme`).
* **DuckDuckGo as the default search engine** (enterprise policy).
* **uBlock Origin pre-installed** (enterprise policy, force-installed from
  addons.mozilla.org).
* **Bookmarks toolbar always visible** by default.
* Stability defaults: session restore prompt off, links/window.open stay in
  the same window, popups during page load blocked.

## Repository layout

| Path | Content |
|---|---|
| `packaging/` | Files that go into the installed app: `appinfo.json`, default prefs (`prefs/`), enterprise policies (`policies.json`), `env.template` |
| `build/` | Build recipe (`build/build.sh`) and GitHub Actions workflow (`.github/workflows/release.yml`) |
| `patches/` | Placeholder for patches kept in this repository; Gecko patches live in `decoder/gecko/patches/`, adapter patches in `adapter/` |
| `adapter/` | Patches for the webOS adapter library (`libwayland-client.so.0` replacement), applied at build time; the adapter sources are not redistributed |
| `decoder/` | Hardware video decoder for Gecko (AGPL-3.0-or-later), in-tree copy of `Secas69/webos-gecko-ndl-decoder`; NDL DirectMedia implementation to be reworked to `StarfishMediaAPIs` in Phase 2 |
| `tools/` | Reserved for helper scripts (placeholder); release scripts live in `build/` (`pack-ipk.py`, `make-release-artifacts.py`) |
| `docs/` | Project plan, requirements, Phase 1 device results |
| `LICENSE` | AGPL-3.0-or-later (this project). LibreWolf, Gecko and third-party parts keep their own licences, see `NOTICE.md` |

## Status

Phase 0 (repository and packaging scaffolding), Phase 1 (device dry-run) and
the release pipeline (release `v1.0.0` built by GitHub Actions, entry in the
Homebrew index) are done; Phase 1 results are in `docs/phase1-results.md`.
The following work is tracked in `docs/plan.md`:

1. Hardware video decoder rework: replace the NDL DirectMedia backend (disabled
   by default in this release) with `StarfishMediaAPIs` (`libplayerAPIs.so.1`)
   and an exported video window (`wl_webos_foreign`), selected in Phase 1 (to
   be confirmed on the TV in Phase 2). Until then video decodes in software.
2. Punch-through rectangle verification (compositor punches the video plane
   through below the page surface and keeps page layers above it; panel
   resolution default from `wl_output` is in adapter patch 0003 and still needs
   on-device confirmation).
3. Acceptance tests on the TV (install and update via the Homebrew Channel).

## Notes

* Gecko is built without link dependencies on LG libraries; the decoder's
  media library (`libNDL_directmedia.so.1` until the Phase 2 rework,
  `libplayerAPIs.so.1` after it) is loaded with `dlopen` at runtime and the
  decoder module stays inactive (FFmpeg software fallback) when the TV does not
  provide it.
* Software fallback: `user_pref("media.webos.ndl.enabled", false);` in
  `<app>/profile/user.js` (or set `pref("media.webos.ndl.enabled", false);` in
  a pref file under `<runtime>/defaults/pref/`).
* Logging: the launcher writes the Firefox processes' stderr to
  `<app>/profile/geckotv.log`; `MOZ_LOG=MediaDecoder:5,MediaFormatReader:5` can
  be set in `<app>/env`.
* The LibreWolf and Gecko sources, the build scripts and the Wayland adapter of
  the existing community port are not redistributed in this repository; the
  build (GitHub Actions) fetches them at build time. See `NOTICE.md` and
  `build/README.md`.
