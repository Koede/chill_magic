extends RefCounted
## The forest's own shapes, made in code so no model files are added (design bible: prefer procedural, keep the model total
## under the limit). Every shape is one ArrayMesh with vertex colour for its paint and vertex alpha for how much it sways in
## the wind (shaders/forest_foliage.gdshader). The trees come in a near and a far version for the level of detail.
##
## Units are metres at scale 1: a fir is 14 m tall, a fern 1 m across; instances are scaled to taste.

const Bough := preload("res://scripts/bough_mesh.gd")

class B:
	extends RefCounted
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	func vert(p: Vector3, nrm: Vector3, col: Color) -> int:
		v.append(p)
		n.append(nrm)
		c.append(col)
		return v.size() - 1

	func tri(a: int, b: int, d: int) -> void:
		idx.append_array([a, b, d])

	func quad(a: int, b: int, d: int, e: int) -> void:
		idx.append_array([a, b, d, a, d, e])

	## a ring of points round the y axis; returns the vertex indices
	func ring(y: float, radius, col: Color, sides: int, nrm_up := 0.0, offset := Vector3.ZERO, twist := 0.0, jitter := 0.0, rng: RandomNumberGenerator = null) -> Array:
		var out := []
		for k in sides:
			var a := TAU * k / sides + twist
			var r: float = radius[k % radius.size()] if radius is Array else radius
			if rng != null and jitter > 0.0:
				r *= 1.0 + rng.randf_range(-jitter, jitter)
			var d := Vector3(cos(a), 0.0, sin(a))
			out.append(vert(offset + d * r + Vector3(0, y, 0), (d + Vector3(0, nrm_up, 0)).normalized(), col))
		return out

	func band(r0: Array, r1: Array) -> void:
		var s := r0.size()
		for k in s:
			quad(r0[k], r0[(k + 1) % s], r1[(k + 1) % s], r1[k])

	func cap(r0: Array, y: float, col: Color, up := true) -> void:
		var mid := Vector3.ZERO
		for i in r0:
			mid += v[i]
		mid /= r0.size()
		var m := vert(mid, Vector3.UP if up else Vector3.DOWN, col)
		for k in r0.size():
			tri(m, r0[k], r0[(k + 1) % r0.size()])

	## a lumpy ball (a clump of leaves, a boulder): lat-long with the radius pushed about
	func blob(centre: Vector3, rad: Vector3, col_lo: Color, col_hi: Color, rng: RandomNumberGenerator, lumps := 0.22, sway := 1.0, lat := 5, lon := 9) -> void:
		var rows := []
		for i in lat + 1:
			var th := PI * i / lat
			var row := []
			var ringn := 1 if (i == 0 or i == lat) else lon
			for k in ringn:
				var ph := TAU * k / lon
				var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				var r := 1.0 + rng.randf_range(-lumps, lumps) * (0.0 if (i == 0 or i == lat) else 1.0)
				var p := centre + Vector3(d.x * rad.x, d.y * rad.y, d.z * rad.z) * r
				var col := col_lo.lerp(col_hi, clampf(d.y * 0.5 + 0.5, 0.0, 1.0))
				col.a = sway
				row.append(vert(p, d, col))
			rows.append(row)
		for i in lat:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			if a.size() == 1:
				for k in lon:
					tri(a[0], b[(k + 1) % lon], b[k])
			elif b.size() == 1:
				for k in lon:
					tri(a[k], a[(k + 1) % lon], b[0])
			else:
				for k in lon:
					quad(a[k], a[(k + 1) % lon], b[(k + 1) % lon], b[k])

	func box(centre: Vector3, size: Vector3, col: Color, yaw := 0.0) -> void:
		var h := size * 0.5
		var basis := Basis(Vector3.UP, yaw)
		var faces := [
			[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
			[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
			[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]
		for f in faces:
			var nrm: Vector3 = f[0]
			var u: Vector3 = f[1]
			var w: Vector3 = f[2]
			var o := nrm * h
			var c0 := centre + basis * (o + (-u - w) * h)
			var c1 := centre + basis * (o + (u - w) * h)
			var c2 := centre + basis * (o + (u + w) * h)
			var c3 := centre + basis * (o + (-u + w) * h)
			var nn := basis * nrm
			var shade := col.darkened(0.25) if nrm.y < -0.5 else col
			quad(vert(c0, nn, shade), vert(c1, nn, shade), vert(c2, nn, shade), vert(c3, nn, shade))

	## a tapering post or bar between two points
	func rod(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, sides := 6, col_b = null) -> void:
		var dir := (b - a)
		var len := dir.length()
		if len < 0.0001:
			return
		var up := dir / len
		var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
		var fwd := side.cross(up)
		var r0 := []
		var r1 := []
		var cb: Color = col if col_b == null else col_b
		for k in sides:
			var an := TAU * k / sides
			var d := side * cos(an) + fwd * sin(an)
			r0.append(vert(a + d * ra, d, col))
			r1.append(vert(b + d * rb, d, cb))
		band(r0, r1)
		var m := vert(b, up, cb)
		for k in sides:
			tri(m, r1[k], r1[(k + 1) % sides])

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

static func _c(h: String, a := 0.0) -> Color:
	var col := Color(h)
	col.a = a
	return col

# ------------------------------------------------------------------ conifers
const BARK := "4e3f35"
const BARK_RED := "7a4b2e"
const MOSS := "4f6238"

## the trunk: rings from the ground up, moss on the first metres, the bark pale and grooved higher
static func _trunk(b: B, height: float, r0: float, r1: float, flare := 0.0, rng: RandomNumberGenerator = null, bark := BARK, sides := 8, sway_from := 6.0) -> Array:
	var rings := []
	var fluted := sides >= 10      # cedars and giants: buttresses that run down into the ground, not a smooth cone
	var steps := 11 if fluted else 6
	if fluted:
		sides = 18 if sides < 12 else 22
	for i in steps + 1:
		var t := float(i) / steps
		if fluted:
			t = pow(t, 1.7)      # most of the rings where the trunk swells
		var y := height * t
		var swell := flare * pow(1.0 - t, 5.0 if not fluted else 9.0)
		var r := lerpf(r0, r1, pow(t, 0.8)) * (1.0 + swell)
		var moss := clampf(1.0 - y / 3.2, 0.0, 1.0) * 0.8
		var col := _c(bark).lerp(_c(MOSS), moss).lightened(0.08 * sin(t * 9.0))
		col.a = clampf((y - sway_from) / 8.0, 0.0, 1.0) * 0.5
		var radius = r
		if fluted:
			radius = []
			for k in sides:
				var a := TAU * k / sides + t * 0.4
				radius.append(r * (1.0 + (0.05 + 0.22 * pow(1.0 - t, 6.0)) * (1.0 if k % 2 == 0 else -0.7) + 0.12 * swell * sin(a * 3.0)))
		rings.append(b.ring(y, radius, col, sides, 0.0, Vector3.ZERO, t * 0.4, 0.05, rng))
	for i in steps:
		b.band(rings[i], rings[i + 1])
	return rings

## one skirt of boughs: a frustum whose lower edge is scalloped, drooping at the tips
static func _skirt(b: B, y_top: float, y_bot: float, r_bot: float, r_top: float, droop: float, col_lo: Color, col_hi: Color, sides: int, rng: RandomNumberGenerator, lean := Vector3.ZERO, sway := 1.0) -> void:
	var top_col := col_hi
	top_col.a = sway * 0.6
	var bot := []
	var bot_in := []
	var rads := []
	for k in sides * 2:
		rads.append(r_bot * (1.0 if k % 2 == 0 else 0.62) * (1.0 + rng.randf_range(-0.1, 0.1)))
	var lo := col_lo
	lo.a = sway
	var ring_out := b.ring(y_bot - droop, rads, lo, sides * 2, 0.55, lean, rng.randf() * 3.0)
	# every other point lifts: the scalloped lower edge
	for k in sides * 2:
		if k % 2 == 1:
			b.v[ring_out[k]] += Vector3(0, droop * 1.1 + 0.15, 0)
	var ring_top := b.ring(y_top, r_top, top_col, sides * 2, 0.9, lean * 0.5, 0.0)
	b.band(ring_out, ring_top)
	# the underside, dark: you see it from below as you walk under
	var under_col := lo.darkened(0.45)
	var under := b.ring(y_bot - droop + 0.05, rads, under_col, sides * 2, -0.9, lean)
	b.cap(under, y_bot, under_col, false)

## Douglas fir: tall, straight, dark, tiers closing to a point
static func fir(seed_: int, far := false, first := 7.6) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	# the first boughs anywhere from 6 to 14 m (art direction 8.1): a high-crowned fir is taller, its crown no longer
	var top_y := maxf(15.4, first + 7.8)
	var straight := func(y: float) -> Vector3: return Vector3(0, y, 0)
	if far:
		b.band(b.ring(0.0, 0.45, _c(BARK), 6), b.ring(14.0, 0.1, _c(BARK), 6))
		g.crown(rng, 7.6, 15.0, 1.5, 4, func(t: float) -> float: return lerpf(3.1, 0.8, t), straight, {"steps": 1, "wide": 0.8, "tint": Color(0.86, 0.9, 0.84)})
		return g.onto(b.mesh(), Bough.fir_material())
	_trunk(b, top_y - 0.5, 0.46, 0.05, 0.45, rng)
	# no boughs below the first tier: the nave's columns (art direction 4.3); a few dead stubs lower down
	for k in 3 + rng.randi() % 5:
		var a := rng.randf() * TAU
		var y := rng.randf_range(2.6, first - 0.6)
		b.rod(Vector3(0, y, 0), Vector3(cos(a) * rng.randf_range(0.5, 1.3), y + 0.2, sin(a) * rng.randf_range(0.5, 1.3)), 0.05, 0.015, _c("5a4a3e"), 4)
	g.crown(rng, first, top_y - 0.5, 0.62, 5, func(t: float) -> float: return lerpf(2.9, 0.7, pow(t, 0.9)) * (0.75 + 0.25 * smoothstep(0.0, 0.15, t)), straight, {"rise": 0.05, "droop": 0.3, "tint": Color(0.95, 1.0, 0.95)})
	return g.onto(b.mesh(), Bough.fir_material())

## Western red cedar: a flared fluted trunk and boughs that droop and sweep up at the tips, yellower green
static func cedar(seed_: int, far := false, first := 1.6) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	var straight := func(y: float) -> Vector3: return Vector3(0, y, 0)
	var green := Color(1.0, 1.04, 0.78)
	if far:
		b.band(b.ring(0.0, 0.8, _c(BARK_RED), 6), b.ring(13.0, 0.12, _c(BARK_RED), 6))
		g.crown(rng, 2.6, 13.6, 1.9, 4, func(t: float) -> float: return lerpf(3.9, 0.9, t), straight, {"steps": 2, "wide": 0.8, "droop": 0.6, "tint": green.darkened(0.1)})
		return g.onto(b.mesh(), Bough.fir_material())
	_trunk(b, 14.0, 0.62, 0.06, 0.7, rng, BARK_RED, 10)
	# long limbs that leave the trunk level, hang, and carry curtains of their own side sprays
	g.crown(rng, first + 0.5, 13.9, 0.72, 5, func(t: float) -> float: return lerpf(3.7, 0.8, pow(t, 0.85)), straight, {"rise": 0.1, "rise_top": 0.7, "droop": 0.62, "droop_top": 0.4, "fold": 0.7, "steps": 4, "tint": green})
	return g.onto(b.mesh(), Bough.fir_material())

## western hemlock: slim, soft grey-green, the top nodding over
static func hemlock(seed_: int, far := false, first := 2.2) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	# the top nods over
	var nod := func(y: float) -> Vector3: return Vector3(pow(clampf((y - 9.0) / 5.0, 0.0, 1.0), 2.0) * 0.8, y, 0)
	var green := Color(0.92, 1.02, 0.98)
	if far:
		b.band(b.ring(0.0, 0.3, _c(BARK), 6), b.ring(9.5, 0.1, _c(BARK), 6))
		g.crown(rng, 2.5, 13.2, 1.7, 4, func(t: float) -> float: return lerpf(2.4, 0.6, t), nod, {"steps": 1, "wide": 0.85, "tint": green.darkened(0.1)})
		return g.onto(b.mesh(), Bough.fir_material())
	_trunk(b, 10.0, 0.34, 0.09, 0.4, rng)
	b.rod(nod.call(9.9), nod.call(12.0), 0.09, 0.05, _c(BARK, 0.4), 6)
	b.rod(nod.call(11.95), nod.call(13.4), 0.05, 0.015, _c(BARK, 0.5), 5)
	g.crown(rng, first + 0.3, 13.5, 0.62, 5, func(t: float) -> float: return lerpf(2.25 + 0.25 * (2.2 - first), 0.5, t), nod, {"rise": 0.12, "droop": 0.42, "fold": 0.4, "tint": green})
	return g.onto(b.mesh(), Bough.fir_material())

## an old giant: huge buttressed trunk, a high dark crown, a few bare limbs (the landmarks of the forest)
static func giant(seed_: int, far := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	var straight := func(y: float) -> Vector3: return Vector3(0, y, 0)
	if far:
		b.band(b.ring(0.0, 1.5, _c(BARK), 6), b.ring(20.0, 0.3, _c(BARK), 6))
		g.crown(rng, 8.5, 22.5, 2.3, 5, func(t: float) -> float: return lerpf(5.2, 1.2, t), straight, {"steps": 2, "wide": 0.8, "droop": 0.5, "tint": Color(0.84, 0.88, 0.8)})
		return g.onto(b.mesh(), Bough.fir_material())
	_trunk(b, 22.6, 1.35, 0.1, 0.9, rng, BARK_RED, 12)
	# buttress roots
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf() * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		b.rod(d * 2.6 + Vector3(0, -0.2, 0), d * 0.9 + Vector3(0, 2.2, 0), 0.34, 0.5, _c(BARK_RED).lerp(_c(MOSS), 0.45), 5)
	g.crown(rng, 8.6, 22.6, 0.85, 6, func(t: float) -> float: return lerpf(5.4, 1.1, pow(t, 0.8)), straight, {"rise": 0.12, "droop": 0.45, "fold": 0.5, "steps": 4, "tint": Color(0.88, 0.94, 0.85)})
	# bare limbs lower down, mossy
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		b.rod(Vector3(0, 5.5 + k * 0.8, 0) + d * 0.5, Vector3(0, 6.2 + k * 0.8, 0) + d * 3.2, 0.22, 0.08, _c("5a4a3a", 0.5), 5)
	return g.onto(b.mesh(), Bough.fir_material())

## bigleaf maple: a fat low trunk that forks, broad clumps of bright leaf hung with moss
static func maple(seed_: int, far := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	if far:
		g.ball(rng, Vector3(0, 7.6, 0), Vector3(4.4, 2.9, 4.4), 90, 2.2, 1, 1)
		var tr := b.ring(0.0, 0.5, _c("5e5a46"), 5)
		var tr2 := b.ring(5.0, 0.35, _c("5e5a46"), 5)
		b.band(tr, tr2)
		return g.onto(b.mesh(), Bough.spray_material())
	_trunk(b, 3.4, 0.6, 0.38, 0.5, rng, "5e5a46", 8, 99.0)
	for k in 3:
		var a := TAU * k / 3.0 + rng.randf() * 0.7
		var d := Vector3(cos(a), 0, sin(a))
		var top := Vector3(0, 3.4, 0) + d * rng.randf_range(2.0, 3.0) + Vector3(0, rng.randf_range(2.5, 4.0), 0)
		b.rod(Vector3(0, 3.0, 0), top, 0.3, 0.14, _c("5e5a46", 0.1), 6, _c("5e5a46", 0.25))
		for j in 3:
			var o := top + Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(0.0, 1.8), rng.randf_range(-1.8, 1.8))
			b.rod(top - Vector3(0, 0.1, 0), o, 0.13, 0.03, _c("5e5a46", 0.3), 5)
			g.ball(rng, o, Vector3(2.1, 1.4, 2.1), 46, 1.25, 1, 2)
	# hanging moss, a few ropes of it
	for k in 7:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.2, 3.2) + Vector3(0, 5.5, 0)
		b.rod(p, p + Vector3(0, -rng.randf_range(0.8, 1.6), 0), 0.07, 0.01, _c("6a8a3a", 1.0), 4)
	return g.onto(b.mesh(), Bough.spray_material())

## a standing dead tree: grey, split at the top, with stubs of limbs
## (pale: the white snag wildcard, a dead silver trunk, the bright vertical in a dark view)
static func snag(seed_: int, far := false, pale := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var bark := "c9c4b6" if pale else "7a7064"
	var limb := _c("d6d1c4") if pale else _c("85796c")
	var h := rng.randf_range(8.0, 12.5)
	_trunk(b, h, 0.4, 0.17, 0.4, rng, bark, 7, 99.0)
	if far:
		return b.mesh()
	# limbs that crook at an elbow and end in a twig, a splintered crown, and the dark seams and woodpecker holes of
	# standing dead wood: a silhouette with a history, not a painted pole
	for k in 4 + rng.randi() % 5:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), rng.randf_range(-0.1, 0.5), sin(a))
		var y := rng.randf_range(2.8, h - 1.0)
		var elbow := Vector3(0, y, 0) + d * rng.randf_range(0.6, 1.7)
		var end := elbow + Vector3(d.x * 0.35, rng.randf_range(0.3, 0.9), d.z * 0.35)
		b.rod(Vector3(0, y - 0.1, 0), elbow, 0.12, 0.06, limb, 5)
		b.rod(elbow, end, 0.06, 0.015, limb, 4)
		b.rod(elbow.lerp(end, 0.4), elbow + Vector3(-d.z, 0.25, d.x) * 0.45, 0.03, 0.01, limb, 3)
	for k in 4:
		var a := TAU * k / 4.0 + rng.randf()
		var foot := Vector3(cos(a) * 0.11, h - 0.15, sin(a) * 0.11)
		b.rod(foot, foot + Vector3(cos(a) * 0.12, rng.randf_range(0.35, 1.5), sin(a) * 0.12), 0.09, 0.008, limb, 4)
	var dark := _c("3a332c")
	for k in 6:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.3, h * 0.65)
		var len := rng.randf_range(0.5, 1.8)
		var lo := Vector3(cos(a), 0, sin(a)) * (lerpf(0.4, 0.17, pow(y / h, 0.8)) * (1.0 + 0.4 * pow(1.0 - y / h, 5.0)) + 0.004)
		var hi := Vector3(cos(a + 0.25), 0, sin(a + 0.25)) * (lerpf(0.4, 0.17, pow((y + len) / h, 0.8)) * (1.0 + 0.4 * pow(maxf(0.0, 1.0 - (y + len) / h), 5.0)) + 0.004)
		b.rod(lo + Vector3(0, y, 0), hi + Vector3(0, y + len, 0), 0.028, 0.006, dark, 3)
	for k in 3:
		var a := rng.randf_range(-0.4, 0.4) + seed_
		var y := rng.randf_range(2.4, 5.0)
		b.blob(Vector3(cos(a), 0, sin(a)) * (lerpf(0.4, 0.17, pow(y / h, 0.8))) + Vector3(0, y, 0), Vector3(0.07, 0.1, 0.07), dark, dark, rng, 0.0, 0.0, 3, 6)
	return b.mesh()

## a witch's broom: a dense tangled knot of twigs and needles, hung high on a fir trunk (art direction 8.1 wildcard)
static func broom(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	g.ball(rng, Vector3.ZERO, Vector3(0.6, 0.45, 0.6), 44, 0.8, 0, 1, Color(0.75, 0.78, 0.66))
	for k in 14:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), rng.randf_range(-0.4, 0.9), sin(a))
		b.rod(Vector3.ZERO, d * rng.randf_range(0.6, 1.3), 0.03, 0.006, _c("3a2e26", 0.3), 3)
	return g.onto(b.mesh(), Bough.fir_material())

