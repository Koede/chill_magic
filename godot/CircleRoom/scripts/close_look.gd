extends "res://scripts/touches.gd"
## "Look at" and "read" do something (26 Dec 2026): you lean right in to the thing, the mouse drifts your head round it,
## and if you stay a moment it gives something up: a small thing happens at it and you notice one thing more. Views go
## the other way (your eyes narrow to what is far off), and the spyglass and the moon pool show you a picture.
## E, Esc or a step takes you back. What each thing gives up is in data/close_looks.json: label -> [mode, effect, line].
## A line starting with * is also written in your journal.

const Subtitles := preload("res://scripts/subtitles.gd")
const LIST := "res://data/close_looks.json"
const VERBS := ["look ", "read ", "study ", "listen "]

var active := false
var entry: Array = []
var me: Camera3D
var target := Vector3.ZERO
var home := Vector3.ZERO
var stood := Vector2.ZERO      # where your feet are
var goal := Vector3.ZERO
var w := 0.0              # 0 where you stood, 1 leaning in
var t := 0.0
var fire_at := 3.0
var fired := false
var drift := Vector2.ZERO
var home_fov := 70.0
var picture: Control
static var table: Dictionary = {}

func setup(r: Node3D) -> void:
	room = r
	if table.is_empty():
		table = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	var layer := CanvasLayer.new()
	layer.layer = -1      # under the room's own words
	add_child(layer)
	picture = Control.new()
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(_paint)
	picture.hide()
	layer.add_child(picture)

## the room has used thing i
func used(i: int, step: Dictionary) -> void:
	var label := str(step.label)
	var low := label.to_lower()
	if active or room.id in ["study", "whispering-passage", "drip-passage", "west-corridor", "catacomb"] or not VERBS.any(func(v): return low.begins_with(v)) or not table.has(label):
		return
	me = room.player
	if me == null or me.held or not me.seat.is_empty() or step.has("cam") or not step.lights.is_empty() or not step.tracks.is_empty():
		return
	entry = table[label]
	target = me.thing_pos(i)
	if entry.size() > 3:      # [x, y, z]: the very spot, where the thing's own is off it
		target = Vector3(entry[3][0], entry[3][1], entry[3][2])
	if target == Vector3.ZERO:
		return
	home = me.position
	stood = me.pos
	var to := target - home
	var d := to.length()
	match entry[0]:
		"near":      # lean until it fills your view, but never through it
			goal = home + to.normalized() * clampf(d - 0.85, 0.0, 2.0)
		"far", "spyglass", "moonpool":
			goal = home + to.normalized() * clampf(d - 1.1, 0.0, 0.8)
		_:
			goal = home + to.normalized() * clampf(d - 1.4, 0.0, 0.5)
	home_fov = me.fov
	active = true
	fired = false
	t = 0.0
	w = 0.0
	drift = Vector2.ZERO
	var words := 0
	for e in step.events:
		words += str(e.get("text", "")).length()
	fire_at = clampf(words / 32.0, 1.8, 6.0)      # after you have had time to read what it says
	me.lean = self
	me.held = true
	sfx_soft("foley/cloth_blanket_%d" % (randi() % 2 + 1), -20.0, 1.3)

func nudge(rel: Vector2) -> void:
	drift = (drift - rel * 0.0016).clamp(Vector2(-0.35, -0.25), Vector2(0.35, 0.25))

func release() -> void:
	if not active:
		return
	active = false
	picture.hide()
	room.toast_box.offset_top = 110
	me.position = home
	me.fov = home_fov
	me.rotation = Vector3(me.pitch, me.yaw, 0)
	me.lean = null
	me.held = false

