extends Node
## Gives Elenwë and Juniper small, live movements on top of the pose they hold when the room opens:
## breathing, a head and eyes that follow you, blinking, and a nod with a moving mouth when they speak.
## Their models (model/Elenwe.glb, model/Juniper.glb, from scripts/godot/export_folk.mjs) keep the VRoid skeleton.
## All of it is rotation added on top of each bone's starting pose, so it works for sitting and standing alike.
## If a model file is missing, the old still figure stays.
## Every so often each of them also stands up, walks to another spot in the room, lingers, walks back and sits (or kneels) down again.
## Walking is worked out from the skeleton, not from clips: legs, arms and spine are aimed in the model's own space
## (a VRM model faces -Z, its left is -X), blended from the held pose by `k` (0 held, 1 upright).

const MAX_YAW := deg_to_rad(55.0)      # how far the head and neck turn sideways from where she was facing
const MAX_PITCH := deg_to_rad(22.0)    # and up or down
const SEE := 4.5                       # she notices you inside this many metres
const FORWARD := Vector3(0, 0, -1)     # a VRM model faces -Z in bone space

const SPEED := 0.75                    # metres a second
const RISE := 1.5                      # seconds to stand up or sit down
const ANKLE := 0.085                   # ankle height above the floor
const STRIDE := 1.1                    # metres for one full leg cycle
const DRIVEN := ["J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_UpperChest", "J_Bip_C_Neck"]

var room
var figures := {}                      # name -> Dictionary
var wander := true                     # off in the self-check, which sends them out itself

func setup(r) -> void:
	room = r
	wander = not ("--test" in OS.get_cmdline_user_args())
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
		"facing": Vector3(0, 0, -1), "t": randf() * 10.0, "blink": 2.0 + randf() * 3.0, "blinking": -1.0, "talk": 0.0, "faces": [], "cur": {},
		"mode": "seat", "k": 0.0, "ph": 0.0, "amp": 0.0, "idle": 12.0 + randf() * 25.0, "wait": 0.0, "stuck": 0.0, "route": [], "pause": 6.0}
	for b in ["J_Bip_C_Hips", "J_Bip_L_UpperLeg", "J_Bip_R_UpperLeg", "J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg", "J_Bip_L_Foot", "J_Bip_R_Foot", "J_Bip_L_ToeBase", "J_Bip_R_ToeBase",
			"J_Bip_L_UpperArm", "J_Bip_R_UpperArm", "J_Bip_L_LowerArm", "J_Bip_R_LowerArm", "J_Bip_L_Hand", "J_Bip_R_Hand", "J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_UpperChest", "J_Bip_C_Neck", "J_Bip_C_Head", "J_Adj_L_FaceEye", "J_Adj_R_FaceEye", "J_Bip_L_Shoulder", "J_Bip_R_Shoulder"]:
		var i := skel.find_bone(b)
		if i >= 0:
			f.bones[b] = i
			f.base[b] = skel.get_bone_pose_rotation(i)
	if f.bones.has("J_Bip_C_Head"):
		f.facing = (skel.get_bone_global_pose(f.bones["J_Bip_C_Head"]).basis.orthonormalized() * FORWARD).normalized()
	# what walking needs, measured while the skeleton is still in its held pose
	f.home = inst.global_transform
	var fwd: Vector3 = f.home.basis * FORWARD
	f.h0 = atan2(-fwd.x, -fwd.z)
	f.heading = f.h0
	f.pos = Vector2(inst.global_position.x, inst.global_position.z)
	f.home2 = f.pos
	if f.bones.has("J_Bip_C_Hips") and f.bones.has("J_Bip_L_UpperLeg") and f.bones.has("J_Bip_L_LowerLeg") and f.bones.has("J_Bip_L_Foot"):
		var g := func(n: String) -> Vector3: return skel.get_bone_global_pose(f.bones[n]).origin
		var hips: Vector3 = g.call("J_Bip_C_Hips")
		var ul: Vector3 = g.call("J_Bip_L_UpperLeg")
		f.hips_y = hips.y
		f.stand_hips = ul.distance_to(g.call("J_Bip_L_LowerLeg")) + g.call("J_Bip_L_LowerLeg").distance_to(g.call("J_Bip_L_Foot")) + ANKLE + (hips.y - ul.y)
		f.can_walk = f.bones.has("J_Bip_R_UpperLeg") and f.bones.has("J_Bip_R_LowerLeg") and f.bones.has("J_Bip_R_Foot")
	else:
		f.can_walk = false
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
	skel.set_bone_pose_rotation(i, Quaternion(local) * f.cur.get(name, f.base[name]))

