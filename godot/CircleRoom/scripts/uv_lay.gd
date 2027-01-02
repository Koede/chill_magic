extends RefCounted
## Lays UVs on architecture: one UV unit is one metre, anchored in the room, so a wall, the pier beside it and the course
## above carry one unbroken picture, and a material alone says how many metres its picture spans (uv1_scale = 1 / metres).
##   flat faces      laid in their own plane: u along the face, level; v down the face (so a slope is not stretched either)
##   round pieces    (pillars, drums, wells, domes) unrolled round their upright axis, their caps and crowns laid flat
##   hoops           unrolled both ways
##   other curves    the nearest of the three room planes
##   grained wood    the picture's lines run along the length of the piece (`grain`: "u" or "v", whichever way they are drawn)
## Used when the models are imported (uv_import.gd) and by the scripts that build walls when a room opens. All static.

const CROWN := 0.72      # a round piece's faces nearer level than this are laid flat
const WRAP := 0.12        # a round piece's girth is taken to a whole number of metres, so it meets itself, if that is this near

## The castle's repeating pictures that are worn by UVs and not triplanar.
## picture (the start of its file name): [metres it spans, for grained wood, which way its lines are drawn]
const PICTURES := {
	"a55c3b314c61febb": [1.0, ""], "4aa58dcbfffa5d46": [0.6, ""],      # brass
	"502cf2858abd41e7": [1.2, "u"], "20f1d9a7b8fb6fc4": [1.2, "u"],        # oak and pale wood
	"18a4038f88f275c9": [1.2, "u"], "a3ed6b3d2c8198a8": [1.2, "u"], "07de6052f9c6": [1.2, "u"],
	"8fa5766f0c60a336": [2.0, ""], "b349a899014e77a8": [2.0, ""],      # the towers' stone, the garden's
	"72ad9feec622967b": [1.6, ""], "faf860ba1e3b5a65": [1.4, ""],      # the kitchen's rubble walls
	"paint_timber": [1.2, "v"], "paint_boards": [1.6, "v"], "paint_plaster": [1.6, ""], "paint_weave": [0.5, ""],      # the halls
	"6656a028391c54b0": [2.4, ""], "f5d20d1a80ed65c5": [2.5, ""],      # plaster
	"b02f6321a356807e": [0.6, ""],                                        # tweed
	"c973f5f56cc5": [1.0, ""], "f6e6d7064f6260a5": [0.6, ""],          # iron
	"f5a66e4e52e18dd6": [5.0, ""], "b88f430f35a5": [3.0, ""],          # grass
	"CircleRoom_61.": [1.2, "u"], "CircleRoom_2.": [1.0, "v"], "CircleRoom_55.": [0.5, ""],      # the circle room's wood and cloth
	"LanternBath_21.": [1.4, ""], "LanternBath_14.": [1.1, ""], "LanternBath_4.": [0.5, ""], "LanternBath_23.": [1.0, ""],      # the bath's stone, marble, brass, iron
	"d1fbf0dc1e5f2db2": [2.6, ""],      # the painted stars over the dining hall's alcove
	"25c8869741918add": [1.6, ""], "021e83cd99d93ddf": [1.2, ""],      # gravel, leaves
}

## [metres, grain] of the picture a material wears by its UVs, or [] if it wears none of those above
static func picture(m: Material) -> Array:
	var b := m as BaseMaterial3D
	if b == null or b.albedo_texture == null or b.uv1_triplanar:
		return []
	var file := b.albedo_texture.resource_path.get_file()
	for k in PICTURES:
		if file.begins_with(k):
			return PICTURES[k]
	return []

## Metre UVs turned to suit a material from the web rooms, whose own scale is not by the metre: the material is left alone
## (the rooms' scripts find, share and change them), so the UVs take up its scale.
static func spanning(a: Array, m: BaseMaterial3D, span: float) -> Array:
	var tall: float = float(m.albedo_texture.get_height()) / m.albedo_texture.get_width()
	var by := Vector2(1.0 / (span * m.uv1_scale.x), 1.0 / (span * tall * m.uv1_scale.y))
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		uv[i] *= by
	a[Mesh.ARRAY_TEX_UV] = uv
	return a

