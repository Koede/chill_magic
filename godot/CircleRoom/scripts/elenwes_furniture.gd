extends "res://scripts/shell_props.gd"
## Elenwë's Room's furniture, made as it is made (12 Dec 2026). The web export furnished her room with boxes: the bureau
## was a box with a slab leaning on it that never moved ("the slant top folds down into a writing desk" only showed words),
## the window seat a box whose tea tray "swung out" without moving, with a doll-sized tea set (a 3 cm teapot) shut inside
## it, the dressing table a solid box the stool slid into, the bed a stack of slabs with a black one for the throw, the
## bookcase a solid box with the novels buried in it, standing in front of the low door to the Great Stair. Now:
##   bureau         a maple slant-front bureau: bracket feet, three long drawers with cock beads, swan-neck brasses and
##                  escutcheons; the fall front is hinged on the writing line and really folds down onto two lopers that
##                  slide out under it, its inside a leather writing bed with gilt lines; behind it pigeonholes, small
##                  drawers and a centre cupboard with its latch, the sister letters tied in a bundle, the pressed
##                  sea-pink on its card, an inkwell and a letter begun on the writing bed. The letters, the flower and
##                  the latch can be reached only while the bureau is open
##   window seat    built in, in the wainscot's oak: framed and fielded panels, a moulded top, a long velvet cushion and
##                  two pillows; under its middle an open cubby the tea tray slides out of on brass runners: a mahogany
##                  tray with a gallery, a full-size teapot, a cup and saucer, a milk jug and a napkin. The steam rises
##                  from the pot wherever the tray is
##   dressing table maple, square tapered legs, three frieze drawers, a moulded top; the stool slides out from under it
##                  (a real kneehole now), an upholstered stool on turned legs
##   bed            the cream iron frame stays; on it a woven-wire base, a mattress, a white coverlet in folds, the sheet
##                  turned down, two pillows, the lavender throw over the foot
##   bookcase       painted to match the wardrobe and moved to the south wall (it stood in front of the Great Stair door),
##                  the row of novels on its middle shelf, more books below
##   gift shelf     forged scroll brackets under the board
## `--noelenwefurniture` shows the export's pieces.

const BX := 2.10      # the bureau: its middle, its back (against the skirting), its depth
const BZ := 4.35
const BD := 0.51
const RISE := 0.48      # the fall front: from the writing line (0.80) up to the top (1.28) and back RUN
const RUN := 0.22
const LOPER_OUT := 0.36
const TRAY_OUT := 0.40
const TRAY_AT := Vector3(2.10, 0.13, 0.29)      # the tray's middle, in its cubby

var dress
var maple: StandardMaterial3D
var band: StandardMaterial3D
var mahogany: StandardMaterial3D
var leather: StandardMaterial3D
var china: Material
var flap: Node3D
var lopers: Node3D
var tray: Node3D
var runners: Node3D
var pot_lid := Vector3.ZERO      # the teapot's lid, in the tray's own frame (for the steam)
var steam = null
var shut := {}
var last_cells := ""      # the floor as this furniture last left it
var opened := false
var tray_out := false
var inside := []      # the things in the bureau: reached only while it is open

func setup(r: Node3D, d) -> void:
	room = r
	dress = d
	L = 4.2
	W = 4.4
	H = 2.7
	rng.seed = 2244
	root = Node3D.new()
	root.name = "ElenweFurniture"
	room.add_child(root)
	base_materials()
	prop_materials()
	maple = Kit.pbr("oak", Color("cfa678"), 0.6, 0.9, 0.0, 0.5)
	upright[maple] = Kit.pbr("oak_upright", Color("cfa678"), 0.6, 0.9, 0.0, 0.5)
	band = Kit.pbr("oak", Color("8a6040"), 0.4, 0.9, 0.0, 0.5)
	upright[band] = Kit.pbr("oak_upright", Color("8a6040"), 0.4, 0.9, 0.0, 0.5)
	mahogany = Kit.pbr("oak", Color("7a4630"), 0.4, 0.9, 0.0, 0.42)
	leather = cloth_of("book_leather", Color("3c5a42"), 0.3)
	var cup = room.nodes.get("n52")
	china = cup.get_active_material(0) if cup is MeshInstance3D else null
	if china == null:
		china = Kit.flat(Color("f2ece0"), 0.25)
	hide_nodes(["n41", "n42", "n43", "n44", "n114", "n115", "n116", "n117", "n118", "n121", "n122", "n124", "n125", "n126", "n127",
		"n145", "n146", "n147", "n148", "n149", "n150", "n177", "n178", "n179", "n180", "n181", "n225", "n226", "n227",
		"n228", "n229", "n230", "n231", "n232", "n233", "n234", "n235", "n236", "n237", "n238", "n239", "n241", "n47", "n52",
		"n53", "n54", "n59", "n60", "n61"])
	_bureau()
	_window_seat()
	_dressing_table()
	_stool()
	_bed()
	_bookcase()
	for z in [0.55, 2.15]:      # the gift shelf's brackets
		bracket("e", z, 1.38, 0.15)
	flush()
	for p in room.puffs:
		if str(p.id) == "n292":
			steam = p
	for k in room.data.ix.size():
		if str(room.data.ix[k].label) in ["read the sister letters", "look at the pressed sea-pink", "press the pigeonhole latch"]:
			inside.append(k)
	_reach_inside(false)

# ---------------------------------------------------------------- helpers

## a prism: the convex outline `poly` (points (z, y) in the frame) run along x from x0 to x1, with its ends capped
func prism(mat: Material, xf: Transform3D, poly: Array, x0: float, x1: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector2.ZERO
	for p in poly:
		c += p
	c /= poly.size()
	var n := poly.size()
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var e := b - a
		var out := Vector2(-e.y, e.x).normalized()
		if out.dot((a + b) / 2.0 - c) < 0.0:
			out = -out
		var len_ := e.length()
		_quad(st, Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x), Vector3(0.0, out.y, out.x),
			[Vector2(0, 0), Vector2(x1 - x0, 0), Vector2(x1 - x0, len_), Vector2(0, len_)])
	for side in [[x0, -1.0], [x1, 1.0]]:
		var x: float = side[0]
		var want := Vector3(side[1], 0.0, 0.0)
		for i in range(1, n - 1):
			var p := [poly[0], poly[i], poly[i + 1]]
			var v := [Vector3(x, p[0].y, p[0].x), Vector3(x, p[1].y, p[1].x), Vector3(x, p[2].y, p[2].x)]
			var order := [0, 1, 2]
			if (v[1] - v[0]).cross(v[2] - v[0]).dot(want) > 0.0:
				order = [0, 2, 1]
			for k in order:
				st.set_normal(want)
				st.set_uv(Vector2(p[k].x, p[k].y))
				st.add_vertex(v[k])
	st.generate_tangents()
	add(mat, st.commit(), xf)

