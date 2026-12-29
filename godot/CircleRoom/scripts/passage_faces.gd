extends "res://scripts/small_dress.gd"
## What the hidden doors are disguised as (29 Dec 2026). Each says what it is when you open it ("the board of pegs swings in
## with every oilskin on it", "the crab pots are lashed to a tarred plank door"), and until now every one of them was the
## same flat coloured slab with a doorknob. data/passages.json gives an end its "look"; passages.gd hangs what is made here
## on the leaf, so it all swings with it.
##   planks         a ledged door of upright boards ("tint"), a thumb latch
##   rope           the same, and the sixth bell rope beside it, tied to no bell
##   stone          a door-shaped piece of the wall
##   ivy            boards or stone, under a curtain of ivy that has grown too neatly
##   pegs           a tongue-and-groove board, a peg rail, oilskins and a sou'wester, one peg bright and empty
##   mirror         a tall gilt-framed glass, candle stubs up both sides; they light one by one when it opens
##   pots           tarred boards with three crab pots lashed to them
##   pigeonholes    a column of the post room's own, one empty and labelled
##   airing         a slatted airing cupboard, warm linen showing between the slats
##   bookcase       a case of the library's own banded spines

const Castle := preload("res://scripts/castle.gd")

var stubs := []      # the mirror's flames, dark until it opens
var stub_light: OmniLight3D

## build it on `leaf` (hinged at x 0, its front at z 0.02), w wide and h high. `end` is the way's own dictionary
func face(r, leaf: Node3D, end: Dictionary, w: float, h: float) -> void:
	room = r
	root = leaf
	rng.seed = hash(str(end.look) + str(end.at))
	base_materials()
	prop_materials()
	var f := Transform3D(Basis.IDENTITY, Vector3(w / 2.0, 0.0, 0.0))
	match str(end.look):
		"planks": _planks(f, w, h, _tint(end, Color("8a6a48")))
		"rope":
			_planks(f, w, h, _tint(end, Color("8a6a48")))
		"stone": _stone(f, w, h, end)
		"ivy":
			if end.get("stone", false):
				_stone(f, w, h, end)
			else:
				_planks(f, w, h, _tint(end, Color("3f6a3c")))
			_ivy(f, w, h)
		"pegs": _pegs(f, w, h)
		"mirror": _glass(f, w, h)
		"pots": _pots(f, w, h)
		"pigeonholes": _pigeonholes(f, w, h)
		"airing": _airing(f, w, h)
		"bookcase": _bookcase(f, w, h)
	flush()

## what stands beside the door and does not swing with it
func beside(r, g: Node3D, end: Dictionary, w: float, h: float) -> void:
	if str(end.look) != "rope":
		return
	root = g
	_rope(Vector3(w / 2.0 + 0.2, 0.0, 0.14), float(end.get("rope_top", h + 0.6)))
	flush()

func _tint(end: Dictionary, was: Color) -> Color:
	return Color(end.tint) if end.has("tint") else was

func _stone(f: Transform3D, w: float, h: float, end: Dictionary) -> void:
	ospan(Kit.pbr("rustic_stone_wall", _tint(end, Color("8a7a66")), 1.3, 1.0, 0.0, 1.0), f, Vector3(-w / 2.0, 0.0, -0.02), Vector3(w / 2.0, h, 0.02), 0.0)

func _planks(f: Transform3D, w: float, h: float, c: Color) -> void:
	var m := Kit.pbr("oak_upright", c, 0.8, 1.0, 0.0, 0.8)
	var n := int(round(w / 0.135))
	ospan(Kit.flat(Color("17110c"), 0.95), f, Vector3(-w / 2.0, 0.0, -0.02), Vector3(w / 2.0, h, 0.0), 0.0)
	for k in n:
		ospan(m, f, Vector3(-w / 2.0 + k * w / n + 0.0025, 0.004, -0.004), Vector3(-w / 2.0 + (k + 1) * w / n - 0.0025, h - 0.004 - 0.004 * (k % 2), 0.02), 0.003)
	for y in [0.24, h - 0.3]:      # strap hinges from the hung side
		ospan(iron, f, Vector3(-w / 2.0, y, 0.018), Vector3(w / 2.0 - 0.18, y + 0.045, 0.027), 0.003)
		for k in 4:
			oturn(iron, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.011, 0.0), Vector2(0.008, 0.007), Vector2(0.0, 0.009)]), Vector3(-w / 2.0 + 0.08 + k * (w - 0.3) / 3.0, y + 0.0225, 0.027), 10, Basis(Vector3(1, 0, 0), PI / 2.0))
	ospan(iron, f, Vector3(w / 2.0 - 0.1, 0.98, 0.018), Vector3(w / 2.0 - 0.055, 1.14, 0.026), 0.004)
	ospan(brass, f, Vector3(w / 2.0 - 0.15, 1.09, 0.026), Vector3(w / 2.0 - 0.03, 1.105, 0.038), 0.003)      # the latch, worn bright

