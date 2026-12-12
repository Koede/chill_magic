extends Node
## A kiss between two grown women, slow and sweet: they turn to each other and hold each other's eyes, one hand
## comes up to the other's cheek and tucks a strand of hair back, the other finds a waist or a shoulder, heads tilt
## opposite ways, their eyes drop to each other's lips and close, they touch lips and stay there a few breaths, part
## still close, open their eyes and smile, hands slide down, and a shy glance away before they ease apart.
## Nothing here is sexual: clothed, held at the face, waist and shoulder, a kiss and a blush (House Rules, rule 4).
##
## One kiss is `start(seconds)`. It is driven entirely from here, on top of whatever pose and gaze the figures already have
## (bath_folk.gd in the bath, circle_walk.gd in the circle room): spine, neck and head bones, the eyes, face shapes,
## two-bone arms to real points on the other's body, a small step in and, if one is shorter, up on her toes, hair and
## hem drag that follows how the head moves, a blush on the cheeks, and a soft kiss sound at the lips.
## Their lips are found on their own face meshes (where the mouth blend shape moves the mesh most), so any two models
## meet properly. Used by scripts/rose_kisses.gd (rose-salt bath night) and scripts/together_more.gd girls_kiss (Elenwë and Juniper).
## Check: res://scenes/bath.tscn -- --eveningbathtest   and   godot --path . res://main.tscn -- --girlskisstest
##
## An actor is a Dictionary: node (Node3D at her feet), skel (Skeleton3D), faces (the MeshInstance3Ds with blend shapes)
## and, optionally, look (Callable(point or null): where her head and eyes follow) and blush (Callable(float): cheeks).

signal finished

const GAP := 0.0               # how near their lips come, metres
const LEN := 10.6              # a kiss, seconds, at time scale 1
const SECS := {"look": 1.4, "reach": 1.6, "in": 4.0, "touch": 4.25, "part": 7.0, "open": 8.2, "ease": 9.0, "done": 10.6}
const LEG := 0.17              # ankle to the ball of the foot, for rising on her toes
const DIP_MAX := 0.17          # the most a taller one lowers her hips, metres (knees bent about 40 degrees each)
const ARM := 0.55              # hips to mouth, to turn a height error into a bow
const HAIR_BONES := "^HairJoint|J_Sec_[LR]_Skirt|J_Sec_[LR]_(Tip|Lower)Sleeve|J_Sec_C_Hood"
const CHEEK_OUT := 0.072       # a hand rests this far out from the middle of the face, on the cheek
const RATE := 22050

var actors: Array = []         # [a, b]
var staged := false
var active := false
var t := 0.0                   # seconds into the kiss (scaled back to its own clock)
var scale := 1.0               # >1 slower
var base: Array = [Vector3.ZERO, Vector3.ZERO]
var shift: Array = [Vector3.ZERO, Vector3.ZERO]
var yaw: Array = [0.0, 0.0]
var lean: Array = [0.0, 0.0]
var turn: Array = [0.0, 0.0]   # extra head turn each needs to face the other squarely, found by looking and correcting
var bow: Array = [0.0, 0.0]    # a taller one bows a little more
var lift: Array = [0.0, 0.0]   # a shorter one rises on her toes
var dip: Array = [0.0, 0.0]    # a taller one softens her knees: her hips come down this far (metres) with her feet where they were
var legs: Array = [[0.42, 0.42], [0.42, 0.42]]    # per actor: thigh and shin lengths, read off her own skeleton
var saved_pos: Array = [{}, {}]    # per actor: bone index -> its position before this frame's change (the hips)
var hand_w: Array = []         # per actor: {"L": 0..1, "R": 0..1}
var hand_role: Array = []      # per actor: {"cheek": "L"|"R", "rest": "waist"|"shoulder"}
var swap := false
var tuck: Array = [{"sign": 1.0, "w": 0.0, "any": 0.0}, {"sign": 1.0, "w": 0.0, "any": 0.0}]    # per actor: which side of her face the other's hand is on, and how far her hair is tucked back
var hair: Array = [{}, {}]    # per actor: {"idx": [...], "v": Vector3, "w": Vector3, "last": Vector3}
var saved: Array = [{}, {}]    # per actor: bone index -> its rotation before this frame's additions
var lips_off: Array = [null, null]
var kisses := 0
var contact_done := false
var parted_done := false
var rustled := false
# what a check reads
var mouth_last: Array = [Vector3.ZERO, Vector3.ZERO]   # where their lips ended last frame, after lean, bow and shift (the bones are reset at the start of each frame)
var have_mouth := false
var near_now := 0.0
var roll_now: Dictionary = {}
var arm_prev: Dictionary = {}      # each arm bone's pose last frame, so no arm bone swings further in a frame than a hand can
var last_dt := 0.033
var pitch: Array = [0.0, 0.0]    # the shorter lifts her chin, the taller tips hers down, for what height the body could not make up
var measured := true            # false when the face meshes gave no vertex data (headless): lip positions are then a guess
var nearest := INF
var lips_sum := 0.0
var lips_n := 0
var worst_body := 0.0
var look_sum := 0.0
var look_n := 0
var worst_hand := 0.0          # furthest a hand on a cheek is from the cheek while it is meant to be there
var hand_n := 0
var sound_kiss: AudioStreamWAV
var sound_part: AudioStreamWAV
var sound_rustle: AudioStream
var player: AudioStreamPlayer3D
var rng := RandomNumberGenerator.new()
var undo: Node
var quiet := false             # no sound (a check running headless)
var speed := 1.0               # the self-checks run time faster

func _init() -> void:
	process_priority = 40      # after the pose for the frame, and after the figures' own gaze and expressions
	rng.randomize()

