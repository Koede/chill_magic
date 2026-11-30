class_name BathWater
extends Node3D
## Water look for the bath: the exported flat blue is replaced by a shader, the lion pours into the tub, steam hangs over it,
## drifting iridescent bubbles rise from the water and Wynn carries her cloud of rainbow bubbles. Geometry numbers come from
## web/bathhouse/lb-water.js (Y, the tub opening, LMOUTH, LIMPACT). The bath calls pour(on), steam(level), foam(level), splash(x, z).

const WATER_Y := -0.12
const TUB_MIN := Vector3(2.0, WATER_Y, 1.3)
const TUB_MAX := Vector3(4.4, WATER_Y, 4.5)
const LMOUTH := Vector3(3.20, 0.28, 4.38)
const LIMPACT := Vector3(3.20, WATER_Y, 4.16)

var water_mat: ShaderMaterial
var stream: MeshInstance3D
var stream_on := false
var splash_p: GPUParticles3D
var steam_p: GPUParticles3D
var foam_p: GPUParticles3D
var bubbles_p: GPUParticles3D
var wynn_bubbles: GPUParticles3D
var steam_level := 0.6

func setup(room: Node3D) -> void:
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/bath_water.gdshader")
	for k in ["n1", "n2"]:
		var nt := NoiseTexture2D.new()
		var fn := FastNoiseLite.new()
		fn.frequency = 0.02 if k == "n1" else 0.035
		fn.seed = 3 if k == "n1" else 11
		nt.noise = fn
		nt.as_normal_map = true
		nt.bump_strength = 6.0
		nt.seamless = true
		nt.width = 256
		nt.height = 256
		water_mat.set_shader_parameter(k, nt)
	var n := 0
	for c in room.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and m.resource_name.begins_with("water_"):
				mi.set_surface_override_material(s, water_mat)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n += 1
	if n == 0:
		push_warning("bath water: no water_* surfaces found")
	_stream()
	splash_p = _burst(LIMPACT, 0.05, 0.45, 24, Color(0.9, 0.97, 1.0, 0.7), 0.02)
	steam_p = _cloud()
	foam_p = _foam()
	bubbles_p = _bubbles_tub()

func _quad_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _stream() -> void:
	var d := LMOUTH - LIMPACT
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.022
	cyl.bottom_radius = 0.016
	cyl.height = d.length()
	cyl.radial_segments = 8
	stream = MeshInstance3D.new()
	stream.mesh = cyl
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/lion_stream.gdshader")
	stream.material_override = sm
	stream.position = (LMOUTH + LIMPACT) / 2.0
	stream.visible = false
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)

func _burst(at: Vector3, r: float, life: float, amount: int, col: Color, size: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 55.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0, -4.0, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = r
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _quad_mat(col)
	p.draw_pass_1 = q
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.position = at
	add_child(p)
	return p

func _cloud() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.14
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.8
	pm.scale_max = 1.6
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3((TUB_MAX.x - TUB_MIN.x) / 2.0, 0.02, (TUB_MAX.z - TUB_MIN.z) / 2.0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.35, Color(1, 1, 1, 0.14))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 1.4)
	q.material = _quad_mat(Color(1, 1, 1, 1))
	p.draw_pass_1 = q
	p.amount = 60
	p.lifetime = 9.0
	p.visibility_aabb = AABB(Vector3(1.5, -0.5, 1.0), Vector3(4.0, 3.0, 4.0))
	p.position = Vector3((TUB_MIN.x + TUB_MAX.x) / 2.0, WATER_Y + 0.05, (TUB_MIN.z + TUB_MAX.z) / 2.0)
	p.emitting = true
	add_child(p)
	return p

func _foam() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 2.0
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 0.01
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.8
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.9, 0.0, 1.4)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.orientation = PlaneMesh.FACE_Y
	var m := _quad_mat(Color(0.97, 0.98, 1.0, 0.85))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	q.material = m
	p.draw_pass_1 = q
	p.amount = 260
	p.lifetime = 8.0
	p.preprocess = 4.0
	p.position = Vector3(3.2, WATER_Y + 0.004, 3.0)
	p.emitting = false
	add_child(p)
	return p

func _bubble_mesh(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bubble.gdshader")
	s.material = m
	return s

func _bubbles_tub() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.09
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.6
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.15
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.0, 0.0, 1.5)
	p.process_material = pm
	p.draw_pass_1 = _bubble_mesh(0.035)
	p.amount = 40
	p.lifetime = 6.0
	p.preprocess = 3.0
	p.visibility_aabb = AABB(Vector3(1.5, -0.5, 1.0), Vector3(4.0, 3.0, 4.0))
	p.position = Vector3(3.2, WATER_Y + 0.01, 3.0)
	p.emitting = true
	add_child(p)
	return p

## Wynn's cloud of translucent rainbow bubbles, riding her root (web/shared/folk/folk.js bubbles()).
func attach_wynn(root: Node3D, height: float) -> void:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.4
	pm.scale_max = 1.8
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.08
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.38
	p.process_material = pm
	p.draw_pass_1 = _bubble_mesh(0.03)
	p.amount = 140
	p.lifetime = 5.0
	p.preprocess = 3.0
	p.local_coords = false
	p.position = Vector3(0, height * 0.5, 0)
	p.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
	root.add_child(p)
	wynn_bubbles = p

func pour(on: bool) -> void:
	stream_on = on
	stream.visible = on
	splash_p.emitting = on

func steam(level: float) -> void:
	steam_level = clampf(level, 0.0, 2.0)
	steam_p.emitting = steam_level > 0.01
	steam_p.amount_ratio = clampf(steam_level / 1.5, 0.05, 1.0)

func foam(level: float) -> void:
	foam_p.emitting = level > 0.01
	foam_p.amount_ratio = clampf(level, 0.05, 1.0)

func splash(x: float, z: float) -> void:
	splash_p.position = Vector3(x, WATER_Y, z)
	splash_p.restart()
	splash_p.emitting = true
	await get_tree().create_timer(0.5).timeout
	splash_p.position = LIMPACT
	splash_p.emitting = stream_on
