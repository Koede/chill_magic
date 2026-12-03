extends Node
## Measures what passes through what, on the real meshes, and photographs each hit (scripts/clip_check.gd drives it).
##  - bodies: from the bone inside her to points of her skin, hair and clothes: where that short line meets a piece of the
##    room, or the other one, that piece is inside her, and the rest of the line is how deep. Bones that cross it count too.
##  - camera: short lines out from your eyes past the corners of the near plane.
##  - moving furniture: edges of each moving piece against everything that does not move with it.

const NEAR := 0.075            # the near plane's corners are 0.052 m from your eyes: anything nearer than this shows its inside
const DEEP := 0.02             # skin this far inside something is a hit (less is contact)
const POINTS := 2200           # skin points looked at on each of them
const BONES := [["J_Bip_C_Hips", "J_Bip_C_Spine"], ["J_Bip_C_Spine", "J_Bip_C_Chest"], ["J_Bip_C_Chest", "J_Bip_C_UpperChest"],
	["J_Bip_C_UpperChest", "J_Bip_C_Neck"], ["J_Bip_C_Neck", "J_Bip_C_Head"], ["J_Bip_C_Head", ""],
	["J_Bip_L_UpperArm", "J_Bip_L_LowerArm"], ["J_Bip_L_LowerArm", "J_Bip_L_Hand"], ["J_Bip_L_Hand", "J_Bip_L_Middle1"],
	["J_Bip_R_UpperArm", "J_Bip_R_LowerArm"], ["J_Bip_R_LowerArm", "J_Bip_R_Hand"], ["J_Bip_R_Hand", "J_Bip_R_Middle1"],
	["J_Bip_L_UpperLeg", "J_Bip_L_LowerLeg"], ["J_Bip_L_LowerLeg", "J_Bip_L_Foot"], ["J_Bip_L_Foot", "J_Bip_L_ToeBase"],
	["J_Bip_R_UpperLeg", "J_Bip_R_LowerLeg"], ["J_Bip_R_LowerLeg", "J_Bip_R_Foot"], ["J_Bip_R_Foot", "J_Bip_R_ToeBase"]]
const DIRS := [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1], [0.5, 0.5], [-0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]]

var room
var t
var folk
var section := ""
var tag := ""
var moment := ""
var pieces := []              # every mesh of the room: {m, tri, box (its own), name}
var bodies := {}              # who -> what is needed to measure her
var watch_folk := false
var watch_camera := false
var watch_skip := 6           # look every so many frames
var frame := 0
var hits := {}                # "moment | who | piece" -> the worst of it
var looks := 0
var eye_vp: SubViewport
var eye: Camera3D
var mark: MeshInstance3D
var taking := false
var n_photo := 0

func setup(r) -> void:
	room = r
	t = r.together
	folk = r.folk
	process_priority = 1000      # after everyone is posed
	_index()
	for who in folk.figures:
		_body(who)
	_eye()

func _index() -> void:
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not (mi.mesh is ArrayMesh or mi.mesh is PrimitiveMesh) or mi.mesh is QuadMesh or _of_person(mi) or mi.get_world_3d() != room.get_world_3d():
			continue
		pieces.append({"m": mi, "tri": null, "box": mi.get_aabb(), "name": _name(mi)})

func _of_person(mi: Node) -> bool:
	if room.player.is_ancestor_of(mi):
		return true
	for p in room.data.people:
		if room.nodes.has(p.node) and room.nodes[p.node].is_ancestor_of(mi):
			return true
	for f in folk.figures.values():
		if f.node.is_ancestor_of(mi):
			return true
	return false

func _name(mi: MeshInstance3D) -> String:
	var m := mi.get_active_material(0) if mi.mesh.get_surface_count() > 0 else null
	var up := mi.get_parent()
	return "%s<%s(%s)" % [mi.name, up.name if up else "", m.resource_name if m else ""]

