extends RefCounted
## Mends to the exported wing rooms, made when a room loads (a new export of a room would undo hand edits, and the
## library takes ten minutes to export). What each one is for is said where it is done. Called from wing.gd.

## Straight after the model is in: shapes and surfaces.
static func model(room: Node3D) -> void:
	_inside_out(room)
	_packed_metal(room)
	_bare_metal(room)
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

	_quiet(room)

## FWI-223 (L2, L4): the hearth armchair, the ottoman, the commode and the chests drew flat black. Their roughness/metal
## picture is packed metal-in-red, roughness-in-green, occlusion-in-blue, but the glTF importer reads metal from blue,
## and there it is a solid 253: fully metal everywhere, so nothing to reflect and black. Where a picture is that way
## round, read the metal from red.
static func _packed_metal(room: Node3D) -> void:
	var done := {}
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for i in m3.mesh.get_surface_count():
			var mat: Material = m3.get_surface_override_material(i)
			if mat == null:
				mat = m3.mesh.surface_get_material(i)
			if not mat is StandardMaterial3D or done.has(mat):
				continue
			done[mat] = true
			var sm := mat as StandardMaterial3D
			if sm.metallic_texture == null or sm.metallic_texture_channel != BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
				continue
			var img: Image = sm.metallic_texture.get_image()
			if img == null:
				continue
			if img.is_compressed():
				if img.decompress() != OK:
					continue
			img.resize(16, 16)
			var r := 0.0
			var b := 0.0
			for y in 16:
				for x in 16:
					var c := img.get_pixel(x, y)
					r += c.r
					b += c.b
			if b / 256.0 > 0.9 and r / 256.0 < 0.2:
				sm.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED

## A material that is fully metal with no picture to say where draws flat black in a room with little around it to reflect
## (the potion lab's rod, the library's sofa feet). Leave a little of its colour showing. The Entrance Hall's own materials
## ("hall_...", laid and tuned by Castle.mat) are left as they are.
const METAL_MOST := 0.65
static func _bare_metal(room: Node3D) -> void:
	var done := {}
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for i in m3.mesh.get_surface_count():
			var mat: Material = m3.get_surface_override_material(i)
			if mat == null:
				mat = m3.mesh.surface_get_material(i)
			if not mat is StandardMaterial3D or done.has(mat) or mat.resource_name.begins_with("hall_"):
				continue
			done[mat] = true
			var sm := mat as StandardMaterial3D
			if sm.metallic > 0.85 and sm.metallic_texture == null:
				sm.metallic = METAL_MOST

## The web rooms draw their lamps' shadows once and keep them. Here a lamp draws its shadow again, all six ways, in every
## frame that anything casting one moves in its reach: the library's floating books and its clock's pendulum did that to
## all five lamps (2,150 of 2,750 draws a frame), three stirring spoons to the potion lab's, a bird at the fountain to the
## garden's. Those small things cast no shadow now, and the lamps keep theirs.
static func _quiet(room: Node3D) -> void:
	if room.id in ["library", "potion-lab", "garden"]:
		var ids: Array = room.data.sways.map(func(s): return s.n) + room.data.spins.map(func(s): return s.n) + (room.data.named.get("floaters", []) if room.data.named is Dictionary else [])
		for id in ids:
			if not room.nodes.has(id):
				continue
			if room.id == "garden" and box_of(room.nodes[id]).get_longest_axis_size() > 0.4:
				continue
			for m in room.nodes[id].find_children("*", "GeometryInstance3D", true, false) + [room.nodes[id]]:
				if m is GeometryInstance3D:
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
				# the recording keeps every floor as it was just then: rolling the library's ladder shut the nook's floor again,
				# and opening the nook put the ladder's floor where it had been left. Each changes only the floor it is on.
				if room.data.grid.levels.size() > 1:
					s.only = int(t.get("level", 0))
				s.raw_grid = s.grid
				s.grid = shut(room, s.grid, false)
	_rides(room)

