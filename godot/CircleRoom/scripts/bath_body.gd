class_name BathBody
extends Node3D
## Your own body in the bath (web/bathhouse/lb-body.js): the VRoid player body with its neck folded away, posed by aiming bones
## (no IK addon). Drawn only in the tub, at the mirror and basin; never on the settee or while you smoke. Owner: bath.gd.
## Poses: "tub" (leaning back, legs out under the water), "stand" (arms down), and a reaching hand for the mirror wipe (reach(side, point)).

const TUB_HIP_UP := 0.18          # hip joint above the tub bench
const BACK := 0.24                # hips this far behind the eye
const HIDE_NECK := 0.02

var b: Node3D
var skel: Skeleton3D
var root: Node3D
var pose := "hidden"
var hand_target := {}             # "L"/"R" -> Vector3 in world space while a hand reaches out
var ready_ok := false
var legs_up := 0.0                # your legs on their way out to the rail, 0 to 1
var plain := false                # set before setup to leave the bath's linen off (own_body.gd dresses you itself)
var _hip_y := 0.96
var _bi := {}

func setup(bath: Node3D) -> void:
	b = bath
	var path := "res://model/folk/player-body.glb"
	if not ResourceLoader.exists(path):
		push_warning("bath_body: no player-body.glb, your body is not drawn")
		return
	root = load(path).instantiate()
	add_child(root)
	skel = _find_skel(root)
	if skel == null:
		return
	for n in skel.get_bone_count():
		_bi[skel.get_bone_name(n)] = n
	if not plain:
		Folk.wear_swimsuit(root, false, Folk.YOUR_LINEN, true)      # a solid linen wrap, shoulders to thighs, from every side
	for m in root.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 4.0
	_hip_y = skel.get_bone_global_rest(_bone("L_UpperLeg")).origin.y
	ready_ok = true
	visible = false

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skel(c)
		if s:
			return s
	return null

func _bone(n: String) -> int:
	return _bi.get("J_Bip_" + n, -1)

# --- bone helpers. Everything works in skeleton space, top-down, so a parent's pose is already applied when its child is set.
func _set_global_basis(i: int, g: Basis) -> void:
	var p := skel.get_bone_parent(i)
	var pg := skel.get_bone_global_pose(p).basis if p >= 0 else Basis()
	skel.set_bone_pose_rotation(i, (pg.inverse() * g).get_rotation_quaternion())

# turn the bone by `angle` about a skeleton-space axis, measured from its rest orientation
func _rot_rest(bone: String, axis: Vector3, angle: float) -> void:
	var i := _bone(bone)
	if i < 0:
		return
	_set_global_basis(i, Basis(axis, angle) * skel.get_bone_global_rest(i).basis)

# swing the bone so the line to its child points along dir (skeleton space)
func _aim(bone: String, child: String, dir: Vector3) -> void:
	var i := _bone(bone)
	var c := _bone(child)
	if i < 0 or c < 0 or dir.length() < 0.001:
		return
	var gp := skel.get_bone_global_pose(i)
	var cur := (skel.get_bone_global_pose(c).origin - gp.origin).normalized()
	var q := Quaternion(cur, dir.normalized())
	_set_global_basis(i, Basis(q) * gp.basis)

func _reset() -> void:
	skel.reset_bone_poses()
	skel.set_bone_pose_scale(_bone("C_Neck"), Vector3.ONE * HIDE_NECK)

# a two-bone limb to a skeleton-space target, bending toward `pole`
func _limb(upper: String, lower: String, end: String, target: Vector3, pole: Vector3) -> void:
	var iu := _bone(upper)
	var il := _bone(lower)
	var ie := _bone(end)
	if iu < 0 or il < 0 or ie < 0:
		return
	var s := skel.get_bone_global_pose(iu).origin
	var l1 := (skel.get_bone_global_pose(il).origin - s).length()
	var l2 := (skel.get_bone_global_pose(ie).origin - skel.get_bone_global_pose(il).origin).length()
	var to := target - s
	var d := clampf(to.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.005)
	var dir := to.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var side := (pole - dir * pole.dot(dir)).normalized()
	var elbow := s + dir * a + side * h
	_aim(upper, lower, elbow - s)
	_aim(lower, end, s + dir * d - elbow)

