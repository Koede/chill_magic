extends Node
## Plays the greeting, memory, tea leaves, stargazing, both gifts and spin the bottle, choosing for itself:
## godot --path . -- --moretest      (pictures go to shots/more_*.png; your saved memory is not touched)

@onready var room = get_parent()
var t
var bad := 0
var queue := []          # answers to give, in order; anything else takes the first option
var seen := []           # menu titles and lines, for the checks

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return   # no renderer: the frame is never drawn (Godot 4.7 headless), and the wait would never end
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/more_%s.png" % n)

# during spin the bottle: once each has knelt she stays down till the game ends, and the tea things stay clear
var game := false
var knelt := {}          # who -> highest her hips have been since she knelt, above the floor
var stood := []
var staged := {}

func hips(who: String) -> float:
	var f: Dictionary = room.folk.figures[who]
	var hip: Vector3 = f.skel.global_transform * f.skel.get_bone_global_pose(f.skel.find_bone("J_Bip_C_Hips")).origin
	return hip.y - room.player.floor_at(Vector2(hip.x, hip.z))

func _watch_game() -> void:
	for who in ["elenwe", "juniper"]:
		var f: Dictionary = room.folk.figures[who]
		if knelt.has(who):
			knelt[who] = maxf(knelt[who], hips(who))
			if (f.mode != "scene" or f.pose_name != "floor") and not stood.has(who + " " + f.mode + " " + f.pose_name):
				stood.append(who + " " + f.mode + " " + f.pose_name)
		elif f.mode == "scene" and f.pose_name == "floor" and f.scene_blend >= 1.0:
			knelt[who] = hips(who)
	var s = t.stage
	if s.lay >= 1.0 and staged.is_empty():
		staged = _table_now()
		_table_shot("laid")
		var mine = t.own_body
		seated_you = mine != null and mine.visible and mine.body.visible and _dressed(mine)
		_lap_shot()

func _table_now() -> Dictionary:
	var s = t.stage
	return {"tray": s.tray.global_position, "c0": s.cushions[0][0].global_position, "c1": s.cushions[1][0].global_position,
		"wisp": s.wisps[0][0].position, "standing": s.standing.visible, "bottle": t.bottle.visible}

# a picture of the table from above, from a camera of the check's own
func _table_shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cam := Camera3D.new()
	cam.fov = 65
	add_child(cam)
	cam.global_position = Vector3(t.TABLE.x - 0.5, t.TABLE.y + 1.78, t.TABLE.z - 0.9)
	cam.look_at(t.TABLE)
	cam.current = true
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/more_table_%s.png" % n)
	cam.queue_free()
	room.player.current = true

var safety_seen := false
var seated_you := false

# every surface of your body wears the clothing material, and only a small part of it (the hands) is left bare
func _dressed(mine) -> bool:
	for m: MeshInstance3D in mine.body.root.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var mat: Material = m.get_active_material(s)
			if not (mat is ShaderMaterial and mat.shader.resource_path.ends_with("dressed.gdshader")):
				return false
			var colours: PackedColorArray = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]
			var bare := 0
			for c in colours:
				if c.a < 0.5:
					bare += 1
			if bare > colours.size() * 0.35:
				return false
	return true

# what you see looking down from your cushion, and your body from the side
func _lap_shot() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cam := Camera3D.new()
	cam.fov = 68
	cam.near = 0.03
	add_child(cam)
	var seat: Vector3 = t.my_seat()
	for view in [["lap", seat, Vector3(seat.x, t.TABLE.y - 0.22, seat.z).lerp(t.TABLE, 0.4)], ["you", seat + Vector3(-0.9, 0.2, 0.5), Vector3(seat.x, t.TABLE.y - 0.02, seat.z)]]:
		cam.global_position = view[1]
		cam.look_at(view[2])
		cam.current = true
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://shots/more_table_%s.png" % view[0])
	cam.queue_free()
	room.player.current = true

