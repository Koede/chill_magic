extends "res://scripts/small_dress.gd"
## The castle decorates itself (design bible section 10, Seasons, and each room's "Seasonal changes"; FWI-251): cedar rope,
## red ribbons and a tree of candles and glass floats in winter, flowers in spring, fern and sea-pinks in summer, maple and
## squash in autumn. What hangs where is data/season_dress.json, by room and season; the pieces are built here. It follows
## the castle's season (weather.gd): the real calendar's, the one chosen in the settings, or the next with Y, and changes
## while you are in the room as quietly as anything the castle does.
##
##   -- --season=winter       a room in that season           -- --noseason      no decorations
##
## Leaves, needles and petals are small meshes with painted corners, one MultiMesh for each kind however many there are, so
## a whole garland is one draw. Only the tree takes floor.

const Weather := preload("res://scripts/weather.gd")
const DATA := "res://data/season_dress.json"

static var _plans := {}
var season := ""
var _floors := []      # [what holds it, its key, the cells as they were, the cells with the tree in]: the floor in use first
var _under: Array[int] = []      # the cells it takes
var _in_the_way := false
var _green := {}          # kind -> [[Transform3D, Color], ...]
var _look := 0.0
var _place := Transform3D.IDENTITY      # the room's own frame, where the plan is written from somewhere else

static func plans() -> Dictionary:
	if _plans.is_empty() and FileAccess.file_exists(DATA):
		_plans = JSON.parse_string(FileAccess.get_file_as_string(DATA)).rooms
	return _plans

static func has(id: String) -> bool:
	return plans().has(id)

func dress(r: Node3D, id: String) -> void:
	room = r
	set_meta("plan", plans()[id])
	_dress()

func _dress() -> void:
	season = Weather.season(room)
	if root != null:
		root.queue_free()
		root = null
	_give_back()
	_burning.clear()
	_flames = null
	batches.clear()
	_green.clear()
	var list: Array = get_meta("plan").get(season, [])
	if list.is_empty():
		return
	rng.seed = 41
	root = Node3D.new()
	root.name = "Season"
	root.set_meta("sight_skip", true)      # it comes and goes: never a wall to the eye, and the floor keeps you out of the tree
	room.add_child(root)
	if stone == null:
		base_materials()
		prop_materials()
		warm_oaks()
	for e in list:
		call("_put_" + str(e[0]), e.slice(1))
	flush()
	_plant()
	_light_up()

func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		if room != null and Weather.season(room) != season:
			_dress()
	if _in_the_way:
		_step_aside()
	super(delta)
	if _flames != null:
		_burn()

