extends Node
## Watches every companion bone, every frame, while it plays every companion animation, and fails on spinning:
##   godot --headless --fixed-fps 60 --path . -- --spintest
##   godot --headless --fixed-fps 60 --path . res://scenes/bath.tscn -- --spintest [--second=maren]
## Three things count: a bone turning faster than JUMP in one frame, a bone further than its REACH from every pose
## anyone ever drew for it (rotation piling up frame on frame), and a whole figure whirling on the spot.

const JUMP := 20.0              # radians a second, for one bone
const WHIRL := 30.0             # radians a second, for a whole figure
# [bone name pattern, how far in radians it may stand from the nearest drawn pose]
const REACH := [["FaceEye", 0.6], ["Skirt", 2.4], ["(Upper|Lower)Leg", 2.0]   # halfway between a kneel and a float is a long way from both
	, ["HairJoint|J_Sec", 1.2], ["Shoulder|Arm|Hand|Thumb|Index|Middle|Ring|Little", 3.0], ["Head|Neck", 1.6], [".", 1.5]]

var room                        # the circle room, or the bath
var folk                        # circle_walk.gd or bath_folk.gd
var t                           # together.gd
var bad := 0
var label := "start"
var queue := []
var seen := {}                  # who -> {"q": [], "basis": Basis}
var refs := {}                  # who -> bone -> [Quaternion]
var limits := {}                # who -> [float]
var jumps := {}                 # "label who bone" -> worst speed
var drifts := {}
var whirls := {}
var frames := 0
var answered := 0.0
var watching := false

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	process_priority = 1000      # look after everyone else has posed them
	room = get_parent()
	await wait(1.0)
	if "together" in room:
		await circle()
	else:
		await bath()
	report()

# ---------------------------------------------------------------- measuring
func add_ref(who: String, bone: int, q: Quaternion) -> void:
	var list: Array = refs[who].get_or_add(bone, [])
	for r in list:
		if absf(r.dot(q)) > 0.999:
			return
	list.append(q)

func prepare() -> void:
	for who in folk.figures:
		var f: Dictionary = folk.figures[who]
		var skel: Skeleton3D = f.skel
		refs[who] = {}
		var lim := []
		for i in skel.get_bone_count():
			add_ref(who, i, skel.get_bone_rest(i).basis.get_rotation_quaternion())
			for r in REACH:
				if RegEx.create_from_string(r[0]).search(skel.get_bone_name(i)) != null:
					lim.append(r[1])
					break
		limits[who] = lim

func _process(dt: float) -> void:
	if t != null and watching:
		_answer(dt)
	if not watching or dt <= 0.0:
		return
	frames += 1
	var curtain: bool = t != null and t.dim > 0.7      # a change of place behind the curtain is not seen
	for who in folk.figures:
		var f: Dictionary = folk.figures[who]
		var skel: Skeleton3D = f.skel
		var now := []
		now.resize(skel.get_bone_count())
		for i in now.size():
			now[i] = skel.get_bone_pose_rotation(i).normalized()
		var basis: Basis = f.node.global_basis.orthonormalized()
		if seen.has(who) and not curtain:
			var was: Array = seen[who].q
			for i in now.size():
				var turned := 2.0 * acos(minf(1.0, absf(now[i].dot(was[i]))))
				if turned / dt > JUMP and turned > 0.2:
					_worst(jumps, who, skel, i, turned / dt)
			var whole := (basis.get_rotation_quaternion()).angle_to(seen[who].basis.get_rotation_quaternion())
			whole = minf(whole, TAU - whole)
			if whole / dt > WHIRL and whole > 0.2:
				var key := "%s %s" % [label, who]
				whirls[key] = maxf(whirls.get(key, 0.0), whole / dt)
		if not curtain:
			for i in now.size():
				var near := 10.0
				for r in refs[who][i]:
					near = minf(near, 2.0 * acos(minf(1.0, absf(now[i].dot(r)))))
					if near <= limits[who][i]:
						break
				if near > limits[who][i]:
					_worst(drifts, who, skel, i, near)
		seen[who] = {"q": now, "basis": basis}

func _worst(table: Dictionary, who: String, skel: Skeleton3D, i: int, v: float) -> void:
	var key := "%s %s %s" % [label, who, skel.get_bone_name(i)]
	table[key] = maxf(table.get(key, 0.0), v)

