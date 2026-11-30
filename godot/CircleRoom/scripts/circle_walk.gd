extends "res://scripts/room_folk.gd"
## The companions get up: ask one over (F while looking at her), she walks round the furniture to you and waves, then
## after a while, or on F again, walks home and settles back. G makes whoever is nearest wave. Now and then one takes a
## turn about the room on her own. Standing poses are the web room's (data/circle_poses.json), walking is its gait,
## and the way round the furniture is found with Godot's AStarGrid2D over the player's own floor plan.

const CELL := 0.12
const SPEED := 0.85
const SIZE := 64

var grid := AStarGrid2D.new()
var origin := Vector2()
var stand_pose := {}

func setup(r) -> void:
	super.setup(r)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/circle_poses.json"))
	for who in figures:
		var f: Dictionary = figures[who]
		var skel: Skeleton3D = f.skel
		f.home_pose = {}
		f.stand_pose = {}
		var bones: Dictionary = data[who].bones
		for n in bones:
			var i := skel.find_bone(n)
			if i < 0:
				continue
			var q: Array = bones[n]
			f.home_pose[i] = skel.get_bone_pose_rotation(i)
			f.stand_pose[i] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
		f.home_facing = f.facing
		f.mode = "home"
		f.up = 0.0              # 0 seated as modelled, 1 on her feet
		f.path = []
		f.step = 0.0
		f.gait = 0.0
		f.yaw = 0.0
		f.at = Vector2()
		f.wave = 0.0
		f.wait = 0.0
		f.stroll = 45.0 + randf() * 60.0
		# what the menu and the bed ask of her (scripts/together.gd)
		f.hands = null
		f.hand_w = {"L": 0.0, "R": 0.0}
		f.hand_at = {"L": Vector3(), "R": Vector3()}
		f.face_to = {"kiss": 0.0, "shut": 0.0, "wink": 0.0, "pout": 0.0, "wide": 0.0, "blush": 0.0}
		f.face_now = f.face_to.duplicate()
		f.tilt_to = 0.0
		f.nod_to = 0.0
		f.tip_to = 0.0
		f.rise_to = 0.0
		f.tilt = 0.0
		f.nod = 0.0
		f.tip = 0.0
		f.rise = 0.0
		f.pose_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/together.json")).poses[who]
		f.scene_blend = 1.0
		f.scene_secs = 0.5
		f.scene_from = {}
		f.scene_goal = {}
		f.scene_xf = Transform3D()
		f.scene_xf_from = Transform3D()
		f.pace = 1.0
		f.look_point = null
		f.cheeks = _cheeks(f)

# blushing: a soft rose on the cheeks and the tip of the nose, drawn once and faded in on the face's own skin
func _cheeks(f: Dictionary) -> Array:
	var image := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var a := 0.0
			for cx in [40.0, 88.0]:
				a = maxf(a, 0.75 * clampf(1.0 - Vector2(x - cx, y - 85.0).length() / 17.0, 0.0, 1.0))
			a = maxf(a, 0.3 * clampf(1.0 - Vector2(x - 64.0, y - 78.0).length() / 9.0, 0.0, 1.0))
			image.set_pixel(x, y, Color(0.745 * a, 0.204 * a, 0.275 * a))
	var texture := ImageTexture.create_from_image(image)
	var out := []
	for mesh in f.faces:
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
				out.append(own)
	return out

func _build_grid() -> void:
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	origin = c - Vector2.ONE * CELL * SIZE * 0.5
	grid.region = Rect2i(0, 0, SIZE, SIZE)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = origin
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var was: bool = room.player.up
	room.player.up = false
	for x in SIZE:
		for y in SIZE:
			var p := origin + Vector2(x, y) * CELL
			grid.set_point_solid(Vector2i(x, y), room.player.collide(p).distance_to(p) > 0.015)
	room.player.up = was

