extends "res://scripts/room_folk.gd"
## The bath attendants, driven by the web bath's own poses, spots and walking paths (data/bath_anim.json, exported
## from web/bathhouse by scripts/godot/export_anim.py). Blending, walking and Wynn's float are ported from
## web/bathhouse/lb-figures.js; breathing, looking, blinking and talking come from room_folk.gd.

const SIDES := ["L", "R"]
const Gait := preload("res://scripts/simple_walk.gd")

var anim: Dictionary
var bath
var folk_ids := {}                      # "elenwe"/"second" -> figure state
var driven := {}                        # false while a recording is moving her

func setup_bath(b) -> void:
	bath = b
	anim = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_anim.json"))
	for who in b.folk:
		var name_: String = "elenwe" if who == "elenwe" else b.second_name
		# Maren shares Wynn's skeleton family: she borrows those poses
		var data: Dictionary = anim.figures.get(name_, anim.figures.wynn)
		var node: Node3D = b.folk[who]
		var skel := _find_skeleton(node)
		if skel == null:
			continue
		if anim.figures.has(name_):
			# the web figure's own size, so poses, spots and recordings line up exactly
			node.get_child(0).scale = Vector3.ONE
			node.scale = Vector3.ONE * float(anim.figures[name_].scale)
		var f := _figure(node, skel)
		var poses := {}
		for p in data.poses:
			var list := {}
			var quats: Array = data.poses[p]
			for i in data.bones.size():
				var bi := skel.find_bone(data.bones[i])
				if bi >= 0:
					var q: Array = quats[i]
					list[bi] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
			poses[p] = list
		# a borrowed pose (Maren wears Wynn's) misses her own hair: those bones still go back to rest every frame,
		# or the sway laid on them piles up and they whirl
		for p in poses:
			for i in skel.get_bone_count():
				if not poses[p].has(i):
					poses[p][i] = skel.get_bone_pose_rotation(i)
		var hip: int = skel.find_bone("J_Bip_L_UpperLeg")
		f.skirts = []
		for i in skel.get_bone_count():
			var parent := skel.get_bone_parent(i)
			if skel.get_bone_name(i).contains("Skirt") and not (parent >= 0 and skel.get_bone_name(parent).contains("Skirt")):
				f.skirts.append(i)
		f.poses = poses
		f.id = who
		f.ghost = who == "second" and b.second_name == "wynn"
		f.hip_height = (skel.global_transform * skel.get_bone_global_rest(hip).origin).y - node.global_position.y
		f.size = float(data.scale)
		f.from = poses.stand.duplicate()
		f.goal = poses.stand
		f.pose = "stand"
		f.blend = 1.0
		f.blend_time = 1.0
		f.move = []
		f.speed = 1.25
		f.wait = 0.0
		f.held = false
		f.round = 0.0
		f.turned = false
		f.you_at = Vector2.INF
		f.gait = 0.0
		f.walker = Gait.new(skel)
		f.drape_last = {}
		f.ground = node.position.y
		f.end = {}
		for p in ["rimsit", "sitpouf", "kneel"]:
			if f.poses.has(p):
				f.poses[p] = _draped(f, p)
		f.poses.hoverkneel = f.poses.kneel
		_learn_skirt(f)
		folk_ids[who] = f
		figures[who] = f
		go(who, "idle", true)

# Seated and kneeling, a skirt has to lie over her legs: each joint of each panel falls as far as it can, round the
# thighs, shins and whatever she sits on. Ported from hang() in web/bedroom/playable.html.
func _draped(f: Dictionary, pose: String) -> Dictionary:
	var skel: Skeleton3D = f.skel
	var list: Dictionary = f.poses[pose].duplicate()
	for i in list:
		skel.set_bone_pose_rotation(i, list[i])
	var unit: float = skel.global_transform.basis.get_scale().y      # world metres per skeleton unit
	var caps := []
	for sd in SIDES:
		var a := _joint(skel, "J_Bip_%s_UpperLeg" % sd)
		var b := _joint(skel, "J_Bip_%s_LowerLeg" % sd)
		var c := _joint(skel, "J_Bip_%s_Foot" % sd)
		caps.append([a, b, 0.1 / unit])
		caps.append([b, c, 0.075 / unit])
	var hip: float = {"rimsit": 0.10, "sitpouf": 0.15}.get(pose, 0.22 * f.size / 1.1075)
	var seat: float = _joint(skel, "J_Bip_L_UpperLeg").y - hip / unit
	for i in skel.get_bone_count():
		var parent := skel.get_bone_parent(i)
		if skel.get_bone_name(i).contains("Skirt") and not (parent >= 0 and skel.get_bone_name(parent).contains("Skirt")):
			_hang(skel, i, caps, seat, list)
	return list

