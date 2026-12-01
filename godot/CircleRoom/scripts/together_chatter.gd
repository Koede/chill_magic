extends "res://scripts/together_words.gd"
## What the two of them say without being asked: noticing you and what you move, idle remarks, the two of them talking,
## whispers in bed, bedtime, goodbyes, stories and the pack's dares. The noticing, idle talk, duets and dares are ported
## from web/bedroom/playable.html. Goodbyes, bedtime, stories from Juniper, star talk and the "you touched that" lines are
## in web/shared/companions but the web page has no moment for them, so they are said here where the moment is plain.

const BOTH := ["elenwe", "juniper"]
const PACK_YOU := ["All right. Here goes.", "Very well. Watch this.", "Okay. For you."]

var ambient := true          # unasked talk; the other self-checks run without it
var talking := 0.0           # seconds an unasked line still has to run
var murmured := ""
var idle_in := 20.0
var react_in := 0.0
var hello_in := {"elenwe": 0.0, "juniper": 0.0}
var near_for := {"elenwe": 0.0, "juniper": 0.0}
var looked_for := {"elenwe": 0.0, "juniper": 0.0}
var duet_on := false
var duet_at := -1.0          # when the next exchange may start
var duets_heard := {}
var did := {}                # {"what", "t"}: what was last done, so that they can remark on it
var bed_clock := 0.0
var late_bed := false
var tucked := false
var with_who := ""
var with_count := 0
var jealous_said := false
var pack_list := {}          # id -> a dare from duo.json
var pack_for_you := []       # the ones they may set you
var voice                    # scripts/voice.gd: their small voices
var next_cue := ""
var welcomed := false        # Juniper has asked you into her kitchen this visit

func setup(r) -> void:
	super.setup(r)
	ambient = not Slot.testing(self)
	voice = preload("res://scripts/voice.gd").new()
	add_child(voice)
	for d in data.duo.dares.list:
		if pack_list.has("p:" + d.id):
			continue
		pack_list["p:" + d.id] = d
		var other_girl: bool = str(d.text).to_lower().contains("other girl") or str(d.text).contains("Whoever's next")
		if not other_girl and d.elenwe.has("you") and d.juniper.has("you") and int(d.get("minHearts", 5)) <= 1:
			pack_for_you.append(d)

# the safety message silences the small talk too
func hush() -> void:
	_hush()
	super.hush()

# ---------------------------------------------------------------- talk that stops nothing
func line(who: String, text, hold := 0.0) -> void:
	var cue := next_cue
	next_cue = ""
	if text != null and not leaving:
		voice.speak(who, fill(who, str(text)), cue)
	await super.line(who, text, hold)

func giggle(who: String) -> void:
	voice.giggle(who)

func murmur(who: String, text, secs := 0.0, cue := "") -> void:
	if text == null:
		return
	var s := fill(who, str(text))
	murmured = "%s:  %s" % [NAMES[who], s]
	say_label.text = murmured
	talking = secs if secs > 0.0 else 1.6 + s.length() * 0.05
	voice.speak(who, s, cue)
	folk.figures[who].talk = minf(talking, s.length() * 0.05)

func _hush() -> void:
	talking = 0.0
	if say_label.text == murmured:
		say_label.text = ""

func extra(who: String, kind: String):
	var list: Array = data.extra[who].get(kind, [])
	return null if list.is_empty() else pick(list, who + "x" + kind)

# one of them remarks on something that has just happened
func noticed(what: String) -> void:
	if not ambient or react_in > 0.0 or busy or menu_open or in_bed:
		return
	var who: String = BOTH[randi() % 2]
	if what in ["tea", "stove", "thunder"]:
		who = "juniper" if randf() < 0.7 else "elenwe"
	var list = data.say[who].get(what)
	if what == "lampsOff":
		list = data.extra[who].room.get("lampOff")
	elif what.begins_with("weather."):
		list = data.extra[who].weather.get(what.trim_prefix("weather."))
	elif what.begins_with("room."):
		list = data.extra[who].room.get(what.trim_prefix("room."))
	if not (list is Array) or list.is_empty():
		return
	react_in = 7.0
	idle_in = maxf(idle_in, 12.0)
	if what in ["storm", "thunder"]:
		flash(who, "wide", 0.9)
	murmur(who, pick(list, who + what))

