extends "res://scripts/hall_dress.gd"
## The Top Balcony, built properly (11 Dec 2026, the roof-audit pass). The library's highest gallery was the generated
## kit: flat orange walls, a solid wall behind its rail where the library should be, a red-and-green strip for a runner,
## two orange slabs for bookcases, a box ladder and a box chair, lamps of three cylinders. Now, in real pieces and the
## castle's photographed PBR:
##   floor      oak boards in random lengths, a moulded walnut nosing along the open side
##   the rail   a walnut balustrade (turned balusters, a moulded handrail, square newels with turned finials) open onto
##              the library itself: the real library (model/wings/library.glb, as glimpse.gd shows another room) set
##              below, its own top gallery where this one stands, so over the rail are its lower galleries, its floor
##              and its lamps, 9.6 m down
##   south      eight tall bookcases (hearth_dress.gd: carcass, pilasters, cornice, picture lamp) filled with books of
##              every size, a brass ladder rail along them and a rolling library ladder hooked on it
##   walls      oak dado panelling, limewash plaster, a stepped cornice; the north wall only where the Library door is
##   ceiling    limewash between oak beams, a deep lintel beam over the open side
##   the nook   a scanned armchair, a nightstand with an oil lamp, spectacles and a stack of books (Poly Haven, CC0)
##   lamps      three hanging iron lanterns on chains where the generated lamps hung (their lights are the room's own)
##   runner     a wool runner with knotted fringes
## `--nobalconydress` shows the generated room.
##
## 17 Dec 2026, Forest walked it and it was "quite bad in comparison to the others": filmed and audited (walk_film.gd,
## walk_audit.gd), the faults were
##   - the library below stood back to front. This balcony IS the library's own top gallery (the same 12 m, its small
##     door at the west end, its iron gate at the east, its spiral stair at x 11), but the library model's gallery
##     faces the other way: placed without a mirror, its copy of this gallery stood 9 m off across the void, wall stubs,
##     the gate's lintel and bars hanging in the air like windows, and its spiral stair stood over there with it
##   - a big double door "The Library" in a wall stub at the edge of the drop, where the stair down should be, its stone
##     frame jammed into the restricted gate's in the corner
##   - a stone-arched oak door in the middle of the bookcases, for a bookcase that is a door
##   - the walk grid was the web room's: stopping 0.35 m short of the rail, walking through the ladder, the armchair,
##     the nightstand and the book stack
## Now the library is mirrored into place (its gallery is this one: what of it stands here is put away, its stair with
## it), a new walnut and iron spiral stair goes down from the east end all 9.6 m to the library floor, the bookcase
## door is a bookcase with its red book, and the floor you walk is worked out here from the real pieces (floor_hook,
## as the Great Stair does): open(), floor_at(). You walk down the stair's first 24 treads (4.8 m, two turns) to the library's second gallery,
## where its own stair is; there the library takes you in (its door "top"). The treads below it are seen, not walked.

const Fine := preload("res://scripts/hearth_dress.gd")
const Glimpse := preload("res://scripts/glimpse.gd")
const RAIL_END := 10.5          # the gallery's rail runs from the west wall to here; then the head of the stair
const DOOR_TOP := 2.86
## the library in this room's metres: x as it is (its gallery's x -6..6 is our 0..12), y down to its floor, z mirrored
## (its gallery's back wall, z -1.4, is our bookcases' at 2.7, and its open edge, z 1.3, our rail)
const LIB_XF := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(6.0, -9.6, 1.3))
## the spiral stair: its newel's centre (the library's own stair stands here, x 4.93 z 2.38 in its metres), the radius of
## its treads, one tread every 30 degrees and 0.2 m down, starting at bearing 35 (bearings from +z, the gallery, toward
## +x, the east wall) and going round clockwise from above 48 times: 9.6 m, four turns, the library's floor
const C := Vector2(10.9, -1.1)
const R_OUT := 0.95
const R_COL := 0.1
const RISE := 0.2
const STEP := 30.0
const B0 := 35.0
const TREADS := 48
const B_LAND := -25.0       # the landing is the sector from here round to B0, and a strip along the gallery's edge
const STRIP := -0.32        # the strip's outer edge (z)
const WALK := 24            # treads you walk down: 4.8 m, to the library's second gallery, where its own stair lets you off
const BODY := 0.2           # how near you come to a rail, a wall or a piece of furniture (your eye's middle)
const CASE_FRONT := 2.34
const INKS := ["5a2a24", "2a3a52", "3a4a2a", "6a4a2a", "2a2a2a", "7a5a3a", "4a2a3a", "1e3a3a", "8a6a3a", "3a2418"]