# drape her skirt over whatever pose a recording has just put her in; the cloth eases there, it never flicks
func drape(who: String) -> void:
	var f: Dictionary = folk_ids[who]
	var skel: Skeleton3D = f.skel
	var hip := _joint(skel, "J_Bip_L_UpperLeg")
	var draped := {}
	if (_joint(skel, "J_Bip_L_LowerLeg") - hip).normalized().y >= -0.8:      # standing, it hangs as modelled
		var unit: float = skel.global_transform.basis.get_scale().y
		var caps := []
		for sd in SIDES:
			var a := _joint(skel, "J_Bip_%s_UpperLeg" % sd)
			var b := _joint(skel, "J_Bip_%s_LowerLeg" % sd)
			var c := _joint(skel, "J_Bip_%s_Foot" % sd)
			caps.append([a, b, 0.1 / unit])
			caps.append([b, c, 0.075 / unit])
		for i in f.skirts:
			_hang(skel, i, caps, hip.y - 0.1 / unit, draped, true)
	var step: float = 6.0 * get_process_delta_time()
	for top in f.skirts:
		var chain: Array = [top]
		while not chain.is_empty():
			var i: int = chain.pop_back()
			chain.append_array(Array(skel.get_bone_children(i)))
			var want: Quaternion = (draped[i] if draped.has(i) else skel.get_bone_pose_rotation(i)).normalized()
			if f.drape_last.has(i):
				var was: Quaternion = f.drape_last[i]
				var turn := was.angle_to(want)
				if turn > step:
					want = was.slerp(want, step / turn).normalized()
			f.drape_last[i] = want
			skel.set_bone_pose_rotation(i, want)

func _joint(skel: Skeleton3D, bone: String) -> Vector3:
	return skel.get_bone_global_pose(skel.find_bone(bone)).origin

const FOLD := 1.9      # a link of cloth never folds back on the one above it further than this (FWI-208: it turned right round)
func _hang(skel: Skeleton3D, i: int, caps: Array, seat: float, list: Dictionary, ground := false, along := Vector3.ZERO) -> void:
	var kids := skel.get_bone_children(i)
	if kids.is_empty():
		return
	var a := skel.get_bone_global_pose(i).origin
	var b := skel.get_bone_global_pose(kids[0]).origin
	var length := a.distance_to(b)
	if length > 0.0001:
		var now := (b - a) / length
		var goal := (now * 0.35 + Vector3.DOWN * 0.65).normalized()
		b = a + goal * length
		for pass_ in 2:
			for cap in caps:
				var on: Vector3 = Geometry3D.get_closest_point_to_segment(b, cap[0], cap[1])
				var off: Vector3 = b - on
				if off.length() < cap[2]:
					b = on + off.normalized() * cap[2]
		b.y = maxf(b.y, seat)
		if ground:
			# and it lies on the floor, the rim or the steps under her, never through them
			var w: Vector3 = skel.global_transform * b
			# over the side of a pouf, not into it
			for r in bath.use.RSEATS:
				if str(r.id).begins_with("pouf"):
					var d := Vector2(w.x - r.x, w.z - r.z)
					if d.length() < 0.25 and w.y < 0.44 and d.length() > 0.001:
						d = d.normalized() * 0.25
						w.x = r.x + d.x
						w.z = r.z + d.y
			var under := -1.0
			for o in [Vector2(-0.05, -0.05), Vector2(0.05, -0.05), Vector2(-0.05, 0.05), Vector2(0.05, 0.05)]:
				under = maxf(under, bath._floor(Vector2(w.x, w.z) + o) + 0.02)      # the grid is coarse: its highest corner
			w.y = maxf(w.y, under)
			b = skel.global_transform.affine_inverse() * w
		var want := (b - a).normalized()
		if along != Vector3.ZERO and want.angle_to(along) > FOLD:
			var about := along.cross(want)
			about = about.normalized() if about.length() > 0.01 else along.cross(now).normalized()
			if about.length() > 0.5:
				want = along.rotated(about, FOLD)
		along = want
		var parent := skel.get_bone_parent(i)
		var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
		var mine := skel.get_bone_global_pose(i).basis.orthonormalized()
		var local := (above.inverse() * Basis(Quaternion(now, want)) * mine).get_rotation_quaternion()
		skel.set_bone_pose_rotation(i, local)
		list[i] = local
	_hang(skel, kids[0], caps, seat, list, ground, along)