# you laid a hand on something of hers: she answers, whatever was said a moment ago
func touched(who: String, what: String) -> void:
	var list: Array = data.extra[who].reactions.get(what, [])
	if not ambient or busy or menu_open or in_bed or list.is_empty():
		return
	react_in = 7.0
	idle_in = maxf(idle_in, 12.0)
	murmur(who, pick(list, who + what))

# a piece of the room was moved (room.gd flip)
func part_moved(part: String, on: bool) -> void:
	match part:
		"sky":
			noticed("sky" if on else "skyShut")
		"shut":
			noticed("shut" if on else "shutOpen")
		"tea":
			if on:
				noticed("tea")
		"lamps":
			noticed("lamps" if on else "lampsOff")

# ---------------------------------------------------------------- the two of them talking
func _recent(what: String, secs := 240.0) -> bool:
	return did.get("what", "") == what and clock - float(did.t) < secs

# the hour and the weather outside (scripts/sky.gd)
func sky() -> Node:
	return room.get_node("Sky")

func apt(when: String, bed: bool) -> bool:
	match when:
		"any": return true
		"tea": return not bed and room.parts.tea.on
		"rain": return not bed and sky().rain >= 1
		"storm": return not bed and sky().rain == 2
		"morning": return not bed and (sky().tod == 1 or day_part() == "morning")
		"night": return not bed and sky().tod == 0
		"read": return not bed and _recent("read", 400.0)
		"bed": return bed
		"sleepy": return bed and (tucked or day_part() == "late" or bed_clock > 240.0)
		"afterKiss": return _recent("afterKiss")
		"afterHug", "afterGift", "afterBottle": return not bed and _recent(when)
		_: return not bed

# everything they could say to each other just now
func duets(bed: bool) -> Array:
	var all: Array = data.duo.banter.duplicate()
	for i in data.say.banter.size():
		all.append({"id": "own%d" % i, "when": "idle", "minHearts": 0, "beats": data.say.banter[i]})
	var h := mini(_level("elenwe"), _level("juniper"))
	return all.filter(func(b): return not duets_heard.has(b.id) and int(b.get("minHearts", 0)) <= h and apt(b.when, bed))

# a few lines between them; stops as soon as you start something. True if it ran to the end.
func play_duet(beats: Array, bed: bool) -> bool:
	duet_on = true
	var all := true
	for beat in beats:
		if busy or menu_open or bed != in_bed:
			all = false
			break
		var who: String = beat[0]
		var turned: bool = not bed and beat.size() > 3 and beat[3] == "other"
		if turned:
			_look_up(who, eyes_of(other(who)))
		murmur(who, beat[1], 0.0, beat[2] if beat.size() > 2 else "")
		while talking > 0.0 and not busy:
			await get_tree().process_frame
		if turned:
			_look_up(who, null)
	duet_on = false
	return all and not busy

# one exchange every three to six minutes at most, never over anything else, never the same one twice in an evening
func duet(bed: bool) -> bool:
	if duet_on:
		return false
	if not share.is_empty() and clock > float(share.t) and not busy and not menu_open:
		var o := other(share.by)
		var list: Array = data.duo.shareFacts.passedOn.get(o, [])
		said_now = share.said
		share = {}
		if not list.is_empty():
			murmur(o, list[randi() % list.size()])
			return true
	if duet_at < 0.0:
		duet_at = clock + randf_range(70.0, 150.0)
	if clock < duet_at or busy or menu_open:
		return false
	var can := duets(bed)
	if can.is_empty():
		return false
	var now := can.filter(func(b): return str(b.when).begins_with("after"))
	var fit := can.filter(func(b): return not b.when in ["idle", "any"])
	var from: Array = now if not now.is_empty() else (fit if not fit.is_empty() and randf() < 0.6 else can)
	var b: Dictionary = from[randi() % from.size()]
	duets_heard[b.id] = true
	duet_at = clock + randf_range(180.0, 360.0)
	_run_duet(b.beats, bed)
	return true

func _run_duet(beats: Array, bed: bool) -> void:
	if await play_duet(beats, bed):
		for who in NAMES:
			await fond(who, 1)

# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	var k := dt * quick
	clock += k
	super._process(dt)
	react_in -= k
	if say_label.text == "" and voice.left > 0 and voice.gap == voice.GAP / voice.rate:
		voice.stop()      # the words are gone, so is the voice; a giggle runs its four notes
	if talking > 0.0:
		talking -= k
		if talking <= 0.0:
			_hush()
	if busy:
		if talking > 0.0:      # something you started takes over from small talk
			_hush()
		return
	if in_bed:
		bed_clock += k
		return
	if not ambient or menu_open or duet_on:
		return
	_welcome_up()
	_watch_you(k)
	idle_in -= k
	if idle_in < 0.0 and talking <= 0.0:
		idle_in = randf_range(26.0, 48.0)
		if not duet(false):
			remark()

# up the stair into the kitchen, her favourite room: the first time she is there too, Juniper asks you to the stove, in
# lines she already has
func _welcome_up() -> void:
	if welcomed or talking > 0.0 or not _in_kitchen(me.pos, me.floor_y) or me.up:
		return
	var at: Vector3 = folk.position_of("juniper")
	if not _in_kitchen(Vector2(at.x, at.z), at.y):
		return
	var asks: Array = data.say.juniper.idle.filter(func(x): return x is String and x.containsn("sit by the stove"))
	if asks.is_empty():
		return
	welcomed = true
	idle_in = maxf(idle_in, 12.0)
	murmur("juniper", pick(asks, "juniperkitchen"))

# on the kitchen's own floor (not its stair, the gallery or the pocket room)
func _in_kitchen(at: Vector2, height: float) -> bool:
	var b = me.bubble
	return b != null and height > b.FLOOR - 0.05 and height < b.FLOOR + 1.0 and at.distance_to(b.flat2(b.mid())) < b.R2

func remark() -> void:
	var who: String = BOTH[randi() % 2]
	if day_part() == "late" and randf() < 0.3:
		murmur(who, pick(data.late[who], who + "late"))
	else:
		murmur(who, pick(data.say[who].idle, who + "idle"))

# a hello when you linger by one of them, and something else when you cannot stop looking
func _watch_you(k: float) -> void:
	var ahead: Vector3 = -me.global_basis.z
	for who in NAMES:
		var p: Vector3 = folk.position_of(who)
		var d := Vector2(p.x, p.z).distance_to(me.pos)
		near_for[who] = near_for[who] + k if d < 1.25 else 0.0
		var looking: bool = d < 3.0 and ahead.dot((eyes_of(who) - me.global_position).normalized()) > 0.96
		looked_for[who] = looked_for[who] + k if looking else 0.0
		hello_in[who] -= k
		if talking > 0.0 or hello_in[who] >= 0.0:
			continue
		if looked_for[who] > 5.5:
			hello_in[who] = 110.0
			face(who, "blush", 0.8)
			murmur(who, said(who, "stare"))
		elif near_for[who] > 2.6:
			hello_in[who] = 45.0
			murmur(who, said(who, "hello"))

func bed_murmur() -> void:
	var who: String = BOTH[randi() % 2]
	if ambient and day_part() == "late" and not late_bed and not tucked and bed_clock > 70.0:
		late_bed = true
		murmur(who, data.keep.late[who], 6.0)
	elif not duet_on and not (ambient and duet(true)):
		murmur(who, said(who, "whisper"), 5.0)

# ---------------------------------------------------------------- what was done
func _did(what: String) -> void:
	did = {"what": what, "t": clock}

func kiss(who: String) -> void:
	await super.kiss(who)
	_did("afterKiss")

func bed_kiss_from(who: String, hers: bool) -> void:
	await super.bed_kiss_from(who, hers)
	_did("afterKiss")

func hug(who: String) -> void:
	await super.hug(who)
	_did("afterHug")

func read_aloud() -> void:
	room.player.hands.turn_page()
	await super.read_aloud()
	_did("read")

func give_hairpin() -> void:
	await super.give_hairpin()
	_did("afterGift")

func give_violet() -> void:
	await super.give_violet()
	_did("afterGift")

func spin_bottle() -> void:
	await super.spin_bottle()
	_did("afterBottle")

# after a long while with one of them, the other waves you on, warmly. Once an evening.
func talk_to(who: String) -> void:
	if busy or in_bed:
		return
	_hush()
	with_count = with_count + 1 if with_who == who else 1
	with_who = who
	await super.talk_to(who)
	hello_in[who] = 45.0
	if ambient and with_count >= 3 and not jealous_said and not busy and not in_bed:
		jealous_said = true
		murmur(other(who), extra(other(who), "jealous"))