## A stair's film ends where the web page put you, up to 0.9 m from the nearest open floor, and you jumped the rest. Bend
## the last part of it to end where you will stand.
static func _rides(room: Node3D) -> void:
	var g: Dictionary = room.data.grid
	for t in room.data.ix:
		for s in t.steps:
			if s.mode != "walk" or not s.has("cam"):
				continue
			var end: Array = s.cam[-1]
			var lv := int(s.level)
			var off := Vector2.INF
			for ring in 25:
				for k in 24:
					var p := Vector2.from_angle(k * TAU / 24.0) * ring * 0.08
					var i := roundi((end[1] + p.x - g.x0) / g.cell)
					var j := roundi((end[3] + p.y - g.z0) / g.cell)
					if off == Vector2.INF and i >= 0 and j >= 0 and i < g.nx and j < g.nz and g.levels[lv].cells[j * int(g.nx) + i] == "1":
						off = p
			if off == Vector2.INF or off == Vector2.ZERO:
				continue
			for key in s.cam:
				var w := smoothstep(0.6, 1.0, key[0] / end[0])
				key[1] += off.x * w
				key[3] += off.y * w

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
	_shared_stone(room, 3.3, 8.0)
	for t in room.data.ix:           # the door's corner rubbed its stone arch
		if str(t.label).begins_with("Oak door"):
			for s in t.steps:
				for tr in s.tracks:
					var door: Node3D = room.nodes.get(tr.n)
					for key in tr.k:
						key[8] *= 0.94
						key[9] *= 0.95
					if door != null and not door.has_meta("out"):
						door.set_meta("out", true)
						door.scale *= Vector3(0.94, 0.95, 1)
	_orrery(room)
	_telescope(room)
	_still(room)
	for t in room.data.ix:
		if not str(t.label).begins_with("Spread the cushions"):
			continue
		for s in t.steps:
			for tr in s.tracks:
				for key in tr.k:      # the outer ring of the nest settled 26 mm into the rug
					if key[2] < 0.19:
						key[2] += 0.04 * clampf(key[0] / 1.4, 0.0, 1.0)
			if s.mode == "sit":         # your head lay 8 cm inside the cushions
				s.view.y += 0.16
				for key in s.cam:
					key[2] += 0.16 * smoothstep(0.0, 0.6, key[0])

## The planets' arms and rings shared three heights, so every arm cut through the rings and planets inside it. Each planet
## now has its own height, the inner ones near the sun's and the great ones lower.
static func _orrery(room: Node3D) -> void:
	const AT := [1.35, 1.29, 1.22, 1.41, 1.12, 1.03]
	var arms: Array = room.data.named.planets
	for k in arms.size():
		var arm: Node3D = room.nodes[arms[k]]
		var ring: Node3D = room.nodes["n%d" % (int(arms[k].trim_prefix("n")) - 1)]
		var dy: float = AT[k] - arm.position.y
		arm.position.y += dy
		ring.position.y += dy
		for t in room.data.ix:
			for s in t.steps:
				for tr in s.tracks:
					if tr.n == arms[k]:
						for key in tr.k:
							key[2] += dy

