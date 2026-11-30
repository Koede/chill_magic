extends Node
## Gives Elenwë and Juniper small, live movements on top of the pose they hold when the room opens:
## breathing, a head and eyes that follow you, blinking, and a nod with a moving mouth when they speak.
## Their models (model/Elenwe.glb, model/Juniper.glb, from scripts/godot/export_folk.mjs) keep the VRoid skeleton.
## All of it is rotation added on top of each bone's starting pose, so it works for sitting and standing alike.
## If a model file is missing, the old still figure stays.

const MAX_YAW := deg_to_rad(55.0)      # how far the head and neck turn sideways from where she was facing
const MAX_PITCH := deg_to_rad(22.0)    # and up or down
const SEE := 4.5                       # she notices you inside this many metres
const FORWARD := Vector3(0, 0, -1)     # a VRM model faces -Z in bone space

var room
var figures := {}                      # name -> Dictionary

func setup(r) -> void:
	room = r
	for p in room.data.people:
		var path := "res://model/%s.glb" % str(p.name).capitalize()
		if not ResourceLoader.exists(path) or not room.nodes.has(p.node):
			continue
		var baked: Node3D = room.nodes[p.node]
		var inst: Node3D = load(path).instantiate()
		baked.get_parent().add_child(inst)
		inst.global_transform = baked.global_transform
		baked.visible = false
		var skel := _find_skeleton(inst)
		if skel == null:
			inst.queue_free()
			baked.visible = true
			continue
		figures[p.name] = _figure(inst, skel)

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null

func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)

func _figure(inst: Node3D, skel: Skeleton3D) -> Dictionary:
	var f := {"node": inst, "skel": skel, "bones": {}, "base": {}, "off": Quaternion.IDENTITY, "lean": Quaternion.IDENTITY, "eye": Quaternion.IDENTITY,
		"facing": Vector3(0, 0, -1), "t": randf() * 10.0, "blink": 2.0 + randf() * 3.0, "blinking": -1.0, "talk": 0.0, "faces": []}
	for b in ["J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_UpperChest", "J_Bip_C_Neck", "J_Bip_C_Head", "J_Adj_L_FaceEye", "J_Adj_R_FaceEye", "J_Bip_L_Shoulder", "J_Bip_R_Shoulder"]:
		var i := skel.find_bone(b)
		if i >= 0:
			f.bones[b] = i
			f.base[b] = skel.get_bone_pose_rotation(i)
	if f.bones.has("J_Bip_C_Head"):
		f.facing = (skel.get_bone_global_pose(f.bones["J_Bip_C_Head"]).basis.orthonormalized() * FORWARD).normalized()
	var ms := []
	_meshes(inst, ms)
	for m in ms:
		if m.mesh and m.mesh.get_blend_shape_count() > 0:
			f.faces.append(m)
	return f

func _shape(f: Dictionary, shape: String, v: float) -> void:
	for m in f.faces:
		var i: int = m.find_blend_shape_by_name(shape)
		if i >= 0:
			m.set_blend_shape_value(i, v)

# turn a bone by a rotation given in the skeleton's own space, on top of its starting pose
func _turn(f: Dictionary, name: String, q: Quaternion) -> void:
	if not f.bones.has(name):
		return
	var skel: Skeleton3D = f.skel
	var i: int = f.bones[name]
	var par := skel.get_bone_parent(i)
	var pb := Basis.IDENTITY if par < 0 else skel.get_bone_global_pose(par).basis.orthonormalized()
	var local := pb.inverse() * Basis(q) * pb
	skel.set_bone_pose_rotation(i, Quaternion(local) * f.base[name])

func talk(who: String) -> void:
	if figures.has(who):
		figures[who].talk = 5.0

func _process(dt: float) -> void:
	if room == null or room.player == null:
		return
	var eye: Vector3 = room.player.global_position + Vector3.UP * 1.5
	for who in figures:
		_animate(figures[who], dt, eye)

