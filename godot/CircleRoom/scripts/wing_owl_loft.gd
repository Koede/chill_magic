extends "res://scripts/shell_props.gd"
## The Owl Loft, made as it is told (29 Dec 2026): straw, sloping rafters, five owls and one round window. The soft eaves and
## the cushions under them are the cloud-soft style's; in them stood stacked egg shapes for owls, yellow boxes for bales, a
## heap of yellow balls and a window of white slats. Now:
##   owls      four along the tie beam and the white one on its sill: a tawny, a barn owl, a great horned one and the
##             smallest, asleep on its neighbour. Folded wings, barred breasts, faces. They all turn their heads to you
##             together as you come near and keep them on you; they blink; the smallest opens its eyes, then shuts them
##   beam      the roof's own tie beam is their perch (the old posts and rail stood just behind it)
##   boxes     three nest boxes on the gable under them, each with its owner's name, straw coming out of the holes
##   straw     tied bales with a rug on the one you sit on, and a strewing of it on the floor you walk through
##   window    a real round window with the castle's hour in it; an iron lantern from the ridge in place of the white egg
##   board     by the door, the owls' opinions of their visitors, kept in tallies
## The floor you walk is as it was. `--noloftdress` shows the old room.

const BEAM_TOP := 1.76
const BEAM_Z := 0.5
## [x, y, z, facing, height, back, breast, bars, disc, eye, ear tufts]
const OWLS := [
	[1.66, BEAM_TOP, BEAM_Z, 0.12, 0.42, Color("8f6844"), Color("ecd8b4"), Color("a87c50"), Color("d8b888"), Color("d08a24"), false],
	[2.18, BEAM_TOP, BEAM_Z, 0.02, 0.4, Color("dcae68"), Color("faf4e6"), Color("f0e2c4"), Color("fffaf0"), Color("2c1c12"), false],
	[2.76, BEAM_TOP, BEAM_Z, -0.05, 0.54, Color("7c5a40"), Color("dcb27c"), Color("8a6240"), Color("c08c58"), Color("f29a28"), true],
	[2.965, BEAM_TOP, BEAM_Z, -0.12, 0.25, Color("a88a6c"), Color("f0e4d0"), Color("b89470"), Color("efe2cc"), Color("f0b830"), false],
	[0.27, 0.985, 2.0, PI / 2.0, 0.5, Color("f4f1ea"), Color("ffffff"), Color("d8d4ca"), Color("ffffff"), Color("f0c030"), false]]
const SMALL := 3      # the one who sleeps on its neighbour
const BOXES := [[1.86, "Quill"], [2.5, "The Duchess"], [3.14, "Hobnail"]]

var feather: StandardMaterial3D
var shiny: StandardMaterial3D
var straw_m: StandardMaterial3D
var stalk_m: StandardMaterial3D
var owls := []      # {head, lids, base (the way it faces), yaw, look, next, blink, slow}
var lamp_flame: MeshInstance3D
var _near := false

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noloftdress"):
		return
	cfg = {"L": 5.0, "W": 4.0, "H": 2.6, "seed": 77, "lamp_scale": 1.0}
	build_props_only(r)
	prop_materials()
	hide_old(["bale", "straw", "stalk", "owl", "round", "lampchain", "lampcup", "lampfoot", "glow_p", "prop_perch", "prop_high_perch"], [])
	_loft_materials()
	_bales()
	_strewn()
	for k in OWLS.size():
		_owl(k)
	box(oak, Vector3(0.24, 0.035, 1.0), Vector3(0.24, 0.9675, 2.0), 0.008)      # the white owl's sill, on the brackets the old perch had
	_boxes()
	_round_window()
	_board()
	_biscuits(Vector3(4.28, 0.5, 0.72))
	var plain := iron
	no_shadow[wax] = true
	iron = lamp_iron      # (the lamp's own light is in it: its plate would throw the floor into the dark)
	lamp_flame = lantern(2.5, 1.5, 2.3, 2.45, true)
	iron = plain
	flames.append([lamp_flame, 0.4])
	finish_props()

