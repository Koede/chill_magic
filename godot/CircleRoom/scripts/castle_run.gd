extends Node3D
## The library's top floor as a hallway (design bible rows 57, 59, 60 and 68; data/castle.json "run"; FWI-194). It is
## built in Wren Tower's own scene beyond the blue door, so it is one walk with no loading screen: the door opens by itself
## as you near it, an open walnut rail with the library far below on your right (on your left walking home) gives way to
## tall arches, then narrow windows, then an ordinary lantern-lit passage with a window seat over the sea, and the stair
## head at the far end. Below the rail is a light stand-in of the library (scripts/castle_run_library.gd), never the real
## room. Local frame: x from your door toward the stair head, y up from the gallery floor, z from the library's great-doors
## wall into the library.

const Castle := preload("res://scripts/castle.gd")
const Below := preload("res://scripts/castle_run_library.gd")
const WalkWith := preload("res://scripts/walk_with.gd")
const BODY := 0.26
const SWING := 105.0                  # how far the blue door swings, into the hallway
const HINGE := Vector2(-0.04, 0.585)
const LEAF := 0.73
const CUT := [-0.40, 0.30, 0.56, 1.34, 2.04]     # the hole in the den's wall behind the door: u from, to, z from, to, height
const TOP := 3.05                     # the walls' height: the library's vault springs here
const CEIL := 2.7
const PACE := 1.25                    # how fast one of them keeps up with you
const AMBER := Color("ffb65c")
const LANTERN_GAP := 2.7             # the three lanterns of the plain end hang this far apart (FWI-216)

var room: Node3D
var me
var run: Dictionary
var W := 1.9
var L := 17.6
var bay := []                         # where the rail, the arches and the narrow windows end
var o := Vector2()                    # the door end, in the tower's plan
var f := Vector2()                    # one metre along the hallway
var r := Vector2()                    # one metre toward the library
var floor_y := 0.0
var hall := Node3D.new()              # everything of the hallway and the library below: gone while the door is shut behind it
var below: Node3D
var door: Node3D
var pivot := Node3D.new()
var open := 0.0                       # 0 shut, 1 swung right back
var opening := false
var blocks := []                      # [u0, u1, z0, z1] you walk round
var things := []
var lamps := []                       # [light, energy, u, reach along the hall, flicker]
var door_lamp: OmniLight3D            # by your door: it hands over to the daylight
var rail_light: OmniLight3D           # what comes up over the rail from the library: its fire at night, its windows by day
var flames := []
var followers := {}                   # who -> {"path": places, "phase": "in" | "with" | "out" | "home"}
var said := {}                        # remark number -> already said this visit
var remark_in := 0.0
var spoke := ""                      # who remarked last
var put_away := []                    # the tower's pieces hidden while you are far down the hallway
var away := false
var clock := 0.0
var mats := {}
var pane: ShaderMaterial
var sounds := []                      # [player, loudness, u where it has faded out]

func setup(r_: Node3D) -> void:
	room = r_
	me = room.player
	run = Castle.layout().run
	W = run.width
	var way: Dictionary = run.walls[run.wall]
	L = way.length
	for b in run.bays:
		bay.append(float(b.to) * L)
	door = room.nodes["n1520"]
	var ahead: Vector3 = -door.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var side := ahead.cross(Vector3.UP)
	var at: Vector3 = door.global_position + ahead * 0.07 - side * (W / 2.0)
	transform = Transform3D(Basis(ahead, Vector3.UP, side), at)
	floor_y = at.y
	o = Vector2(at.x, at.z)
	f = Vector2(ahead.x, ahead.z)
	r = Vector2(side.x, side.z)
	add_child(hall)
	_door()
	_cut_wall()
	_shell()
	_start_end()
	_rail_bay()
	_arch_bay()
	_window_bay()
	_plain_bay()
	_stair_head()
	_gather()
	below = Below.new()
	below.name = "LibraryBelow"
	hall.add_child(below)
	below.position = Vector3(9.0, -float(way.from[1]), -float(way.from[2]))
	below.setup(self)
	_lamps()
	_sounds()
	_things()
	# the castle's day and night along the walk (rhythm.gd): lanterns at dusk, out late but the one by the door; the glow
	# coming up from the library below is the library's, not the walk's
	var rhythm: Node = load("res://scripts/rhythm.gd").new()
	add_child(rhythm)
	rhythm.setup(hall, "hallway", lamps.map(func(l): return l[0]).filter(func(l): return l != rail_light), door_lamp.global_position)
	hall.visible = false
	me.run = self
	_arrive()
	if Slot.has(self, "--hallwaytest"):
		add_child(load("res://scripts/hallway_check.gd").new())

# ---------------------------------------------------------------- where is where
## the tower's plan -> (along, across)
func local(p: Vector2) -> Vector2:
	return Vector2((p - o).dot(f), (p - o).dot(r))

## (along, across) -> the tower's plan
func plan(u: float, z: float) -> Vector2:
	return o + f * u + r * z

func world(u: float, y: float, z: float) -> Vector3:
	var p := plan(u, z)
	return Vector3(p.x, floor_y + y, p.y)

## the way you look (the walker's yaw) when facing along the hallway (+1) or home (-1)
func facing(dir: float) -> float:
	return atan2(-f.x * dir, -f.y * dir)

## is this place the hallway's (or its doorway's) rather than the tower's?
func holds(p: Vector2) -> bool:
	var q := local(p)
	if q.y < -0.45 or q.y > W + 0.45 or q.x > L + 0.5 or q.x < -0.45:
		return false
	return q.x > 0.05 or (open > 0.5 and absf(q.y - W / 2.0) < 0.36)

## through the door and out of the tower's own floor: the companions' walking grid keeps off it
func beyond(p: Vector2) -> bool:
	var q := local(p)
	return q.x > -0.2 and holds(p)

## the walker's collision here, or null where the tower has the say
func collide(p: Vector2):
	if not holds(p):
		return null
	var q := local(p)
	var mid := W / 2.0
	if q.x < 0.38:      # the doorway
		if open < 0.5:
			q.x = maxf(q.x, 0.36)
		else:
			q.y = clampf(q.y, mid - 0.15, mid + 0.17)
	if q.x >= 0.2:
		q.y = clampf(q.y, BODY, W - 0.12 - BODY) if q.x >= 0.38 else q.y
	for b in blocks:
		var edge := Vector2(clampf(q.x, b[0], b[1]), clampf(q.y, b[2], b[3]))
		var v := q - edge
		if v.length() >= BODY:
			continue
		if v.length() > 0.0001:
			q = edge + v.normalized() * BODY
		else:      # inside it: out by the walkway side
			q.y = b[3] + BODY if b[2] < mid else b[2] - BODY
	q.x = minf(q.x, L - BODY)
	if open > 0.1:      # the open leaf stands into the hallway
		var a := deg_to_rad(SWING) * smoothstep(0.0, 1.0, open)
		var tip := HINGE + Vector2(sin(a), cos(a)) * LEAF
		var on := Geometry2D.get_closest_point_to_segment(q, HINGE, tip)
		var v := q - on
		if v.length() < 0.2 and v.length() > 0.0001:
			q = on + v.normalized() * 0.2
	return plan(q.x, q.y)

# ---------------------------------------------------------------- what the tower's own door becomes
func _door() -> void:
	door.reparent(self, true)
	pivot.name = "BlueLeaf"
	door.add_child(pivot)
	pivot.position = Vector3(-0.365, 0.0, -0.03)
	for i in range(1521, 1547):      # the leaf and all that is on it; the oak case stays
		var n: Node = room.nodes.get("n%d" % i)
		if n != null and n.get_parent() == door:
			n.reparent(pivot, true)
	# its back, seen from the hallway: the same raised panels and a knob
	var blue: Material = (room.nodes["n1521"] as MeshInstance3D).get_active_material(0)
	var back := Node3D.new()
	pivot.add_child(back)
	back.position = -pivot.position
	for x in [[-0.25, -0.045], [0.045, 0.25]]:
		for y in [[0.2, 0.94], [1.07, 1.9]]:
			Castle.soft_box(back, Vector3(x[0] + 0.025, y[0] + 0.025, -0.044), Vector3(x[1] - 0.025, y[1] - 0.025, -0.028), 0.012, blue)
	for y in [0.32, 1.72]:
		Castle.box(back, Vector3(-0.35, y - 0.02, -0.038), Vector3(-0.08, y + 0.02, -0.029), Castle.mat("iron"))
	var brass := Castle.mat("brass")
	Castle.rod(back, Vector3(0.3, 1.0, -0.03), Vector3(0.3, 1.0, -0.075), 0.008, brass, 12)
	var knob := SphereMesh.new()
	knob.radius = 0.028
	knob.height = 0.056
	knob.radial_segments = 24
	knob.rings = 12
	Castle.part(back, knob, brass, Vector3(0.3, 1.0, -0.085))

