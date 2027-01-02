extends Node
## The familiars, alive: Pip the cat and Bartleby the owl (design bible row 65: nothing with a face is a statue). Their files
## are single meshes with no bones, so as one is placed this lays a small skeleton in it, by the points in KINDS, and then
## breathes it, turns its head and ears, and minds its tail or wings. Added as a child of the figure, as npc_idle.gd is for
## people, and spoken to the same way: speak(text), regard(who, secs). A new mesh needs new points here and nothing else.
## Both files face +Z, metres. A file that brings its own skeleton is left alone (has() says no).

const KINDS := {
	"pip": {
		"bones": {"body": Vector3(0, 0.06, -0.09), "ribs": Vector3(0.01, 0.13, -0.04), "head": Vector3(0.012, 0.222, 0.03),
			"ear_L": Vector3(0.05, 0.305, 0.06), "ear_R": Vector3(-0.03, 0.305, 0.06),
			"tail_0": Vector3(0.02, 0.015, -0.165), "tail_1": Vector3(0.07, 0.015, -0.11), "tail_2": Vector3(0.083, 0.015, -0.05), "tail_3": Vector3(0.078, 0.015, 0.0)},
		"tail_end": Vector3(0.066, 0.015, 0.04),
		"turn": 1.0, "up": 0.45, "quick": 9.0, "breath": 2.9, "deep": 0.022, "drowsy": 0.34},
	"bartleby": {
		"bones": {"body": Vector3(0, 0.05, 0.0), "ribs": Vector3(0, 0.19, 0.0), "head": Vector3(0, 0.335, 0.025),
			"wing_L": Vector3(0.125, 0.34, 0.0), "wing_R": Vector3(-0.125, 0.34, 0.0)},
		"turn": 2.2, "up": 0.5, "quick": 13.0, "breath": 3.6, "deep": 0.016, "drowsy": 0.12},
}
const PARENT := {"ear_L": "head", "ear_R": "head", "tail_1": "tail_0", "tail_2": "tail_1", "tail_3": "tail_2"}
const SEE := 3.6               # metres it minds you from
const FAR := 14.0              # and past which it is not worth a bone

var kind := ""
var k := {}
var skel: Skeleton3D
var b := {}                    # bone name -> index
var t := randf() * 20.0
var base_yaw := 0.0            # as npc_idle.gd has it; a familiar turns its head and not itself
var aim := Vector2.ZERO        # where its head is going, yaw and pitch from straight ahead
var head := Vector2.ZERO
var vel := Vector2.ZERO
var tilt := 0.0                # the head on one side: an owl working you out
var tilt_to := 0.0
var awake := 0.4               # 0 dozing, 1 all there
var hold := 0.0                # seconds until it looks somewhere else
var minding := false           # looking at you
var who: Node3D                # regard(): someone it was told to look at
var who_for := 0.0
var talk := 0.0
var ear := {"ear_L": 0.0, "ear_R": 0.0}
var ear_in := 2.0
var flick := 1.0e9             # seconds since the tail last flicked, or the wings were last settled
var flick_in := 4.0

static func has(id: String, figure: Node) -> bool:
	return KINDS.has(id) and figure != null and figure.find_children("*", "Skeleton3D", true, false).is_empty()

func start(id: String, figure: Node3D) -> void:
	kind = id
	k = KINDS[id]
	base_yaw = figure.rotation.y
	skel = Skeleton3D.new()
	skel.name = "Bones"
	figure.add_child(skel)
	for n: String in k.bones:
		b[n] = skel.add_bone(n)
		var at: Vector3 = k.bones[n]
		if PARENT.has(n):
			skel.set_bone_parent(b[n], b[PARENT[n]])
			at -= k.bones[PARENT[n]]
		skel.set_bone_rest(b[n], Transform3D(Basis.IDENTITY, at))
	skel.reset_bone_poses()
	var skin := Skin.new()
	for n: String in k.bones:
		skin.add_bind(b[n], Transform3D(Basis.IDENTITY, -(k.bones[n] as Vector3)))
	for mi: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh:
			mi.mesh = _boned(mi.mesh, figure.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else mi.transform)
			mi.skin = skin
			mi.skeleton = mi.get_path_to(skel)
			mi.extra_cull_margin = 0.15

