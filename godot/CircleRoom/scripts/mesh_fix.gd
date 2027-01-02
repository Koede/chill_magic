extends Node3D
## Finishes the meshes the exports left rough, in the circle room and the Lantern Bath, when the room loads (the models keep
## their node names, so nothing is exported again). Each change is made on the object's own node, so it travels with it.
## The web rooms' own numbers are in web/bedroom/playable.html and web/bathhouse/lb-furnish.js.
## room.gd and bath.gd call setup(room, "room" or "bath") once everything else is in place.

const CELL := 0.5            # size of the squares the room is sorted into to find a piece's neighbours
const EDGE := 0.006          # how far a box's edges are rounded off, at most

# pieces whose faces were exported inside out (the wardrobe's coats, the hat, the books and boots, the gallery's paper stars...)
const INSIDE_OUT := ["n2001", "n2009", "n265", "n260", "n255", "n1970", "n1942", "n1954", "n1946", "n1934", "n1938", "n1930", "n1950",
	"n2138", "n2141", "n2118", "n2098", "n2101", "n2121", "n2129", "n2109", "n2092", "n2135", "n2115", "n2089", "n2095", "n2112",
	"n2132", "n234", "n232", "n257", "n1871", "n1877", "n2016", "n166", "n230", "n224", "n227", "n266", "n2454", "n2474", "n2450",
	"n2462", "n2470", "n2458", "n2466", "n1988"]
const FLOOR_CUSHIONS := ["n1608", "n1609", "n1610", "n1611", "n1612", "n1613", "n1512", "n1513", "n1514", "n2905", "n2906"]
const BAY_PILLOWS := ["n305", "n306", "n307"]      # the Sea Bay's three pillows (squashed balls)
const LEANING := ["n2440", "n2443", "n2446"]      # bed pillows that hung flat in the air above the others
# the eleven rim candles of the bath (lb-furnish.js candleSpots), 0.13 m tall
const BATH_CANDLES := [[1.86, 0.04, 4.62], [4.54, 0.04, 4.62], [1.86, 0.04, 2.40], [4.54, 0.04, 2.40], [1.71, 0.59, 4.61], [1.92, 0.59, 4.64],
	[1.81, 0.59, 4.57], [4.49, 0.59, 4.61], [4.70, 0.59, 4.64], [4.59, 0.59, 4.57]]

var made := {"tris": 0, "boxes": 0, "smoothed": 0, "books": 0, "flipped": 0}
var nodes := {}
var done := {}
var window_m: ShaderMaterial
var clock := 0.0
var cells := {}
var pending := []     # pieces whose edges are still to be rounded (shadow_merge.gd waits until there are none)
var jobs := []        # each shape once: {mesh, sc: its size, soft: whether its edges are rounded, a: its surfaces, on: the pieces that are it, n: boxes rounded, smooth: whether its faceting was smoothed}
var _by := {}         # [mesh, size] -> its job
var _asked := 0       # pieces whose shape has been read
var _task := -1
var _handed := 0      # jobs put back on their pieces
var _stop := false

func setup(room: Node3D, which: String) -> void:
	name = "MeshFix"
	if Slot.has(self, "--nomeshfix"):      # to compare against
		return
	var t0 := Time.get_ticks_msec()
	_index(room.get_child(0) if which == "room" else room.room_node)
	if which == "room":
		_circle(room)
	else:
		_bath(room)
	for n in nodes.values():
		if n is MeshInstance3D and n.mesh is ArrayMesh and n.skin == null:
			pending.append(n)
			_register(n)
	print("mesh fix: %s in %d ms; %d pieces left to round off" % [made, Time.get_ticks_msec() - t0, pending.size()])

func _index(n: Node) -> void:
	nodes[str(n.name)] = n
	for c in n.get_children():
		_index(c)

func _mat(k: String) -> BaseMaterial3D:
	return nodes[k].get_active_material(0) as BaseMaterial3D if nodes.has(k) and nodes[k] is MeshInstance3D else null

# ---------------------------------------------------------------- the circle room
func _circle(room: Node3D) -> void:
	for k in INSIDE_OUT:
		_right_side_out(k)
	# its plaster was one picture stretched round the whole wall: laid on again by where each point is, half a picture a metre
	var den := Vector3(room.data.centre[0] + 2.27, 0, room.data.centre[2] - 2.04)
	var opening := atan2(room.data.centre[0] - den.x, room.data.centre[2] - den.z)
	for k in ["n1495", "n1496", "n1497"]:
		_den_uv(k, den, opening)
	_scale("n1505", Vector3(1.6, 0.16, 1))
	_scale("n1503", Vector3(2.44, 2.44, 1))
	_scale("n1504", Vector3(2.44, 2.44, 1))
	for k in FLOOR_CUSHIONS:
		_floor_cushion(k)
	for k in BAY_PILLOWS:
		_pillow(k)
	for k in ["n303", "n304"]:
		_bolster(k)
	for k in LEANING:      # tipped back against the headboard, resting on the pillows in front
		if nodes.has(k):
			var n: Node3D = nodes[k]
			var at := n.global_position
			n.global_transform = Transform3D(Basis(Vector3.BACK, -1.0) * n.global_transform.basis, at + Vector3(-0.01, -0.03, 0))
	# and they still hung clear of one another: each let down until it sinks into what is under it (the middle one into
	# the gap between the two below, with the hair pin that lies on it)
	for k in [["n2431", 0.03], ["n2434", 0.03], ["n2437", 0.11], ["n2427", 0.11], ["n2446", 0.125], ["n2440", 0.075], ["n2443", 0.075]]:
		if nodes.has(k[0]):
			nodes[k[0]].global_position.y -= k[1]
	# the two candle sconces at the bed alcove hung 15 cm behind the curved wall (playtest 7 Dec, item 3: a small dark
	# object high on the wall with nothing holding it): each is brought out until its back plate lies against the wall
	for k in [["n24", -0.14], ["n33", 0.14]]:
		if nodes.has(k[0]):
			nodes[k[0]].global_position.z += k[1]
	for i in range(206, 217):
		_log("n%d" % i, i)
	_books(room)
	_bulbs(room)
	_under_vault(room)
	_clear_globes(room)

# the two bookcases in the desk alcove stood square into its arch, their outer tops cut off by the vault in a ragged line
# (FWI-199): their sides, backs and top boards are cut again to the curve, and a moulding follows it over the corner
const VAULT := Vector3(0.748, 1.35, 0.624)      # the alcove's arch, a hair inside: half width, spring, rise
const CASES := ["n106", "n107", "n108", "n68", "n70", "n71"]
const CASE_TOPS := ["n107", "n70"]