## The mesh a script just made, fit for the material it is to wear. Only a material that wears a picture by its UVs needs
## any: then a mesh without UVs gets them by the metre, and so does a box (BoxMesh spreads one picture over its six faces,
## whatever their size). Everything else comes back as it was, so this costs nothing until it is needed.
static func wear(mesh: Mesh, m: Material, at := Vector3.ZERO) -> Mesh:
	var b := m as BaseMaterial3D
	if b == null or b.uv1_triplanar or (b.albedo_texture == null and b.normal_texture == null and b.roughness_texture == null):
		return mesh
	var crate := mesh is BoxMesh
	if not crate and not (mesh is ArrayMesh and mesh.get_surface_count() > 0 and mesh.get_blend_shape_count() == 0
			and mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV == 0 and mesh.surface_get_primitive_type(0) == Mesh.PRIMITIVE_TRIANGLES):
		return mesh
	var how := picture(m)
	var key := "uv_%d" % str(how).hash()      # (a meta name may hold only letters, digits and _)
	if not crate and mesh.has_meta(key):      # (one mesh used many times stays one mesh)
		return mesh.get_meta(key)
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := metres(mesh.surface_get_arrays(s), Transform3D(Basis.IDENTITY, at), how[1] if not how.is_empty() else "")
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, spanning(a, b, how[0]) if not how.is_empty() else a)
		out.surface_set_material(s, mesh.surface_get_material(s))
	if how.is_empty():
		out.set_meta("uv_metres", true)      # (so real_dress.gd and its like know a picture may go on by the metre)
	if crate:
		out.set_meta("box", true)
	else:
		mesh.set_meta(key, out)
	return out

## New surface arrays with metre UVs and tangents. `x` is where the piece stands in its room. Vertices are split only where
## the picture has to turn a corner.
static func metres(a: Array, x := Transform3D.IDENTITY, grain := "") -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix := indices(a)
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var p := PackedVector3Array()
	p.resize(v.size())
	var box := AABB(x * v[0], Vector3.ZERO) if v.size() > 0 else AABB()
	for i in v.size():
		p[i] = x * v[i]
		box = box.expand(p[i])
	var turn := x.basis.inverse().transposed()
	var n := PackedVector3Array()
	n.resize(nn.size())
	for i in nn.size():
		n[i] = (turn * nn[i]).normalized()
	var hoop := _hoop(p, n, box) if grain == "" else 0.0
	var round_r := 0.0 if grain != "" or hoop > 0.0 else _girth(p, n, box)
	var along := Vector3.ZERO
	if grain != "":
		along[box.size.max_axis_index()] = 1.0
	var mid := box.get_center()
	var uv := PackedVector2Array()      # one for each corner of each triangle
	uv.resize(ix.size())
	for t in range(0, ix.size() - 2, 3):
		var q := [p[ix[t]], p[ix[t + 1]], p[ix[t + 2]]]
		var f: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
		if f.length_squared() < 1e-16:
			continue
		f = f.normalized()
		var bent := false
		if not n.is_empty():
			var s: Vector3 = n[ix[t]] + n[ix[t + 1]] + n[ix[t + 2]]
			if f.dot(s) < 0.0:      # (Godot winds its faces the other way)
				f = -f
			bent = minf(n[ix[t]].dot(n[ix[t + 1]]), n[ix[t]].dot(n[ix[t + 2]])) < 0.9995
		if hoop > 0.0:
			for k in 3:
				uv[t + k] = _round_hoop(q[k], (q[0] + q[1] + q[2]) / 3.0, mid, hoop, box.size.y / 2.0)
			continue
		if round_r > 0.0 and absf(f.y) < CROWN:
			var first := 0.0
			for k in 3:
				var d: Vector3 = q[k] - mid
				var flat := Vector2(d.x, d.z)
				var th := atan2(d.x, d.z)
				if flat.length() < 1e-4:      # the very top of a dome takes the middle of its face
					var c: Vector3 = (q[0] + q[1] + q[2]) / 3.0 - mid
					th = atan2(c.x, c.z)
				if k == 0:
					first = th
				else:
					th = first + wrapf(th - first, -PI, PI)
				# the way down a curving side is longer than the drop
				uv[t + k] = Vector2(th * round_r, -(q[k].y - box.position.y) / sqrt(1.0 - f.y * f.y))
			continue
		var u: Vector3
		if grain != "" and absf(f.dot(along)) < 0.9:
			u = (along - f * f.dot(along)).normalized()
		elif bent:
			f = _nearest(f)
			u = Vector3.RIGHT if absf(f.y) > 0.5 else Vector3.UP.cross(f)
		elif absf(f.y) > 0.95:
			u = (Vector3.RIGHT - f * f.x).normalized()
		else:
			u = Vector3.UP.cross(f).normalized()
		var w := f.cross(u)
		if f.y < -0.5 and grain == "":      # a ceiling reads the same way as the floor under it
			w = -w
		for k in 3:
			uv[t + k] = Vector2(q[k].dot(u), -q[k].dot(w)) if grain != "v" else Vector2(q[k].dot(w), q[k].dot(u))
	return _split(a, ix, uv)

