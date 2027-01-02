extends RefCounted
## Gust: a curl of wind goes round the room. Every candle and lamp bows (dips) and stands up again, the windows rattle,
## and in the Entrance Hall the great doors knock. It puts nothing out; it only reminds the flames that the sky is real.

const Fx := preload("res://scripts/spell_fx.gd")
const COL := Color(0.62, 0.84, 1.0)

## the air is pushed (you see it only by what it bends), then long thin streamers go once round the room about you, high
## and low, carrying a few lit motes, and come apart
static func _curl(room: Node3D, eye: Vector3, at: Vector3, head: float) -> void:
	Fx.air(room, at, 1.9, 0.9, 0.012)
	for k in 6:
		var r := randf_range(1.5, 2.3)
		var y := randf_range(-0.9, 0.55)
		var late := k * 0.05
		var start := head + randf_range(-0.35, 0.35)
		var fast := randf_range(4.4, 5.6)
		var wave := randf() * TAU
		var way := func(s: float) -> Vector3:
			var t := maxf(0.0, s - late)
			var a := start + t * fast
			var rr := lerpf(at.distance_to(eye) * 0.9, r, smoothstep(0.0, 0.5, t))
			return eye + Vector3(cos(a) * rr, y * smoothstep(0.0, 0.4, t) + 0.12 * sin(a * 2.0 + wave), sin(a) * rr)
		Fx.Ribbon.run(room, way, 1.35 + late, COL, randf_range(0.01, 0.026), 0.55, 0.3)
		if k < 3:
			var p := Fx.motes(COL, 24, 0.9, 0.05)
			p.scale_amount_max = 0.8
			room.add_child(p)
			p.global_position = way.call(0.0)
			var tw := p.create_tween()
			tw.tween_method(func(s: float): p.global_position = way.call(s), 0.0, 1.35, 1.35)
			tw.tween_callback(func(): p.emitting = false)
			tw.tween_interval(1.0)
			tw.tween_callback(p.queue_free)

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var hand := Fx.hand(cam)
	var fwd := -cam.global_basis.z
	var eye := cam.global_position
	var head := atan2(fwd.z, fwd.x)
	var burst := Fx.reach(cam, hand + fwd * 2.2 + Vector3(0, 0.1, 0), 0.4)
	Fx.bead(room, hand, burst, COL, func():
		if not is_instance_valid(room):
			return
		_curl(room, eye, burst, head)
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
