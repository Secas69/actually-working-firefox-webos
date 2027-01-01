# Project plan

This file tracks the requirements and the agreed plan for this build. No
device-specific identifiers, network addresses or personal paths belong in this
repository.

## Requirements (fixed)

1. **4K video streaming must run smoothly using hardware decoding** - video is
   decoded and displayed by the TV's NDL hardware video pipeline, not the CPU.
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
* Layout: `packaging/`, `build/`, `patches/`, `adapter/`, `tools/`, `docs/`.
* Decoder as git submodule (pinned commit).
* Package defaults: `appinfo.json`, `prefs/00-webos.js`, `prefs/00-webos-ndl.js`,
  `policies.json` (DuckDuckGo, uBlock Origin), `env.template`.

### Phase 1 - NDL dry-run on a device (decision gate)

* Build `ndl_demo` (decoder repo) for the TV and run it as a launched native
  app, because NDL requires foreground app state and a window.
* Measure: 1080p50/60 H.264, 4K H.264/HEVC limits, PTS unit, pacing with
  `--pace`, queue depth, flush behaviour.
* Gate: confirm the `SupportsMimeType` behaviour from the decoder repository
  (H.264 is always enabled, clamped by the media resource calculator limits or
  3840x2160; HEVC only when the calculator reports limits; VP9/AV1 disabled)
  and the real playback limits (4K H.264/HEVC) on the device.

### Phase 2 - browser build with decoder

* Build Firefox ESR 153, apply port patches, `scripts/apply-to-gecko.sh` from
  the decoder repository, ship the decoder prefs.
* Build the adapter library with the keyboard/frame/timeout fixes and the
  hole patch; place it as `libwayland-client.so.0` in the runtime.
* Add the minimal FFmpeg 6.1.2 runtime libraries (audio decoding stays FFmpeg).
* Package the IPK (new app id `de.secas69.firefox`).

### Phase 3 - packaged defaults

* Panel resolution auto-detection in the adapter/launcher (read `wl_output`).
  Decision gate: UI at native 4K only if GPU rendering works; otherwise 1080p
  UI and native 4K video plane.
* Dark mode, bookmarks toolbar, stability prefs (`packaging/prefs/00-webos.js`).
* DuckDuckGo and uBlock Origin policies (`packaging/policies.json`).
  Gate: whether ESR 153 still allows the signed MV2 XPI of uBlock Origin from
  addons.mozilla.org; fallback is a locally bundled XPI or uBlock Origin Lite.
* `env` template with `WEBOS_NDL_HOLE`, `WEBOS_NDL_AREA`.

### Phase 4 - punch-through completion

* Adapter keeps the video rectangle transparent in the flat-mode window copy;
  decoder gets the same rectangle for `NDL_DirectVideoSetArea`.
* First version: rectangle = whole app window (fullscreen streams). Later:
  report the actual video element rectangle.
* Gate: if a transparent rectangle does not let the video plane through,
  declare the surface non-opaque / cut the rectangle out; last resort is a
  fullscreen-video mode.

### Phase 5 - release pipeline and Homebrew index

* Release tooling: IPK, manifest (`ipkUrl`, `ipkHash.sha256`, `ipkSize`,
  `installedSize`), `apps.json`, GitHub release `v1.0.0`.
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
* Fallbacks: `media.webos.ndl.enabled=false` uses FFmpeg; missing NDL device
  does not crash.

### Phase 7 - maintenance

* README, known limitations, decoder submodule updates, release tags.

## Known limitations to document

* Inline (non-fullscreen) videos are misplaced until the adapter reports the
  video element rectangle.
* Software WebRender on webOS 6 flat mode: 4K UI rendering is slow; the video
  plane itself is unaffected.
* DRM (Widevine) is not part of this build.
