extends "res://scripts/shell_props.gd"
## The Spell Practice Gallery, made as it is told (29 Dec 2026): "a long bright gallery with candles to wake and pots to
## bloom at one end, charm circles chalked on the floor, and a rack of practice wands worn smooth". It was a long bare box
## with bright violet boards, two brown blocks and a fence of sticks. The wild magic in the walls stays (the style's own
## veins of colour); its bricks are limewashed, its woodwork is oak, and the floor is boards under a long runner. Now:
##   candles    a stepped oak bank of forty candles across the east end. Two in three are awake, day and evening; one now and
##              then nods off or is woken, and after the castle's lights-out only a few keep the watch
##   pots       a potting bench beside it, six clay pots whose flowers open and close, each in its own time
##   lifting    three turned stands with a feather, a teacup and a small book: practice for lifting charms. They hang in the
##              air over their stands, and dip when they lose heart
##   slates     two long slates on the north wall with charms worked out in coloured chalk, and a ledge of chalk stubs
##   wands      a rack of nine practice wands, no two turned alike
##   seats      a heap of pillows with opinions, and a cushioned bench under each window
## `--nospelldress` shows the old room.

const LONG := 16.8
const WIDE := 9.0
const WINDOWS := [7.2, 12.0]
const CIRCLE := Vector2(9.6, 4.5)
const CHALKS := [Color("f0ece0"), Color("f0c8d0"), Color("bfe0e8"), Color("f0e0a0"), Color("c8e8c0")]
const PETALS := [Color("e86a8a"), Color("f0b840"), Color("9a7ae0"), Color("f2efe4"), Color("e8783a"), Color("5a9ae0")]

var blooms := []      # [node, phase, rate]
var lifted := []      # [node, home, phase, turn]
var bank := []        # [flame, phase, awake, when it next changes its mind]
var sunbeams: Array[SpotLight3D] = []
var fill: OmniLight3D
var bank_light: OmniLight3D
var hues := []        # [the glass's material, its place round the wheel]
var clock := 0.0

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nospelldress"):
		return
	cfg = {"L": LONG, "W": WIDE, "H": 5.0, "seed": 1402, "dark_oak": Color("a08468")}
	build_props_only(r)
	prop_materials()
	var kit = room.style.kit if room.style != null else null
	if kit != null:      # limewash on the bricks; oak for the boards and cornice, which were violet
		for part in ["wall", "ceil"]:
			kit.mat(part).set_shader_parameter("tint", Color(0.83, 0.78, 0.68))
	for n in room.nodes:
		if str(n).begins_with("skirt_") or str(n).begins_with("cornice_") or str(n).begins_with("winfr") or str(n).begins_with("winsl"):
			for m in _meshes(room.nodes[n]):
				m.material_override = oak_dark
	_boards_and_runner()
	_bank()
	_pots()
	_lifting()
	_slates()
	_wands()
	_wheel()
	_pillows()
	for x in WINDOWS:
		_window_seat(x)
	finish_props()
	_daylight_in()

func _meshes(n: Node) -> Array:
	var out := []
	walk_all(n, out)
	return out

func _boards_and_runner() -> void:
	var b := world(Kit.pbr("old_wood_floor", Color("f0dcbc"), 1.4, 0.9, 0.0, 0.7))
	ospan(b, Transform3D.IDENTITY, Vector3(0.0, -0.02, 0.0), Vector3(LONG, 0.0015, WIDE), 0.0)
	# the runner from the door to the circle's edge
	var teal := cloth_of("poly_wool_herringbone", Color("5aa0a0"), 0.5)
	var gold := cloth_of("linen", Color("e8c060"), 0.3)
	var x1 := CIRCLE.x - 1.75
	ospan(teal, Transform3D.IDENTITY, Vector3(0.9, 0.0, 3.85), Vector3(x1, 0.014, 5.15), 0.004)
	for z in [3.95, 5.02]:
		ospan(gold, Transform3D.IDENTITY, Vector3(1.0, 0.01, z), Vector3(x1 - 0.1, 0.0165, z + 0.03), 0.001)
	for k in 6:      # a small star every metre or so
		var c := Vector3(1.7 + k * (x1 - 2.6) / 5.0, 0.0152, 4.5)
		for a in 4:
			box(gold, Vector3(0.34 if a % 2 == 0 else 0.2, 0.003, 0.022), c, 0.0005, a * PI / 4.0)

