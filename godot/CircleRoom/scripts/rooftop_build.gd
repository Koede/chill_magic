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
const DOOR_Z := -21.3      # the hall's door onto the balcony, midway between two of its tall windows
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
var glass_mat: StandardMaterial3D
var lantern_glow: MeshInstance3D
var lantern_light: OmniLight3D
var t := 0.0
var glow_shader: Shader = preload("res://shaders/glow.gdshader")
const RoofDress := preload("res://scripts/rooftop_dress.gd")
## the near things built for real by rooftop_dress.gd (18 Dec 2026); --noroofdress keeps the old block versions to compare
var dress := not OS.get_cmdline_user_args().has("--noroofdress")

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
	if dress:
		RoofDress.new().build(r, H, DECK, TOWER, DOOR_Z)
	_windows()
	_forest()
	_far()

# ---------------------------------------------------------------- materials
## real scanned PBR sets: the game's own wall sets (model/polish/tex) and the roof's (model/roof/tex, CREDITS.md there)
const WALLS := "res://model/polish/tex/"
const ROOF := "res://model/roof/tex/"

func _tx(folder: String, part: String) -> Texture2D:
	return load(folder + "/" + part + ".jpg")

func _stone(wall: String, tint: Color, moss := 0.35, size := 2.4, top := ROOF + "flags", top_tint := Color(0.82, 0.82, 0.8)) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/rooftop_stone.gdshader")
	for p in [["wall_albedo", wall, "albedo"], ["wall_normal", wall, "normal"], ["wall_rough", wall, "rough"],
			["top_albedo", top, "albedo"], ["top_normal", top, "normal"], ["top_rough", top, "rough"]]:
		s.set_shader_parameter(p[0], _tx(p[1], p[2]))
	s.set_shader_parameter("moss_albedo", _tx(WALLS + "moss", "albedo"))
	s.set_shader_parameter("tint", tint)
	s.set_shader_parameter("top_tint", top_tint)
	s.set_shader_parameter("moss", moss)
	s.set_shader_parameter("wall_size", size)
	r.stone_mats.append(s)
	return s

## a textured material for the smaller things (wood, iron, brass), laid triplanar so the hand-made shapes need no UVs
func _pbr(folder: String, tint: Color, metal := 0.0, scale := 1.0, rough_k := 1.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_texture = _tx(folder, "albedo")
	s.albedo_color = tint
	s.normal_enabled = true
	s.normal_texture = _tx(folder, "normal")
	s.roughness_texture = _tx(folder, "rough")
	s.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	s.roughness = rough_k
	s.metallic = metal
	s.uv1_triplanar = true
	s.uv1_world_triplanar = true
	s.uv1_scale = Vector3.ONE * scale
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return s

func _slate(cone_at := Vector3.INF, down := Vector2.ZERO) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/rooftop_slate.gdshader")
	var folder := ROOF + ("scales" if cone_at != Vector3.INF else "slates")
	s.set_shader_parameter("slate_albedo", _tx(folder, "albedo"))
	s.set_shader_parameter("slate_normal", _tx(folder, "normal"))
	s.set_shader_parameter("slate_rough", _tx(folder, "rough"))
	s.set_shader_parameter("moss_albedo", _tx(WALLS + "moss", "albedo"))
	if cone_at != Vector3.INF:
		s.set_shader_parameter("cone", 1.0)
		s.set_shader_parameter("centre", cone_at)
		s.set_shader_parameter("size", 1.4)
		s.set_shader_parameter("moss", 0.12)
	else:
		s.set_shader_parameter("down", down)
	r.stone_mats.append(s)
	return s

func mat(key: String) -> Material:
	if cache.has(key):
		return cache[key]
	var out: Material
	if key.begins_with("slate_"):
		var dirs := {"px": Vector2(1, 0), "nx": Vector2(-1, 0), "pz": Vector2(0, 1), "nz": Vector2(0, -1)}
		out = _slate(Vector3.INF, dirs[key.trim_prefix("slate_")])
	elif key.begins_with("cone_"):
		out = _slate(cones[int(key.trim_prefix("cone_"))])
	else:
		match key:
			"stone": out = _stone(WALLS + "castle_wall_slates", Color(0.92, 0.9, 0.88))
			"stone_dark": out = _stone(WALLS + "castle_wall_slates", Color(0.62, 0.62, 0.66), 0.25, 1.6)
			"stone_warm": out = _stone(WALLS + "rustic_stone_wall", Color(0.86, 0.82, 0.78), 0.2, 2.2)
			"cliff": out = _stone(ROOF + "rock", Color(0.7, 0.72, 0.74), 0.55, 9.0, ROOF + "rock", Color(0.7, 0.75, 0.7))
			"lead":
				# old roof lead: a dull pale-grey patina, not a polished sheet (by day the glossy one read as blue plastic)
				var s := _stone(ROOF + "lead", Color(0.56, 0.58, 0.58), 0.0, 1.8, ROOF + "lead", Color(0.56, 0.58, 0.58))
				s.set_shader_parameter("metal", 0.12)
				s.set_shader_parameter("rough_k", 1.35)
				s.set_shader_parameter("streaks", 0.3)
				out = s
			"candle": out = _pbr(WALLS + "plaster_limewash", Color(0.98, 0.94, 0.84), 0.0, 3.0)
			"oak": out = _pbr(ROOF + "weathered_oak", Color(0.62, 0.5, 0.42), 0.0, 0.9)
			"soffit": out = _pbr(WALLS + "old_wood_floor", Color(0.85, 0.74, 0.62), 0.0, 0.7)      # the boards under a cap
			"iron": out = _pbr(ROOF + "iron", Color(0.32, 0.31, 0.3), 0.75, 1.6, 0.9)
			"brass": out = _pbr(WALLS + "brass_aged", Color(1, 1, 1), 1.0, 2.0)
			"copper": out = _pbr(WALLS + "copper_hammered", Color(0.55, 0.85, 0.72), 0.6, 2.0)      # verdigris
			"grass": out = _pbr(ROOF + "grass", Color(0.45, 0.5, 0.45), 0.0, 0.25)
			"plaster": out = _stone(WALLS + "dressed_stone", Color(0.86, 0.84, 0.8), 0.15, 2.6)
			"ridge": out = _stone(WALLS + "castle_wall_slates", Color(0.36, 0.38, 0.42), 0.15, 0.9, WALLS + "castle_wall_slates", Color(0.36, 0.38, 0.42))      # clay-free slate ridge stones
			"dressed": out = _stone(WALLS + "dressed_stone", Color(0.8, 0.79, 0.76), 0.1, 1.3, WALLS + "dressed_stone", Color(0.8, 0.79, 0.76))
			_: out = _pbr(WALLS + "castle_wall_slates", Color(0.6, 0.6, 0.6))
	cache[key] = out
	return out

## a flat shape (a closed outline in x/y) cut from plate `depth` thick, standing on z 0..depth. Godot's front faces wind
## clockwise, so each triangle's cross product points into the solid
static func plate(outline: PackedVector2Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(outline)
	for side in [0.0, depth]:
		var n := Vector3(0, 0, 1) if side > 0.0 else Vector3(0, 0, -1)
		for i in range(0, tris.size(), 3):
			var q := [outline[tris[i]], outline[tris[i + 1]], outline[tris[i + 2]]]
			var p := [Vector3(q[0].x, q[0].y, side), Vector3(q[1].x, q[1].y, side), Vector3(q[2].x, q[2].y, side)]
			var order := [0, 1, 2] if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) < 0.0 else [0, 2, 1]
			for k in order:
				st.set_normal(n)
				st.add_vertex(p[k])
	var cnt := outline.size()
	var area := 0.0
	for i in cnt:
		area += outline[i].cross(outline[(i + 1) % cnt])
	for i in cnt:
		var a := outline[i]
		var b := outline[(i + 1) % cnt]
		var out := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized() * (1.0 if area > 0.0 else -1.0)
		var quad := [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, depth), Vector3(a.x, a.y, depth)]
		for tri in [[0, 1, 2], [0, 2, 3]]:
			var g: Vector3 = (quad[tri[1]] - quad[tri[0]]).cross(quad[tri[2]] - quad[tri[0]])
			var order: Array = tri if g.dot(out) < 0.0 else [tri[0], tri[2], tri[1]]
			for k in order:
				st.set_normal(out)
				st.add_vertex(quad[k])
	return st.commit()

