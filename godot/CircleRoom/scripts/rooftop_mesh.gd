extends RefCounted
## Solid shapes for the rooftop walk, gathered by material and made into one mesh each: boxes, cylinders and cones, the
## slate roofs and the stairs. Every face is given the way it looks (its outward normal), and the winding is turned to
## suit, so no shape can come out inside-out. Nothing here needs UVs: the shaders lay stone and slate by where a thing is.

var parts := {}      # material key -> SurfaceTool

func _s(key: String) -> SurfaceTool:
	if not parts.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts[key] = st
	return parts[key]

## one triangle facing `n`
func tri(key: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var st := _s(key)
	if (b - a).cross(c - a).dot(n) > 0.0:      # Godot's front faces run clockwise
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)

## a flat four-cornered face facing `n`
func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n := Vector3.ZERO) -> void:
	if n == Vector3.ZERO:
		n = (b - a).cross(d - a).normalized()
	tri(key, a, b, c, n)
	tri(key, a, c, d, n)

## a box from its middle, turned about the vertical
func box(key: String, at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var h := size / 2.0
	var bs := Basis(Vector3.UP, yaw)
	var p := []
	for i in 8:
		p.append(at + bs * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	for f in [[1, 3, 7, 5, Vector3.RIGHT], [0, 4, 6, 2, Vector3.LEFT], [2, 6, 7, 3, Vector3.UP], [0, 1, 5, 4, Vector3.DOWN], [4, 5, 7, 6, Vector3.BACK], [0, 2, 3, 1, Vector3.FORWARD]]:
		quad(key, p[f[0]], p[f[1]], p[f[2]], p[f[3]], bs * f[4])

## a box with its two ends given as points (a beam, a rail): thickness across and up
func beam(key: String, a: Vector3, b: Vector3, w: float, h: float) -> void:
	var d := b - a
	var yaw := atan2(-d.z, d.x) if absf(d.x) + absf(d.z) > 0.0001 else 0.0
	var flat := Vector2(d.x, d.z).length()
	var pitch := atan2(d.y, flat)
	var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
	var half := Vector3(d.length() / 2.0, h / 2.0, w / 2.0)
	var mid := (a + b) / 2.0
	var p := []
	for i in 8:
		p.append(mid + bs * Vector3(half.x if i & 1 else -half.x, half.y if i & 2 else -half.y, half.z if i & 4 else -half.z))
	for f in [[1, 3, 7, 5, Vector3.RIGHT], [0, 4, 6, 2, Vector3.LEFT], [2, 6, 7, 3, Vector3.UP], [0, 1, 5, 4, Vector3.DOWN], [4, 5, 7, 6, Vector3.BACK], [0, 2, 3, 1, Vector3.FORWARD]]:
		quad(key, p[f[0]], p[f[1]], p[f[2]], p[f[3]], bs * f[4])

## a round tower or post, tapering if r_top differs; smooth round the sides
func cyl(key: String, base: Vector3, r: float, h: float, seg := 20, r_top := -1.0, cap := true) -> void:
	if r_top < 0.0:
		r_top = r
	var slope := (r - r_top) / maxf(h, 0.001)
	var st := _s(key)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var n0 := (d0 + Vector3.UP * slope).normalized()
		var n1 := (d1 + Vector3.UP * slope).normalized()
		var p0 := base + d0 * r
		var p1 := base + d1 * r
		var q0 := base + Vector3.UP * h + d0 * r_top
		var q1 := base + Vector3.UP * h + d1 * r_top
		var mid := (n0 + n1).normalized()
		_smooth(st, [p0, n0], [q0, n0], [q1, n1], mid)
		_smooth(st, [p0, n0], [q1, n1], [p1, n1], mid)
		if cap and r_top > 0.001:
			tri(key, base + Vector3.UP * h, q1, q0, Vector3.UP)
		if cap and r > 0.001:
			tri(key, base, p1, p0, Vector3.DOWN)

func _smooth(st: SurfaceTool, a: Array, b: Array, c: Array, facing: Vector3) -> void:
	if (b[0] - a[0]).cross(c[0] - a[0]).dot(facing) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(v[1])
		st.add_vertex(v[0])

## a cone (a turret's cap) from its base middle
func cone(key: String, base: Vector3, r: float, h: float, seg := 20) -> void:
	cyl(key, base, r, h, seg, 0.0, false)
	if not key.begins_with("cone_"):
		return
	# a slate cap's eave (18 Dec 2026): a fascia board round the rim, open below, and the underside lined with boards
	# that follow the pitch up to the apex, so from beneath you look up into a roof, not at a flat brown lid
	cyl("oak", base - Vector3(0, 0.14, 0), r * 1.005, 0.14, seg, -1.0, false)
	lining(base - Vector3(0, 0.03, 0), r * 0.995, h - 0.1, seg)

## the boarded underside of a cone: its faces look down and in, the way you see them from under the roof
func lining(base: Vector3, r: float, h: float, seg := 20) -> void:
	var st := _s("soffit")
	var slope := r / maxf(h, 0.001)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var n0 := -(d0 + Vector3.UP * slope).normalized()
		var n1 := -(d1 + Vector3.UP * slope).normalized()
		var top := base + Vector3.UP * h
		_smooth(st, [base + d0 * r, n0], [top, (n0 + n1).normalized()], [base + d1 * r, n1], (n0 + n1).normalized())

## a pitched roof running along x or z. `along` is the axis the ridge follows. The long sides are slate; the flat top
## where you walk is lead; the ends are stone. Heights: eave_y at the edge, top_y along the ridge strip of `top_half`.
func roof(c: Vector3, length: float, half_width: float, eave_y: float, top_y: float, top_half: float, along_x := true, ends := true) -> void:
	var slope_k := (top_y - eave_y) / (half_width - top_half)
	for s in [-1.0, 1.0]:
		var e0 := Vector3(-length / 2.0, eave_y, s * half_width)
		var e1 := Vector3(length / 2.0, eave_y, s * half_width)
		var r0 := Vector3(-length / 2.0, top_y, s * top_half)
		var r1 := Vector3(length / 2.0, top_y, s * top_half)
		var n := Vector3(0, 1, s * slope_k).normalized()
		var pts := [e0, e1, r1, r0]
		var out := []
		for p in pts:
			out.append(_turn(p, along_x) + Vector3(c.x, c.y, c.z))
		var key := "slate_%s" % _dir_key(Vector3(0, 0, s), along_x)
		quad(key, out[0], out[1], out[2], out[3], _turn(n, along_x))
	if top_half > 0.0:
		var t := [Vector3(-length / 2.0, top_y, -top_half), Vector3(length / 2.0, top_y, -top_half), Vector3(length / 2.0, top_y, top_half), Vector3(-length / 2.0, top_y, top_half)]
		var out := []
		for p in t:
			out.append(_turn(p, along_x) + c)
		quad("lead", out[0], out[1], out[2], out[3], Vector3.UP)
	if ends:
		for e in [-1.0, 1.0]:
			var g := [Vector3(e * length / 2.0, eave_y, -half_width), Vector3(e * length / 2.0, eave_y, half_width), Vector3(e * length / 2.0, top_y, top_half), Vector3(e * length / 2.0, top_y, -top_half)]
			var out := []
			for p in g:
				out.append(_turn(p, along_x) + c)
			quad("stone", out[0], out[1], out[2], out[3], _turn(Vector3(e, 0, 0), along_x))
			# coping stones up each gable edge, standing proud of the slates, and a kneeler at the foot
			for s in [-1.0, 1.0]:
				var lo := _turn(Vector3(e * (length / 2.0 - 0.1), eave_y + 0.1, s * (half_width + 0.12)), along_x) + c
				var hi := _turn(Vector3(e * (length / 2.0 - 0.1), top_y + 0.1, s * top_half), along_x) + c
				beam("dressed", lo, hi, 0.36 if along_x else 0.36, 0.22)
				box("dressed", _turn(Vector3(e * (length / 2.0 - 0.1), eave_y + 0.05, s * (half_width + 0.05)), along_x) + c, Vector3(0.42, 0.34, 0.42))
	# the eaves: a moulded stone cornice the length of each side, the slates' lowest course resting on it
	for s in [-1.0, 1.0]:
		var e0 := _turn(Vector3(-length / 2.0, eave_y - 0.12, s * (half_width + 0.06)), along_x) + c
		var e1 := _turn(Vector3(length / 2.0, eave_y - 0.12, s * (half_width + 0.06)), along_x) + c
		beam("dressed", e0, e1, 0.34, 0.24)
		var f0 := _turn(Vector3(-length / 2.0, eave_y - 0.3, s * (half_width - 0.02)), along_x) + c
		var f1 := _turn(Vector3(length / 2.0, eave_y - 0.3, s * (half_width - 0.02)), along_x) + c
		beam("dressed", f0, f1, 0.22, 0.14)
	# the top: a rounded ridge roll where two pitches meet, or lead rolls dressed over both edges of a flat lead walk
	if top_half <= 0.001:
		var a := _turn(Vector3(-length / 2.0, top_y + 0.04, 0.0), along_x) + c
		var b := _turn(Vector3(length / 2.0, top_y + 0.04, 0.0), along_x) + c
		beam("ridge", a, b, 0.24, 0.16)
	else:
		for s in [-1.0, 1.0]:
			var a := _turn(Vector3(-length / 2.0, top_y + 0.03, s * top_half), along_x) + c
			var b := _turn(Vector3(length / 2.0, top_y + 0.03, s * top_half), along_x) + c
			beam("lead", a, b, 0.09, 0.07)

## roof frames: x runs along the ridge. For a roof along z the frame is turned a quarter
func _turn(p: Vector3, along_x: bool) -> Vector3:
	if along_x:
		return p
	return Vector3(p.z, p.y, -p.x)

func _dir_key(n: Vector3, along_x: bool) -> String:
	var d := _turn(n, along_x)      # the slope's outward flat direction: the way water runs
	if absf(d.x) > absf(d.z):
		return "px" if d.x > 0 else "nx"
	return "pz" if d.z > 0 else "nz"

## stairs of solid steps from `a` (low) to `b` (high), `width` across, built as a block that stands on the ground
## (down to `foot_y`): each step is a box from the foot to its tread.
func stairs(key: String, a: Vector3, b: Vector3, width: float, foot_y: float, n := 0) -> void:
	var run := b - a
	var flat := Vector3(run.x, 0, run.z)
	var steps := n if n > 0 else maxi(2, roundi(absf(run.y) / 0.19))
	var dir := flat.normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var len := flat.length() / steps
	var yaw := atan2(-dir.z, dir.x)
	for i in steps:
		var top := a.y + (run.y) * (i + 1) / steps
		var mid := a + flat * (i + 0.5) / steps
		var h := top - foot_y
		box(key, Vector3(mid.x, foot_y + h / 2.0, mid.z), Vector3(len + 0.002, h, width), yaw)

## a ring of crenellations round a circle (merlons with gaps), `facing_out` merlons of the given size
## `open` = [[centre deg, half-width deg], ...]: arcs left clear so the way onto a turret is not walled across
func merlons(key: String, centre: Vector3, r: float, count: int, w: float, h: float, thick: float, open := []) -> void:
	for i in count:
		var a := TAU * (i + 0.5) / count
		var blocked := false
		for o in open:
			if absf(angle_difference(a, deg_to_rad(o[0]))) < deg_to_rad(o[1]) + asin(minf(1.0, w / 2.0 / r)):
				blocked = true
		if blocked:
			continue
		var p := centre + Vector3(cos(a) * r, h / 2.0, sin(a) * r)
		box(key, p, Vector3(thick, h, w), -a)

## crenellations along a straight run from `a` to `b` at height y: merlons of `w`, gaps of `gap`
func crenels(key: String, a: Vector3, b: Vector3, w: float, gap: float, h: float, thick: float) -> void:
	var d := b - a
	var len := d.length()
	var dir := d / len
	var yaw := atan2(-dir.z, dir.x)
	var n := maxi(1, floori(len / (w + gap)))
	var pitch := (len - n * w) / maxf(n - 1, 1)
	for i in n:
		var s := w / 2.0 + i * (w + pitch)
		var p := a + dir * s + Vector3(0, h / 2.0, 0)
		box(key, p, Vector3(w, h, thick), yaw)

func commit(parent: Node3D, material_of: Callable, shadows := true) -> Array:
	var out := []
	for key in parts:
		var st: SurfaceTool = parts[key]
		var mesh := st.commit()
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = "Part_" + key
		mi.material_override = material_of.call(key)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		out.append(mi)
	parts.clear()
	return out
