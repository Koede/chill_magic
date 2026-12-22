# Visual findings, first full run (22 Dec 2026)

From `scripts/godot/visual_check.py`: 78 areas (75 wings, Corvain, forest, residents' faces), cloud render (lavapipe, 800x450). 74 pass the automated tests; the rest are below with what a reviewer saw on the contact sheets. Nothing here is fixed yet unless it says so. Corvain storm, rain and beam visuals are another thread's work, so those notes are only observations.

## Automated fails
| Area | Flag | What it is |
| --- | --- | --- |
| entrance-hall | BLANK, BLACK (day:180) | In the `time_day` mood the hall is near black (mean luma 0.035) and turned toward the door wall the frame is empty. The same view in `rain` is warm and lit, so the day mood drops the lamps and nothing replaces them. Needs a day fill (window light or kept lamps). |
| tree-court | BLACK (night) | The court is almost black at night: the wall lanterns glow but light nothing, no moon fill. Add a cool moon ambient and make the lanterns light the bench. |
| east-hall | LOAD (hang) | The room hangs the software renderer (load prints, then no frame in 10 minutes; the old `--viewshots` tool hangs too). Logic passes (`--wingtest` 19/0). Marked KNOWN in the manifest; needs a look on Saturn with a GPU. |
| moonwell-pavilion | LOAD (first run only) | Killed for memory while another process ran; passes alone. Keep to 2 Godot processes. |

## Warnings (dim, not failing)
Dim views (mean luma under 0.07): deep-stacks (day, night, rain), entrance-hall (day, night), scriptorium (day, night, rain), and the night views of apiary-court, founders-court, fountain-court, orchard-court and washing-court. Courts at night should have a readable moon fill; the deep stacks and scriptorium are very dark in every mood.

## Moods a room does not have
dining-hall, entrance-hall, greenhouse, library (night) and elenwes-room, kitchen, potion-lab, study (night and rain) have no night or rain mood of their own, so the runner shows their own mood instead. Fine if intended; a room people visit in the rain should at least show the rain on its windows.

## Seen on the contact sheets (human)
- Corvain: day, night, rain and storm all read as different. Rain and storm look almost the same (the storm adds no visible white-capped sea or heavier rain from the pier). The pier at night is very dark (lamps give little pool on the boards or boat) and the sea at night is a flat black band. Rain roofs show a white speckle sheen that looks like noise at a distance. Day roofs read as bright green and pink scales; check against the "pearl-scale" intent.
- Forest: day, night (foxfire violet fog), rain and storm all distinct. Storm is the same as rain apart from fewer, longer streaks. Rain streaks are thin white lines of uneven length and look like debris rather than rain.
- Faces (first 4 of the sheets): eyes, brows and mouth present, skin lit evenly; mouths are very faint. No blank or missing faces among the residents checked by the automated test.

## Not covered yet
Per-room furniture and seat checks (use `--wingtest`), the bath scene and rooftops (separate scenes), and Corvain interiors. The runner takes 4 fixed views per room; add `sheets` entries to `docs/visual_manifest.json` for a closer look.
