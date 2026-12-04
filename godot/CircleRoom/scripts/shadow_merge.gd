extends Node3D
## FWI-153: every lamp draws its shadow from thousands of small still pieces, again for each of its six sides. Here the
## pieces that stay put are gathered into a few shadow-only meshes, a patch of the room each; the pieces themselves are
## still drawn as they were, they only stop casting one by one. What the shadows look like does not change.
## Anything that moves or may be seen through is left alone, and if a gathered piece ever moves, hides or changes its
## mesh, its patch is put back as it was. -- --noshadowmerge leaves it out, for a before picture.

const PATCH := 1.6           # metres: how big a patch is
const GRAIN := 0.008         # metres: finer than this a shadow does not show (a lamp's shadow pixel is about a centimetre)
const CHECKS := 150          # gathered pieces looked at again each frame

var room
var waiting := true
var queue := []
var heaps := {}              # patch -> {"v": places, "i": corners, "cull": cull mode, "of": pieces}
var patches := {}            # patch -> {"mesh": the shadow-only mesh, "of": [pieces]}
var watched := []            # [piece, its place, its mesh, patch]
var next := 0
var gathered := 0
var put_back := 0
var moving := {}

func setup(r) -> void:
	room = r
	name = "ShadowMerge"
	for k in room.parts:
		for m in room.parts[k].moves:
			moving[m.n] = true
	for p in room.data.people:      # the two of them, and whatever they wear or carry, get up and go
		if room.nodes.has(p.node):
			moving[room.nodes[p.node]] = true
	if room.player.run != null:      # the blue door swings, and the hallway beyond it comes and goes
		moving[room.player.run] = true
	for who in room.folk.figures:
		for k in ["node", "stand_in"]:
			if room.folk.figures[who].get(k) is Node:
				moving[room.folk.figures[who][k]] = true

func _process(_dt: float) -> void:
	if room.player.run != null and room.player.run.away:
		return      # far down the hallway the tower is put away on purpose: its pieces are not "gone"
	if waiting:
		var fix = room.get_node_or_null("MeshFix")
		if fix != null and not fix.pending.is_empty():
			return      # it is still rounding the edges off
		waiting = false
		queue = room.find_children("*", "MeshInstance3D", true, false)
		return
	if not queue.is_empty():
		var t := Time.get_ticks_usec()
		while not queue.is_empty() and Time.get_ticks_usec() - t < 3000:
			var mi = queue.pop_back()
			if is_instance_valid(mi) and _still(mi):
				_gather(mi)
		if queue.is_empty():
			_build()
		return
	for i in mini(CHECKS, watched.size()):
		next = (next + 1) % watched.size()
		var w: Array = watched[next]
		if patches.has(w[3]) and not (is_instance_valid(w[0]) and w[0].is_visible_in_tree() and w[0].mesh == w[2] and w[0].global_transform.is_equal_approx(w[1])):
			var n = w[0]
			print("shadow merge: put back %s: %s" % [w[3], "gone" if not is_instance_valid(n) else "%s seen %s, mesh kept %s, moved %.4f m" % [n.get_path(), n.is_visible_in_tree(), n.mesh == w[2], n.global_position.distance_to(w[1].origin)]])
			_put_back(w[3])

