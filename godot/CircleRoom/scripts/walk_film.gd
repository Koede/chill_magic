extends Node
## Dev tool: a walk round a wing room filmed from your own eyes, with the real keys (W A S D held as a player holds them,
## so the walk grid, the eye-out-of-walls check and the doors all act as they do in play). For a review of a room's walls,
## collision and placing: every push into a rail, a wall or a piece of furniture is in the route on purpose, and a caption
## at the bottom says what is being tried and where you stand.
##   godot --path . --fixed-fps 30 --write-movie <file.avi> res://scenes/wings/<room>.tscn -- --walkfilm [--mood=<id>]
## Each step's start and end position is printed (WALKFILM ...), so a push that went somewhere is in the log as well.

const ROUTES := {
	# yaw: 0 looks north (-z, over the rail), 90 west, -90 east, 180 south (the bookcases)
	"library-balcony": [
		["wait", 1.5, "the way in from the bedroom door"],
		["turn", 0.0, -8.0, 2.0, "look north, over the rail"],
		["turn", 0.0, -50.0, 2.5, "look down into the library"],
		["turn", 35.0, 15.0, 2.5, "look up and across the library"],
		["turn", -35.0, 10.0, 2.5, "look across to the east end"],
		["turn", 0.0, -10.0, 1.0, "face the rail"],
		["walk", "W", 1.8, "push into the rail"],
		["turn", -90.0, -5.0, 1.2, "turn east"],
		["walk", "W", 2.5, "walk east along the rail"],
		["turn", -30.0, -12.0, 1.4, "glance over the rail while walking", "W"],
		["walk", "W", 1.8, "on along the rail", "", -90.0],
		["walk", "W", 1.4, "past the end of the rail"],
		["turn", 0.0, -5.0, 1.4, "look north at the east end (library door, spiral stair)"],
		["walk", "W", 2.0, "push north at the east end"],
		["turn", 0.0, -45.0, 1.8, "look down at the east end"],
		["turn", 0.0, 25.0, 1.8, "look up at the east end"],
		["turn", -90.0, 0.0, 1.5, "turn to the east wall"],
		["walk", "W", 1.8, "push into the east wall (restricted gate)"],
		["turn", -180.0, -10.0, 1.5, "turn south to the bookcases"],
		["walk", "W", 1.8, "push into the bookcases"],
		["turn", -270.0, -5.0, 1.5, "turn west"],
		["walk", "W", 1.2, "walk west along the bookcases"],
		["walk", "A", 1.2, "step left, toward the bookcases"],
		["walk", "W", 3.0, "west past the reading chair and lamp stand"],
		["turn", -180.0, -20.0, 1.4, "look at the reading nook"],
		["walk", "W", 1.5, "push into the nook"],
		["turn", -270.0, -5.0, 1.2, "turn west again"],
		["walk", "W", 1.4, "on west"],
		["turn", -180.0, 0.0, 1.2, "look at the bookcase door"],
		["walk", "W", 1.8, "push into the bookcase door"],
		["walk", "S", 0.8, "step back"],
		["turn", -270.0, -5.0, 1.2, "turn west"],
		["walk", "W", 1.4, "on west toward the ladder"],
		["walk", "A", 0.8, "step left, toward the ladder"],
		["walk", "W", 2.0, "walk west into the ladder"],
		["turn", -200.0, 10.0, 1.4, "look at the ladder and its rail"],
		["turn", -270.0, -5.0, 1.2, "turn west"],
		["walk", "W", 3.0, "on to the west wall"],
		["walk", "W", 1.0, "push into the west wall (bedroom door)"],
		["turn", -360.0, -10.0, 1.5, "turn north"],
		["walk", "W", 1.5, "push into the rail at the west end"],
		["turn", -450.0, 0.0, 3.5, "look the whole length of the balcony"],
		["turn", -450.0, 45.0, 2.0, "look up at the ceiling"],
		["turn", -360.0, -30.0, 3.0, "last look over the library"],
		["wait", 1.0, "end"],
	],
	# the new stair: from the east end of the rail onto the landing, a look down the well, and on down (--route=stair)
	"library-balcony stair": [
		["place", 8.6, 0.75, -90.0, -5.0, "the east end of the gallery (the stair walk starts here)"],
		["wait", 1.0, "the east end of the gallery"],
		["walk", "W", 1.2, "walk east toward the stair head"],
		["turn", -20.0, -25.0, 1.6, "look at the stair head", "W"],
		["walk", "W", 0.6, "onto the landing"],
		["turn", 0.0, -70.0, 2.0, "look down the stair well"],
		["turn", 35.0, -30.0, 1.6, "look round the west side of the head"],
		["walk", "W", 1.0, "push into the head's west rail"],
		["turn", -60.0, -20.0, 1.4, "turn to the first tread"],
		["spiral", 10.9, -1.1, 0.55, 12.0, "walk down the spiral stair"],
	],
}

var room: Node
var me: Node
var cap: Label
var shown := ""
var _fps := 30.0

const VisualKinds := preload("res://scripts/visual_shots.gd")

## a room with no route of its own: look round, push out four ways from the arrival, then night and rain
func _round() -> Array:
	var y := rad_to_deg(me.yaw)
	var r: Array = [["wait", 0.7, "arrival"], ["turn", y, 25.0, 0.8, "look up"], ["turn", y, -30.0, 0.8, "look down"]]
	for q in 4:
		var a := y + 90.0 * q
		r.append(["turn", a, -5.0, 1.0, "turn %d" % q])
		r.append(["walk", "W", 2.0, "push %d" % q])
		r.append(["turn", a + 60.0, -10.0, 0.8, "glance %d" % q])
		r.append(["walk", "S", 1.6, "back %d" % q])
	for kind in ["night", "rain"]:
		r.append(["mood", kind])
		for q in 4:
			r.append(["turn", y + 90.0 * (q + 1), 0.0, 1.2, kind + " %d" % q])
	return r

