extends "res://scripts/shell_props.gd"
## The Bindery: rubble to shoulder height under limewash, flagged floor, oak beams across, the two arched doors left to the
## door builder; and its furniture made as it is made (12 Dec 2026; the polish layer had boxes): the sewing frame on its
## bench, a standing press with its iron screw, the long worktable with a half-bound book, bone folders and an awl, a
## bookcase of real books, a plan chest, a rack of rolled hides, shelves on forged brackets, a line of paper drying, a
## tool board, a chair and stools, a pot-bellied stove (moved off the press-door it stood in front of) and two candle
## sconces. `--nobinderydress` shows the old room.
func setup(r: Node3D) -> void:
	if Slot.has(self, "--nobinderydress"):
		return
	cfg = {"L": 7.0, "W": 5.0, "H": 3.2, "plaster": Color("cdbf9e"), "ceiling": Color("c8bc9c"), "dado": "stone", "dado_top": 1.1, "dado_tint": Color("968c7c"),
		"floor": "flags", "beams": [["z", 1.7], ["z", 3.5], ["z", 5.3]], "lamp_scale": 3.0, "dark_oak": Color("7e6a56"), "fill": 1.8, "lamp_colour": Color(1.0, 0.84, 0.66), "seed": 53, "trim": false,
		"holes": {"w": [[1.65, 3.35, 0.0, 2.75, false]], "e": [[1.45, 3.15, 0.0, 2.75, false]]},
		"kill": [[2.15, 0.0, 0.45, 3.85, 1.4, 1.15],      # the sewing bench and frame
			[5.05, 0.0, 0.5, 6.15, 1.4, 1.5],      # the standing press
			[2.35, 0.0, 3.15, 4.85, 0.9, 4.05],      # the worktable
			[2.65, 0.0, 4.1, 3.15, 0.57, 4.6], [4.05, 0.0, 4.1, 4.55, 0.57, 4.6],      # the stools
			[6.55, 0.0, 0.15, 7.0, 2.35, 1.65],      # the bookcase
			[0.45, 0.0, 0.05, 1.85, 1.0, 0.85],      # the plan chest (not the lamp on it)
			[6.05, 0.0, 3.05, 6.75, 0.9, 4.55],      # the rack of hides
			[4.75, 1.4, 0.0, 6.45, 1.73, 0.3], [0.75, 1.15, 0.0, 2.05, 1.76, 0.3], [3.25, 1.25, 4.7, 5.15, 1.75, 5.0],      # shelves
			[2.15, 0.6, 4.45, 5.65, 2.5, 4.65],      # the paper line
			[1.3, 0.8, 4.85, 2.7, 1.8, 5.0],      # the tool board
			[4.95, 0.0, 2.45, 5.45, 1.0, 2.95],      # the chair
			[4.3, 0.0, 3.95, 4.9, 0.45, 4.45],      # the little chest
			[0.9, 1.9, 0.0, 1.1, 2.25, 0.25], [5.9, 1.9, 4.75, 6.1, 2.25, 5.0],      # the sconces
			[6.25, 0.0, 2.0, 6.85, 3.2, 2.6]]}      # the stove, in front of the press-door
	build_shell(r)
	prop_materials()
	_sewing()
	_press()
	_worktable()
	stool(spot(2.9, 4.35), 0.53, 0.17, oak, Color("3a5a4a"))
	stool(spot(4.3, 4.35), 0.53, 0.17, oak)
	chair(spot(5.2, 2.92, PI), oak, Color("3a5a4a"))
	_bookcase()
	var pc := on_wall("n", 1.15, 0.1)
	drawers(pc, 1.3, 0.68, 0.92, 4, 2, oak)
	for k in 3:      # stacks of paper and boards on the plan chest
		obox(paper_m if k != 1 else cover_of(Color("8a7a5a"), false), pc, Vector3(-0.15 + k * 0.08, 0.92 + 0.016 + k * 0.03, 0.34 + k * 0.01), Vector3(0.5, 0.03, 0.4), 0.002, 0.04 * (k - 1))
	_hides()
	_shelves()
	_paper_line()
	_tool_board()
	_chest()
	_stove()
	_sconce("n", 1.0)
	_sconce("s", u_of("s", 6.0))
	finish_shell()

