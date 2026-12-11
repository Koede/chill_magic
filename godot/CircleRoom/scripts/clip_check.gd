extends Node
## Nothing may pass through anything else (measured by scripts/clip_meter.gd).
##   python scripts/godot/grid_run.py --path <...>/godot/CircleRoom -- --cliptest --clip=<section>[:<only this>]
## Sections (SECTIONS below), separated by commas; none means all. Pictures and shots/clip/<section>.md.

const SECTIONS := ["home", "walk", "hug", "kiss", "pat", "dance", "greet", "tea", "stars", "read", "bottle", "bed", "seats", "camera", "parts", "manners", "heads", "hearts"]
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

func ok(what: String, good: bool, note = "") -> void:
	what = "%s: %s" % [section, what]
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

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
		if m.looks == 0:      # this section never looked: neither passed nor failed
			print("SKIP " + what + "  not measured: this section takes no looks")
			continue
		if m.blind():      # a look without a renderer sees nothing of them, so it may not pass
			print("FAIL " + what + "  not measured: no renderer to bake their meshes (run it in a window)")
			Slot.result(self, what, false)
			bad += 1
			continue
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

# how they carry themselves: no stroll during a moment, the hello on arriving waits for the other's walk, and neither routes
# through the other or stops in her place
func do_manners() -> void:
	var c := centre()
	var e: Dictionary = folk.figures.elenwe
	var j: Dictionary = folk.figures.juniper
	place(c, c + Vector2(0, -1))
	t._begin()
	for f in [e, j]:
		f.stroll = 0.0
	await wait(3.0)
	ok("no stroll starts during a moment", e.mode == "home" and j.mode == "home", [e.mode, j.mode])
	t._end()
	await wait(0.5)
	ok("and she sets off once it is over", e.mode == "strolling" and j.mode == "strolling", [e.mode, j.mode])
	for f in [e, j]:
		f.stroll = 1e9
	for who in folk.figures:
		folk.go_home(who)
	await _settle()
	# Elenwe is asked over from close by while Juniper sets out across the whole room
	var at: Vector3 = room.person_pos("elenwe")
	var by: Vector2 = Vector2(at.x, at.z)
	place(by + (c - by).normalized() * 1.1, by)
	var far: Vector2 = folk.home_point(j)
	for q in [c + Vector2(-1.2, -0.9), c + Vector2(1.3, -0.9), c + Vector2(-1.2, 0.9), c + Vector2(2.6, 1.8)]:
		if room.player.clear_at(q) and q.distance_to(folk.home_point(j)) > far.distance_to(folk.home_point(j)):
			far = q
	if room.player.bubble != null:
		var B = room.player.bubble
		far = B.flat2(B.mid() + B.dir(200.0) * 1.5)
	folk.call_over("elenwe")
	folk._set_off(j, folk.home_point(j), far, "going")      # a walk that takes a while and ends in nothing
	var there: Array = folk._route(folk.home_point(j), far, room.player.pos, 0.6, "juniper")
	var back := there.duplicate()
	back.reverse()
	print("juniper's walk: ", there.size(), " steps each way, to ", far)
	j.path = there + back + there + back      # long enough that Elenwe arrives first
	var waited := false
	var cut_in := false
	var hugged := false
	var clock := 0.0
	while clock < 40.0 and not hugged:
		await get_tree().process_frame
		clock += get_process_delta_time()
		if e.mode == "with_you" and j.mode == "going":
			waited = true
		if t.busy:
			hugged = true
			cut_in = j.mode == "going"
	ok("the hello on arriving waits while the other is walking", waited and not cut_in, [waited, cut_in])
	ok("and comes once she has finished", hugged, [e.mode, j.mode, clock])
	await _settle()
	# routes go round the other one wherever she stands, past the old 64 cells too
	folk._build_grid()
	var free := []
	for x in folk.wide:
		for y in folk.deep:
			if (x >= folk.SIZE or y >= folk.SIZE) and not folk.grid.is_point_solid(Vector2i(x, y)):
				free.append(folk.origin + Vector2(x, y) * folk.CELL)
	var tried := 0
	var nearest := 10.0
	for i in range(0, free.size(), maxi(1, free.size() / 40)):
		var a: Vector2 = free[i]
		var b: Vector2 = free[free.size() - 1 - i]
		if a.distance_to(b) < 1.4:
			continue
		e.mode = "home"
		var straight: Array = folk._route(a, b, null, 0.7, "juniper")
		if straight.size() < 8 or straight[-1].distance_to(b) > 0.2:
			continue
		var mid: Vector2 = straight[straight.size() / 2]
		if mid.distance_to(a) < 0.7 or mid.distance_to(b) < 0.7:
			continue
		e.mode = "with_you"
		e.at = mid
		e.path = []
		var round_: Array = folk._route(a, b, null, 0.7, "juniper")
		e.mode = "home"
		if round_.is_empty() or (mid.x - folk.origin.x < folk.SIZE * folk.CELL and mid.y - folk.origin.y < folk.SIZE * folk.CELL):
			continue
		tried += 1
		for p in round_:
			nearest = minf(nearest, p.distance_to(mid))
	if folk.wide > folk.SIZE or folk.deep > folk.SIZE:
		ok("a route goes round her beyond the old grid too", tried > 0 and nearest >= folk.ROOM_FOR_HER - 0.001, [tried, nearest])
	folk.scene_home("elenwe")
	# asked over to where the other one already stands, she stops beside that place
	place(c, c + Vector2(0, -1))
	var stand: Vector2 = c + Vector2(0, -0.75)
	folk.scene_take("elenwe")
	folk.scene_pose("elenwe", "stand", stand, 0.0, 0.0)
	folk._set_off(j, folk.home_point(j), stand, "coming")
	var end: Vector2 = j.path[-1]
	ok("asked to where she stands, the other stops beside it", end.distance_to(stand) >= folk.BESIDE - folk.CELL, end.distance_to(stand))
	var spot: Vector2 = t.spot_near("juniper", 0.75)
	var spots: Dictionary = t.hug_spots(["juniper"])
	ok("and no hug or visit is given her place", spot.distance_to(stand) >= folk.BESIDE and spots.juniper.distance_to(stand) >= folk.BESIDE, [spot.distance_to(stand), spots.juniper.distance_to(stand)])
	folk.scene_home("elenwe")
	folk.scene_home("juniper")

