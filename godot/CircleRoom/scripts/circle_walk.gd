extends "res://scripts/room_folk.gd"
## The companions get up: ask one over (F while looking at her), she walks round the furniture to you, waves and says
## hello, then after a while, or on F again, walks home and settles back. G brings both running for a hug: a hug only
## when you ask for one (G, or "Hold her" in her menu; Forest, 11 Dec 2026). Now and then one takes a
## turn about the room on her own. Standing poses are the web room's (data/circle_poses.json), her legs are scripts/planted_walk.gd (bible row 104),
## and the way round the furniture is found with Godot's AStarGrid2D over the player's own floor plan.

const Gait := preload("res://scripts/planted_walk.gd")
const CELL := 0.12
const GET_UP := 9.0             # radians a second, the fastest a bone unfolds as she gets up to walk in a moment
const ARM_TURN := 14.0          # radians a second, the fastest an arm bone turns while a hand is led somewhere
const SPEED := 0.85
const SIZE := 64
const ROOM_FOR_HER := 0.42      # metres she keeps from you as she walks
const BESIDE := 0.6             # and from the other one: Elenwe's skirt is wide, and arms swing
const SEATED := 0.5             # round her where she sits at home (Juniper's seat in the kitchen is on open floor)
const SQUEEZE := 4.0            # seconds held up by the other before she will pass as close as ROOM_FOR_HER
const CUSHION := 0.25           # a floor cushion's radius
const FOOT := 0.13              # and how far from its edge her feet keep
const CALF := 0.05              # half as thick as her calf: so much above what she kneels on

var grid := AStarGrid2D.new()
var origin := Vector2()
var stand_pose := {}
var wide := SIZE                 # the walking grid, in cells; larger when the kitchen bubble is there
var deep := SIZE
var told = null                 # a check says where the next stroll goes

func setup(r) -> void:
	super.setup(r)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/circle_poses.json"))
	for who in figures:
		var f: Dictionary = figures[who]
		var skel: Skeleton3D = f.skel
		f.home_pose = {}
		f.stand_pose = {}
		for i in skel.get_bone_count():
			f.home_pose[i] = skel.get_bone_pose_rotation(i)
			f.stand_pose[i] = f.home_pose[i]
		var bones: Dictionary = data[who].bones
		for n in bones:
			var i := skel.find_bone(n)
			if i < 0:
				continue
			var q: Array = bones[n]
			f.stand_pose[i] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
		# the pose with nothing laid on it: every blend starts here, never from the skeleton, which also carries the
		# stride, her hands, breathing and where she looks (blending from those piles them up until heads and legs spin)
		f.clean = f.home_pose.duplicate()
		f.fade = 1.0
		f.fade_from = {}
		f.fade_xf = Transform3D()
		f.home_facing = f.facing
		f.mode = "home"
		f.up = 0.0              # 0 seated as modelled, 1 on her feet
		f.path = []
		f.gait = 0.0
		f.walker = Gait.new(f.node, skel, f.stand_pose)
		f.walker.ground = func(p: Vector3) -> float: return room.player.floor_at(Vector2(p.x, p.z)) if room.player != null else f.ground
		f.vel = 0.0             # metres a second now: she gathers speed and slows to arrive
		f.yaw = 0.0
		f.at = Vector2()
		f.ground = 0.0
		f.wait = 0.0
		f.stroll = 1e9 if Slot.testing(self) else 45.0 + randf() * 60.0      # a check says when one goes strolling
		f.pose_name = ""
		f.hand_local = {"L": Vector3(), "R": Vector3()}
		f.hand_pole = {"L": Vector3.DOWN, "R": Vector3.DOWN}
		f.hand_flat = Vector3.FORWARD
		f.flat_w = 0.0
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
		f.greet = false         # arrived, and still to say hello
		f.stuck = 0.0           # and how long she has been held up lately, all told
		f.held = 0.0            # how long she has stood waiting for someone to get out of her way
		f.cheeks = _cheeks(f)
		_props_of(f)
	for who in figures:
		_sit_clear(figures[who])

# what she holds at home (Elenwe's book): it stays there, or it would be in her arms, the quilt or you
func _props_of(f: Dictionary) -> void:
	f.held_things = []
	for mi: MeshInstance3D in f.node.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			f.held_things.append(mi)