## the sewing frame on its bench: the bed, two threaded uprights, the crossbar, five cords down to the bed, and a book's
## sections being sewn onto them
func _sewing() -> void:
	var xf := on_wall("n", 3.0, 0.5)
	table(xf, 1.7, 0.62, 0.8, oak)
	var b := 0.8
	ospan(oak, xf, Vector3(-0.75, b, 0.08), Vector3(0.75, b + 0.06, 0.5), 0.008)
	ospan(oak_dark, xf, Vector3(-0.6, b + 0.06, 0.24), Vector3(0.6, b + 0.068, 0.28), 0.0)      # the slot the cords run through
	for x in [-0.68, 0.68]:
		var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.04)])
		for k in 14:      # the thread
			var y := 0.05 + k * 0.03
			prof.append(Vector2(0.022, y))
			prof.append(Vector2(0.027, y + 0.015))
		prof.append(Vector2(0.022, 0.5))
		prof.append(Vector2(0.0, 0.5))
		oturn(oak, xf, prof, Vector3(x, b + 0.06, 0.26), 12)
		oturn(oak_dark, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.055, 0.025), Vector2(0.05, 0.05), Vector2(0.0, 0.05)]), Vector3(x, b + 0.46, 0.26), 14)      # the wing nuts that set the bar
	obeam(oak, xf, Vector3(-0.72, b + 0.53, 0.26), Vector3(0.72, b + 0.53, 0.26), 0.05, 0.06, 0.006)
	var cord := Kit.flat(Color("d8c8a0"), 0.95)
	var sig := []
	for k in 5:
		var x := -0.24 + k * 0.12
		orod(cord, xf, Vector3(x, b + 0.065, 0.26), Vector3(x, b + 0.5, 0.26), 0.003, 4)
		sig.append(x)
	# the sections sewn so far: a stack of folded paper against the cords, its fold to the front
	for k in 7:
		obox(paper_m, xf, Vector3(0.0, b + 0.075 + k * 0.012, 0.18), Vector3(0.58, 0.011, 0.2), 0.003)
	for x in sig:
		orod(cord, xf, Vector3(x, b + 0.07, 0.262), Vector3(x, b + 0.16, 0.262), 0.0045, 6)
	obox(paper_m, xf, Vector3(-0.2, b + 0.068, 0.42), Vector3(0.36, 0.01, 0.12), 0.002, 0.2)      # the next sections, waiting
	block_rect(3.0, 0.8, 1.7, 0.7)

## the standing press: an oak cupboard, on it an iron press of two cheeks, a head, a screw with its tommy bar, the platen
## down on a pile of books between boards
func _press() -> void:
	var xf := on_wall("n", 5.6, 0.55)
	var base := 0.62
	ospan(oak_dark, xf, Vector3(-0.5, 0.0, 0.0), Vector3(0.5, base, 0.88), 0.008)
	for sx in [-1.0, 1.0]:
		panel_door(oak_dark, xf, Vector3(sx * 0.24, base / 2.0 + 0.03, 0.88), 0.44, base - 0.1)
	ospan(oak, xf, Vector3(-0.52, base, -0.02), Vector3(0.52, base + 0.04, 0.9), 0.01)
	var cast := iron
	var b := base + 0.04
	for sx in [-1.0, 1.0]:      # cheeks: flat iron castings, splayed feet bolted down
		obeam(cast, xf, Vector3(sx * 0.42, b, 0.44), Vector3(sx * 0.42, b + 0.56, 0.44), 0.06, 0.14, 0.008)
		ospan(cast, xf, Vector3(sx * 0.42 - 0.05, b, 0.32), Vector3(sx * 0.42 + 0.05, b + 0.03, 0.56), 0.006)
	ospan(cast, xf, Vector3(-0.48, b + 0.5, 0.38), Vector3(0.48, b + 0.6, 0.5), 0.012)      # the head
	ospan(cast, xf, Vector3(-0.4, b, 0.3), Vector3(0.4, b + 0.04, 0.58), 0.006)      # the bed
	var books_top := b + 0.04 + 0.2
	for k in 4:
		obox(oak, xf, Vector3(0.0, b + 0.05 + k * 0.05, 0.44), Vector3(0.36, 0.012, 0.26), 0.003)      # pressing boards
		if k < 3:
			obox(cover_of([Color("6a2a24"), Color("2a3a4a"), Color("5a3020")][k], true), xf, Vector3(0.01 * k, b + 0.075 + k * 0.05, 0.44), Vector3(0.24, 0.035, 0.18), 0.003)
	ospan(cast, xf, Vector3(-0.3, books_top, 0.34), Vector3(0.3, books_top + 0.04, 0.54), 0.006)      # the platen
	var screw := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0)])
	for k in 9:
		var y := 0.02 + k * 0.03
		screw.append(Vector2(0.03, y))
		screw.append(Vector2(0.038, y + 0.015))
	screw.append(Vector2(0.03, 0.32))
	screw.append(Vector2(0.05, 0.34))
	screw.append(Vector2(0.05, 0.42))
	screw.append(Vector2(0.0, 0.42))
	oturn(cast, xf, screw, Vector3(0.0, books_top + 0.04, 0.44), 14)
	var top := books_top + 0.04 + 0.38
	orod(cast, xf, Vector3(-0.34, top, 0.44), Vector3(0.34, top, 0.44), 0.014, 10)      # the tommy bar
	for sx in [-1.0, 1.0]:
		oturn(cast, xf, PackedVector2Array([Vector2(0.0, -0.035), Vector2(0.025, -0.025), Vector2(0.035, 0.0), Vector2(0.025, 0.025), Vector2(0.0, 0.035)]), Vector3(sx * 0.36, top, 0.44), 14)
	block_rect(5.6, 1.0, 1.1, 1.0)

