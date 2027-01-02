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
# now and then a weight shift, a stretch, a glance round or a sigh (FIDGETS in web/bedroom/playable.html)
const FIDGETS := {"elenwe": ["shift", "glance", "sigh", "tidy", "glance"], "juniper": ["shift", "stretch", "glance", "tidy", "stretch", "shift"]}
const FIDGET_SECS := {"shift": 4.0, "stretch": 3.6, "glance": 3.2, "sigh": 3.0, "tidy": 3.4}
const TORSO := ["J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_UpperChest", "J_Bip_C_Neck"]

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
		var f := _figure(inst, skel)
		f.id = p.name
		f.stand_in = baked      # the still figure: it rides the tea cushion, so the live one follows it
		figures[p.name] = f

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
	f.id = "elenwe"
	f.fidget = ""
	f.fidget_t = 0.0
	f.fidget_dir = 1.0
	f.next = 4.0 + randf() * 6.0
	f.sway = []
	var sway := RegEx.create_from_string("^HairJoint|TipSleeve|LowerSleeve|J_Sec_[LR]_Skirt|J_Sec_Hood")
	for i in skel.get_bone_count():
		if sway.search(skel.get_bone_name(i)) != null:
			f.sway.append([i, skel.get_bone_pose_rotation(i)])
	if f.bones.has("J_Bip_C_Head"):
		f.facing = (skel.get_bone_global_pose(f.bones["J_Bip_C_Head"]).basis.orthonormalized() * FORWARD).normalized()
	var ms := []
	_meshes(inst, ms)
	for m in ms:
		if m.mesh is ArrayMesh and m.mesh.get_blend_shape_count() > 0:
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

# the current fidget's extra lean for each torso bone, and a turn of the head
func _fidget(f: Dictionary, dt: float) -> Dictionary:
	var out := {"x": [0.0, 0.0, 0.0, 0.0], "z": [0.0, 0.0, 0.0, 0.0], "yaw": 0.0, "pitch": 0.0}
	# speaking or walking lets a fidget go, gently: dropping it in one frame snapped her head straight
	var held: bool = f.talk <= 0.0 and f.get("gait", 0.0) <= 0.02 and not f.has("gaze")      # no glances away mid-kiss
	f.fid_w = move_toward(f.get("fid_w", 1.0), 1.0 if held else 0.0, dt * 2.5)
	if f.fid_w <= 0.0:
		f.fidget = ""
		return out
	if f.fidget == "":
		if not held:
			return out
		f.next -= dt
		if f.next > 0.0:
			return out
		var kinds: Array = FIDGETS.get(f.id, FIDGETS.elenwe)
		f.fidget = kinds[randi() % kinds.size()]
		f.fidget_t = 0.0
		f.fidget_dir = -1.0 if randf() < 0.5 else 1.0
	f.fidget_t += dt
	var u := minf(1.0, f.fidget_t / FIDGET_SECS[f.fidget])
	var env := pow(sin(PI * u), 2.0)
	var d: float = f.fidget_dir
	match f.fidget:
		"shift":
			out.z[0] = 0.05 * env * d
			out.z[1] = -0.03 * env * d
			out.yaw = 0.1 * env * d
		"stretch":
			out.x = [-0.1 * env, -0.12 * env, -0.08 * env, 0.1 * env]
			out.pitch = 0.12 * env
		"glance":
			out.yaw = 0.75 * d * sin(PI * minf(1.0, u * 1.15))
			out.pitch = -0.04 * env
			out.z[0] = 0.02 * env * d
		"sigh":
			out.x = [0.05 * env, 0.04 * env, 0.0, 0.08 * env]
			out.pitch = -0.1 * env
		_:
			out.yaw = -0.2 * d * env
			out.pitch = -0.14 * env
			out.z[3] = 0.08 * env * d
	if u >= 1.0:
		f.fidget = ""
		f.next = 8.0 + randf() * 10.0
	var w: float = smoothstep(0.0, 1.0, f.fid_w)
	for i in 4:
		out.x[i] *= w
		out.z[i] *= w
	out.yaw *= w
	out.pitch *= w
	return out

func talk(who: String) -> void:
	if figures.has(who):
		figures[who].talk = 5.0

func _process(dt: float) -> void:
	if room == null or room.player == null:
		return
	var eye: Vector3 = room.player.global_position
	for who in figures:
		var f: Dictionary = figures[who]
		f.stand_in.visible = false
		f.node.global_transform = f.stand_in.global_transform
		_animate(f, dt, eye)