var walnut: StandardMaterial3D
var wool: StandardMaterial3D
var below: Node3D
var _below_done := false
var book_xf := []
var book_ink := []
var solids := []            # [centre, half size, yaw] of what stands on the floor: you walk round them
var guards := []            # [a, b] rails and walls as lines on the floor
var landing := PackedVector2Array()
var gone_down := false
var ladder: Node3D
var _ladder_solid := 0
var _ladder_at := 0.0      # how far it has been rolled from where it was hung
var _after_castle := false

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--nobalconydress"):
		return
	L = 12.0
	W = 2.7
	H = 3.0
	rng.seed = 9127
	root = Node3D.new()
	root.name = "BalconyDress"
	room.add_child(root)
	hide_old(["n_floor", "n_ceiling", "n_wall_", "skirt_", "cornice_", "prop_bookcases", "prop_rail_", "prop_rolling_ladder",
		"prop_reading_chair", "prop_lamp_table", "prop_runner", "lampchain", "lampcup", "lampfoot", "glow_p"], [])
	base_materials()
	walnut = Kit.pbr("dark_wood", Color("8a6448"), 0.6, 0.8, 0.0, 0.62)
	wool = world(Kit.pbr("wool_rug", Color("b08870"), 1.2, 0.8, 0.0, 1.0))
	landing = PackedVector2Array([Vector2(RAIL_END, 0.0), Vector2(L, 0.0), Vector2(L, STRIP), _rim(B0, R_OUT), C,
		Vector2(C.x + (STRIP - C.y) * tan(deg_to_rad(B_LAND)), STRIP), Vector2(RAIL_END, STRIP)])
	_floor()
	_walls()
	_ceiling()
	_rail()
	_bookcases()
	flush()
	ladder = Node3D.new()      # its own piece, so it can roll
	root.add_child(ladder)
	_ladder()
	flush_into(ladder)
	for p in [Vector3(8.1, 2.3, 1.6), Vector3(5.9, 2.3, 0.9), Vector3(1.9, 2.3, 0.9)]:
		lantern(p.x, p.z, p.y, H)
	_runner()
	flush()
	_books()
	_nook()
	_stair()
	_below()
	_guards()
	room.set_meta("floor_hook", self)
	_bake_grid()
	print("library balcony: dressed, %d books" % book_xf.size())

func _process(_dt: float) -> void:
	if not _after_castle:
		_after_castle = true
		_castle_doors()
	if below != null and not _below_done and below.ready_():
		_below_done = true
		_clear_below()
	var me = room.player
	if me != null and not gone_down and me.floor_y < -RISE * (WALK - 0.6):
		gone_down = true      # off the stair onto the library's second gallery, by its own stair (its door "top")
		print("library balcony: down the stair, into the library")
		room.go("library")

## the castle's doors are hung after this dress (Castle.enter): the two that this room shows as something else are put
## away. "The Library" is the stair itself; "A bookcase that is a door" is the bookcase with the red book. Their things
## (the prompt, the way through) are kept.
func _castle_doors() -> void:
	for nm in ["door The Library", "door A bookcase that is a door"]:
		var d := room.get_node_or_null(nm)
		if d != null:
			d.visible = false
			d.set_meta("aim_hidden", true)

# ---------------------------------------------------------------- floor and rail

func _floor() -> void:
	var z := 0.0
	while z < W - 0.01:
		var cw := minf(0.14, W - z)
		var x := -rng.randf_range(0.0, 1.2)
		while x < L:
			var len_ := rng.randf_range(1.2, 2.6)
			var a := maxf(x, 0.0)
			var b := minf(x + len_, L)
			if b - a > 0.05:
				add(boards, block_mesh(Vector3(b - a - 0.004, 0.024, cw - 0.004), 0.003), Transform3D(Basis.IDENTITY, Vector3((a + b) / 2.0, -0.012 + rng.randf_range(-0.0015, 0.0015), z + cw / 2.0)))
			x += len_
		z += cw
	# a dark underlay, so the seams between the boards (4 mm) show a board's dark underside, not the soffit 0.45 m down
	box(oak_dark, Vector3(L, 0.02, W), Vector3(L / 2.0, -0.034, W / 2.0), 0.0)
	# the gallery's edge over the library: a deep walnut fascia and a rounded nosing; past the rail's end the landing
	# lies on it, so there the fascia is only below the landing
	box(walnut, Vector3(RAIL_END + 0.3, 0.42, 0.08), Vector3((RAIL_END - 0.3) / 2.0, -0.21, -0.04), 0.008)
	rod(walnut, Vector3(-0.3, -0.012, -0.04), Vector3(RAIL_END, -0.012, -0.04), 0.022, 10)
	span(walnut, Vector3(RAIL_END, -0.43, -0.08), Vector3(L + 0.25, -0.25, 0.0), 0.008)
	box(walnut, Vector3(L + 0.55, 0.05, 0.11), Vector3((L - 0.3) / 2.0 + 0.125, -0.43, -0.03), 0.01)
	# under the gallery: its own panelled soffit, so the gap over the rail never shows the sky
	box(oak_dark, Vector3(L + 0.55, 0.04, W + 0.1), Vector3((L - 0.3) / 2.0 + 0.125, -0.47, W / 2.0), 0.0)
	_landing()

func _baluster() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.0), Vector2(0.028, 0.05), Vector2(0.02, 0.07), Vector2(0.024, 0.16),
		Vector2(0.036, 0.3), Vector2(0.03, 0.42), Vector2(0.016, 0.52), Vector2(0.016, 0.6), Vector2(0.026, 0.64), Vector2(0.018, 0.68),
		Vector2(0.018, 0.74), Vector2(0.026, 0.78), Vector2(0.026, 0.82), Vector2(0.0, 0.82)])

func _rail() -> void:
	# the gallery's rail to the stair head, then round the head's west side and along the landing's edge to the newel
	var corner := Vector2(RAIL_END, STRIP + 0.06)
	var col := C + Vector2(sin(deg_to_rad(B_LAND)), cos(deg_to_rad(B_LAND))) * (R_COL + 0.05)
	var end_ := landing[5] + (col - landing[5]).normalized() * 0.04
	rail_run(Vector2(0.0, 0.08), Vector2(RAIL_END, 0.08), [0.07, 3.5, 7.0], true)
	rail_run(Vector2(RAIL_END, 0.08), corner, [], false)
	rail_run(corner, col, [], false)
	guards.append([Vector2(0.0, 0.08), Vector2(RAIL_END, 0.08)])
	guards.append([Vector2(RAIL_END, 0.08), corner])
	guards.append([corner, col])
	# east of the stair's head: from its top newel to the wall, over the void beside the stair
	var top := _rim(B0, R_OUT + 0.025)
	rail_run(top, Vector2(L, top.y), [], false)
	guards.append([top, Vector2(L, top.y)])

