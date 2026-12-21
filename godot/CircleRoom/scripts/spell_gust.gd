extends RefCounted
## Gust: a curl of wind goes round the room. Every candle and lamp bows (dips) and stands up again, the windows rattle,
## and in the Entrance Hall the great doors knock. It puts nothing out; it only reminds the flames that the sky is real.

const Fx := preload("res://scripts/spell_fx.gd")
static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var hand := Fx.hand(cam)
	var fwd := -cam.global_basis.z
	Fx.bead(room, hand, hand + fwd * 2.2 + Vector3(0, 0.1, 0), Color(0.8, 0.92, 1.0), func():
		if not is_instance_valid(room):
			return
		room.sfx("../window_rattle_gust", 0, -12.0, randf_range(0.9, 1.05))
		var lean := preload("res://scripts/gust_lean.gd").new()
		lean.name = "GustLean"
		for l in room.lights.values():
			if l is OmniLight3D and is_instance_valid(l) and l.visible and l.omni_range < 9.0:
				lean.lamps.append(l)
		var old = room.get_node_or_null("GustLean")
		if old != null:
			old.queue_free()
		room.add_child(lean))
	preload("res://scripts/journal.gd").add(room, str(room.data.id), "spell:gust", str(preload("res://scripts/spells.gd").defs().gust.journal), "magic")
	return {"hit": null, "found": true}
