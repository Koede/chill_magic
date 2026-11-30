extends RefCounted
## Walking legs. Each foot is set down on the floor and stays exactly there while the body passes over it, then lifts
## and swings to its next place; the knees follow (two-bone reach) and the hips dip when a stride needs it. It reads
## how far the figure really moved, so it suits a stroll, a run, a dance turn or a half step alike. Lay it on after
## the pose and the figure's place are set. It lets go by itself when her legs are not under her (sitting, kneeling).
## Shared by circle_walk.gd, bath_folk.gd and bath_take.gd.

const STANCE := 0.6          # the part of each stride a foot spends on the floor
const LIFT := 0.07           # how high a swinging ankle goes, in metres
const SETTLE := 0.26         # seconds for the small steps that square her feet when she stops or turns

var skel: Skeleton3D
var legs := []               # [upper, lower, foot] bone numbers, left then right
var hips := -1
var hips_home := Vector3()
var phase := 0.25            # strides walked; her arms swing in time with it
var weight := 0.0            # 0 the pose has her legs, 1 the walk has them
var speed := 0.0             # metres a second, smoothed
var walking := false
var feet := []               # {"at", "from", "now": Vector3, "swing": "", "phase" or "timed", "t": float}
var last := Vector3()
var heading := Vector3(0, 0, -1)
var dip := 0.0
var fresh := true

func _init(s: Skeleton3D) -> void:
	skel = s
	for sd in ["L", "R"]:
		legs.append([s.find_bone("J_Bip_%s_UpperLeg" % sd), s.find_bone("J_Bip_%s_LowerLeg" % sd), s.find_bone("J_Bip_%s_Foot" % sd)])
	hips = s.find_bone("J_Bip_C_Hips")
	if hips >= 0:
		hips_home = s.get_bone_pose_position(hips)

# put her feet down afresh, wherever she now is (after a change of place nobody saw)
func reset() -> void:
	fresh = true
	weight = 0.0
	speed = 0.0
	dip = 0.0
	walking = false
	if hips >= 0:
		skel.set_bone_pose_position(hips, hips_home)

func _at(bone: int) -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(bone).origin

# is she on her feet in the pose she holds?
func _upright() -> bool:
	for leg in legs:
		var a := skel.get_bone_global_pose(leg[0]).origin
		var b := skel.get_bone_global_pose(leg[1]).origin
		var c := skel.get_bone_global_pose(leg[2]).origin
		if (b - a).normalized().y > -0.85 or (c - b).normalized().y > -0.85:
			return false
	return true

