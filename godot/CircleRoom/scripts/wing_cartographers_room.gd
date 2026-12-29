extends "res://scripts/small_dress.gd"
## The Cartographer's Room. Its own words are "maps on every wall, maps in long drawers, maps on the ceiling, and in the
## middle a table with the whole castle drawn on it, still being argued over" (26 Dec 2026: the globe spins and a drawer
## slides out; 29 Dec 2026: the rest). It was a tan slab with five black oblongs on it, a black cube, a block for a chest and
## one same three-line card on each wall. Now:
##   the great map   the castle's real plan in five inks and three hands, the red thread pinned from "you are here" to the
##                   round tower with the heart by it, four pencilled crosses, and a cat's paws across it
##                   (scripts/godot/make_dress_pictures.py great_map), on an oak table with his tools about it
##   the walls       framed: the coast, the stars (the ones the tower's own glass shows), the castle cut through
##   the ceiling     two linen charts slung on cords under the drum
##   the drawers     a plan chest of five long ones, and a rack of rolled charts under the stars
##   his place       a sloping desk in the corner with a sheet begun on it, a high stool
## `--nomapdress` shows the old room.

const PINS := {      # metres from the sheet's middle, printed by make_dress_pictures.py
	"me": Vector2(-0.383, -0.597),
	"tower": Vector2(-0.143, 0.114),
}
const TABLE := Vector3(3.6, 0.88, 3.0)      # the middle of its top
## where each chart is on pictures/charts.jpg (2048 x 1460)
const CHARTS := {"coast": Rect2(0, 0, 1260, 790), "sky": Rect2(1270, 0, 778, 790), "section": Rect2(0, 800, 900, 660), "cats": Rect2(910, 800, 1138, 660)}
const INKS := [Color("5c3a22"), Color("344c7a"), Color("3e624a"), Color("aa701e"), Color("683a68")]

var globe: Node3D
var drawer: Node3D
var _open := false

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nomapdress"):
		return
	cfg = {"L": 8.0, "W": 7.0, "H": 5.0, "seed": 26}
	build_props_only(r)
	prop_materials()
	warm_oaks()
	soften_lamps()
	hide_nodes(["mw_frame", "mw_sheet", "mw_coast", "mw_isle", "mw_isle2", "mw_isle3", "mw_route", "mw_x", "mw_compass", "mw_needle"])
	hide_old(["mt_", "mw_", "prop_"], [])
	open_rect(3.2, 4.2, 4.0, 5.0)      # the black cube's place
	_table()
	_great_map()
	_tools()
	_framed("n", 4.0, 2.3, 2.2, "coast")
	_framed("w", u_of("w", 5.5), 2.47, 1.12, "sky")
	_framed("w", u_of("w", 2.0), 2.15, 1.2, "section")
	_slung(Vector3(2.0, 4.1, 5.45), 1.95, "charts", _uv("cats"))
	_slung(Vector3(6.0, 4.1, 1.55), 1.95, "chart_wood", Rect2(0, 0, 1, 1))
	_chest()
	_rack()
	_desk()
	_globe(Vector3(6.8, 0.0, 1.0))
	flush()
	tint_lamps()

