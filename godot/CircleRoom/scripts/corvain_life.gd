extends RefCounted
## Corvain's small choices and overheard talk, as plain logic (data/corvain.json, made by scripts/godot/make_corvain.py).
## Nothing here is required: a THING is something in the alley you may touch (a "choice" leaves a mark that stays, a "play"
## only reacts); a TALK is two villagers speaking to each other that you may overhear, step into and answer, or decide for
## one of them ("take over"). Skipping costs nothing and nothing is graded. What you chose is kept in user://corvain.json
## (not while a self-check runs) and the alley shows it: corvain_marks.gd builds each chosen mark on its socket.
##
## corvain_play.gd drives it in the world; corvain_check.gd checks it headless. preload it; no class name.

const Journal := preload("res://scripts/journal.gd")
const DATA := "res://data/corvain.json"
const FILE := "user://corvain.json"
const EARSHOT := 9.0          # metres: you catch the first two lines
const LINGER := 5.5           # metres: you stay close, you hear the rest
const JOIN := 3.6             # metres: near enough to step in
const WINDOW := 25.0          # seconds after a talk ends that you may still step in
const AGAIN := 120.0          # a talk is not repeated sooner than this
const ROOM := "corvain"       # the journal page these entries go on

static var file := FILE
static var marks := {}        # thing id -> index of the option chosen
static var played := {}       # thing id -> times used
static var heard := {}        # talk id -> times heard out
static var stepped := {}      # talk id -> index of the option you took (a talk you stepped into is finished)
static var loaded := false
static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(DATA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if d is Dictionary:
			_data = d
	return _data

static func things() -> Array:
	return data().get("things", [])

static func talks() -> Array:
	return data().get("talks", [])

static func thing(id: String) -> Dictionary:
	for t in things():
		if t.id == id:
			return t
	return {}

static func talk(id: String) -> Dictionary:
	for t in talks():
		if t.id == id:
			return t
	return {}

static func reset() -> void:
	marks = {}
	played = {}
	heard = {}
	stepped = {}
	loaded = true

static func _testing(n: Node) -> bool:
	if n == null:
		return false
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.ends_with("test") or a.ends_with("grid.tscn") or a.ends_with("check.tscn"):
			return true
	return false

static func _load(n: Node) -> void:
	if loaded:
		return
	loaded = true
	if _testing(n) or not FileAccess.file_exists(file):
		return
	var m = JSON.parse_string(FileAccess.get_file_as_string(file))
	if m is Dictionary:
		marks = m.get("marks", {})
		played = m.get("played", {})
		heard = m.get("heard", {})
		stepped = m.get("stepped", {})

static func _save(n: Node) -> void:
	if _testing(n):
		return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"marks": marks, "played": played, "heard": heard, "stepped": stepped}))

# ------------------------------------------------------------------ things

## ctx: {"hour": 0..23, "wet": bool}
static func hour_in(h: int, span: Array) -> bool:
	var a := int(span[0])
	var b := int(span[1])
	return (h >= a and h < b) if a < b else (h >= a or h < b)

static func available(t: Dictionary, ctx: Dictionary) -> bool:
	var w: Dictionary = t.get("when", {})
	if w.has("hours") and not hour_in(int(ctx.get("hour", 12)), w.hours):
		return false
	if w.has("wet") and bool(w.wet) != bool(ctx.get("wet", false)):
		return false
	return true

## the words under the crosshair, "" when there is nothing to do now
static func prompt(n: Node, id: String, ctx: Dictionary) -> String:
	_load(n)
	var t := thing(id)
	if t.is_empty() or not available(t, ctx):
		return ""
	return str(t.prompt)

## the line it says when you come to a choice (the question you are asked)
static func ask(id: String) -> String:
	return str(thing(id).get("ask", ""))

static func options(id: String) -> Array:
	return thing(id).get("options", [])