func cone_key(centre: Vector3) -> String:
	cones.append(centre)
	return "cone_%d" % (cones.size() - 1)

## a soft round snowflake
func flake_tex() -> Texture2D:
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.0)])
	gt.gradient = gr
	return gt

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

func win(at: Vector3, normal: Vector3, w: float, h: float, lit_p := 0.7, colour := Color(0, 0, 0, -1), dressed := true) -> void:
	var c := colour
	if c.a < 0.0:
		c = WARM[rng.randi() % WARM.size()] * rng.randf_range(0.75, 1.15)
		c.a = 1.0 if rng.randf() < lit_p else 0.0
	wins.append([at + normal * 0.03, normal, w, h, c])
	if dressed:
		surround(at, normal, w, h)

## the dressed stone round a window, in real pieces: two jambs, a projecting sill on corbels, the arched head of
## voussoirs with a keystone (the glass is arched over its top 28%), and a stone mullion and transom in the wider ones.
## The glass stays a little behind the face of the dressings, so every window sits in a reveal.
func surround(at: Vector3, n: Vector3, w: float, h: float) -> void:
	var yaw := atan2(n.x, n.z)
	var along := Vector3(n.z, 0.0, -n.x)
	var jw := clampf(w * 0.16, 0.08, 0.2)
	var d := 0.16 if w > 0.5 else 0.1
	var face := at + n * (d / 2.0)
	var spring := h * 0.72 - h / 2.0      # the arch springs here, from the window's middle
	for sx in [-1.0, 1.0]:
		m.box("dressed", face + along * sx * (w / 2.0 + jw / 2.0) + Vector3(0, (spring - h / 2.0) / 2.0 - 0.02, 0), Vector3(jw, spring + h / 2.0 + 0.04, d), yaw)
	# the sill, deeper than the dressings, its drip edge out from the wall, on two corbels
	m.box("dressed", at + n * (d * 0.75) + Vector3(0, -h / 2.0 - 0.05, 0), Vector3(w + jw * 2.6, 0.1, d * 1.5), yaw)
	if w > 0.5:
		for sx in [-1.0, 1.0]:
			m.box("dressed", at + n * (d * 0.45) + along * sx * (w / 2.0) + Vector3(0, -h / 2.0 - 0.16, 0), Vector3(0.12, 0.12, d * 0.9), yaw)
	# the head: voussoirs round the half-ellipse of the arch, the middle one a keystone
	var rx := w / 2.0 + jw / 2.0
	var ry := h * 0.28 + jw / 2.0
	var count := 7 if w > 0.5 else 5
	for k in count:
		var a0 := PI * k / count
		var a1 := PI * (k + 1) / count
		var p0 := Vector2(cos(a0) * rx, sin(a0) * ry)
		var p1 := Vector2(cos(a1) * rx, sin(a1) * ry)
		var mid := (p0 + p1) / 2.0
		var key := k == count / 2
		var len := p0.distance_to(p1) * 1.02
		var tilt := atan2(p1.y - p0.y, p1.x - p0.x)
		var c := face + along * mid.x + Vector3(0, spring + mid.y, 0) + n * (0.02 if key else 0.0)
		var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
		_rotbox("dressed", c, Vector3(len, jw * (1.35 if key else 1.0), d + (0.04 if key else 0.0)), bs)
	if w > 0.7:
		m.box("dressed", face + Vector3(0, -0.04, 0), Vector3(0.075, h - 0.06, d * 0.7), yaw)
		m.box("dressed", face + Vector3(0, h * 0.42 - h / 2.0, 0), Vector3(w, 0.06, d * 0.7), yaw)

