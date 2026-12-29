extends "res://scripts/small_dress.gd"
## The Charms and Divination classroom, furnished (29 Dec 2026). Its round star-glass walls, dome and brass floor are the
## style's (scripts/styles/star_glass.gd) and stay. In them stood the generator's boxes: a blue pillar for the crystal
## ball, two red slabs for the curtains, three cubes for desks, a purple card for the robe. Now, as the design bible has
## it, one room of two halves with a velvet curtain drawn back between them:
##   charms       three two-seat oak desks with sloped lids, pigeonholes and inkwells facing the lectern, which has runes cut
##                in its front, its book open and the ink spilled; a blackboard on an easel; Sir Stuffington, straw and
##                sacking, on his post; books and practice things under the windows, a window seat in the south embrasure
##   divination   a round table in midnight blue on a rug of the dome's own constellations, the ball on its brass stand, the
##                cards laid out, pouffes round it; cushions along the west wall by a tray of tea; a cabinet in the
##                north-west niche with the ribboned decks; the robe on its stand; candle trees and lamps of coloured glass
## Ask the ball and it clouds, clears and shows its teacup; Sir Stuffington bows and sheds straw; Luma wakes the lectern's
## lamp and its runes. `--nocharmsdress` shows the old room.

const DESK_X := 7.74      # the desks' fronts, towards the lectern
const TABLE := Vector3(3.0, 0.0, 4.2)
const LECTERN := Vector3(10.08, 0.0, 4.2)
const DUMMY := Vector3(10.656, 0.0, 1.008)
const ROBE := Vector3(5.12, 0.0, 7.24)
const NIGHT := Color("222b5a")
const PLUM := Color("4c2c5c")
const CARD := Vector2(160.0 / 1024.0, 272.0 / 1024.0)

var ball_m: ShaderMaterial
var rune_m: StandardMaterial3D
var lectern_light: OmniLight3D
var sir: Node3D
var bow := -1.0
var asked := -1.0
var luma := -1.0

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nocharmsdress"):
		return
	cfg = {"L": 12.0, "W": 8.4, "H": 4.6, "seed": 29}
	build_props_only(r)
	prop_materials()
	warm_oaks()
	soften_lamps()
	hide_nodes(["prop_velvet_curtain_north", "prop_velvet_curtain_south", "prop_desk_row_a", "prop_desk_row_b", "prop_desk_row_c", "prop_lectern", "prop_practice_dummy",
		"prop_round_table", "prop_crystal_ball", "prop_tarot_shelf", "prop_divination_rug", "prop_moth-eaten_robe"])
	for o in [[5.4, 0.32, 6.2, 2.4], [5.4, 6.1, 6.2, 8.08], [6.9, 0.5, 8.0, 8.0], [1.9, 3.1, 4.1, 5.3], [4.4, 6.7, 5.9, 7.8]]:
		open_rect(o[0], o[1], o[2], o[3])
	lamp_tints = {"n_lamp0": [Color("ff9a62"), 0.5], "n_lamp1": [Color("ffd09a"), 1.15], "n_lamp2": [Color("8f9cff"), 0.5]}
	_curtains()
	for z in [1.6, 4.2, 6.8]:
		_desk(z)
	_desk_things()
	_lectern()
	_blackboard()
	_under_windows()
	_rug()
	_table()
	_nook()
	_cabinet()
	_robe()
	candle_tree(Vector3(5.3, 0.0, 0.42))
	block_rect(5.3, 0.42, 0.5, 0.5)
	candle_tree(Vector3(4.12, 0.0, 8.02), 1.2, 3)
	block_rect(4.12, 8.02, 0.5, 0.5)
	glow(Vector3(5.2, 1.55, 0.62), Color(1.0, 0.7, 0.4), 0.55, 3.2)
	glow(Vector3(4.12, 1.4, 7.8), Color(1.0, 0.7, 0.4), 0.45, 2.8)
	_lamps_up()
	flush()
	_sir()
	tint_lamps()
	for n in ["n_lamp0", "n_lamp2"]:      # one lamp throws the room's shadows; the coloured ones only colour it
		if room.lights.has(n):
			room.lights[n].shadow_enabled = false

# ------------------------------------------------------------------ the curtain between the halves

func _curtains() -> void:
	var x := 5.82
	var y := 3.5
	var red := velvet_of(Color("701828"), true)
	var gold := cloth_of("linen", Color("d8a850"), 0.1)
	rod(brass, Vector3(x, y, 0.02), Vector3(x, y, W - 0.02), 0.022, 14)
	for z in [0.0, W]:
		var s := 1.0 if z == 0.0 else -1.0
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.06, 0.02), Vector2(0.03, 0.05), Vector2(0.0, 0.05)]), Vector3(x, y, z), 18, Basis(Vector3(1, 0, 0), s * PI / 2.0))
	for z in [2.12, W - 2.12]:      # the posts that carry its middle
		turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.09, 0.05), Vector2(0.06, 0.09), Vector2(0.036, 0.16), Vector2(0.03, 0.9), Vector2(0.044, 0.95), Vector2(0.03, 1.0),
			Vector2(0.027, y - 0.16), Vector2(0.045, y - 0.12), Vector2(0.03, y - 0.05), Vector2(0.03, y), Vector2(0.0, y)]), Vector3(x, 0.0, z), 16)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.036, 0.04), Vector2(0.02, 0.055), Vector2(0.04, 0.09), Vector2(0.034, 0.125), Vector2(0.0, 0.15)]), Vector3(x, y - 0.01, z), 16)
		block_rect(x, z, 0.12, 0.12)
	for s in [1.0, -1.0]:
		var z0 := 0.1 if s > 0.0 else W - 0.1
		var z1 := 2.04 if s > 0.0 else W - 2.04
		curtain(red, Vector3(x, y - 0.05, z0), Vector3(x, y - 0.05, z1), y - 0.08, 0.64, 10.0, 0.055)
		for k in 11:
			ring(brass, Vector3(x, y - 0.012, lerpf(z0, z1, (k + 0.5) / 11.0)), 0.034, 0.004, Basis(Vector3(1, 0, 0), PI / 2.0), 16)
		# the cord that holds it back: a rope twice round, its hook in the wall, a tassel
		var c := Vector3(x, y - 0.05 - (y - 0.08) * 0.64, z0 + s * 0.24)
		for k in 2:
			add(gold, torus_mesh(0.2, 0.013, 28, 8), Transform3D(Basis.from_scale(Vector3(0.46, 1.0, 1.24)), c + Vector3(0, -0.012 + k * 0.026, 0)))
		rod(gold, c + Vector3(0, 0, -s * 0.24), Vector3(x, c.y + 0.05, 0.02 if s > 0 else W - 0.02), 0.01, 8)
		for q in [0.0, 0.05]:
			var t0 := c + Vector3(0.1, -0.02, s * (0.1 + q))
			rod(gold, t0, t0 + Vector3(0.01, -0.12 - q, 0), 0.006, 6)
			turned(gold, PackedVector2Array([Vector2(0.0, -0.13), Vector2(0.026, -0.13), Vector2(0.018, -0.04), Vector2(0.02, -0.02), Vector2(0.0, 0.0)]), t0 + Vector3(0.01, -0.12 - q, 0), 12)
		block_rect(x, z0 + s * 0.38, 0.12, 0.76)

# ------------------------------------------------------------------ the charms half

