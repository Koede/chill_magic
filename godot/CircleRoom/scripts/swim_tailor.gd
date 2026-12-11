class_name SwimTailor
extends RefCounted
## Cuts real swimwear to a body. A garment is not a texture or a see-through trick: it is its own skinned mesh, made like this.
##  1. The body's skin surface is read and, for each vertex, worked out where it stands in the pose the suit is cut in
##     (standing, arms out), by skinning on the CPU.
##  2. Triangles near the pattern are subdivided twice with Phong tessellation, so the cloth is smooth and its edges are
##     cut at about half a centimetre, not at the body mesh's two.
##  3. The pattern (a signed distance in metres: positive is cloth) clips every triangle exactly along its edge.
##  4. The cloth is lifted off the skin by its thickness along the normal (an elastic band is thicker), given its own UVs
##     (a cylinder round the torso, in metres, so a tile is the same size everywhere), and the distance to its own edge.
##  5. Every cut edge gets a rolled binding: a real tube of cloth run along it, with its own UVs, trim colour and rib.
##  6. Bone indices and weights are blended from the body, so the suit moves with her through every pose.
## The mesh has three surfaces: 0 the cloth, 1 the bindings, 2 hardware (a small ring), each with its own material.

const PHONG := 0.7

class Soup:
	var pos := PackedVector3Array()      # mesh-local (bind) position
	var nor := PackedVector3Array()
	var rp := PackedVector3Array()       # position in the pose the cloth is cut in
	var rn := PackedVector3Array()
	var arm := PackedFloat32Array()
	var bones := PackedInt32Array()
	var wts := PackedFloat32Array()
	var per := 4
	var tris := PackedInt32Array()
	var f := PackedFloat32Array()

	func push(p: Vector3, n: Vector3, q: Vector3, qn: Vector3, a: float, b: PackedInt32Array, w: PackedFloat32Array) -> int:
		pos.append(p)
		nor.append(n)
		rp.append(q)
		rn.append(qn)
		arm.append(a)
		for k in per:
			bones.append(b[k])
			wts.append(w[k])
		return pos.size() - 1

	func skin_i(i: int) -> Array:
		return [bones.slice(i * per, i * per + per), wts.slice(i * per, i * per + per)]

	# a vertex t of the way from i to j; with curve > 0 it is pulled onto the surface the normals describe (Phong tessellation)
	func blend(i: int, j: int, t: float, curve := 0.0) -> int:
		var p := pos[i].lerp(pos[j], t)
		var n := nor[i].lerp(nor[j], t).normalized()
		var q := rp[i].lerp(rp[j], t)
		var qn := rn[i].lerp(rn[j], t).normalized()
		if curve > 0.0:
			var pi_ := p - nor[i] * (p - pos[i]).dot(nor[i])
			var pj_ := p - nor[j] * (p - pos[j]).dot(nor[j])
			p += (pi_.lerp(pj_, t) - p) * curve
			var qi := q - rn[i] * (q - rp[i]).dot(rn[i])
			var qj := q - rn[j] * (q - rp[j]).dot(rn[j])
			q += (qi.lerp(qj, t) - q) * curve
		var acc := {}
		for k in per:
			var bi := bones[i * per + k]
			var bj := bones[j * per + k]
			acc[bi] = acc.get(bi, 0.0) + wts[i * per + k] * (1.0 - t)
			acc[bj] = acc.get(bj, 0.0) + wts[j * per + k] * t
		var keys := acc.keys()
		keys.sort_custom(func(a, b): return acc[a] > acc[b])
		var b := PackedInt32Array()
		var w := PackedFloat32Array()
		var sum := 0.0
		for k in per:
			if k < keys.size():
				b.append(keys[k])
				w.append(acc[keys[k]])
				sum += acc[keys[k]]
			else:
				b.append(0)
				w.append(0.0)
		for k in per:
			w[k] = w[k] / maxf(sum, 1e-6)
		return push(p, n, q, qn, lerpf(arm[i], arm[j], t), b, w)

	func values(fn: Callable) -> void:
		f.resize(pos.size())
		for i in pos.size():
			f[i] = fn.call(rp[i], arm[i])

	func subdivide(curve: float) -> void:
		var edges := {}
		var out := PackedInt32Array()
		var mid := func(a: int, b: int) -> int:
			var key := mini(a, b) * 1000003 + maxi(a, b)
			if not edges.has(key):
				edges[key] = blend(mini(a, b), maxi(a, b), 0.5, curve)
			return edges[key]
		for t in tris.size() / 3:
			var a := tris[t * 3]
			var b := tris[t * 3 + 1]
			var c := tris[t * 3 + 2]
			var ab: int = mid.call(a, b)
			var bc: int = mid.call(b, c)
			var ca: int = mid.call(c, a)
			out.append_array(PackedInt32Array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca]))
		tris = out

	func prune(fn: Callable, margin: float) -> void:
		values(fn)
		var out := PackedInt32Array()
		for t in tris.size() / 3:
			var a := tris[t * 3]
			var b := tris[t * 3 + 1]
			var c := tris[t * 3 + 2]
			if maxf(f[a], maxf(f[b], f[c])) > -margin:
				out.append_array(PackedInt32Array([a, b, c]))
		tris = out

	# keeps what is cloth (f > 0) and cuts every triangle exactly where the pattern says: new vertices lie on f = 0
	func clip() -> void:
		var cache := {}
		var out := PackedInt32Array()
		var eps := 1e-5
		for t in tris.size() / 3:
			var v := [tris[t * 3], tris[t * 3 + 1], tris[t * 3 + 2]]
			var poly := []
			for e in 3:
				var a: int = v[e]
				var b: int = v[(e + 1) % 3]
				var ga := f[a] - eps
				var gb := f[b] - eps
				if ga > 0.0:
					poly.append(a)
				if (ga > 0.0) != (gb > 0.0):
					var lo := mini(a, b)
					var hi := maxi(a, b)
					var key := lo * 1000003 + hi
					if not cache.has(key):
						var glo := f[lo] - eps
						var ghi := f[hi] - eps
						var nv := blend(lo, hi, glo / (glo - ghi))
						f.append(0.0)
						cache[key] = nv
					poly.append(cache[key])
			for k in range(1, poly.size() - 1):
				out.append_array(PackedInt32Array([poly[0], poly[k], poly[k + 1]]))
		tris = out