## a box lying in the bureau's fall front (closed): across x0..x1, up its slope s0..s1 from the hinge, out from its outer
## face o0..o1 (negative is inwards), in the bureau's frame
func fall_box(mat: Material, xf: Transform3D, x0: float, x1: float, s0: float, s1: float, o0: float, o1: float, bevel := 0.0) -> void:
	var u := Vector3(0.0, RISE, -RUN).normalized()
	var nn := Vector3(0.0, RUN, RISE).normalized()
	var c := Vector3((x0 + x1) / 2.0, 0.80, BD) + u * (s0 + s1) / 2.0 + nn * (o0 + o1) / 2.0
	add(mat, block_mesh(Vector3(x1 - x0, o1 - o0, s1 - s0), bevel), xf * Transform3D(Basis(Vector3.RIGHT, nn, -u), c))

## a swan-neck brass handle at c on a face looking out along +z of the frame: two roses and the bail hanging between them
func bail(xf: Transform3D, c: Vector3, w := 0.07) -> void:
	var rose := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.011, 0.0), Vector2(0.011, 0.002), Vector2(0.006, 0.006), Vector2(0.0, 0.007)])
	for sx in [-1.0, 1.0]:
		oturn(brass, xf, rose, c + Vector3(sx * w / 2.0, 0.006, 0.0), 12, Basis(Vector3.RIGHT, PI / 2.0))
	var pts := []
	for k in 11:
		var a := PI * k / 10.0
		pts.append(c + Vector3(-cos(a) * w / 2.0, 0.006 - sin(a) * 0.026, 0.009 + sin(a) * 0.004))
	for k in pts.size() - 1:
		orod(brass, xf, pts[k], pts[k + 1], 0.003, 6)

## a brass escutcheon with its keyhole at c on a face looking out along +z
func escutcheon(xf: Transform3D, c: Vector3) -> void:
	obox(brass, xf, c + Vector3(0, 0, 0.0015), Vector3(0.02, 0.03, 0.003), 0.002)
	obox(iron_dark(), xf, c + Vector3(0, 0.003, 0.0032), Vector3(0.004, 0.011, 0.001), 0.0)
	oturn(iron_dark(), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0035, 0.0), Vector2(0.0, 0.001)]), c + Vector3(0, 0.008, 0.0031), 10, Basis(Vector3.RIGHT, PI / 2.0))

## a small turned knob at c on a face looking out along +z
func knob(mat: Material, xf: Transform3D, c: Vector3, s := 1.0) -> void:
	oturn(mat, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008 * s, 0.0), Vector2(0.005 * s, 0.008 * s), Vector2(0.01 * s, 0.015 * s),
		Vector2(0.008 * s, 0.02 * s), Vector2(0.0, 0.021 * s)]), c, 10, Basis(Vector3.RIGHT, PI / 2.0))

## a drawer front from y0 to y1, x -half..half, its face at z = face: the front, a cock bead round it in the banding
func drawer_front(xf: Transform3D, y0: float, y1: float, half: float, face: float, cx := 0.0) -> void:
	obox(maple, xf, Vector3(cx, (y0 + y1) / 2.0, face - 0.011), Vector3(2.0 * half - 0.006, y1 - y0 - 0.006, 0.022), 0.005)
	var b := 0.004
	ospan(band, xf, Vector3(cx - half + 0.003, y1 - 0.003 - b, face), Vector3(cx + half - 0.003, y1 - 0.003, face + 0.004), 0.0015)
	ospan(band, xf, Vector3(cx - half + 0.003, y0 + 0.003, face), Vector3(cx + half - 0.003, y0 + 0.003 + b, face + 0.004), 0.0015)
	for sx in [-1.0, 1.0]:
		ospan(band, xf, Vector3(cx + sx * (half - 0.003), y0 + 0.003, face), Vector3(cx + sx * (half - 0.003 - b), y1 - 0.003, face + 0.004), 0.0015)

## a mesh of our own about `at` (a room position), for a piece that moves: what `build` makes is flushed into it
func mover(nm: String, at: Vector3, build: Callable) -> Node3D:
	flush()
	var p := Node3D.new()
	p.name = nm
	root.add_child(p)
	p.position = at
	build.call()
	flush_into(p)
	p.set_meta("sight_skip", true)      # it moves: never a wall to the eye
	return p

## one of the export's meshes kept for aiming only, its middle put at `to` (a room position), scaled by `s`, then hung
## on `parent` if one is given (so it moves with that piece)
func proxy(nm: String, to: Vector3, s := 1.0, parent: Node3D = null) -> void:
	var n = room.nodes.get(nm)
	if not n is MeshInstance3D or n.mesh == null:
		return
	if s != 1.0:
		n.scale *= s
	var bb: AABB = n.global_transform * n.mesh.get_aabb()
	n.global_position += to - bb.get_center()
	n.visible = false
	n.set_meta("aim_hidden", true)
	if parent != null:
		n.reparent(parent, true)

## a group of the export's nodes (its meshes hidden, kept for aiming) moved so their middle is at `to`, hung on `parent`
func proxy_group(nm: String, to: Vector3, parent: Node3D) -> void:
	var g = room.nodes.get(nm)
	if not g is Node3D:
		return
	var box := AABB()
	var first := true
	for c in g.get_children():
		if c is MeshInstance3D and c.mesh != null:
			var b: AABB = c.global_transform * c.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if not first:
		g.global_position += to - box.get_center()
	g.reparent(parent, true)