## The telescope's tube turned inside a solid block and its eyepiece end swung down through the pillar. The pivot is
## 20 cm higher, between two cheeks, on a slimmer pillar. wing_observatory.gd's PIVOT is the same point.
static func _telescope(room: Node3D) -> void:
	var tube: Node3D = room.nodes[room.data.named.tube]
	tube.position.y += 0.2
	for t in room.data.ix:
		for s in t.steps:
			for tr in s.tracks:
				if tr.n == room.data.named.tube:
					for key in tr.k:
						key[2] += 0.2
	var scope: Node3D = room.nodes[room.data.named.scope]
	for n in scope.get_children():
		if not n is MeshInstance3D:
			continue
		var size: Vector3 = (n.transform * n.mesh.get_aabb()).size
		if absf(size.y - 1.2) < 0.02 and size.x < 0.6:
			n.scale *= Vector3(0.38, 1, 0.38)
		elif absf(size.y - 0.1) < 0.02 and size.x < 0.6:
			n.scale *= Vector3(1.05, 1, 0.4)
		elif absf(size.y - 0.3) < 0.02 and absf(size.x - 0.4) < 0.02:
			var box := rounded_box(AABB(Vector3(-0.022, -0.26, -0.055), Vector3(0.044, 0.52, 0.11)), 0.02)
			box.surface_set_material(0, n.get_active_material(0))
			n.mesh = box
			var fork := Node3D.new()       # wing_observatory.gd turns it with the tube
			fork.name = "fork"
			scope.add_child(fork)
			for side in [-1.0, 1.0]:
				var cheek := MeshInstance3D.new()
				cheek.name = "fork_left" if side < 0.0 else "fork_right"
				cheek.mesh = box
				cheek.position = Vector3(side * 0.192, 1.5, 0)
				fork.add_child(cheek)
			n.visible = false
	for n in tube.get_children():
		if n is MeshInstance3D and n.mesh.surface_get_array_index_len(0) / 3 == 168:
			n.scale *= 0.5      # the counterweight, which swung into the pillar

## a lever buried in its own plate, and the dome's two sliding leaves rubbing its ribs
static func _still(room: Node3D) -> void:
	for t in room.data.ix:
		if not str(t.label).contains("dome slot") or str(t.label).contains("telescope"):
			continue
		for s in t.steps:
			for tr in s.tracks:
				var n: Node3D = room.nodes.get(tr.n)
				if n == null or tr.n == room.data.named.tube:
					continue
				if absf(tr.k[0][6]) > 0.1:     # the lever
					var inward: Vector3 = n.get_parent().global_basis.inverse() * (Vector3(-n.global_position.x, 0, -n.global_position.z).normalized() * 0.075)
					for key in tr.k:
						key[1] += inward.x
						key[2] += inward.y
						key[3] += inward.z
					if not n.has_meta("out"):
						n.set_meta("out", true)
						n.position += inward
				elif n.get_parent() == room.nodes[room.data.named.dome]:
					for key in tr.k:
						for j in [8, 9, 10]:
							key[j] *= 1.015
					if not n.has_meta("out"):
						n.set_meta("out", true)
						n.scale *= 1.015

## The observatory's inner wall, now that it shows (see _inside_out), is dark basalt in big blocks. Give it the circle
## room's own stone picture, the speckled grey of its stone bands (web/bedroom/playable.html M.stone), keeping the basalt's
## relief map so the coursing still reads in the light: one stone for the castle. The jambs and the new reveals share it.
## tower_stone.jpg is that picture's colour and speckle, fine and quiet, coursed like the basalt: laid straight on the
## tower's wall the speckle came out as stretched blots.
const STONE := "res://model/wings/tower_stone.jpg"
## the basalt with its mortar toned down: the pale mortar shone brighter than the stones (potion lab, greenhouse)
const BASALT := "res://model/wings/basalt_quiet.jpg"
## The inner wall is the narrowest piece of that height in a tower; returns its material, now the pale stone.
static func _shared_stone(room: Node3D, height: float, least: float) -> StandardMaterial3D:
	var wall: MeshInstance3D = null
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			if absf(b.size.y - height) < 0.05 and b.size.x > least and b.size.x < 9.6 and (wall == null or b.size.x < (wall.global_transform * wall.mesh.get_aabb()).size.x):
				wall = n
	if wall == null:
		return null
	var m := wall.mesh.surface_get_material(0) as StandardMaterial3D
	if m == null:
		return null
	if ResourceLoader.exists(STONE):
		m.albedo_texture = load(STONE)
		m.albedo_color = Color(1.0, 0.97, 0.92)
	else:
		m.albedo_color = m.albedo_color.lightened(0.45)
	m.normal_scale = 0.8
	return m