## the den's wall was whole behind the door: a doorway is cut where the leaf covers it
func _cut_wall() -> void:
	var wall := room.nodes.get("n1496") as MeshInstance3D
	if wall == null:
		push_error("hallway: the den's wall n1496 is not in the model")
		return
	for mi in [wall] + wall.get_children().filter(func(c): return c is MeshInstance3D):
		_cut(mi)

func _cut(mi: MeshInstance3D) -> void:
	var to_me: Transform3D = global_transform.affine_inverse() * mi.global_transform
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv = a[Mesh.ARRAY_TEX_UV]
		var col = a[Mesh.ARRAY_COLOR]
		var ix = a[Mesh.ARRAY_INDEX]
		if ix == null or ix.is_empty():
			ix = PackedInt32Array(range(v.size()))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in range(0, ix.size() - 2, 3):
			var tri := []
			for k in 3:
				var i: int = ix[t + k]
				tri.append([to_me * v[i], v[i], n[i], uv[i] if uv != null else Vector2.ZERO, col[i] if col != null else Color.WHITE])
			var pieces := [tri]
			var box := AABB(tri[0][0], Vector3.ZERO).expand(tri[1][0]).expand(tri[2][0])
			if box.position.x < CUT[1] and box.end.x > CUT[0] and box.position.z < CUT[3] and box.end.z > CUT[2] and box.position.y < CUT[4]:
				var middle := _clip(_clip(tri, 2, CUT[2], 1.0), 2, CUT[3], -1.0)
				pieces = [_clip(tri, 2, CUT[2], -1.0), _clip(tri, 2, CUT[3], 1.0), _clip(middle, 1, CUT[4], 1.0), _clip(middle, 1, -0.001, -1.0)]
			for poly: Array in pieces:
				for k in range(1, poly.size() - 1):
					for c in [poly[0], poly[k], poly[k + 1]]:
						st.set_normal(c[2])
						if uv != null:
							st.set_uv(c[3])
						if col != null:
							st.set_color(c[4])
						st.add_vertex(c[1])
		if uv != null:
			st.generate_tangents()
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mi.mesh.surface_get_material(s))
	mi.mesh = out

# the part of a polygon on one side (`keep` +1: above) of a plane across `axis` of my own frame
static func _clip(poly: Array, axis: int, at: float, keep: float) -> Array:
	var out := []
	for i in poly.size():
		var a: Array = poly[i]
		var b: Array = poly[(i + 1) % poly.size()]
		var da: float = (a[0][axis] - at) * keep
		var db: float = (b[0][axis] - at) * keep
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var k := da / (da - db)
			out.append([a[0].lerp(b[0], k), a[1].lerp(b[1], k), (a[2] as Vector3).lerp(b[2], k).normalized(), (a[3] as Vector2).lerp(b[3], k), (a[4] as Color).lerp(b[4], k)])
	return out

# ---------------------------------------------------------------- materials: the castle's painted families
const PAINT := {"fir": ["boards", Color("7a5537"), 0.55], "walnut": ["timber", Color("4a3222"), 0.5], "cedar": ["timber", Color("7a4b2e"), 0.7],
	"honey": ["timber", Color("8d6438"), 0.62], "plaster": ["plaster", Color("d9c7a6"), 0.94], "panel": ["panel", Color("6e4329"), 0.68],
	"stone": ["stone", Color("a89c88"), 0.9], "moss": ["weave", Color("4f6238"), 0.98], "oxblood": ["weave", Color("5a2420"), 0.75],
	"wool": ["weave", Color("b0793e"), 0.97], "linen": ["weave", Color("d8ccb0"), 0.96], "ceiling": ["boards", Color("5c3d29"), 0.72]}

func m(key: String) -> StandardMaterial3D:
	if not mats.has(key):
		var p: Array = PAINT[key]
		var s := StandardMaterial3D.new()
		s.albedo_texture = load("res://model/wings/tex/paint_%s.jpg" % p[0])
		s.albedo_color = p[1]
		s.roughness = p[2]
		s.uv1_triplanar = true
		s.uv1_scale = Vector3.ONE * (0.8 if p[0] == "boards" else 1.0)
		mats[key] = s
	return mats[key]

# a box between two corners with softened edges
func soft(parent: Node3D, from: Vector3, to: Vector3, radius: float, key: String) -> MeshInstance3D:
	return Castle.soft_box(parent, from, to, radius, m(key))

func box(parent: Node3D, from: Vector3, to: Vector3, key: String) -> MeshInstance3D:
	return Castle.box(parent, from, to, m(key))

# a wall along x from u0 to u1, its two faces at z0 and z1, with openings [{x (from u0), w, sill, top, arch}]
func wall(u0: float, u1: float, z0: float, z1: float, openings: Array, key: String, high := TOP) -> MeshInstance3D:
	return Castle.part(hall, Castle.wall(u1 - u0, high, openings, z1 - z0), m(key), Vector3(u0, 0, z1))

func book_case(u0: float, u1: float, high: float, shelves: int) -> void:
	var d := 0.32
	box(hall, Vector3(u0, 0.0, 0.0), Vector3(u1, high, 0.025), "walnut")
	soft(hall, Vector3(u0 - 0.03, 0.0, 0.0), Vector3(u1 + 0.03, 0.11, d + 0.02), 0.012, "walnut")
	soft(hall, Vector3(u0 - 0.05, high - 0.03, 0.0), Vector3(u1 + 0.05, high + 0.07, d + 0.04), 0.025, "walnut")
	var count := maxi(1, roundi((u1 - u0) / 1.18))
	var wide := (u1 - u0) / count
	for i in count + 1:
		var x := clampf(u0 + i * wide, u0 + 0.03, u1 - 0.03)
		soft(hall, Vector3(x - 0.03, 0.1, 0.0), Vector3(x + 0.03, high, d + 0.012), 0.008, "honey")
	var step := (high - 0.14) / shelves
	for j in shelves:
		var y := 0.11 + j * step
		box(hall, Vector3(u0, y - 0.014, 0.02), Vector3(u1, y + 0.014, d), "honey")
		for i in count:
			_books(u0 + i * wide + 0.035, u0 + (i + 1) * wide - 0.035, y + 0.014, step - 0.05)

const INKS := ["6e2f2a", "27405c", "3e5a36", "6b4a2c", "8a6f30", "3a2a40", "8a5c36", "2f4a32", "7a3a24", "45506a", "a88a52"]
var spines := []      # [middle, size, colour] of every book on the hallway's own shelves: drawn as one

