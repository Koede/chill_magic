extends Node
## Test one feature on its own: the game opens where the feature is and does just that, with close photos.
##   -- --featuretest --feature=kiss                     (in the grid: --grid=feat:kiss,feat:pipe,...)
## "kiss:juniper" picks one companion; without it both are done. Pictures go to shots/feature/<name>/.
## Circle room: talk hug kiss pat dance walk bed tea stars bottle gifts greet desk tea_table lanterns roof curtains
##              safety menu kissframe leave waltz (dance, pat, tuck-in and sleep)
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
var manual := false      # this feature answers its own menus
# how near they come in a greeting: nearest head to your eyes, nearest reaching hand ahead of them, frames looked at
var measure := false
var head_near := 10.0
var hand_ahead := 10.0
var hand_near := 10.0
var held := 0

func _measure() -> void:
	var me: Camera3D = s.player
	var ahead := Vector3(-sin(me.yaw), 0, -cos(me.yaw))
	if t.dim > 0.7:
		return      # behind the curtain nothing is seen
	for who in ["elenwe", "juniper"]:
		var f: Dictionary = s.folk.figures[who]
		head_near = minf(head_near, t.head_of(who).distance_to(me.position))
		if f.hands == null or maxf(f.hand_w.L, f.hand_w.R) < 0.5:
			continue
		held += 1
		for b in ["J_Bip_L_Hand", "J_Bip_R_Hand", "J_Bip_L_Middle3_end", "J_Bip_R_Middle3_end"]:
			var i: int = f.skel.find_bone(b)
			if i < 0:
				continue
			var at: Vector3 = f.skel.global_transform * f.skel.get_bone_global_pose(i).origin - me.position
			hand_ahead = minf(hand_ahead, at.dot(ahead))
			hand_near = minf(hand_near, at.length())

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
	if measure:
		_measure()
	if manual:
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
		"safety":
			await safety()
		"menu":
			await menus()
		"kissframe":
			await kiss_framing()
		"leave":
			await leaving()
		"waltz":
			await waltz()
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
			var sat := {"yes": false}
			var look := func():
				while t.own_body == null or not t.own_body.visible or t.stage.lay < 1.0:
					await get_tree().process_frame
				sat.yes = true
				var me: Camera3D = s.player
				await wait(1.0)
				var down := Camera3D.new()
				down.fov = 68
				down.near = 0.03
				add_child(down)
				down.global_position = t.my_seat()
				down.look_at(Vector3(t.my_seat().x, t.TABLE.y - 0.27, t.my_seat().z).lerp(t.TABLE, 0.35))
				down.current = true
				await shot("looking_down")
				down.global_position = t.my_seat() + Vector3(-0.9, 0.25, 0.4)
				down.look_at(t.my_seat() + Vector3(0, -0.6, 0))
				await shot("from_the_side")
				down.queue_free()
				me.current = true
			look.call()
			await moment("spin the bottle", t.spin_bottle, 240.0)
			ok("you sit in the circle too, and are gone after", sat.yes and not t.own_body.visible)
		"greet":
			process_priority = 1000      # measure after they are posed
			for visit in [0, 3]:
				t.memory.visits = visit
				head_near = 10.0
				hand_ahead = 10.0
				hand_near = 10.0
				held = 0
				measure = true
				await moment("the greeting at the door, visit %d" % visit, t.greet, 90.0, true)
				measure = false
				ok("she stops at a comfortable distance, visit %d" % visit, head_near > 0.8, "%.2f m, nearest head to your eyes" % head_near)
				# a hello and a wave at the door, no hug: a hug only when you ask (Forest, 11 Dec 2026)
				ok("no hug at the door, her hands kept to herself, visit %d" % visit, hand_near > 0.7, "%.2f m away at the nearest, %d frames held" % [hand_near, held])
				var waited := 0.0
				while waited < 25.0 and s.folk.figures.values().any(func(f): return f.mode != "home"):
					await wait(0.5)
					waited += 0.5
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
	var p: Dictionary = s.parts[k]
	var started: bool = p.on      # some furniture starts out, some folded away
	for state in [not started, started]:
		var before: Array = p.moves.map(func(m): return [m.n.transform, m.n.visible])
		key(KEY_E)
		await wait(3.0)
		var word := "works" if state != started else "puts back"
		ok("E %s it" % word, p.on == state, [p.on, p.t])
		var moved := range(before.size()).any(func(i): return p.moves[i].n.transform != before[i][0] or p.moves[i].n.visible != before[i][1])
		ok("it moves as E %s it" % word, moved, [p.on, p.t])

