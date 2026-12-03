extends "res://scripts/together_more.gd"
## The companions pack's hearts and memory, ported from "the companions pack" part of web/bedroom/playable.html with the
## lines of web/shared/companions (merged into data/together.json by scripts/godot/extract_together_lines.mjs): points
## toward each heart with a daily cap, pet names and your own name, lines kept for certain hearts, milestones, moods,
## what they ask after, passing it on, comforting you, and forgetting. Kept only in user://together.json.

const POINTS := [0, 6, 20, 44, 80, 130]      # points at which each heart is full (memory.json hearts.pointsToNext)
const DAY_CAP := 8                           # from each of them, silently
const NIGHTS := [3, 7, 14, 30, 50, 100]
const SAID := 8                              # the last lines you typed that are kept
const LONG_WORDS := ["work", "school", "exam"]

var clock := 0.0             # seconds spent in the room, for "a little while ago"
var said_now := "that"       # what {said} stands for just now
var pet_kept := {}           # one name per heart, for the evening
var share := {}              # something the other one has heard about, to be passed on
var shared := false
var comforted := false

func setup(r) -> void:
	super.setup(r)
	tidy()

# anything a save from before this lacks; hearts never come out lower
func tidy() -> void:
	var now := Time.get_unix_time_from_system()
	var fresh := {"name": "", "today": {}, "met": now, "miles": [], "mood": "", "flags": {}, "facts": [], "remember": true}
	for k in fresh:
		if not memory.has(k):
			memory[k] = fresh[k]
	var typed: Array = memory.get("said", []) if memory.get("said") is Array else []
	memory.said = typed.filter(func(x): return x is String).slice(-SAID)
	for who in NAMES:
		var m: Dictionary = memory[who]
		m.pts = maxf(float(m.get("pts", 0.0)), pts_of(float(m.love)))
		m.love = maxf(float(m.love), love_of(m.pts))

# ---------------------------------------------------------------- hearts
func love_of(p: float) -> float:
	var l := 0
	while l < 5 and p >= POINTS[l + 1]:
		l += 1
	return 100.0 if l >= 5 else 20.0 * l + 20.0 * (p - POINTS[l]) / (POINTS[l + 1] - POINTS[l])

func pts_of(love: float) -> float:
	if love >= 100.0:
		return POINTS[5]
	var l := mini(4, int(love / 20.0))
	return POINTS[l] + (love - 20.0 * l) / 20.0 * (POINTS[l + 1] - POINTS[l])

# half of what the moment is worth, and no more than the day has room for
func gain(who: String, worth: int) -> void:
	if worth <= 0:
		return
	tidy()
	var day := Time.get_date_string_from_system()
	if memory.today.get("day", "") != day:
		memory.today = {"day": day, "elenwe": 0, "juniper": 0}
	var add: int = mini(maxi(1, ceili(worth / 2.0)), maxi(0, DAY_CAP - int(memory.today[who])))
	memory.today[who] = int(memory.today[who]) + add
	var m: Dictionary = memory[who]
	m.pts = minf(POINTS[5], float(m.pts) + add)
	m.love = maxf(float(m.love), love_of(m.pts))

func fond(who: String, n: int) -> void:
	var before := _level(who)
	gain(who, n)
	folk.figures[who].face_to.blush = 1.0
	_hud()
	save()
	_float_heart(who)
	if _level(who) > before and data.upline.has(who):
		await line(who, data.upline[who][_level(who) - 1])

# ---------------------------------------------------------------- words
# is this line for the hearts you have?
func fits(x) -> bool:
	if not (x is String) or not data.gates.has(x):
		return true
	var g: Dictionary = data.gates[x]
	var l := _level(g.n)
	return l >= int(g.min) and l <= int(g.max)

func pick(list: Array, key: String):
	var seen: Array = used.get_or_add(key, [])
	var open := []
	for round_ in 2:
		if round_ == 1:
			seen.clear()
		for i in list.size():
			if not seen.has(i) and fits(list[i]):
				open.append(i)
		if not open.is_empty():
			break
	var n: int = open[randi() % open.size()] if not open.is_empty() else randi() % list.size()
	seen.append(n)
	return list[n]

func pet(who: String) -> String:
	var l := _level(who)
	var key := who + str(l)
	if not pet_kept.has(key):
		var rungs: Array = data.companions[who].petNames
		var names: Array = rungs[mini(l, rungs.size() - 1)].names
		pet_kept[key] = "dear" if names.is_empty() else names[0 if randf() < 0.6 else randi() % names.size()]
	return pet_kept[key]

