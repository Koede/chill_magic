extends RefCounted
## Boughs and leafy sprays on bent cards, for every tree and bush in the game: the pictures are whole limbs laid out from
## scanned fir boughs and leaves (model/forest, scripts/godot/make_forest_models.py), so a tree is a real trunk carrying
## real limbs in whorls instead of a stack of cones. A card is folded down its spine and arches along its length, and its
## normals are rounded outward so the crown takes light as one mass.
##
##   var b := Bough.new()
##   b.limb(at, out, length, {"rise": 0.2, "droop": 0.5})      # as many as the tree needs
##   b.onto(mesh, Bough.fir_material())                        # adds them to a mesh as their own surface

const DIR := "res://model/forest/"

var v := PackedVector3Array()
var n := PackedVector3Array()
var tan := PackedFloat32Array()
var uv := PackedVector2Array()
var c := PackedColorArray()
var idx := PackedInt32Array()

## one limb. Options: rise (how steeply it leaves the trunk), droop (how far its end hangs, in lengths), fold (how far its
## two sides fall), wide (width over length; the picture is half as wide as it is long), cell (which of the two pictures),
## tint, sway, steps (cards along it), roll (turned about its own length), heart (the crown's middle, for the normals)
func limb(at: Vector3, out: Vector3, length: float, o := {}) -> void:
	var d := Vector3(out.x, 0.0, out.z).normalized() if absf(out.y) < 0.95 else Vector3.RIGHT
	var rise: float = o.get("rise", 0.15)
	var droop: float = o.get("droop", 0.35)
	var steps: int = o.get("steps", 3)
	var half: float = length * float(o.get("wide", 0.52)) * 0.5
	var fold: float = o.get("fold", 0.3)
	var tint: Color = o.get("tint", Color.WHITE)
	var sway: float = o.get("sway", 1.0)
	var u0: float = 0.5 * int(o.get("cell", 0))
	var side := Vector3.UP.cross(d).rotated(d, o.get("roll", 0.0))
	var heart: Vector3 = o.get("heart", Vector3(at.x - d.x * length * 0.3, at.y - length * 0.5, at.z - d.z * length * 0.3))
	var first := v.size()
	for i in steps + 1:
		var t := float(i) / steps
		var p := at + (d * (t - 0.12 * droop * t * t) + Vector3.UP * (rise * t - droop * t * t)) * length
		var along := (d * (1.0 - 0.24 * droop * t) + Vector3.UP * (rise - 2.0 * droop * t)).normalized()
		var up := along.cross(side).normalized()
		if up.y < 0.0:
			up = -up
		for k in 3:
			var w := float(k - 1)
			var q := p + side * w * half - up * absf(w) * half * fold
			v.append(q)
			n.append((up * 0.8 + side * w * 0.35 + (q - heart).normalized() * 0.9).normalized())
			tan.append_array([side.x, side.y, side.z, 1.0])
			uv.append(Vector2(u0 + 0.25 + 0.248 * w, 0.995 - 0.99 * t))
			var col := tint.darkened(0.45 * (1.0 - t))      # the crown is darkest at its heart
			col.a = sway * lerpf(0.15, 1.0, t)
			c.append(col)
	for i in steps:
		for k in 2:
			var a := first + i * 3 + k
			idx.append_array([a, a + 1, a + 4, a, a + 4, a + 3])

## a whole conifer's crown: whorls of limbs up a trunk, from the first boughs to the tip.
##   shape(t) gives a limb's length at t (0 the first boughs, 1 the tip); every limb is drawn from it by chance
func crown(rng: RandomNumberGenerator, from: float, to: float, gap: float, per: int, shape: Callable, trunk: Callable, o := {}) -> void:
	var y := from
	var turn := rng.randf() * TAU
	var whorl := 0
	while y < to:
		var t := (y - from) / (to - from)
		turn += 2.4      # no two whorls in line
		for k in per:
			var a := turn + TAU * k / per + rng.randf_range(-0.3, 0.3)
			var d := Vector3(cos(a), 0.0, sin(a))
			var length: float = shape.call(t) * rng.randf_range(0.78, 1.12)
			var at: Vector3 = trunk.call(y) + Vector3(0, rng.randf_range(-0.55, 0.55) * gap, 0)
			var q := o.duplicate()
			q.cell = (whorl + k) % 2
			q.rise = lerpf(o.get("rise", 0.1), o.get("rise_top", 0.9), t * t) + rng.randf_range(-0.1, 0.1)
			q.droop = lerpf(o.get("droop", 0.4), o.get("droop_top", 0.25), t) * rng.randf_range(0.8, 1.2)
			q.roll = rng.randf_range(-0.35, 0.35)
			q.tint = (o.get("tint", Color.WHITE) as Color).darkened(0.18 * (1.0 - t)) * rng.randf_range(0.9, 1.08)
			limb(at, d, length, q)
		y += gap * lerpf(1.0, 0.6, t)
		whorl += 1
	# the leader: two cards crossed, standing straight up
	for k in 2:
		leader(trunk.call(to - 0.15), shape.call(0.9) * 1.5, turn + PI * 0.5 * k, o)