func take(id: String) -> void:
	super.take(id)
	var who: String = "elenwe" if id == "hairpin" else "juniper"
	var list: Array = data.extra[who].reactions.get("touchedHairpin" if id == "hairpin" else "touchedViolet", [])
	if ambient and not list.is_empty():
		get_tree().create_timer(2.8 / quick).timeout.connect(func():
			if not busy:
				murmur(who, pick(list, "touch" + id)))

# ---------------------------------------------------------------- bedtime
func get_into_bed() -> void:
	if busy or in_bed:
		return
	_hush()
	await super.get_into_bed()
	bed_clock = 0.0
	late_bed = false
	if ambient:
		_bedtime_talk()

# the two of them settling in, then one on the bed itself
func _bedtime_talk() -> void:
	var ways: Array = data.duo.bedtime.gettingIn
	if await play_duet(ways[randi() % ways.size()], true) and in_bed and not menu_open:
		var who: String = BOTH[randi() % 2]
		murmur(who, pick(data.extra[who].room.sleep, who + "sleep"))

func get_up() -> void:
	tucked = false
	_hush()
	await super.get_up()

func tuck_in() -> void:
	tucked = true
	await super.tuck_in()

func _beats(beats: Array) -> void:
	for beat in beats:
		next_cue = beat[2] if beat.size() > 2 else ""
		await line(beat[0], beat[1])

func tuck_extra(stage: String) -> void:
	var who: String = BOTH[randi() % 2]
	match stage:
		"lamps":
			var ways: Array = data.duo.bedtime.lampsDown
			await _beats(ways[randi() % ways.size()])
		"tucked":
			await line(who, extra(who, "tuckIn"))
		"lullaby":
			if randf() < 0.5:
				var duo: Dictionary = data.duo.bedtime.lullabyDuet
				await _beats(duo.intro + duo.lines + duo.after)
			else:
				var song: Dictionary = data.extra[who].lullaby
				await line(who, pick(song.intro, who + "lulli"))
				var verses: Array = song.verses
				for i in [0, 1, verses.size() - 1]:
					await line(who, verses[i])
				await line(who, pick(song.after, who + "lulla"))
		"goodnight":
			tucked = false
			if randf() < 0.3:
				var ways: Array = data.duo.bedtime.last
				await _beats(ways[randi() % ways.size()])
			else:
				await line(who, extra(who, "goodnight"))

# ---------------------------------------------------------------- leaving
# said as you open the way out (room.gd open_shell)
func goodbye() -> void:
	if busy or in_bed:
		return
	_hush()
	_begin()
	var late := day_part() == "late"
	if randf() < 0.5:
		var ways: Array = data.duo.goodbyesLate if late else data.duo.goodbyes
		for beat in ways[randi() % ways.size()]:
			await line(beat[0], beat[1], 2.2)
	else:
		var who: String = BOTH[randi() % 2]
		await line(who, extra(who, "goodbyeLate" if late else "goodbye"), 2.6)
	_end()

# ---------------------------------------------------------------- stories, leaves and stars
func extra_options(who: String) -> Array:
	return [["Ask her for a story", "story"]] if who == "juniper" else [["Ask her to read your leaves", "leaves"]]

func extra_choice(who: String, id) -> void:
	if str(id) == "story":
		await tell_story(who)
	elif str(id) == "leaves":
		await elenwe_reading()

# Elenwë reads a cup herself, from her own cards
func elenwe_reading() -> void:
	var who := "elenwe"
	await come(who, 0.66)
	await you("(You hand her your cup.)")
	face(who, "blush", 0.4)
	var card: Dictionary = pick(data.extra[who].fortuneReading, "ereading")
	await choose("Read in your cup by Elenwë\n\n%s   %s\n\n%s" % [card.g, card.n, card.f], [["Put the card down", 1]])
	cam = {"look": func(): return eyes_of(who), "k": 2.5}
	await line(who, card.s)
	await fond(who, 1)

func tell_story(who: String) -> void:
	await come(who, 0.85)
	var frames: Dictionary = data.extra[who].storyFrames
	var tale: Dictionary = pick(data.extra[who].stories, who + "story")
	await line(who, pick(frames.open, who + "sto"))
	await line(who, str(pick(frames.title, who + "stt")).replace("{t}", tale.title))
	room.player.hands.turn_page()
	glow_to = 0.3
	for i in tale.lines.size():
		await line(who, tale.lines[i], 1.1 + str(tale.lines[i]).length() * 0.03)
		if i == tale.lines.size() / 2 and not frames.get("asides", []).is_empty():
			await line(who, pick(frames.asides, who + "sta"))
	await line(who, pick(frames.end, who + "ste"))
	glow_to = 0.0
	await fond(who, 1)

