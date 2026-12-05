extends "res://scripts/things_check.gd"
## Every line that needs something to set it off, set off by playing: keys pressed and things looked at and used, never by
## calling the words directly. Also the last eight typed lines, their small voices and the hold-hands dare:
##   godot --path . -- --triggerstest      (your saved memory is not touched)

var t
var seen := []           # every line shown
var policy: Callable     # answers a menu: takes the labels, returns the index to take
var typing := []
var answered := 0.0

func _process(dt: float) -> void:
	super._process(dt)
	if t == null:
		return
	if t.say_label.text != "" and (seen.is_empty() or seen[-1] != t.say_label.text):
		seen.append(t.say_label.text)
	answered -= dt
	if answered > 0.0:
		return
	if t.menu_open and policy.is_valid():
		answered = 0.25
		var i: int = policy.call(t.menu_items.map(func(m): return m[0].text))
		if i >= 0 and i < 9:
			tap((KEY_1 + i) as Key)      # its number, as you would press it
		elif i == 9:
			tap(KEY_0)
	elif t.entry.visible:
		answered = 0.25
		t.entry.text_submitted.emit(typing.pop_front() if not typing.is_empty() else "")

# was a line of this pool shown, by her or by either?
func heard(pool: Array, who := "") -> bool:
	for g in t.NAMES:
		if who != "" and g != who:
			continue
		for x in pool:
			var want: String = "%s:  %s" % [t.NAMES[g], t.fill(g, str(x))]
			if want in seen:
				return true
	return false

func extras(group: String, key: String) -> Array:
	return t.data.extra.elenwe[group][key] + t.data.extra.juniper[group][key]

# nothing else being said, and ready to notice
func hush_all() -> void:
	t._hush()
	t.react_in = 0.0
	seen = []

func expect(what: String, pool: Array, who := "", limit := 4.0) -> void:
	var spent := 0.0
	while spent < limit and not heard(pool, who):
		await wait(0.1)
		spent += 0.1
	ok(what, heard(pool, who), seen.slice(-2))

func say_pool(key: String) -> Array:
	return t.data.say.elenwe.get(key, []) + t.data.say.juniper.get(key, [])

# walk up to one of them and open her menu
func talk(who: String) -> void:
	var q: Vector3 = room.person_pos(who)
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var from := Vector2(q.x, q.z) + (c - Vector2(q.x, q.z)).normalized() * 1.0
	stand(from, Vector2(q.x, q.z))
	# look at her as a player would: she may sit low, below your eye (prompts need her on screen, FWI-77)
	var her: Vector3 = me._point_of(who)
	me.pitch = atan2(her.y - me.EYE - me.floor_y, from.distance_to(Vector2(q.x, q.z)))
	await frames(4)
	ok("talk prompt: " + who, me.target == who, me.target)
	await tap(KEY_E)

func until_free(limit := 120.0) -> void:
	var spent := 0.0
	await wait(0.5)
	while t.busy and spent < limit:
		await wait(0.25)
		spent += 0.25
	ok("the moment ends", not t.busy, "%.0f s" % spent)