# stand a bone on the walking pose: turn it, from its held pose, so that the line to its child points along `want`
# (k = 0 leaves it as held, 1 puts it fully on `want`); later turns (breathing, looking) lay on top of the result
func _aim(f: Dictionary, name: String, child: String, want: Vector3, k: float) -> void:
	if not f.bones.has(name) or not f.bones.has(child):
		return
	var skel: Skeleton3D = f.skel
	var i: int = f.bones[name]
	f.cur.erase(name)
	skel.set_bone_pose_rotation(i, f.base[name])
	if k > 0.001:
		var a := skel.get_bone_global_pose(i).origin
		var d := (skel.get_bone_global_pose(f.bones[child]).origin - a).normalized()
		var w := want.normalized()
		if d.dot(w) < 0.9999:
			var t := d.slerp(w, clampf(k, 0.0, 1.0)) if d.dot(w) > -0.999 else w
			_turn(f, name, Quaternion(d, t))
	f.cur[name] = skel.get_bone_pose_rotation(i)

func _swing(deg: float, fwd: float) -> Vector3:
	# a direction hanging down, swung `fwd` radians toward the front (-Z)
	return Vector3(deg, -cos(fwd), -sin(fwd))

# the whole body from held pose (k = 0) to upright and, with amp, walking at phase ph
func _stand(f: Dictionary, k: float, ph: float, amp: float) -> void:
	f.cur.clear()
	var skel: Skeleton3D = f.skel
	if f.bones.has("J_Bip_C_Hips"):
		var h: int = f.bones["J_Bip_C_Hips"]
		skel.set_bone_pose_rotation(h, f.base["J_Bip_C_Hips"])
		_turn(f, "J_Bip_C_Hips", Quaternion(Vector3.UP, 0.08 * amp * sin(ph)))
		f.cur["J_Bip_C_Hips"] = skel.get_bone_pose_rotation(h)
	var up := Vector3(0, 1, -0.02)
	for n in DRIVEN:
		var kids := {"J_Bip_C_Spine": "J_Bip_C_Chest", "J_Bip_C_Chest": "J_Bip_C_UpperChest", "J_Bip_C_UpperChest": "J_Bip_C_Neck", "J_Bip_C_Neck": "J_Bip_C_Head"}
		_aim(f, n, kids[n], up, k)
	for side in [-1, 1]:
		var S := "L" if side < 0 else "R"
		var pl := ph + (0.0 if side < 0 else PI)
		var a := 0.38 * sin(pl) * amp
		var flex := amp * (0.1 + 0.5 * maxf(0.0, cos(pl)))
		_aim(f, "J_Bip_%s_UpperLeg" % S, "J_Bip_%s_LowerLeg" % S, _swing(0.0, a), k)
		_aim(f, "J_Bip_%s_LowerLeg" % S, "J_Bip_%s_Foot" % S, _swing(0.0, a - flex), k)
		var toe := Vector3(0, -0.1 - 0.4 * maxf(0.0, -sin(pl)) * amp + 0.2 * maxf(0.0, sin(pl)) * amp, -1)
		_aim(f, "J_Bip_%s_Foot" % S, "J_Bip_%s_ToeBase" % S, toe, k)
		var s := -0.35 * sin(pl) * amp
		var e := s + 0.3 + 0.2 * amp
		_aim(f, "J_Bip_%s_UpperArm" % S, "J_Bip_%s_LowerArm" % S, Vector3(side * 0.16, -cos(s), -sin(s)), k)
		_aim(f, "J_Bip_%s_LowerArm" % S, "J_Bip_%s_Hand" % S, Vector3(side * 0.08, -cos(e), -sin(e)), k)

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
	if f.can_walk:
		_brain(f, dt)
		_place(f)
		_stand(f, smoothstep(0.0, 1.0, f.k), f.ph, f.amp)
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

# --- walking about: seat -> rise -> walk -> linger -> walk back -> sit