# ---------------------------------------------------------------------------------------------------------------------

## Where the body's landmarks are in the pose it is cut in, from its skeleton (VRoid names).
static func landmarks(skel: Skeleton3D) -> Dictionary:
	var g := func(n: String) -> Vector3:
		var i := skel.find_bone(n)
		return skel.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO
	var L := {
		"hips": g.call("J_Bip_C_Hips").y, "spine": g.call("J_Bip_C_Spine").y, "chest": g.call("J_Bip_C_Chest").y,
		"upper": g.call("J_Bip_C_UpperChest").y, "neck": g.call("J_Bip_C_Neck").y,
		"leg": (g.call("J_Bip_L_UpperLeg").y + g.call("J_Bip_R_UpperLeg").y) * 0.5,
		"shoulder": g.call("J_Bip_L_Shoulder").y,
	}
	L["k"] = (L.neck - L.hips) / 0.406        # Elenwe is 1: every length of the patterns scales with it
	return L

## Skin positions of a mesh surface in the skeleton's current pose.
static func _posed(mi: MeshInstance3D, skel: Skeleton3D, v: PackedVector3Array, n: PackedVector3Array, bones: PackedInt32Array, wts: PackedFloat32Array, per: int) -> Array:
	var xf := []
	for i in mi.skin.get_bind_count():
		var nm := String(mi.skin.get_bind_name(i))
		var bone := skel.find_bone(nm) if nm != "" else mi.skin.get_bind_bone(i)
		xf.append(skel.get_bone_global_pose(bone) * mi.skin.get_bind_pose(i))
	var pp := PackedVector3Array()
	var pn := PackedVector3Array()
	pp.resize(v.size())
	pn.resize(v.size())
	for i in v.size():
		var p := Vector3.ZERO
		var q := Vector3.ZERO
		for k in per:
			var w := wts[i * per + k]
			if w <= 0.0:
				continue
			var m: Transform3D = xf[bones[i * per + k]]
			p += (m * v[i]) * w
			q += (m.basis * n[i]) * w
		pp[i] = p
		pn[i] = q.normalized()
	return [pp, pn]

