extends "res://scripts/room_shell.gd"
## The Infirmary: white-tiled to shoulder height, scrubbed boards, beams, tall windows over the beds.
func setup(r: Node3D) -> void:
	if Slot.has(self, "--noinfirmarydress"):
		return
	cfg = {"L": 8.0, "W": 5.5, "H": 3.2, "plaster": Color("e8dfc8"), "ceiling": Color("e8e0cc"), "dado": "tiles", "dado_top": 1.5, "dado_tint": Color("e4ebe6"),
		"floor": "boards", "floor_tint": Color("cfc0a2"), "beams": [["x", 1.8], ["x", 3.7]], "day": 3.2, "lamp_scale": 2.0, "seed": 47,
		"holes": {"s": [[0.6, 1.6, 0.0, 2.1, false]], "n": [[1.4, 2.2, 1.35, 2.55, true], [3.8, 4.6, 1.35, 2.55, true], [6.2, 7.0, 1.35, 2.55, true]]},
		"kill": [[1.2, 1.1, 0.0, 2.4, 2.7, 0.3], [3.6, 1.1, 0.0, 4.8, 2.7, 0.3], [6.0, 1.1, 0.0, 7.2, 2.7, 0.3]]}
	build_shell(r)
	finish_shell()
