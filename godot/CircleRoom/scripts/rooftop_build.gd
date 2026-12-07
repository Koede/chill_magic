extends RefCounted
## Everything built for the rooftop walk (scripts/rooftops.gd): the castle's roofs and walls, the route over them and
## the things on it, the lit windows, the forest, the lighthouse and the ferry. Metres. x east, z south, y up; the ground
## far below is G, the lead walk along the ridge y 0, the high walk (battlements, bridge, balcony, ledge) H, the lookout DECK.

const Mesh_ := preload("res://scripts/rooftop_mesh.gd")

const G := -24.0
const SEA := -52.0
const H := 1.8
const DECK := 7.2
const TOWER := Vector2(9.6, -9.0)
const BALCONY := Vector3(0.0, H, -21.8)
const WARM := [Color(1.0, 0.62, 0.26), Color(1.0, 0.78, 0.45), Color(0.95, 0.5, 0.2), Color(1.0, 0.7, 0.5), Color(0.85, 0.92, 0.7), Color(1.0, 0.85, 0.6)]

var r: Node3D
var m := Mesh_.new()
var rng := RandomNumberGenerator.new()
var cache := {}
var cones := []
var things := []
var wins := []        # [position, normal, width, height, colour]
var vane: Node3D
var flick := []       # [light, base]
var puffs: Texture2D
var lantern_mat: StandardMaterial3D
var lantern_glow: MeshInstance3D
var lantern_light: OmniLight3D
var t := 0.0
var glow_shader: Shader = preload("res://shaders/glow.gdshader")

func setup(room: Node3D) -> void:
	r = room
	rng.seed = 11
	r.win_mat = ShaderMaterial.new()
	r.win_mat.shader = load("res://shaders/rooftop_window.gdshader")
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	gt.gradient = gr
	puffs = gt
	_ground()
	_library()
	_turret()
	_wren_tower()
	_west_walk()
	_bell_turret()
	_bridge()
	_wells()
	_hall()
	_balcony()
	_catwalk()
	_tower()
	_east_stairs()
	_scenery()
	m.commit(r, mat)
	_windows()
	_forest()
	_far()

# ---------------------------------------------------------------- materials
func _stone(tint: Color, course := 0.3, lead := 0.0, moss := 0.35) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/rooftop_stone.gdshader")
	s.set_shader_parameter("tint", tint)
	s.set_shader_parameter("course", course)
	s.set_shader_parameter("lead", lead)
	s.set_shader_parameter("moss", moss)
	r.stone_mats.append(s)
	return s

func _plain(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.roughness = rough
	s.metallic = metal
	return s

func mat(key: String) -> Material:
	if cache.has(key):
		return cache[key]
	var out: Material
	if key.begins_with("slate_"):
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/rooftop_slate.gdshader")
		var dirs := {"px": Vector2(1, 0), "nx": Vector2(-1, 0), "pz": Vector2(0, 1), "nz": Vector2(0, -1)}
		var d: Vector2 = dirs[key.trim_prefix("slate_")]
		s.set_shader_parameter("down", d)
		r.stone_mats.append(s)
		out = s
	elif key.begins_with("cone_"):
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/rooftop_slate.gdshader")
		s.set_shader_parameter("cone", 1.0)
		s.set_shader_parameter("centre", cones[int(key.trim_prefix("cone_"))])
		r.stone_mats.append(s)
		out = s
	else:
		match key:
			"stone": out = _stone(Color(0.52, 0.49, 0.45))
			"stone_dark": out = _stone(Color(0.36, 0.35, 0.37), 0.4)
			"stone_warm": out = _stone(Color(0.62, 0.55, 0.45), 0.34, 0.0, 0.2)
			"cliff": out = _stone(Color(0.25, 0.25, 0.27), 1.1, 0.0, 0.6)
			"lead": out = _stone(Color(0.40, 0.43, 0.46), 0.3, 1.0, 0.0)
			"oak": out = _plain(Color(0.30, 0.19, 0.10), 0.75)
			"iron": out = _plain(Color(0.07, 0.07, 0.08), 0.5, 0.6)
			"brass": out = _plain(Color(0.78, 0.55, 0.22), 0.32, 0.9)
			"copper": out = _plain(Color(0.30, 0.50, 0.42), 0.5, 0.5)
			"grass": out = _plain(Color(0.05, 0.08, 0.045), 1.0)
			"plaster": out = _stone(Color(0.62, 0.58, 0.5), 0.55, 0.0, 0.15)
			_: out = _plain(Color(0.5, 0.5, 0.5))
	cache[key] = out
	return out

func cone_key(centre: Vector3) -> String:
	cones.append(centre)
	return "cone_%d" % (cones.size() - 1)

# ---------------------------------------------------------------- helpers
func wall(x0: float, x1: float, z0: float, z1: float, top: float, key := "stone", bottom := G) -> void:
	m.box(key, Vector3((x0 + x1) / 2.0, (bottom + top) / 2.0, (z0 + z1) / 2.0), Vector3(x1 - x0, top - bottom, z1 - z0))

func strip(a: Vector2, b: Vector2, hw: float, y0: float, y1 := NAN, steps := 0, hump := 0.0) -> void:
	r.zones.append({"kind": "strip", "a": a, "b": b, "hw": hw, "y0": y0, "y1": y0 if is_nan(y1) else y1, "steps": steps, "hump": hump})

func disc(c: Vector2, rad: float, y: float) -> void:
	r.zones.append({"kind": "disc", "c": c, "r": rad, "y": y})

func arc(c: Vector2, r_in: float, r_out: float, a0: float, a1: float, y0: float, y1: float) -> void:
	r.zones.append({"kind": "arc", "c": c, "r_in": r_in, "r_out": r_out, "a0": a0, "a1": a1, "y0": y0, "y1": y1})

## something solid at a level (y, or NAN for every level): you cannot walk into it from a floor within 1.6 m of that height
func block(c: Vector2, rad: float, y := NAN) -> void:
	r.blocks.append({"c": c, "r": rad, "y": y})

func win(at: Vector3, normal: Vector3, w: float, h: float, lit_p := 0.7, colour := Color(0, 0, 0, -1)) -> void:
	var c := colour
	if c.a < 0.0:
		c = WARM[rng.randi() % WARM.size()] * rng.randf_range(0.75, 1.15)
		c.a = 1.0 if rng.randf() < lit_p else 0.0
	wins.append([at + normal * 0.03, normal, w, h, c])

## a row of windows along a wall from `from`, stepping `along`, count `n`, at heights `ys`
func win_rows(from: Vector3, along: Vector3, normal: Vector3, n: int, step: float, ys: Array, w: float, h: float, lit_p := 0.7) -> void:
	for i in n:
		for y in ys:
			win(from + along * (step * i) + Vector3(0, y, 0), normal, w, h, lit_p)

func lamp(at: Vector3, energy := 1.3, range_ := 7.0, colour := Color(1.0, 0.68, 0.34), shadow := false, halo := 1.0, flicker := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.omni_range = range_
	l.light_energy = energy
	l.shadow_enabled = shadow
	l.position = at
	r.add_child(l)
	r.lamps.append([l, energy, 1.0])
	if flicker:
		flick.append([l, energy])
	if halo > 0.0:
		glow(at, Vector2(1.6, 1.6) * halo, 0.55, colour)
	return l

func glow(at: Vector3, size: Vector2, strength: float, colour := Color(1.0, 0.6, 0.25), sharp := 1.8) -> MeshInstance3D:
	var s := ShaderMaterial.new()
	s.shader = glow_shader
	var c := colour.srgb_to_linear()
	s.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	s.set_shader_parameter("strength", strength)
	s.set_shader_parameter("sharpness", sharp)
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.material_override = s
	q.position = at
	q.scale = Vector3(size.x, size.y, 1)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(q)
	r.glows.append([q, strength])
	return q

func lantern(at: Vector3, energy := 1.1, range_ := 6.0) -> OmniLight3D:
	# a small iron lantern on a post: case, lit glass, cap
	m.box("iron", at + Vector3(0, -0.17, 0), Vector3(0.2, 0.05, 0.2))
	m.box("iron", at + Vector3(0, 0.2, 0), Vector3(0.24, 0.05, 0.24))
	m.box("iron", at + Vector3(0, 0.26, 0), Vector3(0.12, 0.08, 0.12))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			m.box("iron", at + Vector3(sx * 0.1, 0.0, sz * 0.1), Vector3(0.025, 0.36, 0.025))
	var core := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.15, 0.3, 0.15)
	core.mesh = bm
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(1.0, 0.8, 0.45) * 2.2
	core.material_override = lm
	core.position = at
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(core)
	var l := lamp(at, energy, range_, Color(1.0, 0.68, 0.34), false, 1.3)
	return l

func post_lantern(base: Vector3, height := 1.5, energy := 1.0) -> OmniLight3D:
	m.box("iron", base + Vector3(0, height / 2.0 - 0.2, 0), Vector3(0.07, height - 0.4, 0.07))
	return lantern(base + Vector3(0, height, 0), energy)

func balustrade(a: Vector3, b: Vector3, h := 0.95) -> void:
	var d := b - a
	var len := d.length()
	var n := maxi(2, roundi(len / 0.34))
	for i in n + 1:
		var p := a + d * (float(i) / n)
		m.box("stone", p + Vector3(0, h / 2.0 - 0.05, 0), Vector3(0.11, h - 0.15, 0.11))
	m.beam("stone", a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.2, 0.1)
	m.beam("stone", a + Vector3(0, 0.08, 0), b + Vector3(0, 0.08, 0), 0.22, 0.16)

## a handrail of iron posts and two rails along a run
func rail(a: Vector3, b: Vector3, step := 2.2, h := 1.0) -> void:
	var d := b - a
	var n := maxi(1, roundi(d.length() / step))
	for i in n + 1:
		var p := a + d * (float(i) / n)
		m.box("iron", p + Vector3(0, h / 2.0, 0), Vector3(0.05, h, 0.05))
	m.beam("iron", a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.045, 0.045)
	m.beam("iron", a + Vector3(0, h * 0.5, 0), b + Vector3(0, h * 0.5, 0), 0.03, 0.03)

func chimney(x: float, z: float, y0: float, top: float, smoke := true) -> void:
	m.box("stone_warm", Vector3(x, (y0 + top) / 2.0, z), Vector3(0.95, top - y0, 0.95))
	m.box("stone_dark", Vector3(x, top + 0.07, z), Vector3(1.15, 0.14, 1.15))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			m.box("stone_dark", Vector3(x + sx * 0.25, top + 0.4, z + sz * 0.25), Vector3(0.22, 0.5, 0.22))
	if smoke:
		smoke_at(Vector3(x, top + 0.7, z), 1.0)

func smoke_at(at: Vector3, k: float) -> void:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.25, 1, 0.1)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0.3, 0.12, 0.05)
	pm.scale_min = 0.5 * k
	pm.scale_max = 0.9 * k
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.35))
	curve.add_point(Vector2(1, 1.9))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	pm.color = Color(0.5, 0.52, 0.6)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = puffs
	sm.albedo_color = Color(0.55, 0.57, 0.66, 0.8)
	q.material = sm
	p.process_material = pm
	p.draw_pass_1 = q
	p.amount = 14
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(14, 16, 12))
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(p)

