# Visual findings, first full run (22 Dec 2026)

From `scripts/godot/visual_check.py`: 78 areas (75 wings, Corvain, forest, residents' faces), cloud render (lavapipe, 800x450). 74 pass the automated tests; the rest are below with what a reviewer saw on the contact sheets. **Fixed 23 Dec 2026** (items marked FIXED below); re-render with `visual_check.py --only` to confirm. Corvain storm, rain and beam visuals are another thread's work, so those notes are only observations.

## Automated fails
| Area | Flag | What it is |
| --- | --- | --- |
| entrance-hall | FIXED: BLANK, BLACK (day:180) | In the `time_day` mood the hall is near black (mean luma 0.035) and turned toward the door wall the frame is empty. The same view in `rain` is warm and lit, so the day mood drops the lamps and nothing replaces them. Fix: `wing_entrance_hall.gd` gives the day, dawn and gold moods a warm daylight ambient fill and keeps the lamps at 0.7. |
| tree-court | FIXED: BLACK (night) | The court is almost black at night: the wall lanterns glow but light nothing, no moon fill. Fix: every maze court's night moods get a cool moon key and blue sky fill (`MOON_FILL` in `make_maze_rooms.py`; Moonwell keeps its own). |
| east-hall | FIXED: LOAD (hang) | The room hangs the software renderer (load prints, then no frame in 10 minutes; the old `--viewshots` tool hangs too). Logic passes (`--wingtest` 19/0). It no longer reproduces on current main (all four views in 65 s). KNOWN removed; the runner now retries a hung launch once. |
| moonwell-pavilion | LOAD (first run only) | Killed for memory while another process ran; passes alone. Keep to 2 Godot processes. |

## Warnings (dim, not failing): FIXED
Dim views (mean luma under 0.07): deep-stacks (day, night, rain), entrance-hall (day, night), scriptorium (day, night, rain), and the night views of apiary-court, founders-court, fountain-court, orchard-court and washing-court. Fix: court moon fill as above; deep stacks and scriptorium get `hemi` and `lamp_scale` in `phase_rooms.py`. No DIM warnings remain on the re-run.

## Moods a room does not have
dining-hall, entrance-hall, greenhouse, library (night) and elenwes-room, kitchen, potion-lab, study (night and rain) have no night or rain mood of their own, so the runner shows their own mood instead. Fine if intended; a room people visit in the rain should at least show the rain on its windows.

## Seen on the contact sheets (human)
- Corvain (FIXED: storm now has its own `storm` level: white-capped, rougher, greener sea, while steady rain keeps a light chop; at night the sea has a moonlit glint and a lifted blue, the moon key and sky fill are stronger and the jelly-lamp lights are brighter with a wider reach): day, night, rain and storm all read as different. (Was: rain and storm almost the same; pier and sea at night nearly black.) Rain roofs show a white speckle sheen that looks like noise at a distance. Day roofs read as bright green and pink scales; check against the "pearl-scale" intent.
- Forest: day, night (foxfire violet fog), rain and storm all distinct. Storm is the same as rain apart from fewer, longer streaks. Rain streaks are thin white lines of uneven length and look like debris rather than rain.
- Faces (first 4 of the sheets): eyes, brows and mouth present, skin lit evenly; mouths are very faint. No blank or missing faces among the residents checked by the automated test.

## Not covered yet
Per-room furniture and seat checks (use `--wingtest`), the bath scene and rooftops (separate scenes), and Corvain interiors. The runner takes 4 fixed views per room; add `sheets` entries to `docs/visual_manifest.json` for a closer look.

## Motion pass, castle rooms A to F (25 Dec 2026)
`python3 scripts/godot/motion_check.py --rooms <ids>` turns round in a few places of each room and paints flicker (cyan) and depth fighting (magenta) on a contact sheet. Its flags also fire on mortar lines, rain, flames and people moving, so read the sheet.
- FIXED: attic and bindery washed to flat cream; copyists' chute and dungeon archive nearly black; the cove lamp's glass ring ran straight across eye height; the boathouse sea was a flat teal sheet.
- Open: rooms with no moods never have their kit's exposure applied (they all render at 1.0). East Hall times out in the software renderer. Walk audit: you can stand a few centimetres into wall seats and rails (bell gallery, cloister walk).