# A lantern's globe, a finger's breadth from its own light, threw a shadow over the whole wall, with hard pale triangles
# where the light slipped between its faces (FWI-126): the glass casts none, and nor does the brass round it, whose handle
# would otherwise draw a great arc across the plaster. All its light getting out would then wash the room, so the lamp is
# turned down to keep the walls near what they were.
const GLOBE_LAMP := 0.3
func _clear_globes(room: Node3D) -> void:
	var sky = room.get_node_or_null("Sky")
	var dimmed := []
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var m: Material = mi.get_active_material(0) if mi.mesh != null and mi.mesh.get_surface_count() > 0 else null
		if m == null or not m.resource_name.begins_with("Lantern_01"):
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not m.resource_name.ends_with("_glass"):
			continue
		var middle: Vector3 = mi.global_transform * mi.get_aabb().get_center()
		for l in room.lamps:
			if l in dimmed or not l[0].shadow_enabled or l[0].global_position.distance_to(middle) > 0.15:
				continue
			dimmed.append(l)
			l[1] *= GLOBE_LAMP
			l[0].light_energy = l[1]
			for e in (sky.night_lamps if sky != null else []):      # the hour sets it again from what it noted at the start
				if is_same(e[0], l):
					e[1] *= GLOBE_LAMP

func _arch(lower: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-VAULT.x + lower, -0.1)])
	for i in 97:
		var a := PI - PI * i / 96.0
		out.append(Vector2((VAULT.x - lower) * cos(a), VAULT.y + (VAULT.z - lower) * sin(a)))
	out.append(Vector2(VAULT.x - lower, -0.1))
	return out

func _under_vault(room: Node3D) -> void:
	var middle: float = room.data.centre[0]
	var quads: GDScript = load("res://scripts/bubble_kitchen.gd")
	for k in CASES:
		var mi := nodes.get(k) as MeshInstance3D
		if mi == null or mi.mesh == null:
			push_warning("mesh fix: no bookcase piece " + k)
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		var square := PackedVector2Array()
		for c in [[box.position.x, box.position.y], [box.end.x, box.position.y], [box.end.x, box.end.y], [box.position.x, box.end.y]]:
			square.append(Vector2(c[0] - middle, c[1]))
		var shapes: Array = Geometry2D.intersect_polygons(square, _arch(0.0))
		if k in CASE_TOPS:      # the moulding, from the top board's end down onto the side
			var s := signf(box.get_center().x - middle)
			var corner := PackedVector2Array([Vector2(s * 0.655, 1.42), Vector2(s * 0.745, 1.42), Vector2(s * 0.745, box.end.y), Vector2(s * 0.655, box.end.y)])
			for under in Geometry2D.intersect_polygons(corner, _arch(0.0)):
				shapes.append_array(Geometry2D.clip_polygons(under, _arch(0.03)))
		var q = quads.Quads.new()
		var back := mi.global_transform.affine_inverse()
		var at := func(p: Vector2, z: float) -> Array:
			return [back * Vector3(middle + p.x, p.y, z), Vector2(p.x + z, p.y)]
		for shape: PackedVector2Array in shapes:
			var tris := Geometry2D.triangulate_polygon(shape)
			for z in [box.position.z, box.end.z]:
				var out: Vector3 = back.basis * Vector3(0, 0, -1.0 if z == box.position.z else 1.0)
				for i in range(0, tris.size(), 3):
					q.quad([at.call(shape[tris[i]], z), at.call(shape[tris[i + 1]], z), at.call(shape[tris[i + 2]], z), at.call(shape[tris[i + 2]], z)], out)
			var turn := -1.0 if Geometry2D.is_polygon_clockwise(shape) else 1.0
			for i in shape.size():
				var a := shape[i]
				var b := shape[(i + 1) % shape.size()]
				var n := Vector2(b.y - a.y, a.x - b.x) * turn
				q.quad([at.call(a, box.position.z), at.call(b, box.position.z), at.call(b, box.end.z), at.call(a, box.end.z)], back.basis * Vector3(n.x, n.y, 0))
		if not q.used:
			continue
		var wood := mi.get_active_material(0)
		q.st.generate_tangents()
		var cut: ArrayMesh = q.st.commit()
		cut.surface_set_material(0, wood)
		mi.set_surface_override_material(0, null)
		mi.mesh = cut
		done[cut] = true

func _right_side_out(k: String) -> void:
	if not nodes.has(k) or not (nodes[k] is MeshInstance3D):
		return
	var mi: MeshInstance3D = nodes[k]
	if not (mi.mesh is ArrayMesh) or done.has(mi.mesh):
		return
	done[mi.mesh] = true
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix := _indices(a)
		for i in range(0, ix.size() - 2, 3):
			var c := (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]])
			if c.dot(nn[ix[i]] + nn[ix[i + 1]] + nn[ix[i + 2]]) > 0.0:      # Godot's front faces wind the other way
				var t := ix[i + 1]
				ix[i + 1] = ix[i + 2]
				ix[i + 2] = t
		a[Mesh.ARRAY_INDEX] = ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, mi.mesh.surface_get_material(s))
	mi.mesh = out
	made.flipped += 1

func _indices(a: Array) -> PackedInt32Array:
	if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
		return a[Mesh.ARRAY_INDEX]
	return PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))

func _den_uv(k: String, den: Vector3, opening: float) -> void:
	if not nodes.has(k) or not (nodes[k] is MeshInstance3D):
		return
	var mi: MeshInstance3D = nodes[k]
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv := PackedVector2Array()
		for p in v:
			var w := mi.global_transform * p
			var turn := wrapf(atan2(w.x - den.x, w.z - den.z) - opening, 0.0, TAU)
			uv.append(Vector2(turn * 1.2, -w.y) * 0.5)
		a[Mesh.ARRAY_TEX_UV] = uv
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.generate_tangents()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		out.surface_set_material(s, mi.mesh.surface_get_material(s))
	mi.mesh = out
	var m := _mat(k)
	if m != null:
		m = m.duplicate()
		m.uv1_scale = Vector3.ONE
		m.uv1_offset = Vector3.ZERO
		m.texture_repeat = true
		mi.set_surface_override_material(0, m)

func _scale(k: String, by: Vector3) -> void:
	var m := _mat(k)
	if m == null:
		return
	m = m.duplicate()
	m.uv1_scale *= by
	m.texture_repeat = true
	nodes[k].set_surface_override_material(0, m)

# the size of a piece in metres, along its own axes
func _size(mi: MeshInstance3D) -> Vector3:
	return mi.mesh.get_aabb().size * mi.global_transform.basis.get_scale()

