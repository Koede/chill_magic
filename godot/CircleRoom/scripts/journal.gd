extends RefCounted
## Your journal (the one on the desk at home). It fills as you find things: every discovery, secret, bit of working magic
## and new place adds a short entry in your own voice, kept by room and dated from the castle clock; what is not found yet
## stays blank. Nothing here lists what is out there: a room you have been in shows a few empty lines, no names.
##
## Callers: discover.gd (_found), wing.gd (keep, for the web rooms' own secrets) and, for a new place, Journal.place().
## Kept in user://journal.json (never while a self-check runs). preload it; no class name, so a fresh checkout needs no re-import.
## An entry: {room, id, text, kind, day, hour}. Entries made from older saves (what discover.gd already knew you had
## found before this existed) are dated "some time ago".

const Clock := preload("res://scripts/castle_time.gd")      # not the autoload by name: a check without the game's autoloads must still compile this
const FILE := "user://journal.json"
const DATA := "res://data/discoveries.json"
const PER_PAGE := 3          # entries (and blank lines) to a page
const MAX_BLANK := 3         # blank lines shown at the foot of a room's last page
## kinds that get a line of their own in the journal; plain notes and letters you read do not (unless they carry a journal line)
const KINDS := ["magic", "curio", "tale", "charm", "tarot", "secret", "read", "place"]

static var entries: Array = []
static var visited := {}          # room -> true: rooms you have been in (a blank page for them)
static var threads: Dictionary = {}     # id -> {title, text, room, done}: things on your mind (the hook a dialogue or quest system writes to; see thread())
static var loaded := false
static var file := FILE         # journal_check.gd points it somewhere of its own
static var backfilled := false
static var _world := {}           # room -> its discoverable things, from the data file

# ------------------------------------------------------------------ keeping

static func reset() -> void:
	entries = []
	visited = {}
	threads = {}
	loaded = true
	backfilled = false

static func _load(n: Node) -> void:
	if loaded:
		return
	loaded = true
	if _testing(n):
		return
	if FileAccess.file_exists(file):
		var m = JSON.parse_string(FileAccess.get_file_as_string(file))
		if m is Dictionary:
			entries = m.get("entries", []) if m.get("entries") is Array else []
			visited = m.get("visited", {}) if m.get("visited") is Dictionary else {}
			threads = m.get("threads", {}) if m.get("threads") is Dictionary else {}

static func _save(n: Node) -> void:
	if _testing(n):
		return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"entries": entries, "visited": visited, "threads": threads}))

## a self-check is running in this copy of the game (as Slot.testing says; not named, so a bare check script still compiles this)
static func _testing(n: Node) -> bool:
	if n == null:
		return false
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.ends_with("test") or a.ends_with("grid.tscn"):
			return true
	return n.is_inside_tree() and n.get_viewport().has_meta("slot")

static func has(n: Node, id: String) -> bool:
	_load(n)
	return entries.any(func(e): return e.id == id)

## write one entry; false when that id is already in (or there is nothing to say)
static func add(n: Node, room: String, id: String, text: String, kind := "") -> bool:
	_load(n)
	if text.strip_edges() == "" or has(n, id):
		return false
	var c: Dictionary = {"hour": Clock.START, "day": 0}
	if n != null and n.is_inside_tree():
		var clock = n.get_tree().root.get_node_or_null("CastleTime")      # the autoload: this copy of the game's own day and hour
		if clock != null:
			c = clock.at(n)
	entries.append({"room": room, "id": id, "text": text, "kind": kind, "day": int(c.get("day", 0)), "hour": snappedf(float(c.get("hour", 0.0)), 0.1)})
	visited[room] = true
	_save(n)
	return true

## the first time you set foot in a place: its own line, which a room's page opens with
static func place(n: Node, room: String, title: String) -> void:
	_load(n)
	if has(n, "place:" + room):
		visited[room] = true
		return
	add(n, room, "place:" + room, "Came into %s for the first time." % _lower(title), "place")

## a room you have been in gets its page even before it has an entry
static func enter(n: Node, room: String) -> void:
	_load(n)
	if not visited.get(room, false):
		visited[room] = true
		_save(n)