func _rope(p: Vector3, top: float) -> void:
	var hemp := cloth_of("linen", Color("c8b48a"), 0.05)
	cord(hemp, [Vector3(p.x, top, p.z), Vector3(p.x + 0.004, 1.9, p.z), Vector3(p.x, 1.62, p.z)], 0.011, 8)
	for k in 9:      # the sally: red, cream and blue wool
		turned(cloth_of("wool_rug", [Color("a02a2a"), Color("e8dcc0"), Color("2f4a80")][k % 3], 0.1), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.021, 0.004), Vector2(0.024, 0.03), Vector2(0.021, 0.056), Vector2(0.0, 0.06)]), Vector3(p.x, 1.08 + k * 0.06, p.z), 12)
	cord(hemp, [Vector3(p.x, 1.08, p.z), Vector3(p.x + 0.006, 0.8, p.z + 0.004), Vector3(p.x - 0.03, 0.62, p.z), Vector3(p.x + 0.02, 0.55, p.z), Vector3(p.x + 0.01, 0.78, p.z)], 0.011, 8)

# ------------------------------------------------------------------ ivy

func _leaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := [Vector2(0, 0), Vector2(0.42, 0.06), Vector2(0.52, 0.34), Vector2(0.28, 0.46), Vector2(0.24, 0.74), Vector2(0, 1.0), Vector2(-0.24, 0.74), Vector2(-0.28, 0.46), Vector2(-0.52, 0.34), Vector2(-0.42, 0.06)]
	for i in out.size():
		for q in [Vector3(0, 0.42, 0.1), Vector3(out[(i + 1) % out.size()].x, out[(i + 1) % out.size()].y, 0.0), Vector3(out[i].x, out[i].y, 0.0)]:
			st.set_normal((Vector3(0, 0, 1) + Vector3(q.x, 0, 0) * 0.5).normalized())
			st.set_uv(Vector2(q.x, q.y))
			st.add_vertex(q)
	st.generate_tangents()
	return st.commit()

func _ivy(f: Transform3D, w: float, h: float) -> void:
	var leaf := _leaf_mesh()
	var greens := []
	for c in ["2f5a2c", "3d6e34", "274a2a", "53803c"]:
		var m := Kit.flat(Color(c), 0.75).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		greens.append(m)
	var vine := Kit.flat(Color("4a3a26"), 0.9)
	var n := int(w / 0.055)
	for k in n:
		var x := lerpf(-w / 2.0 - 0.03, w / 2.0 + 0.03, (k + 0.5) / n)
		var foot := h * rng.randf_range(0.02, 0.5) if k % 3 else h * rng.randf_range(0.0, 0.16)
		var pts := []
		var y := h + 0.06
		while y > foot:
			pts.append(Vector3(x + 0.025 * sin(y * 5.0 + k), y, 0.035 + 0.02 * sin(y * 3.0 + k * 2.0)))
			y -= 0.09
		if pts.size() > 1:
			cord(vine, pts.map(func(p): return f * p), 0.004, 4)
		for p in pts:
			for s in 2:
				var size := rng.randf_range(0.055, 0.105)
				var turn := Basis(Vector3(0, 0, 1), PI + rng.randf_range(-0.8, 0.8)) * Basis(Vector3(1, 0, 0), rng.randf_range(-0.5, 0.25)) * Basis(Vector3(0, 1, 0), rng.randf_range(-0.5, 0.5))
				add(greens[rng.randi() % 4], leaf, f * Transform3D(turn.scaled(Vector3.ONE * size), p + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.03, 0.05), rng.randf_range(0.0, 0.03))))