func _swap(mi: MeshInstance3D, st: SurfaceTool, m: Material) -> void:
	st.index()
	st.generate_tangents()
	var mesh := st.commit()
	made.tris += mesh.surface_get_array_index_len(0) / 3
	mi.mesh = mesh
	mi.set_surface_override_material(0, m)

# a skin over rows of points, each row going once round
func _skin(st: SurfaceTool, rows: Array, uvs: Array, flip := false) -> void:
	for j in rows.size() - 1:
		var n: int = rows[j].size()
		for i in n - 1:
			var q := [[j, i], [j + 1, i + 1], [j, i + 1], [j, i], [j + 1, i], [j + 1, i + 1]]
			if flip:
				q.reverse()
			for p in q:
				st.set_uv(uvs[p[0]][p[1]])
				st.add_vertex(rows[p[0]][p[1]])

# the cushion's own cover, as it was: flat colour, the room's stylised look
func _cloth(k: String) -> Material:
	return _mat(k)

# a floor cushion: a piped seam round the middle, a button drawn in, the cover pulled into soft pleats (it was a squashed ball)
func _floor_cushion(k: String) -> void:
	if not nodes.has(k) or not nodes[k].is_visible_in_tree():      # the den's are taken out in Godot (data godotHidden)
		return
	var mi: MeshInstance3D = nodes[k]
	var size := _size(mi)
	var m := _cloth(k)
	var b := mi.mesh.get_aabb()
	var half := b.size / 2.0
	var c := b.get_center()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var seg := 24
	var rings := [0.0, 0.14, 0.32, 0.52, 0.72, 0.87, 0.96, 1.0]
	for side in [1.0, -1.0]:
		var rows := []
		var uvs := []
		for p: float in rings:
			var row := PackedVector3Array()
			var uv := PackedVector2Array()
			for i in seg + 1:
				var a := TAU * i / seg
				var y := pow(1.0 - pow(p, 2.8), 0.55) * 0.97
				y -= 0.42 * exp(-pow(p / 0.17, 2.0)) * (1.0 if side > 0.0 else 0.4)
				y *= 1.0 + 0.035 * cos(a * 8.0) * sin(p * PI)
				y = maxf(y, 0.03)
				var x := Vector3(cos(a) * p * 0.985, y * side, sin(a) * p * 0.985)
				row.append(c + x * half)
				uv.append(Vector2(x.x * size.x, x.z * size.z) * 1.4)
			rows.append(row)
			uvs.append(uv)
		_skin(st, rows, uvs, side < 0.0)
	var rows := []      # the piping, a cord 16 mm thick
	var uvs := []
	for j in 7:
		var t := TAU * j / 6.0
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in seg + 1:
			var a := TAU * i / seg
			row.append(c + Vector3(cos(a) * (half.x - (0.009 - cos(t) * 0.008) / size.x * b.size.x), sin(t) * 0.008 / size.y * b.size.y, sin(a) * (half.z - (0.009 - cos(t) * 0.008) / size.z * b.size.z)))
			uv.append(Vector2(a * 0.4, t * 0.01))
		rows.append(row)
		uvs.append(uv)
	_skin(st, rows, uvs)
	st.generate_normals()
	_swap(mi, st, m)

