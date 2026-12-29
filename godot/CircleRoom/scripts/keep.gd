extends Node
## Remembers the rooms between visits, in user://room.cfg: which room you were in, where you stood and looked, what you
## had folded down, called up or drawn in the circle room, the hour and the weather, and the violet in your hand. (Hearts, gifts given and what
## they remember are together.gd's own, in user://together.json.) Written every few seconds and on leaving a room.
## While a self-check runs (Slot.testing) your file is neither read nor written.

const PATH := "user://room.cfg"
const ROOM := "res://main.tscn"
const BATH := "res://scenes/bath.tscn"
const WINGS := "res://scenes/wings/%s.tscn"      # a castle room keeps its own lines in the same file (wing_keep.gd)
const EVERY := 10.0
const VERSION := 1      # of both save files; one without it is from before 2026-12-03 and loads the same way. Raise it when a saved value changes its meaning

var room: Node            # room.gd or bath.gd
var left := EVERY
var off := false

# The first room since the game was started: if you left from the bath or a castle room, go straight back there. room.gd asks before it
# builds anything, so nothing in the circle room (a greeting, say) is cut off halfway.
static func elsewhere(n: Node) -> bool:
	if Slot.testing(n) or Engine.has_meta("launched"):
		return false
	var f := ConfigFile.new()
	if f.load(PATH) != OK:
		return false
	# the candles and the stove: room_fire.gd looks for them here while it builds
	var hearth = f.get_value("circle", "hearth", {})
	if hearth is Dictionary and hearth.get("candles") is Array and hearth.candles.size() == preload("res://scripts/room_fire.gd").CANDLES.size():
		Engine.set_meta("hearth", hearth)
	var last = f.get_value("game", "scene", ROOM)
	var wing = f.get_value("wing", "room", "")
	if wing is String and wing != "" and last is String and last == WINGS % wing and ResourceLoader.exists(last):
		Engine.set_meta("launched", true)
		Engine.set_meta("resume_wing", wing)
		Slot.change_scene.call_deferred(n, last)
		return true
	if not last is String or last != BATH:
		return false
	Engine.set_meta("launched", true)
	Engine.set_meta("resume_bath", true)
	Slot.change_scene.call_deferred(n, BATH)
	return true

func is_bath() -> bool:
	return room.get("wash") != null

func _ready() -> void:
	room = get_node("../..")
	off = Slot.testing(self)
	if off:
		return
	var f := ConfigFile.new()
	var found := f.load(PATH) == OK
	# the first room since the game was started puts you back on your spot
	var launch := not Engine.has_meta("launched")
	Engine.set_meta("launched", true)
	if not found:
		return
	var back: bool = Engine.get_meta("resume_bath", false) and is_bath()
	Engine.set_meta("resume_bath", false)
	restore(f, launch or back)

func snapshot(f: ConfigFile) -> void:
	f.set_value("game", "scene", BATH if is_bath() else ROOM)
	if is_bath():
		# sitting, washing and smoking are not places to wake up in: the last free spot stays
		if room.use.seat == null and not room.use.locked and not room.wash.on and not room.pipe_ritual.active:
			f.set_value("bath", "pos", room.pos)
			f.set_value("bath", "view", Vector2(room.yaw, room.pitch))
		return
	var me = room.player
	var hands = me.hands
	# in bed or sitting, the spot you will stand up on; in the pocket room, the last spot kept from outside it
	var bed: bool = room.together.in_bed
	if not hands.nook.inside:
		f.set_value("circle", "pos", room.together.back_at if bed else hands.seat.get("out", me.pos))
		f.set_value("circle", "view", Vector2(room.together.back_yaw, 0.0) if bed else Vector2(me.yaw, me.pitch))
		f.set_value("circle", "up", me.up)
	f.set_value("circle", "hearth", {"candles": hands.fire.candles.map(func(c): return c.target > 0.0), "stove": hands.fire.target})
	f.set_value("circle", "bench", hands.cozy.bench.on)
	f.set_value("circle", "box", hands.cozy.box.on)
	for k in room.parts:
		f.set_value("parts", k, room.parts[k].on)
	f.set_value("circle", "violet", room.together.violet)
	var sky = room.get_node("Sky")
	f.set_value("sky", "hour", sky.hour)
	f.set_value("sky", "rain", sky.rain)
	f.set_value("sky", "run", sky.run)

# A saved value of the wrong kind (a hand-edited or damaged file) counts as not saved. Numbers and switches pass for
# one another.
static func _like(f: ConfigFile, section: String, key: String, fallback: Variant) -> Variant:
	var v: Variant = f.get_value(section, key, fallback)
	var plain := [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]
	if typeof(v) == typeof(fallback) or (typeof(v) in plain and typeof(fallback) in plain):
		return v
	return fallback

func restore(f: ConfigFile, place: bool) -> void:
	var section := "bath" if is_bath() else "circle"
	if not is_bath():
		for k in room.parts:
			var p: Dictionary = room.parts[k]
			p.on = bool(_like(f, "parts", k, p.on))
			p.t = 1.0 if p.on else 0.0
			room._pose(p)
		room.together.violet = bool(_like(f, "circle", "violet", false))
		var cozy = room.player.hands.cozy      # these two roll out again as you arrive
		cozy.bench.on = bool(_like(f, "circle", "bench", cozy.bench.on))
		cozy.box.on = bool(_like(f, "circle", "box", cozy.box.on))
		# the castle's clock (castle_time.gd) is newer when you last stood in another room
		var hour := float(CastleTime.hour) if CastleTime.loaded else float(_like(f, "sky", "hour", 22.0))
		var flows := bool(CastleTime.run) if CastleTime.loaded else bool(_like(f, "sky", "run", true))
		room.get_node("Sky").recall(hour, int(_like(f, "sky", "rain", 1)), flows)
	if not place or not f.get_value(section, "pos", false) is Vector2:
		return
	var pos: Vector2 = f.get_value(section, "pos")
	var view: Vector2 = _like(f, section, "view", Vector2())
	if is_bath():
		room.pos = room._collide(pos)
		room.floor_y = room._floor(room.pos)
		room.yaw = view.x
		room.pitch = view.y
		return
	var me = room.player
	me.up = bool(_like(f, "circle", "up", false)) and room.parts.ladder.on
	me.rolled = room.parts.ladder.on
	me.pos = me.collide(pos)
	me.floor_y = me.GALLERY if me.up else me.floor_at(me.pos)
	me.yaw = view.x
	me.pitch = view.y

func save() -> void:
	if off:
		return
	var f := ConfigFile.new()
	f.load(PATH)      # keeps the other room's lines; a first save starts empty
	snapshot(f)
	f.set_value("game", "version", VERSION)
	f.save(PATH)

func _process(dt: float) -> void:
	left -= dt
	if left <= 0.0:
		left = EVERY
		save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()

func _exit_tree() -> void:
	save()