func _pose_tub() -> void:
	# spine back a touch, thighs forward and a little apart, shins sloping down, arms resting along the thighs
	_rot_rest("C_Spine", Vector3.RIGHT, 0.20)
	_rot_rest("C_Chest", Vector3.RIGHT, 0.10)
	for sd in ["L", "R"]:
		var x := 1.0 if sd == "L" else -1.0
		var sx := signf(skel.get_bone_global_rest(_bone(sd + "_UpperLeg")).origin.x)
		x = sx if sx != 0.0 else x
		_aim(sd + "_UpperLeg", sd + "_LowerLeg", Vector3(x * 0.10, -0.30, -1.0))
		_aim(sd + "_LowerLeg", sd + "_Foot", Vector3(x * 0.06, -0.55, -0.85))
		_arm_rest(sd, x)

# The leg wash (design bible row 73): you stay in your seat and your legs reach out until your heels lie on the brass rail
# across the tub. The rail runs along x at this height and z; the ankles go just short of it, toes up, soles to the far side.
const RAIL := Vector2(-0.02, 2.30)       # the middle of the rail: y, z
const RAIL_R := 0.022
static var rail_ankle := Vector2(0.05, 2.21)       # where the ankle joint goes: y, z
static var rail_tip := 1.2                         # how far the toes come up from walking flat, radians
static var rail_over := Vector2(0.12, 2.08)        # y, z: on the way up your heels come back and over the rail, never through it