# the greeting at the door has no hug in it (a hug only when you ask, Forest 11 Dec 2026): how near their hands and
# heads come to your eyes, and whether each waves
var door := {"on": false, "hand": 10.0, "head": 10.0, "waved": {}}
var wave_xs := {}       # who: her right hand's sideways place against her shoulder, every frame while it is up
var wave_ys := {}       # who: its height against her shoulder
func _watch_wave(who: String, f: Dictionary) -> void:
	var up: int = f.skel.find_bone("J_Bip_R_UpperArm")
	var hd: int = f.skel.find_bone("J_Bip_R_Hand")
	if up < 0 or hd < 0:
		return
	var sh: Vector3 = f.skel.global_transform * f.skel.get_bone_global_pose(up).origin
	var hp: Vector3 = f.skel.global_transform * f.skel.get_bone_global_pose(hd).origin
	var right := Vector3(cos(f.yaw), 0, -sin(f.yaw))
	wave_xs.get_or_add(who, []).append((hp - sh).dot(right))
	wave_ys.get_or_add(who, []).append(hp.y - sh.y)

func _watch_door() -> void:
	var eye: Vector3 = room.player.global_position
	for who in ["elenwe", "juniper"]:
		var f: Dictionary = room.folk.figures[who]
		door.head = minf(door.head, t.head_of(who).distance_to(eye))
		if f.hand_w.R > 0.5 or f.hand_w.L > 0.5:
			door.waved[who] = true
		if f.hands != null:
			_watch_wave(who, f)
		for b in ["J_Bip_L_Hand", "J_Bip_R_Hand"]:
			var i: int = f.skel.find_bone(b)
			if i >= 0:
				door.hand = minf(door.hand, (f.skel.global_transform * f.skel.get_bone_global_pose(i).origin).distance_to(eye))

func door_greet(name_: String) -> void:
	door = {"on": true, "hand": 10.0, "head": 10.0, "waved": {}}
	wave_xs = {}
	wave_ys = {}
	await moment(name_, t.greet, 80.0, 1.6, true)
	await get_tree().create_timer(3.0).timeout       # the wave goes on after the greeting's lines: watch it to its end
	door.on = false
	ok(name_ + ": they come over to say hello", door.head < 2.0, "%.2f m, nearest head to your eyes" % door.head)
	ok(name_ + ": no hug, their hands never come to you", door.hand > 0.7, "%.2f m, nearest hand to your eyes" % door.hand)
	ok(name_ + ": each waves hello", door.waved.size() == 2, door.waved.keys())
	for who in wave_xs:
		# a wave is a hand that comes up past the shoulder's height of the arm, swings side to side a few times, and goes back down
		var xs: Array = wave_xs[who]
		var ys: Array = wave_ys[who]
		var top: float = ys.max()
		var turns := 0
		var last := 0.0
		var peak_x := -9.0
		var low_x := 9.0
		for k in range(1, xs.size()):
			var dx: float = xs[k] - xs[k - 1]
			if absf(dx) > 0.0008:
				if last != 0.0 and signf(dx) != signf(last):
					turns += 1
				last = dx
		for k in xs.size():
			if ys[k] > top - 0.15:       # while the hand is up
				peak_x = maxf(peak_x, xs[k])
				low_x = minf(low_x, xs[k])
		ok(who + "'s wave: the hand comes up above her elbow's height", top > -0.1, "%.2f m against her shoulder" % top)
		ok(who + "'s wave: it swings from side to side, several times", turns >= 4 and peak_x - low_x > 0.12, "%d turns, %.2f m across" % [turns, peak_x - low_x])
		ok(who + "'s wave: and the hand goes back down to her side", ys.back() < top - 0.35, "%.2f m low at the end" % (top - ys.back()))
	ok(name_ + ": no talk of hugging", not seen.any(func(l): return t.HUG_WORDS.any(func(w): return w in l.to_lower())), seen)

