# Phase 1 results - hardware video interface on the device

Device class: LG OLED TV (2021), webOS 6.3.2, glibc 2.28, 32-bit ARMv7 softfp.
No device identifiers are recorded here.

## Test setup

* `ndl_demo` (`decoder/tools/ndl-demo`, built for ARMv7 against the webOS SDK) was
  packaged as a native test app (`de.secas69.ndltest`, launcher script sets
  `APPID`, `WAYLAND_DISPLAY=wayland-0`, `XDG_RUNTIME_DIR=/tmp/xdg`) and started
  through the application manager, because NDL refuses to work from a plain
  shell: from SSH `NDL_DirectMediaLoad` blocks; inside a launched app
  `NDL_DirectMediaInit` returns 0, but `NDL_DirectMediaLoad` ends the process
  (see below).
* IPK note: the `ar` member names must not carry a trailing slash. An IPK
  written with GNU `ar` defaults (`control.tar.gz/`) fails package verification
  (`ipk verified failed`, errorCode -5); writing the ar headers by hand with
  plain names installs fine.
* Environment of a launched native app (relevant part): runs as its own jail
  user in groups including `video` (44) and `compositor` (505);
  `SDL_VIDEODRIVER=wayland`, `XDG_RUNTIME_DIR=/tmp/xdg`; the jail exposes
  `/dev/video20` (`v4l2_vdec`), `/dev/mali0`, `/dev/fb0..3`, `/dev/vo`,
  `/dev/vdec`, and `/usr/lib/libNDL*.so.1`, `/usr/lib/libplayerAPIs.so.1`.

## NDL DirectMedia result

* `libNDL_directmedia.so.1` loads, the media resource calculator reports codec
  limits: H.264 `4096x2304@60`.
* `NDL_DirectMediaInit(app_id, cb)` returns 0. Internally it calls LG's
  `SDL_webOSCreateExportedWindow`, which fails in a native app that has no
  SDL/Wayland window of its own:

  ```
  [SDL2:SYSTEM:0] [SDL_webOSCreateExportedWindow_REAL] called exportedType: 0
  [SDL2:ERROR:0] fail creating exported window : no video device
  [SDL2:ERROR:0] Video subsystem has not been initialized
  ```

* `NDL_DirectMediaLoad` then ends the process (observed: demo exits
  immediately after Load starts with status 0, no pipeline events, no error
  return).
* The WPE WebKit port (`sostk/webos-wpe-browser`) uses the exported video
  window path as its main route for browser video and documents why NDL
  DirectMedia is not used for it: "NDL's video is bound to the app's main
  window instead, which cut our page layer out under the UI." (NDL v2, a
  webOS 5+ API, remains only a fallback there when no video window id is
  available; on webOS 3.x/4.x, which have neither video windows nor NDL v2,
  neither path works and pages get software video unless the pipeline is placed
  via ACB.)

## Interface selected in Phase 1 (to be confirmed on the TV in Phase 2): StarfishMediaAPIs + exported video window

The firmware is expected to provide the same path the WPE port and LG's own
Chromium use (from the WPE sources; to be confirmed on this TV):

* `/usr/lib/libplayerAPIs.so.1` - C++ class `StarfishMediaAPIs` (LG
  buffer-feed media pipeline, webOS 3.4+; `Feed` uses the old refcounted
  string ABI on webOS 3.x and the C++11 `std::string` ABI from webOS 4 on).
  Method `Load(const char* payload, callback, userdata)` with a JSON payload,
  `Feed(...)` for access units, `Play`/`Pause`/`flush`/`Unload` and status
  callbacks.
* The compositor offers `wl_webos_foreign` v1. On the page's Wayland surface
  an exported video window is created with
  `wl_webos_foreign_export_element(foreign, surface, WL_WEBOS_FOREIGN_WEBOS_EXPORTED_TYPE_VIDEO_OBJECT)`;
  its id arrives with the `window_id_assigned` event.
* The id is passed as `option.windowId` inside the Starfish `Load` payload
  (`mediaTransportType: BUFFERSTREAM`, `format: RAW`, codec
  `H264`/`H265`/`VP9`/`AV1`, optional `audio: AAC`/`OPUS` with `audioSync`,
  `maxWidth`/`maxHeight`/`maxFrameRate`, `lowDelayMode` without audio).
* Framing of video into the page: `wl_webos_exported_set_exported_window(
  video, src_region, dst_region)`. The compositor punches the video plane
  through **below the page surface**, so everything the page draws above the
  hole stays on top. A separate transparent-hole handshake through files is
  not needed with this path.
* ABI notes from the WPE sources: the firmware's `StarfishMediaAPIs` object is
  larger than the header declares (allocate a 64 KiB block with 16-byte
  alignment, never free it); `Feed`
  (`_ZN17StarfishMediaAPIs4FeedB5cxx11EPKc` on webOS 4+, old-string
  `_ZN17StarfishMediaAPIs4FeedEPKc` on webOS 3.x, its result freed with the
  TV's libstdc++ `_ZNSsD1Ev`), `setHdrInfo`, `setAudioMute`, `setVolume` and
  `smp::util::getMaxVideoResolution` (codec by value up to webOS 25,
  `const std::string &` on webOS 26) vary or are missing per firmware and must
  be looked up with `dlsym`.
* Envelope rule from the WPE sources (to be re-measured on this TV): H.264
  streams that fit FHD (width <= 1920, height <= 1088) are declared 1920x1080,
  larger ones and other codecs (HEVC etc.) up to the media resource calculator
  limit (reported 4096x2304 for H.264); max frame rate is 30 for H.264 up to
  30.5 fps, otherwise 60 (60 for all other codecs).

## Gate decisions from Phase 1

1. **Decoder rework required**: the Gecko decoder module cannot use NDL
   DirectMedia as implemented in the decoder repository. It must use
   `StarfishMediaAPIs` (`libplayerAPIs.so.1`) with an exported video window id
   from `wl_webos_foreign`, created on the browser's page surface.
2. **Punch-through is provided by the compositor** (exported window region)
   instead of the `WEBOS_NDL_HOLE`/`WEBOS_NDL_AREA` file exchange; the Gecko
   side only has to report the video element rectangle to set the destination
   region.
3. **Audio**: Starfish can carry AAC/OPUS in the same pipeline with
   `audioSync`, which simplifies A/V sync; decision in Phase 2 (FFmpeg audio
   stays as fallback and for other codecs).
4. **One video pipeline per app**: `Load` per codec/resolution change,
   `Unload` on stop; only one active video pipeline at a time.

References in the local archive `../tools/refs/sostk-webos-wpe-browser.tar.gz`
(in the project workspace, `../tools/refs/` relative to this repository, not
tracked here; archive root `webos-wpe-browser-main/`):
`engine/webos-backend/wpebackend-webos.c` (video window open/place/close) and
`browser/lg_media_player.cpp` (Starfish payload, Feed, events).