func _tri(p: Dictionary) -> TriangleMesh:
	if p.tri == null:
		p.tri = p.m.mesh.generate_triangle_mesh()
		if p.tri == null:
			p.tri = false
	return p.tri if p.tri is TriangleMesh else null

func _body(who: String) -> void:
	var f: Dictionary = folk.figures[who]
	var skel: Skeleton3D = f.skel
	var rest := []
	for i in skel.get_bone_count():
		rest.append(skel.get_bone_global_rest(i))
	var axes := []
	for b in BONES:
		var i := skel.find_bone(b[0])
		var j := skel.find_bone(b[1]) if b[1] != "" else -1
		if i < 0:
			continue
		var a: Vector3 = rest[i].origin
		axes.append([i, j, a, rest[j].origin if j >= 0 else a + Vector3(0, 0.14, 0), rest[i].affine_inverse()])
	var all := []
	var meshes := []
	for mi: MeshInstance3D in f.node.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh is ArrayMesh or mi.skin == null or not mi.is_visible_in_tree():
			continue
		meshes.append(mi)
		var bind := {}
		for k in mi.skin.get_bind_count():
			var bi: int = mi.skin.get_bind_bone(k)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(k))
			bind[k] = [bi, mi.skin.get_bind_pose(k)]
		for s in mi.mesh.get_surface_count():
			var arrays: Array = mi.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones = arrays[Mesh.ARRAY_BONES]
			var weights = arrays[Mesh.ARRAY_WEIGHTS]
			if bones == null or arrays[Mesh.ARRAY_INDEX] == null:
				continue
			var mat: Material = mi.get_active_material(s)
			var per: int = bones.size() / maxi(1, points.size())
			var seen := {}
			# one point in every small cube, so that thick and thin parts are looked at alike
			for q in arrays[Mesh.ARRAY_INDEX]:
				var key := Vector3i((points[q] / 0.012).round())
				if seen.has(key):
					continue
				seen[key] = true
				var ws := []
				for w in per:
					var wt: float = weights[q * per + w]
					if wt > 0.08:
						var b: Array = bind[bones[q * per + w]]
						ws.append([b[0], b[1] * points[q], wt])
				if not ws.is_empty():
					all.append([ws, mat.resource_name if mat else ""])
	var total := all.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in mini(POINTS, total):
		var j := rng.randi_range(i, total - 1)
		var keep = all[i]
		all[i] = all[j]
		all[j] = keep
	var pts := all.slice(0, POINTS)
	for p in pts:      # each point's nearest bone line, at rest
		var at := _skinned(p[0], rest)
		var near := 1e9
		p.resize(4)
		for ax in axes:
			var c: Vector3 = Geometry3D.get_closest_point_to_segment(at, ax[2], ax[3])
			if c.distance_to(at) < near:
				near = c.distance_to(at)
				p[2] = ax[0]
				p[3] = ax[4] * c
	bodies[who] = {"pts": pts, "axes": axes, "skel": skel, "meshes": meshes}
	print("%s: %d points of %d, %d meshes" % [who, pts.size(), total, meshes.size()])

func _skinned(ws: Array, glob: Array) -> Vector3:
	var out := Vector3()
	var sum := 0.0
	for w in ws:
		out += (glob[w[0]] * (w[1] as Vector3)) * float(w[2])
		sum += w[2]
	return out / sum

func pose_of(who: String) -> Dictionary:
	var b: Dictionary = bodies[who]
	var skel: Skeleton3D = b.skel
	var glob := []
	for i in skel.get_bone_count():
		glob.append(skel.global_transform * skel.get_bone_global_pose(i))
	var a := PackedVector3Array()
	var z := PackedVector3Array()
	var box := AABB(glob[b.axes[0][0]].origin, Vector3.ZERO)
	for p in b.pts:
		var v := _skinned(p[0], glob)
		z.append(v)
		a.append(glob[p[2]] * (p[3] as Vector3))
		box = box.expand(v)
	return {"a": a, "z": z, "box": box, "glob": glob}