## Builds the garment. make: Callable(landmarks) -> a pattern (see swim_patterns.gd: cut, band, rings); opts: thickness,
## pipe (radius of the binding), scale (world size of one mesh unit), all in metres.
static func tailor(mi: MeshInstance3D, surface: int, make: Callable, opts := {}, pose := {}) -> ArrayMesh:
	var skel: Skeleton3D = mi.get_node(mi.skeleton)
	var kept := {}
	for nm in pose:
		var i := skel.find_bone(nm)
		if i >= 0:
			kept[i] = skel.get_bone_pose_rotation(i)
			skel.set_bone_pose_rotation(i, pose[nm])
	var a := mi.mesh.surface_get_arrays(surface)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var wts: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var posed := _posed(mi, skel, v, n, bones, wts, per)
	var spec: Dictionary = make.call(landmarks(skel))
	spec.merge(opts)
	for i in kept:
		skel.set_bone_pose_rotation(i, kept[i])
	var limb := RegEx.create_from_string("UpperArm|LowerArm|Hand|Thumb|Index|Middle|Ring|Little")
	var armb := {}
	for i in mi.skin.get_bind_count():
		var nm := String(mi.skin.get_bind_name(i))
		if nm == "":
			nm = skel.get_bone_name(mi.skin.get_bind_bone(i))
		armb[i] = limb.search(nm) != null
	# one vertex per position (the body repeats them along UV seams)
	var s := Soup.new()
	s.per = per
	var weld := {}
	var remap := PackedInt32Array()
	remap.resize(v.size())
	for i in v.size():
		var key := Vector3i((v[i] * 20000.0).round())
		if weld.has(key):
			remap[i] = weld[key]
			continue
		var arm := 0.0
		for k in per:
			if armb.get(bones[i * per + k], false):
				arm += wts[i * per + k]
		weld[key] = s.push(v[i], n[i], posed[0][i], posed[1][i], arm, bones.slice(i * per, i * per + per), wts.slice(i * per, i * per + per))
		remap[i] = weld[key]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var cut: Callable = spec.cut
	s.values(cut)
	for t in idx.size() / 3:
		var x := remap[idx[t * 3]]
		var y := remap[idx[t * 3 + 1]]
		var z := remap[idx[t * 3 + 2]]
		if x == y or y == z or x == z:
			continue
		if maxf(s.f[x], maxf(s.f[y], s.f[z])) > -0.045:
			s.tris.append_array(PackedInt32Array([x, y, z]))
	s.subdivide(PHONG)
	s.prune(cut, 0.03)
	s.subdivide(PHONG)
	s.prune(cut, 0.012)
	s.clip()
	return _assemble(s, spec)