func _process(dt: float) -> void:
	if not active:
		return
	if me._axis(KEY_W, KEY_UP) + me._axis(KEY_S, KEY_DOWN) + me._axis(KEY_A, KEY_LEFT) + me._axis(KEY_D, KEY_RIGHT) > 0.0:
		release()
		return
	t += dt
	w = move_toward(w, 1.0, dt / 0.9)
	var k := smoothstep(0.0, 1.0, w)
	var reading: bool = room.panel.visible
	# head round the thing: the eye slides sideways while staying on it
	var dir := (target - goal).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var breathe := sin(t * 1.3) * 0.006
	me.position = home.lerp(goal, k) + (side * -drift.x + Vector3.UP * (drift.y * 0.6 + breathe)) * k * 0.6
	var d := target - me.position
	var yaw := atan2(-d.x, -d.z)
	var pitch := clampf(asin(clampf(d.normalized().y, -1.0, 1.0)), -1.45, 1.45)
	me.rotation = Vector3(lerpf(me.pitch, pitch, k), lerp_angle(me.yaw, yaw, k), 0)
	me.fov = lerpf(home_fov, {"near": home_fov * 0.74, "far": home_fov * 0.45}.get(entry[0], home_fov * 0.55), k)
	picture.visible = not reading
	picture.modulate.a = k
	picture.queue_redraw()
	var pictured: bool = entry[0] == "spyglass" or entry[0] == "moonpool"
	if pictured:      # the words go to the foot of the screen, out of the glass
		room.toast_box.offset_top = picture.size.y - room.toast_box.size.y - 12.0
	if not reading:
		Subtitles.say_prompt(room.hint, "E   step back")
		room.hint.visible = not (pictured and room.toast_box.visible)
		if not fired and t > fire_at:
			fired = true
			_give()

func sfx_soft(file: String, db: float, rate: float) -> void:
	room.sfx(file, 0, db, rate)

# ------------------------------------------------------------------ what it gives up

