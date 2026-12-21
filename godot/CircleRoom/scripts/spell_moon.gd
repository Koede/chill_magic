extends RefCounted
## Moonlight (Luna, still): the room goes silver for a while, a cool soft light from nowhere in particular and a few
## slow motes in it, as if the moon were at the window. It fades on its own. It does not turn the day to night; it is
## only a mood, and it can be drawn again to renew it.

const Fx := preload("res://scripts/spell_fx.gd")
const HOLD := 12.0

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var col := Color(0.75, 0.85, 1.0)
	var at := cam.global_position + (-cam.global_basis.z) * 1.2 + Vector3(0, 1.0, 0)
	Fx.bead(room, Fx.hand(cam), at, col, func():
		if not is_instance_valid(room):
			return
		var old = room.get_node_or_null("Moonlight")
		if old != null:
			old.queue_free()
		var root := Node3D.new()
		root.name = "Moonlight"
		room.add_child(root)
		root.global_position = at
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 0.0
		l.omni_range = 8.0
		l.omni_attenuation = 0.8
		l.shadow_enabled = false
		root.add_child(l)
		root.add_child(Fx.motes(Color(0.8, 0.9, 1.0), 40, 4.0, 1.6))
		var tw := room.create_tween()
		tw.tween_property(l, "light_energy", 1.6, 1.2).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(HOLD)
		tw.tween_property(l, "light_energy", 0.0, 3.0).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(root.queue_free)
		room.say("The room goes silver, as if the moon were at the window.", 4.0), 0.6)
	preload("res://scripts/journal.gd").add(room, str(room.data.id), "spell:moonlight", str(preload("res://scripts/spells.gd").defs().moonlight.journal), "magic")
	return {"hit": at, "found": true}
