# actually-working-firefox-webos

Firefox for LG webOS TVs (homebrew), with hardware video decoding through LG's
NDL DirectMedia pipeline instead of CPU decoding.

Target device: LG OLED TV (2021), webOS 6.3.2, glibc 2.28, 32-bit ARMv7 softfp,
2.6 GB RAM. Other webOS 4/5/6/25 TVs are intended to work the same way as far
as the underlying Firefox port allows.

## Installation (webOS Homebrew Channel)

The app is published through the Homebrew repository index:

```
https://secas69.github.io/apps.json
```

In the Homebrew Channel: **Settings -> Add repository** -> paste that URL ->
refresh the app list -> install **Firefox**.

## What this build ships with

Defaults are part of the package (`packaging/`), no manual setup on the TV:

* **4K video with hardware decoding**: video streams are decoded and drawn by
  the TV's NDL video plane (`third_party/webos-gecko-ndl-decoder`), not by the
  CPU. Audio stays with Firefox' FFmpeg decoder.
* **Panel resolution by default**: the browser window uses the panel's native
  resolution (read from the compositor output); no fixed 1280x720 default.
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
| `build/` | Build recipe (Firefox ESR 153 + runtime + IPK). Details are filled in with the build integration work |
| `patches/` | Patches for Gecko and the webOS Wayland adapter |
| `adapter/` | Sources and patches for the webOS adapter library (`libwayland-client.so.0` replacement) |
| `third_party/webos-gecko-ndl-decoder` | Git submodule: NDL hardware video decoder for Gecko (AGPL-3.0) |
| `tools/` | Release tooling (manifest, `apps.json`, checksums) |
| `docs/` | Project plan and requirements |
| `LICENSE` | AGPL-3.0 (this project). Gecko and third-party parts keep their own licences, see `NOTICE.md` |

## Status

Phase 0 (repository and packaging scaffolding) is done. The following work is
tracked in `docs/plan.md`:

1. Device dry-run of the NDL decoder (`ndl_demo` in an app context), codec/limit
   and PTS measurements.
2. Firefox build with the decoder module and the patched adapter.
3. Verification of the punch-through rectangle (video plane visible through a
   transparent area of the window).
4. Release pipeline, entry in the Homebrew index, acceptance tests on the TV.

## Notes

* Gecko is built without link dependencies on LG libraries; NDL is loaded with
  `dlopen` at runtime and the decoder module stays inactive (FFmpeg software
  fallback) when the TV does not provide it.
* Software fallback: `media.webos.ndl.enabled = false` in
  `<app>/profile/user.js` or the `00-webos-ndl.js` pref file.
* Logging: the launcher writes the Firefox processes' stderr to
  `<app>/profile/geckotv.log`; `MOZ_LOG=MediaDecoder:5,MediaFormatReader:5` can
  be set in `<app>/env`.
* The Gecko sources, build scripts and the Wayland adapter of the existing
  community port are not redistributed in this repository; the build fetches
  them at build time. See `NOTICE.md`.
