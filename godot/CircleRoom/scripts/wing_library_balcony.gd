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

const Fine := preload("res://scripts/hearth_dress.gd")
const Glimpse := preload("res://scripts/glimpse.gd")
const RAIL_END := 9.85          # the open side runs from the west wall to here; then the wall with the Library door
const LIB_DOOR := [10.04, 11.96]
const DOOR_TOP := 2.86
const LIB_AT := Vector3(6.0, -9.6, -10.0)      # the library's origin in this room: its top gallery's front edge is our rail
const INKS := ["5a2a24", "2a3a52", "3a4a2a", "6a4a2a", "2a2a2a", "7a5a3a", "4a2a3a", "1e3a3a", "8a6a3a", "3a2418"]

var walnut: StandardMaterial3D
var wool: StandardMaterial3D
var below: Node3D
var _below_done := false
var book_xf := []
var book_ink := []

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
	_floor()
	_walls()
	_ceiling()
	_rail()
	_bookcases()
	_ladder()
	for p in [Vector3(8.1, 2.3, 1.6), Vector3(5.9, 2.3, 0.9), Vector3(1.9, 2.3, 0.9)]:
		lantern(p.x, p.z, p.y, H)
	_runner()
	flush()
	_books()
	_nook()
	_below()
	print("library balcony: dressed, %d books" % book_xf.size())

func _process(_dt: float) -> void:
	if below != null and not _below_done and below.ready_():
		_below_done = true
		_clear_below()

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
	# the gallery's edge over the library: a deep walnut fascia and a rounded nosing
	box(walnut, Vector3(RAIL_END + 0.3, 0.42, 0.08), Vector3((RAIL_END - 0.3) / 2.0, -0.21, -0.04), 0.008)
	rod(walnut, Vector3(-0.3, -0.012, -0.04), Vector3(RAIL_END, -0.012, -0.04), 0.022, 10)
	box(walnut, Vector3(RAIL_END + 0.3, 0.05, 0.11), Vector3((RAIL_END - 0.3) / 2.0, -0.43, -0.03), 0.01)
	# under the gallery: its own panelled soffit, so the gap over the rail never shows the sky
	box(oak_dark, Vector3(RAIL_END + 0.3, 0.04, W + 0.1), Vector3((RAIL_END - 0.3) / 2.0, -0.47, W / 2.0), 0.0)

func _baluster() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.0), Vector2(0.028, 0.05), Vector2(0.02, 0.07), Vector2(0.024, 0.16),
		Vector2(0.036, 0.3), Vector2(0.03, 0.42), Vector2(0.016, 0.52), Vector2(0.016, 0.6), Vector2(0.026, 0.64), Vector2(0.018, 0.68),
		Vector2(0.018, 0.74), Vector2(0.026, 0.78), Vector2(0.026, 0.82), Vector2(0.0, 0.82)])

func _rail() -> void:
	var z := 0.08
	var bal := _baluster()
	box(walnut, Vector3(RAIL_END, 0.08, 0.1), Vector3(RAIL_END / 2.0, 0.04, z), 0.008)      # the bottom rail
	var n := int(RAIL_END / 0.13)
	for k in n:
		var x := (k + 0.5) * RAIL_END / n
		if absf(fposmod(x + 0.05, 3.28) - 0.05) < 0.11:
			continue      # a newel stands there
		turned(walnut, bal, Vector3(x, 0.08, z), 12)
	# the handrail: a flat-topped moulding on a moulded sub-rail
	box(walnut, Vector3(RAIL_END, 0.05, 0.08), Vector3(RAIL_END / 2.0, 0.925, z), 0.006)
	box(walnut, Vector3(RAIL_END, 0.045, 0.13), Vector3(RAIL_END / 2.0, 0.97, z), 0.01)
	rod(walnut, Vector3(0.0, 0.992, z), Vector3(RAIL_END, 0.992, z), 0.04, 14)
	for x in [0.07, 3.28, 6.56, RAIL_END - 0.07]:
		box(walnut, Vector3(0.13, 1.02, 0.13), Vector3(x, 0.51, z), 0.008)
		box(walnut, Vector3(0.17, 0.05, 0.17), Vector3(x, 0.025, z), 0.01)
		box(walnut, Vector3(0.17, 0.04, 0.17), Vector3(x, 1.04, z), 0.01)
		turned(walnut, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.02), Vector2(0.03, 0.04), Vector2(0.045, 0.09),
			Vector2(0.03, 0.13), Vector2(0.012, 0.15), Vector2(0.02, 0.17), Vector2(0.0, 0.19)]), Vector3(x, 1.06, z), 16)

# ---------------------------------------------------------------- walls, cornice, ceiling

