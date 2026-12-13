extends "res://scripts/together.gd"
## More of the web room's company, on top of the menu and the bed: what they remember between visits, the greeting at
## the door and the run-up hugs, tea-leaf fortunes, stargazing, the two gifts and spin the bottle. Ported from web/bedroom/playable.html and
## its companions pack, with their lines (data/together.json). Everyone is an adult; fond and flirtatious, never more.

# what can be picked up
const HAIRPIN_AT := Vector3(-2.71, 0.8, 1.365)
const VIOLET_AT := Vector3(-2.95, 1.4, 1.65)
var TABLE := Vector3(1.36, 0.42, 2.1)      # the tea table top; scripts/bubble_kitchen.gd moves it up
var TURN := 0.0                             # and turns it, by this many degrees
const Stage := preload("res://scripts/bottle_stage.gd")
const PairKiss := preload("res://scripts/pair_kiss.gd")
const OwnBody := preload("res://scripts/own_body.gd")
const HUG_AT := 0.72          # metres from your eyes to where she stands: near enough to hold you, her face not in yours
const HELLO_AT := 1.15        # metres: near enough to say hello, not near enough to hold you (no hug unless you ask)
# words that would have them reaching for you: kept out of a hello, which has no hug in it. A hug only when you ask for
# one, with G or "Hold her" (Forest, 11 Dec 2026)
const HUG_WORDS := ["hug", "hold", "arms", "squeeze", "come here", "closer", "let go", "don't move"]
const HUG_REACH := 0.44       # her wrists stop this far in front of your eyes, and below them: never past the camera
const CRISIS := "\\b(kill(ing)? myself|suicid\\w*|end (it all|my life)|take my (own )?life|self[- ]?harm\\w*|cut(ting)? myself|want to die|wanna die|don'?t want to (live|be alive|exist|be here any ?more)|better off (dead|without me)|no reason to live|hurt(ing)? myself on purpose)\\b"
const REAL := {"elenwe": "I am going to step out of the story for a moment, because this matters more than any game. You matter. Please reach someone you trust tonight, or call a crisis line or your local emergency number now. I am a character in a tower. They are real people, and they can help.",
	"juniper": "Hey. I'm stopping the game for a second, because this is real, and you matter. Please talk to someone you trust right now, or call a crisis line or your local emergency number. I'm a character in a tower. They're real people, and they can actually help. Please."}
const HINT := {"elenwe": "And if you would ever rather I forgot a thing, only say so. I shall forget it gladly.", "juniper": "Oh! And if you ever want me to forget stuff, just say! I'm great at forgetting! Ask the kettle!"}
const LATER := {"elenwe": "Then I shall ask another day, and only if you like.", "juniper": "Okay! Another day! No rush! Zero rush!"}
const ORDER := ["good", "exam", "work", "school", "trip", "friend", "pet", "family", "unwell", "lonely", "sad", "worry", "sleep", "hobby"]
const MORE_WORDS := {"unwell": ["a cold", "my cold", "in pain", "hurts"], "lonely": ["all alone", "so alone", "feel alone", "i'm alone", "im alone"], "sad": ["feeling down", "feel down", "so down", "bit down"], "trip": ["moving house", "moving out", "moving in"], "hobby": ["go running", "went running", "a run"]}
const SKIP_WORDS := ["down", "cold", "finished", "won", "proud", "running", "moving", "hurt", "pain", "alone", "mate"]

var topics_said := {}
var asked := false
var violet := false
var hairpin_meshes := []
var cup: Node3D
var bottle: Node3D
var own_body: Node3D        # you, sitting on your cushion for the bottle (scripts/own_body.gd)
var girls: Node            # scripts/pair_kiss.gd between Elenwë and Juniper, made the first time they kiss each other
var stage: Node             # moves the tea things out of the bottle game's way (scripts/bottle_stage.gd)
var hugs: Dictionary        # data/hug_lines.json
var stars: MultiMeshInstance3D
var bottle_round := 0
var held_until := {}         # who -> the round she stays beside you until
var held_hands := {}         # who -> her hand is in yours
var bottle_next := ""        # the self-check names where the next spin lands
var at_table := {}           # who -> "own", "close" or "beside"
var seat_deg := {"elenwe": 85.0, "juniper": 205.0, "you": 325.0}

# The pin on the middle pillow was a bare thread of a mesh and read as a stray line (playtest 7 Dec, item 4). It lies as it
# did, but is now a real hairpin: two thin silver prongs and a small silver wren on the head of it, with a catchlight.
func _make_pin() -> void:
	if hairpin_meshes.is_empty():
		return
	var olds: Array = hairpin_meshes.duplicate()
	var group: Node3D = olds[olds.size() - 1].get_parent()      # the pin's own group, which moves with the pillow it lies on
	var dir := Vector3.RIGHT
	var up := Vector3.UP
	var side := dir.cross(up).normalized()
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(0.86, 0.87, 0.9)
	silver.metallic = 0.85
	silver.roughness = 0.28
	silver.emission_enabled = true      # a faint catchlight, so it shows from across the bed
	silver.emission = Color(0.8, 0.85, 1.0)
	silver.emission_energy_multiplier = 0.25
	var holder := Node3D.new()
	group.add_child(holder)
	holder.global_transform = Transform3D(Basis(dir, up, side), HAIRPIN_AT + Vector3(0, 0.006, 0))
	var parts := []
	for z in [-0.0075, 0.0075]:      # the two prongs, a little apart, lying along the pin
		var c := CylinderMesh.new()
		c.height = 0.1
		c.top_radius = 0.0017
		c.bottom_radius = 0.0017
		c.radial_segments = 6
		c.rings = 1
		parts.append([c, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.0, 0.0, z))])
	var body := SphereMesh.new()      # the wren: round body, head, tail up, a short beak
	body.radius = 0.0105
	body.height = 0.021
	body.radial_segments = 10
	body.rings = 5
	parts.append([body, Transform3D(Basis().scaled(Vector3(1.35, 0.95, 0.9)), Vector3(0.056, 0.0085, 0.0))])
	var head := SphereMesh.new()
	head.radius = 0.0068
	head.height = 0.0136
	head.radial_segments = 8
	head.rings = 4
	parts.append([head, Transform3D(Basis(), Vector3(0.072, 0.0135, 0.0))])
	var beak := CylinderMesh.new()
	beak.height = 0.009
	beak.top_radius = 0.0
	beak.bottom_radius = 0.0025
	beak.radial_segments = 6
	beak.rings = 1
	parts.append([beak, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.0805, 0.0135, 0.0))])
	var tail := BoxMesh.new()
	tail.size = Vector3(0.014, 0.003, 0.009)
	parts.append([tail, Transform3D(Basis(Vector3.BACK, 0.7), Vector3(0.04, 0.0135, 0.0))])
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.material_override = silver
		holder.add_child(mi)
		mi.transform = p[1]
		hairpin_meshes.append(mi)
	for o in olds:      # the bare thread of a mesh is out of the list: only the new pin comes and goes
		o.visible = false
		hairpin_meshes.erase(o)

func setup(r) -> void:
	super.setup(r)
	for k in ["flags", "facts"]:
		if not memory.has(k):
			memory[k] = {} if k == "flags" else []
	for k in {"visits": 0, "last": 0.0, "days": 0, "streak": 0, "day": "", "remember": true}:
		if not memory.has(k):
			memory[k] = {"visits": 0, "last": 0.0, "days": 0, "streak": 0, "day": "", "remember": true}[k]
	for c in room.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if (mi.global_transform * mi.get_aabb().get_center()).distance_to(HAIRPIN_AT) < 0.07 and mi.get_aabb().get_longest_axis_size() < 0.25:
			hairpin_meshes.append(mi)
	_make_pin()
	if memory.flags.has("pin"):
		for m in hairpin_meshes:
			m.visible = false
	_props()
	hugs = JSON.parse_string(FileAccess.get_file_as_string("res://data/hug_lines.json"))
	stage = Stage.new()
	add_child(stage)
	stage.setup(self, room, bottle)
	var testing := Slot.testing(self)
	if not testing and not Engine.has_meta("greeted"):
		Engine.set_meta("greeted", true)
		greet.call_deferred()

func noted(what: String) -> void:
	memory.flags.did = what
	memory.flags.didAt = Time.get_unix_time_from_system()
	save()