# ---------------------------------------------------------------- looking
func _process(_dt: float) -> void:
	frame += 1
	if taking or frame % watch_skip != 0 or t.dim > 0.7:
		return
	if watch_folk:
		look_folk()
	if watch_camera:
		look_camera()

# without a renderer a skinned mesh cannot be baked, so nothing of theirs can be measured (clip_check.gd fails it)
func blind() -> bool:
	return DisplayServer.get_name() == "headless"

func _baked(m: MeshInstance3D, who: String) -> ArrayMesh:
	if blind() or not m.is_visible_in_tree():
		return null
	bodies[who].skel.force_update_all_bone_transforms()
	return m.bake_mesh_from_current_skeleton_pose()

func look_folk() -> void:
	looks += 1
	var poses := {}
	for who in bodies:
		poses[who] = pose_of(who)
	for who in bodies:
		var p: Dictionary = poses[who]
		for piece in pieces:
			var mi: MeshInstance3D = piece.m
			if not is_instance_valid(mi) or not mi.is_visible_in_tree():
				continue
			var box: AABB = (mi.global_transform * piece.box).grow(0.005)
			if box.intersects(p.box):
				segments(who, p, piece.name, _tri(piece), mi.global_transform, box)
		var o: String = "juniper" if who == "elenwe" else "elenwe"
		if bodies.has(o) and p.box.intersects(poses[o].box):
			for m: MeshInstance3D in bodies[o].meshes:
				var baked := _baked(m, o)
				if baked == null:
					continue
				var box: AABB = m.global_transform * baked.get_aabb()
				if box.intersects(p.box):
					segments(who, p, "her:" + o, baked.generate_triangle_mesh(), m.global_transform, box)

func segments(who: String, p: Dictionary, name_: String, tri: TriangleMesh, xf: Transform3D, box: AABB) -> void:
	if tri == null or absf(xf.basis.determinant()) < 1e-12:
		return
	var inv := xf.affine_inverse()
	var worst := 0.0
	var at := Vector3()
	var what := ""
	var count := 0
	for i in p.a.size():
		var a: Vector3 = p.a[i]
		var z: Vector3 = p.z[i]
		if not box.intersects_segment(a, z) or a.distance_squared_to(z) > 0.12:
			continue
		var r := tri.intersect_segment(inv * a, inv * z)
		if r.is_empty():
			continue
		var h: Vector3 = xf * (r.position as Vector3)
		var d := h.distance_to(z)
		if d > 0.006:
			count += 1
		if d > worst:
			worst = d
			at = h
			what = bodies[who].pts[i][1]
	var through := 0
	for ax in bodies[who].axes:
		var a: Vector3 = p.glob[ax[0]].origin
		var z: Vector3 = p.glob[ax[1]].origin if ax[1] >= 0 else p.glob[ax[0]] * Vector3(0, 0.14, 0)
		if box.intersects_segment(a, z):
			var r := tri.intersect_segment(inv * a, inv * z)
			if not r.is_empty():
				through += 1
				at = xf * (r.position as Vector3)
				what = bodies[who].skel.get_bone_name(ax[0])
	if (worst > DEEP and count > 1) or through > 0:
		hit(who, name_, worst + (0.1 if through else 0.0), count, through, at, what)

func look_camera() -> void:
	looks += 1
	var me: Camera3D = room.player
	var b := me.global_basis
	var h := tan(deg_to_rad(me.fov) * 0.5)
	var w := h * 16.0 / 9.0
	var rays := []
	for d in DIRS:
		rays.append((-b.z + b.x * float(d[0]) * w + b.y * float(d[1]) * h).normalized())
	for d in [b.x, -b.x, b.y, -b.y, b.z]:
		rays.append(d)
	for piece in pieces:
		var mi: MeshInstance3D = piece.m
		if not is_instance_valid(mi) or not mi.is_visible_in_tree():
			continue
		if (mi.global_transform * piece.box).grow(NEAR).has_point(me.global_position):
			_rays(piece.name, _tri(piece), mi.global_transform, me.global_position, rays)
	for who in bodies:
		if t.head_of(who).distance_to(me.global_position) > 2.0:
			continue
		for m: MeshInstance3D in bodies[who].meshes:
			var baked := _baked(m, who)
			if baked != null and (m.global_transform * baked.get_aabb()).grow(NEAR).has_point(me.global_position):
				_rays("her:" + who, baked.generate_triangle_mesh(), m.global_transform, me.global_position, rays)

