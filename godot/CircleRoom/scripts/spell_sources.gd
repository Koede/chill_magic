extends RefCounted
## What teaches a spell (data/spell_sources.json): using a named thing in a named room (a book, a blackboard, a teacher
## showing you) the first time. The rare ones are taught only by night. Nothing announces it but a line a moment later
## and a line in your journal. Called from wing.gd use().

const Spells := preload("res://scripts/spells.gd")
const DATA := "res://data/spell_sources.json"
static var _list: Array = []

static func sources() -> Array:
	if _list.is_empty():
		var m = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		_list = m.sources if m is Dictionary else []
	return _list

static func night(room: Node) -> bool:
	var h: float = preload("res://scripts/weather.gd").hour(room)
	return h >= 20.5 or h < 5.5

## the spell that using thing `i` here teaches you now, if any: {spell, line}; {} otherwise
static func teaches(room: Node, i: int) -> Dictionary:
	var label := str(room.data.ix[i].label)
	for s in sources():
		if s.room == room.data.id and s.label == label:
			if s.get("when", "") == "night" and not night(room):
				continue
			if Spells.knows(room, s.spell):
				continue
			return s
	return {}

static func on_use(room: Node3D, i: int) -> void:
	var s := teaches(room, i)
	if s.is_empty():
		return
	Spells.learn(room, s.spell)
	preload("res://scripts/journal.gd").add(room, str(room.data.id), "learn:" + str(s.spell), str(s.line), "magic")
	room.get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(room):
			room.say(str(s.line), 7.0))
