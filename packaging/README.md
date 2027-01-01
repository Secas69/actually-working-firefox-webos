# Packaging

Files that are installed into the app package (`<app>/` on the TV):

| File | Installed as |
|---|---|
| `appinfo.json` | `<app>/appinfo.json` |
| `prefs/00-webos.js` | `<runtime>/defaults/pref/00-webos.js` |
| `prefs/00-webos-ndl.js` | `<runtime>/defaults/pref/00-webos-ndl.js` |
| `policies.json` | `<runtime>/distribution/policies.json` |
| `env.template` | optional: copied to `<app>/env` and edited on the device |

`icon.png` and `largeIcon.png` are LibreWolf branding images (from the
LibreWolf source tree, MPL-2.0) and are referenced by `appinfo.json`.
