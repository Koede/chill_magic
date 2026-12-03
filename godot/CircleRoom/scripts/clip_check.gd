extends Node
## Nothing may pass through anything else (measured by scripts/clip_meter.gd).
##   python scripts/godot/grid_run.py --path <...>/godot/CircleRoom -- --cliptest --clip=<section>[:<only this>]
## Sections (SECTIONS below), separated by commas; none means all. Pictures and shots/clip/<section>.md.

const SECTIONS := ["home", "walk", "hug", "kiss", "pat", "dance", "greet", "tea", "stars", "read", "bottle", "bed", "seats", "camera", "parts"]
const PARTS := ["desk", "tea", "lamps", "sky", "shut", "ladder"]

# what is allowed of each kind of hit, in metres, and how many may break it: none (see _judge)
const LIMITS := {"her": 0.035, "camera": 0.0}

var room
var t
var folk
var m
var section := ""
var only := ""
var answered := 0.0
var answers := []             # ids to choose first, in order
var bad := 0

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func arg(name_: String) -> String:
	for a in Slot.args(self):
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return ""

func _ready() -> void:
	room = get_parent()
	seed(int(arg("--seed=")) if arg("--seed=") != "" else 11)
	await wait(1.0)
	t = room.together
	folk = room.folk
	t.quick = 1.6
	t.memory = {"elenwe": {"love": 80, "kisses": 1}, "juniper": {"love": 80, "kisses": 1}, "nights": 0, "flags": {"bottle": 1}, "facts": [], "visits": 1, "last": Time.get_unix_time_from_system(), "days": 1, "streak": 1, "day": "", "remember": true}
	DirAccess.make_dir_recursive_absolute("res://shots/clip")
	m = load("res://scripts/clip_meter.gd").new()
	add_child(m)
	m.setup(room)
	await wait(0.5)
	var wanted := arg("--clip=")
	for s in (SECTIONS if wanted == "" else Array(wanted.split(","))):
		var p: PackedStringArray = str(s).split(":")
		section = p[0]
		only = p[1] if p.size() > 1 else ""
		m.section = section
		m.tag = section if only == "" else section + "_" + only
		m.hits = {}
		m.moment = section
		m.looks = 0
		await call("do_" + section)
		m.watch_folk = false
		m.watch_camera = false
		m.report(m.tag)
		_judge()
		await _settle()
	print("CLIP CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

# what must be so: they never pass through each other, and nothing comes through your eyes
func _judge() -> void:
	for kind in ["her", "camera"]:
		var worst := ""
		var deep := 0.0
		for k in m.hits:
			var h: Dictionary = m.hits[k]
			var mine: bool = (" | camera | " in k) if kind == "camera" else (" | her:" in k and not " | camera | " in k)
			if mine and h.deep > deep:
				deep = h.deep
				worst = k
		var good: bool = deep <= LIMITS[kind]
		var what: String = "%s: %s" % [section, "nothing comes nearer than your eyes' own glass" if kind == "camera" else "they never pass through each other"]
		print(("PASS " if good else "FAIL ") + what + "  %.1f cm %s" % [deep * 100.0, worst])
		Slot.result(self, what, good)
		if not good:
			bad += 1

func _process(dt: float) -> void:
	if t == null:
		return
	answered -= dt
	if answered <= 0.0 and (t.menu_open or t.entry.visible):
		answered = 0.4
		if t.entry.visible:
			t.chosen.emit("")
			return
		var ids: Array = t.menu_items.map(func(i): return i[1])
		var v = ids[0]
		if not answers.is_empty() and ids.has(answers[0]):
			v = answers.pop_front()
		else:
			for i in ids:
				if str(i) in ["bye", "stop", "b"]:
					v = i
		t.chosen.emit(v)

func _watch(every: int, eyes := true) -> void:
	m.watch_folk = true
	m.watch_camera = eyes
	m.watch_skip = every

func _settle() -> void:
	if t.in_bed:
		await t.get_up()
	var left := 30.0
	while left > 0.0 and (t.busy or folk.figures.values().any(func(f): return f.mode != "home")):
		for who in folk.figures:
			if not t.busy and folk.figures[who].mode in ["with_you", "looking"]:
				folk.go_home(who)
		await wait(0.5)
		left -= 0.5

func face(who: String, away := 1.3) -> void:
	var at: Vector3 = room.person_pos(who)
	var p := Vector2(at.x, at.z)
	place(p + (centre() - p).normalized() * away, p)
	room.player.pitch = -0.25

func centre() -> Vector2:
	return Vector2(room.data.centre[0], room.data.centre[2])

func place(p: Vector2, look: Vector2) -> void:
	var me = room.player
	me.pos = me.collide(p)
	me.floor_y = me.floor_at(me.pos)
	var to: Vector2 = look - me.pos
	me.yaw = atan2(-to.x, -to.y)

func whom() -> Array:
	return [only] if only in ["elenwe", "juniper"] else ["elenwe", "juniper"]

func play(name_: String, what: Callable, own := false, limit := 150.0) -> void:
	m.moment = name_
	var done := {"yes": false}
	var run := func():
		if not own:
			t._begin()
		await what.call()
		if not own:
			for g in ["elenwe", "juniper"]:
				if folk.figures[g].mode.begins_with("scene") and not t.in_bed:
					folk.scene_release(g)
			t._end()
		done.yes = true
	run.call()
	var clock := 0.0
	while not done.yes and clock < limit:
		await wait(0.25)
		clock += 0.25
	if not done.yes:
		print("FAIL clip check: %s did not end in %d s" % [name_, limit])
		bad += 1

func _home() -> void:
	m.moment += ", going home"
	var left := 25.0
	while left > 0.0 and folk.figures.values().any(func(f): return f.mode != "home"):
		await wait(0.5)
		left -= 0.5

func press(k: Key, secs: float) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Slot.send(self, e)
		if down:
			await wait(secs)

func do_home() -> void:
	_watch(6)
	for k in ["", "desk", "tea"]:
		m.moment = "home" if k == "" else "home, %s folded" % k
		if k != "":
			room.flip(k)
			await wait(3.2)
		await wait(2.0)
		for who in whom():
			await m.around("home" + k, who)
		if k != "":
			room.flip(k)
			await wait(3.2)

# called from all over the room and sent home again, both at once, strolling, and you walking at her
func do_walk() -> void:
	_watch(4)
	var c := centre()
	for spot in [Vector2(0.9, 0.3), Vector2(-0.4, 1.3), Vector2(0.6, -1.1), Vector2(-1.0, -0.9), Vector2(1.5, 1.0), Vector2(2.6, 1.8)]:
		for who in whom():
			place(c + spot, c)
			m.moment = "walk over to %s" % spot
			folk.call_over(who)
			for i in 40:
				await wait(0.2)
				if folk.figures[who].mode == "with_you" and not t.busy:
					break
			await wait(0.5)
			m.moment = "walk home from %s" % spot
			folk.go_home(who)
			var left := 15.0
			while folk.figures[who].mode != "home" and left > 0.0:
				await wait(0.2)
				left -= 0.2
	m.moment = "both called, then both sent home"
	place(c, c + Vector2(0, -1))
	folk.call_over("elenwe")
	await wait(0.3)
	folk.call_over("juniper")
	await wait(10.0)
	for who in folk.figures:
		folk.go_home(who)
	await wait(9.0)
	for i in 4:
		m.moment = "both strolling"
		for who in folk.figures:
			folk.figures[who].stroll = 0.0
		await wait(16.0)
	for who in whom():
		m.moment = "you walk into her"
		place(c, c + Vector2(0, -1))
		folk.call_over(who)
		var left := 14.0
		while left > 0.0 and (t.busy or folk.figures[who].mode != "with_you"):
			await wait(0.2)
			left -= 0.2
		for i in 3:
			var to: Vector2 = folk.figures[who].at - room.player.pos
			room.player.yaw = atan2(-to.x, -to.y)
			await press(KEY_W, 1.1)
		# and you stand in her way as she goes
		m.moment = "you stand in her way"
		folk.go_home(who)
		await wait(0.4)
		var f: Dictionary = folk.figures[who]
		if not f.path.is_empty():
			place(f.path[mini(f.path.size() - 1, 4)], f.at)
		left = 20.0
		while f.mode != "home" and left > 0.0:
			await wait(0.5)
			left -= 0.5
		if f.mode != "home":
			place(c + Vector2(-1.0, -0.9), c)
			await wait(8.0)

func _each(what: String) -> void:
	_watch(3)
	for who in whom():
		for away in [1.3, 0.7]:
			face(who, away)
			await wait(0.5)
			await play("%s %s from %.1f" % [what, who, away], func(): await t.call(what, who))
			await _home()

func do_hug() -> void:
	await _each("hug")

func do_kiss() -> void:
	await _each("kiss")

func do_pat() -> void:
	await _each("pat")

func do_dance() -> void:
	await _each("dance")

func do_greet() -> void:
	_watch(3)
	var c := centre()
	await play("greeting at the door", func(): await t.greet(), true)
	await _home()
	for spot in [Vector2(0.9, 0.3), Vector2(-0.4, 1.3), Vector2(0.3, -0.5), Vector2(-1.0, -0.9), Vector2(1.6, 0.9), Vector2(2.6, 1.8)]:
		place(c + spot, c)
		await wait(0.3)
		await play("G hug at %s" % spot, func(): await t.hug_greet(["elenwe", "juniper"]), true)
		await _home()

func do_tea() -> void:
	_watch(3)
	face("juniper")
	await play("tea leaves", func(): await t.tea_fortune())
	await _home()
	face("elenwe")
	await play("her reading", func(): await t.elenwe_reading())
	await _home()

func do_stars() -> void:
	_watch(4)
	for turn in [0.0, 2.1, 4.2]:
		room.player.yaw = turn
		await play("stars facing %.1f" % turn, func(): await t.stargaze())
		await _home()
	if room.parts.sky.on:
		room.flip("sky")

func do_read() -> void:
	_watch(4)
	face("elenwe")
	await play("reading aloud", func(): await t.read_aloud())
	await _home()
	for who in whom():
		face(who)
		await play("a story", func(): await t.tell_story(who))
		await _home()
	for w in [["elenwe", "give_hairpin"], ["juniper", "give_violet"]]:
		t.violet = true
		face(w[0])
		await play(w[1], func(): await t.call(w[1]))
		await _home()

func do_bottle() -> void:
	_watch(4)
	place(centre() + Vector2(0.9, 0.3), centre())
	await play("bottle", func(): await t.spin_bottle(), false, 400.0)
	await play("the dares", func(): await _dares(), false, 900.0)
	await _home()

# the game as it is set up, and every dare (bottle:look only photographs them seated; bottle:<id> plays one dare)
func _dares() -> void:
	t.at_table = {}
	for g in ["elenwe", "juniper"]:
		folk.scene_take(g)
	room.player.pos = Vector2(t.my_seat().x, t.my_seat().z)
	t.own_body.sit(room.player.pos, atan2(-(t.TABLE.x - room.player.pos.x), -(t.TABLE.z - room.player.pos.y)), 0.0)
	t.cam_table(func(): return t.TABLE, 1.5)
	t.scoot("elenwe", "own")
	await t.scoot("juniper", "own")
	await t.stage.make_room()
	m.moment = "seated at the table"
	for g in ["elenwe", "juniper"]:
		await m.around("own", g)
	for g in ["elenwe", "juniper"]:
		for where in ["beside", "close"]:
			m.moment = "seated %s, %s" % [where, g]
			await t.scoot(g, where)
			await m.around(where, g)
		await _back()
	for g in ["elenwe", "juniper"]:
		if only == "look":
			break
		for d in t.DARES.map(func(x): return x.id) + t.pack_list.keys():
			if only == "" or only == d:
				m.moment = "dare %s by %s" % [d, g]
				await t.run_dare(d, g)
				await _back()
	if only == "":
		for i in t.your_count():
			m.moment = "your dare %d" % i
			await t.your_dare(i)
			await _back()
	m.moment = "bottle put away"
	await t.stage.put_back()
	t.own_body.leave()
	room.player.pos = room.player.collide(room.player.pos)

func _back() -> void:
	for n in ["elenwe", "juniper"]:
		folk.figures[n].hands = null
		folk.figures[n].tilt_to = 0.0
		folk.figures[n].nod_to = 0.0
		await t.scoot(n, "own")
	t.held_until = {}
	t.held_hands = {}

func do_bed() -> void:
	_watch(5)
	await play("getting in", func(): await t.get_into_bed(), true)
	for mode in ["chest", "tummy", "rest"]:
		m.moment = "bed, " + mode
		for who in folk.figures:
			folk.figures[who].caress = mode
		await wait(5.0)
		for who in whom():
			await m.around("bed_" + mode, who)
		await m.snap("bed_%s_above" % mode, Vector3(-1.5, 2.1, 1.2), Vector3(-2.2, 0.8, 1.2))
	for who in whom():
		await play("bed kiss " + who, func(): await t.bed_kiss_from(who, false), true)
		await wait(1.0)
	m.moment = "bed, looking about"
	t.cam.erase("look")
	for y in [-2.9, -2.2, -1.57, -0.9, -0.2]:
		for p in [-1.3, -0.6, 0.0, 0.8, 1.35]:
			room.player.yaw = y
			room.player.pitch = p
			await wait(0.2)
	answers = [0]
	await play("tucking in", func(): await t.tuck_in(), true)
	answers = ["a"]
	await play("reading in bed", func(): await t.read_aloud(), true)
	await play("sleep", func(): await t.sleep(), true)
	await play("getting up", func(): await t.get_up(), true)

# every seat: sitting down, looking every way, getting up
func do_seats() -> void:
	_watch(2)
	var h = room.player.hands
	h.cozy.bench.on = true
	await wait(3.0)
	for s in h.list.filter(func(x): return x.id.begins_with("tea") or x.id.begins_with("den") or x.id in ["stool", "bay", "bench_sit"]):
		if only != "" and s.id != only:
			continue
		var at: Vector3 = s.pos.call()
		var p := Vector2(at.x, at.z)
		place(p + (centre() - p).normalized() * 0.5, p)
		m.moment = "seat " + s.id
		await wait(0.4)
		if s.label.call() == "":
			print("seat %s is taken or shut just now" % s.id)
			continue
		s.act.call()
		await wait(2.2)
		if h.seat.is_empty():
			print("seat %s is not a seat" % s.id)
			continue
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://shots/clip/look_seat_%s.jpg" % s.id, 0.8)
		h.seat["settle"] = 0.0
		for y in 8:
			for pitch in [-1.3, -0.5, 0.2, 1.0]:
				room.player.yaw = y * TAU / 8
				room.player.pitch = pitch
				await get_tree().process_frame
				await get_tree().process_frame
		h.stand()
		await wait(0.8)
	h.cozy.bench.on = false
	await wait(2.5)

# everywhere you can stand, looking eight ways: as the room opens, with everything out, and on the gallery
func do_camera() -> void:
	var me = room.player
	var c := centre()
	me.set_process(false)
	for state in ["opened", "out", "gallery"]:
		if only != "" and only != state:
			continue
		m.moment = "standing, " + state
		if state == "out":
			for k in ["ladder", "shut", "sky", "desk", "tea", "lamps"]:
				room.flip(k)
			me.hands.cozy.bench.on = true
			me.hands.cozy.box.on = true
			await wait(4.0)
		me.up = state == "gallery"
		var done := {}
		for x in range(-28, 46):
			for y in range(-28, 46):
				var p: Vector2 = me.collide(c + Vector2(x, y) * 0.1)
				var key := Vector2i((p / 0.06).round())
				if done.has(key) or not p.is_finite():
					continue
				done[key] = true
				me.global_position = Vector3(p.x, me.EYE + (me.GALLERY if me.up else me.floor_at(p)), p.y)
				for yaw in 8:
					me.rotation = Vector3(0.0, yaw * TAU / 8, 0)
					m.look_camera()
			await get_tree().process_frame
		print(state, ": ", done.size(), " places")
	me.up = false
	me.set_process(true)

# each moving piece, all the way, against what does not move with it and against them at home
func do_parts() -> void:
	var cozy = room.player.hands.cozy
	var movers := {}
	for k in PARTS:
		movers[k] = room.parts[k].moves.map(func(x): return x.n)
	movers["bench"] = cozy.bench_nodes.values()
	movers["shelf"] = ["drum", "lid", "mech", "bird", "crank"].map(func(x): return cozy.shelf_nodes[x])
	for k in movers:
		if only != "" and only != k:
			continue
		for step in 13:
			var u := step / 12.0
			if k == "bench":
				cozy.bench.t = u
				cozy._pose_bench()
			elif k == "shelf":
				cozy.box.t = u
				cozy._pose_shelf()
			else:
				room.parts[k].t = u
				room._pose(room.parts[k])
			m.sweep(k, movers[k], u)
			await get_tree().process_frame
		if room.parts.has(k):
			room.parts[k].t = 1.0 if room.parts[k].on else 0.0
			room._pose(room.parts[k])
		cozy.bench.t = 0.0
		cozy.box.t = 0.0
		cozy._pose_bench()
		cozy._pose_shelf()
		await get_tree().process_frame