func setup(a: Dictionary, b: Dictionary) -> void:
	actors = [a, b]
	hand_w = [{"L": 0.0, "R": 0.0}, {"L": 0.0, "R": 0.0}]
	for i in 2:
		var skel: Skeleton3D = actors[i].skel
		var idx := []
		var re := RegEx.create_from_string(HAIR_BONES)
		for k in skel.get_bone_count():
			if re.search(skel.get_bone_name(k)) != null:
				idx.append(k)
		# the locks that frame the face: where their roots sit on the head, to tuck them behind the ear when a hand comes up
		var head_i := skel.find_bone("J_Bip_C_Head")
		var to_head := skel.get_bone_global_rest(head_i).affine_inverse()
		var locks := []
		for k in idx:
			if skel.get_bone_parent(k) == head_i:
				var lp: Vector3 = to_head * skel.get_bone_global_rest(k).origin
				if absf(lp.x) >= 0.075 and lp.z <= 0.04 and lp.y <= 0.11:
					locks.append([k, signf(lp.x)])
		hair[i] = {"idx": idx, "v": Vector3.ZERO, "w": Vector3.ZERO, "last": Vector3.ZERO, "have": false, "locks": locks}
		_cheeks(actors[i])
		legs[i] = _leg_lengths(actors[i])
	sound_kiss = make_kiss_sound(false)
	sound_part = make_kiss_sound(true)
	if ResourceLoader.exists("res://audio/cloth_blanket_1.ogg"):
		sound_rustle = load("res://audio/cloth_blanket_1.ogg")
	player = AudioStreamPlayer3D.new()
	player.unit_size = 2.0
	player.max_db = -6.0
	add_child(player)
	undo = Node.new()
	undo.set_script(load("res://scripts/pair_kiss_undo.gd"))
	undo.pair = self
	add_child(undo)

# ---------------------------------------------------------------- where each of them is, to be face to face
## Stand them face to face at their own places: from here this node holds their places (plus the step in) and facing.
func stage() -> void:
	var a: Node3D = actors[0].node
	var b: Node3D = actors[1].node
	var axis := Vector3(b.global_position.x - a.global_position.x, 0, b.global_position.z - a.global_position.z)
	axis = axis.normalized() if axis.length() > 0.05 else Vector3.BACK
	yaw = [atan2(-axis.x, -axis.z), atan2(axis.x, axis.z)]      # the models face -z
	base = [a.global_position, b.global_position]
	shift = [Vector3.ZERO, Vector3.ZERO]
	staged = true

func unstage() -> void:
	cancel()
	staged = false

## Stand them face to face where they are now (after they have walked there)
func restage_here() -> void:
	staged = false
	stage()

## true once they have eased back to where they stood (a kiss moves each of them up to a hand's breadth)
func settled() -> bool:
	return not active and (shift[0] as Vector3).length() < 0.004 and (shift[1] as Vector3).length() < 0.004 and lift[0] < 0.004 and lift[1] < 0.004

func start(seconds := LEN) -> void:
	if not staged:
		stage()
	active = true
	t = 0.0
	scale = maxf(seconds, 4.0) / LEN
	kisses += 1
	contact_done = false
	have_mouth = false
	roll_now.clear()
	arm_prev.clear()
	parted_done = false
	rustled = false
	swap = kisses % 2 == 0
	# who touches whose cheek, with which hand: the near-side hand of each, so the arms do not cross
	# the shorter one cannot reach a tall one's shoulder: both hold a waist then
	var tall: float = absf(_head(actors[0]).y - _head(actors[1]).y)
	hand_role = [{"cheek": "R" if not swap else "L", "rest": "waist"}, {"cheek": "L" if not swap else "R", "rest": "shoulder" if tall < 0.12 else "waist"}]
	if kisses % 3 == 0:      # now and then both hold a face
		hand_role[1].rest = "cheek2"
		hand_role[0].rest = "cheek2"

func cancel() -> void:
	if active:
		active = false
		for i in 2:
			_clear(i)
		finished.emit()

func _clear(i: int) -> void:
	lean[i] = 0.0
	bow[i] = 0.0
	lift[i] = 0.0
	dip[i] = 0.0
	hand_w[i] = {"L": 0.0, "R": 0.0}
	tuck[i] = {"sign": 1.0, "w": 0.0, "any": 0.0}
	var a: Dictionary = actors[i]
	if a.has("look"):
		a.look.call(null)
	for k in ["Fcl_EYE_Close", "Fcl_EYE_Joy", "Fcl_BRW_Joy", "Fcl_MTH_Fun", "Fcl_MTH_Joy", "Fcl_MTH_U", "Fcl_MTH_A"]:
		_shape(a, k, 0.0)

# ---------------------------------------------------------------- finding parts of a face and a body
func _bone(a: Dictionary, name: String) -> int:
	return (a.skel as Skeleton3D).find_bone(name)

func _pose_pos(a: Dictionary, name: String) -> Vector3:
	var skel: Skeleton3D = a.skel
	var i := skel.find_bone(name)
	return skel.global_transform * skel.get_bone_global_pose(i).origin if i >= 0 else a.node.global_position

func _head(a: Dictionary) -> Vector3:
	return _pose_pos(a, "J_Bip_C_Head")

func _eyes(a: Dictionary) -> Vector3:
	return (_pose_pos(a, "J_Adj_L_FaceEye") + _pose_pos(a, "J_Adj_R_FaceEye")) * 0.5

# which way her face points, flat: from the middle of her head out between her eyes (the head bone's own axes
# are not the face's in these models, so this goes by the eyes)
func _face(a: Dictionary) -> Vector3:
	var d := _eyes(a) - _head(a)
	return Vector3(d.x, 0, d.z).normalized()

# her lips, found on her own face: where the mouth-open blend shape moves the mesh most, held as an offset from the head bone
func _lips_off(i: int) -> Vector3:
	if lips_off[i] != null:
		return lips_off[i]
	var a: Dictionary = actors[i]
	var skel: Skeleton3D = a.skel
	var head := skel.find_bone("J_Bip_C_Head")
	var to_head := skel.get_bone_global_rest(head).affine_inverse()
	var sum := Vector3.ZERO
	var wsum := 0.0
	for m in a.faces:
		var mesh := m.mesh as ArrayMesh
		if mesh == null:
			continue
		var bi: int = m.find_blend_shape_by_name("Fcl_MTH_A")
		if bi < 0:
			continue
		var xf: Transform3D = skel.global_transform.affine_inverse() * m.global_transform
		for sidx in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(sidx)
			var bs := mesh.surface_get_blend_shape_arrays(sidx)
			if bs.size() <= bi or arr[Mesh.ARRAY_VERTEX] == null:
				continue
			var vb: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var d: PackedVector3Array = bs[bi][Mesh.ARRAY_VERTEX]
			for k in vb.size():
				var w := d[k].length()
				if w > 0.004:
					sum += (to_head * (xf * vb[k])) * w
					wsum += w
	if wsum <= 0.0:
		measured = false
	lips_off[i] = sum / wsum if wsum > 0.0 else Vector3(0, -0.05, -0.08)
	return lips_off[i]

