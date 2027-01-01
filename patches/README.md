# Patches

* Gecko patches for the decoder module (PDM factory registration, static prefs,
  `moz.build`) live in the decoder submodule:
  `third_party/webos-gecko-ndl-decoder/gecko/patches/` and are applied by
  `third_party/webos-gecko-ndl-decoder/scripts/apply-to-gecko.sh`.
* Adapter-library patches live in `../adapter/`.

Nothing here is generated against sources copied into this repository; the
build fetches the upstream sources into a work directory and applies the patches
there.