func _p(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _yaw(deg: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(deg))

# ---------------------------------------------------------------- the floor

## (the floor as it is now, and every floor a door or a ladder of the room would put in its place)
func _stand(x: float, z: float, r: float) -> void:
	if not (room.get("data") is Dictionary and room.data.has("grid")):
		return
	var g: Dictionary = room.data.grid
	var under: Array[int] = []
	_under = under
	for j in int(g.nz):
		for i in int(g.nx):
			if Vector2(g.x0 + i * g.cell - x, g.z0 + j * g.cell - z).length() < r + 0.2:
				under.append(j * int(g.nx) + i)
	var was: String = g.levels[0].cells
	g.levels[0].cells = _shut(was, under)
	_floors.append([g.levels[0], "cells", was, g.levels[0].cells])
	for t in room.data.ix:
		for step in t.steps:
			if step.has("grid") and step.grid[0] is String:
				var its: String = step.grid[0]
				step.grid[0] = _shut(its, under)
				_floors.append([step.grid, 0, its, step.grid[0]])
	_in_the_way = true

func _shut(cells: String, under: Array[int]) -> String:
	var arr := cells.to_utf8_buffer()
	for at in under:
		arr[at] = 48
	return arr.get_string_from_utf8()

func _give_back() -> void:
	if _floors.is_empty():
		return
	var now: Dictionary = room.data.grid.levels[0]
	var own: Array = _floors[0]
	for f in _floors:
		if now.cells == f[3]:      # the floor in use is this one, whichever door put it there
			own = f
			break
	now.cells = _reopened(now.cells, own[2])
	for f in _floors.slice(1):
		f[0][f[1]] = _reopened(f[0][f[1]], f[2])
	_floors.clear()

func _reopened(cells: String, was: String) -> String:
	var arr := cells.to_utf8_buffer()
	for at in _under:
		arr[at] = was.unicode_at(at)
	return arr.get_string_from_utf8()

## you were standing where the tree is now: it has gently put you beside it
func _step_aside() -> void:
	var me = room.get("player")
	if me == null or not me.seat.is_empty() or not me.ride.is_empty():
		return
	_in_the_way = false
	if me.level == 0 and not me.cell(me.pos.x, me.pos.y, 0):
		me._step_clear()
		me._stand_height()

# ---------------------------------------------------------------- leaves

func green(kind: String, xf: Transform3D, c := Color.WHITE) -> void:
	if not _green.has(kind):
		_green[kind] = []
	_green[kind].append([xf, c])

## a lit candle: its wax with the rest, its flame one of a single MultiMesh that flickers (a node for each of the tree's
## forty was forty draws)
var _burning := []      # [foot of the flame, phase]
var _flames: MultiMesh

func _lit(at: Vector3, tall: float, r := 0.016) -> void:
	candle(at, tall, r, false)
	_burning.append([at + Vector3(0, tall + 0.002, 0), rng.randf()])

func _light_up() -> void:
	_flames = null
	if _burning.is_empty():
		return
	_flames = MultiMesh.new()
	_flames.transform_format = MultiMesh.TRANSFORM_3D
	_flames.mesh = flame_mesh()
	_flames.instance_count = _burning.size()
	var n := MultiMeshInstance3D.new()
	n.multimesh = _flames
	n.material_override = flame
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.name = "flames"
	root.add_child(n)
	_burn()
	n.custom_aabb = n.get_aabb().grow(0.1)

func _burn() -> void:
	for i in _burning.size():
		var ph: float = _burning[i][1]
		var s := 1.0 + 0.1 * sin(t * 11.0 + ph * 9.0) + 0.05 * sin(t * 23.0 + ph * 3.0)
		_flames.set_instance_transform(i, Transform3D(Basis(Vector3(0, 0, 1), 0.06 * sin(t * 3.1 + ph * 5.0)).scaled(Vector3(1, s, 1)), _burning[i][0]))

func _plant() -> void:
	for kind in _green:
		var list: Array = _green[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = leaf_mesh(kind)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = leaf_material(kind)
		n.name = "leaves_" + kind
		if kind in ["berry", "petal"]:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
	_green.clear()

static var _leaves := {}
static var _leaf_m := {}

static func leaf_material(kind: String) -> StandardMaterial3D:
	var k := "berry" if kind == "berry" else "leaf"
	if not _leaf_m.has(k):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.3 if k == "berry" else 0.85
		if k == "leaf":
			m.backlight_enabled = true
			m.backlight = Color(0.16, 0.16, 0.12)
		_leaf_m[k] = m
	return _leaf_m[k]

## one leaf, sprig, frond or flower, its stem at the origin growing along +y, its face to +z
static func leaf_mesh(kind: String) -> Mesh:
	if _leaves.has(kind):
		return _leaves[kind]
	if kind == "berry":
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 8
		s.rings = 5
		_leaves[kind] = s
		return s
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a pointed blade from a to b, w wide a third of the way up, its middle raised by `cup`
	var blade := func(a: Vector3, b: Vector3, w: float, cup: float, c0: Color, c1: Color, n_: Vector3) -> void:
		var d := (b - a)
		var side := d.normalized().cross(n_).normalized() * w * 0.5
		var mid := a + d * 0.4
		var up := n_ * cup
		for q in [[a, mid - side, mid + up, c0, c0, c0], [a, mid + up, mid + side, c0, c0, c0], [mid - side, b, mid + up, c0, c1, c0], [mid + up, b, mid + side, c0, c1, c0]]:
			for k in 3:
				st.set_color(q[3 + k])
				st.set_normal((n_ + (q[k] - (a + d * 0.5)) * 6.0).normalized())
				st.add_vertex(q[k])
	var scale := func(a: Vector3, b: Vector3, w: float, c0: Color, c1: Color, n_: Vector3) -> void:      # the same of two triangles, for the thousands
		var d := b - a
		var side := d.normalized().cross(n_).normalized() * w * 0.5
		var mid := a + d * 0.42
		for q in [[a, mid - side, mid + side, c0, c0, c0], [mid - side, b, mid + side, c0, c1, c0]]:
			for k in 3:
				st.set_color(q[3 + k])
				st.set_normal((n_ + (q[k] - mid) * 8.0).normalized())
				st.add_vertex(q[k])
	var z := Vector3(0, 0, 1)
	match kind:
		"cedar":      # a flat drooping spray, 0.17 long: scales in pairs along a stem, shorter toward the tip
			for i in 7:
				var t0 := 0.012 + i * 0.021
				var droop := -0.05 * pow(t0 / 0.17, 2.0)
				var at := Vector3(0, t0, droop)
				var ln := 0.075 * (1.0 - 0.72 * i / 6.0)
				var c0 := Color(0.60, 0.66, 0.52).lerp(Color(0.86, 0.94, 0.66), i / 6.0)
				for s in [-1.0, 1.0]:
					scale.call(at, at + Vector3(s * ln * 0.8, ln * 0.72, -0.012 - 0.1 * ln), 0.024, c0 * 0.85, c0 * 1.1, z)
			scale.call(Vector3(0, 0.0, 0), Vector3(0, 0.185, -0.055), 0.026, Color(0.62, 0.68, 0.5), Color(1.0, 1.05, 0.75), z)
		"holly":
			for k in 3:
				var a := -0.9 + k * 0.9
				var d := Vector3(sin(a), cos(a), 0.18)
				blade.call(Vector3.ZERO, d * 0.075, 0.042, 0.008, Color(0.7, 0.8, 0.7), Color(1.05, 1.15, 1.0), z)
				var s_ := Vector3(d.y, -d.x, 0)
				for e in [-1.0, 1.0]:      # its spines
					blade.call(d * 0.02, d * 0.045 + s_ * 0.026 * e, 0.018, 0.0, Color(0.8, 0.9, 0.8), Color(1.0, 1.1, 0.95), z)
		"maple":      # five lobes
			for e in [[0.0, 0.1, 0.042], [0.95, 0.086, 0.036], [-0.95, 0.086, 0.036], [1.9, 0.05, 0.028], [-1.9, 0.05, 0.028]]:
				var d := Vector3(sin(e[0]), cos(e[0]), 0.12)
				blade.call(Vector3(0, 0.012, 0), Vector3(0, 0.012, 0) + d * e[1], e[2], 0.004, Color(1.0, 1.0, 1.0), Color(0.86, 0.72, 0.6), z)
			blade.call(Vector3(0, -0.05, -0.012), Vector3(0, 0.02, 0), 0.004, 0.0, Color(0.6, 0.4, 0.3), Color(0.6, 0.4, 0.3), z)
		"fern":      # a frond 0.5 long, arching over
			for i in 15:
				var u := (i + 0.6) / 15.0
				var at := Vector3(0, 0.5 * sin(u * 1.45) / 1.0, 0.24 * (1.0 - cos(u * 1.45)))
				var ln := 0.13 * sin(PI * clampf(u * 0.86 + 0.13, 0.0, 1.0))
				var c0 := Color(0.72, 0.8, 0.6).lerp(Color(1.0, 1.05, 0.8), u)
				for s in [-1.0, 1.0]:
					blade.call(at, at + Vector3(s * ln, ln * 0.34, -0.02 * ln * 8.0), 0.026, 0.003, c0, c0 * 1.1, Vector3(0, -0.5, 1).normalized())
			for i in 6:
				var u0 := i / 6.0
				var u1 := (i + 1.0) / 6.0
				blade.call(Vector3(0, 0.5 * sin(u0 * 1.45), 0.24 * (1.0 - cos(u0 * 1.45))), Vector3(0, 0.5 * sin(u1 * 1.45), 0.24 * (1.0 - cos(u1 * 1.45))), 0.007, 0.0, Color(0.6, 0.55, 0.4), Color(0.6, 0.55, 0.4), z)
		"strap":      # a daffodil's or a thrift's own leaf: long and narrow
			for i in 4:
				var u0 := i / 4.0
				var u1 := (i + 1.0) / 4.0
				var f := func(u: float) -> Vector3: return Vector3(0, 0.26 * u, 0.09 * u * u)
				blade.call(f.call(u0), f.call(u1), 0.016 * (1.2 - u1 * 0.7), 0.0, Color(0.8, 0.85, 0.75), Color(1.0, 1.05, 0.9), z)
		"petal":      # one petal of any flower, 1 long: scaled
			blade.call(Vector3.ZERO, Vector3(0, 1.0, 0.12), 0.62, 0.05, Color(0.9, 0.9, 0.9), Color(1.05, 1.05, 1.05), z)
		"oval":      # a plain small leaf: huckleberry, salal, apple
			blade.call(Vector3.ZERO, Vector3(0, 0.06, 0.006), 0.034, 0.004, Color(0.8, 0.82, 0.78), Color(1.05, 1.08, 1.0), z)
	_leaves[kind] = st.commit()
	return _leaves[kind]

## the frame whose +y is `d` and whose +z faces about `face`
func _along(d: Vector3, face: Vector3) -> Basis:
	var y := d.normalized()
	var x := y.cross(face)
	if x.length() < 0.05:
		x = y.cross(Vector3(0.3, 0.2, 0.9))
	x = x.normalized()
	return Basis(x, y, x.cross(y).normalized())

func _cedar_green() -> Color:
	return Color("3f6344").lerp(Color("30523f"), rng.randf()) * rng.randf_range(0.85, 1.12)

# ---------------------------------------------------------------- ribbon

var _red: StandardMaterial3D
func red() -> StandardMaterial3D:
	if _red == null:
		_red = StandardMaterial3D.new()
		_red.albedo_color = Color("8e1c22")
		_red.roughness = 0.55
		_red.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _red

## a strip of ribbon along pts, `wide` its width's direction and size
func _strip(mat: Material, pts: Array, wide: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n := (b - a).cross(wide).normalized()
		for q in [a - wide / 2, a + wide / 2, b + wide / 2, a - wide / 2, b + wide / 2, b - wide / 2]:
			st.set_normal(n)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(q)
	st.generate_tangents()
	add(mat, st.commit(), Transform3D.IDENTITY)

## a tied bow at p facing along `out`, s across
func bow(p: Vector3, out: Vector3, s := 0.2, tails := 0.24) -> void:
	var f := Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out.normalized())
	var xf := Transform3D(f, p + out.normalized() * 0.012)
	for e in [-1.0, 1.0]:
		var loop := []
		for k in 11:
			var a := TAU * k / 10.0
			var r := sin(a / 2.0)
			loop.append(xf * Vector3(e * s * 0.5 * r, s * 0.16 * sin(a) * -1.0 + s * 0.12 * r, 0.02 * sin(a) + 0.012 * r))
		_strip(red(), loop, f * Vector3(0, 0.0, 1.0) * s * 0.17 + f * Vector3(0, s * 0.05, 0))
		var tail := []
		for k in 6:
			var u := k / 5.0
			tail.append(xf * Vector3(e * (0.02 + 0.3 * s * u), -tails * u, 0.018 * sin(u * 5.0 + e)))
		_strip(red(), tail, f * Vector3(1, 0.12 * e, 0.35).normalized() * s * 0.17)
	osoft(red(), xf, Vector3(0, 0, 0.014), Vector3(s * 0.17, s * 0.19, s * 0.15), s * 0.05)

# ---------------------------------------------------------------- winter

## ["garland", [[x,y,z], ...], sag, out [x,y,z], {bows, berries, r, kind}]: cedar rope (or maple, in autumn) swagged from each point to the next, thick
## with sprays, `out` the way out from the wall; bows where it is caught up
func _put_garland(a: Array) -> void:
	var pts: Array = a[0]
	var sag: float = a[1]
	var out := _p(a[2]).normalized()
	var o: Dictionary = a[3] if a.size() > 3 else {}
	var r: float = o.get("r", 1.0)
	var maple: bool = o.get("kind", "cedar") == "maple"
	for k in pts.size() - 1:
		var p := _p(pts[k])
		var q := _p(pts[k + 1])
		var n := maxi(3, int(p.distance_to(q) / (0.036 * maxf(1.0, r))))
		var was := p
		for i in n + 1:
			var u := float(i) / n
			var c := p.lerp(q, u) + Vector3.DOWN * sag * 4.0 * u * (1.0 - u)
			var along := (c - was).normalized() if i > 0 else (q - p).normalized()
			was = c
			for m in 3:
				var turn := rng.randf_range(-1.9, 1.9)      # round the rope, never into the wall
				var away := (out * cos(turn) + along.cross(out).normalized() * sin(turn)).normalized()
				var d := (along * (1.0 if m != 1 else -0.6) + away * rng.randf_range(0.45, 1.0) + Vector3.DOWN * 0.25).normalized()
				if maple:
					green("maple", Transform3D(_along(d, away).scaled(Vector3.ONE * r * rng.randf_range(0.75, 1.15)), c + away * 0.02), _maple())
				else:
					green("cedar", Transform3D(_along(d, away).scaled(Vector3.ONE * r * rng.randf_range(0.75, 1.15)), c + away * 0.012), _cedar_green())
			if o.get("berries", true) and i % 9 == 4:
				for m in 3:
					var j := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.016
					green("berry", Transform3D(Basis.from_scale(Vector3.ONE * 0.017), c + out * 0.06 * r + j), Color("b01c20"))
	if o.get("bows", true):
		for k in pts.size():
			if (k > 0 and k < pts.size() - 1) or o.get("ends", true):
				bow(_p(pts[k]) + out * 0.07 * r, out, 0.24 * r, 0.3 * r)

## ["wreath", [x,y,z], out, radius, "cedar" | "maple"]: a hoop bound thick, a bow at its foot (winter) or hops and a knot (autumn)
func _put_wreath(a: Array) -> void:
	var p := _p(a[0])
	var out := _p(a[1]).normalized()
	var r: float = a[2]
	var kind: String = a[3] if a.size() > 3 else "cedar"
	var right := Vector3.UP.cross(out).normalized()
	var n := int(TAU * r / 0.03)
	for i in n:
		var t_ := TAU * i / n
		var radial := right * cos(t_) + Vector3.UP * sin(t_)
		var along := right * -sin(t_) + Vector3.UP * cos(t_)
		var c := p + radial * r + out * 0.03
		for m in 4:
			var turn := rng.randf_range(-1.5, 1.5)
			var away := (out * cos(turn) + radial * sin(turn)).normalized()
			var d := (along + away * rng.randf_range(0.35, 0.8)).normalized()
			if kind == "cedar":
				green("cedar", Transform3D(_along(d, away).scaled(Vector3.ONE * rng.randf_range(0.65, 0.95)), c), _cedar_green())
			elif m < 3:
				green("maple", Transform3D(_along(d, away).scaled(Vector3.ONE * rng.randf_range(0.7, 1.1)), c + away * 0.015), _maple())
			elif i % 4 == 0:      # hops: a small pale cone
				green("berry", Transform3D(Basis.from_scale(Vector3(0.024, 0.034, 0.024)), c + away * 0.045), Color("b8b878"))
		if i % 7 == 3:
			for m in 3:
				green("berry", Transform3D(Basis.from_scale(Vector3.ONE * 0.017), c + out * 0.055 + radial * rng.randf_range(-0.025, 0.025) + along * rng.randf_range(-0.02, 0.02)),
					Color("b01c20") if kind == "cedar" else Color("7a2430"))
	ring(oak_dark, p + out * 0.02, r, 0.016, _along(out, Vector3.UP), 28)
	if kind == "cedar":
		bow(p - Vector3.UP * r + out * 0.08, out, r * 0.95, r * 0.95)

## ["tree", [x,y,z], height, spread, {parcels}]: a cedar in a coopered tub, candles clipped to its tips, glass floats off
## the shore, red bows, a brass star
func _put_tree(a: Array) -> void:
	var p := _p(a[0])
	var h: float = a[1]
	var spread: float = a[2]
	var o: Dictionary = a[3] if a.size() > 3 else {}
	_stand(p.x, p.z, spread * 0.8)
	var tub := 0.42
	turned(oak, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.34, tub * 0.5), Vector2(0.32, tub), Vector2(0.29, tub), Vector2(0.29, tub - 0.05), Vector2(0.0, tub - 0.05)]), p, 18)
	for y in [0.08, tub - 0.08]:
		ring(iron, p + Vector3(0, y, 0), 0.325, 0.011, Basis.IDENTITY, 24)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, tub - 0.05), Vector2(0.065, tub - 0.05), Vector2(0.03, h * 0.6), Vector2(0.008, h - 0.04), Vector2(0.0, h - 0.03)]), p, 8)
	var dark := Kit.flat(Color("1f2f22"), 1.0)      # the shade between the boughs
	var foot := tub + 0.22
	turned(dark, PackedVector2Array([Vector2(0.0, foot + 0.05), Vector2(spread * 0.55, foot + 0.1), Vector2(spread * 0.3, h * 0.55), Vector2(0.0, h * 0.94)]), p, 12)
	var tips := []
	var y := foot
	var turn := 0.0
	while y < h - 0.08:
		var u := (y - foot) / (h - foot)
		var reach := spread * pow(1.0 - u, 0.9) + 0.05
		var n := maxi(4, int(TAU * reach / 0.27))
		turn += 0.7
		for i in n:
			var t_ := turn + TAU * (i + rng.randf_range(-0.2, 0.2)) / n
			var d := Vector3(cos(t_), 0, sin(t_))
			var len_ := reach * rng.randf_range(0.86, 1.08)
			var steps := maxi(2, int(len_ / 0.12))
			var tip := Vector3.ZERO
			for k in steps:
				var s := (k + 1.0) / steps
				var c := p + Vector3(0, y, 0) + d * len_ * s + Vector3.UP * (0.10 * s - 0.30 * s * s) * len_
				var cross := Vector3.UP.cross(d)
				for e in ([-1.0, 0.0, 1.0] if s > 0.45 else [-1.0, 1.0]):
					var g: Vector3 = (d + cross * e * 0.85 + Vector3.DOWN * 0.22).normalized()
					green("cedar", Transform3D(_along(g, Vector3.UP).scaled(Vector3.ONE * rng.randf_range(1.35, 1.75)), c - d * 0.1), _cedar_green() * (0.75 + 0.35 * s))
				tip = c + d * 0.08
			tips.append([tip, d, u])
		y += 0.15 + 0.05 * (1.0 - u)
	for i in 5:      # the leader
		var t_ := TAU * i / 5.0
		green("cedar", Transform3D(_along(Vector3(cos(t_) * 0.35, 1.0, sin(t_) * 0.35), Vector3(cos(t_), 0, sin(t_))).scaled(Vector3.ONE * 1.1), p + Vector3(0, h - 0.18, 0)), _cedar_green())
	var glass_c := [Color(0.30, 0.62, 0.52, 0.55), Color(0.26, 0.50, 0.66, 0.55), Color(0.72, 0.60, 0.30, 0.55), Color(0.55, 0.72, 0.62, 0.5)]
	for i in tips.size():
		var tip: Vector3 = tips[i][0]
		var d: Vector3 = tips[i][1]
		match (i * 5 + int(tips[i][2] * 9.0)) % 7:
			0, 4:      # a candle on a brass clip
				turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.004), Vector2(0.026, 0.012), Vector2(0.0, 0.008)]), tip + Vector3(0, 0.012, 0), 10)
				_lit(tip + Vector3(0, 0.02, 0), 0.075, 0.0095)
			2:      # a glass float in its net
				var r := rng.randf_range(0.038, 0.062)
				var c := tip + Vector3(0, -r - 0.035, 0)
				turned(glass_of(glass_c[i % 4]), _ball(r), c, 14)
				rod(brass, c + Vector3(0, r, 0), tip + Vector3(0, 0.0, 0), 0.0016, 4)
				for b in [Basis.IDENTITY, Basis(Vector3(1, 0, 0), PI / 2.0), Basis(Vector3(0, 0, 1), PI / 2.0)]:
					ring(linen, c, r + 0.001, 0.0016, b, 18)
			6:
				if tips[i][2] < 0.8:
					bow(tip + Vector3(0, 0.01, 0), d, 0.13, 0.13)
	# a brass star, eight points
	var star := p + Vector3(0, h + 0.07, 0)
	for k in 8:
		var ang := TAU * k / 8.0
		var ln := 0.13 if k % 2 == 0 else 0.07
		var dirn := Vector3(sin(ang), cos(ang), 0) if absf(_star_out(a).z) > 0.5 else Vector3(0, cos(ang), sin(ang))
		obeam(brass, Transform3D.IDENTITY, star, star + dirn * ln, 0.012, 0.022, 0.003)
	var lit := glow(p + Vector3(0, h * 0.5, 0) + _star_out(a) * (spread + 0.35), Color(1.0, 0.72, 0.42), o.get("light", 0.9), 4.5)
	lit.name = "tree_light"
	for e in o.get("parcels", []):      # [x off, z off, w, h, d, turn]
		parcel(Transform3D(_yaw(e[5]), p + Vector3(e[0], 0, e[1])), Vector3(0, e[3] / 2.0, 0), Vector3(e[2], e[3], e[4]), 0.0, int(e[5]))