## the worktable: oak top on turned legs, drawers; on it a book half bound in calf, open boards, bone folders, an awl,
## a stack of folded sections, a pot of paste
func _worktable() -> void:
	var xf := spot(3.6, 3.2)
	table(xf, 2.4, 0.8, 0.9, oak, 3)
	var y := 0.9
	# the half-bound book lying on its back, its spine in calf, the boards still bare, a band of the cords showing
	var bk := xf * Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.0, y, 0.42))
	var cm := cover_of(Color("7a3a24"), true)
	obox(paper_m, bk, Vector3(0.0, 0.025, 0.0), Vector3(0.22, 0.044, 0.3), 0.002)
	obox(cover_of(Color("8a7a5a"), false), bk, Vector3(0.0, 0.003, 0.0), Vector3(0.235, 0.006, 0.31), 0.001)
	obox(cover_of(Color("8a7a5a"), false), bk, Vector3(0.0, 0.049, 0.0), Vector3(0.235, 0.006, 0.31), 0.001)
	obox(cm, bk, Vector3(-0.115, 0.026, 0.0), Vector3(0.012, 0.055, 0.315), 0.003)
	for k in 4:
		obox(cm, bk, Vector3(-0.122, 0.026, -0.12 + k * 0.08), Vector3(0.006, 0.058, 0.01), 0.002)
	# bone folders and an awl, a knife
	var bone := Kit.flat(Color("ece2cc"), 0.35)
	for k in 2:
		osoft(bone, xf * Transform3D(Basis(Vector3.UP, 0.6 + k * 0.3), Vector3(0.35 + k * 0.06, y + 0.004, 0.3)), Vector3.ZERO, Vector3(0.2, 0.006, 0.028), 0.003)
	var aw := xf * Transform3D(Basis(Vector3.UP, -0.4) * Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(0.55, y + 0.014, 0.55))
	oturn(wood_lid(), aw, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.015, 0.04), Vector2(0.011, 0.075), Vector2(0.004, 0.08), Vector2(0.0, 0.08)]), Vector3.ZERO, 10)
	oturn(iron, aw, PackedVector2Array([Vector2(0.003, 0.0), Vector2(0.0, 0.07)]), Vector3(0, -0.07, 0), 6)
	# folded sections, squared up
	for k in 5:
		obox(paper_m, xf, Vector3(-0.55, y + 0.006 + k * 0.012, 0.35 + (k % 2) * 0.004), Vector3(0.3, 0.011, 0.21), 0.003, 0.05 * (k % 2))
	block_rect(3.6, 3.6, 2.4, 0.8)

## the bookcase by the press-door, full of books
func _bookcase() -> void:
	var xf := on_wall("e", 0.9, 0.075)      # clear of the dado cap
	var tops: Array = bookcase(xf, 1.4, 0.34, 2.25, 6, oak_dark)
	for i in tops.size():
		books(xf, -0.66, 0.66, tops[i], 0.32, 40 + i, minf(0.3, 2.25 / 6.0 - 0.06), 0.24)
	block_rect(6.75, 0.9, 0.5, 1.4)

