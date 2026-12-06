extends "res://scripts/check_base.gd"
## --overheardtest, in any room that has residents: whatever talks this room can say at this hour and in this weather
## are heard by someone who stands near, played line by line to the end, counted as heard; the ones that cannot (wrong hour,
## wrong weather, someone away, you too far off) do not start; and they hush when you speak to one of them.
##   godot --path . res://scenes/wings/library.tscn -- --overheardtest --weather=rain,14 [--out=<folder>]
## Run it at a few hours and skies: what is sayable depends on who is standing in the room (data/residents.json).

var o       # overheard.gd
var res     # residents.gd
var room
var out := ""

func _ready() -> void:
	o = get_parent()
	res = o.res
	room = o.room
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	await frames(30)
	if Slot.has(self, "--wet"):      # the castle's rain: who keeps to this room changes (residents.gd weather)
		res.weather(true)
		await frames(120)
	ok("the room has talks written for it", o.talks.size() > 0, o.talks.size())
	var sayable: Array = o.talks.filter(func(t): return o.can_say(t))
	print("INFO %s hour %d sky %s: %d of %d talks can be said (%s)" % [res.room_id, res.castle_hour(), str(o.sky()), sayable.size(), o.talks.size(), ", ".join(sayable.map(func(t): return t.id))])
	# nobody within earshot: nothing starts
	o.test_at = Vector3(0, 400, 0)
	ok("out of earshot nothing starts", o.candidates(o.listener()).is_empty())
	# anything that could not be said is not offered even when you stand beside them
	for t in o.talks:
		if sayable.has(t):
			continue
		var near := _by(t)
		if near != Vector3.INF:
			o.test_at = near
			var offered: Array = o.candidates(near).map(func(x): return x.id)
			ok("%s is not offered now" % t.id, not t.id in offered, offered)
	var played := 0
	for t in sayable:
		o.test_at = _by(t)
		o.last.clear()
		o.quiet = 0.0
		o.playing = {}
		ok("%s is offered to someone beside them" % t.id, o.candidates(o.test_at).any(func(x): return x.id == t.id))
		var before := int(o.heard.get(t.id, 0))
		o.start(t)
		var yaw0 := {}
		for w in t.who:
			yaw0[w] = res.people[w].rotation.y
		var n := 0
		while not o.playing.is_empty() and n < 400:
			o._process(0.5)
			n += 1
		var said: Array = o.log_lines.filter(func(l): return l.begins_with(str(t.lines[0][0]) + ": "))
		ok("%s plays to the end" % t.id, o.log_lines.back() == "end %s (heard out)" % t.id, o.log_lines.back())
		ok("%s counts as heard" % t.id, int(o.heard.get(t.id, 0)) == before + 1)
		ok("%s: its first speaker spoke" % t.id, not said.is_empty())
		played += 1
	# speaking to one of them hushes the rest
	if not sayable.is_empty():
		var t: Dictionary = sayable[0]
		o.test_at = _by(t)
		o.last.clear()
		o.playing = {}
		o.start(t)
		res.last_talked = t.who[0]
		o._process(0.5)
		o._process(5.0)
		ok("they hush when you talk to one of them", o.playing.is_empty() and o.log_lines.back().ends_with("(hushed)"), o.log_lines.back())
		res.last_talked = ""
		# and you may stand and listen to all of it
		o.last.clear()
		ok("a talk just heard is not repeated at once", not o.can_say(t) or float(o.last.get(t.id, 999.0)) >= o.AGAIN)
	if out != "" and DisplayServer.get_name() != "headless" and not sayable.is_empty():
		await _picture(sayable[0])
	print("OVERHEARDTEST %s: %d talks played, %d failed" % ["FAILED" if bad > 0 else "passed", played, bad])
	done("OVERHEARD")

func _by(t: Dictionary) -> Vector3:
	var p := Vector3.ZERO
	var k := 0
	for w in t.who:
		if res.people.has(w):
			p += res.people[w].global_position
			k += 1
	return Vector3.INF if k == 0 else p / k + Vector3(0, 1.5, 0)

## a picture of a talk as it is said: the camera by the speakers, the subtitle on
func _picture(t: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	o.last.clear()
	o.playing = {}
	var mid := _by(t)
	o.test_at = mid
	o.start(t)
	o.playing.wait = 99.0
	var a: Node3D = res.people[t.lines[0][0]]
	var b: Node3D = res.people[t.lines[1][0]]
	var mid2 := (a.global_position + b.global_position) / 2.0 + Vector3(0, 1.45, 0)
	var side := (b.global_position - a.global_position).normalized().cross(Vector3.UP)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.04
	add_child(cam)
	cam.global_position = mid2 + side * 3.0 + Vector3(0, 0.1, 0)
	cam.look_at(mid2, Vector3.UP)
	cam.make_current()
	await frames(20)
	for i in 2:
		o.playing.t = 99.0
		o.playing.wait = 0.0
		o._process(0.5)
		await frames(25)
		var img := get_viewport().get_texture().get_image()
		img.resize(1280, int(1280.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
		img.save_jpg("%s/overheard_%s_%d.jpg" % [out, t.id, i], 0.9)
	o.playing = {}