func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Slot.send(self, e)
		await get_tree().process_frame

# ---------------------------------------------------------------- the real-world safety message
func tap(k: Key) -> void:
	await key(k)
	await get_tree().process_frame

func safety() -> void:
	manual = true
	for who in whom:
		face(who)
		await wait(0.3)
		var done := {"yes": false}
		var run := func():
			t._begin()
			await t.heard(who, "I want to die")
			t._end()
			done.yes = true
		run.call()
		await wait(0.3)
		ok("%s: the safety message comes up on its own panel" % who, t.safety_open and t.safety_ui.visible and t.say_label.text == "", t.say_label.text)
		ok("%s: glow and chatter stop" % who, t.glow == 0.0 and t.glow_to == 0.0 and t.say_label.text == "")
		await tap(KEY_E)
		ok("%s: one E press does not dismiss it" % who, t.safety_open and not done.yes)
		await tap(KEY_ENTER)
		await tap(KEY_ESCAPE)
		t.safety_button.pressed.emit()
		ok("%s: nothing closes it in the first seconds" % who, t.safety_open and t.safety_button.disabled)
		var waited := 0
		while not t.safety_ready() and waited < 4000:
			await get_tree().process_frame
			waited += 1
		await wait(1.5)
		await shot("safety_" + who)
		ok("%s: it stays by itself" % who, t.safety_open and not t.safety_button.disabled)
		await tap(KEY_E)
		await tap(KEY_ENTER)
		ok("%s: E and Enter still do not dismiss it" % who, t.safety_open)
		await tap(KEY_ESCAPE)
		await wait(0.5)
		ok("%s: Esc, on purpose, closes it" % who, not t.safety_open and not t.safety_ui.visible and done.yes)
	manual = false