# a recording has finished with her: carry on from exactly the pose it left
func take_over(who: String) -> void:
	var f: Dictionary = folk_ids[who]
	var skel: Skeleton3D = f.skel
	f.from = {}
	for i in f.poses.stand:
		f.from[i] = skel.get_bone_pose_rotation(i)
	f.lift = 0.0
	f.goal = f.poses.stand
	f.pose = "stand"
	f.blend = 0.0
	f.blend_time = 0.6

# send an attendant to one of the web room's spots: she stands, walks the web room's path there, then takes the spot's pose
func go(who: String, spot: String, snap := false) -> void:
	if not folk_ids.has(who):
		return
	var f: Dictionary = folk_ids[who]
	var table: Dictionary = anim.spots["elenwe" if who == "elenwe" else "second"]
	if not table.has(spot):
		return
	var s: Dictionary = table[spot]
	var node: Node3D = f.node
	f.end = s
	var dist := Vector2(node.position.x - s.x, node.position.z - s.z).length()
	if snap:
		node.position = Vector3(s.x, _root_y(f, s), s.z)
		node.rotation.y = s.yaw
		f.ground = node.position.y
		_set_pose(f, s.pose, 0.0)
		f.move = []
	elif dist > 0.35:
		var pts: Array = _round_the_bath(who, node.position, s)
		if pts.is_empty() and not f.ghost:
			pts = _route(node.position, s)
		pts.append(Vector2(s.x, s.z))
		f.move = pts
		f.speed = 0.9 if f.ghost else 1.25
		f.ground = _ground(Vector2(node.position.x, node.position.z))
		f.wait = 0.0 if f.pose in ["stand", "glide"] or f.ghost else 0.6
		_set_pose(f, "glide" if f.ghost else "stand", 0.6)
	else:
		f.move = []
		_set_pose(f, s.pose, 0.8)

# Nobody walks on the air over the bath (design bible rows 42 and 69): underfoot is the room's own floor, down into the
# tub, so anyone crossing it wades.
func _ground(at: Vector2) -> float:
	return bath._floor(at)

# Between her place on the tub's edge and the room, the second attendant goes round behind the bath along the deck, out of
# your sight from the water, and never across it. The way is the web's own: Elenwe's from her side to the towels.
const HER_EDGE := Vector2(2.5, 1.55)
func _round_the_bath(who: String, from: Vector3, s: Dictionary) -> Array:
	var leaving := Vector2(from.x, from.z).distance_to(HER_EDGE) < 0.4
	var coming := Vector2(s.x, s.z).distance_to(HER_EDGE) < 0.4
	if who != "second" or leaving == coming:
		return []
	var way: Array = anim.paths.elenweRimToTowel.slice(3, 7).map(func(p): return Vector2(p[0], p[1]))      # edge to room
	if coming:
		way.reverse()
	return way

func _route(from: Vector3, s: Dictionary) -> Array:
	var best: Array = []
	var best_d := 1e9
	for k in anim.paths:
		if k.begins_with("player") or k.begins_with("toMirror") or k.begins_with("toSettee"):
			continue
		for rev in [false, true]:
			var pts: Array = anim.paths[k].duplicate()
			if rev:
				pts.reverse()
			var last: Array = pts[-1]
			var first: Array = pts[0]
			var d_end := Vector2(last[0] - s.x, last[1] - s.z).length()
			var d_start := Vector2(first[0] - from.x, first[1] - from.z).length()
			# (from her pouf the way to her place goes round the bath's corner, not across it: it starts further off)
			if d_end < 0.55 and d_start < (1.5 if k == "elenwePoufToIdle" else 1.0) and d_end + d_start < best_d:
				best_d = d_end + d_start
				best = pts.slice(0, pts.size() - 1)
	var out: Array = []
	for p in best:
		out.append(Vector2(p[0], p[1]))
	return out

# where her root sits at a spot: on the floor when standing, or with the hips resting on the seat
func _root_y(f: Dictionary, s: Dictionary) -> float:
	var hip = {"rimsit": 0.10, "sitpouf": 0.15, "tallkneel": 0.50, "kneel": 0.22 * f.size / 1.1075}.get(s.pose)
	var y: float = s.y if hip == null else s.y + hip - f.hip_height
	return y - (0.09 if f.ghost else 0.0)

