extends RefCounted
## Tables, benches and stools made as a joiner makes them (2 Jan 2027). The rooms' files know a table as a slab on four
## square posts. Here any slab that stands on two or more posts of its own group gets a top of boards (each with its own run
## of the grain, a groove between them and worn edges) and turned legs; posts that are broad and thin become waisted
## trestle ends. Each new mesh takes the old one's place in the same node, in the same box and the same material, with the
## grain running as it ran, so what moves, aims at or sits on the table knows no difference. `--oldfurniture` leaves them.

## a turned leg up its height: [how far up (0 to 1), how thick beside the post it was, how square]
const TURNED := [[0.0, 0.78, 0.0], [0.012, 0.9, 0.0], [0.05, 0.94, 0.0], [0.075, 0.62, 0.0], [0.09, 0.6, 0.0], [0.1, 0.98, 1.0], [0.11, 1.0, 1.0], [0.235, 1.0, 1.0], [0.245, 0.98, 1.0],
	[0.255, 0.66, 0.0], [0.27, 0.64, 0.0], [0.285, 0.84, 0.0], [0.3, 0.84, 0.0], [0.315, 0.58, 0.0], [0.38, 0.6, 0.0], [0.52, 0.78, 0.0], [0.62, 0.9, 0.0], [0.69, 0.86, 0.0], [0.73, 0.62, 0.0], [0.74, 0.58, 0.0],
	[0.755, 0.82, 0.0], [0.77, 0.82, 0.0], [0.782, 0.62, 0.0], [0.795, 0.98, 1.0], [0.805, 1.0, 1.0], [1.0, 1.0, 1.0]]
## a trestle end up its height: [how far up, how broad]
const WAISTED := [[0.0, 1.0], [0.1, 1.0], [0.125, 0.93], [0.16, 0.8], [0.28, 0.62], [0.45, 0.56], [0.62, 0.62], [0.78, 0.8], [0.86, 0.94], [0.9, 1.0], [1.0, 1.0]]

const Made := preload("res://scripts/made_mesh.gd")

static var _made := {}

static func setup(room: Node3D) -> int:
	var groups := {}
	var pieces := room.find_children("n*", "MeshInstance3D", true, false)
	if room.has_node("Polish"):      # and what the lived-in pass built
		pieces.append_array(room.get_node("Polish").get_children().filter(func(c): return c is MeshInstance3D and c.mesh is BoxMesh))
	for mi: MeshInstance3D in pieces:
		if mi.is_visible_in_tree() and _is_box(mi):
			groups.get_or_add(mi.get_parent(), []).append(mi)
	var n := 0
	for g in groups:
		for top: MeshInstance3D in groups[g]:
			var t := _place(top)
			if t.size.y < 0.025 or t.size.y > 0.11 or minf(t.size.x, t.size.z) < 0.24 or t.position.y < 0.3 or t.position.y > 1.0:
				continue
			var legs := []
			for l: MeshInstance3D in groups[g]:
				var b := _place(l)
				if l != top and maxf(b.size.x, b.size.z) < 0.55 and minf(b.size.x, b.size.z) > 0.025 and b.size.y > 0.3 and b.size.y > 1.2 * maxf(b.size.x, b.size.z) \
						and absf(b.end.y - t.position.y) < 0.05 and t.grow(0.03).has_point(Vector3(b.get_center().x, t.get_center().y, b.get_center().z)):
					legs.append(l)
			if legs.size() < 2 or legs.size() > 8:
				continue
			_remake(top, "top")
			for l in legs:
				var s: Vector3 = l.mesh.get_aabb().size
				_remake(l, "trestle" if maxf(s.x, s.z) > 2.0 * minf(s.x, s.z) else "leg")
			n += 1
	return n

## a plain upright box, drawn at its own size
static func _is_box(mi: MeshInstance3D) -> bool:
	if not mi.mesh is BoxMesh and (not mi.mesh is ArrayMesh or mi.mesh.get_surface_count() != 1 or mi.mesh.surface_get_array_index_len(0) != 36):
		return false
	var b := mi.global_transform.basis
	return b.y.normalized().dot(Vector3.UP) > 0.999 and (b.get_scale() - Vector3.ONE).length() < 0.01

## its box about the group's own origin (turned with the group, so the sides stay true)
static func _place(mi: MeshInstance3D) -> AABB:
	var b: AABB = mi.transform * mi.mesh.get_aabb()
	return b