static func _assemble(s: Soup, spec: Dictionary) -> ArrayMesh:
	# the cloth is lifted along the normal; the body's own normals change a little from one corner to the next, which
	# would make an edge wander, so the lift follows normals smoothed over the neighbouring corners
	for pass_ in 3:
		var acc := PackedVector3Array()
		acc.resize(s.nor.size())
		for t in s.tris.size() / 3:
			var a := s.tris[t * 3]
			var b := s.tris[t * 3 + 1]
			var c := s.tris[t * 3 + 2]
			acc[a] += s.nor[b] + s.nor[c]
			acc[b] += s.nor[a] + s.nor[c]
			acc[c] += s.nor[a] + s.nor[b]
		for i in s.nor.size():
			if acc[i] != Vector3.ZERO:
				s.nor[i] = (s.nor[i] * 2.0 + acc[i] * 0.5).normalized()
	var scale: float = spec.get("scale", 1.0)
	var thick: float = spec.get("thickness", 0.0028) / scale
	var band: Callable = spec.band
	var pipe_r: float = spec.get("pipe", 0.0026) / scale
	var tile: float = spec.get("tile", 0.075)
	var rm := 0.10      # the cylinder the UVs are drawn on: u is arc length in metres at this radius
	# cloth: only the vertices the triangles use, lifted off the skin, with UVs that do not tear at the back seam
	var tri_theta := func(i: int) -> float:
		var q := s.rp[i]
		return atan2(q.x, -q.z)
	var out := {"p": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "r": PackedFloat32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}
	var map := {}
	var copy := func(i: int, shift: float) -> int:
		var key := i * 3 + int(shift / TAU + 1.0)
		if map.has(key):
			return map[key]
		var q := s.rp[i]
		var bd: float = band.call(q)
		var t := thick * (1.0 + 0.5 * bd)
		out.p.append(s.pos[i] + s.nor[i] * t)
		out.n.append(s.nor[i])
		var th: float = tri_theta.call(i) + shift
		out.uv.append(Vector2(th * rm / tile, -q.y / tile))
		out.c.append(Color(bd, clampf(maxf(s.f[i], 0.0) / 0.02, 0.0, 1.0), 0.0, 1.0))
		out.r.append_array(PackedFloat32Array([q.x, q.y, q.z, 0.0]))
		out.b.append_array(s.bones.slice(i * s.per, i * s.per + s.per))
		out.w.append_array(s.wts.slice(i * s.per, i * s.per + s.per))
		map[key] = out.p.size() - 1
		return map[key]
	for t in s.tris.size() / 3:
		var tri := [s.tris[t * 3], s.tris[t * 3 + 1], s.tris[t * 3 + 2]]
		var th := [tri_theta.call(tri[0]), tri_theta.call(tri[1]), tri_theta.call(tri[2])]
		var spread: float = maxf(th[0], maxf(th[1], th[2])) - minf(th[0], minf(th[1], th[2]))
		for k in 3:
			out.i.append(copy.call(tri[k], TAU if (spread > PI and th[k] < 0.0) else 0.0))
	var mesh := ArrayMesh.new()
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if s.per == 8:
		flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var surf := func(d: Dictionary) -> void:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = d.p
		arr[Mesh.ARRAY_NORMAL] = d.n
		arr[Mesh.ARRAY_TEX_UV] = d.uv
		arr[Mesh.ARRAY_TANGENT] = _tangents(d)
		arr[Mesh.ARRAY_COLOR] = d.c
		arr[Mesh.ARRAY_CUSTOM0] = d.r
		arr[Mesh.ARRAY_BONES] = d.b
		arr[Mesh.ARRAY_WEIGHTS] = d.w
		arr[Mesh.ARRAY_INDEX] = d.i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
	if out.p.is_empty() or out.i.is_empty():
		return mesh       # nothing of the cloth survived the cut: no bindings or hardware to hang on it either
	surf.call(out)
	# bindings: a rolled tube along every cut edge
	var tube := {"p": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "r": PackedFloat32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}
	for loop in _loops(s):
		_tube(s, loop, tube, thick, pipe_r)
	if tube.p.size() > 0:
		surf.call(tube)
	# hardware
	if spec.has("rings"):
		var hw := {"p": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "r": PackedFloat32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array(), "i": PackedInt32Array()}
		for r in spec.rings:
			_ring(s, r, hw, thick, scale)
		surf.call(hw)
	return mesh