func _rays(name_: String, tri: TriangleMesh, xf: Transform3D, from: Vector3, rays: Array) -> void:
	if tri == null or absf(xf.basis.determinant()) < 1e-12:
		return
	var inv := xf.affine_inverse()
	var near := NEAR
	for r in rays:
		var got := tri.intersect_segment(inv * from, inv * (from + (r as Vector3) * NEAR))
		if not got.is_empty():
			near = minf(near, (xf * (got.position as Vector3)).distance_to(from))
	if near < NEAR:
		hit("camera", name_, NEAR - near + 0.001, 1, 0, from, "near plane")

# ---------------------------------------------------------------- moving pieces
func under(n: Node, list: Array) -> bool:
	for m in list:
		if m == n or m.is_ancestor_of(n):
			return true
	return false

func sweep(k: String, movers: Array, u: float) -> void:
	for piece in pieces:
		var mi: MeshInstance3D = piece.m
		if not is_instance_valid(mi) or not mi.is_visible_in_tree() or not under(mi, movers):
			continue
		var xf := mi.global_transform
		if absf(xf.basis.determinant()) < 1e-9:
			continue
		var box: AABB = xf * piece.box
		for other in pieces:
			var o: MeshInstance3D = other.m
			if is_instance_valid(o) and o.is_visible_in_tree() and not under(o, movers) and (o.global_transform * other.box).intersects(box):
				moment = k
				_edges(piece, other, u)
		for who in bodies:
			var p := pose_of(who)
			if p.box.intersects(box):
				moment = k + " while she is at home"
				segments(who, p, piece.name, _tri(piece), xf, box.grow(0.005))

func _edges(piece: Dictionary, other: Dictionary, u: float) -> void:
	var tri := _tri(other)
	var oxf: Transform3D = other.m.global_transform
	if tri == null or absf(oxf.basis.determinant()) < 1e-9:
		return
	var local: Transform3D = oxf.affine_inverse() * piece.m.global_transform
	var faces: PackedVector3Array = piece.m.mesh.get_faces()
	var step := maxi(1, faces.size() / 3 / 1200) * 3
	var count := 0
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in range(0, faces.size(), step):
		for e in 3:
			var r := tri.intersect_segment(local * faces[i + e], local * faces[i + (e + 1) % 3])
			if not r.is_empty():
				var h: Vector3 = oxf * (r.position as Vector3)
				count += 1
				lo = lo.min(h)
				hi = hi.max(h)
	if count > 3:
		# the second longest side of where they cross: a rim touching is thin, a piece going through is not
		var size := hi - lo
		var sides := [size.x, size.y, size.z]
		sides.sort()
		if sides[1] > 0.012:
			hit(piece.name, other.name, sides[1], count, 0, (lo + hi) * 0.5, "u %.2f" % u)

# ---------------------------------------------------------------- what was found
func hit(who: String, what: String, deep: float, count: int, through: int, at: Vector3, part: String) -> void:
	var key := "%s | %s | %s" % [moment, who, what]
	var was: Dictionary = hits.get(key, {"deep": 0.0, "frames": 0, "photos": [], "shot": 0.0})
	was.frames += 1
	if deep > was.deep:
		was.deep = deep
		was.count = count
		was.through = through
		was.at = at
		was.part = part
	hits[key] = was
	if deep > was.shot + 0.02 and was.photos.size() < 2 and n_photo < 160:
		_photo(was, at, deep)

