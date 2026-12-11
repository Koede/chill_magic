extends SceneTree
## Every fire in every room, looked at from in front: does it burn upwards, and what is drawn in front of it?
## All the rooms in one launch:
##   godot --headless --path . -s res://scripts/fire_check.gd -- --firetest [--rooms=main,dining-hall]
## For each mesh with the flame shader: the shader's flames rise from v 0, so that edge must be the lower one; then
## sight lines go from a person's place in front of it to the body of the flame, and whatever they hit on the way is named.

const SHADER := "fire.gdshader"
const COVERED := 0.04      # a twentieth of the flame hidden is already something you see
const OUT_FRONT := 0.2     # metres from the fire: further out than this is not part of it
const BUILT := 1.0         # metres: anything longer is the room, not a thing left in the way

var bad := 0
var cache := {}

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + ("" if good else "  " + str(about)))
	if not good:
		bad += 1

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
	var seen := 0
	for r in rooms:
		var path: String = "res://main.tscn" if r == "main" else "res://scenes/bath.tscn" if r == "bath" else "res://scenes/wings/%s.tscn" % r
		var room: Node = load(path).instantiate()
		root.add_child(room)
		for i in 130:      # things set on hearths arrive a little after the room
			await process_frame
		var meshes := []
		var fires := []
		for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree():
				continue
			if _is_fire(m):
				fires.append(m)
			elif not _see_through(m):
				meshes.append(m)
		var k := 0
		for fire: MeshInstance3D in fires:
			k += 1
			seen += 1
			_look(r, k, fire, meshes)
		print("looked at %s: %d fires %s" % [r, fires.size(), "; ".join(PackedStringArray(fires.map(func(f): return "%.2v" % (f.global_transform * f.get_aabb()).size)))])
		cache.clear()
		room.queue_free()
		for i in 3:
			await process_frame
	ok("there were fires to look at", seen > 0, rooms)
	quit(1 if bad else 0)

func _materials(m: MeshInstance3D) -> Array:
	var out := []
	for i in m.mesh.get_surface_count():
		out.append(m.get_active_material(i))
	return out

func _is_fire(m: MeshInstance3D) -> bool:
	return _materials(m).any(func(x): return x is ShaderMaterial and x.shader != null and x.shader.resource_path.ends_with(SHADER))

# glass, glows, water and the like are looked through
func _see_through(m: MeshInstance3D) -> bool:
	return _materials(m).all(func(x):
		if x is BaseMaterial3D:
			return x.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
		return x is ShaderMaterial and x.shader != null and (x.shader.code.contains("ALPHA =") or x.shader.code.contains("blend_add")))