# Per-vertex tangents for the normal maps, built from the UVs. Godot's normal maps are +Y up (green points to the top of
# the image, against v), and it takes the binormal as cross(normal, tangent) * w, so w is chosen to make that line up.
static func _tangents(d: Dictionary) -> PackedFloat32Array:
	var n: int = d.p.size()
	var tu := PackedVector3Array()
	var tv := PackedVector3Array()
	tu.resize(n)
	tv.resize(n)
	for t in d.i.size() / 3:
		var i0: int = d.i[t * 3]
		var i1: int = d.i[t * 3 + 1]
		var i2: int = d.i[t * 3 + 2]
		var e1: Vector3 = d.p[i1] - d.p[i0]
		var e2: Vector3 = d.p[i2] - d.p[i0]
		var a: Vector2 = d.uv[i1] - d.uv[i0]
		var b: Vector2 = d.uv[i2] - d.uv[i0]
		var det := a.x * b.y - b.x * a.y
		if absf(det) < 1e-12:
			continue
		var r := 1.0 / det
		var du := (e1 * b.y - e2 * a.y) * r
		var dv := (e2 * a.x - e1 * b.x) * r
		for i in [i0, i1, i2]:
			tu[i] += du
			tv[i] += dv
	var out := PackedFloat32Array()
	out.resize(n * 4)
	for i in n:
		var nn: Vector3 = d.n[i]
		var t := tu[i] - nn * nn.dot(tu[i])
		t = t.normalized() if t.length_squared() > 1e-18 else nn.cross(Vector3.UP).normalized()
		var w := -1.0 if nn.cross(t).dot(tv[i]) > 0.0 else 1.0
		out[i * 4] = t.x
		out[i * 4 + 1] = t.y
		out[i * 4 + 2] = t.z
		out[i * 4 + 3] = w
	return out

# the closed (or open) chains of edges that have a triangle on one side only
static func _loops(s: Soup) -> Array:
	var have := {}
	for t in s.tris.size() / 3:
		for e in 3:
			have[s.tris[t * 3 + e] * 1000003 + s.tris[t * 3 + (e + 1) % 3]] = true
	var next := {}
	for key in have:
		var a: int = key / 1000003
		var b: int = key % 1000003
		if not have.has(b * 1000003 + a):
			next[a] = b
	var loops := []
	var seen := {}
	var starts := next.keys()
	# open chains start where nothing leads in
	var into := {}
	for a in next:
		into[next[a]] = true
	for a in starts:
		if seen.has(a) or into.has(a):
			continue
		var chain := [a]
		seen[a] = true
		var c: int = next[a]
		while next.has(c) and not seen.has(c):
			chain.append(c)
			seen[c] = true
			c = next[c]
		chain.append(c)
		loops.append({"v": chain, "closed": false})
	for a in starts:
		if seen.has(a):
			continue
		var chain := [a]
		seen[a] = true
		var c: int = next[a]
		while c != a and next.has(c) and not seen.has(c):
			chain.append(c)
			seen[c] = true
			c = next[c]
		loops.append({"v": chain, "closed": true})
	return loops