# heights of bones above her own origin, were she to hold `pose`
func _heights(f: Dictionary, pose: Dictionary, bones: Array) -> Array:
	var skel: Skeleton3D = f.skel
	var was := {}
	for i in pose:
		was[i] = skel.get_bone_pose_rotation(i)
		skel.set_bone_pose_rotation(i, pose[i])
	var here: Transform3D = f.node.global_transform.affine_inverse() * skel.global_transform
	var scale_y: float = f.stand_in.global_basis.get_scale().y
	var out := bones.map(func(b): return (here * skel.get_bone_global_pose(skel.find_bone(b)).origin).y * scale_y)
	for i in was:
		skel.set_bone_pose_rotation(i, was[i])
	return out

func _turned(f: Dictionary, pose: Dictionary, bone: String, degrees: float) -> void:
	var i: int = f.skel.find_bone(bone)
	if i >= 0:
		pose[i] = (Quaternion(Vector3.RIGHT, deg_to_rad(degrees)) * (pose[i] as Quaternion)).normalized()

# kneeling, her shins lie on what is under her and her toes point back; sitting, her feet are on the floor, not in it
func _sit_clear(f: Dictionary) -> void:
	f.home_lift = Vector3.ZERO
	var floor_pose := _named_pose(f, f.pose_data.floor.bones)
	for pose in [floor_pose] + ([f.home_pose] if f.id == "juniper" else []):
		for sd in ["L", "R"]:
			_turned(f, pose, "J_Bip_%s_Foot" % sd, -24.0)
	f.floor_pose = floor_pose
	var shins := ["J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg", "J_Bip_L_Foot", "J_Bip_R_Foot"]
	f.floor_low = _heights(f, floor_pose, shins).min()
	if f.id == "juniper":
		var home: Transform3D = f.stand_in.global_transform
		var low: float = home.origin.y + _heights(f, f.home_pose, shins).min()
		f.home_lift = Vector3(0, maxf(0.0, surface(Vector2(home.origin.x, home.origin.z)) + CALF - low), 0.1)
	else:
		for n in 24:      # her knees bend until her toes are out of the floor
			var low: float = f.stand_in.global_transform.origin.y + _heights(f, f.home_pose, ["J_Bip_L_ToeBase", "J_Bip_R_ToeBase"]).min()
			if low > 0.018:
				break
			for sd in ["L", "R"]:
				_turned(f, f.home_pose, "J_Bip_%s_LowerLeg" % sd, -2.0)
				_turned(f, f.home_pose, "J_Bip_%s_Foot" % sd, 1.5)
	for i in f.home_pose:
		f.clean[i] = f.home_pose[i]

# where she sits at home: the room's place for her, raised and set back onto her cushion if she kneels
func home_xf(f: Dictionary) -> Transform3D:
	var home: Transform3D = f.stand_in.global_transform
	var off: Vector3 = f.get("home_lift", Vector3.ZERO)
	var back: Vector3 = (home.basis.orthonormalized() * Vector3(0, 0, 1)) * off.z
	home.origin += Vector3(back.x, off.y, back.z)
	return home

# the floor cushions round the tea table, wherever they are just now
func cushions() -> Array:
	return room.parts.tea.moves.slice(3, 9).map(func(m): return m.n) if room.parts.has("tea") else []

# how high the floor, rug or cushion is here
func surface(p: Vector2) -> float:
	var y: float = room.player.floor_at(p) + 0.01
	for c in cushions():
		var mi := c as MeshInstance3D
		if mi != null and mi.is_visible_in_tree() and Vector2(mi.global_position.x, mi.global_position.z).distance_to(p) < CUSHION * 0.8:
			y = maxf(y, (mi.global_transform * mi.get_aabb()).end.y)
	return y

# the ladder leans: where its rails are, lower than a head
var ladder_cells := {}
var ladder_for := -1.0
func ladder_points() -> Array:
	var t: float = room.parts.ladder.t
	if t != ladder_for:
		ladder_for = t
		ladder_cells = {}
		for m in room.parts.ladder.moves:
			for mi: MeshInstance3D in m.n.find_children("*", "MeshInstance3D", true, false):
				var faces: PackedVector3Array = mi.mesh.get_faces()
				for i in range(0, faces.size(), 3):
					for k in 5:      # along the long edges too: a rail has no points between its ends
						for q in [mi.global_transform * faces[i].lerp(faces[i + 1], k / 4.0), mi.global_transform * faces[i].lerp(faces[i + 2], k / 4.0)]:
							if q.y < 1.8:
								ladder_cells[Vector2i((Vector2(q.x, q.z) / 0.06).round())] = true
	return ladder_cells.keys()

