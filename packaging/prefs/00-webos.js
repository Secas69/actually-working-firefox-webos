// Default preferences of the webOS LibreWolf package.
// Installed as <runtime>/defaults/pref/00-webos.js (Firefox reads defaults/pref).

// Dark mode by default: dark browser theme, dark content, dark page preference.
pref("extensions.activeThemeID", "firefox-compact-dark@mozilla.org");
pref("ui.systemUsesDarkTheme", 1);
pref("layout.css.prefers-color-scheme.content-override", 0);
pref("browser.theme.toolbar-theme", 0);
pref("browser.theme.content-theme", 0);

// Bookmarks toolbar always visible.
pref("browser.toolbars.bookmarks.visibility", "always");

// Search engine and extension defaults come from policies.json (enterprise
// policy: DuckDuckGo default, uBlock Origin force-installed).

// Stability defaults for the single-window webOS adapter:
pref("browser.sessionstore.resume_from_crash", false);
pref("browser.sessionstore.max_windows_undo", 0);
pref("browser.startup.page", 0);
pref("browser.link.open_newwindow", 1);
pref("browser.link.open_newwindow.restriction", 0);
// Popups during page load are blocked (Firefox default, kept explicitly).
pref("dom.disable_open_during_load", true);

// --- TV-tuned defaults (memory, media, autoplay, housekeeping) ---
// Measured for this TV class (2.6 GB RAM shared with the rest of webOS).
// Memory.
pref("dom.ipc.processCount", 1);
pref("dom.ipc.processCount.webIsolated", 1);
pref("fission.autostart", false);
pref("browser.sessionhistory.max_total_viewers", 0);
pref("browser.cache.memory.capacity", 32768);
pref("image.mem.surfacecache.max_size_kb", 32768);
pref("webgl.disabled", true);
// Media Source buffers are the largest single allocation on a video site.
pref("media.mediasource.eviction_threshold.video", 52428800);
pref("media.mediasource.eviction_threshold.audio", 10485760);
pref("media.memory_cache_max_size", 8192);
pref("media.cache_size", 32768);
// Do not hold a spare content process in reserve.
pref("dom.ipc.processPrelaunch.enabled", false);
// DO NOT disable the media helper processes (rdd/utility/utility-ffmpeg):
// without them Firefox has no decoder at all.
pref("browser.tabs.remote.separatePrivilegedContentProcess", false);
pref("browser.tabs.remote.separatePrivilegedMozillaWebContentProcess", false);
// Accessibility tree costs memory and time; not used here.
pref("accessibility.force_disabled", 1);
pref("browser.sessionstore.max_tabs_undo", 0);
pref("extensions.pocket.enabled", false);
// Ceiling on the JavaScript heap, in KB.
pref("javascript.options.mem.max", 262144);
// Run any WebExtensions in-process (no separate extension process).
pref("extensions.webextensions.remote", false);
pref("memory.free_dirty_pages", true);
pref("dom.memory.foreground_content_processes_have_larger_page_cache", false);
// Autoplay: a TV has no comfortable way to click Play.
pref("media.autoplay.default", 0);
pref("media.autoplay.blocking_policy", 0);
pref("media.autoplay.block-webaudio", false);
pref("media.block-autoplay-until-in-foreground", false);
// Firefox suspends video for a window it believes is hidden.
pref("media.suspend-background-video.enabled", false);
pref("dom.audiochannel.audioCompeting", false);
// Codecs: AV1 has no decoder; keep it off so sites never offer it.
pref("media.av1.enabled", false);
// Graphics and video decoding stay at Firefox's own defaults.
// Housekeeping.
pref("browser.shell.checkDefaultBrowser", false);
pref("datareporting.policy.dataSubmissionEnabled", false);
pref("toolkit.telemetry.enabled", false);
pref("toolkit.telemetry.unified", false);
pref("browser.crashReports.unsubmittedCheck.enabled", false);
pref("browser.fullscreen.autohide", false);
pref("browser.startup.homepage", "about:blank");
pref("startup.homepage_welcome_url", "");
pref("browser.newtabpage.enabled", false);
// No Safe Browsing phoning home on a TV appliance.
pref("browser.safebrowsing.malware.enabled", false);
pref("browser.safebrowsing.phishing.enabled", false);
pref("browser.safebrowsing.downloads.enabled", false);
// Marionette "recommended" test preferences must never be applied.
pref("remote.prefs.recommended", false);
