# The circle room, in Godot

The circle room (`web/bedroom/playable.html`) as a Godot 4.7 project. Double-click `play.bat`, or open this folder in Godot and press F5. `play.bat` expects Godot in `_worktrees/godot-4.7.2`, beside this worktree.

| | |
|---|---|
| Walk | W A S D or arrows, Shift to hurry |
| Look | Mouse (Esc lets go of it, click takes it back) |
| Use | E, when a line shows at the bottom (desk, tea table, lanterns, ladder to the gallery) |
| Anything, anywhere | 1 desk, 2 tea table, 3 lanterns, 4 roof, 5 curtains, 6 ladder |
| Full screen | F11 |

Elenwë and Juniper keep their VRoid skeletons (`model/Elenwe.glb`, `model/Juniper.glb`, made by `node scripts/godot/export_folk.mjs <dir with node_modules/three@0.128.0>`; needs `playwright`; takes about 4 minutes). `scripts/folk.gd` lays small movements over the pose they hold when the room opens: breathing, head and eyes that follow you within 4.5 m, blinking, and a nod with a moving mouth when they speak. If the two files are missing the old still figures stay. Seen only in a software-rendered screenshot so far, not played on a real GPU. No walking, sitting down or arm gestures yet.

Talk (E on them) works, with lines from the web room. Not ported: hearts, the bed, matches, weather and hour settings, the 3D headland, the way to the bath, steam. `EXPOSURE` and `BOUNCE` in `scripts/room.gd` set the brightness.

The model comes from `scripts/unity/export_server.py` (see `unity/CircleRoom/README.md`); copy `CircleRoom.glb` and `CircleRoom.json` into `model/` afterwards. To check the room: `godot --path . -- --test` walks about, works the furniture and saves pictures to `shots/`.
