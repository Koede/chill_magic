extends "res://scripts/check_base.gd"
## Animations and pose sanity (FWI-81): spinning heads and limbs, broken poses and missing states, caught from the bones.
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --anim-test
## Elenwë and Juniper in the circle room, then both pairs of bath attendants (Wynn, then Maren) and your own bath body.
## Every bone is watched every frame the whole way through; each state is then asked for by name.

const BONES := ["J_Bip_C_Hips", "J_Bip_C_Spine", "J_Bip_C_Chest", "J_Bip_C_Neck", "J_Bip_C_Head", "J_Bip_L_UpperArm", "J_Bip_R_UpperArm",
	"J_Bip_L_LowerArm", "J_Bip_R_LowerArm", "J_Bip_L_UpperLeg", "J_Bip_R_UpperLeg", "J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg"]
const STEP := 0.5              # radians a bone may turn in one frame whatever its length
const RATE := 14.0             # radians a second it may turn over a longer frame
const FAR := 3.0               # metres, the furthest any bone is from the hips
const NECK := [0.03, 0.30]     # metres from the neck joint to the head joint
const FEET := [-0.3, 0.3]      # metres the lower ankle may be below or above what is underfoot, walking: wading, a bench or the coping is a step of up to half a metre, and she crosses it in a stride

var watched := []              # [name, skeleton]
var last := {}
var worst := {}                # "name/bone" -> [biggest turn over the limit, what was going on]
var doing := Callable()        # says what the one being watched is doing, for the note
var broken := {}               # "name: what" -> first value

func _process(dt: float) -> void:
	for w in watched:
		var sk: Skeleton3D = w[1]
		if not is_instance_valid(sk) or not sk.is_visible_in_tree():
			continue
		for n in BONES:
			var b := sk.find_bone(n)
			if b < 0:
				continue
			var q := sk.get_bone_pose_rotation(b)
			var id := "%s/%s" % [w[0], n]
			if not q.is_finite() or absf(q.length() - 1.0) > 0.02:
				broken[w[0] + ": a bone rotation that is no rotation"] = [n, q]
				continue
			if last.has(id):
				var turn: float = (last[id] as Quaternion).angle_to(q)
				turn = minf(turn, TAU - turn)
				if turn > maxf(STEP, RATE * dt):
					if turn > worst.get(id, [0.0])[0]:
						worst[id] = [turn, "in a frame of %.3f s" % dt, doing.call() if doing.is_valid() else ""]
			last[id] = q
		var hips := sk.find_bone("J_Bip_C_Hips")
		if hips < 0:
			continue
		var middle := sk.global_transform * sk.get_bone_global_pose(hips).origin
		for i in sk.get_bone_count():
			var p := sk.global_transform * sk.get_bone_global_pose(i).origin
			if not p.is_finite() or p.distance_to(middle) > FAR:
				broken[w[0] + ": a bone far from the hips"] = [sk.get_bone_name(i), p]
				break
		var neck := sk.find_bone("J_Bip_C_Neck")
		var head := sk.find_bone("J_Bip_C_Head")
		if neck >= 0 and head >= 0:
			var d := (sk.global_transform * sk.get_bone_global_pose(neck).origin).distance_to(sk.global_transform * sk.get_bone_global_pose(head).origin)
			if d < NECK[0] or d > NECK[1]:
				broken[w[0] + ": the head off the neck"] = d

# the bones since the last call, as one line each
func sound(what: String) -> void:
	ok("%s: no bone jumps or spins" % what, worst.is_empty(), worst)
	ok("%s: every bone stays where a body has it" % what, broken.is_empty(), broken)
	worst = {}
	broken = {}

func watch(name_: String, f) -> void:
	var sk: Skeleton3D = f
	watched.append([name_, sk])

