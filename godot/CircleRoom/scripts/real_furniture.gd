extends Node
## Scanned and turned furniture in place of the chairs and globes the rooms were laid out with (2 Jan 2027). A room's file
## knows a chair only as a group of boxes: four legs, a seat, spindles. Each such group is found here by how many pieces it
## has and how big it is, its boxes are hidden, and a real chair stands in the group itself, so whatever moves the group (or
## seats somebody on it) still does. (The dining hall places its own: wing_dining_hall.gd.) The chairs are Poly Haven scans (CC0), fitted to the old seat heights by
## scripts/godot/make_furniture.py. `--oldfurniture` leaves the boxes, to compare.
##
## globe() is the castle's own: the engraved map of scripts/godot/make_globe.py on a ball in a brass meridian and a turned
## oak stand with its horizon ring.

const Kit := preload("res://scripts/fine_kit.gd")
const Joinery := preload("res://scripts/real_joinery.gd")
const DIR := "res://model/furniture/"
## room: [[pieces in the group, its width, height and depth, the chair, which way its back is (a turn about y)]...]
const CHAIRS := {
	"library": [[13, Vector3(0.50, 1.02, 0.43), "oak_chair", PI]],
	"study": [[7, Vector3(0.46, 1.01, 0.44), "oak_chair", 0.0]],
}

static var _chairs := {}
static var _mats := {}

func setup(room: Node3D, id: String) -> void:
	name = "RealFurniture"
	if Slot.has(self, "--oldfurniture"):
		return
	var put := 0
	for rule in CHAIRS.get(id, []):
		for g in room.find_children("n*", "Node3D", true, false):
			if g.get_child_count() != rule[0] or g is MeshInstance3D:
				continue
			var box := _box(g)
			if box.position.y < -0.08 or (box.size - rule[1]).abs().length() > 0.04:
				continue
			for c in g.get_children():
				c.visible = false
			var one: MeshInstance3D = g.get_child(0)      # one of the boxes becomes the chair: the room knows its pieces by node (what you aim at)
			var real := chair(rule[2], rule[3])
			one.mesh = real.mesh
			one.transform = real.transform
			one.material_override = real.material_override
			one.visible = true
			real.free()
			put += 1
	match id:
		"library":
			_library_globe(room)
		"greenhouse":
			load("res://scripts/real_plants.gd").setup(room)
		"headmaster-office":
			var seat := chair("hall_chair", 0.0)
			seat.position = Vector3(3.2, 0.0, 0.62)
			add_child(seat)
			add_child(globe(Vector3(5.2, 0.0, 1.0), 0.2, 1.06, 0.25))
	var tables: int = Joinery.setup(room)
	if put + tables > 0:
		print("furniture: %d chairs, %d tables and benches" % [put, tables])

## the group's pieces, in its own space
static func _box(g: Node3D) -> AABB:
	var b := AABB()
	for c in g.get_children():
		if c is MeshInstance3D and c.mesh != null:
			var one: AABB = c.transform * c.mesh.get_aabb()
			b = one if b.size == Vector3.ZERO else b.merge(one)
	return b

static func chair(kind: String, yaw: float) -> MeshInstance3D:
	if _chairs.is_empty():
		var root: Node = load(DIR + "chairs.glb").instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			_chairs[String(mi.name)] = mi.mesh
		root.free()
	var i := MeshInstance3D.new()
	i.mesh = _chairs[kind]
	i.material_override = scanned(kind)
	i.rotation.y = yaw
	i.name = kind
	i.set_meta("scan", true)
	return i

## a scan's own pictures: colour, normal, and occlusion, roughness and metal in one
static func scanned(nm: String) -> ORMMaterial3D:
	if not _mats.has(nm):
		var m := ORMMaterial3D.new()
		m.albedo_texture = load(DIR + nm + ".jpg")
		m.normal_enabled = true
		m.normal_texture = load(DIR + nm + "_nor.jpg")
		m.orm_texture = load(DIR + nm + "_arm.jpg")
		_mats[nm] = m
	return _mats[nm]

static func _skin() -> StandardMaterial3D:
	if not _mats.has("globe"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR + "globe.jpg")
		m.roughness = 0.42      # old varnish
		m.clearcoat_enabled = true
		m.clearcoat = 0.35
		m.clearcoat_roughness = 0.25
		_mats["globe"] = m
	return _mats["globe"]

static func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = 2.0 * r
	s.radial_segments = 48
	s.rings = 24
	return s

## a flat brass hoop standing on edge in the x-y plane, `w` broad and `t` thick, its inner edge at `r`
static func hoop(r: float, w: float, t: float) -> ArrayMesh:
	return Kit.lathe(PackedVector2Array([Vector2(r, -t / 2), Vector2(r + w, -t / 2), Vector2(r + w, t / 2), Vector2(r, t / 2), Vector2(r, -t / 2)]), 56)

