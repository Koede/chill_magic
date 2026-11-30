class_name BathPose
extends Node
## Sitting and reaching for the bath attendants (Elenwë and Wynn/Maren), on the VRoid skeleton the Folk loader keeps (bones J_Bip_*).
## Ported from web/bathhouse/lb-figures.js: the POSES / ARMS direction tables (her left, up, her front), the hip height over the seat,
## and a two-bone arm reach in place of LB.hands(). Everything is recomputed from the rest pose every frame while a figure sits or reaches,
## so a figure that stands and reaches for nothing is left alone for any other code that moves its bones.
##
## bath_wash.gd calls for_spot(who, spot, secs) from place() and reach(who, world_point_or_null, ...) in the steps.
## `godot --headless --path . scenes/bath.tscn -- --test-pose` checks the poses (no GPU needed).
## Not done / unseen: the hair is not bent clear of the seat (web layHair), and nothing here has been seen on a real GPU.

const HIP_SEAT := {"rim": 0.10, "pouf": 0.10}          # metres from the seat to the hip joint (web: rimsit / sitpouf)
const TORSO := {"rim": [0.12, 0.08, 0.04, 0.10], "pouf": [0.05, 0.06, 0.04, 0.12]}   # spine, chest, upper chest, neck: lean to her front
const LEGS := {
	"rim": [[0.06, -0.08, 1.0], [0.0, -1.0, 0.08], [0.0, -0.45, 1.0]],     # thigh, shin, foot
	"pouf": [[0.08, -0.05, 1.0], [0.02, -1.0, 0.15], [0.0, -0.4, 1.0]],
}
const ARM_SIT := [[0.12, -1.0, 0.24], [-0.08, -0.42, 1.0], [-0.05, -0.55, 1.0]]   # upper arm, forearm, hand: hands rest on the knees
const CHILD := {"C_Spine": "C_Chest", "C_Chest": "C_UpperChest", "C_UpperChest": "C_Neck", "C_Neck": "C_Head",
	"L_UpperArm": "L_LowerArm", "R_UpperArm": "R_LowerArm", "L_LowerArm": "L_Hand", "R_LowerArm": "R_Hand", "L_Hand": "L_Middle1", "R_Hand": "R_Middle1",
	"L_UpperLeg": "L_LowerLeg", "R_UpperLeg": "R_LowerLeg", "L_LowerLeg": "L_Foot", "R_LowerLeg": "R_Foot", "L_Foot": "L_ToeBase", "R_Foot": "R_ToeBase"}
const OWNED := ["C_Hips", "C_Spine", "C_Chest", "C_UpperChest", "C_Neck", "L_UpperArm", "R_UpperArm", "L_LowerArm", "R_LowerArm", "L_Hand", "R_Hand",
	"L_UpperLeg", "R_UpperLeg", "L_LowerLeg", "R_LowerLeg", "L_Foot", "R_Foot"]

var b: Node3D
var figs := {}        # who -> Dictionary
var t := 0.0

func setup(bath: Node3D) -> void:
	b = bath
	for who in b.folk:
		var root: Node3D = b.folk[who]
		var skel: Skeleton3D = root.find_child("Skel", true, false)
		if skel == null:
			continue
		var f := {"root": root, "skel": skel, "body": skel.get_parent_node_3d(), "idx": {}, "base": {}, "hip_h": 0.0,
			"kind": "rim", "w": 0.0, "want": 0.0, "delay": 0.0, "rate": 1.0,
			"r": 0.0, "want_r": 0.0, "rrate": 1.0, "target": Vector3.ZERO, "hands": ["L"], "wob": 0.0, "lean": Vector3.ZERO, "active": false}
		for n in OWNED:
			var i := skel.find_bone("J_Bip_" + n)
			if i >= 0:
				f.idx[n] = i
				f.base[n] = skel.get_bone_pose_rotation(i)
		for n in CHILD.values():
			var i := skel.find_bone("J_Bip_" + str(n))
			if i >= 0:
				f.idx[n] = i
		if not f.idx.has("C_Hips"):
			continue
		# how high the hip joint stands over the feet, in metres, with the body at rest
		f.hip_h = (skel.global_transform * skel.get_bone_global_rest(f.idx["C_Hips"]).origin).y - root.global_position.y
		figs[who] = f
	if "--test-pose" in OS.get_cmdline_user_args():
		_check.call_deferred()