## a two-seat desk centred at z, its front to the lectern: plank ends, a sloped lid, a gallery of pigeonholes along the far
## side with two inkwells let into its shelf, a book shelf under the lid, a bench
func _desk(z: float) -> void:
	var xf := spot(DESK_X, z, -PI / 2.0)      # +x runs down the room, +z towards the pupils
	var hw := 0.7
	for sx in [-1.0, 1.0]:
		ospan(oak, xf, Vector3(sx * hw - 0.018, 0.05, 0.03), Vector3(sx * hw + 0.018, 0.72, 0.5), 0.006)
		ospan(oak_dark, xf, Vector3(sx * hw - 0.03, 0.0, 0.0), Vector3(sx * hw + 0.03, 0.06, 0.56), 0.012)
		ospan(oak, xf, Vector3(sx * hw - 0.014, 0.72, 0.0), Vector3(sx * hw + 0.014, 0.98, 0.17), 0.01)
	ospan(oak, xf, Vector3(-hw, 0.06, 0.03), Vector3(hw, 0.8, 0.05), 0.0)      # the front, panelled towards the class's lectern
	for k in 3:
		panel_door(oak, xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.03)), Vector3((k - 1) * 0.45, 0.42, 0.0), 0.42, 0.62, false)
	ospan(oak, xf, Vector3(-hw + 0.018, 0.5, 0.05), Vector3(hw - 0.018, 0.52, 0.42), 0.004)      # the shelf for your books
	ospan(oak, xf, Vector3(-hw - 0.02, 0.76, -0.02), Vector3(hw + 0.02, 0.79, 0.18), 0.006)      # the level strip the ink stands in
	var tilt := Transform3D(Basis(Vector3(1, 0, 0), 0.13), Vector3(0, 0.775, 0.18))      # the lids, falling towards you
	for sx in [-1.0, 1.0]:
		ospan(oak, xf * tilt, Vector3(sx * 0.005, -0.012, 0.0), Vector3(sx * (hw + 0.02), 0.012, 0.4), 0.006)
		for q in [0.2, 0.5]:
			ospan(brass, xf * tilt, Vector3(sx * q - 0.03, 0.011, -0.012), Vector3(sx * q + 0.03, 0.0145, 0.05), 0.001)
	ospan(oak_dark, xf * tilt, Vector3(-hw - 0.02, 0.0, 0.392), Vector3(hw + 0.02, 0.024, 0.412), 0.004)      # the lip that stops a pen
	ospan(oak, xf, Vector3(-hw, 0.79, 0.0), Vector3(hw, 0.98, 0.012), 0.0)      # the gallery
	ospan(oak_dark, xf, Vector3(-hw - 0.03, 0.98, -0.02), Vector3(hw + 0.03, 1.003, 0.18), 0.008)
	for k in range(1, 6):
		if k != 3:
			ospan(oak, xf, Vector3(-hw + k * hw / 3.0 - 0.006, 0.79, 0.012), Vector3(-hw + k * hw / 3.0 + 0.006, 0.98, 0.15), 0.002)
	for sx in [-1.0, 1.0]:      # an inkwell in each half
		var c := Vector3(sx * 0.12, 0.79, 0.09)
		oturn(brass, xf, PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.034, 0.0), Vector2(0.034, 0.004), Vector2(0.02, 0.005)]), c, 16)
		oturn(Kit.flat(Color("20284a"), 0.12), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.026, 0.02), Vector2(0.014, 0.03), Vector2(0.016, 0.038), Vector2(0.0, 0.034)]), c, 14)
	bench(spot(DESK_X - 0.66, z, -PI / 2.0), 1.36, 0.45, 0.32)
	block_rect(DESK_X - 0.49, z, 0.98, 1.44)

## a point on a desk's lid: `s` down the desk from its middle, `d` down the slope (0 at the top, 0.4 at the lip)
func _on_lid(z: float, s: float, d: float) -> Transform3D:
	return spot(DESK_X, z, -PI / 2.0) * Transform3D(Basis(Vector3(1, 0, 0), 0.13), Vector3(0, 0.775, 0.18)) * Transform3D(Basis.IDENTITY, Vector3(s, 0.0135, d))

func _desk_things() -> void:
	var papers := picture("charm_papers")
	var plain := Rect2(0.0, 0.72, 0.36, 0.26)
	var cover := cover_of(Color("6a2a24"), true)
	# the homework somebody ran from, its pen beside it, on the south desk
	sheet(papers, _on_lid(6.8, 0.24, 0.2) * Transform3D(flat(0.12), Vector3(0, 0.002, 0)), 0.24, 0.31, Rect2(0.0, 300.0 / 1024.0, 0.37, 0.47), 0.012)
	sheet(papers, _on_lid(6.8, 0.46, 0.18) * Transform3D(flat(-0.3), Vector3.ZERO), 0.2, 0.26, plain, 0.01)
	_quill(_on_lid(6.8, 0.06, 0.24), 0.5)
	book(_on_lid(6.8, -0.34, 0.2) * Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(0.11, 0.022, 0)), 0.04, 0.22, 0.16, Color("2e4a3a"), true)
	# the middle desk: the spellbook open at Luma, a stub of candle to try it on
	_open_book(_on_lid(4.2, -0.32, 0.2) * Transform3D(Basis(Vector3.UP, 0.08), Vector3.ZERO), cover, papers)
	model("candle_stub_melted_2", spot(DESK_X, 4.2, -PI / 2.0) * Transform3D(Basis.IDENTITY, Vector3(-0.36, 0.79, 0.09)))
	sheet(papers, _on_lid(4.2, 0.36, 0.2) * Transform3D(flat(-0.1), Vector3.ZERO), 0.2, 0.26, plain, 0.012)
	_quill(_on_lid(4.2, 0.5, 0.2), -0.35)
	# the north desk: feathers for Veni, and a pile of books pushed to one side
	model("book_stack", spot(DESK_X, 1.6, -PI / 2.0) * Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.5, 0.52, 0.24)))
	sheet(papers, _on_lid(1.6, -0.3, 0.2) * Transform3D(flat(0.2), Vector3.ZERO), 0.2, 0.26, plain, 0.01)
	for k in 3:
		_feather(_on_lid(1.6, 0.2 + k * 0.13, 0.14 + 0.07 * (k % 2)) * Transform3D(Basis(Vector3.UP, 0.9 - k * 0.7), Vector3.ZERO), [Color("e8e2d4"), Color("8a98a8"), Color("c89a68")][k])
	for d in [[1.6, 3], [4.2, 5], [6.8, 8]]:      # rolls of paper and slates in the pigeonholes, books on the shelf below
		var xf := spot(DESK_X, d[0], -PI / 2.0)
		for k in 3:
			var x: float = [-0.58, 0.36, 0.58][k]
			orod(paper_m, xf, Vector3(x - 0.02, 0.812, 0.02), Vector3(x - 0.02, 0.812, 0.16), 0.02, 10)
			if k != 1:
				orod(paper_m, xf, Vector3(x + 0.03, 0.808, 0.02), Vector3(x + 0.03, 0.808, 0.15), 0.016, 10)
		books(xf, 0.12, 0.5, 0.52, 0.36, int(d[1]), 0.2, 0.15)

func _quill(xf: Transform3D, yaw: float) -> void:
	_feather(xf * Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO), Color("f0eadc"), 0.2)

## a feather lying along x from its nib, its vane bowed up off the paper
func _feather(xf: Transform3D, c: Color, len_ := 0.15) -> void:
	var m := cloth_of("rough_linen", c, 0.1)
	orod(m, xf, Vector3(-len_ / 2.0, 0.004, 0), Vector3(len_ * 0.3, 0.012, 0), 0.0016, 5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var wa := 0.017 * sin(pow(a, 0.7) * PI)
		var wb := 0.017 * sin(pow(b, 0.7) * PI)
		var xa := -len_ * 0.2 + a * len_ * 0.7
		var xb := -len_ * 0.2 + b * len_ * 0.7
		var ya := 0.008 + a * 0.01
		var yb := 0.008 + b * 0.01
		for p in [Vector3(xa, ya, -wa), Vector3(xb, yb, -wb), Vector3(xb, yb, wb), Vector3(xa, ya, -wa), Vector3(xb, yb, wb), Vector3(xa, ya, wa)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x, p.z) * 10.0)
			st.add_vertex(p)
	st.generate_tangents()
	add(m, st.commit(), xf)

