class_name BathWater
extends Node3D
## Water look for the bath: the exported flat blue is replaced by a shader, the lion pours into the tub, steam hangs over it,
## drifting iridescent bubbles rise from the water and Wynn carries her cloud of rainbow bubbles. Geometry numbers come from
## web/bathhouse/lb-water.js (Y, the tub opening, LMOUTH, LIMPACT). The bath calls pour(on), steam(level), foam(level), splash(x, z),
## and hair_pour(on) while a jug is poured over you.

const WATER_Y := -0.12
const CLEAR := 0.24                   # how wide of her middle her own bubbles thin out, so she is seen through her cloud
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
var rafts: Rafts                     # the foam and rising bubbles (Rafts, below); the old flat foam and drifting balls rest
const RESTING_FOAM := 0.12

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

# her cloud knows where she is, so it can thin out in front of her; and it keeps out of your face. In the wash, where she
# comes close, it is smaller and stands well back from your eyes, so it never billows across your seated view (FWI-132)
var washing := 0.0                    # 0 about the room, 1 while you are being washed

func _process(dt: float) -> void:
	if wynn_bubbles == null:
		return
	var wash: Variant = get_parent().get("wash")
	washing = move_toward(washing, 1.0 if wash != null and wash.on else 0.0, dt / 1.2)
	var at: Vector3 = (wynn_bubbles.get_parent() as Node3D).global_position
	var m: ShaderMaterial = (wynn_bubbles.draw_pass_1 as SphereMesh).material
	m.set_shader_parameter("her", Vector4(at.x, at.y, at.z, CLEAR))
	m.set_shader_parameter("near", Vector2(lerpf(0.35, 1.05, washing), lerpf(0.9, 2.1, washing)))
	m.set_shader_parameter("strength", lerpf(1.0, 0.7, washing))
	wynn_bubbles.amount_ratio = lerpf(1.0, 0.4, washing)

func _quad_mat(col: Color) -> StandardMaterial3D:
	return Soft.material(col)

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
	g.add_point(0.35, Color(1, 1, 1, 0.055))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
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
	q.size = Vector2(0.15, 0.15)
	q.orientation = PlaneMesh.FACE_Y
	var m := Soft.material(Color(0.97, 0.98, 1.0, 0.9), false)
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
	s.radial_segments = 24
	s.rings = 10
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
	pm.scale_min = 0.3
	pm.scale_max = 2.0
	# rising, they swell a touch at the very end of their life and pop (FWI-132)
	var pop := Curve.new()
	pop.add_point(Vector2(0.0, 0.2))
	pop.add_point(Vector2(0.08, 1.0))
	pop.add_point(Vector2(0.93, 1.0))
	pop.add_point(Vector2(0.97, 1.18))
	pop.add_point(Vector2(1.0, 0.0))
	var pop_tex := CurveTexture.new()
	pop_tex.curve = pop
	pm.scale_curve = pop_tex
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
	pm.scale_min = 0.25
	pm.scale_max = 2.4
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.08
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 0.3 * height / 1.6
	pm.emission_ring_inner_radius = 0.16 * height / 1.6
	pm.emission_ring_height = height * 0.3      # knees to waist: risen for their whole life they still stop below her chin
	p.process_material = pm
	p.draw_pass_1 = _bubble_mesh(0.03)
	p.amount = 220
	p.lifetime = 4.0
	p.preprocess = 3.0
	p.local_coords = false
	p.position = Vector3(0, height * 0.42, 0)
	p.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
	root.add_child(p)
	wynn_bubbles = p
	(p.draw_pass_1 as SphereMesh).material.set_shader_parameter("her", Vector4(root.global_position.x, root.global_position.y, root.global_position.z, CLEAR))

func pour(on: bool) -> void:
	stream_on = on
	stream.visible = on
	splash_p.emitting = on