# how far from a place to the nearest thing she would walk into
func clearance(p: Vector2) -> float:
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var near: float = room.data.radius - p.distance_to(c)
	for b in room.data.solids + (room.player.hands.cozy.solids() if room.player.hands != null else []):
		near = minf(near, p.distance_to(Vector2(clampf(p.x, b.x0, b.x1), clampf(p.y, b.z0, b.z1))))
	for n in cushions():
		near = minf(near, Vector2(n.global_position.x, n.global_position.z).distance_to(p) - CUSHION)
	for k in ladder_points():
		near = minf(near, (Vector2(k) * 0.06).distance_to(p))
	return near

# somewhere she can stand without her feet in a cushion or the ladder through her
func open_at(p: Vector2) -> bool:
	for n in cushions():
		if n.is_visible_in_tree() and Vector2(n.global_position.x, n.global_position.z).distance_to(p) < CUSHION + FOOT:
			return false
	for k in ladder_points():
		if (Vector2(k) * 0.06).distance_to(p) < 0.24:
			return false
	return true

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
	if room.player.bubble != null:
		origin = Vector2(-2.7, -2.3)
		wide = 66
		deep = 84
	grid.region = Rect2i(0, 0, wide, deep)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = origin
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var now := _walls_now()
	if now != walls_for:
		walls_for = now
		walls.resize(wide * deep)
		var was: bool = room.player.up
		room.player.up = false
		for x in wide:
			for y in deep:
				var p := origin + Vector2(x, y) * CELL
				var past: bool = room.player.run != null and room.player.run.beyond(p)      # the hallway has its own walking
				walls[x * deep + y] = 1 if past or room.player.collide(p).distance_to(p) > 0.015 else 0
		room.player.up = was
	for x in wide:
		for y in deep:
			grid.set_point_solid(Vector2i(x, y), walls[x * deep + y] == 1)
	# the cushions and the ladder, wherever they are just now: as open_at says it
	for n in cushions():
		if n.is_visible_in_tree():
			_shut(Vector2(n.global_position.x, n.global_position.z), CUSHION + FOOT)
	for k in ladder_points():
		_shut(Vector2(k) * 0.06, 0.24)

# what the floor's shape hangs on: testing every cell of it takes long enough to be seen, so that is done once until one of these changes
var walls := PackedByteArray()
var walls_for := 0
func _walls_now() -> int:
	var hands = room.player.hands
	return hash([wide, deep, room.data.solids, hands.cozy.solids() if hands != null else [], hands != null and hands.nook.inside,
		room.player.run != null and room.player.run.open >= 0.5, room.parts.ladder.t])

# no walking within `r` of `p`
func _shut(p: Vector2, r: float) -> void:
	var lo := ((p - origin - Vector2.ONE * r) / CELL).ceil()
	var hi := ((p - origin + Vector2.ONE * r) / CELL).floor()
	for x in range(maxi(0, int(lo.x)), mini(wide - 1, int(hi.x)) + 1):
		for y in range(maxi(0, int(lo.y)), mini(deep - 1, int(hi.y)) + 1):
			if (origin + Vector2(x, y) * CELL).distance_to(p) < r:
				grid.set_point_solid(Vector2i(x, y), true)