func _books(from: float, to: float, y: float, room_high: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(from * 1000.0) * 31 + int(y * 1000.0)
	var x := from + 0.004
	while x < to - 0.03:
		var w := rng.randf_range(0.022, 0.052)
		if x + w > to:
			break
		if rng.randf() < 0.05:
			x += rng.randf_range(0.04, 0.09)
			continue
		var h := minf(room_high, rng.randf_range(0.2, 0.34))
		var d := rng.randf_range(0.17, 0.24)
		var c := Color(INKS[rng.randi() % INKS.size()]).darkened(rng.randf_range(0.0, 0.18))
		spines.append([Vector3(x + w / 2.0, y + h / 2.0, 0.3 - d / 2.0), Vector3(w * 0.94, h, d), c])
		if rng.randf() < 0.55:
			for k in [0.16, 0.84]:
				spines.append([Vector3(x + w / 2.0, y + h * k, 0.3 + 0.0008), Vector3(w * 0.8, 0.007, 0.0016), Color("c9a455")])
		x += w

## one box drawn many times: books, balusters, whatever repeats
static func many(parent: Node3D, mesh: Mesh, mat: Material, places: Array, colours := []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		if mm.use_colors:
			mm.set_instance_color(i, colours[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.set_meta("places", places)      # a check reads them: a window-less run keeps no copy in the renderer
	parent.add_child(node)
	return node

var posts := []      # where balusters stand

func _balusters(u0: float, u1: float, z: float) -> void:
	var n := maxi(1, floori((u1 - u0) / 0.14))
	for i in n:
		posts.append(Transform3D(Basis.IDENTITY, Vector3(u0 + (i + 0.5) * (u1 - u0) / n, 0.1, z)))

# ---------------------------------------------------------------- the floor, the outer wall, the ceiling
func _shell() -> void:
	box(hall, Vector3(-0.02, -0.14, -0.02), Vector3(L, 0.0, W + 0.1), "fir")
	soft(hall, Vector3(0.0, -0.36, W - 0.04), Vector3(L, -0.13, W + 0.13), 0.03, "walnut")
	for i in 9:      # corbels under the lip
		var u := 0.5 + i * 2.05
		soft(hall, Vector3(u - 0.07, -0.62, W - 0.3), Vector3(u + 0.07, -0.3, W + 0.06), 0.05, "walnut")
	var seat: float = run.seat
	wall(-0.3, L + 0.2, -0.3, 0.0, [{"x": seat + 0.3, "w": 1.2, "sill": 0.0, "top": 1.95, "arch": true}], "plaster")
	# planks overhead once the way has closed in, and a beam every little way, the same cedar from end to end
	box(hall, Vector3(bay[0] - 0.05, CEIL, -0.02), Vector3(L + 0.25, CEIL + 0.08, W + 0.1), "ceiling")
	var u: float = bay[0] + 0.55
	while u < L - 0.3:
		soft(hall, Vector3(u - 0.06, CEIL - 0.13, 0.0), Vector3(u + 0.06, CEIL + 0.01, W - 0.1), 0.018, "cedar")
		u += 1.15
	soft(hall, Vector3(bay[0], CEIL - 0.08, 0.0), Vector3(L, CEIL + 0.01, 0.09), 0.02, "cedar")
	# where one kind of wall gives way to the next, a cedar frame with curved braces
	for i in 3:
		_frame(bay[i], CEIL - 0.14)

func _brace(from: Vector3, along: Vector3, down: float) -> void:
	var line := PackedVector3Array()
	for k in 13:
		var t := PI / 2.0 * k / 12.0
		line.append(from + along * (1.0 - cos(t)) + Vector3(0, -down * (1.0 - sin(t)), 0))
	Castle.part(hall, Castle.tube(line, 0.032, 10), m("cedar"))

func _frame(u: float, under: float) -> void:
	soft(hall, Vector3(u - 0.09, under, -0.0), Vector3(u + 0.09, under + 0.24, W - 0.08), 0.025, "cedar")
	for z in [[0.035, 1.0], [W - 0.15, -1.0]]:
		soft(hall, Vector3(u - 0.065, 0.0, z[0] - 0.04), Vector3(u + 0.065, under + 0.02, z[0] + 0.04), 0.016, "cedar")
		_brace(Vector3(u, under, z[0] + 0.04 * z[1]), Vector3(0, 0, 0.42 * z[1]), 0.42)

# your end: the wall round the blue door
func _start_end() -> void:
	var w := Castle.wall(W + 0.42, TOP, [{"x": 0.945 + 0.3, "w": 0.93, "sill": 0.0, "top": 2.07, "arch": false}], 0.1)
	var i := Castle.part(hall, w, m("plaster"), Vector3(0.0, 0.0, -0.3))
	i.rotation.y = -PI / 2.0
	# the oak case on this side, its lintel and a stone step; the jambs reach back to the den's wall
	for z in [[0.455, 0.52], [1.37, 1.435]]:
		soft(hall, Vector3(-0.1, 0.0, z[0]), Vector3(0.14, 2.13, z[1]), 0.012, "honey")
	soft(hall, Vector3(-0.1, 2.05, 0.43), Vector3(0.14, 2.16, 1.46), 0.015, "honey")
	soft(hall, Vector3(0.08, 2.16, 0.39), Vector3(0.17, 2.2, 1.5), 0.012, "honey")
	box(hall, Vector3(-0.1, -0.02, 0.49), Vector3(0.02, 0.006, 1.41), "honey")
	Castle.plaque(hall, "Wren Tower", Vector3(0.11, 2.4, W / 2.0), 90.0)
	# a peg rail with a cloak and a satchel by the door
	soft(hall, Vector3(0.1, 1.62, 1.54), Vector3(0.13, 1.72, 1.82), 0.008, "walnut")
	for z in [1.6, 1.76]:
		Castle.rod(hall, Vector3(0.12, 1.67, z), Vector3(0.19, 1.69, z), 0.011, Castle.mat("brass"), 12)
	var cloak := Castle.lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.02), Vector2(0.11, 0.35), Vector2(0.085, 0.72), Vector2(0.05, 0.95), Vector2(0.018, 1.03), Vector2(0.0, 1.05)], 28)
	var c := Castle.part(hall, cloak, m("moss"), Vector3(0.19, 0.62, 1.67))
	c.scale = Vector3(0.55, 1.0, 1.0)
	blocks.append([0.1, 0.27, 1.52, W])

func _rail(u0: float, u1: float, z: float) -> void:
	soft(hall, Vector3(u0, 0.955, z - 0.075), Vector3(u1, 1.045, z + 0.075), 0.035, "walnut")
	soft(hall, Vector3(u0, 0.03, z - 0.05), Vector3(u1, 0.11, z + 0.05), 0.018, "walnut")
	_balusters(u0 + 0.05, u1 - 0.05, z)

# ---------------------------------------------------------------- the open rail: bookcases behind you, the library beside you
func _rail_bay() -> void:
	var z := W - 0.045
	var step: float = (bay[0] - 0.2) / 3.0
	var at := [0.18]
	for i in 3:
		at.append(0.18 + step * (i + 1) if i < 2 else bay[0])
	for i in 3:
		_rail(at[i] + 0.06, at[i + 1] - 0.06, z)
	for i in 4:
		var u: float = at[i]
		if i < 3:
			soft(hall, Vector3(u - 0.065, -0.05, z - 0.07), Vector3(u + 0.065, 2.82, z + 0.07), 0.022, "walnut")
			soft(hall, Vector3(u - 0.085, 1.04, z - 0.09), Vector3(u + 0.085, 1.1, z + 0.09), 0.025, "walnut")
			soft(hall, Vector3(u - 0.09, 2.72, z - 0.09), Vector3(u + 0.09, 2.8, z + 0.09), 0.025, "walnut")
			_frame_open(u)
	soft(hall, Vector3(0.1, 2.8, z - 0.085), Vector3(bay[0] + 0.05, 2.96, z + 0.085), 0.025, "cedar")
	for i in 3:      # and a beam between each pair of posts
		soft(hall, Vector3(at[i] + step / 2.0 - 0.055, 2.82, 0.0), Vector3(at[i] + step / 2.0 + 0.055, 2.95, z), 0.018, "cedar")
	book_case(0.42, step + 0.02, 2.5, 6)
	book_case(step + 0.34, 2.0 * step + 0.06, 2.5, 6)
	book_case(2.0 * step + 0.36, bay[0] - 0.2, 2.5, 6)
	blocks.append([0.37, bay[0] - 0.15, 0.0, 0.34])
	# between the cases, a brass lamp bracket; on the rail, two candle jars
	for u in [step + 0.18, 2.0 * step + 0.21]:
		_sconce(Vector3(u, 1.72, 0.0), 0.0)
	for u in [1.05, 3.35]:
		_jar(Vector3(u, 1.045, z))
	# a rolling ladder on its brass rail, left where somebody stopped reading
	var brass := Castle.mat("brass")
	Castle.rod(hall, Vector3(0.45, 2.3, 0.37), Vector3(2.0 * step, 2.3, 0.37), 0.014, brass, 12)
	for x: float in [-0.2, 0.2]:
		var u := 2.95 + x
		Castle.rod(hall, Vector3(u, 0.05, 0.47), Vector3(u, 2.3, 0.37), 0.02, m("honey"), 16)
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.045
		wheel.bottom_radius = 0.045
		wheel.height = 0.035
		wheel.radial_segments = 24
		var k := Castle.part(hall, wheel, brass, Vector3(u, 0.045, 0.47))
		k.rotation.z = PI / 2.0
	for i in 7:
		var t := (i + 1) / 8.0
		soft(hall, Vector3(2.75, 0.05 + 2.25 * t - 0.012, 0.45 - 0.1 * t), Vector3(3.15, 0.05 + 2.25 * t + 0.012, 0.5 - 0.1 * t), 0.008, "honey")
	blocks.append([2.7, 3.2, 0.0, 0.5])

func _frame_open(u: float) -> void:
	soft(hall, Vector3(u - 0.065, 2.8, 0.0), Vector3(u + 0.065, 2.96, W - 0.05), 0.022, "cedar")
	_brace(Vector3(u, 2.8, W - 0.12), Vector3(0, 0, -0.42), 0.42)
	_brace(Vector3(u, 2.8, W - 0.05), Vector3(0.36 if u < 1.0 else 0.4, 0, 0), 0.4)
	if u > 1.0:
		_brace(Vector3(u, 2.8, W - 0.05), Vector3(-0.4, 0, 0), 0.4)

# a candle in a glass jar
func _jar(at: Vector3) -> void:
	var wax := Castle.plain(Color("efe3c4"), 0.5, 0.15)
	var body := Castle.lathe([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.021, 0.08), Vector2(0.0, 0.083)], 24)
	Castle.part(hall, body, wax, at + Vector3(0, 0.006, 0))
	var glass := Castle.lathe([Vector2(0.05, 0.0), Vector2(0.056, 0.02), Vector2(0.056, 0.14), Vector2(0.048, 0.155)], 24)
	var g := Castle.plain(Color(0.8, 0.88, 0.88, 0.2), 0.08)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	Castle.part(hall, glass, g, at).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Castle.part(hall, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.06, 0.012), Vector2(0.0, 0.012)], 24), Castle.mat("iron"), at)
	_flame(at + Vector3(0, 0.092, 0), 1.0)

