# Wayland adapter (`libwayland-client.so.0`)

The webOS Firefox port runs inside the TV's Wayland compositor with a shim
library that replaces `libwayland-client.so.0` (flat-mode compositing, xdg
fallbacks, text model, keyboard). That library is part of the community port
and is not redistributed here; it is fetched at build time.

This directory holds the patches applied to the adapter source before building
it for the runtime:

1. **Keyboard input**: xkb keymap fix (LG keymap keycodes above 0xfff), key
   injection to GDK's `wl_keyboard`, held-back focus leaves while the webOS
   keyboard is open, printable keysyms. (Planned as patch files, Phase 2.)
2. **Frame answer pump**: answer virtual frame callbacks and buffer releases
   directly when the compositor does not answer display sync round trips.
3. **Punch-through**: superseded per Phase 1 (`docs/phase1-results.md`): the
   compositor punches the video plane through below the page surface via an
   exported `wl_webos_foreign` video window on the page surface, so the adapter
   has to create, place and close that exported window instead of keeping a
   rectangle transparent in the flat-mode window copy and exchanging
   `WEBOS_NDL_HOLE`/`WEBOS_NDL_AREA` files. The experimental hole patch is kept
   only as a fallback (`third_party/webos-gecko-ndl-decoder/gecko/patches-adapter-webos-xdg-hole.patch`).
4. **Automatic window size**: use the panel resolution from the compositor
   output instead of a fixed 1280x720 default.

Adapter patch files are added in Phase 2 (including the `wl_webos_foreign`
exported video window support); the experimental hole patch in the decoder
submodule is obsolete per Phase 1 and kept only as a fallback.
