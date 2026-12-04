extends Node
## The library's three linked discoveries (data/library_quests.json holds every word):
##
##   The Forbidden Book   a grey book chained to a shelf on the second gallery's east wall. Its clasp is a wren that takes
##                        the little brass key from the Lantern Nook.
##   The Missing Page     the book's third leaf was torn out and left to dry by the great fire. It lies scorched on the mantel.
##   The Quiet Shelf      three brass lamps on the same wall, marked A.W., I.M. and C.S., open a bookcase onto a small
##                        secret room when they are lit in the order the founders came to the headland (the page says: I.M.,
##                        A.W., C.S., not the order carved over the hearth). Inside: the books the founders kept off the open
##                        shelves, the readers' book, a note, and a reader's card for the curio shelf.
##
## No marker, no list, no failing: wrong lamps simply go out. Any order of book and page works. What you did is kept in
## discover.gd's memory ("lq_*" in memory.found) and in your journal. Started by discover.gd when the room is the library.
## Self-check: --questtest (and --out=<folder> for pictures, needs a window).

const Castle := preload("res://scripts/castle.gd")
const Lib := preload("res://scripts/wing_library.gd")
const DATA := "res://data/library_quests.json"

# the second gallery's east wall (the library's own frame: x east, y up, z north), the floor of that gallery, the one door
const WALL_X := 9.0
const FLOOR_Y := 4.8
const DOOR_Z0 := 1.65          # between the oak uprights at z 1.55 and 3.05
const DOOR_Z1 := 2.95
const DOOR_H := 2.4
# the Quiet Shelf, behind the wall
const RX1 := 11.9
const RZ0 := 1.15
const RZ1 := 3.65
const CEIL := 7.2

var d                       # discover.gd
var room
var q := {}                 # data/library_quests.json
var root: Node3D
var mats := {}
var pivot: Node3D           # the bookcase door, hinged on its south edge
var door_open := false
var judging := false
var lit: Array = []         # lamp numbers, in the order you lit them
var lamps: Array = []       # {flame, light}
var page_node: Node3D
var book_node: Node3D
var clasp: Node3D
var room_lights: Array = []
var moths: Array = []
var ledger_seen := false
var entered := false
var clock := 0.0
var rng := RandomNumberGenerator.new()
var ok := false             # the wall was cut and everything stands

# ------------------------------------------------------------------ start

func setup(disc) -> void:
	d = disc
	room = d.room
	rng.seed = 4177
	if not FileAccess.file_exists(DATA):
		return
	q = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	root = Node3D.new()
	root.name = "LibraryQuests"
	room.add_child(root)
	pivot = _cut_wall()
	if pivot == null:
		push_warning("library_quests: the east wall is not what it was; no Quiet Shelf")
		return
	_room()
	_lamps()
	_book()
	_page()
	_inside()
	ok = true
	_recall()
	if Slot.has(self, "--questtest"):
		add_child(load("res://scripts/library_quests_check.gd").new())

func has_state(k: String) -> bool:
	return d.memory.found.has("lq_" + k)

func mark(k: String, journal := "") -> void:
	if has_state(k):
		return
	d.memory.found["lq_" + k] = true
	d._remember()
	if journal != "" and room.has_method("keep"):
		room.keep(q.journal[journal])

## what you did on earlier visits, without the doing
func _recall() -> void:
	for k in ["book", "page", "whole", "door", "sign"]:
		if has_state(k) and room.has_method("keep"):
			room.keep(q.journal["room" if k == "door" else k])
	if has_state("page"):
		page_node.visible = false
	if has_state("door"):
		_open_door(true)

# ------------------------------------------------------------------ the wall and its door