## roots arching over a stone or an old log: the tree that grew on top of something (art direction 8.1 wildcard)
static func root_arch(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var n := 5 + rng.randi() % 4
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var reach := rng.randf_range(1.4, 2.4)
		var mid := d * reach * 0.55 + Vector3(0, rng.randf_range(0.5, 0.9), 0)
		var foot := d * reach + Vector3(0, -0.25, 0)
		var col := _c(BARK_RED).lerp(_c(MOSS), rng.randf_range(0.2, 0.6))
		b.rod(Vector3(0, 1.1, 0), mid, 0.22, 0.15, col, 5)
		b.rod(mid, foot, 0.15, 0.08, col, 5)
	return b.mesh()

## the dark hollow at the foot of an old cedar, big enough to crouch in (art direction 8.1 wildcard)
static func hollow(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	b.blob(Vector3(0, 0.55, 0), Vector3(0.42, 0.7, 0.12), _c("0e0c0a"), _c("1a1512"), rng, 0.1, 0.0, 3, 7)
	var rim := _c(BARK_RED).darkened(0.2)
	b.rod(Vector3(-0.42, 0.0, 0.05), Vector3(-0.1, 1.35, 0.06), 0.1, 0.06, rim, 4)
	b.rod(Vector3(0.42, 0.0, 0.05), Vector3(0.08, 1.35, 0.06), 0.1, 0.06, rim, 4)
	return b.mesh()

## shore pine: short, wind-bent away from the sea, flat-topped (the forest's edge only)
static func shore_pine(seed_: int, far := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var lean := Vector3(0, 0, -0.9)      # away from the sea (the sea is to +z)
	var pts := []
	for i in 6:
		var t := float(i) / 5.0
		pts.append(Vector3(0, t * 6.0, 0) + lean * t * t * 1.6)
	for i in 5:
		b.rod(pts[i], pts[i + 1], lerpf(0.3, 0.12, i / 5.0), lerpf(0.26, 0.1, i / 5.0), _c(BARK).lerp(_c("6a5a48"), 0.3), 6)
	var top: Vector3 = pts[5]
	var g := Bough.new()
	var green := Color(1.0, 1.0, 0.82)
	for k in (3 if far else 6):
		var o := top + Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.6, 0.3), rng.randf_range(-2.2, 0.6))
		b.rod(pts[4], o, 0.08, 0.02, _c(BARK), 4)
		g.ball(rng, o, Vector3(1.4, 0.4, 1.15), 12 if far else 26, 1.3 if far else 0.95, k % 2, 1, green)
	if not far:
		for k in 3:
			var y := rng.randf_range(2.0, 4.0)
			var o := Vector3(0, y, 0) + lean * pow(y / 6.0, 2.0) * 1.6
			b.rod(o, o + Vector3(rng.randf_range(-1.2, 1.2), 0.3, -1.4), 0.07, 0.03, _c(BARK), 4)
			g.ball(rng, o + Vector3(0, 0.4, -1.5), Vector3(0.7, 0.3, 0.55), 16, 0.8, k % 2, 1, green)
	return g.onto(b.mesh(), Bough.fir_material())

## skunk cabbage: a yellow hooded spathe in a rosette of big paddle leaves (the forest's one yellow, wet hollows only)
static func skunk_cabbage(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var prev := []
		for j in 5:
			var t := float(j) / 4.0
			var p := d * (0.85 * t) + Vector3(0, 0.05 + 0.75 * sin(t * 1.9) * (1.0 - 0.25 * t), 0)
			var w := 0.22 * sin(PI * (0.1 + 0.9 * t))
			var col := _c("3e5a26").lerp(_c("6a8a3a"), t)
			col.a = t * 0.5
			var l := b.vert(p - side * w, Vector3.UP, col)
			var r := b.vert(p + side * w, Vector3.UP, col)
			if not prev.is_empty():
				b.quad(prev[0], prev[1], r, l)
			prev = [l, r]
	# the spathe
	var rings := []
	for j in 5:
		var t := float(j) / 4.0
		var col := _c("d8b83e").lerp(_c("e8cc58"), t)
		col.a = 0.2
		rings.append(b.ring(0.05 + t * 0.32, 0.07 * (1.0 - 0.5 * t) + 0.02, col, 7, 0.3, Vector3(0.02 * t, 0, 0)))
	for j in 4:
		b.band(rings[j], rings[j + 1])
	b.rod(Vector3(0, 0.37, 0), Vector3(0.05, 0.45, 0.03), 0.05, 0.0, _c("e8cc58", 0.2), 6)
	return b.mesh()

## a nurse log: a fallen cedar with a row of seedlings on its back (the corners' landmark)
static func nurse_log(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	var sides := 16
	var rings := []
	for i in 7:
		var t := float(i) / 6.0
		var row := []
		for k in sides:
			var a := TAU * k / sides
			var r := 0.75 * (1.0 - 0.2 * t)
			var col := _c(BARK_RED).lerp(_c("4f6238"), clampf(sin(a) * 1.3, 0.0, 1.0) * 0.95)
			row.append(b.vert(Vector3(t * 11.0, 0.6 + sin(a) * r, cos(a) * r), Vector3(0, sin(a), cos(a)), col))
		rings.append(row)
	for i in 6:
		b.band(rings[i], rings[i + 1])
	b.cap(rings[0], 0.0, _c("a8885e"), true)
	for i in 6:
		var x := 1.2 + i * 1.6 + rng.randf_range(-0.3, 0.3)
		var h := rng.randf_range(0.6, 1.6)
		var base := Vector3(x, 1.3, rng.randf_range(-0.15, 0.15))
		b.rod(base, base + Vector3(0, h, 0), 0.04, 0.01, _c(BARK), 4)
		g.crown(rng, base.y + h * 0.2, base.y + h, 0.16, 4, func(t: float) -> float: return lerpf(0.42, 0.14, t) * h, func(y: float) -> Vector3: return Vector3(base.x, y, base.z), {"steps": 1, "wide": 0.7})
	return g.onto(b.mesh(), Bough.fir_material())

# ------------------------------------------------------------------ the ground layer
## a fern: one of two scanned plants
static func fern(seed_: int) -> ArrayMesh:
	return Bough.scan("fern_a" if seed_ % 2 == 0 else "fern_d")

## salal / huckleberry: a low glossy mound of leafy sprays on a few woody stems
static func bush(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var g := Bough.new()
	for k in 4:
		var o := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.18, 0.4), rng.randf_range(-0.5, 0.5))
		b.rod(Vector3(o.x * 0.4, -0.05, o.z * 0.4), o, 0.018, 0.008, _c("4a3a2c", 0.1), 4)
		g.ball(rng, o, Vector3(0.42, 0.34, 0.42), 20, rng.randf_range(0.42, 0.55), 0, 1)
	return g.onto(b.mesh(), Bough.spray_material())

## a cluster of toadstools: n stems. kind 0 cream, 1 rust, 2 mustard, 3 dusty rose (art direction 8.1), 4 the Moon
## Circle's moonshrooms (teal, always glowing). Any cluster can be the faint glowing one: that is the instance's custom.z
static func shroom(seed_: int, kind: int, n := 3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var caps := [_c("e2d6b8"), _c("9c4a2a"), _c("c4952c"), _c("b07a78"), _c("4ab8b0")]
	var cap_col: Color = caps[kind]
	var spread := 0.12 + 0.05 * n
	for k in n:
		var o := Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread)) * (1.0 if k > 0 else 0.0)
		var big := 1.0 + 0.5 * float(k == 0)
		var h := rng.randf_range(0.12, 0.42) * big
		var r := rng.randf_range(0.07, 0.2) * (1.3 if k == 0 else 1.0)
		var flat := rng.randf_range(0.3, 0.9)      # some caps domed, some opened flat
		var stem := _c("e8e0d0").lerp(cap_col, 0.15)
		var s0 := b.ring(0.0, 0.035 * big, stem, 6, 0.0, o)
		var s1 := b.ring(h, 0.026 * big, stem, 6, 0.0, o)
		b.band(s0, s1)
		var prev := s1
		var heights := [0.0, 0.5, 0.85]
		var rads := [1.0, 0.85, 0.4]
		var cc0 := cap_col.lerp(cap_col.lightened(0.2), rng.randf())
		for i in 3:
			var cc := cc0.lightened(0.15 * i) if kind != 4 else cc0.lerp(Color(0.8, 1.0, 0.95), 0.25 * i)
			var rr := b.ring(h + r * flat * heights[i], r * rads[i], cc, 8, 0.6, o)
			if i == 0:
				b.band(b.ring(h, r * 0.05, cc.darkened(0.3), 8, -0.5, o), rr)
			else:
				b.band(prev, rr)
			prev = rr
		b.cap(prev, h + r * flat, cc0.lightened(0.4), true)
		if kind == 1 and rng.randf() < 0.5:
			for sp in 3:
				var a := rng.randf() * TAU
				b.blob(o + Vector3(cos(a) * r * 0.45, h + r * 0.5 * flat, sin(a) * r * 0.45), Vector3(0.02, 0.012, 0.02), _c("f4efe4"), _c("f4efe4"), rng, 0.0, 0.0, 2, 4)
	return b.mesh()

## a boulder; kind 0 round, 1 flat slab, 2 tall: scanned stones, two of each
static func rock(variant: int, kind: int) -> ArrayMesh:
	return Bough.scan("rock%d_%d" % [kind, variant % 2])

## a fallen log, 1 m long on x (scale it): mossy on top, cut ends pale
static func log_(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var sides := 8
	var rings := []
	for i in 5:
		var t := float(i) / 4.0
		var r := 0.36 * (1.0 - 0.18 * t) * (1.0 + 0.05 * sin(t * 12.0))
		var row := []
		for k in sides:
			var a := TAU * k / sides
			var up := sin(a)
			var col := _c("5a4636").lerp(_c("4a6a30"), clampf(up * 1.2, 0.0, 1.0) * 0.9)
			if k % 3 == 0:
				col = col.darkened(0.12)
			var nrm := Vector3(0, cos(a), sin(a))
			row.append(b.vert(Vector3(t, 0.3 + cos(a) * r, sin(a) * r) if false else Vector3(t, 0.3 + sin(a) * r, cos(a) * r), Vector3(0, sin(a), cos(a)), col))
		rings.append(row)
	for i in 4:
		b.band(rings[i], rings[i + 1])
	for end in [0, 4]:
		var mid := b.vert(Vector3(float(end) / 4.0, 0.3, 0), Vector3(-1.0 if end == 0 else 1.0, 0, 0), _c("c8b088"))
		for k in sides:
			b.tri(mid, rings[end][k], rings[end][(k + 1) % sides])
	# two root-stubs and a broken limb
	b.rod(Vector3(0.0, 0.3, 0.2), Vector3(-0.25, 0.1, 0.5), 0.1, 0.03, _c("5a4636"), 4)
	b.rod(Vector3(0.45, 0.55, 0.0), Vector3(0.55, 0.95, -0.2), 0.06, 0.02, _c("6a5a48"), 4)
	return b.mesh()

static func stump(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	var r0 := b.ring(0.0, 0.62, _c(BARK).lerp(_c(MOSS), 0.6), 9, 0.0, Vector3.ZERO, 0.0, 0.18, rng)
	var r1 := b.ring(0.5, 0.42, _c(BARK).lerp(_c(MOSS), 0.3), 9, 0.0, Vector3.ZERO, 0.0, 0.1, rng)
	b.band(r0, r1)
	var top := b.ring(0.52, 0.4, _c("b49a70"), 9, 1.0)
	b.band(r1, top)
	b.cap(top, 0.52, _c("c8ae82"), true)
	for k in 3:
		var a := rng.randf() * TAU
		b.rod(Vector3(cos(a) * 0.3, 0.3, sin(a) * 0.3), Vector3(cos(a) * 0.9, 0.0, sin(a) * 0.9), 0.14, 0.05, _c(BARK).lerp(_c(MOSS), 0.5), 4)
	return b.mesh()

static func slug(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var b := B.new()
	b.blob(Vector3(0, 0.03, 0), Vector3(0.12, 0.028, 0.032), _c("e8c820"), _c("f4dc40"), rng, 0.06, 0.0, 3, 8)
	b.blob(Vector3(0.1, 0.05, 0), Vector3(0.03, 0.03, 0.03), _c("e8c820"), _c("f4dc40"), rng, 0.0, 0.0, 3, 6)
	for s in 6:
		b.blob(Vector3(rng.randf_range(-0.09, 0.07), 0.055, rng.randf_range(-0.02, 0.02)), Vector3(0.006, 0.004, 0.006), _c("3a2a10"), _c("3a2a10"), rng, 0.0, 0.0, 2, 4)
	return b.mesh()

## a pole-and-lantern for the trail (the lantern's pane is a separate mesh so it can glow)
static func lantern_post() -> Array:
	var b := B.new()
	b.rod(Vector3.ZERO, Vector3(0, 2.3, 0), 0.07, 0.05, _c("3a3028"), 6)
	b.rod(Vector3(0, 2.25, 0), Vector3(0.38, 2.4, 0), 0.04, 0.03, _c("2a2420"), 4)
	b.box(Vector3(0.38, 2.12, 0), Vector3(0.22, 0.03, 0.22), _c("2a2420"))
	b.box(Vector3(0.38, 2.4, 0), Vector3(0.26, 0.04, 0.26), _c("2a2420"))
	for dx in [-1.0, 1.0]:
		for dz in [-1.0, 1.0]:
			b.rod(Vector3(0.38 + dx * 0.1, 2.14, dz * 0.1), Vector3(0.38 + dx * 0.1, 2.4, dz * 0.1), 0.012, 0.012, _c("2a2420"), 3)
	var pane := B.new()
	pane.box(Vector3(0.38, 2.27, 0), Vector3(0.18, 0.22, 0.18), _c("ffd890"))
	return [b.mesh(), pane.mesh()]

# ------------------------------------------------------------------ the far mountains
static func ridge(radius: float, base: float, peak: float, seed_: int, segments := 96) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.9
	var st := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in segments + 1:
		var a := TAU * k / segments
		var h := base + (peak - base) * clampf(0.5 + noise.get_noise_2d(cos(a) * 3.0, sin(a) * 3.0) * 1.2, 0.05, 1.0)
		h *= smoothstep(-0.05, -0.45, sin(a))      # inland only: toward the sea (+z) the ridges sink away, so the sea has the horizon
		var d := Vector3(cos(a), 0, sin(a))
		st.append(d * radius + Vector3(0, -40, 0))
		uv.append(Vector2(float(k) / segments, 0.0))
		st.append(d * radius + Vector3(0, h, 0))
		uv.append(Vector2(float(k) / segments, 1.0))
	for k in segments:
		var i := k * 2
		idx.append_array([i, i + 1, i + 3, i, i + 3, i + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
