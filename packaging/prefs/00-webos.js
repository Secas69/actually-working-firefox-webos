// Default preferences of the webOS Firefox package.
// Install as <runtime>/defaults/pref/00-webos.js (Firefox reads defaults/pref).

// Dark mode by default: dark browser theme, dark content, dark page preference.
pref("ui.systemUsesDarkTheme", 1);
pref("layout.css.prefers-color-scheme.content-override", 0);
pref("browser.theme.toolbar-theme", 0);
pref("browser.theme.content-theme", 0);

// Bookmarks toolbar always visible.
pref("browser.toolbars.bookmarks.visibility", "always");

// Search engine and extension defaults come from policies.json (enterprise
// policy: DuckDuckGo default, uBlock Origin force-installed).

// Stability defaults for the single-window webOS adapter:
// - no "restore session" prompt after a crash or kill, no multi-window restore
// - links and window.open stay in the same window (a second toplevel window is
//   not supported by the flat-mode compositor adapter)
// - popups during page load are blocked (Firefox default, kept explicitly)
pref("browser.sessionstore.resume_from_crash", false);
pref("browser.sessionstore.max_windows_undo", 0);
pref("browser.startup.page", 0);
pref("browser.link.open_newwindow", 1);
pref("browser.link.open_newwindow.restriction", 0);
pref("dom.disable_open_during_load", true);

// Port default: run web extensions in-process (no separate extension process
// inside the jail).
pref("extensions.webextensions.remote", false);