func _flame(at: Vector3, size: float) -> void:
	flames.append(Castle.glow(hall, Vector2(0.028, 0.065) * size, Vector3(1.0, 0.62, 0.2), 3.5, 1.3, at, "flame"))
	Castle.glow(hall, Vector2(0.22, 0.22) * size, Vector3(1.0, 0.5, 0.18), 0.35, 2.2, at + Vector3(0, -0.04, 0))

# a small brass wall lamp with its own flame
func _sconce(at: Vector3, face: float) -> void:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = deg_to_rad(face)
	hall.add_child(g)
	var brass := Castle.mat("brass")
	Castle.part(g, Castle.lathe([Vector2(0.0, -0.012), Vector2(0.045, -0.008), Vector2(0.03, 0.008), Vector2(0.0, 0.012)], 24), brass).rotation.x = PI / 2.0
	var arm := PackedVector3Array()
	for k in 9:
		var t := PI / 2.0 * k / 8.0
		arm.append(Vector3(0, -0.05 * sin(2.0 * t), 0.12 * sin(t)))
	Castle.part(g, Castle.tube(arm, 0.007, 10), brass)
	Castle.part(g, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.04, 0.008), Vector2(0.042, 0.016), Vector2(0.0, 0.018)], 24), brass, Vector3(0, -0.008, 0.12))
	Castle.part(g, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.012, 0.07), Vector2(0.0, 0.072)], 24), Castle.plain(Color("efe3c4"), 0.5, 0.2), Vector3(0, 0.008, 0.12))
	_flame(at + Basis(Vector3.UP, deg_to_rad(face)) * Vector3(0, 0.105, 0.12), 0.9)

# ---------------------------------------------------------------- tall arches
func _arch_bay() -> void:
	var a: float = bay[0]
	var b: float = bay[1]
	var wide := (b - a - 0.7) / 2.0
	var holes := []
	for i in 2:
		holes.append({"x": 0.25 + wide / 2.0 + i * (wide + 0.2), "w": wide, "sill": 0.0, "top": 2.42, "arch": true})
	wall(a, b, W - 0.12, W + 0.1, holes, "plaster")
	for h in holes:
		var x: float = a + h.x
		var s := Castle.part(hall, Castle.surround(h.w, h.top, 0.09, 0.035), m("stone"), Vector3(x, 0.0, W - 0.12))
		s.rotation.y = PI
		_rail(x - wide / 2.0, x + wide / 2.0, W - 0.01)
	# the last of the shelves: a low case with things on it
	book_case(a + 0.3, b - 0.95, 1.2, 3)
	blocks.append([a + 0.25, b - 0.9, 0.0, 0.34])
	_jar(Vector3(a + 0.62, 1.27, 0.17))
	var y := 1.27
	for i in 3:
		var w := 0.28 - 0.03 * i
		var book := soft(hall, Vector3(-w / 2.0, 0.0, -0.095), Vector3(w / 2.0, 0.045, 0.095), 0.008, ["oxblood", "moss", "wool"][i])
		book.position += Vector3(b - 1.45, y, 0.17)
		book.rotation.y = 0.25 * i - 0.2
		y += 0.045
	_picture(Vector3(b - 0.5, 1.62, 0.0), 0.0, 0)

func _picture(at: Vector3, face: float, which: int) -> void:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = deg_to_rad(face)
	hall.add_child(g)
	var s := StandardMaterial3D.new()
	s.albedo_texture = _painting(which)
	s.roughness = 0.8
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.49)
	Castle.part(g, q, s, Vector3(0, 0, 0.026))
	Castle.part(g, Castle.surround(0.36, 0.49, 0.05, 0.034, false), Castle.mat("brass"), Vector3(0, -0.245, 0.0))
	Castle.box(g, Vector3(-0.23, -0.295, 0.0), Vector3(0.23, -0.245, 0.034), Castle.mat("brass"))

# a small painting of the country outside, in flat soft colour: 0 the point and its light at evening, 1 the cedars under
# the moon, 2 the sea in a blow
static func _painting(which: int) -> ImageTexture:
	var wide := 192
	var high := 256
	var img := Image.create(wide, high, false, Image.FORMAT_RGB8)
	var skies := [[Color("56608a"), Color("e8b48a")], [Color("101a34"), Color("3c5a72")], [Color("3a4654"), Color("93a2a4")]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + which
	var level := int(high * (0.6 if which != 1 else 0.68))
	for y in level:
		var c: Color = (skies[which][0] as Color).lerp(skies[which][1], pow(float(y) / level, 1.4))
		img.fill_rect(Rect2i(0, y, wide, 1), c)
	var disc := func(at: Vector2, radius: float, c: Color) -> void:
		for y in range(int(at.y - radius), int(at.y + radius) + 1):
			var half := sqrt(maxf(0.0, radius * radius - (y - at.y) * (y - at.y)))
			if half > 0.5 and y >= 0 and y < high:
				img.fill_rect(Rect2i(int(at.x - half), y, int(half * 2.0), 1), c)
	disc.call(Vector2(134, 54 if which == 1 else 112), 17.0, [Color("ffd9a0"), Color("dfe6f4"), Color("b9c4c4")][which])
	for i in 9:      # long soft clouds
		var y := rng.randi_range(14, level - 40)
		var x := rng.randi_range(-20, wide - 40)
		for k in 7:
			disc.call(Vector2(x + k * 11, y + rng.randf_range(-3, 3)), rng.randf_range(5, 10), (skies[which][1] as Color).lerp(skies[which][0], 0.35).lightened(0.08))
	var water := [Color("2f4a66"), Color("16262c"), Color("24414a")]
	for y in range(level, high):
		img.fill_rect(Rect2i(0, y, wide, 1), (water[which] as Color).lightened(0.14 * (1.0 - float(y - level) / (high - level))))
	if which == 1:
		for row in 3:      # three ranks of cedars, darker as they come near
			var x := -6
			while x < wide:
				var foot := level + 8 + row * 26
				var tall := rng.randi_range(46, 96) - row * 6
				for k in tall:
					var half := int(1.0 + 0.2 * k * (0.7 + 0.3 * float(k % 11) / 11.0))
					img.fill_rect(Rect2i(x - half, foot - tall + k, half * 2, 1), Color("24413c").darkened(0.28 * row))
				x += rng.randi_range(16, 30)
			img.fill_rect(Rect2i(0, level + 8 + row * 26, wide, high), Color("24413c").darkened(0.28 * row + 0.1))
	else:
		for i in 90:      # the light on the water
			var y := rng.randi_range(level + 3, high - 6)
			var long := rng.randi_range(6, 26)
			img.fill_rect(Rect2i(rng.randi_range(0, wide - long), y, long, 2 if which == 0 else 3), (skies[which][1] as Color).darkened(rng.randf_range(0.0, 0.35)))
		for x in range(0, 86):      # the headland
			var top := level - 34 + int(0.004 * x * x + 3.0 * sin(x * 0.21))
			img.fill_rect(Rect2i(x, top, 1, maxi(0, level + 14 - top)), Color("2c3a30"))
		img.fill_rect(Rect2i(30, level - 70, 10, 38), Color("e9e1cf"))
		img.fill_rect(Rect2i(28, level - 78, 14, 9), Color("5a2f2a"))
		disc.call(Vector2(35, level - 66), 3.5, Color("ffd98a"))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# panelling to the waist with its rail
func _wainscot(u0: float, u1: float, z: float, out: float) -> void:
	soft(hall, Vector3(u0, 0.0, minf(z, z + 0.022 * out)), Vector3(u1, 0.94, maxf(z, z + 0.022 * out)), 0.006, "panel")
	soft(hall, Vector3(u0, 0.93, minf(z, z + 0.05 * out)), Vector3(u1, 0.985, maxf(z, z + 0.05 * out)), 0.018, "walnut")
	soft(hall, Vector3(u0, 0.0, minf(z, z + 0.036 * out)), Vector3(u1, 0.12, maxf(z, z + 0.036 * out)), 0.012, "walnut")
	var n := maxi(1, floori((u1 - u0) / 0.5))
	for i in n + 1:
		var u := clampf(u0 + i * (u1 - u0) / n, u0 + 0.03, u1 - 0.03)
		soft(hall, Vector3(u - 0.028, 0.1, minf(z, z + 0.034 * out)), Vector3(u + 0.028, 0.94, maxf(z, z + 0.034 * out)), 0.008, "walnut")

# ---------------------------------------------------------------- fewer and narrower windows
func _window_bay() -> void:
	var a: float = bay[1]
	var b: float = bay[2]
	var holes := [{"x": 0.85, "w": 0.78, "sill": 0.98, "top": 2.25, "arch": true}, {"x": 2.25, "w": 0.46, "sill": 1.12, "top": 2.1, "arch": true}]
	wall(a, b, W - 0.12, W + 0.1, holes, "plaster")
	var iron := Castle.mat("iron")
	for h in holes:
		var x: float = a + h.x
		var s := Castle.part(hall, Castle.surround(h.w, h.top - h.sill, 0.08, 0.035), m("stone"), Vector3(x, h.sill, W - 0.12))
		s.rotation.y = PI
		soft(hall, Vector3(x - h.w / 2.0 - 0.1, h.sill - 0.06, W - 0.18), Vector3(x + h.w / 2.0 + 0.1, h.sill + 0.004, W + 0.02), 0.02, "stone")
		for dx in ([-h.w / 6.0, h.w / 6.0] if h.w > 0.6 else [0.0]):
			Castle.rod(hall, Vector3(x + dx, h.sill, W), Vector3(x + dx, h.top - 0.06, W), 0.008, iron, 8)
		var y: float = h.sill + 0.3
		while y < h.top - h.w / 2.0 + 0.1:
			Castle.rod(hall, Vector3(x - h.w / 2.0, y, W), Vector3(x + h.w / 2.0, y, W), 0.008, iron, 8)
			y += 0.3
	_wainscot(a + 0.07, b - 0.07, W - 0.12, -1.0)
	book_case(a + 0.28, a + 1.38, 0.9, 2)
	blocks.append([a + 0.23, a + 1.43, 0.0, 0.34])
	_wainscot(a + 1.5, b - 0.07, 0.0, 1.0)
	_picture(Vector3(a + 2.0, 1.55, 0.0), 0.0, 1)
	_picture(Vector3(a + 2.55, 1.55, 0.0), 0.0, 2)
	# a jug of dried sea lavender on the low case
	var jug := Castle.lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.005), Vector2(0.078, 0.08), Vector2(0.055, 0.15), Vector2(0.028, 0.19), Vector2(0.04, 0.215), Vector2(0.033, 0.213), Vector2(0.0, 0.2)], 28)
	Castle.part(hall, jug, Castle.plain(Color("4e6d78"), 0.35), Vector3(a + 0.65, 0.97, 0.17))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bud := SphereMesh.new()
	bud.radius = 0.014
	bud.height = 0.036
	bud.radial_segments = 10
	bud.rings = 5
	for i in 11:
		var root := Vector3(a + 0.65, 1.17, 0.17)
		var tip := root + Vector3(rng.randf_range(-0.11, 0.11), rng.randf_range(0.1, 0.22), rng.randf_range(-0.07, 0.08))
		Castle.rod(hall, root, tip, 0.0022, Castle.plain(Color("6f7048"), 0.9), 6)
		Castle.part(hall, bud, Castle.plain(Color("76608c").darkened(rng.randf() * 0.2), 0.9), tip)

