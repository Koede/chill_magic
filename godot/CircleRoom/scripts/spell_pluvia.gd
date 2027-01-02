extends RefCounted
## Pluvia, come: the rain answers. If the castle's sky is dry, it begins to rain; if it is raining, it eases off. It is the
## castle's one sky (weather.gd), so it holds through every door; a room with a window or a pane shows it at once and the
## others have it when you next look out.

const Weather := preload("res://scripts/weather.gd")
const Fx := preload("res://scripts/spell_fx.gd")
const WET := ["drizzle", "rain", "storm"]

const COL := Color(0.3, 0.6, 1.0)

## the spark strikes the air as a drop strikes a pond: rings run out over nothing, and drops of light fall from them (or,
## when the rain is being let go, rise back into them). Each that lands leaves its own small ring
static func _rings(room: Node3D, at: Vector3, foot: float, rain: bool) -> void:
	Fx.ring(room, at, COL, 1.5, 1.7, true, 3, 0.9)
	Fx.flash(room, at, COL, 0.9, 4.5, 0.15, 1.5)
	var drops := Fx.motes(COL, 80, 1.0, 0.9)
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(1.0, 0.02, 1.0)
	drops.spread = 0.0
	drops.damping_min = 0.0
	drops.damping_max = 0.0
	drops.initial_velocity_min = 0.1
	drops.initial_velocity_max = 0.5
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.1
	drops.direction = Vector3.DOWN if rain else Vector3.UP
	var high := maxf(0.5, at.y - foot)
	drops.gravity = Vector3(0, (-2.0 if rain else 2.0) * high / 1.1, 0)
	(drops.mesh.material as ShaderMaterial).set_shader_parameter("stretch", 5.0)
	(drops.mesh.material as ShaderMaterial).set_shader_parameter("glint", 0.0)
	room.add_child(drops)
	drops.global_position = at if rain else Vector3(at.x, foot + 0.05, at.z)
	var tw := drops.create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func(): drops.emitting = false)
	tw.tween_interval(1.3)
	tw.tween_callback(drops.queue_free)
	if rain:
		for k in 9:
			tw = room.create_tween()
			tw.tween_interval(0.8 + k * 0.13 + randf() * 0.1)
			var p := Vector3(at.x + randf_range(-1, 1), foot + 0.03, at.z + randf_range(-1, 1))
			tw.tween_callback(func(): Fx.ring(room, p, COL, randf_range(0.1, 0.2), 0.6, true, 2, 0.6))

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var now := Weather.kind(room)
	var rain := not now in WET
	var hand := Fx.hand(cam)
	var ahead := -cam.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var up := Fx.reach(cam, cam.global_position + Vector3(0, 0.6, 0) + ahead * 2.3)
	var foot := cam.global_position.y - 1.5
	Fx.bead(room, hand, up, COL, func():
		if not is_instance_valid(room):
			return
		_rings(room, up, foot, rain)
		Weather.set_kind(room, "rain" if rain else "clear")
		room.say("Somewhere above the castle, the rain begins." if rain else "The rain thins, and the sky lets go of it.", 3.0))
	var Journal = preload("res://scripts/journal.gd")
	Journal.add(room, str(room.data.id), "spell:pluvia", str(preload("res://scripts/spells.gd").defs().pluvia.journal), "magic")
	return {"hit": up, "found": true, "rain": rain}
