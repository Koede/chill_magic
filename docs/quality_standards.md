# Visual quality standards

Status: 22 Dec 2026. Applies to every Godot room, the forest, Corvain and the characters. Pairs with `scripts/godot/visual_check.py`, which renders fixed shots and fails the ones that break the automated rules below. A human still judges the contact sheets; the runner only catches regressions.

Sources: `docs/design_bible.md` section 13 (art identity) and section 20 rows 51 to 54 and 103; `docs/art_direction_forest_corvain.md`; Forest's standing calls (no scattered props, photoreal since 1 January 2027, the finish of an $80 game).

## The bar in one line

Every view from every spot you can stand in should look like a deliberate, lit, finished photograph of a real place: one clear light, a readable silhouette, nothing floating, nothing bare, nothing piled up.

## 1. Lighting

- One motivated key light per room (window, lantern, fire) and a warm bounce. Interiors are warm (candle amber, honey, cream); exteriors are cool (slate, fog, sea grey-green).
- No frame is black, blown out or flat. Dark corners are fine; a whole view that is mud is a fail.
- Light sources read: a lit lamp has a glow and a pool on what is near it; a window at night is dark or lamplit, never daylight.
- Shadows are soft. No hard black blocks under props (known past fault: a black block under the Potion Lab flask).
- No light leaks through walls; no hot streaks on columns or glass (Moonwell column streaks, past fault).

## 2. Materials

- Photoreal (row 103): smooth silhouettes (rounded things 24 to 32 sides), no faceting, scanned materials with normal and roughness on every solid surface.
- One palette per context (bible section 13). Material families shared across rooms: oak, plaster, slate, brass, velvet, moss.
- Real light response: gloss varies across a surface, metals reflect the room, cloth is soft-edged. No plastic sheen, no noisy specular, no texture stretching, no visible tiling, seams or z-fighting.
- Wet things (rain, roofs, cobbles) gain a sheen; dry things never shine.
- Missing material (pink, white default, grey untextured) is always a fail.

## 3. Scale

- Doors about 2.1 m, tables 0.75 m, seats 0.45 m, eye height about 1.55 m. A door you cannot walk through, a chair a child could not sit on or a cup the size of a bucket is a fail.
- Rooms feel inhabited, not cavernous: furniture and people sit in proportion to the shell. Enlarged rooms (19 Dec) must be furnished to the new size, not left bare.
- Triangle and texture budgets follow row 54 by an object's longest side.

## 4. Seating, props and clutter

- **Forest hates scattered props.** Every prop has a reason and a place: against a wall, on a surface, under a window, beside a seat. Nothing is littered across floors "for atmosphere".
- Only the nook rooms (undercroft, common room) keep a deliberate nook. Elsewhere add props sparingly and by design.
- Every named seat is sittable and faces something: a window, a fire, a table, the room.
- Props sit on surfaces: no floating, no clipping through walls or each other, no props sunk into the floor.
- Empty is a fail too: a room with a bed and a floor but no light, no table, no sign of a person is unfinished.
- A seat in text only (described, but no model) is a fail.

## 5. Moods: day, night, rain and storm

Each area must read distinctly at each mood it supports.

- **Day**: warm window light, cool outside, gentle contrast.
- **Night**: indigo and candle gold; lamps and windows emit; the sea goes dark steel; Corvain's lanterns, windows and jellies glow, and its lamp pool lights the cobbles.
- **Rain**: windows run with drops; exteriors go grey-green and wet; roofs and cobbles gain sheen; people come in out of the rain.
- **Storm**: green-grey, white-capped sea, hard rain; interiors flicker lightly; still readable, never a black frame.
- The Gull Rock beam reads at night and in storm and rain: a clear shaft with a moving ripple.
- Fog is fine; fog that eats the whole view is not (the forest sea view needs its fog off).

## 6. Sea, sky and distance (Corvain, forest, terraces)

- The sea is never a flat colour: it has a horizon, a value gradient from shallow to deep, wave motion and foam in rain and storm.
- The sky changes with the hour. A sky that does not follow the mood is a fail.
- Distant buildings and trees stay readable silhouettes, not blobs.

## 7. Characters and faces

- Every resident that can appear on screen has a face: eyes, brows and mouth visible, correct skin tone, no blank or mask-like face, no missing head, no T-pose, no clothing through the body.
- Faces are lit by the room (no black face in a lit room). Wynn is a soft glowing ghost with solid clothing (rows 38, 41, 49).
- Hands do not pass through held things (the pipe) or the body (row 50).
- Characters stand on the floor, face something sensible, and are in a mood-appropriate place (indoors when it rains).

## 8. What counts as a visual fail

Automated (the runner flags these):

| Code | Meaning |
| --- | --- |
| BLANK | The frame is a single flat colour or has almost no variation. |
| BLACK | The frame is almost entirely black, or the mean brightness is below the floor. |
| BLOWN | A large share of pixels is clipped to white. |
| FLAT_SEA | A sea shot whose lower half has almost no variation, or whose gradient is missing. |
| NO_MOOD | Day and night shots of the same view are near identical (the mood did not apply). |
| FACE | A character shot whose face region is flat or missing skin-tone detail. |
| LOAD | The area failed to load, hung or crashed. |
| SAME | Two different views of one area are the same image (camera not moving). |

Human (read from the contact sheets):

- Floating, clipping or pink props; bare trunks or walls where the design asks for detail; wall holes; z-fighting.
- Scattered clutter; empty rooms; seats without a model.
- Wrong scale; inconsistent style next to the neighbouring room.
- Mood that does not read: night that looks like day, rain without drops or sheen, storm without a white-capped sea.
- Black or blown faces; ghosts that look solid or solids that look ghostly.

A room passes when all automated tests pass and a reviewer finds no human fail on its contact sheet. Known open items live in the runner's issue list and in `improvement/backlog.json`, not here.

## 9. How to run the checks

`python3 scripts/godot/visual_check.py --help`. The runner writes frames and contact sheets to an ignored output folder, plus `manifest.json` and a pass/fail table. Do not commit screenshots. Use at most 2 Godot processes at once; render sparingly.