## a spellbook open at the first charm: its boards, two swelling halves of pages, the picture on them
func _open_book(xf: Transform3D, cover: Material, papers: Material, k := 1.0) -> void:
	ospan(cover, xf, Vector3(-0.2, 0.0, -0.135) * k, Vector3(0.2, 0.006, 0.135) * k, 0.002)
	for s in [-1.0, 1.0]:
		var n := 6
		for i in n:      # each half rises from the gutter and falls to the edge
			var a := float(i) / n
			var b := float(i + 1) / n
			var ya := 0.012 + 0.018 * sin(pow(a, 0.6) * PI * 0.92)
			var yb := 0.012 + 0.018 * sin(pow(b, 0.6) * PI * 0.92)
			var p := Vector3(s * (a + b) * 0.0925, (ya + yb) / 2.0, 0.0) * k
			var ang: float = atan2((yb - ya), 0.185 / n) * s
			var u0: float = (400.0 + 256.0 * (1.0 + s * (a if s > 0 else b))) / 1024.0
			sheet(papers, xf * Transform3D(Basis(Vector3(0, 0, 1), ang) * flat(), p), 0.186 / n * 1.04 * k, 0.25 * k, Rect2(u0, 288.0 / 1024.0, 256.0 / n / 1024.0, 340.0 / 1024.0))
		ospan(paper_m, xf, Vector3(s * 0.002, 0.006, -0.124) * k, Vector3(s * 0.183, 0.013, 0.124) * k, 0.001)

## the teacher's lectern: a stepped foot, a tapering shaft with runes cut in the face the class sees, a sloped top with
## the charm book on it, a level ledge for the lamp and the inkpot that went over
func _lectern() -> void:
	var xf := Transform3D(Basis(Vector3.UP, PI / 2.0), LECTERN)      # +z towards the teacher (east), the class behind it
	ospan(oak_dark, xf, Vector3(-0.35, 0.0, -0.36), Vector3(0.35, 0.07, 0.34), 0.012)
	ospan(oak_dark, xf, Vector3(-0.3, 0.07, -0.31), Vector3(0.3, 0.13, 0.27), 0.014)
	ospan(oak, xf, Vector3(-0.25, 0.13, -0.26), Vector3(0.25, 0.98, 0.0), 0.012)
	for sx in [-1.0, 1.0]:      # cheeks either side of the shelf the teacher reaches into
		ospan(oak, xf, Vector3(sx * 0.25 - 0.012, 0.13, 0.0), Vector3(sx * 0.25 + 0.012, 0.98, 0.2), 0.006)
		oturn(oak_dark, xf, PackedVector2Array([Vector2(0.0, 0.13), Vector2(0.036, 0.13), Vector2(0.036, 0.17), Vector2(0.022, 0.2), Vector2(0.026, 0.55), Vector2(0.02, 0.9), Vector2(0.036, 0.94), Vector2(0.036, 0.98), Vector2(0.0, 0.98)]), Vector3(sx * 0.27, 0.0, -0.27), 12)
	ospan(oak, xf, Vector3(-0.24, 0.5, 0.0), Vector3(0.24, 0.52, 0.18), 0.004)
	books(xf, -0.21, 0.1, 0.52, 0.17, 12, 0.24, 0.15)
	ospan(oak_dark, xf, Vector3(-0.38, 0.98, -0.34), Vector3(0.38, 1.03, -0.12), 0.012)
	ospan(oak, xf, Vector3(-0.4, 1.03, -0.36), Vector3(0.4, 1.055, -0.12), 0.008)      # the ledge
	var top := xf * Transform3D(Basis(Vector3(1, 0, 0), 0.3), Vector3(0, 1.065, -0.12))
	ospan(oak, top, Vector3(-0.4, -0.02, 0.0), Vector3(0.4, 0.012, 0.44), 0.008)
	ospan(oak_dark, top, Vector3(-0.4, 0.0, 0.425), Vector3(0.4, 0.035, 0.445), 0.005)
	for sx in [-1.0, 1.0]:      # what holds the slope up at the teacher's side
		obeam(oak_dark, xf, Vector3(sx * 0.25, 0.8, 0.18), Vector3(sx * 0.3, 0.955, 0.26), 0.03, 0.04, 0.004)
	_open_book(top * Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.012, 0.25)), cover_of(Color("2a3a5a"), true), picture("charm_papers"), 1.25)
	# the ink: the pot on its side, the black lake across the ledge and the drip over its edge
	var black := Kit.flat(Color("0a0a12"), 0.05)
	var pts := PackedVector2Array()
	for i in 26:
		var a := TAU * i / 26.0
		pts.append(Vector2(cos(a) * 0.13, sin(a) * 0.062) * (1.0 + 0.2 * sin(a * 3.0 + 1.0) + 0.1 * sin(a * 7.0)))
	add(black, _plate(pts, 0.0025), xf * Transform3D(Basis(Vector3(1, 0, 0), -PI / 2.0), Vector3(0.13, 1.055, -0.27)))
	ospan(black, xf, Vector3(0.09, 0.95, -0.3625), Vector3(0.105, 1.0565, -0.33), 0.003)
	ospan(black, xf, Vector3(0.13, 1.0, -0.3625), Vector3(0.141, 1.0565, -0.33), 0.003)
	oturn(glass_of(Color(0.12, 0.14, 0.26, 0.85)), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.012), Vector2(0.032, 0.04), Vector2(0.015, 0.05), Vector2(0.018, 0.06), Vector2(0.0, 0.058)]),
		Vector3(0.285, 1.088, -0.24), 16, Basis(Vector3.UP, 0.4) * Basis(Vector3(0, 0, 1), PI / 2.0))
	# the lamp: a small brass one, its glass waiting for a Luma
	var lamp := xf * Vector3(-0.29, 1.055, -0.24)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.052, 0.01), Vector2(0.02, 0.022), Vector2(0.015, 0.06), Vector2(0.036, 0.08), Vector2(0.03, 0.1), Vector2(0.0, 0.104)]), lamp, 18)
	lamp_glass = StandardMaterial3D.new()
	lamp_glass.albedo_color = Color(1.0, 0.93, 0.8, 0.5)
	lamp_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lamp_glass.roughness = 0.2
	lamp_glass.emission_enabled = true
	lamp_glass.emission = Color(1.0, 0.76, 0.42)
	lamp_glass.emission_energy_multiplier = 0.9
	no_shadow[lamp_glass] = true
	turned(lamp_glass, PackedVector2Array([Vector2(0.02, 0.1), Vector2(0.05, 0.125), Vector2(0.056, 0.155), Vector2(0.044, 0.185), Vector2(0.02, 0.2)]), lamp, 18)
	lectern_light = glow(lamp + Vector3(0.05, 0.22, 0.0), Color(1.0, 0.78, 0.5), 0.35, 2.6)
	# the runes in its face: strokes cut and filled with gold that wakes when it hums
	rune_m = StandardMaterial3D.new()
	rune_m.albedo_color = Color("a8803c")
	rune_m.metallic = 0.3
	rune_m.roughness = 0.4
	rune_m.emission_enabled = true
	rune_m.emission = Color(1.0, 0.7, 0.3)
	no_shadow[rune_m] = true
	var face := xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.26))
	for e in [[-0.2, 0.2, 0.2, 0.205], [-0.2, 0.92, 0.2, 0.925], [-0.2, 0.2, -0.195, 0.925], [0.195, 0.2, 0.2, 0.925]]:
		ospan(rune_m, face, Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.003), 0.0)
	var glyphs := [[[0, 0, 0, 1], [0, 1, 0.5, 0.7], [0, 0.6, 0.5, 0.3]], [[0, 0, 0.25, 1], [0.25, 1, 0.5, 0], [0.12, 0.45, 0.38, 0.45]], [[0.25, 0, 0.25, 1], [0, 0.75, 0.25, 0.5], [0.5, 0.75, 0.25, 0.5]],
		[[0, 0, 0.5, 1], [0, 1, 0.5, 0]], [[0, 0, 0, 1], [0.5, 0, 0.5, 1], [0, 0.65, 0.5, 0.4]], [[0.25, 0, 0.25, 1], [0.25, 1, 0.5, 0.75], [0.25, 0.3, 0.0, 0.05]]]
	for i in 6:
		var o := Vector3(-0.115 + (i % 2) * 0.17, 0.7 - (i / 2) * 0.21, 0.001)
		for q in glyphs[i]:
			obeam(rune_m, face, o + Vector3(q[0] * 0.13, q[1] * 0.15, 0.0), o + Vector3(q[2] * 0.13, q[3] * 0.15, 0.0), 0.013, 0.005, 0.001)
	block_rect(LECTERN.x, LECTERN.z, 0.74, 0.8)