func _free_cell(p: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near := 1e9
	for x in wide:
		for y in deep:
			if grid.is_point_solid(Vector2i(x, y)):
				continue
			var d := p.distance_squared_to(origin + Vector2(x, y) * CELL)
			if d < near:
				near = d
				best = Vector2i(x, y)
	return best

# is `p` where somebody not among `whos` stands, or is on her way to?
func taken(p: Vector2, whos: Array) -> bool:
	for o in figures:
		var g: Dictionary = figures[o]
		if o in whos or g.mode == "scene_lie":
			continue
		if g.mode == "home":
			if home_point(g).distance_to(p) < SEATED:
				return true
		elif g.at.distance_to(p) < BESIDE or (not g.path.is_empty() and g.path[-1].distance_to(p) < BESIDE):
			return true
	return false

# how far it is to walk from one point to another, round you and the furniture
func walk_length(from: Vector2, to: Vector2, keep_clear: Vector2) -> float:
	var way := _way(from, to, keep_clear, ROOM_FOR_HER + 0.06, "", ROOM_FOR_HER)
	if way.is_empty():
		return 1e6
	var far: float = way[-1].distance_to(to)      # a seat is no cell of its own: the walk ends beside it
	for i in range(1, way.size()):
		far += way[i - 1].distance_to(way[i])
	return far

# somewhere to stop near `to` that is not the other one's place
func _apart(who: String, to: Vector2) -> Vector2:
	if not taken(to, [who]):
		return to
	for r in [BESIDE + 0.06, BESIDE + 0.28]:
		for turn in 12:
			var p := to + Vector2.from_angle(turn * TAU / 12.0) * float(r)
			if not taken(p, [who]) and room.player.clear_at(p) and open_at(p) and p.distance_to(room.player.pos) > 0.65:
				return p
	return to

# the way there; for `who`, wide of the other one if the room allows it, closer if that is the only way through
func _route(from: Vector2, to: Vector2, keep_clear = null, berth := 0.7, who := "") -> Array:
	var way := _way(from, to, keep_clear, berth, who, BESIDE)
	if who != "" and (way.is_empty() or way[-1].distance_to(to) > CELL * 2.0):
		way = _way(from, to, keep_clear, berth, who, ROOM_FOR_HER)
	return way

func _way(from: Vector2, to: Vector2, keep_clear, berth: float, who: String, around: float) -> Array:
	_build_grid()
	if keep_clear != null:
		# she goes round you, never through where your eyes are
		for x in wide:
			for y in deep:
				if (origin + Vector2(x, y) * CELL).distance_to(keep_clear) < berth:
					grid.set_point_solid(Vector2i(x, y), true)
	if who != "":      # and round the other one, where she stands or where she is going
		for o in figures:
			var g: Dictionary = figures[o]
			if o == who or g.mode == "scene_lie" or (g.mode == "home" and around < BESIDE):      # squeezing, she brushes past a seat
				continue
			var theirs: Array = [home_point(g)] if g.mode == "home" else [g.at] + ([g.path[-1]] if not g.path.is_empty() else [])
			for at in theirs:
				for x in wide:
					for y in deep:
						if (origin + Vector2(x, y) * CELL).distance_to(at) < (SEATED if g.mode == "home" else around):
							grid.set_point_solid(Vector2i(x, y), true)
	return Array(grid.get_point_path(_free_cell(from), _free_cell(to), true))

# someone is in her way: she waits for them, and after a moment finds a way round
func _stopped(who: String, f: Dictionary, next: Vector2, dt: float) -> bool:
	var ahead: Vector2 = f.at + (next - f.at).limit_length(0.12)
	var there := []      # [where, how far she keeps from it]
	if f.mode in ["coming", "going", "strolling"] and not room.player.up:
		there.append([room.player.pos, ROOM_FOR_HER])
	# in a moment they are placed side by side on purpose; the wider berth is for their own walks
	var beside: float = BESIDE if f.mode != "scene_walk" and f.stuck < SQUEEZE else ROOM_FOR_HER
	for o in figures:
		var g: Dictionary = figures[o]
		if o == who or g.mode in ["home", "scene_lie"] or (g.mode == "settling" and g.up < 0.5):
			continue
		# of two walking, Juniper lets Elenwe by
		if who == "elenwe" and not g.path.is_empty() and g.wait <= 0.0 and g.held <= 0.0 and g.at.distance_to(f.at) > beside * 0.95:
			continue
		there.append([g.at, beside])
	for pair in there:
		var p: Vector2 = pair[0]
		if ahead.distance_to(p) < pair[1] and ahead.distance_to(p) < f.at.distance_to(p):
			f.held += dt
			f.stuck += dt
			if f.held > 0.6:
				f.held = 0.0
				var goal: Vector2 = f.path[-1]
				var mine = room.player.pos if f.mode in ["coming", "going", "strolling"] and not room.player.up else null      # still round you
				var round_: Array = _way(f.at, goal, mine, ROOM_FOR_HER + 0.06, who, ROOM_FOR_HER) if f.mode == "scene_walk" else _route(f.at, goal, mine, ROOM_FOR_HER + 0.06, who)
				# only a way that really gets there: a part of one would have her sit down, or stop, where it gives out
				if not round_.is_empty() and round_[-1].distance_to(goal) < CELL * 2.0:
					f.path = round_
			return true
	f.held = 0.0
	f.stuck = maxf(0.0, f.stuck - dt)
	return false

func home_point(f: Dictionary) -> Vector2:
	var t := home_xf(f)
	return Vector2(t.origin.x, t.origin.z)

func away(who: String) -> bool:
	return figures.has(who) and figures[who].mode != "home"

func position_of(who: String) -> Vector3:
	return figures[who].node.global_position

# F: ask her over, or send her back
func call_over(who: String) -> void:
	if not figures.has(who) or (room.together != null and room.together.busy):
		return      # not in the middle of a moment (a hello on arriving, say)
	var f: Dictionary = figures[who]
	if f.mode in ["coming", "with_you"]:
		go_home(who)
		return
	var me: Vector2 = room.player.pos
	var from: Vector2 = home_point(f) if f.mode == "home" else f.at
	var back := (from - me).normalized()
	_set_off(f, from, me + back * 0.75, "coming")

# photo mode (scripts/photo_mode.gd): she walks to `spot` and stands there facing you for a good while, with no hug on arriving
func pose_for(who: String, spot: Vector2) -> void:
	if not figures.has(who) or (room.together != null and room.together.busy):
		return
	var f: Dictionary = figures[who]
	var from: Vector2 = home_point(f) if f.mode == "home" else f.at
	_set_off(f, from, spot, "coming")
	f.pose = true

func go_home(who: String) -> void:
	var f: Dictionary = figures[who]
	if f.mode == "home":
		return
	_set_off(f, f.at, home_point(f), "going")

func _set_off(f: Dictionary, from: Vector2, to: Vector2, mode: String) -> void:
	var B = room.player.bubble
	if mode == "strolling" and B != null:      # Juniper likes it up in the kitchen; Elenwë goes up now and then
		if told != null:
			to = told
		elif randf() < (0.8 if f == figures.get("juniper") else 0.35):
			to = B.flat2(B.mid() + B.dir(randf_range(60.0, 340.0)) * randf_range(1.3, 1.8))
	if f.mode == "home":
		f.at = from
		var face: Vector3 = f.node.global_basis * Vector3(0, 0, -1)
		f.yaw = atan2(-face.x, -face.z)
		f.ground = room.player.floor_at(from)
		f.wait = 0.8          # time to stand up
	if f.mode.begins_with("scene"):
		_fade_out_of_scene(f)
	if mode != "going":      # home is her own; anywhere else must not be where the other one is
		to = _apart(f.id, to)
	f.path = _route(from, to, room.player.pos, 0.7 if mode == "coming" else ROOM_FOR_HER + 0.06, f.id)
	f.mode = mode
	f.greet = false
	f.stuck = 0.0

func _process(dt: float) -> void:
	if room == null or room.player == null or stand_in_missing():
		return
	var eye: Vector3 = room.player.global_position
	if walls.is_empty():      # worked out as the room opens, not as she takes her first step
		_build_grid()
	dt = minf(dt, 0.06)       # a long frame is no reason to jump: she carries on from where she was seen
	for who in figures:
		_live(who, figures[who], dt, eye)
	_greetings()

# a moment, or bed: nobody wanders off in the middle of it
func _in_moment() -> bool:
	return room.together != null and (room.together.busy or room.together.in_bed)

# is anybody but `who` on her feet and on her way somewhere?
func _others_walking(who: String) -> bool:
	return figures.keys().any(func(o): return o != who and figures[o].mode in ["coming", "going", "strolling"])

# the hello on arriving waits for a running moment to end, and for the other one to finish her walk
func _greetings() -> void:
	for who in figures:
		var f: Dictionary = figures[who]
		if not f.greet:
			continue
		if not f.mode in ["with_you", "looking"] or (f.mode == "looking" and f.at.distance_to(room.player.pos) >= 2.2):
			f.greet = false      # she has gone, or you have
		elif not _in_moment() and not _others_walking(who):
			f.greet = false
			_greet(who)
			return      # the moment has begun: one at a time

func stand_in_missing() -> bool:
	return figures.is_empty() or not figures.values()[0].has("home_pose")

# ---------------------------------------------------------------- directed by scripts/together.gd
func scene_take(who: String) -> void:
	var f: Dictionary = figures[who]
	if f.mode.begins_with("scene"):
		return
	if f.mode == "home":
		var home := home_xf(f)
		f.at = Vector2(home.origin.x, home.origin.z)
		var face: Vector3 = f.node.global_basis * Vector3(0, 0, -1)
		f.yaw = atan2(-face.x, -face.z)
	f.mode = "scene"
	f.greet = false
	f.path = []
	f.fade = 1.0
	f.pose_name = ""
	f.arm_last = {}
	f.scene_goal = f.clean.duplicate()
	f.scene_from = f.scene_goal.duplicate()
	f.scene_blend = 1.0
	f.scene_xf = f.node.global_transform
	f.scene_xf_from = f.scene_xf

func _scene_set(f: Dictionary, pose: Dictionary, xf: Transform3D, secs: float) -> void:
	f.scene_from = f.clean.duplicate()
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
	f.pose_name = pose
	var size: Vector3 = f.stand_in.global_basis.get_scale()
	var y: float = room.player.floor_at(at) + float(f.pose_data[pose].pos[1]) + lift
	if pose == "floor":      # kneeling on whatever is there, her shins on it and not in it
		y = surface(at) + CALF - f.floor_low
	var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), Vector3(at.x, y, at.y))
	_scene_set(f, f.floor_pose.duplicate() if pose == "floor" else _named_pose(f, f.pose_data[pose].bones), xf, secs)