# FWI-105: her head never comes to your eyes, though you stand in her way or walk at her
func _head_gap(who: String) -> float:
	return t.head_of(who).distance_to(room.player.global_position)

func do_heads() -> void:
	var c := centre()
	for who in whom():
		var f: Dictionary = folk.figures[who]
		var walking := 10.0
		var tried := 0
		for far in [c + Vector2(0.9, -0.9), c + Vector2(-1.0, -0.9), c + Vector2(1.4, 0.9), c + Vector2(-1.0, 1.0)]:
			for when in ["from the start", "stepping in"]:
				folk.scene_home(who)
				place(c, c + Vector2(0, -1))
				far = room.player.collide(far)
				folk._build_grid()
				var way: Array = folk._route(far, folk.home_point(f), null, 0.7, who)
				if way.size() < 8:
					continue
				var mid: Vector2 = way[way.size() / 2]
				if when == "from the start":      # you are standing in the middle of her way
					place(mid, far)
				folk.scene_take(who)
				folk.scene_pose(who, "stand", far, 0.0, 0.0)
				await wait(0.3)
				folk.scene_release(who)
				if when == "stepping in":      # you step into it when she is already on her way
					await wait(0.6)
					if f.path.size() > 8:
						place(f.path[6], f.at)
				tried += 1
				var left := 18.0
				while f.mode == "going" and left > 0.0:
					await get_tree().process_frame
					left -= get_process_delta_time()
					walking = minf(walking, _head_gap(who))
		ok("%s walking never brings her head to your eyes" % who, tried >= 4 and walking > 0.45, [tried, walking])
		var into := 10.0
		for turn in 4:
			folk.scene_home(who)
			var stand: Vector2 = c + Vector2(0, -0.4)
			folk.scene_take(who)
			folk.scene_pose(who, "stand", stand, turn * PI * 0.5, 0.0)
			place(stand + Vector2.from_angle(turn * PI * 0.5 + 0.4) * 1.1, stand)
			room.player.pitch = 0.0
			await wait(0.3)
			var held := {"yes": true}
			var push := func():
				await press(KEY_W, 1.6)
				held.yes = false
			push.call()
			while held.yes:
				await get_tree().process_frame
				into = minf(into, _head_gap(who))
		ok("walking into %s never takes your eyes inside her head" % who, into > 0.25, into)
		folk.scene_home(who)