# ------------------------------------------------------------------ the oilskins

func _pegs(f: Transform3D, w: float, h: float) -> void:
	var m := Kit.pbr("oak_upright", Color("c2a27a"), 0.8, 0.8, 0.0, 0.7)
	var rail := Kit.pbr("oak", Color("7a5a3e"), 0.6, 1.0, 0.0, 0.6)
	var n := int(round(w / 0.1))
	for k in n:      # tongue and groove, a bead at each joint
		ospan(m, f, Vector3(-w / 2.0 + k * w / n + 0.001, 0.0, -0.02), Vector3(-w / 2.0 + (k + 1) * w / n - 0.001, h, 0.014), 0.004)
	ospan(rail, f, Vector3(-w / 2.0, 0.0, 0.0), Vector3(w / 2.0, 0.12, 0.026), 0.005)
	ospan(rail, f, Vector3(-w / 2.0 - 0.01, h - 0.04, -0.02), Vector3(w / 2.0 + 0.01, h, 0.045), 0.008)
	var y := h - 0.26
	ospan(rail, f, Vector3(-w / 2.0, y - 0.05, 0.01), Vector3(w / 2.0, y + 0.05, 0.034), 0.006)
	var peg := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.01, 0.03), Vector2(0.009, 0.075), Vector2(0.017, 0.085), Vector2(0.017, 0.1), Vector2(0.0, 0.106)])
	var up := Basis(Vector3(1, 0, 0), PI / 2.0 - 0.25)
	var bright: StandardMaterial3D = brass.duplicate()
	bright.albedo_color = Color("ffe2a0")
	for k in 5:
		var x := lerpf(-w / 2.0 + 0.09, w / 2.0 - 0.09, k / 4.0)
		oturn(bright if k == 3 else rail, f, peg, Vector3(x, y, 0.034), 14, up)
	for e in [[0, Color("d8a028"), 0.98], [1, Color("2c4460"), 0.86], [2, Color("d0982a"), 1.02], [4, Color("4e5a38"), 0.92]]:
		var x := lerpf(-w / 2.0 + 0.09, w / 2.0 - 0.09, e[0] / 4.0)
		_oilskin(f * Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.03, 0.03)), Vector3(x, y - 0.005, 0.1 + 0.022 * (e[0] % 2))), e[1], e[2])
	# a sou'wester over the first coat's peg
	oturn(Kit.flat(Color("e0aa30"), 0.35), f, PackedVector2Array([Vector2(0.0, 0.13), Vector2(0.05, 0.12), Vector2(0.085, 0.08), Vector2(0.095, 0.02), Vector2(0.15, -0.015), Vector2(0.148, -0.022), Vector2(0.09, 0.008), Vector2(0.0, 0.01)]), Vector3(-w / 2.0 + 0.1, y - 0.005, 0.135), 20, Basis(Vector3(1, 0, 0), 0.95))

## an oilskin on its peg: the coat falling in folds from the collar, two sleeves, a collar turned up
func _oilskin(xf: Transform3D, c: Color, long: float) -> void:
	var m := Kit.flat(c, 0.38).duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cols := 22
	var rows := 12
	var grid := []
	for j in rows + 1:
		var v := float(j) / rows
		var half := lerpf(0.045, 0.115, smoothstep(0.0, 0.16, v)) + 0.03 * v
		var deep := lerpf(0.028, 0.05, v)
		var row := []
		for i in cols + 1:
			var a := TAU * i / cols
			var fold := 1.0 + 0.16 * v * sin(a * 7.0 + c.r * 9.0)
			row.append(Vector3(cos(a) * half * fold, -v * long, sin(a) * deep * fold))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows:
		for i in cols:
			for q in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
				st.set_uv(Vector2(float(q[0]) / cols, float(q[1]) / rows))
				st.add_vertex(grid[q[1]][q[0]])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	add(m, st.commit(), xf)
	for s in [-1.0, 1.0]:
		cord(m, [xf * Vector3(s * 0.09, -0.05, 0.0), xf * Vector3(s * 0.128, -0.2, 0.012), xf * Vector3(s * 0.135, -0.42, 0.02), xf * Vector3(s * 0.128, -0.56, 0.03)], 0.034, 10)
	osoft(m, xf, Vector3(0, 0.0, 0.0), Vector3(0.13, 0.07, 0.07), 0.028, 0.0)
	for k in 4:
		oturn(Kit.flat(Color("20201e"), 0.4), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.009, 0.0), Vector2(0.007, 0.004), Vector2(0.0, 0.005)]), Vector3(0.012, -0.16 - k * 0.14, 0.05 + 0.004 * k), 10, Basis(Vector3(1, 0, 0), PI / 2.0))

