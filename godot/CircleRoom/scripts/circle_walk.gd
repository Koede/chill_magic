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

func _live(who: String, f: Dictionary, dt: float, eye: Vector3) -> void:
	var skel: Skeleton3D = f.skel
	f.stand_in.visible = false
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