func used(_i: int, step: Dictionary) -> void:
	if root == null:
		return
	match str(step.label):
		"spin the globe":
			var to := globe.rotation.y + TAU * 7.0 + randf() * TAU      # never the same sea twice
			room.create_tween().tween_property(globe, "rotation:y", to, 5.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			room.sfx("paper/page_riffle", 0, -12.0, 0.6)
		"open a map drawer":
			_open = not _open
			room.sfx("foley/drawer_open", 0, -6.0, 0.8)
			room.create_tween().tween_property(drawer, "position:x", 0.5 if _open else 0.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _uv(nm: String) -> Rect2:
	var c: Rect2 = CHARTS[nm]
	return Rect2(c.position / Vector2(2048, 1460), c.size / Vector2(2048, 1460))

# ------------------------------------------------------------------ the table

func _table() -> void:
	var f := Transform3D(Basis.IDENTITY, Vector3(TABLE.x, 0.0, TABLE.z))
	var h := TABLE.y
	var hw := 1.6
	var hd := 1.0
	for k in 5:      # five boards and a breadboard end each side
		var z := lerpf(-hd, hd, k / 5.0)
		ospan(oak, f, Vector3(-hw + 0.13, h - 0.045, z + 0.001), Vector3(hw - 0.13, h, z + hd * 0.4 - 0.001), 0.003)
	for s in [-1.0, 1.0]:
		ospan(oak, f, Vector3(s * hw, h - 0.05, -hd), Vector3(s * (hw - 0.129), h + 0.001, hd), 0.008)
		ospan(oak_dark, f, Vector3(-hw + 0.16, h - 0.17, s * (hd - 0.13) - 0.014), Vector3(hw - 0.16, h - 0.045, s * (hd - 0.13) + 0.014), 0.004)
		ospan(oak_dark, f, Vector3(s * (hw - 0.17) - 0.014, h - 0.17, -hd + 0.13), Vector3(s * (hw - 0.17) + 0.014, h - 0.045, hd - 0.13), 0.004)
	var leg := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.044, 0.03), Vector2(0.03, 0.07), Vector2(0.034, 0.1), Vector2(0.034, 0.24), Vector2(0.03, 0.26),
		Vector2(0.056, 0.38), Vector2(0.05, 0.5), Vector2(0.028, 0.6), Vector2(0.044, 0.63), Vector2(0.044, 0.66), Vector2(0.0, 0.66)])
	for x in [-hw + 0.17, 0.0, hw - 0.17]:
		for s in [-1.0, 1.0]:
			oturn(oak_dark, f, leg, Vector3(x, 0.0, s * (hd - 0.13)), 16)
			obox(oak_dark, f, Vector3(x, h - 0.135, s * (hd - 0.13)), Vector3(0.1, 0.17, 0.1), 0.008)
	# a slatted shelf below, and what has slid to the back of it
	for s in [-1.0, 1.0]:
		ospan(oak_dark, f, Vector3(-hw + 0.17, 0.13, s * (hd - 0.13) - 0.02), Vector3(hw - 0.17, 0.2, s * (hd - 0.13) + 0.02), 0.006)
	for k in 9:
		var x := lerpf(-hw + 0.3, hw - 0.3, k / 8.0)
		ospan(oak, f, Vector3(x - 0.06, 0.2, -hd + 0.12), Vector3(x + 0.06, 0.222, hd - 0.12), 0.004)
	for k in 9:
		var z := 0.62 - (k % 5) * 0.062 - (0.03 if k > 4 else 0.0)
		_roll(f * Vector3(-0.75, 0.253 + (0.055 if k > 4 else 0.0), z), Vector3(1, 0, 0.02 * (k % 3 - 1)), 0.75 + 0.09 * (k % 4), 0.031, k)
	for k in 4:      # atlases, lying flat
		obox(cover_of([Color("5a2a22"), Color("2a4a4a"), Color("7a5a24"), Color("35406a")][k], true), f, Vector3(0.75, 0.244 + k * 0.047, 0.35), Vector3(0.56 - k * 0.04, 0.043, 0.42 - k * 0.03), 0.006, 0.12 * (k % 3 - 1))
		obox(paper_m, f, Vector3(0.757, 0.244 + k * 0.047, 0.356), Vector3(0.556 - k * 0.04, 0.033, 0.418 - k * 0.03), 0.0, 0.12 * (k % 3 - 1))

## a rolled chart from its middle, along `way`, tied with a ribbon
func _roll(c: Vector3, way: Vector3, long: float, r: float, k: int) -> void:
	var d := way.normalized()
	rod(_vellum(k), c - d * long / 2.0, c + d * long / 2.0, r, 12)
	var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var bs := Basis(side, d, side.cross(d))
	for s in [-1.0, 1.0]:      # the spiral of its end
		ring(Kit.flat(Color("8a744c"), 0.9), c + d * (s * (long / 2.0 + 0.0006)), r * 0.55, 0.0016, bs, 12)
	add(cloth_of("crepe_satin", [Color("8a2036"), Color("35508a"), Color("3f6a48"), Color("a07428")][k % 4], 0.1), torus_mesh(r + 0.001, 0.003, 14, 6), Transform3D(bs, c + d * long * (0.12 if k % 2 else -0.1)))

func _vellum(k: int) -> StandardMaterial3D:
	return Kit.flat([Color("e6d7ae"), Color("d8c391"), Color("efe4c6"), Color("cdb683")][k % 4], 0.9)

func _on_map(p: Vector2, up := 0.0) -> Vector3:
	return TABLE + Vector3(p.x, 0.004 + up, p.y)