# ------------------------------------------------------------------ the mirror

func _glass(f: Transform3D, w: float, h: float) -> void:
	var gilt := Kit.pbr("brass_aged", Color("e0b860"), 0.5, 0.5, 0.35, 0.42)
	ospan(oak_dark, f, Vector3(-w / 2.0, 0.0, -0.02), Vector3(w / 2.0, h, 0.012), 0.004)
	var iw := w - 0.24
	var y0 := 0.2
	var y1 := h - 0.16
	for e in [[0.05, 0.03, 0.05], [0.022, 0.05, 0.026]]:      # two mouldings, the inner one proud
		var t_: float = e[0]
		var o: float = 0.022 if t_ > 0.03 else 0.0
		for s in [-1.0, 1.0]:
			ospan(gilt, f, Vector3(s * (iw / 2.0 + o), y0 - o - t_, 0.0), Vector3(s * (iw / 2.0 + o + t_), y1 + o + t_, e[1]), 0.008)
		for y in [y0 - o - t_, y1 + o]:
			ospan(gilt, f, Vector3(-iw / 2.0 - o - t_, y, 0.0), Vector3(iw / 2.0 + o + t_, y + t_, e[1]), 0.008)
	var silver := StandardMaterial3D.new()      # old silvering: it gives back the room's light, not its picture
	silver.albedo_color = Color("aeb8bc")
	silver.metallic = 0.9
	silver.roughness = 0.12
	silver.emission_enabled = true
	silver.emission = Color("3a3630")
	silver.emission_energy_multiplier = 0.5
	ospan(silver, f, Vector3(-iw / 2.0, y0, 0.0), Vector3(iw / 2.0, y1, 0.016), 0.0)
	for k in 5:      # and is foxed at its edges
		var a := rng.randf()
		ospan(Kit.flat(Color("6e6a60"), 0.8), f, Vector3(lerpf(-iw / 2.0, iw / 2.0 - 0.03, a), y0, 0.0), Vector3(lerpf(-iw / 2.0, iw / 2.0 - 0.03, a) + rng.randf_range(0.015, 0.04), y0 + rng.randf_range(0.008, 0.03), 0.0165), 0.0)
	var pan := PackedVector2Array([Vector2(0.0, -0.01), Vector2(0.022, -0.008), Vector2(0.032, 0.006), Vector2(0.028, 0.006), Vector2(0.01, 0.0), Vector2(0.0, 0.0)])
	for k in 5:
		for s in [-1.0, 1.0]:
			var p := Vector3(s * (w / 2.0 - 0.052), lerpf(0.62, h - 0.26, k / 4.0), 0.085)
			rib(gilt, [f * Vector3(p.x, p.y - 0.03, 0.03), f * Vector3(p.x, p.y - 0.045, 0.06), f * Vector3(p.x, p.y - 0.012, p.z)], 0.009, 0.009, 0.002)
			oturn(gilt, f, pan, p, 14)
			var fl := candle(f * p, rng.randf_range(0.03, 0.075), 0.0125)
			fl.visible = false
			stubs.append(fl)
	stub_light = OmniLight3D.new()
	stub_light.light_color = Color(1.0, 0.76, 0.46)
	stub_light.light_energy = 0.0
	stub_light.omni_range = 3.0
	stub_light.position = f * Vector3(0, 1.4, 0.35)
	root.add_child(stub_light)

## the stubs light themselves one by one (at once when the way was found before)
func opened(quiet: bool) -> void:
	for i in stubs.size():
		var fl: Node3D = stubs[i]
		if quiet or not is_inside_tree():
			fl.visible = true
		else:
			get_tree().create_timer(0.09 * i).timeout.connect(func(): if is_instance_valid(fl): fl.visible = true)
	if stub_light != null:
		if quiet:
			stub_light.light_energy = 0.7
		else:
			create_tween().tween_property(stub_light, "light_energy", 0.7, 1.0)

