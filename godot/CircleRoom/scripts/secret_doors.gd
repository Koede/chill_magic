extends "res://scripts/passage_faces.gd"
## The castle's own secret ways, made to look like what you do to them (29 Dec 2026). "Press the plaster between the tall
## windows", said the Scriptorium, and there stood an oak door in a stone arch with "A wall that gives" on a sign over it;
## ten rooms had one. castle.gd hangs one of these instead of a door and a sign (Castle.dress); what you can do there, where
## you stand and where it leads are untouched, and the words still come up when you look at it.
##   press       the Bindery: a standing press as tall as you, books in it, on hinges, its arc worn into the flags
##   plaster     the Scriptorium: limewash, a hair's breadth of shadow round it, and a place worn by hands
##   rose        the Portrait Hall: a tall panel with a carved rose
##   trunk       the Undercroft: an old trunk, not quite against the wall, and a low dark gap behind it
##   grating     the Tide Cistern: an iron grating on a crack in the rock
##   ferns       the Cliff Garden: a curtain of ferns over a split in the stone
##   drawers     the Cartographer's Room: a wall of little labelled drawers, and a big one marked 'Misc.'
##   tapestry    Charms, and the Crooked Stair behind it: a night of gold stars on a rod
##   rope        the Bell Gallery: nothing but Small Tom's rope (wing_bell_gallery.gd)
##   pillar      the Hall of Pillars: one pillar half in the wall, and warm
## `--plaindoors` shows the doors as they were.

const LOOKS := {"bindery/chute": "press", "scriptorium/chute": "plaster", "portrait-hall/whisper": "rose", "undercroft/green": "trunk", "tide-cistern/drip": "grating",
	"cliff-garden/cave": "ferns", "cartographers-room/closet": "drawers", "charms/stair": "tapestry", "crooked-stair/charms": "tapestry",
	"bell-gallery/nook": "rope", "pillar-hall/cell": "pillar"}
const F := Transform3D.IDENTITY

var foot: Vector3
var warm: OmniLight3D
var hot: StandardMaterial3D

static func look(id: String, key: String) -> String:
	return LOOKS.get(id + "/" + key, "")

## `at` and `facing` as Castle.door_at has them: the middle of its foot, on the wall
func hang(r: Node3D, what: String, at_: Vector3, facing: float) -> void:
	name = "Secret " + what
	room = r
	r.add_child(self)
	foot = at_
	root = Node3D.new()
	root.name = "door " + what
	root.position = at_
	root.rotation.y = deg_to_rad(facing)
	r.add_child(root)
	rng.seed = hash(what + r.name)
	base_materials()
	prop_materials()
	match what:
		"press": _press()
		"plaster": _plaster()
		"rose": _rose()
		"trunk": _trunk()
		"grating": _grating()
		"ferns": _ferns()
		"drawers": _drawer_wall()
		"tapestry": _tapestry()
		"pillar": _warm_pillar()
		"rope": _wainscot()
	flush()

func _process(delta: float) -> void:
	t += delta
	if warm != null:      # it breathes, slowly
		var k := 0.5 + 0.5 * sin(t * 0.7)
		warm.light_energy = 0.09 + 0.07 * k
		hot.emission_energy_multiplier = 0.012 + 0.02 * k

func _dark() -> Material:
	return Kit.flat(Color("0b0908"), 1.0)

# ------------------------------------------------------------------ the Bindery

