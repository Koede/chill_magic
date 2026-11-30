extends Node
## Walks every companion about and watches her feet, taking many photos:
##   godot --fixed-fps 60 --path . -- --walktest
##   godot --fixed-fps 60 --path . res://scenes/bath.tscn -- --walktest [--second=maren]
## Pictures go to shots/walk_*.png (a camera of the check's own, low and to one side). While she walks: her feet lift
## in turn, a foot on the floor stays where it is, one foot is always down, and nothing jumps. Wynn floats, so for her
## only the gliding is judged.

var room
var folk
var circle := true
var eye := Camera3D.new()
var bad := 0
var label := ""
var watched: Array = []       # who is being judged now
var follow := ""              # who the camera follows
var seen := {}
var tally := {}               # "label who" -> numbers
var frames := 0
var shots := 0
var shot_wait := 0.0
var side := Vector3()
var ankle_at := {}            # who -> how high her ankle is when she stands, in her standing pose

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	process_priority = 1000
	room = get_parent()
	DirAccess.make_dir_absolute("res://shots")
	circle = "together" in room
	await wait(1.0)
	folk = room.folk if circle else room.actors
	eye.fov = 55
	eye.near = 0.05
	add_child(eye)
	if circle:
		await walk_circle()
	else:
		await walk_bath()
	report()

# measured by standing her up: the pose is drawn with her feet on the floor
func standing_ankle(who: String) -> float:
	var f: Dictionary = folk.figures[who]
	var skel: Skeleton3D = f.skel
	var pose: Dictionary = f.stand_pose if circle else f.poses.stand
	var was := {}
	for i in pose:
		was[i] = skel.get_bone_pose_rotation(i)
		skel.set_bone_pose_rotation(i, pose[i])
	var foot: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_L_Foot")).origin
	var h: float = (f.node.global_transform.affine_inverse() * foot).y * f.node.global_basis.get_scale().y
	for i in was:
		skel.set_bone_pose_rotation(i, was[i])
	return h

# how nearly straight a leg is: 1 is straight
func reach(skel: Skeleton3D, sd: String) -> float:
	var a := skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_UpperLeg" % sd)).origin
	var b := skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_LowerLeg" % sd)).origin
	var c := skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_Foot" % sd)).origin
	return a.distance_to(c) / maxf(0.001, a.distance_to(b) + b.distance_to(c))

func floor_at(p: Vector3, node: Node3D) -> float:
	return room.player.floor_at(Vector2(p.x, p.z)) if circle else node.global_position.y

func _process(dt: float) -> void:
	if folk == null or dt <= 0.0:
		return
	if follow != "":
		_photo(dt)
	for who in watched:
		var f: Dictionary = folk.figures[who]
		var skel: Skeleton3D = f.skel
		var node: Node3D = f.node
		var root := node.global_position
		var ankles := []
		var height := []
		for sd in ["L", "R"]:
			var i := skel.find_bone("J_Bip_%s_Foot" % sd)
			var p: Vector3 = skel.global_transform * skel.get_bone_global_pose(i).origin
			if not ankle_at.has(who):
				ankle_at[who] = standing_ankle(who)
			ankles.append(p)
			height.append(p.y - floor_at(p, node) - ankle_at[who])
		var yaw := node.global_rotation.y
		if seen.has(who) and seen[who].label == label:
			var was: Dictionary = seen[who]
			var flat := Vector2(root.x - was.root.x, root.z - was.root.z).length()
			var key := "%s %s" % [label, who]
			var t: Dictionary = tally.get_or_add(key, {"who": who, "ghost": f.get("ghost", false), "dist": 0.0, "lifts": [0, 0], "frames": 0,
				"slid": 0.0, "off": 0, "root": 0.0, "rise": 0.0, "ankle": 0.0, "yaw": 0.0, "low": 0.0, "high": 0.0, "bent": 0})
			# jumps are judged as speeds, so they mean the same at any frame rate
			t.root = maxf(t.root, flat / dt)
			t.rise = maxf(t.rise, absf(root.y - was.root.y) / dt)
			t.yaw = maxf(t.yaw, absf(angle_difference(was.yaw, yaw)) / dt)
			var walking: bool = flat / dt > 0.25 and (f.get("ghost", false) or f.walker.weight >= 1.0) and (circle or root.y > -0.03)
			if walking:
				t.frames += 1
				t.dist += flat
				for k in 2:
					t.ankle = maxf(t.ankle, ankles[k].distance_to(was.ankles[k]) / dt)
					if height[k] > 0.025 and was.height[k] <= 0.025:
						t.lifts[k] += 1
					if height[k] < 0.006 and was.height[k] < 0.006:
						t.slid += Vector2(ankles[k].x - was.ankles[k].x, ankles[k].z - was.ankles[k].z).length() * 0.5
				if maxf(reach(skel, "L"), reach(skel, "R")) < 0.9:
					t.bent += 1      # one leg at least is nearly straight under a walker
				t.low = minf(t.low, minf(height[0], height[1]))
				t.high = maxf(t.high, minf(height[0], height[1]))
				if absf(minf(height[0], height[1])) > 0.035:
					t.off += 1
		seen[who] = {"label": label, "root": root, "ankles": ankles, "height": height, "yaw": yaw}

