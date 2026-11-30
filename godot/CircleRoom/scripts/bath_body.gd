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
var wrap: MeshInstance3D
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
	for m in root.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 4.0
	_hip_y = skel.get_bone_global_rest(_bone("L_UpperLeg")).origin.y
	_wrap()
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

# a plain linen wrap tied at the waist (the web draws one too)
func _wrap() -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = "J_Bip_C_Hips"
	skel.add_child(at)
	wrap = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.17
	c.bottom_radius = 0.2
	c.height = 0.26
	wrap.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.96, 0.92, 0.84)
	m.roughness = 1.0
	wrap.material_override = m
	wrap.position = Vector3(0, -0.04, 0)
	wrap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	at.add_child(wrap)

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