## a walnut balustrade from a to b (on the floor at y 0): bottom rail, turned balusters, a moulded handrail on a
## sub-rail, square newels with turned finials at `a` (if newel_a), at b and at the `posts` (distances from a)
func rail_run(a: Vector2, b: Vector2, posts: Array, newel_a: bool) -> void:
	var d := b - a
	var len_ := d.length()
	if len_ < 0.05:
		return
	var dir := d / len_
	var yaw := atan2(-dir.y, dir.x)
	var mid := (a + b) / 2.0
	var bal := _baluster()
	box(walnut, Vector3(len_, 0.08, 0.1), Vector3(mid.x, 0.04, mid.y), 0.008, yaw)      # the bottom rail
	var n := maxi(1, int(len_ / 0.13))
	var at := posts.duplicate()
	if newel_a:
		at.append(0.0)
	at.append(len_)
	for k in n:
		var t_ := (k + 0.5) * len_ / n
		var near_ := false
		for p in at:
			near_ = near_ or absf(t_ - float(p)) < 0.11
		if near_:
			continue      # a newel stands there
		var p2 := a + dir * t_
		turned(walnut, bal, Vector3(p2.x, 0.08, p2.y), 12)
	box(walnut, Vector3(len_, 0.05, 0.08), Vector3(mid.x, 0.925, mid.y), 0.006, yaw)
	box(walnut, Vector3(len_, 0.045, 0.13), Vector3(mid.x, 0.97, mid.y), 0.01, yaw)
	rod(walnut, Vector3(a.x, 0.992, a.y), Vector3(b.x, 0.992, b.y), 0.04, 14)
	for p in at:
		var q := a + dir * clampf(float(p), 0.065, len_ - 0.065)
		newel(Vector3(q.x, 0.0, q.y), 1.02, yaw)

func newel(at: Vector3, tall: float, yaw := 0.0) -> void:
	if absf(at.y) < 0.01:      # one on this floor: walked round
		solids.append([Vector2(at.x, at.z), Vector2(0.085, 0.085), yaw])
	box(walnut, Vector3(0.13, tall, 0.13), at + Vector3(0, tall / 2.0, 0), 0.008, yaw)
	box(walnut, Vector3(0.17, 0.05, 0.17), at + Vector3(0, 0.025, 0), 0.01, yaw)
	box(walnut, Vector3(0.17, 0.04, 0.17), at + Vector3(0, tall + 0.02, 0), 0.01, yaw)
	turned(walnut, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.02), Vector2(0.03, 0.04), Vector2(0.045, 0.09),
		Vector2(0.03, 0.13), Vector2(0.012, 0.15), Vector2(0.02, 0.17), Vector2(0.0, 0.19)]), at + Vector3(0, tall + 0.04, 0), 16)

# ---------------------------------------------------------------- walls, cornice, ceiling

func _walls() -> void:
	# [wall, u from, u to, door holes [[u0, u1, top]]]
	# the east wall comes out past the gallery's edge to take the stair head's rail (its end on the landing's strip)
	var plan := [["w", 0.0, W, [[0.24, 2.16]]], ["e", STRIP - 0.06, W, [[0.39, 2.31]]], ["s", 0.0, L, []]]
	for e in plan:
		var wall: String = e[0]
		var f := frame(wall)
		var u0: float = e[1]
		var u1: float = e[2]
		var holes: Array = e[3]
		# the wall itself, 0.25 thick behind its face, round its doors
		var cuts := [u0]
		for h in holes:
			cuts.append(h[0])
			cuts.append(h[1])
		cuts.append(u1)
		for i in range(0, cuts.size(), 2):
			if cuts[i + 1] - cuts[i] > 0.01:
				wspan(plaster, f, Vector3(cuts[i], 0.0, -0.25), Vector3(cuts[i + 1], H, 0.0), 0.0)
		for h in holes:
			wspan(plaster, f, Vector3(h[0], DOOR_TOP, -0.25), Vector3(h[1], H, 0.0), 0.0)
		if wall == "s":
			continue      # behind the bookcases
		for i in range(0, cuts.size(), 2):
			if cuts[i + 1] - cuts[i] > 0.2:
				panelled(wall, cuts[i] + 0.02, cuts[i + 1] - 0.02, 1.0)
		# the cornice, stepping out in three mouldings, along the whole wall and over its doors
		wspan(oak_dark, f, Vector3(u0, H - 0.2, 0.0), Vector3(u1, H - 0.12, 0.03), 0.004)
		wspan(oak_dark, f, Vector3(u0, H - 0.12, 0.0), Vector3(u1, H - 0.06, 0.07), 0.008)
		wspan(oak_dark, f, Vector3(u0, H - 0.06, 0.0), Vector3(u1, H, 0.11), 0.01)
	var fs := frame("s")
	wspan(oak_dark, fs, Vector3(0.0, H - 0.12, 0.0), Vector3(L, H, 0.08), 0.008)      # the south wall's cornice above the cases
	# the east wall's end, out over the library: cased in walnut, on the landing's slab
	var e0 := STRIP - 0.06
	span(walnut, Vector3(L - 0.01, -0.25, e0 - 0.02), Vector3(L + 0.27, H - 0.2, e0 + 0.04), 0.008)
	span(walnut, Vector3(L - 0.03, -0.43, e0 - 0.04), Vector3(L + 0.29, -0.25, -0.08), 0.008)
	guards.append([Vector2(L, e0), Vector2(L, W)])
	guards.append([Vector2(0.0, 0.0), Vector2(0.0, W)])

