extends RefCounted
## Shared pieces for the hand-dressed stone and joinery that replace the rough exported shapes (fireplace, bookcase,
## arches): photographed PBR materials from model/polish/tex (albedo, normal and roughness, CC0 Poly Haven), and three
## mesh makers: a block with its edges chamfered, a convex prism from a plan outline with a chamfered front (arch stones),
## and a turned piece from a profile (candlesticks, columns, finials). Every face carries flat normals and UVs, so the
## triplanar textures and the room's reflections read on them. All static: fine_arch.gd and hearth_dress.gd use it.

const TEX := "res://model/polish/tex/%s/%s.jpg"
static var _mats := {}

## A photographed material: `key` a folder of model/polish/tex, `tint` multiplies the photograph, one picture every
## `metres`. Object-space triplanar, so a piece can be moved (a glimpse through an arch) without its grain swimming.
static func pbr(key: String, tint := Color.WHITE, metres := 1.0, normal := 0.9, metal := 0.0, rough := 1.0) -> StandardMaterial3D:
	var k := "%s|%s|%.3f|%.2f|%.2f|%.2f" % [key, tint.to_html(), metres, normal, metal, rough]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	var a := TEX % [key, "albedo"]
	if ResourceLoader.exists(a):
		m.albedo_texture = load(a)
		m.normal_enabled = true
		m.normal_texture = load(TEX % [key, "normal"])
		m.normal_scale = normal
		m.roughness_texture = load(TEX % [key, "rough"])
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		if load("res://scripts/real_surface.gd").sets().get(key, {}).get("orm", false):
			m.ao_enabled = true
			m.ao_texture = m.roughness_texture
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.ao_light_affect = 0.25
	m.roughness = rough
	m.metallic = metal
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_triplanar_sharpness = 6.0
	m.uv1_scale = Vector3.ONE / metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[k] = m
	return m

## a flat-coloured material, for small things (wax, glass, paint) that no photograph would show
static func flat(c: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var k := "flat|%s|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, glow]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_mats[k] = m
	return m

## a polygon face (convex, in order) with one flat normal turned away from `inside`, and planar UVs across it
static func _face(st: SurfaceTool, pts: Array, inside: Vector3) -> void:
	if pts.size() < 3:
		return
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0])
	if n.length_squared() < 1e-14:
		n = (pts[2] - pts[1]).cross(pts[3 % pts.size()] - pts[1])
	n = n.normalized()
	var mid := Vector3.ZERO
	for p in pts:
		mid += p
	mid /= pts.size()
	var flip := n.dot(mid - inside) < 0.0
	if flip:
		n = -n
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var order := pts.duplicate()
	if not flip:      # Godot's front faces wind clockwise
		order.reverse()
	for i in range(1, order.size() - 1):
		for p in [order[0], order[i], order[i + 1]]:
			st.set_normal(n)
			st.set_uv(Vector2(p.dot(u), p.dot(v)))
			st.add_vertex(p)

static func _done(st: SurfaceTool) -> ArrayMesh:
	st.generate_tangents()
	return st.commit()

## a block `size` centred on the origin, every edge cut back by `bevel` (a 45 degree chamfer that catches the light)
static func block(size: Vector3, bevel := 0.01) -> ArrayMesh:
	var h := size / 2.0
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.45)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3.ZERO
	for ax in 3:
		for s in [-1.0, 1.0]:
			var f := []
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[ax] = s * h[ax]
				p[(ax + 1) % 3] = q[0] * (h[(ax + 1) % 3] - b)
				p[(ax + 2) % 3] = q[1] * (h[(ax + 2) % 3] - b)
				f.append(p)
			_face(st, f, c)
	if b < 0.0002:      # a sharp block: the six faces are all
		return _done(st)
	# the twelve chamfers: along axis ax, at the corner (sa, sb) of the other two
	for ax in 3:
		var a1 := (ax + 1) % 3
		var a2 := (ax + 2) % 3
		for sa in [-1.0, 1.0]:
			for sb in [-1.0, 1.0]:
				var f := []
				for k in [[-1.0, 0], [1.0, 0], [1.0, 1], [-1.0, 1]]:
					var p := Vector3.ZERO
					p[ax] = k[0] * (h[ax] - b)
					p[a1] = sa * (h[a1] if k[1] == 0 else h[a1] - b)
					p[a2] = sb * (h[a2] - b if k[1] == 0 else h[a2])
					f.append(p)
				_face(st, f, c)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_face(st, [Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)), Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)),
					Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z)], c)
	return _done(st)

