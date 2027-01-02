extends RefCounted
## Wish-star (Stella, go): a little star leaves your hand, crosses the ceiling in one long streak with a trail of sparks and
## is gone in a soft burst. It does nothing but be beautiful, and it never lands anywhere you can find.

const Fx := preload("res://scripts/spell_fx.gd")

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var col := Color(1.0, 0.86, 0.5)
	var fwd := -cam.global_basis.z
	var side := cam.global_basis.x
	var up := Vector3(0, 0.9, 0)
	var a := cam.global_position + fwd * 0.8 - side * 1.4 + Vector3(0, 0.7, 0) + up * 0.0
	var b := Fx.reach(cam, cam.global_position + fwd * 2.6 + side * 1.3 + up)
	Fx.bead(room, Fx.hand(cam), a, col, func():
		if not is_instance_valid(room):
			return
		Fx.bead(room, a, b, col, func():
			if not is_instance_valid(room):
				return
			# it breaks as a firework would in a quiet film: a white blink, long threads that droop, and slow glitter
			Fx.flash(room, b, col, 1.8, 6.0, 0.05, 1.3)
			Fx.burst(room, b, col, 46, 2.2, 0.03, 0.9, -0.3)
			Fx.burst(room, b, Color(0.6, 0.75, 1.0), 24, 2.8, 0.05, 0.5, -0.12)
			for k in 9:
				var d := Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1)).normalized() * randf_range(0.3, 0.6)
				Fx.Ribbon.run(room, func(s: float) -> Vector3: return b + d * (1.0 - exp(-s * 4.0)) + Vector3(0, -0.28 * s * s, 0), 0.9, col, 0.009, 0.45)
			room.say("A little star crosses the ceiling, and is gone.", 4.0), 1.1, true), 0.3)
	preload("res://scripts/journal.gd").add(room, str(room.data.id), "spell:wishstar", str(preload("res://scripts/spells.gd").defs().wishstar.journal), "magic")
	return {"hit": b, "found": true}
