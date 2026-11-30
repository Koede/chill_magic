extends Node3D
## The overgrown garden's weather and pond (web/courtyards/garden.js, court-kit.js): rain that falls round you in the
## rain moods, and a crumb for the moonkoi while you kneel. The sky itself is shaders/wing_sky.gdshader.

const HEAVY := {"rain_drizzle": 0.34, "rain_steady": 0.7, "rain_storm": 1.0}

var room: Node3D
var kneel := -1
var crumb := -1
var rain := CPUParticles3D.new()

func setup(r: Node3D) -> void:
	room = r
	for i in room.data.ix.size():
		var label: String = room.data.ix[i].label
		if label == "Kneel by the pond":
			kneel = i
		elif label == "Scatter a crumb":
			crumb = i
	rain.emitting = false
	rain.amount = 1800
	rain.lifetime = 0.8
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(11, 0.2, 11)
	rain.direction = Vector3(-0.08, -1, 0)
	rain.spread = 1.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 11.0
	rain.initial_velocity_max = 14.0
	rain.particle_flag_align_y = true
	var streak := QuadMesh.new()
	streak.size = Vector2(0.008, 0.38)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.74, 0.8, 0.9, 0.32)
	streak.material = m
	rain.mesh = streak
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func mood(id: String) -> void:
	var heavy: float = HEAVY.get(id, 0.0)
	rain.emitting = heavy > 0.0
	rain.visible = heavy > 0.0
	if heavy > 0.0:
		rain.amount = int(2600 * heavy)

## E while kneeling: share the crumb the room has just offered
func seated_use() -> bool:
	if room.player.seat.get("i", -1) == kneel and crumb >= 0 and room.enabled[crumb] and not room.log_events.any(func(e): return e.get("text", "").begins_with("Rainbow")):
		room.use(crumb)
		return true
	return false

func _process(_dt: float) -> void:
	rain.global_position = room.player.global_position + Vector3(0, 5.5, 0)

func check(t: Node) -> void:
	var me = room.player
	room.set_mood(2)
	t.ok("the pond can be knelt at", t.find_spot(kneel))
	await t.frames(2)
	await t.tap(KEY_E)
	await t.wait(2.0)
	t.ok("you kneel by the pond", not me.seat.is_empty() and me.position.y < 1.1, me.position)
	await t.shot("kneel")
	await t.tap(KEY_E)
	await t.wait(1.0)
	t.ok("E shares a crumb while kneeling", not me.seat.is_empty() and room.toast.text.contains("colour"), room.toast.text)
	await t.shot("crumb")
	await t.tap(KEY_E)
	await t.wait(1.0)
	t.ok("E again gets up", me.seat.is_empty() and me.cell(me.pos.x, me.pos.y, 0))
	var id := -1
	for i in room.data.moods.size():
		if room.data.moods[i].id == "rain_storm":
			id = i
	room.set_mood(id)
	await t.wait(1.5)
	t.ok("the storm brings rain", rain.emitting)
	await t.shot("storm")
	room.set_mood(2)
