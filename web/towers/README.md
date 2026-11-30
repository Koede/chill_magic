# Towers: Potion Lab, Greenhouse, Observatory

Walkable three.js pages (three r128 from cdnjs). Open through a local server from the repo root, for example
`python3 -m http.server` then `/web/towers/index.html`.

| Page | Room | Moods (keys 1, 2) |
| --- | --- | --- |
| `web/potion-lab/` | Potion Lab, Glass Tower base, round 8 m | Brewing, Cooling off |
| `web/greenhouse/` | Greenhouse, Glass Tower top, round 10 m | Day, Thunderstorm |
| `web/observatory/` | Observatory, Star Tower top, round 9 m | Day lesson, Clear night |

`kit.js` is the shared engine (controls, phone joystick, pick-and-use, PBR materials from `assets/textures`, sound through
`web/shared/ambience.js`, test hook `window.__room`). Each room is `web/towers/<room>.js`, with its page in `web/<room>/index.html` (the hub finds rooms by folder slug). Sound comes from `web/shared/soundscape.js`. URL options: `?mood=<id>`,
`?at=x,z,yawDeg,pitchDeg`, `?nostart`.

Coordinates are metres with the room centre at (0,0), +x east, -z north. Blueprint compass angles (0 north, 90 east)
become `x = sin(a) r`, `z = -cos(a) r`.

Doors and stairs to rooms that are not built yet say they are stuck (`ctx.stuck`). Real links: Potion Lab <-> Greenhouse by the spiral stair.
Secrets stay hidden until found (found ones are remembered in localStorage).

## Sound, hub and the render kit (round two)

- Sound comes from the soundscape kit (`web/shared/soundscape.js`, room keys `potionlab`, `greenhouse`, `observatory`). Footsteps, UI sounds, rain, fire, lightning and room reverb follow the moods.
- Room pages live in `web/potion-lab/`, `web/greenhouse/` and `web/observatory/` so the hub (`web/hub/data.js`) finds them by slug.
- The observatory doorway is now a stone arch with an oak door, ironwork and a dark stair behind it. It still says the way is stuck.
- Render kit trial: `web/towers/trial.html?room=observatory&preset=painterly` (or `photoreal-hero`, or `none`) runs the same room on three r170 through `three170.js`, a small compatibility layer. Stills in `docs/towers-render-trial/`. Result: both presets came out darker and flatter than the current look (the copper dome went nearly black until its materials are tuned), so the rooms keep the current renderer. The trial page stays as an opt-in for later tuning.

## Potion Lab brewing, rain and seat

- Slit windows show live 3D rain (a line-segment field behind each slit); a bucket under the south-west slit catches a drip.
- Brewing table (west): measure up to three herbs from the six jars into the dish, then pour into Old Bubbles. Known pairs make named potions; any other mix is a cosmetic "X and Y Brew"; three of one herb is a harmless pink-smoke mishap. New brews write into the recipe book (localStorage `wren-potion-book`).
- Armchair by the furnace (south): sit, look around, walk to stand.
- `ctx.go` in `kit.js` asks the game shell (`Wrenhaven.go`) first; if embedded and the shell refuses the door, the room says the way is stuck instead of navigating the frame away.

## Observatory furnishing (round three)

- Tall south window with a stone **window seat for two** (cushions, quilt), a stool at the chart table and a velvet armchair by the stove: all sittable (move to stand).
- Three **gold-leaf star charts** on the wall (readable), a third mood **Drizzly night** (key 3): dimmed stars and fine drizzle streaks falling through the open dome slot, drizzle rain sound.
- Game shell hook needed (do not edit here): add `'observatory': {}` to `AREAS` and `observatory: 'The Observatory'` to `NAMES` in `web/game/game.js`; the oak door still says it is stuck until the Star Tower stair landing exists.