# --- the calls the wash makes

## spot is one of bath_wash.gd SPOTS: rim, rimArms, rimBack and pouf sit; everything else stands.
func for_spot(who: String, spot: String, secs: float) -> void:
	if spot.begins_with("rim"):
		sit(who, "rim", secs * 0.7, 0.8)
	elif spot == "pouf":
		sit(who, "pouf", secs * 0.75, 0.9)
	else:
		stand(who, 0.6)

func sit(who: String, kind: String, delay := 0.0, blend := 0.8) -> void:
	if not figs.has(who):
		return
	var f: Dictionary = figs[who]
	f.kind = kind
	f.want = 1.0
	f.delay = delay
	f.rate = 1.0 / maxf(blend, 0.05)

func stand(who: String, blend := 0.6) -> void:
	if not figs.has(who):
		return
	var f: Dictionary = figs[who]
	f.want = 0.0
	f.delay = 0.0
	f.rate = 1.0 / maxf(blend, 0.05)
	reach(who, null, "near", blend)      # never stand or walk with an arm still reaching

## Reach a hand (hand: "near" the closer one, "L", "R" or "both") to a world point; target null lets go. wob: a small circling of the hand (a scrub).
func reach(who: String, target, hand := "near", secs := 0.6, wob := 0.0) -> void:
	if not figs.has(who):
		return
	var f: Dictionary = figs[who]
	f.rrate = 1.0 / maxf(secs, 0.05)
	if target == null:
		f.want_r = 0.0
		return
	f.target = target
	f.wob = wob
	f.want_r = 1.0
	if hand == "near":
		var sk: Skeleton3D = f.skel
		var best := "L"
		var bd := INF
		for s in ["L", "R"]:
			var key: String = s + "_UpperArm"
			if not f.idx.has(key):
				continue
			var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(f.idx[key]).origin
			var d := p.distance_to(target)
			if d < bd:
				bd = d
				best = s
		f.hands = [best]
	elif hand == "both":
		f.hands = ["L", "R"]
	else:
		f.hands = [hand]

func is_sitting(who: String) -> bool:
	return figs.has(who) and float(figs[who].w) > 0.5

# --- every frame

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	t += dt
	for who in figs:
		_apply(figs[who], dt)

func _apply(f: Dictionary, dt: float) -> void:
	if f.delay > 0.0:
		f.delay -= dt
	elif f.w != f.want:
		f.w = move_toward(f.w, f.want, dt * f.rate)
	f.r = move_toward(f.r, f.want_r, dt * f.rrate)
	var w: float = smoothstep(0.0, 1.0, f.w)
	var r: float = smoothstep(0.0, 1.0, f.r)
	if w <= 0.0 and r <= 0.0:
		if f.active:
			_rest(f)
			f.active = false
		return
	f.active = true
	_pose(f, w, r)

func _rest(f: Dictionary) -> void:
	var sk: Skeleton3D = f.skel
	for n in f.base:
		sk.set_bone_pose_rotation(f.idx[n], f.base[n])
	f.body.position.y = 0.0