func _loft_materials() -> void:
	feather = StandardMaterial3D.new()
	feather.albedo_texture = _feather_picture()
	feather.vertex_color_use_as_albedo = true
	feather.vertex_color_is_srgb = true
	feather.roughness = 0.95
	feather.cull_mode = BaseMaterial3D.CULL_DISABLED
	shiny = StandardMaterial3D.new()
	shiny.vertex_color_use_as_albedo = true
	shiny.vertex_color_is_srgb = true
	shiny.roughness = 0.12
	shiny.metallic_specular = 0.7
	straw_m = StandardMaterial3D.new()
	straw_m.albedo_texture = _straw_picture()
	straw_m.uv1_triplanar = true
	straw_m.uv1_scale = Vector3.ONE * 1.7
	straw_m.roughness = 1.0
	stalk_m = Kit.flat(Color("e0bd6c"), 0.9)
	no_shadow[stalk_m] = true

# ---------------------------------------------------------------- straw

## straw as it packs: short pale stalks over the gold dark between them
func _straw_picture() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	img.fill(Color("8a6a34"))
	var r := RandomNumberGenerator.new()
	r.seed = 41
	for k in 1500:
		var p := Vector2(r.randf() * n, r.randf() * n)
		var a := r.randfn(0.0, 0.5)
		var d := Vector2(cos(a), sin(a))
		var c := Color("c89c4c").lerp(Color("f0d490"), r.randf()).darkened(0.25 * (1.0 - k / 1500.0))
		for i in r.randi_range(14, 46):
			var q := p + d * i
			img.set_pixel(posmod(int(q.x), n), posmod(int(q.y), n), c)
			img.set_pixel(posmod(int(q.x), n), posmod(int(q.y) + 1, n), c.darkened(0.12))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _stalk(p: Vector3, dir: Vector3, len_: float) -> void:
	beam(stalk_m, p, p + dir.normalized() * len_, 0.0045, 0.0, 0.0035)

## a tied bale: soft-edged, sagging a little between its twines, stalks standing out of it
func _bale(c: Vector3, size: Vector3, along_x := true) -> void:
	add(straw_m, soft_mesh(size, 0.06, 0.012), Transform3D(Basis.IDENTITY, c + Vector3(0, size.y / 2.0, 0)))
	var hemp := cloth_of("linen", Color("9a6a3c"), 0.1)
	var half := size / 2.0
	for s in [-1.0, 1.0]:
		var o: float = s * (half.x if along_x else half.z) * 0.5
		var pts := []
		var hw: float = (half.z if along_x else half.x) + 0.004
		var hh: float = half.y + 0.012
		for e in [[-1, -1], [-1, 0], [-1, 1], [0, 1], [1, 1], [1, 0], [1, -1], [-1, -1]]:
			var k := 0.93 if e[0] != 0 and e[1] != 0 else 1.0
			var side: float = e[0] * hw * k
			pts.append(c + Vector3(o if along_x else side, half.y + e[1] * hh * k, side if along_x else o))
		cord(hemp, pts, 0.006, 6)
	for k in 70:
		var on := rng.randi() % 5
		var u := rng.randf_range(-0.9, 0.9)
		var v := rng.randf_range(-0.85, 0.85)
		var p: Vector3
		var n: Vector3
		match on:
			0: p = Vector3(half.x, v * half.y, u * half.z); n = Vector3.RIGHT
			1: p = Vector3(-half.x, v * half.y, u * half.z); n = Vector3.LEFT
			2: p = Vector3(u * half.x, v * half.y, half.z); n = Vector3.BACK
			3: p = Vector3(u * half.x, v * half.y, -half.z); n = Vector3.FORWARD
			_: p = Vector3(u * half.x, half.y, v * half.z); n = Vector3.UP
		var d := n * 0.35 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.4), rng.randf_range(-1, 1))
		if d.dot(n) < 0.1:
			d += n * 0.5
		var at_ := c + Vector3(0, half.y, 0) + p - n * 0.012
		var len_ := rng.randf_range(0.05, 0.13)
		if at_.y + d.normalized().y * len_ < 0.01:
			d.y = absf(d.y)
		_stalk(at_, d, len_)

func _bales() -> void:
	_bale(Vector3(0.8, 0.0, 0.7), Vector3(1.2, 0.5, 0.8))
	_bale(Vector3(4.2, 0.0, 1.0), Vector3(1.0, 0.5, 1.4), false)
	_bale(Vector3(0.8, 0.0, 3.0), Vector3(1.0, 0.46, 0.7))
	# a rug folded over the one you sit on
	drape(cloth_of("wool_rug", Color("7fa0b8"), 0.4), spot(0.86, 0.36), 0.62, 0.795, 0.532, 0.0, 0.26, 3.0, 0.008)