func _ceiling() -> void:
	box(plaster_open, Vector3(L + 0.2, 0.08, W + 0.3), Vector3(L / 2.0, H + 0.04, W / 2.0 - 0.15), 0.0)
	var k := 0
	var x := 0.75
	while x < L - 0.3:
		box(oak_beam, Vector3(0.16, 0.18, W + 0.1), Vector3(x, H - 0.09, W / 2.0), 0.01)
		x += 1.5
		k += 1
	# the deep lintel over the open side, and its moulded underside
	box(oak_beam, Vector3(L + 0.25, 0.34, 0.26), Vector3(L / 2.0, H - 0.17, -0.06), 0.012)
	box(oak_dark, Vector3(L + 0.25, 0.04, 0.32), Vector3(L / 2.0, H - 0.36, -0.06), 0.01)
	# a beam from the lintel out over the stair, where its newel's head is fixed
	span(oak_beam, Vector3(C.x - 0.13, H - 0.34, C.y - 0.12), Vector3(C.x + 0.13, H, -0.18), 0.012)

# ---------------------------------------------------------------- bookcases and the ladder

func _bookcases() -> void:
	# eleven cases in one run from the west wall nearly to the east; the sixth, behind the red book, is the door
	var lit := 0
	for k in 11:
		var xc := 0.2 + Fine.CASE_W / 2.0 + k * Fine.CASE_W
		var secret := k == 5
		var t := Transform3D(Basis.IDENTITY, Vector3(xc, 0.0, -0.012 if secret else 0.0))      # the door stands a hair proud
		var made: Dictionary = Fine.bookcase(root, t, W - 0.02)
		var shelves: Array = made.shelves
		if secret:
			shelves = shelves.duplicate(true)
			var s: Array = shelves[3]
			s[2] = float(s[2]) - 0.09      # room at the shelf's end for the red book
			_red_book(t, made.shelves[3])
			_hinges(xc)
		Fine.fill(made.node, t, shelves, INKS, book_xf, book_ink, 31 + int(xc * 7.0))
		for l in made.node.find_children("*", "SpotLight3D", true, false):
			l.shadow_enabled = lit < 2 and xc > 7.0      # two of the eleven picture lamps throw shadows: enough
			l.light_energy = 1.1
			lit += 1
	# the ladder's brass rail along the cases, on brackets
	var x1 := 0.2 + 11.0 * Fine.CASE_W
	rod(brass, Vector3(0.2, 1.96, W - 0.42), Vector3(x1, 1.96, W - 0.42), 0.012, 10)
	var b := 0.45
	while b < x1:
		rod(brass, Vector3(b, 1.96, W - 0.42), Vector3(b, 1.96, W - 0.34), 0.008, 8)
		b += 1.06
	for e in [0.2, x1]:
		turned(brass, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.02, -0.02), Vector2(0.02, 0.02), Vector2(0.0, 0.02)]), Vector3(e, 1.96, W - 0.42), 12,
			Basis(Vector3.BACK, PI / 2.0))
	solids.append([Vector2(6.0, (CASE_FRONT + W) / 2.0), Vector2(6.0, (W - CASE_FRONT) / 2.0), 0.0])

## the red book that is not a book: a red morocco binding with gilt bands, pulled a finger's width out of the row
func _red_book(t: Transform3D, shelf: Array) -> void:
	var y: float = shelf[0]
	var x: float = shelf[2]
	var zb: float = shelf[3]
	var tall := 0.27
	var w := 0.055
	var deep := 0.21
	book_xf.append(t * Transform3D(Basis.from_scale(Vector3(w, tall, deep)), Vector3(x - 0.012 - w / 2.0, y + tall / 2.0, zb - deep / 2.0 - 0.045)))
	book_ink.append(Color("8c1616"))

## the bookcase door's two brass butt hinges on its west stile, and the dark hairline where it meets its neighbours
func _hinges(xc: float) -> void:
	var x0 := xc - Fine.CASE_W / 2.0
	for y in [0.35, 1.75]:
		box(brass, Vector3(0.026, 0.11, 0.02), Vector3(x0 + 0.004, y, CASE_FRONT - 0.03), 0.003)
		rod(brass, Vector3(x0 + 0.004, y - 0.06, CASE_FRONT - 0.045), Vector3(x0 + 0.004, y + 0.06, CASE_FRONT - 0.045), 0.007, 10)
	var shade := Kit.flat(Color(0.04, 0.03, 0.025), 0.9)
	for x in [x0, xc + Fine.CASE_W / 2.0]:
		span(shade, Vector3(x - 0.003, 0.11, CASE_FRONT - 0.002), Vector3(x + 0.003, Fine.CASE_H - 0.02, W - 0.03), 0.0)

func _books() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Fine.book_mesh()
	mm.instance_count = book_xf.size()
	for i in book_xf.size():
		mm.set_instance_transform(i, book_xf[i])
		mm.set_instance_color(i, book_ink[i])
	var n := MultiMeshInstance3D.new()
	n.name = "Books"
	n.multimesh = mm
	root.add_child(n)

func _ladder() -> void:
	# a library ladder hooked on the rail at x 3.75, its feet on brass wheels 0.55 out from the cases
	var x := 3.75
	var top := Vector3(0, 1.96, W - 0.42)
	var foot := Vector3(0, 0.05, W - 0.98)
	for s in [-1.0, 1.0]:
		var a := foot + Vector3(x + s * 0.22, 0.0, 0.0)
		var b := top + Vector3(x + s * 0.22, -0.06, -0.03)
		beam(oak, a, b, 0.05, 0.006, 0.07)
		# the hook over the rail, and the wheel at the foot
		rod(brass, b, b + Vector3(0, 0.06, 0.05), 0.008, 8)
		rod(brass, b + Vector3(0, 0.06, 0.05), b + Vector3(0, 0.0, 0.09), 0.008, 8)
		ring(brass, a + Vector3(0, -0.005, 0), 0.04, 0.012, Basis(Vector3.FORWARD, PI / 2.0), 16)
	var steps := 7
	for k in steps:
		var f := (k + 0.7) / (steps + 0.4)
		var p := foot.lerp(top + Vector3(0, -0.06, -0.03), f) + Vector3(x, 0, 0)
		box(oak, Vector3(0.44, 0.028, 0.1), p, 0.004)
	_ladder_solid = solids.size()
	solids.append([Vector2(x, (foot.z + CASE_FRONT) / 2.0 - 0.02), Vector2(0.27, (CASE_FRONT - foot.z) / 2.0 + 0.03), 0.0])