static func _remake(mi: MeshInstance3D, kind: String) -> void:
	var box := mi.mesh.get_aabb()
	var grain := _grain(mi.mesh)
	var key := "%s %s %s %s" % [kind, box.position.snapped(Vector3.ONE * 0.001), box.size.snapped(Vector3.ONE * 0.001), grain]
	if not _made.has(key):
		_made[key] = _top(box, grain) if kind == "top" else _leg(box, grain, kind == "trestle")
	var m: Material = mi.mesh.material if mi.mesh is BoxMesh else mi.mesh.surface_get_material(0)
	var over := mi.get_surface_override_material(0)
	var simple := mi.mesh is BoxMesh
	if simple and not _made.has(key + " simple"):      # one that fewer_draws.gd may join with the rest of the room
		var a: Array = _made[key].surface_get_arrays(0)
		var j := Made.new()
		j._v = a[Mesh.ARRAY_VERTEX]
		j._n = a[Mesh.ARRAY_NORMAL]
		j._uv = a[Mesh.ARRAY_TEX_UV]
		j._i = a[Mesh.ARRAY_INDEX]
		_made[key + " simple"] = j
	mi.mesh = _made[key + " simple"] if simple else _made[key]
	mi.set_surface_override_material(0, over if over != null else m)

## how the box's picture ran: for its long way, how far the picture goes along u and v in a metre
static func _grain(mesh: Mesh) -> Vector2:
	var a := mesh.surface_get_arrays(0)
	var s := mesh.get_aabb().size
	var axis := s.max_axis_index()
	var ps: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if a[Mesh.ARRAY_TEX_UV] == null:
		return Vector2(0, 1)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size(), 3):
		for e in 3:
			var i := ix[t + e]
			var j := ix[t + (e + 1) % 3]
			var d := ps[j] - ps[i]
			if absf(d[axis]) > 0.9 * s[axis] and d.length() < 1.02 * absf(d[axis]):
				var g := (uv[j] - uv[i]) / d[axis]
				if g.length() > 0.05:
					return g.snapped(Vector2.ONE * 0.01)
	return Vector2(0, 1)

static func _leg(box: AABB, grain: Vector2, trestle: bool) -> ArrayMesh:
	var c := box.get_center()
	var hx := box.size.x / 2.0
	var hz := box.size.z / 2.0
	var side := Vector2(-grain.y, grain.x)
	var sides := 16
	var rings := []
	var uvs := []
	for r in (WAISTED if trestle else TURNED):
		var y: float = box.position.y + box.size.y * r[0]
		var ring := PackedVector3Array()
		var uv := PackedVector2Array()
		for k in sides + 1:
			var a := TAU * (k + 0.5) / sides
			var d := Vector2(cos(a), sin(a))
			var sq := d / maxf(absf(d.x), absf(d.y))      # out to the square's side
			sq = sq.limit_length(1.36)      # its corners just off
			var x: float
			var z: float
			if trestle:
				x = sq.x * hx * (r[1] if hx > hz else 1.0)
				z = sq.y * hz * (r[1] if hz > hx else 1.0)
			else:
				var p: Vector2 = d.lerp(sq, r[2]) * r[1]
				x = p.x * hx
				z = p.y * hz
			ring.append(Vector3(c.x + x, y, c.z + z))
			uv.append(grain * (y + c.x) + side * (TAU * k / sides * (hx + hz) * 0.5))
		rings.append(ring)
		uvs.append(uv)
	return _sweep(rings, uvs, false)

