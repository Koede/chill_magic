extends RefCounted
## The greenhouse in leaf (2 Jan 2027): scanned plants on the iron stands, ferns in the hanging baskets with long trailing
## shoots, and Gerald as the flytrap he was always meant to be: ribbed lobes, a rolled lip, lashes that mesh when he shuts,
## a small trap at the end of every leaf, and two dark beads of nectar that may or may not be eyes. Everything hangs on the
## web room's own nodes, so the crank, the winch, the swaying and Gerald's temper are as they were. Models and pictures:
## scripts/godot/make_plants.py. `--oldfurniture` leaves the paper ones.

const Kit := preload("res://scripts/fine_kit.gd")
const Bough := preload("res://scripts/bough_mesh.gd")
const DIR := "res://model/plants/"
## stand -> what grows on it, its size, and how far it is turned
const STANDS := {"n105": ["anthurium", 1.0, 0.4], "n237": ["anthurium", 1.1, 2.6], "n135": ["pachira", 0.85, 0.0], "n267": ["pachira", 0.95, 2.0],
	"n160": ["calathea", 1.0, 1.0], "n292": ["calathea", 1.1, 4.0], "n201": ["haworthia", 1.15, 0.0], "n333": ["haworthia", 1.0, 2.2]}

static var _meshes := {}
static var _mats := {}

static func setup(room: Node3D) -> void:
	if Slot.has(room, "--oldfurniture"):
		return
	for n in STANDS:
		var stand: Node3D = room.nodes[n]
		for pivot in stand.get_children():
			if pivot is MeshInstance3D or pivot.get_child_count() == 0:
				continue
			_hide(pivot)
			var s: Array = STANDS[n]
			for part in (["pachira_trunk", "pachira_leaves"] if s[0] == "pachira" else [s[0]]):
				var p := Kit.put(pivot, mesh(part), skin("pachira_bark" if part == "pachira_trunk" else part), Vector3(0, -0.01, 0), part, s[2])
				p.scale = Vector3.ONE * s[1]
	_baskets(room.nodes.n468)
	_gerald(room)

static func _hide(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		m.visible = false

static func mesh(nm: String) -> ArrayMesh:
	if _meshes.is_empty():
		var root: Node = load(DIR + "plants.glb").instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(mi.name)] = mi.mesh
		root.free()
	return _meshes[nm]

static func skin(nm: String) -> StandardMaterial3D:
	if not _mats.has(nm):
		var m := StandardMaterial3D.new()
		if nm == "trap":
			m.albedo_texture = load(DIR + "trap.jpg")
			m.roughness = 0.42
			m.subsurf_scatter_enabled = true      # thick wet leaf: the light goes a little way in
			m.subsurf_scatter_strength = 0.25
		else:
			m.albedo_texture = load(DIR + nm + ".webp")
			m.roughness_texture = load(DIR + nm + "_arm.jpg")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.ao_enabled = true
			m.ao_texture = m.roughness_texture
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			if nm != "pachira_bark" and nm != "haworthia":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.4
		if nm != "pachira_bark" and nm != "haworthia":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true      # the sky through a leaf
			m.backlight = Color(0.10, 0.16, 0.05)
		m.normal_enabled = true
		m.normal_texture = load(DIR + nm + "_nor.jpg")
		_mats[nm] = m
	return _mats[nm]

## each hanging pot: its paper leaves and its beads on strings go; a fern sits in it and two shoots trail from it
static func _baskets(ring: Node3D) -> void:
	var k := 0
	for pot in ring.get_children():
		if pot is MeshInstance3D or pot.get_child_count() < 3:
			continue
		var strands := []
		for c in pot.get_children():
			if not c is MeshInstance3D:
				_hide(c)
			elif c.position.y < -0.22:
				c.visible = false
				var s: Vector3 = c.mesh.get_aabb().size
				if s.y > 0.3 and s.x < 0.05:
					strands.append([c.position, s.y])
		for q in 2:
			var f := Kit.put(pot, Bough.scan("fern_a" if q == 0 else "fern_d"), null, Vector3(0, -0.05, 0), "fern", k * 2.1 + q * 1.3)
			f.scale = Vector3.ONE * (0.62 if q == 0 else 0.5)
		for s in strands:
			_shoot(pot, s[0] + Vector3.UP * s[1] / 2, s[1], k)
			k += 1
		k += 1