func _pose(f: Dictionary, w: float, r: float) -> void:
	var sk: Skeleton3D = f.skel
	for n in f.base:
		sk.set_bone_pose_rotation(f.idx[n], f.base[n])
	# lower the body so the hip joint sits just over the seat
	f.body.position.y = -(float(f.hip_h) - float(HIP_SEAT[f.kind])) * w
	# which way she leans while she reaches: toward the point, in the skeleton's own flat plane
	var hp: Vector3 = sk.get_bone_global_pose(f.idx["C_Hips"]).origin
	var tgt: Vector3 = Vector3.ZERO
	var lean := Vector3.ZERO
	if r > 0.0:
		tgt = sk.global_transform.affine_inverse() * _target(f)
		lean = Vector3(tgt.x - hp.x, 0.0, tgt.z - hp.z)
		if lean.length() > 0.001:
			lean = lean.normalized()
	if w > 0.0:
		var tor: Array = TORSO[f.kind]
		var names := ["C_Spine", "C_Chest", "C_UpperChest", "C_Neck"]
		for k in 4:
			var d := _fig_dir(0.0, 1.0, tor[k]) + lean * (0.28 * r if k < 2 else 0.0)
			_aim(f, names[k], d, w)
		var lg: Array = LEGS[f.kind]
		for s in ["L", "R"]:
			var sg := 1.0 if s == "L" else -1.0
			_aim(f, s + "_UpperLeg", _fig_dir(sg * lg[0][0], lg[0][1], lg[0][2]), w)
			_aim(f, s + "_LowerLeg", _fig_dir(sg * lg[1][0], lg[1][1], lg[1][2]), w)
			_aim(f, s + "_Foot", _fig_dir(sg * lg[2][0], lg[2][1], lg[2][2]), w)
			_aim(f, s + "_UpperArm", _fig_dir(sg * ARM_SIT[0][0], ARM_SIT[0][1], ARM_SIT[0][2]), w)
			_aim(f, s + "_LowerArm", _fig_dir(sg * ARM_SIT[1][0], ARM_SIT[1][1], ARM_SIT[1][2]), w)
			_aim(f, s + "_Hand", _fig_dir(sg * ARM_SIT[2][0], ARM_SIT[2][1], ARM_SIT[2][2]), w)
	elif r > 0.0:
		# standing and reaching: lean the spine a little too
		_aim(f, "C_Spine", Vector3.UP + lean * 0.20 * r, 1.0)
		_aim(f, "C_Chest", Vector3.UP + lean * 0.20 * r, 1.0)
	if r > 0.0:
		var hands: Array = f.hands
		for s in hands:
			var p := tgt
			if hands.size() > 1:
				p += Vector3(0.09 if s == "R" else -0.09, 0.0, 0.0)
			_reach_arm(f, s, p, r)

# the target in the world, with the little circling of a scrub
func _target(f: Dictionary) -> Vector3:
	var p: Vector3 = f.target
	var wob: float = f.wob
	if wob > 0.0:
		p += Vector3(sin(t * 6.0), 0.0, cos(t * 6.0)) * wob
	return p

# a direction in her own terms (her left, up, her front) in skeleton space: the model's left is -X and its front is -Z (checked on the exported bones)
func _fig_dir(l: float, u: float, fr: float) -> Vector3:
	return Vector3(-l, u, -fr).normalized()

# turn bone `n` so the line to its child points along dir (skeleton space), w of the way from where it points now
func _aim(f: Dictionary, n: String, dir: Vector3, w: float) -> void:
	if not CHILD.has(n) or not f.idx.has(n) or not f.idx.has(CHILD[n]):
		return
	var sk: Skeleton3D = f.skel
	var i: int = f.idx[n]
	var gp := sk.get_bone_global_pose(i)
	var cur := (sk.get_bone_global_pose(f.idx[CHILD[n]]).origin - gp.origin).normalized()
	var want := dir.normalized()
	if cur.dot(want) < -0.9999:
		return
	var goal := cur.slerp(want, w) if w < 1.0 else want
	var rot := Quaternion(cur, goal)
	var nb := Basis(rot) * gp.basis.orthonormalized()
	var par := sk.get_bone_parent(i)
	var pb := Basis.IDENTITY if par < 0 else sk.get_bone_global_pose(par).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (pb.inverse() * nb).get_rotation_quaternion())