func _boned(mesh: ArrayMesh, xf: Transform3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(at.size() * 4)
		weights.resize(at.size() * 4)
		for i in at.size():
			at[i] = xf * at[i]
			var w := _weigh(at[i])
			var j := 0
			for n: String in w:
				if j < 4 and w[n] > 0.001:
					bones[i * 4 + j] = b[n]
					weights[i * 4 + j] = w[n]
					j += 1
		a[Mesh.ARRAY_VERTEX] = at
		if a[Mesh.ARRAY_NORMAL] != null:
			var nb := xf.basis.orthonormalized()
			var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in normals.size():
				normals[i] = nb * normals[i]
			a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), a)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out

## which bones a point of the skin belongs to: {bone: share}, the shares making one
func _weigh(p: Vector3) -> Dictionary:
	var w := {}
	var left := 1.0
	if kind == "bartleby":      # built of whole pieces: each goes with one bone
		if absf(p.x) > 0.1 and p.y > 0.06 and p.y < 0.37:
			return {"wing_L" if p.x > 0.0 else "wing_R": 1.0}
		if p.y > 0.33:
			return {"head": 1.0}
	else:
		# the head: above a line from under the chin to the nape
		var up := smoothstep(0.198, 0.245, p.y + 0.35 * (p.z - 0.03))
		if up > 0.0:
			var e := smoothstep(0.303, 0.327, p.y) * up
			w["ear_L" if p.x > 0.011 else "ear_R"] = e
			w["head"] = up - e
			left -= up
		# the tail: along its line, each length shading into the next
		var line: Array = [k.bones.tail_0, k.bones.tail_1, k.bones.tail_2, k.bones.tail_3, k.tail_end]
		var near := 1e9
		var along := 0.0
		for i in 4:
			var q := Geometry3D.get_closest_point_to_segment(p, line[i], line[i + 1])
			if q.distance_to(p) < near:
				near = q.distance_to(p)
				along = i + q.distance_to(line[i]) / (line[i] as Vector3).distance_to(line[i + 1])
		var on := left * smoothstep(0.034, 0.02, near) * smoothstep(0.05, 0.036, p.y) * smoothstep(0.1, 0.6, along)
		if on > 0.0:
			var i := clampi(int(along), 0, 3)
			var over := smoothstep(0.6, 1.0, along - i) * 0.5 if i < 3 else 0.0
			w["tail_%d" % i] = on * (1.0 - over)
			if over > 0.0:
				w["tail_%d" % (i + 1)] = on * over
			left -= on
	var r := left * smoothstep(0.15, 0.06, p.distance_to(k.bones.ribs)) * smoothstep(0.04, 0.09, p.y)
	w["ribs"] = r
	w["body"] = left - r
	return w

# ------------------------------------------------------------------ what it does
func speak(text: String) -> void:
	talk = clampf(text.length() * 0.05, 1.2, 5.0)
	awake = 1.0
	minding = true
	hold = talk + 1.0

func regard(node: Node3D, secs := 3.0) -> void:
	who = node
	who_for = secs

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if skel == null or cam == null or not skel.is_visible_in_tree():
		return
	var eye := cam.global_position
	var far := skel.global_position.distance_to(eye)
	if far > FAR:
		return
	step(minf(dt, 0.06), eye)

func step(dt: float, eye: Vector3) -> void:
	t += dt
	talk = maxf(0.0, talk - dt)
	who_for -= dt
	var inv := skel.global_transform.affine_inverse()
	var near := (inv * eye).length() < SEE
	# it wakes for you, and drifts off again once you leave it be
	awake = move_toward(awake, 1.0 if near or talk > 0.0 else 0.0, dt * (1.6 if near else 0.06))
	hold -= dt
	if hold <= 0.0:
		_look_about(near)
	var to := aim
	if who_for > 0.0 and is_instance_valid(who):
		to = _toward(inv * (who.global_position + Vector3(0, 1.4, 0)))
	elif minding and near:
		to = _toward(inv * eye)
	to.y = lerpf(-k.drowsy, to.y, smoothstep(0.15, 0.7, awake))      # asleep, its chin sinks
	# a small animal's head goes at once and stops dead; drowsy, it takes its time
	var q: float = k.quick * lerpf(0.25, 1.0, awake)
	var n := ceili(dt / 0.012)
	for i in n:
		vel += ((to - head) * q * q - vel * 1.7 * q) * dt / n
		head += vel * dt / n
	tilt = lerpf(tilt, tilt_to * awake, 1.0 - exp(-7.0 * dt))
	_pose(dt, near)