func _star_out(a: Array) -> Vector3:
	return _p(a[3].get("face", [0, 0, 1])) if a.size() > 3 else Vector3(0, 0, 1)

func _ball(r: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k in 9:
		var t_ := -PI / 2.0 + PI * k / 8.0
		o.append(Vector2(maxf(0.0, cos(t_) * r), sin(t_) * r))
	return o

## ["lantern", [x,y,z]]: a small brass storm lantern, a candle in it (a window's sill)
func _put_lantern(a: Array) -> void:
	var p := _p(a[0])
	var s: float = a[1] if a.size() > 1 else 1.0
	var k := Basis.from_scale(Vector3.ONE * s)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.062, 0.014), Vector2(0.05, 0.02), Vector2(0.0, 0.02)]), p, 14, k)
	turned(brass, PackedVector2Array([Vector2(0.056, 0.168), Vector2(0.064, 0.172), Vector2(0.03, 0.205), Vector2(0.014, 0.215), Vector2(0.0, 0.216)]), p, 14, k)
	turned(glass_of(Color(0.9, 0.95, 0.9, 0.16)), PackedVector2Array([Vector2(0.046, 0.02), Vector2(0.052, 0.09), Vector2(0.046, 0.168)]), p, 14, k)
	for i in 4:
		var d := Vector3(cos(TAU * i / 4.0 + 0.78), 0, sin(TAU * i / 4.0 + 0.78)) * 0.056 * s
		rod(brass, p + d + Vector3(0, 0.014 * s, 0), p + d + Vector3(0, 0.172 * s, 0), 0.0028 * s, 5)
	ring(brass, p + Vector3(0, 0.235 * s, 0), 0.022 * s, 0.0025 * s, Basis(Vector3(1, 0, 0), PI / 2.0), 14)
	_lit(p + Vector3(0, 0.02 * s, 0), 0.07 * s, 0.017 * s)