# a piece that stays where it is and that nothing shines through (the discoveries' working magic never does: quills, motes and birds drift)
func _still(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or not (mi.mesh is ArrayMesh or mi.mesh is PrimitiveMesh) or mi.skin != null or not mi.is_visible_in_tree():
		return false
	if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or mi.get_viewport() != get_viewport() or mi.layers != 1:
		return false
	if mi.mesh is ArrayMesh and mi.mesh.get_blend_shape_count() > 0:
		return false
	var n: Node = mi
	while n != null and n != room:
		if moving.has(n) or n.name == &"DiscoverThings" or n is Skeleton3D or n is Camera3D or n is AnimationPlayer:
			return false
		n = n.get_parent()
	for s in mi.mesh.get_surface_count():
		var m: Material = mi.get_active_material(s)
		if m != null and not (m is BaseMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.grow and not m.billboard_mode):
			return false
	return mi.mesh.get_surface_count() > 0

func _gather(mi: MeshInstance3D) -> void:
	var at: Vector3 = mi.global_transform * mi.get_aabb().get_center()
	var place := Vector3i((at / PATCH).floor())
	var first := ""
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		if arr.is_empty():
			return
		var m: Material = mi.get_active_material(s)
		var cull: int = m.cull_mode if m != null else BaseMaterial3D.CULL_BACK
		if mi.global_basis.determinant() < 0.0 and cull != BaseMaterial3D.CULL_DISABLED:
			return      # a mirrored piece: its faces would turn inside out
		if s > 0 and first != "%s %d" % [place, cull]:
			return
		first = "%s %d" % [place, cull]
	var heap: Dictionary = heaps.get_or_add(first, {"v": PackedVector3Array(), "i": PackedInt32Array(), "cull": int(first.get_slice(" ", first.get_slice_count(" ") - 1)), "of": []})
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = mi.global_transform * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var from: int = heap.v.size()
		heap.v.append_array(v)
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx == null or idx.is_empty():
			idx = PackedInt32Array(range(v.size()))
		else:
			idx = _coarser(mi.mesh, s, idx, v.size(), mi.global_basis.get_scale())
		var moved := PackedInt32Array()
		moved.resize(idx.size())
		for i in idx.size():
			moved[i] = idx[i] + from
		heap.i.append_array(moved)
	heap.of.append(mi)

# the importer's own simpler version of a piece, when it strays from the real one by less than a shadow's grain
func _coarser(mesh: Mesh, s: int, idx: PackedInt32Array, count: int, size: Vector3) -> PackedInt32Array:
	if not mesh is ArrayMesh:
		return idx
	var best := idx
	for lod in RenderingServer.mesh_get_surface(mesh.get_rid(), s).get("lods", []):
		if float(lod.edge_length) * maxf(size.x, maxf(size.y, size.z)) > GRAIN:
			continue
		var raw: PackedByteArray = lod.index_data
		var out := PackedInt32Array()
		if count <= 65536:
			out.resize(raw.size() / 2)
			for i in out.size():
				out[i] = raw.decode_u16(i * 2)
		else:
			out = raw.to_int32_array()
		if out.size() > 0 and out.size() < best.size():
			best = out
	return best

func _build() -> void:
	var tris := 0
	for k in heaps:
		var heap: Dictionary = heaps[k]
		if heap.of.size() < 2 or heap.i.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = heap.v
		arr[Mesh.ARRAY_INDEX] = heap.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := StandardMaterial3D.new()
		m.cull_mode = heap.cull
		mesh.surface_set_material(0, m)
		# straight to the renderer, not a node: whatever looks through the room's meshes never meets a second copy of it
		var shape := RenderingServer.instance_create2(mesh.get_rid(), get_world_3d().scenario)
		RenderingServer.instance_geometry_set_cast_shadows_setting(shape, RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		patches[k] = {"mesh": mesh, "shape": shape, "of": heap.of}
		for p in heap.of:
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			watched.append([p, p.global_transform, p.mesh, k])
		gathered += heap.of.size()
		tris += heap.i.size() / 3
	heaps.clear()
	print("shadow merge: %d still pieces in %d patches, %d k triangles" % [gathered, patches.size(), tris / 1000])

func _put_back(k: String) -> void:
	var p: Dictionary = patches[k]
	patches.erase(k)
	RenderingServer.free_rid(p.shape)
	for mi in p.of:
		if is_instance_valid(mi):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	put_back += 1
	watched = watched.filter(func(w): return w[3] != k)
	if watched.is_empty():
		next = 0
	else:
		next = next % watched.size()

func _exit_tree() -> void:
	for k in patches:
		RenderingServer.free_rid(patches[k].shape)
	patches.clear()

# everything as it was, or gathered again (for the checks' before and after)
func show_merged(on: bool) -> void:
	for k in patches:
		RenderingServer.instance_set_visible(patches[k].shape, on)
		for mi in patches[k].of:
			if is_instance_valid(mi):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