## forty candles on four steps
func _bank() -> void:
	var f := on_wall("e", 2.6)      # u runs along +z here
	var half := 2.05
	for k in 4:
		var y := 0.42 + k * 0.34
		var z1 := 1.16 - k * 0.27
		ospan(oak, f, Vector3(-half, 0.0, 0.02), Vector3(half, y - 0.035, z1 - 0.02), 0.004)
		ospan(oak_dark, f, Vector3(-half - 0.03, y - 0.035, 0.02), Vector3(half + 0.03, y, z1 + 0.012), 0.01)
		for i in 9:      # a run of little panels in each riser
			var u := -half + (i + 0.5) * half / 4.5
			ospan(oak_dark, f, Vector3(u - 0.19, y - 0.27 if k > 0 else 0.08, z1 - 0.024), Vector3(u + 0.19, y - 0.07, z1 - 0.012), 0.006)
		for i in 10:
			var u := -half + 0.18 + i * (half * 2.0 - 0.36) / 9.0 + rng.randf_range(-0.04, 0.04)
			var p := f * Vector3(u, y, z1 - 0.13 + rng.randf_range(-0.03, 0.03))
			var awake := (i + k) % 3 != 0
			turned(brass, PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.008), Vector2(0.024, 0.012), Vector2(0.024, 0.02), Vector2(0, 0.02)]), p, 14)
			var fl := candle(p + Vector3(0, 0.012, 0), rng.randf_range(0.1, 0.3), rng.randf_range(0.02, 0.032))
			fl.visible = awake
			bank.append([fl, rng.randf() * 7.0, awake, rng.randf_range(8.0, 60.0)])
	# the snuffer hangs from its hook on the end
	orod(brass, f, Vector3(half + 0.05, 0.98, 0.3), Vector3(half + 0.05, 0.5, 0.3), 0.005, 6)
	oturn(brass, f, PackedVector2Array([Vector2(0.022, 0.0), Vector2(0.018, 0.03), Vector2(0.0, 0.045), Vector2(0.0, 0.043), Vector2(0.016, 0.028), Vector2(0.02, 0.0)]), Vector3(half + 0.05, 0.46, 0.3), 12)
	block_rect(LONG - 0.59, 2.6, 1.18, half * 2.0 + 0.1)
	bank_light = _light(f * Vector3(0, 2.0, 1.2), Color("ffc27a"), 2.0, 8.0)

func _light(at_: Vector3, c: Color, e: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = reach
	l.shadow_enabled = false
	l.position = at_
	root.add_child(l)
	return l

func _pots() -> void:
	var f := on_wall("e", 5.85)
	table(f, 2.0, 0.56, 0.78, pine_m, 0)
	ospan(pine_m, f, Vector3(-0.9, 0.2, 0.06), Vector3(0.9, 0.23, 0.5), 0.005)
	var clay := Kit.flat(Color("b0623e"), 0.9)
	var soil := Kit.flat(Color("2e2018"), 1.0)
	var stem := Kit.flat(Color("4e7a3a"), 0.8)
	for i in 6:
		var p := f * Vector3(-0.8 + i * 0.32, 0.78, 0.26 + (0.08 if i % 2 else -0.04))
		turned(clay, PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.078, 0.1), Vector2(0.086, 0.1), Vector2(0.088, 0.13), Vector2(0.076, 0.13), Vector2(0.072, 0.11), Vector2(0, 0.11)]), p, 18)
		turned(soil, PackedVector2Array([Vector2(0, 0.112), Vector2(0.072, 0.112), Vector2(0.0, 0.122)]), p, 12)
		var tall := 0.16 + 0.05 * (i * 5 % 4)
		var top := p + Vector3(0.012 * (i % 3 - 1), 0.12 + tall, 0)
		rod(stem, p + Vector3(0, 0.11, 0), top, 0.0045, 6)
		for k in 4:      # leaves up the stem
			var a := k * 2.4 + i
			var at_ := p.lerp(top, 0.4 + 0.12 * k) + Vector3(0, 0.03, 0)
			box(stem, Vector3(0.085, 0.003, 0.028), at_ + Vector3(cos(a), 0.12, sin(a)) * 0.04, 0.001, -a)
		var bloom := Node3D.new()
		bloom.name = "bloom%d" % i
		bloom.position = top
		root.add_child(bloom)
		var petal := StandardMaterial3D.new()
		petal.albedo_color = PETALS[i]
		petal.roughness = 0.8
		petal.cull_mode = BaseMaterial3D.CULL_DISABLED
		var pms := []
		var n := 6 + i % 3
		for k in n:
			var pm := MeshInstance3D.new()
			pm.mesh = _petal(0.075, 0.034)
			pm.material_override = petal
			pm.rotation.y = TAU * k / n
			bloom.add_child(pm)
			pms.append(pm)
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.014
		ball.height = 0.02
		ball.radial_segments = 10
		ball.rings = 5
		eye.mesh = ball
		eye.material_override = Kit.flat(Color("e0b040") if i != 1 else Color("5a3418"), 0.9)
		bloom.add_child(eye)
		blooms.append([pms, rng.randf() * TAU, rng.randf_range(0.1, 0.2)])
	# a can to water them with
	oturn(copper_m, f, PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.075, 0.15), Vector2(0.05, 0.17), Vector2(0, 0.17)]), Vector3(0.62, 0.23, 0.26), 20)
	orod(copper_m, f, Vector3(0.55, 0.27, 0.26), Vector3(0.38, 0.42, 0.26), 0.01, 8)
	block_rect(LONG - 0.3, 5.85, 0.56, 2.0)