func _photo(h: Dictionary, at: Vector3, deep: float) -> void:
	if DisplayServer.get_name() == "headless" or taking:
		return
	taking = true
	n_photo += 1
	var file := "%s_%03d" % [tag, n_photo]
	h.photos.append(file)
	h.shot = deep
	mark.global_position = at
	mark.visible = true
	await _shoot("res://shots/clip/%s.jpg" % file, _vantage(at), at)
	mark.visible = false
	var mine := get_viewport().get_texture().get_image()
	mine.resize(720, 405)
	mine.save_jpg("res://shots/clip/%s_eyes.jpg" % file, 0.8)
	taking = false

func _shoot(path: String, from: Vector3, to: Vector3) -> void:
	eye.global_position = from
	eye.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.RIGHT)
	eye_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	eye_vp.get_texture().get_image().save_jpg(path, 0.85)

func snap(name_: String, from: Vector3, look: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	while taking:
		await get_tree().process_frame
	taking = true
	await _shoot("res://shots/clip/look_%s_%s.jpg" % [tag, name_], from, look)
	taking = false

# all round her, for judging by eye
func around(name_: String, who: String) -> void:
	var h: Vector3 = t.head_of(who)
	var mid := Vector3(h.x, h.y - 0.35, h.z)
	for i in 4:
		var a := i * PI / 2 + 0.5
		await snap("%s_%s_%d" % [name_, who, i], mid + Vector3(sin(a) * 0.95, 0.35, cos(a) * 0.95), mid)

func _eye() -> void:
	eye_vp = SubViewport.new()
	eye_vp.size = Vector2i(640, 480)
	eye_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(eye_vp)
	eye_vp.world_3d = get_viewport().find_world_3d()
	eye = Camera3D.new()
	eye.fov = 60
	eye.near = 0.02
	eye_vp.add_child(eye)
	var ball := SphereMesh.new()
	ball.radius = 0.005
	ball.height = 0.01
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0, 1)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mark = MeshInstance3D.new()
	mark.mesh = ball
	mark.material_override = mat
	mark.visible = false
	room.add_child(mark)

# somewhere that sees this place, with nothing of the room in between
func _vantage(at: Vector3, far := 0.75) -> Vector3:
	var to := Vector3(room.data.centre[0], at.y, room.data.centre[2]) - at
	var base := atan2(to.x, to.z) if to.length() > 0.05 else 0.0
	for reach in [far, far * 0.6]:
		for up in [0.45, 0.1, 0.9, 1.35]:
			for turn in [0.0, 0.7, -0.7, 1.5, -1.5, 2.3, -2.3, PI]:
				var d := Vector3(sin(base + turn) * cos(up), sin(up), cos(base + turn) * cos(up))
				if not blocked(at + d * 0.06, at + d * reach):
					return at + d * reach
	return at + Vector3(sin(base), 0.6, cos(base)) * far

func blocked(a: Vector3, b: Vector3) -> bool:
	for piece in pieces:
		var mi: MeshInstance3D = piece.m
		if not is_instance_valid(mi) or not mi.is_visible_in_tree():
			continue
		var xf := mi.global_transform
		if not (xf * piece.box).grow(0.005).intersects_segment(a, b):
			continue
		var tri := _tri(piece)
		if tri != null and absf(xf.basis.determinant()) > 1e-12:
			var inv := xf.affine_inverse()
			if not tri.intersect_segment(inv * a, inv * b).is_empty():
				return true
	return false

func report(tag: String) -> void:
	var rows := hits.keys()
	rows.sort_custom(func(a, b): return hits[a].deep > hits[b].deep)
	var text := "# %s\n\n%d looks, %d hits\n\n" % [tag, looks, rows.size()]
	for k in rows:
		var h: Dictionary = hits[k]
		text += "- %.1f cm, %d points, %d bones, %d frames: %s  (%s, at %.2f %.2f %.2f) %s\n" % [h.deep * 100.0, h.count, h.through, h.frames, k, h.part, h.at.x, h.at.y, h.at.z, " ".join(PackedStringArray(h.photos))]
	FileAccess.open("res://shots/clip/%s.md" % tag, FileAccess.WRITE).store_string(text)
	print(text)