func _press() -> void:
	ospan(_dark(), F, Vector3(-0.98, 0.0, -0.12), Vector3(0.98, 2.9, -0.08), 0.0)
	var up: Material = upright.get(oak_dark, oak_dark)
	for k in 13:      # the boarding it is hung on
		ospan(up, F, Vector3(-0.98 + k * 0.151, 0.0, -0.08), Vector3(-0.98 + (k + 1) * 0.151 - 0.006, 2.88, -0.015 - 0.004 * (k % 2)), 0.004)
	ospan(oak_dark, F, Vector3(-1.02, 2.84, -0.08), Vector3(1.02, 2.96, 0.03), 0.01)
	var z0 := 0.04
	var z1 := 0.44
	var zc := (z0 + z1) / 2.0
	ospan(oak, F, Vector3(-0.78, 0.03, z0), Vector3(0.78, 0.27, z1), 0.016)      # the sill
	for s in [-1.0, 1.0]:
		ospan(upright.get(oak, oak), F, Vector3(s * 0.52, 0.27, zc - 0.09), Vector3(s * 0.7, 2.12, zc + 0.09), 0.014)
		ospan(iron, F, Vector3(s * 0.505, 0.3, zc - 0.1), Vector3(s * 0.715, 0.36, zc + 0.1), 0.004)
		ospan(iron, F, Vector3(s * 0.505, 1.78, zc - 0.1), Vector3(s * 0.715, 1.84, zc + 0.1), 0.004)
	ospan(oak, F, Vector3(-0.8, 1.88, zc - 0.15), Vector3(0.8, 2.12, zc + 0.15), 0.02)      # the head the screw runs in
	ospan(oak_dark, F, Vector3(-0.84, 2.12, zc - 0.17), Vector3(0.84, 2.18, zc + 0.17), 0.014)
	var screw := [Vector2(0.0, 0.0)]
	for i in 26:      # the thread
		var y := i * 0.034
		screw.append(Vector2(0.066, y))
		screw.append(Vector2(0.052, y + 0.017))
	screw.append(Vector2(0.0, 0.884))
	oturn(oak, F, PackedVector2Array(screw), Vector3(0.0, 1.42, zc), 18)
	oturn(oak_dark, F, PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0.0), Vector2(0.125, 0.03), Vector2(0.125, 0.13), Vector2(0.1, 0.16), Vector2(0, 0.16)]), Vector3(0.0, 1.27, zc), 18)
	orod(iron, F, Vector3(-0.46, 1.35, zc + 0.1), Vector3(0.44, 1.35, zc - 0.02), 0.015, 10)      # the bar you lean on, worn bright in the middle
	for e in [Vector3(-0.46, 1.35, zc + 0.1), Vector3(0.44, 1.35, zc - 0.02)]:
		add(brass, soft_mesh(Vector3.ONE * 0.052, 0.025, 0.0, 6), F * Transform3D(Basis.IDENTITY, e))
	ospan(oak_dark, F, Vector3(-0.49, 1.17, z0 + 0.03), Vector3(0.49, 1.27, z1 - 0.03), 0.012)      # the platen
	var y := 0.27
	var cols := [Color("7a2c26"), Color("2f5a48"), Color("34507a"), Color("7a5a30"), Color("5a3f66")]
	var k := 0
	while y < 1.1:      # boards and books, turn and turn about
		var hb := minf(0.055 + 0.018 * (k * 3 % 4), 1.17 - y - 0.018)
		ospan(pine_m, F, Vector3(-0.42, y, z0 + 0.05), Vector3(0.42, y + 0.018, z1 - 0.05), 0.003)
		y += 0.018
		if hb < 0.03:
			break
		for s in [-1.0, 1.0]:
			var on := F * Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(s * 0.2 + 0.13, y + hb / 2.0, zc + 0.015 * ((k + int(s)) % 2)))
			book(on, hb, 0.27, 0.21, cols[(k + (2 if s > 0 else 0)) % 5], true, 4)
		y += hb
		k += 1
	ospan(pine_m, F, Vector3(-0.42, minf(y, 1.152), z0 + 0.05), Vector3(0.42, 1.17, z1 - 0.05), 0.003)
	for h in [0.62, 1.62]:      # and these are not the hinges of a press
		ospan(iron, F, Vector3(-0.96, h, -0.016), Vector3(-0.5, h + 0.07, 0.0), 0.003)
		orod(iron, F, Vector3(-0.93, h - 0.03, 0.012), Vector3(-0.93, h + 0.1, 0.012), 0.017, 10)
		obeam(iron, F, Vector3(-0.93, h + 0.035, 0.012), Vector3(-0.66, h + 0.035, zc - 0.1), 0.05, 0.012)
	var worn := Kit.flat(Color("c6b89c"), 0.9).duplicate()
	worn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	worn.albedo_color.a = 0.3
	no_shadow[worn] = true
	for r_ in [1.32, 1.4]:      # the arc its foot has worn in the floor
		var pts := []
		for i in 15:
			var a := lerpf(0.33, 1.35, i / 14.0)
			pts.append(F * Vector3(-0.93 + r_ * cos(a), 0.034, 0.0 + r_ * sin(a)))
		for i in 14:
			beam(worn, pts[i], pts[i + 1], 0.018, 0.0, 0.0015)
	block_rect(foot.x - 0.24, foot.z, 0.48, 1.7)

