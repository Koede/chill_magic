extends RefCounted
## What spells there are (data/spells.json) and which you know (user://spells.json: {"known": [ids]}). No mana, no
## cooldown, no list on screen until you know one. A spell with "start" is known from the first day, until books,
## teachers and hidden places teach them. Kept like the journal: never written while a self-check runs.
##   Spells.knows(node, "luma")    Spells.learn(node, "luma")    Spells.sigils(node) -> {id: {sigil, closed}}

const DATA := "res://data/spells.json"
const FILE := "user://spells.json"

static var file := FILE          # spells_check.gd points it somewhere of its own
static var known: Array = []
static var loaded := false
static var _defs := {}

static func defs() -> Dictionary:
	if _defs.is_empty():
		var m = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_defs = m.spells if m is Dictionary and m.get("spells") is Dictionary else {}
	return _defs

static func reset() -> void:
	known = []
	loaded = false

static func _load() -> void:
	if loaded:
		return
	loaded = true
	known = []
	if FileAccess.file_exists(file):
		var m = JSON.parse_string(FileAccess.get_file_as_string(file))
		if m is Dictionary and m.get("known") is Array:
			known = m.known.duplicate()
	for id in defs():
		if defs()[id].get("start", false) and not known.has(id):
			known.append(id)

static func _save(n: Node) -> void:
	if _testing(n):
		return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"known": known}))

static func _testing(n: Node) -> bool:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.ends_with("test") or a.ends_with("grid.tscn"):
			return true
	return n != null and n.is_inside_tree() and n.get_viewport().has_meta("slot")

static func knows(n: Node, id: String) -> bool:
	_load()
	return known.has(id)

## true the first time
static func learn(n: Node, id: String) -> bool:
	_load()
	if known.has(id) or not defs().has(id):
		return false
	known.append(id)
	_save(n)
	return true

static func sigils(n: Node) -> Dictionary:
	_load()
	var out := {}
	for id in known:
		if defs().has(id):
			out[id] = {"sigil": defs()[id].sigil, "closed": defs()[id].get("closed", false)}
	return out

static func colour(id: String) -> Color:
	var c: Array = defs().get(id, {}).get("colour", [1.0, 0.8, 0.5])
	return Color(c[0], c[1], c[2])

## the spell takes hold. `room` is a wing room (scripts/wing.gd), `cam` the player's eye (wing_walk.gd). Returns what
## it did, for the hand's flourish: {"hit": Vector3 or null, "found": bool}
static func cast(room: Node3D, cam: Camera3D, id: String) -> Dictionary:
	var did := {"hit": null, "found": false}
	match id:
		"luma":
			did = preload("res://scripts/spell_luma.gd").cast(room, cam)
		"aperi":
			did = preload("res://scripts/spell_aperi.gd").cast(room, cam)
		"pluvia":
			did = preload("res://scripts/spell_pluvia.gd").cast(room, cam)
		"lift":
			did = preload("res://scripts/spell_lift.gd").cast(room, cam)
		"gust":
			did = preload("res://scripts/spell_gust.gd").cast(room, cam)
		"moonlight":
			did = preload("res://scripts/spell_moon.gd").cast(room, cam)
		"wishstar":
			did = preload("res://scripts/spell_star.gd").cast(room, cam)
	preload("res://scripts/spell_folk.gd").react(room, cam, id)
	return did