func _animate(f: Dictionary, dt: float, eye: Vector3) -> void:
	var skel: Skeleton3D = f.skel
	f.t += dt
	f.talk = maxf(0.0, f.talk - dt)
	var t: float = f.t
	var speaking: float = clampf(f.talk, 0.0, 1.0)
	# breathing: the chest rises and falls about every four seconds, the shoulders follow a little
	var br := sin(t * TAU / 4.2)
	var fid := _fidget(f, dt)
	var breathe := [-0.006 * br, -0.014 * br, -0.016 * br]
	for i in 3:
		var q := Quaternion.from_euler(Vector3(breathe[i] - fid.x[i], 0, fid.z[i]))
		if i < 2:   # the body follows you a little too, and she leans in a touch while she speaks
			q = q * Quaternion.IDENTITY.slerp(f.off, [0.12, 0.18][i]) * (f.lean if i == 0 else Quaternion.IDENTITY)
		_turn(f, TORSO[i], q)
	# hair and hems stir in the room's air, more while she moves
	var amp: float = 0.012 + 0.03 * f.get("gait", 0.0)
	for s in f.sway:
		var j: int = s[0]
		skel.set_bone_pose_rotation(j, s[1] * Quaternion.from_euler(Vector3(sin(t * 1.3 + j * 0.7) * amp, 0, sin(t * 0.9 + j * 1.3) * amp)))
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
	# her eyes get there first and her head comes after them, setting off and arriving gently
	f.aim = (f.get("aim", f.off) as Quaternion).slerp(want, 1.0 - exp(-7.0 * dt))
	f.off = f.off.slerp(f.aim, 1.0 - exp(-4.5 * dt))
	# a fidget cut short lets her head go, it does not drop it
	f.fid_yaw = lerpf(f.get("fid_yaw", 0.0), fid.yaw, 1.0 - exp(-9.0 * dt))
	f.fid_pitch = lerpf(f.get("fid_pitch", 0.0), fid.pitch, 1.0 - exp(-9.0 * dt))
	# a nod while she speaks
	var nod := Quaternion(Vector3.RIGHT, 0.09 * speaking * maxf(0.0, sin(t * 5.5)) * (1.0 if f.talk > 0.5 else 0.0))
	# the body follows a little too: the chest turns toward you, and she leans in a touch while she speaks
	var lean := Quaternion(Vector3.RIGHT, 0.05 * speaking)
	var drift := Quaternion(Vector3.UP, 0.015 * sin(t * 0.37))
	f.lean = f.lean.slerp(lean * drift, 1.0 - exp(-4.0 * dt))
	var q_neck := Quaternion.IDENTITY.slerp(f.off, 0.3)
	var q_head := Quaternion.IDENTITY.slerp(f.off, 0.5)
	_turn(f, "J_Bip_C_Neck", q_neck * Quaternion.from_euler(Vector3(-fid.x[3], 0, fid.z[3])))
	_turn(f, "J_Bip_C_Head", Quaternion.from_euler(Vector3(f.fid_pitch, f.fid_yaw, 0)) * q_head * nod)
	# eyes: what her head has not turned yet is theirs, as far as an eye goes; they are never quite still, and now and then they leave you for a moment
	f.dart_in = f.get("dart_in", 0.0) - dt
	if f.dart_in <= 0.0:
		f.dart_in = randf_range(0.35, 1.6)
		f.dart = Vector2(randf_range(-0.022, 0.022), randf_range(-0.014, 0.014))
	f.away_in = f.get("away_in", randf_range(3.0, 7.0)) - dt
	if f.away_in <= 0.0:
		f.away_in = randf_range(4.0, 9.0)
		f.away_for = randf_range(0.5, 1.1)
		f.away = Vector2(randf_range(0.10, 0.16) * (1.0 if randf() < 0.5 else -1.0), randf_range(-0.07, 0.03))
		if f.blinking < 0.0 and randf() < 0.5:      # people often blink as their eyes move off
			f.blinking = 0.0
	f.away_for = f.get("away_for", 0.0) - dt
	var left: Vector3 = (f.off.slerp(Quaternion.IDENTITY, 0.2).inverse() * want).get_euler()
	var at := Vector2(clampf(left.y, -0.3, 0.3), clampf(left.x, -0.16, 0.16)) * (0.6 if near else 0.3) + (f.dart as Vector2)
	if f.away_for > 0.0 and not f.has("gaze"):
		at += f.away
	at = Vector2(clampf(at.x, -0.2, 0.2), clampf(at.y, -0.12, 0.12))
	f.eye = f.eye.slerp(Quaternion.from_euler(Vector3(at.y, at.x, 0.0)), 1.0 - exp(-22.0 * dt))
	_turn(f, "J_Adj_L_FaceEye", f.eye)
	_turn(f, "J_Adj_R_FaceEye", f.eye)
	# blinking and a moving mouth
	f.blink -= dt
	if f.blink <= 0.0 and f.blinking < 0.0:
		f.blinking = 0.0
		f.blink = 0.28 if randf() < 0.14 else 1.8 + randf() * 4.4      # now and then two together
	var lid := 0.0
	if f.blinking >= 0.0:
		f.blinking = minf(f.blinking + dt, 0.08) if f.blinking < 0.06 else f.blinking + dt      # however few the frames, one of them has her eyes shut
		lid = smoothstep(0.0, 1.0, minf(f.blinking / 0.06, 1.0)) * (1.0 - smoothstep(0.09, 0.2, f.blinking))      # shut fast, open slower
		if f.blinking > 0.2:
			f.blinking = -1.0
	_shape(f, "Fcl_EYE_Close", lid)
	_shape(f, "Fcl_MTH_A", 0.35 * speaking * (0.5 + 0.5 * sin(t * 11.0)) if f.talk > 0.0 else 0.0)