# floor: a Callable taking a Vector3 and giving the floor's height there
func apply(node: Node3D, floor_at: Callable, dt: float) -> void:
	if hips < 0 or dt <= 0.0 or legs.any(func(l): return l[0] < 0 or l[1] < 0 or l[2] < 0):
		return
	skel.set_bone_pose_position(hips, hips_home)
	var here := node.global_position
	var moved := Vector3(here.x - last.x, 0, here.z - last.z)
	last = here
	if moved.length() > 0.3:      # carried off in one frame: not a step
		reset()
	if fresh:
		moved = Vector3.ZERO
	var up := _upright()
	weight = move_toward(weight, 1.0 if up else 0.0, dt * 4.0)
	if weight <= 0.0:
		fresh = true
		speed = 0.0
		walking = false
		dip = 0.0
		return
	speed = lerpf(speed, moved.length() / dt, 1.0 - exp(-12.0 * dt))
	if moved.length() > 0.0005:
		var way := moved.normalized()
		heading = way if heading.dot(way) < -0.5 else heading.slerp(way, 1.0 - exp(-12.0 * dt))
	# where each ankle would be if she simply stood here
	# How high her ankle rides is read from the standing pose itself, against the figure's own origin (which stands on the
	# floor). The skeleton's rest pose is no use for this: the room's models rest in the seated pose they were exported in.
	var ankle := 0.2
	for leg in legs:
		ankle = minf(ankle, (node.global_transform.affine_inverse() * _at(leg[2])).y * node.global_basis.get_scale().y)
	ankle = clampf(ankle, 0.02, 0.2)
	var home := []
	var length := 0.0
	for leg in legs:
		var p := _at(leg[2])
		p.y = float(floor_at.call(p)) + ankle
		home.append(p)
		length = (_at(leg[0]).distance_to(_at(leg[1])) + _at(leg[1]).distance_to(_at(leg[2])))
	if fresh:
		fresh = false
		feet = []
		for p in home:
			feet.append({"at": p, "from": p, "now": p, "swing": "", "t": 0.0, "p0": 0.0, "h": p.y})
	var moving := speed > 0.07 and up
	var stride := length * clampf(0.62 + speed * 0.45, 0.66, 1.4)
	if moving and not walking:
		# the foot that is further behind goes first
		var behind := 0 if (feet[0].now - home[0]).dot(heading) <= (feet[1].now - home[1]).dot(heading) else 1
		phase = floorf(phase) + (0.75 if behind == 0 else 0.25)
		for f in feet:
			if f.swing != "":
				f.swing = ""
				f.at = f.now
	if not moving and walking:
		for f in feet:
			if f.swing == "phase":
				f.swing = "timed"
				f.from = f.now
				f.t = 0.0
	walking = moving
	if moving:
		phase += moved.length() / stride
	for i in 2:
		var f: Dictionary = feet[i]
		var ankle_y: float = home[i].y
		var p := fposmod(phase + i * 0.5, 1.0)
		if moving:
			# one foot at a time stays down: a stride waits while the other is taking its small step
			if p >= STANCE and f.swing == "" and feet[1 - i].swing != "timed":
				f.swing = "phase"
				f.from = f.now
				f.p0 = p
			if f.swing == "phase":
				if p < STANCE or p < f.p0:
					f.swing = ""
					f.at = Vector3(f.now.x, float(floor_at.call(f.now)) + ankle_y - float(floor_at.call(home[i])), f.now.z)
					f.now = f.at
				else:
					var u := clampf((p - f.p0) / maxf(0.05, 1.0 - f.p0), 0.0, 1.0)
					var land: Vector3 = home[i] + heading * ((1.0 - p) * stride + STANCE * stride * 0.5)
					land.y = float(floor_at.call(land)) + ankle_y - float(floor_at.call(home[i]))
					var want: Vector3 = (f.from as Vector3).lerp(land, smoothstep(0.0, 1.0, u))
					want.y += LIFT * sin(PI * u)
					_move(f, want, dt)
		# a foot left far behind (a sharp turn) or out of square with her once she has stopped takes a small step
		var off := Vector2(f.now.x - home[i].x, f.now.z - home[i].z).length()
		var other: Dictionary = feet[1 - i]
		if f.swing == "" and other.swing == "" and ((not moving and off > 0.06) or off > length * 0.6):
			f.swing = "timed"
			f.from = f.now
			f.t = 0.0
		if f.swing == "timed":
			f.t = minf(1.0, f.t + dt / SETTLE)
			var goal: Vector3 = home[i]
			var want: Vector3 = (f.from as Vector3).lerp(goal, smoothstep(0.0, 1.0, f.t))
			want.y += LIFT * 0.7 * sin(PI * f.t)
			_move(f, want, dt)
			if f.t >= 1.0 and (f.now as Vector3).distance_to(goal) < 0.01:
				f.swing = ""
				f.at = goal
				f.now = goal
		elif f.swing == "":
			# planted: the spot stays, its height follows the floor under her (steps, and the bath's rising ledge)
			f.at.y = float(floor_at.call(f.at)) + ankle_y - float(floor_at.call(home[i]))
			f.now = f.at
	# the hips come down as far as the longer reach needs
	var need := 0.0
	for i in 2:
		var hip := _at(legs[i][0])
		var goal: Vector3 = feet[i].now
		var flat := Vector2(goal.x - hip.x, goal.z - hip.z).length()
		var reach := length * 0.998
		if flat < reach:
			need = maxf(need, hip.y - (goal.y + sqrt(reach * reach - flat * flat)))
	need = clampf(need, 0.0, 0.16)
	dip = lerpf(dip, need, 1.0 - exp(-(30.0 if need > dip else 9.0) * dt))
	var parent := skel.get_bone_parent(hips)
	var above := skel.global_transform.basis if parent < 0 else skel.global_transform.basis * skel.get_bone_global_pose(parent).basis
	skel.set_bone_pose_position(hips, hips_home + above.inverse() * Vector3(0, -dip * weight, 0))
	# and the legs reach for their places, knees forward, soles as the pose has them
	var inv := skel.global_transform.affine_inverse()
	var w := smoothstep(0.0, 1.0, weight)
	for i in 2:
		var leg: Array = legs[i]
		var sole := skel.get_bone_global_pose(leg[2]).basis.orthonormalized()
		var was := [skel.get_bone_pose_rotation(leg[0]), skel.get_bone_pose_rotation(leg[1]), skel.get_bone_pose_rotation(leg[2])]
		var a := skel.get_bone_global_pose(leg[0]).origin
		var l1 := a.distance_to(skel.get_bone_global_pose(leg[1]).origin)
		var l2 := skel.get_bone_global_pose(leg[1]).origin.distance_to(skel.get_bone_global_pose(leg[2]).origin)
		var goal: Vector3 = inv * (feet[i].now as Vector3)
		var d := goal - a
		var reach := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.9995)
		d = d.normalized()
		var along := (l1 * l1 - l2 * l2 + reach * reach) / (2.0 * reach)
		var out := sqrt(maxf(0.0, l1 * l1 - along * along))
		var side := Vector3.FORWARD - d * Vector3.FORWARD.dot(d)
		var knee := a + d * along + side.normalized() * out
		_aim(leg[0], leg[1], knee - a)
		_aim(leg[1], leg[2], a + d * reach - skel.get_bone_global_pose(leg[1]).origin)
		var shin := skel.get_bone_global_pose(leg[1]).basis.orthonormalized()
		skel.set_bone_pose_rotation(leg[2], (shin.inverse() * sole).get_rotation_quaternion())
		if w < 1.0:
			for k in 3:
				skel.set_bone_pose_rotation(leg[k], (was[k] as Quaternion).slerp(skel.get_bone_pose_rotation(leg[k]), w))

# a swinging foot is quick but never jumps, however sharply she turns
func _move(f: Dictionary, want: Vector3, dt: float) -> void:
	f.now = (f.now as Vector3).move_toward(want, maxf(3.0, speed * 3.4) * dt)

func _aim(bone: int, child: int, dir: Vector3) -> void:
	var a := skel.get_bone_global_pose(bone).origin
	var now := (skel.get_bone_global_pose(child).origin - a).normalized()
	var parent := skel.get_bone_parent(bone)
	var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	var mine := skel.get_bone_global_pose(bone).basis.orthonormalized()
	skel.set_bone_pose_rotation(bone, (above.inverse() * Basis(Quaternion(now, dir.normalized())) * mine).get_rotation_quaternion())