func _give() -> void:
	var line := str(entry[2])
	if line.begins_with("*"):
		line = line.substr(1)
		room.keep(line)
	if line != "":
		room.say(line, 6.0)
	var at := target
	match entry[1]:
		"glint":
			sfx_soft("chime", -18.0, 1.9)
			_sparks(at, Color("fff1c0"), 18, 0.18, 1.2)
			_flash(at + (me.position - at).normalized() * 0.2, Color("ffe6a8"), 0.7, 1.8)
		"dust":
			sfx_soft("paper/page_riffle", -20.0, 0.6)
			_sparks(at, Color(0.85, 0.76, 0.6, 0.55), 40, 0.35, 3.0, -0.25, 0.0)
		"paper":
			sfx_soft("paper/page_turn_%d" % (randi() % 3 + 1), -8.0, 1.0)
			for k in 9:
				var from := at + _rand(0.12)
				var scrap := _bit(0.028, _mat(Color("efe4c8"), 0.25), Vector3(1.0, 0.04, 0.7))
				scrap.rotation = _rand(3.0)
				_fly(scrap, from, from + Vector3(randf_range(-0.35, 0.35), randf_range(-0.3, 0.1), randf_range(-0.35, 0.35)), randf_range(0.15, 0.4), 1.8, k * 0.09)
		"moth":
			sfx_soft("foley/cloth_sheets_1", -18.0, 1.7)
			for k in 6:
				_moth(at, k)
		"ripple":
			sfx_soft("tea/spoon_stir", -18.0, 0.7)
			var water := _mat(Color(0.75, 0.9, 1.0, 0.6), 0.8)
			for k in 4:
				_ripple(at, water, 0.18 + k * 0.1, k * 0.35)
		"notes":
			var gold := _mat(Color("ffd27a"), 1.8)
			var tune: Array = [[1.5, 1.26, 1.0, 1.26], [1.0, 1.19, 1.5, 1.33], [1.68, 1.5, 1.26, 1.5]][randi() % 3]
			for k in tune.size():
				_after(k * 0.42, func():
					sfx_soft("chime", -16.0, tune[k])
					_fly(_bit(0.016, gold, Vector3(1.1, 0.85, 0.5)), at + _rand(0.08), at + Vector3(randf_range(-0.3, 0.3), 0.6, randf_range(-0.3, 0.3)), 0.0, 1.8, 0.0))
		"bees":
			sfx_soft("creatures/cat_purr", -10.0, 2.6)
			for k in 14:
				_orbit(_bit(0.008, _mat(Color("f2b53a"), 1.2), Vector3(1.4, 1, 1)), at, randf_range(0.12, 0.4), randf_range(-0.15, 0.3), randf_range(3.0, 6.0) * (1.0 if k % 2 == 0 else -1.0), 3.5)
		"eye":      # something in it looks back, and blinks
			sfx_soft("castle/beam_creak_1", -12.0, 1.4)
			var toward := (me.position - at).normalized()
			var across := toward.cross(Vector3.UP).normalized() * 0.03
			if entry.size() > 3:      # a painted eye on a wall that looks +z: the closed one opens over the paint
				_painted_eye(at)
				return
			for s in [-1.0, 1.0]:
				var eye := _bit(0.011, _mat(Color("ffd86b"), 3.0))
				eye.position = at + toward * 0.08 + across * s
				var tw := eye.create_tween()
				tw.tween_interval(1.0)
				tw.tween_property(eye, "scale:y", 0.08, 0.09)
				tw.tween_property(eye, "scale:y", 1.0, 0.09)
				tw.tween_interval(0.9)
				tw.tween_property(eye, "scale", Vector3.ZERO, 0.12)
				tw.tween_callback(eye.queue_free)
		"knock":      # from the other side
			for k in 3:
				_after([0.0, 0.3, 1.1][k], func():
					sfx_soft("foley/wardrobe_door", -9.0, 0.7)
					me.h_offset = 0.008
					create_tween().tween_property(me, "h_offset", 0.0, 0.2)
					_sparks(at, Color(0.8, 0.72, 0.6, 0.5), 8, 0.2, 1.0, -0.4, 0.0))
		"thread":      # a red thread lifts off it and goes looking
			sfx_soft("chime", -18.0, 0.8)
			var red := _mat(Color("e0342c"), 1.6)
			var bend := Vector3(randf_range(-0.5, 0.5), 0.55, randf_range(-0.5, 0.5))
			var end := at + Vector3(randf_range(-0.9, 0.9), 0.3, randf_range(-0.9, 0.9))
			for k in 90:
				var u := k / 89.0
				var p := at.lerp(at + bend, u).lerp((at + bend).lerp(end, u), u)
				var bead := _bit(0.006, red)
				bead.position = p
				bead.visible = false
				var tw := bead.create_tween()
				tw.tween_interval(0.01 + u * 1.6)
				tw.tween_callback(bead.show)
				tw.tween_interval(2.0)
				tw.tween_property(bead, "scale", Vector3.ZERO, 0.5)
				tw.tween_callback(bead.queue_free)
		"stars":      # little lights come out one by one and hang there
			var blue := _mat(Color("cfe0ff"), 3.0)
			for k in 7:
				var p := at + Vector3(randf_range(-0.35, 0.35), randf_range(0.0, 0.45), randf_range(-0.35, 0.35))
				_after(k * 0.28, func():
					sfx_soft("chime", -22.0, 1.6 + k * 0.08)
					_fly(_bit(0.012, blue), p, p, 0.0, 3.0, 0.0, 1.4))
		"backwards":      # ticking the wrong way, faster
			for k in 10:
				_after(2.4 * (1.0 - pow(1.0 - k / 10.0, 1.6)), func(): sfx_soft("castle/clock_tick", -8.0, 1.6 - k * 0.07))
			for k in 12:
				_orbit(_bit(0.008, _mat(Color("ffd27a"), 2.0)), at, 0.22, sin(k * TAU / 12.0) * 0.22, -3.5, 2.6, k * TAU / 12.0, true)
		"steps":      # someone crosses overhead, and the boards let the dust down
			for k in 6:
				var p := at + Vector3((k - 2.5) * 0.35, 1.0, randf_range(-0.1, 0.1))
				_after(k * 0.45, func():
					sfx_soft("foley/footstep_fir_%d" % (k % 4 + 1), -6.0, 0.7)
					_sparks(p, Color(0.75, 0.66, 0.52, 0.6), 7, 0.1, 1.4, -0.8, 0.0))
		"gulls":
			sfx_soft("../foghorn_distant", -16.0, 1.0)
			var white := _mat(Color("f2f4f5"), 0.5)
			var dir := (at - me.position).normalized()
			var across := dir.cross(Vector3.UP).normalized()
			var mid := me.position + dir * 2.2
			for k in 3:
				_gull(mid - across * 1.8 + Vector3(0, 0.25 - k * 0.2, 0), mid + across * 1.8 + Vector3(0, 0.45 - k * 0.15, 0), white, k * 0.4)
		"lamps":      # one window after another answers
			var hues := [Color("ff6a4d"), Color("7ddc7a"), Color("ffc14d"), Color("6db4ff")]
			for k in 4:
				_after(k * 0.35, func():
					sfx_soft("chime", -20.0, 1.0 + k * 0.17)
					_flash(at + Vector3((k - 1.5) * 0.3, 0.1, 0) + (me.position - at).normalized() * 0.25, hues[k], 1.2, 1.4))
		"wink":      # a light a long way off blinks back, twice
			var far_ := at + (at - me.position).normalized() * 0.05
			for k in 2:
				_after(k * 0.6, func():
					sfx_soft("chime", -22.0, 2.2)
					_fly(_bit(0.015, _mat(Color("fff2b0"), 5.0)), far_, far_, 0.0, 0.35, 0.0, 2.0))
		"wave":
			sfx_soft("chime", -14.0, 1.4)