# ---------------------------------------------------------------- the ground and the headland
func _ground() -> void:
	m.box("grass", Vector3(180, G - 2.0, -10), Vector3(420, 4, 300))
	m.box("cliff", Vector3(180, (G - 4.0 + SEA - 6.0) / 2.0, -10), Vector3(420, G - 4.0 - (SEA - 6.0), 300))
	# the rocks the castle stands on, nearer the sea
	for i in 14:
		var a := rng.randf_range(0.0, TAU)
		var d := rng.randf_range(2.0, 14.0)
		m.cyl("cliff", Vector3(-27.0 + cos(a) * d - 6.0, SEA - 4.0, -10.0 + sin(a) * 60.0), rng.randf_range(2.0, 5.0), rng.randf_range(9.0, 26.0), 7, rng.randf_range(0.8, 2.2))

# ---------------------------------------------------------------- the library's roof and the ridge walk
func _library() -> void:
	wall(-12.0, 12.0, -7.0, 7.0, -4.3)
	m.roof(Vector3.ZERO, 24.0, 7.0, -4.3, 0.0, 1.0, true)
	# a kerb, and a handrail, down each side of the walk
	for s in [-1.0, 1.0]:
		m.box("stone", Vector3(1.9, 0.22, s * 1.12), Vector3(23.2, 0.44, 0.26))
		rail(Vector3(-9.6, 0.0, s * 1.12), Vector3(0.1, 0.0, s * 1.12), 2.3)
		if s > 0:
			rail(Vector3(1.9, 0.0, s * 1.12), Vector3(13.4, 0.0, s * 1.12), 2.3)
		else:
			rail(Vector3(1.9, 0.0, s * 1.12), Vector3(13.4, 0.0, s * 1.12), 2.3)
	strip(Vector2(13.2, 0.0), Vector2(-9.9, 0.0), 1.0, 0.0)
	# dormers down both slopes, each with a lit window
	for s in [-1.0, 1.0]:
		for x in [-8.0, -3.0, 2.5, 7.5]:
			var zc: float = s * 4.4
			var ys := -4.3 + (7.0 - absf(zc)) * (4.3 / 6.0)
			m.box("stone_warm", Vector3(x, ys + 0.45, zc), Vector3(1.5, 1.5, 1.4))
			m.roof(Vector3(x, 0.0, zc), 1.7, 0.95, ys + 1.1, ys + 1.85, 0.0, false)
			win(Vector3(x, ys + 0.5, zc + s * 0.72), Vector3(0, 0, s), 0.8, 1.05, 0.7)
	# the library's own tall windows (it burns lamps and a fire all night), then lower floors
	for s in [-1.0, 1.0]:
		win_rows(Vector3(-9.0, 0.0, s * 7.0), Vector3(1, 0, 0), Vector3(0, 0, s), 5, 4.5, [-8.2], 1.3, 4.6, 0.85)
		win_rows(Vector3(-9.0, 0.0, s * 7.0), Vector3(1, 0, 0), Vector3(0, 0, s), 5, 4.5, [-16.5, -21.0], 0.9, 1.9, 0.45)
	for s in [-1.0, 1.0]:
		win_rows(Vector3(s * 12.0, 0.0, -3.0), Vector3(0, 0, 1), Vector3(s, 0, 0), 3, 3.0, [-9.0, -17.0], 0.9, 2.6, 0.55)
	# chimneys, up from the slopes
	chimney(-6.2, 2.3, -1.4, 2.7)
	chimney(5.8, -2.4, -1.6, 2.4)
	chimney(9.4, 2.4, -1.2, 2.6)
	chimney(-1.5, -2.4, -1.3, 2.2, false)
	things.append({"at": Vector3(-6.2, 1.4, 2.3), "range": 2.8, "half": Vector3(0.6, 1.4, 0.6), "cone": 0.5, "words": "put a hand on the chimney",
		"act": func(): r._say("The stack is warm to the palm. Under your feet the library fire is still burning, and a floating book is probably being told off.")})
	things.append({"at": Vector3(5.8, 1.0, -2.4), "range": 2.8, "half": Vector3(0.6, 1.4, 0.6), "cone": 0.5, "words": "put a hand on the chimney",
		"act": func(): r._say("Warm, and ticking as the stone cools. Somewhere inside, Mother Hesketh is banking the kitchen range for the night.")})