func _petal(length: float, w: float) -> ArrayMesh:
	var key := "petal|%.3f|%.3f" % [length, w]
	if not _blocks.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 5
		for i in n:
			var a := float(i) / n
			var b := float(i + 1) / n
			var wa := w * 0.5 * sin(PI * pow(a, 0.8) * 0.96 + 0.04)
			var wb := w * 0.5 * sin(PI * pow(b, 0.8) * 0.96 + 0.04)
			var ya := 0.25 * length * a * a
			var yb := 0.25 * length * b * b
			for v in [Vector3(a * length, ya, -wa), Vector3(b * length, yb, -wb), Vector3(b * length, yb, wb), Vector3(a * length, ya, -wa), Vector3(b * length, yb, wb), Vector3(a * length, ya, wa)]:
				st.add_vertex(v)
		st.generate_normals()
		_blocks[key] = st.commit()
	return _blocks[key]

## three stands in a curve beyond the circle, what is being lifted hanging over each
func _lifting() -> void:
	var at_ := [Vector2(12.5, 2.7), Vector2(13.3, 4.5), Vector2(12.5, 6.3)]
	for i in 3:
		var c: Vector2 = at_[i]
		turned(oak, PackedVector2Array([Vector2(0, 0), Vector2(0.21, 0), Vector2(0.21, 0.03), Vector2(0.15, 0.06), Vector2(0.05, 0.1), Vector2(0.04, 0.3), Vector2(0.07, 0.38), Vector2(0.045, 0.46),
			Vector2(0.035, 0.7), Vector2(0.06, 0.8), Vector2(0.2, 0.84), Vector2(0.2, 0.87), Vector2(0, 0.87)]), Vector3(c.x, 0, c.y), 22)
		turned(cloth_of("velour_velvet", [Color("6a2a4a"), Color("2a4a6a"), Color("3a5a34")][i], 0.3), PackedVector2Array([Vector2(0, 0.87), Vector2(0.15, 0.87), Vector2(0.16, 0.882), Vector2(0.14, 0.895), Vector2(0, 0.9)]), Vector3(c.x, 0, c.y), 20)
		block_rect(c.x, c.y, 0.3, 0.3)
		var n := Node3D.new()
		n.name = "lifted%d" % i
		root.add_child(n)
		var parts := []
		match i:
			0:      # a goose feather
				var vane := Kit.flat(Color("f4f0e6"), 0.9).duplicate()
				vane.cull_mode = BaseMaterial3D.CULL_DISABLED
				for s in [-1.0, 1.0]:
					parts.append([_petal(0.3, 0.1), vane, Transform3D(Basis(Vector3(1, 0, 0), s * 0.35), Vector3(-0.13, 0, 0))])
				parts.append([Kit.block(Vector3(0.4, 0.004, 0.004), 0.001), Kit.flat(Color("d8c8a0"), 0.6), Transform3D(Basis(Vector3(0, 0, 1), 0.1), Vector3(-0.02, 0.01, 0))])
			1:      # a teacup and its saucer
				var china := Kit.flat(Color("eef0ea"), 0.15)
				parts.append([Kit.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.03, 0.0), Vector2(0.075, 0.012), Vector2(0.078, 0.016), Vector2(0.03, 0.006), Vector2(0, 0.006)]), 24), china, Transform3D.IDENTITY])
				parts.append([Kit.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.024, 0.0), Vector2(0.022, 0.008), Vector2(0.04, 0.03), Vector2(0.046, 0.06), Vector2(0.043, 0.06), Vector2(0.036, 0.03), Vector2(0, 0.012)]), 24), china, Transform3D(Basis(Vector3(0, 0, 1), 0.12), Vector3(0, 0.03, 0))])
				var ear := TorusMesh.new()
				ear.inner_radius = 0.011
				ear.outer_radius = 0.018
				ear.rings = 14
				ear.ring_segments = 6
				parts.append([ear, china, Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(0.05, 0.065, 0))])
			_:      # a small red book, open
				for s in [-1.0, 1.0]:
					parts.append([Kit.block(Vector3(0.12, 0.008, 0.17), 0.003), cover_of(Color("8a2a2a"), true), Transform3D(Basis(Vector3(0, 0, 1), s * 0.3), Vector3(s * 0.058, 0.018, 0))])
					parts.append([Kit.block(Vector3(0.108, 0.014, 0.155), 0.004), paper_m, Transform3D(Basis(Vector3(0, 0, 1), s * 0.3), Vector3(s * 0.055, 0.03, 0))])
		for e in parts:
			var mi := MeshInstance3D.new()
			mi.mesh = e[0]
			mi.material_override = e[1]
			mi.transform = e[2]
			n.add_child(mi)
		var home := Vector3(c.x, 1.28, c.y)
		n.position = home
		lifted.append([n, home, i * 2.1, [0.25, 0.5, -0.35][i]])

