extends RefCounted
## The web game's walk (web/bedroom/playable.html): thighs swing, the knee of the leg coming forward bends, and
## circle_walk.gd and bath_folk.gd swing the arms the other way. It only rotates the legs on top of the pose she holds,
## so call it every frame after the pose is set. Nothing is planted or solved; it lets go when she sits or kneels.

const STRIDE := 1.1          # metres for two steps
const THIGH := 0.44
const KNEE := 0.75

var skel: Skeleton3D
var phase := 0.0             # strides walked; her arms swing in time with it
var weight := 0.0            # 1 when she is on her feet, 0 seated or kneeling
var speed := 0.0             # metres a second, smoothed
var amount := 0.0            # how much of the swing shows: fades in and out as she sets off and stops
var last := Vector3()
var fresh := true

func _init(s: Skeleton3D) -> void:
	skel = s

func reset() -> void:
	fresh = true
	weight = 0.0
	speed = 0.0
	amount = 0.0

func _upright() -> bool:
	for sd in ["L", "R"]:
		var a := skel.find_bone("J_Bip_%s_UpperLeg" % sd)
		var b := skel.find_bone("J_Bip_%s_LowerLeg" % sd)
		if a < 0 or b < 0:
			return false
		if (skel.get_bone_global_pose(b).origin - skel.get_bone_global_pose(a).origin).normalized().y > -0.85:
			return false
	return true

func apply(node: Node3D, dt: float) -> void:
	if dt <= 0.0:
		return
	var here := node.global_position
	var moved := Vector2(here.x - last.x, here.z - last.z).length()
	last = here
	if fresh or moved > 0.3:     # just placed, or carried off in one frame: not a step
		fresh = false
		moved = 0.0
	weight = move_toward(weight, 1.0 if _upright() else 0.0, dt * 4.0)
	speed = lerpf(speed, moved / dt, 1.0 - exp(-12.0 * dt))
	phase += moved / STRIDE
	amount = lerpf(amount, clampf(speed / 0.5, 0.0, 1.0), 1.0 - exp(-7.0 * dt))
	var a := amount * weight
	if a < 0.004:
		return
	for sd in ["L", "R"]:
		var w := TAU * phase + (0.0 if sd == "L" else PI)
		_turn("J_Bip_%s_UpperLeg" % sd, THIGH * a * sin(w), true)
		_turn("J_Bip_%s_LowerLeg" % sd, -KNEE * a * maxf(0.0, cos(w)), false)

func _turn(bone: String, angle: float, before: bool) -> void:
	var i := skel.find_bone(bone)
	var q := Quaternion(Vector3.RIGHT, angle)
	var now := skel.get_bone_pose_rotation(i)
	skel.set_bone_pose_rotation(i, q * now if before else now * q)