## a rack of rolled hides standing against the east wall, a little splayed in their rail
func _hides() -> void:
	var xf := on_wall("e", 3.8, 0.075)
	ospan(oak_dark, xf, Vector3(-0.7, 0.0, 0.05), Vector3(0.7, 0.06, 0.62), 0.008)
	ospan(oak_dark, xf, Vector3(-0.7, 0.56, 0.02), Vector3(0.7, 0.62, 0.1), 0.006)
	for sx in [-1.0, 1.0]:
		ospan(oak_dark, xf, Vector3(sx * 0.68 - 0.03, 0.0, 0.02), Vector3(sx * 0.68 + 0.03, 0.62, 0.1), 0.006)
	var tints := [Color("7a4a30"), Color("5a3a2a"), Color("8a5a3a"), Color("3a4a2a"), Color("7a2a24")]
	for k in 5:
		var x := -0.5 + k * 0.25
		var lean := Basis(Vector3(0, 0, 1), 0.06 * (k - 2)) * Basis(Vector3(1, 0, 0), -0.1)
		var c := cover_of(tints[k], true)
		oturn(c, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.082, 0.0), Vector2(0.09, 0.02), Vector2(0.088, 0.8), Vector2(0.08, 0.82), Vector2(0.03, 0.82), Vector2(0.0, 0.815)]), Vector3(x, 0.06, 0.25 + 0.03 * (k % 2)), 18, lean)
		oturn(cover_of(tints[k].lightened(0.25), true), xf, PackedVector2Array([Vector2(0.088, 0.3), Vector2(0.094, 0.3), Vector2(0.094, 0.34), Vector2(0.088, 0.34)]), Vector3(x, 0.06, 0.25 + 0.03 * (k % 2)), 18, lean)      # the tie
	block_rect(6.7, 3.8, 0.6, 1.4)

func _shelves() -> void:
	wall_shelf("n", 4.8, 6.4, 1.72, 0.24)
	wall_shelf("n", 0.8, 2.0, 1.52, 0.24)
	books(on_wall("n", 0.0), 0.86, 1.94, 1.52, 0.22, 61, 0.24, 0.18)
	var su0 := u_of("s", 5.1)
	var su1 := u_of("s", 3.3)
	wall_shelf("s", su0, su1, 1.62, 0.24)
	var sx := on_wall("s", 0.0)
	var cols := [Color("c84a3a"), Color("3a6a8a"), Color("e8d8a8"), Color("4a7a4a"), Color("8a3a6a"), Color("d8b860")]
	for k in 6:
		reel(sx, Vector3(su1 - 0.12 - k * 0.09, 1.62, 0.12), cols[k])
	var bx := sx * Transform3D(Basis.IDENTITY, Vector3(su0 + 0.25, 1.62, 0.12))
	ospan(oak, bx, Vector3(-0.15, 0.0, -0.1), Vector3(0.15, 0.09, 0.1), 0.004)      # a box of gold leaf and the finishing tools
	ospan(oak_dark, bx, Vector3(-0.152, 0.09, -0.102), Vector3(0.152, 0.105, 0.102), 0.004)

## paper hung to dry on a line between two cords from the beams, each sheet folded over the line and pegged
func _paper_line() -> void:
	var y := 2.43
	var z := 4.55
	var rope := Kit.flat(Color("c8b48a"), 0.95)
	for x in [1.7, 5.3]:
		rod(rope, Vector3(x, H - 0.33, z), Vector3(x, y, z), 0.005, 5)
		ring(iron, Vector3(x, H - 0.34, z), 0.02, 0.004, Basis(Vector3(1, 0, 0), PI / 2.0), 10)
	rod(rope, Vector3(1.7, y, z), Vector3(5.3, y - 0.02, z), 0.004, 5)
	var tints := [Color("f2ead8"), Color("ece2c8"), Color("e8c8d0"), Color("f2ead8"), Color("c8d8e0"), Color("ece2c8"), Color("e8d8a8"), Color("f2ead8"), Color("d0dcc0")]
	for k in 9:
		var x0 := 2.38 + k * 0.35
		var m := Kit.pbr("paper002", tints[k], 0.4, 0.3, 0.0, 0.9).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth(m, Vector3(x0, y - 0.004, z - 0.004), Vector3(x0 + 0.24, y - 0.004, z - 0.004), 0.33, 1.0, 0.006, 8, 6)
		cloth(m, Vector3(x0, y - 0.004, z + 0.004), Vector3(x0 + 0.24, y - 0.004, z + 0.004), 0.12, 1.0, 0.004, 8, 3)
		span(oak, Vector3(x0 + 0.11, y - 0.035, z - 0.008), Vector3(x0 + 0.13, y + 0.02, z + 0.008), 0.002)

