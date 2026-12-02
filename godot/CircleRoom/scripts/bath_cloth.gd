class_name BathCloth
extends RefCounted
## Towels for the bath. A recorded towel is one thin sheet: here it gets a back face a few millimetres behind it, a
## rolled rim along its free edge so it never shows as a knife-edge, and the terry look (shaders/terry.gdshader) with
## a border stripe across each end. The baked towels and the settee throw in the room keep their shape and take the
## same terry. Colours are the web bath's sage and rose.

const SAGE := Color(0.56, 0.69, 0.58)
const CREAM := Color(0.95, 0.93, 0.88)
const ROSE := Color(0.93, 0.78, 0.74)

static func terry(colour: Color, stripe: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terry.gdshader")
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("stripe", stripe)
	return m

## Plain linen (your wraps and sashes): flat stylised colour, darker and glossier under the water.
static func linen(colour: Color) -> ShaderMaterial:
	var m := terry(colour, colour)
	m.set_shader_parameter("bands", false)
	m.set_shader_parameter("tiles", 12.0)
	return m

## A sheet given as a mesh (an open sleeve of towel, say): thick, with rolled rims, from its own surface.
static func thick_from(mesh: Mesh, depth := 0.008) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: Array = Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else range(v.size())
	# vertices that sit on top of each other (a seam) are welded first, or every seam would count as a free edge
	var weld := {}
	var same := PackedInt32Array()
	var out := PackedVector3Array()
	for p in v:
		var key := Vector3i((p * 2000.0).round())
		if not weld.has(key):
			weld[key] = out.size()
			out.append(p)
		same.append(weld[key])
	var idx := []
	for j in range(0, index.size(), 3):
		# glTF winds the same way as Godot here: swap back so thick() can swap again
		idx.append_array([same[index[j]], same[index[j + 2]], same[index[j + 1]]])
	return thick(out, idx, sheet_info(out, idx), depth)

## For each vertex of a sheet, how far it lies from the sheet's free edge (along its own surface) and where it lies
## between the two ends, worked out once from the towel's first shape.
static func sheet_info(verts: PackedVector3Array, index: Array) -> Dictionary:
	var uses := {}
	var next := {}
	for t in range(0, index.size(), 3):
		for k in 3:
			var a: int = index[t + k]
			var c: int = index[t + (k + 1) % 3]
			var key := Vector2i(mini(a, c), maxi(a, c))
			uses[key] = uses.get(key, 0) + 1
			next.get_or_add(a, []).append(c)
			next.get_or_add(c, []).append(a)
	var rim := []
	var dist := PackedFloat32Array()
	dist.resize(verts.size())
	dist.fill(1e9)
	var queue := []
	for key in uses:
		if uses[key] == 1:
			rim.append(key)
			for v in [key.x, key.y]:
				if dist[v] > 0.0:
					dist[v] = 0.0
					queue.append(v)
	# grow inward along the mesh (a few passes of relaxation are plenty for a towel)
	for pass_ in 40:
		var changed := false
		for v in next:
			for n in next[v]:
				var d: float = dist[n] + verts[v].distance_to(verts[n])
				if d < dist[v] - 0.0001:
					dist[v] = d
					changed = true
		if not changed:
			break
	# the long way across the towel, for the stripes
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	var axis := box.get_longest_axis_index()
	var along := PackedFloat32Array()
	along.resize(verts.size())
	for i in verts.size():
		along[i] = (verts[i][axis] - box.position[axis]) / maxf(box.size[axis], 0.001)
	return {"rim": rim, "dist": dist, "along": along}

## The towel as a thick sheet: front, back a few millimetres behind, and a rounded band joining them all round the rim.
static func thick(verts: PackedVector3Array, index: Array, info: Dictionary, depth := 0.007) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in verts:
		st.add_vertex(p)
	for j in range(0, index.size(), 3):
		st.add_index(index[j])
		st.add_index(index[j + 2])
		st.add_index(index[j + 1])
	st.generate_normals()
	var front := st.commit_to_arrays()
	var normals: PackedVector3Array = front[Mesh.ARRAY_NORMAL]
	var n := verts.size()
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	# front and back
	for side in 2:
		for i in n:
			pos.append(verts[i] - normals[i] * depth * side)
			nor.append(normals[i] * (1.0 - 2.0 * side))
			uv2.append(Vector2(info.dist[i] + depth * 0.5, info.along[i]))
	for j in range(0, index.size(), 3):
		idx.append_array([index[j], index[j + 2], index[j + 1]])
		idx.append_array([n + index[j], n + index[j + 1], n + index[j + 2]])
	# the rolled rim: three steps round a half circle from the front to the back
	for key in info.rim:
		var ring := []
		for v in [key.x, key.y]:
			var col := []
			for s in 5:
				var a := PI * s / 4.0
				var mid: Vector3 = verts[v] - normals[v] * depth * 0.5
				col.append(pos.size())
				pos.append(mid + normals[v] * depth * 0.5 * cos(a))
				nor.append(normals[v] * cos(a))
				uv2.append(Vector2(0.0, info.along[v]))
			ring.append(col)
		for s in 4:
			idx.append_array([ring[0][s], ring[1][s], ring[1][s + 1], ring[0][s], ring[1][s + 1], ring[0][s + 1]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## A folded towel to carry or leave on the rim (the plain wash has no recording to give it one): two layers, rolled ends.
static func folded(size := Vector3(0.5, 0.05, 0.22)) -> ArrayMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x, size.z)
	plane.subdivide_width = 10
	plane.subdivide_depth = 4
	var a := plane.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i].y = size.y * 0.5 + 0.004 * sin(v[i].x * 40.0)          # a soft ripple across the top fold
	var index: Array = Array(a[Mesh.ARRAY_INDEX])
	var swapped := []
	for j in range(0, index.size(), 3):
		swapped.append_array([index[j], index[j + 2], index[j + 1]])
	var info := sheet_info(v, swapped)
	return thick(v, swapped, info, size.y)

## The room's own towels and throw: the towel look in place of their photo texture, and the slab's edges read as rolled.
static func dress_room(room: Node3D) -> int:
	var count := 0
	var looks := {"curly_teddy_natural": [CREAM, SAGE], "wool_boucle": [Color(0.86, 0.8, 0.72), Color(0.66, 0.42, 0.4)]}
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			# the web exporter's own name for the material ("curly_teddy_natural"), which the import keeps with it as its
			# extras; Godot's own names are only material_<n>. Never read from the .glb file: an export carries no such file (FWI-271)
			var extras = m.get_meta("extras", {})
			var found := str(extras.get("name", "")) if extras is Dictionary else ""
			if not looks.has(found):
				continue
			var tint: Color = (m as BaseMaterial3D).albedo_color if m is BaseMaterial3D else Color.WHITE
			var look: Array = looks[found]
			var t := terry(look[0] * Color(tint.r, tint.g, tint.b) if found == "curly_teddy_natural" else look[0], look[1])
			var box := mi.mesh.get_aabb()
			t.set_shader_parameter("from_box", true)
			t.set_shader_parameter("box_lo", box.position)
			t.set_shader_parameter("box_hi", box.end)
			t.set_shader_parameter("tiles", 9.0)
			mi.set_surface_override_material(s, t)
			count += 1
	return count

# ---------------------------------------------------------------- the slab-built furniture
## Where the settee, the vanity and the two bath caddies stand, in the room.
const SOFTENED := [AABB(Vector3(2.62, -0.02, 5.28), Vector3(1.16, 1.0, 1.08)), AABB(Vector3(-0.08, -0.02, 2.14), Vector3(0.78, 1.24, 2.72)),
		AABB(Vector3(4.12, 0.0, 1.36), Vector3(0.24, 0.22, 0.48)), AABB(Vector3(2.04, 0.0, 1.36), Vector3(0.24, 0.22, 0.48))]
const ROUND := 0.018        ## the radius an edge is rounded to, less on thin boards

## Every plain box of that furniture gets rounded edges, keeping its size, material and picture. Returns how many.
static func soften_furniture(room: Node3D) -> int:
	var count := 0
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if not (mi.mesh is ArrayMesh) or mi.mesh.get_blend_shape_count() > 0:
			continue
		var world := mi.global_transform
		var bounds := world * mi.mesh.get_aabb()
		if not SOFTENED.any(func(a): return a.intersects(bounds)):
			continue
		var made := ArrayMesh.new()
		var here := 0
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var soft := _soften(arrays, world)
			if soft.is_empty():
				made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			else:
				here += soft.boxes
				var tool := SurfaceTool.new()
				tool.create_from_arrays(soft.arrays)
				if soft.arrays[Mesh.ARRAY_TEX_UV] != null:
					tool.generate_tangents()
				tool.commit(made)
			made.surface_set_material(s, mi.mesh.surface_get_material(s))
		if here > 0:
			mi.mesh = made
			count += here
	return count

# the surface with its furniture boxes swapped for rounded ones, or nothing if it has none
static func _soften(arrays: Array, world: Transform3D) -> Dictionary:
	if arrays[Mesh.ARRAY_INDEX] == null or arrays[Mesh.ARRAY_BONES] != null or arrays[Mesh.ARRAY_NORMAL] == null:
		return {}
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv = arrays[Mesh.ARRAY_TEX_UV]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	# the separate pieces of the surface: triangles that share a corner belong together
	var weld := {}
	var of := PackedInt32Array()
	var up: Array[int] = []
	for p in verts:
		var key := Vector3i((p * 5000.0).round())
		if not weld.has(key):
			weld[key] = up.size()
			up.append(up.size())
		of.append(weld[key])
	var root := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for t in range(0, index.size(), 3):
		for k in [1, 2]:
			up[root.call(of[index[t + k]])] = root.call(of[index[t]])
	var pieces := {}
	for t in range(0, index.size(), 3):
		pieces.get_or_add(root.call(of[index[t]]), []).append(t)
	var boxes := {}
	for piece in pieces:
		var tris: Array = pieces[piece]
		if tris.size() != 12:
			continue
		var corners := {}
		var axes: Array[Vector3] = []
		for t: int in tris:
			for k in 3:
				corners[of[index[t + k]]] = verts[index[t + k]]
			var n := (verts[index[t + 1]] - verts[index[t]]).cross(verts[index[t + 2]] - verts[index[t]]).normalized()
			if not axes.any(func(a): return absf(a.dot(n)) > 0.99):
				axes.append(n)
		if corners.size() != 8 or axes.size() != 3 or absf(axes[0].dot(axes[1])) + absf(axes[1].dot(axes[2])) + absf(axes[0].dot(axes[2])) > 0.03:
			continue
		var c := Vector3.ZERO
		for p: Vector3 in corners.values():
			c += p / 8.0
		var half := Vector3.ZERO
		for k in 3:
			half[k] = absf(((corners.values()[0] as Vector3) - c).dot(axes[k]))
		var square: bool = corners.values().all(func(p): return range(3).all(func(k): return absf(absf((p - c).dot(axes[k])) - half[k]) < 0.002))
		var at := world * c
		if square and minf(half.x, minf(half.y, half.z)) > 0.008 and SOFTENED.any(func(a): return a.has_point(at)):
			boxes[piece] = {"c": c, "axes": axes, "half": half}
	if boxes.is_empty():
		return {}
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_uv := PackedVector2Array()
	var out_i := PackedInt32Array()
	var kept := {}
	for piece in pieces:
		if not boxes.has(piece):
			for t: int in pieces[piece]:
				for k in 3:
					var i := index[t + k]
					if not kept.has(i):
						kept[i] = out_v.size()
						out_v.append(verts[i])
						out_n.append(normals[i])
						if uv != null:
							out_uv.append(uv[i])
					out_i.append(kept[i])
			continue
		var box: Dictionary = boxes[piece]
		var c: Vector3 = box.c
		var half: Vector3 = box.half
		var r := minf(ROUND, 0.45 * minf(half.x, minf(half.y, half.z)))
		var done: Array[Vector3] = []
		for t: int in pieces[piece]:
			var a := index[t]
			var b := index[t + 1]
			var d := index[t + 2]
			var face := (verts[b] - verts[a]).cross(verts[d] - verts[a]).normalized()
			if normals[a].dot(face) < 0.0:
				face = -face
			if done.any(func(f): return f.dot(face) > 0.99):
				continue
			done.append(face)
			var k := 0
			for j in 3:
				if absf((box.axes[j] as Vector3).dot(face)) > 0.99:
					k = j
			var j1 := (k + 1) % 3
			var j2 := (k + 2) % 3
			var out: Vector3 = box.axes[k] * signf((box.axes[k] as Vector3).dot(face))
			var u: Vector3 = box.axes[j1]
			var v: Vector3 = box.axes[j2]
			var us := _steps(half[j1], r)
			var vs := _steps(half[j2], r)
			# the face's picture carried on over the rounded edge, from one of its triangles
			var e1 := verts[b] - verts[a]
			var e2 := verts[d] - verts[a]
			var g := Vector3(e1.dot(e1), e1.dot(e2), e2.dot(e2))
			var det := g.x * g.z - g.y * g.y
			var first := out_v.size()
			for y in vs:
				for x in us:
					var flat: Vector3 = out * half[k] + u * x + v * y
					var inner: Vector3 = out * (half[k] - r) + u * clampf(x, r - half[j1], half[j1] - r) + v * clampf(y, r - half[j2], half[j2] - r)
					var n := (flat - inner).normalized()
					out_v.append(c + inner + n * r)
					out_n.append(n)
					if uv != null:
						var q := c + flat - verts[a]
						var s := (g.z * q.dot(e1) - g.y * q.dot(e2)) / det
						var w := (g.x * q.dot(e2) - g.y * q.dot(e1)) / det
						out_uv.append(uv[a] + (uv[b] - uv[a]) * s + (uv[d] - uv[a]) * w)
			for y in vs.size() - 1:
				for x in us.size() - 1:
					var p := first + y * us.size() + x
					for tri: Array in [[p, p + 1, p + us.size() + 1], [p, p + us.size() + 1, p + us.size()]]:
						var swap: bool = (out_v[tri[1]] - out_v[tri[0]]).cross(out_v[tri[2]] - out_v[tri[0]]).dot(out) > 0.0
						out_i.append_array([tri[0], tri[2], tri[1]] if swap else tri)      # Godot shows the side its corners turn clockwise on
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = out_v
	result[Mesh.ARRAY_NORMAL] = out_n
	if uv != null:
		result[Mesh.ARRAY_TEX_UV] = out_uv
	result[Mesh.ARRAY_INDEX] = out_i
	return {"arrays": result, "boxes": boxes.size()}

# where a face is cut across one of its sides: flat in the middle, three steps round each edge
static func _steps(half: float, r: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	for a in [45.0, 30.0, 15.0, 0.0]:
		s.append(-(half - r) - r * tan(deg_to_rad(a)))
	for a in [0.0, 15.0, 30.0, 45.0]:
		s.append((half - r) + r * tan(deg_to_rad(a)))
	return s