## ["runner", from, to, half width, step]: cedar laid along a table's middle, candles in it
func _put_runner(a: Array) -> void:
	var p := _p(a[0])
	var q := _p(a[1])
	var w: float = a[2]
	var along := (q - p).normalized()
	var side := along.cross(Vector3.UP)
	var n := int(p.distance_to(q) / 0.046)
	for i in n:
		var c := p.lerp(q, (i + 0.5) / n)
		for m in 3:
			var e := rng.randf_range(-1.0, 1.0)
			var d := (side * e + along * rng.randf_range(-0.7, 0.7)).normalized()
			green("cedar", Transform3D(_along(d, Vector3.UP).scaled(Vector3.ONE * w / 0.17 * rng.randf_range(0.6, 0.95)), c + Vector3(0, rng.randf_range(0.012, 0.035), 0)), _cedar_green())
		if i % 11 == 5:
			for m in 3:
				green("berry", Transform3D(Basis.from_scale(Vector3.ONE * 0.019), c + side * rng.randf_range(-0.06, 0.06) + along * m * 0.018 + Vector3(0, 0.045, 0)), Color("b01c20"))
	var step: float = a[3] if a.size() > 3 else 0.0
	if step > 0.0:
		for i in int(p.distance_to(q) / step):
			var c := p + along * step * (i + 0.5)
			turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.02, 0.02), Vector2(0.016, 0.034), Vector2(0.0, 0.034)]), c, 12)
			_lit(c + Vector3(0, 0.032, 0), rng.randf_range(0.1, 0.16), 0.011)