## a slate in an oak frame, x0 to x1 on the north wall, charms worked out on it in chalk
func _slate(x0: float, x1: float, seed_: int) -> void:
	var f := on_wall("n", 0.0)
	var slate_m := Kit.flat(Color("2c3634"), 0.85)
	var y0 := 0.95
	var y1 := 2.75
	ospan(slate_m, f, Vector3(x0, y0, 0.0), Vector3(x1, y1, 0.03), 0.0)
	for y in [y0, y1]:
		ospan(oak, f, Vector3(x0 - 0.07, y - 0.035, 0.0), Vector3(x1 + 0.07, y + 0.035, 0.055), 0.008)
	for x in [x0, x1]:
		ospan(oak, f, Vector3(x - 0.035, y0, 0.0), Vector3(x + 0.035, y1, 0.055), 0.008)
	ospan(oak, f, Vector3(x0, y0 - 0.06, 0.0), Vector3(x1, y0 - 0.035, 0.13), 0.005)      # the ledge
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	for k in 5:
		var c: Color = CHALKS[k % CHALKS.size()]
		orod(_chalk(c), f, Vector3(x0 + 0.2 + k * 0.12, y0 - 0.027, 0.09), Vector3(x0 + 0.2 + k * 0.12 + r.randf_range(0.03, 0.07), y0 - 0.027, 0.085), 0.006, 6)
	var w := x1 - x0
	# a charm's ring with its points joined, twice, and the working beside each
	for g in 2:
		var cx := x0 + w * (0.24 + 0.5 * g)
		var cy := (y0 + y1) / 2.0 + 0.06
		var rad := 0.56
		var c: Color = CHALKS[(g + seed_) % CHALKS.size()]
		var points: int = [5, 7, 6, 8][(g + seed_) % 4]
		var step: int = [2, 3, 2, 3][(g + seed_) % 4]
		for ring_r in [rad, rad * 0.84]:
			for k in 40:
				if r.randf() > 0.06:
					_stroke(f, c, Vector2(cx, cy) + Vector2.from_angle(TAU * k / 40.0) * ring_r, Vector2(cx, cy) + Vector2.from_angle(TAU * (k + 1.05) / 40.0) * ring_r, 0.012)
		for k in points:
			var a := Vector2(cx, cy) + Vector2.from_angle(PI / 2.0 + TAU * k / points) * rad * 0.84
			var b := Vector2(cx, cy) + Vector2.from_angle(PI / 2.0 + TAU * (k + step) / points) * rad * 0.84
			_stroke(f, c, a, b, 0.01)
			_stroke(f, CHALKS[(g + k) % CHALKS.size()], Vector2(cx, cy) + Vector2.from_angle(PI / 2.0 + TAU * k / points) * (rad + 0.04), Vector2(cx, cy) + Vector2.from_angle(PI / 2.0 + TAU * k / points) * (rad + 0.11), 0.014)
		for line in 9:      # a column of notes
			var x := cx + rad + 0.14
			var y := y1 - 0.2 - line * 0.13
			while x < cx + rad + 0.14 + r.randf_range(0.2, w * 0.5 - rad * 2.0 - 0.2):
				var len_ := r.randf_range(0.02, 0.07)
				_stroke(f, CHALKS[0], Vector2(x, y + r.randf_range(-0.008, 0.008)), Vector2(x + len_, y + r.randf_range(-0.012, 0.012)), 0.011)
				x += len_ + 0.02