## take option i of a choice: keeps the mark and says what happens. {"line", "mark", "new": first time at all}
static func choose(n: Node, id: String, i: int) -> Dictionary:
	_load(n)
	var t := thing(id)
	var opts: Array = t.get("options", [])
	if t.is_empty() or i < 0 or i >= opts.size():
		return {}
	var o: Dictionary = opts[i]
	var first := not marks.has(id)
	marks[id] = i
	played[id] = int(played.get(id, 0)) + 1
	if o.has("journal"):
		Journal.add(n, ROOM, "corvain:" + id, str(o.journal), "curio")
	_save(n)
	return {"line": str(o.line), "mark": o.get("mark", {}), "new": first}

## a "play" thing reacts; the line changes each time. {"line"}
static func play(n: Node, id: String, ctx: Dictionary) -> Dictionary:
	_load(n)
	var t := thing(id)
	var lines: Array = t.get("lines", [])
	if t.is_empty() or lines.is_empty():
		return {}
	var k := int(played.get(id, 0))
	played[id] = k + 1
	var line: String = str(lines[k % lines.size()])
	if t.has("dusk_line") and hour_in(int(ctx.get("hour", 12)), [17, 21]) and not bool(ctx.get("wet", false)):
		line = str(t.dusk_line)
	if t.has("journal"):
		Journal.add(n, ROOM, "corvain:" + id, str(t.journal), "curio")
	_save(n)
	return {"line": line}

## what to build on a thing's socket: its chosen mark, or {}
static func mark_of(n: Node, id: String) -> Dictionary:
	_load(n)
	var opts: Array = thing(id).get("options", [])
	if not marks.has(id) or int(marks[id]) >= opts.size():
		return {}
	return opts[int(marks[id])].get("mark", {})

# ------------------------------------------------------------------ overheard talk

static func talk_ok(n: Node, t: Dictionary, ctx: Dictionary) -> bool:
	_load(n)
	if stepped.has(t.id):
		return false
	if not hour_in(int(ctx.get("hour", 12)), t.hours):
		return false
	match str(t.get("wet", "any")):
		"wet":
			return bool(ctx.get("wet", false))
		"dry":
			return not bool(ctx.get("wet", false))
	return true

## how many of a talk's lines you hear from this far away (the first two from earshot, the rest only if you stay close)
static func lines_heard(t: Dictionary, dist: float) -> int:
	if dist <= LINGER:
		return t.lines.size()
	if dist <= EARSHOT:
		return mini(2, t.lines.size())
	return 0

## the talks that could begin now for a listener at `dist[socket id]` metres, least heard first
static func candidates(n: Node, ctx: Dictionary, dist: Dictionary) -> Array:
	_load(n)
	var out := []
	for t in talks():
		if talk_ok(n, t, ctx) and float(dist.get(t.socket, 1e9)) <= EARSHOT:
			out.append(t)
	out.sort_custom(func(a, b): return int(heard.get(a.id, 0)) < int(heard.get(b.id, 0)))
	return out

static func heard_out(n: Node, id: String) -> void:
	_load(n)
	heard[id] = int(heard.get(id, 0)) + 1
	_save(n)

## you stepped in and took option i. {"say": what you said, "answer": [[who, line]...], "decides_for": id or ""}
static func step_in(n: Node, id: String, i: int) -> Dictionary:
	_load(n)
	var t := talk(id)
	var opts: Array = t.get("step_in", {}).get("options", [])
	if t.is_empty() or i < 0 or i >= opts.size() or stepped.has(id):
		return {}
	var o: Dictionary = opts[i]
	stepped[id] = i
	heard[id] = int(heard.get(id, 0)) + 1
	if o.has("journal"):
		Journal.add(n, ROOM, "corvain:" + id, str(o.journal), "curio")
	_save(n)
	return {"say": str(o.say), "answer": o.answer, "decides_for": str(o.get("decides_for", ""))}

static func name_of(t: Dictionary, who: String) -> String:
	for w in t.who:
		if w[0] == who:
			return str(w[1])
	return who
