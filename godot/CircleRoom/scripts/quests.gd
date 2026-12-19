extends RefCounted
## Organic quests (data/quests.json holds every word). Nobody gives you one: when you stop to talk to someone a second time
## they may mention a small errand, and you may take it up (1) or leave it (2, or just walk away; they will mention it again
## another day). No timers, no failing, nothing blocks anything. Goals are satisfied by journal entries (Journal.add reports
## each new entry here) or by talking to someone; a goal you had already met counts at once. Goals can be done in any order;
## bring the news back to the giver. Progress is kept in user://quests.json (not while a self-check runs) and shows as a
## page in your journal (Quests.page).
##
## Callers: residents.gd talk(), together.gd chat() (Elenwë and Juniper), journal.gd (event), journal pages (page).
## preload it; no class name.

const Journal := preload("res://scripts/journal.gd")
const DATA := "res://data/quests.json"
const FILE := "user://quests.json"

static var active := {}          # quest id -> {"met": {goal key: true}}
static var done := {}            # quest id -> true
static var offered := {}         # quest id -> times offered (never blocks: just a count)
static var file := FILE
static var loaded := false
static var _defs: Array = []
static var _ui: CanvasLayer

static func defs() -> Array:
	if _defs.is_empty() and FileAccess.file_exists(DATA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if d is Dictionary:
			_defs = d.get("quests", [])
	return _defs

static func quest(id: String) -> Dictionary:
	for q in defs():
		if q.id == id:
			return q
	return {}

static func reset() -> void:
	active = {}
	done = {}
	offered = {}
	loaded = true

static func _load(n: Node) -> void:
	if loaded:
		return
	loaded = true
	if Journal._testing(n) or not FileAccess.file_exists(file):
		return
	var m = JSON.parse_string(FileAccess.get_file_as_string(file))
	if m is Dictionary:
		active = m.get("active", {}) if m.get("active") is Dictionary else {}
		done = m.get("done", {}) if m.get("done") is Dictionary else {}
		offered = m.get("offered", {}) if m.get("offered") is Dictionary else {}

static func _save(n: Node) -> void:
	if Journal._testing(n):
		return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"active": active, "done": done, "offered": offered}))

# ------------------------------------------------------------------ progress

static func _met(n: Node, id: String, g: Dictionary) -> bool:
	return active.get(id, {}).get("met", {}).has(g.key) or (not str(g.key).begins_with("talk:") and Journal.has(n, str(g.key)))

static func all_met(n: Node, id: String) -> bool:
	for g in quest(id).get("goals", []):
		if not _met(n, id, g):
			return false
	return true

static func is_active(n: Node, id: String) -> bool:
	_load(n)
	return active.has(id)

static func is_done(n: Node, id: String) -> bool:
	_load(n)
	return done.has(id)

## a quest this person can mention now: theirs, not taken up, not finished
static func available(n: Node, giver: String) -> Dictionary:
	_load(n)
	for q in defs():
		if q.giver == giver and not active.has(q.id) and not done.has(q.id):
			return q
	return {}

## a quest of this person's whose goals are all met, ready to be told
static func ready(n: Node, giver: String) -> Dictionary:
	_load(n)
	for id in active:
		var q := quest(id)
		if q.get("giver", "") == giver and all_met(n, id):
			return q
	return {}

static func start(n: Node, id: String) -> void:
	_load(n)
	if active.has(id) or done.has(id) or quest(id).is_empty():
		return
	active[id] = {"met": {}}
	_save(n)
	toast(n, "New errand: %s   (J for your journal)" % quest(id).title)

static func finish(n: Node, id: String) -> void:
	_load(n)
	if not active.has(id):
		return
	active.erase(id)
	done[id] = true
	_save(n)
	toast(n, "Errand done: %s" % quest(id).title)

