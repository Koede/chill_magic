extends Node
## Checks the words: the pack's pools, hearts and names, what they remember, small talk, the two of them talking, bedtime,
## goodbyes, stories and every one of the pack's dares: godot --path . -- --dialoguetest   (your saved memory is not touched)

@onready var room = get_parent()
var t
var bad := 0
var queue := []          # answers to give, in order; anything else takes the first option
var seen := []           # every line shown
var titles := []         # every menu's labels

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

var answered := 0.0
func _process(dt: float) -> void:
	if t == null:
		return
	if t.say_label.text != "" and (seen.is_empty() or seen[-1] != t.say_label.text):
		seen.append(t.say_label.text)
	answered -= dt
	if t.menu_open and answered <= 0.0:
		answered = 0.15
		titles.append(t.menu_items.map(func(i): return i[0].text))
		if not queue.is_empty():
			var want = queue[0]
			for item in t.menu_items:
				if str(item[1]) == str(want) or item[0].text.contains(str(want)):
					queue.pop_front()
					t.chosen.emit(item[1])
					return
		t.chosen.emit(t.menu_items[0][1])
	elif t.entry.visible and answered <= 0.0:
		answered = 0.15
		t.chosen.emit(queue.pop_front() if not queue.is_empty() else "")

func heard_line(part: String) -> bool:
	return seen.any(func(s): return s.to_lower().contains(part.to_lower()))

# was any line of this pool said by anyone?
func said_from(pools: Array) -> bool:
	for who in t.NAMES:
		for list in pools:
			for x in list:
				if heard_line(t.fill(who, str(x))):
					return true
	return false

func fresh() -> void:
	t.memory = {"elenwe": {"love": 0, "kisses": 0}, "juniper": {"love": 0, "kisses": 0}, "nights": 0, "flags": {}, "facts": [], "visits": 0, "last": 0.0, "days": 0, "streak": 0, "day": "", "remember": true}
	t.tidy()
	t.pet_kept.clear()
	t.used.clear()
	t.topics_said.clear()
	t.asked = false
	t.shared = false
	t.comforted = false
	t.share = {}

func moment(name_: String, what: Callable, limit := 60.0, own := false) -> void:
	var done := {"yes": false}
	var run := func():
		if not own:
			t._begin()
		await what.call()
		if not own:
			for n in t.NAMES:
				if room.folk.figures[n].mode.begins_with("scene"):
					t.folk.scene_release(n)
			t._end()
		done.yes = true
	seen = []
	run.call()
	var spent := 0.0
	while not done.yes and spent < limit:
		await wait(0.2)
		spent += 0.2
	ok(name_ + " finishes", done.yes, "%.0f s" % spent)

func every_string(x, into: Array) -> void:
	if x is String:
		into.append(x)
	elif x is Array:
		for y in x:
			every_string(y, into)
	elif x is Dictionary:
		for k in x:
			every_string(x[k], into)