## what the owls kick down: a thin drift in the middle of the floor, stalks lying every way over it and thinning out
func _strewn() -> void:
	var c := Vector3(2.45, 0.0, 2.15)
	var edge := func(a: float) -> float: return 0.46 + 0.07 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0 + 2.0) + 0.04 * sin(a * 11.0)
	add(straw_m, surf(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var rr: float = edge.call(a) * (1.0 - v)
		return c + Vector3(cos(a) * rr, 0.003 + 0.03 * (1.0 - pow(1.0 - v, 2.0)) + 0.005 * sin(a * 7.0 + v * 9.0) * v * (1.0 - v) * 4.0, sin(a) * rr), 48, 8, c - Vector3(0, 2, 0)), Transform3D.IDENTITY)
	for k in 560:
		var a := rng.randf() * TAU
		var rr: float = edge.call(a) * sqrt(rng.randf()) * (1.15 if k < 300 else 2.3)
		var p := c + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
		if p.x < 0.4 or p.x > 3.6 or p.z < 0.7 or p.z > 3.6:
			continue
		var in_: float = clampf(1.0 - rr / float(edge.call(a)), 0.0, 1.0)
		p.y = 0.008 + 0.03 * (1.0 - pow(1.0 - in_, 2.0))
		var way := rng.randf() * TAU
		_stalk(p, Vector3(cos(way), rng.randf_range(0.0, 0.12) if in_ > 0.0 else 0.0, sin(way)), rng.randf_range(0.09, 0.24))

# ---------------------------------------------------------------- the owls

## rows of feathers lying down over each other, pale, to be coloured by the bird: each a rounded tip with a dark edge and a quill
func _feather_picture() -> ImageTexture:
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var best := 1.0
			for row in range(2, -3, -1):      # the highest row that covers this point lies on top
				var shift := 16.0 if posmod(row, 2) == 1 else 0.0
				var cy := row * 32.0 + 26.0
				var cx := roundf((x - shift) / 32.0) * 32.0 + shift
				var dx := (x - cx) / 17.0
				var dy := (y - cy) / 25.0
				if y > cy:
					dy = 0.0
				var d := sqrt(dx * dx + dy * dy)
				if d <= 1.0 and y <= cy + 14.0:
					best = 0.94 - 0.42 * smoothstep(0.72, 1.0, d) - (0.12 if absf(x - cx) < 1.0 else 0.0)
					break
			img.set_pixel(x, y, Color(best, best, best))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## vertices of `mesh`, placed by `xf` and coloured (a Color, or a function of the vertex's uv), into `st`; the uv times