func _great_map() -> void:
	var m := picture("great_map", 0.92)
	m.albedo_color = Color(0.92, 0.92, 0.92)
	sheet(m, Transform3D(flat(), TABLE + Vector3(0, 0.0035, 0)), 2.84, 1.66, Rect2(0, 0, 1, 1), 0.012)
	var red := cloth_of("linen", Color("c0281e"), 0.05)
	var a := _on_map(PINS.me, 0.026)
	var b := _on_map(PINS.tower, 0.026)
	var by := [a, _on_map(Vector2(-0.34, -0.36), 0.006), _on_map(Vector2(-0.05, -0.27), 0.006), _on_map(Vector2(-0.09, 0.0), 0.007), b]
	cord(red, by, 0.0024, 6)
	cord(red, [b, _on_map(PINS.tower + Vector2(0.03, 0.05), 0.003), _on_map(PINS.tower + Vector2(0.09, 0.06), 0.003), _on_map(PINS.tower + Vector2(0.13, 0.1), 0.003)], 0.002, 5)
	_pin(_on_map(PINS.me), Color("d8a840"))
	_pin(_on_map(PINS.tower), Color("c83a2c"))

func _pin(p: Vector3, c: Color) -> void:
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0012, 0.0), Vector2(0.0012, 0.03), Vector2(0.0, 0.03)]), p, 6)
	turned(Kit.flat(c, 0.25), PackedVector2Array([Vector2(0.0, 0.026), Vector2(0.007, 0.029), Vector2(0.011, 0.038), Vector2(0.007, 0.047), Vector2(0.0, 0.049)]), p, 14)

## five inks and their pens along the far edge, dividers walking the garden, a glass over the crosses, his lamp and his cup
func _tools() -> void:
	var f := Transform3D(Basis.IDENTITY, TABLE)
	var pot := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.033, 0.03), Vector2(0.018, 0.042), Vector2(0.021, 0.052), Vector2(0.014, 0.052), Vector2(0.013, 0.04), Vector2(0.0, 0.04)])
	obox(oak_dark, f, Vector3(0.36, 0.009, -0.905), Vector3(0.5, 0.018, 0.1), 0.004)
	for k in 5:
		var at_ := Vector3(0.36 + (k - 2) * 0.092, 0.018, -0.905)
		oturn(Kit.flat(INKS[k], 0.12), f, pot, at_, 16)
		if k in [1, 3, 4]:      # a quill left standing in it
			var tip := at_ + Vector3(0.05 - k * 0.025, 0.25, -0.03 + k * 0.012)
			orod(Kit.flat(Color("efe8d8"), 0.6), f, at_ + Vector3(0, 0.03, 0), tip, 0.0022, 5)
			for s in [-1.0, 1.0]:
				obeam(Kit.flat([Color("e8e0d0"), Color("8a6a4a"), Color("d8d0c4")][k % 3], 0.8), f, at_.lerp(tip, 0.45) + Vector3(s * 0.007, 0, 0), tip + Vector3(s * 0.002, 0, 0), 0.014, 0.0015, 0.0005)
	for s in [-1.0, 1.0]:
		orod(brass, f, Vector3(0.62, 0.155, -0.3), Vector3(0.62 + s * 0.045, 0.006, -0.3 + s * 0.012), 0.004, 8)
	oturn(brass, f, PackedVector2Array([Vector2(0.0, 0.142), Vector2(0.011, 0.146), Vector2(0.011, 0.164), Vector2(0.004, 0.17), Vector2(0.004, 0.186), Vector2(0.0, 0.188)]), Vector3(0.62, 0.0, -0.3), 12)
	var g := Vector3(1.12, 0.018, 0.42)      # the reading glass, laid over the third cross
	ring(brass, f * g, 0.078, 0.006, Basis.IDENTITY, 30)
	oturn(glass_of(Color(0.86, 0.94, 0.96, 0.16)), f, PackedVector2Array([Vector2(0.0, -0.004), Vector2(0.05, -0.003), Vector2(0.076, 0.0), Vector2(0.05, 0.003), Vector2(0.0, 0.005)]), g, 24)
	orod(oak_dark, f, g + Vector3(0.08, -0.004, 0.03), g + Vector3(0.2, -0.008, 0.076), 0.011, 10)
	obox(brass, f, Vector3(-0.75, 0.006, 0.86), Vector3(0.62, 0.004, 0.045), 0.001, -0.05)      # a rule, straight for once
	for k in 13:
		obox(iron, f, Vector3(-0.75, 0.0083, 0.86) + Basis(Vector3.UP, -0.05) * Vector3(-0.29 + k * 0.0483, 0, -0.013), Vector3(0.0016, 0.0006, 0.018 if k % 3 else 0.026), 0.0, -0.05)
	for e in [Vector3(-1.33, 0.004, 0.72), Vector3(1.3, 0.004, 0.74), Vector3(1.31, 0.004, -0.72)]:      # sea stones hold the corners
		osoft(Kit.flat([Color("6f7476"), Color("8a857a"), Color("5c6468")][int(absf(e.x * 100)) % 3], 0.55), f, e + Vector3(0, 0.02, 0), Vector3(0.12, 0.046, 0.085), 0.022, 0.004, e.z)
	table_lamp(f * Vector3(-1.36, 0.0, -0.74), 0.9, 4.2)
	model("cocoa_mug", f * Transform3D(Basis(Vector3.UP, 0.7), Vector3(-1.48, 0.0, 0.18)))
	stool(spot(2.75, 4.42), 0.6, 0.18, oak, Color("6a3a2a"))
	stool(spot(4.75, 1.62), 0.6, 0.18, oak, Color("35507a"))
	block_rect(2.75, 4.42, 0.3, 0.3)
	block_rect(4.75, 1.62, 0.3, 0.3)