# ---------------------------------------------------------------- the ordinary passage: two doors, the window seat, lanterns
func _plain_bay() -> void:
	var a: float = bay[2]
	var seat: float = run.seat
	wall(a, L + 0.2, W - 0.12, W + 0.1, [], "plaster")
	var down: float = run.doors.down.at * L
	var charms: float = run.doors.charms.at * L
	var west: float = run.doors.west.at * L
	var roof: float = run.doors.roof.at * L
	Castle.door_at(hall, Vector3(down, 0.0, W - 0.155), 180.0, 0.9, 2.08, run.doors.down.sign)
	Castle.door_at(hall, Vector3(roof, 0.0, W - 0.155), 180.0, 0.8, 2.08, run.doors.roof.sign)
	Castle.door_at(hall, Vector3(charms, 0.0, 0.035), 0.0, 0.88, 2.08, run.doors.charms.sign)
	Castle.door_at(hall, Vector3(west, 0.0, 0.035), 0.0, 0.8, 2.08, run.doors.west.sign)
	_wainscot(a + 0.1, down - 0.64, W - 0.12, -1.0)
	_wainscot(down + 0.64, roof - 0.56, W - 0.12, -1.0)
	_wainscot(roof + 0.56, L - 0.05, W - 0.12, -1.0)
	_wainscot(a + 0.1, seat - 0.72, 0.0, 1.0)
	_seat(seat)
	# a rope across the west wing's door, hung from two brass posts against its surround
	var brass := Castle.mat("brass")
	var rope := PackedVector3Array()
	for k in 17:
		var t := k / 16.0
		rope.append(Vector3(lerpf(west - 0.52, west + 0.52, t), 0.92 - 0.17 * sin(PI * t), 0.17))
	Castle.part(hall, Castle.tube(rope, 0.018, 12), m("oxblood"))
	for x in [west - 0.52, west + 0.52]:
		Castle.rod(hall, Vector3(x, 0.0, 0.17), Vector3(x, 0.94, 0.17), 0.016, brass, 16)
		Castle.part(hall, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.06, 0.025), Vector2(0.0, 0.03)], 28), brass, Vector3(x, 0.0, 0.17))
		var cap := SphereMesh.new()
		cap.radius = 0.028
		cap.height = 0.056
		cap.radial_segments = 24
		cap.rings = 12
		Castle.part(hall, cap, brass, Vector3(x, 0.95, 0.17))
	for d in [charms, west]:
		blocks.append([d - 0.56, d + 0.56, 0.0, 0.15])
	blocks.append([west - 0.55, west + 0.55, 0.0, 0.22])
	blocks.append([down - 0.6, down + 0.6, W - 0.26, W])
	# a long runner down the middle
	var rug := StandardMaterial3D.new()
	rug.albedo_texture = load("res://model/wings/tex/paint_rug.jpg")
	rug.albedo_color = Color(0.92, 0.85, 0.8)
	rug.roughness = 0.97
	var q := PlaneMesh.new()
	q.size = Vector2(0.86, L - 0.75 - (bay[1] + 0.35))
	var run_ := Castle.part(hall, q, rug, Vector3((L - 0.75 + bay[1] + 0.35) / 2.0, 0.006, W / 2.0))
	run_.rotation.y = PI / 2.0
	run_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _seat(u: float) -> void:
	# the recess's back with its tall window onto the sea
	var back := Castle.wall(1.24, 2.0, [{"x": 0.62, "w": 1.0, "sill": 0.55, "top": 1.85, "arch": true}], 0.05)
	Castle.part(hall, back, m("plaster"), Vector3(u - 0.62, 0.0, -0.3))
	pane = ShaderMaterial.new()
	pane.shader = load("res://shaders/hall_outside.gdshader")
	pane.set_shader_parameter("glass", 1.0)
	var q := QuadMesh.new()
	q.size = Vector2(1.04, 1.34)
	Castle.part(hall, q, pane, Vector3(u, 1.2, -0.34)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var iron := Castle.mat("iron")
	for x in [-0.167, 0.167]:
		Castle.rod(hall, Vector3(u + x, 0.55, -0.305), Vector3(u + x, 1.78, -0.305), 0.008, iron, 8)
	for y in [0.88, 1.2, 1.5]:
		Castle.rod(hall, Vector3(u - 0.5, y, -0.305), Vector3(u + 0.5, y, -0.305), 0.008, iron, 8)
	Castle.part(hall, Castle.surround(1.0, 1.3, 0.07, 0.03), m("stone"), Vector3(u, 0.55, -0.29))
	soft(hall, Vector3(u - 0.58, 0.51, -0.31), Vector3(u + 0.58, 0.565, -0.22), 0.018, "stone")
	Castle.part(hall, Castle.surround(1.2, 1.95, 0.1, 0.04), m("stone"), Vector3(u, 0.0, 0.0))
	# the bench: a panelled front, a moss velvet cushion, two pillows, a folded wool throw and baskets under it
	soft(hall, Vector3(u - 0.6, 0.33, -0.3), Vector3(u + 0.6, 0.39, 0.15), 0.014, "honey")
	for x in [-0.57, 0.0, 0.57]:
		soft(hall, Vector3(u + x - 0.03, 0.0, 0.07), Vector3(u + x + 0.03, 0.34, 0.13), 0.012, "honey")
	soft(hall, Vector3(u - 0.59, 0.385, -0.285), Vector3(u + 0.59, 0.475, 0.145), 0.04, "moss")
	for x in [[-0.4, 0.2, "oxblood"], [0.44, -0.25, "linen"]]:
		var p := soft(hall, Vector3(-0.16, -0.13, -0.06), Vector3(0.16, 0.13, 0.06), 0.058, x[2])
		p.position += Vector3(u + x[0], 0.6, -0.2)
		p.rotation = Vector3(-0.2, x[1], x[1] * 0.4)
	for i in 3:
		soft(hall, Vector3(u + 0.1 - 0.008 * i, 0.475 + 0.028 * i, -0.12 + 0.006 * i), Vector3(u + 0.45 + 0.008 * i, 0.506 + 0.028 * i, 0.13), 0.014, "wool")
	soft(hall, Vector3(u + 0.13, 0.28, 0.135), Vector3(u + 0.42, 0.51, 0.16), 0.01, "wool")
	for x in [-0.29, 0.29]:
		var basket := Castle.lathe([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.19, 0.2), Vector2(0.2, 0.22), Vector2(0.17, 0.21), Vector2(0.0, 0.19)], 28)
		var k := Castle.part(hall, basket, m("honey"), Vector3(u + x, 0.0, -0.08))
		k.scale = Vector3(1.2, 1.0, 0.95)
		soft(hall, Vector3(u + x - 0.15, 0.17, -0.2), Vector3(u + x + 0.15, 0.26, 0.04), 0.04, "linen" if x < 0.0 else "oxblood")
	blocks.append([u - 0.62, u + 0.62, -0.3, 0.15])

