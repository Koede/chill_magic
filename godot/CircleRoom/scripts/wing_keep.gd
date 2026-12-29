extends Node
## Remembers a castle room between visits, as keep.gd does the circle room and the bath, in the same file
## (user://room.cfg): if you leave the game in the library, the next start opens the library, on the spot where you stood
## and facing the way you looked. Written every few seconds, on leaving the room and on closing the window. Only the last
## room you were in is kept. While a check or a dev tool runs (any flag at all) the file is neither read nor written.

const Keep := preload("res://scripts/keep.gd")

var room: Node3D      # wing.gd
var left := Keep.EVERY
var off := false

func setup(r: Node3D) -> void:
	room = r
	name = "WingKeep"
	off = Slot.testing(self) or not Slot.args(self).is_empty()
	if off:
		return
	Engine.set_meta("launched", true)      # the circle room, walked back to from here, greets you as any arrival
	if Engine.get_meta("resume_wing", "") == room.id:
		var f := ConfigFile.new()
		if f.load(Keep.PATH) == OK:
			restore(f)
	Engine.set_meta("resume_wing", "")

func restore(f: ConfigFile) -> void:
	if f.get_value("wing", "room", "") != room.id or not f.get_value("wing", "pos", false) is Vector2:
		return
	var me = room.player
	me.pos = f.get_value("wing", "pos")
	me.level = int(Keep._like(f, "wing", "level", me.level))
	me.floor_y = float(Keep._like(f, "wing", "floor", me.floor_y))
	var view: Vector2 = Keep._like(f, "wing", "view", Vector2(me.yaw, me.pitch))
	me.yaw = view.x
	me.pitch = view.y
	me._step_clear()      # the furniture may have moved since
	me._stand_height()
	me._place()

func save() -> void:
	if off or room.player == null:
		return
	var f := ConfigFile.new()
	f.load(Keep.PATH)      # keeps the tower's lines; a first save starts empty
	f.set_value("game", "scene", Keep.WINGS % room.id)
	f.set_value("game", "version", Keep.VERSION)
	var me = room.player
	# sitting, being moved and looking through a glass are not places to wake up in: the last free spot stays
	if f.get_value("wing", "room", "") != room.id or (me.seat.is_empty() and me.ride.is_empty() and not me.held and me.lean == null):
		f.set_value("wing", "room", room.id)
		f.set_value("wing", "pos", me.pos)
		f.set_value("wing", "view", Vector2(me.yaw, me.pitch))
		f.set_value("wing", "level", me.level)
		f.set_value("wing", "floor", me.floor_y)
	f.save(Keep.PATH)

func _process(dt: float) -> void:
	left -= dt
	if left <= 0.0:
		left = Keep.EVERY
		save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()

func _exit_tree() -> void:
	save()