# a ring about the upright axis, of round section (a hoop of brass, a rope coil): its middle radius, or 0
static func _hoop(p: PackedVector3Array, n: PackedVector3Array, box: AABB) -> float:
	var r := box.size.y / 2.0
	var big := box.size.x / 2.0 - r
	if n.is_empty() or r <= 0.0 or big < r * 1.5 or absf(box.size.x - box.size.z) > 0.05 * box.size.x + 0.01:
		return 0.0
	var mid := box.get_center()
	for i in p.size():
		var d := Vector2(p[i].x - mid.x, p[i].z - mid.z)
		if absf(Vector2(d.length() - big, p[i].y - mid.y).length() - r) > 0.15 * r:
			return 0.0
	return big

static func _round_hoop(q: Vector3, c: Vector3, mid: Vector3, big: float, r: float) -> Vector2:
	var at := func(v: Vector3) -> Vector2:
		var d := v - mid
		return Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length() - big))
	var a: Vector2 = at.call(q)
	var b: Vector2 = at.call(c)
	return Vector2((b.x + wrapf(a.x - b.x, -PI, PI)) * big, (b.y + wrapf(a.y - b.y, -PI, PI)) * r)

static func _nearest(f: Vector3) -> Vector3:
	var out := Vector3.ZERO
	var k := f.abs().max_axis_index()
	out[k] = signf(f[k])
	return out

## the radius to unroll a piece by, or 0 if it is not round about its own upright axis
static func _girth(p: PackedVector3Array, n: PackedVector3Array, box: AABB) -> float:
	if n.is_empty() or absf(box.size.x - box.size.z) > 0.05 * box.size.x + 0.01:
		return 0.0
	var mid := box.get_center()
	var most := 0.0
	var ways := {}
	for i in p.size():
		var d := Vector2(p[i].x - mid.x, p[i].z - mid.z)
		var side := Vector2(n[i].x, n[i].z)
		if side.length() < 0.15 or d.length() < 1e-3:
			continue
		if absf(d.normalized().dot(side.normalized())) < 0.96:
			return 0.0
		most = maxf(most, d.length())
		ways[roundi(d.angle() * 20.0 / TAU)] = true
	if ways.size() < 6 or most <= 0.0:
		return 0.0
	var whole := roundf(TAU * most)
	return whole / TAU if whole >= 1.0 and absf(whole / (TAU * most) - 1.0) < WRAP else most

static func indices(a: Array) -> PackedInt32Array:
	if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
		return a[Mesh.ARRAY_INDEX]
	return PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))