# a pillow: square-cornered, full in the middle and pinched to a seam at the edges, in the ball's own box, so it keeps its
# thickness, its tilt and its cover
func _pillow(k: String) -> void:
	if not nodes.has(k):
		return
	var mi: MeshInstance3D = nodes[k]
	var b := mi.mesh.get_aabb()
	var c := b.get_center()
	var half := b.size / 2.0
	var n := 12
	var rows := []
	var uvs := []
	for side in [1.0, -1.0]:
		for j in n + 1:
			var row := PackedVector3Array()
			var uv := PackedVector2Array()
			var v := -1.0 + 2.0 * j / n
			for i in n + 1:
				var u := -1.0 + 2.0 * i / n
				var full := sqrt(maxf(0.0, (1.0 - pow(absf(u), 5.0)) * (1.0 - pow(absf(v), 5.0))))
				var y: float = side * pow(full, 0.6)      # the two halves meet at the seam
				var x := u * (1.0 - 0.06 * (1.0 - v * v))      # the sides draw in a little between the corners
				var z := v * (1.0 - 0.06 * (1.0 - u * u))
				row.append(c + Vector3(x, y, z) * half)
				uv.append(Vector2(u, v) * 0.5 + Vector2(0.5, 0.5))
			rows.append(row)
			uvs.append(uv)
	var top := rows.slice(0, n + 1)
	var under := rows.slice(n + 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	_skin(st, top, uvs.slice(0, n + 1), false)
	_skin(st, under, uvs.slice(n + 1), true)
	st.generate_normals()
	var a := st.commit_to_arrays()
	var out := 0.0
	for i in range(0, a[Mesh.ARRAY_VERTEX].size(), 5):
		out += a[Mesh.ARRAY_NORMAL][i].dot(a[Mesh.ARRAY_VERTEX][i] - c)
	if out < 0.0:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		_skin(st, top, uvs.slice(0, n + 1), true)
		_skin(st, under, uvs.slice(n + 1), false)
		st.generate_normals()
	_swap(mi, st, _mat(k))

# a bolster with rounded, gathered ends (they were cut square)
func _bolster(k: String) -> void:
	if not nodes.has(k):
		return
	var mi: MeshInstance3D = nodes[k]
	var m := _mat(k)
	var b := mi.mesh.get_aabb()
	var size := _size(mi)
	var ax := 0 if size.x >= size.y and size.x >= size.z else (1 if size.y >= size.z else 2)
	var u := (ax + 1) % 3
	var w := (ax + 2) % 3
	var r := size[u] / 2.0
	var l := size[ax] / 2.0
	var prof := [[-l + 0.002, 0.0], [-l - 0.004, 0.012], [-l + 0.002, 0.018], [-l + 0.001, r * 0.45], [-l + 0.008, r * 0.8], [-l + 0.02, r * 0.97], [-l + 0.04, r],
		[l - 0.04, r], [l - 0.02, r * 0.97], [l - 0.008, r * 0.8], [l - 0.001, r * 0.45], [l - 0.002, 0.018], [l + 0.004, 0.012], [l - 0.002, 0.0]]
	var rows := []
	var uvs := []
	for p in prof:
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in 21:
			var a := TAU * i / 20.0
			var pull := 1.0 + (0.04 * cos(a * 10.0) if p[1] < r * 0.9 and p[1] > 0.015 else 0.0)
			var at := Vector3.ZERO
			at[ax] = p[0] / size[ax] * b.size[ax]
			at[u] = cos(a) * p[1] * pull / size[u] * b.size[u]
			at[w] = sin(a) * p[1] * pull / size[w] * b.size[w]
			row.append(b.get_center() + at)
			uv.append(Vector2(a * r, p[0] + (p[1] if p[0] > 0.0 else -p[1])) * 2.0)
		rows.append(row)
		uvs.append(uv)
	_swap(mi, _outward(rows, uvs, b.get_center()), m)

# a skin with its faces turned out from the middle, whichever way round its rows run
func _outward(rows: Array, uvs: Array, middle: Vector3) -> SurfaceTool:
	for flip in [false, true]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		_skin(st, rows, uvs, flip)
		st.generate_normals()
		var a := st.commit_to_arrays()
		var out := 0.0
		for i in range(0, a[Mesh.ARRAY_VERTEX].size(), 7):
			out += a[Mesh.ARRAY_NORMAL][i].dot(a[Mesh.ARRAY_VERTEX][i] - middle)
		if out > 0.0 or flip:
			return st
	return null

# firewood: bark, not quite round, with rings on the sawn ends (they were smooth brown sticks)
var _bark: StandardMaterial3D
var _cut: StandardMaterial3D

func _log(k: String, seed_: int) -> void:
	if not nodes.has(k):
		return
	var mi: MeshInstance3D = nodes[k]
	if _bark == null:
		_bark = StandardMaterial3D.new()      # flat colour, like the rest of the room
		_bark.albedo_color = Color(0.36, 0.25, 0.17)
		_bark.roughness = 1.0
		var g := Gradient.new()
		g.set_color(0, Color(0.52, 0.36, 0.22))
		g.set_color(1, Color(0.2, 0.13, 0.08))
		for i in range(1, 12):
			g.add_point(i / 13.0, Color(0.76, 0.57, 0.37) if i % 2 else Color(0.64, 0.45, 0.28))
		g.add_point(0.94, Color(0.58, 0.4, 0.26))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.47, 0.53)
		tex.fill_to = Vector2(0.97, 0.53)
		tex.width = 128
		tex.height = 128
		_cut = StandardMaterial3D.new()
		_cut.albedo_texture = tex
		_cut.roughness = 0.95
	var b := mi.mesh.get_aabb()
	var ax := 0 if b.size.x >= b.size.y and b.size.x >= b.size.z else (1 if b.size.y >= b.size.z else 2)
	var u := (ax + 1) % 3
	var w := (ax + 2) % 3
	var l := b.size[ax] / 2.0
	var r := b.size[u] / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var bump := []
	for i in 14:
		bump.append(rng.randf_range(0.9, 1.0))
	var at := func(t: float, i: int, rr: float) -> Vector3:
		var a := TAU * (i % 14) / 14.0
		var p := Vector3.ZERO
		p[ax] = t
		p[u] = cos(a) * rr * bump[i % 14]
		p[w] = sin(a) * rr * bump[i % 14]
		return b.get_center() + p
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rows := []
	var uvs := []
	for t in [[-l, 0.95], [-l + 0.006, 1.0], [-l * 0.3, 0.98], [l * 0.35, 1.0], [l - 0.006, 1.0], [l, 0.95]]:
		var row := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in 15:
			row.append(at.call(t[0], i, r * t[1]))
			uv.append(Vector2(i / 14.0 * 0.5, t[0] * 1.2 + seed_ * 0.37))
		rows.append(row)
		uvs.append(uv)
	_skin(st, rows, uvs)
	st.generate_normals()
	st.index()
	st.generate_tangents()
	st.commit(mesh)
	var ends := SurfaceTool.new()
	ends.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var n := Vector3.ZERO
		n[ax] = side
		var middle: Vector3 = b.get_center() + n * l
		for i in 14:
			var q := [[middle, Vector2(0.5, 0.5)]]
			for j: int in [i, i + 1]:
				var a := TAU * (j % 14) / 14.0
				q.append([at.call(side * l, j, r * 0.95), Vector2(0.5 + cos(a) * 0.49, 0.5 + sin(a) * 0.49)])
			var q0: Vector3 = q[0][0]
			var face: Vector3 = (q[1][0] - q0).cross(q[2][0] - q0)
			if face.dot(n) > 0.0:
				q = [q[0], q[2], q[1]]
			for p in q:
				ends.set_normal(n)
				ends.set_uv(p[1])
				ends.add_vertex(p[0])
	ends.commit(mesh)
	mesh.surface_set_material(0, _bark)
	mesh.surface_set_material(1, _cut)
	made.tris += 14 * 12
	mi.mesh = mesh
	for i in mi.get_surface_override_material_count():
		mi.set_surface_override_material(i, null)

# ---------------------------------------------------------------- books
# A book that came as one coloured block gets boards, a rounded back and pages set in between. The back faces the room.
var _pages: StandardMaterial3D

func _books(room: Node3D) -> void:
	_pages = StandardMaterial3D.new()
	_pages.albedo_color = Color(0.86, 0.79, 0.66)
	_pages.roughness = 0.95
	var mid: Vector3 = room.v3(room.data.centre)
	for k in nodes.keys():
		var mi := nodes[k] as MeshInstance3D
		if mi == null or not (mi.mesh is ArrayMesh) or not mi.is_visible_in_tree() or mi.mesh.get_surface_count() != 1 or mi.mesh.surface_get_array_len(0) != 24:
			continue
		var m := _mat(k)
		if m == null or m.albedo_texture != null or m.emission_enabled or m.transparency != 0:
			continue
		var s := _size(mi)
		var up := mi.global_transform.basis.y.normalized()
		if absf(up.y) < 0.9 or s.y < 0.1 or s.y > 0.3:
			continue
		var thin := 0 if s.x < s.z else 2
		if s[thin] < 0.012 or s[thin] > 0.07 or s[2 - thin] < 0.09 or s[2 - thin] > 0.2:
			continue
		var deep := 2 - thin
		var to_mid := mi.global_transform.basis.inverse() * (mid - mi.global_position)
		_book(mi, thin, deep, 1.0 if to_mid[deep] > 0.0 else -1.0, s, m)
		made.books += 1