## the tool board on the south wall: an oak board with pegs, a backing hammer, two awls, a paring knife, a bone folder
func _tool_board() -> void:
	var f := frame("s")
	var uc := u_of("s", 2.0)
	var xf := Transform3D(f.basis, f * Vector3(uc, 0.0, 0.0))
	ospan(oak, xf, Vector3(-0.62, 1.0, 0.0), Vector3(0.62, 1.66, 0.025), 0.008)
	ospan(oak_dark, xf, Vector3(-0.62, 1.6, 0.0), Vector3(0.62, 1.66, 0.045), 0.006)
	var hang := func(x: float) -> Vector3:
		oturn(oak_dark, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.01, 0.0), Vector2(0.008, 0.05), Vector2(0.012, 0.06), Vector2(0.0, 0.062)]), Vector3(x, 1.5, 0.025), 8, Basis(Vector3(1, 0, 0), PI / 2.0))
		return Vector3(x, 1.5, 0.07)
	# the backing hammer, its head over the peg
	var hp: Vector3 = hang.call(-0.45)
	oturn(wood_lid(), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.014, 0.2), Vector2(0.011, 0.3), Vector2(0.0, 0.3)]), hp + Vector3(0, -0.34, 0), 10)
	ospan(iron, xf, hp + Vector3(-0.05, -0.04, -0.02), hp + Vector3(0.06, 0.0, 0.02), 0.006)
	for k in 2:      # the awls in a leather loop
		var ap: Vector3 = hang.call(-0.15 + k * 0.08)
		oturn(wood_lid(), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.011, 0.0), Vector2(0.014, 0.04), Vector2(0.01, 0.07), Vector2(0.0, 0.075)]), ap + Vector3(0, -0.05, 0), 10)
		oturn(iron, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.003, 0.07)]), ap + Vector3(0, -0.12, 0), 6)
	var kp: Vector3 = hang.call(0.15)
	ospan(oak_dark, xf, kp + Vector3(-0.012, -0.12, -0.008), kp + Vector3(0.012, 0.0, 0.008), 0.004)
	ospan(iron, xf, kp + Vector3(-0.015, -0.2, -0.002), kp + Vector3(0.015, -0.12, 0.002), 0.001)
	var fp: Vector3 = hang.call(0.42)
	osoft(Kit.flat(Color("ece2cc"), 0.35), xf, fp + Vector3(0, -0.1, -0.02), Vector3(0.028, 0.2, 0.006), 0.003)

## a small blanket chest with iron corners and a cushion on its lid
func _chest() -> void:
	var xf := spot(4.6, 4.0)
	ospan(oak, xf, Vector3(-0.25, 0.04, 0.0), Vector3(0.25, 0.34, 0.4), 0.006)
	ospan(oak_dark, xf, Vector3(-0.26, 0.0, -0.01), Vector3(0.26, 0.05, 0.41), 0.006)
	ospan(oak, xf, Vector3(-0.265, 0.34, -0.015), Vector3(0.265, 0.37, 0.415), 0.008)
	for sx in [-1.0, 1.0]:
		for sz in [0.0, 1.0]:
			ospan(iron, xf, Vector3(sx * 0.25 - 0.02 - (0.0 if sx < 0 else -0.02) * 0.0, 0.05, sz * 0.4 - 0.02 + 0.0), Vector3(sx * 0.25 + 0.0, 0.32, sz * 0.4 + 0.0), 0.002)
	osoft(cloth_of("poly_wool_herringbone", Color("4a5a7a"), 0.3), xf, Vector3(0, 0.395, 0.2), Vector3(0.48, 0.05, 0.38), 0.02, 0.01)