# ---------------------------------------------------------------- the stair head: down to the Entrance Hall
func _stair_head() -> void:
	var mid := 1.0
	var w := Castle.wall(W + 0.5, TOP, [{"x": mid + 0.3, "w": 1.24, "sill": 0.0, "top": 2.18, "arch": true}], 0.18)
	var i := Castle.part(hall, w, m("plaster"), Vector3(L, 0.0, -0.3))
	i.rotation.y = -PI / 2.0
	var s := Castle.part(hall, Castle.surround(1.24, 2.18, 0.12, 0.05), m("stone"), Vector3(L, 0.0, mid))
	s.rotation.y = -PI / 2.0
	Castle.plaque(hall, run.doors.far.sign, Vector3(L - 0.03, 2.44, mid), -90.0)
	# the stair going down, stone treads between plastered walls, to a landing with its own lamp
	var z0 := mid - 0.68
	var z1 := mid + 0.68
	box(hall, Vector3(L, -0.16, z0), Vector3(L + 0.42, 0.0, z1), "stone")
	for k in 8:
		var u := L + 0.42 + k * 0.29
		var y := -0.175 * (k + 1)
		box(hall, Vector3(u, y - 0.4, z0), Vector3(u + 0.29, y - 0.035, z1), "stone")
		soft(hall, Vector3(u - 0.025, y - 0.04, z0), Vector3(u + 0.29, y, z1), 0.016, "stone")
	var far := L + 0.42 + 8 * 0.29
	box(hall, Vector3(far, -1.75, z0), Vector3(far + 1.1, -1.4, z1), "stone")
	for z in [[z0 - 0.15, z0], [z1, z1 + 0.15]]:
		box(hall, Vector3(L + 0.1, -1.8, z[0]), Vector3(far + 1.25, 2.7, z[1]), "plaster")
	box(hall, Vector3(far + 1.1, -1.8, z0), Vector3(far + 1.25, 2.7, z1), "plaster")
	var roof := box(hall, Vector3(-1.9, -0.06, -0.69), Vector3(1.9, 0.06, 0.69), "ceiling")
	roof.position = Vector3(L + 1.95, 1.72, mid)
	roof.rotation.z = -0.4
	var iron := Castle.mat("iron")
	for z in [z0 + 0.07, z1 - 0.07]:
		Castle.rod(hall, Vector3(L + 0.35, 0.92, z), Vector3(far + 0.15, -0.5, z), 0.022, m("walnut"), 16)
		for k in 4:
			var t := k / 3.0
			var at := Vector3(L + 0.35, 0.92, z).lerp(Vector3(far + 0.15, -0.5, z), t)
			Castle.rod(hall, at, at + Vector3(0, 0, 0.075 * (-1.0 if z < mid else 1.0)), 0.007, iron, 8)
	# the dark way on from the landing: toward the hall below
	var door_ := Castle.part(hall, Castle.slab(0.86, 1.9, 0.04), Castle.plain(Color(0.14, 0.09, 0.06), 0.95), Vector3(far + 1.085, -1.4, mid))
	door_.rotation.y = -PI / 2.0
	var arch := Castle.part(hall, Castle.surround(0.86, 1.9, 0.11, 0.04), m("stone"), Vector3(far + 1.09, -1.4, mid))
	arch.rotation.y = -PI / 2.0
	var lamp := Castle.lantern(hall, Vector3(far + 1.1, 0.75, mid), -90.0)
	lamp.light_energy = 1.5
	lamp.omni_range = 6.0
	lamps.append([lamp, 1.5, L + 1.5, 6.0, 0.0])

# ---------------------------------------------------------------- books, balusters and the rest drawn together
func _gather() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var paper := StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo = true
	paper.roughness = 0.75
	many(hall, cube, paper, spines.map(func(b): return Transform3D(Basis.from_scale(b[1]), b[0])), spines.map(func(b): return b[2]))
	var turned := Castle.lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.06), Vector2(0.017, 0.11), Vector2(0.031, 0.27), Vector2(0.036, 0.42),
		Vector2(0.018, 0.62), Vector2(0.019, 0.76), Vector2(0.029, 0.82), Vector2(0.029, 0.856)], 24)
	many(hall, turned, m("walnut"), posts)
	var still := hall.find_children("*", "MeshInstance3D", true, false).filter(func(n):
		return not n.has_meta("soft") and n.material_override is StandardMaterial3D and n.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)
	Castle.merge(hall, still, 3.5)
	for n in still:
		n.queue_free()

# ---------------------------------------------------------------- light
func _lamp(at: Vector3, energy: float, reach: float, u_reach: float, c := AMBER, shade := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = shade
	l.shadow_bias = 0.04
	l.light_specular = 0.3
	hall.add_child(l)
	lamps.append([l, energy, at.x, u_reach, randf() * 40.0 if c == AMBER else -1.0])
	return l

func _lamps() -> void:
	var step: float = (bay[0] - 0.2) / 3.0
	door_lamp = _lamp(Vector3(step + 0.18, 1.95, 0.55), 0.55, 3.4, 5.0)
	# the glow of the room below on your boards and posts: the gallery never drops to black
	rail_light = _lamp(Vector3(3.5, 2.4, W - 0.3), 0.6, 4.6, 5.0, Color("ffc890"))
	var seat: float = run.seat
	for l in [[Vector3((bay[0] + bay[1]) / 2.0, 1.95, W - 0.12), 180.0, 0.75], [Vector3(L - 0.6 - 2.0 * LANTERN_GAP, 1.95, 0.0), 0.0, 0.8],
			[Vector3(seat, 2.28, 0.0), 0.0, 0.8], [Vector3(L - 0.6 - LANTERN_GAP, 1.98, W - 0.12), 180.0, 0.7],
			[Vector3(L - 0.6, 1.95, W - 0.12), 180.0, 0.8]]:
		var at: Vector3 = l[0]
		var light := Castle.lantern(hall, at, l[1])
		light.light_color = AMBER
		light.light_energy = l[2]
		light.omni_range = 3.8
		light.light_specular = 0.3
		lamps.append([light, l[2], at.x, 4.6, randf() * 40.0])      # eight lamps of the whole walk lit at once, or so
		flames.append(Castle.glow(hall, Vector2(0.045, 0.085), Vector3(1.0, 0.65, 0.25), 3.0, 1.4, at + Basis(Vector3.UP, deg_to_rad(l[1])) * Vector3(0, -0.04, 0.19), "flame"))

# ---------------------------------------------------------------- sound: the library carried up, fading as the way closes
func _sound(file: String, db: float, at: Vector3, reach: float, ends: float, size := 2.0) -> AudioStreamPlayer3D:
	var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % file)
	s.loop = true
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.position = at
	p.volume_db = db
	p.unit_size = size
	p.max_db = 0.0
	p.max_distance = reach
	p.bus = Settings.bus_for(file)
	hall.add_child(p)
	sounds.append([p, db, ends])
	return p

func _sounds() -> void:
	var lib: Vector3 = below.position
	_sound("wings/fire/fire_hearth", -4.0, lib + Vector3(-8.2, 1.2, 5.0), 24.0, 13.5, 6.0)
	_sound("wings/castle/clock_tick", -13.0, lib + Vector3(6.5, 6.0, 8.0), 18.0, 12.0, 4.0)
	# rain on the great windows, and on the pane by the seat: both follow the weather
	var sky: Node = room.get_node("Sky")
	sky.adopt(_sound("rain_window_steady", -10.0, lib + Vector3(0.0, 8.5, 10.6), 17.0, 0.0, 4.0), true)
	sky.adopt(_sound("rain_window_steady", -9.0, Vector3(run.seat, 1.2, -0.2), 5.5, 0.0, 1.2), true)