# two-bone reach: shoulder, elbow, hand to p (skeleton space); the elbow falls down and out. Stops short when p is further than the arm.
func _reach_arm(f: Dictionary, side: String, p: Vector3, r: float) -> void:
	var up: String = side + "_UpperArm"
	var lo: String = side + "_LowerArm"
	var hd: String = side + "_Hand"
	if not (f.idx.has(up) and f.idx.has(lo) and f.idx.has(hd)):
		return
	var sk: Skeleton3D = f.skel
	var s := sk.get_bone_global_rest(f.idx[up]).origin
	var l1 := s.distance_to(sk.get_bone_global_rest(f.idx[lo]).origin)
	var l2 := sk.get_bone_global_rest(f.idx[lo]).origin.distance_to(sk.get_bone_global_rest(f.idx[hd]).origin)
	s = sk.get_bone_global_pose(f.idx[up]).origin
	var to := p - s
	var d := clampf(to.length(), 0.08, (l1 + l2) * 0.985)
	var dir := to.normalized() if to.length() > 0.001 else Vector3(0, 0, -1)
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var pole := Vector3(-0.5 if side == "L" else 0.5, -1.0, 0.25)
	var perp := (pole - dir * pole.dot(dir)).normalized()
	var elbow := s + dir * a + perp * h
	_aim(f, up, elbow - s, r)
	var e := sk.get_bone_global_pose(f.idx[lo]).origin
	_aim(f, lo, s + dir * d - e, r)
	_aim(f, hd, s + dir * d - e, r)    # the hand carries on along the forearm

# --- check: godot --headless --path . scenes/bath.tscn -- --test-pose
func _check() -> void:
	await get_tree().create_timer(0.5).timeout
	var bad := 0
	for who in figs:
		var f: Dictionary = figs[who]
		var sk: Skeleton3D = f.skel
		var root: Node3D = f.root
		var hips0: float = (sk.global_transform * sk.get_bone_global_pose(f.idx["C_Hips"]).origin).y - root.global_position.y
		for kind in ["rim", "pouf"]:
			sit(who, kind, 0.0, 0.05)
			await get_tree().create_timer(0.4).timeout
			var hy: float = (sk.global_transform * sk.get_bone_global_pose(f.idx["C_Hips"]).origin).y - root.global_position.y
			var knee: Vector3 = sk.global_transform * sk.get_bone_global_pose(f.idx["L_LowerLeg"]).origin
			var hip: Vector3 = sk.global_transform * sk.get_bone_global_pose(f.idx["L_UpperLeg"]).origin
			var fwd: Vector3 = (root.global_transform.basis * (sk.global_transform.basis * Vector3(0, 0, -1))).normalized()
			var thigh := (knee - hip).normalized()
			var ok_hip := absf(hy - float(HIP_SEAT[kind])) < 0.04
			var ok_leg := thigh.dot(fwd) > 0.8
			print("%s %s  hip %.3f (want %.2f, stood %.3f)  thigh.front %.2f  %s" % [("PASS" if ok_hip and ok_leg else "FAIL"), who + " sits " + kind, hy, HIP_SEAT[kind], hips0, thigh.dot(fwd), ""])
			if not (ok_hip and ok_leg):
				bad += 1
		var hand_i: int = f.idx["L_Hand"]
		var sh: Vector3 = sk.global_transform * sk.get_bone_global_pose(f.idx["L_UpperArm"]).origin
		var goal := sh + (sk.global_transform.basis * Vector3(-0.3, -0.1, -0.25))      # in front and to her left, well inside the arm's reach
		reach(who, goal, "L", 0.05)
		await get_tree().create_timer(0.4).timeout
		var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(hand_i).origin
		var gap := hp.distance_to(goal)
		print("%s %s reaches within %.3f m" % [("PASS" if gap < 0.08 else "FAIL"), who, gap])
		if gap >= 0.08:
			bad += 1
		reach(who, null, "near", 0.05)
		stand(who, 0.05)
		await get_tree().create_timer(0.4).timeout
		var back: float = absf((sk.global_transform * sk.get_bone_global_pose(f.idx["C_Hips"]).origin).y - root.global_position.y - hips0)
		print("%s %s stands back up (hip off by %.3f)" % [("PASS" if back < 0.01 else "FAIL"), who, back])
		if back >= 0.01:
			bad += 1
	print("POSE CHECK DONE, failures: ", bad)
	get_tree().quit(1 if bad else 0)
