extends RefCounted
## The Great Stair's stonework as meshes (scripts/great_stair.gd builds the stair with these): treads that wind round the well,
## landings, the round wall with its arches and windows, the balusters. Angles are bearings in degrees (clockwise from north,
## -z, seen from above), radii are from the shaft's axis `c` (x, z). No UVs: the castle's materials are triplanar.

const Castle := preload("res://scripts/castle.gd")

static func pt(c: Vector2, b: float, r: float, y: float) -> Vector3:
	var a := deg_to_rad(b)
	return Vector3(c.x + sin(a) * r, y, c.y - cos(a) * r)

static func out_dir(b: float) -> Vector3:
	var a := deg_to_rad(b)
	return Vector3(sin(a), 0, -cos(a))

static func along(b: float) -> Vector3:      # the way the bearing grows (clockwise seen from above)
	var a := deg_to_rad(b)
	return Vector3(cos(a), 0, sin(a))

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	Castle._quad(st, a, b, c, d, n)

static func _segs(a0: float, a1: float, most := 4.0) -> int:
	return maxi(1, int(ceil(absf(a1 - a0) / most)))

## a slab of the ring between radii r0 and r1, bearings a0 to a1, top at `top` and underside at `under`
static func sector(st: SurfaceTool, c: Vector2, r0: float, r1: float, a0: float, a1: float, top: float, under: float, ends := true) -> void:
	var n := _segs(a0, a1)
	for i in n:
		var b0 := lerpf(a0, a1, float(i) / n)
		var b1 := lerpf(a0, a1, float(i + 1) / n)
		_quad(st, pt(c, b0, r0, top), pt(c, b1, r0, top), pt(c, b1, r1, top), pt(c, b0, r1, top), Vector3.UP)
		_quad(st, pt(c, b0, r0, under), pt(c, b1, r0, under), pt(c, b1, r1, under), pt(c, b0, r1, under), Vector3.DOWN)
		var bm := (b0 + b1) * 0.5
		_quad(st, pt(c, b0, r0, under), pt(c, b1, r0, under), pt(c, b1, r0, top), pt(c, b0, r0, top), -out_dir(bm))
		_quad(st, pt(c, b0, r1, under), pt(c, b1, r1, under), pt(c, b1, r1, top), pt(c, b0, r1, top), out_dir(bm))
	if ends:
		_quad(st, pt(c, a0, r0, under), pt(c, a0, r1, under), pt(c, a0, r1, top), pt(c, a0, r0, top), -along(a0))
		_quad(st, pt(c, a1, r0, under), pt(c, a1, r1, under), pt(c, a1, r1, top), pt(c, a1, r0, top), along(a1))

## one step of a winding stair: its tread at `top` from a0 to a1, its riser at a0 from the soffit, and the soffit sloping from
## s0 (under a0) to s1 (under a1) so the stair's underside is one smooth helix
static func step(st: SurfaceTool, c: Vector2, r0: float, r1: float, a0: float, a1: float, top: float, s0: float, s1: float, nose := 0.03) -> void:
	var n := _segs(a0, a1, 3.0)
	for i in n:
		var b0 := lerpf(a0, a1, float(i) / n)
		var b1 := lerpf(a0, a1, float(i + 1) / n)
		var u0 := lerpf(s0, s1, float(i) / n)
		var u1 := lerpf(s0, s1, float(i + 1) / n)
		_quad(st, pt(c, b0, r0, top), pt(c, b1, r0, top), pt(c, b1, r1, top), pt(c, b0, r1, top), Vector3.UP)
		_quad(st, pt(c, b0, r0, u0), pt(c, b1, r0, u1), pt(c, b1, r1, u1), pt(c, b0, r1, u0), Vector3.DOWN)
		var bm := (b0 + b1) * 0.5
		_quad(st, pt(c, b0, r0, u0), pt(c, b1, r0, u1), pt(c, b1, r0, top), pt(c, b0, r0, top), -out_dir(bm))
		_quad(st, pt(c, b0, r1, u0), pt(c, b1, r1, u1), pt(c, b1, r1, top), pt(c, b0, r1, top), out_dir(bm))
	# the riser, its nosing a little proud
	var a := a0 - rad_to_deg(nose / ((r0 + r1) * 0.5))
	_quad(st, pt(c, a, r0, s0), pt(c, a, r1, s0), pt(c, a, r1, top), pt(c, a, r0, top), -along(a))
	if a < a0:
		_quad(st, pt(c, a, r0, top), pt(c, a0, r0, top), pt(c, a0, r1, top), pt(c, a, r1, top), Vector3.UP)