## the walkable cells inside x0..x1, z0..z1 made solid (`on`) while a piece stands out into them, or given back; the cell
## you stand in is never taken from under you
func block_while(key: String, x0: float, z0: float, x1: float, z1: float, on: bool) -> void:
	var g: Dictionary = room.data.grid
	var arr: PackedByteArray = str(g.levels[0].cells).to_utf8_buffer()
	var c: float = g.cell
	if on:
		var mine := Vector2i(-1, -1)
		if room.player != null:
			mine = Vector2i(roundi((room.player.pos.x - g.x0) / c), roundi((room.player.pos.y - g.z0) / c))
		var list := []
		for j in int(g.nz):
			var pz: float = g.z0 + j * c
			if pz < z0 or pz > z1:
				continue
			for i in int(g.nx):
				var px: float = g.x0 + i * c
				var k := j * int(g.nx) + i
				if px >= x0 and px <= x1 and arr[k] == 49 and Vector2i(i, j) != mine:
					arr[k] = 48
					list.append(k)
		shut[key] = list
	else:
		for k in shut.get(key, []):
			arr[k] = 49
		shut.erase(key)
	g.levels[0].cells = arr.get_string_from_utf8()
	last_cells = str(g.levels[0].cells)

## a recorded use puts its own floor down when it ends: lay what stands out now (the open bureau, the tray) back over it
func _keep_shut() -> void:
	var g: Dictionary = room.data.grid
	var now: String = str(g.levels[0].cells)
	if now == last_cells:
		return
	if not shut.is_empty():
		var arr: PackedByteArray = now.to_utf8_buffer()
		for key in shut:
			for k in shut[key]:
				arr[k] = 48
		g.levels[0].cells = arr.get_string_from_utf8()
	last_cells = str(g.levels[0].cells)

# ---------------------------------------------------------------- the bureau

## the bureau's frame: back centre on the floor, its front (+z) looking north into the room
func _bureau() -> void:
	var xb := Transform3D(Basis(Vector3.UP, PI), Vector3(BX, 0.0, BZ))
	var hw := 0.55
	var D := BD
	# bracket feet: at each corner a board along the front (or back) and one along the side, meeting at the corner
	for sx in [-1.0, 1.0]:
		for zf in [D, 0.03]:
			var into: float = -1.0 if zf > 0.1 else 1.0
			ospan(maple, xb, Vector3(sx * (hw - 0.12), 0.0, zf), Vector3(sx * hw, 0.088, zf + into * 0.028), 0.006)
			ospan(maple, xb, Vector3(sx * (hw - 0.028), 0.0, zf), Vector3(sx * hw, 0.088, zf + into * 0.12), 0.006)
			ospan(maple, xb, Vector3(sx * (hw - 0.115), 0.0, zf + into * 0.004), Vector3(sx * (hw - 0.13), 0.05, zf + into * 0.024), 0.004)      # the bracket's spur
	ospan(maple, xb, Vector3(-hw - 0.012, 0.088, 0.0), Vector3(hw + 0.012, 0.118, D + 0.012), 0.01)      # the base moulding
	for sx in [-1.0, 1.0]:
		ospan(maple, xb, Vector3(sx * hw, 0.118, 0.0), Vector3(sx * (hw - 0.02), 0.775, D), 0.004)
	ospan(maple, xb, Vector3(-hw + 0.02, 0.118, 0.0), Vector3(hw - 0.02, 1.28, 0.012), 0.0)      # the back
	for y in [[0.118, 0.132], [0.348, 0.362], [0.558, 0.572], [0.762, 0.775]]:      # the rails between the drawers
		ospan(maple, xb, Vector3(-hw + 0.02, y[0], D - 0.02), Vector3(hw - 0.02, y[1], D), 0.002)
	for dr in [[0.132, 0.348, hw - 0.02], [0.362, 0.558, hw - 0.02], [0.572, 0.762, 0.465]]:
		drawer_front(xb, dr[0], dr[1], dr[2], D)
		var yc: float = (dr[0] + dr[1]) / 2.0
		for sx in [-1.0, 1.0]:
			bail(xb, Vector3(sx * minf(0.27, dr[2] * 0.52), yc, D + 0.004))
		escutcheon(xb, Vector3(0.0, yc, D + 0.004))
	for sx in [-1.0, 1.0]:      # beside the top drawer: a panel, and above it the opening each loper runs in
		ospan(maple, xb, Vector3(sx * 0.465, 0.572, D - 0.02), Vector3(sx * (hw - 0.02), 0.69, D), 0.003)
		ospan(maple, xb, Vector3(sx * 0.465, 0.69, 0.02), Vector3(sx * 0.468, 0.762, D), 0.0)
	ospan(maple, xb, Vector3(-hw - 0.008, 0.775, 0.0), Vector3(hw + 0.008, 0.795, D + 0.008), 0.006)      # the moulding on the writing line
	ospan(maple, xb, Vector3(-hw + 0.02, 0.795, 0.012), Vector3(hw - 0.02, 0.80, D - 0.004), 0.0)      # the writing bed
	for sx in [-1.0, 1.0]:      # the upper sides, cut to the slope
		var xa: float = sx * hw
		var xi: float = sx * (hw - 0.02)
		prism(maple, xb, [Vector2(0.0, 0.795), Vector2(D, 0.795), Vector2(D - RUN, 1.28), Vector2(0.0, 1.28)], minf(xa, xi), maxf(xa, xi))
	ospan(maple, xb, Vector3(-hw - 0.015, 1.28, -0.004), Vector3(hw + 0.015, 1.31, D - RUN + 0.025), 0.008)      # the top
	_pigeonholes(xb)
	# the lopers: two slides under the fall front's ends, drawn out to carry it when it is down
	lopers = mover("bureau_lopers", Vector3(BX, 0.73, BZ - D), func():
		for sx in [-1.0, 1.0]:
			ospan(maple, xb, Vector3(sx * 0.469, 0.697, D - 0.40), Vector3(sx * (hw - 0.021), 0.76, D), 0.003)
			knob(brass, xb, Vector3(sx * 0.4985, 0.7285, D), 0.8)
	)
	# the fall front, hinged on the writing line: outside maple with a crossbanded border and the lock's escutcheon, inside
	# a green leather writing bed with gilt lines
	var lf := sqrt(RISE * RISE + RUN * RUN)
	flap = mover("bureau_fall", Vector3(BX, 0.80, BZ - D), func():
		fall_box(maple, xb, -0.528, 0.528, 0.002, lf - 0.004, -0.02, 0.0, 0.004)
		for s in [[0.018, 0.048], [lf - 0.052, lf - 0.022]]:
			fall_box(band, xb, -0.5, 0.5, s[0], s[1], -0.001, 0.0008)
		for sx in [-1.0, 1.0]:
			fall_box(band, xb, minf(sx * 0.47, sx * 0.5), maxf(sx * 0.47, sx * 0.5), 0.048, lf - 0.052, -0.001, 0.0008)
		fall_box(brass, xb, -0.01, 0.01, lf - 0.1, lf - 0.068, 0.0, 0.003, 0.002)
		fall_box(iron_dark(), xb, -0.002, 0.002, lf - 0.092, lf - 0.078, 0.003, 0.0038)
		fall_box(leather, xb, -0.46, 0.46, 0.05, lf - 0.05, -0.0212, -0.0198)
		for s in [0.06, lf - 0.064]:
			fall_box(brass, xb, -0.452, 0.452, s, s + 0.003, -0.0216, -0.0211)
		for sx in [-1.0, 1.0]:
			fall_box(brass, xb, sx * 0.449 - 0.0015, sx * 0.449 + 0.0015, 0.06, lf - 0.061, -0.0216, -0.0211)
		for x in [-0.32, 0.32]:      # the hinges, let into the inner edge
			fall_box(brass, xb, x - 0.025, x + 0.025, 0.0, 0.01, -0.019, -0.001)
	)
	var fall = room.nodes.get("n241")      # the export's slab, kept (unseen) to aim at: it folds with the front
	if fall is Node3D:
		fall.reparent(flap, true)

