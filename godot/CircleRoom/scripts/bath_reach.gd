extends Node
## Arm reaches for the bath attendants (Elenwë and Wynn/Maren) during the wash: a hand to your hair, shoulders and back,
## the rinse jug, the towel and the tea cup. The two-bone reach comes from PR #175 (bath_pose.gd); its sitting half is
## left out, because bath_folk.gd now sits, kneels and walks the attendants from the web's own poses.
##
## Runs after bath_folk.gd every frame (process_priority), on top of the pose it has just set, so nothing piles up.
## A figure that a recording is moving (bath_folk.driven[who] == false, the recorded wash in bath_take.gd) is left alone.
## bath_wash.gd calls reach(who, world_point_or_null, hand, secs, wob).
## `godot --headless --path . scenes/bath.tscn -- --test-reach` checks that a hand gets to its point (no GPU needed).

const CHILD := {"L_UpperArm": "L_LowerArm", "R_UpperArm": "R_LowerArm", "L_LowerArm": "L_Hand", "R_LowerArm": "R_Hand",
	"L_Hand": "L_Middle1", "R_Hand": "R_Middle1", "C_Spine": "C_Chest", "C_Chest": "C_UpperChest"}

var b: Node3D
var figs := {}        # who -> Dictionary
var t := 0.0

func setup(bath: Node3D) -> void:
	b = bath
	process_priority = 100      # after bath_folk.gd has laid down this frame's pose
	for who in b.folk:
		var skel: Skeleton3D = null
		if b.actors != null and b.actors.folk_ids.has(who):
			skel = b.actors.folk_ids[who].skel
		if skel == null:
			for s in b.folk[who].find_children("*", "Skeleton3D", true, false):
				skel = s
				break
		if skel == null:
			continue
		var f := {"skel": skel, "idx": {}, "r": 0.0, "want_r": 0.0, "rrate": 1.0, "target": Vector3.ZERO, "hands": ["L"], "wob": 0.0}
		for n in CHILD:
			for m in [n, CHILD[n]]:
				var i := skel.find_bone("J_Bip_" + str(m))
				if i >= 0:
					f.idx[m] = i
		figs[who] = f
	if "--test-reach" in OS.get_cmdline_user_args():
		_check.call_deferred()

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
			var d := (sk.global_transform * sk.get_bone_global_pose(f.idx[key]).origin).distance_to(target)
			if d < bd:
				bd = d
				best = s
		f.hands = [best]
	elif hand == "both":
		f.hands = ["L", "R"]
	else:
		f.hands = [hand]

## Every hand lets go at once (standing up early, the wash ending).
func let_go_all(secs := 0.6) -> void:
	for who in figs:
		reach(who, null, "near", secs)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	t += dt
	for who in figs:
		var f: Dictionary = figs[who]
		f.r = move_toward(f.r, f.want_r, dt * f.rrate)
		if f.r <= 0.0:
			continue
		if b.actors != null and not b.actors.driven.get(who, true):
			continue          # a recording is moving her
		_pose(f, smoothstep(0.0, 1.0, f.r))

func _pose(f: Dictionary, r: float) -> void:
	var sk: Skeleton3D = f.skel
	var tgt: Vector3 = sk.global_transform.affine_inverse() * _target(f)
	# lean the spine a little toward the point, in the skeleton's own flat plane
	if f.idx.has("C_Spine"):
		var hp: Vector3 = sk.get_bone_global_pose(f.idx["C_Spine"]).origin
		var lean := Vector3(tgt.x - hp.x, 0.0, tgt.z - hp.z)
		if lean.length() > 0.001:
			lean = lean.normalized() * 0.08 * r
			for n in ["C_Spine", "C_Chest"]:
				_turn_toward(f, n, lean)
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

# tip bone n's line to its child by `by` (skeleton space), keeping whatever bend the pose gave it
func _turn_toward(f: Dictionary, n: String, by: Vector3) -> void:
	if not f.idx.has(n) or not f.idx.has(CHILD[n]):
		return
	var sk: Skeleton3D = f.skel
	var cur := sk.get_bone_global_pose(f.idx[CHILD[n]]).origin - sk.get_bone_global_pose(f.idx[n]).origin
	if cur.length() < 0.001:
		return
	_aim(f, n, cur.normalized() + by, 1.0)

# turn bone n so the line to its child points along dir (skeleton space), w of the way from where it points now
func _aim(f: Dictionary, n: String, dir: Vector3, w: float) -> void:
	if not CHILD.has(n) or not f.idx.has(n) or not f.idx.has(CHILD[n]):
		return
	var sk: Skeleton3D = f.skel
	var i: int = f.idx[n]
	var gp := sk.get_bone_global_pose(i)
	var cur := (sk.get_bone_global_pose(f.idx[CHILD[n]]).origin - gp.origin).normalized()
	var want := dir.normalized()
	if cur.dot(want) < -0.9999 or cur.is_equal_approx(want):
		return
	var goal := cur.slerp(want, w) if w < 1.0 else want
	var nb := Basis(Quaternion(cur, goal)) * gp.basis.orthonormalized()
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
	var l1 := sk.get_bone_global_rest(f.idx[up]).origin.distance_to(sk.get_bone_global_rest(f.idx[lo]).origin)
	var l2 := sk.get_bone_global_rest(f.idx[lo]).origin.distance_to(sk.get_bone_global_rest(f.idx[hd]).origin)
	var s := sk.get_bone_global_pose(f.idx[up]).origin
	var to := p - s
	var d := clampf(to.length(), 0.08, (l1 + l2) * 0.985)
	var dir := to.normalized() if to.length() > 0.001 else Vector3(0, 0, -1)
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	# the model's left is -X and its front -Z: the elbow drops down, out to her side and a little back
	var pole := Vector3(-0.5 if side == "L" else 0.5, -1.0, 0.25)
	var perp := pole - dir * pole.dot(dir)
	perp = perp.normalized() if perp.length() > 0.001 else Vector3.DOWN
	var elbow := s + dir * a + perp * h
	_aim(f, up, elbow - s, r)
	var e := sk.get_bone_global_pose(f.idx[lo]).origin
	_aim(f, lo, s + dir * d - e, r)
	_aim(f, hd, s + dir * d - e, r)    # the hand carries on along the forearm

# --- check: godot --headless --path . scenes/bath.tscn -- --test-reach
func _check() -> void:
	await get_tree().create_timer(1.0).timeout
	var bad := 0
	for who in figs:
		var f: Dictionary = figs[who]
		if not f.idx.has("L_UpperArm") or not f.idx.has("L_Hand"):
			continue
		var sk: Skeleton3D = f.skel
		var sh: Vector3 = sk.global_transform * sk.get_bone_global_pose(f.idx["L_UpperArm"]).origin
		var goal := sh + (sk.global_transform.basis * Vector3(-0.3, -0.1, -0.25))      # in front and to her left, well inside the arm's reach
		reach(who, goal, "L", 0.05)
		await get_tree().create_timer(0.4).timeout
		var gap := (sk.global_transform * sk.get_bone_global_pose(f.idx["L_Hand"]).origin).distance_to(goal)
		print("%s %s reaches within %.3f m" % [("PASS" if gap < 0.08 else "FAIL"), who, gap])
		if gap >= 0.08:
			bad += 1
		reach(who, null, "near", 0.05)
	print("REACH CHECK DONE, failures: ", bad)
	get_tree().quit(1 if bad else 0)