## `tile` (nothing: a plain part, no feathers)
func _put(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col, tile := Vector2.ZERO) -> void:
	var a := _flat(mesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv = a[Mesh.ARRAY_TEX_UV]
	var nb := xf.basis.inverse().transposed()
	for i in v.size():
		var q: Vector2 = uv[i] if uv != null else Vector2.ZERO
		st.set_color(col.call(q) if col is Callable else col)
		st.set_uv(q * tile if tile != Vector2.ZERO else Vector2(0.01, 0.28))
		st.set_normal((nb * n[i]).normalized())
		st.add_vertex(xf * v[i])

func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _done(st: SurfaceTool, m: Material, parent: Node3D, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = st.commit()
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _ball(rx: float, ry: float, rz: float, nu := 16, nv := 10) -> ArrayMesh:
	var k := "owlball|%.4f|%.4f|%.4f|%d" % [rx, ry, rz, nu]
	if not _blocks.has(k):
		_blocks[k] = surf(func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var p := (v - 0.5) * PI
			return Vector3(sin(a) * cos(p) * rx, sin(p) * ry, cos(a) * cos(p) * rz), nu, nv, Vector3.ZERO)
	return _blocks[k]

## one owl, its feet at the origin of its own node, looking along its +z
func _owl(k: int) -> void:
	var o: Array = OWLS[k]
	var h: float = o[4]
	var back: Color = o[5]
	var breast: Color = o[6]
	var bars: Color = o[7]
	var disc: Color = o[8]
	var node := Node3D.new()
	node.name = "owl_%d" % k
	node.transform = Transform3D(Basis(Vector3.UP, o[3]), Vector3(o[0], o[1], o[2]))
	if k == SMALL:      # leaning on its neighbour
		node.transform.basis = node.transform.basis * Basis(Vector3(0, 0, 1), 0.13)
	root.add_child(node)
	var girth := func(v: float) -> float:      # the body's half width at height v (0 its foot .. 1 its neck), of its height
		var pts := [[0.0, 0.09], [0.12, 0.17], [0.35, 0.222], [0.6, 0.226], [0.82, 0.19], [1.0, 0.14]]
		for i in pts.size() - 1:
			if v <= pts[i + 1][0]:
				var s: float = smoothstep(0.0, 1.0, (v - pts[i][0]) / (pts[i + 1][0] - pts[i][0]))
				return lerpf(pts[i][1], pts[i + 1][1], s)
		return 0.14
	var y0 := 0.045 * h
	var y1 := 0.74 * h
	var st := _tool()
	# the body, barred down the breast
	_put(st, surf(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var g: float = float(girth.call(v)) * h
		return Vector3(sin(a) * g, lerpf(y0, y1, v), cos(a) * g * 0.92 + 0.02 * h * sin(v * PI)), 28, 26, Vector3(0, h * 0.4, 0)), Transform3D.IDENTITY,
		func(q: Vector2) -> Color:
			var a := absf(wrapf(q.x, -0.5, 0.5))
			var bar := smoothstep(0.35, 0.75, 0.5 + 0.5 * sin(q.y * 46.0 + a * 9.0)) * clampf(1.15 - q.y * 0.75, 0.0, 1.0)
			return breast.lerp(bars, bar * 0.85), Vector2(6, 5))
	# the folded wings and the back: a cloak of feathers from the shoulders to the wing tips, open at the breast
	_put(st, surf(func(u: float, v: float) -> Vector3:
		var a := lerpf(0.92, TAU - 0.92, u)
		var rear := 0.5 - 0.5 * cos(a)      # 0 at the breast .. 1 at the back
		var low := lerpf(0.2, -0.05, smoothstep(0.3, 1.0, rear))
		var y := lerpf(low, 0.735, v)
		var g: float = float(girth.call(clampf((y - 0.045) / 0.695, 0.0, 1.0))) * lerpf(1.0, 1.1, smoothstep(0.0, 0.08, minf(u, 1.0 - u))) + 0.004
		g = maxf(g, 0.15 * smoothstep(0.35, 1.0, rear))
		return Vector3(sin(a) * g * h, y * h, (cos(a) * g * 0.95 + 0.012) * h), 30, 16, Vector3(0, h * 0.4, 0), false), Transform3D.IDENTITY,
		func(q: Vector2) -> Color:
			var band := 0.5 + 0.5 * sin(q.y * 30.0 + sin(q.x * 40.0) * 0.8)
			return back.darkened(0.22 * band * (1.0 - q.y * 0.5)).lightened(0.12 * absf(q.x - 0.5)), Vector2(7, 6))
	# the tail, down behind what it stands on
	_put(st, Kit.block(Vector3(0.16 * h, 0.26 * h, 0.03 * h), 0.008 * h), Transform3D(Basis(Vector3(1, 0, 0), 0.22), Vector3(0, -0.02 * h, -0.165 * h)), back.darkened(0.15))
	# feathered legs, and three toes each over the edge
	for s in [-1.0, 1.0]:
		_put(st, _ball(0.055 * h, 0.075 * h, 0.055 * h, 12, 6), Transform3D(Basis.IDENTITY, Vector3(s * 0.085 * h, 0.05 * h, 0.05 * h)), breast)
		for t_ in [-1.0, 0.0, 1.0]:
			var b := Basis(Vector3.UP, t_ * 0.4 + s * 0.1)
			_put(st, _ball(0.016 * h, 0.016 * h, 0.05 * h, 8, 6), Transform3D(b, Vector3(s * 0.085 * h, 0.014 * h, 0.075 * h) + b * Vector3(0, 0, 0.035 * h)), Color("b8924c"))
			_put(st, _ball(0.009 * h, 0.012 * h, 0.018 * h, 6, 4), Transform3D(b * Basis(Vector3(1, 0, 0), 0.7), Vector3(s * 0.085 * h, 0.006 * h, 0.075 * h) + b * Vector3(0, 0, 0.088 * h)), Color("2c221c"))
	_done(st, feather, node, "owl_body")
	# the head, on a pivot of its own
	var head := Node3D.new()
	head.name = "owl_head"
	head.position = Vector3(0, 0.755 * h, 0.012 * h)
	node.add_child(head)
	st = _tool()
	_put(st, _ball(0.192 * h, 0.168 * h, 0.172 * h, 26, 14), Transform3D(Basis.IDENTITY, Vector3(0, 0.055 * h, 0)),
		func(q: Vector2) -> Color: return back.lerp(breast, 0.35 * smoothstep(0.55, 0.2, q.y)).darkened(0.1 * (0.5 + 0.5 * sin(q.y * 40.0))), Vector2(6, 4))
	# the face: two shallow dishes of fine feathers side by side, a dark ruff round them, pale brows meeting over the beak
	for s in [-1.0, 1.0]:
		var face := Transform3D(Basis(Vector3.UP, s * 0.42) * Basis(Vector3(1, 0, 0), PI / 2.0 - 0.06), Vector3(s * 0.076 * h, 0.05 * h, 0.128 * h))
		_put(st, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.035, 0.026), Vector2(0.07, 0.03), Vector2(0.094, 0.036), Vector2(0.104, 0.026), Vector2(0.1, -0.02)]), 24), face * Transform3D(Basis.from_scale(Vector3.ONE * h), Vector3.ZERO), disc)
		_put(st, torus_mesh(0.1, 0.0075, 24), face * Transform3D(Basis.from_scale(Vector3.ONE * h), Vector3(0, 0.028 * h, 0)), back.darkened(0.45))
		_put(st, _ball(0.014 * h, 0.062 * h, 0.014 * h, 8, 6), Transform3D(Basis(Vector3(0, 0, 1), s * -0.62) * Basis(Vector3(1, 0, 0), -0.12), Vector3(s * 0.042 * h, 0.105 * h, 0.186 * h)), breast.lightened(0.3))
		if o[10]:      # the horned one's ears
			_put(st, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.03, 0.05), Vector2(0.016, 0.11), Vector2(0.0, 0.15)]), 10), Transform3D(Basis(Vector3(0, 0, 1), s * -0.42) * Basis(Vector3(1, 0, 0), -0.12) * Basis.from_scale(Vector3(h, h, h * 0.6)), Vector3(s * 0.108 * h, 0.17 * h, 0.03 * h)), back.darkened(0.2))
	_done(st, feather, head, "owl_face")
	# eyes and beak: wet and shiny
	st = _tool()
	for s in [-1.0, 1.0]:
		var e := Transform3D(Basis(Vector3.UP, s * 0.36), Vector3(s * 0.082 * h, 0.056 * h, 0.15 * h))
		_put(st, _ball(0.046 * h, 0.046 * h, 0.03 * h, 18, 10), e, o[9])
		_put(st, _ball(0.028 * h, 0.028 * h, 0.012 * h, 14, 8), e * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0225 * h)), Color("0c0a09"))
		_put(st, _ball(0.007 * h, 0.007 * h, 0.004 * h, 8, 6), e * Transform3D(Basis.IDENTITY, Vector3(0.012 * h, 0.014 * h, 0.0335 * h)), Color.WHITE)
	_put(st, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.023, 0.02), Vector2(0.014, 0.05), Vector2(0.0, 0.075)]), 12), Transform3D(Basis(Vector3(1, 0, 0), PI - 0.5) * Basis.from_scale(Vector3.ONE * h), Vector3(0, 0.032 * h, 0.172 * h)), Color("4a3c30") if k != 1 else Color("e8c8a0"))
	_done(st, shiny, head, "owl_eyes").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the lids, shown for a blink or for as long as it sleeps: feathered, with the dark line where they meet
	st = _tool()
	for s in [-1.0, 1.0]:
		var e := Transform3D(Basis(Vector3.UP, s * 0.36), Vector3(s * 0.082 * h, 0.056 * h, 0.15 * h))
		_put(st, _ball(0.05 * h, 0.05 * h, 0.041 * h, 18, 10), e, disc.darkened(0.12))
		_put(st, _ball(0.044 * h, 0.005 * h, 0.008 * h, 12, 6), e * Transform3D(Basis.IDENTITY, Vector3(0, -0.018 * h, 0.035 * h)), back.darkened(0.6))
	var lids := _done(st, feather, head, "owl_lids")
	lids.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lids.visible = k == SMALL
	owls.append({"node": node, "head": head, "lids": lids, "base": float(o[3]), "yaw": 0.0, "pitch": 0.0, "was": Vector3.ONE * 9.0, "look": 0.0, "next": 2.0 + k * 1.7, "blink": 1.0 + k * 1.3, "slow": [2.6, 3.2, 2.0, 2.4, 1.7][k], "awake": 0.0})