func _walls() -> void:
	# [wall, u from, u to, door holes [[u0, u1, top]]]
	var plan := [["w", 0.0, W, [[0.24, 2.16]]], ["e", 0.0, W, [[0.39, 2.31]]], ["s", 0.0, L, [[5.04, 6.96]]],
		["n", RAIL_END, L, [[LIB_DOOR[0], LIB_DOOR[1]]]]]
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
	for p in [[0.0, 5.0], [7.0, L]]:      # the south wall's cornice above the cases
		wspan(oak_dark, fs, Vector3(p[0], H - 0.12, 0.0), Vector3(p[1], H, 0.08), 0.008)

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

# ---------------------------------------------------------------- bookcases and the ladder

func _bookcases() -> void:
	var at := []
	for k in 4:
		at.append(0.2 + Fine.CASE_W / 2.0 + k * Fine.CASE_W)
		at.append(7.0 + Fine.CASE_W / 2.0 + k * Fine.CASE_W)
	var lit := 0
	for xc in at:
		var t := Transform3D(Basis.IDENTITY, Vector3(xc, 0.0, 0.0))
		var made: Dictionary = Fine.bookcase(root, t, W - 0.02)
		Fine.fill(made.node, t, made.shelves, INKS, book_xf, book_ink, 31 + int(xc * 7.0))
		for l in made.node.find_children("*", "SpotLight3D", true, false):
			l.shadow_enabled = lit < 2 and (xc > 7.0)      # two of the eight picture lamps throw shadows: enough
			l.light_energy = 1.1
			lit += 1
	# the ladder's brass rail along the cases, on brackets
	for run in [[0.2, 4.45], [7.0, 11.25]]:
		rod(brass, Vector3(run[0], 1.96, W - 0.42), Vector3(run[1], 1.96, W - 0.42), 0.012, 10)
		var b: float = run[0] + 0.25
		while b < run[1]:
			rod(brass, Vector3(b, 1.96, W - 0.42), Vector3(b, 1.96, W - 0.34), 0.008, 8)
			b += 1.06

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

func _nook() -> void:
	_prop("armchair_01", Vector3(8.65, 0.0, 1.75), PI + 0.55)
	var stand := _prop("classicnightstand_01", Vector3(7.65, 0.0, 1.95), PI)
	var top := 0.62
	if stand != null:
		var bb := AABB()
		var first := true
		for mi in stand.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (stand.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		top = bb.end.y
	_prop("oil_lamp_vintage", Vector3(7.58, top, 1.98), 0.4)
	_prop("round_spectacles", Vector3(7.78, top, 1.86), 1.1)
	_prop("book_stack", Vector3(9.25, 0.0, 2.05), 0.3)
	var l := OmniLight3D.new()      # the oil lamp's own warm pool
	l.light_color = Color(1.0, 0.68, 0.36)
	l.light_energy = 0.6
	l.omni_range = 2.6
	l.position = Vector3(7.58, top + 0.28, 1.98)
	root.add_child(l)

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

# ---------------------------------------------------------------- the library below the rail

func _below() -> void:
	below = Glimpse.new()
	room.add_child(below)
	below.room = room
	# its "door" (where its lamps nearest light it) is the middle of its south gallery, looking north into it
	below.setup("library", Transform3D(Basis.IDENTITY, LIB_AT), Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 9.6, 10.0)))
	_below_lights()
	set_process(true)

## the library's own fill sits at the gallery level (glimpse.gd FILL), 9.6 m above its floor and out of its range, so from
## here its floor and lower galleries stood black. Three warm lights over the floor, on the glimpse's layer alone, light them.
func _below_lights() -> void:
	for x in [-5.5, 0.0, 5.5]:
		var o := OmniLight3D.new()
		o.name = "below_fill"
		o.light_color = Color(1.0, 0.76, 0.5)
		o.light_energy = 2.4
		o.omni_range = 15.0
		o.omni_attenuation = 1.0
		o.shadow_enabled = false
		o.light_specular = 0.2
		o.light_cull_mask = Glimpse.LAYER
		o.position = Vector3(x, 4.2, 0.0)
		below.add_child(o)

## what of the library stands where this gallery is (its own top gallery along the south wall, the wall itself) is
## put away: anything that starts behind our rail and reaches up to our floor
func _clear_below() -> void:
	var back := room.global_transform.affine_inverse()
	var gone := 0
	for n in below.model.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.visible:
			continue
		var a: AABB = back * n.global_transform * n.mesh.get_aabb()
		if a.position.z > -0.15 and a.end.y > -0.7:
			n.visible = false
			gone += 1
	# the library's south wall went with them: a panelled wall of its own under this gallery, down to its floor
	var w := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(19.0, 9.6, 0.2)
	w.mesh = bm
	w.material_override = world(Kit.pbr("wooden_panels", Color("6a5040"), 1.2, 0.8, 0.0, 0.7))
	w.position = Vector3(6.0, -9.6 / 2.0 - 0.48, 1.4)
	w.layers = Glimpse.LAYER
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(w)
	print("library balcony: the library below, %d of its pieces put away" % gone)