func _mouth(i: int) -> Vector3:
	var a: Dictionary = actors[i]
	var skel: Skeleton3D = a.skel
	return skel.global_transform * (skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")) * _lips_off(i))

func _shape(a: Dictionary, shape: String, v: float) -> void:
	for m in a.faces:
		var k: int = m.find_blend_shape_by_name(shape)
		if k >= 0:
			m.set_blend_shape_value(k, v)

# add a rotation given in the skeleton's own space to a bone's pose; its pose is put back at the start of the next frame
func _add(i: int, bone: String, q: Quaternion) -> void:
	var skel: Skeleton3D = actors[i].skel
	var k := skel.find_bone(bone)
	if k < 0:
		return
	_add_idx(i, k, q)

func _add_idx(i: int, k: int, q: Quaternion) -> void:
	var skel: Skeleton3D = actors[i].skel
	var before := skel.get_bone_pose_rotation(k)
	if not saved[i].has(k):
		saved[i][k] = before
	var parent := skel.get_bone_parent(k)
	var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	skel.set_bone_pose_rotation(k, (above.inverse() * Basis(q) * above).get_rotation_quaternion() * before)

## thigh and shin lengths of one of them, from her skeleton's rest pose
func _leg_lengths(a: Dictionary) -> Array:
	var skel: Skeleton3D = a.skel
	var up := skel.find_bone("J_Bip_L_UpperLeg")
	var lo := skel.find_bone("J_Bip_L_LowerLeg")
	var ft := skel.find_bone("J_Bip_L_Foot")
	if up < 0 or lo < 0 or ft < 0:
		return [0.42, 0.42]
	var k := skel.global_transform.basis.get_scale().y
	var t: float = skel.get_bone_global_rest(up).origin.distance_to(skel.get_bone_global_rest(lo).origin) * k
	var s: float = skel.get_bone_global_rest(lo).origin.distance_to(skel.get_bone_global_rest(ft).origin) * k
	return [maxf(t, 0.2), maxf(s, 0.2)]

## Her knees give: the hips drop by `d` while the feet stay where they stood. The thigh swings forward by a, the shin back
## by a + c so that it points straight under the knee's forward reach (t sin a = s sin c puts the ankle under the hip), and
## the foot turns back by c to lie flat again. d is what a and c make of the leg's length: t (1 - cos a) + s (1 - cos c).
func _knees(i: int, d: float) -> void:
	if d < 0.002:
		return
	var t: float = legs[i][0]
	var s: float = legs[i][1]
	var lo := 0.0
	var hi := 1.2
	for n in 24:      # the angle that lowers the hips by d (it grows steadily with a)
		var a := (lo + hi) * 0.5
		var c := asin(clampf(t * sin(a) / s, -0.99, 0.99))
		if t * (1.0 - cos(a)) + s * (1.0 - cos(c)) < d:
			lo = a
		else:
			hi = a
	var a := (lo + hi) * 0.5
	var c := asin(clampf(t * sin(a) / s, -0.99, 0.99))
	var skel: Skeleton3D = actors[i].skel
	var hips := skel.find_bone("J_Bip_C_Hips")
	if hips >= 0:
		if not saved_pos[i].has(hips):
			saved_pos[i][hips] = skel.get_bone_pose_position(hips)
		var k := skel.global_transform.basis.get_scale().y
		skel.set_bone_pose_position(hips, skel.get_bone_pose_position(hips) - Vector3(0.0, d / k, 0.0))
	for side in ["L", "R"]:
		_add(i, "J_Bip_%s_UpperLeg" % side, Quaternion(Vector3.RIGHT, a))
		_add(i, "J_Bip_%s_LowerLeg" % side, Quaternion(Vector3.RIGHT, -(a + c)))
		_add(i, "J_Bip_%s_Foot" % side, Quaternion(Vector3.RIGHT, c))

func restore() -> void:
	for i in 2:
		var skel: Skeleton3D = actors[i].skel
		for k in saved[i]:
			skel.set_bone_pose_rotation(k, saved[i][k])
		saved[i].clear()
		for k in saved_pos[i]:
			skel.set_bone_pose_position(k, saved_pos[i][k])
		saved_pos[i].clear()

# ---------------------------------------------------------------- the cheeks go pink
# a soft rose on the cheeks and the tip of the nose, drawn once and laid on the face's own skin as light it gives off
func _cheeks(a: Dictionary) -> void:
	if a.has("blush"):
		return
	var image := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var v := 0.0
			for cx in [40.0, 88.0]:
				v = maxf(v, 0.75 * clampf(1.0 - Vector2(x - cx, y - 85.0).length() / 17.0, 0.0, 1.0))
			v = maxf(v, 0.3 * clampf(1.0 - Vector2(x - 64.0, y - 78.0).length() / 9.0, 0.0, 1.0))
			image.set_pixel(x, y, Color(0.745 * v, 0.204 * v, 0.275 * v))
	var texture := ImageTexture.create_from_image(image)
	var mats := []
	for mesh in a.faces:
		for s in mesh.mesh.get_surface_count():
			var m: Material = mesh.get_active_material(s)
			if m is BaseMaterial3D and "Face_00" in m.resource_name:
				var own: BaseMaterial3D = m.duplicate()
				own.emission_enabled = true
				own.emission = Color.BLACK
				own.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
				own.emission_texture = texture
				own.emission_energy_multiplier = 0.0
				mesh.set_surface_override_material(s, own)
				mats.append(own)
	a["blush"] = func(v: float):
		for m in mats:
			m.emission_energy_multiplier = v

# ---------------------------------------------------------------- time
static func ramp(x: float, a: float, b: float) -> float:
	var u := clampf((x - a) / (b - a), 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)      # smootherstep: no jerk at either end

func _process(dt: float) -> void:
	if not staged or actors.is_empty():
		return
	dt = minf(dt, 0.1)
	last_dt = dt
	var a: Node3D = actors[0].node
	var b: Node3D = actors[1].node
	if active:
		t += dt * speed / scale
		if t >= SECS.done:
			active = false
			for i in 2:
				_clear(i)
			finished.emit()
	# who is where: first put them where last frame's steps left them (so the lean, the hands and the lips below are all
	# worked out against where they really stand), then step; the step shows from the next frame on
	if not active:
		for i in 2:
			lean[i] = lerpf(lean[i], 0.0, 1.0 - exp(-4.0 * dt))
		shift[0] = (shift[0] as Vector3).move_toward(Vector3.ZERO, dt * 0.16)
		shift[1] = (shift[1] as Vector3).move_toward(Vector3.ZERO, dt * 0.16)
		lift = [move_toward(lift[0], 0.0, dt * 0.2), move_toward(lift[1], 0.0, dt * 0.2)]
		bow = [move_toward(bow[0], 0.0, dt * 0.5), move_toward(bow[1], 0.0, dt * 0.5)]
		dip = [move_toward(dip[0], 0.0, dt * 0.2), move_toward(dip[1], 0.0, dt * 0.2)]
	a.global_position = base[0] + shift[0] + Vector3(0, lift[0], 0)
	b.global_position = base[1] + shift[1] + Vector3(0, lift[1], 0)
	var ab := Vector3(b.global_position.x - a.global_position.x, 0, b.global_position.z - a.global_position.z)
	if ab.length() > 0.05:
		ab = ab.normalized()
		yaw = [atan2(-ab.x, -ab.z), atan2(ab.x, ab.z)]
	a.global_rotation.y = yaw[0]
	b.global_rotation.y = yaw[1]
	if active:
		_kiss(dt)
	_hair(dt)
	mouth_last = [_mouth(0), _mouth(1)]
	have_mouth = true
	# the check numbers, read off what is on screen now (after this frame's turn, lean and shift are all in)
	if active and near_now > 0.5 and t > SECS.touch:
		for i in 2:
			var o: Node3D = actors[1 - i].node
			var me: Node3D = actors[i].node
			var to_o := Vector3(o.global_position.x - me.global_position.x, 0, o.global_position.z - me.global_position.z).normalized()
			var fwd := -me.global_basis.z
			worst_body = maxf(worst_body, rad_to_deg(Vector3(fwd.x, 0, fwd.z).normalized().angle_to(to_o)))
			var fd: Vector3 = _eyes(actors[i]) - _head(actors[i])
			if Vector2(fd.x, fd.z).length() > 0.05:      # with her head tipped right down, 'which way her face points on the floor' means nothing
				look_sum += rad_to_deg(_face(actors[i]).angle_to(to_o))
				look_n += 1

# ---------------------------------------------------------------- the kiss itself
func _kiss(dt: float) -> void:
	# her face off the line to the other, for the check, and each one's own clock: the one who starts is a heartbeat ahead
	var T := [t, t - 0.45]
	var from := [actors[0], actors[1]]
	var m_a: Vector3 = mouth_last[0] if have_mouth else _mouth(0)
	var m_b: Vector3 = mouth_last[1] if have_mouth else _mouth(1)
	var gap := m_a.distance_to(m_b)
	var contact := [0.0, 0.0]
	for i in 2:
		var x: float = T[i]
		lean[i] = ramp(x, SECS.reach, SECS["in"]) - 0.65 * ramp(x, SECS.part, SECS.open - 0.3) - 0.35 * ramp(x, SECS.ease, SECS.done - 0.4)
		contact[i] = ramp(x, SECS["in"] - 1.0, SECS.touch) * (1.0 - ramp(x, SECS.part, SECS.part + 0.9))
	var c: float = minf(contact[0], contact[1])
	var near: float = maxf(lean[0], lean[1])
	var s := 0.5 + 0.5 * sin(t * 1.1)
	# how the bodies go in: lean from the hips, the neck and the head opposite ways so the noses pass
	for i in 2:
		var l: float = lean[i]
		var sg := 1.0 if i == 0 else -1.0
		var extra: float = bow[i] * l
		_add(i, "J_Bip_C_Spine", Quaternion(Vector3.RIGHT, -0.07 * l - extra * 0.35))
		_add(i, "J_Bip_C_Chest", Quaternion(Vector3.RIGHT, -0.05 * l - extra * 0.3))
		_add(i, "J_Bip_C_UpperChest", Quaternion(Vector3.RIGHT, -0.08 * l - extra * 0.35) * Quaternion(Vector3.UP, 0.06 * sg * l))
		_add(i, "J_Bip_C_Neck", Quaternion(Vector3.RIGHT, -0.08 * l) * Quaternion(Vector3.UP, (0.16 * sg + turn[i] * 0.4) * l) * Quaternion(Vector3.BACK, 0.04 * sg * l))
		_add(i, "J_Bip_C_Head", Quaternion(Vector3.BACK, 0.20 * sg * l) * Quaternion(Vector3.RIGHT, -0.05 * c + pitch[i]) * Quaternion(Vector3.UP, turn[i] * 0.6))
		# the taller one's knees give, so her mouth comes down without her back bending double
		_knees(i, dip[i])
		# on her toes: the foot rolls onto the ball of it
		if lift[i] > 0.002:
			var ang := asin(clampf(lift[i] / LEG, 0.0, 0.9))
			_add(i, "J_Bip_L_Foot", Quaternion(Vector3.RIGHT, -ang))
			_add(i, "J_Bip_R_Foot", Quaternion(Vector3.RIGHT, -ang))
	# in, until the lips meet; each steps half the way to the other's lips; out again after, slowly
	var d := m_b - m_a
	if c > 0.02:
		var k := minf(1.0, dt * 5.0) * c
		var along := Vector3(d.x, 0.0, d.z)
		var flat := along * maxf(0.0, 1.0 - GAP / maxf(along.length(), 0.001))
		shift[0] = (shift[0] as Vector3) + flat * 0.5 * k
		shift[1] = (shift[1] as Vector3) - flat * 0.5 * k
		for i in 2:
			shift[i] = (shift[i] as Vector3).limit_length(0.22)
		# up and down: the shorter rises on her toes, the taller bows, until their mouths are level
		var ymid := (m_a.y + m_b.y) * 0.5
		var ys := [m_a.y, m_b.y]
		for i in 2:
			var e: float = ymid - ys[i]
			if e > 0.0:
				lift[i] = clampf(lift[i] + e * dt * 7.0 * c, 0.0, 0.10)
			else:      # the taller one: her knees give first (a body does), her back bows for the rest
				var below := -e * dt * 7.0 * c
				var knees := 0.0 if Slot.has(self, "--nokneebend") else minf(below * 0.6, maxf(DIP_MAX - dip[i], 0.0))
				dip[i] += knees
				bow[i] = clampf(bow[i] + (below - knees) / ARM, 0.0, 0.55)
		for i in 2:
			var want: float = clampf(((ys[1 - i] as float) - (ys[i] as float)) * 3.2, -0.35, 0.35) * c
			pitch[i] = lerpf(pitch[i], want, minf(1.0, dt * 4.0))
		nearest = minf(nearest, gap)
		if t > SECS.touch + 0.3 and t < SECS.part - 0.3:
			lips_sum += gap
			lips_n += 1
	else:
		for i in 2:
			pitch[i] = lerpf(pitch[i], 0.0, minf(1.0, dt * 2.0))
			var back: float = 0.07 if t > SECS.part else 0.0
			shift[i] = (shift[i] as Vector3).move_toward(Vector3.ZERO, dt * back * (1.0 if t > SECS.ease else 0.2))
			if t > SECS.ease:
				lift[i] = move_toward(lift[i], 0.0, dt * 0.05)
				bow[i] = move_toward(bow[i], 0.0, dt * 0.12)
				dip[i] = move_toward(dip[i], 0.0, dt * 0.05)
	# the apart distance never closer than bodies allow: the lean does the rest
	var apart := Vector2((base[1] + shift[1]).x - (base[0] + shift[0]).x, (base[1] + shift[1]).z - (base[0] + shift[0]).z).length()
	if apart < 0.17:
		var back_: Vector3 = (0.17 - apart) * 0.5 * Vector3(base[1].x - base[0].x, 0.0, base[1].z - base[0].z).normalized()
		shift[0] = (shift[0] as Vector3) - back_
		shift[1] = (shift[1] as Vector3) + back_
	# steer each face onto the other
	for i in 2:
		var o: Node3D = actors[1 - i].node
		var me: Node3D = actors[i].node
		var to_o := Vector3(o.global_position.x - me.global_position.x, 0, o.global_position.z - me.global_position.z).normalized()
		var err := _face(actors[i]).signed_angle_to(to_o, Vector3.UP)
		if near > 0.05:
			turn[i] = clampf(turn[i] + err * minf(1.0, dt * 6.0) * near, -0.9, 0.9)
		else:
			turn[i] *= 1.0 - minf(1.0, dt * 3.0)
	near_now = near
	_faces(T, contact)
	_gaze(T)
	_hands(T)
	_sounds()

# ---------------------------------------------------------------- faces: eyes, smile, blush
func _faces(T: Array, contact: Array) -> void:
	for i in 2:
		var x: float = T[i]
		var a: Dictionary = actors[i]
		var smile := ramp(x, 0.3, 1.6) * (1.0 - 0.6 * ramp(x, SECS["in"], SECS.touch)) * (1.0 - ramp(x, SECS.part - 0.6, SECS.part))
		smile = maxf(smile, ramp(x, SECS.open - 0.4, SECS.open + 0.7) * (1.0 - ramp(x, SECS.done - 1.0, SECS.done)) * 1.0)
		# lids: a slow blink while they look at each other, heavy as they lean in, shut for the kiss, open slowly after
		var blink := 0.0
		for bt in [1.05, 2.2 + 0.2 * i]:
			var u: float = (x - bt) / 0.22
			if u > 0.0 and u < 1.0:
				blink = maxf(blink, sin(u * PI))
		var heavy := 0.32 * ramp(x, 2.3, 3.1)
		var shut := ramp(x, 3.45, 3.95) * (1.0 - ramp(x, SECS.part + 0.5, SECS.open))
		var lids := maxf(maxf(blink, heavy * (1.0 - shut)), shut)
		var joy := 0.5 * smile * (1.0 - lids)
		_shape(a, "Fcl_EYE_Close", lids)
		_shape(a, "Fcl_EYE_Joy", joy)
		_shape(a, "Fcl_BRW_Joy", 0.4 * smile)
		# the mouth: a smile, softly pursed as they touch, a breath of an open one as they part
		var c: float = contact[i]
		_shape(a, "Fcl_MTH_Fun", 0.75 * smile * (1.0 - c))
		_shape(a, "Fcl_MTH_Joy", 0.25 * smile * (1.0 - c))
		_shape(a, "Fcl_MTH_U", 0.3 * c)
		_shape(a, "Fcl_MTH_A", 0.09 * ramp(x, SECS.part - 0.2, SECS.part + 0.4) * (1.0 - ramp(x, SECS.part + 0.6, SECS.open)))
		var pink := 0.15 + 0.85 * ramp(x, 0.5, 3.6)
		pink *= 1.0 - 0.2 * ramp(x, SECS.done - 1.5, SECS.done)
		a.blush.call(pink)

# where each of them looks: into the other's eyes, down to her lips, closed, up again, a shy glance away and back
func _gaze(T: Array) -> void:
	for i in 2:
		var x: float = T[i]
		var o := 1 - i
		var other: Dictionary = actors[o]
		var eyes := _eyes(other)
		var mouth := _mouth(o)
		var p := eyes
		p = eyes.lerp(mouth, ramp(x, 2.4, 3.0) * (1.0 - ramp(x, 3.5, 3.9)))
		# the shy glance: eyes down and to the side, back up with a smile
		var shy := ramp(x, SECS.ease + 0.3, SECS.ease + 0.8) * (1.0 - ramp(x, SECS.done - 0.7, SECS.done - 0.2))
		if shy > 0.0:
			var side: Vector3 = (Vector3.UP.cross(_face(other))) * (0.18 if i == 0 else -0.18)
			p = p.lerp(eyes + side + Vector3(0, -0.22, 0), shy)
		if actors[i].has("look"):
			actors[i].look.call(p if x > -0.01 else null)
		# the eyes themselves: down to the lips while she looks there, rolling shut with the lids
		var down := -0.16 * ramp(x, 2.4, 3.0) * (1.0 - ramp(x, 3.5, 3.9)) - 0.1 * shy
		if absf(down) > 0.001:
			_add(i, "J_Adj_L_FaceEye", Quaternion(Vector3.RIGHT, down))
			_add(i, "J_Adj_R_FaceEye", Quaternion(Vector3.RIGHT, down))
		if shy > 0.0:
			_add(i, "J_Bip_C_Head", Quaternion(Vector3.RIGHT, -0.1 * shy))

# ---------------------------------------------------------------- hands
func _hands(T: Array) -> void:
	for i in 2:
		var x: float = T[i]
		var role: Dictionary = hand_role[i]
		var o := 1 - i
		var other: Dictionary = actors[o]
		var cheek_side: String = role.cheek
		var w_cheek := ramp(x, SECS.reach, 3.0) * (1.0 - ramp(x, SECS.ease + 0.6, SECS.done - 0.5))
		var w_rest := ramp(x, SECS.reach + 0.5, 3.3) * (1.0 - ramp(x, SECS.ease + 0.8, SECS.done - 0.3))
		var rest_side: String = "L" if cheek_side == "R" else "R"
		hand_w[i][cheek_side] = w_cheek
		hand_w[i][rest_side] = w_rest
		var skel: Skeleton3D = actors[i].skel
		var up := Vector3.UP
		# the cheek: first a touch at the hair by the ear to tuck it back, then down onto the cheek, a thumb stroking
		var cheek := _cheek_point(i, o, cheek_side)
		var temple := cheek + Vector3(0, 0.045, 0)
		var path := ramp(x, 2.0, 3.0)
		var along_cheek := temple.lerp(cheek, path)
		along_cheek += up * (0.006 * sin(t * 2.4)) * ramp(x, 3.6, 4.6) * (1.0 - ramp(x, SECS.part, SECS.part + 0.6))      # a thumb stroking
		var slide := ramp(x, SECS.ease - 0.4, SECS.ease + 0.6)      # after the kiss it slides down to her shoulder
		var shoulder := _pose_pos(other, "J_Bip_%s_UpperArm" % ("L" if cheek_side == "R" else "R")) + Vector3(0, 0.03, 0)
		var target := along_cheek.lerp(shoulder, slide)
		var local_c: Vector3 = skel_local(o, cheek)
		tuck[o] = {"sign": signf(local_c.x), "w": w_cheek * ramp(x, 2.0, 2.9), "any": ramp(x, 2.0, 3.2) * (1.0 - ramp(x, SECS.ease + 0.6, SECS.done - 0.3))}
		if w_cheek > 0.001:
			_reach(i, cheek_side, target, w_cheek, other, (_eyes(other).lerp(_mouth(o), 0.5) - cheek))
			if w_cheek > 0.95 and slide < 0.01 and x > 4.8:      # the held kiss, not the half second of closing in (the lean and the hand are both moving then)
				worst_hand = maxf(worst_hand, _hand_pos(i, cheek_side).distance_to(cheek))
				hand_n += 1
		if w_rest > 0.001:
			var rest: Vector3
			match role.rest:
				"waist":
					rest = _pose_pos(other, "J_Bip_C_Spine") + (Vector3.UP.cross(_face(other)) * (1.0 if rest_side == "L" else -1.0)).normalized() * 0.11 + _face(other) * -0.02
					rest = rest.lerp(rest + _face(other) * 0.04, 0.0)
				"cheek2":
					rest = _cheek_point(i, o, rest_side)
					rest = (_cheek_point(i, o, rest_side) + Vector3(0, 0.045, 0)).lerp(rest, path)
				_:
					rest = _pose_pos(other, "J_Bip_%s_UpperArm" % rest_side) + Vector3(0, 0.025, 0) + (_pose_pos(actors[i], "J_Bip_C_Chest") - _pose_pos(other, "J_Bip_C_Chest")).normalized() * 0.03
			_reach(i, rest_side, rest, w_rest, other, (_pose_pos(other, "J_Bip_C_Spine") - rest) if role.rest != "cheek2" else (_eyes(other).lerp(_mouth(o), 0.5) - rest))

# a point in the world, in the head bone's own space of actor i
func skel_local(i: int, point: Vector3) -> Vector3:
	var skel: Skeleton3D = actors[i].skel
	var head := skel.find_bone("J_Bip_C_Head")
	return skel.get_bone_global_pose(head).affine_inverse() * (skel.global_transform.affine_inverse() * point)

# the point on the other's cheek this hand reaches: the cheek on the same side of her face as the hand's own shoulder
func _cheek_point(i: int, o: int, side: String) -> Vector3:
	var other: Dictionary = actors[o]
	var eyes := _eyes(other)
	var mouth := _mouth(o)
	var mid := eyes.lerp(mouth, 0.5)
	var left: Vector3 = Vector3.UP.cross(_face(other)).normalized()      # her left
	var shoulder := _pose_pos(actors[i], "J_Bip_%s_UpperArm" % side)
	var plus := mid + left * CHEEK_OUT
	var minus := mid - left * CHEEK_OUT
	return plus if plus.distance_to(shoulder) < minus.distance_to(shoulder) else minus

func _hand_pos(i: int, side: String) -> Vector3:
	return _pose_pos(actors[i], "J_Bip_%s_Hand" % side)

# two-bone reach of one arm to a point in the world, w of the way from the pose it has now; the elbow drops out and back
func _reach(i: int, side: String, point: Vector3, w: float, other: Dictionary, palm_to := Vector3.ZERO) -> void:
	var skel: Skeleton3D = actors[i].skel
	var up_i := skel.find_bone("J_Bip_%s_UpperArm" % side)
	var lo_i := skel.find_bone("J_Bip_%s_LowerArm" % side)
	var hd_i := skel.find_bone("J_Bip_%s_Hand" % side)
	if up_i < 0 or lo_i < 0 or hd_i < 0:
		return
	var inv := skel.global_transform.affine_inverse()
	var p := inv * point
	var l1 := skel.get_bone_global_rest(up_i).origin.distance_to(skel.get_bone_global_rest(lo_i).origin)
	var l2 := skel.get_bone_global_rest(lo_i).origin.distance_to(skel.get_bone_global_rest(hd_i).origin)
	var s := skel.get_bone_global_pose(up_i).origin
	var to := p - s
	var dist := clampf(to.length(), 0.08, (l1 + l2) * 0.985)
	var dir := to.normalized() if to.length() > 0.001 else Vector3(0, 0, -1)
	var along := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(0.0, l1 * l1 - along * along))
	# her elbow: down, out away from the other, a little back
	var toward: Vector3 = ((actors[1 - i].node.global_position as Vector3) - (actors[i].node.global_position as Vector3)).normalized()
	var out: Vector3 = Vector3.UP.cross(toward) * (1.0 if side == "R" else -1.0)
	var pole_w: Vector3 = Vector3(0, -1.0, 0) + out * 0.5 - toward * 0.2
	var pole: Vector3 = (inv.basis * pole_w).normalized()
	var perp: Vector3 = pole - dir * pole.dot(dir)
	perp = perp.normalized() if perp.length() > 0.001 else Vector3.DOWN
	var elbow: Vector3 = s + dir * along + perp * h
	_aim(i, "J_Bip_%s_UpperArm" % side, "J_Bip_%s_LowerArm" % side, elbow - s, w)
	var e := skel.get_bone_global_pose(lo_i).origin
	_aim(i, "J_Bip_%s_LowerArm" % side, "J_Bip_%s_Hand" % side, s + dir * dist - e, w)
	# the hand lies along the forearm and then curls its fingers a little round whatever it holds
	_aim(i, "J_Bip_%s_Hand" % side, "J_Bip_%s_Middle1" % side, s + dir * dist - e, w)
	# the palm turns to face what it touches (a hand's palm is its -Y side in these models' rest pose). A forearm turns about
	# its own length, so most of the roll goes into the forearm and the rest into the wrist, each only so far as a real one
	# goes, and the angle is followed round (never jumping from one side of a half turn to the other) so nothing flips
	if palm_to != Vector3.ZERO:
		var hb := skel.get_bone_global_pose(hd_i).basis.orthonormalized()
		var axis: Vector3 = (skel.get_bone_global_pose(hd_i).origin - skel.get_bone_global_pose(lo_i).origin).normalized()
		var palm: Vector3 = hb * Vector3(0, -1, 0)
		var want: Vector3 = (inv.basis * palm_to).normalized()
		var pp: Vector3 = palm - axis * palm.dot(axis)
		var wp: Vector3 = want - axis * want.dot(axis)
		if pp.length() > 0.01 and wp.length() > 0.01:
			var key := "%d%s" % [i, side]
			var prev: float = roll_now.get(key, 0.0)
			var goal: float = clampf(prev + wrapf(pp.signed_angle_to(wp, axis) - prev, -PI, PI), -2.5, 2.5)
			var roll: float = lerpf(prev, goal, minf(1.0, last_dt * 4.0))
			roll_now[key] = roll
			var forearm: float = clampf(roll, -1.5, 1.5)
			_add_idx(i, lo_i, Quaternion(axis, forearm * w))
			_add_idx(i, hd_i, Quaternion(axis, clampf(roll - forearm, -1.0, 1.0) * w))
	# near a straight arm the elbow's angle changes very fast for a small move of the hand: let no arm bone turn faster
	# than 12 rad/s, which is quick for an arm and smooth to watch
	for k in [up_i, lo_i, hd_i]:
		var cur := skel.get_bone_pose_rotation(k)
		var last: Variant = arm_prev.get(Vector2i(i, k))
		if last != null and Engine.get_process_frames() - int(arm_prev.get(Vector3i(i, k, -1), 0)) <= 2:
			var pq: Quaternion = last
			if pq.dot(cur) < 0.0:
				pq = -pq
			var ang := 2.0 * acos(minf(1.0, pq.dot(cur)))
			var most := 12.0 * last_dt
			if ang > most:
				cur = pq.slerp(cur, most / ang)
				skel.set_bone_pose_rotation(k, cur)
		arm_prev[Vector2i(i, k)] = cur
		arm_prev[Vector3i(i, k, -1)] = Engine.get_process_frames()
	var curl: float = w * (-0.45 if side == "R" else 0.45)
	for finger in ["Index", "Middle", "Ring", "Little"]:
		for k in 3:
			var fi := skel.find_bone("J_Bip_%s_%s%d" % [side, finger, k + 1])
			if fi >= 0:
				if not saved[i].has(fi):
					saved[i][fi] = skel.get_bone_pose_rotation(fi)
				skel.set_bone_pose_rotation(fi, skel.get_bone_pose_rotation(fi) * Quaternion(Vector3(0, 0, 1), curl * (0.6 if k == 0 else 1.0)))