func _mat(colour: Color, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	return m

func _cyl(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi

func _props() -> void:
	cup = Node3D.new()
	_cyl(cup, 0.036, 0.024, 0.05, Vector3.ZERO, _mat(Color(0.945, 0.918, 0.847), 0.35))
	_cyl(cup, 0.031, 0.031, 0.002, Vector3(0, 0.026, 0), _mat(Color(0.23, 0.14, 0.07), 0.2))
	cup.visible = false
	room.add_child(cup)
	# a cordial bottle for the game, lying along its own x so that turning it points the neck
	bottle = Node3D.new()
	var glass := _mat(Color(0.17, 0.43, 0.29, 0.85), 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tip := Node3D.new()
	tip.rotation.z = -PI / 2
	bottle.add_child(tip)
	_cyl(tip, 0.034, 0.034, 0.12, Vector3(0, -0.05, 0), glass)
	_cyl(tip, 0.012, 0.03, 0.05, Vector3(0, 0.035, 0), glass)
	_cyl(tip, 0.012, 0.012, 0.045, Vector3(0, 0.08, 0), glass)
	_cyl(tip, 0.011, 0.011, 0.02, Vector3(0, 0.112, 0), _mat(Color(0.6, 0.45, 0.28), 1.0))
	_cyl(tip, 0.0346, 0.0346, 0.045, Vector3(0, -0.05, 0), _mat(Color(0.9, 0.85, 0.72), 0.9))
	bottle.position = TABLE + Vector3(0, 0.03, 0)
	bottle.visible = false
	room.add_child(bottle)
	# stars above the opened roof
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/glow.gdshader")
	sm.set_shader_parameter("tint", Vector3(0.8, 0.86, 1.0))
	sm.set_shader_parameter("strength", 2.5)
	sm.set_shader_parameter("sharpness", 1.5)
	q.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 420
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var up := rng.randf_range(0.45, 1.0)
		var dir := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		var s := rng.randf_range(0.35, 1.2) if i > 12 else 2.2
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(room.data.centre[0], 2.0, room.data.centre[2]) + dir * 24.0))
	stars = MultiMeshInstance3D.new()
	stars.multimesh = mm
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.visible = false
	room.add_child(stars)

func _process(dt: float) -> void:
	super._process(dt)
	if stars != null:
		stars.visible = room.parts.sky.t > 0.35

# ---------------------------------------------------------------- the menu's second page, and things you can pick up
func together_more(who: String) -> void:
	var f: Dictionary = memory.flags
	var options := []
	if who == "juniper":
		options.append(["Have her read your tea leaves", "tea"])
		if violet:
			options.append(["Give her the violet", "violet"])
	else:
		options.append(["Ask her to read to you", "read"])
		if f.has("pinGiven"):
			options.append(["Ask after her hairpin", "pin"])
		elif f.has("pin"):
			options.append(["Give her the silver hairpin", "pin"])
	options.append_array(extra_options(who))
	options.append_array([["Look at the stars together", "stars"], ["Spin the bottle, all three of us", "bottle"], ["What you remember about me…", "mem"], ["Never mind", null]])
	var c = await choose("Together", options)
	match c:
		"tea":
			await tea_fortune()
		"read":
			await read_aloud()
			noted("read")
		"violet":
			await give_violet()
		"pin":
			await give_hairpin()
		"stars":
			await stargaze()
		"bottle":
			await spin_bottle()
		"mem":
			await memory_menu(who)
		_:
			if c != null:
				await extra_choice(who, c)

# more for the second page, more dares and what is said when you pass: filled in by scripts/together_chatter.gd
func extra_options(_who: String) -> Array:
	return []

func extra_choice(_who: String, _id) -> void:
	pass

func dare_pool(_who: String) -> Array:
	return DARES

func pack_dare(_id: String, _who: String) -> void:
	pass

func dare_passed(who: String) -> void:
	await line(who, "Pass, then. No harm done.")

func giggle(_who: String) -> void:
	pass

func held_line(_who: String) -> void:
	pass

# her hand stays in yours into the next round (the web room's bhold)
func hold_for_a_round(who: String) -> void:
	held_hands[who] = true
	held_until[who] = bottle_round + 1
	folk.figures[who].hands = hold_hand(who)
	face(who, "blush", 0.7)
	await held_line(who)
	await wait(0.8)

func your_count() -> int:
	return YOURS

func pack_yours(_n: int) -> void:
	pass

func things() -> Array:
	var out := []
	if not memory.flags.has("pin"):
		out.append({"id": "hairpin", "pos": HAIRPIN_AT, "range": 2.6, "label": "pick up the hairpin"})
	if not violet:
		out.append({"id": "violet", "pos": VIOLET_AT, "range": 3.3, "label": "pick a violet from the jar"})
	return out

func take(id: String) -> void:
	if id == "hairpin":
		memory.flags.pin = 1
		for m in hairpin_meshes:
			m.visible = false
		save()
		you(data.gift.pinFound[0])
	elif id == "violet":
		violet = true
		you(pick(data.gift.vioFound, "vf"))

func dance(who: String) -> void:
	await super.dance(who)
	noted("dance")

# ---------------------------------------------------------------- talk, and what they keep of it
func chat(who: String) -> void:
	var list: Array = data.say[who].chat
	var first: bool = not used.has(who + "day")
	var t: Dictionary = list[0] if first else pick(list.slice(1), who + "chat")
	used[who + "day"] = true
	for a in t.a:
		await line(who, a)
	if not t.has("ask"):
		await fond(who, 1)
		return
	var options := []
	for o in t.ask:
		options.append([o[0], o])
	var r = await choose("", options)
	if r == null:
		return
	if first:
		# "how was your day": they ask after it next time
		if data.after.has(r[0]) and memory.remember:
			memory.flags.dayWas = r[0]
		else:
			memory.flags.erase("dayWas")
		save()
	await you(r[0])
	await line(who, r[1])
	await fond(who, int(r[2]))

func answer(who: String, text: String) -> String:
	if await heard(who, text):
		return ""
	return await super.answer(who, text)

func _found(pattern: String, text: String) -> RegExMatch:
	return RegEx.create_from_string(pattern).search(text)

func topic_of(text: String) -> Dictionary:
	if _found("\\b(i|i'm|im|i've|ive|i'll|i'd|my|me|we|we're|we've|our|myself)\\b", text) == null or _found("\\?\\s*$", text) != null:
		return {}
	var grief := _found("\\b(passed (away|on)|died|dying|funeral|lost my|put (him|her|them) (down|to sleep))\\b", text)
	if grief != null:
		return {"id": "sad", "word": "", "at": grief.get_start()}
	var table := {}
	for t in data.memory.topics:
		table[t.id] = t
	for id in ORDER:
		if not table.has(id):
			continue
		var words: Array = table[id].keywords.filter(func(w): return not w in SKIP_WORDS) + MORE_WORDS.get(id, [])
		words.sort_custom(func(a, b): return a.length() > b.length())
		var m := _found("\\b(" + "|".join(PackedStringArray(words.map(func(w): return str(w).to_lower()))) + ")\\b", text)
		if m == null:
			continue
		if id in ["family", "friend", "pet"] and _found("\\b(hospital|sick|ill|dying|died|dead|death|funeral|cancer|operation|surgery|accident|fight|fought|argument|argued|divorce|broke up|break ?up|left me|hates?|angry|worried|scared|missing|ran away)\\b", text) != null:
			return {"id": "sad", "word": "", "at": m.get_start()}
		return {"id": id, "word": m.get_string(1), "at": m.get_start()}
	return {}

# how they name the thing when they come back to it
func noun(id: String, k: String) -> String:
	if k == "":
		return "that"
	match id:
		"work": return "the work thing" if k == "work" else "your " + k
		"school": return "the studying" if k.begins_with("stud") else (k if k in ["school", "uni", "university", "college"] else "your " + k)
		"exam", "family": return "your " + k
		"friend": return "seeing your " + k if k in ["friend", "friends"] else ("the party" if k == "party" else "catching up")
		"pet": return "your " + k.trim_prefix("my ")
		"unwell": return "feeling " + k if k in ["sick", "ill"] else "your " + k.trim_prefix("a ").trim_prefix("my ")
		"worry": return "what was worrying you"
		"hobby": return "running" if k.contains("run") else ("the garden" if k == "garden" else k)
		"trip": return "the travelling" if k.begins_with("travel") else ("the move" if k.begins_with("mov") else "your " + k)
		"good": return "your good news"
	return "that"

func _clause(raw: String, at: int) -> String:
	var a := at
	var b := at
	while a > 0 and not raw[a - 1] in ".!?;\n":
		a -= 1
	while b < raw.length() and not raw[b] in ".!?;\n":
		b += 1
	return raw.substr(a, b - a).strip_edges().left(80).replace("<", " ").replace(">", " ")

func _topic(id: String) -> Dictionary:
	for t in data.memory.topics:
		if t.id == id:
			return t
	return {}

# looks over what you typed: real danger stops the play; a request to forget opens that menu; an everyday topic is kept
func heard(who: String, raw: String) -> bool:
	var t := raw.to_lower().replace("‘", "'").replace("’", "'")
	if _found(CRISIS, t) != null:
		glow_to = 0.0
		face(who, "blush", 0.0)
		await show_safety(REAL[who])
		return true
	if _found("\\b(forget (what|everything|all|that|about)|(don't|do not|stop) remember(ing)?|what do you (remember|know) about me)\\b", t) != null:
		await memory_menu(who)
		return true
	if not memory.remember:
		return false
	var found := topic_of(t)
	if found.is_empty():
		return false
	var top := _topic(found.id)
	var now := Time.get_unix_time_from_system()
	var fresh: bool = not topics_said.has(found.id)
	var said_as := noun(found.id, found.word)
	var kept = null
	for f in memory.facts:
		if f.topic == found.id and f.state == "open" and now - f.ts < 172800.0:
			kept = f
	if kept != null:
		kept.text = _clause(raw, found.at)
		kept.said = said_as
	elif fresh:
		memory.facts.append({"topic": found.id, "text": _clause(raw, found.at), "said": said_as, "ts": now, "due": now + float(top.get("callbackAfterHours", 720)) * 3600.0, "by": who, "state": "open", "skips": 0})
		while memory.facts.size() > 24:
			memory.facts.pop_front()
	else:
		return false
	topics_said[found.id] = true
	save()
	var ack: Array = top[who].get("ack", [])
	if not fresh or ack.is_empty():
		return false
	await line(who, str(pick(ack, "ack" + found.id + who)).replace("{said}", said_as))
	await fond(who, 3)
	if not memory.flags.has("memTold"):
		memory.flags.memTold = 1
		save()
		await line(who, HINT[who])
	return true

func memory_menu(who: String) -> void:
	var words: Dictionary = data.memory.forget
	await line(who, _one(words[who].get("asked"), "Of course. It is yours to give and yours to take back."))
	for round_ in 4:
		var c = await choose("What they remember", [["What do you remember about me?", "list"], ["Please forget what I told you", "facts"], ["Forget everything", "all"],
			["Don't remember things" if memory.remember else "You can remember things again", "stop" if memory.remember else "start"], ["Never mind", null]])
		if c == null:
			return
		if c == "list":
			var kept: Array = memory.facts.slice(maxi(0, memory.facts.size() - 4)).map(func(f): return "“%s”" % f.text)
			var text := ("This is what I have kept: " if who == "elenwe" else "Okay! Here's what I've got: ") + "; ".join(PackedStringArray(kept)) + "."
			if kept.is_empty():
				text = "Nothing yet but your footsteps, and how you take your tea." if who == "elenwe" else "Nothing yet! Blank page! Well. I know you like the good cushion."
			await line(who, text, 5.0)
			continue
		if c == "start":
			memory.remember = true
			save()
			await line(who, "Then I shall, gladly, and carefully." if who == "elenwe" else "Okay! Remembering's back on! I'll be so careful with it!")
			return
		if c == "all" and await choose("Hearts and visits too?", [["Yes, forget everything", 1], ["No, keep those", 0]]) != 1:
			continue
		memory.facts = []
		topics_said.clear()
		for k in ["dayWas", "did", "didAt", "didSaid", "kept", "keptSaid", "leaf", "memTold", "slept"]:
			memory.flags.erase(k)
		if c == "stop":
			memory.remember = false
		if c == "all":
			memory.flags = {}
			memory.visits = 1
			memory.nights = 0
			memory.days = 1
			memory.streak = 1
			for n in NAMES:
				memory[n] = {"love": 0, "kisses": 0}
			for m in hairpin_meshes:
				m.visible = true
			_hud()
		save()
		await line(who, _one(words[who].get("stopped" if c == "stop" else "done"), "Forgotten."))
		return

func _one(list, otherwise: String) -> String:
	if list is Array and not list.is_empty():
		return list[randi() % list.size()]
	return list if list is String else otherwise

# ---------------------------------------------------------------- coming in
func day_part() -> String:
	var h: int = Time.get_datetime_dict_from_system().hour
	return "late" if h < 5 or h >= 23 else ("morning" if h < 12 else ("afternoon" if h < 18 else "evening"))

func gap_of(now: float) -> String:
	if float(memory.last) <= 0.0:
		return ""
	var hours := (now - float(memory.last)) / 3600.0
	return "soon" if hours < 6.0 else ("day" if hours < 36.0 else ("days" if hours < 168.0 else "long"))

func keep_day() -> bool:
	var bias: int = Time.get_time_zone_from_system().bias * 60
	var now := int(Time.get_unix_time_from_system()) + bias
	var today := Time.get_date_string_from_unix_time(now)
	if memory.day == today:
		return false
	memory.streak = int(memory.streak) + 1 if memory.day == Time.get_date_string_from_unix_time(now - 86400) else 1
	memory.days = int(memory.days) + 1
	memory.day = today
	return true

# one thing remembered, said once on your way in; when there is nothing new, the hour you came at
func keepsake(who: String) -> void:
	var f: Dictionary = memory.flags
	var fresh := keep_day()
	var s := ""
	if f.has("slept"):
		s = data.keep["slept" if Time.get_unix_time_from_system() - float(f.slept) < 72000.0 else "sleptOnce"][who]
		f.erase("slept")
	elif fresh and int(memory.streak) == 2:
		s = data.keep.two[who]
	elif fresh and int(memory.streak) in [3, 5, 7, 10, 14, 21, 30, 50, 100]:
		s = str(data.keep.row[who]).replace("{n}", str(int(memory.streak)))
	elif fresh and int(memory.days) in [5, 10, 25, 50, 100]:
		s = str(data.keep.days[who]).replace("{n}", str(int(memory.days)))
	elif data.recall.has(f.get("did", "")) and f.get("didAt") != f.get("didSaid"):
		s = data.recall[f.did][who]
		f.didSaid = f.didAt
	elif int(f.get("kept", 0)) > int(f.get("keptSaid", 0)):
		s = data.keep.kept[who]
		f.keptSaid = f.kept
	save()
	await line(who, s if s != "" else pick(unhugged(data.when[who][day_part()]), who + "whenhello"))

# a place for each of them to stand and hug you from: clear of walls and furniture, and in front of your eyes if the
# room allows it, turning further round you until it does
func hug_spots(whos: Array, at := HUG_AT) -> Dictionary:
	var ahead := Vector2(-sin(me.yaw), -cos(me.yaw))
	var spread: Array = ([-0.5, 0.5] if at <= HUG_AT + 0.01 else [-0.42, 0.42]) if whos.size() > 1 else [0.0]
	for dist in [at, at + 0.1, at - 0.1]:
		for turn in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, 2.8, -2.8, PI]:
			var dir := ahead.rotated(turn)
			var spots: Array = spread.map(func(a): return me.pos + dir.rotated(a) * dist)
			if not spots.all(func(s): return me.clear_at(s) and folk.open_at(s) and not folk.taken(s, whos) and me.clear_at(me.pos.lerp(s, 0.5))):
				continue
			if whos.size() == 1:
				return {whos[0]: spots[0]}
			# each takes the side she is already nearer
			var far := func(n: String, s: Vector2) -> float: return Vector2(folk.position_of(n).x, folk.position_of(n).z).distance_to(s)
			if far.call(whos[0], spots[0]) + far.call(whos[1], spots[1]) > far.call(whos[0], spots[1]) + far.call(whos[1], spots[0]) + 0.1:
				spots.reverse()
			return {whos[0]: spots[0], whos[1]: spots[1]}
	var out := {}
	for n in whos:
		out[n] = spot_near(n, at)
	return out