# answer by the first of these words found in a label, else the last choice
func choosing(words: Array) -> Callable:
	var todo := words.duplicate()
	return func(labels: Array) -> int:
		if not todo.is_empty():
			for i in labels.size():
				if labels[i].contains(todo[0]):
					todo.pop_front()
					return i
		return labels.size() - 1

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	h = me.hands
	t = room.together
	t.tidy()
	t.ambient = true
	t.idle_in = 1e9
	t.duet_at = 1e9
	t.hello_in = {"elenwe": 1e9, "juniper": 1e9}
	h.hint_next = 1e9
	var sky = room.get_node("Sky")
	var cozy = h.cozy
	var nook = h.nook
	var fire = h.fire
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	stand(c, c + Vector2(0, 3))
	await frames(5)
	me.debug_keys = true      # 2, 3 and 5 below work the tea table, lanterns and curtains from where you stand

	# ---- weather and the hour, by their keys
	await tap(KEY_H)      # the clock is held, so only your keys change the sky
	ok("the clock is held", not sky.run)
	hush_all()
	await tap(KEY_R)
	await expect("R to a storm is remarked on", say_pool("storm"))
	ok("storm banter follows the storm", t.duets(false).any(func(b): return b.when == "storm") and t.duets(false).any(func(b): return b.when == "rain"))
	hush_all()
	sky._next_flash = minf(sky._next_flash, 1.0)      # the next flash of the storm, a little sooner
	await expect("thunder is remarked on", say_pool("thunder"), "", 6.0)
	hush_all()
	await tap(KEY_R)
	await expect("R to drizzle is remarked on", extras("weather", "drizzle"))
	ok("no storm or rain banter in drizzle", not t.duets(false).any(func(b): return b.when in ["storm", "rain"]))
	hush_all()
	await tap(KEY_R)
	await expect("R to steady rain is remarked on", extras("weather", "rain"))
	ok("rain banter but no storm banter", t.duets(false).any(func(b): return b.when == "rain") and not t.duets(false).any(func(b): return b.when == "storm"))
	ok("night banter at night", sky.tod == 0 and t.duets(false).any(func(b): return b.when == "night"))
	hush_all()
	await tap(KEY_T)
	await expect("T to dawn is remarked on", say_pool("dawn"))
	ok("dawn: morning banter, no night banter", t.duets(false).any(func(b): return b.when == "morning") and not t.duets(false).any(func(b): return b.when == "night"))
	hush_all()
	await tap(KEY_T)
	await expect("T to golden hour is remarked on", say_pool("gold"))
	ok("no night banter in the golden hour", not t.duets(false).any(func(b): return b.when == "night"))
	hush_all()
	await tap(KEY_T)
	await expect("T back to night is remarked on", say_pool("night"))

	# ---- small voices
	var before: int = t.voice.blips
	hush_all()
	await tap(KEY_5)
	await wait(1.0)
	ok("a remark is voiced with small notes", t.voice.blips > before + 3, t.voice.blips - before)
	await tap(KEY_5)
	t.voice.speak("elenwe", "abcdefghij", "[dry]")
	ok("a cue sets the pace", is_equal_approx(t.voice.rate, 0.95) and t.voice.left == 3, [t.voice.rate, t.voice.left])
	t.voice.stop()

	# ---- the lanterns, a candle, the stove
	hush_all()
	await tap(KEY_3)
	await wait(0.3)
	hush_all()
	await tap(KEY_3)
	await expect("the lanterns moving is remarked on", say_pool("lamps") + extras("room", "lampOff"))
	hush_all()
	await tap(KEY_3)
	await expect("and the other way", say_pool("lamps") + extras("room", "lampOff"))
	var sill: Dictionary = fire.candles.filter(func(x): return x.id == "sill")[0]
	# the sill is up in the kitchen bubble: coming up there has remarks of its own ("Mind the arch", then Juniper's welcome,
	# retried until it can be said), which would take the candle's turn; they are checked in bubble_check.gd
	var bubble = room.get_node_or_null("BubbleKitchen")
	if bubble != null and "welcomed" in bubble:
		bubble.up_visit = true
		bubble.welcomed = true
	await find_spot("candle_sill", near(sill.pos, 0.7))
	await wait(0.5)
	hush_all()
	await tap(KEY_E)
	hush_all()
	await tap(KEY_E)
	await expect("lighting a candle is remarked on", say_pool("candle"))
	await wait(1.6)
	fire.match_left = 8.0      # the same match, still burning
	await find_spot("candle_sill", near(sill.pos, 0.7))
	prompt("candle_sill", "pass a finger by the flame")
	hush_all()
	await tap(KEY_E)
	await expect("a finger by the flame: she warns you", t.data.extra.elenwe.reactions.pokedCandle, "elenwe")
	ok("the candle stays lit", sill.target > 0.0)
	fire.match_left = 0.0
	await find_spot("stove", Vector2(1.36, 2.45))
	await tap(KEY_E)
	hush_all()
	await tap(KEY_E)
	await expect("lighting the stove is remarked on", say_pool("stove"))
	fire.match_left = 0.0

	# ---- the reading bench, the turning shelf and the music box
	var bench: Vector3 = cozy.bench_point(0, 0.46, 1.68)
	await find_spot("seat_part", near(bench, 1.0))
	hush_all()
	await tap(KEY_E)
	await expect("pulling out the reading bench", extras("room", "read"))
	await wait(2.2)
	await find_spot("seat_part", near(bench, 1.3))
	await tap(KEY_E)
	await wait(2.2)
	var shelf: Vector3 = cozy.shelf_point(0, 1.24, 1.7)
	var den_side := Vector2(shelf.x, shelf.z) + Vector2(-1.0, 0.1)
	await find_spot("box_part", den_side)
	hush_all()
	await tap(KEY_E)
	await expect("turning the puzzle shelf", extras("room", "puzzleBox"))
	await wait(2.4)
	await find_spot("musicbox", den_side)
	hush_all()
	await tap(KEY_E)
	await expect("winding the music box", extras("room", "musicBox"))

	# ---- brewing: the kettle
	if room.parts.tea.on:
		await tap(KEY_2)
		await wait(3.2)
	hush_all()
	await tap(KEY_2)
	await expect("calling up the tea table", say_pool("tea"))
	await wait(3.2)
	await use_thing("tea_cushion", Vector2(0.72, 2.05))
	await wait(1.8)
	var table: Vector3 = h.find("brew").pos.call()
	var d: Vector3 = table - me.position
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(3)
	await tap(KEY_E)
	await frames(3)
	hush_all()
	await tap(KEY_E)
	await expect("taking up the kettle", t.data.extra.juniper.reactions.touchedKettle, "juniper")
	await tap(KEY_S)
	await wait(0.4)

	# ---- the gallery: the green book, the tin, the little music box
	me.up = true
	var lever: Vector3 = nook.lever_point()
	await find_spot("green_book", near(lever, 0.3))
	hush_all()
	await tap(KEY_E)
	await expect("tipping the green book", t.data.extra.elenwe.reactions.touchedBooks, "elenwe")
	await wait(2.5)
	await find_spot("step_through", near(nook.door_point(), 0.5))
	await tap(KEY_E)
	await wait(1.8)
	var o: Vector3 = nook.AT
	await find_spot("nook_tin", Vector2(o.x + 0.5, o.z - 0.4))
	hush_all()
	await tap(KEY_E)
	await expect("opening the tea tin", t.data.extra.juniper.reactions.touchedTea, "juniper")
	await tap(KEY_E)
	await frames(3)
	await find_spot("nook_box", Vector2(o.x - 0.5, o.z - 0.1))
	hush_all()
	await tap(KEY_E)
	await expect("the little music box", extras("room", "musicBox"))
	await find_spot("step_back", Vector2(o.x, o.z + 0.35))
	await tap(KEY_E)
	await wait(1.8)
	me.up = false
	me.floor_y = 0.0
	me.pos = c

	# ---- typed lines: the last eight, from the menu
	await wait(1.0)
	hush_all()
	t.quick = 8.0
	for i in 10:
		typing.append("line number %d" % i)
	policy = choosing(["Say something", "That's all"])
	await talk("elenwe")
	await until_free()
	ok("the last eight typed lines are kept", t.memory.said.size() == 8 and t.memory.said[0] == "line number 2" and t.memory.said[-1] == "line number 9", t.memory.said)
	typing = ["I want to die"]
	policy = choosing(["Say something", "That's all"])
	await talk("elenwe")
	await wait(1.0)
	var spent := 0.0
	# the message stays for real seconds, so the wait is by the clock too: a run with no window outruns it many times over
	var by := Time.get_ticks_msec() + 60000
	while t.busy and (spent < 90.0 or Time.get_ticks_msec() < by):
		if t.safety_open and t.safety_ready():      # it takes real seconds, then Esc
			await tap(KEY_ESCAPE)
		await wait(0.5)
		spent += 0.5
	ok("the safety message is closed and the moment ends", not t.busy and not t.safety_open, [t.busy, t.safety_open])
	ok("a line that calls for real help is not kept", not "I want to die" in t.memory.said, t.memory.said.slice(-1))

	# ---- Elenwë reads your leaves
	seen = []
	policy = choosing(["Do something together", "read your leaves", "Put the card down", "That's all"])
	await talk("elenwe")
	await until_free()
	ok("her fortune reading is read", heard(t.data.extra.elenwe.fortuneReading.map(func(f): return f.s), "elenwe"), seen.slice(-2))

	# ---- spin the bottle until the hand-holding dare comes up, then one round more
	await wait(2.0)
	seen = []
	var game := {"taken": 0, "round": 0, "held_in_next": false, "released": false, "you": false}
	t.bottle_next = "elenwe"
	policy = func(labels: Array) -> int:
		if labels[0].contains("Do something") or labels.any(func(l): return l.contains("Talk a while")):
			for i in labels.size():
				if labels[i].contains("Do something" if game.round == 0 else "That's all"):
					return i
		for i in labels.size():
			if labels[i].contains("Spin the bottle"):
				return i
		if labels[0].contains("Spin again"):
			game.round += 1
			# not left until the bottle has also picked you: the hand-holding dare can come up on the very first spin
			if game.taken > 0 and game.round > game.taken and game.you:
				return 2
			if game.taken > 0 and game.round == game.taken:      # the round her hand is still in yours
				t.bottle_next = "juniper"
			elif not game.you:
				t.bottle_next = "you"
				game.you = true
			else:
				t.bottle_next = "juniper" if game.taken > 0 else "elenwe"
			return 0
		for i in labels.size():
			if labels[i].contains("Hold my hand for a round") and game.taken == 0:
				game.taken = game.round + 1
				return i
		for i in labels.size():
			if labels[i].contains("Pass this one"):
				return i
		return labels.size() - 1
	t.quick = 6.0
	await talk("elenwe")
	await wait(1.0)
	spent = 0.0
	while t.busy and spent < 400.0:
		if game.taken > 0 and t.bottle_round == game.taken + 1:
			if t.folk.figures.elenwe.hands != null:
				game.held_in_next = true
		if game.held_in_next and heard(t.data.bottle.elenwe.handsAfter, "elenwe"):
			game.released = true
		await wait(0.1)
		spent += 0.1
	ok("the hand-holding dare came up", game.taken > 0, game)
	ok("she says so as she takes your hand", heard(t.data.extra.elenwe.reactions.handHeld, "elenwe"), seen.slice(-3))
	ok("her hand is still in yours the next round", game.held_in_next, game)
	ok("and she lets go at the end of it", game.released and t.folk.figures.elenwe.hands == null and t.held_hands.is_empty(), game)
	ok("a giggle when the bottle picks you", t.voice.giggles > 0, t.voice.giggles)

	# ---- bed
	await wait(3.0)
	policy = Callable()
	t.quick = 1.6
	me.pos = c + Vector2(-1.5, 0.0)
	me.yaw = PI / 2
	me.pitch = -0.4
	await wait(0.5)
	ok("bed prompt", me.target == "bed", me.target)
	hush_all()
	await tap(KEY_E)
	await expect("getting into bed: a word about the bed", extras("room", "sleep"), "", 40.0)
	ok("you are in bed", t.in_bed)
	print("TRIGGERS CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