# ------------------------------------------------------------------ the walls and the ceiling

func _framed(wall: String, u: float, v: float, w: float, nm: String) -> void:
	var c: Rect2 = CHARTS[nm]
	var h: float = w * c.size.y / c.size.x
	var f := frame(wall) * Transform3D(Basis.IDENTITY, Vector3(u, v, 0.055))
	obox(oak_dark, f, Vector3(0, 0, 0.0), Vector3(w + 0.09, h + 0.09, 0.03), 0.004)
	sheet(picture("charts", 0.92), f * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0175)), w, h, _uv(nm))
	for s in [-1.0, 1.0]:
		obox(oak, f, Vector3(0, s * (h / 2.0 + 0.028), 0.02), Vector3(w + 0.13, 0.062, 0.042), 0.012)
		obox(oak, f, Vector3(s * (w / 2.0 + 0.028), 0, 0.02), Vector3(0.062, h + 0.0, 0.042), 0.012)
		obox(brass, f, Vector3(0, s * (h / 2.0 + 0.002), 0.03), Vector3(w, 0.007, 0.012), 0.002)
		obox(brass, f, Vector3(s * (w / 2.0 + 0.002), 0, 0.03), Vector3(0.007, h, 0.012), 0.002)

## a linen chart on two poles, slung across a corner under the drum so that it leans over you
func _slung(c: Vector3, w: float, pic: String, uv: Rect2) -> void:
	var h := w * (660.0 / 1138.0 if pic == "charts" else 620.0 / 1024.0)
	var inward := (Vector3(4.0, c.y, 3.5) - c).normalized()
	var up := (inward * cos(0.62) + Vector3.UP * sin(0.62)).normalized()
	var x := up.cross((inward * sin(0.62) - Vector3.UP * cos(0.62)).normalized())
	var f := Transform3D(Basis(x, up, x.cross(up)), c)
	var m := picture(pic, 0.95)
	sheet(m, f, w, h, uv, 0.02)
	for s in [-1.0, 1.0]:
		orod(oak_dark, f, Vector3(-w / 2.0 - 0.06, s * h / 2.0, 0), Vector3(w / 2.0 + 0.06, s * h / 2.0, 0), 0.016, 10)
		for e in [-1.0, 1.0]:
			var p := f * Vector3(e * (w / 2.0 + 0.03), s * h / 2.0, 0)
			ring(brass, p, 0.021, 0.003, f.basis * Basis(Vector3(0, 0, 1), PI / 2.0), 12)
			rod(cloth_of("linen", Color("b8a47c"), 0.05), p, Vector3(p.x, 5.0, p.z), 0.005, 6)

# ------------------------------------------------------------------ the drawers, the rack and his desk

