# Entrance Hall and Grand Dining Hall (web prototype)

Two walkable rooms built from the academy blueprints (design bible 5.6 and 5.7), in the same style and controls as `web/bedroom` and `web/library`.

- `web/entrance-hall/` — the Entrance Hall (10 × 8 m): hammerbeam roof, brass compass rose in a basalt floor, oak stair up to a gallery, the sleepy founders' portrait, the winching lantern, the great doors onto the sea terrace.
- `web/dining-hall/` — the Grand Dining Hall (16 × 8 m): timber barrel ceiling, a 7 m refectory table with 24 chairs, floating candles, the side hearth, the minstrel's gallery with the self-playing lute, the serving hatch, and the round starry alcove behind a velvet curtain.
- `web/halls/` — what they share: `common.js` (renderer, PBR materials, lighting and time of day, rain, flames, sound, controls, interaction), `halls.css`, and the bundled assets.

Open either `index.html` in a browser (it needs a connection for three.js). Walk with W A S D (Shift to hurry), drag to look, **E** to use things (on a phone: drag the left half to walk, the right half to look, tap the words at the bottom). **1 2 3** drizzle / rain / storm, **T** cycles night, dawn, midday and golden hour, **J** journal, **M** sound. `?tod=gold&rain=2` start in a given mood, `?at=alcove` starts the dining hall in the alcove, `?lq` forces the lighter renderer.

## How it connects

| From | Door | Leads to |
| --- | --- | --- |
| Entrance Hall | west arch | Dining Hall |
| Entrance Hall | north arch | Library (`../library/`; "stuck" until that page exists) |
| Entrance Hall | east arch, gallery door, hidden stair | cloister, upper floor, courtyard: "stuck" for now |
| Entrance Hall | great doors | the sea terrace (opens, you can step out onto the porch) |
| Dining Hall | east arch | Entrance Hall |
| Dining Hall | west door | Kitchen (`../kitchen/`, "stuck" until built) |

A door whose page is missing shows a "stuck" note instead of breaking. The weather and hour follow you through doors in the URL.

## Assets

`web/halls/tools/bundle_assets.py` packs the PBR textures, models, sounds, fonts and runes from `assets/` into `halls-assets.js` and `halls-models.js`, so the pages also work from disk. Run `python3 web/halls/tools/bundle_assets.py` from the repo root after changing its lists. Credits are in `assets/CREDITS.md` (the Poly Haven and Khronos files already listed there).

## Secrets (spoilers)

<details><summary>Things to find</summary>

Entrance Hall: say the three founders' names to the portrait (Ansel, Ingrid, Corin; the initials A.W., I.M., C.S. are carved on the library hearth) and it swings aside on a stair down. Also: rub the newel wren, lower the lantern, sign the guest book, send the compass needle round, a dent in the door.

Dining Hall: draw the alcove curtain, light the blue moonwax candle on the little table and silver writing appears on the wall panel (a riddle pointing to a hidden wine in the cellar). Call the floating candles down over the alcove table. Wake the lute in the minstrel's gallery. Find the scorch in the table, the chair with the carved heart, and the half-finished seating chart.

</details>

## Not done yet

Elenwë and Juniper (greeting at the door, setting the table) aren't in these rooms yet; they live in the bedroom's character models. The shared render kit (`web/shared/render-kit.js`) isn't used yet: both pages use their own lighting setup (PBR, image-based reflections, sun and moon shadows through the windows, candle and hearth lights).