## the ball in its meridian, leaning as the world leans; the ball turns by itself at `rate` if it is not 0
static func _ball_and_ring(r: float, rate: float) -> Node3D:
	var brass := Kit.pbr("brass_aged", Color("d8b060"), 0.5, 0.6, 1.0, 0.8)
	var lean := Node3D.new()
	lean.name = "Lean"
	lean.rotation.z = deg_to_rad(-23.5)
	var ball := Kit.put(lean, _ball(r), _skin(), Vector3.ZERO, "Ball")
	if rate != 0.0:
		ball.set_script(load("res://scripts/slow_turn.gd"))
		ball.set("rate", rate)
	Kit.put(lean, hoop(r * 1.06, r * 0.1, maxf(0.006, r * 0.035)), brass, Vector3.ZERO, "Meridian").rotation.x = PI / 2
	for s in [-1.0, 1.0]:      # the two pins it turns on
		Kit.put(lean, Kit.lathe(PackedVector2Array([Vector2(r * 0.035, 0.0), Vector2(r * 0.035, r * 0.2), Vector2(r * 0.055, r * 0.21), Vector2(r * 0.04, r * 0.27), Vector2(0.0, r * 0.29)]), 12), brass,
			Vector3(0.0, s * r * 0.985, 0.0), "Pin").rotation.x = 0.0 if s > 0.0 else PI
	return lean

## a floor globe: the ball's middle `y` above the floor at `at`, on a turned oak pillar and three feet, in its horizon ring
static func globe(at: Vector3, r: float, y: float, rate: float) -> Node3D:
	var oak := Kit.pbr("dark_wood", Color("8a5f42"), 0.6, 1.0, 0.0, 0.6)
	var g := Node3D.new()
	g.name = "Globe"
	g.position = at
	var up := _ball_and_ring(r, rate)
	up.position.y = y
	g.add_child(up)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(r * 1.22, -0.012), Vector2(r * 1.5, -0.012), Vector2(r * 1.55, 0.0), Vector2(r * 1.5, 0.012), Vector2(r * 1.22, 0.012), Vector2(r * 1.22, -0.012)]), 48), oak, Vector3(0, y, 0), "Horizon")
	var cup := y - r * 1.3
	for k in 4:      # four curved arms from the pillar's head up to the horizon
		var a := TAU * (k + 0.5) / 4.0
		var last := Vector3(cos(a) * r * 0.16, cup, sin(a) * r * 0.16)
		for q in range(1, 9):
			var t := q / 8.0 * PI / 2
			var p := Vector3(cos(a) * r * (0.16 + 1.2 * sin(t)), cup + (y - cup) * (1.0 - cos(t)), sin(a) * r * (0.16 + 1.2 * sin(t)))
			_bar(g, last, p, r * 0.06, oak)
			last = p
	var f := pow(r / 0.2, 0.6)      # a great globe wants a stouter stand
	var pillar := PackedVector2Array()
	for p in [[0.0, 0.1], [0.045, 0.1], [0.06, 0.14], [0.06, 0.2], [0.032, 0.23], [0.026, 0.27], [0.045, cup * 0.48], [0.05, cup * 0.55], [0.03, cup * 0.68], [0.024, cup * 0.82], [0.04, cup * 0.88], [0.03, cup * 0.93]]:
		pillar.append(Vector2(p[0] * f, p[1]))
	pillar.append_array([Vector2(r * 0.26, cup), Vector2(r * 0.22, cup + 0.025), Vector2(0.0, cup + 0.03)])
	Kit.put(g, Kit.lathe(pillar, 20), oak, Vector3.ZERO, "Pillar")
	for k in 3:
		var a := TAU * k / 3.0
		var out := Vector3(cos(a), 0, sin(a)) * f
		var pts := [Vector3(0, 0.17, 0) + out * 0.04, Vector3(0, 0.15, 0) + out * 0.11, Vector3(0, 0.09, 0) + out * 0.17, Vector3(0, 0.02 * f + 0.015, 0) + out * 0.22, Vector3(0, 0.021 * f, 0) + out * 0.27]
		for q in 4:
			_bar(g, pts[q], pts[q + 1], 0.021 * f, oak)
	return g

static func _bar(g: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = a.distance_to(b) + r * 2.0
	c.radial_segments = 10
	c.rings = 3
	var i := Kit.put(g, c, m, (a + b) / 2, "Bar")
	i.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

## the library's great globe keeps its own turning part, so "spin the globe" still spins it
func _library_globe(room: Node3D) -> void:
	var turn: Node3D = room.nodes.get("n435")
	if turn == null:
		return
	for mi in turn.find_children("*", "MeshInstance3D", true, false):
		mi.visible = false
	Kit.put(turn, _ball(0.49), _skin(), Vector3.ZERO, "Ball")
	for n in ["n440", "n441", "n442", "n443", "n444", "n445"]:      # its flat ring, and the slab on four posts it stood on
		room.nodes[n].visible = false
	var g := globe(Vector3(-1.2, 0.0, 9.2), 0.49, 1.35, 0.0)
	g.get_node("Lean/Ball").queue_free()
	add_child(g)