## a shoot hanging `long` from `at`, in leaf all the way down
static func _shoot(pot: Node3D, at: Vector3, long: float, k: int) -> void:
	var b := Bough.new()
	var y := 0.0
	while y < long - 0.08:      # sprays hung nose down, each from inside the one above, turned about the stem
		var l := minf(0.36, long - y + 0.06)
		for q in 2:
			var a := k * 1.7 + y * 7.0 + q * 1.9
			b.limb(at - Vector3.UP * y, Vector3(cos(a), 0, sin(a)), l / 3.0, {"rise": -2.9, "droop": 0.0, "wide": 1.5, "fold": 0.35, "cell": (k + q) % 2, "sway": 0.5})
		y += 0.19
	var m := ArrayMesh.new()
	b.onto(m, Bough.spray_material())
	Kit.put(pot, m, null, Vector3.ZERO, "shoot")

## put `m` on one of the room's own pieces, so it is still the thing you aim at
static func _wear(n: MeshInstance3D, m: Mesh, mat: Material, t := Transform3D()) -> void:
	n.mesh = m
	n.set_surface_override_material(0, null)
	n.material_override = mat
	n.transform = t
	n.visible = true

static func _gerald(room: Node3D) -> void:
	var g: Node3D = room.nodes.n353
	var trap := skin("trap")
	_wear(room.nodes.n356, mesh("gerald_stalk"), trap)
	_hide(room.nodes.n372)
	_hide(room.nodes.n390)
	_wear(room.nodes.n373, mesh("gerald_jaw_a"), trap)
	_wear(room.nodes.n391, mesh("gerald_jaw_b"), trap, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))      # (the lower jaw's node is upside down)
	var bead := StandardMaterial3D.new()
	bead.albedo_color = Color(0.035, 0.012, 0.01)
	bead.roughness = 0.06
	bead.clearcoat_enabled = true
	for s in [["n387", -0.15], ["n389", 0.15]]:
		var at := Vector3(s[1], 0.262, 0.25)
		_wear(room.nodes[s[0]], room.nodes[s[0]].mesh, bead, Transform3D(Basis().scaled(Vector3.ONE * 1.35), at))
		var lid := TorusMesh.new()
		lid.inner_radius = 0.03
		lid.outer_radius = 0.058
		lid.rings = 20
		lid.ring_segments = 10
		var l := Kit.put(room.nodes.n372, lid, trap, at, "Lid")
		l.quaternion = Quaternion(Vector3.UP, Vector3(s[1] * 1.6, 1.0, 1.0).normalized())
	var k := 0
	for n in ["n358", "n360", "n362", "n364", "n366", "n368", "n370"]:
		var leaf: MeshInstance3D = room.nodes[n]
		_wear(leaf, mesh("gerald_leaf"), trap)
		var pivot: Node3D = leaf.get_parent()
		for q in 2:
			var small := Kit.put(pivot, mesh("gerald_jaw_a" if q == 0 else "gerald_jaw_b"), trap, Vector3(0, 0.03, 1.45), "Trap")
			small.scale = Vector3.ONE * (0.27 + 0.03 * (k % 3))
			small.rotation = Vector3(-0.35 if k % 3 else -0.12, 0, 0) if q == 0 else Vector3(0.3 if k % 3 else 0.1, 0, PI)
		k += 1
	# his tub: dressed stone with a rolled rim, a mound of moss about his foot
	_wear(room.nodes.n354, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.56, 0.0), Vector2(0.57, 0.07), Vector2(0.53, 0.1), Vector2(0.5, 0.14), Vector2(0.53, 0.2), Vector2(0.575, 0.34), Vector2(0.595, 0.52),
		Vector2(0.58, 0.62), Vector2(0.57, 0.65), Vector2(0.62, 0.67), Vector2(0.64, 0.71), Vector2(0.63, 0.76), Vector2(0.59, 0.785), Vector2(0.55, 0.77), Vector2(0.53, 0.7)]), 40), Kit.pbr("limestone", Color("b8ab94"), 1.1, 1.0), room.nodes.n354.transform)
	_wear(room.nodes.n355, Kit.lathe(PackedVector2Array([Vector2(0.55, 0.69), Vector2(0.48, 0.73), Vector2(0.3, 0.765), Vector2(0.14, 0.79), Vector2(0.0, 0.8)]), 28), Kit.pbr("moss", Color("8c9a60"), 0.5, 1.2))
	g.set_meta("leafy", true)