func _process(delta: float) -> void:
	super(delta)
	for i in stubs.size():
		if stubs[i].visible:
			flicker(stubs[i], i * 0.37)

# ------------------------------------------------------------------ crab pots, pigeonholes, linen, books

func _pots(f: Transform3D, w: float, h: float) -> void:
	var tar := Kit.pbr("oak_upright", Color("3e342a"), 0.7, 1.0, 0.0, 0.7)
	var n := int(round(w / 0.14))
	for k in n:
		ospan(tar, f, Vector3(-w / 2.0 + k * w / n + 0.002, 0.0, -0.02), Vector3(-w / 2.0 + (k + 1) * w / n - 0.002, h - 0.005 * (k % 2), 0.02), 0.004)
	for e in [[0.0, 0.0, 0.06], [0.45, 0.03, -0.05], [0.9, -0.02, 0.09]]:
		creel(f * Vector3(e[1], e[0] + 0.02, 0.31), 0.54, 0.43, e[2])
	var hemp := cloth_of("linen", Color("b89a68"), 0.05)
	for y in [0.3, 0.74, 1.2]:      # lashed on
		cord(hemp, [f * Vector3(-0.36, y, 0.02), f * Vector3(-0.32, y - 0.02, 0.3), f * Vector3(-0.29, y - 0.02, 0.6), f * Vector3(0.0, y - 0.035, 0.605), f * Vector3(0.29, y - 0.01, 0.6), f * Vector3(0.33, y, 0.3), f * Vector3(0.36, y + 0.02, 0.02)], 0.009, 6)
	for k in 5:      # cork floats on a line over the top
		oturn(cork_m, f, PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.04, -0.045), Vector2(0.052, 0.0), Vector2(0.04, 0.045), Vector2(0.0, 0.05)]), Vector3(-0.2 + k * 0.1, 1.39 + 0.02 * (k % 2), 0.34 + 0.05 * sin(k * 2.0)), 12, Basis(Vector3(0, 0, 1), PI / 2.0))
	for k in 5:      # a coil of line on a nail above them
		ring(hemp, f * Vector3(0.18, h - 0.32 - 0.006 * k, 0.035 + 0.012 * k), 0.1 + 0.006 * (k % 2), 0.008, f.basis * Basis(Vector3(1, 0, 0), PI / 2.0), 20)

## two columns of the post room's case (wing_post_room.gd leaves them out): the same oak, the same rows, letters in them
func _pigeonholes(f: Transform3D, w: float, h: float) -> void:
	var m := oak
	var deep := 0.2
	var cols := 2
	var rows := 8
	ospan(m, f, Vector3(-w / 2.0, 0.0, -0.02), Vector3(w / 2.0, h, 0.012), 0.0)
	for k in cols + 1:
		var x := lerpf(-w / 2.0 + 0.007, w / 2.0 - 0.007, float(k) / cols)
		ospan(m, f, Vector3(x - 0.007, 0.0, 0.0), Vector3(x + 0.007, h, deep), 0.002)
	var rh := h / rows
	var cw := w / cols
	var tints := [Color("f3ead6"), Color("e8dcc0"), Color("efe0c8"), Color("d8d0c0"), Color("e0c8b0")]
	for j in rows + 1:
		var y := rh * j
		ospan(m, f, Vector3(-w / 2.0, maxf(y - 0.01, 0.0), 0.0), Vector3(w / 2.0, minf(y + 0.01, h), deep), 0.003)
		if j == rows:
			break
		for i in cols:
			var x := -w / 2.0 + cw * (i + 0.5)
			if j == 4 and i == 1:      # CASTLE, INTERNAL: never any post in it, and a ring at the back
				ring(brass, f * Vector3(x, y + rh * 0.5, 0.024), 0.026, 0.004, f.basis * Basis(Vector3(1, 0, 0), PI / 2.0), 18)
				var tag := Label3D.new()
				tag.text = "CASTLE, INTERNAL"
				tag.font = load("res://art/fonts/IMFellEnglish-Regular.ttf")
				tag.font_size = 40
				tag.outline_size = 0
				tag.pixel_size = 0.00062
				tag.modulate = Color("f0dfb4")
				tag.shaded = true
				tag.double_sided = false
				tag.position = f * Vector3(x, y, deep + 0.0045)
				ospan(oak_dark, f, Vector3(x - 0.13, y - 0.016, deep - 0.002), Vector3(x + 0.13, y + 0.016, deep + 0.0035), 0.002)
				root.add_child(tag)
				continue
			var up := y + 0.01
			for k in rng.randi_range(1, 3):
				var t_ := rng.randf_range(0.015, 0.05)
				obox(Kit.pbr("paper002", tints[rng.randi() % 5], 0.3, 0.3, 0.0, 0.9), f, Vector3(x + rng.randf_range(-0.03, 0.03), up + t_ / 2.0, deep - 0.07 - rng.randf_range(0.0, 0.03)), Vector3(rng.randf_range(0.16, 0.22), t_, 0.12), 0.004, rng.randf_range(-0.12, 0.12))
				up += t_