# ---------------------------------------------------------------- the stair-turret door
func _turret() -> void:
	var c := Vector3(1.0, 0.0, 2.6)
	m.cyl("stone_warm", Vector3(c.x, G, c.z), 1.55, 3.2 - G, 24)
	m.cone(cone_key(Vector3(c.x, 3.2, c.z)), Vector3(c.x, 3.2, c.z), 2.0, 3.4, 24)
	m.box("stone", Vector3(c.x, 3.25, c.z), Vector3(0.1, 0.1, 0.1))
	# the door, in its stone frame, with a lantern over it
	var zf := c.z - 1.55 + 0.03
	m.box("oak", Vector3(c.x, 1.1, zf), Vector3(1.0, 2.1, 0.12))
	for dx in [-0.6, 0.6]:
		m.box("stone", Vector3(c.x + dx, 1.15, zf - 0.02), Vector3(0.2, 2.3, 0.2))
	m.box("stone", Vector3(c.x, 2.3, zf - 0.02), Vector3(1.4, 0.22, 0.2))
	m.box("iron", Vector3(c.x - 0.3, 1.1, zf - 0.08), Vector3(0.05, 1.6, 0.03))
	m.box("iron", Vector3(c.x + 0.3, 1.1, zf - 0.08), Vector3(0.05, 1.6, 0.03))
	for y in [0.5, 1.1, 1.7]:
		m.box("iron", Vector3(c.x, y, zf - 0.08), Vector3(0.9, 0.04, 0.03))
	m.box("brass", Vector3(c.x + 0.35, 1.05, zf - 0.1), Vector3(0.07, 0.07, 0.04))
	lantern(Vector3(c.x - 1.15, 2.4, zf - 0.35), 0.9, 6.0)
	m.beam("iron", Vector3(c.x - 1.15, 2.1, zf - 0.35), Vector3(c.x - 1.15, 2.1, zf + 0.02), 0.05, 0.05)
	block(Vector2(c.x, c.z), 1.55)
	things.append({"at": Vector3(c.x, 1.1, zf - 0.05), "range": 1.9, "half": Vector3(0.55, 1.0, 0.2), "cone": 0.7, "words": "go back in through the stair door", "act": func(): r._go_in()})

# ---------------------------------------------------------------- Wren Tower across the roof, with its bay window lit
func _wren_tower() -> void:
	var c := Vector3(-2.0, 0.0, 17.0)
	m.cyl("plaster", Vector3(c.x, G, c.z), 3.0, 9.0 - G, 32)
	m.cyl("stone", Vector3(c.x, 8.7, c.z), 3.0, 0.5, 32, 3.4)
	m.cone(cone_key(Vector3(c.x, 9.2, c.z)), Vector3(c.x, 9.2, c.z), 3.6, 5.8, 32)
	for i in 4:
		var a := deg_to_rad(-120.0 + i * 38.0)
		var n := Vector3(cos(a), 0, sin(a))
		m.box("stone", c + n * 3.0 + Vector3(0, 4.3, 0), Vector3(0.35, 2.5, 2.7 if i == 1 else 1.4), -a)
	# the bay: a wide lit window with a warm lamp behind it (the circle room), and the small windows of the rooms below
	var bay := deg_to_rad(-88.0)
	win(c + Vector3(cos(bay), 0, sin(bay)) * 3.2 + Vector3(0, 4.3, 0), Vector3(cos(bay), 0, sin(bay)), 2.3, 2.3, 1.0, Color(1.0, 0.66, 0.32, 1.0))
	glow(c + Vector3(cos(bay), 0, sin(bay)) * 3.5 + Vector3(0, 4.3, 0), Vector2(5.5, 4.5), 0.35, Color(1.0, 0.6, 0.28))
	for a in [-130.0, -56.0, -20.0, 20.0]:
		var n := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		win(c + n * 3.05 + Vector3(0, 1.8, 0), n, 0.8, 1.7, 0.6)
		win(c + n * 3.05 + Vector3(0, -6.0, 0), n, 0.8, 1.7, 0.4)
	# the stovepipe, and its smoke
	var sp := Vector3(cos(deg_to_rad(-60.0)), 0, sin(deg_to_rad(-60.0)))
	m.cyl("iron", c + sp * 2.6 + Vector3(0, 2.0, 0), 0.14, 8.0, 10)
	m.cyl("iron", c + sp * 2.6 + Vector3(0, 10.0, 0), 0.24, 0.3, 10)
	smoke_at(c + sp * 2.6 + Vector3(0, 10.6, 0), 0.9)

# ---------------------------------------------------------------- the west battlement, with the sea on its left
func _west_walk() -> void:
	wall(-14.7, -12.3, -20.4, 2.4, H)
	m.box("stone", Vector3(-14.45, H + 0.5, -9.0), Vector3(0.5, 1.0, 22.8))
	m.crenels("stone", Vector3(-14.45, H, 2.2), Vector3(-14.45, H, -20.2), 0.85, 0.6, 1.75, 0.5)
	m.box("stone", Vector3(-12.45, H + 0.55, -9.0), Vector3(0.3, 1.1, 22.8))
	m.box("stone_dark", Vector3(-12.45, H + 1.12, -9.0), Vector3(0.42, 0.06, 22.8))
	m.box("stone", Vector3(-13.4, H + 0.5, 2.4), Vector3(2.4, 1.0, 0.3))
	# the stair up from the leads: solid, on the roof's end
	m.stairs("stone", Vector3(-9.6, 0.0, 0.0), Vector3(-12.8, H, 0.0), 2.0, G, 9)
	for s in [-1.0, 1.0]:
		m.beam("stone", Vector3(-9.6, 0.55, s * 1.12), Vector3(-12.8, H + 0.55, s * 1.12), 0.26, 1.1)
	strip(Vector2(-9.6, 0.0), Vector2(-12.8, 0.0), 1.0, 0.0, H, 9)
	strip(Vector2(-13.4, 0.9), Vector2(-13.4, -19.9), 0.8, H)
	# lanterns on the inner wall, and the lit slits of the rooms inside the wall
	for z in [-3.5, -10.5, -17.0]:
		post_lantern(Vector3(-12.45, H + 1.15, z), 0.5, 0.9)
	for z in [-3.0, -7.0, -11.0, -15.0, -19.0]:
		win(Vector3(-14.72, H - 5.0, z), Vector3(-1, 0, 0), 0.25, 0.9, 0.5)
		win(Vector3(-14.72, H - 11.0, z + 2.0), Vector3(-1, 0, 0), 0.25, 0.9, 0.35)
	for z in [-1.0, -6.0, -12.0]:
		win(Vector3(-12.28, H - 4.5, z), Vector3(1, 0, 0), 0.7, 1.6, 0.55)