## a round wall, its inner face at radius r looking in, `thick` deep, from bearing a0 to a1 and height y0 to y1, with openings
## [{b (middle bearing), w (metres along the wall), sill, top, arch}] (heights in castle y; they may run past y0 or y1)
static func wall(st: SurfaceTool, c: Vector2, r: float, thick: float, a0: float, a1: float, y0: float, y1: float, holes: Array) -> void:
	var per := 360.0 / (TAU * r)       # degrees per metre
	var cuts := []
	var n := _segs(a0, a1, 3.0)
	for i in n + 1:
		cuts.append(lerpf(a0, a1, float(i) / n))
	var live := []
	for o in holes:
		if o.top <= y0 or o.sill >= y1:
			continue
		var mid: float = o.b
		while mid < a0 - 180.0:
			mid += 360.0
		while mid > a0 + 180.0:
			mid -= 360.0
		if mid + o.w / 2.0 * per < a0 or mid - o.w / 2.0 * per > a1:
			if mid + 360.0 - o.w / 2.0 * per <= a1:
				mid += 360.0
			else:
				continue
		var h = o.duplicate()
		h.mid = mid
		live.append(h)
		for k in Castle.SEG + 1:
			cuts.append(clampf(mid + per * o.w * (-0.5 + 0.5 * (1.0 - cos(PI * k / Castle.SEG))), a0, a1))
	cuts.sort()
	var curve := func(o: Dictionary, b: float) -> float:
		if not o.get("arch", true):
			return o.top
		var rr: float = minf(o.w / 2.0, o.top - o.sill)
		var u := clampf((b - o.mid) / per / (o.w / 2.0), -1.0, 1.0)
		return o.top - rr + sqrt(maxf(0.0, 1.0 - u * u)) * rr
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.0001:
			continue
		var hole = null
		var m := (a + b) * 0.5
		for o in live:
			if absf(m - o.mid) < o.w / 2.0 * per:
				hole = o
		var spans := []
		if hole == null:
			spans.append([y0, y0, y1, y1])
		else:
			var lo := clampf(hole.sill, y0, y1)
			if lo > y0 + 0.001:
				spans.append([y0, y0, lo, lo])
			var ha := clampf(curve.call(hole, a), y0, y1)
			var hb := clampf(curve.call(hole, b), y0, y1)
			if ha < y1 - 0.001 or hb < y1 - 0.001:
				spans.append([ha, hb, y1, y1])
			# the opening's head and sill, through the wall
			if ha < y1 - 0.001 and ha > y0:
				_quad(st, pt(c, a, r, ha), pt(c, b, r, hb), pt(c, b, r + thick, hb), pt(c, a, r + thick, ha), Vector3.DOWN)
			if hole.sill > y0 and hole.sill < y1:
				_quad(st, pt(c, a, r, lo), pt(c, b, r, lo), pt(c, b, r + thick, lo), pt(c, a, r + thick, lo), Vector3.UP)
		for s in spans:
			_quad(st, pt(c, a, r, s[0]), pt(c, b, r, s[1]), pt(c, b, r, s[3]), pt(c, a, r, s[2]), -out_dir(m))
			_quad(st, pt(c, a, r + thick, s[0]), pt(c, b, r + thick, s[1]), pt(c, b, r + thick, s[3]), pt(c, a, r + thick, s[2]), out_dir(m))
	# the jambs
	for o in live:
		for s in [-1.0, 1.0]:
			var b: float = o.mid + s * o.w / 2.0 * per
			if b < a0 or b > a1:
				continue
			var lo := clampf(o.sill, y0, y1)
			var hi := clampf(curve.call(o, b), y0, y1)
			if hi - lo > 0.001:
				_quad(st, pt(c, b, r, lo), pt(c, b, r, hi), pt(c, b, r + thick, hi), pt(c, b, r + thick, lo), along(b) * -s)

## an upright, a square post from `from` up to `to`
static func post(st: SurfaceTool, from: Vector3, to: Vector3, w: float) -> void:
	var h := w / 2.0
	for k in 4:
		var a := Vector3([h, -h, -h, h][k], 0, [h, h, -h, -h][k])
		var b := Vector3([-h, -h, h, h][k], 0, [h, -h, -h, h][k])
		var n := Vector3([0, -1, 0, 1][k], 0, [1, 0, -1, 0][k])
		_quad(st, from + a, from + b, to + b, to + a, n)

static func done(st: SurfaceTool) -> ArrayMesh:
	return st.commit()

static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st