func scene_walk(who: String, to: Vector2, keep_clear: Vector2, berth := 0.34) -> void:
	var f: Dictionary = figures[who]
	# sitting or kneeling, she gets to her feet before she sets off
	if f.pose_name in ["floor", ""] or f.mode == "scene_lie":
		f.wait = 0.45 if f.walker.weight < 0.5 else 0.0
	f.pose_name = "stand"
	f.ground = room.player.floor_at(f.at)
	f.path = _way(f.at, to, keep_clear, berth, who, ROOM_FOR_HER)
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
	var pose := _named_pose(f, lie.bones)
	if who == "elenwe":      # she is the taller: her knees come up a little, or her feet are out past the foot of the bed
		for sd in ["L", "R"]:
			_turned(f, pose, "J_Bip_%s_UpperLeg" % sd, 16.0)
			_turned(f, pose, "J_Bip_%s_LowerLeg" % sd, -26.0)
	_scene_set(f, pose, xf, 0.0)

# back to her corner, at once (you are behind a closed curtain)
func scene_home(who: String) -> void:
	var f: Dictionary = figures[who]
	f.mode = "home"
	f.up = 0.0
	f.path = []
	f.hands = null
	f.hand_w = {"L": 0.0, "R": 0.0}
	f.walker.reset()
	f.fade = 1.0
	for i in f.home_pose:
		f.clean[i] = f.home_pose[i]
		f.skel.set_bone_pose_rotation(i, f.home_pose[i])