# they run to you and put their arms round you; returns where each stands
func run_hug(whos: Array) -> Dictionary:
	for n in whos:
		folk.scene_take(n)
		face(n, "wide", 1.0)
	var spots := hug_spots(whos)
	for n in whos:
		folk.figures[n].pace = 2.2
		folk.scene_walk(n, spots[n], me.pos, 0.6)
	cam = {"look": func():
			var at := Vector3.ZERO
			for n in whos:
				at += eyes_of(n) / whos.size()
			return at, "k": 2.2}
	var left := 9.0
	while whos.any(func(n): return not folk.figures[n].path.is_empty()) and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	for n in whos:
		var f: Dictionary = folk.figures[n]
		f.pace = 1.0
		f.path = []
		face(n, "wide", 0.0)
		folk.scene_pose(n, "hold", spots[n], yaw_to_you(spots[n]), 0.4)
		var side := 0.0
		var toward := Vector2.ZERO
		if whos.size() > 1:      # sides judged from the way to the pair, not the way you happened to look (FWI-232)
			var mid := Vector2.ZERO
			for o in whos:
				mid += spots[o] / whos.size()
			toward = (mid - me.pos).normalized()
			side = signf((spots[n] - me.pos).dot(Vector2(-toward.y, toward.x)))
		f.hands = hug_hands(n, side, toward)
		face(n, "shut", 1.0)
		face(n, "blush", 0.7)
		f.tilt_to = -0.16 if n == "elenwe" else 0.2
	glow_to = 0.5
	sound("heart")
	return spots

# they come over to say hello, at a walk, and stand a little way off facing you; returns where each stands. No arms
# round you: that is a hug, and a hug waits to be asked for
func come_hello(whos: Array) -> Dictionary:
	for n in whos:
		folk.scene_take(n)
		face(n, "wide", 0.6)
	var spots := hug_spots(whos, HELLO_AT)
	for n in whos:
		folk.scene_walk(n, spots[n], me.pos, 0.9)      # round you with room to spare, never past your nose
	cam = {"look": func():
			var at := Vector3.ZERO
			for n in whos:
				at += eyes_of(n) / whos.size()
			return at, "k": 2.2}
	var left := 12.0
	while whos.any(func(n): return not folk.figures[n].path.is_empty()) and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	for n in whos:
		var f: Dictionary = folk.figures[n]
		f.path = []
		face(n, "wide", 0.0)
		face(n, "blush", 0.35)
		folk.scene_pose(n, "stand", spots[n], yaw_to_you(spots[n]), 0.4)
		wave(n)
	return spots

# A wave hello, done as people do it (Forest, 11 Dec 2026: "a plain arm swing" was not good enough). Her right arm comes up
# from her side out and round, the elbow kept low and out from her ribs, until the forearm stands up beside her shoulder; then
# the forearm swings from the elbow, side to side across your way (about four swings, quickening in and settling out), the
# hand following the forearm (fingers along it, the wrist loose), her upper arm barely moving; then it comes down the way it
# went up. Her head tips a touch and her shoulder lifts with the raised arm. All of it is one hand target a frame, found from
# her own shoulder and the lengths of her own arm, so the elbow is where an elbow is whoever she is.
const WAVE_UP := 0.62            # seconds to raise the arm
const WAVE_DOWN := 0.55          # and to bring it down
const WAVE_HZ := 1.9             # swings a second, at their quickest
const WAVE_SWING := 0.55         # radians each way the forearm swings from upright

func wave(who: String, secs := 2.4) -> void:
	var f: Dictionary = folk.figures[who]
	var skel: Skeleton3D = f.skel
	var up_i := skel.find_bone("J_Bip_R_UpperArm")
	var lo_i := skel.find_bone("J_Bip_R_LowerArm")
	var hd_i := skel.find_bone("J_Bip_R_Hand")
	if up_i < 0 or lo_i < 0 or hd_i < 0:
		return
	var rest_pose := func(i: int) -> Vector3: return skel.get_bone_global_rest(i).origin
	var scale_k: float = skel.global_transform.basis.get_scale().y
	var l1: float = (rest_pose.call(up_i) as Vector3).distance_to(rest_pose.call(lo_i)) * scale_k
	var l2: float = (rest_pose.call(lo_i) as Vector3).distance_to(rest_pose.call(hd_i)) * scale_k
	var started := f.t as float
	var total := maxf(secs, WAVE_UP + WAVE_DOWN + 0.9)
	var hand := func(t: float) -> Dictionary:
		var tt: float = t - started
		var right_of_her := Vector3(cos(f.yaw), 0, -sin(f.yaw))
		var ahead := Vector3(-sin(f.yaw), 0, -cos(f.yaw))
		var shoulder: Vector3 = skel.global_transform * skel.get_bone_global_pose(up_i).origin
		# how far up: 0 at her side, 1 at the wave; eased at both ends
		var rise := smoothstep(0.0, WAVE_UP, tt)
		var fall := smoothstep(total - WAVE_DOWN, total, tt)
		var k: float = rise * (1.0 - fall)
		# the swing: it begins once the arm is up, builds, and eases off before the arm comes down
		var env: float = smoothstep(WAVE_UP * 0.7, WAVE_UP + 0.35, tt) * (1.0 - smoothstep(total - WAVE_DOWN - 0.5, total - WAVE_DOWN + 0.05, tt))
		var phase := (tt - WAVE_UP * 0.7) * TAU * WAVE_HZ * (0.85 + 0.15 * env)
		var swing: float = env * WAVE_SWING * sin(phase)
		# the elbow: out from her ribs and a little below the shoulder, a little forward
		var elbow: Vector3 = shoulder + (right_of_her * 0.86 + Vector3.DOWN * 0.42 + ahead * 0.28).normalized() * l1
		# the forearm stands up from it, tipped out by the swing (across her front, not toward you) and a little toward you
		var fore: Vector3 = (Vector3.UP * cos(swing) + right_of_her * sin(swing) + ahead * 0.16).normalized()
		var raised: Vector3 = elbow + fore * l2
		# at her side, hand by her hip, then up and out round the way an arm goes (a bulge outward half way)
		var rest: Vector3 = shoulder + right_of_her * 0.1 + Vector3.DOWN * (l1 + l2) * 0.93 + ahead * 0.04
		var to: Vector3 = rest.lerp(raised, k) + right_of_her * 0.14 * sin(PI * k)
		# the elbow's side: out and down, as the arm is held
		var pole: Vector3 = (right_of_her * 0.9 + Vector3.DOWN * 0.55 - ahead * 0.1).normalized()
		return {"R": to, "pole": pole, "flat": (fore * k + Vector3.DOWN * (1.0 - k)).normalized()}
	f.hands = hand
	# her own clock, not the scene's wait(): the checks run the scene quicker, and the wave must still be seen to its end
	while f.hands == hand and (f.t as float) - started < total and not leaving:
		await get_tree().process_frame
	if f.hands == hand:      # nothing else has taken her hands meanwhile
		f.hands = null