# ---------------------------------------------------------------- the bell turret at the corner
func _bell_turret() -> void:
	var c := Vector2(-12.8, -21.8)
	m.cyl("stone", Vector3(c.x, G, c.y), 2.5, H - G, 28)
	m.cyl("stone_dark", Vector3(c.x, H - 0.5, c.y), 2.5, 0.5, 28, 2.7)
	# the walk comes in from the south (+z, 90 deg) and the Moon Bridge from the east (0 deg): keep both ways clear
	var ways := [[90.0, 22.0], [0.0, 22.0]]
	m.merlons("stone", Vector3(c.x, H, c.y), 2.3, 28, 0.55, 1.0, 0.45, ways)
	m.merlons("stone", Vector3(c.x, H, c.y), 2.3, 10, 0.8, 1.75, 0.5, ways)
	for sx in [-0.62, 0.62]:
		m.box("oak", Vector3(c.x + sx, H + 1.3, c.y), Vector3(0.16, 2.6, 0.16))
	m.box("oak", Vector3(c.x, H + 2.55, c.y), Vector3(1.6, 0.2, 0.2))
	m.cyl("brass", Vector3(c.x, H + 1.35, c.y), 0.36, 0.6, 18, 0.12)
	m.box("iron", Vector3(c.x, H + 1.1, c.y), Vector3(0.05, 0.3, 0.05))
	m.cone(cone_key(Vector3(c.x, H + 2.65, c.y)), Vector3(c.x, H + 2.65, c.y), 1.2, 0.9, 12)
	disc(c, 2.3, H)
	block(c, 0.8)
	post_lantern(Vector3(c.x + 1.3, H, c.y + 1.3), 1.45, 1.2)
	things.append({"at": Vector3(c.x, H + 1.5, c.y), "range": 2.6, "half": Vector3(0.7, 0.7, 0.7), "cone": 0.6, "words": "ring the bell",
		"act": func():
			r._ring_bell(Vector3(c.x, H + 1.5, c.y))
			r._say("One low note rolls out over the sea. A long way off, a shutter closes by itself, and something small in the tower rafters shifts and settles.", 8.0)})
	# the lit rooms in the corner's walls
	for a in range(-60, 241, 24):
		var n := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		win(Vector3(c.x, H - 4.0, c.y) + n * 2.52, n, 0.7, 1.4, 0.5)

# ---------------------------------------------------------------- the cloister bridge: a stone arch over the moon well
func _bridge() -> void:
	var x0 := -10.4
	var x1 := -2.8
	var n := 48
	var cx := (x0 + x1) / 2.0
	var rr := 3.3
	var cy := H - 0.55 - rr
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var tm := (t0 + t1) / 2.0
		var xm := x0 + (x1 - x0) * tm
		var len := (x1 - x0) / n
		var top := H + 0.5 * sin(PI * tm)
		var dx := absf(xm - cx)
		var bottom := G if dx > rr else maxf(cy + sqrt(rr * rr - dx * dx), top - 1.6)
		m.box("stone", Vector3(xm, (top + bottom) / 2.0, -21.8), Vector3(len * 1.04, top - bottom, 1.5))
		for s in [-1.0, 1.0]:
			m.box("stone", Vector3(xm, top + 0.5, -21.8 + s * 0.72), Vector3(len * 1.04, 1.0, 0.28))
			m.box("stone_dark", Vector3(xm, top + 1.03, -21.8 + s * 0.72), Vector3(len * 1.04, 0.07, 0.4))
	strip(Vector2(-10.4, -21.8), Vector2(-2.8, -21.8), 0.72, H, H, 0, 0.5)
	strip(Vector2(-11.4, -21.8), Vector2(-10.3, -21.8), 0.72, H)
	strip(Vector2(-2.9, -21.8), Vector2(-1.8, -21.8), 0.72, H)
	post_lantern(Vector3(-8.1, H + 1.0, -21.1), 0.5, 1.0)
	post_lantern(Vector3(-5.1, H + 1.5, -22.5), 0.5, 1.0)
	things.append({"at": Vector3(cx, H + 1.2, -21.8 + 0.72), "range": 2.6, "half": Vector3(3.0, 0.15, 0.2), "cone": 0.8, "words": "lean on the parapet and look down",
		"act": func(): r._say("Twenty-odd metres of dark air, and at the bottom the moon well: a fountain holding a little coin of moon, lanterns that someone lights every dusk, one cat on the rim.", 8.5)})

# ---------------------------------------------------------------- the two ranges either side of the moon well
func _wells() -> void:
	wall(-12.2, -3.2, -34.0, -24.2, 3.0)
	m.roof(Vector3(-7.7, 0.0, -29.1), 9.0, 4.9, 3.0, 6.9, 0.0, true)
	wall(-12.2, -3.2, -19.4, -8.0, -1.0)
	m.roof(Vector3(-7.7, 0.0, -13.7), 9.0, 5.7, -1.0, 2.4, 0.0, true)
	chimney(-9.5, -13.7, -1.0, 4.0)
	chimney(-5.0, -29.2, 5.5, 9.0)
	for x in [-10.6, -8.2, -5.8, -3.9]:
		win_rows(Vector3(x, 0.0, -24.2), Vector3(0, 0, 0), Vector3(0, 0, 1), 1, 0.0, [-2.0, -7.0, -12.5, -18.0, -22.0], 0.8, 1.7, 0.5)
		win_rows(Vector3(x, 0.0, -19.4), Vector3(0, 0, 0), Vector3(0, 0, -1), 1, 0.0, [-5.0, -10.0, -15.5, -20.5], 0.8, 1.7, 0.5)
	# the north range's roof dormers, and its windows over the sea
	for x in [-10.5, -6.5, -3.8]:
		win(Vector3(x, 4.2, -24.0), Vector3(0, 0, 1), 0.8, 1.3, 0.7)
	# the moon well: a fountain and lanterns at the bottom
	m.cyl("stone", Vector3(-7.0, G, -21.8), 1.5, 0.55, 18)
	m.cyl("stone_dark", Vector3(-7.0, G, -21.8), 0.28, 1.3, 10, 0.2)
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.32
	cm.bottom_radius = 1.32
	cm.height = 0.02
	pool.mesh = cm
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color(0.55, 0.7, 1.0) * 1.1
	pool.material_override = pm
	pool.position = Vector3(-7.0, G + 0.56, -21.8)
	r.add_child(pool)
	for p in [Vector3(-10.5, G + 2.3, -23.5), Vector3(-4.2, G + 2.3, -23.4), Vector3(-10.5, G + 2.3, -20.2), Vector3(-4.2, G + 2.3, -20.2)]:
		m.box("iron", p + Vector3(0, -1.2, 0), Vector3(0.08, 2.4, 0.08))
		glow(p, Vector2(2.6, 2.6), 0.7, Color(1.0, 0.7, 0.35))
	for x in [-9.5, -4.8]:
		m.cone("grass", Vector3(x, G, -21.8 + (1.0 if x < -7 else -1.0)), 1.1, 3.4, 8)