func fill(who: String, text: String) -> String:
	var p := pet(who)
	var own: String = memory.get("name", "")
	var s := text.replace("{you}", own if own != "" else p).replace("{pet}", p).replace("{other}", NAMES[other(who)])
	var at := s.find("{said}")
	while at >= 0:
		var w := said_now
		if at == 0 or (at >= 2 and s[at - 1] == " " and s[at - 2] in ".!?:"):
			w = w.substr(0, 1).to_upper() + w.substr(1)
		s = s.substr(0, at) + w + s.substr(at + 6)
		at = s.find("{said}", at + w.length())
	return s.substr(0, 1).to_upper() + s.substr(1)

func clean_name(t: String) -> String:
	var out := ""
	for c in t:
		out += " " if c.unicode_at(0) < 32 or c in "<>{}" else c
	return out.strip_edges().left(24).strip_edges()

# ---------------------------------------------------------------- coming in, and staying over
# once, early on: what shall we call you?
func ask_name() -> void:
	if busy or in_bed:
		return
	_begin()
	var who: String = ["elenwe", "juniper"][randi() % 2]
	var words: Dictionary = data.memory.petNameRules
	cam = {"look": func(): return eyes_of(who), "k": 2.5}
	await line(who, pick(words.asking[who], "ask" + who))
	entry.text = ""
	entry.placeholder_text = "Your name (empty line or Esc to keep it to yourself)"
	entry.visible = true
	Slot.mouse(self, Input.MOUSE_MODE_VISIBLE)
	entry.grab_focus()
	var t = await chosen
	entry.visible = false
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	memory.flags.askedName = 1
	memory.name = clean_name("" if t == null else str(t))
	save()
	if memory.name == "":
		await line(who, pick(words.skippedName[who], "skip" + who))
	else:
		await you(memory.name)
		await line(who, data.keep.first[who])
	_end()

func greet() -> void:
	if busy or in_bed:
		return
	tidy()
	await super.greet()
	if not left_early and not memory.flags.has("askedName") and memory.name == "" and _level("elenwe") <= 1 and _level("juniper") <= 1:
		await ask_name()

func sleep() -> void:
	await super.sleep()
	if int(memory.nights) in NIGHTS:
		var who: String = ["elenwe", "juniper"][randi() % 2]
		await line(who, str(data.keep.nights[who]).replace("{n}", str(int(memory.nights))))

# ---------------------------------------------------------------- what they keep of what you type
# the last few things you typed, as the web page keeps them; never while you have asked them not to remember, and never
# anything that set off the safety message
func answer(who: String, text: String) -> String:
	tidy()
	var low := text.to_lower().replace("\u2018", "'").replace("\u2019", "'")
	if memory.remember and _found(CRISIS, low) == null:
		memory.said.append(text.left(140))
		while memory.said.size() > SAID:
			memory.said.pop_front()
		save()
	return await super.answer(who, text)

func topic_of(text: String) -> Dictionary:
	var found := super.topic_of(text)
	if found.is_empty() or found.word == "":
		return found
	# "work deadline" is one thing, not two
	var long := []
	for id in LONG_WORDS:
		long.append_array(_topic(id).get("keywords", []))
	if found.word in long:
		var next := _found("^\\s+([a-z']+)", text.substr(int(found.at) + str(found.word).length()))
		if next != null and next.get_string(1) in long and next.get_string(1) != found.word:
			found.word = str(found.word) + " " + next.get_string(1)
	return found

# how they name the thing when they come back to it
func noun(id: String, k: String) -> String:
	if k == "":
		return "that"
	var s := "that"
	match id:
		"work": s = "the work thing" if k == "work" else "your " + k
		"school": s = "the studying" if k.begins_with("stud") else (k if k in ["school", "uni", "university", "college"] else "your " + k)
		"exam", "family": s = "your " + k
		"friend":
			if k in ["friend", "friends"]: s = "seeing your " + k
			elif k.begins_with("hang"): s = "hanging out"
			elif k == "party": s = "the party"
			elif k == "dinner with": s = "dinner"
			else: s = "catching up"
		"pet": s = "your " + k.trim_prefix("my ")
		"unwell":
			if k in ["sick", "ill"]: s = "feeling " + k
			elif k in ["doctor", "hospital"]: s = "the " + k
			elif k in ["injured", "hurts", "in pain"]: s = "being hurt"
			else: s = "your " + k.trim_prefix("a ").trim_prefix("my ")
		"worry": s = "what was worrying you"
		"hobby": s = "running" if k.contains("run") else ("the garden" if k == "garden" else k)
		"trip":
			if k.begins_with("travel"): s = "the travelling"
			elif k.begins_with("mov"): s = "the move"
			elif k.begins_with("new "): s = "the " + k
			elif k == "away for": s = "your time away"
			else: s = "your " + k
		"good": s = "your good news"
	return s.left(48)