# a line list with any that reach for you left out (all of them, if every one does)
func unhugged(list: Array) -> Array:
	var out := list.filter(func(l): return not HUG_WORDS.any(func(w): return w in JSON.stringify(l).to_lower()))
	return out if not out.is_empty() else list

# her arms out to hold you by the arms, just in front of you and below your eyes. With two of you hugging, each keeps
# to her own side (side -1 your left, 1 your right, 0 she has you to herself)
func hug_hands(who: String, side: float, toward := Vector2.ZERO) -> Callable:
	return front_hands(who, side, HUG_REACH, toward)

func end_hug(spots: Dictionary) -> void:
	glow_to = 0.0
	for n in spots:
		var f: Dictionary = folk.figures[n]
		face(n, "shut", 0.0)
		f.tilt_to = 0.0
		f.hands = null
		var s: Vector2 = me.collide(me.pos + (spots[n] - me.pos).normalized() * 0.92)
		if folk.taken(s, spots.keys()):      # the one who did not hug is standing there
			s = spot_near(n, 0.92)
		folk.scene_pose(n, "stand", s, yaw_to_you(s), 0.6)
	await wait(0.65)

# said together, one line each
func exchange(lines_: Array) -> void:
	for l in lines_:
		await line(l[0], l[1])

# G, or one of them arriving where you are: a run, a hug and a few fond words
func hug_greet(whos: Array, cause := "key") -> void:
	if busy or in_bed or me.in_hall():
		return
	if me.up:
		var n: String = whos[randi() % whos.size()]
		_begin()
		await line(n, pick(hugs.ladder[n], "ladder" + n))
		_end()
		return
	var was := {}
	for n in whos:
		was[n] = folk.figures[n].mode
	_begin()
	var spots := await run_hug(whos)
	if whos.size() > 1:
		await exchange(pick(hugs.missed, "missed"))
	else:
		await line(whos[0], pick(hugs.alone[whos[0]], "alone" + whos[0]))
	for n in whos:
		await fond(n, 1)
	await wait(0.6)
	await end_hug(spots)
	for n in whos:
		if follow.get(n, false):
			continue
		# one you had asked over stays by you a while; the others go back to what they were doing
		if cause == "arrive" or was[n] in ["coming", "with_you", "looking"]:
			folk.scene_stay(n, 20.0)
		else:
			folk.scene_release(n)
	_end()

# asked over with F, she has come to stand with you: she turns to you, waves, says hello, and stays by you a while. No
# hug: that is for G, or "Hold her" in her menu (Forest, 11 Dec 2026)
func hello_come(who: String) -> void:
	if busy or in_bed or me.in_hall():
		return
	_begin()
	var f: Dictionary = folk.figures[who]
	folk.scene_take(who)
	folk.scene_pose(who, "stand", f.at, yaw_to_you(f.at), 0.4)
	cam = {"look": func(): return eyes_of(who), "k": 2.5}
	face(who, "blush", 0.35)
	wave(who, 2.6)
	await line(who, pick(hugs.come[who], "come" + who))
	await fond(who, 1)
	await wait(0.3)
	face(who, "blush", 0.0)
	if not follow.get(who, false):
		folk.scene_stay(who, 20.0)
	_end()

func greet() -> void:
	if busy or in_bed or me.in_hall():
		return
	_begin()
	var back: bool = int(memory.visits) > 0
	var now := Time.get_unix_time_from_system()
	var gap := gap_of(now)
	var days := maxi(2, roundi((now - float(memory.last)) / 86400.0))
	var was: String = memory.flags.get("dayWas", "")
	memory.visits = int(memory.visits) + 1
	memory.last = now
	save()
	await wait(0.45)
	say_label.text = "Juniper:  %s" % fill("juniper", pick(data.say.juniper["back" if back else "first"], "jg"))
	await come_hello(NAMES.keys())      # a hello and a wave as you come in; a hug only when you ask (G, or "Hold her")
	if back and gap == "soon":
		# you were only just here: a hello, a word, and they leave you to it
		await exchange(pick(hugs.hello, "hello"))
		await fond("elenwe", 1)
		await fond("juniper", 1)
		await wait(0.4)
		keep_day()
		save()
		for n in NAMES:
			folk.scene_release(n)
		_end()
		return
	await line("elenwe", pick(data.say.elenwe["back" if back else "first"], "eg"))
	if back:
		await exchange(pick(hugs.hello, "hello"))
	await fond("elenwe", 2)
	await fond("juniper", 2)
	await wait(0.9)
	# the two of them together, by the hour, or by how long you were away
	if gap in ["days", "long"]:
		await exchange(pick(unhugged(hugs.back), "duoback"))
	elif back and randf() < 0.5:
		await exchange(pick(unhugged(hugs.pairs), "duopairhello"))
	else:
		await exchange(hugs.daypart[day_part()][0])
	if back and gap != "":
		var one: String = ["elenwe", "juniper"][randi() % 2]
		await line(one, str(pick(unhugged(data.gaps[one][gap]), one + "gaphello")).replace("{n}", str(days)))
		await keepsake(other(one))
		if gap != "soon" and was != "" and data.after.has(was):
			var q: Dictionary = data.after[was]
			asked = true
			memory.flags.erase("dayWas")
			save()
			await line(q.g, q.q)
			var options := []
			for o in q.a:
				options.append([o[0], o])
			var r = await choose("", options)
			if r != null:
				await you(r[0])
				await line(q.g, r[1])
				await fond(q.g, int(r[2]))
				if r.size() > 3 and r[3] is bool and r[3]:
					memory.flags.kept = int(memory.flags.get("kept", 0)) + 1
				elif r.size() > 3 and r[3] is String:
					memory.flags.dayWas = r[3]
				save()
		await recall(gap)
	else:
		await line("juniper", pick(data.say.juniper.after, "ja"))
		await line("elenwe", pick(data.say.elenwe.after, "ea") if back else pick(unhugged(data.when.elenwe[day_part()]), "ewhenhello"))
		keep_day()
		save()
	for n in NAMES:
		folk.scene_release(n)
	_end()

# asking after something you told them, once, when it is due: went well, rough, or not yet
func recall(gap: String) -> void:
	var now := Time.get_unix_time_from_system()
	memory.facts = memory.facts.filter(func(f): return not _topic(f.topic).is_empty() and now - f.ts < (float(_topic(f.topic).get("ttlDays", 7)) if f.state == "open" else 30.0) * 86400.0)
	if asked or gap == "soon" or gap == "" or not memory.remember:
		return
	var due: Array = memory.facts.filter(func(f): return f.state == "open" and now >= f.due)
	if due.is_empty():
		return
	var f: Dictionary = due[0]
	var top := _topic(f.topic)
	var who: String = f.by
	var lines_: Dictionary = top[who]
	if lines_.get("callback", []).is_empty():
		return
	asked = true
	var event: bool = top.get("kind", "") == "event"
	cam = {"look": func(): return eyes_of(who), "k": 2.5}
	await line(who, str(_one(lines_.callback, "")).replace("{said}", f.said))
	var options := [["It went well" if event else "Better, thank you", "good"], ["It was rough" if event else "Still rough", "hard"]]
	if int(f.skips) == 0:
		options.append(["I haven't yet" if event else "Ask me another day", "skipped"])
	var r = await choose("", options)
	if r == null or r == "skipped":
		if int(f.skips) > 0:
			f.state = "closed"
		else:
			f.skips = 1
			f.due = now + 86400.0
		save()
		await line(who, _one(lines_.get("skipped"), LATER[who]))
		return
	f.state = "closed"
	f.outcome = r
	save()
	await line(who, str(_one(lines_.get(r), "")).replace("{said}", f.said))
	await fond(who, 3)

func sleep() -> void:
	memory.flags.slept = Time.get_unix_time_from_system()
	await super.sleep()
	save()

func tuck_in() -> void:
	noted("tuck")
	await super.tuck_in()

# ---------------------------------------------------------------- things to do together
# both of her hands round something held in front of her; the thing follows them
func in_hands(who: String, thing: Node3D, state: Dictionary) -> Callable:
	return func(t: float) -> Dictionary:
		var f: Dictionary = folk.figures[who]
		var ahead := Vector3(-sin(f.yaw), 0, -cos(f.yaw))
		var left := Vector3(-cos(f.yaw), 0, sin(f.yaw))
		var c: Vector3 = f.node.global_position
		c.y = eyes_of(who).y - float(state.get("drop", 0.4))
		c += ahead * float(state.get("out", 0.25))
		if state.get("swirl", false):
			c += Vector3(cos(t * 5.5), 0, sin(t * 5.5)) * 0.016
		thing.global_position = c
		var w: float = state.get("wide", 0.06)
		return {"L": c + left * w - Vector3(0, 0.012, 0), "R": c - left * w - Vector3(0, 0.012, 0), "pole": Vector3.DOWN}