func _set_pose(f: Dictionary, pose: String, secs: float) -> void:
	if not f.poses.has(pose):
		pose = "stand"
	if f.pose == pose and secs > 0.0:
		return
	var k := smoothstep(0.0, 1.0, f.blend)
	for i in f.goal:
		f.from[i] = f.goal[i] if f.blend >= 1.0 else f.from[i].slerp(f.goal[i], k)
	f.goal = f.poses[pose]
	f.pose = pose
	f.blend = 0.0 if secs > 0.0 else 1.0
	f.blend_time = maxf(secs, 0.01)

func _walk(f: Dictionary, dt: float) -> void:
	var node: Node3D = f.node
	if f.move.is_empty():
		return
	var level: float = f.ground + (0.05 + 0.035 * sin(f.t * 1.4) if f.ghost else 0.0)
	if f.wait > 0.0:
		# rising from her seat: up to the floor (or her hover) as the pose stands her up
		f.wait -= dt
		node.position.y = move_toward(node.position.y, level, dt * 1.2)
		return
	var target: Vector2 = f.move[0]
	var at := Vector2(node.position.x, node.position.z)
	var to := target - at
	var d := to.length()
	var step: float = f.speed * dt
	if d <= step:
		at = target
	else:
		at += to / d * step
	f.held = false
	if not bath.use.locked:      # in the wash, the pipe and the basin you are placed, and their ways are set
		at = _round_you(f, Vector2(node.position.x, node.position.z), at, step)
		if f.held:
			return
		to = at - Vector2(node.position.x, node.position.z)
	if at == target:
		f.move.remove_at(0)
	else:
		# the models face -Z
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-to.x, -to.y), 1.0 - exp(-8.0 * dt))
	node.position.x = at.x
	node.position.z = at.y
	f.ground = lerpf(f.ground, _ground(at), 1.0 - exp(-14.0 * dt))      # quick enough to step between the tub's benches and its foot well
	node.position.y = move_toward(node.position.y, level, dt * 3.0)
	if f.move.is_empty():
		_set_pose(f, f.end.pose, 0.8)

# Walking, she goes round you and never through you (FWI-105): along a ring a little wider than the one that stops you,
# on the side nearer her way, or the other where furniture or the drop into the water is. With no way round, or with you
# standing where she is going, she waits.
const ROUND_YOU := 0.62
func _by_you(p: Vector2) -> bool:
	return p.distance_to(bath.pos) < ROUND_YOU

func _round_you(f: Dictionary, was: Vector2, to: Vector2, step: float) -> Vector2:
	var you: Vector2 = bath.pos
	if not _by_you(to) or you.distance_to(f.you_at) > 0.1:      # clear of you, or you have moved: choose a side afresh
		f.round = 0.0
		f.turned = false
		f.you_at = you
	if not _by_you(to):
		return to
	if to.distance_to(you) >= was.distance_to(you):      # already going away from you
		return to
	while f.move.size() > 1 and _by_you(f.move[0]):      # a corner of her way you are standing on
		f.move.remove_at(0)
	var goal: Vector2 = f.move[0]
	if not _by_you(goal):
		var out := was - you
		if out.length() < 0.01:
			out = Vector2(0.01, 0.0)
		var side: float = f.round if f.round != 0.0 else (1.0 if out.angle_to(goal - you) >= 0.0 else -1.0)
		var far := move_toward(out.length(), ROUND_YOU, step)
		for s in ([side] if f.turned else [side, -side]):      # turned back once already: she waits, not to and fro
			var p: Vector2 = you + out.normalized().rotated(s * step / ROUND_YOU) * far
			if _clear_step(was, p) and not _at_the_other(f, was, p):
				f.turned = f.turned or (f.round != 0.0 and s != side)
				f.round = s
				return p
	f.held = true
	return was

# would this step round you take her into the other attendant?
func _at_the_other(f: Dictionary, was: Vector2, p: Vector2) -> bool:
	for o in folk_ids.values():
		var at := Vector2(o.node.position.x, o.node.position.z)
		if o.id != f.id and p.distance_to(at) < 0.5 and p.distance_to(at) < was.distance_to(at):
			return true
	return false