func _look(r: String, k: int, fire: MeshInstance3D, meshes: Array) -> void:
	var t := fire.global_transform
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	var n_low := 0
	var n_high := 0
	for s in fire.mesh.get_surface_count():
		var a := fire.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for i in v.size():
			if uv[i].y < 0.5:
				low += t * v[i]
				n_low += 1
			else:
				high += t * v[i]
				n_high += 1
	var name_ := "%s fire %d" % [r, k]
	var at: Vector3 = t * fire.get_aabb().get_center()
	if (t * fire.get_aabb()).size.y < 0.02:
		print("note: %s lies flat at %.2v" % [name_, at])
		return
	ok(name_ + " burns upwards", n_low > 0 and n_high > 0 and low.y / n_low < high.y / n_high, "upside down at %s" % at)
	# two things to look for: the body of the flame covered by anything, and anything standing out in front of the fire
	# (logs and the fire basket sit right at it, so they may hide its foot)
	var corner: PackedVector3Array = fire.mesh.get_faces()
	var face: Vector3 = (t.basis * (corner[1] - corner[0])).cross(t.basis * (corner[2] - corner[0]))
	face.y = 0.0
	if face.length() < 0.0001:
		return      # lying flat: there is no front to look from
	face = face.normalized()
	# half as wide again as the flame, since the hearth round it is wider than it is
	var right := face.cross(Vector3.UP)
	var size: Vector3 = (t * fire.get_aabb()).size
	var wide := absf(size.x * right.x) + absf(size.z * right.z)
	var points := []      # [point, is it the body]
	for u in [-0.75, -0.6, -0.45, -0.3, -0.15, 0.0, 0.15, 0.3, 0.45, 0.6, 0.75]:
		for w in [0.01, 0.08, 0.16, 0.24, 0.34, 0.44, 0.54]:
			points.append([at + right * u * wide + Vector3.UP * (w - 0.5) * size.y, w > 0.3 and absf(u) <= 0.15])
	# the side you can stand on is the one less walled in; there, from a crouch and standing, straight and from either side
	var views := []
	var bodies := maxi(1, points.filter(func(q): return q[1]).size())
	for side in [1.0, -1.0]:
		var what := {}
		var sum := 0
		var body_worst := 0.0
		var front_worst := 0.0
		for turn in [-0.4, 0.0, 0.4]:
			for up in [0.1, 0.45, 0.9]:
				var one := [0, 0, what]      # body points hidden, points with something out in front, what
				_hidden(at + face.rotated(Vector3.UP, turn) * side * 1.3 + Vector3.UP * up, at, face, points, meshes, one)
				sum += one[0] + one[1]
				body_worst = maxf(body_worst, float(one[0]) / bodies)
				front_worst = maxf(front_worst, float(one[1]) / points.size())
		var eye: Vector3 = at + face * side * 1.3 + Vector3.UP * 0.45
		views.append([sum, body_worst, front_worst, what, _walled(eye, at, meshes)])
	# a side whose way to the fire is through a wall (the hearth's back, in the wall) is not a place anyone stands: it only
	# counts when both are walled
	var open_views: Array = views.filter(func(q): return not q[4])
	if open_views.is_empty():      # a plane across the hearth, crossing the front one: its faces look into the jambs, nobody stands there
		print("note: %s is a plane across the hearth, walled in on both faces; its front plane is the one looked at" % name_)
		return
	var view: Array = open_views[0]
	for q in open_views:
		if q[0] < view[0]:
			view = q
	var body: float = view[1]
	var front: float = view[2]
	ok(name_ + " has nothing in front of it", body <= COVERED and front <= COVERED,
		"%d%% of the flame's body hidden, %d%% crossed by things out in front, at %.2v: %s" % [roundi(body * 100.0), roundi(front * 100.0), at, "; ".join(PackedStringArray(view[3].keys()))])

## does the straight way from the fire out to this eye go through something built (a wall, a chimney breast)?
func _walled(eye: Vector3, at: Vector3, meshes: Array) -> bool:
	var end: Vector3 = at.lerp(eye, 0.985)
	var start: Vector3 = at.lerp(eye, 0.12)      # clear of the fire's own opening
	for m: MeshInstance3D in meshes:
		var box: AABB = m.global_transform * m.get_aabb()
		if box.get_longest_axis_size() < BUILT:
			continue
		var inv := m.global_transform.affine_inverse()
		var a: Vector3 = inv * start
		var b: Vector3 = inv * end
		if m.get_aabb().intersects_segment(a, b) == null:
			continue
		if not cache.has(m.mesh):
			cache[m.mesh] = m.mesh.generate_triangle_mesh()
		if cache[m.mesh] != null and not cache[m.mesh].intersect_segment(a, b).is_empty():
			return true
	return false

# adds to `all` what is hidden from this eye, and by what
func _hidden(eye: Vector3, at: Vector3, face: Vector3, points: Array, meshes: Array, all: Array) -> void:
	for q in points:
		var end: Vector3 = eye.lerp(q[0], 0.985)
		var body := false
		var front := false
		for m: MeshInstance3D in meshes:
			var inv := m.global_transform.affine_inverse()
			var a: Vector3 = inv * eye
			var b: Vector3 = inv * end
			if m.get_aabb().intersects_segment(a, b) == null:
				continue
			if not cache.has(m.mesh):
				cache[m.mesh] = m.mesh.generate_triangle_mesh()
			if cache[m.mesh] == null:
				continue
			var hit: Dictionary = cache[m.mesh].intersect_segment(a, b)
			if hit.is_empty():
				continue
			var out := absf((m.global_transform * hit.position - at).dot(face)) > OUT_FRONT
			var box: AABB = m.global_transform * m.get_aabb()
			out = out and box.get_longest_axis_size() < BUILT      # jambs, mantels and walls are the hearth itself
			if not (out or q[1]):
				continue
			body = body or q[1]
			front = front or out
			all[2]["%s (%.2f x %.2f x %.2f at %.2v)" % [m.name, box.size.x, box.size.y, box.size.z, box.get_center()]] = true
		all[0] += int(body)
		all[1] += int(front)