# turn bone `bone` so the line to its child points along `dir` (skeleton space), w of the way from where it points now
func _aim(i: int, bone: String, child: String, dir: Vector3, w: float) -> void:
	var skel: Skeleton3D = actors[i].skel
	var k := skel.find_bone(bone)
	var c := skel.find_bone(child)
	if k < 0 or c < 0:
		return
	var gp := skel.get_bone_global_pose(k)
	var cur := (skel.get_bone_global_pose(c).origin - gp.origin).normalized()
	var want := dir.normalized()
	if cur.dot(want) < -0.9999 or cur.is_equal_approx(want):
		return
	var goal := cur.slerp(want, w)
	var nb := Basis(Quaternion(cur, goal)) * gp.basis.orthonormalized()
	var parent := skel.get_bone_parent(k)
	var pb := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	if not saved[i].has(k):
		saved[i][k] = skel.get_bone_pose_rotation(k)
	skel.set_bone_pose_rotation(k, (pb.inverse() * nb).get_rotation_quaternion())

# ---------------------------------------------------------------- hair and hems follow how the head moves
func _hair(dt: float) -> void:
	for i in 2:
		var a: Dictionary = actors[i]
		var h: Dictionary = hair[i]
		var skel: Skeleton3D = a.skel
		var head := _head(a)
		if not h.have:
			h.last = head
			h.have = true
			continue
		var v: Vector3 = (head - h.last) / maxf(dt, 0.001)
		h.last = head
		var vs: Vector3 = skel.global_transform.basis.inverse() * v      # in her own space
		vs = vs.limit_length(0.8)
		var target := Vector3(0.9 * vs.z, 0.0, -0.9 * vs.x)       # hair swings back as the head goes forward, and the other way
		# a spring that overshoots a little, so hair settles instead of snapping
		var acc: Vector3 = (target - h.v) * 55.0 - (h.w as Vector3) * 5.5
		h.w = (h.w as Vector3) + acc * dt
		h.v = (h.v as Vector3) + (h.w as Vector3) * dt
		var ang: Vector3 = (h.v as Vector3).limit_length(0.45)
		if ang.length() < 0.002:
			continue
		var q := Quaternion.from_euler(Vector3(ang.x, 0.0, ang.z))
		# hair hangs: when the head tips, the long strands stay near where gravity wants them instead of swinging forward
		# over the other's face (the models' hair is stiff on the head bone). The head's up axis is turned back toward the world's.
		var head_i := skel.find_bone("J_Bip_C_Head")
		var up_head: Vector3 = (skel.global_transform.basis * skel.get_bone_global_pose(head_i).basis.orthonormalized() * Vector3.UP).normalized()
		var full := Quaternion(up_head, Vector3.UP)
		var fix_world := Quaternion.IDENTITY.slerp(full, 0.7)
		var rs := skel.global_transform.basis.orthonormalized()
		var fix := (rs.inverse() * Basis(fix_world) * rs).get_rotation_quaternion()
		var head_y: float = head.y
		var tk: Dictionary = tuck[i]
		for lk in h.locks:
			var amt: float = tk.any * (0.4 + 0.6 * (tk.w if lk[1] == tk.sign else 0.0))
			if amt > 0.001:
				_add_idx(i, lk[0], Quaternion(Vector3.RIGHT, -0.55 * amt) * Quaternion(Vector3.BACK, 0.4 * lk[1] * amt))
		for k in h.idx:
			var name := skel.get_bone_name(k)
			var wgt := 1.0 if name.begins_with("HairJoint") else 0.5
			var low: float = clampf((head_y - (skel.global_transform * skel.get_bone_global_pose(k).origin).y - 0.06) / 0.14, 0.0, 1.0)      # long strands, not the bangs
			var drop := Quaternion.IDENTITY.slerp(fix, low * wgt) if name.begins_with("HairJoint") else Quaternion.IDENTITY
			_add_idx(i, k, drop * Quaternion.IDENTITY.slerp(q, wgt))