func _free_cell(p: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near := 1e9
	for x in SIZE:
		for y in SIZE:
			if grid.is_point_solid(Vector2i(x, y)):
				continue
			var d := p.distance_squared_to(origin + Vector2(x, y) * CELL)
			if d < near:
				near = d
				best = Vector2i(x, y)
	return best

func _route(from: Vector2, to: Vector2, keep_clear = null) -> Array:
	_build_grid()
	if keep_clear != null:
		# she stops a polite step short of you
		for x in SIZE:
			for y in SIZE:
				if (origin + Vector2(x, y) * CELL).distance_to(keep_clear) < 0.7:
					grid.set_point_solid(Vector2i(x, y), true)
	var ids := grid.get_point_path(_free_cell(from), _free_cell(to), true)
	return Array(ids)

func home_point(f: Dictionary) -> Vector2:
	var t: Transform3D = f.stand_in.global_transform
	return Vector2(t.origin.x, t.origin.z)

func away(who: String) -> bool:
	return figures.has(who) and figures[who].mode != "home"

func position_of(who: String) -> Vector3:
	return figures[who].node.global_position

# F: ask her over, or send her back
func call_over(who: String) -> void:
	if not figures.has(who):
		return
	var f: Dictionary = figures[who]
	if f.mode in ["coming", "with_you"]:
		go_home(who)
		return
	var me: Vector2 = room.player.pos
	var from: Vector2 = home_point(f) if f.mode == "home" else f.at
	var back := (from - me).normalized()
	_set_off(f, from, me + back * 0.75, "coming")

func go_home(who: String) -> void:
	var f: Dictionary = figures[who]
	if f.mode == "home":
		return
	_set_off(f, f.at, home_point(f), "going")

func _set_off(f: Dictionary, from: Vector2, to: Vector2, mode: String) -> void:
	if f.mode == "home":
		f.at = from
		var face: Vector3 = f.node.global_basis * Vector3(0, 0, -1)
		f.yaw = atan2(-face.x, -face.z)
		f.wait = 0.8          # time to stand up
	f.path = _route(from, to, room.player.pos if mode == "coming" else null)
	f.mode = mode

func wave(who: String) -> void:
	if figures.has(who):
		figures[who].wave = 3.0

func wave_nearest() -> void:
	var best := ""
	var near := 1e9
	for who in figures:
		var p := position_of(who)
		var d := Vector2(p.x, p.z).distance_to(room.player.pos)
		if d < near:
			near = d
			best = who
	if best != "":
		wave(best)

func _process(dt: float) -> void:
	if room == null or room.player == null or stand_in_missing():
		return
	var eye: Vector3 = room.player.global_position
	for who in figures:
		_live(who, figures[who], dt, eye)

func stand_in_missing() -> bool:
	return figures.is_empty() or not figures.values()[0].has("home_pose")

# ---------------------------------------------------------------- directed by scripts/together.gd
func scene_take(who: String) -> void:
	var f: Dictionary = figures[who]
	if f.mode.begins_with("scene"):
		return
	if f.mode == "home":
		var home: Transform3D = f.stand_in.global_transform
		f.at = Vector2(home.origin.x, home.origin.z)
		var face: Vector3 = f.node.global_basis * Vector3(0, 0, -1)
		f.yaw = atan2(-face.x, -face.z)
	f.mode = "scene"
	f.path = []
	f.scene_goal = {}
	for i in f.home_pose:
		f.scene_goal[i] = f.skel.get_bone_pose_rotation(i)
	f.scene_from = f.scene_goal.duplicate()
	f.scene_blend = 1.0
	f.scene_xf = f.node.global_transform
	f.scene_xf_from = f.scene_xf

func _scene_set(f: Dictionary, pose: Dictionary, xf: Transform3D, secs: float) -> void:
	for i in f.scene_goal:
		f.scene_from[i] = f.skel.get_bone_pose_rotation(i)
	f.scene_goal = pose
	f.scene_xf_from = f.node.global_transform
	f.scene_xf = xf
	f.scene_blend = 0.0 if secs > 0.0 else 1.0
	f.scene_secs = maxf(secs, 0.01)

func _named_pose(f: Dictionary, bones: Dictionary) -> Dictionary:
	var out := {}
	for i in f.home_pose:
		var n: String = f.skel.get_bone_name(i)
		if bones.has(n):
			var q: Array = bones[n]
			out[i] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
		else:
			out[i] = f.home_pose[i]
	return out

# stand, hold or kneel at a place on the floor
func scene_pose(who: String, pose: String, at: Vector2, yaw: float, secs: float, lift := 0.0) -> void:
	var f: Dictionary = figures[who]
	f.mode = "scene"
	f.path = []
	f.at = at
	f.yaw = yaw
	var size: Vector3 = f.stand_in.global_basis.get_scale()
	var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), Vector3(at.x, room.player.floor_at(at) + float(f.pose_data[pose].pos[1]) + lift, at.y))
	_scene_set(f, _named_pose(f, f.pose_data[pose].bones), xf, secs)