## The greenhouse's low wall in the observatory's pale stone: in the dark basalt it stood near black under the glass.
## The jambs and reveals share the wall's material; the round coping on top is given it too, its ring's own map (once
## round, once about) laid out to the wall's 2 m repeat.
static func _low_wall(room: Node3D) -> void:
	var stone := _shared_stone(room, 1.05, 6.0)
	if stone == null:
		return
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			if b.size.x > 9.6 and b.size.y < 0.25 and absf(b.get_center().y - 1.05) < 0.05:
				var coping: StandardMaterial3D = stone.duplicate()
				coping.uv1_scale = Vector3(16.0, 0.3, 1.0)
				n.set_surface_override_material(0, coping)

static func _quiet_mortar(room: Node3D) -> void:
	if not ResourceLoader.exists(BASALT):
		return
	var done := {}
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null:
			for s in n.mesh.get_surface_count():
				var m := n.mesh.surface_get_material(s) as StandardMaterial3D
				if m != null and not done.has(m) and m.albedo_texture != null and m.albedo_texture.resource_path.contains("8fa5766f0c60a336"):
					done[m] = true
					m.albedo_texture = load(BASALT)

## What stands outside a tower's glass: sky and cloud, the sea and the wooded headlands under it, for each mood. The
## page's plain colour showed as one flat pale card. (the hours and weathers: zenith, horizon, lit cloud, dark cloud, cover)
const OUTSIDE := {
	"observatory": {"day": [[0.16, 0.36, 0.66], [0.62, 0.74, 0.84], [0.95, 0.97, 1.0], [0.42, 0.52, 0.66], 0.5],
		"night": [[0.006, 0.010, 0.026], [0.022, 0.034, 0.066], [0.03, 0.042, 0.07], [0.007, 0.011, 0.024], 0.25],
		"drizzle": [[0.02, 0.035, 0.07], [0.06, 0.085, 0.13], [0.08, 0.1, 0.14], [0.025, 0.035, 0.06], 0.9]},
	"greenhouse": {"day": [[0.24, 0.42, 0.64], [0.66, 0.76, 0.82], [0.92, 0.95, 0.97], [0.46, 0.55, 0.64], 0.62],
		"rain": [[0.24, 0.29, 0.34], [0.42, 0.48, 0.52], [0.48, 0.53, 0.57], [0.23, 0.27, 0.31], 1.0],
		"storm": [[0.05, 0.065, 0.10], [0.12, 0.145, 0.19], [0.15, 0.17, 0.22], [0.035, 0.045, 0.07], 1.0]},
}
static func outside(room: Node3D, mood: String) -> void:
	if not OUTSIDE.has(room.id):
		return
	if not room.has_meta("outside"):
		var sky := ShaderMaterial.new()
		sky.shader = load("res://shaders/wing_sky.gdshader")
		room.set_meta("outside", sky)
		var s := Sky.new()
		s.sky_material = sky
		s.radiance_size = Sky.RADIANCE_SIZE_64
		s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		room.env.sky = s
		room.env.background_mode = Environment.BG_SKY
	var o: Array = OUTSIDE[room.id].get(mood, OUTSIDE[room.id].values()[0])
	room.env.background_energy_multiplier = 1.0
	var m: ShaderMaterial = room.get_meta("outside")
	for pair in [["uTop", o[0]], ["uHor", o[1]], ["uGnd", [o[1][0] * 0.3, o[1][1] * 0.34, o[1][2] * 0.32]], ["uCloudLit", o[2]], ["uCloudDark", o[3]], ["uMoonDir", [0.0, -1.0, 0.0]], ["uSunDir", [0.45, 0.5, 0.74]]]:
		m.set_shader_parameter(pair[0], Vector3(pair[1][0], pair[1][1], pair[1][2]))
	m.set_shader_parameter("uSunCol", Vector3(0.55, 0.5, 0.4) if mood == "day" else Vector3.ZERO)
	m.set_shader_parameter("uCloud", o[4])
	m.set_shader_parameter("uMist", 0.35 if mood in ["rain", "storm", "drizzle"] else 0.12)
	m.set_shader_parameter("uLand", 1.0)
	var stars: Node = room.nodes.get(room.data.named.get("skyG", "")) if room.data.named is Dictionary else null
	if stars != null:
		for c in stars.find_children("*", "MultiMeshInstance3D", true, false):
			if c.material_override is ShaderMaterial:
				c.material_override.set_shader_parameter("horizon", 0.1)
	var e: Array = room.data.env
	for pair in [["uEnvTop", Color(e[0]).lightened(0.15)], ["uEnvHor", Color(e[1]).lightened(0.15)], ["uEnvGnd", Color(e[e.size() - 1])]]:
		var c: Color = pair[1].srgb_to_linear()
		m.set_shader_parameter(pair[0], Vector3(c.r, c.g, c.b))