## ["holly", from, to]: holly and berries laid along a mantel
func _put_holly(a: Array) -> void:
	var p := _p(a[0])
	var q := _p(a[1])
	var along := (q - p).normalized()
	var side := along.cross(Vector3.UP)
	var n := int(p.distance_to(q) / 0.035)
	for i in n:
		var c := p.lerp(q, (i + 0.5) / n)
		for m in 2:
			var d := (side * rng.randf_range(-1.0, 1.0) + along * rng.randf_range(-1.0, 1.0) + Vector3.UP * rng.randf_range(0.0, 0.7)).normalized()
			green("holly", Transform3D(_along(d, Vector3.UP + side * 0.3).scaled(Vector3.ONE * rng.randf_range(0.8, 1.1)), c + Vector3(0, 0.014, 0)), Color("35603a") * rng.randf_range(0.85, 1.15))
		if i % 5 == 2:
			for m in 4:
				green("berry", Transform3D(Basis.from_scale(Vector3.ONE * 0.016), c + Vector3(rng.randf_range(-1, 1) * 0.02, 0.038 + rng.randf() * 0.012, rng.randf_range(-1, 1) * 0.02)), Color("c0221f"))

## ["scarf", [x,y,z], radius, out]: a tiny knitted scarf round something, its ends hanging down in front
func _put_scarf(a: Array) -> void:
	var p := _p(a[0])
	var r: float = a[1]
	var out := _p(a[2]).normalized()
	var wool := cloth_of("jersey_melange", Color("b43a34"), 0.12)
	var pale := cloth_of("jersey_melange", Color("ecdcb8"), 0.12)
	for k in 2:
		ring(wool, p + Vector3(0, k * 0.022, 0), r + 0.006, 0.014, Basis(Vector3(1, 0, 0), 0.1 * (k * 2 - 1)), 22)
	var right := Vector3.UP.cross(out).normalized()
	for e in [[-0.018, 0.13], [0.024, 0.09]]:
		var top: Vector3 = p + out * (r + 0.02) + right * e[0]
		for k in 5:
			var ln: float = e[1] / 5.0
			obox(pale if k == 3 else wool, Transform3D(Basis(right, Vector3.UP, out), top), Vector3(0, -ln * (k + 0.5), 0.0), Vector3(0.036, ln + 0.001, 0.012), 0.004)
	osoft(wool, Transform3D(Basis(right, Vector3.UP, out), p + out * (r + 0.02)), Vector3(0, 0.004, 0.004), Vector3(0.044, 0.038, 0.03), 0.012)