func scene_walk(who: String, to: Vector2, keep_clear: Vector2) -> void:
	var f: Dictionary = figures[who]
	f.path = _route(f.at, to)
	f.path.append(to)
	f.mode = "scene_walk"

# in bed, exactly where and how the web room lays her
func scene_lie(who: String, lie: Dictionary) -> void:
	var f: Dictionary = figures[who]
	f.mode = "scene_lie"
	f.path = []
	var q: Array = lie.quat
	var size: Vector3 = f.stand_in.global_basis.get_scale()
	var xf := Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()) * Basis.from_scale(size), Vector3(lie.pos[0], lie.pos[1], lie.pos[2]))
	_scene_set(f, _named_pose(f, lie.bones), xf, 0.0)

# back to her corner, at once (you are behind a closed curtain)
func scene_home(who: String) -> void:
	var f: Dictionary = figures[who]
	f.mode = "home"
	f.up = 0.0
	f.path = []
	f.hands = null
	for i in f.home_pose:
		f.skel.set_bone_pose_rotation(i, f.home_pose[i])

# the moment is over: she walks home from where she stands
func scene_release(who: String) -> void:
	var f: Dictionary = figures[who]
	if not f.mode.begins_with("scene"):
		return
	f.hands = null
	f.up = 1.0
	f.path = _route(f.at, home_point(f), room.player.pos)      # round you, not through you
	f.mode = "going"