# ------------------------------------------------------------------ the Scriptorium

func _plaster() -> void:
	var lime := world(Kit.pbr("plaster_limewash", Color("bfae8c"), 1.5, 0.7, 0.0, 1.0))
	var seam := Kit.flat(Color("8a7c62"), 1.0)
	ospan(lime, F, Vector3(-0.98, 0.0, -0.06), Vector3(0.98, 2.95, 0.12), 0.004)
	ospan(seam, F, Vector3(-0.52, 0.0, 0.1), Vector3(0.52, 2.16, 0.1212), 0.0)
	ospan(lime, F, Vector3(-0.515, 0.004, 0.1), Vector3(0.513, 2.154, 0.1235), 0.0)
	var worn := StandardMaterial3D.new()      # where hands have gone, at the height of hands
	worn.albedo_texture = _smudge()
	worn.albedo_color = Color(0.45, 0.34, 0.2, 0.42)
	worn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	worn.roughness = 0.6
	no_shadow[worn] = true
	sheet(worn, Transform3D(Basis.IDENTITY, Vector3(0.24, 1.18, 0.1255)), 0.5, 0.62)

func _smudge() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 64
	tex.height = 64
	return tex

# ------------------------------------------------------------------ the Portrait Hall

func _rose() -> void:
	var up: Material = upright.get(oak, oak)
	ospan(oak_dark, F, Vector3(-0.98, 0.0, -0.05), Vector3(0.98, 2.62, 0.004), 0.0)
	for s in [-1.0, 1.0]:      # two reeded pilasters
		ospan(up, F, Vector3(s * 0.74, 0.0, 0.0), Vector3(s * 0.96, 2.5, 0.05), 0.008)
		for k in 3:
			orod(up, F, Vector3(s * (0.79 + 0.06 * k), 0.34, 0.05), Vector3(s * (0.79 + 0.06 * k), 2.3, 0.05), 0.016, 8)
		ospan(oak_dark, F, Vector3(s * 0.72, 0.0, 0.0), Vector3(s * 0.98, 0.24, 0.07), 0.012)
		ospan(oak_dark, F, Vector3(s * 0.72, 2.4, 0.0), Vector3(s * 0.98, 2.52, 0.075), 0.014)
	ospan(oak_dark, F, Vector3(-1.02, 2.52, 0.0), Vector3(1.02, 2.62, 0.1), 0.02)
	ospan(oak_dark, F, Vector3(-1.06, 2.62, 0.0), Vector3(1.06, 2.68, 0.13), 0.014)
	var rows := [[0.06, 0.74], [0.82, 1.62], [1.7, 2.46]]
	for r_ in rows:      # three fielded panels, one over the other
		ospan(up, F, Vector3(-0.72, r_[0], 0.0), Vector3(0.72, r_[1], 0.018), 0.004)
		for e in [[Vector3(-0.72, r_[0], 0.0), Vector3(0.72, r_[0] + 0.07, 0.036)], [Vector3(-0.72, r_[1] - 0.07, 0.0), Vector3(0.72, r_[1], 0.036)],
				[Vector3(-0.72, r_[0], 0.0), Vector3(-0.65, r_[1], 0.036)], [Vector3(0.65, r_[0], 0.0), Vector3(0.72, r_[1], 0.036)]]:
			ospan(oak_dark, F, e[0], e[1], 0.01)
	var pale := Kit.pbr("oak", Color("c08a58"), 0.5, 0.6, 0.0, 0.5)      # the rose is polished by thumbs
	var c := Vector3(0.0, 1.22, 0.02)
	for ring_ in [[5, 0.115, 0.16, 0.0, 0.034], [5, 0.075, 0.13, 0.63, 0.05], [5, 0.036, 0.09, 0.2, 0.062]]:
		for k in ring_[0]:
			var a: float = k * TAU / ring_[0] + ring_[3]
			var b := Basis(Vector3(0, 0, 1), a) * Basis(Vector3(0, 1, 0), 0.35)
			add(pale, soft_mesh(Vector3(ring_[2] * 0.82, ring_[2], 0.034), 0.016, 0.02, 8), F * Transform3D(b, c + Vector3(cos(a) * ring_[1], sin(a) * ring_[1], ring_[4] * 1.5 - 0.02)))
	add(pale, soft_mesh(Vector3.ONE * 0.06, 0.028, 0.0, 8), F * Transform3D(Basis.IDENTITY, c + Vector3(0, 0, 0.065)))
	for s in [-1.0, 1.0]:      # leaves and a curl of stem either side
		for j in 2:
			var a := (0.35 - 0.75 * j) if s > 0 else PI - (0.35 - 0.75 * j)
			add(pale, soft_mesh(Vector3(0.17, 0.075, 0.03), 0.014, 0.01, 8), F * Transform3D(Basis(Vector3(0, 0, 1), a), c + Vector3(cos(a), sin(a), 0.0) * 0.27 + Vector3(0, 0, 0.012)))
		var pts := []
		for i in 9:
			var u := i / 8.0
			pts.append(F * (c + Vector3(s * (0.2 + 0.32 * u), 0.05 * sin(u * 5.0) - 0.05, 0.014)))
		cord(pale, pts, 0.011, 6)

