# Wayland adapter (`libwayland-client.so.0`)

The webOS Firefox port runs inside the TV's Wayland compositor with a shim
library that replaces `libwayland-client.so.0` (flat-mode compositing, xdg
fallbacks, text model, keyboard). That library is part of the community port
and is not redistributed here; it is fetched at build time.

This directory holds the patches applied to the adapter source before building
it for the runtime:

1. **Keyboard input**: xkb keymap fix (LG keymap keycodes above 0xfff), key
   injection to GDK's `wl_keyboard`, held-back focus leaves while the webOS
   keyboard is open, printable keysyms (`adapter/patches/0001-on-screen-keyboard.patch`).
2. **Frame answer pump**: answer virtual frame callbacks and buffer releases
   directly when the compositor does not answer display sync round trips
   (`adapter/patches/0002-flat-mode-frame-answer.patch`).
3. **Punch-through**: superseded per Phase 1 (`docs/phase1-results.md`): the
   compositor punches the video plane through below the page surface via an
   exported `wl_webos_foreign` video window on the page surface, so the adapter
   has to create, place and close that exported window instead of keeping a
   rectangle transparent in the flat-mode window copy and exchanging
   `WEBOS_NDL_HOLE`/`WEBOS_NDL_AREA` files. The experimental hole patch is kept
   only as a fallback (`decoder/gecko/patches-adapter-webos-xdg-hole.patch`).
4. **Automatic window size**: use the panel resolution from the compositor
   output (wl_output mode) instead of the fixed 1280x720 default unless
   `WEBOS_XDG_SIZE` is set (`adapter/patches/0003-panel-resolution.patch`).

The keyboard (`0001-on-screen-keyboard.patch`), frame-answer
(`0002-flat-mode-frame-answer.patch`) and panel-resolution
(`0003-panel-resolution.patch`) patches are applied by `build/build.sh`;
`wl_webos_foreign` exported-window support for hardware video is still pending;
the hole patch under `decoder/` is applied as a fallback only.