# ---------------------------------------------------------------- what you can use
func _things() -> void:
	var seat: float = run.seat
	var down: float = run.doors.down.at * L
	things = [
		{"id": "run:far", "at": Vector3(L, 1.0, 1.0), "range": 1.6, "words": "go down the stair to the Entrance Hall", "half": Vector3(0.05, 0.9, 0.5)},
		{"id": "run:down", "at": Vector3(down, 1.1, W - 0.16), "range": 1.5, "words": "go down to the Library", "half": Vector3(0.4, 0.9, 0.04)},
		{"id": "run:roof", "at": Vector3(run.doors.roof.at * L, 1.1, W - 0.16), "range": 1.5, "words": "go up to the roofs", "half": Vector3(0.36, 0.9, 0.04)},
		{"id": "run:charms", "at": Vector3(run.doors.charms.at * L, 1.1, 0.06), "range": 1.5, "words": "try the Charms door", "half": Vector3(0.38, 0.9, 0.04)},
		{"id": "run:west", "at": Vector3(run.doors.west.at * L, 1.1, 0.06), "range": 1.5, "words": "go out to the Great Stair" if run.doors.west.has("to") else "try the West Wing door", "half": Vector3(0.34, 0.9, 0.04)},
		{"id": "run:seat", "at": Vector3(seat, 0.55, -0.05), "range": 1.7, "words": "sit in the window seat", "half": Vector3(0.55, 0.2, 0.18)},
		{"id": "run:rail", "at": Vector3(bay[0] / 2.0, 1.02, W - 0.05), "range": 1.35, "words": "look down into the library", "half": Vector3(bay[0] / 2.0 - 0.3, 0.06, 0.07)},
	]

## what you are looking at here: of the things near enough, the one nearest the middle of your view
func look() -> String:
	var best := ""
	var least := 1e9
	var cam: Vector3 = me.position
	var ahead: Vector3 = -me.global_basis.z
	var to_me := global_transform.affine_inverse()
	var eye := to_me * cam
	var dir := (to_me.basis * ahead).normalized()
	for t in things:
		var p: Vector3 = t.at
		for k in 3:      # the point of it nearest your line of sight
			p = (eye + dir * maxf(0.1, dir.dot(p - eye))).clamp(t.at - t.half, t.at + t.half)
		var d := eye.distance_to(p)
		if eye.distance_to(eye.clamp(t.at - t.half, t.at + t.half)) > t.range or d < 0.001:
			continue
		var turn := acos(clampf(dir.dot((p - eye) / d), -1.0, 1.0))
		if turn < 0.42 and turn + d * 0.004 < least:
			least = turn + d * 0.004
			best = t.id
	for who in followers:
		var to: Vector3 = room.folk.figures[who].node.global_position + Vector3.UP * 1.25 - cam
		if to.length() < 2.0:
			var turn := ahead.angle_to(to)
			if turn < 0.4 and turn < least:
				least = turn
				best = "run:who:" + who
	return best

func words(id: String) -> String:
	if id.begins_with("run:who:"):
		var who := id.get_slice(":", 2)
		return "talk to %s      F   send her back" % room.NAMES[who]
	for t in things:
		if t.id == id:
			return t.words
	return ""

func note(text: String) -> void:
	room.speech.text = text
	room.speech.modulate.a = 1.0
	room.speech_t = clampf(2.5 + text.length() * 0.05, 4.0, 9.0)

func use(id: String) -> void:
	if id.begins_with("run:who:"):
		_remark(id.get_slice(":", 2))
		return
	match id:
		"run:far", "run:down", "run:roof":
			var d: Dictionary = run.doors[id.get_slice(":", 1)]
			if id != "run:far":
				me.hands.sound("door_creak_open.ogg", -8.0)
			if followers.has("elenwe") and followers.elenwe.phase == "with":      # she walks the rest of the castle with you (companion_walk.gd)
				WalkWith.begin(room)
			Castle.travel(room, d.to)
		"run:charms", "run:west":
			var d: Dictionary = run.doors[id.get_slice(":", 1)]
			if d.has("to") and not d.has("closed"):      # the West Wing door is the Great Stair's arch now (FWI-319): out onto its Wren Landing
				me.hands.sound("door_creak_open.ogg", -8.0)
				Castle.travel(room, d.to)
			else:
				me.hands.sound("beam_creak_1.ogg", -8.0)
				note(d.closed)
		"run:rail":
			note(run.rail)
		"run:seat":
			var u: float = run.seat
			var eye := world(u + 0.3, 1.17, 0.07)
			var out := world(u - 0.1, 1.02, -2.0)
			me.hands.sit({"id": "run:seat", "eye": func(): return eye, "look": func(): return out, "ok": func(): return holds(me.pos), "out": plan(u, 0.75)})

## F on one who walks with you: she goes home
func send_back(who: String) -> void:
	if followers.has(who):
		followers[who].phase = "home"
		followers[who].path = []

# ---------------------------------------------------------------- those who walk it with you
## called each frame by circle_walk.gd for a figure whose mode is "hall": moves her, and says whether she walked
func step(who: String, g: Dictionary, dt: float) -> bool:
	if not followers.has(who):
		return false
	var w: Dictionary = followers[who]
	if w.path.is_empty() and w.phase == "with":
		var you := local(me.pos)
		var her := local(g.at)
		var gap := you.x - her.x
		var lane := W / 2.0 - 0.3 if you.y > W / 2.0 else W / 2.0 + 0.4
		if absf(gap) > 1.25 or g.at.distance_to(me.pos) < 0.5:
			var goal := Vector2(clampf(you.x - (signf(gap) if absf(gap) > 0.05 else 1.0) * 1.05, 0.75, L - 0.7), lane)
			var next := her.move_toward(goal, PACE * (1.45 if absf(gap) > 4.0 else 1.0) * dt)
			var held: Variant = collide(plan(next.x, next.y))
			var to: Vector2 = held if held != null else plan(next.x, next.y)
			var moved: Vector2 = to - g.at
			if moved.length() > 0.001:
				g.at = to
				g.yaw = lerp_angle(g.yaw, atan2(-moved.x, -moved.y), 1.0 - exp(-8.0 * dt))
				return true
		var face: Vector2 = me.pos - g.at
		g.yaw = lerp_angle(g.yaw, atan2(-face.x, -face.y), 1.0 - exp(-4.0 * dt))
		return false
	if w.path.is_empty():
		return false
	var to: Vector2 = w.path[0] - g.at
	var far := PACE * dt
	if to.length() <= far:
		g.at = w.path[0]
		w.path.remove_at(0)
	else:
		g.at += to.normalized() * far
		g.yaw = lerp_angle(g.yaw, atan2(-to.x, -to.y), 1.0 - exp(-8.0 * dt))
	return true

func _company() -> void:
	var folk = room.folk
	if folk == null or room.together == null:
		return
	var you := local(me.pos)
	var inside := holds(me.pos) and you.x > 0.7
	var home_again := not holds(me.pos) and you.x < -0.15
	var mid := W / 2.0
	for who in folk.figures:
		var g: Dictionary = folk.figures[who]
		if not followers.has(who):
			if inside and g.mode in ["coming", "with_you"] and not room.together.busy:
				var path := []
				if not holds(g.at):
					path = folk._route(g.at, plan(-0.55, mid), null, 0.7, who)
					path.append(plan(-0.3, mid))
				path.append(plan(0.75, mid + 0.1))
				g.mode = "hall"
				g.path = []
				followers[who] = {"path": path, "phase": "in"}
			continue
		var w: Dictionary = followers[who]
		if g.mode != "hall":      # a moment has taken her
			followers.erase(who)
			continue
		if w.phase in ["in", "with"]:
			if w.phase == "in" and w.path.is_empty():
				w.phase = "with"
			if home_again:
				w.phase = "out"
				w.path = []
		if w.phase in ["out", "home"] and w.path.is_empty():
			if local(g.at).x > -0.2:
				w.path = [plan(0.75, mid + 0.1), plan(-0.5, mid)]
				if local(g.at).x > 0.85:
					w.path.push_front(plan(0.95, mid + 0.1))
			else:      # back in the tower: the room's own walking takes over
				followers.erase(who)
				if w.phase == "home":
					folk._set_off(g, g.at, folk.home_point(g), "going")
				else:
					folk._set_off(g, g.at, me.pos + (g.at - me.pos).normalized() * 0.75, "coming")
		elif w.phase == "out" and inside:
			w.phase = "with"
			w.path = []