var lamp_glass: StandardMaterial3D
var twin: OmniLight3D
var hanging := []      # the glass of the lamps that keep the castle's hours
var days: Array = []

## the blackboard on its easel in the south-east corner, turned to the desks, clear of the Great Stair door
func _blackboard() -> void:
	var xf := spot(10.55, 7.3, -PI * 0.72)
	var lean := xf * Transform3D(Basis(Vector3(1, 0, 0), -0.11), Vector3(0, 0, 0.02))
	for sx in [-1.0, 1.0]:
		obeam(oak, lean, Vector3(sx * 0.56, 0.0, 0.0), Vector3(sx * 0.42, 2.02, 0.0), 0.05, 0.035, 0.006)
	obeam(oak, xf, Vector3(0.0, 0.0, -0.36), Vector3(0.0, 1.88, -0.2), 0.045, 0.035, 0.006)
	ospan(oak, lean, Vector3(-0.44, 1.93, -0.02), Vector3(0.44, 1.99, 0.02), 0.006)
	ospan(oak, lean, Vector3(-0.66, 0.92, 0.012), Vector3(0.66, 0.955, 0.1), 0.006)      # the ledge it stands on, with its chalk
	ospan(oak_dark, lean, Vector3(-0.66, 0.955, 0.02), Vector3(0.66, 1.84, 0.045), 0.006)
	sheet(picture("charm_board", 0.75), lean * Transform3D(Basis.IDENTITY, Vector3(0, 1.3975, 0.047)), 1.24, 0.8266)
	for e in [[-0.66, 0.955, 0.66, 0.985], [-0.66, 1.81, 0.66, 1.84], [-0.66, 0.955, -0.62, 1.84], [0.62, 0.955, 0.66, 1.84]]:
		ospan(oak, lean, Vector3(e[0], e[1], 0.03), Vector3(e[2], e[3], 0.056), 0.004)
	for k in 4:
		orod(Kit.flat([Color("f0eee6"), Color("e8c070"), Color("e0a0a0"), Color("f0eee6")][k], 0.95), lean, Vector3(-0.3 + k * 0.09, 0.962, 0.075), Vector3(-0.24 + k * 0.09, 0.962, 0.08), 0.006, 8)
	obox(oak_dark, lean, Vector3(0.36, 0.975, 0.075), Vector3(0.13, 0.025, 0.045), 0.006, 0.1)
	obox(cloth_of("poly_wool_herringbone", Color("c8c4b8"), 0.1), lean, Vector3(0.36, 0.96, 0.075), Vector3(0.125, 0.012, 0.043), 0.004, 0.1)
	block_rect(10.6, 7.35, 0.8, 0.8)

## under the four windows: charm books, a chest of practice things, the mending basket for Sir Stuffington, a window seat
func _under_windows() -> void:
	var xf := on_wall("n", 7.4)
	var tops: Array = bookcase(xf, 1.16, 0.3, 0.94, 3, oak)
	for k in 3:
		books(xf, -0.55, 0.54 if k != 1 else 0.2, tops[k], 0.27, 40 + k, 0.24, 0.19)
	model("wicker_basket_01", xf * Transform3D(Basis.from_scale(Vector3(0.75, 0.9, 0.8)), Vector3(0.38, tops[1], 0.15)))
	block_rect(7.4, 0.18, 1.3, 0.38)
	model("journal_ink_stained", xf * Transform3D(Basis(Vector3.UP, 1.3), Vector3(-0.3, 0.99, 0.16)))
	model("round_spectacles", xf * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.02, 1.012, 0.2)))
	var sf := on_wall("s", u_of("s", 7.4))
	drawers(sf, 1.12, 0.32, 0.92, 3, 3, oak)
	block_rect(7.4, 8.2, 1.3, 0.42)
	for k in 5:      # a row of candles to practise on, two of them caught
		var p := sf * Vector3(-0.44 + k * 0.13, 0.92, 0.2)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.038, 0.01), Vector2(0.014, 0.012), Vector2(0.013, 0.03), Vector2(0.0, 0.03)]), p, 14)
		var f := candle(p + Vector3(0, 0.02, 0), [0.1, 0.12, 0.09, 0.12, 0.11][k], 0.011, k in [1, 4])
		if f != null:
			flames.append([f, k * 0.3])
	bottle(sf, Vector3(0.3, 0.92, 0.18), "jar", Color(0.9, 0.95, 0.95, 0.25), 1.5, false)
	for k in 5:
		var a := TAU * k / 5.0
		_feather(sf * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), 1.25), Vector3(0.3 + cos(a) * 0.02, 1.075, 0.18 + sin(a) * 0.02)), [Color("e8e2d4"), Color("8a98a8"), Color("c89a68"), Color("6a7a5a"), Color("d8c8b0")][k], 0.2)
	model("book_stack", sf * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.46, 0.92, 0.17)))
	# the mending basket: straw and thread for the dummy
	var b := Vector3(9.72, 0.0, 0.42)
	model("wicker_basket_01", Transform3D(Basis.from_scale(Vector3(1.3, 1.7, 1.3)), b))
	var straw := cloth_of("rough_linen", Color("d8b468"), 0.08)
	for k in 46:
		var a := rng.randf() * TAU
		var c := b + Vector3(rng.randf_range(-0.14, 0.14), 0.17 + rng.randf_range(0.0, 0.05), rng.randf_range(-0.1, 0.1))
		var d := Vector3(cos(a) * 0.08, rng.randf_range(-0.01, 0.05), sin(a) * 0.08)
		rod(straw, c - d, c + d, 0.0028, 4)
	for k in 2:
		reel(Transform3D.IDENTITY, b + Vector3(0.27 + k * 0.06, 0.0, -0.1 + k * 0.07), [Color("8a2036"), Color("3a4a8a")][k])
	block_rect(9.74, 0.4, 0.5, 0.3)
	# the window seat in the south embrasure
	var x0 := 9.27
	var x1 := 10.66
	var z0 := 7.96
	span(oak_dark, Vector3(x0, 0.0, z0 + 0.03), Vector3(x1, 0.07, W), 0.004)
	span(oak, Vector3(x0, 0.07, z0 + 0.02), Vector3(x1, 0.4, W), 0.004)
	var wf := Transform3D(Basis(Vector3.UP, PI), Vector3((x0 + x1) / 2.0, 0.0, z0 + 0.02))
	for k in 3:
		panel_door(oak, wf, Vector3((k - 1) * 0.46, 0.235, 0.0), 0.42, 0.3, false)
	span(oak_dark, Vector3(x0 - 0.0, 0.4, z0 - 0.02), Vector3(x1 + 0.0, 0.43, W), 0.008)
	osoft(velvet_of(Color("35508a")), Transform3D.IDENTITY, Vector3((x0 + x1) / 2.0, 0.47, (z0 + W) / 2.0 - 0.01), Vector3(x1 - x0 - 0.04, 0.08, W - z0 - 0.02), 0.03, 0.008)
	cushion(Vector3(9.52, 0.66, 8.24), 0.36, Color("c89a48"), Basis(Vector3.UP, 0.25) * Basis(Vector3(1, 0, 0), 1.25))
	cushion(Vector3(10.4, 0.66, 8.24), 0.34, Color("8a2036"), Basis(Vector3.UP, -0.2) * Basis(Vector3(1, 0, 0), 1.2))
	block_rect((x0 + x1) / 2.0, (z0 + W) / 2.0, x1 - x0, W - z0 - 0.05)

func cushion(p: Vector3, s: float, c: Color, b := Basis.IDENTITY, th := 0.13) -> void:
	add(velvet_of(c), cushion_mesh(s, s, th), Transform3D(b, p))

# ------------------------------------------------------------------ the divination half