# w 0 leaves the legs as they are, 1 has the heels on the rail
static func legs_to_rail(sk: Skeleton3D, w: float, aside := 0.0) -> void:
	if w <= 0.0:
		return
	for sd in ["L", "R"]:
		var bones := []
		for n in ["UpperLeg", "LowerLeg", "Foot", "ToeBase"]:
			bones.append(sk.find_bone("J_Bip_%s_%s" % [sd, n]))
		if bones.has(-1):
			continue
		var was := bones.map(func(i): return sk.get_bone_pose_rotation(i))
		var hip: Vector3 = sk.global_transform * sk.get_bone_global_pose(bones[0]).origin
		var knee: Vector3 = sk.global_transform * sk.get_bone_global_pose(bones[1]).origin
		var foot: Vector3 = sk.global_transform * sk.get_bone_global_pose(bones[2]).origin
		var arm := []
		for n in ["UpperArm", "LowerArm", "Hand"]:
			arm.append(sk.find_bone("J_Bip_%s_%s" % [sd, n]))
		var hand: Transform3D = sk.global_transform * sk.get_bone_global_pose(arm[2]) if not arm.has(-1) else Transform3D()
		var along := (knee - hip).normalized()
		var rests := not arm.has(-1) and hand.origin.distance_to(Geometry3D.get_closest_point_to_segment(hand.origin, hip, knee)) < 0.2
		var l1 := hip.distance_to(knee)
		var l2 := knee.distance_to(foot)
		var heel := Vector3(hip.x + aside, rail_ankle.x - 0.02 * aside, rail_ankle.y)      # angled legs reach a touch less far down
		# in the plain wash, straight ahead, the way goes a little nearer you, or the toes catch the rail coming down
		var over := Vector3(lerpf(foot.x, heel.x, 0.5), rail_over.x, rail_over.y - (0.06 if aside == 0.0 else 0.0))
		var goal := foot.lerp(over, w).lerp(over.lerp(heel, w), w)
		var to := goal - hip
		var d := clampf(to.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
		var dir := to.normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var up := (Vector3.UP - dir * dir.y).normalized()          # the knee gives upward
		var at := hip + dir * a + up * sqrt(maxf(0.0, l1 * l1 - a * a))
		_point(sk, bones[0], bones[1], at - hip)
		_point(sk, bones[1], bones[2], hip + dir * d - at)
		var flat := (sk.global_basis * sk.get_bone_global_rest(bones[2]).basis).orthonormalized()
		_turn(sk, bones[2], Basis(Vector3.RIGHT, -rail_tip) * flat)
		sk.set_bone_pose_rotation(bones[3], sk.get_bone_rest(bones[3]).basis.get_rotation_quaternion())
		for k in 4:
			sk.set_bone_pose_rotation(bones[k], (was[k] as Quaternion).slerp(sk.get_bone_pose_rotation(bones[k]), smoothstep(0.0, 0.25 if k < 2 else 1.0, w)))
		if rests:      # a hand lying on your thigh goes up with it
			var now := (sk.global_transform * sk.get_bone_global_pose(bones[1]).origin - hip).normalized()
			now.x = along.x      # up with it, not out to the side: that folded the arm into itself
			var turn := Quaternion(along, now.normalized())
			# half way up the hand is close under the shoulder: your right elbow goes back and down then, out of Wynn's skirt
			_hand_to(sk, arm, Transform3D(Basis(turn) * hand.basis.orthonormalized(), hip + turn * (hand.origin - hip)), 0.35 * sin(PI * w) if sd == "R" else 0.0)

# an arm carried to a new place for its hand, the elbow staying on the side it was
static func _hand_to(sk: Skeleton3D, arm: Array, to: Transform3D, drop := 0.0) -> void:
	var s: Vector3 = sk.global_transform * sk.get_bone_global_pose(arm[0]).origin
	var e: Vector3 = sk.global_transform * sk.get_bone_global_pose(arm[1]).origin
	var h: Vector3 = sk.global_transform * sk.get_bone_global_pose(arm[2]).origin
	var l1 := s.distance_to(e)
	var l2 := e.distance_to(h)
	var reach := to.origin - s
	var d := clampf(reach.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var dir := reach.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var side := e - s + Vector3(0.0, -1.0, -1.0) * drop
	var out := side - dir * side.dot(dir)
	var elbow := s + dir * a + out.normalized() * sqrt(maxf(0.0, l1 * l1 - a * a))
	_point(sk, arm[0], arm[1], elbow - s)
	_point(sk, arm[1], arm[2], s + dir * d - elbow)
	_turn(sk, arm[2], to.basis)

# turn a bone to a world basis, and swing it so its child lies along a world direction
static func _turn(sk: Skeleton3D, i: int, world: Basis) -> void:
	var p := sk.get_bone_parent(i)
	var pg := sk.global_basis * (sk.get_bone_global_pose(p).basis if p >= 0 else Basis())
	sk.set_bone_pose_rotation(i, (pg.orthonormalized().inverse() * world).orthonormalized().get_rotation_quaternion())

static func _point(sk: Skeleton3D, i: int, child: int, dir: Vector3) -> void:
	var g := sk.global_transform * sk.get_bone_global_pose(i)
	var cur: Vector3 = (sk.global_transform * sk.get_bone_global_pose(child).origin - g.origin).normalized()
	_turn(sk, i, Basis(Quaternion(cur, dir.normalized())) * g.basis.orthonormalized())

func _pose_stand() -> void:
	for sd in ["L", "R"]:
		var x := signf(skel.get_bone_global_rest(_bone(sd + "_UpperArm")).origin.x)
		_arm_rest(sd, x)

func _arm_rest(sd: String, x: float) -> void:
	_aim(sd + "_UpperArm", sd + "_LowerArm", Vector3(x * 0.22, -1.0, -0.25))
	_aim(sd + "_LowerArm", sd + "_Hand", Vector3(x * 0.10, -0.55, -1.0))

# --- the frame
func _process(_dt: float) -> void:
	if not ready_ok:
		return
	pose = _want()
	visible = pose != "hidden"
	if not visible:
		return
	_reset()
	var yaw: float = b.yaw
	var back := Vector2(sin(yaw), cos(yaw))
	var eye_pos: Vector2 = b.pos
	var hip_y: float
	if pose == "tub":
		hip_y = b.floor_y + TUB_HIP_UP
		eye_pos += back * BACK
	else:
		hip_y = b.floor_y + 0.98
		eye_pos += back * 0.12
	# the model faces -z, as the camera does at yaw 0
	global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(eye_pos.x, hip_y - _hip_y, eye_pos.y))
	if pose == "tub":
		_pose_tub()
		legs_up = move_toward(legs_up, 1.0 if b.wash != null and b.wash.on and b.wash.legs_wash else 0.0, _dt / 1.6)
		legs_to_rail(skel, smoothstep(0.0, 1.0, legs_up))
	else:
		_pose_stand()
	for sd in hand_target:
		var t: Vector3 = skel.global_transform.affine_inverse() * hand_target[sd]
		var x := 1.0 if sd == "L" else -1.0
		x = signf(skel.get_bone_global_rest(_bone(sd + "_UpperArm")).origin.x)
		_limb(sd + "_UpperArm", sd + "_LowerArm", sd + "_Hand", t, Vector3(x * 0.6, -0.5, 0.3))

# when your body is drawn: in the tub (not while the pipe has you lying back), at the mirror and the basins
func _want() -> String:
	if b.pipe_ritual != null and b.pipe_ritual.active:
		return "hidden"
	if b.wash != null and b.wash.on and b.floor_y < -0.3 and not (b.wash is BathTake):   # the recorded wash has its own
		return "tub"
	if b.mirror != null and b.mirror.wiping:
		return "stand"
	return "hidden"

func reach(side: String, point) -> void:
	if point == null:
		hand_target.erase(side)
	else:
		hand_target[side] = point