func tea_fortune() -> void:
	var before: String = memory.flags.get("leaf", "")
	var again: bool = memory.flags.has("leavesToday")
	await super.tea_fortune()
	var drawn: String = memory.flags.get("leaf", "")
	if drawn == before:
		return
	for f in data.leaf.fortunes:
		if f.n == drawn and int(f.get("out", 0)) and not again:
			await line("juniper", pick(["I mean it, by the way. The leaves and me, we both want you to have good things out there too.", "And I'll ask how it went. Not to nag. I just like hearing about your days."], "lfo"))
			return
	if randf() < 0.35:
		cam = {"look": func(): return eyes_of("elenwe"), "k": 2.5}
		await line("elenwe", extra("elenwe", "fortuneAside"))

func stargaze() -> void:
	await super.stargaze()
	var who: String = BOTH[randi() % 2]
	cam = {"look": func(): return eyes_of(who), "k": 2.2}
	await line(who, extra(who, ["constellations", "starsTalk", "starsSleepy"][2 if day_part() == "late" else randi() % 2]))

# said when her hand is in yours
func held_line(who: String) -> void:
	var list: Array = data.extra[who].reactions.get("handHeld", [])
	if not list.is_empty():
		await line(who, pick(list, who + "handHeld"))

# ---------------------------------------------------------------- the pack's dares for the bottle
func _mine(text: String) -> String:
	var s := RegEx.create_from_string("\\bthe (two|three) of you\\b").sub(text.replace("whoever the bottle points at", "me"), "the $1 of us", true)
	s = RegEx.create_from_string("\\btheir\\b").sub(s, "my", true)
	s = RegEx.create_from_string("\\bthem\\b").sub(s, "me", true)
	return s.trim_suffix(".")

func dare_pool(who: String) -> Array:
	var out := DARES.duplicate()
	for id in pack_list:
		var d: Dictionary = pack_list[id]
		if int(d.get("minHearts", 5)) > _level(who):
			continue
		var text := str(d.text)
		var call_ := text.replace("whoever the bottle points at", "{you}").replace("the other girl", "me")
		call_ = RegEx.create_from_string("\\bthem\\b").sub(call_, "{you}", true)
		call_ = RegEx.create_from_string("\\btheir\\b").sub(call_, "our guest’s", true)
		out.append({"id": id, "cozy": d.kind == "cozy", "call": call_, "label": _mine(text.replace("the other girl", "{other}"))})
	return out

func dare_passed(who: String) -> void:
	cam_her(who)
	await line(who, pick(data.duo.dares.pass.get(who, ["Pass, then. No harm done."]), "bpass" + who))

# curled up against you; with both, from either side
func nestle(who: String, secs: float, both := false) -> void:
	var them: Array = BOTH if both else [who]
	for i in them.size() - 1:
		scoot(them[i], "close")
	await scoot(them[-1], "close" if both else "beside")
	for g in them:
		folk.figures[g].tilt_to = side_of(g) * 0.28
		face(g, "shut", 1.0)
		face(g, "blush", 0.7)
	cam_table(func(): return TABLE.lerp(eyes_of(who), 0.42), 1.6)
	glow_to = 0.6
	lids_to = 0.28
	sound("heart")
	await wait(secs)
	sound("heart")
	await wait(1.0)
	glow_to = 0.0
	lids_to = 0.0
	for g in them:
		folk.figures[g].tilt_to = 0.0
		face(g, "shut", 0.0)
	cam_her(who, 2.4)

# a kiss on the forehead, or on your hand
func peck(who: String, hand: bool) -> void:
	var f: Dictionary = folk.figures[who]
	await scoot(who, "close")
	face(who, "blush", 0.8)
	if hand:
		f.hands = hold_hand(who)
		f.nod_to = -0.24
		cam_table(func(): return eyes_of(who) + Vector3(0, -0.14, 0), 2.0)
	else:
		f.hands = shoulders(who, 0.0, 0.02)
		cam_table(func(): return mouth_of(who) + Vector3(0, -0.06, 0), 1.8)
		lids_to = 0.3
	await wait(0.8)
	face(who, "shut", 1.0)
	face(who, "kiss", 0.7)
	glow_to = 0.5
	await wait(0.7)
	sound("kiss")
	await wait(0.9)
	face(who, "kiss", 0.0)
	face(who, "shut", 0.0)
	f.nod_to = 0.0
	f.hands = null
	glow_to = 0.0
	lids_to = 0.0
	cam_her(who, 2.2)
	await wait(0.4)