func _chest() -> void:
	var xf := on_wall("w", u_of("w", 2.5), 0.08)
	var w := 2.56
	var d := 0.78
	var h := 1.0
	ospan(oak_dark, xf, Vector3(-w / 2.0 + 0.03, 0.0, 0.0), Vector3(w / 2.0 - 0.03, 0.1, d - 0.05), 0.006)
	ospan(oak, xf, Vector3(-w / 2.0, 0.1, 0.0), Vector3(w / 2.0, h - 0.035, d - 0.03), 0.006)
	ospan(oak_dark, xf, Vector3(-w / 2.0 - 0.03, h - 0.035, 0.0), Vector3(w / 2.0 + 0.03, h, d + 0.02), 0.012)
	for s in [-1.0, 0.0, 1.0]:      # the stiles
		if s != 0.0:
			ospan(oak_dark, xf, Vector3(s * w / 2.0, 0.1, d - 0.05), Vector3(s * (w / 2.0 - 0.05), h - 0.035, d - 0.006), 0.005)
	var n := 5
	var dh := (h - 0.035 - 0.1) / n
	for k in n:
		if k != 3:
			_long_drawer(xf, 0.1 + dh * (k + 0.5), w - 0.11, dh, d)
	var y3 := 0.1 + dh * 3.5
	ospan(Kit.flat(Color("241812"), 0.9), xf, Vector3(-w / 2.0 + 0.055, y3 - dh / 2.0 + 0.004, d - 0.031), Vector3(w / 2.0 - 0.055, y3 + dh / 2.0 - 0.004, d - 0.027), 0.0)
	drawer = own_node("chest_drawer", func():
		_long_drawer(xf, y3, w - 0.11, dh, d)
		var lo := y3 - dh / 2.0 + 0.012
		ospan(oak_dark, xf, Vector3(-w / 2.0 + 0.09, lo, 0.06), Vector3(w / 2.0 - 0.09, lo + 0.012, d - 0.02), 0.0)
		for s in [-1.0, 1.0]:
			ospan(oak, xf, Vector3(s * (w / 2.0 - 0.09), lo, 0.06), Vector3(s * (w / 2.0 - 0.105), lo + 0.115, d - 0.02), 0.002)
		var t0 := xf * Transform3D(Basis.IDENTITY, Vector3(0, lo + 0.014, d - 0.31))
		for e in [[-0.72, "section", 0.05], [0.02, "coast", -0.03], [0.76, "cats", 0.08]]:      # plans of the castle, and none of them agree
			obox(_vellum(int(e[0] * 3.0) + 3), t0, Vector3(e[0] + 0.03, 0.003, 0.01), Vector3(0.7, 0.006, 0.46), 0.0, -e[2])
			sheet(picture("charts", 0.92), t0 * Transform3D(flat(e[2]), Vector3(e[0], 0.0085, 0.0)), 0.68, 0.43, _uv(e[1])))
	# on top: a stack of flat plans under a brass wren's weight, three rolls, the books he argues with
	var t := xf * Transform3D(Basis.IDENTITY, Vector3(0, h, 0))
	for k in 6:
		obox(_vellum(k), t, Vector3(-0.72, 0.004 + k * 0.006, 0.42), Vector3(0.74 - k * 0.02, 0.005, 0.5), 0.0, 0.05 * (k % 3 - 1))
	sheet(picture("chart_wood", 0.92), t * Transform3D(flat(-0.06), Vector3(-0.72, 0.0405, 0.42)), 0.62, 0.38, Rect2(0, 0, 1, 1), 0.006)
	oturn(brass, t, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.038, 0.012), Vector2(0.012, 0.02), Vector2(0.009, 0.034), Vector2(0.019, 0.046), Vector2(0.012, 0.062), Vector2(0.0, 0.066)]), Vector3(-0.5, 0.042, 0.52), 18)
	for k in 5:
		_roll(t * Vector3(0.22 + (k % 3) * 0.068 + (0.034 if k > 2 else 0.0), 0.032 + (0.056 if k > 2 else 0.0), 0.4), t.basis * Vector3(0.03 * (k % 3 - 1), 0, 1), 0.56 + 0.05 * (k % 3), 0.032, k + 1)
	books(t, 0.62, 1.2, 0.0, 0.36, 61, 0.3, 0.22, [Color("5a2a22"), Color("2a4a4a"), Color("7a5a24"), Color("35406a"), Color("3a4a2a")])