func _book(mi: MeshInstance3D, thin: int, deep: int, front: float, s: Vector3, m: Material) -> void:
	var b := mi.mesh.get_aabb()
	var c := b.get_center()
	var k := b.size / s      # metres to the mesh's own units
	var h := s / 2.0
	var board := minf(0.003, s[thin] * 0.16)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var block := func(t: SurfaceTool, lo: Array, hi: Array) -> void:      # each [across, up, deep] in metres from the middle
		for ax in 3:
			for side in 2:
				var q := []
				var u: int = (ax + 1) % 3
				var w: int = (ax + 2) % 3
				for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var p := [0.0, 0.0, 0.0]
					p[ax] = [lo, hi][side][ax]
					p[u] = [lo, hi][e[0]][u]
					p[w] = [lo, hi][e[1]][w]
					q.append(p)
				var mid := Vector3((lo[0] + hi[0]) / 2.0, (lo[1] + hi[1]) / 2.0, (lo[2] + hi[2]) / 2.0)
				var out := Vector3.ZERO
				out[ax] = 1.0 if side == 1 else -1.0
				_quad(t, q, thin, deep, front, c, k, out, mid)
	block.call(st, [-h[thin], -h.y, -h[deep]], [-h[thin] + board, h.y, h[deep] - 0.004])
	block.call(st, [h[thin] - board, -h.y, -h[deep]], [h[thin], h.y, h[deep] - 0.004])
	var last := []
	for i in 7:      # the rounded back
		var a := PI * i / 6.0
		var now := [-cos(a) * h[thin], 0.0, h[deep] - 0.005 + sin(a) * 0.005]
		if not last.is_empty():
			var mid := Vector3(0, 0, h[deep] - 0.005)
			var out := Vector3((now[0] + last[0]) / 2.0, 0, (now[2] + last[2]) / 2.0) - mid
			_quad(st, [[last[0], -h.y, last[2]], [now[0], -h.y, now[2]], [now[0], h.y, now[2]], [last[0], h.y, last[2]]], thin, deep, front, c, k, out, mid)
			for y in [-h.y, h.y]:
				_quad(st, [[last[0], y, last[2]], [now[0], y, now[2]], [now[0] * 0.9, y, h[deep] - 0.007], [last[0] * 0.9, y, h[deep] - 0.007]], thin, deep, front, c, k, Vector3(0, y, 0), Vector3.ZERO)
		last = now
	st.index()
	var mesh := st.commit()
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	block.call(st2, [-h[thin] + board, -h.y + 0.004, -h[deep] + 0.004], [h[thin] - board, h.y - 0.004, h[deep] - 0.005])
	st2.commit(mesh)
	mesh.surface_set_material(0, m)
	mesh.surface_set_material(1, _pages)
	made.tris += 24 + 36 + 12
	var over := mi.get_surface_override_material(0)
	mi.mesh = mesh
	mi.set_surface_override_material(0, over)

# one face, given in [across, up, deep] metres from the book's middle, wound to face along out
func _quad(st: SurfaceTool, q: Array, thin: int, deep: int, front: float, c: Vector3, k: Vector3, out: Vector3, _mid: Vector3) -> void:
	var p := []
	var o := Vector3.ZERO
	o[thin] = out.x
	o.y = out.y
	o[deep] = out.z * front
	for e in q:
		var v := Vector3.ZERO
		v[thin] = e[0]
		v.y = e[1]
		v[deep] = e[2] * front
		p.append(v)
	var p0: Vector3 = p[0]
	var n: Vector3 = (p[1] - p0).cross(p[2] - p0).normalized()
	if n.dot(o) < 0.0:
		n = -n
		p.reverse()
	for i in [0, 2, 1, 0, 3, 2]:      # Godot's front faces wind clockwise
		st.set_normal(n)
		st.set_uv(Vector2(p[i].x + p[i].z, p[i].y))
		st.add_vertex(c + p[i] * k)

# the string of lights under the gallery rail: each bulb was a bare dot; the web room hangs a soft glow on each
func _bulbs(room: Node3D) -> void:
	var at := []
	for n in nodes.values():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var m := mi.get_active_material(0) as BaseMaterial3D
		if m == null or m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED or m.albedo_color.b > 0.75 * m.albedo_color.r:
			continue
		var s := _size(mi)
		if s.length() < 0.06 and mi.global_position.y > 2.0:
			at.append(mi.global_position)
	if at.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.11, 0.11, 1)), at[i]))
	var g := MultiMeshInstance3D.new()
	g.name = "BulbGlow"
	g.multimesh = mm
	g.material_override = room._glow_material([1.0, 0.78, 0.42], 0.5, 2.2)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)

# ---------------------------------------------------------------- the Lantern Bath
func _bath(bath: Node3D) -> void:
	_bath_window()
	_candles(bath)
	_lantern_glass()
	_stove()
	for k in ["n38", "n51"]:      # the water in the empty copper basins was wider than the bowl's floor and showed under it
		if nodes.has(k):
			nodes[k].scale = Vector3(0.76, 0.76, 1)
	_bolster("n83")
	_ferns(bath)

# the rain window showed the tub's water shader; it gets the circle room's rain on glass, the painted sea and sky behind
func _bath_window() -> void:
	window_m = ShaderMaterial.new()
	window_m.shader = load("res://shaders/window.gdshader")
	window_m.set_shader_parameter("u_rain", 0.55)
	window_m.set_shader_parameter("u_warm", 0.7)
	window_m.set_shader_parameter("film_exposure", 0.9)
	if nodes.has("n1234"):
		nodes["n1234"].material_override = window_m
	for k in ["n1235", "n0"]:      # the second pane behind it, and the water-coloured ball round the whole room
		if nodes.has(k):
			nodes[k].visible = false

func _process(dt: float) -> void:
	clock += dt
	if not pending.is_empty():
		_round_off()
	if window_m != null:
		window_m.set_shader_parameter("u_time", clock)

func _glow(c: Color, size: Vector2, strength: float, sharp: float, at: Vector3) -> void:
	var g := MeshInstance3D.new()
	g.mesh = QuadMesh.new()
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/glow.gdshader")
	s.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	s.set_shader_parameter("strength", strength)
	s.set_shader_parameter("sharpness", sharp)
	g.material_override = s
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	g.global_position = at
	g.scale = Vector3(size.x, size.y, 1)

# the rim candles' flames were drawn by points the export dropped: each gets a wick, a flame and a halo
var rim_flames := []
func _candles(_bath: Node3D) -> void:
	var wick := CylinderMesh.new()
	wick.top_radius = 0.0012
	wick.bottom_radius = 0.0015
	wick.height = 0.014
	wick.radial_segments = 5
	wick.rings = 1
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.08, 0.06, 0.05)
	wick.material = black
	for p in BATH_CANDLES:
		var top := Vector3(p[0], p[1] + 0.13, p[2])
		var w := MeshInstance3D.new()
		w.mesh = wick
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)
		w.global_position = top + Vector3(0, 0.005, 0)
		_glow(Color(1, 0.48, 0.12), Vector2(0.022, 0.047), 4.0, 1.2, top + Vector3(0, 0.03, 0))
		rim_flames.append(get_child(-1))      # they lean from Wynn and burn blue as she passes (wynn_ghost.gd)
		_glow(Color(1, 0.7, 0.42), Vector2(0.1, 0.1), 0.25, 2.5, top + Vector3(0, 0.03, 0))