# ---------------------------------------------------------------- the library's north hall, with the Top Balcony against it
func _hall() -> void:
	wall(2.9, 13.4, -36.0, -14.2, 7.5)
	m.roof(Vector3(8.15, 0.0, -25.1), 21.8, 5.25, 7.5, 11.5, 0.0, false)
	# its tall windows, the library burning behind them; and the rows below the balcony
	for i in 6:
		var z := -33.9 + 3.6 * i
		win(Vector3(2.9, 5.1, z), Vector3(-1, 0, 0), 1.5, 4.2, 0.95, Color(1.0, 0.72, 0.38, 1.0))
		m.box("stone", Vector3(2.88, 5.1, z - 0.88), Vector3(0.14, 4.3, 0.16))
		m.box("stone", Vector3(2.88, 5.1, z + 0.88), Vector3(0.14, 4.3, 0.16))
	win_rows(Vector3(2.9, 0.0, -33.4), Vector3(0, 0, 1), Vector3(-1, 0, 0), 6, 3.6, [-3.0, -9.5, -16.0, -21.0], 0.9, 2.0, 0.55)
	win_rows(Vector3(13.4, 0.0, -33.4), Vector3(0, 0, 1), Vector3(1, 0, 0), 6, 3.6, [1.5, -6.0, -14.0], 1.0, 2.4, 0.6)
	chimney(9.0, -31.0, 8.0, 14.0)
	chimney(7.5, -19.5, 8.0, 12.8)
	win_rows(Vector3(4.5, 0.0, -14.2), Vector3(1, 0, 0), Vector3(0, 0, 1), 3, 3.4, [3.2, -3.0, -10.0], 0.9, 2.2, 0.55)

func _balcony() -> void:
	var cz := -21.8
	m.box("stone", Vector3(-0.05, H - 0.32, cz), Vector3(5.7, 0.64, 3.9))
	for sx in [-2.3, 0.0, 2.0]:
		for sz in [-1.5, 1.5]:
			m.beam("stone", Vector3(sx, H - 0.6, cz + sz * 0.9), Vector3(sx + 0.0, H - 2.6, cz + sz * 0.9 * 0.0 + sz * 0.05), 0.35, 0.3)
	# balustrade: north, south (open where the ledge walk leaves), west (open where the bridge comes in)
	balustrade(Vector3(-2.8, H, -23.72), Vector3(2.75, H, -23.72))
	balustrade(Vector3(-2.8, H, -19.88), Vector3(0.9, H, -19.88))
	balustrade(Vector3(-2.8, H, -23.72), Vector3(-2.8, H, -22.6))
	balustrade(Vector3(-2.8, H, -21.0), Vector3(-2.8, H, -19.88))
	strip(Vector2(-2.9, cz), Vector2(2.5, cz), 1.85, H)
	# the door in the hall's wall
	var door := Vector3(2.88, H + 1.55, -21.0)
	win(door, Vector3(-1, 0, 0), 1.5, 3.1, 1.0, Color(1.0, 0.7, 0.36, 1.0))
	m.box("stone", Vector3(2.9, H + 1.6, -21.0 - 0.85), Vector3(0.3, 3.3, 0.22))
	m.box("stone", Vector3(2.9, H + 1.6, -21.0 + 0.85), Vector3(0.3, 3.3, 0.22))
	m.box("stone", Vector3(2.9, H + 3.35, -21.0), Vector3(0.3, 0.25, 1.9))
	m.box("oak", Vector3(2.86, H + 1.55, -21.0), Vector3(0.07, 0.07, 1.55))
	m.box("oak", Vector3(2.86, H + 1.55, -21.0), Vector3(0.07, 3.1, 0.07))
	lamp(Vector3(2.2, H + 2.2, -21.0), 1.0, 5.0, Color(1.0, 0.7, 0.38), false, 0.0, false)
	things.append({"at": Vector3(2.85, H + 1.4, -21.0), "range": 2.4, "half": Vector3(0.3, 1.4, 0.8), "cone": 0.7, "words": "cross the Moon Bridge to the Moonwell Pavilion",
		"act": func():
			r._once("door_creak_open", -8.0)
			Castle.travel(r, "moonwell-pavilion/bridge")})
	# the bench against the wall, a blanket on it, and a little table with tea
	m.box("oak", Vector3(2.35, H + 0.46, -23.0), Vector3(0.5, 0.07, 1.4))
	m.box("oak", Vector3(2.62, H + 0.8, -23.0), Vector3(0.07, 0.65, 1.4))
	for dz in [-0.6, 0.6]:
		m.box("oak", Vector3(2.35, H + 0.22, -23.0 + dz), Vector3(0.45, 0.44, 0.07))
	m.box("copper", Vector3(2.32, H + 0.52, -23.1), Vector3(0.42, 0.05, 0.9), 0.1)
	block(Vector2(2.3, -22.6), 0.5)
	block(Vector2(2.3, -23.4), 0.5)
	m.cyl("oak", Vector3(0.7, H, -23.1), 0.34, 0.72, 16)
	m.cyl("oak", Vector3(0.7, H, -23.1), 0.07, 0.7, 10)
	m.cyl("stone_dark", Vector3(0.7, H + 0.72, -23.1), 0.2, 0.02, 12)
	m.cyl("brass", Vector3(0.7, H + 0.74, -23.1), 0.12, 0.2, 14, 0.07)
	m.cyl("copper", Vector3(0.52, H + 0.74, -23.2), 0.05, 0.06, 10)
	m.cyl("copper", Vector3(0.88, H + 0.74, -22.98), 0.05, 0.06, 10)
	block(Vector2(0.7, -23.1), 0.4)
	smoke_at(Vector3(0.7, H + 0.95, -23.1), 0.18)
	things.append({"at": Vector3(0.7, H + 0.8, -23.1), "range": 2.0, "half": Vector3(0.4, 0.2, 0.4), "cone": 0.6, "words": "pick up the cup of tea",
		"act": func(): r._say("Still warm, and made the way you like it. Under the saucer, a folded note in a looping hand: \"Back before this goes cold. Don't lean on the rail. Mind the moon. — E.\"", 10.0)})
	things.append({"at": Vector3(2.4, H + 0.6, -23.0), "range": 2.1, "half": Vector3(0.45, 0.35, 0.75), "cone": 0.7,
		"words": "sit on the bench",
		"act": func():
			r.seated = {"eye": 1.1, "out": Vector2(1.3, -22.4), "y": H}
			r.pos = Vector2(2.0, -23.0)
			r.yaw = 1.1
			r.pitch = 0.04
			r._say("The blanket is warm from someone having sat here. The moon is on the water, the lantern is on your knees, and for a while nothing at all is required of you.", 9.0)})
	# the lantern on its post
	lantern_light = post_lantern(Vector3(-2.45, H, -23.35), 1.5, 2.2)
	things.append({"at": Vector3(-2.45, H + 1.5, -23.35), "range": 2.2, "half": Vector3(0.25, 0.3, 0.25), "cone": 0.6,
		"words": func(): return "put the lantern out" if r.lit.balcony else "light the lantern",
		"act": func():
			r.lit.balcony = not r.lit.balcony
			lantern_light.visible = r.lit.balcony
			r._once("wings/candle/wick_catch" if r.lit.balcony else "wings/candle/candle_blow_out", -9.0)
			r._say("The flame catches." if r.lit.balcony else "Dark, all at once, and then the stars come down to meet you.", 4.0)})
	# the plaque by the door and a brazier-pot of herbs
	m.cyl("stone", Vector3(-2.2, H, -19.2), 0.3, 0.5, 14, 0.36)
	for i in 5:
		m.cone("grass", Vector3(-2.2 + rng.randf_range(-0.12, 0.12), H + 0.5, -19.2 + rng.randf_range(-0.12, 0.12)), 0.1, 0.5, 5)
	block(Vector2(-2.2, -19.2), 0.3)

