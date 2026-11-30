# The circle room, in Godot

The circle room (`web/bedroom/playable.html`) as a Godot 4.7 project. Double-click `play.bat`, or open this folder in Godot and press F5. `play.bat` expects Godot in `_worktrees/godot-4.7.2`, beside this worktree.

| | |
|---|---|
| Walk | W A S D or arrows, Shift to hurry |
| Look | Mouse (Esc lets go of it, click takes it back) |
| Use | E, when a line shows at the bottom (desk, tea table, lanterns, ladder to the gallery) |
| Anything, anywhere | 1 desk, 2 tea table, 3 lanterns, 4 roof, 5 curtains, 6 ladder |
| Full screen | F11 |

Elenwë and Juniper keep their VRoid skeletons (`model/Elenwe.glb`, `model/Juniper.glb`, made by `node scripts/godot/export_folk.mjs <dir with node_modules/three@0.128.0>`; needs `playwright`; takes about 4 minutes). `scripts/room_folk.gd` lays small movements over the pose they hold when the room opens: breathing, head and eyes that follow you within 4.5 m, blinking, and a nod with a moving mouth when they speak. If the two files are missing the old still figures stay. 

Talk (E on them) works, with lines from the web room. Not ported: hearts, the bed, matches, weather and hour settings, the 3D headland. `EXPOSURE` and `BOUNCE` in `scripts/room.gd` set the brightness.

The model comes from `scripts/unity/export_server.py` (see `unity/CircleRoom/README.md`); copy `CircleRoom.glb` and `CircleRoom.json` into `model/` afterwards. To check the room: `godot --path . -- --test` walks about, works the furniture and saves pictures to `shots/`.

## The Lantern Bath

Open the seashell (E, on the den's wall at the east side of the room) to go to the bath; the pine hatch in the bath goes back, and Backspace does too.
In the bath: look and press E for the seats, basins, mirror, duck, shell, House Rules and Elenwë and Wynn; look at the tub steps to sit in. Four presses of E run the wash
(warm + hair, back + rinse, towel, tea); Q stands you up early. `-- --second=maren` swaps Maren in for Wynn.

People come from `scripts/godot/extract_folk.py`, their lines from `scripts/godot/extract_bath_lines.js`. Code: `scripts/bath.gd` (room), `folk.gd`, `bath_use.gd` (things you use),
`bath_wash.gd` (the ritual), `bath_water.gd` (water, lion, steam, foam, bubbles), `bath_sound.gd`.

## Movement, steam and bubbles

**Circle room.** The companions breathe, blink, watch you and fidget. Look at one and press **F** to ask her over (F again sends her home); **G** makes the nearest one wave. Now and then one takes a turn about the room. `scripts/circle_walk.gd` (Godot's AStarGrid2D over the floor plan; standing poses in `data/circle_poses.json`). Steam rises from the kettle, teapot and cups (`scripts/steam.gd`).

**Lantern Bath.** The wash is a recording of the web bath played back (`scripts/bath_take.gd`, `data/bath_take.json`, `model/LBTake.glb`): walking, arm reaches, pouring and scrubbing, the towel, your own body and linen, where your eyes go, lines and sound cues. Elenwe wears the web bath's swimsuit (`shaders/swimsuit.gdshader`). Wynn is tinted, never see-through, with solid shorts under the skirt: everyone in the bath wears opaque clothing (design bible section 20, row 42). With `-- --second=maren` there is no recording, and the plainer wash in `bath_wash.gd` runs.

**Making the data again:** `python scripts/godot/export_anim.py` (instructions at the top of the file), then `python scripts/godot/extract_folk.py wynn maren elenwe player`.

**Checks:** `godot --path . -- --test` and `godot --path . res://scenes/bath.tscn -- --bathtest`. Both save pictures to `shots/` and measure that sound is playing.

Not done: the mirror wipe, the pipe, the extra "splash her" offers during the wash, the kettle's steam wren, the turning shelf in the circle room. `data/circle_poses.json` was saved from the browser by hand.