func tea_fortune() -> void:
	var who := "juniper"
	await come(who, 0.66)
	if memory.flags.has("leavesToday"):
		face(who, "pout", 1.0)
		await line(who, pick(data.leaf.rest, "lfr"))
		face(who, "pout", 0.0)
		if await choose("", [["Please? One more", 1], ["All right, later", 0]]) != 1:
			await line(who, pick(data.leaf.later, "lfl"))
			return
		await you("Please? Just one more.")
		await line(who, pick(data.leaf.relent, "lfy"))
	else:
		await line(who, pick(data.leaf.ask, "lfa"))
	await you("(You hand her your cup.)")
	var f: Dictionary = folk.figures[who]
	var state := {"swirl": true, "wide": 0.06, "drop": 0.38, "out": 0.24}
	cup.visible = true
	f.hands = in_hands(who, cup, state)
	f.nod_to = 0.2
	cam = {"look": func(): return cup.global_position.lerp(eyes_of(who), 0.45), "k": 2.2}
	for i in 3:
		f.tilt_to = -0.09 if i % 2 == 1 else 0.09
		await wait(0.55)
	f.tilt_to = 0.0
	await line(who, pick(data.leaf.swirl, "lfs"))
	state.swirl = false
	await wait(0.5)
	face(who, "wide", 1.0)
	f.nod_to = 0.28
	await wait(0.9)
	face(who, "wide", 0.0)
	var F: Dictionary = pick(data.leaf.fortunes, "lff")
	while F.n == memory.flags.get("leaf", ""):
		F = pick(data.leaf.fortunes, "lff")
	var again: bool = memory.flags.has("leavesToday")
	memory.flags.leaf = F.n
	memory.flags.leavesToday = 1
	await choose("Read in your cup by Juniper Wren, tea mage\n\n%s   %s\n\n%s" % [F.g, F.n, F.f], [["Put the card down", 1]])
	f.nod_to = 0.0
	cam = {"look": func(): return eyes_of(who), "k": 2.5}
	if F.get("flirt", 0):
		face(who, "blush", 1.0)
	await line(who, F.s)
	await fond(who, 1 if again else 3)
	cup.visible = false
	f.hands = null
	noted("tea")

func _look_up(who: String, point) -> void:
	folk.figures[who].look_point = point

func stargaze() -> void:
	if not room.parts.sky.on:
		await line("elenwe", pick(data.stars.open, "sto"))
		room.flip("sky")
		await wait(1.2)
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	me.pos = c + Vector2(0.0, -0.1)
	var yaw0: float = me.yaw
	var ahead := Vector2(-sin(yaw0), -cos(yaw0))
	var side := Vector2(-ahead.y, ahead.x)
	# each takes the side with the shorter walk home from it (furniture and all), so that neither has to cross the other
	var spot := func(sg: float) -> Vector2: return me.collide(me.pos + side * 0.48 * sg + ahead * 0.35)
	var way := func(n: String, sg: float) -> float: return folk.walk_length(spot.call(sg), folk.home_point(folk.figures[n]), me.pos)
	var left_one: float = -1.0 if way.call("elenwe", -1.0) + way.call("juniper", 1.0) <= way.call("elenwe", 1.0) + way.call("juniper", -1.0) else 1.0
	var sides := {"elenwe": left_one, "juniper": -left_one}
	for n in NAMES:
		var s: Vector2 = spot.call(sides[n])
		folk.scene_take(n)
		folk.scene_walk(n, s, me.pos)
	var left := 10.0
	while (not folk.figures.elenwe.path.is_empty() or not folk.figures.juniper.path.is_empty()) and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	var base := Vector3(c.x + ahead.x * 0.9, 4.8, c.y + ahead.y * 0.9)
	var sky := {"at": base}
	for n in NAMES:
		var f: Dictionary = folk.figures[n]
		var s: Vector2 = f.at
		folk.scene_pose(n, "stand", s, yaw0 + 0.5 * sides[n], 0.4)
		f.nod_to = -0.3
		_look_up(n, base)
	cam = {"look": func(): return sky.at, "k": 1.3}
	glow_to = 0.22
	await wait(1.4)
	await line("elenwe", data.stars.lookup[0])
	await line("juniper", data.stars.lookup[1])
	for i in 3:
		var con: Array = pick(data.stars.con, "con")
		sky.at = base + Vector3(randf_range(-0.45, 0.45), 0.0, randf_range(-0.45, 0.45))
		await wait(1.0)
		await line(con[0], con[1])
		await line(other(con[0]), con[2])
		if i == 0:
			var lean: String = ["elenwe", "juniper"][randi() % 2]
			var f: Dictionary = folk.figures[lean]
			var s: Vector2 = me.pos + (f.at - me.pos).normalized() * 0.34
			folk.scene_pose(lean, "stand", s, f.yaw, 0.55)
			await wait(0.6)
			f.tilt_to = -0.24 * sides[lean]      # toward you
			f.nod_to = 0.0
			f.look_point = null
			face(lean, "blush", 0.8)
			cam = {"look": func(): return eyes_of(lean), "k": 2.0}
			await wait(0.7)
			face(lean, "shut", 1.0)
			sound("heart")
			await line(lean, pick(data.stars.lean[lean], lean + "ln"))
			await fond(lean, 2)
			await wait(0.8)
			face(lean, "shut", 0.0)
			f.tilt_to = 0.0
			f.nod_to = -0.3
			f.look_point = base
			cam = {"look": func(): return sky.at, "k": 1.3}
	sky.at = base
	await wait(0.8)
	await line(["elenwe", "juniper"][randi() % 2], pick(data.stars.wish, "stw"))
	var wishes := ["More evenings like this one", "A little courage for tomorrow", "Someone out there to talk to", "Keep it a secret"]
	var options := []
	for i in 4:
		options.append([wishes[i], i])
	var w = await choose("Make a wish", options)
	if w == null:
		w = 3
	if w < 3:
		await you(wishes[w] + ".")
	for n in NAMES:
		folk.figures[n].look_point = null
		folk.figures[n].nod_to = 0.0
	for i in 2:
		var n: String = ["elenwe", "juniper"][i]
		cam = {"look": func(): return eyes_of(n), "k": 2.2}
		await line(n, data.stars.reply[w][i])
	await fond("elenwe", 2)
	await fond("juniper", 2)
	noted("stars")

# ---------------------------------------------------------------- gifts
func give_hairpin() -> void:
	var who := "elenwe"
	await come(who, 0.6)
	if memory.flags.has("pinGiven"):
		face(who, "blush", 0.6)
		await line(who, pick(data.gift.pinAgain, "pga"))
		return
	var f: Dictionary = folk.figures[who]
	await you("(You hold out the silver hairpin with the little wren on it.)")
	face(who, "wide", 1.0)
	face(who, "blush", 1.0)
	await wait(0.7)
	await line(who, pick(data.gift.pin, "pg"))
	face(who, "wide", 0.0)
	await you("It was on my pillow.")
	face(who, "pout", 0.7)
	f.tilt_to = 0.1
	await line(who, data.gift.pinWhere[0])
	face(who, "pout", 0.0)
	f.tilt_to = 0.0
	if await choose("", [["Put it in her hair for her", 1], ["Lay it in her hand", 0]]) == 1:
		await you("Hold still. Let me.")
		cam = {"look": func(): return eyes_of(who) + Vector3(0, 0.07, 0), "k": 2.4}
		f.nod_to = 0.2
		face(who, "shut", 1.0)
		await wait(1.7)
		f.nod_to = 0.0
		await wait(0.5)
		face(who, "shut", 0.0)
		await line(who, data.gift.pinHair[0])
		await fond(who, 12)
	else:
		await line(who, data.gift.pinHand[0])
		await fond(who, 10)
	memory.flags.pinGiven = 1
	save()
	sound("heart")
	await line(who, data.gift.pinAfter[0])

func give_violet() -> void:
	var who := "juniper"
	if not violet:
		return
	await come(who, 0.6)
	violet = false
	await you("(You hold out the violet.)")
	face(who, "wide", 1.0)
	face(who, "blush", 1.0)
	await wait(0.7)
	face(who, "wide", 0.0)
	if memory.flags.has("violetGiven"):
		await line(who, pick(data.gift.vioAgain, "vga"))
		await fond(who, 4)
	else:
		await line(who, pick(data.gift.vio, "vg"))
		await fond(who, 10)
		await line(who, data.gift.vioAfter[0])
		memory.flags.violetGiven = 1
		save()

# ---------------------------------------------------------------- spin the bottle
# places round the tea table, by bearing as the web room lays them out
func seat(deg: float, r: float) -> Vector2:
	return Vector2(TABLE.x + r * sin(deg_to_rad(deg + TURN)), TABLE.z - r * cos(deg_to_rad(deg + TURN)))

func my_seat() -> Vector3:
	var p := seat(325.0, 0.78)
	return Vector3(p.x, 1.0 + TABLE.y - 0.42, p.y)

func scoot(who: String, where: String, secs := 0.7) -> void:
	if at_table.get(who, "") == where:
		return
	var sg := 1.0 if who == "elenwe" else -1.0
	var deg: float
	var p: Vector2
	var face_to := Vector2(TABLE.x, TABLE.z)
	if where == "own":
		deg = 85.0 if who == "elenwe" else 205.0
		p = seat(deg, 0.84 if who == "elenwe" else 0.86)
	else:
		# far enough round that her knees and arms are beside you, not in you
		deg = seat_deg.you + sg * (36.0 if where == "beside" else 46.0)
		p = seat(deg, 0.8)
		if where == "close":
			face_to = Vector2(my_seat().x, my_seat().z)
	at_table[who] = where
	seat_deg[who] = deg
	var to := face_to - p
	folk.scene_pose(who, "floor", p, atan2(-to.x, -to.y), secs, 0.1)
	await wait(secs + 0.05)

func cam_table(look: Callable, k := 2.5) -> void:
	cam = {"pos": func(): return my_seat(), "look": look, "k": k}

func cam_her(who: String, k := 3.0) -> void:
	cam_table(func(): return eyes_of(who), k)

func hold_hand(who: String) -> Callable:
	return func(t: float) -> Dictionary:
		var p: Vector3 = folk.figures[who].node.global_position
		var s := my_seat()
		var at := Vector3(lerpf(s.x, p.x, 0.42), TABLE.y + 0.08 + sin(t * 1.3) * 0.006, lerpf(s.z, p.z, 0.42))
		var left := Vector3(-cos(folk.figures[who].yaw), 0, sin(folk.figures[who].yaw))
		return {("L" if (s - p).dot(left) > 0.0 else "R"): at, "pole": Vector3.DOWN}

