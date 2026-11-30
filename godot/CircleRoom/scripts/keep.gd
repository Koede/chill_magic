extends Node
## Remembers the rooms between visits, in user://room.cfg: which room you were in, where you stood and looked, what you
## had folded down, called up or drawn in the circle room, and the violet in your hand. (Hearts, gifts given and what
## they remember are together.gd's own, in user://together.json.) Written every few seconds and on leaving a room.
## While a self-check runs (Slot.testing) your file is neither read nor written.

const PATH := "user://room.cfg"
const ROOM := "res://main.tscn"
const BATH := "res://scenes/bath.tscn"
const EVERY := 10.0

var room: Node            # room.gd or bath.gd
var left := EVERY
var off := false

# The first room since the game was started: if you left from the bath, go straight back there. room.gd asks before it
# builds anything, so nothing in the circle room (a greeting, say) is cut off halfway.
static func elsewhere(n: Node) -> bool:
	if Slot.testing(n) or Engine.has_meta("launched"):
		return false
	var f := ConfigFile.new()
	if f.load(PATH) != OK or f.get_value("game", "scene", ROOM) != BATH:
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
	# in bed, the spot you stood on before getting in
	var bed: bool = room.together.in_bed
	f.set_value("circle", "pos", room.together.back_at if bed else me.pos)
	f.set_value("circle", "view", Vector2(room.together.back_yaw, 0.0) if bed else Vector2(me.yaw, me.pitch))
	f.set_value("circle", "up", me.up)
	for k in room.parts:
		f.set_value("parts", k, room.parts[k].on)
	f.set_value("circle", "violet", room.together.violet)

func restore(f: ConfigFile, place: bool) -> void:
	var section := "bath" if is_bath() else "circle"
	if not is_bath():
		for k in room.parts:
			var p: Dictionary = room.parts[k]
			p.on = bool(f.get_value("parts", k, p.on))
			p.t = 1.0 if p.on else 0.0
			room._pose(p)
		room.together.violet = bool(f.get_value("circle", "violet", false))
	if not place or not f.has_section_key(section, "pos"):
		return
	var pos: Vector2 = f.get_value(section, "pos")
	var view: Vector2 = f.get_value(section, "view", Vector2())
	if is_bath():
		room.pos = room._collide(pos)
		room.floor_y = room._floor(room.pos)
		room.yaw = view.x
		room.pitch = view.y
		return
	var me = room.player
	me.up = bool(f.get_value("circle", "up", false)) and room.parts.ladder.on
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
