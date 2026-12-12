extends "res://scripts/room_shell.gd"
## The Bindery: rubble to shoulder height under limewash, flagged floor, oak beams across, the two arched doors left to the door builder.
func setup(r: Node3D) -> void:
	if Slot.has(self, "--nobinderydress"):
		return
	cfg = {"L": 7.0, "W": 5.0, "H": 3.2, "plaster": Color("cdbf9e"), "ceiling": Color("c8bc9c"), "dado": "stone", "dado_top": 1.1, "dado_tint": Color("968c7c"),
		"floor": "flags", "beams": [["z", 1.7], ["z", 3.5], ["z", 5.3]], "lamp_scale": 2.0, "seed": 53, "trim": false,
		"holes": {"w": [[1.65, 3.35, 0.0, 2.75, false]], "e": [[1.45, 3.15, 0.0, 2.75, false]]}}
	build_shell(r)
	finish_shell()