## the bureau's inside: a centre cupboard, small drawers and pigeonholes either side, the letters, the flower and the ink
func _pigeonholes(xb: Transform3D) -> void:
	var z0 := 0.012
	var z1 := 0.24
	for sx in [-1.0, 1.0]:
		ospan(maple, xb, Vector3(sx * 0.09 - 0.004, 0.80, z0), Vector3(sx * 0.09 + 0.004, 1.28, z1), 0.0)
	obox(maple, xb, Vector3(0.0, 1.04, z1 - 0.008), Vector3(0.172, 0.462, 0.014), 0.004)      # the centre cupboard's door
	obox(band, xb, Vector3(0.0, 1.04, z1), Vector3(0.12, 0.39, 0.003), 0.002)
	oturn(brass, xb, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.007, 0.0), Vector2(0.007, 0.002), Vector2(0.0, 0.003)]), Vector3(0.072, 1.04, z1), 10, Basis(Vector3.RIGHT, PI / 2.0))
	obox(brass, xb, Vector3(0.072, 1.04, z1 + 0.005), Vector3(0.007, 0.032, 0.003), 0.001)      # the latch's turn-button
	var latch := xb * Vector3(0.072, 1.04, z1 + 0.005)
	for sx in [-1.0, 1.0]:
		var a := 0.094
		var b := 0.53
		var lo := func(x: float) -> float: return sx * x
		for k in 2:      # two small drawers
			var x0: float = a + (b - a) * k / 2.0
			var x1: float = a + (b - a) * (k + 1) / 2.0
			var cx: float = sx * (x0 + x1) / 2.0
			obox(maple, xb, Vector3(cx, 0.85, z1 - 0.007), Vector3(x1 - x0 - 0.006, 0.094, 0.014), 0.003)
			knob(brass, xb, Vector3(cx, 0.85, z1), 0.6)
		ospan(maple, xb, Vector3(lo.call(a), 0.90, z0), Vector3(lo.call(b), 0.908, z1), 0.0)
		ospan(maple, xb, Vector3(lo.call(a), 1.085, z0), Vector3(lo.call(b), 1.091, z1), 0.0)
		var bay := (b - a) / 3.0
		for k in [1, 2]:
			var x: float = a + bay * k
			ospan(maple, xb, Vector3(lo.call(x) - 0.003, 0.908, z0), Vector3(lo.call(x) + 0.003, 1.28, z1), 0.0)
		ospan(maple, xb, Vector3(lo.call(a), 1.24, z1 - 0.008), Vector3(lo.call(b), 1.28, z1), 0.002)      # the valance
	# the sister letters: a bundle of envelopes on edge in the first bay, tied with a ribbon, and more lying in the one above
	var env := Kit.pbr("paper002", Color("e8dcc4"), 0.4, 0.3, 0.0, 0.9)
	var blue := Kit.pbr("paper002", Color("cdd6e0"), 0.4, 0.3, 0.0, 0.9)
	var bx := 0.094 + 0.1453 * 0.5
	for k in 6:
		obox(env if k % 2 == 0 else blue, xb, Vector3(bx - 0.03 + k * 0.011, 0.908 + 0.056, 0.13), Vector3(0.004, 0.11, 0.16), 0.001)
	var ribbon := cloth_of("velour_velvet", Color("7a2a3a"), 0.1)
	obox(ribbon, xb, Vector3(bx - 0.003, 0.964, 0.13), Vector3(0.072, 0.114, 0.012), 0.002)
	obox(ribbon, xb, Vector3(bx - 0.003, 0.964, 0.13), Vector3(0.072, 0.012, 0.164), 0.002)
	oturn(Kit.flat(Color("8a1a1a"), 0.4), xb, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.011, 0.0), Vector2(0.009, 0.004), Vector2(0.0, 0.005)]), Vector3(bx + 0.028, 0.95, 0.13), 12, Basis(Vector3(0, 0, 1), PI / 2.0))      # a wax seal on the last
	for k in 4:
		obox(env if k % 2 else blue, xb, Vector3(bx + (k - 1.5) * 0.004, 1.093 + k * 0.004, 0.12 - k * 0.006), Vector3(0.12, 0.003, 0.16), 0.001, 0.05 * (k - 1.5))
	var letters := xb * Vector3(bx, 0.964, 0.13)
	# the pressed sea-pink: a card on the far side, leaning back in its bay, the flower pressed flat on it
	var fx := -(0.094 + 0.1453 * 0.5)
	var card := Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(fx, 0.912, z1 - 0.05))
	obox(paper_m, xb * card, Vector3(0.0, 0.05, 0.0), Vector3(0.075, 0.1, 0.0025), 0.0005)
	var green := Kit.flat(Color("5a7448"), 0.8)
	var pink := Kit.flat(Color("e290ac"), 0.7)
	orod(green, xb * card, Vector3(0.004, 0.012, 0.0016), Vector3(-0.002, 0.07, 0.0016), 0.0012, 4)
	for k in 7:
		var a := TAU * k / 7.0
		oturn(pink, xb * card, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0042, 0.0), Vector2(0.0, 0.0008)]), Vector3(-0.002 + cos(a) * 0.006, 0.074 + sin(a) * 0.006, 0.0014), 8, Basis(Vector3.RIGHT, PI / 2.0))
	oturn(Kit.flat(Color("d8a040"), 0.6), xb * card, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.003, 0.0), Vector2(0.0, 0.0012)]), Vector3(-0.002, 0.074, 0.0018), 8, Basis(Vector3.RIGHT, PI / 2.0))
	var flower := xb * card * Vector3(0.0, 0.05, 0.0)
	# on the writing bed: the inkwell, a pen, and the letter she began
	oturn(glass_of(Color(0.62, 0.7, 0.72, 0.55)), xb, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.04), Vector2(0.012, 0.048),
		Vector2(0.01, 0.058), Vector2(0.0, 0.058)]), Vector3(-0.36, 0.80, 0.34), 8)
	oturn(iron_dark(), xb, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.026, 0.026), Vector2(0.0, 0.026)]), Vector3(-0.36, 0.802, 0.34), 8)
	oturn(brass, xb, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.012, 0.008), Vector2(0.0, 0.01)]), Vector3(-0.36, 0.858, 0.34), 10)
	orod(Kit.flat(Color("2a2420"), 0.5), xb, Vector3(-0.26, 0.805, 0.30), Vector3(-0.1, 0.805, 0.36), 0.004, 6)
	var sheet := Transform3D(Basis(Vector3.UP, 0.08), Vector3(0.12, 0.8015, 0.37))
	obox(paper_m, xb * sheet, Vector3.ZERO, Vector3(0.15, 0.001, 0.2), 0.0)
	var ink := Kit.flat(Color("2a2c3a"), 0.6)
	for k in 7:
		var w := 0.1 if k < 6 else 0.05
		obox(ink, xb * sheet, Vector3(-0.055 + w / 2.0 - 0.005 * (k % 2), 0.0008, -0.07 + k * 0.022), Vector3(w, 0.0004, 0.0018), 0.0)
	# the export's letters, flower and latch, kept (unseen) to aim at, where these now are
	proxy("n242", letters)
	proxy("n243", letters)
	proxy("n244", letters)
	proxy("n245", flower)
	proxy("n246", latch, 0.15)