## a clump of leaf: sprays standing out from all round a lumpy middle, hanging a little at their ends
func ball(rng: RandomNumberGenerator, centre: Vector3, rad: Vector3, count: int, length: float, cell: int, steps: int, tint := Color.WHITE) -> void:
	for k in count:
		var y := 1.0 - 2.0 * (k + 0.5) / count      # spread evenly over a ball, then shaken
		var a := 2.39996 * k + rng.randf_range(-0.4, 0.4)
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(a) * r, y, sin(a) * r)
		var at := centre + d * rad * rng.randf_range(0.35, 0.8)
		limb(at, Vector3(cos(a), 0, sin(a)), length * rng.randf_range(0.75, 1.15), {"rise": y * 0.8 + 0.25, "droop": rng.randf_range(0.3, 0.6), "fold": 0.25, "wide": 0.5,
			"cell": cell, "roll": rng.randf_range(-0.5, 0.5), "steps": steps, "heart": centre - Vector3(0, rad.y * 0.4, 0), "tint": tint.darkened(0.3 * (0.5 - 0.5 * y)) * rng.randf_range(0.88, 1.08)})

## an upright card
func leader(at: Vector3, height: float, yaw: float, o := {}) -> void:
	var side := Vector3(cos(yaw), 0.0, sin(yaw))
	var out := Vector3(-side.z, 0.0, side.x)
	var first := v.size()
	var col: Color = o.get("tint", Color.WHITE)
	for i in 2:
		for w in [-1.0, 1.0]:
			v.append(at + side * w * height * 0.24 + Vector3(0, height * i, 0))
			n.append((side * w + Vector3.UP * 1.2 + out * 0.1).normalized())
			tan.append_array([side.x, 0.0, side.z, 1.0])
			uv.append(Vector2(0.25 + 0.248 * w, 0.995 - 0.99 * i))
			col.a = 0.5 + 0.5 * i
			c.append(col)
	idx.append_array([first, first + 1, first + 3, first, first + 3, first + 2])

## add the cards to a mesh as a surface of their own
func onto(m: ArrayMesh, mat: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(m.get_surface_count() - 1, mat)
	return m

## one material for each picture, shared by the whole game (the forest turns their wind, wet and night)
static var _mats := {}

static func leaf_material(name: String, through := 0.55, grown := 0.0) -> ShaderMaterial:
	if not _mats.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/forest_leaf.gdshader")
		m.set_shader_parameter("leaf", load(DIR + name + ".png"))
		m.set_shader_parameter("leaf_nor", load(DIR + name + "_nor.jpg"))
		m.set_shader_parameter("through", through)
		m.set_shader_parameter("grown", grown)
		_mats[name] = m
	return _mats[name]

static func fir_material() -> ShaderMaterial:
	return leaf_material("fir_limb", 0.4)

static func spray_material() -> ShaderMaterial:
	return leaf_material("leaf_spray", 0.8)

## furrowed bark for a trunk drawn in a room (the forest's own trunks wear it in forest_foliage.gdshader)
static func bark_material(tint := Color.WHITE) -> StandardMaterial3D:
	var key := "bark " + tint.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR + "bark.jpg")
		m.albedo_color = tint
		m.normal_enabled = true
		m.normal_texture = load(DIR + "bark_nor.jpg")
		m.normal_scale = 1.4
		m.roughness = 0.92
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.8
		_mats[key] = m
	return _mats[key]

static func rock_material() -> ShaderMaterial:
	if not _mats.has("rock"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/forest_rock.gdshader")
		m.set_shader_parameter("stone", load(DIR + "rock.jpg"))
		m.set_shader_parameter("stone_nor", load(DIR + "rock_nor.jpg"))
		m.set_shader_parameter("moss", load("res://model/polish/tex/moss/albedo.jpg"))
		_mats["rock"] = m
	return _mats["rock"]

static func materials() -> Array:
	return _mats.values().filter(func(m): return m is ShaderMaterial)

## a scanned mesh out of undergrowth.glb by name (fern_a, fern_d, rock0_0 ... rock2_1), wearing its material
static var _scans := {}

static func scan(name: String) -> ArrayMesh:
	if _scans.is_empty():
		var root: Node = load(DIR + "undergrowth.glb").instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var m: ArrayMesh = mi.mesh
			m.surface_set_material(0, rock_material() if mi.name.begins_with("rock") else leaf_material("fern", 0.7, 1.4))
			_scans[String(mi.name)] = m
		root.free()
	return _scans[name]