func _your_eye() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	return room.to_local(cam.global_position if cam != null else room.player.global_position)

func _process(delta: float) -> void:
	super._process(delta)
	if owls.is_empty() or room.player == null:
		return
	var eye := _your_eye()
	for k in owls.size():
		var o: Dictionary = owls[k]
		var at_: Vector3 = o.node.position + Vector3(0, OWLS[k][4] * 0.8, 0)
		var d := eye - at_
		var flat := Vector2(d.x, d.z).length()
		var sees := flat < 3.4
		if sees:      # an owl's head goes nearly all the way round
			o.look = clampf(wrapf(atan2(d.x, d.z) - float(o.base), -PI, PI), -2.5, 2.5)
		else:
			o.next -= delta
			if o.next <= 0.0:
				o.next = rng.randf_range(4.0, 11.0)
				o.look = rng.randf_range(-1.3, 1.3)
		var pitch := clampf(atan2(-d.y, maxf(flat, 0.3)), -0.35, 0.5) if sees else 0.0
		var shut := false
		if k == SMALL:      # it looks you over when you come close, decides, and goes back to sleep
			o.awake = o.awake + delta if flat < 1.7 else 0.0
			shut = not (o.awake > 0.4 and o.awake < 5.0)
			if shut:
				o.look = -0.35
				pitch = 0.3
		# an owl cannot move its eyes: its head goes, in one quick turn, and stops dead. It waits a moment before it bothers
		# to follow you, and works out how far off you are by putting its head on one side
		o.mull = float(o.get("mull", 0.0)) - delta
		var goal := Vector3(o.look, pitch, 0.3 if k == SMALL and shut else float(o.get("tilt", 0.0)))
		var held: Vector3 = o.get("goal", Vector3.ZERO)
		if shut or (o.mull <= 0.0 and goal.distance_to(held) > 0.09):
			o.goal = goal
			held = goal
			o.mull = rng.randf_range(0.12, 0.5)
			if sees and not shut:
				o.tilt = rng.randf_range(-0.42, 0.42) if rng.randf() < 0.3 else 0.0
		var q: float = 2.2 if shut else float(o.slow) * 3.6
		var turn := Vector3(o.yaw, o.pitch, float(o.get("roll", 0.0)))
		var vel: Vector3 = o.get("vel", Vector3.ZERO)
		var steps := clampi(ceili(delta / 0.016), 1, 8)
		var h := minf(delta, 0.128) / steps
		for i in steps:
			vel += ((held - turn) * q * q - vel * 1.75 * q) * h
			turn += vel * h
		o.vel = vel
		o.yaw = turn.x
		o.pitch = turn.y
		o.roll = turn.z
		if flat < 4.0:      # close enough to see it breathe (further off it keeps still, and the lamp's shadows with it)
			var br := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * (1.25 if shut else 1.8) + k * 1.9)
			o.node.scale = Vector3(1.0 + 0.012 * br, 1.0 + 0.004 * br, 1.0 + 0.014 * br)
		var now := turn
		if now.distance_to(o.was) > 0.004:      # (a head that has stopped is left still, so the lamp's shadows need not be drawn again)
			o.was = now
			o.head.basis = Basis(Vector3.UP, now.x) * Basis(Vector3(1, 0, 0), now.y) * Basis(Vector3(0, 0, 1), now.z)
		o.blink -= delta
		if o.blink < -0.14:
			o.blink = rng.randf_range(2.5, 7.0)
		o.lids.visible = shut or o.blink < 0.0