# floating hearts: on the screen, not on one another, not over a line, wherever you are looking
func do_hearts() -> void:
	var c := centre()
	for how in ["close", "in a hug", "in a kiss", "turned away", "head high in the view", "head above the view", "in bed"]:
		if how == "in bed":
			await t.get_into_bed()
			await wait(1.0)
		elif how.begins_with("in a "):      # FWI-237: hearts float up in the middle of the moment itself
			face("elenwe", 0.9)
			await wait(0.5)
			var what: String = how.trim_prefix("in a ")
			play("hearts " + how, func(): await t.call(what, "elenwe"))
			await wait(2.5)
		else:
			face("elenwe", 0.6)
			if how == "turned away":
				room.player.yaw += PI
			if how == "head high in the view":
				room.player.pitch = -0.7
			if how == "head above the view":
				room.player.pitch = -1.3
		await wait(0.3)
		t.say_label.text = "Elenwë:  The kettle has only just boiled, and the rain is not going anywhere. Stay here by me a while longer."
		t.you_label.text = "you:  I was hoping you would say that."
		await get_tree().process_frame
		await get_tree().process_frame
		var before: int = t.floating.size()
		# a slow software renderer draws a 1.6 s heart in only a few frames: time runs slow while they rise, so every
		# part of the rise is looked at
		Engine.time_scale = 0.15
		for who in ["elenwe", "elenwe", "juniper", "elenwe", "juniper"]:
			t._float_heart(who)
		var made: int = t.floating.size() - before
		var off := 0
		var stacked := 0
		var over := 0
		var on_face := 0
		var frames := 0
		while not t.floating.is_empty() and frames < 600:
			await get_tree().process_frame
			frames += 1
			if frames == 6 and DisplayServer.get_name() != "headless":      # a picture of them rising, for the eye
				get_viewport().get_texture().get_image().save_jpg("res://shots/clip/hearts_%s.jpg" % how.replace(" ", "_"))
			var screen: Rect2 = get_viewport().get_visible_rect()
			var rects: Array = t.floating.map(func(o): return o.label.get_rect())
			for i in rects.size():
				if not screen.encloses(rects[i]):
					off += 1
				for k in range(i + 1, rects.size()):
					if rects[i].grow(-3.0).intersects(rects[k].grow(-3.0)):
						stacked += 1
				for who in ["elenwe", "juniper"]:
					var shown: Rect2 = t.face_on_screen(who)
					if shown.has_area() and shown.grow(-4.0).intersects(rects[i]):
						on_face += 1
				for l: Label in [t.say_label, t.you_label]:
					if l.text != "" and l.is_visible_in_tree() and l.get_global_rect().grow(-4.0).intersects(rects[i]):
						over += 1
		Engine.time_scale = 1.0
		ok("hearts %s: all seen, on screen, apart, off the lines and off every face" % how, made == 5 and frames > 5 and off == 0 and stacked == 0 and over == 0 and on_face == 0, {"made": made, "frames": frames, "off": off, "stacked": stacked, "over": over, "on a face": on_face})
		t.say_label.text = ""
		t.you_label.text = ""
		if how.begins_with("in a "):
			var left := 60.0
			while t.busy and left > 0.0:
				await wait(0.5)
				left -= 0.5
			await _home()
	await t.get_up()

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
