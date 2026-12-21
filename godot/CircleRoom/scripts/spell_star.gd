extends RefCounted
## Wish-star (Stella, go): a little star leaves your hand, crosses the ceiling in one long streak with a trail of sparks and
## is gone in a soft burst. It does nothing but be beautiful, and it never lands anywhere you can find.

const Fx := preload("res://scripts/spell_fx.gd")

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var col := Color(1.0, 0.95, 0.7)
	var fwd := -cam.global_basis.z
	var side := cam.global_basis.x
	var up := Vector3(0, 0.9, 0)
	var a := cam.global_position + fwd * 0.8 - side * 1.4 + Vector3(0, 0.7, 0) + up * 0.0
	var b := cam.global_position + fwd * 2.6 + side * 1.6 + up
	Fx.bead(room, Fx.hand(cam), a, col, func():
		if not is_instance_valid(room):
			return
		Fx.bead(room, a, b, col, func():
			if not is_instance_valid(room):
				return
			var burst := Fx.motes(col, 30, 1.2, 0.05, true)
			room.add_child(burst)
			burst.global_position = b
			burst.finished.connect(burst.queue_free)
			room.say("A little star crosses the ceiling, and is gone.", 4.0), 1.1, true), 0.3)
	preload("res://scripts/journal.gd").add(room, str(room.data.id), "spell:wishstar", str(preload("res://scripts/spells.gd").defs().wishstar.journal), "magic")
	return {"hit": b, "found": true}