# a photo every fifth of a second of the one being followed, from her side
func _photo(dt: float) -> void:
	var node: Node3D = folk.figures[follow].node
	var at := node.global_position
	var mid := _middle()
	var to := Vector3(mid.x - at.x, 0, mid.z - at.z)
	to = to.normalized() if to.length() > 0.2 else Vector3.FORWARD
	var ahead := -node.global_basis.z.normalized()
	var across := ahead.cross(Vector3.UP).normalized()
	if across.dot(to) < 0.0:
		across = -across
	var want := (across * 0.8 + to * 0.45).normalized()
	side = want if side == Vector3() else side.slerp(want, 1.0 - exp(-3.0 * dt)).normalized()
	var spot := at + side * 1.7 + Vector3.UP * 1.0
	if circle:
		var c := Vector2(room.data.centre[0], room.data.centre[2])
		var flat := Vector2(spot.x, spot.z) - c
		if flat.length() > 2.1:
			flat = flat.normalized() * 2.1
			spot = Vector3(c.x + flat.x, spot.y, c.y + flat.y)
	eye.global_position = spot
	eye.look_at(at + Vector3.UP * 0.6)
	eye.current = true
	shot_wait -= dt
	if shot_wait <= 0.0 and DisplayServer.get_name() != "headless" and shots < 400:
		shot_wait = 0.2
		shots += 1
		var name_ := "%s_%s_%03d" % ["circle" if circle else "bath_" + room.second_name, label, shots]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/walk_%s.png" % name_)

func _middle() -> Vector3:
	if circle:
		return Vector3(room.data.centre[0], 0, room.data.centre[2])
	var b: Dictionary = room.data.bounds
	return Vector3((b.x0 + b.x1) * 0.5, 0, (b.z0 + b.z1) * 0.5)

func begin(name_: String, who: Array, camera: String) -> void:
	label = name_
	watched = who
	follow = camera
	shot_wait = 0.0
	side = Vector3()

# ---------------------------------------------------------------- the circle room
func arrive(who: String, limit := 20.0) -> void:
	var f: Dictionary = folk.figures[who]
	var t := 0.0
	await wait(0.3)
	while (not f.path.is_empty() or f.mode in ["coming", "going", "strolling", "settling"]) and t < limit:
		await wait(0.1)
		t += 0.1
	await wait(0.6)

func walk_circle() -> void:
	var t = room.together
	t.memory = {"elenwe": {"love": 0, "kisses": 0}, "juniper": {"love": 0, "kisses": 0}, "nights": 0, "flags": {}, "facts": [], "visits": 1, "last": 0.0, "days": 0, "streak": 0, "day": "", "remember": true}
	var me = room.player
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	for who in folk.figures:
		folk.figures[who].stroll = 1e9
	for who in ["elenwe", "juniper"]:
		me.pos = c + Vector2(0.9, -0.9)
		begin("come_" + who, [who], who)
		folk.call_over(who)
		await arrive(who)
		await until_free(t)
		begin("home_" + who, [who], who)
		folk.go_home(who)
		await arrive(who, 30.0)
		# strides at an easy pace and at a run, with sharp turns between
		folk.scene_take(who)
		for leg in [["stroll", 1.0, Vector2(0.8, -0.6)], ["back", 1.0, Vector2(-0.4, -0.8)], ["run", 2.2, Vector2(1.0, 0.7)], ["run_back", 2.2, Vector2(-0.5, -0.7)], ["short", 1.0, Vector2(-0.2, -0.5)]]:
			begin("%s_%s" % [leg[0], who], [who], who)
			folk.figures[who].pace = leg[1]
			folk.scene_walk(who, c + leg[2], me.pos)
			await arrive(who)
			folk.scene_pose(who, "stand", folk.figures[who].at, folk.figures[who].yaw, 0.3)
			await wait(0.4)
		folk.figures[who].pace = 1.0
		begin("release_" + who, [who], who)
		folk.scene_release(who)
		await arrive(who, 30.0)
	# both together, running to hug you
	me.pos = c + Vector2(0.4, -0.7)
	me.yaw = PI
	begin("hug_run", ["elenwe", "juniper"], "juniper")
	t.hug_greet(["elenwe", "juniper"])
	await wait(0.2)
	await until_free(t)
	for who in folk.figures:
		await arrive(who, 30.0)
	begin("", [], "")