# lantern glass came out as dark metal: it lets the flame's light through again
func _lantern_glass() -> void:
	var seen := {}
	for n in nodes.values():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as BaseMaterial3D
			if m == null or not (m.resource_name.ends_with("_glass") or m.resource_name.ends_with("_flame")) or seen.has(m):
				continue
			seen[m] = true
			var flame := m.resource_name.ends_with("_flame")
			m.metallic = 0.0
			m.roughness = 0.15
			m.emission_enabled = true
			m.emission = Color(1.0, 0.62, 0.28)
			m.emission_texture = m.albedo_texture
			m.emission_energy_multiplier = 2.5 if flame else 0.9
			if not flame:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.6
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if flame else mi.cast_shadow

# the stove was a black box: its glowing grate sat inside the plate meant to frame it, and it had no door to speak of
func _stove() -> void:
	if not nodes.has("n90"):
		return
	nodes["n90"].global_position.x = 5.731
	var iron := _mat("n32")
	var brass := _mat("n7")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := func(lo: Vector3, hi: Vector3) -> void:
		var bm := BoxMesh.new()
		bm.size = hi - lo
		st.append_from(bm, 0, Transform3D(Basis(), (lo + hi) / 2.0))
	# a door frame round the grate, hinges, a bar at the top and an ash lip
	box.call(Vector3(5.715, 0.205, 2.80), Vector3(5.732, 0.225, 3.20))
	box.call(Vector3(5.715, 0.435, 2.80), Vector3(5.732, 0.455, 3.20))
	box.call(Vector3(5.715, 0.205, 2.80), Vector3(5.732, 0.455, 2.82))
	box.call(Vector3(5.715, 0.205, 3.18), Vector3(5.732, 0.455, 3.20))
	for y in [0.25, 0.41]:
		box.call(Vector3(5.712, y - 0.012, 3.19), Vector3(5.728, y + 0.012, 3.23))
	box.call(Vector3(5.70, 0.14, 2.78), Vector3(5.74, 0.16, 3.22))
	box.call(Vector3(5.70, 0.66, 2.70), Vector3(5.72, 0.70, 3.30))
	for z in [2.72, 3.28]:      # little feet the box stands on
		for x in [5.78, 6.32]:
			box.call(Vector3(x - 0.03, 0.0, z - 0.03), Vector3(x + 0.03, 0.02, z + 0.03))
	var parts := MeshInstance3D.new()
	parts.name = "StoveDoor"
	parts.mesh = st.commit()
	parts.material_override = iron
	add_child(parts)
	var knob := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.014
	sphere.height = 0.028
	knob.mesh = sphere
	knob.material_override = brass
	add_child(knob)
	knob.global_position = Vector3(5.705, 0.33, 2.84)
	var ring := MeshInstance3D.new()      # a collar where the flue leaves the top
	var torus := TorusMesh.new()
	torus.inner_radius = 0.07
	torus.outer_radius = 0.095
	ring.mesh = torus
	ring.material_override = iron
	add_child(ring)
	ring.global_position = Vector3(6.05, 0.79, 3.0)
	made.tris += parts.mesh.surface_get_array_index_len(0) / 3

# the ferns stood straight on the tiles; each gets a clay pot like the one in the far corner, and something to walk round
func _ferns(bath: Node3D) -> void:
	if not nodes.has("n1233"):
		return
	var pot: MeshInstance3D = nodes["n1233"]
	for k in ["n1227", "n1228", "n1229", "n1230"]:
		if not nodes.has(k):
			continue
		var fern: Node3D = nodes[k]
		var at := fern.global_position
		var p := MeshInstance3D.new()
		p.mesh = pot.mesh
		add_child(p)
		var s := 0.62 if k in ["n1227", "n1228"] else 0.5
		p.global_transform = Transform3D(pot.global_transform.basis.scaled(Vector3(s, s, s)), Vector3(at.x, 0, at.z) + (pot.global_transform.origin - Vector3(0.6, 0, 6.6)) * s)
		fern.global_position = at + Vector3(0, 0.26 * s / 0.62 * 0.62, 0)
		bath.data.circles.append({"x": at.x, "z": at.z, "r": 0.11 * s / 0.5})

# ---------------------------------------------------------------- smooth where round
# Round things exported with a flat normal on every face (cups, pots, posts, lamps...) show each facet as a stripe. Where two
# faces meet at under 40 degrees the corner gets one shared normal, so they shade round; sharper corners stay sharp.
# ---------------------------------------------------------------- in three steps
# Asking for a mesh's corners makes the graphics card stop and finish everything first, so they are all asked for together
# as the room opens; the sums are done on the processor's other cores; and the finished shapes are handed back a few each
# frame. (Done one piece at a time, as it used to be, every frame of the first minute waited for the card twice over.)
func _round_off() -> void:
	var t := Time.get_ticks_usec()
	if _asked < pending.size():
		var bite := 100000 if Loading.showing else 12000
		while _asked < pending.size() and Time.get_ticks_usec() - t < bite:
			_ask(pending[_asked])
			_asked += 1
		if _asked == pending.size() and not jobs.is_empty() and not OS.has_feature("nothreads"):
			_task = WorkerThreadPool.add_group_task(_work, jobs.size(), maxi(1, OS.get_processor_count() / 2), false, "rounding edges")
		return
	if _task >= 0:
		if not WorkerThreadPool.is_group_task_completed(_task):
			return
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -2
	while _handed < jobs.size() and Time.get_ticks_usec() - t < 3000:
		if _task == -1:
			_work(_handed)      # (a web build without threads does the sums here)
		_hand_back(jobs[_handed])
		_handed += 1
	if _handed == jobs.size():
		print("mesh fix: edges done, %s" % made)
		pending.clear()
		jobs.clear()
		_by.clear()

func _exit_tree() -> void:
	if _task >= 0:
		_stop = true
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -2

