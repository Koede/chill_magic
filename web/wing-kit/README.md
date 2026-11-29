# Wing kit: Herbology, Charms, Baths, Headmaster's Office

Four walkable three.js rooms from the blueprints (https://claude.ai/artifact/QBcpJcsQhVFjmvHYPLL4e2), plus the small engine they share.

| Page | Room |
| --- | --- |
| `web/herbology/` | Herbology and Alchemy (ground floor, 10 x 7 m) |
| `web/charms/` | Charms and Divination (10 x 6 m) |
| `web/baths/` | The Baths (9 x 7 m, vaulted) |
| `web/headmaster/` | The Headmaster's Office (6 x 5.2 m plus the bay) |
| `web/wing-kit/` | `kit.js` engine, `index.html` room menu |

Controls: W A S D (Shift to hurry), drag to look or click to hold the mouse, E to use, tap the words at the bottom on a phone. Bottom bar: weather, the room's two moods, sound, extras. Open each page through a local server (`python3 -m http.server` from the repo root); textures, fonts and sounds come from `assets/` and every material falls back to a flat colour if they are missing.

URL options for stills and tests: `?mood=`, `?weather=drizzle|rain|storm`, `?at=x,z,yaw,pitch`, `?go` (skip the title), `?reset` (forget found secrets), `?dpr=1`.

## Engine (`kit.js`)
`Wing.boot({ id, title, intro, bounds, start, moods, build(E) })`. E gives world-scale PBR materials, wall builder with arched holes, colliders, lamps with flicker and glow, interactables (`E.use1`), tweens, weather (rain on glass, rain beyond it, lightning), moods that lerp light and sky, particles, light shafts, and sound through `web/shared/ambience.js` (a plain rain bed if modules cannot load). `window.__wing` exposes the engine for QA: `E.ixs`, `E.probe()`, `E.canStand()`.

## Spoilers: the secrets (hidden in play)
- **Baths:** hot baths plus steam show a handprint on the tile by the west window: press it, the tile slides open on a crawlway toward the Greenhouse (not built yet). Reading the oil recipe book twice unlocks the moonmilk blend.
- **Baths, second secret:** a small brass fish set in the south wainscot (west end). Press it and the panel sinks; duck through to the Lantern Bath (`web/bathhouse/`).
- **Herbology:** the stiff seed drawer opens only in spring (season button); it holds the athanor's recipe card. Lavender + rusted nail + sea-glass in the crucible, put in the athanor, turns the flame gold.
- **Charms:** ask the crystal ball during a storm and it shows the carved wren on the last desk; the wren hides the lost tarot card.
- **Headmaster:** his spectacles move each day (five spots). Find them, then ask the west-wall portrait to move: behind it is a book of small comforts.

## Decisions
- No characters in these four rooms; the Baths are empty and calm. The one exception is the secret Lantern Bath behind them (`web/bathhouse/README.md`), where Elenwë and Wynn wait. Bartleby the owl is the only creature. The Headmaster is out looking for his spectacles (note on the blotter).
- Not built yet, so every door says it is stuck: corridor, gallery, tower stair, Greenhouse crawlway.
- The shared render kit (PR #16) targets three.js 0.170 modules, these pages use the r128 global build like the bedroom and library, so the look comes from `kit.js` itself (ACES tone mapping, PBR sets, env light, shafts, steam). Moving to the render kit is a follow-up for when the rooms are merged.
- Models: none of the scanned props are bundled in these four pages yet; furniture is procedural over the shared PBR textures. The Lantern Bath (`web/bathhouse/`) is the first wing room to use them: `E.model` for the lion, mirror frame and props, bulk texture paths through `E.mat`, and a room probe for the marble and water reflections (see `web/bathhouse/README.md`).