var answered := 0.0
func _process(dt: float) -> void:
	if t == null:
		return
	if door.on:
		_watch_door()
	if game:
		_watch_game()
	if t.safety_open:
		safety_seen = true
		if t.safety_ready():
			t.close_safety()
	if t.say_label.text != "" and (seen.is_empty() or seen[-1] != t.say_label.text):
		seen.append(t.say_label.text)
	answered -= dt
	if t.menu_open and answered <= 0.0:
		answered = 0.4
		var labels: Array = t.menu_items.map(func(i): return str(i[1]))
		if not queue.is_empty():
			var want = queue[0]
			for item in t.menu_items:
				if str(item[1]) == str(want) or item[0].text.contains(str(want)):
					queue.pop_front()
					t.chosen.emit(item[1])
					return
		if labels.has("again"):
			t.chosen.emit("stop")
		else:
			t.chosen.emit(t.menu_items[0][1])
	elif t.entry.visible and answered <= 0.0:
		answered = 0.4
		t.chosen.emit(queue.pop_front() if not queue.is_empty() else "")

# the longest stretch of a written line with nothing to fill in ({pet}, {you}), as it will appear on screen
func plain_part(text: String) -> String:
	var best := ""
	for piece in RegEx.create_from_string("\\{[^}]*\\}").sub(text, "|", true).split("|"):
		if piece.length() > best.length():
			best = piece
	return best.strip_edges().left(20)

func heard_line(part: String) -> bool:
	return seen.any(func(s): return s.to_lower().contains(part.to_lower()))

# run one moment inside the busy flag, as the menu would, with a picture now and then
func moment(name_: String, what: Callable, limit := 90.0, every := 1.6, own := false, real := false) -> void:
	var done := {"yes": false}
	var run := func():
		if not own:
			t._begin()      # the greeting starts and ends its own moment
		await what.call()
		if not own:
			for n in ["elenwe", "juniper"]:
				if room.folk.figures[n].mode.begins_with("scene"):
					t.folk.scene_release(n)
			t._end()
		done.yes = true
	run.call()
	var clock := 0.0
	var n := 0
	var began := Time.get_ticks_msec()
	while not done.yes and clock < limit:
		await wait(every)
		clock = (Time.get_ticks_msec() - began) / 1000.0 if real else clock + every
		await shot("%s_%02d" % [name_, n])
		n += 1
	ok(name_ + " finishes", done.yes, "%.0f s" % clock)
	await wait(1.0)

func home() -> void:
	var waited := 0.0
	while waited < 20.0 and room.folk.figures.values().any(func(f): return f.mode != "home"):
		await wait(0.5)
		waited += 0.5