## each one's library lines, with the stretch of the hallway each belongs to: Elenwe's from data/castle.json, Juniper's
## from her own pack (web/shared/companions/juniper.json "hallway", by way of data/together.json)
func lines_of(who: String) -> Array:
	if who == "elenwe":
		return run.remarks
	var mine: Dictionary = room.together.data.extra[who].get("hallway", {})
	var out := []
	for s in [["rail", 1.2, bay[0]], ["arches", bay[0], bay[1]], ["windows", bay[1], L]]:
		for t in mine.get(s[0], []):
			out.append({"from": s[1], "to": s[2], "line": t})
	return out

## one of those walking it with you says something about where you are; `asked`: you spoke to her
func _remark(asked := "") -> void:
	if room.together.busy:
		return
	var here := local(me.pos).x
	var who_all := followers.keys().filter(func(w): return followers[w].phase == "with" and (asked == "" or w == asked))
	who_all.sort_custom(func(a, _b): return a != spoke)      # turn and turn about
	for who: String in who_all:
		var list := lines_of(who)
		var chosen := -1
		for i in list.size():
			if not said.has(who + str(i)) and here >= list[i].from and here < list[i].to:
				chosen = i
				break
		if chosen < 0 and asked != "" and not list.is_empty():
			chosen = randi() % list.size()
		if chosen < 0:
			continue
		said[who + str(chosen)] = true
		spoke = who
		remark_in = 11.0
		room.together.murmur(who, list[chosen].line)
		return

# ---------------------------------------------------------------- arriving by the stair head or the library door
func _arrive() -> void:
	var vp := room.get_viewport()
	var ref: String = vp.get_meta("castle_arrive", "")
	if ref.get_slice("/", 0) != run["in"]:
		return
	var d: Dictionary = Castle.door(ref)
	if not d.has("run"):
		return      # not one of the hallway's doors (the closet's hatch, closet_dress.gd): left for its own
	vp.remove_meta("castle_arrive")
	var a: Array = run.doors[d.run].arrive
	me.up = false
	me.pos = plan(a[0], a[1])
	me.yaw = facing(a[2])
	me.pitch = -0.03
	me.floor_y = floor_y
	hall.visible = true
	me._process(0.0)
	if WalkWith.on(room) and room.folk != null and room.folk.figures.has("elenwe"):      # she came with you: at your heel in the hallway too
		var g: Dictionary = room.folk.figures.elenwe
		g.mode = "hall"
		g.path = []
		g.at = me.pos - Vector2(-sin(me.yaw), -cos(me.yaw)) * 1.2
		followers["elenwe"] = {"path": [], "phase": "with"}

# ---------------------------------------------------------------- each frame
func _process(dt: float) -> void:
	if room == null or me == null:
		return
	clock += dt
	var you := local(me.pos)
	var in_hall := holds(me.pos)
	_swing_door(you, in_hall, dt)
	var shown := open > 0.001 or in_hall
	if hall.visible != shown:
		hall.visible = shown
	_put_away(in_hall and open <= 0.001 and you.x > 0.4)
	_company()
	if not in_hall and you.x < -0.2:
		said.clear()
	remark_in -= dt
	if in_hall and room.together != null:
		if you.x > 1.5:      # the room's small talk stays in the room
			room.together.idle_in = maxf(room.together.idle_in, 20.0)
		if remark_in <= 0.0 and room.together.talking <= 0.0 and you.x > 1.2:
			_remark()
	for s in sounds:      # the fire and the clock below: the rain loops follow the weather (sky.gd)
		var p: AudioStreamPlayer3D = s[0]
		if p.has_meta("weather"):
			continue
		var heard := clampf((s[2] - you.x) / 7.0, 0.0, 1.0) if in_hall else 0.35 * open
		p.stream_paused = heard <= 0.0
		if heard > 0.0:
			if not p.playing:
				p.play(Settings.clock_at(p.stream))
			p.volume_db = s[1] + linear_to_db(heard)
	if not shown:
		return
	var near := []
	for l in lamps:
		var d: float = absf(l[2] - (you.x if in_hall else 0.0))
		var k := clampf((l[3] - d) / 1.5, 0.0, 1.0)
		var flick: float = 1.0 + (0.05 * sin(clock * 7.3 + l[4]) + 0.035 * sin(clock * 13.1 + l[4] * 2.0) if l[4] >= 0.0 else 0.0)
		l[0].visible = k > 0.0
		l[0].light_energy = l[1] * k * flick
		if k > 0.0 and l[4] >= 0.0:
			near.append([d, l[0]])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for i in near.size():
		near[i][1].shadow_enabled = in_hall and i < 1 and you.x > 3.6      # near your door the tower is in view through it: its own lights are shadow enough
	var sky = room.get_node("Sky")
	_by_day(sky)
	below.weather(sky, you.x if in_hall else 0.0, dt)
	_sea(sky)

# By day the rail bay is lit by the library's windows, cool and from over the rail, and the lamp by your door burns low;
# further in the lanterns take over. A storm greys it; at night it is the warm glow of the room below. No lamp is added.
func _by_day(sky) -> void:
	var day: float = below.daylight(sky)
	door_lamp.light_energy *= 1.0 - 0.6 * day
	var k: float = rail_light.light_energy / 0.6      # how near you are, as the loop above left it
	rail_light.light_energy = k * (lerpf(1.5, 3.8, day) + sky.flash * 2.5)
	rail_light.light_color = Color("ffc890").lerp(below.sky_colour(sky), clampf(day * 1.5, 0.0, 1.0))
	rail_light.position = Vector3(3.5, 2.4, W - 0.3).lerp(Vector3(2.6, 2.7, W + 0.55), day)
	rail_light.omni_range = lerpf(5.0, 7.0, day)

func _sea(sky) -> void:
	var g: float = maxf(sky.gold, sky.dawn)
	pane.set_shader_parameter("zen", Color(0.07, 0.09, 0.17).lerp(Color(0.36, 0.42, 0.62), g))
	pane.set_shader_parameter("hor", Color(0.2, 0.24, 0.34).lerp(Color(0.95, 0.66, 0.45), g))
	pane.set_shader_parameter("sea", Color(0.06, 0.09, 0.14).lerp(Color(0.3, 0.28, 0.34), g))
	pane.set_shader_parameter("moon", 1.0 - g)
	pane.set_shader_parameter("sun", sky.gold)
	pane.set_shader_parameter("rain", sky.rain_level)
	pane.set_shader_parameter("cloud", 0.35 + 0.65 * sky.rain_level)

func _swing_door(you: Vector2, in_hall: bool, dt: float) -> void:
	var want := false
	var to_door := Vector2(-0.1, W / 2.0) - you
	var from_door := to_door.length()
	var ahead := Vector2(-sin(me.yaw), -cos(me.yaw))
	var toward := Vector2(ahead.dot(f), ahead.dot(r)).dot(to_door.normalized()) > 0.45      # you are making for it
	if not me.up and not me.occupied() and not in_hall and you.x < 0.0 and you.x > -2.5:
		want = from_door < 0.8 or toward and from_door < (1.65 if opening else 1.5)
	elif in_hall:
		want = from_door < (2.3 if opening else 1.9)
	for who in followers:
		if not followers[who].path.is_empty() and local(room.folk.figures[who].at).distance_to(Vector2(0.0, W / 2.0)) < 1.4:
			want = true
	if in_hall and you.x < 1.0 and open > 0.5:      # never shuts on you
		want = true
	if want != opening:
		opening = want
		_door_sound("door_creak_open" if want else "drawer_close", -9.0 if want else -12.0)
	open = move_toward(open, 1.0 if opening else 0.0, dt / (0.75 if opening else 1.0))
	pivot.rotation.y = deg_to_rad(SWING) * smoothstep(0.0, 1.0, open)

func _door_sound(file: String, db: float) -> void:
	if me.hands != null and ResourceLoader.exists("res://audio/%s.ogg" % file):
		me.hands.sound(file + ".ogg", db)

## far down the hallway with the door shut behind you, the tower's own rooms are put away: nothing of them can be seen
func _put_away(on: bool) -> void:
	if on == away:
		return
	away = on
	var outside = room.get_node("Sky").outside
	if on:
		put_away.clear()
		var keep := [self, room.player, room.folk]
		for c in room.get_children():
			if c is Node3D and not c in keep and c.visible:
				put_away.append(c)
				c.visible = false
		outside.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		for c in put_away:
			if is_instance_valid(c):
				c.visible = true
		put_away.clear()
		outside.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for who in room.folk.figures:      # one who stayed at home is not seen through the walls
		var g: Dictionary = room.folk.figures[who]
		g.node.visible = not on or followers.has(who)