func forward(f: Dictionary) -> Vector3:
	var sk: Skeleton3D = f.skel
	var v: Vector3 = sk.global_basis.orthonormalized() * (sk.get_bone_global_pose(f.bones["J_Bip_C_Head"]).basis.orthonormalized() * Vector3(0, 0, -1))
	return Vector3(v.x, 0, v.z).normalized()

func head_at(f: Dictionary) -> Vector3:
	return f.skel.global_transform * f.skel.get_bone_global_pose(f.bones["J_Bip_C_Head"]).origin

func shape(f: Dictionary, shape_: String) -> float:
	var out := 0.0
	for m: MeshInstance3D in f.faces:
		var i := m.find_blend_shape_by_name(shape_)
		if i >= 0:
			out = maxf(out, m.get_blend_shape_value(i))
	return out

# watch `secs` of game time; `each` gets the frame's length
func over(secs: float, each: Callable) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		each.call(dt)

# breathing, blinking, speaking and looking at you: the same for anyone built on room_folk.gd
func alive(who: String, folk, f: Dictionary, stand_at: Callable) -> void:
	var got := {"lo": 9.0, "hi": -9.0, "shut": 0.0, "mouth": 0.0, "nod_lo": 9.0, "nod_hi": -9.0}
	await over(9.0, func(_dt):
		# how far the chest is tipped from the pose under it: breathing is a nod of it, looking round only a turn
		var q: Quaternion = f.skel.get_bone_pose_rotation(f.bones["J_Bip_C_Chest"])
		var a: float = (q * (f.base["J_Bip_C_Chest"] as Quaternion).inverse()).get_euler().x
		got.lo = minf(got.lo, a)
		got.hi = maxf(got.hi, a)
		got.shut = maxf(got.shut, shape(f, "Fcl_EYE_Close")))
	ok("%s breathes" % who, got.hi - got.lo > 0.012, got.hi - got.lo)
	ok("%s blinks" % who, got.shut > 0.6, got.shut)
	folk.talk(f.id)
	await over(2.5, func(_dt):
		got.mouth = maxf(got.mouth, shape(f, "Fcl_MTH_A"))
		var y: float = (f.skel.global_basis.orthonormalized() * (f.skel.get_bone_global_pose(f.bones["J_Bip_C_Head"]).basis.orthonormalized() * Vector3(0, 0, -1))).y
		got.nod_lo = minf(got.nod_lo, y)
		got.nod_hi = maxf(got.nod_hi, y))
	ok("%s nods and moves her mouth as she speaks" % who, got.mouth > 0.15 and got.nod_hi - got.nod_lo > 0.02, [got.mouth, got.nod_hi - got.nod_lo])
	await wait(4.0)
	# looking at you: stand to one side of the way her body faces, then to the other, and her head goes across with you
	var seen := []      # [where your eye really is, which way her head points], each as a turn from her body's front
	for side in [-1.0, 1.0]:
		var front: Vector3 = f.skel.global_basis.orthonormalized() * (f.facing as Vector3)
		front = Vector3(front.x, 0, front.z).normalized()
		stand_at.call(head_at(f) + front.rotated(Vector3.UP, side * deg_to_rad(45)) * 1.4)
		f.fidget = ""
		f.next = 999.0
		await wait(2.5)
		var to: Vector3 = get_viewport().get_camera_3d().global_position - head_at(f)
		var head := forward(f)
		seen.append([clampf(front.signed_angle_to(Vector3(to.x, 0, to.z).normalized(), Vector3.UP), -folk.MAX_YAW, folk.MAX_YAW), front.signed_angle_to(head, Vector3.UP)])
	var asked: float = seen[1][0] - seen[0][0]
	var turned: float = seen[1][1] - seen[0][1]
	ok("%s turns her head after you from one side to the other, within 4.5 m" % who, absf(asked) > 0.3 and turned / asked > 0.5 and turned / asked < 1.5,
		"you went %.2f rad round her front, her head %.2f" % [asked, turned])
	f.next = 6.0