func _rug() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var r := 1.86
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(b), 0, sin(b))
		for v in [Vector3.ZERO, p, q]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5 + v.x * 0.5, 0.5 + v.z * 0.5))
			st.add_vertex(v * r + Vector3(0, 0.014, 0))
	st.generate_tangents()
	add(picture("star_rug", 1.0), st.commit(), Transform3D(Basis(Vector3.UP, PI / 2.0), TABLE))
	turned(cloth_of("wool_rug", Color("4a2c5c"), 0.3), PackedVector2Array([Vector2(r + 0.012, 0.0), Vector2(r + 0.014, 0.008), Vector2(r, 0.013)]), TABLE, n)

## the round table under its midnight cloth, the ball on its brass stand, the cards, the cups, four pouffes
func _table() -> void:
	var c := TABLE
	var cloth := velvet_of(NIGHT, true)
	var top := 0.75
	var r := 0.62
	turned(cloth, PackedVector2Array([Vector2(r - 0.004, top - 0.006), Vector2(r - 0.02, top), Vector2(0.0, top)]), c, 48)
	add(cloth, surf(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var f := sin(a * 14.0 + 0.6 * sin(a * 3.0)) * 0.5 + 0.2 * sin(a * 5.0)
		var y := top - 0.004 - v * (top - 0.02)
		var rr := r + 0.012 * sin(minf(v * 9.0, PI / 2.0)) + v * 0.09 + f * 0.05 * smoothstep(0.04, 0.7, v)
		return Vector3(cos(a) * rr, y, sin(a) * rr), 168, 12, Vector3(0, 0.4, 0)), Transform3D(Basis.IDENTITY, c))
	var gold := cloth_of("linen", Color("d8a850"), 0.1)
	ring(gold, c + Vector3(0, top + 0.001, 0), r - 0.07, 0.005, Basis.IDENTITY, 60)
	for k in 12:      # stars sewn round the edge
		var a := TAU * (k + 0.5) / 12.0
		add(gold, _sewn_star(), Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 0.02), c + Vector3(cos(a) * (r - 0.036), top + 0.0015, sin(a) * (r - 0.036))))
	# the stand: three clawed feet, a ring; and the ball
	var b := c + Vector3(0, top, 0)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.055), Vector2(0.05, 0.055), Vector2(0.075, 0.07), Vector2(0.083, 0.095), Vector2(0.076, 0.095), Vector2(0.05, 0.068), Vector2(0.0, 0.065)]), b, 28)
	for k in 3:
		var a := TAU * k / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		rib(brass, [b + d * 0.05 + Vector3(0, 0.06, 0), b + d * 0.09 + Vector3(0, 0.05, 0), b + d * 0.098 + Vector3(0, 0.022, 0), b + d * 0.115 + Vector3(0, 0.008, 0)], 0.014, 0.014, 0.004)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.013, 0.004), Vector2(0.013, 0.014), Vector2(0.0, 0.02)]), b + d * 0.115, 10)
	ball_m = drawn("crystal_ball")
	no_shadow[ball_m] = true
	var s := SphereMesh.new()
	s.radius = 0.135
	s.height = 0.27
	s.radial_segments = 48
	s.rings = 24
	add(ball_m, s, Transform3D(Basis.IDENTITY, b + Vector3(0, 0.2, 0)))
	ball_light = glow(b + Vector3(0, 0.42, 0), Color(0.55, 0.66, 1.0), 0.45, 1.9)
	# the cards: a cross of five on the side you come to, the rest of the deck, and a worn deck in its ribbon
	var papers := picture("charm_papers")
	var deal := Transform3D(Basis(Vector3.UP, PI / 2.0), b + Vector3(0.37, 0.003, 0))      # read from the east
	for e in [[0.0, 0.0, 3], [-0.1, 0.01, 1], [0.1, -0.005, 5], [-0.2, 0.02, 0], [0.2, 0.0, 0]]:
		_card(papers, deal * Transform3D(Basis(Vector3.UP, float(e[0]) * 0.5 + float(e[1]) * 3.0), Vector3(e[0], 0.0, e[1] - absf(e[0]) * 0.28)), int(e[2]))
	_deck(papers, Transform3D(Basis(Vector3.UP, 0.4), b + Vector3(0.12, 0.0, 0.42)), 0.026)
	_deck(papers, Transform3D(Basis(Vector3.UP, -0.7), b + Vector3(0.1, 0.0, -0.43)), 0.022, Color("a83a5a"))
	for p in [Vector3(-0.38, 0.0, 0.16), Vector3(-0.3, 0.0, -0.27)]:
		_tea(b + p, p.z * 3.0)
	for k in 2:
		model("candle_stub_melted_1", Transform3D(Basis(Vector3.UP, k * 2.0), b + Vector3(-0.12 - k * 0.09, 0.0, 0.42 - k * 0.05)), ["flame"])
	for k in 4:
		var a := PI / 4.0 + TAU * k / 4.0
		_pouffe(c + Vector3(cos(a), 0, sin(a)) * 1.0, [Color("7a2440"), Color("3a4a8a"), Color("8a6a2c"), PLUM][k])
	block_rect(c.x, c.z, 1.34, 1.34)
	for k in 4:
		var a := PI / 4.0 + TAU * k / 4.0
		block_rect(c.x + cos(a), c.z + sin(a), 0.36, 0.36)

var ball_light: OmniLight3D
var _star_m: ArrayMesh

func _sewn_star() -> ArrayMesh:
	if _star_m == null:
		var p := PackedVector2Array()
		for k in 10:
			var a := TAU * k / 10.0
			p.append(Vector2(cos(a), sin(a)) * (1.0 if k % 2 == 0 else 0.42))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 10:
			for v in [Vector2.ZERO, p[k], p[(k + 1) % 10]]:
				st.set_normal(Vector3.UP)
				st.set_uv(v)
				st.add_vertex(Vector3(v.x, 0, v.y))
		st.generate_tangents()
		_star_m = st.commit()
	return _star_m

func _card(m: Material, xf: Transform3D, face: int) -> void:
	sheet(m, xf * Transform3D(flat(), Vector3.ZERO), 0.075, 0.1275, Rect2(Vector2(4.0 + 168.0 * face, 4.0) / 1024.0, CARD), 0.002)

func _deck(m: Material, xf: Transform3D, h: float, ribbon = null) -> void:
	obox(paper_m, xf, Vector3(0, h / 2.0, 0), Vector3(0.075, h, 0.1275), 0.002)
	_card(m, xf * Transform3D(Basis.IDENTITY, Vector3(0, h + 0.0005, 0)), 0)
	if ribbon != null:
		var c := cloth_of("crepe_satin", ribbon, 0.1)
		obox(c, xf, Vector3(0, h / 2.0, 0), Vector3(0.079, h + 0.005, 0.012), 0.001)
		obox(c, xf, Vector3(0, h / 2.0, 0), Vector3(0.012, h + 0.005, 0.1315), 0.001)
		for s in [-1.0, 1.0]:      # the bow
			ring_oval(c, xf * Transform3D(Basis(Vector3.UP, s * 0.5), Vector3(s * 0.016, h + 0.008, 0)))

func ring_oval(m: Material, xf: Transform3D) -> void:
	add(m, torus_mesh(0.012, 0.0028, 14, 6), xf * Transform3D(Basis.from_scale(Vector3(1.3, 1.4, 0.7)), Vector3.ZERO))

## a cup of leaves: the real cup and saucer, a little cold tea in it and the leaves at the bottom of it
func _tea(p: Vector3, yaw: float) -> void:
	model("teacup_saucer", Transform3D(Basis(Vector3.UP, yaw), p))

