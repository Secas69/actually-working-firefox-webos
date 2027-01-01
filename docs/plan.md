# Project plan

This file tracks the requirements and the agreed plan for this build. No
device-specific identifiers, network addresses or personal paths belong in this
repository.

## Requirements (fixed)

1. **4K video streaming must run smoothly using hardware decoding** - video is
   decoded and displayed by the TV's hardware video pipeline
   (`StarfishMediaAPIs` with an exported `wl_webos_foreign` video window, the
   interface selected in Phase 1; see `docs/phase1-results.md`), not the CPU.
2. **Native panel resolution by default** - the browser window uses the panel
   resolution of the TV.
3. **Dark mode by default.**
4. **DuckDuckGo as default search engine.**
5. **uBlock Origin installed by default.**
6. **Bookmarks toolbar always visible by default.**
7. **Installable through the Homebrew index** hosted on `secas69.github.io`
   (new repository for the browser itself).

## Phases

### Phase 0 - repository and packaging scaffolding (done)

* New repository `Secas69/actually-working-firefox-webos`, AGPL-3.0-or-later.
* Layout: `packaging/`, `build/`, `patches/`, `adapter/`, `decoder/`, `tools/`, `docs/`.
* Decoder sources integrated in-tree under `decoder/` (copy of
  `Secas69/webos-gecko-ndl-decoder`).
* Package defaults: `appinfo.json` (app id `de.secas69.librewolf`),
  `prefs/00-webos.js`, `prefs/00-webos-ndl.js`, `policies.json` (DuckDuckGo,
  uBlock Origin), `env.template`, LibreWolf icons.
* Source base: LibreWolf 153 source release (based on Firefox ESR 153),
  fetched and built by the GitHub Actions release workflow (`build/`).

### Phase 1 - device dry-run (done; results in `docs/phase1-results.md`)

* Native test app with `ndl_demo` ran in a launched app context.
* Result: NDL DirectMedia needs an SDL exported window, which fails in a
  windowless native app, and `NDL_DirectMediaLoad` aborts the process; the WPE
  port's main video route likewise uses an exported video window because NDL
  DirectMedia is bound to the app's main window and cuts page layers (NDL v2
  remains only a fallback there).
* Selected interface (from the WPE sources; to be confirmed on this TV in
  Phase 2): `StarfishMediaAPIs` (`libplayerAPIs.so.1`) with an exported video
  window id from `wl_webos_foreign` on the page's surface; the compositor is
  expected to punch the video through below the page surface.
* Gate: decoder module must be reworked from NDL DirectMedia to
  StarfishMediaAPIs + exported window; the transparent-hole file exchange
  becomes obsolete (the exported window region defines the video rectangle).

### Phase 2 - browser build with decoder

* Build LibreWolf 153 (Firefox ESR 153 base), apply port patches, carry the
  decoder module and its prefs; automated in `.github/workflows/release.yml`
  (`build/build.sh`) on a hosted runner.
* Decoder rework from Phase 1 first: `StarfishMediaAPIs` (`libplayerAPIs.so.1`)
  + exported video window (`wl_webos_foreign`) instead of NDL DirectMedia;
  video rectangle from the Gecko overlay reported as the exported window's
  destination region.
* Build the adapter library with the keyboard/frame/timeout fixes and
  `wl_webos_foreign` exported video window support (the transparent-hole patch
  stays only as a fallback per Phase 1); place it as `libwayland-client.so.0`
  in the runtime.
* Add the minimal FFmpeg 6.1.2 runtime libraries (FFmpeg audio decoder stays as
  fallback and for codecs Starfish does not carry; Starfish audio decision per
  Phase 1 gate 3).
* Package the IPK (app id `de.secas69.librewolf`, title LibreWolf).

### Phase 3 - packaged defaults

* Panel resolution auto-detection in the adapter/launcher (read `wl_output`).
  Decision gate: UI at native 4K only if GPU rendering works; otherwise 1080p
  UI and native 4K video plane.
* Dark mode, bookmarks toolbar, stability prefs (`packaging/prefs/00-webos.js`).
* DuckDuckGo and uBlock Origin policies (`packaging/policies.json`).
  Gate: whether ESR 153 still allows the signed MV2 XPI of uBlock Origin from
  addons.mozilla.org; fallback is a locally bundled XPI or uBlock Origin Lite.
* `env` template: window size override and media logging; the
  `WEBOS_NDL_HOLE`/`WEBOS_NDL_AREA` entries are dropped with the decoder
  rework (the exported window region defines the video rectangle).

### Phase 4 - punch-through integration

* Video window created on the page surface via `wl_webos_foreign` export; the
  compositor punches the hardware video plane through below the page surface
  (no transparent-hole file exchange needed).
* First version: rectangle = whole page surface (fullscreen streams). Later:
  report the actual video element rectangle as the exported window's
  destination region.
* Gate: confirm the compositor really keeps page layers above the hole; last
  resort is a fullscreen-video mode.

### Phase 5 - release pipeline and Homebrew index

* Release tooling: IPK, manifest (`ipkUrl`, `ipkHash.sha256`, `ipkSize`;
  extra key `installedSize`), `apps.json`, GitHub release `v1.0.0`; produced by
  `.github/workflows/release.yml` on tag push or manual dispatch.
* `Secas69/Secas69.github.io/apps.txt`: point to the new repository's release
  index.
* Test fresh install and update via the Homebrew Channel.

### Phase 6 - acceptance tests on the TV

* 4K stream: >= 50 fps, no decode errors, CPU far below software decode.
* Punch-through: fullscreen stream visible, web controls above the video
  visible, plane hidden in background, seek/pause/quality switch.
* A/V sync within +-50 ms.
* Defaults: dark mode, DuckDuckGo, uBlock Origin blocks ads, bookmarks toolbar
  visible, panel resolution detected.
* Stability: 30 minutes streaming, app/TV restarts, no freeze/black screen.
* Fallbacks: `media.webos.ndl.enabled=false` uses FFmpeg; missing
  `libplayerAPIs.so.1` or no exported video window does not crash.

### Phase 7 - maintenance

* README, known limitations, decoder updates under `decoder/`, release tags.

## Known limitations to document

* Inline (non-fullscreen) videos are misplaced until the adapter reports the
  video element rectangle.
* Software WebRender on webOS 6 flat mode: 4K UI rendering is slow; the video
  plane itself is unaffected.
* DRM (Widevine) is not part of this build.
