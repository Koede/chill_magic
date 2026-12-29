extends "res://scripts/check_base.gd"
## Saving and loading, there and back, through the game's own paths (FWI-83):
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --save-test
## A check leaves your saves alone, so this one stops looking like a check to the game and lets it read and write for
## real. That is only done where user:// is a grid cell's own empty folder and there is no window; anywhere else it
## skips. A state is set, saved, the room loaded again from nothing and compared field by field; then missing, empty,
## broken and wrong-typed files are each loaded. Every field the web room keeps must be kept here too, or be listed.

const ROOM := "res://main.tscn"
const BATH := "res://scenes/bath.tscn"
const WING := "res://scenes/wings/library.tscn"
const FILES := ["user://room.cfg", "user://together.json"]
## what the web page keeps (data/web_parity.json "saves") -> what Godot keeps it as in together.json
const MEMORY := {"seen": "last", "opt": "remember", "kisses": "elenwe.kisses"}

class Catch extends Logger:
	var got: Array[String] = []
	func _log_error(_f: String, file: String, line: int, code: String, rationale: String, _e: bool, kind: int, _t: Array) -> void:
		if kind == Logger.ERROR_TYPE_SCRIPT:
			got.append("%s (%s:%d)" % [rationale if rationale != "" else code, file.get_file(), line])

var catch := Catch.new()

func room() -> Node:
	return get_tree().current_scene

func keeper() -> Node:
	for n in room().find_children("*", "Node", true, false):
		if n.get_script() != null and n.get_script().resource_path.ends_with("/keep.gd"):
			return n
	return null

# leave whatever room is up (it saves as it goes), so the files can then be set as wanted
func leave() -> void:
	if room() != null:
		get_tree().unload_current_scene()
	await wait(0.3)

# a new start of the game, in this room
func start(path: String) -> void:
	for m in ["launched", "resume_bath", "resume_wing", "hearth"]:
		if Engine.has_meta(m):
			Engine.remove_meta(m)
	Engine.set_meta("greeted", true)      # nobody comes to the door over what is being compared
	get_tree().change_scene_to_file(path)
	await wait(1.5)

func wipe() -> void:
	for f in FILES:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)

func write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _ready() -> void:
	var cell := OS.get_environment("APPDATA").contains(".userdata")
	if not cell or DisplayServer.get_name() != "headless":
		skip("save and load", "only run through grid_run.py --headless, where user:// is a cell's own and no window or cursor is taken")
		done("SAVE")
		return
	OS.add_logger(catch)
	get_tree().root.set_meta("args", PackedStringArray())      # from here the game takes this for ordinary play
	wipe()
	await start(ROOM)
	ok("with nothing saved the game starts fresh", room() != null and room().together.memory.elenwe.love == 0 and catch.got.is_empty(), catch.got.slice(0, 3))
	await _circle()
	await _bath()
	await _wing()
	await _broken()
	_fields()
	await leave()
	wipe()
	OS.remove_logger(catch)
	done("SAVE")

func _state() -> Dictionary:
	var r := room()
	var me = r.player
	var h = me.hands
	var sky = r.get_node("Sky")
	var m: Dictionary = r.together.memory
	var out := {"position": me.pos.snapped(Vector2(0.02, 0.02)), "view": Vector2(me.yaw, me.pitch).snapped(Vector2(0.01, 0.01)), "on the gallery": me.up,
		"candles": h.fire.candles.map(func(c): return c.target > 0.0), "stove": h.fire.target > 0.0, "reading bench": h.cozy.bench.on, "turning shelf": h.cozy.box.on,
		"violet in hand": r.together.violet, "weather": sky.rain, "clock running": sky.run, "hour": snappedf(sky.hour, 0.1)}
	for k in r.parts:
		out["furniture: " + k] = r.parts[k].on
	for who in r.NAMES:
		out[who + " hearts"] = int(m[who].love)
		out[who + " kisses"] = int(m[who].kisses)
	for k in ["nights", "name", "facts", "said", "flags", "miles", "mood", "remember"]:
		out["memory: " + k] = JSON.parse_string(JSON.stringify(m.get(k)))
	return out

func _circle() -> void:
	var r := room()
	var me = r.player
	var h = me.hands
	var fresh := _state()
	for k in r.parts:
		var p: Dictionary = r.parts[k]
		p.on = not p.on
		p.t = 1.0 if p.on else 0.0
		r._pose(p)
	me.up = true
	me.pos = me.collide(Vector2(1.36, -0.5))
	me.floor_y = me.GALLERY
	me.yaw = 0.7
	me.pitch = -0.2
	for c in h.fire.candles:
		c.target = 0.0 if c.target > 0.0 else 1.0
		c.level = c.target
	h.fire.target = 1.0
	h.cozy.bench.on = true
	h.cozy.box.on = true
	r.together.violet = true
	r.get_node("Sky").recall(5.5, 2, false)
	var m: Dictionary = r.together.memory
	for who in r.NAMES:
		m[who].love = 40
		m[who].pts = r.together.pts_of(40.0)
		m[who].kisses = 3
	m.nights = 4
	m.name = "Wren"
	m.facts = [{"text": "I have an exam", "k": "exam", "at": 1.0}]
	m.said = ["a line I typed"]
	m.flags = {"pin": true, "bottle": 1}
	m.miles = ["first"]
	m.mood = "good"
	m.remember = false
	await wait(0.3)
	var was := _state()
	ok("the state set differs from a fresh one", was != fresh)
	r.together.save()
	keeper().save()
	ok("saving writes both files", FileAccess.file_exists(FILES[0]) and FileAccess.file_exists(FILES[1]))
	await leave()
	await start(ROOM)
	var now := _state()
	for k in was:
		ok("comes back: " + k, str(now.get(k)) == str(was[k]), "saved %s, loaded %s" % [was[k], now.get(k)])
	var f := ConfigFile.new()
	f.load(FILES[0])
	var together = JSON.parse_string(FileAccess.get_file_as_string(FILES[1]))
	ok("both saves carry the version", f.get_value("game", "version", 0) == 1 and together is Dictionary and together.get("version") == 1.0, [f.get_value("game", "version", 0), together.get("version") if together is Dictionary else null])
	ok("the version is the file's, not a memory of theirs", not room().together.memory.has("version"))

