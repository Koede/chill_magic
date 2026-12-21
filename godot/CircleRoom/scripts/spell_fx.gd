extends RefCounted
## What every spell shares: a bead of light that leaves your hand and crosses to where the spell lands.

const FLIGHT := 0.45          # seconds for the bead to cross

## where your hand is, a little in front and to the right of your eye
static func hand(cam: Camera3D) -> Vector3:
	return cam.global_position + (-cam.global_basis.z) * 0.5 + cam.global_basis.x * 0.18 - cam.global_basis.y * 0.2

## a bead of `col` from `a` to `b` along a lifted curve; `then` (may be empty) is called where it lands
static func bead(room: Node3D, a: Vector3, b: Vector3, col: Color, then: Callable, flight := FLIGHT, trail := false) -> void:
	var bead := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.018
	m.height = 0.036
	m.radial_segments = 10
	m.rings = 5
	bead.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col.lerp(Color.WHITE, 0.45)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.0
	bead.material_override = mat
	bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(bead)
	bead.global_position = a
	var glow := OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 0.5
	glow.omni_range = 1.2
	glow.shadow_enabled = false
	bead.add_child(glow)
	if trail:
		bead.add_child(motes(col, 36, 0.9, 0.0))
	var lift := Vector3(0, 0.18 + a.distance_to(b) * 0.08, 0) if not trail else Vector3.ZERO
	var tw := room.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(bead):
			return
		bead.global_position = a.lerp(b, t) + lift * sin(t * PI)
		bead.scale = Vector3.ONE * (1.0 + 0.5 * sin(t * PI)), 0.0, 1.0, flight).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if is_instance_valid(bead):
			bead.queue_free()
		if then.is_valid():
			then.call())

## a cloud of small bright motes in `col` (world space, so a moving one leaves a trail), one-shot when `burst`
static func motes(col: Color, amount: int, life: float, spread: float, burst := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.one_shot = burst
	p.explosiveness = 0.9 if burst else 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = maxf(0.02, spread)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.35 if burst else 0.15
	p.gravity = Vector3(0, 0.03, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var m := QuadMesh.new()
	m.size = Vector2(0.025, 0.025)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = col
	m.material = mat
	p.mesh = m
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	p.emitting = true
	return p