## boards side by side along the top's long way: the outline across them, carried from end to end
static func _top(box: AABB, grain: Vector2) -> ArrayMesh:
	var along_x := box.size.x >= box.size.z
	var long := maxf(box.size.x, box.size.z)
	var wide := minf(box.size.x, box.size.z)
	var h := box.size.y
	var e := minf(0.014, h * 0.3)
	var boards := 1 if wide < 0.4 else clampi(roundi(wide / 0.2), 2, 8)
	var side := Vector2(-grain.y, grain.x)
	var line := []      # [across, up, board] round the outline, from under one edge over the top to under the other, and back
	var w := wide / 2.0
	line.append_array([[-w + e * 0.6, 0.0, 0], [-w, e * 0.6, 0], [-w, h - e, 0], [-w + e * 0.3, h - e * 0.3, 0], [-w + e, h, 0]])
	for b in range(1, boards):
		var at := -w + wide * (b + 0.09 * sin(b * 12.9 + long * 7.0)) / boards      # no two boards quite as broad
		line.append_array([[at - 0.0035, h, b - 1], [at - 0.001, h - 0.004, b - 1], [at + 0.001, h - 0.004, b], [at + 0.0035, h, b]])
	line.append_array([[w - e, h, boards - 1], [w - e * 0.3, h - e * 0.3, boards - 1], [w, h - e, boards - 1], [w, e * 0.6, boards - 1], [w - e * 0.6, 0.0, boards - 1], [-w + e * 0.6, 0.0, boards - 1]])
	var c := box.get_center()
	var rings := []
	var uvs := []
	for s in [[-long / 2.0, e * 0.6], [-long / 2.0 + e * 0.35, e * 0.18], [-long / 2.0 + e, 0.0], [long / 2.0 - e, 0.0], [long / 2.0 - e * 0.35, e * 0.18], [long / 2.0, e * 0.6]]:
		var ring := PackedVector3Array()
		var uv := PackedVector2Array()
		var run := 0.0
		for i in line.size():
			var q: float = clampf(line[i][0], -w + s[1], w - s[1])
			var y: float = clampf(line[i][1], s[1], h - s[1])
			if i > 0:
				run += Vector2(line[i][0], line[i][1]).distance_to(Vector2(line[i - 1][0], line[i - 1][1]))
			ring.append(Vector3(c.x + s[0], box.position.y + y, c.z - q) if along_x else Vector3(c.x + q, box.position.y + y, c.z + s[0]))
			uv.append(grain * (s[0] + line[i][2] * 0.37) + side * (run + line[i][2] * 0.23))
		rings.append(ring)
		uvs.append(uv)
	return _sweep(rings, uvs, true)

## a skin over rings of points (each ring's last point closes it on its first), smooth but where it turns sharply
static func _sweep(rings: Array, uvs: Array, caps: bool) -> ArrayMesh:
	var m: int = rings[0].size() - 1
	var n := rings.size() - 1
	var face := []      # each quad's normal
	for i in n:
		var row := PackedVector3Array()
		for k in m:
			row.append((rings[i + 1][k] - rings[i][k + 1]).cross(rings[i + 1][k + 1] - rings[i][k]).normalized())
		face.append(row)
	var mid: Vector3 = Vector3.ZERO      # which way is out
	for k in m:
		mid += rings[n / 2][k] / m
	var out := 0.0
	for k in m:
		out += face[n / 2][k].dot(rings[n / 2][k] - mid)
	var flip := out < 0.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for k in m:
			var f: Vector3 = face[i][k]
			if f == Vector3.ZERO:
				continue
			var at := []
			for q in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var s := Vector3.ZERO
				for di in [-1, 0]:
					for dk in [-1, 0]:
						var ii: int = i + q[0] + di
						if ii < 0 or ii >= n:
							continue
						var o: Vector3 = face[ii][posmod(k + q[1] + dk, m)]
						if o.dot(f) > 0.78:
							s += o
				at.append([rings[i + q[0]][k + q[1]], s.normalized() * (-1.0 if flip else 1.0), uvs[i + q[0]][k + q[1]]])
			for t in ([0, 2, 1, 0, 3, 2] if not flip else [0, 1, 2, 0, 2, 3]):
				st.set_normal(at[t][1])
				st.set_uv(at[t][2])
				st.add_vertex(at[t][0])
	if caps:
		for e in [0, n]:
			var flat := PackedVector2Array()
			var nn: Vector3 = (rings[e][0] - rings[n - e][0]).normalized()
			var ax := nn.abs().max_axis_index()
			for k in m:
				var p: Vector3 = rings[e][k]
				flat.append(Vector2(p.z if ax == 0 else p.x, p.y))
			var tris := Geometry2D.triangulate_polygon(flat)
			for t in range(0, tris.size(), 3):
				var tri := [tris[t], tris[t + 1], tris[t + 2]]
				if (rings[e][tri[1]] - rings[e][tri[0]]).cross(rings[e][tri[2]] - rings[e][tri[0]]).dot(nn) > 0.0:
					tri.reverse()
				for k in tri:
					st.set_normal(nn)
					st.set_uv(flat[k])
					st.add_vertex(rings[e][k])
	st.index()
	st.generate_tangents()
	return st.commit()