# the sentence round the word, and no more than eighty letters of it
func _clause(raw: String, at: int) -> String:
	var a := at
	var b := at
	while a > 0 and not raw[a - 1] in ".!?;\n":
		a -= 1
	while b < raw.length() and not raw[b] in ".!?;\n":
		b += 1
	var s := raw.substr(a, b - a).strip_edges()
	if s.length() > 80:
		var k := maxi(0, mini(at - a - 30, s.length() - 80))
		s = s.substr(k, 80)
		var first := s.find(" ")
		if first >= 0:
			s = s.substr(first + 1)
		var last := s.rfind(" ")
		if last >= 0:
			s = s.left(last)
	return s.replace("<", " ").replace(">", " ").strip_edges()

# the other one says her piece, softly, about looking after yourself
func comfort(who: String) -> void:
	var list: Array = data.duo.comfortTogether.closing.get(who, [])
	if not list.is_empty():
		await line(who, pick(list, "pcl" + who))

# looks over what you typed: real danger stops the play; a request to forget opens that menu; an everyday topic is kept
func heard(who: String, raw: String) -> bool:
	tidy()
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
	var top := {} if found.is_empty() else _topic(found.id)
	if top.is_empty():
		return false
	var id: String = found.id
	var now := Time.get_unix_time_from_system()
	var fresh: bool = not topics_said.has(id)
	var said_as := noun(id, found.word)
	var kept = null
	for f in memory.facts:
		if f.topic == id and f.state == "open" and now - f.ts < 172800.0:
			kept = f
	if kept != null:
		kept.text = _clause(raw, found.at)
		kept.said = said_as
	elif fresh:
		memory.facts.append({"topic": id, "text": _clause(raw, found.at), "said": said_as, "ts": now, "due": now + float(top.get("callbackAfterHours", 720)) * 3600.0, "by": who, "state": "open", "skips": 0})
		while memory.facts.size() > 24:
			var closed := 0
			for i in memory.facts.size():
				if memory.facts[i].state == "closed":
					closed = i
					break
			memory.facts.remove_at(closed)
	else:
		return false
	topics_said[id] = true
	if fresh and found.word != "" and not shared and top.get("kind", "") == "event":
		shared = true
		share = {"said": said_as, "by": who, "t": clock + 45.0}
	var low: bool = id in ["sad", "lonely", "worry"]
	if low:
		memory.mood = "hard"
	elif id == "good":
		memory.mood = "good"
	save()
	var ack: Array = top[who].get("ack", [])
	if not fresh or ack.is_empty():
		return false
	said_now = said_as
	await line(who, pick(ack, "pack" + id + who))
	await fond(who, 3)
	if low and not comforted:
		comforted = true
		await comfort(other(who))
	elif not memory.flags.has("memTold"):
		memory.flags.memTold = 1
		save()
		await line(who, HINT[who])
	return true

# ---------------------------------------------------------------- asking after it, and milestones
func reached(when: String) -> bool:
	var m := _found("(\\d+)$", when)
	if m == null:
		return false
	var n := int(m.get_string(1))
	if when.begins_with("visits"):
		return int(memory.visits) >= n
	if when.begins_with("days since"):
		return (Time.get_unix_time_from_system() - float(memory.met)) / 86400.0 >= n
	if when.begins_with("hearts"):
		return maxi(_level("elenwe"), _level("juniper")) >= n
	return false

# one at most on the way in: a milestone, then one thing to ask after, or else how you seemed last time
func recall(gap: String) -> void:
	tidy()
	var now := Time.get_unix_time_from_system()
	memory.facts = memory.facts.filter(func(f): return not _topic(f.topic).is_empty() and now - f.ts < (float(_topic(f.topic).get("ttlDays", 7)) if f.state == "open" else 30.0) * 86400.0)
	var hit: Array = data.memory.milestones.list.filter(func(m): return not m.id in memory.miles and reached(str(m.when)))
	for m in hit:
		memory.miles.append(m.id)
	save()
	if not hit.is_empty() and int(memory.visits) > 1:
		var one: String = ["elenwe", "juniper"][randi() % 2]
		await line(one, hit[-1].get(one))
	if asked or gap == "soon" or gap == "" or not memory.remember:
		return
	var due: Array = memory.facts.filter(func(f): return f.state == "open" and now >= f.due)
	if due.is_empty():
		await _mood()
		return
	var rank := func(f): return 0 if _topic(f.topic).get("kind", "") == "event" else 1
	due.sort_custom(func(a, b): return a.ts < b.ts if rank.call(a) == rank.call(b) else rank.call(a) < rank.call(b))
	var f: Dictionary = due[0]
	var top := _topic(f.topic)
	var who: String = f.by
	var words: Dictionary = top[who]
	if words.get("callback", []).is_empty():
		return
	said_now = f.get("said", "that")
	asked = true
	var event: bool = top.get("kind", "") == "event"
	cam = {"look": func(): return eyes_of(who), "k": 2.5}
	await line(who, _one(words.callback, ""))
	var options := [["It went well" if event else "Better, thank you", "good"], ["It was rough" if event else "Still rough", "hard"]]
	if int(f.skips) == 0:
		options.append(["I haven’t yet" if event else "Ask me another day", "skipped"])
	var r = await choose("", options)
	for o in options:
		if r != null and o[1] == r:
			await you(o[0] + ".")
	if r == null or r == "skipped":
		if int(f.skips) > 0:
			f.state = "closed"
		else:
			f.skips = 1
			f.due = now + 86400.0
		f.outcome = "skipped"
		save()
		if r != null:
			await line(who, _one(words.get("skipped"), LATER[who]))
		return
	f.state = "closed"
	f.outcome = r
	memory.mood = r
	save()
	if r == "good":
		face(who, "blush", 0.6)
	if not words.get(r, []).is_empty():
		await line(who, _one(words[r], ""))
	var after: Array = data.extra[who].news[r]
	if not after.is_empty():
		await line(who, pick(after, "news" + r + who))
	await fond(who, 3)
	if r != "good":
		comforted = true
		await comfort(other(who))