# the moment is over: she walks home from where she stands
func scene_release(who: String) -> void:
	var f: Dictionary = figures[who]
	if not f.mode.begins_with("scene"):
		return
	f.hands = null
	_fade_out_of_scene(f)
	f.path = _route(f.at, home_point(f), room.player.pos, 0.7, who)      # round you, not through you
	f.mode = "going"

# a moment is over and she lingers beside you a while, as when you called her
func scene_stay(who: String, secs: float) -> void:
	var f: Dictionary = figures[who]
	if not f.mode.begins_with("scene"):
		return
	f.hands = null
	_fade_out_of_scene(f)
	f.path = []
	f.mode = "with_you"
	f.greet = false
	f.stay = secs

# from wherever a moment left her (kneeling, say) she eases up onto her feet before walking
func _fade_out_of_scene(f: Dictionary) -> void:
	f.up = 1.0
	f.fade = 0.0
	f.fade_from = f.clean.duplicate()
	f.fade_xf = f.node.global_transform
	f.wait = 0.35

func _scene_live(who: String, f: Dictionary, dt: float, eye: Vector3) -> void:
	var skel: Skeleton3D = f.skel
	var quick: float = room.together.quick if room.together != null else 1.0
	var k_ease := 1.0 - exp(-3.0 * dt * quick)
	for n in ["tilt", "nod", "tip", "rise"]:
		f[n] = lerpf(f[n], f[n + "_to"], k_ease)
	if f.mode == "scene_walk":
		var moving := false
		f.wait = maxf(0.0, f.wait - dt * quick)
		if not f.path.is_empty() and f.wait <= 0.0:
			var to: Vector2 = f.path[0] - f.at
			var step: float = _gather(f, SPEED * f.pace, dt * quick) * dt * quick
			if _stopped(who, f, f.path[0], dt * quick):
				step = 0.0
				f.vel = 0.0
			elif to.length() <= step:
				f.at = f.path[0]
				f.path.remove_at(0)
			else:
				f.at += to.normalized() * step
				f.yaw = lerp_angle(f.yaw, atan2(-to.x, -to.y), 1.0 - exp(-8.0 * dt * quick))
			moving = step > 0.0
		var stand: Dictionary = _named_pose(f, f.pose_data.stand.bones)
		for i in stand:
			var from: Quaternion = f.clean[i]
			var apart: float = from.angle_to(stand[i])
			var k: float = 1.0 - exp(-8.0 * dt * quick)
			if apart * k > GET_UP * dt * quick:      # from kneeling her shins are half a turn out
				k = GET_UP * dt * quick / apart
			f.clean[i] = from.slerp(stand[i], k)
			skel.set_bone_pose_rotation(i, f.clean[i])
		f.gait = lerpf(f.gait, 1.0 if moving else 0.0, 1.0 - exp(-7.0 * dt * quick))
		var size: Vector3 = f.stand_in.global_basis.get_scale()
		f.ground = lerpf(f.ground, room.player.floor_at(f.at), 1.0 - exp(-10.0 * dt * quick))
		var feet := Transform3D(Basis(Vector3.UP, f.yaw) * Basis.from_scale(size), Vector3(f.at.x, f.ground, f.at.y))
		# getting up from a seat is slower than keeping up with her own feet
		f.node.global_transform = f.node.global_transform.interpolate_with(feet, 1.0 - exp(-(4.5 if f.wait > 0.0 else 10.0) * dt * quick))
		_legs(f, dt * quick)
	else:
		f.gait = 0.0
		f.scene_blend = minf(1.0, f.scene_blend + dt * quick / f.scene_secs)
		var k := smoothstep(0.0, 1.0, f.scene_blend)
		for i in f.scene_goal:
			f.clean[i] = f.scene_goal[i] if f.scene_blend >= 1.0 else f.scene_from[i].slerp(f.scene_goal[i], k)
			skel.set_bone_pose_rotation(i, f.clean[i])
		var xf: Transform3D = f.scene_xf if f.scene_blend >= 1.0 else f.scene_xf_from.interpolate_with(f.scene_xf, k)
		xf.origin.y += f.tip
		f.node.global_transform = xf
		_legs(f, dt * quick)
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
	f.flat_w = move_toward(f.flat_w, 1.0 if want.has("flat") else 0.0, dt * 2.5)
	for sd in ["L", "R"]:
		var on := want.has(sd)
		if on:
			if f.hand_w[sd] < 0.02:
				f.hand_at[sd] = want[sd]
			f.hand_at[sd] = f.hand_at[sd].move_toward(f.hand_at[sd].lerp(want[sd], 1.0 - exp(-9.0 * dt)), 2.2 * dt)
			f.hand_local[sd] = f.node.global_transform.affine_inverse() * f.hand_at[sd]
		elif f.hand_w[sd] > 0.0:
			f.hand_at[sd] = f.node.global_transform * f.hand_local[sd]      # letting go, her hand comes with her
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
		# the elbow leans out and back a little, so it has a side to be on even with the hand straight below
		if on:
			var lean := Vector3(signf(a.x) * 0.5, 0.0, 0.35)
			var asked: Vector3 = ((inv.basis * (want.get("pole", Vector3.DOWN) as Vector3)).normalized() + lean).normalized()
			if f.hand_w[sd] < 0.05:
				f.hand_pole[sd] = asked
			f.hand_pole[sd] = (f.hand_pole[sd] as Vector3).slerp(asked, 1.0 - exp(-6.0 * dt)).normalized()
		var pole: Vector3 = f.hand_pole[sd]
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
			f.hand_flat = want.flat
		if f.flat_w > 0.001:
			_aim(skel, hand, "J_Bip_%s_Middle1" % sd, inv.basis * (f.hand_flat as Vector3), w * f.flat_w)
	_steady_arms(f)