## "roll the ladder along the rail": off down the cases, and back the next time, rumbling on its brass wheels
func used(_i: int, step: Dictionary) -> void:
	if str(step.label) != "roll the ladder along the rail" or ladder == null:
		return
	_ladder_at = 1.3 if _ladder_at == 0.0 else 0.0
	room.create_tween().tween_property(ladder, "position:x", _ladder_at, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	room.sfx("foley/drawer_open", 0, -8.0, 0.5)
	solids[_ladder_solid][0].x = 3.75 + _ladder_at
	_bake_grid()

# ---------------------------------------------------------------- the reading nook, the runner

func _prop(file: String, at: Vector3, yaw: float, scale_ := 1.0) -> Node3D:
	var ps: PackedScene = load("res://model/polish/props/%s.glb" % file)
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale_
	root.add_child(n)
	return n

## the box a prop's meshes fill, in its own frame
func _own_box(n: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	return bb

## a prop stands where it is: its footprint (its own box, turned with it) is kept off the floor you walk
func _solid(n: Node3D) -> void:
	if n == null:
		return
	var bb := _own_box(n)
	var c := n.transform * bb.get_center()
	solids.append([Vector2(c.x, c.z), Vector2(bb.size.x, bb.size.z) * n.scale.x / 2.0, n.rotation.y])

## The nook: the armchair with its back to the cases, turned a little toward the rail and the lamplight below; the
## nightstand at its elbow with the oil lamp and spectacles; a stack of books on the floor by its other arm. Each set
## so its own box stands clear of the cases' front (the chair stood into the walkway and through the stand's corner).
func _nook() -> void:
	var chair := _prop("armchair_01", Vector3(8.75, 0.0, 1.9), PI + 0.45)
	if chair != null:
		_settle(chair, 0.05)
	_solid(chair)
	var stand := _prop("classicnightstand_01", Vector3(7.7, 0.0, 2.08), PI)
	var top := 0.62
	if stand != null:
		_settle(stand, 0.03)
		top = _own_box(stand).end.y
	_solid(stand)
	var sp: Vector3 = stand.position if stand != null else Vector3(7.7, 0.0, 2.08)
	_prop("oil_lamp_vintage", Vector3(sp.x - 0.07, top, sp.z + 0.02), 0.4)
	_prop("round_spectacles", Vector3(sp.x + 0.13, top, sp.z - 0.05), 1.1)      # on the stand, not over its front edge
	var books := _prop("book_stack", Vector3(9.6, 0.0, 2.12), 0.3)
	if books != null:
		_settle(books, 0.03)
	_solid(books)
	var l := OmniLight3D.new()      # the oil lamp's own warm pool
	l.light_color = Color(1.0, 0.68, 0.36)
	l.light_energy = 0.6
	l.omni_range = 2.6
	l.position = Vector3(sp.x - 0.07, top + 0.28, sp.z + 0.02)
	root.add_child(l)

## move a prop toward the room (-z) until its turned box stands `gap` clear of the bookcases' front
func _settle(n: Node3D, gap: float) -> void:
	var bb := _own_box(n)
	var deepest := -INF
	for i in 8:
		var corner := n.transform * bb.get_endpoint(i)
		deepest = maxf(deepest, corner.z)
	if deepest > CASE_FRONT - gap:
		n.position.z -= deepest - (CASE_FRONT - gap)

func _runner() -> void:
	var x0 := 0.5
	var x1 := 11.5
	box(wool, Vector3(x1 - x0, 0.01, 0.86), Vector3((x0 + x1) / 2.0, 0.005, 1.3), 0.002)
	for x in [x0, x1]:
		var out := -1.0 if x == x0 else 1.0
		var zz := 0.9
		while zz < 1.71:
			rod(wool, Vector3(x, 0.006, zz), Vector3(x + out * 0.07, 0.004, zz + rng.randf_range(-0.006, 0.006)), 0.004, 4)
			zz += 0.022

# ---------------------------------------------------------------- the stair head and the spiral stair

## the point at bearing b (degrees from +z toward +x) and radius r round the stair's newel
func _rim(b: float, r: float) -> Vector2:
	return C + Vector2(sin(deg_to_rad(b)), cos(deg_to_rad(b))) * r

func _p(b: float, r: float, y: float) -> Vector3:
	var q := _rim(b, r)
	return Vector3(q.x, y, q.y)

## the nosing line: where the treads' front edges lie, at bearing b (b0 at the landing, going down clockwise)
func _line(b: float) -> float:
	return -RISE * (b - B0) / STEP

## The landing: the gallery's floor carried out over the stair's head (a strip along the edge, and the sector of the
## stair from bearing -25 round to 35, which the stair passes 2.2 m under on its next turn). Oak boards on a walnut slab.
func _landing() -> void:
	var outline := PackedVector2Array()
	for q in landing:
		outline.append(q)
	var flat := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))      # the outline's x, y are the room's x, z; depth goes down
	add(boards, _plate(outline, 0.024), Transform3D(flat, Vector3(0, 0.0, 0)))
	add(walnut, _plate(outline, 0.226), Transform3D(flat, Vector3(0, -0.024, 0)))
	# a rounded nosing along its edge over the first tread, and along the strip's edge east of the stair
	var a := _rim(B0, R_OUT)
	rod(walnut, Vector3(C.x, -0.014, C.y), Vector3(a.x, -0.014, a.y), 0.018, 10)
	rod(walnut, Vector3(a.x, -0.014, STRIP), Vector3(L, -0.014, STRIP), 0.018, 10)