# ---------------------------------------------------------------- what else is theirs

## the nest boxes on the gable: boarded, pitched lids, a round door with straw coming out of it, a peg, a name
func _boxes() -> void:
	var board := Kit.pbr("old_wood_floor", Color("d6c4a4"), 0.9, 0.8, 0.0, 0.85)
	for b in BOXES:
		var f := spot(b[0], 0.0, 0.0, 0.98)
		var w := 0.44
		var h := 0.42
		var d := 0.27
		ospan(board, f, Vector3(-w / 2.0 - 0.03, -0.05, 0.0), Vector3(w / 2.0 + 0.03, h + 0.09, 0.02), 0.004)
		for k in 4:      # the front's boards, the hole over the two middle ones
			ospan(board, f, Vector3(-w / 2.0 + 0.002, k * h / 4.0 + 0.001, 0.02), Vector3(w / 2.0 - 0.002, (k + 1) * h / 4.0 - 0.001, d), 0.005)
		beam(oak, f * Vector3(0.0, h + 0.075, 0.0), f * Vector3(0.0, h + 0.012, d + 0.05), w + 0.07, 0.006, 0.022)      # the lid, falling to the front
		var hole := f * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(0.0, 0.245, d))
		add(iron_dark(), Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.088, 0.0), Vector2(0.0, 0.0015)]), 24), hole)
		add(oak, torus_mesh(0.09, 0.011, 28), hole)
		rod(oak, f * Vector3(0.0, 0.1, d - 0.01), f * Vector3(0.0, 0.1, d + 0.09), 0.01, 10)
		for k in 16:
			var a := rng.randf_range(PI * 1.1, PI * 1.9)
			var p := f * Vector3(cos(a) * 0.07, 0.245 + sin(a) * 0.07, d - 0.01)
			_stalk(p, Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.25), 1.0), rng.randf_range(0.05, 0.1))
		ospan(brass, f, Vector3(-0.1, 0.028, d - 0.001), Vector3(0.1, 0.072, d + 0.004), 0.002)
		_words(b[1], f * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, d + 0.0055)), 40, 0.0007, Color(0.16, 0.1, 0.05), "IMFellEnglish-Regular")
	block_rect(2.5, 0.14, 1.72, 0.27)