## The east wall's second storey is one picture (n5). Cut a doorway out of it, and hang the piece cut out on a hinge so that
## the shelves of the wall are the shelves of the door. Returns the hinge, or null if the wall is not what we expect.
func _cut_wall() -> Node3D:
	var wall = room.nodes.get("n5")
	if not (wall is MeshInstance3D) or wall.mesh == null or wall.mesh.get_surface_count() != 1:
		return null
	var arr: Array = wall.mesh.surface_get_arrays(0)
	var mat: Material = wall.mesh.surface_get_material(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	if vs.size() < 4 or uvs.size() != vs.size() or ns.size() != vs.size():
		return null
	if Slot.has(self, "--questdebug"):
		print("WALL verts ", vs, " uvs ", uvs, " idx ", arr[Mesh.ARRAY_INDEX], " formats ", wall.mesh.surface_get_format(0), " xf ", wall.global_transform)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for v in vs:
		lo = lo.min(v)
		hi = hi.max(v)
	var near := func(p: Vector2) -> int:
		var best := 0
		for i in vs.size():
			if Vector2(vs[i].x, vs[i].y).distance_to(p) < Vector2(vs[best].x, vs[best].y).distance_to(p):
				best = i
		return best
	var i00: int = near.call(Vector2(lo.x, lo.y))
	var i10: int = near.call(Vector2(hi.x, lo.y))
	var i01: int = near.call(Vector2(lo.x, hi.y))
	var inv: Transform3D = wall.global_transform.affine_inverse()
	var a: Vector3 = inv * Vector3(WALL_X, FLOOR_Y, DOOR_Z0)
	var b: Vector3 = inv * Vector3(WALL_X, FLOOR_Y + DOOR_H, DOOR_Z1)
	var x0 := minf(a.x, b.x)
	var x1 := maxf(a.x, b.x)
	var y0 := minf(a.y, b.y)
	var y1 := maxf(a.y, b.y)
	if x0 <= lo.x or x1 >= hi.x or y0 < lo.y - 0.001 or y1 > hi.y:
		return null
	var zc: float = vs[0].z
	var uv_at := func(x: float, y: float) -> Vector2:
		var s := (x - lo.x) / (hi.x - lo.x)
		var t := (y - lo.y) / (hi.y - lo.y)
		return uvs[i00] + (uvs[i10] - uvs[i00]) * s + (uvs[i01] - uvs[i00]) * t
	var n0: Vector3 = ns[0]
	var rects := [[lo.x, x0, lo.y, hi.y], [x1, hi.x, lo.y, hi.y], [x0, x1, y1, hi.y]]
	if y0 - lo.y > 0.001:
		rects.append([x0, x1, lo.y, y0])
	wall.mesh = _quads(rects, zc, n0, uv_at, mat)
	var door_rect := [[x0, x1, lo.y if y0 - lo.y <= 0.001 else y0, y1]]
	var hinge := Node3D.new()
	hinge.name = "QuietShelfDoor"
	hinge.position = Vector3(WALL_X, FLOOR_Y, DOOR_Z0)
	root.add_child(hinge)
	var leaf := MeshInstance3D.new()
	leaf.mesh = _quads(door_rect, zc, n0, uv_at, mat)
	leaf.transform = Transform3D(wall.global_transform.basis, wall.global_position - hinge.position)
	hinge.add_child(leaf)
	# the back of it: a slab of oak, so the open door has a thickness and a face
	var dark := Castle.mat("dark")
	Castle.box(hinge, Vector3(0.012, 0.0, 0.0), Vector3(0.07, DOOR_H, DOOR_Z1 - DOOR_Z0), dark)
	return hinge

func _quads(rects: Array, z: float, normal: Vector3, uv_at: Callable, mat: Material) -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tans := PackedFloat32Array()
	var idx := PackedInt32Array()
	for r in rects:
		var c := [Vector3(r[0], r[2], z), Vector3(r[1], r[2], z), Vector3(r[1], r[3], z), Vector3(r[0], r[3], z)]
		var k := vs.size()
		for p in c:
			vs.append(p)
			ns.append(normal)
			uvs.append(uv_at.call(p.x, p.y))
			tans.append_array([1.0, 0.0, 0.0, 1.0])       # u grows with x; the material's normal map needs a tangent
		# Godot faces are clockwise: the way round that points away from the normal
		if (c[1] - c[0]).cross(c[2] - c[0]).dot(normal) < 0.0:
			idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		else:
			idx.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TANGENT] = tans
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	return m

# ------------------------------------------------------------------ small helpers

func _m(c: Color, rough := 0.7, metal := 0.0, glow := 0.0, alpha := 1.0) -> StandardMaterial3D:
	return d._mat(c, rough, metal, glow, alpha)

func _brass() -> StandardMaterial3D:
	return d._mat(d.BRASS, 0.3, 0.85)

func _pos(n: Node3D, x: float, y: float, z: float, yaw := 0.0) -> Node3D:
	n.position = Vector3(x, y, z)
	n.rotation.y = yaw
	return n