## amber, with a slit: it opens, blinks once, and shuts again
func _painted_eye(at: Vector3) -> void:
	var eye := Node3D.new()
	add_child(eye)
	eye.position = at
	var iris := _bit(0.036, _mat(Color("ffb21e"), 1.3), Vector3(1.0, 0.8, 0.12))
	iris.reparent(eye, false)
	iris.position = Vector3.ZERO
	var slit := _bit(0.026, _mat(Color("140a02"), 0.0), Vector3(0.24, 1.0, 0.12))
	slit.reparent(eye, false)
	slit.position = Vector3(0, 0, 0.006)
	eye.scale.y = 0.02
	var tw := eye.create_tween()
	for step in [[1.0, 0.5, 1.1], [0.05, 0.1, 0.0], [1.0, 0.12, 1.6], [0.02, 0.6, 0.0]]:
		tw.tween_property(eye, "scale:y", step[0], step[1])
		tw.tween_interval(step[2] + 0.001)
	tw.tween_callback(eye.queue_free)

func _rand(r: float) -> Vector3:
	return Vector3(randf_range(-r, r), randf_range(-r, r), randf_range(-r, r))

func _sparks(at: Vector3, c: Color, n: int, spread: float, secs: float, fall := 0.15, glow := 2.0) -> void:
	var m := _mat(c, glow)
	for k in n:
		var from := at + _rand(spread * 0.4)
		_fly(_bit(0.006, m), from, from + _rand(spread) + Vector3(0, fall, 0), 0.0, secs * randf_range(0.6, 1.0), randf() * 0.5)

func _orbit(n: Node3D, at: Vector3, r: float, up: float, speed: float, secs: float, phase := -1.0, upright := false) -> void:
	var p0 := randf() * TAU if phase < 0.0 else phase
	var toward := (me.position - at).normalized()
	var side := toward.cross(Vector3.UP).normalized()
	var move := func(u: float):
		var a := p0 + u * secs * speed
		if upright:      # round a face, facing you
			n.position = at + toward * 0.08 + side * cos(a) * r + Vector3.UP * sin(a) * r
		else:
			n.position = at + Vector3(cos(a) * r, up + sin(a * 2.3) * 0.05, sin(a) * r)
	move.call(0.0)
	var t_ := n.create_tween()
	t_.tween_method(move, 0.0, 1.0, secs)
	t_.tween_property(n, "scale", Vector3.ZERO, 0.3)
	t_.tween_callback(n.queue_free)