func _pouffe(p: Vector3, c: Color) -> void:
	var m := velvet_of(c)
	turned(m, PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.2, 0.02), Vector2(0.225, 0.05), Vector2(0.232, 0.2), Vector2(0.225, 0.36), Vector2(0.21, 0.4), Vector2(0.15, 0.43), Vector2(0.03, 0.435), Vector2(0.0, 0.425)]), p, 28)
	var gold := cloth_of("linen", Color("d8a850"), 0.1)
	ring(gold, p + Vector3(0, 0.38, 0), 0.221, 0.006, Basis.IDENTITY, 32)
	ring(gold, p + Vector3(0, 0.045, 0), 0.224, 0.006, Basis.IDENTITY, 32)
	turned(gold, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.014, 0.01), Vector2(0.0, 0.014)]), p + Vector3(0, 0.427, 0), 12)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.19, 0.0), Vector2(0.19, 0.025), Vector2(0.0, 0.025)]), p + Vector3(0, 0.0, 0), 20)

## cushions along the west wall under the star windows, either side of a low brass tray of tea and its chart of leaves
func _nook() -> void:
	var tick := velvet_of(PLUM)
	for e in [[2.05, 3.35], [4.2, 5.5]]:
		osoft(tick, Transform3D.IDENTITY, Vector3(0.52, 0.09, (e[0] + e[1]) / 2.0), Vector3(0.78, 0.18, e[1] - e[0]), 0.06, 0.012)
	var i := 0
	for z in [2.34, 2.98, 4.5, 5.16]:      # big ones against the wall, a small one in front of each pair
		cushion(Vector3(0.24, 0.42, z), 0.52, [Color("3a4a8a"), Color("8a2036"), Color("a07428"), Color("3f6a68")][i], Basis(Vector3.UP, PI / 2.0 + [0.08, -0.1, 0.06, -0.08][i]) * Basis(Vector3(1, 0, 0), 1.28), 0.17)
		i += 1
	cushion(Vector3(0.6, 0.235, 2.6), 0.36, Color("b08a4a"), Basis(Vector3.UP, 0.5))
	cushion(Vector3(0.62, 0.235, 4.86), 0.36, Color("6a3a7a"), Basis(Vector3.UP, 0.2))
	block_rect(0.55, 2.7, 0.7, 1.2)
	block_rect(0.55, 4.85, 0.7, 1.2)
	var t := Vector3(0.6, 0.0, 3.775)
	for yaw in [0.4, 0.4 + PI / 2.0]:      # a folding stand, crossed
		for s in [-1.0, 1.0]:
			var d := Vector3(cos(yaw), 0, sin(yaw)) * 0.2
			beam(oak_dark, t + d * s, t - d * s + Vector3(0, 0.33, 0), 0.022, 0.004)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.33), Vector2(0.29, 0.33), Vector2(0.31, 0.352), Vector2(0.305, 0.354), Vector2(0.285, 0.337), Vector2(0.0, 0.337)]), t, 40)
	model("teapot", Transform3D(Basis(Vector3.UP, 0.7), t + Vector3(-0.08, 0.337, -0.05)))
	model("teacup_saucer", Transform3D(Basis(Vector3.UP, 1.9), t + Vector3(0.12, 0.337, 0.12)))
	model("teacup_saucer", Transform3D(Basis(Vector3.UP, 0.2), t + Vector3(0.14, 0.337, -0.13)))
	block_rect(t.x, t.z, 0.5, 0.5)
	# the chart of leaves framed on the wall over the tray
	var f := on_wall("w", u_of("w", 3.775)) * Transform3D(Basis.IDENTITY, Vector3(0, 1.12, 0))
	ospan(oak_dark, f, Vector3(-0.27, -0.19, 0.0), Vector3(0.27, 0.19, 0.022), 0.006)
	sheet(picture("charm_papers"), f * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0235)), 0.49, 0.325, Rect2(400.0 / 1024.0, 648.0 / 1024.0, 0.5, 340.0 / 1024.0))
	for e in [[-0.27, -0.19, 0.27, -0.16], [-0.27, 0.16, 0.27, 0.19], [-0.27, -0.19, -0.243, 0.19], [0.243, -0.19, 0.27, 0.19]]:
		ospan(brass, f, Vector3(e[0], e[1], 0.02), Vector3(e[2], e[3], 0.032), 0.004)

## the cabinet in the north-west niche: cups and coloured glass on its lower shelf, the spare decks in ribbon above
func _cabinet() -> void:
	var xf := on_wall("n", 1.32, 0.02)
	var tops: Array = dresser(xf, 1.74, 0.42, 0.82, 1.92, 2, oak_dark, 0.27)
	block_rect(1.32, 0.26, 1.8, 0.54)
	var papers := picture("charm_papers")
	var ribbons := [Color("a83a5a"), Color("3a5a9a"), Color("c89a38"), Color("4a7a5a"), Color("8a5aa0")]
	for k in 6:      # (the one not to touch is on its own at the end)
		_deck(papers, xf * Transform3D(Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.2, 0.2)), Vector3(-0.66 + k * 0.19 + (0.2 if k == 5 else 0.0), tops[2], 0.16)), rng.randf_range(0.03, 0.05), ribbons[k % 5])
		if k in [0, 2, 3]:
			_deck(papers, xf * Transform3D(Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.3, 0.3)), Vector3(-0.66 + k * 0.19, tops[2] + 0.052, 0.16)), 0.03, ribbons[(k + 2) % 5])
	obox(paper_m, xf, Vector3(0.49, tops[2] + 0.03, 0.262), Vector3(0.1, 0.05, 0.002), 0.0, 0.1)      # the ribbon's label
	for k in 4:
		model("teacup_saucer", xf * Transform3D(Basis(Vector3.UP, 0.6 + k), Vector3(-0.68 + k * 0.19, tops[1], 0.14)))
	for k in 5:
		bottle(xf, Vector3(0.16 + k * 0.13, tops[1], 0.15), ["round", "flask", "square-shoulder", "round", "flask"][k], [Color(0.35, 0.3, 0.75, 0.6), Color(0.7, 0.25, 0.4, 0.55), Color(0.25, 0.55, 0.6, 0.55), Color(0.75, 0.55, 0.2, 0.55), Color(0.5, 0.3, 0.65, 0.6)][k], 1.05)
	for e in [[-0.5, 0.17], [-0.41, 0.11], [-0.56, 0.08]]:      # candles burning down on a dish on the counter
		flames.append([candle(xf * Vector3(e[0], tops[0] + 0.012, 0.3 + (e[1] - 0.12)), e[1], 0.02), e[1] * 9.0])
	oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.15, 0.016), Vector2(0.144, 0.018), Vector2(0.12, 0.012), Vector2(0.0, 0.012)]), Vector3(-0.49, tops[0], 0.29), 28)
	_open_book(xf * Transform3D(Basis(Vector3.UP, -0.15), Vector3(0.36, tops[0], 0.24)), cover_of(Color("4a2a3a"), true), papers)
	glow(xf * Vector3(-0.45, tops[0] + 0.3, 0.55), Color(1.0, 0.68, 0.38), 0.5, 2.6)