# ---------------------------------------------------------------- the ledge walk along the library wall, to the tower
func _catwalk() -> void:
	m.box("stone", Vector3(2.2, H - 0.32, -14.1), Vector3(1.3, 0.64, 11.4))
	m.box("stone", Vector3(3.4, H - 0.32, -9.0), Vector3(1.3, 0.64, 1.3))
	for z in [-18.4, -15.2, -12.0]:
		m.box("stone", Vector3(2.15, (G + H - 0.64) / 2.0, z), Vector3(1.0, H - 0.64 - G, 0.9))
		m.beam("stone_dark", Vector3(2.15, H - 0.9, z - 0.9), Vector3(2.15, H - 0.9, z + 0.9), 0.9, 0.3)
	balustrade(Vector3(1.55, H, -19.9), Vector3(1.55, H, -8.4))
	balustrade(Vector3(2.85, H, -13.9), Vector3(2.85, H, -9.7))
	balustrade(Vector3(2.85, H, -8.3), Vector3(3.9, H, -8.3))
	balustrade(Vector3(2.85, H, -9.7), Vector3(3.9, H, -9.7))
	strip(Vector2(2.2, -20.6), Vector2(2.2, -8.8), 0.65, H)
	strip(Vector2(1.6, -9.0), Vector2(5.4, -9.0), 0.65, H)
	post_lantern(Vector3(1.55, H + 1.0, -16.5), 1.0, 0.8)
	post_lantern(Vector3(1.55, H + 1.0, -11.0), 1.0, 0.8)