# ---------------------------------------------------------------- the other seasons

func _maple() -> Color:
	return [Color("d8942a"), Color("c8581e"), Color("a8301e"), Color("dcb43c"), Color("b8461e")][rng.randi() % 5] * rng.randf_range(0.88, 1.08)

## ["jar", [x,y,z], what, size]: a jar of what is out: maple, huckleberry, foxglove, daffodil, violet, thrift, fern, blossom, wild
func _put_jar(a: Array) -> void:
	var p := _p(a[0])
	var what: String = a[1]
	var s: float = a[2] if a.size() > 2 else 1.0
	var tall := what in ["foxglove", "blossom", "fern", "huckleberry", "maple"]
	var h := (0.24 if tall else 0.13) * s
	var r := (0.062 if tall else 0.045) * s
	var glaze := {"maple": Color("5a6e78"), "huckleberry": Color("5a6e78"), "foxglove": Color("dcd4c0"), "daffodil": Color("e8e4d8"), "violet": Color("a8c4c0"),
		"thrift": Color("c8d8d8"), "fern": Color("7a5a40"), "blossom": Color("6e8a94"), "wild": Color("e0c8a0")}
	turned(Kit.flat(glaze.get(what, Color("dcd4c0")), 0.25), PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.72, 0.0), Vector2(r, h * 0.35), Vector2(r * 0.92, h * 0.65), Vector2(r * 0.52, h * 0.88),
		Vector2(r * 0.66, h), Vector2(r * 0.56, h), Vector2(r * 0.44, h * 0.88), Vector2(0.0, h * 0.8)]), p, 18)
	var top := p + Vector3(0, h * 0.9, 0)
	var n: int = {"maple": 5, "huckleberry": 6, "foxglove": 4, "daffodil": 7, "violet": 9, "thrift": 9, "fern": 9, "blossom": 4, "wild": 9}.get(what, 6)
	var stem_m := Kit.flat(Color("5a7040") if what not in ["maple", "blossom", "huckleberry"] else Color("5a4030"), 0.9)
	for i in n:
		var t_ := TAU * i / n + rng.randf_range(-0.3, 0.3)
		var lean := rng.randf_range(0.12, 0.42) * (1.0 if i > 0 else 0.2)
		var d := Vector3(cos(t_) * lean, 1.0, sin(t_) * lean).normalized()
		var away := Vector3(cos(t_), 0.25, sin(t_)).normalized()
		match what:
			"maple", "blossom", "huckleberry":      # a branch, twigs, leaves or flowers along it
				var ln := rng.randf_range(0.34, 0.5) * s
				var bend := top + d * ln * 0.5
				var tip := bend + (d + away * 0.35).normalized() * ln * 0.5
				rod(stem_m, top - d * 0.08, bend, 0.0036 * s, 5)
				rod(stem_m, bend, tip, 0.0024 * s, 5)
				var m := 9 if what == "maple" else 14
				for k in m:
					var u := 0.35 + 0.65 * (k + 0.5) / m
					var c := top.lerp(bend, minf(1.0, u * 2.0)) if u < 0.5 else bend.lerp(tip, (u - 0.5) * 2.0)
					var g := (away.rotated(d, rng.randf_range(-2.4, 2.4)) + d * 0.4 + Vector3.DOWN * 0.1).normalized()
					if what == "maple":
						green("maple", Transform3D(_along(g, Vector3.UP + g * 0.2).scaled(Vector3.ONE * s * rng.randf_range(0.7, 1.05)), c + g * 0.03 * s), _maple())
					elif what == "huckleberry":
						green("oval", Transform3D(_along(g, Vector3.UP).scaled(Vector3.ONE * s * 0.75), c), Color("5a7a44").lerp(Color("a85030"), rng.randf() * 0.7))
						if k % 2 == 0:
							green("berry", Transform3D(Basis.from_scale(Vector3.ONE * 0.012 * s), c + g * 0.02 + Vector3(0, -0.012, 0)), Color("d03428"))
					else:
						_flower(c + g * 0.012, g, 5, 0.017 * s, Color("f8e4e4").lerp(Color("f0b8c4"), rng.randf()), Color("e8c050"))
			"foxglove":
				var ln := rng.randf_range(0.5, 0.68) * s
				d = Vector3(cos(t_) * lean * 0.4, 1.0, sin(t_) * lean * 0.4).normalized()
				rod(stem_m, top - Vector3(0, 0.1, 0), top + d * ln, 0.0036 * s, 5)
				var c0: Color = [Color("c878b4"), Color("e4b8d8"), Color("b8609c"), Color("f0e4ec")][i % 4]
				for k in 17:
					var u := 0.34 + 0.64 * k / 17.0
					var ang := t_ + sin(k * 2.4) * 1.5
					var g := Vector3(cos(ang), -0.55, sin(ang)).normalized()
					var size_ := 0.052 * s * (1.25 - u)
					for q in 5:      # a bell: petals round its mouth, drawn in at the stalk
						var pd := g.rotated(g.cross(Vector3.UP).normalized(), 0.0)
						var rr := _along(g, Vector3.UP) * Basis(Vector3.UP, TAU * q / 5.0) * Basis(Vector3(1, 0, 0), 0.3)
						green("petal", Transform3D(rr.scaled(Vector3(size_ * 0.95, size_ * 1.5, size_)), top + d * ln * u + pd * 0.004), c0 * (0.92 + 0.02 * q))
				if i < 3:
					for k in 3:
						var g2 := (away.rotated(Vector3.UP, k * 2.1) + Vector3.UP * 0.4).normalized()
						green("oval", Transform3D(_along(g2, Vector3.UP).scaled(Vector3.ONE * 2.1 * s), top), Color("5c7a48"))
			"daffodil":
				var ln := rng.randf_range(0.2, 0.28) * s
				rod(stem_m, top - Vector3(0, 0.06, 0), top + d * ln, 0.003 * s, 5)
				var head := top + d * ln
				var face := (away + Vector3.UP * 0.1).normalized()
				_flower(head, face, 6, 0.036 * s, Color("f8e07a"), Color("f0a030"))
				turned(Kit.flat(Color("f0a028"), 0.7), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.002), Vector2(0.011, 0.018), Vector2(0.015, 0.023), Vector2(0.009, 0.018), Vector2(0.0, 0.004)]), head, 9, _along(face, Vector3.UP).scaled(Vector3.ONE * s))
				for k in 2:
					green("strap", Transform3D(_along((d + away * rng.randf_range(0.0, 0.3)).normalized(), away.rotated(Vector3.UP, rng.randf() * TAU)).scaled(Vector3.ONE * s * rng.randf_range(0.7, 1.0)), top - Vector3(0, 0.05, 0)), Color("6a8a50"))
			"violet":
				var ln := rng.randf_range(0.05, 0.1) * s
				rod(stem_m, top - Vector3(0, 0.03, 0), top + d * ln, 0.0016 * s, 4)
				_flower(top + d * ln, (away + Vector3.UP * 0.4).normalized(), 5, 0.017 * s, Color("7a58b8").lerp(Color("5a3c98"), rng.randf()), Color("f0d060"))
				green("oval", Transform3D(_along((away + Vector3.UP * 0.1).normalized(), Vector3.UP).scaled(Vector3.ONE * 1.1 * s), top), Color("5a8048"))
			"thrift":      # sea-pinks
				var ln := rng.randf_range(0.09, 0.19) * s
				rod(stem_m, top - Vector3(0, 0.04, 0), top + d * ln, 0.0018 * s, 4)
				for k in 14:
					var pd := Vector3(sin(k * 2.4) * sqrt(k / 14.0), 1.0 - k / 14.0 * 0.9, cos(k * 2.4) * sqrt(k / 14.0)).normalized()
					green("petal", Transform3D(_along(pd, Vector3.UP + pd.cross(Vector3.RIGHT)).scaled(Vector3(0.018, 0.018, 0.018) * s), top + d * ln), Color("e88cb0").lerp(Color("d0709c"), rng.randf()))
				green("strap", Transform3D(_along((away + Vector3.UP * 0.9).normalized(), -away).scaled(Vector3.ONE * 0.42 * s), top - Vector3(0, 0.02, 0)), Color("7a9460"))
			"fern":
				green("fern", Transform3D(_along(d, away).scaled(Vector3.ONE * s * rng.randf_range(0.75, 1.05)), top - Vector3(0, 0.05, 0)), Color("6a9450") * rng.randf_range(0.85, 1.1))
			"wild":
				var ln := rng.randf_range(0.1, 0.24) * s
				rod(stem_m, top - Vector3(0, 0.05, 0), top + d * ln, 0.002 * s, 4)
				var c: Color = [Color("f4f0e4"), Color("8098d8"), Color("e8a0b8"), Color("f0c848")][i % 4]
				_flower(top + d * ln, (d + away * 0.6).normalized(), 5 + i % 3, 0.02 * s, c, Color("e8b840"))
				green("oval", Transform3D(_along((away + Vector3.UP * 0.5).normalized(), Vector3.UP).scaled(Vector3.ONE * 0.9 * s), top + d * ln * 0.4), Color("6a8a50"))