# no deeper into the furniture than she is, and not over the edge into the water
func _clear_step(was: Vector2, p: Vector2) -> bool:
	return bath._collide(p).distance_to(p) <= bath._collide(was).distance_to(was) + 0.005 and _ground(p) > _ground(was) - 0.06

func _process(dt: float) -> void:
	if bath == null or bath.cam == null:
		return
	var eye: Vector3 = bath.cam.global_position
	for who in folk_ids:
		if not driven.get(who, true):
			continue
		var f: Dictionary = folk_ids[who]
		var node: Node3D = f.node
		var skel: Skeleton3D = f.skel
		node.position.y -= f.get("lift", 0.0)      # last frame's footing comes off before she moves on
		_walk(f, dt)
		if f.move.is_empty() and not f.end.is_empty():
			var k_move := 1.0 - exp(-4.0 * dt)
			var y := _root_y(f, f.end)
			if f.ghost:
				y += 0.14 + 0.035 * sin(f.t * 1.4)
			node.position = node.position.lerp(Vector3(f.end.x, y, f.end.z), k_move)
			f.ground = node.position.y
			node.rotation.y = lerp_angle(node.rotation.y, f.end.yaw, k_move)
		# 1. the blended pose
		f.blend = minf(1.0, f.blend + dt / f.blend_time)
		var k := smoothstep(0.0, 1.0, f.blend)
		for i in f.goal:
			skel.set_bone_pose_rotation(i, f.goal[i] if f.blend >= 1.0 else f.from[i].slerp(f.goal[i], k))
		# 2. walking: the web's simple leg swing, her arms go the other way. Wynn floats instead.
		f.gait = lerpf(f.gait, 1.0 if not f.move.is_empty() and f.wait <= 0.0 and not f.held and not f.ghost else 0.0, 1.0 - exp(-7.0 * dt))
		if not f.ghost:
			step_legs(f, dt)
			_footing(f, dt, who == "second")
		if f.gait > 0.004:
			var sw: float = sin(TAU * f.walker.phase) * f.gait
			_swing(skel, "J_Bip_L_UpperArm", -0.28 * sw, true)
			_swing(skel, "J_Bip_R_UpperArm", 0.28 * sw, true)
		# 3. everything small, on top of whatever the pose is now
		for b in f.base:
			f.base[b] = skel.get_bone_pose_rotation(f.bones[b])
		for s in f.sway:
			s[1] = skel.get_bone_pose_rotation(s[0])
		_animate(f, dt, f.get("gaze", eye))      # rose_kisses.gd sets gaze: they look at each other
		if not f.skirts.is_empty():
			drape(who)          # seated, her skirt lies over the seat and the floor rather than through them
		clear_arms(f, dt)

# how wide her skirt stands round her hips as it was modelled: [height band][which way] -> radius, in her own rest space
const BAND := 0.04
const WAYS := 16
const ROOM := 0.03        # a hand keeps this far out from the cloth

func _learn_skirt(f: Dictionary) -> void:
	var skel: Skeleton3D = f.skel
	f.skirt_size = {}
	f.hips = skel.find_bone("J_Bip_C_Hips")
	f.out = {"L": 0.0, "R": 0.0}
	if f.skirts.is_empty():
		return
	for mi: MeshInstance3D in f.node.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			var worn := mi.get_active_material(s)
			if m == null or not "Tops" in m.resource_name or (worn is BaseMaterial3D and worn.albedo_color.a < 0.05) or (worn != null and worn.has_meta("gone")):
				continue
			var a := mi.mesh.surface_get_arrays(s)
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var per := bones.size() / v.size()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var of_skirt := func(i: int) -> bool:
				for k in per:
					var n := String(mi.skin.get_bind_name(bones[i * per + k]))
					if n == "":
						n = skel.get_bone_name(mi.skin.get_bind_bone(bones[i * per + k]))
					if weights[i * per + k] > 0.2 and ("Skirt" in n or "Hips" in n):
						return true
				return false
			# along the edges too: the panels are longer than a band is high
			for t in idx.size():
				var p := v[idx[t]]
				var q := v[idx[t - 2 if t % 3 == 2 else t + 1]]
				if not (of_skirt.call(idx[t]) and of_skirt.call(idx[t - 2 if t % 3 == 2 else t + 1])):
					continue
				for k in 7:
					var at := p.lerp(q, k / 6.0)
					var key := Vector2i(floori(at.y / BAND), _way(at))
					f.skirt_size[key] = maxf(f.skirt_size.get(key, 0.0), Vector2(at.x, at.z).length())