# ---------------------------------------------------------------- the lookout tower and its stair
func _tower() -> void:
	var tx := TOWER.x
	var tz := TOWER.y
	wall(3.8, 15.4, -14.0, -3.8, H)
	# the low wall round the terrace, crenellated; open where the stairs come up and the ledge walk comes in
	for z in [-13.85]:
		m.box("stone", Vector3(9.6, H + 0.5, z), Vector3(11.6, 1.0, 0.3))
		m.crenels("stone", Vector3(3.9, H, z), Vector3(15.3, H, z), 0.9, 0.6, 1.7, 0.4)
	m.box("stone", Vector3(15.25, H + 0.5, -8.9), Vector3(0.3, 1.0, 10.2))
	m.crenels("stone", Vector3(15.25, H, -13.8), Vector3(15.25, H, -4.0), 0.9, 0.6, 1.7, 0.4)
	m.box("stone", Vector3(3.95, H + 0.5, -12.0), Vector3(0.3, 1.0, 3.2))
	m.box("stone", Vector3(3.95, H + 0.5, -5.5), Vector3(0.3, 1.0, 3.4))
	m.box("stone", Vector3(8.8, H + 0.5, -3.95), Vector3(9.8, 1.0, 0.3))
	m.box("stone", Vector3(14.7, H + 0.5, -3.95), Vector3(1.5, 1.0, 0.3))
	strip(Vector2(4.0, -8.9), Vector2(15.2, -8.9), 4.9, H)
	# the tower
	m.cyl("stone", Vector3(tx, H, tz), 3.2, DECK - 0.9 - H, 32)
	m.cyl("stone_dark", Vector3(tx, DECK - 0.9, tz), 3.2, 0.9, 32, 3.8)
	block(Vector2(tx, tz), 3.2, H)
	for a in [200.0, 250.0, 340.0, 20.0, 70.0, 110.0]:
		var n := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		win(Vector3(tx, H + 2.6, tz) + n * 3.22, n, 0.35, 1.1, 0.6)
	# the spiral stair round it
	var a0 := PI / 2.0
	var a1 := a0 + 1.5 * TAU
	var count := 72
	arc(TOWER, 3.4, 5.0, a0, a1, H, DECK)
	arc(TOWER, 3.4, 5.0, a1 - 0.05, a1 + 0.5, DECK, DECK)      # a landing at the top, so the end of the stair has no edge to catch on
	var prev := Vector3.INF
	for i in count:
		var phi := a0 + (a1 - a0) * (i + 0.5) / count
		var ytop := H + (DECK - H) * (phi - a0) / (a1 - a0)
		var rm := 4.25
		var centre := Vector3(tx + cos(phi) * rm, ytop - 0.11, tz + sin(phi) * rm)
		m.box("stone", centre, Vector3(1.28, 0.22, 4.85 * (a1 - a0) / count * 1.12), -phi)
		if i % 2 == 0:
			var post := Vector3(tx + cos(phi) * 4.78, ytop, tz + sin(phi) * 4.78)
			m.box("iron", post + Vector3(0, 0.5, 0), Vector3(0.05, 1.0, 0.05))
			if prev != Vector3.INF:
				m.beam("iron", prev + Vector3(0, 1.0, 0), post + Vector3(0, 1.0, 0), 0.045, 0.045)
			prev = post
	# the lookout deck, its rail, and a small gazebo roof over it
	m.cyl("stone", Vector3(tx, DECK - 0.06, tz), 3.8, 0.06, 32)
	disc(TOWER, 4.0, DECK)
	for k in 24:
		var a := TAU * k / 24.0
		var d := absf(fposmod(a - 1.5 * PI + PI, TAU) - PI)
		if d < 0.34:
			continue
		var p := Vector3(tx + cos(a) * 3.72, DECK, tz + sin(a) * 3.72)
		m.box("iron", p + Vector3(0, 0.5, 0), Vector3(0.06, 1.0, 0.06))
		var a2 := TAU * (k + 1) / 24.0
		if absf(fposmod(a2 - 1.5 * PI + PI, TAU) - PI) >= 0.34:
			m.beam("iron", p + Vector3(0, 1.0, 0), Vector3(tx + cos(a2) * 3.72, DECK + 1.0, tz + sin(a2) * 3.72), 0.05, 0.05)
	for k in 6:
		var a := deg_to_rad(k * 60.0)
		m.box("oak", Vector3(tx + cos(a) * 3.35, DECK + 1.7, tz + sin(a) * 3.35), Vector3(0.26, 3.4, 0.26))
		m.beam("oak", Vector3(tx + cos(a) * 3.35, DECK + 3.4, tz + sin(a) * 3.35), Vector3(tx + cos(a + PI / 3.0) * 3.35, DECK + 3.4, tz + sin(a + PI / 3.0) * 3.35), 0.2, 0.22)
	m.cone(cone_key(Vector3(tx, DECK + 3.5, tz)), Vector3(tx, DECK + 3.5, tz), 4.4, 3.2, 28)
	m.cyl("copper", Vector3(tx, DECK + 6.5, tz), 0.2, 0.5, 8, 0.0)
	m.box("iron", Vector3(tx, DECK + 7.4, tz), Vector3(0.05, 1.6, 0.05))
	# the weathervane, a wren
	vane = Node3D.new()
	vane.position = Vector3(tx, DECK + 8.0, tz)
	r.add_child(vane)
	var iron := mat("iron")
	for part in [[Vector3(0.0, 0.0, 0.0), Vector3(0.5, 0.18, 0.08)], [Vector3(0.32, 0.12, 0.0), Vector3(0.2, 0.2, 0.08)], [Vector3(-0.38, 0.14, 0.0), Vector3(0.36, 0.06, 0.06)], [Vector3(0.0, 0.0, 0.0), Vector3(1.8, 0.03, 0.03)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		mi.mesh = bm
		mi.position = part[0]
		mi.material_override = iron
		vane.add_child(mi)
	# the star table in the middle of the deck, and a brass spyglass
	m.cyl("stone_warm", Vector3(tx, DECK, tz), 0.55, 0.9, 16, 0.45)
	m.cyl("brass", Vector3(tx, DECK + 0.9, tz), 0.5, 0.05, 20)
	block(TOWER, 0.65, DECK)
	var sg := Vector3(tx - 1.7, DECK, tz + 1.3)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		m.beam("oak", sg + Vector3(0, 1.1, 0), sg + Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), 0.05, 0.05)
	m.beam("brass", sg + Vector3(0.45, 1.2, -0.3), sg + Vector3(-0.55, 1.5, 0.35), 0.1, 0.1)
	m.beam("brass", sg + Vector3(-0.55, 1.5, 0.35), sg + Vector3(-0.8, 1.56, 0.5), 0.14, 0.14)
	block(Vector2(sg.x, sg.z), 0.4, DECK)
	lantern(Vector3(tx + 3.3, DECK + 2.9, tz - 1.0), 0.9, 7.0)
	lamp(Vector3(tx, DECK + 2.8, tz), 0.9, 6.0, Color(1.0, 0.72, 0.4), false, 0.0)
	things.append({"at": Vector3(sg.x, DECK + 1.3, sg.z), "range": 2.2, "half": Vector3(0.5, 0.3, 0.5), "cone": 0.6, "words": "look through the spyglass",
		"act": func():
			r.zooming = true
			r.pitch = 0.0
			r.yaw = deg_to_rad(65.0) if randf() < 0.5 else deg_to_rad(95.0)
			r._say("The lighthouse jumps into the glass, wet gold, and the little ferry hanging out beyond it with its one lantern.", 7.0)})
	things.append({"at": Vector3(tx, DECK + 1.1, tz), "range": 2.2, "half": Vector3(0.5, 0.3, 0.5), "cone": 0.6, "words": "look at the star table",
		"act": func(): r._say("A brass dial, set into the stone: the hours, the moon's age, and a ring of small cut stars. Someone has scratched a wren into the rim, very small, very old.", 8.5)})
	things.append({"at": Vector3(tx + 2.5, DECK + 3.0, tz + 1.6), "range": 6.0, "half": Vector3(3.0, 3.0, 3.0), "cone": 0.5,
		"only": func(): return r.clock - r.last_star < 7.0 and r.last_star > 0.0,
		"words": "make a wish",
		"act": func():
			r.last_star = -100.0
			r._say("You wish, and keep the wish, which is the rule. Far down on the water the lighthouse beam goes by, as though it had heard.", 8.0)})

func _east_stairs() -> void:
	wall(12.0, 14.0, -3.8, 1.4, 0.0, "stone")
	m.stairs("stone", Vector3(13.2, 0.0, -0.4), Vector3(13.2, H, -3.8), 1.4, G, 9)
	for sx in [12.4, 14.0]:
		m.beam("stone", Vector3(sx, 0.55, -0.4), Vector3(sx, H + 0.55, -3.8), 0.26, 1.1)
	m.box("stone", Vector3(14.0, 0.55, 0.5), Vector3(0.28, 1.1, 1.8))
	m.box("stone", Vector3(13.2, 0.55, 1.4), Vector3(1.9, 1.1, 0.28))
	strip(Vector2(13.2, 1.0), Vector2(13.2, -0.3), 0.62, 0.0)
	strip(Vector2(13.2, -0.4), Vector2(13.2, -3.8), 0.62, 0.0, H, 9)
	strip(Vector2(13.2, -3.7), Vector2(13.2, -5.2), 0.62, H)
	post_lantern(Vector3(14.0, 1.1, 1.4), 0.9, 1.0)

# ---------------------------------------------------------------- further masses: the entrance hall, the observatory, the greenhouse
func _scenery() -> void:
	# the hall block south of the library, with its great windows
	wall(8.0, 28.0, 10.0, 26.0, -6.0)
	m.roof(Vector3(18.0, 0.0, 18.0), 20.0, 8.0, -6.0, -0.5, 0.0, true)
	win_rows(Vector3(10.5, 0.0, 10.0), Vector3(1, 0, 0), Vector3(0, 0, -1), 5, 3.8, [-11.0], 1.4, 4.6, 0.85)
	win_rows(Vector3(10.5, 0.0, 10.0), Vector3(1, 0, 0), Vector3(0, 0, -1), 5, 3.8, [-19.0], 0.9, 2.0, 0.5)
	chimney(14.0, 15.0, -3.0, 2.6)
	# the observatory
	var o := Vector3(30.0, 0.0, -6.0)
	m.cyl("stone_warm", Vector3(o.x, G, o.z), 3.4, 15.0 - G, 28)
	m.cyl("stone_dark", Vector3(o.x, 14.2, o.z), 3.4, 0.8, 28, 3.9)
	m.cone(cone_key(Vector3(o.x, 15.0, o.z)), Vector3(o.x, 15.0, o.z), 4.0, 4.4, 28)
	for k in 6:
		var a := deg_to_rad(180.0 + k * 22.0)
		var n := Vector3(cos(a), 0, sin(a))
		win(o + n * 3.42 + Vector3(0, 7.0 + k * 0.4, 0), n, 0.6, 1.6, 0.8)
		win(o + n * 3.42 + Vector3(0, -3.0, 0), n, 0.7, 1.6, 0.5)
	# its slit in the dome, lit
	win(o + Vector3(-1.8, 17.5, 0.2), Vector3(-1, 0, 0), 0.7, 3.2, 1.0, Color(0.7, 0.8, 1.0, 1.0))
	# the greenhouse, glowing green and gold in the garden
	var gh := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(9.0, 3.2, 4.2)
	gh.mesh = gb
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(0.85, 1.0, 0.55) * 0.75
	gh.material_override = gm
	gh.position = Vector3(-22.0, G + 1.6, 10.0)
	gh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(gh)
	glow(Vector3(-22.0, G + 3.0, 10.0), Vector2(16.0, 6.0), 0.35, Color(0.8, 1.0, 0.5))
	m.box("iron", Vector3(-22.0, G + 3.3, 10.0), Vector3(9.3, 0.15, 4.5))
	for sx in range(-4, 5):
		m.box("iron", Vector3(-22.0 + sx, G + 1.6, 7.88), Vector3(0.07, 3.2, 0.05))

func _windows() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	var list := wins.filter(func(w): return w[2] > 0.0)
	mm.instance_count = list.size()
	for i in list.size():
		var w: Array = list[i]
		var n: Vector3 = w[1]
		var yaw := atan2(n.x, n.z)
		var b := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(w[2], w[3], 1.0))
		mm.set_instance_transform(i, Transform3D(b, w[0]))
		mm.set_instance_color(i, w[4])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = r.win_mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	r.add_child(inst)