func _moth(at: Vector3, k: int) -> void:
	var moth := Node3D.new()
	add_child(moth)
	var wings: Array = []
	for s in [-1.0, 1.0]:
		var wing := _bit(0.018, _mat(Color("d9ccb0"), 0.4), Vector3(1.0, 0.08, 0.7))
		wing.reparent(moth, false)
		wing.position.x = s * 0.015
		wings.append(wing)
	var to := at + Vector3(randf_range(-0.7, 0.7), randf_range(0.3, 0.9), randf_range(-0.7, 0.7))
	var t_ := moth.create_tween()
	t_.tween_method(func(u: float):
		moth.position = at.lerp(to, u) + Vector3(sin(u * 17.0 + k) * 0.09, sin(u * 23.0 + k) * 0.06, cos(u * 19.0 + k) * 0.09)
		moth.scale = Vector3.ONE * (1.0 if u < 0.85 else (1.0 - u) / 0.15)
		for j in 2:
			wings[j].rotation.z = sin(u * 110.0 + k) * (0.9 if j == 0 else -0.9), 0.0, 1.0, 3.0 + k * 0.25)
	t_.tween_callback(moth.queue_free)

func _gull(from: Vector3, to: Vector3, m: Material, wait: float) -> void:
	var bird := Node3D.new()
	bird.visible = false
	add_child(bird)
	bird.position = from
	bird.look_at(to)
	var wings: Array = []
	for s in [-1.0, 1.0]:
		var wing := _bit(0.09, m, Vector3(1.0, 0.07, 0.25))
		wing.reparent(bird, false)
		wing.position.x = s * 0.085
		wings.append(wing)
	var t_ := bird.create_tween()
	t_.tween_interval(maxf(wait, 0.001))
	t_.tween_callback(bird.show)
	t_.tween_method(func(u: float):
		bird.position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 0.25, 0)
		for j in 2:
			wings[j].rotation.z = sin(u * 30.0) * (0.45 if j == 0 else -0.45), 0.0, 1.0, 2.8)
	t_.tween_callback(bird.queue_free)

# ------------------------------------------------------------------ the spyglass and the moon pool

func _paint() -> void:
	if entry.is_empty():
		return
	var size := picture.size
	var c := size * 0.5
	var r := size.y * 0.44
	if entry[0] == "spyglass" or entry[0] == "moonpool":
		var moon: bool = entry[0] == "moonpool"
		picture.draw_circle(c, r, Color("0d1730") if moon else Color("9db0b8"))
		if moon:
			_paint_moon(c, r)
		else:
			_paint_sea(c, r)
		picture.draw_arc(c, size.length() * 0.5 + r * 0.5, 0, TAU, 96, Color(0.01, 0.01, 0.015), size.length() - r, true)      # black all round
		picture.draw_arc(c, r, 0, TAU, 96, Color("b08d4a") if not moon else Color("aebbd0"), 7.0, true)
	else:      # the edges of your eye go soft and dark
		for k in 14:
			picture.draw_arc(c, size.length() * 0.52 - k * size.y * 0.018, 0, TAU, 64, Color(0, 0, 0, 0.2 - k * 0.013), size.y * 0.04, true)