func side_of(who: String) -> float:
	var f: Dictionary = folk.figures[who]
	var left := Vector2(-cos(f.yaw), sin(f.yaw))
	return 1.0 if (Vector2(my_seat().x, my_seat().z) - f.at).dot(left) > 0.0 else -1.0

func bl(who: String, kind: String):
	return pick(data.bottle[who][kind], "b" + who + kind)

func flash(who: String, key: String, secs := 1.0) -> void:
	face(who, key, 1.0)
	get_tree().create_timer(secs / quick).timeout.connect(face.bind(who, key, 0.0))

# a kiss, face to face at the table
func seat_kiss(who: String) -> void:
	var first: bool = int(memory[who].kisses) == 0
	var f: Dictionary = folk.figures[who]
	await scoot(who, "close")
	cam_her(who)
	await wait(0.3)
	await line(who, pick(data.say[who].kissFirst, "kf") if first else bl(who, "kissBefore"))
	f.hands = shoulders(who, 0.0, 0.02)
	face(who, "blush", 1.0)
	f.tilt_to = 0.14 if who == "elenwe" else -0.16
	await wait(0.55)
	cam = {"pos": func():
			var m := mouth_of(who)
			var d: Vector3 = my_seat() - m
			d.y = 0
			return m + d.normalized() * 0.21 + Vector3.UP * 0.055,
		"look": func(): return mouth_of(who).lerp(eyes_of(who), 0.65), "k": 1.5}
	await wait(0.9)
	face(who, "shut", 1.0)
	face(who, "kiss", 0.8)
	lids_to = KISS_LIDS
	glow_to = 0.8
	roll_to = -f.tilt_to * 0.5
	await wait(1.1)
	sound("kiss")
	sound("heart")
	memory[who].kisses += 1
	await fond(who, 8 if first else 4)
	await wait(1.7)
	lids_to = 0.0
	glow_to = 0.25
	face(who, "kiss", 0.0)
	roll_to = 0.0
	cam_her(who, 1.8)
	await wait(0.7)
	face(who, "shut", 0.0)
	f.tilt_to = 0.0
	await wait(0.4)
	await line(who, pick(data.say[who].kissFirstAfter, "kfa") if first else bl(who, "kissAfter"))
	f.hands = null
	glow_to = 0.0

func cheek_kiss(who: String, silent := false) -> void:
	var f: Dictionary = folk.figures[who]
	await scoot(who, "close")
	cam_her(who)
	if not silent:
		await line(who, bl(who, "cheekBefore"))
	face(who, "blush", 0.8)
	f.tilt_to = 0.12 if who == "elenwe" else -0.12
	cam_table(func():
		var e := eyes_of(who)
		var d := Vector2(e.x - my_seat().x, e.z - my_seat().z).normalized()
		var sg := 1.0 if who == "elenwe" else -1.0
		return Vector3(e.x - d.y * 0.3 * sg, e.y - 0.02, e.z + d.x * 0.3 * sg), 1.6)
	await wait(0.8)
	face(who, "shut", 1.0)
	face(who, "kiss", 0.7)
	glow_to = 0.6
	lids_to = 0.25
	await wait(0.7)
	sound("kiss")
	await fond(who, 2)
	await wait(0.9)
	face(who, "kiss", 0.0)
	face(who, "shut", 0.0)
	f.tilt_to = 0.0
	glow_to = 0.0
	lids_to = 0.0
	cam_her(who, 2.2)
	await wait(0.4)
	if not silent:
		await line(who, bl(who, "cheekAfter"))

# the two of them kiss each other: they stand up across the tea table from you, face to face, and it is a slow, sweet
# one (scripts/pair_kiss.gd); then back to their cushions, pink and pleased with themselves
const KISS_BEFORE := {
	"juniper": ["Dare accepted! ...Elenwë. Come here. I'm not doing this sitting down.", "Elenwë: Oh. So I am the dare. How flattering.", "Juniper: You're the best dare. Hold still."],
	"elenwe": ["A dare. I shall treat it with the dignity it deserves. ...Juniper, up you get.", "Juniper: You're doing the eyebrow. Elenwë, you're doing THE eyebrow.", "Elenwë: I am doing nothing of the kind."]}
const KISS_AFTER := {
	"juniper": ["Juniper: ...Okay. Okay, that one counted.", "Elenwë: It did. You taste of elderflower.", "Juniper: Cordial! It was always the cordial."],
	"elenwe": ["Elenwë: ...Well. That is that, then.", "Juniper: You're pink all the way to your ears.", "Elenwë: So are you, and I shall say nothing more."]}

func _kiss_actor(g: String) -> Dictionary:
	var f: Dictionary = folk.figures[g]
	return {"node": f.node, "skel": f.skel, "faces": f.faces,
		"look": func(point): f.look_point = point,
		"blush": func(v: float): f.face_to.blush = v}

# a clear patch of floor across the table from you where the two can stand a little apart, as far from the cushions as it goes
func _kiss_spots() -> Array:
	var from: float = float(seat_deg.you) + 180.0
	for r in [1.1, 1.2, 1.0, 1.3, 0.95]:
		for turn in [0.0, 14.0, -14.0, 28.0, -28.0, 45.0, -45.0]:
			var e := seat(from + turn - 13.0, r)
			var j := seat(from + turn + 13.0, r)
			var ok := true
			for p in [e, j]:
				ok = ok and me.collide(p).distance_to(p) < 0.02 and folk.open_at(p) and folk.clearance(p) > 0.2
			if ok:
				return [e, j]
	return [seat(from - 13.0, 1.1), seat(from + 13.0, 1.1)]

func girls_kiss(starter: String) -> void:
	var E := "elenwe"
	var J := "juniper"
	var o := other(starter)
	cam_her(starter)
	await line(starter, KISS_BEFORE[starter][0])
	face(starter, "blush", 0.6)
	cam_her(o)
	await line(o, str(KISS_BEFORE[starter][1]).split(": ", true, 1)[1])
	var spots := _kiss_spots()
	var at := {E: spots[0], J: spots[1]}
	# they get up and walk round to the far side of the table, to stand face to face
	for g in [E, J]:
		folk.scene_take(g)
		folk.scene_walk(g, at[g], Vector2(my_seat().x, my_seat().z))
	cam_table(func(): return TABLE.lerp(Vector3(at[E].x, TABLE.y, at[E].y), 0.8), 1.2)
	var left := 14.0
	while (not folk.figures[E].path.is_empty() or not folk.figures[J].path.is_empty()) and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	for g in [E, J]:
		var f: Dictionary = folk.figures[g]
		f.at = at[g]
		f.path = []
		var to: Vector2 = at[other(g)] - at[g]
		folk.scene_pose(g, "stand", at[g], atan2(-to.x, -to.y), 0.5)
		f.hands = null
	await wait(0.7)
	if girls == null:
		girls = PairKiss.new()
		girls.name = "GirlsKiss"
		add_child(girls)
		girls.setup(_kiss_actor(E), _kiss_actor(J))
		girls.quiet = DisplayServer.get_name() == "headless"
	girls.restage_here()
	# you watch from your cushion, across the table: first from where you are, then a little nearer
	var mid := func(): return (girls._mouth(0) + girls._mouth(1)) * 0.5
	cam_table(mid, 1.6)
	girls.speed = quick
	girls.start(PairKiss.LEN if not leaving else 4.0)
	var closer := false
	while girls.active and not leaving:
		await get_tree().process_frame
		if not closer and girls.t > 2.0:
			closer = true
			cam = {"pos": func():
					var m: Vector3 = mid.call()
					var d := Vector3(my_seat().x - m.x, 0, my_seat().z - m.z).normalized()
					var side := Vector3.UP.cross(d)
					return m + d * 0.95 + side * 0.28 + Vector3(0, 0.03, 0),
				"look": func(): return mid.call() + Vector3(0, -0.02, 0), "k": 1.4}
	if girls.active:
		girls.cancel()
	var settle := 3.0
	while not girls.settled() and settle > 0.0:
		await get_tree().process_frame
		settle -= get_process_delta_time()
	girls.unstage()
	for g in [E, J]:
		face(g, "blush", 0.9)
	await fond(E, 6)
	await fond(J, 6)
	var after: Array = KISS_AFTER[starter]
	cam_her(J if str(after[0]).begins_with("Juniper") else E)
	for l in after:
		var parts := str(l).split(": ", true, 1)
		var who := J if parts[0] == "Juniper" else E
		cam_her(who)
		await line(who, parts[1])
	cam_her(starter)
	await scoot(E, "own", 0.9)
	await scoot(J, "own", 0.9)

func cuddle(who: String) -> void:
	var f: Dictionary = folk.figures[who]
	cam_her(who)
	await line(who, bl(who, "cuddleBefore"))
	await scoot(who, "beside")
	f.tilt_to = side_of(who) * 0.3
	face(who, "shut", 1.0)
	face(who, "blush", 0.7)
	cam_table(func(): return TABLE.lerp(eyes_of(who), 0.42), 1.6)
	glow_to = 0.6
	lids_to = 0.28
	sound("heart")
	await wait(1.4)
	await line(who, bl(who, "cuddle"))
	await wait(1.6)
	sound("heart")
	await line(who, bl(who, "cuddle"))
	await fond(who, 3)
	glow_to = 0.0
	lids_to = 0.0
	f.tilt_to = 0.0
	face(who, "shut", 0.0)
	cam_her(who, 2.4)
	await line(who, bl(who, "cuddleAfter"))

func brow(who: String) -> void:
	var f: Dictionary = folk.figures[who]
	cam_her(who)
	await line(who, bl(who, "browBefore"))
	await scoot(who, "close")
	f.hands = shoulders(who, 0.0, 0.02)
	f.nod_to = -0.1
	face(who, "blush", 0.6)
	cam = {"pos": func():
			var e := eyes_of(who)
			var d: Vector3 = my_seat() - e
			d.y = 0
			return e + d.normalized() * 0.19 + Vector3.UP * 0.01,
		"look": func(): return eyes_of(who), "k": 1.4}
	await wait(1.3)
	face(who, "shut", 1.0)
	lids_to = 0.55
	glow_to = 0.7
	await wait(1.2)
	await line(who, bl(who, "brow"))
	await fond(who, 3)
	await wait(1.3)
	lids_to = 0.0
	glow_to = 0.0
	face(who, "shut", 0.0)
	f.nod_to = 0.0
	f.hands = null
	cam_her(who, 1.8)
	await wait(0.7)

