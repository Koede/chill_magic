extends RefCounted
## The companions' walk with planted feet: body_motion.gd's legs, hips, shoulder line and arm swing laid on whoever is posed by
## somebody else every frame (circle_walk.gd). Called like simple_walk.gd, after the pose is set: apply(node, dt), reset() when she
## is carried, seated or kneeling. It sets off and comes to rest from how she is moved, and lets go as she leaves her feet.

const Body := preload("res://scripts/body_motion.gd")
const OVER := ["hips", "spine", "chest", "upper", "clav_L", "clav_R", "thigh_L", "thigh_R", "shin_L", "shin_R", "foot_L", "foot_R", "toe_L", "toe_R",
	"arm_L", "arm_R", "fore_L", "fore_R", "hand_L", "hand_R"]

const LEGS := ["thigh_L", "thigh_R", "shin_L", "shin_R"]
const SNAP := 19.0           # radians a second; a brisk step asks for about eight

var seen := {}               # those joints as they were last drawn
var skel: Skeleton3D
var body                     # body_motion.gd, or null if she has no legs it knows
var phase := 0.0
var weight := 0.0            # 1 when she is on her feet, 0 seated or kneeling
var speed := 0.0             # metres a second, smoothed
var arms := true             # it swings her arms as well
var down := false            # seated, kneeling or lying, whatever her legs look like on the way there
var calm := false            # held close or posed: her weight stays where it is
var tiptoe := 0.0            # metres she is raised on her toes (her node is that much higher; the floor is not)
var ground := Callable()     # Vector3 -> the floor's height there (a stair, a step), or none: the height she stands at
var hips_at := Vector3.ZERO
var last := Vector3.INF
var arm_w := 0.0
var off := {}                # bone key -> what the walk last added to her pose: it fades out of whatever pose comes next
var hips_off := Vector3.ZERO

## `stand` is her standing pose, bone index -> rotation; she is put back as she was
func _init(node: Node3D, s: Skeleton3D, stand: Dictionary) -> void:
	skel = s
	var was := {}
	for i in stand:
		was[i] = skel.get_bone_pose_rotation(i)
		skel.set_bone_pose_rotation(i, stand[i])
	body = Body.make(node, hash(str(node.name)))
	for i in was:
		skel.set_bone_pose_rotation(i, was[i])
	if body != null and not body.legs:
		body = null
	if body != null:
		hips_at = skel.get_bone_pose_position(body.b.hips)
		body.airs = 0.0          # her breath is room_folk.gd's

func reset() -> void:
	last = Vector3.INF
	weight = 0.0
	speed = 0.0
	if body != null:
		skel.set_bone_pose_position(body.b.hips, hips_at)

func _upright() -> bool:
	if down:
		return false
	for sd in ["L", "R"]:
		var a := skel.get_bone_global_pose(body.b["thigh_" + sd]).origin
		var b := skel.get_bone_global_pose(body.b["shin_" + sd]).origin
		var c := skel.get_bone_global_pose(body.b["foot_" + sd]).origin
		if (b - a).normalized().dot(body.up_s) > -0.85 or (c - b).normalized().dot(body.up_s) > -0.7:
			return false
	return true

func apply(node: Node3D, dt: float) -> void:
	if dt <= 0.0 or body == null:
		return
	skel.set_bone_pose_position(body.b.hips, hips_at)
	var here := node.global_position
	var went := Vector3(here.x - last.x, 0.0, here.z - last.z) if last != Vector3.INF else Vector3.ZERO
	var fresh := last == Vector3.INF or went.length() > 0.4
	last = here
	if fresh:                    # just put here: not a step
		went = Vector3.ZERO
		speed = 0.0
	var up := _upright()
	if weight <= 0.0 and (fresh or up):
		body.unit = skel.global_basis.get_scale().y
		body.ground = ground
		body.sunk = tiptoe
		body.plant()
	weight = move_toward(weight, 1.0 if up else 0.0, dt * 3.5)
	speed = lerpf(speed, went.length() / dt, 1.0 - exp(-14.0 * dt))
	if went.length() > 0.0005:
		var way := went.normalized()
		var mix := (body.go as Vector3).lerp(way, 1.0 - exp(-12.0 * dt))
		body.go = way if speed < 0.15 or mix.length() < 0.2 else mix.normalized()      # turning right about has no side to go round by
	body.v = speed
	body.still = calm
	body.sunk = tiptoe
	body.ground = ground
	arm_w = move_toward(arm_w, 1.0 if arms else 0.0, dt * 3.0)
	if weight <= 0.0:
		seen.clear()
		return
	if up:
		var held := {}
		for k in OVER:
			if body.b.has(k):
				held[k] = skel.get_bone_pose_rotation(body.b[k])
		body.legs_only(dt)
		phase = body.phase + 0.25    # as simple_walk.gd counts it: the left thigh is furthest forward a quarter of the way round
		hips_off = skel.get_bone_pose_position(body.b.hips) - hips_at
		for k in held:
			off[k] = ((held[k] as Quaternion).inverse() * skel.get_bone_pose_rotation(body.b[k])).normalized()
			skel.set_bone_pose_rotation(body.b[k], held[k])
	var w := smoothstep(0.0, 1.0, weight)
	skel.set_bone_pose_position(body.b.hips, hips_at + hips_off * w)
	for k: String in off:
		var much := w * (smoothstep(0.0, 1.0, arm_w) if k.begins_with("arm") or k.begins_with("fore") or k.begins_with("hand") else 1.0)
		skel.set_bone_pose_rotation(body.b[k], skel.get_bone_pose_rotation(body.b[k]) * Quaternion.IDENTITY.slerp(off[k], much))
	# a knee passing through straight can ask for more than a leg can do in a frame: no joint of hers turns faster than this
	for k: String in LEGS:
		var q := skel.get_bone_pose_rotation(body.b[k])
		if seen.has(k) and not fresh:
			var a: float = (seen[k] as Quaternion).angle_to(q)
			if a > SNAP * dt:
				q = (seen[k] as Quaternion).slerp(q, SNAP * dt / a)
				skel.set_bone_pose_rotation(body.b[k], q)
		seen[k] = q