# however fast a hand's place changes, no arm bone turns faster than an arm can: a straight elbow reaching close past
# the shoulder would otherwise swivel right over between two frames
func _steady_arms(f: Dictionary) -> void:
	var skel: Skeleton3D = f.skel
	var step: float = ARM_TURN * get_process_delta_time()
	var last: Dictionary = f.get_or_add("arm_last", {})
	for sd in ["L", "R"]:
		for part in ["UpperArm", "LowerArm", "Hand"]:
			var i := skel.find_bone("J_Bip_%s_%s" % [sd, part])
			var want := skel.get_bone_pose_rotation(i).normalized()
			if last.has(i):
				var was: Quaternion = last[i]
				var turn := 2.0 * acos(minf(1.0, absf(was.dot(want))))
				if turn > step:
					want = was.slerp(want, step / turn).normalized()
					skel.set_bone_pose_rotation(i, want)
			last[i] = want

func _live(who: String, f: Dictionary, dt: float, eye: Vector3) -> void:
	var skel: Skeleton3D = f.skel
	f.stand_in.visible = false
	for thing in f.held_things:
		thing.visible = f.up < 0.05 and f.mode == "home"
	if f.mode.begins_with("scene"):
		_scene_live(who, f, dt, eye)
		_expression(f, dt)
		return
	f.wait = maxf(0.0, f.wait - dt)
	var moving := false
	if f.path.is_empty():
		f.vel = 0.0
	match f.mode:
		"home":
			if not _in_moment():
				f.stroll -= dt
			if f.stroll <= 0.0 and not _in_moment():
				f.stroll = 90.0 + randf() * 90.0
				var c := Vector2(room.data.centre[0], room.data.centre[2])
				_set_off(f, home_point(f), c + Vector2.from_angle(randf() * TAU) * 0.9, "strolling")
		"coming", "going", "strolling":
			if f.wait <= 0.0:
				if f.path.is_empty():
					_arrive(who, f)
				else:
					var to: Vector2 = f.path[0] - f.at
					var step := _gather(f, SPEED, dt) * dt
					if _stopped(who, f, f.path[0], dt):
						f.vel = 0.0
					elif to.length() <= step:
						f.at = f.path[0]
						f.path.remove_at(0)
					else:
						f.at += to.normalized() * step
						f.yaw = lerp_angle(f.yaw, atan2(-to.x, -to.y), 1.0 - exp(-8.0 * dt))
						moving = true
		"with_you", "looking":
			var to: Vector2 = room.player.pos - f.at
			f.yaw = lerp_angle(f.yaw, atan2(-to.x, -to.y), 1.0 - exp(-4.0 * dt))
			if not (f.greet and _others_walking(who)):      # waiting to say hello, she does not give up
				f.stay -= dt
			if f.stay <= 0.0:
				go_home(who)
		"settling":
			if f.up <= 0.02:
				f.mode = "home"
		"hall":      # walking the hallway beyond the blue door with you
			moving = room.player.run.step(who, f, dt)
	var standing := 0.0 if f.mode in ["home", "settling"] else 1.0
	f.up = move_toward(f.up, standing, dt / 0.8)
	var k: float = smoothstep(0.0, 1.0, f.up)
	# the pose between seated and standing; her legs and arms are laid on once she is in place
	f.fade = minf(1.0, f.fade + dt / 0.5)
	var eased: float = smoothstep(0.0, 1.0, f.fade)
	for i in f.home_pose:
		var q: Quaternion = f.home_pose[i].slerp(f.stand_pose[i], k)
		f.clean[i] = q if f.fade >= 1.0 else f.fade_from[i].slerp(q, eased)
		skel.set_bone_pose_rotation(i, f.clean[i])
	f.gait = lerpf(f.gait, 1.0 if moving else 0.0, 1.0 - exp(-7.0 * dt))
	# where she is: seated where the room has her, or on her own two feet
	var home := home_xf(f)
	if k <= 0.0:
		f.node.global_transform = home
	else:
		var size := home.basis.get_scale()
		f.ground = lerpf(f.ground, room.player.floor_at(f.at), 1.0 - exp(-10.0 * dt))
		var feet := Transform3D(Basis(Vector3.UP, f.yaw) * Basis.from_scale(size), Vector3(f.at.x, f.ground, f.at.y))
		var at := home.interpolate_with(feet, k)
		f.node.global_transform = at if f.fade >= 1.0 else f.fade_xf.interpolate_with(at, eased)
	_legs(f, dt)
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
			if f.get("pose", false):      # she was asked to stand for a photograph: no hug, and she waits
				f.pose = false
				f.stay = 90.0
				f.greet = false
			else:
				f.stay = 20.0
				f.greet = true
		"strolling":
			f.mode = "looking"      # a stroll that ends near you: she looks your way a moment, and no more
			f.stay = 6.0
			f.greet = false
		_:
			f.mode = "settling"

# she has come when called: a wave and a hello (scripts/together_more.gd). No hug unless you ask for one
func _greet(who: String) -> void:
	if room.together != null:
		room.together.hello_come(who)

# planted feet, the hips over them and the arms against them
func _legs(f: Dictionary, dt: float) -> void:
	var scene: bool = f.mode.begins_with("scene") and f.mode != "scene_walk"
	f.walker.calm = scene
	f.walker.down = f.mode in ["home", "settling", "scene_lie"] or (scene and f.pose_name == "floor")
	f.walker.arms = not scene            # in a moment her arms are the moment's
	f.walker.tiptoe = maxf(0.0, f.tip) if scene else 0.0
	f.walker.apply(f.node, dt)

# how fast she goes now: up to `top`, no faster than lets her stop where her path ends
func _gather(f: Dictionary, top: float, dt: float) -> float:
	var left: float = 0.0
	var at: Vector2 = f.at
	for p: Vector2 in f.path:
		left += at.distance_to(p)
		at = p
		if left > 1.5:
			break
	var want := minf(top, sqrt(2.0 * 1.5 * left) + 0.08)
	f.vel = move_toward(f.vel, want, (2.0 if want > f.vel else 4.0) * dt)
	return f.vel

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