# ---------------------------------------------------------------- the window seat and its tea tray

func _window_seat() -> void:
	var wm: Material = dress.wainscot if dress != null else oak
	for x in [[1.30, 1.33], [2.87, 2.90]]:      # the ends
		span(wm, Vector3(x[0], 0.0, 0.05), Vector3(x[1], 0.385, 0.53), 0.004)
	span(wm, Vector3(1.33, 0.0, 0.05), Vector3(2.87, 0.075, 0.5), 0.004)      # the plinth, set back
	span(wm, Vector3(1.30, 0.075, 0.51), Vector3(2.90, 0.115, 0.53), 0.003)      # the frame: rails and stiles
	span(wm, Vector3(1.30, 0.33, 0.51), Vector3(2.90, 0.385, 0.53), 0.003)
	for x in [1.30, 1.78, 2.36, 2.84]:
		span(wm, Vector3(x, 0.115, 0.51), Vector3(x + 0.06, 0.33, 0.53), 0.003)
	for x in [[1.36, 1.78], [2.42, 2.84]]:      # two fielded panels
		span(wm, Vector3(x[0], 0.115, 0.513), Vector3(x[1], 0.33, 0.52), 0.0)
		box(wm, Vector3(x[1] - x[0] - 0.07, 0.15, 0.012), Vector3((x[0] + x[1]) / 2.0, 0.2225, 0.522), 0.01)
	# the cubby under the middle: floor, sides, back, and the brass runners the tray slides on
	span(wm, Vector3(1.84, 0.095, 0.05), Vector3(2.36, 0.115, 0.51), 0.0)
	for x in [1.84, 2.34]:
		span(wm, Vector3(x, 0.115, 0.05), Vector3(x + 0.02, 0.33, 0.51), 0.0)
	span(wm, Vector3(1.84, 0.115, 0.05), Vector3(2.36, 0.33, 0.06), 0.0)
	for x in [1.90, 2.285]:
		span(brass, Vector3(x, 0.115, 0.07), Vector3(x + 0.015, 0.128, 0.5), 0.002)
	span(wm, Vector3(1.28, 0.385, 0.04), Vector3(2.92, 0.415, 0.54), 0.006)      # the top, with a rounded nosing
	rod(wm, Vector3(1.28, 0.4, 0.54), Vector3(2.92, 0.4, 0.54), 0.015, 12)
	# the cushion and the pillows, in the export's own cloths
	var cm: Material = _mat("n42", cloth_of("velour_velvet", Color("3f5a44"), 0.3))
	osoft(cm, Transform3D.IDENTITY, Vector3(2.10, 0.475, 0.3), Vector3(1.56, 0.12, 0.48), 0.04, 0.012)
	var lean := Basis(Vector3.RIGHT, PI / 2.0 - 0.3)
	osoft(_mat("n43", cloth_of("linen", Color("e8d8c8"), 0.3)), Transform3D(Basis(Vector3.UP, 0.12) * lean, Vector3(1.52, 0.69, 0.17)), Vector3.ZERO, Vector3(0.4, 0.13, 0.3), 0.05, 0.03)
	osoft(_mat("n44", cloth_of("linen", Color("d8d0e0"), 0.3)), Transform3D(Basis(Vector3.UP, -0.1) * lean, Vector3(2.68, 0.69, 0.17)), Vector3.ZERO, Vector3(0.4, 0.13, 0.3), 0.05, 0.03)
	# the tray's runners: inner slides that come out half as far as the tray, so it is carried all the way
	runners = mover("tea_runners", Vector3(TRAY_AT.x, 0.12, 0.29), func():
		for x in [1.917, 2.277]:
			span(brass, Vector3(x, 0.118, 0.1), Vector3(x + 0.006, 0.126, 0.47), 0.001)
	)
	tray = mover("tea_tray", TRAY_AT, _tray)
	# what you aim at to use it is the drawer front and its knob, which is what your hand goes to: the export's tray, cup
	# and pot meshes (kept, hidden, for aiming) are made that front's shape and hung on it
	var front := BoxMesh.new()
	front.size = Vector3(0.514, 0.209, 0.03)
	for k in room.data.ix.size():
		if str(room.data.ix[k].label) != "swing out the tea tray":
			continue
		for nm in room.data.ix[k].nodes:
			var n = room.nodes.get(nm)
			if n is MeshInstance3D:
				n.reparent(tray, false)
				n.transform = Transform3D(Basis(), Vector3(2.10, 0.2225, 0.519) - TRAY_AT)
				n.mesh = front
				n.visible = false
				n.set_meta("aim_hidden", true)
		# it runs out along its runners (the export swung it): say so
		room.data.intro = str(room.data.get("intro", "")).replace("a tea tray swings out of", "a tea tray slides out of")
		var said := {"swing out the tea tray": "slide out the tea tray"}
		room.labels[k] = said[room.labels[k]] if said.has(room.labels[k]) else room.labels[k]
		for st in room.data.ix[k].steps:
			for key in st.labels:
				if said.has(st.labels[key]):
					st.labels[key] = said[st.labels[key]]
			for e in st.events:
				if str(e.get("type", "")) == "toast":
					e.text = str(e.text).replace("A tea tray swings out", "A tea tray slides out")

