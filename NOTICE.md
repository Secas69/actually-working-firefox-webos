# Third-party notices

This repository is licensed under AGPL-3.0-or-later (see `LICENSE`). It
contains and/or depends on:

1. **webos-gecko-ndl-decoder** (integrated copy under `decoder/`)
   - NDL DirectMedia hardware video decoder layer and Gecko platform decoder
     module, own repository: <https://github.com/Secas69/webos-gecko-ndl-decoder>
   - Licence: GNU Affero General Public License v3.0 or later
     (SPDX: AGPL-3.0-or-later).

2. **LibreWolf source tree** (`librewolf-153.0.3-1.source.tar.gz`, based on
   Firefox ESR 153) - <https://codeberg.org/librewolf/source>,
   <https://librewolf.net/>
   - Licence: Mozilla Public License 2.0. LibreWolf and Gecko are compiled at
     build time from the LibreWolf source release and are not stored in this
     repository.
   - Firefox and LibreWolf are trademarks of their respective owners. This
     project is not affiliated with or endorsed by Mozilla or the LibreWolf
     project.

3. **Community port `webos-firefox`** (webOS launcher/adapter and build scripts)
   - Source: <https://github.com/gprot42/webos-firefox>
   - That repository carries no licence file; its sources are therefore not
     redistributed here. The build process fetches them into a separate work
     directory on the build machine and applies this repository's patches
     there. Apart from the few context lines a unified diff needs, no code of
     that project is copied into this repository.

4. **NDL DirectMedia headers** (reverse-engineered API declarations, used by the
   decoder sources) - from <https://github.com/webosbrew/tv-native-apis>,
   released under the Unlicense (the upstream repository is archived; the
   successor is <https://github.com/webosbrew/webos-userland>).

5. **Minimal FFmpeg 6.1.2 build** (H.264, AAC, MP3 decoders only) - compiled at
   build time from <https://ffmpeg.org>, licence LGPL-2.1+ with the build
   options used (no GPL components enabled). The package redistributes FFmpeg
   binaries under LGPL-2.1+; the release attaches the licence text
   (COPYING.LGPLv2.1) and the source offer (FFMPEG-SOURCE-OFFER.txt).

6. **uBlock Origin** (browser extension, GPL-3.0) - installed from
   addons.mozilla.org by Firefox via enterprise policy; not part of this
   repository.

7. **DuckDuckGo search settings** - only configuration data (URL template,
   policy file); no DuckDuckGo code or assets are included.