static func _potion_lab(room: Node3D) -> void:
	soften(room, "Sit in the armchair", 0.06)
	_quiet_mortar(room)
	for t in room.data.ix:
		for s in t.steps:
			for tr in s.tracks:
				var n: Node3D = room.nodes.get(tr.n)
				if n == null:
					continue
				if str(t.label).begins_with("Hoist the silver pot") and (n.has_meta("out") or absf(n.position.y - 0.35) < 0.02):
					for key in tr.k:       # its three feet stood 5 mm deep in the hearth
						key[2] += 0.008
					if not n.has_meta("out"):
						n.set_meta("out", true)
						n.position.y += 0.008
				elif t.label == "Open a drawer" and absf(n.position.x - 0.686) < 0.01 and absf(n.position.z + 3.666) < 0.01:
					for key in tr.k:       # two drawers open against the spiral stair: they give only a little
						if absf(n.position.y - 0.5) < 0.05 or absf(n.position.y - 1.34) < 0.05:
							key[1] = lerpf(0.6861, key[1], 0.1)
							key[3] = lerpf(-3.6663, key[3], 0.1)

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
	for t in room.data.ix:
		var label := str(t.label)
		for s in t.steps:
			if label.begins_with("climb up to the top balcony"):
				# the top balcony is not built yet: the film climbed to it, and you dropped back 4.8 m when it ended
				s.erase("cam")
			elif label.begins_with("pull out A Lamp"):
				_nook_door(room, s)
			elif label.begins_with("lift the bench lid"):
				_bench_lid(room, s)
			elif label.begins_with("turn back the corner"):
				for tr in s.tracks:
					if tr.n == room.data.named.rugCorner:
						for key in tr.k:        # it turned under the boards instead of over on to the rug
							key[4] = -key[4]
							key[6] = -key[6]
	_lamps(room)
	_window_light(room)
	_bench_cushion(room)
	# the nook's favourite books stood sunk through their shelf, half of each below it
	for id in room.nodes:
		var n = room.nodes[id]
		if n is MeshInstance3D and n.mesh != null:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			if b.position.x > 11.7 and b.end.x < 11.9 and b.position.y < 6.0 and b.end.y > 6.04 and b.size.y < 0.3 and b.position.z < 7.0 and b.position.z > 5.6:
				var up := 6.041 - b.position.y
				n.global_position.y += up
				for t in room.data.ix:
					for s in t.steps:
						for tr in s.tracks:
							if tr.n == id:
								for key in tr.k:
									key[2] += up

## The reading lamps burned the tables to white while the furniture round them went to black. Their light is less than
## half as strong, and the room's own fill is raised: still deep night, with the chairs and lower shelves in it.
const LAMP := 5.0
static func _lamps(room: Node3D) -> void:
	room.tune = room.tune.duplicate()      # the fill is raised by night only (wing_library.gd mood()); golden hour was right
	var all: Array = room.data.lights.duplicate()
	for m in room.data.moods:
		all.append_array(m.lights.values())
	for t in room.data.ix:
		for s in t.steps:
			all.append_array(s.lights)
	for l in all:
		if absf(float(l.get("intensity", 0.0)) - 12.0) < 0.01 and l.get("type", "point") == "point":
			l.intensity = LAMP
	for l in room.data.lights:
		if absf(float(l.intensity) - LAMP) < 0.01:
			room.set_light(l.n, {"intensity": LAMP})

