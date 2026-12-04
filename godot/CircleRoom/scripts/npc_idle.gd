extends Node
## Small life for a standing resident (a child of the figure): breathing, a head that follows you within SEE metres, blinks of
## weight from foot to foot, and a slow turn of the whole body towards you when you come near. It only adds rotation to the bones'
## starting pose, so it works on a real VRoid model as on the stand-ins (npc_figure.gd).

const SEE := 4.5
const NEAR := 2.8                       # inside this she turns her body to you, and back when you leave
const MAX_YAW := deg_to_rad(60.0)
const MAX_PITCH := deg_to_rad(20.0)

var fig: Node3D
var skel: Skeleton3D
var base_yaw := 0.0
var bone := {}
var rest := {}
var t := randf() * 10.0
var turn := 0.0                         # the body's turn from base_yaw
var head_yaw := 0.0
var head_pitch := 0.0
var wander := 0.0                       # metres from home it strolls (0 = stands); residents.gd sets these
var home := Vector3.ZERO
var host: Node
var queue := []                         # the waypoints of the walk in hand
var wait := 3.0                         # seconds left to stand at a place
var walking := false
var phase := 0.0                        # step cycle
var speed := 0.85                       # metres a second: an unhurried walk

func _ready() -> void:
	fig = get_parent()
	base_yaw = fig.rotation.y
	for n in fig.find_children("*", "Skeleton3D", true, false):
		skel = n
		break
	if skel == null:
		set_process(false)
		return
	wait = 2.0 + randf() * 4.0
	for b in ["J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_Neck", "J_Bip_C_Head", "J_Bip_C_Hips", "J_Bip_L_UpperLeg", "J_Bip_R_UpperLeg",
			"J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg", "J_Bip_L_UpperArm", "J_Bip_R_UpperArm"]:
		var i := skel.find_bone(b)
		if i >= 0:
			bone[b] = i
			rest[b] = skel.get_bone_pose_rotation(i)

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	t += delta
	var to := cam.global_position - (fig.global_position + Vector3(0, 1.5, 0))
	var d := Vector2(to.x, to.z).length()
	var want_turn := 0.0
	var want_head := 0.0
	var want_pitch := 0.0
	if d < SEE:
		# the angle to you, in the figure's own frame (it faces -Z)
		var yaw_to := atan2(-to.x, -to.z)
		var rel := wrapf(yaw_to - base_yaw, -PI, PI)
		if d < NEAR:
			want_turn = clampf(rel * 0.6, -deg_to_rad(50), deg_to_rad(50))
		want_head = clampf(rel - turn, -MAX_YAW, MAX_YAW)
		want_pitch = clampf(atan2(to.y, maxf(d, 0.1)) * 0.8, -MAX_PITCH, MAX_PITCH)
	_walk(delta, d)
	if walking:
		want_turn = 0.0
	turn = lerp_angle(turn, want_turn, 1.0 - exp(-1.6 * delta))
	head_yaw = lerp_angle(head_yaw, want_head, 1.0 - exp(-3.0 * delta))
	head_pitch = lerpf(head_pitch, -want_pitch, 1.0 - exp(-3.0 * delta))
	fig.rotation.y = base_yaw + turn
	var breath := sin(t * 1.5) * 0.012
	var sway := sin(t * 0.37) * 0.012
	_rot("J_Bip_C_Hips", Quaternion(Vector3(0, 0, 1), sway))
	_rot("J_Bip_C_Spine", Quaternion(Vector3(1, 0, 0), breath) * Quaternion(Vector3(0, 0, 1), -sway * 0.7))
	_rot("J_Bip_C_Chest", Quaternion(Vector3(1, 0, 0), breath * 0.8))
	_rot("J_Bip_C_Neck", Quaternion(Vector3(0, 1, 0), head_yaw * 0.4) * Quaternion(Vector3(1, 0, 0), head_pitch * 0.4))
	_rot("J_Bip_C_Head", Quaternion(Vector3(0, 1, 0), head_yaw * 0.6) * Quaternion(Vector3(1, 0, 0), head_pitch * 0.6))

func _rot(b: String, delta_q: Quaternion) -> void:
	if bone.has(b):
		skel.set_bone_pose_rotation(bone[b], rest[b] * delta_q)

## Wandering: stand a while, then walk to another spot near home along a route that keeps clear of furniture (residents.gd route), stand again.
## It stops and stays put while you are near (you are being talked to).
func _walk(delta: float, d_player: float) -> void:
	var swing := 0.0
	if wander > 0.0 and host != null:
		if not walking:
			if d_player < 2.2:
				wait = maxf(wait, 1.5)               # you are here: it stays and looks at you
			wait -= delta
			if wait <= 0.0:
				_pick()
		elif d_player < 1.3:
			queue.clear()                             # you stepped in front of it: it stops where it is
			walking = false
			wait = 3.0
		if walking:
			var to: Vector3 = queue[0] - fig.position
			to.y = 0.0
			var dist := to.length()
			if dist < 0.08:
				queue.pop_front()
				if queue.is_empty():
					walking = false
					wait = 5.0 + randf() * 9.0
			else:
				var heading := atan2(-to.x, -to.z)
				base_yaw = lerp_angle(base_yaw, heading, 1.0 - exp(-5.0 * delta))
				if absf(wrapf(heading - base_yaw, -PI, PI)) < 0.6:      # turn before setting off
					fig.position += to / dist * minf(speed * delta, dist)
					phase += delta * speed * 4.2
					swing = 1.0
	var sw := sin(phase) * 0.45 * swing
	var knee := maxf(0.0, sin(phase + 1.2)) * 0.5 * swing
	_rot("J_Bip_L_UpperLeg", Quaternion(Vector3(1, 0, 0), sw))
	_rot("J_Bip_R_UpperLeg", Quaternion(Vector3(1, 0, 0), -sw))
	_rot("J_Bip_L_LowerLeg", Quaternion(Vector3(1, 0, 0), -knee if sw > 0 else 0.0))
	_rot("J_Bip_R_LowerLeg", Quaternion(Vector3(1, 0, 0), -knee if sw < 0 else 0.0))
	_arms(sw)

func _pick() -> void:
	for i in 8:
		var a := randf() * TAU
		var target := home + Vector3(cos(a), 0, sin(a)) * (0.8 + randf() * (wander - 0.8))
		var route: Array = host.route(fig.position, target)
		if route.size() >= 2 and route.size() < 60:
			queue = route
			queue.pop_front()
			walking = true
			return
	wait = 6.0

func _arms(sw: float) -> void:
	# the arms were dropped about Z; a swing about the world-ish X of the bone is a gentle forward and back
	_rot("J_Bip_L_UpperArm", Quaternion(Vector3(1, 0, 0), -sw * 0.5))
	_rot("J_Bip_R_UpperArm", Quaternion(Vector3(1, 0, 0), sw * 0.5))