func _airing(f: Transform3D, w: float, h: float) -> void:
	var cream := Kit.pbr("oak_upright", Color("e6dcc0"), 0.8, 0.5, 0.0, 0.7)
	var slat := Kit.pbr("oak", Color("dccfae"), 0.8, 0.5, 0.0, 0.7)
	ospan(Kit.flat(Color("2c2118"), 0.95), f, Vector3(-w / 2.0 + 0.02, 0.0, -0.02), Vector3(w / 2.0 - 0.02, h - 0.02, 0.0), 0.0)
	var linens := [Color("f4efe2"), Color("dfe6ea"), Color("efd9d0"), Color("e6e2c4")]
	for j in 4:      # folded sheets on the shelves behind the slats
		for k in 2:
			for q in 3:
				osoft(cloth_of("linen", linens[(j + k + q) % 4], 0.4), f, Vector3((k - 0.5) * w * 0.44, 0.32 + j * 0.42 + q * 0.062, 0.018), Vector3(w * 0.36, 0.058, 0.034), 0.014, 0.0)
	ospan(cream, f, Vector3(-w / 2.0 - 0.02, h - 0.05, -0.02), Vector3(w / 2.0 + 0.02, h + 0.01, 0.12), 0.01)
	ospan(cream, f, Vector3(-w / 2.0, 0.0, 0.02), Vector3(w / 2.0, 0.1, 0.085), 0.006)
	for s in [-1.0, 1.0]:      # two doors
		var c: float = s * w * 0.25
		var half := w * 0.25 - 0.004
		for e in [-1.0, 1.0]:
			ospan(cream, f, Vector3(c + e * half, 0.1, 0.045), Vector3(c + e * (half - 0.05), h - 0.05, 0.08), 0.004)
		for y in [0.1, 0.98, h - 0.13]:
			ospan(cream, f, Vector3(c - half, y, 0.045), Vector3(c + half, y + 0.08, 0.08), 0.004)
		var y := 0.2
		while y < h - 0.15:
			if not (y > 0.94 and y < 1.08):
				add(slat, block_mesh(Vector3(2.0 * half - 0.09, 0.006, 0.042), 0.002), f * Transform3D(Basis(Vector3(1, 0, 0), 0.62), Vector3(c, y, 0.062)))
			y += 0.05
		oturn(brass, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.007, 0.012), Vector2(0.016, 0.02), Vector2(0.0, 0.03)]), Vector3(s * 0.035, 1.02, 0.08), 14, Basis(Vector3(1, 0, 0), PI / 2.0))

func _bookcase(f: Transform3D, w: float, h: float) -> void:
	var wood := Kit.pbr("oak", Color("8c6446"), 0.7, 1.0, 0.0, 0.6)      # the library's own cases, under the same lamps
	upright[wood] = Kit.pbr("oak_upright", Color("8c6446"), 0.7, 1.0, 0.0, 0.6)
	var shelf := Transform3D(f.basis, f.origin + Vector3(0, 0, -0.01))
	var tops: Array = bookcase(shelf, w, 0.3, h, 6, wood)
	var step := (h - 0.09) / 6.0
	for i in tops.size():
		books(shelf, -w / 2.0 + 0.04, w / 2.0 - 0.04, tops[i], 0.29, 40 + i, step - 0.05, 0.24, [Color("8a2c26"), Color("2f6048"), Color("345278"), Color("7a5230"), Color("a0743a"), Color("5c4470")])