func _rotbox(key: String, at: Vector3, size: Vector3, bs: Basis) -> void:
	var hs := size / 2.0
	var p := []
	for i in 8:
		p.append(at + bs * Vector3(hs.x if i & 1 else -hs.x, hs.y if i & 2 else -hs.y, hs.z if i & 4 else -hs.z))
	for f in [[1, 3, 7, 5, Vector3.RIGHT], [0, 4, 6, 2, Vector3.LEFT], [2, 6, 7, 3, Vector3.UP], [0, 1, 5, 4, Vector3.DOWN], [4, 5, 7, 6, Vector3.BACK], [0, 2, 3, 1, Vector3.FORWARD]]:
		m.quad(key, p[f[0]], p[f[1]], p[f[2]], p[f[3]], bs * f[4])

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
	# a wrought-iron storm lantern: a base tray, four corner posts, a hipped cap with a ring finial, four panes of glass
	# (seen as glass from every side, below included) and a candle with its flame inside
	m.box("iron", at + Vector3(0, -0.18, 0), Vector3(0.22, 0.03, 0.22))
	m.box("iron", at + Vector3(0, -0.205, 0), Vector3(0.16, 0.03, 0.16))
	m.box("iron", at + Vector3(0, 0.19, 0), Vector3(0.24, 0.025, 0.24))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			m.box("iron", at + Vector3(sx * 0.1, 0.0, sz * 0.1), Vector3(0.03, 0.38, 0.03))
			m.beam("iron", at + Vector3(sx * 0.12, 0.2, sz * 0.12), at + Vector3(0, 0.33, 0), 0.025, 0.025)
	m.cyl("iron", at + Vector3(0, 0.32, 0), 0.035, 0.05, 8)
	m.cyl("iron", at + Vector3(0, 0.37, 0), 0.05, 0.012, 10, 0.05)
	m.box("iron", at + Vector3(0, -0.02, 0), Vector3(0.2, 0.012, 0.012))
	m.box("iron", at + Vector3(0, -0.02, 0), Vector3(0.012, 0.012, 0.2))
	m.cyl("candle", at + Vector3(0, -0.165, 0), 0.028, 0.12, 10)
	if glass_mat == null:
		glass_mat = StandardMaterial3D.new()
		glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_mat.albedo_color = Color(1.0, 0.9, 0.72, 0.18)
		glass_mat.emission_enabled = true
		glass_mat.emission = Color(1.0, 0.62, 0.28)
		glass_mat.emission_energy_multiplier = 0.6
		glass_mat.roughness = 0.05
		glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pane := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.19, 0.35, 0.19)
	pane.mesh = bm
	pane.material_override = glass_mat
	pane.position = at
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(pane)
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.016
	fm.height = 0.06
	flame.mesh = fm
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(1.0, 0.78, 0.42) * 3.0
	flame.material_override = lm
	flame.position = at + Vector3(0, -0.07, 0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(flame)
	var l := lamp(at, energy, range_, Color(1.0, 0.68, 0.34), false, 1.3)
	return l

func post_lantern(base: Vector3, height := 1.5, energy := 1.0) -> OmniLight3D:
	m.box("iron", base + Vector3(0, height / 2.0 - 0.2, 0), Vector3(0.07, height - 0.4, 0.07))
	return lantern(base + Vector3(0, height, 0), energy)

## the rafters under a cone cap (18 Dec 2026): `n` of them from the eave up to a boss at the apex, just under the
## boarded lining, so looking up from under the cap shows how it is framed. `plate_r` > 0 also lays a ring of short
## beams (the wall plate) at that radius where posts carry it
func rafters(base: Vector3, rad: float, h: float, n: int, w: float, plate_r := 0.0) -> void:
	var lin := func(rho: float) -> float: return base.y - 0.03 + (h - 0.1) * (1.0 - rho / (rad * 0.995))
	for k in n:
		var a := TAU * (k + 0.5) / n
		var d := Vector3(cos(a), 0, sin(a))
		var r0 := rad * 0.96
		var r1 := rad * 0.1
		var p0 := Vector3(base.x, 0, base.z) + d * r0
		var p1 := Vector3(base.x, 0, base.z) + d * r1
		p0.y = lin.call(r0) - w * 0.55
		p1.y = lin.call(r1) - w * 0.55
		m.beam("oak", p0, p1, w * 0.8, w)
	m.cyl("oak", Vector3(base.x, lin.call(rad * 0.1) - w * 1.6, base.z), rad * 0.11, w * 1.6, 12)
	if plate_r > 0.0:
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			m.beam("oak", Vector3(base.x + cos(a0) * plate_r, lin.call(plate_r) - w * 1.2, base.z + sin(a0) * plate_r),
				Vector3(base.x + cos(a1) * plate_r, lin.call(plate_r) - w * 1.2, base.z + sin(a1) * plate_r), w * 0.9, w * 0.9)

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
## the land round the castle (18 Dec 2026; it had been one flat green box with a ruler-straight edge over the sea):
## rolling turf that lies flat only where the castle and the greenhouse stand on it, a headland edge that wanders, and a
## rock face that falls from it to the sea, all one mesh in the stone shader (grass on whatever faces up, the scanned rock
## on whatever is steep). The old boxes stay underneath, far off, as the rest of the land.
const LAND_X := Vector2(-58.0, 96.0)
const LAND_Z := Vector2(-160.0, 140.0)
var land_noise := FastNoiseLite.new()

func _n(x: float, z: float, f: float, seed_ := 0) -> float:
	land_noise.seed = 7 + seed_
	return land_noise.get_noise_2d(x * f, z * f) * 0.5 + 0.5

## where the headland's edge is, at z: always west of the old box's face (x = -30), so that face stays inside the rock
func edge_x(z: float) -> float:
	return -31.5 - 15.0 * pow(_n(0.0, z, 1.2, 3), 1.6) - 3.0 * _n(0.0, z, 5.0, 4)

## how high the ground is at x, z: flat (G) where the castle and the greenhouse stand, a slow roll of up to ~3 m away from
## them, a lip at the headland's edge, then the fall to the sea
func ground_y(x: float, z: float) -> float:
	var out_x := maxf(maxf(-16.0 - x, x - 36.0), 0.0)
	var out_z := maxf(maxf(-40.0 - z, z - 30.0), 0.0)
	var castle := smoothstep(0.0, 14.0, Vector2(out_x, out_z).length())
	var gh := smoothstep(6.5, 13.0, Vector2(x + 22.0, z - 10.0).length())
	var rim := 1.0 - smoothstep(LAND_X.y - 22.0, LAND_X.y - 2.0, x)
	rim *= smoothstep(LAND_Z.x + 2.0, LAND_Z.x + 22.0, z) * (1.0 - smoothstep(LAND_Z.y - 22.0, LAND_Z.y - 2.0, z))
	var roll := 3.2 * pow(_n(x, z, 1.6), 1.4) + 0.5 * _n(x, z, 7.0, 1)
	var y := G + roll * castle * gh * rim
	var ex := edge_x(z)
	if x < ex + 4.0:
		y += 0.5 * smoothstep(ex + 4.0, ex + 1.0, x) * gh      # the turf humps a little at the lip
	if x < ex:
		var d := ex - x
		y -= d * (3.6 + 1.6 * _n(x, z, 9.0, 2)) + 1.5 * _n(x, z, 4.0, 5) * minf(d, 1.0)
		y = maxf(y, SEA - 7.0 + 2.0 * _n(x, z, 5.0, 6))
	return y

func _ground() -> void:
	land_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	land_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	land_noise.fractal_octaves = 4
	land_noise.frequency = 0.01
	m.box("grass", Vector3(180, G - 2.08, -10), Vector3(420, 4, 300))
	m.box("cliff", Vector3(180, (G - 4.0 + SEA - 6.0) / 2.0, -10), Vector3(420, G - 4.0 - (SEA - 6.0), 300))
	var nx := 129
	var nz := 151
	var P := []
	for j in nz:
		var z := lerpf(LAND_Z.x, LAND_Z.y, float(j) / (nz - 1))
		for i in nx:
			# finer columns towards the cliff, where the ground changes fastest
			var t := float(i) / (nx - 1)
			var x := lerpf(LAND_X.x, LAND_X.y, pow(t, 1.35))
			var y := ground_y(x, z)
			# the rock face is not a ruled surface: push its points about a little, along x, by how far down they are
			var fall := clampf((G - y) / 8.0, 0.0, 1.0)
			x += (_n(x, z, 11.0, 8) - 0.5) * 2.4 * fall
			P.append(Vector3(x, y, z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := []
	for j in nz:
		for i in nx:
			var a: Vector3 = P[j * nx + maxi(i - 1, 0)]
			var b: Vector3 = P[j * nx + mini(i + 1, nx - 1)]
			var c: Vector3 = P[maxi(j - 1, 0) * nx + i]
			var d: Vector3 = P[mini(j + 1, nz - 1) * nx + i]
			var n := (d - c).cross(b - a).normalized()
			N.append(n if n.y >= 0.0 else -n)
	for j in nz - 1:
		for i in nx - 1:
			var k := j * nx + i
			for tri in [[k, k + 1, k + nx + 1], [k, k + nx + 1, k + nx]]:
				var p0: Vector3 = P[tri[0]]
				var g: Vector3 = (P[tri[1]] - p0).cross(P[tri[2]] - p0)
				var order: Array = tri if g.dot(N[tri[0]]) < 0.0 else [tri[0], tri[2], tri[1]]
				for q in order:
					st.set_normal(N[q])
					st.add_vertex(P[q])
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = st.commit()
	var lm := _stone(ROOF + "rock", Color(0.72, 0.72, 0.7), 0.25, 7.0, ROOF + "grass", Color(0.5, 0.6, 0.42))
	lm.set_shader_parameter("top_size", 3.2)
	lm.set_shader_parameter("streaks", 0.6)
	land.material_override = lm
	r.add_child(land)
	# boulders of the same rock at the headland's lip and on the turf, sunk a third of their height into it
	var boulders := MeshInstance3D.new()
	boulders.name = "Boulders"
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sm := SphereMesh.new()
	sm.radial_segments = 12
	sm.rings = 7
	var sa := sm.get_mesh_arrays()
	var verts: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = sa[Mesh.ARRAY_INDEX]
	var br := RandomNumberGenerator.new()      # its own dice, so the rest of the roof's (windows, trees) come out as before
	br.seed = 5
	for k in 70:
		var z := br.randf_range(-120.0, 110.0)
		var x := edge_x(z) + br.randf_range(0.6, 5.0) if k < 50 else br.randf_range(-28.0, 60.0)
		if k >= 50 and ground_y(x, z) - G < 0.6:
			continue      # out on the turf only where it rolls, not on the castle's flat
		var size := Vector3(br.randf_range(0.7, 2.2), br.randf_range(0.5, 1.3), br.randf_range(0.7, 2.0))
		var yaw := br.randf() * TAU
		var at := Vector3(x, ground_y(x, z) + size.y * 0.15, z)
		var pts := PackedVector3Array()
		for v in verts:
			var bump := 0.75 + 0.5 * _n(v.x * 60.0 + k * 13.0, v.z * 60.0 + v.y * 40.0, 1.0, 9)
			pts.append(at + Basis(Vector3.UP, yaw) * (v * 2.0 * bump * size))
		for i in range(0, idx.size(), 3):
			var a := pts[idx[i]]
			var b := pts[idx[i + 1]]
			var c := pts[idx[i + 2]]
			var n := (b - a).cross(c - a).normalized()
			if n.dot((a + b + c) / 3.0 - at) < 0.0:
				n = -n
				var t := b
				b = c
				c = t
			# Godot's front faces wind clockwise: the cross product of a front face points in
			for q in [a, c, b]:
				bst.set_normal(n)
				bst.add_vertex(q)
	boulders.mesh = bst.commit()
	boulders.material_override = _stone(ROOF + "rock", Color(0.74, 0.74, 0.72), 0.15, 3.5, ROOF + "rock", Color(0.7, 0.72, 0.68))
	r.add_child(boulders)
	# the rocks the castle stands on, nearer the sea
	for i in 14:
		var a := rng.randf_range(0.0, TAU)
		var d := rng.randf_range(2.0, 14.0)
		# out in the water off the headland's (wandering) edge
		var sz := -10.0 + sin(a) * 60.0
		m.cyl("cliff", Vector3(minf(-27.0 + cos(a) * d - 6.0, edge_x(sz) - 9.0 - d * 0.5), SEA - 4.0, sz), rng.randf_range(2.0, 5.0), rng.randf_range(9.0, 26.0), 7, rng.randf_range(0.8, 2.2))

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
			m.box("stone_warm", Vector3(x, ys + 0.25, zc), Vector3(1.5, 1.9, 1.4))      # down into the slope, no gap at its foot
			m.roof(Vector3(x, 0.0, zc), 1.7, 0.95, ys + 1.1, ys + 1.85, 0.0, false, true)
			win(Vector3(x, ys + 0.45, zc + s * 0.7), Vector3(0, 0, s), 0.6, 0.85, 0.6)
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
	# the lantern hangs from a wrought bracket let into the turret wall beside the door
	var ld := Vector3(-sin(deg_to_rad(38.0)), 0.0, -cos(deg_to_rad(38.0)))
	var wall_at := Vector3(c.x, 0.0, c.z) + ld * 1.5
	var tip := wall_at + ld * 0.55
	m.beam("iron", wall_at + Vector3(0, 2.75, 0), tip + Vector3(0, 2.75, 0), 0.04, 0.04)
	m.beam("iron", wall_at + Vector3(0, 2.4, 0), tip * 0.55 + wall_at * 0.45 + Vector3(0, 2.75, 0), 0.025, 0.025)
	m.box("iron", wall_at + Vector3(0, 2.6, 0) + ld * 0.04, Vector3(0.1, 0.5, 0.1))
	m.box("iron", tip + Vector3(0, 2.67, 0), Vector3(0.015, 0.16, 0.015))
	lantern(tip + Vector3(0, 2.2, 0), 0.9, 6.0)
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
	win(c + Vector3(cos(bay), 0, sin(bay)) * 3.2 + Vector3(0, 4.3, 0), Vector3(cos(bay), 0, sin(bay)), 2.3, 2.3, 1.0, Color(1.0, 0.66, 0.32, 1.0), false)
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
		m.box("oak", Vector3(c.x + sx, H + 1.575, c.y), Vector3(0.16, 3.15, 0.16))      # up to the cap's wall plate
	if not dress:
		m.box("oak", Vector3(c.x, H + 2.55, c.y), Vector3(1.6, 0.2, 0.2))
		m.cyl("brass", Vector3(c.x, H + 1.35, c.y), 0.36, 0.6, 18, 0.12)
		m.box("iron", Vector3(c.x, H + 1.1, c.y), Vector3(0.05, 0.3, 0.05))
	# the posts carry a ring of wall plate under the cap, and the cap's rafters bear on it
	m.cone(cone_key(Vector3(c.x, H + 2.85, c.y)), Vector3(c.x, H + 2.85, c.y), 1.3, 1.0, 16)
	rafters(Vector3(c.x, H + 2.85, c.y), 1.3, 1.0, 8, 0.08, 0.62)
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
	# (18 Dec 2026: these windows had been surrounds standing on the slates with nothing round them; each now has its
	# dormer, a wall dormer rising from the wall's face with stone cheeks back into the roof and its own slate gable)
	for x in [-10.5, -6.8, -4.3]:
		dormer(x, -24.15, 3.0, -24.2, (6.9 - 3.0) / 4.9)
		win(Vector3(x, 4.2, -24.15), Vector3(0, 0, 1), 0.8, 1.3, 0.7)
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

## a wall dormer on a roof that falls towards +z (its eave at eave_z, eave_y, rising k per metre back): the front wall in
## the wall's plane at face_z, stone cheeks back to where they meet the slates, a slate gable roof with oak bargeboards
## and fascias over it
func dormer(x: float, face_z: float, eave_y: float, eave_z: float, k: float) -> void:
	var hw := 0.75
	var wall_top := eave_y + 2.25
	var ridge := wall_top + 0.72
	var ov := 0.2      # the roof's overhang, front and sides
	var slope_z := func(y: float) -> float: return eave_z - (y - eave_y) / k
	m.box("stone_warm", Vector3(x, (eave_y - 0.4 + wall_top) / 2.0, face_z - 0.15), Vector3(hw * 2.0, wall_top - eave_y + 0.4, 0.3))
	var zc: float = slope_z.call(wall_top)
	for s in [-1.0, 1.0]:
		var cx: float = x + s * hw
		m.quad("stone_warm", Vector3(cx, eave_y - 0.4, face_z), Vector3(cx, wall_top, face_z), Vector3(cx, wall_top, zc), Vector3(cx, eave_y - 0.4, slope_z.call(eave_y - 0.4)), Vector3(s, 0, 0))
	# the gable over the front wall
	m.tri("stone_warm", Vector3(x - hw, wall_top, face_z), Vector3(x + hw, wall_top, face_z), Vector3(x, ridge, face_z), Vector3(0, 0, 1))
	var zf := face_z + ov
	var ze: float = slope_z.call(wall_top - 0.05)
	var zr: float = slope_z.call(ridge)
	for s in [-1.0, 1.0]:
		var ex: float = x + s * (hw + ov)
		var n := Vector3(s * (ridge - wall_top + 0.05), hw + ov, 0).normalized()
		m.quad("slate_%s" % ("px" if s > 0 else "nx"), Vector3(ex, wall_top - 0.05, zf), Vector3(x, ridge, zf), Vector3(x, ridge, zr), Vector3(ex, wall_top - 0.05, ze), n)
		# the soffit under the overhang, the fascia along the eave and the bargeboard up the gable
		m.quad("soffit", Vector3(ex, wall_top - 0.07, zf), Vector3(x + s * hw, wall_top - 0.02, zf), Vector3(x + s * hw, wall_top - 0.02, ze), Vector3(ex, wall_top - 0.07, ze), Vector3(0, -1, 0))
		m.beam("oak", Vector3(ex, wall_top - 0.1, zf), Vector3(ex, wall_top - 0.1, ze), 0.04, 0.14)
		m.beam("oak", Vector3(ex, wall_top - 0.12, zf + 0.02), Vector3(x, ridge - 0.06, zf + 0.02), 0.05, 0.18)
	m.beam("ridge", Vector3(x, ridge + 0.04, zf), Vector3(x, ridge + 0.04, zr), 0.14, 0.1)

# ---------------------------------------------------------------- the library's north hall, with the Top Balcony against it
func _hall() -> void:
	wall(2.9, 13.4, -36.0, -14.2, 7.5)
	m.roof(Vector3(8.15, 0.0, -25.1), 21.8, 5.25, 7.5, 11.5, 0.0, false)
	# its tall windows, the library burning behind them; and the rows below the balcony
	for i in 6:
		var z := -33.9 + 3.6 * i
		win(Vector3(2.9, 5.1, z), Vector3(-1, 0, 0), 1.5, 4.2, 0.95, Color(1.0, 0.72, 0.38, 1.0))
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
	if not dress:
		var door := Vector3(2.88, H + 1.55, -21.0)
		win(door, Vector3(-1, 0, 0), 1.5, 3.1, 1.0, Color(1.0, 0.7, 0.36, 1.0), false)
		m.box("stone", Vector3(2.9, H + 1.6, -21.0 - 0.85), Vector3(0.3, 3.3, 0.22))
		m.box("stone", Vector3(2.9, H + 1.6, -21.0 + 0.85), Vector3(0.3, 3.3, 0.22))
		m.box("stone", Vector3(2.9, H + 3.35, -21.0), Vector3(0.3, 0.25, 1.9))
		m.box("oak", Vector3(2.86, H + 1.55, -21.0), Vector3(0.07, 0.07, 1.55))
		m.box("oak", Vector3(2.86, H + 1.55, -21.0), Vector3(0.07, 3.1, 0.07))
	lamp(Vector3(2.2, H + 2.2, DOOR_Z), 1.0, 5.0, Color(1.0, 0.7, 0.38), false, 0.0, false)
	things.append({"at": Vector3(2.85, H + 1.4, DOOR_Z if dress else -21.0), "range": 2.4, "half": Vector3(0.3, 1.4, 0.8), "cone": 0.7, "words": "cross the Moon Bridge to the Moonwell Pavilion",
		"act": func():
			r._once("door_creak_open", -8.0)
			Castle.travel(r, "moonwell-pavilion/bridge")})
	# the bench against the wall, a blanket on it, and a little table with tea
	if not dress:
		m.box("oak", Vector3(2.35, H + 0.46, -23.0), Vector3(0.5, 0.07, 1.4))
		m.box("oak", Vector3(2.62, H + 0.8, -23.0), Vector3(0.07, 0.65, 1.4))
		for dz in [-0.6, 0.6]:
			m.box("oak", Vector3(2.35, H + 0.22, -23.0 + dz), Vector3(0.45, 0.44, 0.07))
		m.box("copper", Vector3(2.32, H + 0.52, -23.1), Vector3(0.42, 0.05, 0.9), 0.1)
	block(Vector2(2.3, -22.6), 0.5)
	block(Vector2(2.3, -23.4), 0.5)
	if not dress:
		m.cyl("oak", Vector3(0.7, H, -23.1), 0.34, 0.72, 16)
		m.cyl("oak", Vector3(0.7, H, -23.1), 0.07, 0.7, 10)
		m.cyl("stone_dark", Vector3(0.7, H + 0.72, -23.1), 0.2, 0.02, 12)
		m.cyl("brass", Vector3(0.7, H + 0.74, -23.1), 0.12, 0.2, 14, 0.07)
		m.cyl("copper", Vector3(0.52, H + 0.74, -23.2), 0.05, 0.06, 10)
		m.cyl("copper", Vector3(0.88, H + 0.74, -22.98), 0.05, 0.06, 10)
	block(Vector2(0.7, -23.1), 0.4)
	smoke_at(Vector3(0.85, H + 0.92, -23.06) if dress else Vector3(0.7, H + 0.95, -23.1), 0.18)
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
	if not dress:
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
		m.box("oak", Vector3(tx + cos(a) * 3.35, DECK + 1.965, tz + sin(a) * 3.35), Vector3(0.26, 3.93, 0.26))      # up to the wall plate
		m.beam("oak", Vector3(tx + cos(a) * 3.35, DECK + 3.4, tz + sin(a) * 3.35), Vector3(tx + cos(a + PI / 3.0) * 3.35, DECK + 3.4, tz + sin(a + PI / 3.0) * 3.35), 0.2, 0.22)
	m.cone(cone_key(Vector3(tx, DECK + 3.5, tz)), Vector3(tx, DECK + 3.5, tz), 4.4, 3.2, 28)
	rafters(Vector3(tx, DECK + 3.5, tz), 4.4, 3.2, 18, 0.16, 3.35)
	m.cyl("copper", Vector3(tx, DECK + 6.5, tz), 0.2, 0.5, 8, 0.0)
	m.box("iron", Vector3(tx, DECK + 7.4, tz), Vector3(0.05, 1.6, 0.05))
	# the weathervane, a wren
	vane = Node3D.new()
	vane.position = Vector3(tx, DECK + 8.0, tz)
	r.add_child(vane)
	var iron := mat("iron")
	# a wren cut from iron plate in profile (cocked tail, round body, a sharp little beak) on the arrow's rod, the arrow's
	# feathered tail behind it and its point ahead
	var wren := PackedVector2Array([Vector2(0.42, 0.13), Vector2(0.3, 0.17), Vector2(0.24, 0.22), Vector2(0.17, 0.24), Vector2(0.08, 0.2),
		Vector2(-0.05, 0.16), Vector2(-0.18, 0.15), Vector2(-0.3, 0.34), Vector2(-0.37, 0.33), Vector2(-0.28, 0.1),
		Vector2(-0.2, 0.02), Vector2(-0.05, -0.04), Vector2(0.06, -0.03), Vector2(0.05, -0.08), Vector2(0.09, -0.08),
		Vector2(0.11, -0.02), Vector2(0.22, 0.02), Vector2(0.3, 0.1)])
	var feather := PackedVector2Array([Vector2(-0.55, 0.0), Vector2(-0.75, 0.13), Vector2(-0.9, 0.13), Vector2(-0.74, 0.0), Vector2(-0.9, -0.13), Vector2(-0.75, -0.13)])
	var point := PackedVector2Array([Vector2(0.95, 0.0), Vector2(0.78, 0.08), Vector2(0.8, 0.0), Vector2(0.78, -0.08)])
	for shape in [wren, feather, point]:
		var mi := MeshInstance3D.new()
		mi.mesh = plate(shape, 0.012)
		mi.position = Vector3(0, 0, -0.006)
		mi.material_override = iron
		vane.add_child(mi)
	var rodm := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012
	cm.bottom_radius = 0.012
	cm.height = 1.7
	rodm.mesh = cm
	rodm.rotation = Vector3(0, 0, PI / 2.0)
	rodm.material_override = iron
	vane.add_child(rodm)
	# the star table in the middle of the deck, and a brass spyglass
	if not dress:
		m.cyl("stone_warm", Vector3(tx, DECK, tz), 0.55, 0.9, 16, 0.45)
		m.cyl("brass", Vector3(tx, DECK + 0.9, tz), 0.5, 0.05, 20)
	block(TOWER, 0.65, DECK)
	var sg := Vector3(tx - 1.7, DECK, tz + 1.3)
	if not dress:
		for k in 3:
			var a := TAU * k / 3.0 + 0.4
			m.beam("oak", sg + Vector3(0, 1.1, 0), sg + Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), 0.05, 0.05)
		m.beam("brass", sg + Vector3(0.45, 1.2, -0.3), sg + Vector3(-0.55, 1.5, 0.35), 0.1, 0.1)
		m.beam("brass", sg + Vector3(-0.55, 1.5, 0.35), sg + Vector3(-0.8, 1.56, 0.5), 0.14, 0.14)
	block(Vector2(sg.x, sg.z), 0.4, DECK)
	lantern(Vector3(tx + 3.2, DECK + 2.9, tz - 0.95), 0.9, 7.0)
	m.box("iron", Vector3(tx + 3.2, DECK + 3.61, tz - 0.95), Vector3(0.015, 0.68, 0.015))      # its hanger, up to the wall plate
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
	win(o + Vector3(-1.8, 17.5, 0.2), Vector3(-1, 0, 0), 0.7, 3.2, 1.0, Color(0.7, 0.8, 1.0, 1.0), false)
	# the greenhouse in the garden far below: a low brick plinth, a cast-iron frame of glazing bars and a ridged glass
	# roof, lit from inside by its warm lamps among the green
	var gc := Vector3(-22.0, G, 10.0)
	m.box("stone_warm", gc + Vector3(0, 0.3, 0), Vector3(9.0, 0.6, 4.2))
	var eave := 2.4
	var ridge := 3.7
	for sx in range(-9, 10):
		var x := gc.x + sx * 0.5
		for sz in [-1.0, 1.0]:
			m.box("iron", Vector3(x, G + 0.6 + (eave - 0.6) / 2.0, gc.z + sz * 2.08), Vector3(0.05, eave - 0.6, 0.05))
			m.beam("iron", Vector3(x, G + eave, gc.z + sz * 2.08), Vector3(x, G + ridge, gc.z), 0.05, 0.05)
	for sz in [-1.0, 1.0]:
		m.beam("iron", Vector3(gc.x - 4.5, G + eave, gc.z + sz * 2.08), Vector3(gc.x + 4.5, G + eave, gc.z + sz * 2.08), 0.09, 0.09)
		m.beam("iron", Vector3(gc.x - 4.5, G + 1.4, gc.z + sz * 2.08), Vector3(gc.x + 4.5, G + 1.4, gc.z + sz * 2.08), 0.05, 0.05)
	m.beam("iron", Vector3(gc.x - 4.6, G + ridge + 0.06, gc.z), Vector3(gc.x + 4.6, G + ridge + 0.06, gc.z), 0.12, 0.12)
	for sx in [-1.0, 1.0]:
		for sz in [-1.5, -0.5, 0.5, 1.5]:
			var top := G + eave + (ridge - eave) * (1.0 - absf(sz) / 2.08)
			m.box("iron", Vector3(gc.x + sx * 4.5, G + 0.6 + (top - G - 0.6) / 2.0, gc.z + sz), Vector3(0.05, top - G - 0.6, 0.05))
	# the glass, a thin shell over the frame: walls and both pitches
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.75, 0.86, 0.82, 0.22)
	glass.roughness = 0.08
	glass.metallic_specular = 0.9
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gm := Mesh_.new()
	for sz in [-1.0, 1.0]:
		gm.quad("glass", Vector3(gc.x - 4.5, G + 0.6, gc.z + sz * 2.1), Vector3(gc.x + 4.5, G + 0.6, gc.z + sz * 2.1), Vector3(gc.x + 4.5, G + eave, gc.z + sz * 2.1), Vector3(gc.x - 4.5, G + eave, gc.z + sz * 2.1), Vector3(0, 0, sz))
		gm.quad("glass", Vector3(gc.x - 4.5, G + eave, gc.z + sz * 2.1), Vector3(gc.x + 4.5, G + eave, gc.z + sz * 2.1), Vector3(gc.x + 4.5, G + ridge, gc.z), Vector3(gc.x - 4.5, G + ridge, gc.z), Vector3(0, 1.6, sz).normalized())
	for sx in [-1.0, 1.0]:
		gm.quad("glass", Vector3(gc.x + sx * 4.52, G + 0.6, gc.z - 2.1), Vector3(gc.x + sx * 4.52, G + 0.6, gc.z + 2.1), Vector3(gc.x + sx * 4.52, G + eave, gc.z + 2.1), Vector3(gc.x + sx * 4.52, G + eave, gc.z - 2.1), Vector3(sx, 0, 0))
		gm.tri("glass", Vector3(gc.x + sx * 4.52, G + eave, gc.z - 2.1), Vector3(gc.x + sx * 4.52, G + eave, gc.z + 2.1), Vector3(gc.x + sx * 4.52, G + ridge, gc.z), Vector3(sx, 0, 0))
	gm.commit(r, func(_k): return glass, false)
	# inside: benches of potted green and a few young trees, and its lamps
	for sz in [-1.2, 1.2]:
		m.box("oak", gc + Vector3(0, 0.95, sz), Vector3(8.0, 0.08, 0.9))
		for k in 14:
			m.cyl("grass", gc + Vector3(-3.7 + k * 0.57, 1.0, sz + rng.randf_range(-0.2, 0.2)), rng.randf_range(0.14, 0.26), rng.randf_range(0.25, 0.6), 7, 0.05)
	for k in 3:
		var tp := gc + Vector3(-3.0 + k * 3.0, 0.6, 0.0)
		m.cyl("oak", tp, 0.06, 1.4, 6)
		m.cyl("grass", tp + Vector3(0, 1.2, 0), 0.7, 1.3, 9, 0.15)
	for k in 3:
		lamp(gc + Vector3(-3.0 + k * 3.0, 2.2, 0.0), 1.4, 5.5, Color(1.0, 0.82, 0.5), false, 0.0)
	glow(gc + Vector3(0, 2.0, 0), Vector2(14.0, 5.0), 0.18, Color(0.85, 1.0, 0.6))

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
## a conifer (Sitka spruce and hemlock, as on the headland): a trunk and tiers of drooping, ragged boughs, each tier a
## skirt whose rim dips and whose edge is notched into separate bough tips, with a shaded underside. `seed` varies it.
func conifer_mesh(seed: int) -> ArrayMesh:
	var rr := RandomNumberGenerator.new()
	rr.seed = seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hgt := 12.0
	# the trunk, showing below the lowest boughs
	var seg := 7
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p := [Vector3(cos(a0) * 0.32, 0, sin(a0) * 0.32), Vector3(cos(a1) * 0.32, 0, sin(a1) * 0.32), Vector3(cos(a1) * 0.08, hgt * 0.9, sin(a1) * 0.08), Vector3(cos(a0) * 0.08, hgt * 0.9, sin(a0) * 0.08)]
		var n0 := Vector3(cos(a0), 0, sin(a0))
		var n1 := Vector3(cos(a1), 0, sin(a1))
		for v in [[p[0], n0], [p[2], n1], [p[1], n1], [p[0], n0], [p[3], n0], [p[2], n1]]:
			st.set_color(Color(0.22, 0.15, 0.1))
			st.set_normal(v[1])
			st.add_vertex(v[0])
	var tiers := 6 + rr.randi() % 3
	var tips := 9
	for k in tiers:
		var f := float(k) / tiers
		# each tier a short wide skirt whose rim hangs below the next tier's foot, so the tree reads as layered boughs
		var y_rim := hgt * (0.1 + 0.78 * f)
		var y_top := y_rim + hgt * (0.2 - 0.06 * f) + (hgt * 0.12 if k == tiers - 1 else 0.0)
		var rad := (2.7 * pow(1.0 - f, 0.9) + 0.35) * rr.randf_range(0.85, 1.12)
		var turn := rr.randf_range(0.0, TAU)
		var shade := 0.62 + 0.38 * f      # the inner, lower boughs darker
		var rim := []
		for i in tips * 2:
			var a := turn + TAU * i / (tips * 2)
			var tip := i % 2 == 0
			var rd := rad * (rr.randf_range(0.75, 1.3) if tip else 0.5) 
			var dip := (rr.randf_range(0.4, 0.9) if tip else 0.1) * rad * 0.45
			rim.append(Vector3(cos(a) * rd, y_rim - dip + rr.randf_range(-0.1, 0.1), sin(a) * rd))
		var apex := Vector3(rr.randf_range(-0.15, 0.15), y_top, rr.randf_range(-0.15, 0.15))
		var under := Vector3(0, y_rim + rad * 0.3, 0)
		for i in rim.size():
			var a: Vector3 = rim[i]
			var b: Vector3 = rim[(i + 1) % rim.size()]
			var na := (Vector3(a.x, 0, a.z).normalized() * 0.75 + Vector3.UP * 0.66).normalized()
			var nb := (Vector3(b.x, 0, b.z).normalized() * 0.75 + Vector3.UP * 0.66).normalized()
			var c := Color(shade, shade, shade)
			for v in [[apex, Vector3.UP, c], [b, nb, c * 0.92], [a, na, c * 0.92]]:
				st.set_color(v[2])
				st.set_normal(v[1])
				st.add_vertex(v[0])
			var cu := Color(0.32, 0.32, 0.32)
			for v in [[under, Vector3.DOWN], [a, (na + Vector3.DOWN).normalized()], [b, (nb + Vector3.DOWN).normalized()]]:
				st.set_color(cu)
				st.set_normal(v[1])
				st.add_vertex(v[0])
	return st.commit()

func _forest() -> void:
	var tm := StandardMaterial3D.new()
	tm.albedo_texture = _tx(WALLS + "moss", "albedo")
	tm.normal_enabled = true
	tm.normal_texture = _tx(WALLS + "moss", "normal")
	tm.albedo_color = Color(0.26, 0.4, 0.3)
	tm.vertex_color_use_as_albedo = true
	tm.roughness = 0.95
	tm.uv1_triplanar = true
	tm.uv1_world_triplanar = true
	tm.uv1_scale = Vector3.ONE * 0.6
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	# three kinds of tree, a third of the forest each
	var kinds := [[], [], []]
	for i in spots.size():
		kinds[i % 3].append(spots[i])
	for kind in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = conifer_mesh(101 + kind * 17)
		var list: Array = kinds[kind]
		mm.instance_count = list.size()
		for i in list.size():
			var sc := rng.randf_range(0.8, 1.9)
			var p: Vector2 = list[i]
			var bs := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(sc, sc * rng.randf_range(0.95, 1.35), sc))
			mm.set_instance_transform(i, Transform3D(bs, Vector3(p.x, ground_y(p.x, p.y) - 0.3, p.y)))
			var g := rng.randf_range(0.7, 1.25)
			mm.set_instance_color(i, Color(0.78 * g, 0.92 * g, 0.84 * g))
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = tm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(inst)
	# a few cottage lights between the trees, and one farm lantern
	for p in [Vector3(70, 1.5, 24), Vector3(112, 1.5, -40), Vector3(140, 1.5, 70), Vector3(52, 1.4, -62)]:
		glow(p + Vector3(0, ground_y(p.x, p.z), 0), Vector2(3.0, 3.0), 0.8, Color(1.0, 0.7, 0.35))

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
	# the ferry: a planked hull, pointed at the bow and round at the stern, its sides falling in to the keel; a deckhouse,
	# a black funnel and a mast with its lantern
	var fm := Mesh_.new()
	var deck := []      # the deck edge, round from the bow
	for k in 13:
		var t := float(k) / 12.0
		var x := 5.6 - 11.0 * t
		var w := 1.75 * sqrt(clampf((5.6 - x) / 2.6, 0.0, 1.0)) if x > 3.0 else 1.75 - 0.25 * clampf((-x - 3.5) / 2.0, 0.0, 1.0)
		deck.append(Vector2(x, w))
	for k in deck.size() - 1:
		var a0: Vector2 = deck[k]
		var a1: Vector2 = deck[k + 1]
		for sz in [-1.0, 1.0]:
			var top0 := Vector3(a0.x, 1.9 + 0.25 * clampf((a0.x - 2.0) / 3.6, 0.0, 1.0), sz * a0.y)
			var top1 := Vector3(a1.x, 1.9 + 0.25 * clampf((a1.x - 2.0) / 3.6, 0.0, 1.0), sz * a1.y)
			var bot0 := Vector3(a0.x * 0.94, -0.6, sz * a0.y * 0.35)
			var bot1 := Vector3(a1.x * 0.94, -0.6, sz * a1.y * 0.35)
			var out: Vector3 = (top1 - top0).cross(bot0 - top0).normalized() * sz
			if out.z * sz < 0.0:
				out = -out
			fm.quad("hull", top0, top1, bot1, bot0, out)
			fm.quad("deckwood", Vector3(a0.x, 1.85, 0), Vector3(a1.x, 1.85, 0), Vector3(a1.x, 1.85, sz * a1.y * 0.96), Vector3(a0.x, 1.85, sz * a0.y * 0.96), Vector3.UP)
	var stern: Vector2 = deck[deck.size() - 1]
	fm.quad("hull", Vector3(stern.x, 1.9, -stern.y), Vector3(stern.x, 1.9, stern.y), Vector3(stern.x * 0.94, -0.6, stern.y * 0.35), Vector3(stern.x * 0.94, -0.6, -stern.y * 0.35), Vector3(-1, 0, 0))
	fm.box("paint", Vector3(-1.2, 2.75, 0), Vector3(3.6, 1.8, 2.4))
	fm.box("deckwood", Vector3(-1.2, 3.72, 0), Vector3(3.9, 0.14, 2.7))
	fm.cyl("funnel", Vector3(-1.6, 3.8, 0), 0.38, 2.2, 14)
	fm.cyl("deckwood", Vector3(1.6, 1.85, 0), 0.11, 10.2, 8, 0.07)
	fm.beam("deckwood", Vector3(1.6, 8.0, -1.4), Vector3(1.6, 8.0, 1.4), 0.08, 0.08)
	var fmats := {"hull": _pbr(ROOF + "weathered_oak", Color(0.3, 0.22, 0.18), 0.0, 0.7), "deckwood": mat("oak"),
		"paint": _pbr(WALLS + "plaster_limewash", Color(0.9, 0.88, 0.82), 0.0, 1.0), "funnel": _pbr(ROOF + "iron", Color(0.12, 0.12, 0.12), 0.4, 1.0)}
	fm.commit(r.ferry, func(k): return fmats[k], false)
	for p in [Vector3(1.6, 12.2, 0), Vector3(-1.2, 2.9, 1.3)]:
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