## a prism through z from `z0` to `z1` over the convex outline `o` (x, y), its front (z1) edge chamfered by `bevel`
static func prism(o: PackedVector2Array, z0: float, z1: float, bevel := 0.012) -> ArrayMesh:
	var mid := Vector2.ZERO
	for p in o:
		mid += p
	mid /= o.size()
	var inset := PackedVector2Array()
	for p in o:
		var d := mid - p
		inset.append(p + d.normalized() * minf(bevel * 1.41, d.length() * 0.4))
	var zb := z1 - bevel
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(mid.x, mid.y, (z0 + z1) / 2.0)
	var n := o.size()
	var front := []
	var back := []
	for i in n:
		front.append(Vector3(inset[i].x, inset[i].y, z1))
		back.append(Vector3(o[i].x, o[i].y, z0))
	_face(st, front, c)
	_face(st, back, c)
	for i in n:
		var j := (i + 1) % n
		_face(st, [Vector3(o[i].x, o[i].y, z0), Vector3(o[j].x, o[j].y, z0), Vector3(o[j].x, o[j].y, zb), Vector3(o[i].x, o[i].y, zb)], c)
		_face(st, [Vector3(o[i].x, o[i].y, zb), Vector3(o[j].x, o[j].y, zb), Vector3(inset[j].x, inset[j].y, z1), Vector3(inset[i].x, inset[i].y, z1)], c)
	return _done(st)

## a turned piece: `profile` of (radius, height) from the bottom up, spun round y in `sides`; smooth round, flat ends
static func lathe(profile: PackedVector2Array, sides := 20) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	var total := 0.0
	for i in profile.size():
		if i > 0:
			total += profile[i].distance_to(profile[i - 1])
		rings.append(total)
	for i in profile.size() - 1:
		var p0 := profile[i]
		var p1 := profile[i + 1]
		var slope := Vector2(p1.y - p0.y, -(p1.x - p0.x)).normalized()      # outward in (r, y)
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var quad := [[a0, p0, rings[i]], [a1, p0, rings[i]], [a1, p1, rings[i + 1]], [a0, p1, rings[i + 1]]]
			var vs := []
			for q in quad:
				var dir := Vector3(cos(q[0]), 0, sin(q[0]))
				vs.append([dir * q[1].x + Vector3(0, q[1].y, 0), (dir * slope.x + Vector3(0, slope.y, 0)).normalized(), Vector2(q[0] / TAU * 3.0, q[2] * 4.0)])
			for t in [0, 1, 2, 0, 2, 3]:
				st.set_normal(vs[t][1])
				st.set_uv(vs[t][2])
				st.add_vertex(vs[t][0])
	for e in [[0, -1.0], [profile.size() - 1, 1.0]]:      # the flat ends, where the profile does not close itself
		var p: Vector2 = profile[e[0]]
		if p.x < 0.0005:
			continue
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var tri := [Vector3(0, p.y, 0), Vector3(cos(a0) * p.x, p.y, sin(a0) * p.x), Vector3(cos(a1) * p.x, p.y, sin(a1) * p.x)]
			if e[1] < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v in tri:
				st.set_normal(Vector3(0, e[1], 0))
				st.set_uv(Vector2(v.x, v.z) * 4.0)
				st.add_vertex(v)
	return _done(st)

## a mesh instance of `mesh` in `m`, under `parent` at `at` (turned `yaw` about y); casts shadows, named `nm`
static func put(parent: Node3D, mesh: Mesh, m: Material, at: Vector3, nm := "", yaw := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = at
	i.rotation.y = yaw
	if nm != "":
		i.name = nm
	parent.add_child(i)
	return i