func _long_drawer(xf: Transform3D, y: float, w: float, dh: float, d: float) -> void:
	ospan(oak, xf, Vector3(-w / 2.0, y - dh / 2.0 + 0.006, d - 0.028), Vector3(w / 2.0, y + dh / 2.0 - 0.006, d), 0.006)
	for s in [-1.0, 1.0]:
		var x: float = s * w * 0.28
		orod(brass, xf, Vector3(x - 0.075, y - 0.012, d + 0.024), Vector3(x + 0.075, y - 0.012, d + 0.024), 0.0065, 8)
		for q in [-0.07, 0.07]:
			orod(brass, xf, Vector3(x + q, y - 0.012, d - 0.002), Vector3(x + q, y - 0.012, d + 0.026), 0.006, 8)
	ospan(brass, xf, Vector3(-0.09, y - 0.034, d - 0.001), Vector3(0.09, y + 0.034, d + 0.004), 0.002)
	ospan(paper_m, xf, Vector3(-0.078, y - 0.024, d), Vector3(0.078, y + 0.024, d + 0.0055), 0.0)
	for k in 2:
		ospan(iron, xf, Vector3(-0.055, y + 0.006 - k * 0.016, d + 0.004), Vector3(0.045 - k * 0.03, y + 0.009 - k * 0.016, d + 0.006), 0.0)

## pigeonholes under the stars, a chart or three in each, their ribbons and rolled ends towards you
func _rack() -> void:
	var xf := on_wall("w", u_of("w", 5.5), 0.08)
	var w := 1.2
	var d := 0.42
	var h := 1.62
	var y0 := 0.12
	var cols := 5
	var rows := 6
	ospan(oak_dark, xf, Vector3(-w / 2.0 + 0.02, 0.0, 0.0), Vector3(w / 2.0 - 0.02, y0, d - 0.03), 0.006)
	ospan(oak_dark, xf, Vector3(-w / 2.0, y0, 0.0), Vector3(w / 2.0, h, 0.02), 0.0)
	ospan(oak_dark, xf, Vector3(-w / 2.0 - 0.03, h - 0.03, 0.0), Vector3(w / 2.0 + 0.03, h + 0.01, d + 0.025), 0.012)
	for k in cols + 1:
		var x := lerpf(-w / 2.0 + 0.012, w / 2.0 - 0.012, float(k) / cols)
		ospan(oak, xf, Vector3(x - 0.01, y0, 0.0), Vector3(x + 0.01, h - 0.03, d), 0.003)
	for k in rows:
		var y := y0 + (h - 0.03 - y0) * k / rows
		ospan(oak, xf, Vector3(-w / 2.0, y - 0.009, 0.0), Vector3(w / 2.0, y + 0.009, d - 0.004), 0.003)
	var cw := (w - 0.024) / cols
	var ch := (h - 0.03 - y0) / rows
	for i in cols:
		for j in rows:
			var n := rng.randi_range(0, 3)
			var r := rng.randf_range(0.026, 0.034)
			for k in n:
				var c := Vector3(-w / 2.0 + 0.012 + cw * i + 0.018 + r + (k % 2) * (2.05 * r) + (r if k == 2 else 0.0), y0 + ch * j + 0.011 + r + (1.75 * r if k == 2 else 0.0), 0.0)
				var out := d + rng.randf_range(-0.05, 0.09)
				_roll(xf * (c + Vector3(0, 0, out - 0.2)), xf.basis.z, 0.4, r, i + j * 2 + k)
	oturn(Kit.flat(Color("4a6a72"), 0.25), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.09, 0.04), Vector2(0.095, 0.1), Vector2(0.05, 0.17), Vector2(0.06, 0.2), Vector2(0.05, 0.2), Vector2(0.04, 0.17), Vector2(0.0, 0.16)]), Vector3(-0.36, h + 0.01, 0.2), 22)
	block_rect(0.3, 5.5, 0.46, w)