func _words(text: String, xf: Transform3D, size: int, px: float, c: Color, font := "Caveat-Variable") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://art/fonts/%s.ttf" % font)
	l.font_size = size
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.line_spacing = 0.0
	l.shaded = true
	l.double_sided = false
	l.transform = xf
	l.name = "loft_words"
	root.add_child(l)
	return l

## the round window on the roofs: the style's own padded ring and bars, and the castle's sky in it (the wings' window shader)
func _round_window() -> void:
	var kit = room.style.kit if room.style != null else null
	var at_ := Vector3(L, 1.72, 1.55)
	var rr := 0.34
	if kit != null and kit.has_method("_window") and kit.has_method("_merge"):
		var list := []
		kit._window(kit, at_, Vector3(-1, 0, 0), rr, list)
		kit._merge(list)
	var n := 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in n:
		for p in [Vector2.ZERO, Vector2.from_angle(TAU * (k + 1) / n), Vector2.from_angle(TAU * k / n)]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(0.5 + p.x * 0.5, 0.5 - p.y * 0.5))
			st.add_vertex(Vector3(p.x * rr, p.y * rr, 0.0))
	var pane := MeshInstance3D.new()
	pane.name = "win_loft"
	pane.mesh = st.commit()
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), at_ + Vector3(-0.069, 0.0, 0.0))
	root.add_child(pane)
	var m: ShaderMaterial = room._window(pane)
	m.set_shader_parameter("uMirror", 1.0)
	m.set_shader_parameter("uSide", 0.0)
	m.set_shader_parameter("uSea", 0.0)
	m.set_shader_parameter("uForest", 1.0)
	m.set_shader_parameter("uRain", 0.35 if RainyDay.raining() else 0.12)
	m.set_shader_parameter("uT", Vector3(0.45, 0.0, 0.0))
	pane.material_override = m
	WindowSky.apply(m, hour(), RainyDay.raining())