## A hard white light the same in every weather came level from the forest side (it rode in with a loaded model): it
## bleached the sides of the bookcases and, with no shadow, lit the insides of walls. The creator's choice (FWI-268):
## keep it as soft, cool window light, a third as strong, blue-grey, with a shadow so that it stops at walls. The window
## panes cast none, so it comes in through them. One shadow map over the whole room, not four, and only pieces a metre
## long or more cast into it (it is drawn afresh every frame): walls, floors, cases and tables, not each small thing.
const CASTS := 1 << 19      # the visual layer of the pieces that cast it
const WINDOW_LIGHT := "n1390"
const WINDOW_LOOK := {"color": [0.56, 0.68, 0.9], "intensity": 1.0, "shadow": true}
static func _window_light(room: Node3D) -> void:
	if not room.lights.has(WINDOW_LIGHT):
		return
	var all: Array = [room.data.lights.filter(func(l): return l.n == WINDOW_LIGHT)[0]]
	for m in room.data.moods:
		if m.lights.has(WINDOW_LIGHT):
			all.append(m.lights[WINDOW_LIGHT])
	for l in all:
		l.merge(WINDOW_LOOK, true)
	room.set_light(WINDOW_LIGHT, WINDOW_LOOK)
	var sun: DirectionalLight3D = room.lights[WINDOW_LIGHT]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26.0      # corner to corner of the library
	sun.shadow_blur = 2.0
	sun.shadow_caster_mask = CASTS
	for n in room.find_children("*", "GeometryInstance3D", true, false):
		if (n.global_transform * n.get_aabb()).get_longest_axis_size() >= 1.0:
			n.layers |= CASTS

## The secret bookcase swung straight round its hinge, out through the gallery's rail and through the cases either side.
## It comes straight out first, then turns aside, its near end sliding back into the doorway so its far end clears the rail.
static func _nook_door(room: Node3D, s: Dictionary) -> void:
	for tr in s.tracks:
		if tr.n != room.data.named.caseDoor:
			continue
		var keys := []
		for j in 25:
			var u := smoothstep(0.0, 1.0, j / 24.0)
			var out := clampf(u / 0.3, 0.0, 1.0) * 0.45
			var a := clampf((u - 0.3) / 0.7, 0.0, 1.0) * PI / 2.0
			var key: Array = tr.k[0].duplicate()
			key[0] = j * 2.1 / 24.0
			if j > 0:
				key[2] = 4.812      # a hair's play in the doorway, top and bottom
				key[9] = 0.99
			key[1] = 8.66 - out + 0.89 * sin(a)
			key[3] = 7.4 - 0.12 * sin(a)
			key[4] = 0.0
			key[5] = sin(a / 2.0)
			key[6] = 0.0
			key[7] = cos(a / 2.0)
			keys.append(key)
		tr.k = keys
	var g: Dictionary = room.data.grid
	var open: PackedByteArray = s.grid[1].to_ascii_buffer()
	for i in open.size():
		var p := Vector2(g.x0 + (i % int(g.nx)) * g.cell, g.z0 + (i / int(g.nx)) * g.cell)
		if p.x > 7.6 and p.x < 9.28 and p.y > 6.8 and p.y < 7.52:
			open[i] = 48      # where it stands when open
	s.grid[1] = open.get_string_from_ascii()

## The nook's bench lid turned about its middle, its front edge going down into the bench: hinge it at the back.
static func _bench_lid(room: Node3D, s: Dictionary) -> void:
	for tr in s.tracks:
		for key in tr.k:
			if absf(key[1] - 11.475) < 0.01:
				var a := absf(2.0 * atan2(key[4], key[7])) * 0.75
				key[4] = sin(a / 2.0)
				key[5] = 0.0
				key[6] = 0.0
				key[7] = cos(a / 2.0)
				key[2] = 5.262 + 0.225 * sin(a)
				key[3] = 8.0 - 0.225 * cos(a) - 0.16 * sin(a)      # clear of the wall behind, cushion and all