func _ask(mi) -> void:      # (no kind: it may be gone by now)
	if not is_instance_valid(mi) or not mi.is_visible_in_tree() or not (mi.mesh is ArrayMesh):
		return
	var mesh: ArrayMesh = mi.mesh
	var sc: Vector3 = mi.global_transform.basis.get_scale()
	var total := 0
	for s in mesh.get_surface_count():
		total += mesh.surface_get_array_len(s)
	var soft := total <= 12000 and mesh.get_blend_shape_count() == 0 and not _beside(mi)
	var key := [mesh, (sc * 200.0).round() if soft else Vector3.ZERO]
	if _by.has(key):      # another piece of the same shape: it wears the same one
		_by[key].on.append(mi)
		return
	var job := {"mesh": mesh, "sc": sc, "soft": [], "a": [], "on": [mi], "n": 0, "smooth": false}
	for s in mesh.get_surface_count():
		var tri := mesh.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES
		var m: Material = mi.get_active_material(s)
		job.soft.append(soft and tri and m is BaseMaterial3D and m.transparency == 0 and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED)
		if not tri:
			return
		job.a.append(mesh.surface_get_arrays(s))
	_by[key] = job
	jobs.append(job)

## (on any thread: nothing here may touch the room)
func _work(i: int) -> void:
	if _stop:
		return
	var job: Dictionary = jobs[i]
	for s in job.a.size():
		if job.a[s][Mesh.ARRAY_NORMAL] == null:
			continue
		if job.soft[s]:
			job.n += _soften_surface(job.a[s], job.sc)
		if _smooth(job.a[s]):
			job.smooth = true

func _hand_back(job: Dictionary) -> void:
	if job.n == 0 and not job.smooth:
		return
	var mesh: ArrayMesh = job.mesh
	var out := ArrayMesh.new()
	for s in job.a.size():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, job.a[s])
		out.surface_set_material(s, mesh.surface_get_material(s))
		out.surface_set_name(s, mesh.surface_get_name(s))
	made.boxes += job.n
	made.tris += job.n * 32
	made.smoothed += 1 if job.smooth else 0
	for mi in job.on:
		if is_instance_valid(mi) and mi.mesh == mesh:
			_wear(mi, out)

## a surface whose every corner was given each face's own direction looks faceted: corners on the same spot share one
func _smooth(a: Array) -> bool:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if v.size() <= 24 or v.size() >= 6000:
		return false
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var spot := {}
	for i in v.size():
		var k := (v[i] * 5000.0).round()
		if spot.has(k):
			spot[k].append(i)
		else:
			spot[k] = [i]
	var fresh := nn.duplicate()
	var moved := 0
	for k in spot:
		var g: Array = spot[k]
		if g.size() < 2:
			continue
		for i in g:
			var sum := Vector3.ZERO
			for j in g:
				if nn[i].dot(nn[j]) > 0.766:
					sum += nn[j]
			var n := sum.normalized()
			if n.dot(nn[i]) < 0.9995:
				moved += 1
			fresh[i] = n
	if moved <= v.size() / 5:      # only where faceting was the rule, not a stray corner
		return false
	a[Mesh.ARRAY_NORMAL] = fresh
	return true

# ---------------------------------------------------------------- soft edges
# Every box in both rooms came with knife edges. Each one big enough to notice is rounded off: the same corners drawn in a
# few millimetres and joined by narrow faces, so the light rolls round. Boxes merged into one mesh are found by which faces
# touch. 12 triangles become 44.
func _wear(mi: MeshInstance3D, mesh: ArrayMesh) -> void:
	var over := []
	for i in mi.get_surface_override_material_count():
		over.append(mi.get_surface_override_material(i))
	mi.mesh = mesh
	for i in mini(over.size(), mesh.get_surface_count()):
		mi.set_surface_override_material(i, over[i])

func _soften_surface(a: Array, sc: Vector3) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv = a[Mesh.ARRAY_TEX_UV]
	var ix := _indices(a)
	if ix.size() < 36:
		return 0
	var more := PackedInt32Array()
	if ix.size() == 36 and v.size() == 24:      # one box on its own, as most are
		if not _soften_box([0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 30, 33], v, uv, ix, sc, more):
			return 0
		return _finish(a, v, uv, ix, more, 1)
	# which corners belong together: those joined by a triangle, or standing on the same spot
	var root := PackedInt32Array(range(v.size()))
	var spot := {}
	for i in v.size():
		var p := (v[i] * 20000.0).round()
		if spot.has(p):
			_join(root, i, spot[p])
		else:
			spot[p] = i
	for i in range(0, ix.size() - 2, 3):
		_join(root, ix[i], ix[i + 1])
		_join(root, ix[i], ix[i + 2])
	var parts := {}
	for i in range(0, ix.size() - 2, 3):
		var r := _root(root, ix[i])
		if not parts.has(r):
			parts[r] = []
		parts[r].append(i)
	var n := 0
	var boxes := {}      # the boxes of this mesh and where each lies, to leave alone those that sit flush against another (FWI-182)
	for r in parts:
		if parts[r].size() == 12:
			boxes[r] = _bounds(parts[r], v, ix, sc)
	for r in boxes:
		if _flush(r, boxes):
			continue
		if _soften_box(parts[r], v, uv, ix, sc, more):
			n += 1
	return _finish(a, v, uv, ix, more, n)

func _bounds(tris: Array, v: PackedVector3Array, ix: PackedInt32Array, sc: Vector3) -> AABB:
	var lo := v[ix[tris[0]]] * sc
	var hi := lo
	for t in tris:
		for k in 3:
			var p: Vector3 = v[ix[t + k]] * sc
			lo = lo.min(p)
			hi = hi.max(p)
	return AABB(lo, hi - lo)

# True when this box lies against another with a face of each in one plane, so the two make one flat surface across the join
# (a door's rail against its panels): rounding each separately would draw a joint line across it and lose the panels'
# highlight edges (FWI-182). A leg under a table top does not count: its sides are set in from the top's.
static func touches_flush(a: AABB, b: AABB, edge: float) -> bool:
	var touching := 0
	var overlapping := 0
	var coplanar := 0
	for j in 3:
		var a_hi: float = a.position[j] + a.size[j]
		var b_hi: float = b.position[j] + b.size[j]
		var gap := maxf(a.position[j] - b_hi, b.position[j] - a_hi)
		if absf(gap) < 0.0008:
			touching += 1
		elif minf(a_hi, b_hi) - maxf(a.position[j], b.position[j]) > 2.0 * edge:
			overlapping += 1
			if absf(a.position[j] - b.position[j]) < 0.0008 or absf(a_hi - b_hi) < 0.0008:
				coplanar += 1
	return touching == 1 and overlapping == 2 and coplanar > 0