func _way(at: Vector3) -> int:
	return posmod(roundi(atan2(at.x, at.z) / TAU * WAYS), WAYS)

# how far a point of hers is inside her standing skirt, in metres of her own size
func _in_skirt(f: Dictionary, p: Vector3) -> float:
	var r := Vector2(p.x, p.z).length()
	var deep := -1.0
	for band in [-1, 0, 1]:
		for w in [-1, 0, 1]:
			var key := Vector2i(floori(p.y / BAND) + band, posmod(_way(p) + w, WAYS))
			if f.skirt_size.has(key):
				deep = maxf(deep, f.skirt_size[key] + ROOM - r)
	return deep

# on her feet, a hand that would hang inside her skirt is carried out to lie beside it
func clear_arms(f: Dictionary, dt: float) -> void:
	if f.skirt_size.is_empty():
		return
	var skel: Skeleton3D = f.skel
	var up := true
	for sd in SIDES:
		if (_joint(skel, "J_Bip_%s_LowerLeg" % sd) - _joint(skel, "J_Bip_%s_UpperLeg" % sd)).normalized().y > -0.8:
			up = false
	var home: Transform3D = skel.get_bone_global_rest(f.hips) * skel.get_bone_global_pose(f.hips).affine_inverse()
	for sd in SIDES:
		var i := skel.find_bone("J_Bip_%s_UpperArm" % sd)
		var shoulder: Vector3 = home * skel.get_bone_global_pose(i).origin
		var pts := []
		for n in ["LowerArm", "Hand", "Middle1", "Middle3", "Index3", "Thumb2", "Thumb3", "Little3"]:
			pts.append(home * _joint(skel, "J_Bip_%s_%s" % [sd, n]))
		pts.append(pts[0].lerp(pts[1], 0.6))
		var side: float = signf(shoulder.x)
		var turn := 0.0
		if up:
			while turn < 0.9:
				var q := Quaternion(Vector3(0, 0, 1), side * turn)
				if pts.all(func(p): return _in_skirt(f, shoulder + q * (p - shoulder)) <= 0.0):
					break
				turn += 0.03
			if turn >= 0.9:
				turn = 0.0          # folded across her, or reaching: no swing to the side would help
		f.out[sd] = move_toward(f.out[sd], turn, dt * 3.0)
		if f.out[sd] > 0.001:
			var par := skel.get_bone_global_pose(skel.get_bone_parent(i)).basis.orthonormalized()
			var axis: Vector3 = skel.get_bone_global_pose(f.hips).basis.orthonormalized() * skel.get_bone_global_rest(f.hips).basis.orthonormalized().inverse() * Vector3(0, 0, 1)
			var local := (par.inverse() * Basis(Quaternion(axis, side * f.out[sd])) * par).get_rotation_quaternion()
			skel.set_bone_pose_rotation(i, local * skel.get_bone_pose_rotation(i))

func step_legs(f: Dictionary, dt: float) -> void:
	var node: Node3D = f.node
	f.walker.apply(node, dt)

# Walking, her lower ankle stays near what is under it (FWI-81): at the tub's edge her height follows the floor a moment
# late, and a wide stride lifts both straight legs, so she is raised or let down by the difference, quickly up and gently down.
# That is Maren. Elenwe only ever needs letting down a touch; more put her feet into a step on her way into the water.
const ANKLE := [-0.04, 0.18]
func _footing(f: Dictionary, dt: float, freely: bool) -> void:
	var node: Node3D = f.node
	var want := 0.0
	if not f.move.is_empty() and f.wait <= 0.0:
		var sk: Skeleton3D = f.skel
		var low := 1e9
		for side in ["L", "R"]:
			var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("J_Bip_%s_Foot" % side)).origin
			low = minf(low, p.y - _ground(Vector2(p.x, p.z)))
		want = clampf(low, ANKLE[0], ANKLE[1]) - low
		if not freely:
			want = clampf(want, -0.015, 0.0)
	var lift: float = f.get("lift", 0.0)
	f.lift = move_toward(lift, want, dt * (3.0 if want > lift else 1.0))
	node.position.y += f.lift

func _swing(skel: Skeleton3D, bone: String, angle: float, before: bool) -> void:
	var i := skel.find_bone(bone)
	if i < 0:
		return
	var q := Quaternion(Vector3.RIGHT, angle)
	var now := skel.get_bone_pose_rotation(i)
	skel.set_bone_pose_rotation(i, q * now if before else now * q)