func walked(got: Dictionary) -> String:
	return "lower ankle %.2f (at %s) to %.2f m (at %s) above what is under it; %d of %d frames outside %s" % [got.lo, got.lo_at, got.hi, got.hi_at, got.out, got.n, FEET]

# the lower ankle against the floor while she walks
func feet(f: Dictionary, under: Callable, got: Dictionary) -> void:
	var sk: Skeleton3D = f.skel
	var low := 1e9
	for side in ["L", "R"]:
		var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("J_Bip_%s_Foot" % side)).origin
		# at a step of the tub (a bench to its foot well) one foot is on each level: it may be on the one under her middle
		var here: float = p.y - float(under.call(Vector2(p.x, p.z)))
		var mid: float = p.y - float(under.call(Vector2(sk.global_position.x, sk.global_position.z)))
		low = minf(low, here if absf(here) < absf(mid) else mid)
	var at := Vector2(sk.global_position.x, sk.global_position.z)
	if low < got.lo:
		got.lo = low
		got.lo_at = at
	if low > got.hi:
		got.hi = low
		got.hi_at = at
	if low < FEET[0] or low > FEET[1]:
		got.out += 1
	got.n += 1

func _ready() -> void:
	if not ResourceLoader.exists("res://model/Elenwe.glb") or not ResourceLoader.exists("res://model/Juniper.glb"):
		skip("animations", "model/Elenwe.glb or model/Juniper.glb is not there (scripts/godot/export_folk.mjs)")
		done("ANIM")
		return
	Engine.set_meta("greeted", true)
	await _circle()
	for second in ["wynn", "maren"]:
		await _bath(second)
	skip("a wave", "FWI-56: the web greeting's wave is a run up and a hug in Godot (checked by --featuretest --feature=greet)")
	done("ANIM")

func go_to(path: String) -> Node:
	watched = []
	last = {}
	get_tree().change_scene_to_file(path)
	await wait(2.5)
	return get_tree().current_scene

func _circle() -> void:
	var room := await go_to("res://main.tscn")
	var me = room.player
	var folk = room.folk
	for who in ["elenwe", "juniper"]:
		ok("%s is a live figure in the circle room" % who, folk.figures.has(who))
	for who in folk.figures:
		watch(who, folk.figures[who].skel)
	var stand_at := func(p: Vector3):
		me.pos = Vector2(p.x, p.z)
		me.floor_y = me.floor_at(me.pos)
	me.pos = Vector2(1.36, 1.2)
	await wait(2.0)
	for who in folk.figures:
		var f: Dictionary = folk.figures[who]
		doing = func(): return "%s %s pose=%s wait=%.2f up=%.2f" % [f.mode, "walking" if not f.path.is_empty() else "still", f.get("pose_name", ""), f.wait, f.up]
		ok("%s starts at home, sitting" % who, f.mode == "home", f.mode)
		await alive(who, folk, f, stand_at)
		sound("%s, sitting at home" % who)
		# stand and walk: she gets up and comes to you
		me.pos = me.collide(Vector2(1.36, 0.4))
		me.floor_y = me.floor_at(me.pos)
		await wait(0.5)
		var got := {"lo": 1e9, "hi": -1e9, "n": 0, "out": 0, "lo_at": Vector2(), "hi_at": Vector2(), "walked": 0.0, "was": Vector2(f.node.global_position.x, f.node.global_position.z)}
		room.together.come(who, 0.9)
		await over(16.0, func(_dt):
			var at := Vector2(f.node.global_position.x, f.node.global_position.z)
			if f.mode == "scene_walk" and not f.path.is_empty() and f.wait <= 0.0 and f.walker.weight > 0.9:
				got.walked += at.distance_to(got.was)
				feet(f, func(p): return me.floor_at(p), got)
			got.was = at)
		ok("%s stands up and walks to you" % who, got.walked > 0.3 and f.pose_name == "stand", [got.walked, f.mode, f.pose_name])
		ok("%s keeps her feet on the floor as she walks" % who, got.n > 5 and got.lo > FEET[0] and got.hi < FEET[1], walked(got))
		var at: Vector2 = f.at
		folk.scene_pose(who, "floor", at, f.yaw, 0.8)
		await wait(1.5)
		ok("%s kneels where she is" % who, f.pose_name == "floor" and head_at(f).y - me.floor_at(at) < 1.25, head_at(f).y - me.floor_at(at))
		# and sits back down where she was
		me.pos = me.collide(Vector2(1.36, -0.4))
		folk.scene_release(who)
		var left := {"s": 0.0}
		await over(1.0, func(_dt): pass)
		while f.mode != "home" and left.s < 40.0:
			await over(0.5, func(_dt): pass)
			left.s += 0.5
		await wait(2.0)
		var out := 0.0
		for n in ["J_Bip_L_UpperLeg", "J_Bip_R_UpperLeg", "J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg"]:
			var i: int = f.skel.find_bone(n)
			out = maxf(out, f.skel.get_bone_pose_rotation(i).angle_to(f.home_pose[i]))
		ok("%s goes home and sits back as she was" % who, f.mode == "home" and out < 0.25, [f.mode, out])
		sound("%s, up, walking, kneeling and back" % who)

