extends SceneTree
## Does anything hang in the air? All the rooms in one launch:
##   godot --headless --path . -s res://scripts/float_check.gd -- --floattest [--rooms=main,attic]
## Every visible mesh is tried for touch: short lines go out six ways from points spread over its surface (and from its
## neighbours' surfaces into it). Things that touch one another make a group; a group in which nothing is part of the
## building (nothing BUILT long) is held up by nothing, and is named. Some are meant to fly: the list is for judging.

const REACH := 0.025      # metres: nearer than this counts as touching
const BUILT := 1.5        # metres: walls, floors, beds and tables; whatever touches one of these is held
const POINTS := 48

var bad := 0

func _init() -> void:
	_go()

func _go() -> void:
	await process_frame
	var rooms: Array = ["main", "bath"]
	for f in DirAccess.get_files_at("res://scenes/wings"):
		if f.trim_suffix(".remap").ends_with(".tscn"):
			rooms.append(f.trim_suffix(".remap").trim_suffix(".tscn"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rooms="):
			rooms = Array(a.trim_prefix("--rooms=").split(",", false))
	for r in rooms:
		var path: String = "res://main.tscn" if r == "main" else "res://scenes/bath.tscn" if r == "bath" else "res://scenes/wings/%s.tscn" % r
		var room: Node = load(path).instantiate()
		root.add_child(room)
		for i in 130:
			await process_frame
		_room(r, room)
		room.queue_free()
		for i in 3:
			await process_frame
	quit(1 if bad else 0)

func _room(r: String, room: Node) -> void:
	var items := []      # {m, box, tri, points}
	var shapes := {}     # mesh -> [triangle mesh, points over it]
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or _no_body(m):
			continue
		if not shapes.has(m.mesh):
			var faces: PackedVector3Array = m.mesh.get_faces()
			var pts := PackedVector3Array()
			var step := maxi(1, faces.size() / 3 / POINTS)
			for i in range(0, faces.size() - 2, 3 * step):
				pts.append((faces[i] + faces[i + 1] + faces[i + 2]) / 3.0)
				pts.append(faces[i])
			shapes[m.mesh] = [m.mesh.generate_triangle_mesh(), pts]
		if shapes[m.mesh][0] == null:
			continue
		var t := m.global_transform
		items.append({"m": m, "t": t, "inv": t.affine_inverse(), "box": (t * m.get_aabb()).grow(REACH), "tri": shapes[m.mesh][0], "points": shapes[m.mesh][1]})
	# neighbours by a coarse grid, so only things near one another are tried
	var cells := {}
	var big := []
	for i in items.size():
		var b: AABB = items[i].box
		if b.get_longest_axis_size() > 4.0:
			big.append(i)
			continue
		for x in range(floori(b.position.x), floori(b.end.x) + 1):
			for y in range(floori(b.position.y), floori(b.end.y) + 1):
				for z in range(floori(b.position.z), floori(b.end.z) + 1):
					cells.get_or_add(Vector3i(x, y, z), []).append(i)
	var group := range(items.size())
	var near := {}
	for list in cells.values():
		for i in list:
			var s: Dictionary = near.get_or_add(i, {})
			for j in list:
				s[j] = true
	var held := {}
	for i in items.size():
		if items[i].box.get_longest_axis_size() >= BUILT:
			held[i] = true
	for i in items.size():
		var a: Dictionary = items[i]
		var others: Array = near.get(i, {}).keys()
		others.append_array(big)
		if big.has(i):
			continue
		for j in others:
			if j == i or _find(group, i) == _find(group, j):
				continue
			var b: Dictionary = items[j]
			if not a.box.intersects(b.box):
				continue
			if _touch(a, b) or _touch(b, a):
				group[_find(group, i)] = _find(group, j)
	var anchored := {}
	for i in held:
		anchored[_find(group, i)] = true
	var loose := {}
	for i in items.size():
		var g := _find(group, i)
		if not anchored.has(g):
			loose.get_or_add(g, []).append(i)
	for g in loose.values():
		var box: AABB = items[g[0]].box
		var names := []
		for i in g:
			box = box.merge(items[i].box)
			if names.size() < 3:
				var m: MeshInstance3D = items[i].m
				names.append("%s/%s" % [m.get_parent().name, m.name])
		if box.get_longest_axis_size() < 0.09:
			continue      # motes, sparks and crumbs
		bad += 1
		print("FAIL %s: nothing holds up  %.2f x %.2f x %.2f at %.2v, %d parts: %s" % [r, box.size.x, box.size.y, box.size.z, box.get_center(), g.size(), ", ".join(PackedStringArray(names))])
	print("looked at %s: %d meshes" % [r, items.size()])

func _find(group: Array, i: int) -> int:
	while group[i] != i:
		group[i] = group[group[i]]
		i = group[i]
	return i

# light, glows, smoke and rain have no body to rest on anything
func _no_body(m: MeshInstance3D) -> bool:
	for i in m.mesh.get_surface_count():
		var x := m.get_active_material(i)
		if x is ShaderMaterial and x.shader != null and (x.shader.code.contains("blend_add") or x.shader.code.contains("billboard")):
			return true
		if x is BaseMaterial3D and (x.blend_mode == BaseMaterial3D.BLEND_MODE_ADD or x.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED):
			return true
	return false

func _touch(a: Dictionary, b: Dictionary) -> bool:
	var box: AABB = b.box
	for p: Vector3 in a.points:
		var w: Vector3 = a.t * p
		if not box.has_point(w):
			continue
		for d in [Vector3.UP, Vector3.RIGHT, Vector3.BACK]:
			if not b.tri.intersect_segment(b.inv * (w - d * REACH), b.inv * (w + d * REACH)).is_empty():
				return true
	return false