var _chalked := {}
func _chalk(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _chalked.has(k):
		_chalked[k] = Kit.flat(c, 1.0)
		no_shadow[_chalked[k]] = true
	return _chalked[k]

func _stroke(f: Transform3D, c: Color, a: Vector2, b: Vector2, th: float) -> void:
	var d := b - a
	add(_chalk(c), Kit.block(Vector3(d.length(), th, 0.002), 0.0), f * Transform3D(Basis(Vector3(0, 0, 1), d.angle()), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, 0.031)))

func _slates() -> void:
	_slate(7.5, 11.0, 1)
	_slate(12.0, 15.5, 2)

func _wands() -> void:
	var f := on_wall("n", 6.0 - 0.6)
	for s in [-1.0, 1.0]:
		ospan(oak_dark, f, Vector3(s * 0.75 - 0.03, 0.0, 0.1), Vector3(s * 0.75 + 0.03, 1.32, 0.16), 0.008)
		ospan(oak_dark, f, Vector3(s * 0.75 - 0.03, 0.0, 0.02), Vector3(s * 0.75 + 0.03, 0.06, 0.5), 0.01)
		oturn(oak_dark, f, PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.042, 0.03), Vector2(0.025, 0.06), Vector2(0, 0.075)]), Vector3(s * 0.75, 1.32, 0.13), 14)
	ospan(oak, f, Vector3(-0.75, 0.42, 0.06), Vector3(0.75, 0.47, 0.42), 0.008)      # the foot shelf, a groove for the tips
	ospan(oak_dark, f, Vector3(-0.72, 0.47, 0.38), Vector3(0.72, 0.5, 0.41), 0.004)
	ospan(oak, f, Vector3(-0.75, 1.08, 0.1), Vector3(0.75, 1.16, 0.2), 0.008)      # the notched rail they lean in
	obox(brass, f, Vector3(0.0, 1.24, 0.13), Vector3(0.34, 0.07, 0.006), 0.002)
	ospan(oak_dark, f, Vector3(-0.75, 1.19, 0.11), Vector3(0.75, 1.29, 0.13), 0.004)
	var woods := [oak, oak_dark, pine_m, cover_of(Color("3a1a14"), false), oak, pine_m, oak_dark, cover_of(Color("6a5a3a"), false), oak]
	for k in 9:
		var x := -0.62 + k * 0.155
		var tall := 0.62 + 0.05 * float(k * 7 % 4)
		var foot := Vector3(x + rng.randf_range(-0.02, 0.02), 0.475, 0.33)
		var head := Vector3(x, 0.475 + tall, 0.33 - tall * 0.24)
		var up := (head - foot).normalized()
		var bs := Basis(Quaternion(Vector3.UP, up))
		var knob := 0.011 + 0.004 * float(k % 3)
		var prof := PackedVector2Array([Vector2(0, 0), Vector2(0.005, 0.0), Vector2(0.0075, tall * 0.5), Vector2(0.01, tall * 0.68), Vector2(0.016, tall * 0.7), Vector2(0.011, tall * 0.73),
			Vector2(knob + 0.004, tall * 0.82), Vector2(knob, tall * 0.9), Vector2(knob + 0.006, tall * 0.96), Vector2(0, tall)])
		oturn(woods[k], f, prof, foot, 12, bs)
	block_rect(5.4, 0.28, 1.6, 0.56)
	for t_ in room.data.ix:
		if str(t_.label) == "take a practice wand":
			t_.pos = [5.4, 0.95, 0.32]