func _mat(nm: String, fallback: Material) -> Material:
	var n = room.nodes.get(nm)
	if n is MeshInstance3D:
		var m: Material = n.get_active_material(0)
		if m != null:
			return m
	return fallback

## the tea tray in its cubby (room coordinates, closed): a mahogany tray with a gallery and handles cut in its ends, a
## teapot, a cup on its saucer with tea in it, a milk jug, a folded napkin
func _tray() -> void:
	var y := 0.128
	span(mahogany, Vector3(1.88, y, 0.125), Vector3(2.32, y + 0.012, 0.506), 0.003)
	# its front, which shuts the cubby like a drawer: a board in the seat's own panelling, fielded, with a brass knob
	var wm: Material = dress.wainscot if dress != null else oak
	span(wm, Vector3(1.844, 0.118, 0.506), Vector3(2.356, 0.327, 0.528), 0.003)
	box(wm, Vector3(0.43, 0.14, 0.006), Vector3(2.10, 0.2225, 0.531), 0.006)
	knob(brass, Transform3D.IDENTITY, Vector3(2.10, 0.2225, 0.534), 1.3)
	for z in [[0.125, 0.133], [0.447, 0.455]]:
		span(mahogany, Vector3(1.88, y + 0.012, z[0]), Vector3(2.32, y + 0.042, z[1]), 0.002)
	for x in [[1.88, 1.888], [2.312, 2.32]]:
		span(mahogany, Vector3(x[0], y + 0.012, 0.125), Vector3(x[1], y + 0.06, 0.455), 0.002)
		span(iron_dark(), Vector3(x[0] - 0.0008, y + 0.038, 0.25), Vector3(x[1] + 0.0008, y + 0.05, 0.33), 0.0)      # the handle cut through
	var b := y + 0.012
	var tp := Vector3(1.99, b, 0.3)      # the teapot
	turned(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.046, 0.006), Vector2(0.06, 0.03), Vector2(0.066, 0.055),
		Vector2(0.062, 0.08), Vector2(0.05, 0.1), Vector2(0.036, 0.11), Vector2(0.034, 0.112), Vector2(0.0, 0.112)]), tp, 20)
	turned(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.033, 0.008), Vector2(0.02, 0.016), Vector2(0.008, 0.018),
		Vector2(0.011, 0.026), Vector2(0.006, 0.032), Vector2(0.0, 0.033)]), tp + Vector3(0, 0.11, 0), 16)
	pot_lid = tp + Vector3(0, 0.145, 0) - TRAY_AT
	var prev := Vector3.ZERO
	for k in 7:      # the spout, curving up and out
		var s := k / 6.0
		var p := tp + Vector3(0.052 + 0.055 * s, 0.03 + 0.072 * pow(s, 1.3), 0.0)
		if k > 0:
			rod(china, prev, p, 0.014 - 0.008 * s, 10)
		prev = p
	prev = Vector3.ZERO
	for k in 9:      # the handle
		var a := -PI * 0.42 + PI * 0.84 * k / 8.0
		var p := tp + Vector3(-0.06 - 0.032 * cos(a), 0.058 + 0.036 * sin(a), 0.0)
		if k > 0:
			rod(china, prev, p, 0.0055, 8)
		prev = p
	var cs := Vector3(2.2, b, 0.22)      # the cup on its saucer
	turned(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.055, 0.009), Vector2(0.064, 0.014), Vector2(0.06, 0.016),
		Vector2(0.035, 0.007), Vector2(0.0, 0.007)]), cs, 24)
	turned(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.004), Vector2(0.036, 0.05), Vector2(0.038, 0.053),
		Vector2(0.035, 0.053), Vector2(0.032, 0.048), Vector2(0.02, 0.008), Vector2(0.0, 0.008)]), cs + Vector3(0, 0.007, 0), 20)
	turned(Kit.flat(Color("5a2e10"), 0.06), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.0, 0.0005)]), cs + Vector3(0, 0.044, 0), 20)
	ring(china, cs + Vector3(0.042, 0.035, 0.0), 0.011, 0.0028, Basis(Vector3.RIGHT, PI / 2.0), 14)
	var mj := Vector3(2.21, b, 0.37)      # the milk jug
	turned(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.027, 0.03), Vector2(0.02, 0.055), Vector2(0.024, 0.066),
		Vector2(0.021, 0.067), Vector2(0.017, 0.057), Vector2(0.021, 0.03), Vector2(0.018, 0.006), Vector2(0.0, 0.006)]), mj, 16)
	ring(china, mj + Vector3(-0.026, 0.035, 0.0), 0.012, 0.0028, Basis(Vector3.RIGHT, PI / 2.0), 14)
	add(cloth_of("linen", Color("f4efe4"), 0.3), soft_mesh(Vector3(0.1, 0.012, 0.08), 0.004, 0.002), Transform3D(Basis(Vector3.UP, 0.4), Vector3(2.1, b + 0.006, 0.4)))