func _paint_sea(c: Vector2, r: float) -> void:
	var pan := Vector2(sin(t * 0.7) * r * 0.03 + drift.x * r, sin(t * 1.1) * r * 0.015 - drift.y * r)
	var horizon := 0.02 * r + pan.y
	var sea := PackedVector2Array()
	var a0 := asin(clampf(horizon / r, -1.0, 1.0))
	for k in 41:
		var a := lerpf(a0, PI - a0, k / 40.0)
		sea.append(c + Vector2(cos(a), sin(a)) * r)
	picture.draw_colored_polygon(sea, Color("3f5a63"))
	for k in 30:      # swell
		var p := c + Vector2(sin(k * 7.3 + t * 0.12) * r * 0.62, horizon + r * 0.04 + fmod(k * 0.137, 0.68) * r) + Vector2(pan.x, 0)
		if p.distance_to(c) < r * 0.93:
			picture.draw_line(p, p + Vector2(r * 0.07, 0), Color(0.82, 0.9, 0.92, 0.45), 2.0)
	var ferry := c + Vector2(fmod(t * 0.025, 0.8) * r - r * 0.65, horizon) + Vector2(pan.x, 0)
	picture.draw_rect(Rect2(ferry + Vector2(-r * 0.05, -r * 0.022), Vector2(r * 0.1, r * 0.022)), Color("2a2f36"))
	picture.draw_rect(Rect2(ferry + Vector2(-r * 0.012, -r * 0.052), Vector2(r * 0.026, r * 0.03)), Color("a5483a"))
	var land := c + Vector2(r * 0.42, horizon) + Vector2(pan.x, 0)
	picture.draw_colored_polygon(PackedVector2Array([land + Vector2(-0.3, 0.0) * r, land + Vector2(-0.14, -0.13) * r, land + Vector2(0.02, -0.17) * r,
		land + Vector2(0.3, -0.12) * r, land + Vector2(0.42, 0.04) * r, land + Vector2(-0.28, 0.04) * r]), Color("39443a"))
	# someone on the headland, looking back through a spyglass of their own; after a while they wave
	var foot := land + Vector2(-0.06, -0.152) * r
	var ink := Color("15181c")
	var head := foot + Vector2(0, -r * 0.075)
	picture.draw_line(foot, head, ink, r * 0.016)
	picture.draw_circle(head, r * 0.017, ink)
	picture.draw_line(head, head + Vector2(-r * 0.055, 0), Color("c9a45c"), r * 0.009)
	var arm := foot + Vector2(0, -r * 0.05)
	var up := Vector2(r * 0.03, r * 0.02)
	if fired:
		var a := -1.2 + sin(t * 9.0) * 0.45
		up = Vector2(cos(a), sin(a)) * r * 0.052
		picture.draw_circle(head + Vector2(-r * 0.057, 0), r * 0.006 * (1.0 + absf(sin(t * 3.0))), Color("fff2b0"))
	picture.draw_line(arm, arm + up, ink, r * 0.01)
	picture.draw_line(c + Vector2(-r, 0), c + Vector2(-r * 0.93, 0), ink, 2.0)

func _paint_moon(c: Vector2, r: float) -> void:
	var wob := func(y: float) -> float: return sin(t * 2.2 + y * 0.09) * r * (0.004 if fired else 0.012)
	picture.draw_circle(c + Vector2(r * 0.4, -r * 0.45), r * 0.13, Color("e8eefc"))
	for k in 40:
		var p := c + Vector2(sin(k * 12.9) * 0.8, cos(k * 7.7) * 0.75) * r
		if p.distance_to(c) < r * 0.94:
			picture.draw_circle(p, 1.5 + (k % 3) * 0.6 * absf(sin(t + k)), Color(0.85, 0.9, 1.0, 0.8))
	var silver := Color("8d9bb8")
	for block in [[-0.34, 0.02, 0.68, 0.42], [-0.46, -0.2, 0.16, 0.64], [0.3, -0.12, 0.14, 0.56], [-0.08, -0.34, 0.15, 0.4]]:
		var x: float = block[0] * r
		var y: float = block[1] * r
		var dx: float = wob.call(y)
		picture.draw_rect(Rect2(c + Vector2(x + dx, y), Vector2(block[2], block[3]) * r), silver)
		picture.draw_colored_polygon(PackedVector2Array([c + Vector2(x + dx - r * 0.02, y), c + Vector2(x + dx + block[2] * r * 0.5, y - r * 0.14), c + Vector2(x + dx + block[2] * r + r * 0.02, y)]), Color("56627e"))
	var win := c + Vector2(-0.04 * r + wob.call(-0.2 * r), -0.27 * r)
	picture.draw_rect(Rect2(win, Vector2(r * 0.07, r * 0.09)), Color("ffcf6e"))
	picture.draw_circle(win + Vector2(r * 0.035, r * 0.04), r * 0.016, Color("2a2233"))
	picture.draw_rect(Rect2(win + Vector2(r * 0.02, r * 0.05), Vector2(r * 0.03, r * 0.04)), Color("2a2233"))
	if fired:      # they lift a hand
		picture.draw_line(win + Vector2(r * 0.045, r * 0.055), win + Vector2(r * 0.063, r * 0.02 + sin(t * 8.0) * r * 0.008), Color("2a2233"), r * 0.008)
