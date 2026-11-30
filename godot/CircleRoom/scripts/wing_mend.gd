extends RefCounted
## Mends to the exported wing rooms, made when a room loads (a new export of a room would undo hand edits, and the
## library takes ten minutes to export). What each one is for is said where it is done. Called from wing.gd.

## Straight after the model is in: shapes and surfaces.
static func model(room: Node3D) -> void:
	_inside_out(room)
	if room.data.kit == "tower":
		_reveals(room)
	match room.id:
		"observatory":
			_observatory(room)
		"potion-lab":
			_potion_lab(room)
		"library":
			_library(room)
		"greenhouse":
			_greenhouse(room)

## After the room has set itself up: the floor.
static func floor_(room: Node3D) -> void:
	var path: String = "res://model/wings/%s_keep.json" % room.id
	if not FileAccess.file_exists(path):
		return
	var keep = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not keep is Dictionary or int(keep.get("nx", 0)) != int(room.data.grid.nx):
		push_warning("wing_mend: %s does not fit the room's floor; run the clip check with --bake" % path)
		return
	room.set_meta("keep", keep.levels)
	room.set_meta("raw_cells", room.data.grid.levels.map(func(l): return l.cells))
	shut(room, room.data.grid.levels.map(func(l): return l.cells))
	for t in room.data.ix:
		for s in t.steps:
			if s.has("grid"):
				s.raw_grid = s.grid
				s.grid = shut(room, s.grid, false)

## the floor less the cells where you would stand in something (see wing_clip_check.gd --bake); returns the new strings
static func shut(room: Node3D, grids: Array, store := true) -> Array:
	var keep: Array = room.get_meta("keep", [])
	var out := []
	for lv in grids.size():
		var cells: String = grids[lv]
		if lv < keep.size():
			var b := cells.to_ascii_buffer()
			for i in keep[lv]:
				if i < b.size():
					b[i] = 48     # "0"
			cells = b.get_string_from_ascii()
		out.append(cells)
		if store:
			room.data.grid.levels[lv].cells = cells
	return out

# --- every room

## The tower kit's walls (web/towers/kit.js curved()) are wound against their own normals, so the inner face is culled and
## you see the far side of the outer wall, 60 cm further out: charts, windows and the stove then hang in the air, the
## window reveals are missing and sky shows under the dome. Turn every such piece the right way round.
static func _inside_out(room: Node3D) -> void:
	var done := {}
	for n in room.nodes.values():
		if not n is MeshInstance3D or n.mesh == null or done.has(n.mesh) or n.mesh.get_surface_count() == 0:
			continue
		done[n.mesh] = true
		var mesh: Mesh = n.mesh
		var fixed := ArrayMesh.new()
		var any := false
		for s in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			var m: Material = mesh.surface_get_material(s)
			if mesh.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES and a[Mesh.ARRAY_NORMAL] != null and _against(a):
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for i in range(0, idx.size(), 3):
					var k := idx[i + 1]
					idx[i + 1] = idx[i + 2]
					idx[i + 2] = k
				a[Mesh.ARRAY_INDEX] = idx
				any = true
			fixed.add_surface_from_arrays(mesh.surface_get_primitive_type(s), a)
			fixed.surface_set_material(s, m)
			fixed.surface_set_name(s, mesh.surface_get_name(s))
		if any:
			for o in room.nodes.values():
				if o is MeshInstance3D and o.mesh == mesh:
					var keep := []
					for s in o.get_surface_override_material_count():
						keep.append(o.get_surface_override_material(s))
					o.mesh = fixed
					for s in keep.size():
						o.set_surface_override_material(s, keep[s])

static func _against(a: Array) -> bool:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx = a[Mesh.ARRAY_INDEX]
	if idx == null or idx.is_empty():
		return false
	var wrong := 0
	var count := 0
	for i in range(0, idx.size(), 3):
		var f := (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]])
		if f.length_squared() < 1e-14:
			continue
		count += 1
		# Godot draws clockwise faces as the front: its face normal is the opposite of the cross product
		if f.dot(nn[idx[i]] + nn[idx[i + 1]] + nn[idx[i + 2]]) > 0.0:
			wrong += 1
	return count > 0 and wrong * 10 > count * 7

