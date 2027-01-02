extends Node
## Overheard talk. Where two or more of the castle's people are standing in the same room, they sometimes talk to each other,
## and if you are within earshot you hear it as subtitles, a line at a time, with the speakers turning to one another.
## Nobody speaks to you and nobody waits for an answer: walk on, or stand and listen; it does not matter. Talk to one of
## them and the rest hush.
##
## What they say is in data/overheard.json (made by scripts/godot/make_overheard.py): who, which room, which hours, which
## weather. A talk plays only when everyone in it is here at this hour (so the library's rainy-day crowd chat about the rain
## and the dining hall's lunch is Hesketh's). The game keeps only how many times each talk has been heard (user://overheard.json),
## so the one you have not heard comes first; nothing is shown, counted or listed.
##
## Made by residents.gd, which says who is here. Switched off with --nooverheard; --overheardtest checks it.

const NpcIdle := preload("res://scripts/npc_idle.gd")
const Weather := preload("res://scripts/weather.gd")
const DATA := "res://data/overheard.json"
const SAVE := "user://overheard.json"
const EARSHOT := 8.0            # metres to the nearest of them
const QUIET_FOR := 18.0         # seconds of silence after one talk before the next may begin
const AGAIN := 150.0            # a talk is not repeated sooner than this, however empty the room
const FIRST := 3.0              # a talk may begin this long after you come in

var res                         # residents.gd
var room
var talks: Array = []           # the talks written for this room
var heard := {}                 # talk id -> times heard
var playing := {}               # the talk now being said: {talk, i, t, wait, turned: {id: yaw}}
var quiet := FIRST
var last := {}                  # talk id -> seconds since it ended
var _poll := 0.0
var test_at := Vector3.INF      # a check stands the listener here
var log_lines: Array = []       # for the self-check

func setup(residents) -> void:
	res = residents
	room = res.room
	if not FileAccess.file_exists(DATA):
		return
	var all = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not all is Dictionary:
		return
	for t in all.talks:
		if str(t.room) == res.room_id:
			talks.append(t)
	if talks.is_empty():
		return
	if not Slot.testing(self) and FileAccess.file_exists(SAVE):
		var h = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if h is Dictionary:
			heard = h
	print("OVERHEARD %s: %d talks written" % [res.room_id, talks.size()])
	if Slot.has(self, "--overheardtest"):
		add_child(load("res://scripts/overheard_check.gd").new())

func _save() -> void:
	if Slot.testing(self):
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(heard))

# ------------------------------------------------------------------ who could say it now

## the sky as the talk's rules mean it: a kind (clear, drizzle, rain, storm, fog, snow) and whether it is wet
func sky() -> Dictionary:
	var kind := ""
	if Weather.live(room):
		kind = Weather.kind(room)
	var wet: bool = res.rainy
	if kind == "":
		kind = "rain" if wet else "clear"
	return {"kind": kind, "wet": wet}

func here_now(t: Dictionary) -> bool:
	for w in t.who:
		if not res.people.has(w) or not res.people[w].visible:
			return false
	return true

func in_hours(t: Dictionary) -> bool:
	var h: int = res.castle_hour()
	var a: int = int(t.hours[0])
	var b: int = int(t.hours[1])
	return (h >= a and h < b) if a < b else (h >= a or h < b)

func sky_ok(t: Dictionary) -> bool:
	var s := sky()
	if t.has("kinds"):
		return s.kind in t.kinds
	match str(t.get("rain", "any")):
		"wet":
			return s.wet
		"dry":
			return not s.wet
	return true

func can_say(t: Dictionary) -> bool:
	return here_now(t) and in_hours(t) and sky_ok(t) and float(last.get(t.id, AGAIN)) >= AGAIN

## the nearest of them to a point, in metres
func nearest(t: Dictionary, p: Vector3) -> float:
	var best := 1e9
	for w in t.who:
		if res.people.has(w):
			best = minf(best, (res.people[w].global_position + Vector3(0, 1.2, 0)).distance_to(p))
	return best

func listener() -> Vector3:
	if test_at != Vector3.INF:
		return test_at
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam != null else Vector3(0, 1e6, 0)

func busy() -> bool:
	# you are reading, or in a menu, or mid-talk with one of them: not now
	if res.last_talked != "" and res.people.has(res.last_talked):
		return true
	var panel = room.get("panel")
	if panel != null and panel is Control and panel.visible:
		return true
	return false

## the talks that could start now, the least heard first
func candidates(p: Vector3) -> Array:
	var out := []
	for t in talks:
		if can_say(t) and nearest(t, p) <= EARSHOT:
			out.append(t)
	out.sort_custom(func(a, b): return int(heard.get(a.id, 0)) < int(heard.get(b.id, 0)))
	return out

# ------------------------------------------------------------------ saying it