# the dares for whichever of them the bottle picks
const DARES := [
	{"id": "nice3", "cozy": false, "call": "Three nice things about {you}. Out loud.", "label": "Say three nice things about me"},
	{"id": "voice", "cozy": false, "call": "Do an impression of me. Go on. I can take it.", "label": "Do your best {other}"},
	{"id": "secret", "cozy": false, "call": "Tell {you} a secret. A real one.", "label": "Tell me a secret"},
	{"id": "toast", "cozy": false, "call": "Make a toast. A proper one.", "label": "Make a toast"},
	{"id": "tickle", "cozy": false, "call": "Tickle {you}. No mercy.", "label": "Tickle me. I dare you"},
	{"id": "hair", "cozy": false, "call": "Fix my hair. Gently.", "label": "Fix {other}'s hair"},
	{"id": "sit", "cozy": false, "call": "Go and sit beside {you}.", "label": "Come and sit by me"},
	{"id": "cheek", "cozy": true, "call": "A kiss on the cheek for {you}.", "label": "A kiss on my cheek"},
	{"id": "kiss", "cozy": true, "call": "Kiss {you}. A real one.", "label": "A kiss"},
	{"id": "cuddle", "cozy": true, "call": "Cuddle {you}. One whole minute.", "label": "Cuddle up for a minute"},
	{"id": "whisper", "cozy": true, "call": "Whisper something sweet to {you}.", "label": "Whisper me something sweet"},
	{"id": "hands", "cozy": true, "call": "Hold hands with {you} for a round.", "label": "Hold my hand for a round"},
	{"id": "brow", "cozy": true, "call": "Forehead to forehead with {you}.", "label": "Forehead to forehead"},
	{"id": "kissher", "cozy": true, "call": "Kiss {other}. Properly. Take your time.", "label": "Kiss {other}"}]

func run_dare(id: String, who: String) -> void:
	var o := other(who)
	var f: Dictionary = folk.figures[who]
	cam_her(who)
	match id:
		"nice3":
			face(who, "blush", 0.5)
			for s in pick(data.bottle[who].nice3, "n3" + who):
				await line(who, s)
			await fond(who, 2)
		"voice":
			await line(who, bl(who, "voice"))
			cam_her(o)
			flash(o, "pout", 2.2)
			await line(o, bl(o, "voiceBack"))
			await fond(who, 1)
			await fond(o, 1)
		"secret":
			face(who, "blush", 0.7)
			await line(who, bl(who, "secret"))
			await fond(who, 2)
		"toast":
			await line(who, bl(who, "toast"))
			await line(o, bl(o, "toastEcho"))
			await fond(who, 1)
		"tickle":
			await line(who, bl(who, "tickleBefore"))
			await scoot(who, "close")
			giggle(who)
			f.hands = shoulders(who, -0.05, 0.3)
			cam_table(func():
				var t := Time.get_ticks_msec() / 1000.0
				return eyes_of(who) + Vector3(sin(t * 21.0) * 0.035, sin(t * 17.0) * 0.03, 0), 7.0)
			await line(who, bl(who, "tickle"))
			await you(["Ha! Stop, stop!", "No! Not the ribs!", "That tickles! Mercy!"][randi() % 3])
			f.hands = null
			cam_her(who)
			await line(who, bl(who, "tickleAfter"))
			await fond(who, 2)
		"hair":
			_look_up(who, eyes_of(o))
			cam_table(func(): return eyes_of(o).lerp(eyes_of(who), 0.5))
			await line(who, data.bottle[who].hair[0])
			folk.figures[o].nod_to = -0.08
			face(o, "shut", 1.0)
			await line(o, bl(o, "hairBack"))
			await line(who, data.bottle[who].hair[1])
			folk.figures[o].nod_to = 0.0
			face(o, "shut", 0.0)
			_look_up(who, null)
			await fond(who, 1)
			await fond(o, 1)
		"sit":
			await line(who, bl(who, "sit"))
			await scoot(who, "beside")
			held_until[who] = bottle_round + 1
			face(who, "blush", 0.5)
			await fond(who, 2)
		"cheek":
			await cheek_kiss(who)
		"kiss":
			await seat_kiss(who)
			if randf() < 0.6:
				cam_her(o)
				flash(o, "wide")
				await line(o, said(o, "kissAside"))
		"kissher":
			await girls_kiss(who)
		"cuddle":
			await cuddle(who)
		"whisper":
			await scoot(who, "close")
			cam_her(who)
			face(who, "blush", 0.7)
			f.tilt_to = 0.1 if who == "elenwe" else -0.1
			glow_to = 0.4
			lids_to = 0.15
			await line(who, bl(who, "whisper"))
			await fond(who, 3)
			await wait(0.6)
			f.tilt_to = 0.0
			glow_to = 0.0
			lids_to = 0.0
		"hands":
			await line(who, bl(who, "handsBefore"))
			await scoot(who, "beside")
			cam_her(who)
			await hold_for_a_round(who)
			await fond(who, 2)
		"brow":
			await brow(who)
		_:
			await pack_dare(id, who)

func _pick_from(title: String, rows: Array) -> int:
	var options := []
	for i in rows.size():
		options.append([rows[i], i])
	var r = await choose(title, options)
	return r if r != null else rows.size() - 1

# and when it points at you: they choose
const YOURS := 11
func your_dare(n: int) -> void:
	var E := "elenwe"
	var J := "juniper"
	var a: String = [E, J][randi() % 2]
	var b := other(a)
	match n:
		0:
			await line(a, "Dare: tell us one good thing from today. A real one. Small counts." if a == E else "Dare! One good thing from today. Tiny is fine. A good sandwich counts.")
			var rows := ["Something made me laugh", "I got something done", "Honestly? This, right now", "It was a hard one today"]
			var r := await _pick_from("", rows)
			await you(rows[r])
			var replies := {E: ["Then today was not wasted. Tell me what it was at bedtime; I want to laugh too.", "Well done, {pet}. Truly. Finishing things is harder than anyone admits.", "Oh. ...You cannot simply say that to a person mid-game.", "Then we shall be the good thing, and the dare is ours. And tomorrow you tell one person out there that today was hard. Will you?"],
				J: ["What was it? No wait, save it! Tell me in bed so I can laugh into the pillow.", "YES. Done things! I'm proud of you. That's a two-biscuit achievement.", "This? Us? The bottle? ...I'm going to cry into the teapot.", "Okay. Then WE'RE the good thing. That's the rule now. And tomorrow, tell one person out there it was hard. Promise?"]}
			cam_her(a)
			await line(a, replies[a][r])
			await fond(a, 3)
		1:
			await line(E, "Dare: pay one of us a compliment. A proper one, with eye contact.")
			var g: String = [E, J][await _pick_from("", [NAMES[E], NAMES[J]])]
			cam_her(g)
			await you(pick(data.compliments[g], "co" + g))
			face(g, "blush", 1.0)
			flash(g, "wide", 0.8)
			await line(g, bl(g, "complimented"))
			await fond(g, 3)
			cam_her(other(g))
			flash(other(g), "pout", 2.0)
			await line(other(g), bl(other(g), "notMe"))
		2:
			await line(J, "Dare: you have to kiss one of us. You pick! No pressure. Pick me.")
			var c := await _pick_from("", ["Kiss " + NAMES[E], "Kiss " + NAMES[J], "A kiss on the cheek for each"])
			if c == 2:
				for g in [E, J]:
					await cheek_kiss(g, true)
					await line(g, bl(g, "cheekAfter"))
					await scoot(g, "own", 0.35)
			else:
				var g: String = [E, J][c]
				await seat_kiss(g)
				cam_her(other(g))
				await line(other(g), bl(other(g), "notMe"))
		3:
			cam_her(a)
			face(a, "blush", 0.8)
			await line(a, "The bottle says you. I say the forfeit is mine to collect." if a == E else "Bottle picked you, I pick me. Kiss! Those are the rules. I just made them.")
			await seat_kiss(a)
			cam_her(b)
			await line(b, said(b, "kissAside"))
		4:
			await line(J, "Dare: do an impression of one of us. Go on. We can take it.")
			var g: String = [E, J][await _pick_from("", ["Do " + NAMES[E], "Do " + NAMES[J]])]
			await you(data.mimic[g])
			cam_her(g)
			flash(g, "pout", 2.4)
			await line(g, "I do not sound like that. ...Do I sound like that?" if g == E else "I don't say tea that much! ...Tea, anyone?")
			cam_her(other(g))
			await line(other(g), "You sound EXACTLY like that. Do it again!" if other(g) == J else "Uncanny. I could hear the kettle.")
			await fond(g, 1)
			await fond(other(g), 2)
		5:
			await line(E, "Dare: sit still and be held. By both of us. At once.")
			scoot(E, "close")
			await scoot(J, "close")
			for g in [E, J]:
				folk.figures[g].hands = shoulders(g, 0.1, 0.0 if g == E else 0.1)
				face(g, "shut", 1.0)
				face(g, "blush", 0.7)
				folk.figures[g].tilt_to = -0.16 if g == E else 0.18
			cam_her(J, 2.0)
			glow_to = 0.6
			lids_to = 0.3
			sound("heart")
			await wait(1.2)
			await line(J, "Squeeze! This is the best dare. I thought of it first.")
			cam_her(E, 2.0)
			await line(E, "Breathe out, {pet}. We have you. Both sides.")
			await fond(E, 3)
			await fond(J, 3)
			glow_to = 0.0
			lids_to = 0.0
			for g in [E, J]:
				folk.figures[g].hands = null
				folk.figures[g].tilt_to = 0.0
				face(g, "shut", 0.0)
		6:
			await line(a, "Truth, in place of a dare: what is one thing you want from tomorrow?" if a == E else "Truth instead! What's one thing you want out of tomorrow? Just one.")
			var rows := ["To get outside for a bit", "To talk to somebody", "To finish one thing", "To rest"]
			var r := await _pick_from("", rows)
			await you(rows[r])
			var replies := {E: ["Good. Go and be rained on a little. Then come and tell me what you saw.", "Oh, I do like that one. Even a few words. People are warmer than they look from a distance, {pet}.", "One thing. Not five. I shall ask you tomorrow evening, and I'll be pleased either way.", "Then rest. It is not laziness; it's upkeep. Even candles are trimmed."],
				J: ["Outside! Yes! Bring me back a leaf. Or a story. A story's lighter.", "Do it! Say hi to someone! Then run back up here and tell me EVERYTHING they said.", "One thing! I believe in you. I'll have tea ready for the victory.", "Resting's a real thing to do. It's my best spell. I'll guard the quilt."]}
			cam_her(a)
			await line(a, replies[a][r])
			await fond(a, 2)
			cam_her(b)
			await line(b, "We'll be here when you come back up, whichever it turns out to be." if b == E else "And we'll be right here after. Kettle on.")
		7:
			await line(J, "Dare: you have to NOT laugh. Ten seconds. Elenwë, get the other side!")
			giggle(J)
			scoot(E, "close")
			await scoot(J, "close")
			for g in [E, J]:
				folk.figures[g].hands = shoulders(g, -0.05, 0.3)
			cam_her(J, 7.0)
			await line(J, bl(J, "tickle"))
			await you("Ha! No! That's cheating!")
			for g in [E, J]:
				folk.figures[g].hands = null
			cam_her(J)
			await line(J, "You lasted three seconds!")
			cam_her(E)
			await line(E, "Two. I counted. I am very fond of that laugh, {pet}.")
			await fond(E, 2)
			await fond(J, 2)
		8:
			await line(E, "Dare: a toast, {pet}. You choose what we drink to.")
			var rows := ["To rainy evenings", "To the two of you", "To tomorrow"]
			var r := await _pick_from("", rows)
			await you(rows[r] + ".")
			cam_her(J)
			await line(J, ["To rain! Nobody can make us go anywhere!", "To US? You're toasting US? I'm going to need a minute.", "To tomorrow! It's going to be a good one. The leaves owe me."][r])
			cam_her(E)
			await line(E, ["To rain on slates. Long may it fall.", "Oh. ...To us, then. All three. I insist on three.", "To tomorrow, and to your coming up the stair at the end of it."][r])
			await fond(E, 2)
			await fond(J, 2)
		9:
			await line(E, "Dare: head pats. Both of us. Evenly, mind.")
			for g in [J, E]:
				await scoot(g, "close")
				cam_table(func(): return eyes_of(g) + Vector3(0, 0.05, 0), 3.0)
				folk.figures[g].nod_to = -0.12
				face(g, "shut", 1.0)
				face(g, "blush", 0.6)
				await wait(1.5)
				await line(g, said(g, "pat"))
				await fond(g, 2)
				folk.figures[g].nod_to = 0.0
				face(g, "shut", 0.0)
				await scoot(g, "own", 0.35)
		10:
			await line(E, "Dare: hold a hand of each of ours, and say nothing for a little while.")
			scoot(E, "close")
			await scoot(J, "close")
			for g in [E, J]:
				folk.figures[g].hands = hold_hand(g)
				face(g, "blush", 0.7)
			cam_table(func(): return TABLE.lerp(eyes_of(E), 0.5), 1.5)
			glow_to = 0.4
			lids_to = 0.2
			await wait(4.0)
			glow_to = 0.0
			lids_to = 0.0
			await line(J, "...Okay that was lovely.")
			for g in [E, J]:
				folk.figures[g].hands = null
			await fond(E, 2)
			await fond(J, 2)
		_:
			await pack_yours(n - YOURS)

