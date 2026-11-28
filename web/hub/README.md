# Wrenhaven hub (web/index.html)

The front door: title screen (rainy tower window, candle, music-box lullaby), a map of every room, settings, what's new and credits.

- **Open it:** `python3 -m http.server` from the repo root, then http://localhost:8000/web/. Opening `web/index.html` from disk also works (rooms are then read from `hub/pages.js`).
- **Add a room:** make `web/<folder>/index.html`. The folder names each room looks for are the `pages` lists in `hub/data.js`. Over http the hub finds the page by itself and lights the room's lamp; from disk run `python3 scripts/make_hub_manifest.py` first.
- **Add a room to the map:** add an entry to `rooms` in `hub/data.js`. **Add news:** add to `news` there.
- **Settings:** `hub/settings.js` (quality, motion, text size, sound) is shared. Any room can `<script src="../hub/settings.js">` and read `Wrenhaven.settings.get()`.
- Assets come from `assets/` (fonts, music, rain, thunder). Credits: `assets/CREDITS.md`.