## the tray out (or back) along its runners
func tea(out: bool, secs: float) -> void:
	if tray == null:
		return
	tray_out = out
	var tw := room.create_tween().set_parallel(true)
	tw.tween_property(tray, "position:z", TRAY_AT.z + (TRAY_OUT if out else 0.0), secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(runners, "position:z", 0.29 + (TRAY_OUT / 2.0 if out else 0.0), secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	block_while("tray", 1.78, 0.8, 2.42, 1.06, out)

# ---------------------------------------------------------------- the bureau opened and shut

## the fall front down onto its lopers (they come out first), or the lopers in after it is shut
func bureau(open: bool, secs: float) -> void:
	if flap == null:
		return
	opened = open
	var down := -(PI - atan2(RISE, RUN))
	var lz := BZ - BD - (LOPER_OUT if open else 0.0)
	var tw := room.create_tween()
	if open:
		tw.tween_property(lopers, "position:z", lz, secs * 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(flap, "rotation:x", down, secs * 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		tw.tween_property(flap, "rotation:x", 0.0, secs * 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(lopers, "position:z", lz, secs * 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	block_while("bureau", 1.5, 3.25, 2.7, 3.58, open)
	_reach_inside(open)

func _reach_inside(open: bool) -> void:
	for k in inside:
		room.enabled[k] = open

# ---------------------------------------------------------------- the dressing table and its stool

## the dressing table's frame: back centre against the west wall's skirting, its front (+z) looking east
func _dressing_table() -> void:
	var xd := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.05, 0.0, 1.3))
	ospan(maple, xd, Vector3(-0.51, 0.785, 0.0), Vector3(0.51, 0.81, 0.43), 0.008)
	ospan(maple, xd, Vector3(-0.497, 0.772, 0.004), Vector3(0.497, 0.785, 0.418), 0.004)
	var leg := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.0175, 0.028), Vector2(0.0135, 0.04), Vector2(0.016, 0.06),
		Vector2(0.028, 0.64), Vector2(0.028, 0.772), Vector2(0.0, 0.772)])
	for c in [Vector3(-0.475, 0, 0.035), Vector3(0.475, 0, 0.035), Vector3(-0.475, 0, 0.385), Vector3(0.475, 0, 0.385)]:
		oturn(maple, xd, leg, c, 4, Basis(Vector3.UP, PI / 4.0))
	ospan(maple, xd, Vector3(-0.455, 0.652, 0.375), Vector3(0.455, 0.772, 0.395), 0.003)
	ospan(maple, xd, Vector3(-0.455, 0.652, 0.025), Vector3(0.455, 0.772, 0.045), 0.003)
	for sx in [-1.0, 1.0]:
		ospan(maple, xd, Vector3(sx * 0.462, 0.652, 0.05), Vector3(sx * 0.482, 0.772, 0.37), 0.003)
	for d in [[-0.44, -0.185], [-0.165, 0.165], [0.185, 0.44]]:
		var cx: float = (d[0] + d[1]) / 2.0
		drawer_front(xd, 0.662, 0.762, (d[1] - d[0]) / 2.0, 0.41, cx)
		knob(brass, xd, Vector3(cx, 0.712, 0.41))

## the stool, built where it stands under the table, then hung on the export's stool so it slides with it
func _stool() -> void:
	var n144 = room.nodes.get("n144")
	if not n144 is Node3D:
		return
	var c: Vector3 = n144.global_position
	var p := mover("dressing_stool", c, func():
		var xs := Transform3D(Basis.IDENTITY, c)
		ospan(maple, xs, Vector3(-0.15, 0.36, -0.15), Vector3(0.15, 0.415, 0.15), 0.006)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_leg(maple, xs, Vector3(sx * 0.125, 0.37, sz * 0.125), Vector3(sx * 0.14, 0.0, sz * 0.14), 0.017)
		for k in 4:
			var a := Vector3(0.13, 0.12, 0.13)
			var b := Vector3(0.13, 0.12, -0.13)
			var turn := Basis(Vector3.UP, PI / 2.0 * k)
			orod(maple, xs, turn * a, turn * b, 0.008, 8)
		osoft(_mat("n145", cloth_of("velour_velvet", Color("3f5a44"), 0.3)), xs, Vector3(0.0, 0.44, 0.0), Vector3(0.33, 0.055, 0.33), 0.022, 0.012)
		for k in 4:      # brass nails along the foot of the upholstery
			var turn := Basis(Vector3.UP, PI / 2.0 * k)
			for i in 9:
				var q := turn * Vector3(-0.16 + 0.04 * i, 0.417, 0.168)
				oturn(brass, xs, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.004, 0.0), Vector2(0.0, 0.003)]), q, 6, turn * Basis(Vector3.RIGHT, PI / 2.0))
	)
	p.reparent(n144, true)

# ---------------------------------------------------------------- the bed