func _pillows() -> void:
	ospan(cloth_of("wool_rug", Color("7a3a4a"), 0.5), Transform3D.IDENTITY, Vector3(1.0, 0.0, 6.7), Vector3(3.9, 0.012, 8.7), 0.003)
	var cols := [Color("6a4a7a"), Color("c8a050"), Color("4a7a80"), Color("b0604a"), Color("e0d4b4"), Color("4a6a3e"), Color("8a3a4a"), Color("d08a4a")]
	var at_ := [[2.0, 0.12, 8.1, 0.2], [2.8, 0.12, 8.05, -0.3], [2.4, 0.12, 7.45, 0.6], [1.6, 0.11, 7.5, -0.5], [3.2, 0.11, 7.45, 0.9], [2.35, 0.33, 7.95, 0.1], [2.0, 0.31, 7.65, 0.8], [2.5, 0.5, 7.8, -0.2]]
	for i in at_.size():
		var e: Array = at_[i]
		osoft(cloth_of("velour_velvet" if i % 2 else "linen", cols[i], 0.35), spot(e[0], e[2], e[3], e[1]), Vector3.ZERO, Vector3(0.62 - 0.02 * i, 0.22, 0.54), 0.1, 0.03, 0.0)

	# a little table beside them, a lamp and something to read
	round_table(spot(4.3, 8.25), 0.27, 0.55)
	table_lamp(Vector3(4.25, 0.55, 8.3), 1.1, 5.0)
	book(spot(4.42, 8.14, 0.5, 0.56) * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(0, 0.015, 0)), 0.03, 0.2, 0.14, Color("3a5a7a"), true)
	block_rect(4.3, 8.25, 0.5, 0.5)

## the hue wheel, high on the east wall: a brass ring of seven coloured glasses. The colour that is strongest in the
## gallery's magic just now is the one that glows
func _wheel() -> void:
	var f := on_wall("e", 4.75)
	var c := Vector3(0, 3.35, 0.12)
	for rr in [[1.05, 0.03], [0.62, 0.018]]:
		var ring_ := TorusMesh.new()
		ring_.inner_radius = rr[0] - rr[1]
		ring_.outer_radius = rr[0] + rr[1]
		ring_.rings = 56
		ring_.ring_segments = 8
		add(brass, ring_, f * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), c))
	oturn(brass, f, PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0.0), Vector2(0.13, 0.02), Vector2(0.06, 0.05), Vector2(0.03, 0.09), Vector2(0, 0.1)]), c, 24, Basis(Vector3(1, 0, 0), PI / 2.0))
	for k in 7:
		var a := PI / 2.0 + TAU * k / 7.0
		var out := Vector3(cos(a), sin(a), 0)
		orod(brass, f, c + out * 0.1, c + out * 1.03, 0.012, 8)
		orod(iron, f, c + out * 1.0, c + out * 1.0 - Vector3(0, 0, 0.12), 0.014, 6)
		var at_ := c + out * 0.835
		var rim := TorusMesh.new()
		rim.inner_radius = 0.165
		rim.outer_radius = 0.19
		rim.rings = 28
		rim.ring_segments = 6
		add(brass, rim, f * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), at_))
		var glass := StandardMaterial3D.new()
		var hue := Color.from_hsv(k / 7.0, 0.62, 0.8)
		glass.albedo_color = hue.darkened(0.35)
		glass.roughness = 0.12
		glass.emission_enabled = true
		glass.emission = hue
		glass.emission_energy_multiplier = 0.2
		var g := MeshInstance3D.new()
		g.mesh = Kit.lathe(PackedVector2Array([Vector2(0, -0.012), Vector2(0.17, -0.004), Vector2(0.17, 0.004), Vector2(0.1, 0.024), Vector2(0, 0.032)]), 28)
		g.material_override = glass
		g.transform = f * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), at_)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(g)
		hues.append([glass, k])

