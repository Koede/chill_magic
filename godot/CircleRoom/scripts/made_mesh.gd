extends PrimitiveMesh
## A mesh worked out in code that counts as one of Godot's own simple meshes, so many of them are drawn as a few big ones
## (fewer_draws.gd joins PrimitiveMeshes). Points, normals, UVs in metres and an index; `add_quad` and the makers below fill it.
##   round_bar   a post, peg, pot or plate: a cylinder or cone whose two rims are eased, smooth round
##   book        a bound book standing on a shelf: rounded back, two boards, the top open on its pages (`pages` fills that)
##   pages       the paper of a whole row of books, as one piece

const K := preload("res://scripts/made_mesh.gd")

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _i := PackedInt32Array()

func _create_mesh_array() -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = _v
	out[Mesh.ARRAY_NORMAL] = _n
	out[Mesh.ARRAY_TEX_UV] = _uv
	out[Mesh.ARRAY_INDEX] = _i
	return out

func point(p: Vector3, n: Vector3, uv: Vector2) -> int:
	_v.append(p)
	_n.append(n)
	_uv.append(uv)
	return _v.size() - 1

## wound so that the front is the side its normals point to
func tri(a: int, b: int, c: int) -> void:
	var out := (_v[b] - _v[a]).cross(_v[c] - _v[a]).dot(_n[a] + _n[b] + _n[c]) > 0.0
	_i.append_array(PackedInt32Array([a, c, b] if out else [a, b, c]))

func quad(a: int, b: int, c: int, d: int) -> void:
	tri(a, b, c)
	tri(a, c, d)

static var _bars := {}

## centred on the origin like a CylinderMesh
static func round_bar(below: float, above: float, height: float) -> PrimitiveMesh:
	var key := Vector3(below, above, height)
	var was: WeakRef = _bars.get(key)
	if was != null and was.get_ref() != null:
		return was.get_ref()
	var m := K.new()
	var big := maxf(below, above)
	var sides := clampi(int(big * 200.0), 10, 48)
	var ease_by := minf(0.006, minf(maxf(minf(below, above), 0.002) * 0.25, height * 0.2))
	var slope := Vector2(height, below - above).normalized()      # outward, in (r, y)
	var rings := []      # [radius, y, normal r, normal y]
	if below > 0.001:
		rings.append([maxf(below - ease_by, 0.0), -height / 2.0, 0.0, -1.0])
		rings.append([below, -height / 2.0 + ease_by, slope.x, slope.y])
	else:
		rings.append([0.0, -height / 2.0, slope.x, slope.y])
	if above > 0.001:
		rings.append([above, height / 2.0 - ease_by, slope.x, slope.y])
		rings.append([maxf(above - ease_by, 0.0), height / 2.0, 0.0, 1.0])
	else:
		rings.append([0.0, height / 2.0, slope.x, slope.y])
	var round_by := TAU * big
	for r in rings:
		for k in sides + 1:
			var a := TAU * k / sides
			var d := Vector3(cos(a), 0, sin(a))
			m.point(d * r[0] + Vector3(0, r[1], 0), d * r[2] + Vector3(0, r[3], 0), Vector2(round_by * k / sides, -r[1]))
	for j in rings.size() - 1:
		for k in sides:
			var a := j * (sides + 1) + k
			if rings[j][0] < 0.0005:
				m.tri(a, a + sides + 2, a + sides + 1)
			elif rings[j + 1][0] < 0.0005:
				m.tri(a, a + 1, a + sides + 1)
			else:
				m.quad(a, a + 1, a + sides + 2, a + sides + 1)
	for e in [0, rings.size() - 1]:      # the ends: a fan across the ring's own points, already facing up or down
		if absf(rings[e][3]) == 1.0 and rings[e][0] > 0.0005:
			for k in range(1, sides - 1):
				m.tri(e * (sides + 1), e * (sides + 1) + k, e * (sides + 1) + k + 1)
	_bars[key] = weakref(m)
	return m

const BOARD := 0.0028      # a cover's thickness
const SINK := 0.0035       # how far the pages lie below the boards' top

## a book's rounded back in plan; its first and last points sit in the joint, a hair inside the boards
static func _back(s: Vector3) -> Array:
	var bulge := minf(s.x * 0.32, 0.011)
	var out := []
	for k in 5:
		var t := lerpf(-1.0, 1.0, k / 4.0)
		var nrm := Vector2(t * 0.95, 1.0 - 0.45 * t * t).normalized()
		out.append([t * (s.x / 2.0 - 0.0012), s.z / 2.0 - bulge * t * t, nrm.x, nrm.y])
	return out