## the robe on its stand: a turned pole on a cross foot, a yoke for the shoulders, the cloth more holes than cloth, and
## through the holes the night
func _robe() -> void:
	var xf := Transform3D(Basis(Vector3.UP, -PI * 0.78), ROBE)
	for yaw in [PI / 4.0, -PI / 4.0]:
		obox(oak_dark, xf, Vector3(0, 0.025, 0), Vector3(0.52, 0.05, 0.05), 0.008, yaw)
	oturn(oak_dark, xf, PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.04, 0.05), Vector2(0.026, 0.1), Vector2(0.02, 0.3), Vector2(0.02, 1.55), Vector2(0.034, 1.6), Vector2(0.03, 1.66), Vector2(0.045, 1.7), Vector2(0.03, 1.76), Vector2(0.0, 1.77)]), Vector3.ZERO, 14)
	var m := drawn("moth_robe")
	casts.append(m)
	add(m, surf(func(u: float, v: float) -> Vector3:      # the body: narrow at the neck, over the yoke, falling in folds
		var a := u * TAU
		var y := lerpf(1.6, 0.14, v)
		var k := smoothstep(0.0, 0.1, v)
		var wx := lerpf(0.07, 0.25, sqrt(k)) + v * 0.13
		var wz := lerpf(0.06, 0.12, k) + v * 0.13
		var f := 1.0 + 0.11 * sin(a * 9.0 + 0.5 * sin(v * 4.0)) * smoothstep(0.12, 0.7, v)
		return Vector3(cos(a) * wx * f, y - 0.07 * k * absf(cos(a)), sin(a) * wz * f), 72, 26, Vector3(0, 0.8, 0)), xf)
	for s in [-1.0, 1.0]:      # the sleeves, wide at the cuff
		add(m, surf(func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := lerpf(0.07, 0.115, v) * (1.0 + 0.08 * sin(a * 6.0) * v)
			var c := Vector3(s * lerpf(0.2, 0.37, pow(v, 0.8)), lerpf(1.5, 0.82, v), 0.0)
			return c + Vector3(cos(a) * r * 0.8, sin(a) * r * 0.25, sin(a) * r), 28, 10, Vector3(s * 0.29, 1.15, 0)), xf)
	var gold := cloth_of("linen", Color("c89a48"), 0.1)
	oturn(gold, xf, PackedVector2Array([Vector2(0.062, 1.575), Vector2(0.078, 1.59), Vector2(0.07, 1.625), Vector2(0.058, 1.62)]), Vector3.ZERO, 24)      # the collar
	cord(gold, [xf * Vector3(0.02, 1.58, 0.075), xf * Vector3(0.05, 1.4, 0.15), xf * Vector3(0.0, 1.3, 0.17), xf * Vector3(-0.05, 1.4, 0.15), xf * Vector3(-0.02, 1.58, 0.075)], 0.005, 6)
	block_rect(ROBE.x, ROBE.z, 0.62, 0.5)

## the three lamps the room came with: their chains stopped in the air under the dome, so each is taken up to its glass;
## the two over the divination half burn in coloured glass, and one more hangs from a bracket over the tea
func _lamps_up() -> void:
	var kit = room.style.kit if room.style != null else null
	for e in [["", Vector3(3.0, 2.26, 2.8), Color("f0803c")], ["2", Vector3(8.4, 0, 1.4), null], ["3", Vector3(1.8, 2.26, 7.0), Color("5a6cf0")]]:
		var p: Vector3 = e[1]
		var up := 4.6
		if kit != null and kit.has_method("_roof_y"):
			up = kit._roof_y(p.x, p.z) + 0.02
			rod(iron, Vector3(p.x, 4.58, p.z), Vector3(p.x, up, p.z), 0.008, 6)
		if e[2] != null:
			hide_nodes(["lampcup" + str(e[0]), "lampfoot2" + str(e[0]).replace("2", ""), "glow_p%d" % (0 if e[0] == "" else 2)])
			glass_lamp(p, e[2], 2.42, 1.35)
	# the south desks had no lamp at all: the fellow of the one over the north desks
	var q := Vector3(8.4, 2.26, 7.0)
	var roof: float = kit._roof_y(q.x, q.z) + 0.02 if kit != null and kit.has_method("_roof_y") else H
	glass_lamp(q, Color("f0b45c"), roof, 1.35)
	hanging = glasses.duplicate()
	twin = glow(q + Vector3(0, -0.1, 0), Color(1.0, 0.8, 0.56), 1.5, 6.5)
	for z in [1.0, W - 1.0]:      # and the day through the tall windows, which had only painted panes
		days.append(glow(Vector3(8.8, 2.0, z), Color(0.9, 0.95, 1.0), 0.0, 6.0))
	var b := Vector3(0.36, 1.92, 3.775)
	rib(brass, [Vector3(0.02, 2.05, 3.775), Vector3(0.14, 2.3, 3.775), Vector3(0.28, 2.34, 3.775), Vector3(0.36, 2.3, 3.775)], 0.014, 0.014, 0.003)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.044, 0.014), Vector2(0.0, 0.02)]), Vector3(0.0, 2.05, 3.775), 16, Basis(Vector3(0, 0, 1), -PI / 2.0))
	glass_lamp(b, Color("d04a78"), 2.3)
	glow(b + Vector3(0.12, 0.0, 0.0), Color("ff7a9a"), 0.55, 2.8)

# ------------------------------------------------------------------ Sir Stuffington

## the practice dummy: a post on a cross foot, a sacking body tied at the waist and stuffed with straw that shows wherever
## it can, mittened arms, a stitched face, a cone of a hat and a red heart sewn where the charms should land
func _sir() -> void:
	var xf := Transform3D(Basis(Vector3.UP, -0.75), DUMMY)      # he faces the desks
	for yaw in [0.0, PI / 2.0]:
		obox(oak_dark, xf, Vector3(0, 0.03, 0), Vector3(0.56, 0.06, 0.08), 0.01, yaw)
	oturn(oak, xf, PackedVector2Array([Vector2(0.0, 0.06), Vector2(0.05, 0.06), Vector2(0.034, 0.12), Vector2(0.03, 0.86), Vector2(0.0, 0.86)]), Vector3.ZERO, 12)
	sir = own_node("stuffington", func(): _sir_body(xf))
	pivot_at(sir, DUMMY + Vector3(0, 0.62, 0))
	sir.set_meta("face", xf.basis)

func _sir_body(xf: Transform3D) -> void:
	var sack := cloth_of("rough_linen", Color("d8b478"), 0.35)
	casts.append(sack)
	var dark := cloth_of("rough_linen", Color("5a4028"), 0.1)
	var straw := cloth_of("rough_linen", Color("e0bc68"), 0.08)
	var rope := cloth_of("linen", Color("a88850"), 0.05)
	add(sack, surf(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := lerpf(0.66, 1.4, v)
		var r: float = [0.05, 0.19, 0.205, 0.165, 0.175, 0.2, 0.185, 0.06][mini(int(v * 7.0), 7)]
		var r2: float = [0.05, 0.19, 0.205, 0.165, 0.175, 0.2, 0.185, 0.06][mini(int(v * 7.0) + 1, 7)]
		var q := lerpf(r, r2, smoothstep(0.0, 1.0, fposmod(v * 7.0, 1.0)))
		q *= 1.0 + 0.03 * sin(a * 7.0 + v * 5.0)
		return Vector3(cos(a) * q, y, sin(a) * q * 0.78), 32, 24, Vector3(0, 1.0, 0)), xf)
	add(rope, torus_mesh(0.168, 0.011, 28, 8), xf * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3(0, 0.98, 0)))
	# the crossbar through his sleeves, straw at each cuff
	for s in [-1.0, 1.0]:
		var sh := Vector3(s * 0.15, 1.3, 0.0)
		var hand := Vector3(s * 0.47, 1.2, 0.05)
		var d := (hand - sh).normalized()
		var bs := Basis(d.cross(Vector3.BACK).normalized(), d, Vector3.BACK).orthonormalized()
		oturn(sack, xf, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.075, 0.0), Vector2(0.066, 0.12), Vector2(0.07, 0.2), Vector2(0.05, 0.27), Vector2(0.06, 0.31), Vector2(0.0, 0.31)]), sh, 16, bs)
		add(rope, torus_mesh(0.052, 0.007, 18, 6), xf * Transform3D(bs, sh + d * 0.27))
		for k in 16:
			var a := TAU * k / 16.0
			var o: Vector3 = bs * Vector3(cos(a) * 0.03, 0, sin(a) * 0.03)
			orod(straw, xf, sh + d * 0.28 + o, sh + d * rng.randf_range(0.38, 0.44) + o * rng.randf_range(1.6, 2.6), 0.003, 4)
	# straw at the neck and the hem
	for k in 26:
		var a := TAU * k / 26.0
		var o := Vector3(cos(a), 0, sin(a) * 0.8)
		orod(straw, xf, Vector3(0, 1.4, 0) + o * 0.05, Vector3(0, 1.4 + rng.randf_range(-0.03, 0.03), 0) + o * rng.randf_range(0.11, 0.15), 0.003, 4)
		orod(straw, xf, Vector3(0, 0.7, 0) + o * 0.1, Vector3(0, rng.randf_range(0.56, 0.62), 0) + o * rng.randf_range(0.13, 0.2), 0.003, 4)
	# his head: a round of sacking, button eyes, a stitched smile, red cheeks
	var hc := Vector3(0, 1.555, 0.0)
	add(sack, soft_mesh(Vector3(0.27, 0.3, 0.26), 0.128, 0.0, 14), xf * Transform3D(Basis.IDENTITY, hc))
	for s in [-1.0, 1.0]:
		oturn(dark, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.021, 0.0), Vector2(0.021, 0.007), Vector2(0.012, 0.005), Vector2(0.0, 0.006)]), hc + Vector3(s * 0.052, 0.022, 0.122), 16, Basis(Vector3(1, 0, 0), PI / 2.0))
		oturn(cloth_of("linen", Color("c0584a"), 0.05), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.0, 0.003)]), hc + Vector3(s * 0.083, -0.038, 0.1125), 14, Basis(Vector3.UP, s * 0.55) * Basis(Vector3(1, 0, 0), PI / 2.0))
	for k in 7:
		var a := lerpf(-0.95, 0.95, k / 6.0)
		var p := hc + Vector3(sin(a) * 0.065, -0.012 - cos(a) * 0.058, 0.131 - absf(sin(a)) * 0.008)
		obox(dark, xf, p, Vector3(0.004, 0.02, 0.004), 0.0)
		if k < 6:
			var b := lerpf(-0.95, 0.95, (k + 1) / 6.0)
			orod(dark, xf, p, hc + Vector3(sin(b) * 0.065, -0.012 - cos(b) * 0.058, 0.131 - absf(sin(b)) * 0.008), 0.0022, 4)
	# the hat somebody made him, bent at the tip, and the heart on his chest
	var felt := cloth_of("poly_wool_herringbone", NIGHT, 0.3)
	oturn(felt, xf, PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.22, -0.012), Vector2(0.225, 0.0), Vector2(0.122, 0.018), Vector2(0.105, 0.05), Vector2(0.07, 0.14), Vector2(0.04, 0.21), Vector2(0.0, 0.225)]), hc + Vector3(0, 0.105, -0.012), 28, Basis(Vector3(1, 0, 0), -0.1))
	add(felt, soft_mesh(Vector3(0.075, 0.11, 0.075), 0.036, 0.0), xf * Transform3D(Basis(Vector3(0, 0, 1), -0.75), hc + Vector3(0.028, 0.315, -0.035)))
	add(rope, torus_mesh(0.118, 0.008, 24, 6), xf * Transform3D(Basis(Vector3(1, 0, 0), -0.1), hc + Vector3(0, 0.127, -0.013)))
	var heart := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		heart.append(Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) * 0.0036)
	add(cloth_of("poly_wool_herringbone", Color("a82a34"), 0.2), _plate(heart, 0.006), xf * Transform3D(Basis(Vector3(1, 0, 0), 0.05), Vector3(0.0, 1.2, 0.156)))