# the arrays again with a UV for each corner: a vertex is kept once for each different UV it carries
static func _split(a: Array, ix: PackedInt32Array, uv: PackedVector2Array) -> Array:
	var from := PackedInt32Array()
	var laid := PackedVector2Array()
	var seen := {}
	var new_ix := PackedInt32Array()
	new_ix.resize(ix.size())
	for c in ix.size():
		var key := Vector3i(ix[c], roundi(uv[c].x * 2000.0), roundi(uv[c].y * 2000.0))
		if not seen.has(key):
			seen[key] = from.size()
			from.append(ix[c])
			laid.append(uv[c])
		new_ix[c] = seen[key]
	var count: int = a[Mesh.ARRAY_VERTEX].size()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k in [Mesh.ARRAY_INDEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TANGENT]:
			continue
		var each: int = a[k].size() / maxi(1, count)
		if each == 0:
			continue
		var b = a[k].duplicate()
		b.resize(from.size() * each)
		for i in from.size():
			for e in each:
				b[i * each + e] = a[k][from[i] * each + e]
		out[k] = b
	out[Mesh.ARRAY_TEX_UV] = laid
	out[Mesh.ARRAY_INDEX] = new_ix
	return tangents(out)

static func tangents(a: Array) -> Array:
	if a[Mesh.ARRAY_NORMAL] == null:
		return a
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_tangents()
	a[Mesh.ARRAY_TANGENT] = null
	var b := st.commit_to_arrays()
	return b

## A window pane: 0 to 1 across and down both its broad faces, as the window shader (wing_window) reads it. The panes of the
## generated rooms had no UVs at all, so every drop of rain on them was worked out at one single point.
static func pane(mesh: Mesh) -> ArrayMesh:
	var box := mesh.get_aabb()
	var side := 0 if box.size.x >= box.size.z else 2
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var uv := PackedVector2Array()
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			uv.append(Vector2((p[side] - box.position[side]) / maxf(box.size[side], 1e-4), 1.0 - (p.y - box.position.y) / maxf(box.size.y, 1e-4)))
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out

# ---------------------------------------------------------------- measuring
const MOST := 6000        # triangles measured of one surface (evenly picked)

## How a picture of `size` texels lies on a surface: its area in square metres, and over that area the middle stretch (how
## much longer the picture is one way than the other), density (texels to the metre) and the share with no width at all.
static func measure(a: Array, x: Transform3D, size: Vector2) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix := indices(a)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var n := ix.size() / 3
	var step := maxi(1, n / MOST)
	var area := 0.0
	var gone := 0.0
	var ratios := []
	for t in range(0, n, step):
		var i := [ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]]
		var p0 := x * v[i[0]]
		var e1 := x * v[i[1]] - p0
		var e2 := x * v[i[2]] - p0
		var cr := e1.cross(e2)
		var k := cr.length() * 0.5
		if k < 1e-9:
			continue
		area += k
		if size == Vector2.ZERO or uv.is_empty():
			continue
		# the picture's gradient over the face: its two singular values are its density the short way and the long way
		var ax := e1.normalized()
		var ay := cr.normalized().cross(ax)
		var gx := (uv[i[1]] - uv[i[0]]) * size / e1.length()
		var gy := ((uv[i[2]] - uv[i[0]]) * size - gx * e2.dot(ax)) / e2.dot(ay)
		var ss := gx.length_squared() + gy.length_squared()
		var det := absf(gx.x * gy.y - gx.y * gy.x)
		var root := sqrt(maxf(0.0, ss * ss / 4.0 - det * det))
		var hi := sqrt(ss / 2.0 + root)
		var lo := sqrt(maxf(0.0, ss / 2.0 - root))
		if lo < 0.5:
			gone += k
		else:
			ratios.append([hi / lo, sqrt(hi * lo), k])
	var r := {"area": area * step, "tris": n}
	if size != Vector2.ZERO and not uv.is_empty() and area > 0.0:
		r.collapsed = gone / area
		r.stretch = _middle(ratios, 0)
		r.density = _middle(ratios, 1)
	return r

# the value half the area lies under
static func _middle(list: Array, k: int) -> float:
	if list.is_empty():
		return 0.0
	list.sort_custom(func(p, q): return p[k] < q[k])
	var all := 0.0
	for e in list:
		all += e[2]
	var so := 0.0
	for e in list:
		so += e[2]
		if so >= all / 2.0:
			return snappedf(e[k], 0.01)
	return list[-1][k]
