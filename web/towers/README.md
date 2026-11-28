# Towers: Potion Lab, Greenhouse, Observatory

Walkable three.js pages (three r128 from cdnjs). Open through a local server from the repo root, for example
`python3 -m http.server` then `/web/towers/index.html`.

| Page | Room | Moods (keys 1, 2) |
| --- | --- | --- |
| `potion-lab.html` | Potion Lab, Glass Tower base, round 8 m | Brewing, Cooling off |
| `greenhouse.html` | Greenhouse, Glass Tower top, round 10 m | Day, Thunderstorm |
| `observatory.html` | Observatory, Star Tower top, round 9 m | Day lesson, Clear night |

`kit.js` is the shared engine (controls, phone joystick, pick-and-use, PBR materials from `assets/textures`, sound through
`web/shared/ambience.js`, test hook `window.__room`). Each room is `<room>.js`. URL options: `?mood=<id>`,
`?at=x,z,yawDeg,pitchDeg`, `?nostart`.

Coordinates are metres with the room centre at (0,0), +x east, -z north. Blueprint compass angles (0 north, 90 east)
become `x = sin(a) r`, `z = -cos(a) r`.

Doors and stairs to rooms that are not built yet say they are stuck (`ctx.stuck`). Real links: Potion Lab <-> Greenhouse by the spiral stair.
Secrets stay hidden until found (found ones are remembered in localStorage).