func _spin_to(key: String) -> void:
	# the neck points at whoever it lands on
	var p := seat(seat_deg[key], 0.76)
	var to := Vector2(p.x - TABLE.x, p.y - TABLE.z)
	var goal := atan2(-to.y, to.x) + randf_range(-0.08, 0.08)
	var from: float = bottle.rotation.y
	var turn := fposmod(goal - from, TAU) + TAU * (3 + randi() % 3)
	var secs := 3.0 + turn / TAU * 0.24
	var t := 0.0
	while t < secs and not leaving:
		await get_tree().process_frame
		t += get_process_delta_time() * quick
		bottle.rotation.y = from + turn * (1.0 - pow(1.0 - minf(1.0, t / secs), 3.2))

func spin_bottle() -> void:
	var first: bool = not memory.flags.has("bottle")
	var last := {"elenwe": -9, "juniper": -9, "you": -9}
	var home_pos: Vector2 = me.pos
	if not room.parts.tea.on:
		room.flip("tea")
	say_label.text = "Juniper:  " + ("Spin the bottle! I found one in the cushion cupboard. It had elderflower cordial in it once." if first else "Spin the bottle? YES. I'll clear the table!")
	at_table = {}
	bottle_round = 0
	held_until = {}
	held_hands = {}
	seat_deg.elenwe = 85.0
	seat_deg.juniper = 205.0
	cam_table(func(): return TABLE, 1.5)
	for g in ["elenwe", "juniper"]:
		folk.scene_take(g)
		folk.scene_walk(g, seat(seat_deg[g], 0.95), Vector2(my_seat().x, my_seat().z))
	var left := 10.0
	while (not folk.figures.elenwe.path.is_empty() or not folk.figures.juniper.path.is_empty()) and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	me.pos = Vector2(my_seat().x, my_seat().z)
	if own_body == null:
		own_body = OwnBody.new()
		room.add_child(own_body)
		own_body.setup(room)
	own_body.sit(me.pos, atan2(-(TABLE.x - me.pos.x), -(TABLE.z - me.pos.y)), me.floor_at(me.pos))
	scoot("elenwe", "own")
	await scoot("juniper", "own")
	while room.parts.tea.t < 1.0:
		await get_tree().process_frame
	cam_table(func(): return TABLE, 1.5)
	say_label.text = "Juniper:  Tea goes on the spare cushion. Nobody sit on the tea."
	await stage.make_room()
	say_label.text = ""
	cam_her("elenwe", 2.5)
	if first:
		await line("elenwe", "The rules, as I learned them some while ago: whoever it points at takes a dare. Sweet ones and silly ones. Nothing one would not do in front of a kettle.")
		cam_her("juniper", 2.5)
		await line("juniper", "And if it points at YOU, we pick. Ready?")
	else:
		await line("elenwe", "I'll mind the rules. Juniper cheats.")
	memory.flags.bottle = true
	save()
	cam_table(func(): return TABLE)
	await choose("", [["Spin the bottle", 1]])
	var round_ := 0
	var final := false
	while true:
		if leaving:
			break
		round_ += 1
		bottle_round = round_
		cam_table(func(): return TABLE, 3.0)
		for g in NAMES:
			_look_up(g, TABLE)
			if held_hands.has(g):
				folk.figures[g].hands = hold_hand(g)
		var keys := ["elenwe", "juniper", "you"]
		var weights: Array = keys.map(func(k): return 0.3 if last[k] == round_ - 1 else 1.0 + 0.8 * minf(4.0, round_ - last[k]))
		var r: float = randf() * (weights[0] + weights[1] + weights[2])
		var key := "you"
		for i in 3:
			r -= weights[i]
			if r <= 0.0:
				key = keys[i]
				break
		if bottle_next != "":
			key = bottle_next
			bottle_next = ""
		await _spin_to(key)
		if leaving:
			break
		last[key] = round_
		await wait(0.35)
		for g in NAMES:
			_look_up(g, null)
		if key == "you":
			var a: String = "juniper" if randf() < 0.55 else "elenwe"
			cam_her(a)
			flash("elenwe", "wide", 0.7)
			flash("juniper", "wide", 0.7)
			giggle("juniper")
			await line(a, bl(a, "landYou"))
			if await choose("", [["Take the dare", 1], ["Pass this one", 0]]) == 1:
				await your_dare(pick(range(your_count()), "yours"))
			else:
				await you("Pass.")
				await dare_passed(a)
		else:
			var o := other(key)
			cam_her(key)
			flash(key, "wide", 0.8)
			face(key, "blush", 0.6)
			await line(key, bl(key, "land"))
			var pool := dare_pool(key)
			var sweet: Dictionary = pick(pool.filter(func(d): return not d.cozy), "bsw" + key)
			var cozy: Dictionary = pick(pool.filter(func(d): return d.cozy), "bcz" + key)
			var d = await choose(NAMES[key] + " takes a dare", [[str(sweet.label).replace("{other}", NAMES[o]), sweet.id], [str(cozy.label).replace("{other}", NAMES[o]), cozy.id], ["Let %s choose" % NAMES[o], "other"], ["Pass this one", "pass"]])
			if d == "pass" or d == null:
				await you("Pass.")
				await dare_passed(key)
			else:
				if d == "other":
					var chosen_: Dictionary = sweet if randf() < 0.5 else cozy
					cam_her(o)
					await line(o, bl(o, "picks"))
					await line(o, chosen_.call)
					cam_her(key)
					d = chosen_.id
				else:
					await you(str((sweet if d == sweet.id else cozy).label).replace("{other}", NAMES[o]) + ".")
				await run_dare(d, key)
		# everyone back to her cushion
		cam_table(func(): return TABLE, 2.0)
		glow_to = 0.0
		lids_to = 0.0
		roll_to = 0.0
		for g in NAMES:
			var f: Dictionary = folk.figures[g]
			f.tilt_to = 0.0
			f.nod_to = 0.0
			f.look_point = null
			for k in ["kiss", "shut", "pout", "wide"]:
				face(g, k, 0.0)
			if held_until.has(g) and round_ >= int(held_until[g]):
				held_until.erase(g)
				if held_hands.erase(g):
					cam_her(g)
					await line(g, bl(g, "handsAfter"))
				f.hands = null
			if not held_until.has(g):
				f.hands = null
				await scoot(g, "own")
		if final:
			break
		var c = await choose("", [["Spin again", "again"], ["One more, then tea", "last"], ["That's enough for tonight", "stop"]])
		if c == null or c == "stop":
			break
		if c == "last":
			final = true
	held_until = {}
	held_hands = {}
	for g in NAMES:
		folk.figures[g].hands = null
	cam_table(func(): return TABLE, 1.5)
	await stage.put_back()
	for g in ["juniper", "elenwe"]:
		cam_her(g, 2.5)
		await line(g, bl(g, "close"))
	await fond("elenwe", 1)
	await fond("juniper", 1)
	own_body.leave()
	me.pos = me.collide(home_pos)
	noted("bottle")
