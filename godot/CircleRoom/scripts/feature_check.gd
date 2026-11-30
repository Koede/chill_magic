extends Node
## Test one feature on its own: the game opens where the feature is and does just that, with close photos.
##   -- --featuretest --feature=kiss                     (in the grid: --grid=feat:kiss,feat:pipe,...)
## "kiss:juniper" picks one companion; without it both are done. Pictures go to shots/feature/<name>/.
## Circle room: talk hug kiss pat dance walk bed tea stars bottle gifts greet desk tea_table lanterns roof curtains
## Bath: wash mirror pipe tub

const BATH := ["wash", "mirror", "pipe", "tub"]
const PARTS := {"desk": "desk", "tea_table": "tea", "lanterns": "lamps", "roof": "sky", "curtains": "shut"}

var s                     # the room or the bath
var t                     # the room's "together" moments
var feature := ""
var whom: Array = ["elenwe", "juniper"]
var bad := 0
var n := 0
var filming := false
var answered := 0.0

static func wanted(node: Node) -> String:
	for a in Slot.args(node):
		if a.begins_with("--feature="):
			return a.trim_prefix("--feature=")
	return ""

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + feature + ": " + what + "  " + str(note))
	Slot.result(self, feature + ": " + what, good)
	if not good:
		bad += 1

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

# photos of this feature all the while it plays
func film(every := 0.4) -> void:
	filming = true
	while filming and is_inside_tree():
		await RenderingServer.frame_post_draw
		DebugFilm.photo(get_viewport(), "res://shots/feature/%s/%03d.jpg" % [feature, n])
		n += 1
		await wait(every)

# answers the moment's menus so it plays through once
func _process(dt: float) -> void:
	if t == null:
		return
	answered -= dt
	if t.menu_open and answered <= 0.0:
		answered = 0.5
		var ids: Array = t.menu_items.map(func(i): return str(i[1]))
		t.chosen.emit("bye" if ids.has("bye") else ("stop" if ids.has("stop") else t.menu_items[0][1]))
	elif t.entry.visible and answered <= 0.0:
		answered = 0.5
		t.chosen.emit("I had a good day")

# play one moment the way the menu would
func moment(name_: String, what: Callable, limit := 90.0, own := false) -> void:
	var done := {"yes": false}
	var run := func():
		if not own:
			t._begin()
		await what.call()
		if not own:
			for g in whom:
				if t.folk.figures[g].mode.begins_with("scene"):
					t.folk.scene_release(g)
			t._end()
		done.yes = true
	run.call()
	var clock := 0.0
	while not done.yes and clock < limit:
		await wait(0.5)
		clock += 0.5
	ok(name_ + " plays through", done.yes, "%.0f s" % clock)
	await wait(1.0)