## The hook for anything that wants to be remembered ("a quest", though nothing here is ever a task): a short title and a line
## in your own voice, optionally pinned to a room (the castle map, castle_map.gd, then marks that room with a small ribbon).
## Calling it again with the same id rewrites it; done=true turns it into a finished line. Nothing fails, nothing is listed
## unless something wrote it. Returns true when it is new.
static func thread(n: Node, id: String, title: String, text: String, room := "", done := false) -> bool:
	_load(n)
	if id == "" or title.strip_edges() == "":
		return false
	var fresh := not threads.has(id)
	threads[id] = {"title": title, "text": text, "room": room, "done": done or (threads.get(id, {}).get("done", false) and not fresh)}
	_save(n)
	return fresh

## the thread is finished (a no-op for one that was never written)
static func thread_done(n: Node, id: String) -> void:
	_load(n)
	if threads.has(id) and not threads[id].get("done", false):
		threads[id].done = true
		_save(n)

## ids of the threads still open, oldest first
static func open_threads(n: Node = null) -> Array:
	_load(n)
	return threads.keys().filter(func(k): return not threads[k].get("done", false))

# ------------------------------------------------------------------ your voice

## One discovery as a line in your own words (it.voice, if the data gives one, wins). "" for a thing that gets no line.
static func voice(it: Dictionary, room: String) -> String:
	if it.get("voice", "") != "":
		return str(it.voice)
	var kind: String = it.get("kind", "")
	var name_: String = str(it.get("name", "")).strip_edges()
	var j: String = str(it.get("journal", "")).strip_edges()
	var v := hash(str(it.get("id", ""))) % 3
	match kind:
		"magic":
			if name_ == "":
				return _first_person(j)
			return [
				"Watched %s for a good while. It did not mind." % name_,
				"Found %s, doing its small work as though I were not there." % name_,
				"%s. I tried it twice, just to be sure." % _cap(name_)][v]
		"curio":
			if name_ == "":
				return _first_person(j)
			return [
				"Picked up %s. It is mine now, I think." % name_,
				"Found %s. I put it back and then took it again." % name_,
				"%s, kept. Someone left it for me, or for no one." % _cap(name_)][v]
		"tale":
			if name_ == "":
				return _first_person(j)
			return [
				"%s. There is a story in it somewhere. I have the edge of it." % _cap(name_),
				"Stopped at %s for longer than I meant to." % name_,
				"%s. I will come back when it is quiet." % _cap(name_)][v]
		"charm":
			return "Learned the Finding Charm. Hidden things glint a little when I use it."
		"tarot":
			return "Drew three cards and did not quite believe them."
		"secret":
			var title: String = str(it.get("title", "")).strip_edges()
			var how: String = str(it.get("opens", "")).strip_edges()
			if title == "":
				return _first_person(j)
			if str(it.get("id", "")).begins_with("riddle_"):
				return "Answered %s." % _lower(title)
			var line := "Worked out the way into %s." % _lower(title) if how == "" else "Worked it out: %s." % _lower(_trim_stop(how))
			return line
		"read":
			return _first_person(j) if j != "" else ""
		"place":
			return j
	return _first_person(j)

## the web rooms' own journal lines are written plainly ("In the tower room: ..."); turn the stock ones round
static func _first_person(line: String) -> String:
	var l := line.strip_edges()
	if l.begins_with("Found "):
		return "I " + l.substr(0, 1).to_lower() + l.substr(1)
	if l.begins_with("Read "):
		return "I read " + l.substr(5)
	if l.begins_with("Learned "):
		return "I learned " + l.substr(8)
	return l

static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s.length() > 0 else s

static func _lower(s: String) -> String:
	if s.begins_with("The ") or s.begins_with("A ") or s.begins_with("An "):
		return s.substr(0, 1).to_lower() + s.substr(1)
	return s

static func _trim_stop(s: String) -> String:
	return s.trim_suffix(".")

# ------------------------------------------------------------------ the book

static func _things() -> Dictionary:
	if _world.is_empty() and FileAccess.file_exists(DATA):
		var all = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if all is Dictionary and all.get("rooms") is Dictionary:
			_world = all.rooms
	return _world