func steam(level: float) -> void:
	steam_level = clampf(level, 0.0, 2.0)
	steam_p.emitting = steam_level > 0.01
	steam_p.amount_ratio = clampf(steam_level / 1.5, 0.05, 1.0)

func foam(level: float) -> void:
	if rafts != null:
		rafts.level = maxf(RESTING_FOAM, level)
		return
	foam_p.emitting = level > 0.01
	foam_p.amount_ratio = clampf(level, 0.05, 1.0)

func use_rafts(bath) -> void:
	rafts = Rafts.new()
	add_child(rafts)
	rafts.setup(bath)
	rafts.level = RESTING_FOAM
	foam_p.emitting = false
	foam_p.visible = false
	bubbles_p.emitting = false
	bubbles_p.visible = false

func splash(x: float, z: float) -> void:
	splash_p.position = Vector3(x, WATER_Y, z)
	splash_p.restart()
	splash_p.emitting = true
	await get_tree().create_timer(0.5).timeout
	splash_p.position = LIMPACT
	splash_p.emitting = stream_on

var over: HairPour                   # the jug poured over you (HairPour, below)

func use_hair_pour(cam: Camera3D) -> void:
	over = HairPour.new()
	add_child(over)
	over.setup(cam, _burst(Vector3.ZERO, 0.2, 0.35, 36, Color(0.9, 0.97, 1.0, 0.65), 0.022))

func hair_pour(on: bool) -> void:
	over.pour(on)