## gold rules across the backs of some of a row's books (which ones, and where, by the book's own measure); null if none
static func gilt(books: Array) -> PrimitiveMesh:
	var m := K.new()
	for b in books:
		var s: Vector3 = b[1]
		var lot := int(s.y * 1000.0) * 7 + int(s.z * 1000.0) * 13
		if lot % 5 > 2:
			continue
		var turn := Basis(Vector3.UP, b[2])
		var at := [0.32, 0.18] if lot % 2 == 0 else [0.4, -0.38]
		for h in at:
			var was := []
			for q in _back(s):
				var n := turn * Vector3(q[2], 0, q[3])
				var p: Vector3 = b[0] + turn * Vector3(q[0] + q[2] * 0.0006, h * s.y, q[1] + q[3] * 0.0006)
				var now := [m.point(p, n, Vector2(q[0], 0)), m.point(p + Vector3(0, 0.0035, 0), n, Vector2(q[0], 0.0035))]
				if not was.is_empty():
					m.quad(was[0], now[0], now[1], was[1])
				was = now
	return m if not m._v.is_empty() else null

## `s`: thickness, height, depth; the back toward +z. Nothing underneath and nothing at the fore edge: shelves hide both.
static func book(s: Vector3) -> PrimitiveMesh:
	var m := K.new()
	var hx := s.x / 2.0
	var bulge := minf(s.x * 0.32, 0.011)
	var z0 := s.z / 2.0 - bulge
	var back := _back(s)
	# its plan from the left board's fore edge, round the back, to the right board's: [x, z, normal x, normal z]
	var plan := [[-hx, -s.z / 2.0, -1.0, 0.0], [-hx, z0 - 0.006, -1.0, 0.0]]
	plan.append_array(back)
	plan.append([hx, z0 - 0.006, 1.0, 0.0])
	plan.append([hx, -s.z / 2.0, 1.0, 0.0])
	var far := 0.0
	var low := []
	var high := []
	for i in plan.size():
		var p: Array = plan[i]
		if i > 0:
			far += Vector2(p[0] - plan[i - 1][0], p[1] - plan[i - 1][1]).length()
		var n := Vector3(p[2], 0, p[3])
		low.append(m.point(Vector3(p[0], -s.y / 2.0, p[1]), n, Vector2(far, s.y / 2.0)))
		high.append(m.point(Vector3(p[0], s.y / 2.0, p[1]), n, Vector2(far, -s.y / 2.0)))
	for i in plan.size() - 1:
		m.quad(low[i], low[i + 1], high[i + 1], high[i])
	var rim := []      # the boards' own edge, seen from above
	for p in plan:
		var inner := Vector2(p[0], p[1]) - Vector2(p[2], p[3]) * BOARD
		rim.append([m.point(Vector3(p[0], s.y / 2.0, p[1]), Vector3.UP, Vector2(p[0], p[1])),
			m.point(Vector3(inner.x, s.y / 2.0, inner.y), Vector3.UP, inner)])
	for i in rim.size() - 1:
		m.quad(rim[i][0], rim[i + 1][0], rim[i + 1][1], rim[i][1])
	return m

## books: [[middle of the book, its size, which way its back looks (a turn about y)]...]
static func pages(books: Array) -> PrimitiveMesh:
	var m := K.new()
	for b in books:
		var s: Vector3 = b[1]
		var turn := Basis(Vector3.UP, b[2])
		var x := s.x / 2.0 - BOARD * 0.8
		var y := s.y / 2.0 - SINK
		var z0 := -s.z / 2.0 + 0.004
		var z1 := s.z / 2.0 - 0.004
		var q := []
		for c in [[-x, z0], [x, z0], [x, z1], [-x, z1]]:
			q.append(m.point(b[0] + turn * Vector3(c[0], y, c[1]), Vector3.UP, Vector2(c[0], c[1])))
		m.quad(q[0], q[1], q[2], q[3])
		q.clear()
		for c in [[-x, -s.y / 2.0 + SINK], [x, -s.y / 2.0 + SINK], [x, y], [-x, y]]:      # and the fore edge
			q.append(m.point(b[0] + turn * Vector3(c[0], c[1], z0), turn * Vector3.FORWARD, Vector2(c[0], c[1])))
		m.quad(q[0], q[1], q[2], q[3])
	return m