func _toward(p: Vector3) -> Vector2:
	var d: Vector3 = p - (k.bones.head as Vector3)
	var yaw := atan2(d.x, d.z)
	if absf(yaw) > k.turn + 0.5:      # behind it: not worth the neck
		return aim
	return Vector2(clampf(yaw, -k.turn, k.turn), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -k.up, k.up))

func _look_about(near: bool) -> void:
	minding = near and randf() < 0.62
	hold = randf_range(1.2, 4.5) * (1.0 if near else 2.2)
	aim = Vector2(randf_range(-0.75, 0.75) * k.turn, randf_range(-0.16, 0.14))
	tilt_to = 0.0
	if kind == "bartleby":
		tilt_to = randf_range(-0.5, 0.5) if minding and randf() < 0.6 else 0.0
	elif randf() < 0.25:
		tilt_to = randf_range(-0.16, 0.16)

func _pose(dt: float, near: bool) -> void:
	var br := sin(t * TAU / (k.breath * lerpf(1.35, 1.0, awake)))
	br = br * 0.5 + 0.5
	br = br * br * (3.0 - 2.0 * br)            # in, a rest, and out
	var deep: float = k.deep * lerpf(1.3, 1.0, awake)
	skel.set_bone_pose_scale(b.ribs, Vector3(1.0 + deep * br, 1.0 + deep * 0.35 * br, 1.0 + deep * 0.6 * br))
	var h := Quaternion(Vector3.UP, head.x) * Quaternion(Vector3.RIGHT, -head.y) * Quaternion(Vector3.BACK, tilt)
	if talk > 0.0:
		h = h * Quaternion(Vector3.RIGHT, 0.06 * sin(t * 7.0) * minf(1.0, talk))
	skel.set_bone_pose_rotation(b.head, h)
	skel.set_bone_pose_position(b.head, (k.bones.head as Vector3) + Vector3(0, 0.0022 * br - 0.012 * (1.0 - smoothstep(0.1, 0.6, awake)), 0.0))
	flick += dt
	flick_in -= dt
	if flick_in <= 0.0:
		flick = 0.0
		flick_in = randf_range(3.0, 9.0) if near else randf_range(8.0, 20.0)
	if kind == "bartleby":
		# now and then it lifts its wings a little and settles them, one shrug and a smaller one
		var u := flick / 1.1
		var open := (sin(PI * minf(1.0, u * 1.6)) + 0.45 * sin(PI * clampf(u * 1.6 - 0.8, 0.0, 1.0))) if u < 1.15 else 0.0
		skel.set_bone_pose_rotation(b.wing_L, Quaternion(Vector3.BACK, 0.16 * open + 0.012 * br))
		skel.set_bone_pose_rotation(b.wing_R, Quaternion(Vector3.BACK, -0.16 * open - 0.012 * br))
		return
	# ears: toward what it minds, out to the sides as it dozes, and one of them twitching at nothing
	ear_in -= dt
	if ear_in <= 0.0:
		ear_in = randf_range(1.5, 6.0)
		ear["ear_L" if randf() < 0.5 else "ear_R"] = 1.0
	for e: String in ear:
		ear[e] = maxf(0.0, ear[e] - dt * 3.2)
		var side := 1.0 if e == "ear_L" else -1.0
		var turn: float = side * lerpf(0.5, 0.05, awake) + 0.25 * sin(t * 0.37 + side) * awake
		var tw: float = sin(ear[e] * TAU * 2.0) * ear[e] * 0.45
		skel.set_bone_pose_rotation(b[e], Quaternion(Vector3.UP, turn + tw * side) * Quaternion(Vector3.BACK, -side * (0.22 * (1.0 - awake) + 0.2 * absf(tw))))
	# the tail lies where it lies; its end thinks for itself
	var f := sin(PI * clampf(flick / 0.5, 0.0, 1.0)) * (1.0 - 0.5 * clampf(flick / 0.5, 0.0, 1.0))
	for i in 4:
		var far: float = pow(i / 3.0, 1.6)
		var sway: float = sin(t * 1.15 - i * 0.7) * 0.2 * far * lerpf(0.25, 1.0, awake)
		skel.set_bone_pose_rotation(b["tail_%d" % i], Quaternion(Vector3.UP, 0.12 * far + sway + 0.55 * f * far) * Quaternion(Vector3.RIGHT, -0.5 * f * far))