static func _tube(s: Soup, loop: Dictionary, o: Dictionary, thick: float, r: float) -> void:
	var ids: Array = loop.v
	var m := ids.size()
	if m < 3:
		return
	var closed: bool = loop.closed
	# smooth the run of the centre line a little: cut edges follow the triangles' corners
	var c := []
	for i in m:
		c.append(s.pos[ids[i]] + s.nor[ids[i]] * thick * 0.5)
	for pass_ in 3:
		var d := []
		for i in m:
			var a: Vector3 = c[(i - 1 + m) % m] if (closed or i > 0) else c[i]
			var b: Vector3 = c[(i + 1) % m] if (closed or i < m - 1) else c[i]
			d.append(c[i] * 0.5 + (a + b) * 0.25)
		c = d
	var sides := 8
	var base: int = o.p.size()
	var arc := 0.0
	for i in m:
		var a: Vector3 = c[(i - 1 + m) % m] if (closed or i > 0) else c[i]
		var b: Vector3 = c[(i + 1) % m] if (closed or i < m - 1) else c[i]
		var tg := (b - a).normalized()
		var nn: Vector3 = s.nor[ids[i]]
		var sd := tg.cross(nn).normalized()
		var up := sd.cross(tg).normalized()
		if i > 0:
			arc += (c[i] - c[i - 1]).length()
		for k in sides + 1:
			var ph := TAU * k / sides
			var dir := up * cos(ph) + sd * sin(ph)
			o.p.append(c[i] + dir * r)
			o.n.append(dir)
			o.uv.append(Vector2(float(k) / sides * 1.0, arc / 0.04 * 4.0))
			o.c.append(Color(0, 0, 0, 1))
			o.r.append_array(PackedFloat32Array([s.rp[ids[i]].x, s.rp[ids[i]].y, s.rp[ids[i]].z, 1.0]))
			o.b.append_array(s.bones.slice(ids[i] * s.per, ids[i] * s.per + s.per))
			o.w.append_array(s.wts.slice(ids[i] * s.per, ids[i] * s.per + s.per))
	var rows := m if closed else m - 1
	for i in rows:
		var i2 := (i + 1) % m
		for k in sides:
			var a := base + i * (sides + 1) + k
			var b := base + i2 * (sides + 1) + k
			o.i.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	if closed:
		return
	# open chains are capped with a flat disc at either end
	for end: int in [0, m - 1]:
		var cen: int = o.p.size()
		o.p.append(c[end])
		o.n.append(Vector3.UP)
		o.uv.append(Vector2.ZERO)
		o.c.append(Color(0, 0, 0, 1))
		o.r.append_array(PackedFloat32Array([0, 0, 0, 1.0]))
		o.b.append_array(s.bones.slice(ids[end] * s.per, ids[end] * s.per + s.per))
		o.w.append_array(s.wts.slice(ids[end] * s.per, ids[end] * s.per + s.per))
		for k in sides:
			var a: int = base + end * (sides + 1) + k
			o.i.append_array(PackedInt32Array([cen, a, a + 1]) if end == 0 else PackedInt32Array([cen, a + 1, a]))

# a small ring (a torus) standing off the cloth at a point of the pattern, skinned like the cloth beside it
static func _ring(s: Soup, spec: Dictionary, o: Dictionary, thick: float, scale: float) -> void:
	var best := 0
	var bd := 1e9
	for i in s.pos.size():
		if s.f[i] < 0.002:
			continue
		var d := s.rp[i].distance_squared_to(spec.at)
		if d < bd:
			bd = d
			best = i
	var nn: Vector3 = s.nor[best]
	var tg := nn.cross(Vector3.UP).normalized()
	var up := tg.cross(nn).normalized()
	var centre: Vector3 = s.pos[best] + nn * (thick + spec.get("lift", 0.0045) / scale)
	var R: float = spec.get("radius", 0.0085) / scale
	var rr: float = spec.get("wire", 0.0013) / scale
	var base: int = o.p.size()
	var ns := 24
	var ms := 8
	for i in ns + 1:
		var u := TAU * i / ns
		var ring_dir := up * cos(u) + tg * sin(u)
		for k in ms + 1:
			var v := TAU * k / ms
			var dir := ring_dir * cos(v) + nn * sin(v)
			o.p.append(centre + ring_dir * R + dir * rr)
			o.n.append(dir)
			o.uv.append(Vector2(float(i) / ns, float(k) / ms))
			o.c.append(Color(0, 0, 0, 1))
			o.r.append_array(PackedFloat32Array([0, 0, 0, 2.0]))
			o.b.append_array(s.bones.slice(best * s.per, best * s.per + s.per))
			o.w.append_array(s.wts.slice(best * s.per, best * s.per + s.per))
	for i in ns:
		for k in ms:
			var a := base + i * (ms + 1) + k
			var b := base + (i + 1) * (ms + 1) + k
			o.i.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