## and the cushion lay over the lid in one piece: the part on the lid lifts with it
static func _bench_cushion(room: Node3D) -> void:
	var lid: MeshInstance3D = null
	var pad: MeshInstance3D = null
	var pillow: MeshInstance3D = null
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			if b.get_center().distance_to(Vector3(11.475, 5.25, 7.775)) < 0.02:
				lid = n
			elif b.get_center().distance_to(Vector3(10.65, 5.3, 7.775)) < 0.02 and b.size.x > 2.6:
				pad = n
			elif b.get_center().distance_to(Vector3(11.0, 5.4, 7.87)) < 0.03:
				pillow = n
	if lid == null or pad == null:
		return
	var box: AABB = pad.global_transform * pad.mesh.get_aabb()
	var mat: Material = pad.get_active_material(0)
	var left := rounded_box(AABB(box.position, Vector3(10.985 - box.position.x, box.size.y, box.size.z)), 0.03)
	left.surface_set_material(0, mat)
	pad.global_transform = Transform3D()
	pad.mesh = left
	pad.material_override = null
	var part := rounded_box(AABB(Vector3(-0.475, 0.012, -0.22), Vector3(0.95, box.size.y - 0.012, 0.44)), 0.03)
	part.surface_set_material(0, mat)
	var over := MeshInstance3D.new()
	over.mesh = part
	over.name = "lid_cushion"
	lid.add_child(over)
	lid.position.y = 5.262
	if pillow != null:
		pillow.position.x -= 0.26
	for n in room.nodes.values():      # the pillow that lay on the lid would lift into the wall
		if n is MeshInstance3D and n.mesh != null and (n.global_transform * n.mesh.get_aabb()).get_center().distance_to(Vector3(11.6, 5.43, 7.87)) < 0.03:
			n.visible = false

static func _greenhouse(room: Node3D) -> void:
	_quiet_mortar(room)
	_low_wall(room)
	# you came in with a plant's leaves against your face: the same trapdoor's edge, turned to the open middle
	room.data.spawn = {"x": -0.5, "z": -2.0, "yaw": 2.75, "pitch": 0.04}
	# the dome crank's rim turned and its spokes and handle did not; and the two roof panels lay in the ribs they lift off
	for t in room.data.ix:
		if not str(t.label).begins_with("Crank the dome"):
			continue
		for s in t.steps:
			for tr in s.tracks:
				var n: Node3D = room.nodes.get(tr.n)
				if n == null:
					continue
				if absf(absf(tr.k[0][1]) - 2.21) < 0.01:
					for key in tr.k:
						key[2] += 0.05
					if not n.has_meta("out"):
						n.set_meta("out", true)
						n.position.y += 0.05
				elif n is MeshInstance3D and not n.has_meta("out"):
					n.set_meta("out", true)
					var rim: Vector3 = (n.global_transform * n.mesh.get_aabb()).get_center()
					for c in n.get_parent().get_children():
						if c is MeshInstance3D and c != n and (c.global_transform * c.mesh.get_aabb()).get_center().distance_to(rim) < 0.06:
							c.reparent(n)
	# "Gloves. MEANT. IT." hangs on the glove hooks turned to the glass, so the room reads it backwards: turn it round
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() == 1:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			var m: Material = n.get_active_material(0)
			if b.get_center().distance_to(Vector3(4.86, 1.63, 0.26)) < 0.25 and m is BaseMaterial3D and m.albedo_texture != null and b.size.y < 0.3:
				var c := b.get_center()
				n.global_transform = Transform3D(Basis(Vector3.UP, PI), c) * Transform3D(Basis(), -c) * n.global_transform
	# the hanging ring is winched down into the plants on their stands (web/towers/greenhouse.js lowerRing): stop it
	# 1.25 m higher, and lay the chains from the dome to the ring again for the new height, as lowerRing does
	const LOW := 3.45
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