# what the touch in a dare looks like
func act(action: String, who: String) -> void:
	var f: Dictionary = folk.figures[who]
	match action:
		"kiss-cheek": await cheek_kiss(who, true)
		"kiss-forehead": await peck(who, false)
		"kiss-hand": await peck(who, true)
		"head-on-shoulder": await nestle(who, 3.2)
		"cuddle": await nestle(who, 4.2)
		"blanket": await nestle(who, 3.0, true)
		"quiet":
			glow_to = 0.4
			lids_to = 0.2
			await wait(4.0)
			glow_to = 0.0
			lids_to = 0.0
		"hold-hands":
			await scoot(who, "beside")
			await hold_for_a_round(who)
		"whisper":
			await wait(0.5)
			f.tilt_to = 0.0
			glow_to = 0.0
			lids_to = 0.0
		"dance":
			await scoot(who, "close")
			f.hands = hold_hand(who)
			face(who, "blush", 0.6)
			for i in 6:
				f.tilt_to = -0.13 if i % 2 == 1 else 0.13
				await wait(0.8)
			f.tilt_to = 0.0
			f.hands = null
		"tea", "braid": await wait(1.5)
		"tickle":
			giggle(who)
			await wait(0.7)
			await you(["Ha! That tickles!", "Stop, stop! Mercy!"][randi() % 2])
		"compliment", "exchange": face(who, "blush", 1.0)

func pack_dare(id: String, who: String) -> void:
	if not pack_list.has(id):
		return
	var d: Dictionary = pack_list[id]
	var action: String = d.get("action", "")
	if action == "whisper":
		await scoot(who, "close")
		face(who, "blush", 0.7)
		folk.figures[who].tilt_to = 0.1 if who == "elenwe" else -0.1
		glow_to = 0.4
		lids_to = 0.15
	elif action in ["tickle", "braid", "kiss-cheek"]:
		await scoot(who, "close")
	cam_her(who)
	if d[who].has("do"):
		await line(who, d[who]["do"])
	await act(action, who)
	await fond(who, 3 if d.kind == "cozy" else 2)
	var o := other(who)
	var watching: Array = data.duo.dares.bothWatch.get(o, [])
	var after: Array = data.duo.dares.afterDare.get(who, [])
	if not watching.is_empty() and randf() < 0.25:
		cam_her(o)
		flash(o, "wide", 0.8)
		await line(o, pick(watching, "bpw" + o))
	elif not after.is_empty() and randf() < 0.3:
		cam_her(who)
		await line(who, pick(after, "bpa" + who))

func your_count() -> int:
	return YOURS + pack_for_you.size()

# when the bottle points at you: one of them reads it out, you do it or pass, and whoever it was for answers
func pack_yours(n: int) -> void:
	var d: Dictionary = pack_for_you[n]
	var action: String = d.get("action", "")
	var a: String = BOTH[randi() % 2]
	var r: String = BOTH[randi() % 2]
	var named: String = "me" if r == a else NAMES[r]
	var text := RegEx.create_from_string("whoever the bottle points at|\\bthem\\b").sub(str(d.text), named, true)
	text = RegEx.create_from_string("\\btheir\\b").sub(text, "my" if r == a else named + "’s", true)
	cam_her(a)
	await line(a, "Dare: " + text.substr(0, 1).to_lower() + text.substr(1))
	if await choose("", [["Do it", 1], ["Pass this one", 0]]) != 1:
		await you("Pass.")
		await dare_passed(a)
		return
	await you(PACK_YOU[randi() % PACK_YOU.size()])
	if action in ["hold-hands", "head-on-shoulder", "cuddle", "blanket", "quiet"]:
		await act(action, r)
	elif d.kind == "cozy":
		await scoot(r, "close")
		glow_to = 0.4
	cam_her(r)
	face(r, "blush", 0.8)
	if action.begins_with("kiss"):
		sound("kiss")
		await wait(0.5)
	await line(r, d[r].you)
	glow_to = 0.0
	await fond(r, 3 if d.kind == "cozy" else 2)