func _desk() -> void:
	var xf := spot(6.55, 5.95, deg_to_rad(-135.0))
	var w := 1.15
	for s in [-1.0, 1.0]:      # two trestles
		for z in [0.08, 0.6]:
			obeam(oak_dark, xf, Vector3(s * 0.46, 0.0, z + (0.06 if z > 0.3 else -0.04)), Vector3(s * 0.46, 0.78 if z > 0.3 else 0.96, z), 0.05, 0.05, 0.006)
		ospan(oak_dark, xf, Vector3(s * 0.46 - 0.02, 0.22, 0.05), Vector3(s * 0.46 + 0.02, 0.28, 0.64), 0.005)
	ospan(oak_dark, xf, Vector3(-0.46, 0.225, 0.32), Vector3(0.46, 0.275, 0.36), 0.006)
	var lean := atan2(0.2, 0.55)
	var top := xf * Transform3D(Basis(Vector3(1, 0, 0), lean), Vector3(0, 0.9, 0.36))
	obox(oak, top, Vector3(0, 0, 0), Vector3(w, 0.03, 0.72), 0.008)
	obox(oak_dark, top, Vector3(0, 0.02, 0.35), Vector3(w, 0.045, 0.02), 0.005)
	ospan(oak_dark, xf, Vector3(-w / 2.0, 0.985, -0.14), Vector3(w / 2.0, 1.01, 0.06), 0.006)      # the shelf at its head
	for s in [-1.0, 1.0]:
		ospan(oak_dark, xf, Vector3(s * 0.46 - 0.02, 0.9, -0.1), Vector3(s * 0.46 + 0.02, 0.985, 0.08), 0.004)
	obox(_vellum(2), top, Vector3(0, 0.0165, -0.01), Vector3(0.86, 0.002, 0.58), 0.0)
	var pencil := Kit.flat(Color("6a6660"), 0.9)
	for r_ in [0.09, 0.16, 0.2]:      # a new chart begun: the rings, the first rhumb lines, one careful coast
		ring(pencil, top * Vector3(-0.16, 0.0178, -0.02), r_, 0.0007, top.basis, 36)
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		orod(pencil, top, Vector3(-0.16, 0.0178, -0.02), Vector3(-0.16 + cos(a) * 0.235, 0.0178, -0.02 + sin(a) * 0.235), 0.0006, 4)
	var pts := []
	for k in 15:
		pts.append(top * Vector3(0.06 + k * 0.023, 0.018, 0.05 + 0.05 * sin(k * 0.9) - 0.012 * k + 0.02 * sin(k * 2.3)))
	cord(Kit.flat(INKS[0], 0.8), pts, 0.0014, 4)
	orod(brass, top, Vector3(0.2, 0.021, 0.2), Vector3(0.34, 0.021, 0.1), 0.0045, 8)
	table_lamp(xf * Vector3(0.42, 1.01, -0.05), 0.7, 3.2)
	books(xf, -0.55, -0.1, 1.01, 0.02, 83, 0.24, 0.17, [Color("5a2a22"), Color("2a4a4a"), Color("7a5a24")])
	stool(xf * Transform3D(Basis.IDENTITY, Vector3(0.05, 0.0, 0.98)), 0.66, 0.18, oak, Color("4a5a3a"))
	var mid := xf * Vector3(0, 0, 0.42)
	block_rect(mid.x, mid.z, 0.85, 0.85)

# ------------------------------------------------------------------ the globe

func _globe(at_: Vector3) -> void:
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.33, 0.0), Vector2(0.34, 0.03), Vector2(0.3, 0.06), Vector2(0.12, 0.09), Vector2(0.06, 0.14), Vector2(0.045, 0.3), Vector2(0.075, 0.38),
		Vector2(0.05, 0.46), Vector2(0.04, 0.6), Vector2(0.07, 0.66), Vector2(0.0, 0.67)]), at_, 26)
	var centre := at_ + Vector3(0, 1.08, 0)
	var lean := Basis(Vector3(0, 0, 1), 0.4)
	ring(brass, centre, 0.397, 0.011, Basis(Vector3(1, 0, 0), PI / 2.0), 44)
	rod(brass, centre + lean * Vector3(0, -0.41, 0), centre + lean * Vector3(0, 0.41, 0), 0.01, 10)
	var tilt := Node3D.new()
	tilt.name = "globe_tilt"
	tilt.position = centre
	tilt.basis = lean
	root.add_child(tilt)
	globe = Node3D.new()
	tilt.add_child(globe)
	var sea := MeshInstance3D.new()
	sea.mesh = _globe_mesh()
	sea.material_override = picture("globe", 0.5, false)
	sea.set_meta("sight_skip", true)
	globe.add_child(sea)

func _globe_mesh() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.35
	s.height = 0.7
	s.radial_segments = 48
	s.rings = 24
	return s