func _flush(r, boxes: Dictionary) -> bool:
	for o in boxes:
		if o != r and touches_flush(boxes[r], boxes[o], EDGE):
			return true
	return false

# the pieces of the whole room by where they stand, so a piece can be matched with the ones beside it
func _register(n: MeshInstance3D) -> void:
	var box: AABB = n.global_transform * n.get_aabb()
	box.size = box.size.max(Vector3.ZERO)
	if maxf(box.size.x, maxf(box.size.y, box.size.z)) > 1.6:      # walls and floors are never rounded (see _soften_box), and would fill thousands of squares
		return
	n.set_meta("fix_box", box)
	var lo := ((box.position - Vector3.ONE * 0.01) / CELL).floor()
	var hi := ((box.end + Vector3.ONE * 0.01) / CELL).floor()
	for x in range(int(lo.x), int(hi.x) + 1):
		for y in range(int(lo.y), int(hi.y) + 1):
			for z in range(int(lo.z), int(hi.z) + 1):
				var k := Vector3i(x, y, z)
				if not cells.has(k):
					cells[k] = []
				cells[k].append(n)

func _beside(mi: MeshInstance3D) -> bool:
	if not mi.has_meta("fix_box"):
		return false
	var box: AABB = mi.get_meta("fix_box")
	var lo := ((box.position - Vector3.ONE * 0.01) / CELL).floor()
	var hi := ((box.end + Vector3.ONE * 0.01) / CELL).floor()
	for x in range(int(lo.x), int(hi.x) + 1):
		for y in range(int(lo.y), int(hi.y) + 1):
			for z in range(int(lo.z), int(hi.z) + 1):
				for o in cells.get(Vector3i(x, y, z), []):
					if o != mi and is_instance_valid(o) and touches_flush(box, o.get_meta("fix_box"), EDGE):
						return true
	return false

func _finish(a: Array, v: PackedVector3Array, uv, ix: PackedInt32Array, more: PackedInt32Array, n: int) -> int:
	if n > 0:
		ix.append_array(more)
		a[Mesh.ARRAY_VERTEX] = v
		if uv != null:
			a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = ix      # no corner is added, so the tangents the normal maps use still hold
	return n

func _root(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		root[i] = root[root[i]]
		i = root[i]
	return i

func _join(root: PackedInt32Array, a: int, b: int) -> void:
	var x := _root(root, a)
	var y := _root(root, b)
	if x != y:
		root[x] = y

func _soften_box(tris: Array, v: PackedVector3Array, uv, ix: PackedInt32Array, sc: Vector3, more: PackedInt32Array) -> bool:
	var axes := []
	var face := {}      # corner -> [axis, side] of the face it belongs to
	var corners := {}
	for t in tris:
		for k in 3:
			corners[ix[t + k]] = true
	if corners.size() != 24:
		return false
	var mid := Vector3.ZERO
	for c in corners:
		mid += v[c] * sc / 24.0
	var turn := 0.0
	for t in tris:
		var p0: Vector3 = v[ix[t]] * sc
		var n: Vector3 = (v[ix[t + 1]] * sc - p0).cross(v[ix[t + 2]] * sc - p0).normalized()
		var ax := -1
		for j in axes.size():
			var d: float = absf(axes[j].dot(n))
			if d > 0.999:
				ax = j
			elif d > 0.02:
				return false
		if ax < 0:
			if axes.size() == 3:
				return false
			axes.append(n)
			ax = axes.size() - 1
		var side := signf((p0 - mid).dot(axes[ax]))
		if turn == 0.0:
			turn = signf(n.dot(axes[ax] * side))
		for k in 3:
			var c: int = ix[t + k]
			if face.has(c) and face[c] != [ax, side]:
				return false
			face[c] = [ax, side]
	if axes.size() != 3:
		return false
	var half := [0.0, 0.0, 0.0]
	for c in corners:
		for j in 3:
			half[j] = maxf(half[j], absf((v[c] * sc - mid).dot(axes[j])))
	var small: float = minf(half[0], minf(half[1], half[2])) * 2.0
	var big: float = maxf(half[0], maxf(half[1], half[2])) * 2.0
	if small < 0.006 or big < 0.06 or big > 1.5:      # furniture and things, not walls and floors
		return false
	var r := minf(EDGE, small * 0.2)
	var at := {}      # [axis of the face, signs] -> corner
	var sign_of := {}
	for c in corners:
		var d: Vector3 = v[c] * sc - mid
		var s := [signf(d.dot(axes[0])), signf(d.dot(axes[1])), signf(d.dot(axes[2]))]
		sign_of[c] = s
		at[[face[c][0], s]] = c
	if at.size() != 24:
		return false
	var moved := {}
	var slid := {}
	for c in corners:
		var f: int = face[c][0]
		var p: Vector3 = v[c] * sc
		var to_uv := Vector2.ZERO
		for j in 3:
			if j == f:
				continue
			p -= axes[j] * sign_of[c][j] * r
			if uv != null:
				var o: Array = sign_of[c].duplicate()
				o[j] = -o[j]
				to_uv += (uv[at[[f, o]]] - uv[c]) * r / (2.0 * half[j])
		moved[c] = p / sc
		slid[c] = to_uv
	for c in corners:
		v[c] = moved[c]
		if uv != null:
			uv[c] += slid[c]
	for f in 3:
		for g in range(f + 1, 3):
			var h := 3 - f - g
			for sf in [-1.0, 1.0]:
				for sg in [-1.0, 1.0]:
					var lo := [0.0, 0.0, 0.0]
					lo[f] = sf
					lo[g] = sg
					lo[h] = -1.0
					var hi := lo.duplicate()
					hi[h] = 1.0
					var out: Vector3 = axes[f] * sf + axes[g] * sg
					_tri(v, sc, turn, more, at[[f, lo]], at[[g, lo]], at[[g, hi]], out)
					_tri(v, sc, turn, more, at[[f, lo]], at[[g, hi]], at[[f, hi]], out)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var s := [x, y, z]
				_tri(v, sc, turn, more, at[[0, s]], at[[1, s]], at[[2, s]], axes[0] * x + axes[1] * y + axes[2] * z)
	return true

# a new triangle, wound the way the box's own faces are
func _tri(v: PackedVector3Array, sc: Vector3, turn: float, more: PackedInt32Array, a: int, b: int, c: int, out: Vector3) -> void:
	var n: Vector3 = (v[b] * sc - v[a] * sc).cross(v[c] * sc - v[a] * sc)
	if n.dot(out) * turn < 0.0:
		more.append_array([a, c, b])
	else:
		more.append_array([a, b, c])