func _flower(p: Vector3, face: Vector3, petals: int, r: float, c: Color, eye: Color) -> void:
	var f := _along(face, Vector3.UP)      # +y out of the flower
	for k in petals:
		var b := f * Basis(Vector3.UP, TAU * k / petals) * Basis(Vector3(1, 0, 0), 1.2)
		green("petal", Transform3D(b.scaled(Vector3.ONE * r), p), c)
	green("berry", Transform3D(Basis.from_scale(Vector3.ONE * r * 0.55), p + face * r * 0.12), eye)

## ["squash", [x,y,z], size, colour, out]: a ribbed pumpkin or squash with its stalk; with `out`, a face is carved that way and a
## candle burns in it
func _put_squash(a: Array) -> void:
	var p := _p(a[0])
	var s: float = a[1]
	var c := Color(str(a[2])) if a.size() > 2 else Color("d07a24")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(i: int, j: int) -> Vector3:
		var t_ := TAU * i / 40.0
		var v := -PI / 2.0 + PI * j / 14.0
		var r := s * (1.0 - 0.13 * pow(absf(cos(t_ * 4.0)), 0.5) * cos(v)) if true else s
		var y := sin(v) * s * 0.74 - (s * 0.16 * pow(maxf(0.0, sin(v)), 6.0))
		return Vector3(cos(t_) * cos(v) * r, y + s * 0.72, sin(t_) * cos(v) * r)
	for j in 14:
		for i in 40:
			for q in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
				st.set_uv(Vector2.ZERO)
				st.set_smooth_group(1)
				st.add_vertex(pt.call(q[0], q[1]))
	st.generate_normals()
	st.index()
	st.generate_tangents()
	add(Kit.flat(c, 0.55), st.commit(), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p))
	if a.size() > 3:      # Wynn's: two eyes and a kind mouth, a candle inside
		var out := _p(a[3]).normalized()
		var right := Vector3.UP.cross(out)
		var on := func(u: float, v: float) -> Vector3:      # across the face and up it, both in radii
			var w := sqrt(maxf(0.0, 1.0 - u * u - v * v))
			return p + (right * u + out * w) * s * 0.99 + Vector3(0, v * s * 0.74 + s * 0.72, 0)
		var light := StandardMaterial3D.new()
		light.albedo_color = Color.BLACK
		light.emission_enabled = true
		light.emission = Color(1.0, 0.62, 0.2)
		light.emission_energy_multiplier = 3.0
		light.cull_mode = BaseMaterial3D.CULL_DISABLED
		no_shadow[light] = true
		var cut := SurfaceTool.new()
		cut.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tris := [[-0.42, 0.18, -0.16, 0.18, -0.29, 0.46], [0.16, 0.18, 0.42, 0.18, 0.29, 0.46], [-0.07, -0.02, 0.07, -0.02, 0.0, 0.12]]
		for k in 8:      # the smile, tapering to its corners
			var u0 := -0.5 + k / 8.0
			var u1 := u0 + 0.125
			var low := func(u: float) -> float: return -0.52 + u * u * 1.1
			var high := func(u: float) -> float: return -0.36 + u * u * 0.46
			tris.append([u0, low.call(u0), u1, low.call(u1), u1, high.call(u1)])
			tris.append([u0, low.call(u0), u1, high.call(u1), u0, high.call(u0)])
		for q in tris:
			for k in 3:
				cut.set_normal(out)
				cut.set_uv(Vector2.ZERO)
				cut.add_vertex(on.call(q[k * 2], q[k * 2 + 1]) + out * 0.004)
		cut.generate_tangents()
		add(light, cut.commit(), Transform3D.IDENTITY)
		glow(p + out * s * 1.5 + Vector3(0, s * 0.8, 0), Color(1.0, 0.6, 0.25), 0.4, 1.6)
	var top := p + Vector3(0, s * 1.28, 0)
	rod(Kit.flat(Color("7a7040"), 0.9), top, top + Vector3(0.12 * s, 0.24 * s, 0.05 * s), 0.09 * s, 6)