# ---------------------------------------------------------------- sound
func _sounds() -> void:
	if quiet:
		return
	var mid := (_mouth(0) + _mouth(1)) * 0.5
	if not rustled and t > 2.8:
		rustled = true
		if sound_rustle != null:
			_play(sound_rustle, mid, -22.0)
	if not contact_done and t > SECS.touch + 0.05:
		contact_done = true
		_play(sound_kiss, mid, -14.0)
	if not parted_done and t > SECS.part + 0.1:
		parted_done = true
		_play(sound_part, mid, -16.0)

func _play(stream: AudioStream, at: Vector3, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.max_db = db
	p.unit_size = 2.5
	p.finished.connect(p.queue_free)
	add_child(p)
	p.global_position = at
	p.play()

## A soft kiss, made from noise and not a recording: a small breath in, the lips pressing (a muffled touch), and,
## for the parting one, the quiet little "mm-wa" as they come away, a short band of air that falls in pitch, and a breath.
static func make_kiss_sound(parting: bool, lead := true) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 4417 if parting else 9021
	var n := int((0.95 if parting else 1.1) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	# resonant band-pass (state variable filter) for the little wet click and the fall of the parting
	var low := 0.0
	var band := 0.0
	for i in n:
		var u := float(i) / RATE
		var white := r.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.18
		lp2 += (lp - lp2) * 0.18
		var s := 0.0
		if not parting:
			# a breath in, 0 to 0.42 s
			if u < 0.42:
				s += lp2 * 0.55 * pow(sin(PI * u / 0.42), 2.0)
			# the lips come together, 0.42 s: a soft thud and a short pressed noise
			if u >= 0.42:
				var v := u - 0.42
				s += sin(TAU * 118.0 * v) * 0.18 * exp(-v * 38.0)
				s += lp * 0.28 * exp(-v * 55.0)
				# and the small wet pressed sound, a narrow band of air a moment later
				var f := 2.0 * sin(PI * lerpf(2100.0, 1500.0, minf(1.0, v * 10.0)) / RATE)
				low += f * band
				var high := white - low - 0.22 * band
				band += f * high
				s += band * 0.10 * exp(-v * 30.0)
				# the air out through the nose afterwards
				s += lp2 * 0.10 * exp(-v * 5.0) * smoothstep(0.0, 0.2, v)
		else:
			# coming apart: a short band of air sweeping down, then a breath
			var f := 2.0 * sin(PI * lerpf(2600.0, 1000.0, minf(1.0, u * 9.0)) / RATE)
			low += f * band
			var high := white - low - 0.16 * band
			band += f * high
			s += band * 0.62 * exp(-u * 36.0) * smoothstep(0.0, 0.004, u)
			s += lp * 0.16 * exp(-u * 20.0)
			s += lp2 * 0.14 * smoothstep(0.02, 0.3, u) * exp(-(u - 0.02) * 4.5)
		out[i] = clampf(s, -1.0, 1.0) * 0.8
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var from := 0 if lead or parting else int(0.38 * RATE)      # a kiss played at the moment of contact starts just before it
	var bytes := PackedByteArray()
	bytes.resize((n - from) * 2)
	for i in range(from, n):
		bytes.encode_s16((i - from) * 2, int(out[i] * 30000.0))
	w.data = bytes
	return w