## the owls' opinions of their visitors, by the door
func _board() -> void:
	var f := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3(0, 0, 1), -0.02), Vector3(0.82, 1.3, W))
	var w := 0.62
	var h := 0.46
	ospan(Kit.flat(Color("2e3834"), 0.9), f, Vector3(-w / 2.0, -h / 2.0, 0.0), Vector3(w / 2.0, h / 2.0, 0.012), 0.0)
	for s in [-1.0, 1.0]:
		ospan(oak, f, Vector3(-w / 2.0 - 0.035, s * h / 2.0 - 0.018, 0.0), Vector3(w / 2.0 + 0.035, s * h / 2.0 + 0.018, 0.024), 0.004)
		ospan(oak, f, Vector3(s * w / 2.0 - 0.018, -h / 2.0, 0.0), Vector3(s * w / 2.0 + 0.018, h / 2.0, 0.023), 0.004)
	var chalk := Color(0.95, 0.94, 0.88)
	_words("Visitors", f * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.155, 0.0135)), 64, 0.001, chalk)
	var l := _words("acceptable\ntoo loud\ntried to pat\nbrought biscuits", f * Transform3D(Basis.IDENTITY, Vector3(-0.25, -0.045, 0.0135)), 52, 0.00098, chalk)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var m := Kit.flat(Color("efece0"), 0.95)
	no_shadow[m] = true
	var counts := [7, 13, 11, 4]
	for row in 4:
		var x := 0.055
		var y := 0.051 - row * 0.0638
		for k in counts[row]:
			var strike: bool = k % 5 == 4
			var c := Vector3(x - 0.021 if strike else x, y, 0.0128)
			add(m, block_mesh(Vector3(0.0035, 0.05 if strike else 0.034, 0.0008), 0.0), f * Transform3D(Basis(Vector3(0, 0, 1), 1.05 if strike else rng.randf_range(-0.12, 0.12)), c))
			x += 0.009 if strike else 0.0105

## a tin of owl biscuits on the far bale, its lid off, three left out for whoever is brave
func _biscuits(c: Vector3) -> void:
	var tin := Kit.flat(Color("5f7f74"), 0.45, 0.2)
	turned(tin, PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.085, 0.004), Vector2(0.088, 0.012), Vector2(0.088, 0.13), Vector2(0.084, 0.13), Vector2(0.084, 0.07), Vector2(0.0, 0.07)]), c, 28)
	ring(tin, c + Vector3(0, 0.13, 0), 0.087, 0.004, Basis.IDENTITY, 28)
	add(tin, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.016), Vector2(0.086, 0.016), Vector2(0.092, 0.012), Vector2(0.092, 0.0), Vector2(0.088, 0.0), Vector2(0.086, 0.01), Vector2(0.0, 0.01)]), 28), Transform3D(Basis(Vector3(0, 0, 1), 1.12), c + Vector3(-0.115, 0.088, 0.03)))
	var bis := Kit.pbr("oak", Color("f0c078"), 0.1, 0.3, 0.0, 0.95)
	var o := PackedVector2Array()
	for k in 10:
		o.append(Vector2(cos(TAU * k / 10.0) * 0.024, sin(TAU * k / 10.0) * 0.018))
	for e in [[0.0, 0.074, 0.02, 0.0], [0.03, 0.08, -0.03, 1.0], [-0.03, 0.078, -0.01, 2.2], [0.14, 0.008, 0.06, 0.4], [0.17, 0.008, 0.11, 1.9], [0.11, 0.008, 0.12, 2.7]]:
		add(bis, Kit.prism(o, 0.0, 0.009, 0.002), Transform3D(Basis(Vector3.UP, e[3]) * Basis(Vector3(1, 0, 0), -PI / 2.0), c + Vector3(e[0], e[1], e[2])))

## (wing_check.gd) five owls, all where they were said good evening to, all looking at you; the old shapes put away
func check(c: Node) -> void:
	c.ok("five owls", owls.size() == 5)
	var left := 0
	for n in room.get_child(0).find_children("owl*", "MeshInstance3D", true, false):
		left += 1 if n.visible else 0
	c.ok("the egg shapes are put away", left == 0, left)
	c.ok("the small one sleeps against its neighbour", (owls[SMALL].node.position - owls[2].node.position).length() < 0.25)
	var was: Vector3 = room.player.global_position
	room.player.global_position = room.to_global(Vector3(2.9, 1.62, 1.9))
	var eye := _your_eye()
	for i in 400:
		_process(0.02)
	var turned_ := 0
	for k in owls.size():
		var d: Vector3 = eye - owls[k].node.position
		if k != SMALL and Vector2(d.x, d.z).length() < 3.4 and absf(wrapf(atan2(d.x, d.z) - float(owls[k].base) - float(owls[k].yaw), -PI, PI)) < 0.2:
			turned_ += 1
	room.player.global_position = was
	c.ok("the other four turn their heads to you", turned_ == 4, turned_)