## ["apples", [x,y,z], n]: a turned bowl of apples
func _put_apples(a: Array) -> void:
	var p := _p(a[0])
	var n: int = int(a[1]) if a.size() > 1 else 7
	turned(oak, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.062, 0.012), Vector2(0.12, 0.05), Vector2(0.138, 0.08), Vector2(0.128, 0.08), Vector2(0.1, 0.05), Vector2(0.0, 0.028)]), p, 24)
	for i in n:
		var c := p + Vector3(0, 0.068, 0)
		if i < 5:
			c += Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 0.068
		else:
			c += Vector3(cos(i * 2.6) * 0.03, 0.05, sin(i * 2.6) * 0.03)
		turned(Kit.flat([Color("b03024"), Color("c8a83c"), Color("a82c28"), Color("8c9c3c")][i % 4], 0.35), PackedVector2Array([Vector2(0.0, -0.028), Vector2(0.016, -0.034), Vector2(0.035, -0.012), Vector2(0.038, 0.008), Vector2(0.026, 0.03), Vector2(0.01, 0.03), Vector2(0.0, 0.022)]), c, 12, Basis(Vector3(0, 0, 1), rng.randf_range(-0.3, 0.3)))
		rod(oak_dark, c + Vector3(0, 0.022, 0), c + Vector3(0.004, 0.042, 0), 0.0016, 4)

## ["leaves", from, to, n]: fallen maple leaves laid along a table or a mantel
func _put_leaves(a: Array) -> void:
	var p := _p(a[0])
	var q := _p(a[1])
	var w: float = a[3] if a.size() > 3 else 0.08
	var side := (q - p).normalized().cross(Vector3.UP)
	for i in int(a[2]):
		var c := p.lerp(q, (i + rng.randf()) / float(a[2])) + side * rng.randf_range(-w, w)
		var d := Vector3(cos(rng.randf() * TAU), 0.04, sin(rng.randf() * TAU)).normalized()
		green("maple", Transform3D(_along(d, Vector3.UP).scaled(Vector3.ONE * rng.randf_range(0.7, 1.05)), c + Vector3(0, 0.006 + 0.004 * (i % 3), 0)), _maple())

## ["candle", [x,y,z], tall]: one more candle in a brass dish
func _put_candle(a: Array) -> void:
	var p := _p(a[0])
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.05, 0.012), Vector2(0.046, 0.014), Vector2(0.018, 0.006), Vector2(0.0, 0.006)]), p, 16)
	_lit(p + Vector3(0, 0.006, 0), a[1] if a.size() > 1 else 0.12, 0.014)