# ---------------------------------------------------------------- the forest to the east, and far lights
func _forest() -> void:
	var tree := CylinderMesh.new()
	tree.top_radius = 0.0
	tree.bottom_radius = 2.4
	tree.height = 12.0
	tree.radial_segments = 7
	tree.rings = 1
	tree.cap_bottom = false
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color.WHITE
	tm.vertex_color_use_as_albedo = true
	tm.roughness = 1.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tree
	var spots := []
	var tries := 0
	while spots.size() < 900 and tries < 5000:
		tries += 1
		var x := rng.randf_range(-20.0, 330.0)
		var z := rng.randf_range(-130.0, 130.0)
		if x < 36.0 and z > -40.0 and z < 36.0:
			continue
		if x < 36.0 and z > -50.0 and z < 40.0 and x > -20.0:
			continue
		if x < -4.0:
			continue
		spots.append(Vector2(x, z))
	mm.instance_count = spots.size()
	for i in spots.size():
		var s := rng.randf_range(0.8, 1.8)
		var p: Vector2 = spots[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s * rng.randf_range(0.9, 1.4), s)), Vector3(p.x, G + 6.0 * s, p.y)))
		var c := Color(0.03, 0.075, 0.05) * rng.randf_range(0.7, 1.4)
		mm.set_instance_color(i, c)
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = tm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(inst)
	# a few cottage lights between the trees, and one farm lantern
	for p in [Vector3(70, G + 1.5, 24), Vector3(112, G + 1.5, -40), Vector3(140, G + 1.5, 70), Vector3(52, G + 1.4, -62)]:
		glow(p, Vector2(3.0, 3.0), 0.8, Color(1.0, 0.7, 0.35))

func _far() -> void:
	# the lighthouse on its point, far to the north-west: a turning lamp and two beams
	var base := Vector3(-165.0, SEA, -95.0)
	m.cyl("cliff", base + Vector3(0, -5, 0), 14.0, 12.0, 9, 6.0)
	m.cyl("plaster", base + Vector3(0, 6, 0), 5.0, 44.0, 20, 3.2)
	m.cyl("iron", base + Vector3(0, 50, 0), 3.6, 1.0, 16)
	m.cyl("iron", base + Vector3(0, 52.6, 0), 3.5, 0.1, 16)
	m.cone(cone_key(base + Vector3(0, 53.6, 0)), base + Vector3(0, 53.6, 0), 3.8, 3.4, 16)
	m.commit(r, mat, false)
	var lamp_core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.8
	cm.bottom_radius = 2.8
	cm.height = 2.4
	lamp_core.mesh = cm
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(1.0, 0.92, 0.65) * 3.0
	lamp_core.material_override = lm
	lamp_core.position = base + Vector3(0, 51.4, 0)
	r.add_child(lamp_core)
	r.lighthouse_beam = Node3D.new()
	r.lighthouse_beam.position = base + Vector3(0, 51.4, 0)
	r.add_child(r.lighthouse_beam)
	for spec in [[0.0, 260.0, 12.0]]:
		for side in [0.0, PI]:
			var turn := Node3D.new()
			turn.rotation.y = side
			r.lighthouse_beam.add_child(turn)
			var bm := ShaderMaterial.new()
			bm.shader = load("res://shaders/beam.gdshader")
			bm.set_shader_parameter("reach", spec[1])
			bm.set_shader_parameter("strength", 0.12)
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = spec[2]
			cone.height = spec[1]
			cone.radial_segments = 24
			cone.rings = 8
			cone.cap_bottom = false
			var mi := MeshInstance3D.new()
			mi.mesh = cone
			mi.material_override = bm
			mi.position = Vector3(spec[1] * 0.5, 0, 0)
			mi.rotation = Vector3(0, 0, PI / 2.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			turn.add_child(mi)
	glow(base + Vector3(0, 51.4, 0), Vector2(22, 22), 0.8, Color(1.0, 0.92, 0.65), 2.2)
	# the ferry, its two lanterns
	r.ferry = Node3D.new()
	r.ferry.position = Vector3(-190.0, SEA - 0.4, 70.0)
	r.add_child(r.ferry)
	var hull := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(11.0, 2.6, 3.4)
	hull.mesh = hb
	hull.material_override = mat("oak")
	hull.position = Vector3(0, 0.6, 0)
	r.ferry.add_child(hull)
	var mast := MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(0.2, 11.0, 0.2)
	mast.mesh = mb
	mast.material_override = mat("oak")
	mast.position = Vector3(0.6, 6.4, 0)
	r.ferry.add_child(mast)
	for p in [Vector3(0.6, 11.8, 0), Vector3(-4.8, 2.4, 0)]:
		var g := glow(p, Vector2(6.0, 6.0), 0.9, Color(1.0, 0.76, 0.44))
		g.get_parent().remove_child(g)
		r.ferry.add_child(g)
		g.position = p

# ---------------------------------------------------------------- each frame
func tick(dt: float) -> void:
	t += dt
	for f in flick:
		var l: OmniLight3D = f[0]
		l.light_energy *= 0.92 + 0.08 * sin(t * 9.0 + f[1] * 50.0) * sin(t * 2.3 + f[1] * 30.0)
	if vane != null:
		vane.rotation.y = 0.9 + sin(t * 0.25) * 0.5 + r.cur.get("rain", 0.0) * sin(t * 1.7) * 0.2

const Castle := preload("res://scripts/castle.gd")