## The kit's openings have two thin jambs, one of them facing out into the wall, and no sill or head: close each
## opening's box with the wall's own inner material and face it both ways.
static func _reveals(room: Node3D) -> void:
	var walls := {}
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() == 1 and n.get_parent() != null:
			var tri: int = n.mesh.surface_get_array_index_len(0) / 3 if n.mesh.surface_get_array_index_len(0) > 0 else n.mesh.surface_get_array_len(0) / 3
			var box: AABB = n.global_transform * n.mesh.get_aabb()
			if tri == 2 and box.size.y > 0.3 and (Vector2(box.size.x, box.size.z).length() > 0.3):
				var key: Node = n.get_parent()
				if not walls.has(key):
					walls[key] = []
				walls[key].append(n)
	for parent in walls:
		var jambs: Array = walls[parent]
		var mat: Material = jambs[0].mesh.surface_get_material(0)
		if mat is BaseMaterial3D:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var used := {}
		for a in jambs:
			if used.has(a):
				continue
			var ba: AABB = a.global_transform * a.mesh.get_aabb()
			var best: MeshInstance3D = null
			var gap := 3.0
			for b in jambs:
				var bb: AABB = b.global_transform * b.mesh.get_aabb()
				if b == a or used.has(b) or absf(bb.position.y - ba.position.y) > 0.01 or absf(bb.end.y - ba.end.y) > 0.01:
					continue
				var d := ba.get_center().distance_to(bb.get_center())
				if d < gap:
					gap = d
					best = b
			if best == null:
				continue
			used[a] = true
			used[best] = true
			var pa := _corners(a)
			var pb := _corners(best)
			for y in [ba.position.y, ba.end.y]:
				if y < 0.02:
					continue       # a doorway's sill is the floor
				var q := PackedVector3Array()
				for p in pa:
					if absf(p.y - y) < 0.01:
						q.append(p)
				for p in pb:
					if absf(p.y - y) < 0.01:
						q.append(p)
				if q.size() != 4:
					continue
				# inner pair, then outer pair, so the quad does not cross itself
				var c := (q[0] + q[1] + q[2] + q[3]) / 4.0
				var mid := Vector3(c.x, 0, c.z).normalized()
				var arr := Array(q)
				arr.sort_custom(func(p, r): return Vector3(p.x, 0, p.z).dot(mid) < Vector3(r.x, 0, r.z).dot(mid))
				var inner := [arr[0], arr[1]]
				var outer := [arr[2], arr[3]]
				if (inner[1] - inner[0]).dot(outer[1] - outer[0]) < 0:
					outer.reverse()
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var up := Vector3.UP if y > 1.0 and y == ba.end.y else Vector3.DOWN
				# a head faces down, a sill faces up
				up = Vector3.DOWN if y == ba.end.y else Vector3.UP
				for p in [inner[0], inner[1], outer[1], inner[0], outer[1], outer[0]]:
					st.set_normal(up)
					st.set_uv(Vector2(p.x + p.z, Vector3(p.x, 0, p.z).length()) * 0.5)
					st.add_vertex(p)
				var mi := MeshInstance3D.new()
				mi.mesh = st.commit()
				mi.material_override = mat
				mi.name = "reveal"
				room.add_child(mi)