func _scene_live(who: String, f: Dictionary, dt: float, eye: Vector3) -> void:
	var skel: Skeleton3D = f.skel
	var quick: float = room.together.quick if room.together != null else 1.0
	var k_ease := 1.0 - exp(-3.0 * dt * quick)
	for n in ["tilt", "nod", "tip", "rise"]:
		f[n] = lerpf(f[n], f[n + "_to"], k_ease)
	if f.mode == "scene_walk":
		var moving := false
		if not f.path.is_empty():
			var to: Vector2 = f.path[0] - f.at
			var step: float = SPEED * f.pace * dt * quick
			if to.length() <= step:
				f.at = f.path[0]
				f.path.remove_at(0)
			else:
				f.at += to.normalized() * step
				f.yaw = lerp_angle(f.yaw, atan2(-to.x, -to.y), 1.0 - exp(-8.0 * dt * quick))
				f.step += step * TAU / 1.1
			moving = true
		var stand: Dictionary = _named_pose(f, f.pose_data.stand.bones)
		for i in stand:
			skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(stand[i], 1.0 - exp(-8.0 * dt * quick)))
		f.gait = lerpf(f.gait, 1.0 if moving else 0.0, 1.0 - exp(-7.0 * dt * quick))
		if f.gait > 0.004:
			for sd in ["L", "R"]:
				var g := 1.0 if sd == "L" else -1.0
				var sw := sin(f.step) * g
				_swing(skel, "J_Bip_%s_UpperLeg" % sd, 0.42 * f.gait * sw, true)
				_swing(skel, "J_Bip_%s_LowerLeg" % sd, -0.7 * f.gait * maxf(0.0, cos(f.step) * g), false)
				_swing(skel, "J_Bip_%s_UpperArm" % sd, -0.28 * f.gait * sw, true)
		var size: Vector3 = f.stand_in.global_basis.get_scale()
		var feet := Transform3D(Basis(Vector3.UP, f.yaw) * Basis.from_scale(size), Vector3(f.at.x, room.player.floor_at(f.at), f.at.y))
		f.node.global_transform = f.node.global_transform.interpolate_with(feet, 1.0 - exp(-10.0 * dt * quick))
	else:
		f.gait = 0.0
		f.scene_blend = minf(1.0, f.scene_blend + dt * quick / f.scene_secs)
		var k := smoothstep(0.0, 1.0, f.scene_blend)
		for i in f.scene_goal:
			skel.set_bone_pose_rotation(i, f.scene_goal[i] if f.scene_blend >= 1.0 else f.scene_from[i].slerp(f.scene_goal[i], k))
		var xf: Transform3D = f.scene_xf if f.scene_blend >= 1.0 else f.scene_xf_from.interpolate_with(f.scene_xf, k)
		xf.origin.y += f.tip
		f.node.global_transform = xf
	# lean up toward you from the pillow
	if f.mode == "scene_lie" and f.rise > 0.003:
		for pair in [["J_Bip_C_Chest", "J_Bip_C_UpperChest", 0.3], ["J_Bip_C_UpperChest", "J_Bip_C_Neck", 0.32], ["J_Bip_C_Neck", "J_Bip_C_Head", 0.3]]:
			var i := skel.find_bone(pair[0])
			var j := skel.find_bone(pair[1])
			var inv := skel.global_transform.affine_inverse()
			var from := (skel.get_bone_global_pose(j).origin - skel.get_bone_global_pose(i).origin).normalized()
			var to: Vector3 = (inv * eye - skel.get_bone_global_pose(i).origin).normalized()
			_aim(skel, pair[0], pair[1], from.slerp(to, pair[2] * f.rise), 1.0)
	_hands(f, dt * quick)
	f.facing = Vector3(0, 0, -1)
	for b in f.base:
		f.base[b] = skel.get_bone_pose_rotation(f.bones[b])
	for s in f.sway:
		s[1] = skel.get_bone_pose_rotation(s[0])
	if f.mode == "scene_lie":
		_blink(f, dt)
	else:
		_animate(f, dt, eye if f.look_point == null else f.look_point)
	# the tilt of her head, and a nod, on top of looking at you
	var head := skel.find_bone("J_Bip_C_Head")
	if head >= 0 and (absf(f.tilt) > 0.001 or absf(f.nod) > 0.001):
		skel.set_bone_pose_rotation(head, skel.get_bone_pose_rotation(head) * Quaternion.from_euler(Vector3(f.nod, 0, f.tilt)))

# in bed her head stays on the pillow: only blinking and speaking
func _blink(f: Dictionary, dt: float) -> void:
	f.t += dt
	f.talk = maxf(0.0, f.talk - dt)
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
	_shape(f, "Fcl_MTH_A", 0.35 * (0.5 + 0.5 * sin(f.t * 11.0)) if f.talk > 0.0 else 0.0)

# eyes shut, a kiss, a wink: laid over whatever her face is already doing
func _expression(f: Dictionary, dt: float) -> void:
	for k in f.face_to:
		f.face_now[k] = lerpf(f.face_now[k], f.face_to[k], 1.0 - exp(-6.0 * dt))
	var v: Dictionary = f.face_now
	f.face_to.blush = maxf(0.0, f.face_to.blush - dt * 0.07)      # it fades again by itself
	for m in f.cheeks:
		m.emission_energy_multiplier = v.blush
	if v.shut > 0.01:
		_shape(f, "Fcl_EYE_Close", v.shut)
	_shape(f, "Fcl_EYE_Close_L", v.wink)
	_shape(f, "Fcl_MTH_U", v.kiss * 0.8)
	_shape(f, "Fcl_MTH_Angry", v.pout * 0.75)
	_shape(f, "Fcl_EYE_Surprised", v.wide * 0.8)
	_shape(f, "Fcl_MTH_Fun", (0.25 + 0.5 * v.blush) * (1.0 - v.kiss))

