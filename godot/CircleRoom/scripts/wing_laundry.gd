extends "res://scripts/room_shell.gd"
## The Laundry: tiled to shoulder height, flagged floor, joists, two high windows, a real washing line with sheets on it.
func setup(r: Node3D) -> void:
	if Slot.has(self, "--nolaundrydress"):
		return
	cfg = {"L": 6.0, "W": 5.0, "H": 3.0, "plaster": Color("e0d6bc"), "ceiling": Color("e4dcc8"), "dado": "panel", "dado_top": 1.35, "dado_tint": Color("7f9a8a"),
		"floor": "flags", "beams": [["x", 1.5], ["x", 3.5]], "day": 3.0, "lamp_scale": 2.2, "seed": 31,
		"holes": {"s": [[0.6, 1.6, 0.0, 2.1, false]], "n": [[2.7, 3.7, 1.45, 2.45, true]], "w": [[2.0, 3.0, 1.2, 2.4, true]]},
		"kill": [[2.4, 1.8, 1.5, 3.9, 2.6, 2.3], [2.4, 0.9, 0.0, 4.0, 2.6, 0.3], [0.0, 1.0, 1.7, 0.4, 2.5, 3.3], [0.9, 2.3, 3.0, 5.1, 2.45, 3.4]], "kill_names": ["sheet"]}
	build_shell(r)
	_line()
	finish_shell()

## a washing line across the room with sheets, towels and a shirt on it, each a real folded cloth pegged along its top edge
func _line() -> void:
	var y := 2.62
	var z := 3.18
	var rope := Kit.flat(Color("b8a888"), 0.9)
	var ropes: Array = []
	var x0 := 0.7
	var x1 := 5.3
	rod(rope, Vector3(x0, y + 0.02, z), Vector3(x1, y + 0.02, z), 0.008, 6)
	span(oak_dark, Vector3(x0 - 0.06, y - 0.02, z - 0.03), Vector3(x0 + 0.02, y + 0.06, z + 0.03), 0.004)
	span(oak_dark, Vector3(x1 - 0.02, y - 0.02, z - 0.03), Vector3(x1 + 0.06, y + 0.06, z + 0.03), 0.004)
	var tints := [Color("f0ebe0"), Color("d6e0ea"), Color("efe6d2"), Color("e8d8d8"), Color("e0e6dc")]
	var xs := [0.95, 1.95, 2.95, 3.85, 4.6]
	var wd := [0.8, 0.85, 0.75, 0.6, 0.55]
	var dp := [0.68, 0.7, 0.6, 0.5, 0.66]      # hung high: the clear height under them is a head's
	for i in xs.size():
		var m := Kit.pbr("linen", tints[i], 0.8, 0.6, 0.0, 0.95).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth(m, Vector3(xs[i], y, z), Vector3(xs[i] + wd[i], y, z), dp[i], 2.0 + i % 2, 0.03)
		for px in [xs[i] + 0.06, xs[i] + wd[i] - 0.06]:
			span(oak, Vector3(px - 0.012, y - 0.03, z - 0.012), Vector3(px + 0.012, y + 0.03, z + 0.012), 0.002)      # pegs