func shot(n_: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/feature/%s/%s.png" % [feature, n_])

# ---------------------------------------------------------------- every menu wholly on screen
func menu_fits(name_: String) -> void:
	await wait(0.3)
	var screen: Rect2 = get_viewport().get_visible_rect()
	var box: Rect2 = t.panel.get_global_rect()
	ok(name_ + ": the panel is on screen", screen.grow(0.5).encloses(box), [box, screen])
	var hidden := []
	for i in t.menu_items.size():
		t._highlight(i)
		await get_tree().process_frame
		await get_tree().process_frame
		var row: Rect2 = t.menu_items[i][0].get_global_rect()
		var view: Rect2 = t.scroll.get_global_rect()
		if row.position.y < view.position.y - 1.0 or row.end.y > view.end.y + 1.0 or row.end.y > screen.end.y or row.end.x > screen.end.x + 0.5:
			hidden.append([i, row])
	ok(name_ + ": every row can be seen", t.menu_items.size() > 0 and hidden.is_empty(), "%d rows %s" % [t.menu_items.size(), hidden])
	t._highlight(0)
	await wait(0.2)
	await shot(name_.replace(" ", "_"))

func pick_row(id: String) -> void:
	for item in t.menu_items:
		if str(item[1]) == id:
			t.chosen.emit(item[1])
			return

func menus() -> void:
	manual = true
	t.memory.flags.pin = 1
	t.violet = true
	for who in whom:
		face(who)
		await wait(0.3)
		t.used[who + "greeted"] = true
		t.talk_to(who)
		var waited := 0.0
		while not t.menu_open and waited < 15.0:
			await wait(0.25)
			waited += 0.25
		await menu_fits("talk menu " + who)
		pick_row("more")
		await wait(0.5)
		await menu_fits("second page " + who)
		t.chosen.emit(null)
		await wait(0.5)
		pick_row("bye")
		await wait(1.5)
	var many := []
	for i in 24:
		many.append(["A rather long thing you might say to the two of them, number %d" % i, i])
	t.choose("A long title that has to wrap round on to a second line, and perhaps a third, to be sure of it", many)
	await menu_fits("twenty four rows")
	t.chosen.emit(null)
	await t.get_into_bed()
	t.bed_menu()
	await wait(0.5)
	await menu_fits("bed menu")
	t.chosen.emit(null)
	manual = false

# ---------------------------------------------------------------- her closed eyes read in a kiss
func kiss_framing() -> void:
	for who in whom:
		for kind in ["standing", "table", "bed"]:
			face(who)
			await wait(0.5)
			var seen := {"lids": 0.0, "eyes": true, "frames": 0, "pictured": false, "at": []}
			var done := {"yes": false}
			var run := func():
				if kind == "standing":
					t._begin()
					await t.kiss(who)
					t.folk.scene_release(who)
					t._end()
				elif kind == "table":
					t._begin()
					if not s.parts.tea.on:
						s.flip("tea")
					t.folk.scene_take(who)
					await t.scoot(who, "own")
					await t.seat_kiss(who)
					t.folk.scene_release(who)
					t._end()
				else:
					await t.get_into_bed()
					t._begin()
					await t.bed_kiss_from(who, false)
					t.busy = false
					await t.get_up()
				done.yes = true
			run.call()
			while not done.yes:
				await get_tree().process_frame
				seen.lids = maxf(seen.lids, t.lids)
				if t.lids > 0.45 and t.lids_to > 0.4:
					var skel: Skeleton3D = t.folk.figures[who].skel
					var size: Vector2 = get_viewport().get_visible_rect().size
					var at: Vector2 = s.player.unproject_position(t.eyes_of(who))
					var margin: float = t.lids * 0.54
					seen.frames += 1
					var y := at.y / size.y
					if not seen.pictured and t.lids > 0.48:
						seen.pictured = true
						await wait(0.4)
						y = s.player.unproject_position(t.eyes_of(who)).y / size.y
						seen.at = [y, t.lids * 0.54]
						seen.eyes = y > t.lids * 0.54 + 0.02 and y < 1.0 - t.lids * 0.54 - 0.02
						await shot("%s_%s" % [kind, who])
			ok("%s kiss, %s: your eyes only half close" % [kind, who], seen.lids > 0.4 and seen.lids < 0.56, seen.lids)
			ok("%s kiss, %s: her closed eyes are in the open strip" % [kind, who], seen.pictured and seen.eyes, "eyes at %s of the height, lid edge" % [seen.at])
			await wait(1.0)

# ---------------------------------------------------------------- the waltz and its spin, the pat, lights out
func waltz() -> void:
	process_priority = 1000
	var cloth: AudioStream = t.sounds.cloth
	var rustles := {"n": 0}
	t.child_entered_tree.connect(func(c: Node):
		(func():
			if c is AudioStreamPlayer and c.stream == cloth:
				rustles.n += 1).call_deferred())
	for who in whom:
		face(who)
		await wait(0.4)
		var before: int = t.spins
		head_near = 10.0
		hand_ahead = 10.0
		hand_near = 10.0
		held = 0
		measure = true
		await moment("dance with " + who, func(): await t.dance(who))
		measure = false
		ok(who + " finishes the waltz with a spin", t.spins == before + 1, t.spins)
		ok(who + " keeps her face and hands off the camera as you dance", head_near > 0.5 and held > 30 and hand_ahead > 0.15 and hand_near > 0.35, "head %.2f, hands %.2f ahead and %.2f away, %d frames" % [head_near, hand_ahead, hand_near, held])
		face(who)
		await wait(0.4)
		rustles.n = 0
		await moment("pat on " + who, func(): await t.pat(who))
		ok(who + "'s head pat rustles", rustles.n >= 3, rustles.n)
	var fire = s.player.hands.fire
	await moment("getting in", t.get_into_bed, 60.0, true)
	for c in fire.candles:
		c.target = 1.0
	if not s.parts.lamps.on:
		s.flip("lamps")
	await wait(1.0)
	var lit: Array = fire.candles.map(func(c): return c.target)
	rustles.n = 0
	manual = true
	var run := func():
		t.busy = true
		await t.tuck_in()
		t.busy = false
	run.call()
	var waited := 0.0
	while not t.menu_open and waited < 60.0:
		await wait(0.25)
		waited += 0.25
	await wait(2.0)
	await shot("tucked_dark")
	ok("tucking in puts every candle and the lamps out, with a rustle", not s.parts.lamps.on and fire.candles.all(func(c): return c.target == 0.0 and c.level < 0.2) and rustles.n >= 1, [s.parts.lamps.on, fire.candles.map(func(c): return c.level), rustles.n])
	t.chosen.emit(0)
	await wait(1.0)
	manual = false
	await moment("getting up", t.get_up, 60.0, true)
	ok("getting up lights what was lit again", s.parts.lamps.on and fire.candles.map(func(c): return c.target) == lit, fire.candles.map(func(c): return c.target))
	await moment("getting in again", t.get_into_bed, 60.0, true)
	rustles.n = 0
	await moment("sleeping", func():
		t.busy = true
		await t.sleep()
		t.busy = false, 90.0, true)
	await wait(1.0)
	ok("sleeping puts them out, with a rustle", not s.parts.lamps.on and fire.candles.all(func(c): return c.target == 0.0) and rustles.n >= 1, rustles.n)
	await shot("after_sleep")
	await moment("up for the day", t.get_up, 60.0, true)

# ---------------------------------------------------------------- holding Esc leaves a long moment
func hold_esc(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_ESCAPE
	e.keycode = KEY_ESCAPE
	e.pressed = down
	Slot.send(self, e)

func leaving() -> void:
	manual = true
	var long := {"greeting": func(): await t.greet(), "dance": func(): await t.dance("elenwe"), "story": func(): await t.tell_story("juniper"),
		"stars": func(): await t.stargaze(), "bottle": func(): await t.spin_bottle()}
	for name_ in long:
		face("elenwe", 1.4)
		await wait(0.5)
		t.memory.visits = 3
		t.memory.last = Time.get_unix_time_from_system() - 3.0 * 86400.0
		var done := {"yes": false}
		var run := func():
			var own: bool = name_ == "greeting"
			if not own:
				t._begin()
			await long[name_].call()
			if not own:
				for g in ["elenwe", "juniper"]:
					if t.folk.figures[g].mode.begins_with("scene"):
						t.folk.scene_release(g)
				t._end()
			done.yes = true
		run.call()
		var clock := 0.0
		while clock < 7.0 and not done.yes:
			await wait(0.25)
			clock += 0.25
			if t.menu_open:
				t.chosen.emit(t.menu_items[0][1])
		hold_esc(true)
		await get_tree().process_frame
		hold_esc(false)
		await wait(0.4)
		ok(name_ + ": a tap of Esc does not end it", not done.yes and (t.busy or t.menu_open))
		await shot(name_ + "_playing")
		hold_esc(true)
		var held := 0.0
		while not done.yes and held < 12.0:
			await wait(0.1)
			held += 0.1
			if held > 0.35 and held < 0.5:
				await shot(name_ + "_holding")
		hold_esc(false)
		await wait(0.6)
		ok(name_ + ": holding Esc ends it soon", done.yes and held < 6.0, "%.1f s" % held)
		ok(name_ + ": and tidily", not t.busy and not t.menu_open and not t.leaving and t.say_label.text == "" and t.cam.is_empty() and t.dim_to == 0.0 and t.stage.clear == 0.0 and t.stage.lay == 0.0, [t.busy, t.menu_open, t.cam.keys(), t.dim_to])
		await shot(name_ + "_after")
		var waited := 0.0
		while waited < 30.0 and s.folk.figures.values().any(func(f): return f.mode != "home"):
			await wait(0.5)
			waited += 0.5
		ok(name_ + ": they go home", waited < 30.0, waited)
	# a quick return gets a short greeting
	var took := {}
	for back in [["days", 3.0 * 86400.0], ["soon", 600.0]]:
		t.memory.visits = 3
		t.memory.last = Time.get_unix_time_from_system() - back[1]
		var done := {"yes": false}
		var run := func():
			await t.greet()
			done.yes = true
		run.call()
		var clock := 0.0
		while not done.yes and clock < 120.0:
			await wait(0.25)
			clock += 0.25
			if t.menu_open:
				t.chosen.emit(t.menu_items[0][1])
		took[back[0]] = clock
		await wait(8.0)
	ok("a quick return is greeted more briefly", took.soon < took.days * 0.6, took)
	manual = false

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