func _window_seat(x: float) -> void:
	var f := on_wall("s", LONG - x)
	ospan(oak, f, Vector3(-1.15, 0.0, 0.03), Vector3(1.15, 0.38, 0.46), 0.006)
	for k in 4:
		var u := -0.86 + k * 0.575
		ospan(oak_dark, f, Vector3(u - 0.24, 0.08, 0.455), Vector3(u + 0.24, 0.31, 0.475), 0.012)
	ospan(oak_dark, f, Vector3(-1.2, 0.38, 0.0), Vector3(1.2, 0.42, 0.5), 0.01)
	osoft(cloth_of("velour_velvet", Color("4a9094"), 0.4), f, Vector3(0, 0.47, 0.25), Vector3(2.24, 0.1, 0.44), 0.045, 0.012)
	for s in [-1.0, 1.0]:
		osoft(cloth_of("linen", Color("c8a050") if s < 0 else Color("8a3a4a"), 0.3), f * Transform3D(Basis(Vector3(1, 0, 0), -0.3), Vector3(s * 0.88, 0.68, 0.15)), Vector3.ZERO, Vector3(0.4, 0.36, 0.13), 0.06, 0.03)
	block_rect(x, WIDE - 0.25, 2.4, 0.5)

# ---------------------------------------------------------------- daylight

func _daylight_in() -> void:
	for x in WINDOWS:
		var s := SpotLight3D.new()
		s.name = "window_day"
		s.position = Vector3(x + 0.3, 3.3, WIDE - 0.15)
		root.add_child(s)
		s.look_at(room.to_global(Vector3(x - 1.0, 0.0, 3.8)), Vector3.UP)
		s.spot_range = 10.0
		s.spot_angle = 48.0
		s.spot_attenuation = 0.7
		s.shadow_enabled = true
		sunbeams.append(s)
	fill = OmniLight3D.new()
	fill.name = "window_fill"
	fill.position = Vector3(9.0, 2.6, 6.0)
	fill.omni_range = 13.0
	fill.omni_attenuation = 0.7
	fill.light_color = Color(0.96, 0.94, 0.9)
	root.add_child(fill)
	_by_the_hour()

func _by_the_hour() -> void:
	var h := hour()
	var day := 0.0 if h < 6.0 or h > 19.0 else clampf(sin((h - 6.0) / 13.0 * PI) * 1.25, 0.0, 1.0)
	for s in sunbeams:
		s.light_energy = 9.0 * day
		s.light_color = Color(1.0, 0.86, 0.68).lerp(Color(0.95, 0.96, 1.0), clampf(day * 1.4 - 0.2, 0.0, 1.0))
		s.visible = day > 0.01
	fill.light_energy = 2.2 * day
	fill.visible = day > 0.01

# ---------------------------------------------------------------- life

func _process(delta: float) -> void:
	if root == null:
		return
	super(delta)
	clock += delta
	_by_the_hour()
	for b in blooms:      # each opens slowly, stays open a while, and folds
		var o := smoothstep(-0.5, 0.5, sin(clock * b[2] + b[1]) + 0.2)
		for p in b[0]:
			p.rotation.z = lerpf(1.35, 0.12, o)
	for e in lifted:
		var n: Node3D = e[0]
		var s := clock * 0.9 + float(e[2])
		var dip := pow(maxf(0.0, sin(clock * 0.21 + float(e[2]) * 1.7)), 24.0)      # now and then it loses heart, and is caught
		n.position = e[1] + Vector3(0.02 * sin(s * 0.7), 0.05 * sin(s) - 0.24 * dip, 0.02 * cos(s * 0.6))
		n.rotation = Vector3(0.12 * sin(s * 0.8), clock * float(e[3]), 0.12 * cos(s * 0.9) + 0.4 * dip)
	for e in hues:
		var near := 0.5 + 0.5 * cos(clock * 0.16 - TAU * float(e[1]) / 7.0)
		e[0].emission_energy_multiplier = 0.15 + 1.5 * pow(near, 6.0)
	var late := CastleTime.within(hour(), 23.5, 6.5)
	bank_light.light_energy = move_toward(bank_light.light_energy, 0.6 if late else 2.0, delta * 0.4)
	for i in bank.size():
		var c: Array = bank[i]
		c[3] -= delta
		if c[3] <= 0.0:
			c[2] = not c[2]
			c[3] = randf_range(20.0, 60.0) if c[2] else randf_range(8.0, 25.0)
		var fl: MeshInstance3D = c[0]
		fl.visible = c[2] and (not late or i % 6 == 0)
		if fl.visible:
			flicker(fl, c[1], 1.7)