# her hands to places in the room: shoulder, elbow and wrist, the elbow kept toward the pole (reach() on the web)
func _hands(f: Dictionary, dt: float) -> void:
	var want: Dictionary = f.hands.call(f.t) if f.hands != null else {}
	var skel: Skeleton3D = f.skel
	var inv := skel.global_transform.affine_inverse()
	for sd in ["L", "R"]:
		var on := want.has(sd)
		if on:
			if f.hand_w[sd] < 0.02:
				f.hand_at[sd] = want[sd]
			f.hand_at[sd] = f.hand_at[sd].lerp(want[sd], 1.0 - exp(-9.0 * dt))
		f.hand_w[sd] = move_toward(f.hand_w[sd], 1.0 if on else 0.0, dt * 2.5)
		if f.hand_w[sd] <= 0.001:
			continue
		var upper := "J_Bip_%s_UpperArm" % sd
		var lower := "J_Bip_%s_LowerArm" % sd
		var hand := "J_Bip_%s_Hand" % sd
		var a := skel.get_bone_global_pose(skel.find_bone(upper)).origin
		var b := skel.get_bone_global_pose(skel.find_bone(lower)).origin
		var c := skel.get_bone_global_pose(skel.find_bone(hand)).origin
		var l1 := a.distance_to(b)
		var l2 := b.distance_to(c)
		var goal: Vector3 = inv * f.hand_at[sd]
		var pole: Vector3 = (inv.basis * (want.get("pole", Vector3.DOWN) as Vector3)).normalized()
		var d := goal - a
		var length := clampf(d.length(), 0.06, (l1 + l2) * 0.985)
		d = d.normalized()
		var along := (l1 * l1 - l2 * l2 + length * length) / (2.0 * length)
		var out := sqrt(maxf(0.0, l1 * l1 - along * along))
		var side := pole - d * pole.dot(d)
		if side.length_squared() < 0.000001:
			side = Vector3.UP
		var elbow := a + d * along + side.normalized() * out
		var w: float = f.hand_w[sd]
		_aim(skel, upper, lower, elbow - a, w)
		var elbow_now := skel.get_bone_global_pose(skel.find_bone(lower)).origin
		_aim(skel, lower, hand, a + d * length - elbow_now, w)
		if want.has("flat"):
			_aim(skel, hand, "J_Bip_%s_Middle1" % sd, inv.basis * (want.flat as Vector3), w)