# ------------------------------------------------------------------ the Undercroft

func _trunk() -> void:
	var hx := 0.42      # the gap in the foot of the wall is wing_undercroft.gd's own stones
	var hy := 0.86
	ospan(_dark(), F, Vector3(-0.98, 0.0, -0.75), Vector3(0.98, 1.2, -0.72), 0.0)
	for s in [-1.0, 1.0]:
		ospan(_dark(), F, Vector3(s * hx - 0.16, 0.0, -0.75), Vector3(s * hx - 0.155, hy, -0.1), 0.0)
	ospan(_dark(), F, Vector3(-hx - 0.16, hy, -0.75), Vector3(hx - 0.16, hy + 0.005, -0.1), 0.0)
	Castle.trunk(root, Vector3(0.36, 0.0, 0.42), -0.28, Vector3(1.0, 0.62, 0.52), Castle.hide(Color("6a4a30")), Castle.hide(Color("3a2a1c")), Castle.plain(Color("e8dcc0"), 0.9))
	block_rect(foot.x + 0.36, 0.4, 1.0, 0.5)

# ------------------------------------------------------------------ the Tide Cistern

func _grating() -> void:
	var hx := 0.46
	var hy := 1.12
	ospan(_dark(), F, Vector3(-hx, 0.0, -0.02), Vector3(hx, hy, 0.006), 0.0)
	var wet := Kit.pbr("rustic_stone_wall", Color("7e8a7c"), 0.8, 1.0, 0.0, 0.45)
	for b in [[-0.56, 0.16, 0.22, 0.3], [-0.55, 0.49, 0.2, 0.32], [-0.57, 0.83, 0.24, 0.32], [-0.42, 1.2, 0.4, 0.2], [0.0, 1.24, 0.42, 0.24], [0.42, 1.2, 0.4, 0.2], [0.57, 0.83, 0.24, 0.32], [0.55, 0.49, 0.2, 0.32], [0.56, 0.16, 0.22, 0.3]]:
		box(wet, Vector3(b[2], b[3], 0.16), Vector3(b[0], b[1], 0.02), 0.03, 0.0)
	var xf := Transform3D(Basis(Vector3(1, 0, 0), -0.05), Vector3(0.0, 0.03, 0.12))      # it only leans there: it has been lifted before
	var rust := Kit.pbr("cast_iron", Color("d8a888"), 0.4, 0.8, 0.1, 0.75)
	for k in 7:
		orod(rust, xf, Vector3(-0.42 + k * 0.14, 0.0, 0.0), Vector3(-0.42 + k * 0.14, 1.08, 0.0), 0.014, 8)
	for y in [0.05, 0.4, 0.75, 1.05]:
		ospan(rust, xf, Vector3(-0.46, y - 0.02, -0.018), Vector3(0.46, y + 0.02, 0.018), 0.004)
	ring(rust, xf * Vector3(0.0, 0.66, 0.045), 0.075, 0.011, Basis(Vector3(1, 0, 0), PI / 2.0 - 0.2))
	var weed := Kit.flat(Color("1c2c1a"), 0.6).duplicate()
	weed.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 26:      # weed hung on the bars where the tide left it
		var p := xf * Vector3(rng.randf_range(-0.44, 0.44), rng.randf_range(0.3, 1.05), 0.02)
		cord(weed, [p, p + Vector3(rng.randf_range(-0.02, 0.02), -0.08, 0.012), p + Vector3(rng.randf_range(-0.04, 0.04), -rng.randf_range(0.14, 0.26), 0.01)], 0.006, 4)

