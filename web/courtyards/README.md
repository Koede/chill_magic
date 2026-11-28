# The two courtyards (web prototype)

Two walkable three.js pages, built from the blueprints (`blueprints/academy-blueprints.html`, "Fountain Court" and "Tree Court") and design bible section 6.

- `web/fountain-court/index.html`: the East Courtyard. A 14 x 14 m court ringed by the cloister arcade, a tiered basalt fountain with a bronze heron, four statues of old students, benches, awnings, and a door in the east wall.
- `web/tree-court/index.html`: the West Courtyard. An 18 x 11 m wild court under a 600-year-old bigleaf maple, a curved bench round the trunk, a swing for two, a pile of leaves in autumn.

Open them through a local server from the repo root (`python3 -m http.server`), because they read textures and sounds from `assets/`. No install, no build.

**Controls:** W A S D walk (Shift hurries), drag to look, **E** uses things, **J** journal, **T** next time of day, **1 to 5** clear / drizzle / rain / storm / fog, **M** mute. On a phone: drag the left half to walk, the right half to look, tap the words at the bottom to use things. `?time=night&rain=storm` and `?season=summer` (Tree Court) set the start; `?cam=x,z,yaw,pitch` places the camera for stills.

## Files

| File | What it is |
| --- | --- |
| `court-kit.js` | Shared renderer, sky dome (sun, moon, stars, clouds), five hours of the day, rain levels, fog, lightning, wet surfaces, rain streaks, water and puddle shader, walking and touch controls, collision, "E" interactions, journal, notes. Sound comes from `web/shared/ambience.js`. |
| `court-props.js` | Shared dressing: ivy, ferns, grass tufts, moss, treeline, mist, fireflies, lanterns, leaded windows. |
| `fountain-court.js`, `tree-court.js` | The two rooms. |

Textures are the PBR photo scans already in `assets/textures/` (castle_wall_slates, rustic_stone_wall, basalt_wall, flagstone_floor, cedar_rafter, roof_slates_02, rough_pine_door), loaded with their normal and roughness maps; everything else (bark, leaves, moss, bronze patina, grass, statues) is painted procedurally in the browser. If a texture fails to load the page falls back to a flat colour and carries on.

## Secrets (spoilers)

<details><summary>Fountain Court</summary>

1. Toss a coin in (E at the basin). Switch to dawn, or come back next morning, and a piece of sea glass sits on the rim.
2. The four statues change pose, and sometimes wander a step, only while you are not looking at them. The first look afterwards tells you.
3. At full moon (and clear weather) a door shows in the east wall. It opens on a small garden with a pond of glowing moonkoi.
4. On a foggy night, Wynn the archivist drifts out of the alcove in the north walk. The rune door behind him is the archive's back way (not built yet).
5. The bronze heron turns its head toward you.
</details>

<details><summary>Tree Court</summary>

1. Initials in the bark, and a note in a knothole.
2. Press your ear to the trunk and it whispers.
3. Sit on the bench and keep still: a Steller's jay comes down and leaves a brass button.
4. The swing for two sways when pushed, and you can sit on it.
5. In autumn, a leaf pile to flop into. Leaves fall in spirals; in summer, a green roof. Under the canopy you stay dry in the rain.
</details>

Doors to rooms that are not built yet (the Entrance Hall, the west wing, the garden) say they are stuck.

## Tested

Scripted walk-through of every interaction at 1280 x 720, 1000 x 700 and phone size (390 x 844, touch), no console errors. Rendered here with a software GL renderer, so frame rate is untested; the kit lowers pixel ratio and shadow size on touch devices.