func _live(who: String, f: Dictionary, dt: float, eye: Vector3) -> void:
	var skel: Skeleton3D = f.skel
	f.stand_in.visible = false
	if f.mode.begins_with("scene"):
		_scene_live(who, f, dt, eye)
		_expression(f, dt)
		return
	f.wait = maxf(0.0, f.wait - dt)
	f.wave = maxf(0.0, f.wave - dt)
	var moving := false
	match f.mode:
		"home":
			f.stroll -= dt
			if f.stroll <= 0.0:
				f.stroll = 90.0 + randf() * 90.0
				var c := Vector2(room.data.centre[0], room.data.centre[2])
				_set_off(f, home_point(f), c + Vector2.from_angle(randf() * TAU) * 0.9, "strolling")
		"coming", "going", "strolling":
			if f.wait <= 0.0:
				if f.path.is_empty():
					_arrive(who, f)
				else:
					var to: Vector2 = f.path[0] - f.at
					var step := SPEED * dt
					if to.length() <= step:
						f.at = f.path[0]
						f.path.remove_at(0)
					else:
						f.at += to.normalized() * step
						f.yaw = lerp_angle(f.yaw, atan2(-to.x, -to.y), 1.0 - exp(-8.0 * dt))
						f.step += step * TAU / 1.1
						moving = true
		"with_you", "looking":
			var to: Vector2 = room.player.pos - f.at
			f.yaw = lerp_angle(f.yaw, atan2(-to.x, -to.y), 1.0 - exp(-4.0 * dt))
			f.stay -= dt
			if f.stay <= 0.0:
				go_home(who)
		"settling":
			if f.up <= 0.02:
				f.mode = "home"
	var standing := 0.0 if f.mode in ["home", "settling"] else 1.0
	f.up = move_toward(f.up, standing, dt / 0.8)
	var k: float = smoothstep(0.0, 1.0, f.up)
	# the pose between seated and standing, then the gait and a wave on top
	for i in f.home_pose:
		skel.set_bone_pose_rotation(i, f.home_pose[i].slerp(f.stand_pose[i], k))
	f.gait = lerpf(f.gait, 1.0 if moving else 0.0, 1.0 - exp(-7.0 * dt))
	if f.gait > 0.004:
		for sd in ["L", "R"]:
			var g := 1.0 if sd == "L" else -1.0
			var sw := sin(f.step) * g
			_swing(skel, "J_Bip_%s_UpperLeg" % sd, 0.42 * f.gait * sw, true)
			_swing(skel, "J_Bip_%s_LowerLeg" % sd, -0.7 * f.gait * maxf(0.0, cos(f.step) * g), false)
			_swing(skel, "J_Bip_%s_UpperArm" % sd, -0.28 * f.gait * sw, true)
	if f.wave > 0.0:
		var w := smoothstep(0.0, 0.35, f.wave) * smoothstep(0.0, 0.35, 3.0 - f.wave)
		var swing := 0.38 * sin(f.wave * 11.0)
		_aim(skel, "J_Bip_R_UpperArm", "J_Bip_R_LowerArm", Vector3(0.75, -0.35, -0.45), w)
		_aim(skel, "J_Bip_R_LowerArm", "J_Bip_R_Hand", Vector3(0.15 + swing, 1.0, -0.25), w)
		_aim(skel, "J_Bip_R_Hand", "J_Bip_R_Middle1", Vector3(0.1 + swing, 1.0, -0.15), w)
	# where she is: seated where the room has her, or on her own two feet
	var home: Transform3D = f.stand_in.global_transform
	if k <= 0.0:
		f.node.global_transform = home
	else:
		var size := home.basis.get_scale()
		var floor_y: float = room.player.floor_at(f.at) + 0.012 * f.gait * absf(cos(f.step))
		var feet := Transform3D(Basis(Vector3.UP, f.yaw) * Basis.from_scale(size), Vector3(f.at.x, floor_y, f.at.y))
		f.node.global_transform = home.interpolate_with(feet, k)
	f.facing = f.home_facing.slerp(Vector3(0, 0, -1), k).normalized()
	for b in f.base:
		f.base[b] = skel.get_bone_pose_rotation(f.bones[b])
	for s in f.sway:
		s[1] = skel.get_bone_pose_rotation(s[0])
	_animate(f, dt, eye)
	_expression(f, dt)

func _arrive(who: String, f: Dictionary) -> void:
	match f.mode:
		"coming":
			f.mode = "with_you"
			f.stay = 20.0
			wave(who)
		"strolling":
			f.mode = "looking"
			f.stay = 6.0
			if f.at.distance_to(room.player.pos) < 2.2:
				wave(who)
		_:
			f.mode = "settling"

func _swing(skel: Skeleton3D, bone: String, angle: float, before: bool) -> void:
	var i := skel.find_bone(bone)
	if i < 0:
		return
	var q := Quaternion(Vector3.RIGHT, angle)
	var now := skel.get_bone_pose_rotation(i)
	skel.set_bone_pose_rotation(i, q * now if before else now * q)

# turn a bone so that it points along a direction of the figure's own (x her right, y up, -z ahead)
func _aim(skel: Skeleton3D, bone: String, child: String, dir: Vector3, weight: float) -> void:
	var i := skel.find_bone(bone)
	var j := skel.find_bone(child)
	if i < 0 or j < 0:
		return
	var a := skel.get_bone_global_pose(i).origin
	var now := (skel.get_bone_global_pose(j).origin - a).normalized()
	var parent := skel.get_bone_parent(i)
	var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	var mine := skel.get_bone_global_pose(i).basis.orthonormalized()
	var local := (above.inverse() * Basis(Quaternion(now, dir.normalized())) * mine).get_rotation_quaternion()
	skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(local, weight))
