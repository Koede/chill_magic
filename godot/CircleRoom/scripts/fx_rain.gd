extends GPUParticles3D
## The rain for every open place (the courts, the rooftops, the forest, Corvain): drops that fall round you and stop where
## they meet a roof, a branch or the ground, a splash where each one lands, and, in the open, veils of far rain between you
## and the hills. Use it as any emitter: `emitting` turns it on, `amount_ratio` is how hard it rains (0 to 1).
##
## What is overhead comes from one height field laid round you, looked at again only when you have walked a few metres, so
## it is dry under an arch or a bough without a wall having to be told about it. The web build's renderer has neither the
## height field nor the splashes: there the rain simply falls.

const TOP := 9.0            # how far over your eyes a drop begins
const FIELD := Vector3(34, 26, 34)
const STEP := 4.0           # walk this far and the height field looks again

var open := false           # out in the open: the far veils too
var wind := Vector2(1.6, 0.5)
var field: GPUParticlesCollisionHeightField3D
var splash: GPUParticles3D
var veil: MeshInstance3D
var _k := 0.0
var _veil_m: ShaderMaterial
static var _grey_tint := Color(0.6, 0.66, 0.74)

func _init(in_the_open := false, drops := 5200, blown := Vector2(1.6, 0.5)) -> void:
	open = in_the_open
	wind = blown
	name = "Rain"
	top_level = true
	emitting = false
	amount = drops
	lifetime = 1.25
	local_coords = false
	collision_base_size = 0.01
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-20, -24, -20), Vector3(40, 30, 40))
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/rain_fall.gdshader")
	pm.set_shader_parameter("wind", wind)
	process_material = pm
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rain_streak.gdshader")
	q.material = m
	draw_pass_1 = q
	if full():
		_ground()
	if open:
		_veil()

## the full renderer, with height fields and splashes (not the browser's)
static func full() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"

func _ground() -> void:
	field = GPUParticlesCollisionHeightField3D.new()
	field.size = FIELD
	field.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	field.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	field.top_level = true
	field.visible = false
	add_child(field)
	splash = GPUParticles3D.new()
	splash.name = "Splashes"
	splash.top_level = true
	splash.amount = 2400
	splash.lifetime = 0.32
	splash.local_coords = false
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash.visibility_aabb = AABB(Vector3(-20, -30, -20), Vector3(40, 60, 40))
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/rain_splash_move.gdshader")
	splash.process_material = pm
	splash.draw_pass_1 = _splash_mesh()
	add_child(splash)
	sub_emitter = NodePath("Splashes")

static func _splash_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in [0.0, 1.0]:
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(c)
			st.set_uv2(Vector2(part, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(c.x - 0.5, part * 0.1, c.y - 0.5) * 0.1)
	var mesh := st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rain_splash.gdshader")
	mesh.surface_set_material(0, m)
	return mesh

func _veil() -> void:
	_veil_m = ShaderMaterial.new()
	_veil_m.shader = load("res://shaders/rain_veil.gdshader")
	_veil_m.set_shader_parameter("wind", wind)
	_veil_m.render_priority = 10
	veil = MeshInstance3D.new()
	veil.name = "Veil"
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 4.0
	veil.mesh = b
	veil.material_override = _veil_m
	veil.top_level = true
	veil.visible = false
	veil.extra_cull_margin = 50.0
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)

## the colour the far rain takes: the sky's own at the horizon
func tint(c: Color) -> void:
	if _veil_m != null:
		_veil_m.set_shader_parameter("tint", c)

func _process(dt: float) -> void:
	_k = move_toward(_k, amount_ratio if emitting else 0.0, dt * 0.8)
	var on := _k > 0.01
	if field != null and field.visible != on:
		field.visible = on
	if veil != null:
		veil.visible = on
	var cam := get_viewport().get_camera_3d()
	if cam == null or not (on or emitting):
		return
	var eye := cam.global_position
	global_position = eye + Vector3(0, TOP, 0)
	if splash != null:
		splash.global_position = eye
		var mid := eye + Vector3(0, TOP - FIELD.y * 0.5, 0)
		if field.global_position.distance_to(mid) > STEP or not field.has_meta("laid"):
			field.set_meta("laid", true)
			field.global_position = mid.snapped(Vector3.ONE * 0.5)
	if veil != null:
		veil.global_position = eye
		_veil_m.set_shader_parameter("amount", smoothstep(0.05, 1.0, _k))