func _animate(f: Dictionary, dt: float, eye: Vector3) -> void:
	var skel: Skeleton3D = f.skel
	f.t += dt
	f.talk = maxf(0.0, f.talk - dt)
	var t: float = f.t
	var speaking: float = clampf(f.talk, 0.0, 1.0)
	# breathing: the chest rises and falls about every four seconds, the shoulders follow a little
	var br := sin(t * TAU / 4.2)
	_turn(f, "J_Bip_C_UpperChest", Quaternion(Vector3.RIGHT, -0.016 * br))
	# where she is looking: at you when you are near, otherwise a little drift
	var head: int = f.bones.get("J_Bip_C_Head", -1)
	if head < 0:
		return
	var hp := skel.global_transform * skel.get_bone_global_rest(head).origin
	var near := hp.distance_to(eye) < SEE
	var want := Quaternion.IDENTITY
	if near:
		var to: Vector3 = (skel.global_transform.affine_inverse() * eye - skel.get_bone_global_pose(head).origin).normalized()
		var face: Vector3 = f.facing
		var flat := Vector3(face.x, 0, face.z).normalized()
		var yaw := clampf(flat.signed_angle_to(Vector3(to.x, 0, to.z).normalized(), Vector3.UP), -MAX_YAW, MAX_YAW)
		var pitch := clampf(asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(face.y, -1.0, 1.0)), -MAX_PITCH, MAX_PITCH)
		want = Quaternion(Vector3.UP, yaw) * Quaternion(flat.cross(Vector3.UP).normalized(), pitch)
	else:
		want = Quaternion(Vector3.UP, 0.12 * sin(t * 0.31)) * Quaternion(Vector3.RIGHT, 0.04 * sin(t * 0.23 + 1.0))
	f.off = f.off.slerp(want, 1.0 - exp(-3.0 * dt))
	# a nod while she speaks
	var nod := Quaternion(Vector3.RIGHT, 0.09 * speaking * maxf(0.0, sin(t * 5.5)) * (1.0 if f.talk > 0.5 else 0.0))
	# the body follows a little too: the chest turns toward you, and she leans in a touch while she speaks
	var lean := Quaternion(Vector3.RIGHT, 0.05 * speaking)
	var sway := Quaternion(Vector3.UP, 0.015 * sin(t * 0.37))
	f.lean = f.lean.slerp(lean * sway, 1.0 - exp(-4.0 * dt))
	_turn(f, "J_Bip_C_Spine", Quaternion(Vector3.RIGHT, -0.006 * br) * Quaternion.IDENTITY.slerp(f.off, 0.12) * f.lean)
	_turn(f, "J_Bip_C_Chest", Quaternion(Vector3.RIGHT, -0.014 * br) * Quaternion.IDENTITY.slerp(f.off, 0.18))
	var q_neck := Quaternion.IDENTITY.slerp(f.off, 0.3)
	var q_head := Quaternion.IDENTITY.slerp(f.off, 0.5)
	_turn(f, "J_Bip_C_Neck", q_neck)
	_turn(f, "J_Bip_C_Head", q_head * nod)
	# eyes: a touch beyond the head
	var eq := Quaternion.IDENTITY
	if near:
		eq = Quaternion.IDENTITY.slerp(f.off, 0.25)
	f.eye = f.eye.slerp(eq, 1.0 - exp(-8.0 * dt))
	_turn(f, "J_Adj_L_FaceEye", f.eye)
	_turn(f, "J_Adj_R_FaceEye", f.eye)
	# blinking and a moving mouth
	f.blink -= dt
	if f.blink <= 0.0 and f.blinking < 0.0:
		f.blinking = 0.0
		f.blink = 2.5 + randf() * 4.0
	var lid := 0.0
	if f.blinking >= 0.0:
		f.blinking += dt
		lid = sin(clampf(f.blinking / 0.18, 0.0, 1.0) * PI)
		if f.blinking > 0.18:
			f.blinking = -1.0
	_shape(f, "Fcl_EYE_Close", lid)
	_shape(f, "Fcl_MTH_A", 0.35 * speaking * (0.5 + 0.5 * sin(t * 11.0)) if f.talk > 0.0 else 0.0)
