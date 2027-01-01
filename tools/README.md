# Tools

Release tooling (implemented in `build/make-release-artifacts.py`; see `build/README.md`):

* build the Homebrew manifest (`<id>.manifest.json`) from the IPK: `ipkUrl`,
  `ipkHash.sha256`, `ipkSize`, `installedSize`, `rootRequired`, `sourceUrl`
* build the Homebrew repository index (`apps.json`) with one package entry
  (`id`, `title`, `iconUri`, `manifestUrl`, `shortDescription`)
* upload IPK, manifest and index as GitHub release assets
* the Homebrew index `Secas69/Secas69.github.io` references this repository in
  `apps.txt` (`Secas69/actually-working-firefox-webos`).

No device identifiers, addresses or personal paths are used by these scripts;
all endpoints are public GitHub URLs.