class HairPour:
	extends Node3D
	## The jugs poured over you, for your hair and for the rinse. Your view stays turned away from the one who pours (design
	## bible rows 68 and 69), so the water itself shows it: ropes of water, drops and foam fall in front of you from just above your view down into
	## the bath, with a splash where they land. It falls in front of whichever way you look, never turns your view, and it is
	## water and foam only: decoration, never covering anyone (row 42).

	const WATER := -0.12
	const AHEAD := 0.46                       # how far in front of your eyes it falls
	# the ropes: [across, nearer (+) or farther (-), thickness]; heavier to the sides, thin where you look through
	const ROPES := [[-0.35, 0.04, 0.010], [-0.27, -0.04, 0.006], [-0.17, 0.03, 0.0035], [-0.05, -0.05, 0.0025],
		[0.10, 0.02, 0.004], [0.22, -0.03, 0.007], [0.31, 0.05, 0.011], [0.39, -0.02, 0.005]]
	const TAIL := 1.2                         # seconds after the jug is tipped back by which the last of it has landed

	var cam: Camera3D
	var on := false
	var since := 0.0                          # seconds since the pour began
	var after := 0.0                          # seconds since it stopped
	var top := 0.8                            # the height it falls from: just above the top of your view
	var ropes: Array[MeshInstance3D] = []
	var drops: GPUParticles3D
	var foam: GPUParticles3D
	var splash: GPUParticles3D

	func setup(eyes: Camera3D, splash_: GPUParticles3D) -> void:
		cam = eyes
		splash = splash_
		for i in ROPES.size():
			var cyl := CylinderMesh.new()
			cyl.top_radius = ROPES[i][2] * 0.6
			cyl.bottom_radius = ROPES[i][2]
			cyl.height = 1.0
			cyl.radial_segments = 12
			cyl.rings = 14
			cyl.cap_top = false
			cyl.cap_bottom = false
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/lion_stream.gdshader")
			m.set_shader_parameter("flow", 1.15)
			m.set_shader_parameter("close", 1.0)
			m.set_shader_parameter("tint", Color(0.7, 0.89, 0.96))
			m.set_shader_parameter("wobble", 0.006 + 0.002 * (i % 3))
			m.set_shader_parameter("fade", 0.22)
			m.set_shader_parameter("seed", i * 2.4)
			cyl.material = m
			var rope := MeshInstance3D.new()
			rope.mesh = cyl
			rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rope.extra_cull_margin = 1.0
			rope.visible = false
			add_child(rope)
			ropes.append(rope)
		# drops: long beads that point the way they fall
		var bead := SphereMesh.new()
		bead.radius = 0.0035
		bead.height = 0.028
		bead.radial_segments = 12
		bead.rings = 6
		var water := StandardMaterial3D.new()
		water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water.albedo_color = Color(0.74, 0.91, 0.97, 0.55)
		bead.material = water
		drops = _falling(bead, 130, 0.42, Vector2(0.8, 1.2), -4.8, 3.0, Vector2(0.5, 1.3))
		drops.process_material.particle_flag_align_y = true
		# foam: little clumps of the same soap foam as the rafts on the water, falling slower
		foam = _falling(_clump(), 30, 0.7, Vector2(0.35, 0.65), -1.5, 10.0, Vector2(0.004, 0.012))
		set_process(false)

	# a few bubbles stuck together
	func _clump() -> Mesh:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 24
		ball.rings = 8
		var st := SurfaceTool.new()
		for b in [[Vector3.ZERO, 1.0], [Vector3(1.15, 0.25, 0.2), 0.7], [Vector3(-0.9, -0.35, 0.3), 0.62], [Vector3(0.15, 0.95, -0.35), 0.5]]:
			st.append_from(ball, 0, Transform3D(Basis.from_scale(Vector3.ONE * b[1]), b[0]))
		var mesh := st.commit()
		var white := ShaderMaterial.new()
		white.shader = load("res://shaders/foam.gdshader")
		white.set_shader_parameter("glow", 0.3)
		mesh.surface_set_material(0, white)
		return mesh

	func _falling(mesh: Mesh, amount: int, life: float, speed: Vector2, gravity: float, spread: float, size: Vector2) -> GPUParticles3D:
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.DOWN
		pm.spread = spread
		pm.initial_velocity_min = speed.x
		pm.initial_velocity_max = speed.y
		pm.gravity = Vector3(0, gravity, 0)
		pm.scale_min = size.x
		pm.scale_max = size.y
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(0.4, 0.04, 0.07)
		var p := GPUParticles3D.new()
		p.process_material = pm
		p.draw_pass_1 = mesh
		p.amount = amount
		p.lifetime = life
		p.local_coords = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emitting = false
		add_child(p)
		return p

	# how far water has fallen so long after leaving the top
	static func fall(t: float) -> float:
		return 0.0 if t <= 0.0 else 0.8 * t + 2.4 * t * t

	func pour(now: bool) -> void:
		if now == on:
			return
		on = now
		if on:
			since = 0.0
			_place()
			set_process(true)
		else:
			after = 0.0
		drops.emitting = on
		foam.emitting = on
		_move(0.0)

	# in front of your eyes, whichever way you are looking; its top just over the upper edge of your view
	func _place() -> void:
		var eye := cam.global_position
		global_transform = Transform3D(Basis(Vector3.UP, cam.global_rotation.y), Vector3(eye.x, 0.0, eye.z))
		var edge := clampf(cam.global_rotation.x + deg_to_rad(cam.fov / 2.0), -0.3, 1.1)
		top = eye.y + clampf(AHEAD * tan(edge) + 0.07, 0.2, 1.0)
		drops.position = Vector3(0, top - 0.04, -AHEAD)
		foam.position = Vector3(0, top - 0.04, -AHEAD)

	func _process(dt: float) -> void:
		_place()
		_move(dt)

	func _move(dt: float) -> void:
		since += dt
		after += dt
		var landing := false
		for i in ropes.size():
			var late := 0.035 * ((i * 3) % ropes.size())      # they do not all start, or stop, at once
			var head := maxf(top - fall(since - late), WATER)
			var tail := top if on else top - fall(after - late)
			var rope := ropes[i]
			rope.visible = tail - head > 0.02
			if rope.visible:
				rope.position = Vector3(ROPES[i][0], (head + tail) / 2.0, -AHEAD + ROPES[i][1])
				rope.scale = Vector3(1.0, tail - head, 1.0)
				landing = landing or head <= WATER
		splash.global_position = global_transform * Vector3(0, WATER, -AHEAD)
		splash.emitting = landing
		if not on and after > TAIL:
			splash.emitting = false
			set_process(false)