static func _corners(n: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var v: PackedVector3Array = n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in v:
		var w: Vector3 = n.global_transform * p
		if not out.has(w):
			out.append(w)
	return out

## a box with rounded edges, the same size as a box mesh's bounds: medium-poly, smooth at the edges, flat on the faces
static func rounded_box(box: AABB, r: float) -> ArrayMesh:
	var b := BoxMesh.new()
	b.size = box.size
	b.subdivide_width = 3
	b.subdivide_height = 3
	b.subdivide_depth = 3
	var a := b.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var h := box.size / 2.0
	var lim := (h - Vector3.ONE * r).max(Vector3.ZERO)
	for i in v.size():
		# the three subdivisions sit at the edges' rounding line
		var p := v[i]
		var pull := Vector3(_edge(p.x, h.x, lim.x), _edge(p.y, h.y, lim.y), _edge(p.z, h.z, lim.z))
		p = pull
		var inner := p.clamp(-lim, lim)
		var off := p - inner
		if off.length() > 0.00001:
			p = inner + off.normalized() * r
			nn[i] = off.normalized()
		v[i] = p + box.get_center()
		# planar UVs by the metre, as the web kit's boxes have them
		var n := nn[i].abs()
		uv[i] = Vector2(v[i].z, v[i].y) if n.x >= n.y and n.x >= n.z else (Vector2(v[i].x, v[i].z) if n.y >= n.z else Vector2(v[i].x, v[i].y))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

## a subdivision line inside a face moves out to where the rounding starts
static func _edge(x: float, h: float, lim: float) -> float:
	if absf(x) >= h - 0.0001 or absf(x) < 0.0001:
		return x
	return signf(x) * lim

## soften every plain box (12 triangles) among a thing's meshes
static func soften(room: Node3D, label: String, r := 0.05) -> void:
	for t in room.data.ix:
		if not str(t.label).begins_with(label):
			continue
		for n in t.get("nodes", []):
			var m = room.nodes.get(n)
			if not m is MeshInstance3D or m.mesh == null or m.mesh.get_surface_count() != 1:
				continue
			var tris: int = m.mesh.surface_get_array_index_len(0) / 3
			if tris != 12:
				continue
			var box: AABB = m.mesh.get_aabb()
			var mat: Material = m.mesh.surface_get_material(0)
			var nm := rounded_box(box, minf(r, box.size[box.size.min_axis_index()] * 0.45))
			nm.surface_set_material(0, mat)
			m.mesh = nm
		return

## the AABB of a node and all it holds, in the world
static func box_of(n: Node3D) -> AABB:
	var all := AABB()
	var first := true
	var list: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		list.append(n)
	for m in list:
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.mesh.get_aabb()
		all = b if first else all.merge(b)
		first = false
	return all

# --- one room each

## the armchairs are a few hard-edged boxes: give them soft, upholstered edges
static func _observatory(room: Node3D) -> void:
	soften(room, "Sit in the velvet armchair", 0.06)

static func _potion_lab(room: Node3D) -> void:
	soften(room, "Sit in the armchair", 0.06)

static func _library(room: Node3D) -> void:
	# the tall clock's face is a 0.4 m plane whose map was laid out by the metre: only a corner of the dial showed
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() == 1:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			if b.get_center().distance_to(Vector3(-2.4, 1.8, -0.63)) < 0.05 and absf(b.size.x - 0.4) < 0.01:
				var m: Material = n.get_active_material(0)
				if m is BaseMaterial3D and m.albedo_texture != null:
					var own: BaseMaterial3D = m.duplicate()
					own.uv1_scale = Vector3(2.5, 2.5, 1)
					n.set_surface_override_material(0, own)

static func _greenhouse(room: Node3D) -> void:
	# "Gloves. MEANT. IT." hangs on the glove hooks turned to the glass, so the room reads it backwards: turn it round
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() == 1:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			var m: Material = n.get_active_material(0)
			if b.get_center().distance_to(Vector3(4.86, 1.63, 0.26)) < 0.25 and m is BaseMaterial3D and m.albedo_texture != null and b.size.y < 0.3:
				var c := b.get_center()
				n.global_transform = Transform3D(Basis(Vector3.UP, PI), c) * Transform3D(Basis(), -c) * n.global_transform
	# the hanging ring is winched down into the plants on their stands (web/towers/greenhouse.js lowerRing): stop it
	# 0.75 m higher, and lay the chains from the dome to the ring again for the new height, as lowerRing does
	const LOW := 2.7
	for t in room.data.ix:
		if not str(t.label).begins_with("Winch the hanging garden"):
			continue
		for s in t.steps:
			var ring_n := ""
			for tr in s.tracks:
				if absf(tr.k[0][2] - 3.75) < 0.01 or absf(tr.k[0][2] - 1.95) < 0.01:
					ring_n = tr.n
			if ring_n == "":
				continue
			var ring_y := []
			for tr in s.tracks:
				if tr.n == ring_n:
					for key in tr.k:
						key[2] = 3.75 - (3.75 - key[2]) * (3.75 - LOW) / 1.8
						ring_y.append(key[2])
			for tr in s.tracks:
				if tr.n == ring_n or tr.k.size() != ring_y.size() or absf(tr.k[0][9] - tr.k[-1][9]) < 0.01:
					continue
				for j in tr.k.size():
					var key: Array = tr.k[j]
					var x: float = key[1] * 2.0 / 1.08
					var z: float = key[3] * 2.0 / 1.08
					var top := Vector3(x * 0.08, 5.75 - ring_y[j], z * 0.08)
					var bot := Vector3(x, 0, z)
					var d := top - bot
					var q := Quaternion(Vector3.UP, d.normalized())
					key[1] = (top.x + bot.x) / 2.0
					key[2] = (top.y + bot.y) / 2.0
					key[3] = (top.z + bot.z) / 2.0
					key[4] = q.x
					key[5] = q.y
					key[6] = q.z
					key[7] = q.w
					key[9] = d.length()

# --- frame rate

## Everything that never moves, shares a material and stands within the same 6 m square is drawn as one mesh: the library
## is nearly a thousand small pieces (shelves, books, rails), each its own draw call, in every shadow pass too. Things you
## use, anything a use, a mood or the room's own code moves, fades or hides, and see-through pieces stay as they were.
static func merge_still(room: Node3D) -> void:
	var keep := {}
	var mark := func(n: String):
		var node = room.nodes.get(n)
		if node != null:
			keep[node] = true
			for c in node.find_children("*", "", true, false):
				keep[c] = true
	for t in room.data.ix:
		if t.has("root"):
			mark.call(t.root)
		for n in t.get("nodes", []):
			mark.call(n)
		for s in t.steps:
			for tr in s.tracks:
				mark.call(tr.n)
	for s in room.data.sways:
		mark.call(s.n)
	for s in room.data.spins:
		mark.call(s.n)
	for n in room.data.hidden:
		mark.call(n)
	for m in room.data.moods:
		for n in m.looks:
			mark.call(n)
	for v in room.data.named.values():
		for n in (v if v is Array else [v]):
			mark.call(str(n))
	var groups := {}
	for n in room.nodes.values():
		if not n is MeshInstance3D or keep.has(n) or n.mesh == null or not n.is_visible_in_tree() or n.has_meta("soft"):
			continue
		if n.get_surface_override_material_count() > 0 and range(n.get_surface_override_material_count()).any(func(i): return n.get_surface_override_material(i) != null):
			continue
		if n.material_override != null or n.mesh.get_surface_count() == 0:
			continue
		var ok := true
		for s in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(s)
			if not m is BaseMaterial3D or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or n.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				ok = false
		if not ok:
			continue
		var at: Vector3 = (n.global_transform * n.mesh.get_aabb()).get_center()
		for s in n.mesh.get_surface_count():
			var key := [n.mesh.surface_get_material(s), n.cast_shadow, n.mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2 | Mesh.ARRAY_FORMAT_TANGENT), floori(at.x / 6.0), floori(at.y / 6.0), floori(at.z / 6.0)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append([n, s])
	var merged := 0
	var hidden := {}
	for key in groups:
		var list: Array = groups[key]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		for item in list:
			st.append_from(item[0].mesh, item[1], item[0].global_transform)
		var mesh := st.commit()
		mesh.surface_set_material(0, key[0])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = key[1]
		mi.name = "still"
		room.add_child(mi)
		merged += list.size()
		for item in list:
			hidden[item[0]] = hidden.get(item[0], 0) + 1
	for n in hidden:
		if hidden[n] == n.mesh.get_surface_count():     # a piece with a surface left out of every group stays drawn
			n.visible = false
	print("%s: %d still pieces drawn as %d" % [room.id, merged, groups.values().filter(func(l): return l.size() >= 2).size()])