# ------------------------------------------------------------------ the Cliff Garden

func _ferns() -> void:
	var rock := Kit.pbr("dressed_stone", Color("8d9488"), 0.9, 1.1, 0.0, 0.95)
	ospan(_dark(), F, Vector3(-0.42, 0.0, -0.02), Vector3(0.4, 1.95, 0.02), 0.0)
	var edge := [[-0.52, 0.18, 0.42, 0.4], [-0.5, 0.56, 0.34, 0.42], [-0.44, 0.96, 0.36, 0.42], [-0.36, 1.34, 0.36, 0.4], [-0.26, 1.7, 0.36, 0.38], [0.52, 0.2, 0.44, 0.44], [0.48, 0.62, 0.34, 0.44],
		[0.42, 1.02, 0.34, 0.4], [0.34, 1.4, 0.36, 0.42], [0.22, 1.76, 0.34, 0.36], [-0.03, 2.02, 0.5, 0.32], [-0.72, 0.12, 0.3, 0.24], [0.76, 0.13, 0.28, 0.26], [-0.62, 0.8, 0.2, 0.3], [0.62, 0.95, 0.2, 0.26]]
	for e in edge:      # a split in the stone, wide at the foot
		add(rock, block_mesh(Vector3(e[2], e[3], 0.24), 0.05), F * Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.16, 0.16)) * Basis(Vector3(0, 1, 0), rng.randf_range(-0.2, 0.2)), Vector3(e[0], e[1], 0.03)))
	var greens := []
	for c in ["3f6a34", "4e7c3a", "33562c", "648f46"]:
		var m := Kit.flat(Color(c), 0.8).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		greens.append(m)
	var frond := _frond()
	for k in 30:      # hanging over it from above
		var x := lerpf(-0.62, 0.62, (k % 15 + rng.randf()) / 15.0)
		var y := 2.12 - 0.5 * absf(x) - (0.42 if k >= 15 else 0.0) + rng.randf_range(-0.08, 0.08)
		var b := Basis(Vector3(0, 0, 1), -x * 0.5 + rng.randf_range(-0.3, 0.3)) * Basis(Vector3(1, 0, 0), rng.randf_range(0.25, 0.6))
		add(greens[k % 4], frond, F * Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.8, 1.15)), Vector3(x, y, 0.12)))
	for k in 34:      # and growing up from its foot, thickest at the sides
		var s := -1.0 if k % 2 else 1.0
		var x := s * (0.28 + 0.6 * rng.randf() * rng.randf() + (0.1 if k < 20 else 0.0))
		var b := Basis(Vector3(0, 1, 0), rng.randf_range(-1.3, 1.3)) * Basis(Vector3(1, 0, 0), PI - rng.randf_range(0.2, 0.75))
		add(greens[(k + 1) % 4], frond, F * Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.6, 1.0)), Vector3(x, 0.02, 0.2 + 0.1 * rng.randf())))