## someone spoke to someone, or a journal entry was written: tick the goals it meets. Returns what a person says for it, if anything.
static func event(n: Node, key: String) -> String:
	_load(n)
	var say := ""
	for id in active:
		for g in quest(id).get("goals", []):
			if g.key == key and not active[id].met.has(key):
				active[id].met[key] = true
				say = str(g.get("line", ""))
				_save(n)
				if all_met(n, id):
					toast(n, "%s: all done. %s will want to hear." % [quest(id).title, quest(id).giver_name])
	return say

# ------------------------------------------------------------------ talk

## What someone says first to you (residents.gd). Returns {"text", "offer": quest id or ""}, text "" when they have nothing of this kind to say.
## `times` is how many times you have already talked to them this visit.
static func talk(n: Node, who: String, times: int) -> Dictionary:
	_load(n)
	var r := ready(n, who)
	if not r.is_empty():
		var text := str(r.done)
		finish(n, r.id)
		return {"text": text, "offer": ""}
	var heard := event(n, "talk:" + who)
	if heard != "":
		return {"text": heard, "offer": ""}
	if times >= 1:
		var q := available(n, who)
		if not q.is_empty():
			offered[q.id] = int(offered.get(q.id, 0)) + 1
			return {"text": str(q.offer), "offer": str(q.id)}
	return {"text": "", "offer": ""}

## the same, for the two who have the talk menu: lines and a choice, not a prompt
static func chat(n: Node, t, who: String, second: bool) -> void:
	var r := ready(n, who)
	if not r.is_empty():
		var text := str(r.done)
		finish(n, r.id)
		await t.line(who, text)
		return
	if not second:
		return
	var q := available(n, who)
	if q.is_empty():
		return
	offered[q.id] = int(offered.get(q.id, 0)) + 1
	await t.line(who, str(q.offer))
	var c = await t.choose("", [[str(q.accept), "yes"], [str(q.decline), "no"]])
	if c == "yes":
		await t.you(str(q.accept))
		start(n, q.id)
		await t.line(who, str(q.accepted))

# ------------------------------------------------------------------ the prompt for people outside the talk menu

## keys 1 (take it up) and 2 (not now); both close it, so does walking on for a while. Nothing else is held up.
static func prompt(n: Node, id: String) -> void:
	var q := quest(id)
	if q.is_empty() or n == null or not n.is_inside_tree():
		return
	close_prompt()
	_ui = CanvasLayer.new()
	_ui.layer = 40
	var box := PanelContainer.new()
	var l := Label.new()
	l.text = "%s\n[1] %s     [2] %s" % [q.title, q.accept, q.decline]
	l.add_theme_font_size_override("font_size", 18)
	box.add_child(l)
	_ui.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.position.y = 90
	n.get_tree().root.add_child(_ui)
	var h := Node.new()
	h.set_script(load("res://scripts/quests_keys.gd"))
	h.quest_id = id
	h.room = n
	_ui.add_child(h)

static func close_prompt() -> void:
	if _ui != null and is_instance_valid(_ui):
		_ui.queue_free()
	_ui = null

static func toast(n: Node, text: String) -> void:
	if n == null or not is_instance_valid(n) or not n.is_inside_tree():
		print("QUEST ", text)
		return
	if n.has_method("speak_line"):
		n.speak_line("Journal", text)

# ------------------------------------------------------------------ the journal page

static func page(n: Node) -> String:
	_load(n)
	if active.is_empty() and done.is_empty():
		return ""
	var text := "[font_size=26]Errands[/font_size]\n\n[i][font_size=15]Things people mentioned. None of them are urgent.[/font_size][/i]\n\n"
	for id in active:
		var q := quest(id)
		text += "[b]%s[/b]\n%s\n" % [q.title, q.summary]
		for g in q.goals:
			text += "  %s %s\n" % ["✓" if _met(n, id, g) else "·", g.text]
		if all_met(n, id):
			text += "  → Tell %s.\n" % q.giver_name
		text += "\n"
	if not done.is_empty():
		text += "[b]Done[/b]\n"
		for id in done:
			text += "[color=#a89c80]· %s[/color]\n" % quest(id).get("done_log", quest(id).get("title", id))
	return text