func _ready() -> void:
	room = get_parent()
	me = room.player
	for a in Slot.args(self):
		if a.begins_with("--fps="):      # the engine keeps --fixed-fps to itself, so it is said again here
			_fps = float(a.trim_prefix("--fps="))
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	cap = Label.new()
	cap.add_theme_font_size_override("font_size", 22)
	cap.add_theme_color_override("font_color", Color(1, 1, 1))
	cap.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	cap.add_theme_constant_override("outline_size", 6)
	cap.anchor_left = 0.0
	cap.anchor_top = 1.0
	cap.anchor_bottom = 1.0
	cap.offset_left = 24
	cap.offset_top = -48
	layer.add_child(cap)
	for a in Slot.args(self):
		if a.begins_with("--mood="):
			var want := a.trim_prefix("--mood=")
			for i in room.data.moods.size():
				if str(room.data.moods[i].id) == want:
					room.set_mood(i, true)
	_run()

func _process(_dt: float) -> void:
	if me != null and cap != null:
		cap.text = "%s     x %.2f  z %.2f  floor %.2f" % [shown, me.pos.x, me.pos.y, me.floor_y]

func _key(k: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = on
	Input.parse_input_event(e)

func _keys(s: String, on: bool) -> void:
	for ch in s:
		_key({"W": KEY_W, "A": KEY_A, "S": KEY_S, "D": KEY_D}[ch], on)

func _frames(secs: float) -> int:
	return maxi(1, roundi(secs * _fps))      # the --fixed-fps it is filmed at (30 unless said)

func _run() -> void:
	for i in _frames(3.0):      # three seconds: the room settles (sight gathered, the library below cleared, lamps on)
		await get_tree().process_frame
	var key: String = room.id
	for a in Slot.args(self):
		if a.begins_with("--route="):
			key = room.id + " " + a.trim_prefix("--route=")
	var route: Array = ROUTES.get(key, [])
	if route.is_empty():
		route = _round()
	for st in route:
		var kind: String = st[0]
		var was: Vector2 = me.pos
		match kind:
			"place":
				shown = st[5]
				me.pos = Vector2(st[1], st[2])
				me.yaw = deg_to_rad(st[3])
				me.pitch = deg_to_rad(st[4])
				me._place()
			"spiral":
				# down a spiral stair (centre st[1], st[2]), keeping to radius st[3]: W held, the eye turned along the
				# treads as you would turn it. The way down may take you to another room: the film then ends a few
				# seconds into it
				shown = st[5]
				var tree := get_tree()
				tree.create_timer(float(st[4]) + 6.0).timeout.connect(tree.quit)
				_keys("W", true)
				var c := Vector2(st[1], st[2])
				for i in _frames(st[4]):
					var d: Vector2 = me.pos - c
					var b := atan2(d.x, d.y)
					var along := Vector2(cos(b), -sin(b))
					var out := Vector2(sin(b), cos(b))
					var want := (along + out * (float(st[3]) - d.length()) * 2.5).normalized()
					var goal := atan2(-want.x, -want.y)
					me.yaw = lerp_angle(me.yaw, goal, 0.25)
					me.pitch = lerpf(me.pitch, deg_to_rad(-28.0), 0.05)
					await tree.process_frame
				_keys("W", false)
			"mood":
				shown = "mood " + st[1]
				for want in VisualKinds.KINDS[st[1]]:
					var k: int = room.data.moods.map(func(m): return str(m.id)).find(want)
					if k >= 0:
						room.set_mood(k, true)
						if room.extra != null and room.extra.has_method("snap"):
							room.extra.snap()
						shown = "mood " + want
						break
				for i in _frames(0.5):
					await get_tree().process_frame
			"wait":
				shown = st[2]
				for i in _frames(st[1]):
					await get_tree().process_frame
			"turn":
				shown = st[4]
				var keys: String = st[5] if st.size() > 5 else ""
				if keys != "":
					_keys(keys, true)
				var y0: float = me.yaw
				var p0: float = me.pitch
				var y1 := deg_to_rad(st[1])
				var p1 := deg_to_rad(st[2])
				var n := _frames(st[3])
				for i in n:
					var f := smoothstep(0.0, 1.0, float(i + 1) / n)
					me.yaw = lerpf(y0, y1, f)
					me.pitch = lerpf(p0, p1, f)
					await get_tree().process_frame
				if keys != "":
					_keys(keys, false)
			"walk":
				shown = st[3]
				_keys(st[1], true)
				var y0: float = me.yaw
				var turn_to: float = deg_to_rad(st[5]) if st.size() > 5 else y0
				var n := _frames(st[2])
				for i in n:
					me.yaw = lerpf(y0, turn_to, smoothstep(0.0, 1.0, float(i + 1) / n))
					await get_tree().process_frame
				_keys(st[1], false)
		print("WALKFILM %-55s from %.2f,%.2f to %.2f,%.2f (moved %.2f)" % [shown, was.x, was.y, me.pos.x, me.pos.y, was.distance_to(me.pos)])
	print("WALKFILM DONE")
	Slot.finish(self, 0)