## a pot-bellied stove in the south-east corner, a copper kettle on it, its pipe up to the ceiling (the polish layer had
## a black box standing in front of the press-door; its glow and steam move here with it)
func _stove() -> void:
	var c := Vector3(5.8, 0.0, 4.45)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		obeam(iron, Transform3D.IDENTITY, c + Vector3(cos(a) * 0.17, 0.0, sin(a) * 0.17), c + Vector3(cos(a) * 0.13, 0.12, sin(a) * 0.13), 0.04, 0.04, 0.006)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.1), Vector2(0.2, 0.1), Vector2(0.21, 0.13), Vector2(0.17, 0.16), Vector2(0.2, 0.25), Vector2(0.24, 0.4),
		Vector2(0.235, 0.5), Vector2(0.2, 0.6), Vector2(0.22, 0.62), Vector2(0.22, 0.66), Vector2(0.16, 0.68), Vector2(0.0, 0.68)]), c, 28)
	ring(iron, c + Vector3(0, 0.62, 0), 0.222, 0.012, Basis.IDENTITY, 28)
	# the door with a mica window glowing, facing out into the room (to -x, -z)
	var d := Vector3(-0.7, 0.0, -0.7).normalized()
	var dc := c + d * 0.235 + Vector3(0, 0.34, 0)
	var yaw := atan2(d.x, d.z)
	add(iron, block_mesh(Vector3(0.18, 0.16, 0.03), 0.006), Transform3D(Basis(Vector3.UP, yaw), dc))
	add(ember_m, block_mesh(Vector3(0.12, 0.08, 0.01), 0.0), Transform3D(Basis(Vector3.UP, yaw), dc + d * 0.012))
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.01, 0.0), Vector2(0.008, 0.03), Vector2(0.0, 0.032)]), dc + d * 0.02 + Vector3(0, 0, 0) + Basis(Vector3.UP, yaw) * Vector3(0.07, 0, 0), 8, Basis(Vector3.UP, yaw) * Basis(Vector3(1, 0, 0), PI / 2.0))
	# the kettle on the top plate
	var k0 := c + Vector3(0.04, 0.68, 0.02)
	turned(copper_m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.11, 0.04), Vector2(0.11, 0.09), Vector2(0.08, 0.14), Vector2(0.03, 0.16), Vector2(0.025, 0.18), Vector2(0.0, 0.18)]), k0, 24)
	beam(copper_m, k0 + Vector3(-0.1, 0.06, 0), k0 + Vector3(-0.19, 0.15, 0), 0.025, 0.004)
	var hdl := []
	for i in 9:
		var a := PI * i / 8.0
		hdl.append(k0 + Vector3(cos(a) * 0.08, 0.16 + sin(a) * 0.08, 0.0))
	rib(brass, hdl, 0.012, 0.012, 0.003)
	# the stovepipe up to the ceiling, with its damper key
	rod(iron, c + Vector3(0.12, 0.66, 0.12), c + Vector3(0.12, H, 0.12), 0.06, 14)
	rod(brass, c + Vector3(0.05, 1.2, 0.12), c + Vector3(0.19, 1.2, 0.12), 0.006, 6)
	span(iron, Vector3(5.45, 0.0, 4.1), Vector3(6.15, 0.012, 4.85), 0.004)      # the hearth plate
	block_rect(c.x, c.z, 0.6, 0.6)
	# bring the old stove's glow and steam with it
	var p := room.get_node_or_null("Polish")
	if p != null:
		var old := Vector3(6.55, 0.0, 2.3)
		for n in p.find_children("*", "Node3D", true, false):
			var gp := room.to_local((n as Node3D).global_position)
			if Vector2(gp.x - old.x, gp.z - old.z).length() < 0.12 and not (n is MeshInstance3D):
				(n as Node3D).global_position = room.to_global(gp + (c - old) + Vector3(0, 0.08, 0) if gp.y > 0.6 else gp + (c - old))

## a candle sconce on a wall at u: a forged arm, a brass drip pan, a lit candle
func _sconce(wall: String, u: float) -> void:
	var f := frame(wall)
	ospan(iron, Transform3D(f.basis, f * Vector3(u, 0, 0)), Vector3(-0.04, 1.9, 0.0), Vector3(0.04, 2.08, 0.012), 0.003)
	var a := f * Vector3(u, 2.0, 0.01)
	var b := f * Vector3(u, 2.02, 0.2)
	rib(iron, [a, f * Vector3(u, 1.96, 0.1), b], 0.012, 0.012, 0.003)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.06, 0.015), Vector2(0.055, 0.02), Vector2(0.02, 0.012), Vector2(0.012, 0.035), Vector2(0.0, 0.035)]), b, 18)
	var fl := candle(b + Vector3(0, 0.03, 0), 0.16, 0.014)
	flames.append([fl, randf()])
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 0.45
	l.omni_range = 3.0
	l.position = b + Vector3(0, 0.25, 0)
	root.add_child(l)
	glows.append(l)