func report() -> void:
	watching = false
	ok("frames were measured", frames > 600, frames)
	for pair in [["no bone turns faster than %.0f rad/s" % JUMP, jumps], ["no bone winds away from every drawn pose", drifts], ["no figure whirls round", whirls]]:
		var table: Dictionary = pair[1]
		ok(pair[0], table.is_empty(), "%d" % table.size())
		var keys := table.keys()
		keys.sort_custom(func(a, b): return table[a] > table[b])
		# the worst of each moment, so one bad one does not hide the rest
		var per := {}
		for k in keys:
			var m: String = k.get_slice(" ", 0) + " " + k.get_slice(" ", 1)
			per[m] = per.get(m, 0) + 1
			if per[m] <= 3:
				print("    %s  %.2f" % [k, table[k]])
	print("SPIN CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

# ---------------------------------------------------------------- the circle room
func _answer(dt: float) -> void:
	answered -= dt
	if answered > 0.0:
		return
	if t.menu_open:
		answered = 0.4
		while not queue.is_empty():
			var want = queue.pop_front()
			for item in t.menu_items:
				if str(item[1]) == str(want) or item[0].text.contains(str(want)):
					t.chosen.emit(item[1])
					return
		var values: Array = t.menu_items.map(func(i): return str(i[1]))
		t.chosen.emit("stop" if values.has("again") else t.menu_items[0][1])
	elif t.entry.visible:
		answered = 0.4
		t.chosen.emit(queue.pop_front() if not queue.is_empty() else "")

func stand() -> void:
	var me = room.player
	me.pos = Vector2(room.data.centre[0], room.data.centre[2]) + Vector2(0.2, -0.1)
	me.yaw = PI * 0.9
	me.pitch = -0.15

func at_home(limit := 25.0) -> void:
	var waited := 0.0
	while waited < limit and folk.figures.values().any(func(f): return f.mode != "home"):
		await wait(0.5)
		waited += 0.5
	await wait(0.5)

# one moment inside the busy flag, as the menu would run it
func moment(name_: String, what: Callable, own := false, limit := 150.0) -> void:
	label = name_
	var done := {"yes": false}
	var run := func():
		if not own:
			t._begin()
		await what.call()
		if not own:
			for n in ["elenwe", "juniper"]:
				if folk.figures[n].mode.begins_with("scene"):
					folk.scene_release(n)
			t._end()
		done.yes = true
	run.call()
	var clock := 0.0
	while not done.yes and clock < limit:
		await wait(0.25)
		clock += 0.25
	if not done.yes:
		ok(name_ + " finishes", false)
	await wait(0.5)

func circle() -> void:
	folk = room.folk
	t = room.together
	t.memory = {"elenwe": {"love": 0, "kisses": 0}, "juniper": {"love": 0, "kisses": 0}, "nights": 0, "flags": {}, "facts": [], "visits": 0, "last": 0.0, "days": 0, "streak": 0, "day": "", "remember": true}
	prepare()
	for who in folk.figures:
		var f: Dictionary = folk.figures[who]
		for i in f.home_pose:
			add_ref(who, i, f.home_pose[i])
			add_ref(who, i, f.stand_pose[i])
		for p in f.pose_data:
			var named: Dictionary = folk._named_pose(f, f.pose_data[p].bones)
			for i in named:
				add_ref(who, i, named[i])
		f.stroll = 1e9
	stand()
	watching = true
	# idle, and every fidget
	label = "idle"
	await wait(8.0)
	for who in folk.figures:
		for kind in folk.FIDGET_SECS:
			label = "fidget_" + kind
			var f: Dictionary = folk.figures[who]
			f.talk = 0.0
			f.fidget = kind
			f.fidget_t = 0.0
			f.fidget_dir = 1.0
			await wait(folk.FIDGET_SECS[kind] + 0.2)
	label = "talk"
	for who in folk.figures:
		folk.talk(who)
	await wait(6.0)
	# a stroll, asked over, sent home, and the greeting gesture
	label = "stroll"
	for who in folk.figures:
		folk.figures[who].stroll = 0.0
	await wait(1.0)
	for who in folk.figures:
		folk.figures[who].stroll = 1e9
	await at_home(40.0)
	for who in folk.figures:
		stand()
		label = "call_over"
		folk.call_over(who)
		await wait(18.0)
		label = "go_home"
		folk.go_home(who)
		await at_home()
	label = "key_g"
	stand()
	await moment("key_g", t.hug_greet.bind(["elenwe", "juniper"]), true)
	await at_home()
	stand()
	await moment("greet_first", t.greet, true)
	await at_home()
	t.memory.last = Time.get_unix_time_from_system() - 2.0 * 86400.0
	stand()
	await moment("greet_back", t.greet, true)
	await at_home()
	for who in ["elenwe", "juniper"]:
		for what in ["chat", "flirt", "hug", "kiss", "pat", "dance"]:
			stand()
			await moment(what + "_" + who, t.call.bind(what, who))
			await at_home()
	# asked to stay close, then led about
	label = "follow"
	stand()
	queue = ["follow", "bye"]
	await moment("follow", t.talk_to.bind("juniper"), true)
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	for p in [Vector2(-0.9, -0.4), Vector2(0.8, 0.6), Vector2(0.2, -0.9)]:
		room.player.pos = c + p
		await wait(4.0)
	t.follow.juniper = false
	folk.scene_release("juniper")
	await at_home()
	stand()
	await moment("tea", t.tea_fortune)
	await at_home()
	stand()
	await moment("stars", t.stargaze)
	await at_home()
	stand()
	await moment("hairpin", t.give_hairpin)
	await at_home()
	t.violet = true
	stand()
	await moment("violet", t.give_violet)
	await at_home()
	stand()
	t.bottle_next = "elenwe"
	queue = ["Spin the bottle", "cheek", "again", "Take the dare"]
	await moment("bottle", t.spin_bottle)
	await at_home()
	for d in t.DARES:
		for who in ["elenwe", "juniper"]:
			t.at_table = {}
			await moment("dare_%s_%s" % [d.id, who], func():
				if not room.parts.tea.on:
					room.flip("tea")
				folk.scene_take("elenwe")
				folk.scene_take("juniper")
				await t.scoot("elenwe", "own")
				await t.scoot("juniper", "own")
				await t.run_dare(d.id, who))
	for n in t.YOURS:
		t.at_table = {}
		await moment("yours_%d" % n, func():
			folk.scene_take("elenwe")
			folk.scene_take("juniper")
			await t.scoot("elenwe", "own")
			await t.scoot("juniper", "own")
			await t.your_dare(n))
	await at_home()
	# the bed
	stand()
	await moment("bed_in", t.get_into_bed, true)
	label = "bed_idle"
	await wait(6.0)
	for choice in ["ke", "kj", "chest", "tummy", "rest", "tuck", "story", "sleep"]:
		queue = [choice, "tale", "a"] if choice == "story" else [choice, 0]      # the bedtime shelf, then one of Elenwë's own tales
		await moment("bed_" + choice, t.bed_menu, true)
	queue = ["up"]
	await moment("bed_up", t.bed_menu, true)
	await at_home()
	label = "after"
	await wait(5.0)

# ---------------------------------------------------------------- the Lantern Bath
func bath() -> void:
	var b = room
	folk = b.actors
	prepare()
	for who in folk.figures:
		var f: Dictionary = folk.figures[who]
		for p in f.poses:
			for i in f.poses[p]:
				add_ref(who, i, f.poses[p][i])
	if b.wash is BathTake:
		var take = b.wash
		for name_ in take.IDS:
			var who: String = take.IDS[name_]
			if not folk.figures.has(who):
				continue
			var skel: Skeleton3D = folk.figures[who].skel
			var ids: Array = take.data.bones[name_].map(func(n): return skel.find_bone(n))
			for k in take.data.takes:
				var rec: Dictionary = take.data.takes[k]
				for b_ in rec.pack[name_].still:
					add_ref(who, ids[int(b_)], take._quat(rec.pack[name_].still[b_]))
				var moving: Array = rec.pack[name_].moving
				for n in rec.frames.size():
					for m in moving.size():
						add_ref(who, ids[int(moving[m])], take._quat(rec.frames[n].figs[name_].q[m]))
	watching = true
	label = "idle"
	await wait(10.0)
	for spot in folk.anim.spots.elenwe:
		label = "spot_" + spot
		folk.go("elenwe", spot)
		folk.go("second", spot)
		await wait(7.0)
	folk.go("elenwe", "idle")
	folk.go("second", "idle")
	await wait(7.0)
	# the whole wash, waiting a while between presses, then up from it
	label = "wash_sit"
	b.wash.enter()
	await until_free()
	for i in b.wash.PRESSES.size() if not b.wash is BathTake else b.wash.data.steps.size():
		label = "wash_wait_%d" % i
		await wait(12.0)
		label = "wash_%d" % i
		b.wash.press()
		await until_free()
	label = "wash_wait_end"
	await wait(15.0)
	label = "wash_finish"
	b.wash.leave()
	await wait(30.0)
	# and stood up early
	label = "wash_again"
	b.wash.enter()
	await until_free()
	b.wash.leave()
	await wait(30.0)
	label = "after"
	await wait(5.0)

func until_free() -> void:
	var waited := 0.0
	await wait(0.5)
	while room.wash.busy and waited < 90.0:
		await wait(0.5)
		waited += 0.5
