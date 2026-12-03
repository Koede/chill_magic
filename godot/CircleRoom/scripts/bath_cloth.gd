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
static func dress_room(room: Node3D, glb := "res://model/LanternBath.glb") -> int:
	var count := 0
	var named := _material_names(glb)
	var looks := {"curly_teddy_natural": [CREAM, SAGE], "wool_boucle": [Color(0.86, 0.8, 0.72), Color(0.66, 0.42, 0.4)]}
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			var found := ""
			for k in looks:
				if k == named.get(m.resource_name, ""):
					found = k
			if found == "":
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

# the exporter names each material in the model's extras ("curly_teddy_natural"); Godot calls them material_<n>.
# FWI-271: the raw .glb is not in an exported game, only its imported scene, so the names are kept in a small file beside it
# (made by scripts/godot/extract_bath_materials.py); the .glb is read only if that file is missing, and none found means {}
static func _material_names(glb: String) -> Dictionary:
	var kept := glb.get_basename() + "_materials.json"
	if FileAccess.file_exists(kept):
		var made = JSON.parse_string(FileAccess.get_file_as_string(kept))
		if made is Dictionary:
			return made
	var f := FileAccess.open(glb, FileAccess.READ)
	if f == null:
		return {}
	f.seek(12)
	var size := f.get_32()
	f.get_32()
	var j = JSON.parse_string(f.get_buffer(size).get_string_from_utf8())
	var out := {}
	if j is Dictionary:
		var mats: Array = j.get("materials", [])
		for i in mats.size():
			out["material_%d" % i] = str(mats[i].get("extras", {}).get("name", ""))
	return out