## a fern frond hanging from its stalk's end at the origin: 0.8 m down -y, arching out to +z, leaflets either side
func _frond() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 17
	var at_ := func(u: float) -> Vector3: return Vector3(0.0, -0.8 * u, 0.3 * sin(u * 2.0))
	for i in n:
		var u := (i + 1.0) / (n + 1.0)
		var p: Vector3 = at_.call(u)
		var long := 0.17 * sin(PI * pow(u, 0.6)) + 0.012
		for s in [-1.0, 1.0]:
			var tip := p + Vector3(s * long, -0.05 - 0.02 * u, 0.02)
			for tri in [[p + Vector3(0, 0.018, 0), tip, p + Vector3(0, -0.02, 0)]]:
				for v in tri:
					st.set_normal(Vector3(s * 0.25, 0.35, 0.9).normalized())
					st.add_vertex(v)
	for i in n:      # the stalk
		var a: Vector3 = at_.call(i / float(n))
		var b: Vector3 = at_.call((i + 1.0) / n)
		for v in [a + Vector3(-0.005, 0, 0), a + Vector3(0.005, 0, 0), b, ]:
			st.set_normal(Vector3(0, 0.2, 0.98))
			st.add_vertex(v)
	return st.commit()

# ------------------------------------------------------------------ the Cartographer's Room

func _drawer_wall() -> void:
	var up: Material = upright.get(oak_dark, oak_dark)
	var W2 := 0.86
	var d := 0.34
	var top := 2.62
	ospan(oak_dark, F, Vector3(-W2, 0.0, -0.02), Vector3(W2, 0.1, d + 0.02), 0.01)
	ospan(oak_dark, F, Vector3(-W2 - 0.03, top, -0.02), Vector3(W2 + 0.03, top + 0.07, d + 0.05), 0.016)
	ospan(up, F, Vector3(-W2, 0.1, -0.02), Vector3(W2, top, d - 0.03), 0.004)
	var words := ["Moors", "Bogs, dry", "Bogs, wet", "Wells", "Stairs (up)", "Stairs (down)", "Islands A to F", "Islands G", "Here be", "Owls' routes", "Tides", "Lost", "Lost, found", "Paths, goat", "Paths, other", "Walls", "Behind walls", "Weather, old", "North", "Other norths", "Cheese", "Corvain", "Corvain, wrong", "Doors", "Folds", "String"]
	var cols := 5
	var i := 0
	var y := 0.12
	var hts := [0.3, 0.24, 0.42, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19, 0.19]
	for r_ in hts.size():
		var h: float = hts[r_]
		var n := 2 if r_ == 0 else (3 if r_ == 1 else (1 if r_ == 2 else cols))
		for k in n:
			var x0 := -W2 + 0.02 + k * (2.0 * W2 - 0.04) / n
			var x1 := x0 + (2.0 * W2 - 0.04) / n - 0.012
			var misc := r_ == 2
			var out := d + (0.02 if misc else rng.randf_range(-0.004, 0.006))
			ospan(oak, F, Vector3(x0, y, d - 0.05), Vector3(x1, y + h - 0.012, out), 0.008)
			var c := Vector3((x0 + x1) / 2.0, y + h * 0.5, out)
			if misc:
				for s in [-1.0, 1.0]:      # two cup handles, and the runner's groove beside it
					oturn(brass, F, PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.05, 0.022), Vector2(0, 0.032)]), c + Vector3(s * 0.55, -0.02, 0.0), 16, Basis(Vector3(1, 0, 0), PI / 2.0))
				_card(c + Vector3(0, 0.0, 0.002), Vector2(0.5, 0.17), "Misc.", 0.0011)
			else:
				_card(c + Vector3(0, 0.028, 0.002), Vector2(minf(0.24, (x1 - x0) * 0.74), 0.058), words[i % words.size()], 0.00036)
				oturn(brass, F, PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.007, 0.01), Vector2(0.015, 0.02), Vector2(0, 0.027)]), c + Vector3(0, -0.04 if h < 0.2 else -0.05, 0.0), 12, Basis(Vector3(1, 0, 0), PI / 2.0))
				i += 1
		y += h
	block_rect(foot.x, 0.16, W2 * 2.0, 0.3)

func _card(c: Vector3, size: Vector2, text: String, px: float) -> void:
	ospan(brass, F, c + Vector3(-size.x / 2.0 - 0.006, -size.y / 2.0 - 0.006, -0.004), c + Vector3(size.x / 2.0 + 0.006, size.y / 2.0 + 0.006, 0.001), 0.0)
	ospan(paper_m, F, c + Vector3(-size.x / 2.0, -size.y / 2.0, 0.0), c + Vector3(size.x / 2.0, size.y / 2.0, 0.002), 0.0)
	var l := Label3D.new()
	l.text = text
	l.font = load("res://art/fonts/EBGaramond-Italic-Variable.ttf")
	l.font_size = 96
	l.pixel_size = px
	l.modulate = Color("2e2218")
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = c + Vector3(0, 0, 0.004)
	root.add_child(l)