func _stair() -> void:
	var iron_dark := Kit.pbr("cast_iron", Color("8a8580"), 0.4, 0.9, 0.3, 0.55)
	var tread_m := walnut
	var b_end := B0 + STEP * TREADS
	# the treads: walnut wedges from the newel to the string, each 30 degrees and a 3 degree nosing over the next
	for k in range(1, TREADS):
		var y := -RISE * k
		var a0 := B0 + STEP * (k - 1)
		var a1 := B0 + STEP * k + 3.0
		add(tread_m, _sector(R_COL - 0.005, R_OUT + 0.01, a0, a1, y - 0.045, y, 6), Transform3D.IDENTITY)
		rod(walnut, _p(a1 - 1.5, R_COL + 0.02, y - 0.02), _p(a1 - 1.5, R_OUT + 0.005, y - 0.02), 0.022, 8)      # the rounded nosing
		# the riser under the nosing, down to the next tread
		var ra := _p(B0 + STEP * k, R_COL, 0.0)
		var rb := _p(B0 + STEP * k, R_OUT, 0.0)
		beam(walnut, Vector3(ra.x, y - 0.045 - (RISE - 0.045) / 2.0, ra.z), Vector3(rb.x, y - 0.045 - (RISE - 0.045) / 2.0, rb.z), 0.018, 0.002, RISE - 0.045)
		# its iron collar on the newel, and its two balusters on the string
		ring(iron_dark, Vector3(C.x, y - 0.03, C.y), R_COL + 0.008, 0.012, Basis.IDENTITY, 20)
		for f: float in [0.3, 0.75]:
			var bb := a0 + STEP * f
			var foot := _p(bb, R_OUT + 0.025, _line(bb) + 0.05)
			var head := _p(bb, R_OUT + 0.025, _line(bb) + 0.88)
			rod(iron_dark, foot, head, 0.0085, 6)
			turned(iron_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.016, 0.02), Vector2(0.009, 0.04), Vector2(0.0, 0.045)]), foot, 8)
			ring(iron_dark, foot + Vector3(0, 0.36, 0), 0.012, 0.006, Basis.IDENTITY, 10)
	# the newel: a cast iron column from the library's floor to the beam over the stair's head, turned at foot and head
	rod(iron_dark, Vector3(C.x, -9.6, C.y), Vector3(C.x, H - 0.34, C.y), R_COL, 20)
	turned(iron_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.2, 0.06), Vector2(0.16, 0.09), Vector2(0.14, 0.18),
		Vector2(0.11, 0.22), Vector2(0.0, 0.22)]), Vector3(C.x, -9.6, C.y), 20)
	for y in [1.05, H - 0.42]:
		turned(iron_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.125, 0.0), Vector2(0.14, 0.02), Vector2(0.14, 0.04), Vector2(0.115, 0.06),
			Vector2(0.125, 0.08), Vector2(0.0, 0.08)]), Vector3(C.x, y, C.y), 20)
	# the string: a walnut band round the outside of the treads, from the head's newel to the library's floor
	add(walnut, _helix_band(R_OUT, R_OUT + 0.05, -0.34, 0.05, B0, b_end - STEP * 0.5, TREADS * 6), Transform3D.IDENTITY)
	# the handrail: a round walnut rail over the balusters, the same pitch as the nosings
	add(walnut, _helix_tube(R_OUT + 0.025, 0.9, 0.03, B0, b_end - STEP * 0.5, TREADS * 6, 10), Transform3D.IDENTITY)
	# a square walnut newel at the head, by the landing's nosing, and one at the foot on the library's floor
	var top := _rim(B0, R_OUT + 0.025)
	box(walnut, Vector3(0.12, 0.34, 0.12), Vector3(top.x, -0.17, top.y), 0.006)      # under the floor: the string's head
	newel(Vector3(top.x, 0.0, top.y), 1.02)
	var foot_b := b_end - STEP * 0.5
	var foot := _rim(foot_b, R_OUT + 0.025)
	newel(Vector3(foot.x, _line(foot_b) - 0.05, foot.y), 0.95)
	# a lantern on its chain from the lintel over the stair's head, its light down the well too
	var lamp_at := Vector3(11.25, 2.3, -0.12)
	lantern(lamp_at.x, lamp_at.z, lamp_at.y, H - 0.36)
	var l := OmniLight3D.new()
	l.name = "StairLantern"
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.omni_attenuation = 1.4
	l.shadow_enabled = true
	l.light_cull_mask = 1 | Glimpse.LAYER
	l.position = lamp_at + Vector3(0, -0.2, 0)
	root.add_child(l)
	# lit by the room's lamps at its head and by the library's lights down the well: the stair's meshes are drawn on both
	# layers (only the stair's: what was flushed before it stays on the room's own)
	var before := root.get_child_count()
	flush()
	for i in range(before, root.get_child_count()):
		var mi := root.get_child(i)
		if mi is MeshInstance3D:
			mi.layers = 1 | Glimpse.LAYER