# send her out now (the self-check does this); `stay` is how long she lingers at the far spot
func go(who: String, stay := 6.0) -> bool:
	if not figures.has(who) or not figures[who].can_walk or figures[who].mode != "seat":
		return false
	return _plan(figures[who], stay)

func mode(who: String) -> String:
	return figures[who].mode if figures.has(who) else ""

func _plan(f: Dictionary, stay: float) -> bool:
	var me = room.player
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var mine := Vector2(me.position.x, me.position.z)
	for i in 14:
		var p := c + Vector2.from_angle(randf() * TAU) * randf_range(0.5, room.data.radius - 0.8)
		if p.distance_to(f.home2) < 1.0 or p.distance_to(mine) < 0.9 or not me.clear_at(p) or not _path_clear(f.home2, p):
			continue
		f.route = [p]
		f.pause = stay
		f.mode = "rise"
		return true
	f.idle = 6.0   # nowhere clear just now
	return false

# the stretch by the seat is not checked: the chair and the desk sit there
func _path_clear(a: Vector2, b: Vector2) -> bool:
	var me = room.player
	var n := int(a.distance_to(b) / 0.12)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if p.distance_to(a) > 0.9 and not me.clear_at(p):
			return false
	return true

func _brain(f: Dictionary, dt: float) -> void:
	var me = room.player
	var mine := Vector2(me.position.x, me.position.z)
	var moving := false
	match f.mode:
		"seat":
			f.idle -= dt
			if wander and f.idle <= 0.0:
				if f.talk > 0.0 or f.pos.distance_to(mine) < 1.3:
					f.idle = 4.0
				else:
					_plan(f, randf_range(5.0, 11.0))
		"rise":
			f.k = minf(1.0, f.k + dt / RISE)
			if f.k >= 1.0:
				f.mode = "walk"
		"walk", "back":
			var tgt: Vector2 = f.route[0]
			var to: Vector2 = tgt - f.pos
			var aim := atan2(-to.x, -to.y)
			var turn := angle_difference(f.heading, aim)
			f.heading += clampf(turn, -3.0 * dt, 3.0 * dt)
			var ahead := Vector2(-sin(f.heading), -cos(f.heading))
			# she waits for you to move out of her way, or for a word to end, but not for ever
			var blocked: bool = f.talk > 0.0 or (f.pos.distance_to(mine) < 0.8 and ahead.dot((mine - f.pos).normalized()) > 0.3)
			f.stuck = f.stuck + dt if blocked else 0.0
			blocked = blocked and f.stuck < 3.0
			if absf(turn) < 0.7 and not blocked:
				var step := minf(SPEED * dt, to.length())
				f.pos += ahead * step
				f.ph += step * TAU / STRIDE
				moving = true
			if to.length() < 0.06:
				f.route.pop_front()
				if f.route.is_empty():
					f.mode = "linger" if f.mode == "walk" else "settle"
					f.wait = f.pause
		"linger":
			# she stops and looks about; the head code turns her eyes to you if you come near
			f.wait -= dt
			if f.wait <= 0.0:
				f.route = [f.home2]
				f.mode = "back"
		"settle":
			f.heading += clampf(angle_difference(f.heading, f.h0), -3.0 * dt, 3.0 * dt)
			if absf(angle_difference(f.heading, f.h0)) < 0.05:
				f.mode = "sit"
		"sit":
			f.k = maxf(0.0, f.k - dt / RISE)
			if f.k <= 0.0:
				f.mode = "seat"
				f.idle = randf_range(25.0, 60.0)
	f.amp = move_toward(f.amp, 1.0 if moving else 0.0, dt * 3.0)

# put her where she is: on the floor underfoot when upright, back on her seat when held
func _place(f: Dictionary) -> void:
	var inst: Node3D = f.node
	var me = room.player
	var home: Transform3D = f.home
	var e := smoothstep(0.0, 1.0, f.k)
	var floor_y: float = me.floor_at(f.pos)
	var stand_y: float = floor_y + f.stand_hips - f.hips_y + f.amp * (0.012 * cos(2.0 * f.ph) - 0.025)
	var y := lerpf(home.origin.y, stand_y, e)
	inst.global_transform = Transform3D(Basis(Vector3.UP, f.heading - f.h0) * home.basis, Vector3(f.pos.x, y, f.pos.y))