# ------------------------------------------------------------------ Charms, and behind it the Crooked Stair

func _hang_z(x: float, y: float) -> float:
	var down := (2.66 - y) / 2.6
	return 0.14 + (0.008 + 0.017 * down) * sin(x * 13.0 + 0.6 * sin(y * 2.0)) + 0.014 * sin(x * 5.0 + 1.0) * down

func _tapestry() -> void:
	var half := 0.96
	orod(brass, F, Vector3(-half - 0.14, 2.74, 0.14), Vector3(half + 0.14, 2.74, 0.14), 0.02, 12)
	for s in [-1.0, 1.0]:
		add(brass, soft_mesh(Vector3.ONE * 0.075, 0.036, 0.0, 8), F * Transform3D(Basis.IDENTITY, Vector3(s * (half + 0.16), 2.74, 0.14)))
		orod(iron, F, Vector3(s * (half + 0.06), 2.74, 0.0), Vector3(s * (half + 0.06), 2.74, 0.14), 0.012, 8)
	var night := cloth_of("poly_wool_herringbone", Color("4c66c0"), 0.5).duplicate()
	night.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gold := cloth_of("linen", Color("e2b85a"), 0.25).duplicate()
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	var weave := func(m: Material, x0: float, x1: float, y0: float, y1: float, off: float, nx: int, ny: int) -> void:
		var grid := []
		for j in ny + 1:
			var row := []
			for i in nx + 1:
				var x := lerpf(x0, x1, i / float(nx))
				var y := lerpf(y1, y0, j / float(ny))
				row.append(F * Vector3(x, y, _hang_z(x, y) + off))
			grid.append(row)
		_grid_mesh(m, grid, nx, ny)
	weave.call(night, -half, half, 0.06, 2.72, 0.0, 56, 14)
	for s in [-1.0, 1.0]:
		weave.call(gold, s * half - 0.035 * (1.0 + s), s * half + 0.035 * (1.0 - s), 0.06, 2.72, 0.004, 3, 14)
	for y in [0.12, 2.58]:
		weave.call(gold, -half, half, y, y + 0.05, 0.004, 56, 1)
	for k in 11:
		var x := lerpf(-half + 0.05, half - 0.05, k / 10.0)
		ring(brass, F * Vector3(x, 2.735, 0.14), 0.03, 0.005, Basis(Vector3(0, 0, 1), PI / 2.0), 14)
	for k in 48:      # the fringe
		var x := lerpf(-half + 0.01, half - 0.01, k / 47.0)
		var z := _hang_z(x, 0.06)
		orod(gold, F, Vector3(x, 0.065, z), Vector3(x + 0.004 * sin(k * 2.0), 0.012, z + 0.003), 0.005, 4)
	var put := func(m: Mesh, x: float, y: float, size: float, turn: float) -> void:
		var z := _hang_z(x, y)
		var slope := atan((_hang_z(x + 0.03, y) - _hang_z(x - 0.03, y)) / 0.06)
		add(gold, m, F * Transform3D((Basis(Vector3(0, 1, 0), -slope) * Basis(Vector3(0, 0, 1), turn)).scaled_local(Vector3(size, size, 1.0)), Vector3(x, y, z + 0.008 + 0.09 * size)))
	var five := _plate(_star(5, 0.42), 0.004)
	var eight := _plate(_star(8, 0.55), 0.004)
	var moon := PackedVector2Array()
	for i in 17:
		moon.append(Vector2.from_angle(lerpf(0.9, TAU - 0.9, i / 16.0)) * 1.0)
	for i in 15:
		moon.append(Vector2(0.52, 0.0) + Vector2.from_angle(lerpf(TAU - 1.55, 1.55, (i + 0.5) / 15.0)) * 0.78)
	put.call(_plate(moon, 0.004), 0.0, 1.95, 0.24, -0.5)
	var placed := [Vector2(0.0, 1.95)]
	var tries := 0
	while placed.size() < 30 and tries < 900:
		tries += 1
		var p := Vector2(rng.randf_range(-half + 0.13, half - 0.13), rng.randf_range(0.3, 2.45))
		var room_ := 0.36 if placed.size() < 2 else 0.23
		if placed.any(func(q): return q.distance_to(p) < (0.36 if q == placed[0] else room_)):
			continue
		placed.append(p)
		put.call(eight if placed.size() % 5 == 0 else five, p.x, p.y, rng.randf_range(0.03, 0.06) + (0.03 if placed.size() % 5 == 0 else 0.0), rng.randf() * TAU)

