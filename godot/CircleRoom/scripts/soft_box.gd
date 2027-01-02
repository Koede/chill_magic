extends BoxMesh
## A box as a joiner or a mason leaves it: every edge eased by `bevel`. The big faces keep flat normals and the eased strip
## turns from one to the next (face-weighted normals), so 24 points and 44 triangles shade like a far finer model.
## It is still a BoxMesh: what measures a box's `size`, or joins boxes into one mesh (fewer_draws.gd), needs no change.
## UVs are in metres, laid flat on each face; tangents go with them.

const K := preload("res://scripts/soft_box.gd")
static var _index := PackedInt32Array()
static var _made := {}      # one mesh for each size: a room repeats its planks

var bevel := 0.004

static func make(s: Vector3, b := 0.004) -> BoxMesh:
	b = minf(b, minf(s.x, minf(s.y, s.z)) * 0.3)
	if b < 0.0008:
		var sharp := BoxMesh.new()
		sharp.size = s
		return sharp
	var k := Vector4(s.x, s.y, s.z, b)
	var was: WeakRef = _made.get(k)
	if was != null and was.get_ref() != null:
		return was.get_ref()
	var m: BoxMesh = K.new()
	m.bevel = b
	m.size = s
	_made[k] = weakref(m)
	return m

## the point of face `ax` (on side `s`) at the corner (p, q) of its two other axes
static func _at(ax: int, s: int, p: int, q: int) -> int:
	return ax * 8 + s * 4 + p * 2 + q

static func _tri(a: int, b: int, c: int, pts: PackedVector3Array) -> void:
	var out := (pts[a] + pts[b] + pts[c]).dot((pts[b] - pts[a]).cross(pts[c] - pts[a])) > 0.0
	_index.append_array(PackedInt32Array([a, c, b] if out else [a, b, c]))      # Godot's front faces wind clockwise

static func _points(h: Vector3, b: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for ax in 3:
		var a1 := (ax + 1) % 3
		var a2 := (ax + 2) % 3
		for s in [-1.0, 1.0]:
			for p in [-1.0, 1.0]:
				for q in [-1.0, 1.0]:
					var v := Vector3.ZERO
					v[ax] = s * h[ax]
					v[a1] = p * (h[a1] - b)
					v[a2] = q * (h[a2] - b)
					pts.append(v)
	return pts

static func _topology() -> void:
	var pts := _points(Vector3.ONE, 0.2)
	for ax in 3:
		for s in 2:
			_tri(_at(ax, s, 0, 0), _at(ax, s, 1, 0), _at(ax, s, 1, 1), pts)
			_tri(_at(ax, s, 0, 0), _at(ax, s, 1, 1), _at(ax, s, 0, 1), pts)
	for ax in 3:      # the strip along each edge: between face ax and face a1, running along a2
		var a1 := (ax + 1) % 3
		for s in 2:
			for p in 2:
				var a := [_at(ax, s, p, 0), _at(ax, s, p, 1)]      # a1's other axes are (a2, ax)
				var b := [_at(a1, p, 0, s), _at(a1, p, 1, s)]
				_tri(a[0], a[1], b[1], pts)
				_tri(a[0], b[1], b[0], pts)
	for x in 2:
		for y in 2:
			for z in 2:
				_tri(_at(0, x, y, z), _at(1, y, z, x), _at(2, z, x, y), pts)

func _create_mesh_array() -> Array:
	if _index.is_empty():
		_topology()
	var pts := _points(size / 2.0, bevel)
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var tan := PackedFloat32Array()
	for i in 24:
		var ax := i >> 3
		var s := 1.0 if i & 4 else -1.0
		var n := Vector3.ZERO
		n[ax] = s
		nrm.append(n)
		var up := Vector3.UP if ax != 1 else Vector3.BACK      # which way the picture stands on this face
		var side := up.cross(n)
		uv.append(Vector2(pts[i].dot(side), -pts[i].dot(up)))
		tan.append_array(PackedFloat32Array([side.x, side.y, side.z, 1.0]))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = pts
	out[Mesh.ARRAY_NORMAL] = nrm
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TANGENT] = tan
	out[Mesh.ARRAY_INDEX] = _index
	return out