## what is in a room that has a line of its own in the journal (so what blank lines can stand for), by id
static func journalable(room: String) -> Array:
	var out := []
	for it in _things().get(room, []):
		if it is Dictionary and it.get("kind", "") in KINDS and voice(it, room) != "":
			out.append(it.id)
	return out

## things that Discover already knew you had found before the journal existed
static func backfill(n: Node, found: Dictionary) -> void:
	_load(n)
	if backfilled or found.is_empty():
		return
	backfilled = true
	var changed := false
	for room in _things():
		for it in _things()[room]:
			if it is Dictionary and found.has(it.get("id", "")) and not has(n, it.id) and it.get("kind", "") in KINDS:
				var t := voice(it, room)
				if t != "":
					entries.append({"room": room, "id": it.id, "text": t, "kind": it.kind, "day": -1, "hour": 0.0})
					visited[room] = true
					changed = true
	if changed:
		_save(n)

static func when(e: Dictionary) -> String:
	if int(e.get("day", 0)) < 0:
		return "some time ago"
	var hr: float = float(e.get("hour", 0.0))
	return "day %d, %s" % [int(e.day) + 1, Clock.phase(hr)]

const PLACES := {"circle": "My own room", "entrance-hall": "The Entrance Hall", "dining-hall": "The Dining Hall", "library": "The Library"}

static func title_of(room: String) -> String:
	if room == "circle":
		return "My own room"
	var wings: Dictionary = load("res://scripts/castle.gd").room(room)
	if wings.has("title"):
		return str(wings.title).replace("The Grand ", "The ")
	return PLACES.get(room, room.replace("-", " ").capitalize())

## the book as pages of text. `from` is the room whose page is wanted first (the page_of dictionary says where each starts).
static func pages(n: Node, found = null, page_of: Dictionary = {}) -> Array:
	_load(n)
	if found is Dictionary:
		backfill(n, found)
	var out := ["[center][font_size=30]My journal[/font_size]\n\n[i]Wrenhaven Academy[/i]\n\n\n[font_size=16]Written as I go.\nThe empty lines are for what I have not found yet.[/font_size][/center]"]
	if not threads.is_empty():      # on my mind: a page of its own, open ones first
		var mind := "[font_size=26]On my mind[/font_size]\n\n"
		var shown := 0
		for k in threads:
			if not threads[k].get("done", false) and shown < PER_PAGE:
				mind += "• [b]%s[/b]  %s\n\n" % [threads[k].title, threads[k].text]
				shown += 1
		for k in threads:
			if threads[k].get("done", false) and shown < PER_PAGE:
				mind += "[color=#a89c80]• [s]%s[/s]  %s[/color]\n\n" % [threads[k].title, threads[k].text]
				shown += 1
		out.append(mind)
	var order := ["circle"]
	for r in load("res://scripts/discover.gd").TRAIL:
		if not r in order:
			order.append(r)
	for e in entries:
		if not e.room in order:
			order.append(e.room)
	for r in visited:
		if not r in order:
			order.append(r)
	for room in order:
		var mine: Array = entries.filter(func(e): return e.room == room)
		if mine.is_empty() and not visited.get(room, false):
			continue
		var unfound := maxi(0, journalable(room).filter(func(id): return not has(n, id)).size())
		var blanks := mini(unfound, MAX_BLANK)
		var i := 0
		var first := true
		page_of[room] = out.size()
		while i < mine.size() or first:
			var text := "[font_size=26]%s[/font_size]\n\n" % title_of(room)
			var used := 0
			while i < mine.size() and used < PER_PAGE:
				var e: Dictionary = mine[i]
				text += "• %s  [i][font_size=15](%s)[/font_size][/i]\n\n" % [e.text, when(e)]
				i += 1
				used += 1
			if i >= mine.size():      # the room's last page: ruled lines for what is not written yet
				for k in mini(blanks, maxi(1, PER_PAGE - used) if used > 0 else MAX_BLANK):
					text += "[color=#a89c80]· · · · · · · · · · · · · · · ·[/color]\n\n"
			out.append(text)
			first = false
	return out