class Rafts:
	extends Node3D
	## Foam and soap bubbles on the bath (after web/bathhouse/lb-water.js): rafts of foam in clusters of mixed sizes that
	## gather along the tub's walls and round whoever is in the water, drift, and part when someone moves through them; now
	## and then one breathes out a bubble that rises with a wobble and pops. Two instanced meshes, a fixed number of each.
	## Rules kept every frame: a bubble pops before it reaches a face or the pipe, and nothing is drawn outside the water
	## or inside the rim. Foam and bubbles are decoration, never clothing (design bible section 20, row 42).

	const Y := -0.12                          # the water
	const LO := Vector2(2.06, 1.36)           # the open water, a little in from the tub's walls (x, z)
	const HI := Vector2(4.34, 4.44)
	const FOAM := 330                         # froth patches, each a few bubbles of mixed sizes stuck together
	# one patch, in widths of its biggest bubble: [across, along, size]
	const PATCH := [[0.0, 0.0, 1.0], [1.28, 0.2, 0.6], [-1.02, 0.74, 0.54], [-0.34, -1.2, 0.68], [0.9, -0.92, 0.4], [0.42, 1.24, 0.36],
		[-1.5, -0.36, 0.28]]
	const BUBBLES := 70
	const KEEP_CLEAR := 0.22                  # no bubble this near a face or the pipe

	var foam: MultiMeshInstance3D
	var air: MultiMeshInstance3D
	var level := 0.0                          # how much foam there is (0..1), set by the wash
	var shown := 0.0
	var fp := PackedVector2Array()            # foam: where, which way it drifts, how big
	var fv := PackedVector2Array()
	var fr := PackedFloat32Array()
	var home := PackedVector2Array()
	var bp := PackedVector3Array()            # bubbles: where, how big, age, life, a wobble phase
	var bv := PackedVector3Array()
	var br := PackedFloat32Array()
	var age := PackedFloat32Array()
	var life := PackedFloat32Array()
	var phase := PackedFloat32Array()
	var t := 0.0
	var bodies := []                          # [position, velocity] of things in the water this frame
	var _last := {}
	var avoid := []                           # faces and the pipe: points no bubble may come near
	var bath

	func setup(b) -> void:
		bath = b
		var rng := RandomNumberGenerator.new()
		rng.seed = 21
		# clusters: most along the walls, some out in the open, each a few big blobs with many small ones round them
		var centres := []
		for i in 24:
			var c := Vector2(rng.randf_range(LO.x, HI.x), rng.randf_range(LO.y, HI.y))
			var spread := Vector2(0.05, 0.05)
			if i < 17:                      # a raft against a wall lies long along it
				match i % 4:
					0: c.x = LO.x + 0.03
					1: c.x = HI.x - 0.03
					2: c.y = LO.y + 0.03
					3: c.y = HI.y - 0.03
				spread = Vector2(0.022, 0.12) if i % 4 < 2 else Vector2(0.12, 0.022)
			centres.append([c, spread])
		for i in FOAM:
			var c: Array = centres[i % centres.size()]
			var r := 0.008 + 0.018 * pow(rng.randf(), 2.5)            # many small, a few large
			var at: Vector2 = c[0] + Vector2(rng.randfn(0.0, c[1].x), rng.randfn(0.0, c[1].y))
			fp.append(_inside(at))
			home.append(fp[-1])
			fv.append(Vector2.ZERO)
			fr.append(r)
		foam = _pool(FOAM, _froth(), "foam")
		air = _pool(BUBBLES, _ball(), "bubble")
		for i in BUBBLES:
			bp.append(Vector3.ZERO)
			bv.append(Vector3.ZERO)
			br.append(0.0)
			age.append(0.0)
			life.append(0.0)
			phase.append(rng.randf() * TAU)

	func _inside(p: Vector2) -> Vector2:
		return p.clamp(LO, HI)

	func _pool(n: int, mesh: Mesh, kind: String) -> MultiMeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = n
		mm.visible_instance_count = 0
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.name = kind
		add_child(m)
		m.custom_aabb = AABB(Vector3(LO.x - 0.3, Y - 0.2, LO.y - 0.3), Vector3(HI.x - LO.x + 0.6, 1.6, HI.y - LO.y + 0.6))
		return m

	# a patch of froth: domes of mixed sizes crowded together, soft white with a soap film of colour
	func _froth() -> Mesh:
		var st := SurfaceTool.new()
		for b in PATCH:
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 1.0
			s.is_hemisphere = true
			s.radial_segments = 24 if b[2] > 0.9 else 12
			s.rings = 4 if b[2] > 0.9 else 2
			st.append_from(s, 0, Transform3D(Basis.from_scale(Vector3.ONE * b[2]), Vector3(b[0], 0.0, b[1])))
		var mesh := st.commit()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/foam.gdshader")
		mesh.surface_set_material(0, m)
		return mesh

	func _ball() -> Mesh:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 24
		s.rings = 12
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bubble.gdshader")
		m.set_shader_parameter("base_alpha", 0.07)
		m.set_shader_parameter("rim_alpha", 0.95)
		m.set_shader_parameter("rim_power", 1.7)
		s.material = m
		return s

	## what is in the water this frame, and where faces are
	func _gather(dt: float) -> void:
		bodies.clear()
		avoid.clear()
		var points := {}
		for who in bath.folk:
			var skel := Folk._find_skel(bath.folk[who])
			if skel == null or not bath.folk[who].visible:
				continue
			for bone in ["J_Bip_C_Hips", "J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg", "J_Bip_L_Foot", "J_Bip_R_Foot", "J_Bip_L_Hand", "J_Bip_R_Hand"]:
				var i := skel.find_bone(bone)
				if i >= 0:
					points[who + bone] = skel.global_transform * skel.get_bone_global_pose(i).origin
			var head := skel.find_bone("J_Bip_C_Head")
			if head >= 0:
				avoid.append(skel.global_transform * skel.get_bone_global_pose(head).origin)
		var you: Node3D = bath.wash.get("you") if bath.wash != null else null
		var skel: Skeleton3D = null
		if you != null and you.visible:
			skel = Folk._find_skel(you)
		elif bath.body != null and bath.body.visible:
			skel = bath.body.skel
		if skel != null:
			for bone in ["J_Bip_C_Hips", "J_Bip_C_Chest", "J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg", "J_Bip_L_Hand", "J_Bip_R_Hand", "J_Bip_L_Foot", "J_Bip_R_Foot"]:
				var i := skel.find_bone(bone)
				if i >= 0:
					points["you" + bone] = skel.global_transform * skel.get_bone_global_pose(i).origin
		avoid.append(bath.cam.global_position)
		if bath.pipe_ritual != null and bath.pipe_ritual.active:
			avoid.append(bath.pipe_ritual.pipe.global_position)
		for k in points:
			var p: Vector3 = points[k]
			var v := Vector3.ZERO
			if _last.has(k):
				v = (p - _last[k]) / maxf(dt, 0.001)
			_last[k] = p
			if absf(p.y - Y) < 0.35 and p.x > LO.x - 0.1 and p.x < HI.x + 0.1 and p.z > LO.y - 0.1 and p.z < HI.y + 0.1:
				bodies.append([Vector2(p.x, p.z), Vector2(v.x, v.z)])

	func _process(dt: float) -> void:
		dt = minf(dt, 0.1)
		t += dt
		shown = move_toward(shown, level, dt * 0.25)
		var n := int(FOAM * clampf(shown, 0.0, 1.0))
		foam.multimesh.visible_instance_count = n
		if n == 0 and _alive() == 0:
			air.multimesh.visible_instance_count = 0
			return
		_gather(dt)
		var mm := foam.multimesh
		for i in n:
			var p := fp[i]
			var v := fv[i]
			# a slow drift, a pull back toward where its raft is, and room made for anyone moving through
			v += Vector2(sin(t * 0.21 + i * 0.7), cos(t * 0.17 + i * 1.3)) * 0.004 * dt
			v += (home[i] - p) * 0.06 * dt
			for body in bodies:
				var d: Vector2 = p - body[0]
				var reach := 0.16 + 0.12 * minf(1.0, body[1].length() * 2.0)
				if d.length() < reach and d.length() > 0.0001:
					v += d.normalized() * (reach - d.length()) * (0.4 + body[1].length()) * dt * 6.0
				elif d.length() < reach + 0.3 and body[1].length() < 0.15:
					v -= d.normalized() * 0.014 * dt                  # it gathers round whoever sits still
			v *= exp(-1.6 * dt)
			p = _inside(p + v * dt)
			fp[i] = p
			fv[i] = v
			var r := fr[i]
			var bob := 0.002 * sin(t * 1.3 + i)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4) * Basis.from_scale(Vector3(r, r * 0.8, r)), Vector3(p.x, Y + bob, p.y)))
			mm.set_instance_color(i, Color(1, 1, 1, float(i % 7) / 7.0))
		# now and then the foam breathes out a bubble
		if n > 0 and randf() < dt * (1.2 + 3.5 * shown):
			var j := randi() % n
			_spawn(Vector3(fp[j].x, Y + fr[j] * 0.8, fp[j].y), 0.014 + 0.028 * pow(randf(), 2.0))
		_bubbles(dt)

	func _alive() -> int:
		var k := 0
		for i in BUBBLES:
			if life[i] > 0.0:
				k += 1
		return k

	func _spawn(at: Vector3, r: float) -> void:
		for i in BUBBLES:
			if life[i] <= 0.0:
				bp[i] = at
				bv[i] = Vector3(randf_range(-0.02, 0.02), randf_range(0.04, 0.09), randf_range(-0.02, 0.02))
				br[i] = r
				age[i] = 0.0
				life[i] = randf_range(2.5, 6.0)
				return

	func _bubbles(dt: float) -> void:
		var mm := air.multimesh
		var top := 0
		for i in BUBBLES:
			if life[i] <= 0.0:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
				continue
			age[i] += dt
			bv[i].y = move_toward(bv[i].y, 0.03, dt * 0.02)
			bp[i] += (bv[i] + Vector3(sin(t * 1.7 + phase[i]) * 0.015, 0.0, cos(t * 1.3 + phase[i]) * 0.015)) * dt
			var near := false
			for a in avoid:
				if bp[i].distance_to(a) < KEEP_CLEAR + br[i]:
					near = true
			var out: bool = bp[i].x < LO.x or bp[i].x > HI.x or bp[i].z < LO.y or bp[i].z > HI.y
			var k := 1.0
			if age[i] > life[i] or near or out:
				# a pop: it swells a touch and is gone in a tenth of a second
				if age[i] < life[i]:
					life[i] = age[i]
				k = 1.0 + 0.2 * (age[i] - life[i]) / 0.1
				if age[i] - life[i] > 0.1:
					life[i] = 0.0
					if bath.sound != null and br[i] > 0.015 and randf() < 0.3:
						bath.sound.pop()
					continue
			var grow := minf(1.0, age[i] * 3.0)
			var wob := 0.08 * sin(t * 9.0 + phase[i])
			var r := br[i] * grow * k
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r * (1.0 + wob), r * (1.0 - wob), r * (1.0 + wob * 0.6))), bp[i]))
			top = i + 1
		mm.visible_instance_count = top