## an annular sector slab: radius r0..r1, bearings a0..a1 (degrees), from y0 up to y1, `n` facets round
func _sector(r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var b0 := lerpf(a0, a1, float(i) / n)
		var b1 := lerpf(a0, a1, float(i + 1) / n)
		var i0 := _p(b0, r0, 0.0)
		var o0 := _p(b0, r1, 0.0)
		var i1 := _p(b1, r0, 0.0)
		var o1 := _p(b1, r1, 0.0)
		var up := Vector3(0, y1, 0)
		var dn := Vector3(0, y0, 0)
		_quad(st, i0 + up, o0 + up, o1 + up, i1 + up, Vector3.UP)
		_quad(st, i0 + dn, i1 + dn, o1 + dn, o0 + dn, Vector3.DOWN)
		var bm := deg_to_rad((b0 + b1) / 2.0)
		var out := Vector3(sin(bm), 0, cos(bm))
		_quad(st, o0 + dn, o1 + dn, o1 + up, o0 + up, out)
		_quad(st, i0 + dn, i0 + up, i1 + up, i1 + dn, -out)
	for e in [[a0, -1.0], [a1, 1.0]]:
		var b: float = e[0]
		var side := Vector3(cos(deg_to_rad(b)), 0, -sin(deg_to_rad(b))) * float(e[1])      # along the bearing's turn
		_quad(st, _p(b, r0, y0), _p(b, r1, y0), _p(b, r1, y1), _p(b, r0, y1), side)
	return st.commit()

## one flat quad with its face toward `n` (Godot's front faces wind clockwise seen from the front)
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for tri in [[a, b, c], [a, c, d]]:
		var g: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
		var order: Array = tri if g.dot(n) < 0.0 else [tri[0], tri[2], tri[1]]
		for v in order:
			st.set_normal(n)
			st.add_vertex(v)

## a band of rectangular section (radius r0..r1, heights lo..hi over the nosing line) wound from bearing b0 to b1
func _helix_band(r0: float, r1: float, lo: float, hi: float, b0: float, b1: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var ba := lerpf(b0, b1, float(i) / n)
		var bb := lerpf(b0, b1, float(i + 1) / n)
		var ya := _line(ba)
		var yb := _line(bb)
		var oa := Vector3(sin(deg_to_rad(ba)), 0, cos(deg_to_rad(ba)))
		var ob := Vector3(sin(deg_to_rad(bb)), 0, cos(deg_to_rad(bb)))
		var om := (oa + ob).normalized()
		_quad(st, _p(ba, r1, ya + lo), _p(bb, r1, yb + lo), _p(bb, r1, yb + hi), _p(ba, r1, ya + hi), om)
		_quad(st, _p(ba, r0, ya + lo), _p(ba, r0, ya + hi), _p(bb, r0, yb + hi), _p(bb, r0, yb + lo), -om)
		_quad(st, _p(ba, r0, ya + hi), _p(ba, r1, ya + hi), _p(bb, r1, yb + hi), _p(bb, r0, yb + hi), Vector3.UP)
		_quad(st, _p(ba, r0, ya + lo), _p(bb, r0, yb + lo), _p(bb, r1, yb + lo), _p(ba, r1, ya + lo), Vector3.DOWN)
	for e in [[b0, -1.0], [b1, 1.0]]:
		var b: float = e[0]
		var y := _line(b)
		var side := Vector3(cos(deg_to_rad(b)), -RISE / STEP * 57.3 * 0.0, -sin(deg_to_rad(b))) * float(e[1])
		_quad(st, _p(b, r0, y + lo), _p(b, r1, y + lo), _p(b, r1, y + hi), _p(b, r0, y + hi), side)
	return st.commit()

## a round tube of radius `tube` at radius r, `hi` over the nosing line, wound from b0 to b1, with round end caps
func _helix_tube(r: float, hi: float, tube: float, b0: float, b1: float, n: int, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in n + 1:
		var b := lerpf(b0, b1, float(i) / n)
		var c := _p(b, r, _line(b) + hi)
		var ahead := _p(b + 0.5, r, _line(b + 0.5) + hi) - _p(b - 0.5, r, _line(b - 0.5) + hi)
		var t_ := ahead.normalized()
		var out := Vector3(sin(deg_to_rad(b)), 0, cos(deg_to_rad(b)))
		var up := t_.cross(out).normalized()
		if up.y < 0.0:
			up = -up
		var side := up.cross(t_).normalized()
		var ring_ := []
		for k in sides:
			var a := TAU * k / sides
			var nrm := (side * cos(a) + up * sin(a)).normalized()
			ring_.append([c + nrm * tube, nrm])
		rings.append(ring_)
	for i in n:
		for k in sides:
			var k2 := (k + 1) % sides
			var a: Array = rings[i][k]
			var b: Array = rings[i][k2]
			var c: Array = rings[i + 1][k2]
			var d: Array = rings[i + 1][k]
			for tri in [[a, b, c], [a, c, d]]:
				var g: Vector3 = (tri[1][0] - tri[0][0]).cross(tri[2][0] - tri[0][0])
				var nsum: Vector3 = tri[0][1] + tri[1][1] + tri[2][1]
				var order: Array = tri if g.dot(nsum) < 0.0 else [tri[0], tri[2], tri[1]]
				for v in order:
					st.set_normal(v[1])
					st.add_vertex(v[0])
	for e in [0, n]:      # the ends, closed with a flat disc
		var cen := Vector3.ZERO
		for v in rings[e]:
			cen += v[0]
		cen /= sides
		var nrm: Vector3 = (cen - (rings[1][0][0] if e == 0 else rings[n - 1][0][0])).normalized()
		for k in sides:
			var tri := [cen, rings[e][k][0], rings[e][(k + 1) % sides][0]]
			var g: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
			var order: Array = tri if g.dot(nrm) < 0.0 else [tri[0], tri[2], tri[1]]
			for v in order:
				st.set_normal(nrm)
				st.add_vertex(v)
	return st.commit()

# ---------------------------------------------------------------- the floor you walk (wing_walk.gd floor_hook)

func _guards() -> void:
	guards.append([Vector2(0.0, CASE_FRONT - 0.03), Vector2(L, CASE_FRONT - 0.03)])      # the bookcases' front, their pilasters
	# the doors' leaves, rings and stone surrounds stand out of the west and east walls
	guards.append([Vector2(0.06, 0.4), Vector2(0.06, 2.6)])
	guards.append([Vector2(L - 0.06, 0.25), Vector2(L - 0.06, 2.45)])

func _bearing(p: Vector2) -> float:
	var d := p - C
	return fposmod(rad_to_deg(atan2(d.x, d.y)) - B0, 360.0) + B0      # B0 .. B0 + 360: the first pass

func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t_ := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return p.distance_to(a + ab * t_)

## Every floor you may stand on at p: the gallery's or the landing's (0), and the stair's, once for every pass it makes
## over p (a spiral passes over itself, 2.4 m apart). Where you stand picks which: the nearest to your floor now
## (floor_height). The rails, walls, cases and furniture of the gallery's level keep you a body's width off (and the
## stair's first two treads, beside the landing's rail); the stair itself keeps you off its newel and inside its string.
func floors_at(p: Vector2) -> Array:
	var cands := []
	if (p.x >= 0.0 and p.x <= L and p.y >= 0.0 and p.y <= W) or Geometry2D.is_point_in_polygon(p, landing):
		cands.append(0.0)
	var d := p.distance_to(C)
	if d <= R_OUT - 0.2:
		var b0 := _bearing(p)
		var n := 0
		while b0 + 360.0 * n <= B0 + STEP * WALK + 0.001:
			var bt := b0 + 360.0 * n
			if bt > B0:
				cands.append(-RISE * maxf(0.0, ceilf((bt - B0 - 3.0) / STEP)))      # each tread's nosing runs 3 degrees over the next
			n += 1
	var out := []
	for h: float in cands:
		if d < R_COL + BODY:
			continue
		if h > -0.45 and _blocked_up_here(p):
			continue
		out.append(h)
	return out

func _blocked_up_here(p: Vector2) -> bool:
	for g in guards:      # a rail's or a wall's line: its handrail stands 7 cm either side
		if _seg_dist(p, g[0], g[1]) < BODY + 0.07:
			return true
	for s in solids:
		var d: Vector2 = (p - s[0]).rotated(s[2])
		var h: Vector2 = s[1]
		if absf(d.x) < h.x + BODY - 0.02 and absf(d.y) < h.y + BODY - 0.02:
			return true
	return false

func walkable(p: Vector2) -> bool:
	return not floors_at(p).is_empty()

## the room's saved walk grid is made to agree with this floor where it reaches (the gallery itself), for what reads the grid
## and not the hook: the castle's people, the things to find, the room checks
func _bake_grid() -> void:
	var g: Dictionary = room.data.grid
	var nx := int(g.nx)
	var cells := PackedByteArray()
	cells.resize(nx * int(g.nz))
	for j in int(g.nz):
		for i in nx:
			cells[j * nx + i] = 49 if walkable(Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell)) else 48
	g.levels[0].cells = cells.get_string_from_utf8()

func floor_height(p: Vector2) -> float:
	var me = room.player
	var now: float = me.floor_y if me != null else 0.0
	var best := 0.0
	var gap := INF
	for h: float in floors_at(p):
		if absf(h - now) < gap:
			gap = absf(h - now)
			best = h
	return best

func open(x: float, z: float, lv: int) -> int:
	if lv != 0:
		return -1
	return 1 if walkable(Vector2(x, z)) else 0

func floor_at(p: Vector2, lv: int) -> float:
	if lv != 0:
		return NAN
	return floor_height(p)

# ---------------------------------------------------------------- the library below the rail

func _below() -> void:
	below = Glimpse.new()
	room.add_child(below)
	below.room = room
	# its "door" (where its lamps nearest light it) is its top gallery, this one, looking out into it
	below.setup("library", LIB_XF, Transform3D(Basis.IDENTITY, Vector3(0.0, 9.6, 1.3)))
	_below_lights()
	set_process(true)

## the library's own fill sits at the gallery level (glimpse.gd FILL), 9.6 m above its floor and out of its range, so from
## here its floor and lower galleries stood black. Warm lights over its floor, on the glimpse's layer alone, light them.
func _below_lights() -> void:
	for z in [3.0, 8.5]:
		for x in [-5.0, 0.0, 5.0]:
			var o := OmniLight3D.new()
			o.name = "below_fill"
			o.light_color = Color(1.0, 0.76, 0.5)
			o.light_energy = 1.7
			o.omni_range = 12.0
			o.omni_attenuation = 1.0
			o.shadow_enabled = false
			o.light_specular = 0.2
			o.light_cull_mask = Glimpse.LAYER
			o.position = Vector3(x, 4.2, z)
			below.add_child(o)

## What of the library stands where this gallery is is put away: its own copy of this gallery (floor, rail, the wall
## ends, the gate, the little door), and the top storey's wall behind our bookcases: anything behind our rail that
## starts within a metre under our floor. Its walls that go on down to its floor stay. And its own spiral stair, where ours
## now stands (its newel, its treads, its landings: anything within the stair's round that is no wider than it).
func _clear_below() -> void:
	var back := room.global_transform.affine_inverse()
	var gone := 0
	var stair := 0
	for n in below.model.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.visible:
			continue
		var a: AABB = back * n.global_transform * n.mesh.get_aabb()
		var mid := Vector2(a.get_center().x, a.get_center().z)
		if a.end.z > -0.15 and a.position.z > -0.6 and a.position.y > -1.0:
			n.visible = false
			gone += 1
		elif mid.distance_to(C) < R_OUT + 0.4 and a.size.x < 2.6 and a.size.z < 2.6:
			n.visible = false
			stair += 1
	print("library balcony: the library below, %d of its pieces put away, %d of its old stair" % [gone, stair])
