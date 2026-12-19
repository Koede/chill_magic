extends Node
## What both rooms get on top of their own scripts: saving, ambience, music, the controller and the settings screen.
## The room adds this as its last child, so the settings screen (added last here) hears keys before anything else.

var keep
var air
var music
var pad
var menu

func _ready() -> void:
	var room: Node = get_parent()
	keep = _add("keep")
	air = _add("room_air")
	music = _add("music")
	pad = load("res://scripts/pad.gd").new()
	pad.body = room.player if room.get("player") != null else room
	add_child(pad)
	if room.get("pipe_ritual") != null:      # the pipe's choices, worked like the companion menu
		room.pipe_ritual.add_child(load("res://scripts/pipe_menu.gd").new())
	_add("subtitles")
	menu = _add("settings_menu")
	pad.menu = menu
	var rid = room.get("id")
	var castle_map = load("res://scripts/castle_map.gd").new()      # N: the castle as far as you know it (after the menu, so it hears Esc first)
	add_child(castle_map)
	castle_map.setup(room, str(rid) if rid != null and str(rid) != "" else "circle")
	if Slot.has(self, "--settingstest") or Slot.has(self, "--bathsettingstest"):
		add_child(load("res://scripts/extras_check.gd").new())

func _add(file: String) -> Node:
	var n: Node = load("res://scripts/%s.gd" % file).new()
	add_child(n)
	return n
