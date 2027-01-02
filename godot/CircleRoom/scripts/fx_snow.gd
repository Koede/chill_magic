extends GPUParticles3D
## Falling snow for every open place: flakes that rock down round you, lit by the lamps, and lie a moment where they land.
## `emitting` and `amount_ratio` as any emitter. What is overhead comes from a height field, as the rain's does.

const Rain := preload("res://scripts/fx_rain.gd")
const TOP := 7.0
var field: GPUParticlesCollisionHeightField3D

func _init(flakes := 3200, spread := 13.0) -> void:
	name = "Snowfall"
	top_level = true
	emitting = false
	amount = flakes
	lifetime = 11.0
	preprocess = 9.0
	local_coords = false
	collision_base_size = 0.01
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-22, -20, -22), Vector3(44, 26, 44))
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/snow_fall.gdshader")
	pm.set_shader_parameter("box", Vector3(spread, 7.0, spread))
	process_material = pm
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/snow_flake.gdshader")
	q.material = m
	draw_pass_1 = q
	if Rain.full():
		field = GPUParticlesCollisionHeightField3D.new()
		field.size = Vector3(34, 24, 34)
		field.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
		field.top_level = true
		field.visible = false
		add_child(field)

func _process(_dt: float) -> void:
	if field != null and field.visible != emitting:
		field.visible = emitting
	var cam := get_viewport().get_camera_3d()
	if cam == null or not emitting:
		return
	global_position = cam.global_position + Vector3(0, TOP, 0)
	if field != null:
		var mid := cam.global_position + Vector3(0, TOP - 11.0, 0)
		if field.global_position.distance_to(mid) > Rain.STEP or not field.has_meta("laid"):
			field.set_meta("laid", true)
			field.global_position = mid.snapped(Vector3.ONE * 0.5)
