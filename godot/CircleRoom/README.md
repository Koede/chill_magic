# The circle room, in Godot

The circle room (`web/bedroom/playable.html`) as a Godot 4.7 project. Double-click `play.bat`, or open this folder in Godot and press F5. `play.bat` expects Godot in `_worktrees/godot-4.7.2`, beside this worktree.

| | |
|---|---|
| Walk | W A S D or arrows, Shift to hurry |
| Look | Mouse (Esc lets go of it, click takes it back) |
| Use | E, when a line shows at the bottom (desk, tea table, lanterns, ladder to the gallery) |
| Anything, anywhere | 1 desk, 2 tea table, 3 lanterns, 4 roof, 5 curtains, 6 ladder |
| Full screen | F11 |

Elenwë and Juniper keep their VRoid skeletons (`model/Elenwe.glb`, `model/Juniper.glb`, made by `node scripts/godot/export_folk.mjs <dir with node_modules/three@0.128.0>`; needs `playwright`; takes about 4 minutes). `scripts/room_folk.gd` lays small movements over the pose they hold when the room opens: breathing, head and eyes that follow you within 4.5 m, blinking, and a nod with a moving mouth when they speak. If the two files are missing the old still figures stay. Seen only in a software-rendered screenshot so far, not played on a real GPU. The chest turns toward you and she leans in a little while speaking (unseen on a real GPU). Every 25 to 60 seconds each of them also stands up, walks to a free spot in the room, lingers, walks back and sits (Juniper kneels) again; the walk is aimed from the skeleton in code, not played from clips, and the two stop for you and for a word. Checked headless (feet near the floor, back on the seat); the look of the stand-up, the foot sliding and the chair clearance are unseen on a real GPU. No arm gestures yet.

Talk (E on them) works, with lines from the web room. Not ported: hearts, the bed, matches, weather and hour settings, the 3D headland. `EXPOSURE` and `BOUNCE` in `scripts/room.gd` set the brightness.

The model comes from `scripts/unity/export_server.py` (see `unity/CircleRoom/README.md`); copy `CircleRoom.glb` and `CircleRoom.json` into `model/` afterwards. Then run `python3 scripts/godot/slim_glb.py godot/CircleRoom/model/CircleRoom.glb` (downscales textures over 1024 px, re-encodes JPEGs at q80, turns fully opaque PNGs into JPEGs; keeps the file under GitHub's 50 MB advice). Godot extracts the textures next to each `.glb` when it imports them; those `*_N.jpg/png` files are git-ignored and come back with `godot --headless --import`. To check the room: `godot --path . -- --test` walks about, works the furniture and saves pictures to `shots/`.

## The Lantern Bath

Open the seashell (E, on the den's wall at the east side of the room) to go to the bath; the pine hatch in the bath goes back, and Backspace does too.
In the bath: look and press E for the seats, basins, mirror, duck, shell, House Rules and Elenwë and Wynn; look at the tub steps to sit in. Four presses of E run the wash
(warm + hair, back + rinse, towel, tea); Q stands you up early. `-- --second=maren` swaps Maren in for Wynn.

People come from `scripts/godot/extract_folk.py`, their lines from `scripts/godot/extract_bath_lines.js`. Code: `scripts/bath.gd` (room), `folk.gd`, `bath_use.gd` (things you use),
`bath_wash.gd` (the ritual), `bath_water.gd` (water, lion, steam, foam, bubbles), `bath_sound.gd`.

Your own body (`scripts/bath_body.gd`, `model/folk/player-body.glb` from `extract_folk.py player`) shows in the tub and while you wipe the mirror, never on the settee or while you smoke.
The mirror (`scripts/bath_mirror.gd`): E on it steps you up, your hand draws a figure eight through the fog, and the cleared glass shows the room from a mirrored eye (a small SubViewport); the fog creeps back.
The pipe (`scripts/bath_pipe.gd`): after the tea, E asks for the pipe. A D choose a plant, E take it (a second one blends), Space or the second pick closes the grinder, hold E to grind, E E for pinches, E E E to press, E to take a match and E to strike, hold E to light, then hold E to draw and let go to breathe out
(deep breath: the plant's shape; quick: a ring; far too long: a cough). T passes it to Elenwë, who coughs every time (not on cloudmint). Q or Backspace sets it down. Built in code, no sound or scans yet.
Check: `godot --headless --path . scenes/bath.tscn -- --bath-test` (state and bone positions only).

Not done: poses and arm IK for the attendants (they walk and stand, face you, and speak), the towel and teapot props moving, the basin splash and tea-cup poses for your body, the turning shelf in the circle room, the pipe's sound and Poly Haven plant scans.
Seen only headless so far (no GPU here): the body's pose and scale, the mirror reflection, the smoke look, and the pipe tray position all need an eye on a real GPU. None of the bath has been seen running: check facing (`FACE_FLIP` in `bath.gd`), the hair joining the skeleton, water, bubbles and sound levels.