func _ready() -> void:
	s = get_parent()
	var parts := wanted(self).split(":")
	feature = parts[0]
	if parts.size() > 1:
		whom = [parts[1]]
	DirAccess.make_dir_recursive_absolute("res://shots/feature/" + feature)
	await wait(1.5)
	film()
	if feature in BATH:
		await bath()
	else:
		await room()
	filming = false
	ok("something was photographed", DisplayServer.get_name() == "headless" or n > 2, n)
	print("FEATURE CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

# put you in the middle of the room looking at someone
func face(who: String, away := 1.3) -> void:
	var me = s.player
	var at: Vector3 = s.person_pos(who)
	var centre := Vector2(s.data.centre[0], s.data.centre[2])
	var p := Vector2(at.x, at.z)
	me.pos = me.collide(p + (centre - p).normalized() * away)
	me.floor_y = me.floor_at(me.pos)
	var to: Vector2 = p - me.pos
	me.yaw = atan2(-to.x, -to.y)
	me.pitch = -0.25

func room() -> void:
	t = s.together
	t.quick = 1.8
	t.memory = {"elenwe": {"love": 60, "kisses": 1}, "juniper": {"love": 60, "kisses": 1}, "nights": 0, "flags": {}, "facts": [], "visits": 1, "last": Time.get_unix_time_from_system(), "days": 1, "streak": 1, "day": "", "remember": true}
	if PARTS.has(feature):
		await part(PARTS[feature])
		return
	match feature:
		"talk", "hug", "kiss", "pat", "dance":
			for who in whom:
				face(who)
				await wait(0.5)
				if feature == "talk":      # opens and closes its own moment
					await moment("talk with " + who, func(): await t.talk_to(who), 90.0, true)
				else:
					await moment("%s with %s" % [feature, who], func(): await t.call(feature, who))
		"walk":
			for who in whom:
				face(who, 2.0)
				await wait(0.5)
				var f: Dictionary = s.folk.figures[who]
				var from: Vector3 = f.node.global_position
				s.folk.call_over(who)
				var far := 0.0
				for i in 40:
					await wait(0.25)
					far = maxf(far, f.node.global_position.distance_to(from))
					s.player.yaw = atan2(-(f.node.global_position.x - s.player.pos.x), -(f.node.global_position.z - s.player.pos.y))
				ok(who + " walks over", far > 0.5, far)
				s.folk.call_over(who)
				var waited := 0.0
				while f.mode != "home" and waited < 25.0:
					await wait(0.5)
					waited += 0.5
				ok(who + " gets home and settles", f.mode == "home", [f.mode, f.node.global_position.distance_to(from)])
		"bed":
			await moment("getting in", t.get_into_bed, 60.0, true)
			ok("you are in bed", t.in_bed)
			await moment("the bed menu", t.bed_menu, 60.0, true)
			await moment("tucking in", t.tuck_in, 90.0)
			await moment("getting up", t.get_up, 60.0, true)
			ok("you are up again", not t.in_bed)
		"tea":
			await moment("tea leaves", t.tea_fortune)
		"stars":
			await moment("stargazing", t.stargaze, 150.0)
		"bottle":
			await moment("spin the bottle", t.spin_bottle, 240.0)
		"greet":
			t.memory.visits = 0
			await moment("the greeting at the door", t.greet, 90.0, true)
		"gifts":
			for item in t.things():
				var id := str(item.get("id", "")) if item is Dictionary else str(item)
				if id != "":
					t.take(id)
					await wait(2.5)
					ok("picking up " + id, true)
		_:
			ok("is a feature this check knows", false, feature)

# one piece of furniture: walk up, see its prompt, press E, see it move, press E again
func part(k: String) -> void:
	var me = s.player
	var centre := Vector2(s.data.centre[0], s.data.centre[2])
	var spot: Vector3 = s.parts[k].pos
	var at := Vector2(spot.x, spot.z)
	var found := false
	for away in [0.7, 0.9, 1.2]:
		me.pos = me.collide(at + (centre - at).normalized() * away)
		me.floor_y = me.floor_at(me.pos)
		var to: Vector2 = at - me.pos
		me.yaw = atan2(-to.x, -to.y)
		me.pitch = clampf(atan2(spot.y - me.floor_y - me.EYE, to.length()), -1.2, 1.0)
		await wait(0.3)
		if me.target == k:
			found = true
			break
	ok("its prompt shows when you stand at it", found, me.target)
	for state in [true, false]:
		key(KEY_E)
		await wait(3.0)
		ok("E %s it" % ("works" if state else "puts back"), s.parts[k].on == state, [s.parts[k].on, s.parts[k].t])

func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Slot.send(self, e)
		await get_tree().process_frame

func bath() -> void:
	var b = s
	match feature:
		"pipe":
			add_child_to_bath("res://scripts/pipe_check.gd")
			filming = false
			set_process(false)
			await wait(600.0)       # the pipe's own check finishes the run
		"mirror":
			b.pos = Vector2(1.6, 3.5)
			b.yaw = PI / 2
			b.pitch = 0.0
			await wait(1.0)
			DebugFilm.photo(get_viewport(), "res://shots/feature/mirror/resting.png")
			b.mirror.start_wipe()
			await wait(1.9)
			ok("the wipe starts", b.mirror.wiping)
			ok("the glass is wiped clear", b.mirror.cleared_amount() > 0.1, b.mirror.cleared_amount())
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var spread: float = b.mirror.reflection_spread()
				ok("the reflection is a picture, not one flat colour", spread > 0.04, spread)
				var screen: Vector2 = b.cam.get_viewport().get_visible_rect().size
				var middle: Vector2 = b.cam.unproject_position(b.mirror.world_at(0.5, b.mirror.WIPE_V)) / screen
				ok("the wiped glass is mid-screen", absf(middle.x - 0.5) < 0.15 and absf(middle.y - 0.5) < 0.25, middle)
				var skel: Skeleton3D = b.body.skel
				for bone in ["J_Bip_R_LowerArm", "J_Bip_R_Hand"]:
					var at: Vector2 = b.cam.unproject_position(skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone)).origin) / screen
					ok("your arm keeps to the edge: " + bone, at.x > 0.68 or at.y > 0.72, at)
				DebugFilm.photo(get_viewport(), "res://shots/feature/mirror/wiped.png")
			await wait(5.0)
			ok("the wipe ends and lets you go", not b.mirror.wiping and not b.use.locked)
		"wash", "tub":
			b.pos = Vector2(3.2, 4.9)
			b.wash.enter()
			await wait(8.0)
			ok("you are in the wash", b.wash.on)
			if feature == "wash":
				for i in 4:
					var waited := 0.0
					while b.wash._prompt() == null and waited < 40.0:
						await wait(0.5)
						waited += 0.5
					var p = b.wash._prompt()
					ok("step %d is offered" % (i + 1), p != null, p[0] if p != null else "")
					if p != null:
						b.wash.press()
					await wait(3.0)
				await wait(8.0)
			b.wash.leave()
			await wait(6.0)
			ok("you can leave", not b.wash.on)

func add_child_to_bath(path: String) -> void:
	s.add_child(load(path).new())