func until_free(t) -> void:
	var waited := 0.0
	await wait(0.2)
	while t.busy and waited < 40.0:
		await wait(0.2)
		waited += 0.2

# ---------------------------------------------------------------- the Lantern Bath
func settle(who: String, limit := 20.0) -> void:
	var f: Dictionary = folk.figures[who]
	var t := 0.0
	await wait(0.3)
	while not f.move.is_empty() and t < limit:
		await wait(0.1)
		t += 0.1
	await wait(1.5)

func walk_bath() -> void:
	var b = room
	for spot in ["rim", "towel", "pouf", "mirror", "rimStand", "idle", "feet", "rimBack", "idle"]:
		for who in folk.figures:
			var table: Dictionary = folk.anim.spots["elenwe" if who == "elenwe" else "second"]
			if not table.has(spot):
				continue
			begin("%s_%s" % [spot, who], [who], who)
			folk.go(who, spot)
			await settle(who)
	# the wash, where the recording walks them about
	label = "wash"
	begin("wash_sit", ["elenwe", "second"], "elenwe")
	b.wash.enter()
	await washing()
	var steps: int = b.wash.data.steps.size() if b.wash is BathTake else b.wash.PRESSES.size()
	for i in steps:
		await wait(1.0)
		begin("wash_%d" % i, ["elenwe", "second"], "elenwe" if i % 2 == 0 else "second")
		b.wash.press()
		await washing()
	begin("wash_end", ["elenwe", "second"], "second")
	b.wash.leave()
	await wait(25.0)
	begin("", [], "")

func washing() -> void:
	var waited := 0.0
	await wait(0.5)
	while room.wash.busy and waited < 90.0:
		await wait(0.5)
		waited += 0.5

# ---------------------------------------------------------------- the verdict
func report() -> void:
	var totals := {}
	var problems := []
	for key in tally:
		var t: Dictionary = tally[key]
		var wash: bool = key.begins_with("wash")
		var sum: Dictionary = totals.get_or_add(t.who, {"dist": 0.0, "lifts": [0, 0], "slid": 0.0, "off": 0, "frames": 0, "bent": 0, "ghost": t.ghost})
		sum.bent += t.bent
		sum.dist += t.dist
		sum.slid += t.slid
		sum.off += t.off
		sum.frames += t.frames
		sum.lifts[0] += t.lifts[0]
		sum.lifts[1] += t.lifts[1]
		print("    %-26s walked %.2f m  lifts %s  slid %.2f  off-floor %d/%d  fastest root %.2f up %.2f ankle %.2f m/s  yaw %.1f  low %.3f high %.3f" % [key, t.dist, t.lifts, t.slid, t.off, t.frames, t.root, t.rise, t.ankle, t.yaw, t.low, t.high])
		# the recording places her itself, and may carry her from one place to another between presses
		if not wash and (t.root > 5.4 or t.rise > 3.6 or t.ankle > 9.0):
			problems.append(key + ": pops")
		if t.yaw > 30.0:
			problems.append(key + ": spins")
		if t.ghost or t.dist < 0.7:
			continue
		if t.lifts[0] < 1 or t.lifts[1] < 1:
			problems.append(key + ": a leg does not step")
		if t.slid > t.dist * 0.12:
			problems.append(key + ": feet slide")
		# a handful of frames cannot be judged as a share; such stretches still count in her totals below
		if t.frames >= 30 and t.off > t.frames * 0.08:
			problems.append(key + ": feet leave the floor or sink into it")
	for who in totals:
		var s: Dictionary = totals[who]
		if not s.ghost:
			ok("%s's ankle height reads true" % who, ankle_at[who] > 0.02 and ankle_at[who] < 0.17, "%.3f m" % ankle_at[who])
			ok("%s walks on her legs, not crouched" % who, s.bent < s.frames * 0.04, "%d of %d frames" % [s.bent, s.frames])
		ok("%s walked" % who, s.dist > 3.0, "%.1f m" % s.dist)
		if not s.ghost:
			ok("%s steps with both legs" % who, s.lifts[0] > 3 and s.lifts[1] > 3, s.lifts)
			ok("%s keeps her planted feet still" % who, s.slid < s.dist * 0.08, "%.2f m slid in %.1f m" % [s.slid, s.dist])
			ok("%s keeps a foot on the floor" % who, s.off < s.frames * 0.04, "%d of %d frames off" % [s.off, s.frames])
	ok("everyone was watched", totals.size() == folk.figures.size(), totals.keys())
	ok("no pops, spins or dead legs", problems.is_empty(), problems)
	print("photos: ", shots)
	print("WALK CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