func _bath() -> void:
	await leave()
	await start(BATH)
	var b := room()
	if b == null or keeper() == null:
		ok("the bath opens and keeps saves", false)
		return
	b.pos = b._collide(Vector2(1.6, 1.4))
	b.yaw = 1.1
	b.pitch = -0.15
	var was := [b.pos.snapped(Vector2(0.02, 0.02)), snappedf(b.yaw, 0.01), snappedf(b.pitch, 0.01)]
	keeper().save()
	await leave()
	Engine.remove_meta("launched")
	get_tree().change_scene_to_file(BATH)
	await wait(1.5)
	b = room()
	var now := [b.pos.snapped(Vector2(0.02, 0.02)), snappedf(b.yaw, 0.01), snappedf(b.pitch, 0.01)]
	ok("comes back: where you stood and looked in the bath", str(was) == str(now), "saved %s, loaded %s" % [was, now])

# a castle room: leave from the library, start the game, and you are in the library on the same spot (wing_keep.gd)
func _wing() -> void:
	await leave()
	await start(WING)
	var r := room()
	var k = r.get_node_or_null("Extras/WingKeep") if r != null else null
	if k == null:
		ok("a castle room opens and keeps saves", false)
		return
	var me = r.player
	var from: Vector2 = me.pos
	for i in 60:      # some way off, on floor you can stand on
		var p: Vector2 = from + Vector2.from_angle(i * 0.7) * (1.0 + i * 0.05)
		if me.cell(p.x, p.y, me.level):
			me.pos = p
	me.yaw = 0.9
	me.pitch = -0.1
	me._stand_height()
	var was := [r.id, me.pos.snapped(Vector2(0.02, 0.02)), snappedf(me.yaw, 0.01), snappedf(me.pitch, 0.01), me.level]
	ok("the spot kept is not the one the room opens on", me.pos.distance_to(from) > 0.5, me.pos.distance_to(from))
	k.save()
	k.off = true      # (the walk below must not write over it)
	await leave()
	await start(ROOM)
	var until := Time.get_ticks_msec() + 60000
	while (room() == null or room().get("id") == null or room().get("player") == null or Loading.showing) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	r = room()
	me = r.player if r != null else null
	var now := [r.get("id"), me.pos.snapped(Vector2(0.02, 0.02)), snappedf(me.yaw, 0.01), snappedf(me.pitch, 0.01), me.level] if me != null and me.get("level") != null else []
	ok("comes back: the castle room you left from, and where you stood and looked", str(was) == str(now), "saved %s, loaded %s" % [was, now])
	await leave()
	var gone := "a-room-taken-down"
	write(FILES[0], "[game]\nscene=\"%s\"\n[wing]\nroom=\"%s\"\npos=Vector2(0, 0)\n" % [WING.replace("library", gone), gone])
	await start(ROOM)
	ok("a save from a room that is gone opens the circle room", room() != null and room().get("together") != null)

func _broken() -> void:
	var cases := [["empty files", "", ""], ["broken files", "[circle\npos=Vector2(", "{\"elenwe\": {\"love\": "],
		["a save from before most fields", "[game]\nscene=\"res://main.tscn\"\n", "{\"elenwe\": {\"love\": 20, \"kisses\": 0}, \"juniper\": {\"love\": 0, \"kisses\": 0}, \"nights\": 1}"],
		["a save with the wrong kinds of value", "[circle]\npos=\"here\"\nview=3\n[parts]\ndesk=\"yes\"\n", "{\"elenwe\": 5, \"juniper\": \"x\", \"flags\": []}"]]
	for c in cases:
		await leave()
		write(FILES[0], c[1])
		write(FILES[1], c[2])
		catch.got.clear()
		await start(ROOM)
		var r := room()
		var fine: bool = r != null and r.get("together") != null and catch.got.is_empty()
		var love = r.together.memory.get("elenwe") if fine else null
		ok("loads %s without trouble" % c[0], fine and love is Dictionary and love.has("love"), "%d script errors: %s" % [catch.got.size(), catch.got.slice(0, 3)])
	await leave()
	wipe()

# every field the web room keeps is one the Godot room keeps
func _fields() -> void:
	var web: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/web_parity.json")).saves
	var source := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.begins_with("together") and f.ends_with(".gd"):
			source += FileAccess.get_file_as_string("res://scripts/" + f)
	var kept := func(k: String) -> bool:
		return source.contains("memory." + k) or source.contains("memory[\"%s\"]" % k) or source.contains("\"%s\":" % k)
	for k in web.memory:
		var as_: String = MEMORY.get(k, k)
		known("keeps the web's memory field \"%s\"" % k, kept.call(as_.get_slice(".", as_.get_slice_count(".") - 1)), "as " + as_)
	for k in web.flags:
		known("keeps the web's flag \"%s\"" % k, source.contains("flags.%s" % k) or source.contains("flags[\"%s\"]" % k) or source.contains("\"%s\"" % k) or source.contains("f.%s" % k))
	var settings := FileAccess.get_file_as_string("res://scripts/settings.gd")
	known("keeps the web's chosen picture quality (wrenhaven.look)", settings.contains("\"quality\""), "as quality in settings.cfg; the settings menu's own round trip is --settingstest")