## on the export's iron frame (head at z 0.33, foot at 2.33, x 3.13 to 4.07): a woven-wire base, mattress, coverlet,
## turned-down sheet, two pillows, the lavender throw over the foot
func _bed() -> void:
	var xbed := Transform3D(Basis.IDENTITY, Vector3(3.6, 0.0, 0.36))
	for i in 15:
		var z := 0.04 + 1.88 * i / 14.0
		orod(iron, xbed, Vector3(-0.44, 0.318, z), Vector3(0.44, 0.318, z), 0.003, 4)
	for sx in [-1.0, 1.0]:
		orod(iron, xbed, Vector3(sx * 0.44, 0.318, 0.0), Vector3(sx * 0.44, 0.318, 1.95), 0.005, 6)
	var mt := 0.52
	osoft(ticking_m, xbed, Vector3(0.0, mt - 0.095, 0.975), Vector3(0.88, 0.19, 1.93), 0.05, 0.006)
	drape(cloth_of("linen", Color("f2eee4"), 0.35), xbed, 0.92, 1.9, mt + 0.008, 0.2, 0.12, 4.0, 0.02, 0.4)
	drape(sheet_m, xbed, 0.94, 0.66, mt + 0.018, 0.21, 0.0, 3.0, 0.012, 0.34)
	drape(cloth_of("linen", Color("b4a0d4"), 0.3), xbed, 0.95, 1.86, mt + 0.028, 0.14, 0.06, 3.0, 0.016, 1.4)
	var pillow := cloth_of("linen", Color("faf6ee"), 0.4)
	osoft(pillow, xbed, Vector3(-0.2, mt + 0.085, 0.24), Vector3(0.4, 0.12, 0.3), 0.05, 0.03, 0.06)
	osoft(pillow, xbed, Vector3(0.2, mt + 0.085, 0.24), Vector3(0.4, 0.12, 0.3), 0.05, 0.03, -0.05)

# ---------------------------------------------------------------- the bookcase

## painted like the wardrobe, against the south wall between the bureau and the corner; the novels on its middle shelf
func _bookcase() -> void:
	var pm: Material = dress.painted if dress != null else oak
	upright[pm] = Kit.pbr("oak_upright", Color("76866c"), 0.7, 1.0, 0.0, 0.58)
	var cx := 3.43
	var xk := Transform3D(Basis(Vector3.UP, PI), Vector3(cx, 0.0, BZ))
	var hw := 0.69
	var d := 0.3
	ospan(pm, xk, Vector3(-hw, 0.0, 0.0), Vector3(hw, 1.52, 0.012), 0.0)
	for sx in [-1.0, 1.0]:
		ospan(pm, xk, Vector3(sx * hw, 0.0, 0.0), Vector3(sx * (hw - 0.022), 1.52, d), 0.004)
	ospan(pm, xk, Vector3(-hw + 0.022, 0.0, 0.012), Vector3(hw - 0.022, 0.085, d - 0.015), 0.004)      # the plinth
	ospan(pm, xk, Vector3(-hw + 0.022, 0.085, 0.012), Vector3(hw - 0.022, 0.105, d), 0.003)
	for y in [0.53, 1.0]:
		ospan(pm, xk, Vector3(-hw + 0.022, y - 0.022, 0.012), Vector3(hw - 0.022, y, d - 0.005), 0.003)
		ospan(pm, xk, Vector3(-hw + 0.022, y - 0.04, d - 0.02), Vector3(hw - 0.022, y - 0.022, d - 0.005), 0.002)
	ospan(pm, xk, Vector3(-hw - 0.012, 1.52, 0.0), Vector3(hw + 0.012, 1.55, d + 0.018), 0.008)
	ospan(pm, xk, Vector3(-hw - 0.03, 1.55, 0.0), Vector3(hw + 0.03, 1.59, d + 0.036), 0.012)      # the cornice
	books(xk, -hw + 0.03, hw - 0.03, 0.105, d - 0.012, 341, 0.3, 0.22)
	books(xk, -hw + 0.03, hw - 0.03, 0.53, d - 0.012, 342, 0.27, 0.2)
	block_rect(cx, BZ - d / 2.0, 2.0 * hw, d)
	# the novels, turned to stand along the middle shelf with their spines out (they were buried in the old box, by the
	# Great Stair's door): the export's row ran along z at x 3.9 from 2.68 to 3.98, its spines facing west
	var row = room.nodes.get("n182")
	if row is Node3D:
		var turn := Basis(Vector3.UP, -PI / 2.0)
		var was := Vector3(3.9, 0.0, 3.33)
		var to := Vector3(cx, 0.0, BZ - d + 0.02)
		row.global_transform = Transform3D(turn, to - turn * was) * row.global_transform
		# each novel was a box with a band: made a book (boards, spine, pages) in faded cloth, the band its label,
		# the export's boxes kept unseen to aim at
		var faded := [Color("e9e0cc"), Color("ecd8d2"), Color("dedae8"), Color("e6e2cc"), Color("dae2d6"), Color("eedcc0")]
		var kids: Array = row.get_children().filter(func(c): return c is MeshInstance3D and c.mesh != null)
		var k := 0
		for c in kids:
			var bb: AABB = c.global_transform * c.mesh.get_aabb()
			if bb.size.y < 0.1:
				continue
			var f := Transform3D(Basis(Vector3.UP, PI), Vector3(bb.get_center().x, bb.position.y, bb.get_center().z))
			book(f, bb.size.x, bb.size.y, bb.size.z, faded[k % faded.size()], false, 0)
			var i := kids.find(c)
			if i + 1 < kids.size():
				var b2: AABB = kids[i + 1].global_transform * kids[i + 1].mesh.get_aabb()
				if b2.size.y < 0.05:
					obox(kids[i + 1].get_active_material(0), f, Vector3(0.0, b2.get_center().y - bb.position.y, bb.size.z / 2.0 + 0.0012),
						Vector3(bb.size.x + 0.002, b2.size.y, 0.002), 0.0)
			k += 1
		for c in kids:
			c.visible = false
			c.set_meta("aim_hidden", true)
	var shelf_books = room.nodes.get("n223")      # the export's 115 box books on the old shelves: this bookcase has its own
	if shelf_books is Node3D:
		shelf_books.visible = false

func _process(delta: float) -> void:
	super._process(delta)
	_keep_shut()
	if steam == null or tray == null:
		return
	var at := tray.global_transform * pot_lid
	steam.d.visible = at.z > 0.58      # shut in its cubby the pot's steam stays in there; it rises once the pot is out
	var n = room.nodes.get(str(steam.id))
	if n is Node3D:
		var l: Vector3 = n.to_local(at)
		steam.u.base = [l.x, l.y, l.z]