func _process(dt: float) -> void:
	if talks.is_empty():
		return
	# a room's self-check does not want a talk starting over its toasts (the Entrance Hall's dawn put Pike and Ross on top of the
	# founders' answer): only --overheardtest, which stands the listener somewhere, lets them speak
	if Slot.testing(self) and test_at == Vector3.INF and playing.is_empty():
		return
	for id in last:
		last[id] = float(last[id]) + dt
	if not playing.is_empty():
		_step(dt)
		return
	quiet = maxf(0.0, quiet - dt)
	_poll += dt
	if _poll < 0.5:
		return
	_poll = 0.0
	if quiet > 0.0 or busy():
		return
	var c := candidates(listener())
	if c.is_empty():
		return
	# among those heard equally often, any one
	var least := int(heard.get(c[0].id, 0))
	var pool := c.filter(func(t): return int(heard.get(t.id, 0)) == least)
	start(pool[randi() % pool.size()])

func start(t: Dictionary) -> void:
	playing = {"talk": t, "i": -1, "t": 0.0, "wait": 0.0, "turned": {}}
	log_lines.append("start " + str(t.id))
	_next()

func _name(id: String) -> String:
	return str(res.people[id].get_meta("resident").name) if res.people.has(id) else ""

func _next() -> void:
	var t: Dictionary = playing.talk
	playing.i += 1
	if playing.i >= t.lines.size():
		_end(true)
		return
	var line: Array = t.lines[playing.i]
	var who := str(line[0])
	if not res.people.has(who):
		_end(false)
		return
	_face(who, t)
	if room.has_method("speak_line"):
		room.speak_line(_name(who), str(line[1]))
		NpcIdle.speak_as(res.people[who], str(line[1]))
	log_lines.append("%s: %s" % [who, line[1]])
	playing.wait = 2.6 + 0.052 * str(line[1]).length()      # time to read it, and a breath
	playing.t = 0.0

func _step(dt: float) -> void:
	var t: Dictionary = playing.talk
	playing.t += dt
	# they hush if you speak to one of them, walk off, or one of them goes away
	if res.last_talked != "" and res.last_talked in t.who:
		_end(false)
		return
	for w in t.who:
		if not res.people.has(w) or not res.people[w].visible:
			_end(false)
			return
	if nearest(t, listener()) > EARSHOT * 2.2:
		_end(false)
		return
	if playing.t >= playing.wait:
		_next()

## the speaker turns toward whoever spoke before (or, for the first line, toward the next to speak)
func _face(who: String, t: Dictionary) -> void:
	var other := ""
	var prev: int = int(playing.i) - 1
	while prev >= 0 and other == "":
		var p := str(t.lines[prev][0])
		if p != who:
			other = p
		prev -= 1
	if other == "":
		for l in t.lines:
			if str(l[0]) != who:
				other = str(l[0])
				break
	for pair in [[who, other], [other, who]]:
		var a := str(pair[0])
		var b := str(pair[1])
		if a == "" or b == "" or not res.people.has(a) or not res.people.has(b):
			continue
		var from: Node3D = res.people[a]
		var to: Node3D = res.people[b]
		var d := Vector2(to.global_position.x - from.global_position.x, to.global_position.z - from.global_position.z)
		if d.length() < 0.05:
			continue
		var life := NpcIdle.of(from)
		if not playing.turned.has(a):
			playing.turned[a] = from.rotation.y if life == null else float(life.base_yaw)
		var yaw: float = atan2(-d.x, -d.y)       # the figures face -Z (VRM); this is in the parent's frame for a room that is not turned
		var parent := from.get_parent() as Node3D
		if parent != null:
			yaw -= parent.global_rotation.y
		if life != null:      # it steps round on its own feet, and looks at the other one
			life.queue.clear()
			life.walking = false
			life.wait = maxf(life.wait, 12.0)
			life.regard(to, 9.0)
			if life.body != null and life.body.legs:
				life.base_yaw = wrapf(yaw, -PI, PI)
			continue
		var tw := create_tween()
		tw.tween_property(from, "rotation:y", from.rotation.y + wrapf(yaw - from.rotation.y, -PI, PI), 0.7).set_trans(Tween.TRANS_SINE)

func _end(finished: bool) -> void:
	var t: Dictionary = playing.talk
	if finished or int(playing.i) >= 2:
		heard[t.id] = int(heard.get(t.id, 0)) + 1
		_save()
	last[t.id] = 0.0
	# they turn back to what they were doing
	for id in playing.turned:
		if res.people.has(id) and is_instance_valid(res.people[id]):
			var n: Node3D = res.people[id]
			var life := NpcIdle.of(n)
			if life != null:
				life.regard(null, 0.0)
				life.base_yaw = float(playing.turned[id])
				continue
			var tw := create_tween()
			tw.tween_interval(2.5)
			tw.tween_property(n, "rotation:y", n.rotation.y + wrapf(float(playing.turned[id]) - n.rotation.y, -PI, PI), 1.0).set_trans(Tween.TRANS_SINE)
	log_lines.append("end " + str(t.id) + (" (heard out)" if finished else " (hushed)"))
	playing = {}
	quiet = QUIET_FOR