# ------------------------------------------------------------------ what happens when you use them

func used(_i: int, step: Dictionary) -> void:
	var l := str(step.label)
	if l.begins_with("ask the crystal ball"):
		asked = 0.0 if asked < 0.0 else minf(asked, 2.6)      # (asked again while it shows you something, it goes on showing it)
	elif l.begins_with("ask Sir Stuffington"):
		if bow < 0.0:
			bow = 0.0
			_shed()
	elif l.begins_with("cast Luma"):
		luma = 0.0 if luma < 0.0 else minf(luma, 0.7)      # cast again, it burns on

## (wing_check.gd) the ball shows its teacup and clears, Sir Stuffington bows and stands up again, the lamp wakes and dims
func check(c: Node) -> void:
	if ball_m == null:
		return
	for l in ["ask the crystal ball", "ask Sir Stuffington to help with practice", "cast Luma on the lectern lamp"]:
		used(0, {"label": l})
	var cup := 0.0
	var low := 0.0
	var lit := 0.0
	for i in 400:
		_process(0.05)
		cup = maxf(cup, float(ball_m.get_shader_parameter("shown")))
		low = maxf(low, sir.basis.get_euler().length())
		lit = maxf(lit, lectern_light.light_energy)
	c.ok("the crystal ball: a teacup, and it clears", cup > 0.95 and float(ball_m.get_shader_parameter("shown")) < 0.01, cup)
	c.ok("Sir Stuffington: bows and stands up again", low > 0.5 and sir.basis.is_equal_approx(Basis.IDENTITY), low)
	c.ok("Luma: the lectern's lamp wakes and dims", lit > 1.2 and lectern_light.light_energy < 0.5, lit)

## a little straw comes off him as he bows
func _shed() -> void:
	var m := cloth_of("rough_linen", Color("e0bc68"), 0.08)
	for k in 9:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.09, 0.004, 0.004)
		mi.mesh = b
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		var a := randf() * TAU
		mi.position = DUMMY + Vector3(cos(a) * 0.16, randf_range(1.0, 1.4), sin(a) * 0.16)
		mi.rotation = Vector3(randf() * 0.6, randf() * TAU, randf() * 0.6)
		var t0 := 0.5 + randf() * 0.8
		var tw := create_tween()
		tw.tween_interval(t0)
		tw.tween_property(mi, "position", DUMMY + Vector3(cos(a) * randf_range(0.35, 0.6), 0.008, sin(a) * randf_range(0.35, 0.6)), 1.1 + randf() * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(mi, "rotation", Vector3(0, randf() * TAU, 0), 1.1)
		tw.tween_interval(25.0)
		tw.tween_callback(mi.queue_free)

func _process(delta: float) -> void:
	super(delta)
	if ball_m == null:
		return
	if room.lights.has("n_lamp1"):      # lit and put out with its fellow over the north desks
		var l: Light3D = room.lights["n_lamp1"]
		var lit := clampf(l.light_energy / maxf(float(l.get_meta("energy", 1.0)), 0.01), 0.0, 1.2) if l.visible else 0.0
		twin.light_energy = 1.5 * lit
		for g in hanging:      # the glass is dark when its lamp is out
			g.emission_energy_multiplier = 0.06 + 1.44 * minf(lit, 1.0)
	var h := hour()
	var day := smoothstep(5.5, 8.0, h) * (1.0 - smoothstep(17.0, 20.0, h)) * (0.6 if RainyDay.raining() else 1.0)
	for l in days:
		l.light_energy = 1.3 * day
		l.visible = day > 0.01
	if asked >= 0.0:      # clouds, clears, a teacup, and it goes
		asked += delta
		var c := smoothstep(0.0, 0.9, asked) * (1.0 - smoothstep(1.4, 2.4, asked))
		var s := smoothstep(1.6, 2.6, asked) * (1.0 - smoothstep(8.0, 10.0, asked))
		ball_m.set_shader_parameter("cloud", c)
		ball_m.set_shader_parameter("shown", s)
		ball_light.light_energy = 0.45 + 0.5 * c + 0.35 * s
		if asked > 10.0:
			asked = -1.0
	if bow >= 0.0 and sir != null:
		bow += delta
		var a := 0.62 * smoothstep(0.0, 1.0, bow) * (1.0 - smoothstep(1.7, 2.9, bow))
		if bow > 2.9:
			a = 0.05 * sin((bow - 2.9) * 7.0) * exp(-(bow - 2.9) * 1.6)
		var f: Basis = sir.get_meta("face")
		sir.basis = Basis(f.x.normalized(), a)
		if bow > 6.0:
			sir.basis = Basis.IDENTITY
			bow = -1.0
	var wake := 0.0
	if luma >= 0.0:
		luma += delta
		wake = smoothstep(0.0, 0.7, luma) * (1.0 - smoothstep(14.0, 18.0, luma))
		if luma > 18.0:
			luma = -1.0
	lamp_glass.emission_energy_multiplier = 0.9 + 2.6 * wake + 0.06 * sin(t * 9.0)
	lectern_light.light_energy = 0.35 + 1.1 * wake
	rune_m.emission_energy_multiplier = 0.35 + 0.15 * sin(t * 1.7) + 1.8 * wake * (0.8 + 0.2 * sin(t * 4.0))