func _mood() -> void:
	var mood: String = memory.mood
	var words: Dictionary = data.memory.greetings.withMood
	if mood == "" or not words.has(mood):
		return
	var who: String = ["elenwe", "juniper"][randi() % 2]
	memory.mood = ""
	save()
	await line(who, _one(words[mood].get(who), ""))
	if mood == "hard":
		var scenes: Array = data.duo.comfortTogether.scenes
		if not scenes.is_empty():
			for beat in scenes[randi() % scenes.size()]:
				await line(beat[0], beat[1])
		comforted = true
		await comfort(other(who))

# ---------------------------------------------------------------- "what you remember about me"
func memory_menu(who: String) -> void:
	tidy()
	var words: Dictionary = data.memory.forget[who]
	var menu: Array = data.memory.forget.menu
	await line(who, _one(words.get("asked"), "Of course. It is yours to give and yours to take back."))
	for round_ in 4:
		var c = await choose("What they remember", [["What do you remember about me?", "list"], [menu[0], "facts"], [menu[1], "all"],
			[menu[2], "stop"] if memory.remember else ["You can remember things again", "start"], ["Never mind", null]])
		if c == null:
			return
		match c:
			"list": await you("What do you remember about me?")
			"facts": await you(str(menu[0]) + ".")
			"all": await you(str(menu[1]) + ".")
			"stop": await you(str(menu[2]) + ".")
			"start": await you("You can remember things again.")
		if c == "list":
			var kept: Array = memory.facts.slice(maxi(0, memory.facts.size() - 4)).map(func(f): return "“%s”" % f.text)
			var text := ""
			if not kept.is_empty():
				text = ("This is what I have kept: " if who == "elenwe" else "Okay! Here’s what I’ve got: ") + "; ".join(PackedStringArray(kept))
				if memory.name != "":
					text += ". And your name." if who == "elenwe" else ". And your name! Obviously!"
				else:
					text += "."
			elif memory.remember:
				text = "Nothing yet but your footsteps, and how you take your tea." if who == "elenwe" else "Nothing yet! Blank page! Well. I know you like the good cushion."
			else:
				text = "Nothing. You asked me not to keep things, and I have not." if who == "elenwe" else "Nothing! You said not to, so I didn’t!"
			await line(who, text, 5.0)
			continue
		if c == "start":
			memory.remember = true
			save()
			await line(who, "Then I shall, gladly, and carefully." if who == "elenwe" else "Okay! Remembering's back on! I'll be so careful with it!")
			return
		if c == "all" and await choose("Hearts and your name too?", [["Yes, forget everything", 1], ["No, keep those", 0]]) != 1:
			continue
		forget(c)
		await line(who, _one(words.get("stopped" if c == "stop" else "done"), "Forgotten."))
		return

# "facts" lets go of what you told them; "stop" also keeps nothing new; "all" is a clean beginning
func forget(how: String) -> void:
	memory.facts = []
	memory.said = []
	memory.mood = ""
	topics_said.clear()
	share = {}
	said_now = "that"
	for k in ["dayWas", "did", "didAt", "didSaid", "kept", "keptSaid", "leaf", "memTold"]:
		memory.flags.erase(k)
	if how == "stop":
		memory.remember = false
	if how == "all":
		memory.flags.erase("slept")
		memory.flags.erase("askedName")
		memory.name = ""
		memory.miles = []
		memory.met = Time.get_unix_time_from_system()
		memory.visits = 1
		memory.nights = 0
		memory.days = 1
		memory.streak = 1
		memory.today = {}
		pet_kept.clear()
		for n in NAMES:
			memory[n] = {"love": 0.0, "pts": 0.0, "kisses": 0}
		_hud()
	save()