func _holder(x: float, y: float, z: float, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	return _pos(n, x, y, z, yaw)

func _entry(id: String, n: Node3D, off: Vector3, label: Callable, act: Callable) -> void:
	d._entry("step_lq_" + id, n, off, label, act)

func _warm(at: Vector3, energy: float, range_: float, on := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = energy
	l.omni_range = range_
	l.shadow_enabled = false
	l.position = at
	l.visible = on
	root.add_child(l)
	return l

# ------------------------------------------------------------------ the three lamps, on the wall south of the door

func _lamps() -> void:
	var board := _holder(WALL_X - 0.03, 6.1, 0.8, -PI / 2.0)
	var wood := Castle.mat("dark")
	Castle.box(board, Vector3(-0.58, -0.3, 0.0), Vector3(0.58, 0.3, 0.03), wood)
	Castle.box(board, Vector3(-0.6, -0.32, 0.0), Vector3(0.6, -0.3, 0.04), Castle.mat("oak"))
	Castle.box(board, Vector3(-0.6, 0.3, 0.0), Vector3(0.6, 0.32, 0.04), Castle.mat("oak"))
	var names: Array = q.lamps.names
	for i in 3:
		var g := Node3D.new()
		g.position = Vector3((i - 1) * 0.34, 0.0, 0.03)
		board.add_child(g)
		d._box(g, Vector3(0.04, 0.16, 0.025), _brass(), Vector3(0, 0.0, 0.0125))                      # the bracket
		d._cyl(g, 0.012, 0.012, 0.09, _brass(), Vector3(0, -0.08, 0.06), Vector3(PI / 2.0, 0, 0), 10)   # arm
		d._cyl(g, 0.034, 0.034, 0.012, _brass(), Vector3(0, -0.11, 0.09), Vector3.ZERO, 14)             # cup
		d._cyl(g, 0.03, 0.036, 0.11, _m(Color(0.78, 0.86, 0.88), 0.05, 0.0, 0.0, 0.28), Vector3(0, -0.04, 0.09), Vector3.ZERO, 14)   # chimney
		d._cyl(g, 0.016, 0.034, 0.02, _brass(), Vector3(0, 0.025, 0.09), Vector3.ZERO, 14)
		var flame: MeshInstance3D = d._ball(g, 0.016, _m(Color(1.0, 0.8, 0.4), 0.3, 0.0, 3.0), Vector3(0, -0.075, 0.09), Vector3(0.7, 1.5, 0.7))
		flame.visible = false
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 0.7
		l.omni_range = 1.6
		l.shadow_enabled = false
		l.position = Vector3(0, -0.07, 0.2)
		l.visible = false
		g.add_child(l)
		# the enamel plate with the founder's letters
		d._box(g, Vector3(0.15, 0.07, 0.008), _m(Color(0.93, 0.9, 0.8), 0.45), Vector3(0, -0.22, 0.004))
		d._box(g, Vector3(0.16, 0.08, 0.004), _brass(), Vector3(0, -0.22, 0.0))
		d._text(g, names[i], 0.0007, Color(0.2, 0.1, 0.06), Vector3(0, -0.22, 0.0095), 0.14)
		lamps.append({"flame": flame, "light": l, "node": g})
		var k := i
		_entry("lamp_%d" % i, g, Vector3(0, -0.07, 0.09), func(): return _lamp_label(k), func(): _lamp(k))

func _lamp_label(i: int) -> String:
	if door_open or judging:
		return ""
	if lit.has(i):
		return q.lamps.label_snuff
	return q.lamps.label_light % q.lamps.names[i]

func _lamp(i: int) -> void:
	if door_open or judging:
		return
	if lit.has(i):
		_snuff()
		d._say("The lamps go out together, quietly, and wait.")
		return
	lit.append(i)
	lamps[i].flame.visible = true
	lamps[i].light.visible = true
	d._sound(lamps[i].node, "wings/chime.ogg", -6.0, [1.0, 1.19, 1.5][i])
	d._say(q.lamps.lit[i])
	d.log_lines.append("lamp %d" % i)
	if lit.size() == 3:
		_judge()

func _snuff() -> void:
	lit.clear()
	for l in lamps:
		l.flame.visible = false
		l.light.visible = false

func _judge() -> void:
	judging = true
	await get_tree().create_timer(1.1).timeout
	var order: Array = q.lamps.order
	var right := lit.size() == order.size()
	for k in order.size():
		right = right and int(lit[k]) == int(order[k])
	if right:
		d._say(q.lamps.right)
		for k in 3:
			d._sound(lamps[k].node, "wings/chime.ogg", -7.0, [1.0, 1.25, 1.5][k])
			await get_tree().create_timer(0.25).timeout
		await get_tree().create_timer(0.9).timeout
		judging = false
		_open_door(false)
	else:
		d._say(q.lamps.carved if lit == [0, 1, 2] else q.lamps.wrong)
		for k in lit:
			await get_tree().create_timer(0.3).timeout
			lamps[k].flame.visible = false
			lamps[k].light.visible = false
		lit.clear()
		judging = false

# ------------------------------------------------------------------ the chained book, in the bay north of the door

func _book() -> void:
	var shelf := _holder(WALL_X - 0.15, 5.7, 3.8, -PI / 2.0)
	Castle.box(shelf, Vector3(-0.45, -0.015, -0.15), Vector3(0.45, 0.015, 0.15), Castle.mat("dark"))
	book_node = Node3D.new()
	book_node.position = Vector3(0.0, 0.015, 0.0)
	book_node.rotation.y = 0.12
	shelf.add_child(book_node)
	d._box(book_node, Vector3(0.2, 0.045, 0.28), _m(Color(0.38, 0.38, 0.42), 0.8), Vector3(0, 0.0225, 0))
	d._box(book_node, Vector3(0.19, 0.036, 0.27), d._mat(d.PAPER, 0.95), Vector3(0.006, 0.0225, 0))
	d._box(book_node, Vector3(0.006, 0.05, 0.29), _m(Color(0.3, 0.3, 0.34), 0.7), Vector3(-0.098, 0.0225, 0))
	# the clasp: a brass strap over the fore-edge, and a small wren
	clasp = Node3D.new()
	book_node.add_child(clasp)
	d._box(clasp, Vector3(0.05, 0.052, 0.028), _brass(), Vector3(0.095, 0.0225, 0))
	d._ball(clasp, 0.018, _brass(), Vector3(0.105, 0.056, 0), Vector3(1.1, 0.9, 0.8))
	d._cyl(clasp, 0.004, 0.0, 0.03, _brass(), Vector3(0.13, 0.058, 0), Vector3(0, 0, -PI / 2.0), 6)
	# the chain, up to a ring in the shelf above
	var links := 7
	for i in links:
		var lk = d._ring(shelf, 0.011, 0.0035, _brass(), Vector3(-0.1, 0.05 + i * 0.045, 0.0), Vector3(PI / 2.0 if i % 2 == 0 else 0.0, 0, 0))
		lk.position.x = -0.1 - i * 0.004
	d._ring(shelf, 0.02, 0.005, _brass(), Vector3(-0.115, 0.37, 0.0), Vector3(0, PI / 2.0, 0))
	d._box(book_node, Vector3(0.05, 0.001, 0.07), _m(Color(0.9, 0.86, 0.74), 0.95), Vector3(-0.02, 0.046, 0.08), Vector3(0, 0.3, 0))   # the paper slip
	_entry("book", book_node, Vector3(0, 0.08, 0), func(): return _book_label(), func(): _book_use())

func _has_key() -> bool:
	return Lib.has(self, "key")

func _book_label() -> String:
	if not has_state("book"):
		return q.book.label_unlock if _has_key() else q.book.label_look
	if has_state("page") and not has_state("whole"):
		return q.book.label_mend
	return q.book.label_read

func _book_use() -> void:
	if not has_state("book"):
		if not _has_key():
			d._read([q.book.look])
			d._sound(book_node, "wings/foley/drawer_open.ogg", -14.0, 1.6)
			return
		d._sound(clasp, "wings/chime.ogg", -9.0, 1.7)
		d._say(q.book.unlock)
		clasp.rotation.z = 0.35
		clasp.position.y = 0.012
		mark("book", "book")
		d.log_lines.append("book unlocked")
		return
	if has_state("page") and not has_state("whole"):
		d._sound(book_node, "wings/paper/page_turn_2.ogg", -8.0)
		d._say(q.book.mend)
		mark("whole", "whole")
		d.log_lines.append("book mended")
		return
	d._read(_book_pages())
	d.log_lines.append("book read")

func _book_pages() -> Array:
	var pages: Array = q.book.pages.duplicate()
	pages.append(q.page.text if has_state("whole") else q.book.torn)
	if has_state("whole"):
		pages.append(q.book.last)
	return pages

# ------------------------------------------------------------------ the scorched leaf, on the mantel by the great fire

func _page() -> void:
	page_node = _holder(-8.32, 1.925, 4.82, PI / 2.0 + 0.1)
	var tilt := Node3D.new()
	tilt.rotation = Vector3(-0.22, 0, 0)       # leaning back against the chimney breast
	page_node.add_child(tilt)
	var brown := _m(Color(0.42, 0.28, 0.14), 0.95)
	d._box(tilt, Vector3(0.2, 0.28, 0.003), d._mat(Color(0.86, 0.78, 0.58), 0.95), Vector3(0.0, 0.14, 0.0))
	d._box(tilt, Vector3(0.2, 0.02, 0.0036), brown, Vector3(0.0, 0.27, 0.0))        # scorched top, foot and sides
	d._box(tilt, Vector3(0.2, 0.012, 0.0036), brown, Vector3(0.0, 0.006, 0.0))
	for e in [-0.097, 0.097]:
		d._box(tilt, Vector3(0.014, 0.28, 0.0036), brown, Vector3(e, 0.14, 0.0))
	for k in 5:
		d._box(tilt, Vector3(0.13 - k * 0.012, 0.005, 0.0038), d._mat(d.INK, 0.9), Vector3(0.0, 0.22 - k * 0.038, 0.0))
	_entry("page", page_node, Vector3(0.0, 0.12, 0.0), func(): return _page_label(), func(): _page_use())

func _page_label() -> String:
	if has_state("page"):
		return ""
	return q.page.label

func _page_use() -> void:
	if has_state("page"):
		return
	d._sound(page_node, "wings/paper/paper_handle.ogg", -8.0)
	page_node.visible = false
	mark("page", "page")
	d.log_lines.append("page taken")
	d._read([q.page.text])

# ------------------------------------------------------------------ the door opens, the room is lit

func _open_door(quiet: bool) -> void:
	if door_open:
		return
	door_open = true
	mark("door", "room")
	Castle.set_floor(room, 1, true, func(c: Vector2) -> bool: return _in_room(c))
	for l in room_lights:
		l.visible = true
	for m in moths:
		m.node.visible = true
	if quiet:
		pivot.rotation.y = 1.75
		return
	d._sound(pivot, "wings/castle/beam_creak_1.ogg", -4.0, 0.8)
	var t := create_tween()
	t.tween_property(pivot, "rotation:y", 1.75, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	get_tree().create_timer(0.8).timeout.connect(func(): d._sound(pivot, "door_creak_open.ogg", -6.0))
	d._say(q.lamps.opens)
	d.log_lines.append("door open")

func _in_room(c: Vector2) -> bool:
	if c.x < 8.5 or c.x > RX1 - 0.3 or c.y < RZ0 + 0.15 or c.y > RZ1 - 0.15:
		return false
	if c.x < 9.12:
		return c.y > DOOR_Z0 + 0.05 and c.y < DOOR_Z1 - 0.05
	return true

# ------------------------------------------------------------------ the Quiet Shelf itself

func _room() -> void:
	var plaster: StandardMaterial3D = Castle.mat("plaster").duplicate()
	plaster.albedo_color = Color(0.46, 0.36, 0.27)        # warmer and dimmer than the hall: a room that has been lamp-lit for centuries
	var oak := Castle.mat("oak")
	var dark := Castle.mat("dark")
	var w := RX1 - WALL_X
	var h := CEIL - FLOOR_Y
	# floor, ceiling, walls (the library's own wall is behind the door, and one-sided: it needs a wall of its own)
	Castle.box(root, Vector3(WALL_X, FLOOR_Y - 0.08, RZ0 - 0.08), Vector3(RX1 + 0.08, FLOOR_Y, RZ1 + 0.08), oak)
	Castle.box(root, Vector3(WALL_X, CEIL, RZ0 - 0.08), Vector3(RX1 + 0.08, CEIL + 0.08, RZ1 + 0.08), oak)
	Castle.box(root, Vector3(WALL_X, FLOOR_Y, RZ0 - 0.08), Vector3(RX1 + 0.08, CEIL, RZ0), plaster)
	Castle.box(root, Vector3(WALL_X, FLOOR_Y, RZ1), Vector3(RX1 + 0.08, CEIL, RZ1 + 0.08), plaster)
	Castle.box(root, Vector3(RX1, FLOOR_Y, RZ0), Vector3(RX1 + 0.08, CEIL, RZ1), plaster)
	Castle.box(root, Vector3(WALL_X + 0.012, FLOOR_Y, RZ0), Vector3(WALL_X + 0.1, CEIL, DOOR_Z0), plaster)
	Castle.box(root, Vector3(WALL_X + 0.012, FLOOR_Y, DOOR_Z1), Vector3(WALL_X + 0.1, CEIL, RZ1), plaster)
	Castle.box(root, Vector3(WALL_X + 0.012, FLOOR_Y + DOOR_H, DOOR_Z0), Vector3(WALL_X + 0.1, CEIL, DOOR_Z1), plaster)
	# oak wainscot and a rail all round, beams across the ceiling
	Castle.box(root, Vector3(WALL_X + 0.1, FLOOR_Y, RZ0), Vector3(RX1, FLOOR_Y + 0.85, RZ0 + 0.03), dark)
	Castle.box(root, Vector3(WALL_X + 0.1, FLOOR_Y, RZ1 - 0.03), Vector3(RX1, FLOOR_Y + 0.85, RZ1), dark)
	Castle.box(root, Vector3(WALL_X + 0.1, FLOOR_Y + 0.85, RZ0), Vector3(RX1, FLOOR_Y + 0.9, RZ0 + 0.05), oak)
	Castle.box(root, Vector3(WALL_X + 0.1, FLOOR_Y + 0.85, RZ1 - 0.05), Vector3(RX1, FLOOR_Y + 0.9, RZ1), oak)
	var x := WALL_X + 0.55
	while x < RX1:
		Castle.box(root, Vector3(x - 0.06, CEIL - 0.14, RZ0), Vector3(x + 0.06, CEIL, RZ1), dark)
		x += 0.7
	# the door's frame, inside and out
	for z in [DOOR_Z0 - 0.04, DOOR_Z1]:
		Castle.box(root, Vector3(WALL_X - 0.03, FLOOR_Y, z), Vector3(WALL_X + 0.12, FLOOR_Y + DOOR_H, z + 0.04), dark)
	Castle.box(root, Vector3(WALL_X - 0.03, FLOOR_Y + DOOR_H, DOOR_Z0 - 0.04), Vector3(WALL_X + 0.12, FLOOR_Y + DOOR_H + 0.04, DOOR_Z1 + 0.04), dark)
	# bookcases: east wall full, north wall and south wall above the sideboard
	_bookcase(Vector3(RX1 - 0.02, FLOOR_Y, RZ0 + 0.05), Vector3(0, 0, 1), Vector3(-1, 0, 0), RZ1 - RZ0 - 0.1, 5, 11)
	_bookcase(Vector3(WALL_X + 0.6, FLOOR_Y + 0.9, RZ1 - 0.03), Vector3(1, 0, 0), Vector3(0, 0, -1), RX1 - WALL_X - 0.65, 3, 12)
	_bookcase(Vector3(WALL_X + 0.6, FLOOR_Y + 1.5, RZ0 + 0.03), Vector3(1, 0, 0), Vector3(0, 0, 1), RX1 - WALL_X - 0.65, 2, 13)
	# a rug, blues and rust like the library's
	var rug := _holder(10.45, FLOOR_Y, 2.4)
	d._box(rug, Vector3(1.8, 0.012, 1.3), _m(Color(0.42, 0.2, 0.1), 0.95), Vector3(0, 0.006, 0))
	d._box(rug, Vector3(1.6, 0.014, 1.1), _m(Color(0.16, 0.24, 0.4), 0.95), Vector3(0, 0.007, 0))
	d._box(rug, Vector3(1.2, 0.016, 0.7), _m(Color(0.45, 0.24, 0.12), 0.95), Vector3(0, 0.008, 0))
	# the founders' three lamps again, small, hanging over the rug (they light when the door opens)
	for i in 3:
		var g := _holder(10.0 + i * 0.45, CEIL - 0.5, 2.4)
		d._cyl(g, 0.002, 0.002, 0.5, _brass(), Vector3(0, 0.25, 0), Vector3.ZERO, 4)
		d._cyl(g, 0.045, 0.06, 0.12, _m(Color(1.0, 0.8, 0.45, 0.6), 0.2, 0.0, 1.2, 0.6), Vector3(0, -0.04, 0), Vector3.ZERO, 10)
		d._cyl(g, 0.018, 0.05, 0.03, _brass(), Vector3(0, 0.04, 0), Vector3.ZERO, 10)
	room_lights.append(_warm(Vector3(10.4, CEIL - 0.7, 2.4), 0.55, 4.2, false))
	room_lights.append(_warm(Vector3(11.3, 5.9, 1.9), 0.4, 2.2, false))

## one bookcase: boards, and rows of books, as one mesh. face: where its left end touches the wall, along: the way it runs,
## out: from the wall toward the room.
func _bookcase(face: Vector3, along: Vector3, out: Vector3, width: float, rows: int, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := [Color(0.35, 0.1, 0.1), Color(0.1, 0.22, 0.3), Color(0.15, 0.3, 0.18), Color(0.4, 0.28, 0.12), Color(0.55, 0.45, 0.3), Color(0.25, 0.14, 0.22), Color(0.2, 0.2, 0.24), Color(0.5, 0.2, 0.12)]
	var board := Color(0.32, 0.2, 0.11)
	var pitch := 0.4
	for k in rows + 1:
		var y := k * pitch
		_pbox(st, face + along * (width / 2.0) + out * 0.15 + Vector3(0, y, 0), along, out, Vector3(width, 0.03, 0.3), board)
	_pbox(st, face + along * (width / 2.0) + out * 0.005 + Vector3(0, rows * pitch / 2.0, 0), along, out, Vector3(width, rows * pitch, 0.01), Color(0.12, 0.08, 0.05))
	for k in rows:
		var t := 0.05
		while t < width - 0.08:
			var th := r.randf_range(0.022, 0.05)
			var hh := r.randf_range(0.2, 0.34)
			if r.randf() < 0.06:
				t += r.randf_range(0.06, 0.12)       # a gap
				continue
			var c: Color = cols[r.randi() % cols.size()].lightened(r.randf_range(-0.05, 0.08)) * 0.55
			_pbox(st, face + along * (t + th / 2.0) + out * 0.17 + Vector3(0, k * pitch + 0.015 + hh / 2.0, 0), along, out, Vector3(th, hh, 0.22), c)
			t += th + 0.002
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	root.add_child(mi)

## a box with colour, in a frame of (along, up, out): size = (along, up, out)
func _pbox(st: SurfaceTool, c: Vector3, along: Vector3, out: Vector3, size: Vector3, col: Color) -> void:
	var hx := along * (size.x / 2.0)
	var hy := Vector3.UP * (size.y / 2.0)
	var hz := out * (size.z / 2.0)
	# each face: its offset from the middle, then the two half-edges that span it
	for f in [[hx, hy, hz], [-hx, hy, hz], [hy, hx, hz], [-hy, hx, hz], [hz, hx, hy], [-hz, hx, hy]]:
		var off: Vector3 = f[0]
		var n := off.normalized()
		var m: Vector3 = c + off
		var p0: Vector3 = m - f[1] - f[2]
		var p1: Vector3 = m + f[1] - f[2]
		var p2: Vector3 = m + f[1] + f[2]
		var p3: Vector3 = m - f[1] + f[2]
		# Godot's faces are clockwise: the way round that points away from the normal
		var tri: Array = [p0, p1, p2, p0, p2, p3] if (p1 - p0).cross(p2 - p0).dot(n) < 0.0 else [p0, p2, p1, p0, p3, p2]
		for p in tri:
			st.set_normal(n)
			st.set_color(col)
			st.add_vertex(p)

# ------------------------------------------------------------------ what is inside: books to read, a lectern, a note, a lamp, a chair

func _inside() -> void:
	var oak := Castle.mat("oak")
	var dark := Castle.mat("dark")
	# a sideboard along the south wall, with the founders' banned books laid on it
	Castle.box(root, Vector3(9.5, FLOOR_Y, RZ0 + 0.03), Vector3(11.5, FLOOR_Y + 0.62, RZ0 + 0.5), dark)
	Castle.box(root, Vector3(9.46, FLOOR_Y + 0.62, RZ0 + 0.03), Vector3(11.54, FLOOR_Y + 0.65, RZ0 + 0.54), oak)
	var books: Array = q.room.books
	for i in books.size():
		var b: Dictionary = books[i]
		var n := _holder(9.82 + i * 0.52, FLOOR_Y + 0.65, RZ0 + 0.3, 0.2 - i * 0.15)
		n.set_meta("on", "surface")
		d._prop(n, "book", {"id": "lq_book_%d" % i, "tint": b.tint})
		var bk: Dictionary = b
		_entry("tome_%d" % i, n, Vector3(0, 0.05, 0), func(): return bk.label if door_open else "", func(): _tome(bk, n))
	# a lectern with the readers' book, by the north wall
	var lec := _holder(10.15, FLOOR_Y, 3.35, PI)
	Castle.box(lec, Vector3(-0.04, 0.0, -0.04), Vector3(0.04, 1.0, 0.04), dark)
	Castle.box(lec, Vector3(-0.2, 0.0, -0.15), Vector3(0.2, 0.04, 0.15), dark)
	var top := Node3D.new()
	top.position = Vector3(0, 1.02, 0)
	top.rotation.x = 0.35
	lec.add_child(top)
	Castle.box(top, Vector3(-0.32, -0.015, -0.22), Vector3(0.32, 0.015, 0.22), oak)
	var led := Node3D.new()
	led.position = Vector3(0, 0.02, 0)
	led.set_meta("on", "surface")
	top.add_child(led)
	d._prop(led, "openbook", {"id": "lq_ledger", "tint": [0.3, 0.12, 0.12]})
	_entry("ledger", led, Vector3(0, 0.05, 0), func(): return _ledger_label(), func(): _ledger())
	# a small round table by the armchair: a green-shaded lamp, a warm cup, and a note
	var tbl := _holder(11.35, FLOOR_Y, 1.85)
	d._cyl(tbl, 0.28, 0.28, 0.04, dark, Vector3(0, 0.62, 0), Vector3.ZERO, 20)
	d._cyl(tbl, 0.03, 0.05, 0.6, dark, Vector3(0, 0.3, 0), Vector3.ZERO, 10)
	d._cyl(tbl, 0.15, 0.15, 0.03, dark, Vector3(0, 0.015, 0), Vector3.ZERO, 16)
	var lamp := Node3D.new()
	lamp.position = Vector3(0.08, 0.64, -0.08)
	tbl.add_child(lamp)
	d._cyl(lamp, 0.04, 0.05, 0.02, _brass(), Vector3(0, 0.01, 0), Vector3.ZERO, 12)
	d._cyl(lamp, 0.008, 0.008, 0.26, _brass(), Vector3(0, 0.15, 0), Vector3.ZERO, 8)
	d._cyl(lamp, 0.045, 0.11, 0.1, _m(Color(0.1, 0.35, 0.2), 0.4, 0.0, 0.5), Vector3(0, 0.3, 0), Vector3.ZERO, 14)
	var cup := Node3D.new()
	cup.position = Vector3(-0.1, 0.64, 0.1)
	cup.set_meta("on", "surface")
	tbl.add_child(cup)
	d._cyl(cup, 0.04, 0.03, 0.05, d._mat(Color(0.9, 0.88, 0.8), 0.3), Vector3(0, 0.025, 0), Vector3.ZERO, 14)
	d._cyl(cup, 0.034, 0.034, 0.003, d._mat(Color(0.35, 0.18, 0.08), 0.2), Vector3(0, 0.046, 0), Vector3.ZERO, 14)
	var note := Node3D.new()
	note.position = Vector3(0.02, 0.64, 0.12)
	note.rotation.y = 0.5
	note.set_meta("on", "surface")
	tbl.add_child(note)
	d._prop(note, "note", {"id": "lq_note"})
	_entry("note", note, Vector3(0, 0.05, 0), func(): return q.room.note.label if door_open else "", func(): d._read(q.room.note.pages))
	_entry("lamp", lamp, Vector3(0, 0.2, 0), func(): return q.room.lamp.label if door_open else "", func(): d._say(q.room.lamp.say))
	# the armchair: oxblood leather, and a footstool
	var ch := _holder(11.2, FLOOR_Y, 2.85, -2.2)
	var leather := _m(Color(0.34, 0.09, 0.07), 0.6)
	d._box(ch, Vector3(0.7, 0.2, 0.7), leather, Vector3(0, 0.3, 0))
	d._box(ch, Vector3(0.7, 0.55, 0.14), leather, Vector3(0, 0.6, -0.28), Vector3(-0.12, 0, 0))
	d._box(ch, Vector3(0.14, 0.3, 0.7), leather, Vector3(-0.35, 0.5, 0))
	d._box(ch, Vector3(0.14, 0.3, 0.7), leather, Vector3(0.35, 0.5, 0))
	for sx in [-0.3, 0.3]:
		for sz in [-0.3, 0.3]:
			d._box(ch, Vector3(0.06, 0.2, 0.06), Castle.mat("dark"), Vector3(sx, 0.1, sz))
	var st := _holder(10.45, FLOOR_Y, 3.0, -0.4)
	d._box(st, Vector3(0.42, 0.22, 0.32), leather, Vector3(0, 0.18, 0))
	# glow moths, round the reading lamp, once the door is open
	for i in 3:
		var mn := Node3D.new()
		mn.visible = false
		root.add_child(mn)
		d._ball(mn, 0.011, _m(Color(0.9, 0.95, 1.0), 0.3, 0.0, 3.0), Vector3.ZERO, Vector3(1.3, 0.5, 1.0))
		moths.append({"node": mn, "ph": i * 2.1, "r": 0.2 + i * 0.07})

func _tome(b: Dictionary, n: Node3D) -> void:
	if not door_open:
		return
	d._sound(n, "wings/paper/paper_handle.ogg", -8.0)
	d._read(b.pages)
	d.log_lines.append("tome " + str(b.name))

func _ledger_label() -> String:
	if not door_open:
		return ""
	if has_state("sign") or not ledger_seen:
		return q.room.ledger.label
	return q.room.ledger.label_sign

func _ledger() -> void:
	if not door_open:
		return
	if has_state("sign") or not ledger_seen:
		ledger_seen = true
		d._sound(null, "wings/paper/page_turn_1.ogg", -8.0)
		d._read(q.room.ledger.pages)
		return
	var k: Dictionary = q.room.ledger.keepsake
	d.memory.keepsakes.append({"id": "lq_card", "name": k.name, "room": "library", "text": k.text, "tint": k.tint})
	mark("sign", "sign")
	d._sound(null, "wings/chime.ogg", -8.0, 1.25)
	d._say(q.room.ledger.signed)
	d.log_lines.append("ledger signed")

# ------------------------------------------------------------------ every frame

func _process(dt: float) -> void:
	if not ok:
		return
	clock += dt
	for m in moths:
		var a: float = clock * 0.9 + m.ph
		m.node.position = Vector3(11.43 + cos(a) * m.r, 5.5 + sin(a * 1.7) * 0.08 + 0.55, 1.77 + sin(a) * m.r)
	for l in lamps:
		if l.flame.visible:
			l.light.light_energy = 0.7 + sin(clock * 11.0 + l.node.position.x * 7.0) * 0.08
	if door_open and not entered and room.player != null and room.player.pos.x > 9.5 and room.player.level == 1:
		entered = true
		d._say(q.room.arrive)