func _bath(second: String) -> void:
	var args := PackedStringArray(OS.get_cmdline_user_args())
	args.append("--second=" + second)
	get_tree().root.set_meta("args", args)
	var bath := await go_to("res://scenes/bath.tscn")
	var actors = bath.actors
	var names := {"elenwe": "elenwe", "second": second}
	for who in names:
		ok("%s is a live figure in the bath with %s" % [names[who], second], actors.folk_ids.has(who))
	for who in actors.folk_ids:
		watch(names[who], actors.folk_ids[who].skel)
	if bath.body != null and bath.body.skel != null:
		watch("your bath body", bath.body.skel)
	var stand_at := func(p: Vector3): bath.pos = Vector2(p.x, p.z)
	for who in actors.folk_ids:
		if who == "elenwe" and second == "maren":
			continue
		var f: Dictionary = actors.folk_ids[who]
		var label: String = names[who]
		bath.pos = Vector2(bath.data.spawn[0], bath.data.spawn[2])
		await wait(1.0)
		await alive(label, actors, f, stand_at)
		sound("%s, idle in the bath" % label)
		bath.pos = Vector2(bath.data.spawn[0], bath.data.spawn[2])
		doing = func(): return "pose=%s blend=%.2f wait=%.2f moves=%d" % [f.pose, f.blend, f.wait, f.move.size()]
		var table: Dictionary = actors.anim.spots["elenwe" if who == "elenwe" else "second"]
		var poses := {}
		var got := {"lo": 1e9, "hi": -1e9, "n": 0, "out": 0, "lo_at": Vector2(), "hi_at": Vector2()}
		for spot in table:
			actors.go(who, spot)
			var spent := {"s": 0.0}
			while spent.s < 30.0 and (not f.move.is_empty() or f.blend < 1.0 or spent.s < 1.0):
				await over(0.25, func(_dt):
					if not f.move.is_empty() and f.wait <= 0.0 and not f.ghost and f.walker.weight > 0.9:
						feet(f, func(p): return actors._ground(p), got))
				spent.s += 0.25
			poses[table[spot].pose] = true
			ok("%s gets to her spot \"%s\" and takes its pose (%s)" % [label, spot, table[spot].pose], f.move.is_empty() and f.pose == table[spot].pose, [f.pose, f.move.size()])
		ok("%s has been standing, sitting and kneeling" % label, poses.size() >= 3, poses.keys())
		if f.ghost:
			skip("%s's feet walking" % label, "she floats (as in the web bath)")
		else:
			ok("%s keeps her feet on the floor as she walks the bath" % label, got.n > 5 and got.lo > FEET[0] and got.hi < FEET[1], walked(got))
		sound("%s, going round her spots" % label)
	get_tree().root.remove_meta("args")