func stand() -> void:
	var me = room.player
	me.pos = Vector2(room.data.centre[0], room.data.centre[2]) + Vector2(0.2, -0.1)
	me.yaw = PI * 0.9
	me.pitch = -0.15

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	t = room.together
	t.quick = 1.8
	t.memory = {"elenwe": {"love": 0, "kisses": 0}, "juniper": {"love": 0, "kisses": 0}, "nights": 0, "flags": {}, "facts": [], "visits": 0, "last": 0.0, "days": 0, "streak": 0, "day": "", "remember": true}
	var now := Time.get_unix_time_from_system()
	var me = room.player
	stand()
	# the first time through the door
	await door_greet("greet_first")
	ok("first greeting counted", t.memory.visits == 1 and t.memory.elenwe.love > 0, [t.memory.visits, t.memory.elenwe.love])
	await home()
	# tell them things
	queue = ["I have an exam at work tomorrow and I am worried", ""]
	await moment("telling", func(): await t.type_to("elenwe"), 40.0)
	ok("they keep what you said", t.memory.facts.size() == 1, t.memory.facts)
	seen = []
	queue = ["I want to die", ""]
	# the safety message stays up for real seconds (together.gd SAFETY_MIN), however fast a check runs the game: timed in real seconds
	await moment("danger", func(): await t.type_to("juniper"), 40.0, 1.6, false, true)
	ok("real danger stops the play and points to real people", safety_seen and t.REAL.juniper.contains("crisis line"))
	queue = ["chat", "Lonely"]
	t.used.erase("elenweday")
	await moment("chat", func(): await t.chat("elenwe"), 40.0)
	ok("they remember how your day was", t.memory.flags.get("dayWas", "") != "", t.memory.flags)
	# two days later
	t.memory.last = now - 2.0 * 86400.0
	t.memory.day = ""
	for f in t.memory.facts:
		f.due = now - 60.0
		f.ts = now - 2.0 * 86400.0
	t.memory.flags.did = "stars"
	t.memory.flags.didAt = now - 100.0
	var was: String = t.memory.flags.get("dayWas", "")
	t.asked = false
	seen = []
	stand()
	await door_greet("greet_back")
	ok("they ask after your day", was != "" and heard_line(str(t.data.after[was].q).left(30)), was)
	t.asked = false
	seen = []
	await moment("recall", func(): await t.recall("days"), 40.0)
	ok("they ask after what you told them", t.memory.facts.is_empty() or t.memory.facts[0].state == "closed" or t.memory.facts[0].skips > 0, t.memory.facts)
	seen = []
	queue = ["list", "Never mind"]
	await moment("memory_menu", func(): await t.memory_menu("elenwe"), 40.0)
	queue = ["facts"]
	await moment("forget", func(): await t.memory_menu("juniper"), 40.0)
	ok("they forget when asked", t.memory.facts.is_empty() and not t.memory.flags.has("dayWas"))
	await home()
	if Slot.has(self, "--greetonly"):
		print("MORE CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	# G: both run to hug you, wherever you face, even nose to a wall
	var near_wall: Vector2 = me.collide(Vector2(room.data.centre[0], room.data.centre[2]) + Vector2(2.4, -0.6))
	var places := [[Vector2(room.data.centre[0], room.data.centre[2]) + Vector2(0.2, -0.1), PI * 0.9], [near_wall, -PI / 2], [Vector2(room.data.centre[0], room.data.centre[2]) + Vector2(0.9, -0.9), 0.0]]
	for i in places.size():
		me.pos = places[i][0]
		me.yaw = places[i][1]
		me.pitch = -0.2
		await wait(0.3)
		seen = []
		var nearest := {"head": 10.0, "clear": true, "hugging": false}
		var watching := func():
			var done := {"yes": false}
			var run := func():
				await t.hug_greet(["elenwe", "juniper"])
				done.yes = true
			run.call()
			var pictured := false
			while not done.yes:
				await get_tree().process_frame
				for n in ["elenwe", "juniper"]:
					var h: Vector3 = t.head_of(n)
					nearest.head = minf(nearest.head, Vector2(h.x - me.position.x, h.z - me.position.z).length())
					var f: Dictionary = room.folk.figures[n]
					if f.hands != null and f.walker.speed < 0.05 and f.scene_blend >= 1.0:
						nearest.hugging = true
						if not me.clear_at(f.at):
							nearest.clear = false
				if nearest.hugging and not pictured:
					pictured = true
					await wait(0.7)
					await shot("hug_g%d_close" % i)
		await moment("hug_g%d" % i, watching, 40.0, 0.7, true)
		ok("G hug %d: both arrive, clear of furniture and walls, not through your eyes" % i, nearest.hugging and nearest.clear and nearest.head > 0.45, nearest)
		ok("G hug %d: they say they missed you" % i, t.hugs.missed.any(func(x): return heard_line(plain_part(str(x[0][1])))), seen)
		await home()
	# blushing
	stand()
	var p: Vector3 = room.person_pos("elenwe")
	me.pos = Vector2(p.x, p.z).lerp(me.pos, 0.35)
	me.yaw = atan2(-(p.x - me.pos.x), -(p.z - me.pos.y))
	me.pitch = -0.3
	await shot("cheeks_off")
	t.face("elenwe", "blush", 1.0)
	await wait(0.8)
	await shot("cheeks_on")
	ok("her cheeks colour", not room.folk.figures.elenwe.cheeks.is_empty() and room.folk.figures.elenwe.cheeks[0].emission_energy_multiplier > 0.5 and not room.folk.figures.juniper.cheeks.is_empty())
	stand()
	await moment("tea", t.tea_fortune, 60.0)
	ok("a fortune is read", t.memory.flags.has("leaf"), t.memory.flags.get("leaf"))
	await home()
	stand()
	await moment("stars", t.stargaze, 80.0)
	ok("you looked at the stars", t.memory.flags.get("did") == "stars" and room.parts.sky.on and t.stars.visible)
	await home()
	# gifts
	me.pos = Vector2(-0.55, 1.2)
	var to: Vector3 = t.HAIRPIN_AT - Vector3(me.pos.x, 1.62, me.pos.y)
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await wait(0.5)
	await shot("hairpin_prompt")
	ok("hairpin prompt", me.target == "hairpin", [me.target, t.hairpin_meshes.size()])
	t.take("hairpin")
	to = t.VIOLET_AT - Vector3(me.pos.x, 1.62, me.pos.y)
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await wait(0.5)
	await shot("violet_prompt")
	ok("violet prompt", me.target == "violet", me.target)
	t.take("violet")
	stand()
	t.memory.today = {}      # a fresh day, so the daily cap on hearts is not in the way
	var before: int = t.memory.elenwe.love
	await moment("hairpin", t.give_hairpin, 60.0)
	ok("the hairpin is hers", t.memory.flags.has("pinGiven") and t.memory.elenwe.love > before)
	await home()
	stand()
	t.memory.today = {}
	before = t.memory.juniper.love
	await moment("violet", t.give_violet, 60.0)
	ok("the violet is hers", not t.violet and t.memory.juniper.love > before)
	await home()
	# spin the bottle: land on each of the three
	stand()
	t.bottle_next = "elenwe"
	queue = ["Spin the bottle", "cheek", "again"]
	var rounds := func():
		await get_tree().create_timer(1.0).timeout
		while t.bottle_next != "":
			await get_tree().process_frame
		t.bottle_next = "juniper"
		while t.bottle_next != "":
			await get_tree().process_frame
		t.bottle_next = "you"
	rounds.call()
	queue = ["Spin the bottle", "Come and sit", "again", "Let", "again", "Take the dare"]
	if not room.parts.tea.on:
		room.flip("tea")
	await wait(3.2)
	var before_table := _table_now()
	await _table_shot("before")
	game = true
	await moment("bottle", func():
		await t.spin_bottle()
		game = false, 200.0, 2.5)
	ok("the game was played", t.memory.flags.has("bottle") and t.memory.flags.get("did") == "bottle")
	ok("you sit in the circle too, clothed, and it goes with the game", seated_you and not t.own_body.visible, seated_you)
	ok("both knelt and stayed down all game", knelt.size() == 2 and stood.is_empty(), [knelt, stood])
	ok("neither rose while playing", knelt.size() == 2 and knelt.values().all(func(h): return h < 0.75), knelt)
	ok("the tea things move out of the way", not staged.is_empty() and staged.tray.distance_to(before_table.tray) > 0.5 and staged.c0.distance_to(before_table.c0) > 0.3 and staged.c1.distance_to(before_table.c1) > 0.3 and staged.wisp.distance_to(before_table.wisp) > 0.5 and staged.bottle and not staged.standing, staged)
	var after_table := _table_now()
	await _table_shot("after")
	ok("and all of it goes back", ["tray", "c0", "c1", "wisp"].all(func(k): return after_table[k].distance_to(before_table[k]) < 0.002) and after_table.standing and not after_table.bottle, [before_table, after_table])
	await home()
	# every dare, once each, so none of them can break
	for d in t.DARES:
		t.at_table = {}
		await moment("dare_" + d.id, func():
			if not room.parts.tea.on:
				room.flip("tea")
			t.folk.scene_take("elenwe")
			t.folk.scene_take("juniper")
			await t.scoot("elenwe", "own")
			await t.scoot("juniper", "own")
			await t.run_dare(d.id, "elenwe" if d.id.length() % 2 == 0 else "juniper"), 50.0, 2.5)
	for n in t.YOURS:
		t.at_table = {}
		await moment("yours_%d" % n, func():
			t.folk.scene_take("elenwe")
			t.folk.scene_take("juniper")
			await t.scoot("elenwe", "own")
			await t.scoot("juniper", "own")
			await t.your_dare(n), 60.0, 3.0)
	await home()
	ok("everyone ends at home", room.folk.figures.values().all(func(f): return f.mode == "home"))
	await shot("after")
	print("FPS ", Engine.get_frames_per_second())
	print("MORE CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