func _star(n: int, inner: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		out.append(Vector2.from_angle(i * PI / n + PI / 2.0) * (1.0 if i % 2 == 0 else inner))
	return out

# ------------------------------------------------------------------ the Bell Gallery

## the wall's own wainscot, on between the two pieces a door had stood between
func _wainscot() -> void:
	var near := []
	for nm in room.nodes:
		var n = room.nodes[nm]
		if str(nm).begins_with("wain") and n is MeshInstance3D and n.mesh != null:
			var b: AABB = room.global_transform.affine_inverse() * n.global_transform * n.get_aabb()
			if absf(b.get_center().z - foot.z) < 0.3:
				near.append([b, n.material_override if n.material_override != null else n.get_active_material(0)])
	var lo := -INF
	var hi := INF
	for e in near:
		if e[0].end.x < foot.x + 0.1:
			lo = maxf(lo, e[0].end.x)
		elif e[0].position.x > foot.x - 0.1:
			hi = minf(hi, e[0].position.x)
	if near.is_empty() or hi - lo > 3.5 or hi <= lo:
		return
	var like: AABB = near[0][0]
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(hi - lo, like.size.y, like.size.z)
	m.mesh = bm
	m.material_override = near[0][1]
	m.position = root.transform.affine_inverse() * Vector3((lo + hi) / 2.0, like.get_center().y, like.get_center().z)
	root.add_child(m)

# ------------------------------------------------------------------ the Hall of Pillars

func _warm_pillar() -> void:
	var trim := world(Kit.pbr("dressed_stone", Color("c4b596"), 0.9, 0.9, 0.0, 0.8))
	hot = world(Kit.pbr("dressed_stone", Color("b89a80"), 0.9, 1.1, 0.0, 0.8)).duplicate()
	hot.emission_enabled = true
	hot.emission = Color(1.0, 0.5, 0.22)
	hot.emission_energy_multiplier = 0.02
	var c := Vector3(0.0, 0.0, -0.12)      # (no further out: what you lay your hand on is 20 cm from the wall)
	box(trim, Vector3(1.08, 0.16, 1.08), c + Vector3(0, 0.08, 0), 0.02, 0.0)
	turned(trim, PackedVector2Array([Vector2(0.0, 0.15), Vector2(0.53, 0.15), Vector2(0.55, 0.22), Vector2(0.5, 0.28), Vector2(0.44, 0.32), Vector2(0.0, 0.32)]), c, 24)
	turned(hot, PackedVector2Array([Vector2(0.0, 0.31), Vector2(0.44, 0.31), Vector2(0.475, 0.9), Vector2(0.48, 1.35), Vector2(0.455, 1.9), Vector2(0.39, 2.3), Vector2(0.0, 2.3)]), c, 24)
	turned(trim, PackedVector2Array([Vector2(0.0, 2.29), Vector2(0.41, 2.29), Vector2(0.43, 2.34), Vector2(0.38, 2.37), Vector2(0.45, 2.42), Vector2(0.58, 2.53), Vector2(0.62, 2.62), Vector2(0.0, 2.62)]), c, 24)
	box(trim, Vector3(1.22, 0.16, 1.22), c + Vector3(0, 2.69, 0), 0.02, 0.0)
	warm = OmniLight3D.new()
	warm.light_color = Color(1.0, 0.6, 0.32)
	warm.light_energy = 0.1
	warm.omni_range = 2.6
	warm.shadow_enabled = false
	warm.position = Vector3(0.0, 1.3, 1.0)
	root.add_child(warm)
	block_rect(foot.x, 0.0, 1.0, 0.7)