func _ready() -> void:
	await wait(1.5)
	t = room.together
	t.quick = 8.0
	fresh()
	var E := "elenwe"
	var J := "juniper"
	var me = room.player

	# --- the words themselves
	var pools := {"say": t.data.say, "extra": t.data.extra, "duo": t.data.duo.banter, "bed": t.data.duo.bedtime, "greet": t.data.when, "gaps": t.data.gaps}
	var strings := []
	every_string(pools, strings)
	var left := []
	for s in strings:
		var f: String = t.fill(E, s.replace("{t}", "x").replace("{n}", "2"))
		if f.contains("{") or f.contains("}"):
			left.append(s)
	ok("no placeholder is left in any line", left.is_empty(), [strings.size(), left.slice(0, 3)])
	var guilt: Array = strings.filter(func(s): return t.data.memory.noGuilt.avoid.any(func(a): return s.to_lower().contains(a.to_lower())))
	ok("no line makes you feel you owe them time", guilt.is_empty(), guilt.slice(0, 3))
	ok("both have their whole pack", t.data.say.elenwe.idle.size() > 60 and t.data.say.juniper.idle.size() > 60 and t.data.when.elenwe.morning.size() >= 10 and t.data.extra.juniper.stories.size() == 6 and t.data.tales.size() == 12 and t.data.duo.banter.size() >= 38, [t.data.say.elenwe.idle.size(), t.data.say.juniper.idle.size()])

	# --- lines kept for certain hearts
	var gated: String = ""
	for s in t.data.say.elenwe.idle:
		if t.data.gates.has(s) and int(t.data.gates[s].min) >= 3:
			gated = s
			break
	var early := true
	for i in 300:
		var x: String = t.pick(t.data.say.elenwe.idle, "gatecheck")
		if not t.fits(x):
			early = false
	ok("a line for later hearts waits for them", gated != "" and early and not t.fits(gated), gated)
	t.memory.elenwe.love = 100.0
	ok("and is allowed when you have them", t.fits(gated) or int(t.data.gates[gated].max) < 5)

	# --- hearts: points, the daily cap, never lower
	fresh()
	for i in 12:
		t.gain(E, 4)
	ok("a day's hearts are capped", t.memory.elenwe.pts == 8.0 and t._level(E) == 1, [t.memory.elenwe.pts, t.memory.elenwe.love])
	t.memory.today.day = "2000-01-01"
	for i in 12:
		t.gain(E, 4)
	ok("another day adds more", t.memory.elenwe.pts == 16.0 and t._level(E) == 1, t.memory.elenwe.pts)
	t.memory.juniper = {"love": 41.0, "kisses": 0}
	t.tidy()
	ok("an older save keeps its hearts", t._level(J) == 2 and t.memory.juniper.love >= 41.0 and t.memory.juniper.pts >= 20.0, t.memory.juniper)

	# --- names
	fresh()
	var name0: String = t.pet(E)
	ok("one pet name for the evening", name0 in t.data.companions.elenwe.petNames[0].names and t.pet(E) == name0, name0)
	t.memory.name = "Robin"
	ok("your name is used", t.fill(E, "{you}, and {other}") == "Robin, and Juniper", t.fill(E, "{you}, and {other}"))
	t.said_now = "your exam"
	ok("{said} is capitalised where it starts a sentence", t.fill(E, "{said}. About {said}.") == "Your exam. About your exam.", t.fill(E, "{said}. About {said}."))
	fresh()
	queue = ["  Robin<> "]
	await moment("asking your name", t.ask_name, 30.0, true)
	ok("they ask your name and keep it", t.memory.name == "Robin" and heard_line("Robin"), t.memory.name)
	fresh()
	queue = [""]
	await moment("keeping it to yourself", t.ask_name, 30.0, true)
	ok("you may keep it to yourself", t.memory.name == "" and t.memory.flags.has("askedName"))

	# --- what you tell them
	fresh()
	await moment("telling", func(): await t.heard(E, "I have a work deadline tomorrow"))
	ok("the fact is kept in your words", t.memory.facts.size() == 1 and t.memory.facts[0].said == "the work thing" or t.memory.facts[0].said.begins_with("your work"), t.memory.facts)
	ok("the other one will hear of it", not t.share.is_empty())
	await moment("sad", func(): await t.heard(J, "I'm feeling so lonely"))
	ok("a low mood is noticed and both answer", t.memory.mood == "hard" and t.comforted and said_from([t.data.duo.comfortTogether.closing.elenwe]), t.memory.mood)
	t.share.t = 0.0
	t.ambient = true
	seen = []
	t.duet(false)
	await wait(0.2)
	ok("one passes it on to the other", said_from([t.data.duo.shareFacts.passedOn.juniper]), seen)
	t.ambient = false
	t.talking = 0.0
	# asking after it, and a milestone
	var now := Time.get_unix_time_from_system()
	for f in t.memory.facts:
		f.due = now - 60.0
	t.memory.facts = t.memory.facts.slice(0, 1)
	t.memory.visits = 5
	t.asked = false
	queue = ["It went well"]
	await moment("asking after it", func(): await t.recall("days"))
	ok("a milestone is celebrated once", "visits5" in t.memory.miles and said_from([[t.data.memory.milestones.list[0].elenwe, t.data.memory.milestones.list[0].juniper]]), t.memory.miles)
	ok("good news is answered", t.memory.facts[0].state == "closed" and t.memory.mood == "good" and said_from([t.data.extra.elenwe.news.good]), t.memory.facts)
	t.asked = false
	await moment("a mood remembered", func(): await t.recall("day"))
	ok("how you seemed is remarked on", t.memory.mood == "" and said_from([t.data.memory.greetings.withMood.good.elenwe, t.data.memory.greetings.withMood.good.juniper]), seen)
	t.memory.name = "Robin"
	queue = ["list", "Never mind"]
	await moment("what you keep", func(): await t.memory_menu(E))
	ok("they read back what they keep", heard_line("your name") and heard_line("deadline"), seen)
	queue = ["all", "Yes, forget everything"]
	await moment("forget everything", func(): await t.memory_menu(J))
	ok("everything is forgotten", t.memory.facts.is_empty() and t.memory.name == "" and t.memory.miles.is_empty() and t.memory.elenwe.love == 0.0)
	queue = ["stop"]
	await moment("don't remember", func(): await t.memory_menu(E))
	await moment("told while off", func(): await t.heard(E, "I have an exam"))
	ok("nothing is kept when you say so", not t.memory.remember and t.memory.facts.is_empty())
	t.memory.nights = 2
	await moment("third night", t.sleep, 60.0)
	ok("nights are counted aloud", heard_line("3 nights") or heard_line("3 sleepovers"), seen.slice(-2))

	# --- small talk
	fresh()
	t.ambient = true
	var quiet := func():
		t._hush()
		t.react_in = 0.0
		seen = []
	for ev in ["sky", "skyShut", "shut", "shutOpen", "tea", "lamps", "lampsOff", "candle", "stove", "storm", "dawn", "gold", "night", "trap", "weather.fog", "weather.snow", "weather.wind", "weather.clear"]:
		quiet.call()
		t.noticed(ev)
		ok("noticed: " + ev, t.talking > 0.0 and t.say_label.text != "", t.say_label.text.left(60))
	quiet.call()
	room.flip("sky")
	await wait(0.1)
	ok("moving a piece of the room draws a remark", t.talking > 0.0, t.say_label.text.left(60))
	room.flip("sky")
	quiet.call()
	me.pos = Vector2(room.data.centre[0], room.data.centre[2])
	me.yaw = PI * 0.9
	t.duet_at = t.clock + 9999.0
	t.idle_in = 0.0
	await wait(0.2)
	ok("idle remarks come on their own", said_from([t.data.say.elenwe.idle, t.data.say.juniper.idle, t.data.late.elenwe, t.data.late.juniper]), seen)
	t.idle_in = 999.0
	for who in [E, J]:
		quiet.call()
		var q: Vector3 = room.person_pos(who)
		me.pos = Vector2(q.x, q.z).lerp(Vector2(room.data.centre[0], room.data.centre[2]), 0.5)
		var d: Vector3 = t.eyes_of(who) - Vector3(me.pos.x, 1.62, me.pos.y)
		me.yaw = atan2(-d.x, -d.z)
		me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		t.hello_in[who] = 0.0
		t.hello_in[t.other(who)] = 999.0
		await wait(1.5)
		ok("looking long at %s gets a word" % who, heard_line(t.NAMES[who] + ":"), seen)
	me.pos = Vector2(room.data.centre[0], room.data.centre[2])
	t.hello_in = {E: 999.0, J: 999.0}

	# --- the two of them
	quiet.call()
	var ids := {}
	var ran := 0
	for i in 60:
		t.duet_at = 0.0
		t.talking = 0.0
		while t.duet_on:
			await wait(0.1)
		var before: int = t.duets_heard.size()
		if not t.duet(false):
			break
		ran += int(t.duets_heard.size() > before)
		t.quick = 60.0
	while t.duet_on:
		await wait(0.1)
	t.quick = 8.0
	ok("they talk to each other, never the same twice", ran >= 8 and ran == t.duets_heard.size(), ran)
	t.did = {"what": "afterKiss", "t": t.clock}
	t.duets_heard.clear()
	ok("they remark on what was just done", t.duets(false).any(func(b): return b.when == "afterKiss"))
	ok("bed talk stays for bed", t.duets(true).all(func(b): return b.when in ["any", "bed", "sleepy", "afterKiss"]), t.duets(true).size())
	t.duet_at = t.clock + 9999.0

	# --- bedtime, goodbyes, stories, stars, gifts
	await wait(0.5)
	t.get_into_bed()
	await wait(2.5)
	ok("you are in bed", t.in_bed)
	var bed: Dictionary = t.data.duo.bedtime
	ok("they talk as you get in", seen.any(func(s): return bed.gettingIn.any(func(w): return w.any(func(b): return s.contains(t.fill(b[0], b[1]))))), seen)
	t.talking = 0.0
	while t.duet_on:
		await wait(0.1)
	for stage in ["lamps", "tucked", "lullaby", "goodnight"]:
		await moment("bedtime: " + stage, func(): await t.tuck_extra(stage), 60.0)
		ok("something is said: " + stage, seen.size() > 0, seen.slice(0, 1))
	queue = ["Stay awake"]
	await moment("tucked in", t.tuck_in, 80.0)
	await moment("up again", t.get_up, 20.0, true)
	await wait(1.0)
	await moment("goodbye", t.goodbye, 30.0, true)
	ok("they say goodbye", seen.size() > 0 and not t.busy, seen)
	await moment("Juniper's story", func(): await t.tell_story(J), 80.0)
	ok("Juniper tells one of her own", t.data.extra.juniper.stories.any(func(s): return heard_line(s.title)), seen.slice(0, 2))
	await moment("stars", t.stargaze, 80.0)
	ok("they talk about the stars", said_from([t.data.extra.elenwe.constellations, t.data.extra.elenwe.starsTalk, t.data.extra.elenwe.starsSleepy, t.data.extra.juniper.constellations, t.data.extra.juniper.starsTalk, t.data.extra.juniper.starsSleepy]), seen.slice(-1))
	seen = []
	t.take("violet")
	await wait(1.0)
	ok("picking the violet is noticed", said_from([t.data.extra.juniper.reactions.touchedViolet]), seen)
	t.violet = false
	t.talking = 0.0
	t.with_who = ""
	t.jealous_said = false
	for i in 3:
		queue = ["bye"]
		await moment("a long while with Elenwë %d" % i, func(): await t.talk_to(E), 30.0, true)
	await wait(0.2)
	ok("Juniper waves you on, once", t.jealous_said and said_from([t.data.extra.juniper.jealous]), seen)
	t.ambient = false
	t.talking = 0.0

	# --- the pack's dares
	t.memory.elenwe.love = 100.0
	t.memory.juniper.love = 100.0
	ok("her dares join the game", t.dare_pool(E).size() == t.DARES.size() + t.data.duo.dares.list.size() and t.pack_for_you.size() > 5, [t.dare_pool(E).size(), t.pack_for_you.size()])
	var braces: Array = t.dare_pool(E).filter(func(d): return str(d.label).replace("{other}", "x").contains("{"))
	ok("dare labels read cleanly", braces.is_empty(), braces)
	t.quick = 20.0
	if not room.parts.tea.on:
		room.flip("tea")
	var at_table := func():
		t.at_table = {}
		for n in t.NAMES:
			t.folk.scene_take(n)
		await t.scoot(E, "own")
		await t.scoot(J, "own")
	var i := 0
	for id in t.pack_list:
		var who: String = [E, J][i % 2]
		i += 1
		await moment("dare " + id, func():
			await at_table.call()
			await t.run_dare(id, who), 60.0)
		ok("she says it: " + id, heard_line(t.fill(who, t.pack_list[id][who]["do"])))
	for n in t.pack_for_you.size():
		queue = ["Do it"]
		await moment("your dare %d" % n, func():
			await at_table.call()
			await t.your_dare(t.YOURS + n), 60.0)
	await moment("passing", func(): await t.dare_passed(J))
	ok("passing is answered kindly", said_from([t.data.duo.dares.pass.juniper]), seen)

	# --- the talk menu
	titles = []
	queue = ["bye"]
	await moment("menu", func(): await t.talk_to(E), 30.0, true)
	var labels: String = "|".join(PackedStringArray(titles[0])) if not titles.is_empty() else ""
	ok("the whole menu is there", ["Talk a while", "Flirt with her", "Hold her", "Kiss her", "Pat her head", "Dance with her", "Do something together", "Stay close to me", "Say something", "That's all"].all(func(w): return labels.contains(w)), labels)
	var replies := {}
	for n in 12:
		replies[await t.answer(E, "you are beautiful")] = true
	ok("a compliment has her own answers", t.data.complimented.elenwe.any(func(s): return replies.has(s)), replies.size())
	print("DIALOGUE CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
