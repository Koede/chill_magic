extends CanvasLayer
## Casting by tracing. Hold Q (or tap the little hand on a touch screen) and the cursor comes back: draw a sigil with the
## mouse or a finger and let go. The stroke leaves a glowing trail that fades. A shape that is close enough to one you
## know casts it (scripts/spell_trace.gd reads it); anything else just fizzles into a few cold sparks. No mana, no
## cooldown: the only limit is how fast you can draw. Drawing never harms or alarms; it is a pastime like the pipe.
##   created by wing_walk.gd (the player's eye), under the room.

const Trace := preload("res://scripts/spell_trace.gd")
const Spells := preload("res://scripts/spells.gd")
const KEY := KEY_Q
const FADE := 1.1              # seconds a trail takes to go
const MIN_STEP := 3.0          # pixels between points kept

signal cast(id: String)
signal fizzled

var room: Node3D
var cam: Camera3D
var active := false            # cast mode is on (the cursor is free)
var drawing := false
var stroke: Array = []         # Vector2 screen points of the stroke being drawn
var trails: Array = []         # [{pts: [Vector2], t: [float], col: Color, age: float, boost: float}]
var motes: Array = []          # drifting sparks: {p, v, life, max, col, size}
var pop := []                  # rings: {p, age, col}
var canvas: Control
var veil: ColorRect
var hand: Button
var fade_in := 0.0
var touch_mode := false
var last := {"id": "", "d": INF}      # the last read, for the self-check
var by_key := false            # cast mode was begun by holding Q (so letting go of Q ends it); a tap on the hand toggles it instead

func setup(r: Node3D, c: Camera3D) -> void:
	room = r
	cam = c
	layer = 12
	veil = ColorRect.new()
	veil.color = Color(0.02, 0.02, 0.06, 0.0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	canvas.material = add
	canvas.draw.connect(_draw_trails)
	add_child(canvas)
	touch_mode = DisplayServer.is_touchscreen_available()
	if touch_mode:
		hand = Button.new()
		hand.text = "✋"
		hand.focus_mode = Control.FOCUS_NONE
		hand.custom_minimum_size = Vector2(72, 72)
		hand.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		hand.position = Vector2(-96, -96)
		hand.modulate = Color(1, 1, 1, 0.7)
		hand.pressed.connect(func():
			by_key = false
			set_active(not active))
		add_child(hand)

func _ready() -> void:
	set_process(true)

func ready_to_cast() -> bool:
	return room != null and not room.panel.visible and cam != null and not cam.held and cam.seat.is_empty() and cam.ride.is_empty()

func set_active(on: bool) -> void:
	if on == active:
		return
	if on and (not ready_to_cast() or Spells.sigils(self).is_empty()):
		return
	active = on
	if not on:
		_end_stroke(true)      # letting go of Q mid-stroke finishes the stroke
		Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	else:
		Slot.mouse(self, Input.MOUSE_MODE_VISIBLE)
		if not Slot.testing(self) and not touch_mode:
			Input.warp_mouse(get_viewport().get_visible_rect().size / 2.0)

# --- input (before the room hears it, so a trace never turns your head or counts as a use)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.physical_keycode == KEY and not e.echo:
		if e.pressed:
			if not active:
				by_key = true
				set_active(true)
				by_key = active
		elif by_key:
			by_key = false
			set_active(false)
		return
	if not active:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			begin(e.position)
		else:
			_end_stroke(true)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and drawing:
		extend(e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenTouch and not _emulating():
		if e.pressed:
			begin(e.position)
		else:
			_end_stroke(true)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and drawing and not _emulating():
		extend(e.position)
		get_viewport().set_input_as_handled()

func _emulating() -> bool:
	return bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true))

func begin(p: Vector2) -> void:
	if drawing:
		return
	drawing = true
	stroke = [p]
	trails.append({"pts": [p], "t": [0.0], "col": Color(1.0, 0.84, 0.5), "age": 0.0, "boost": 0.0, "live": true})

func extend(p: Vector2) -> void:
	if not drawing:
		return
	if (stroke[stroke.size() - 1] as Vector2).distance_to(p) < MIN_STEP:
		return
	stroke.append(p)
	var tr: Dictionary = trails[trails.size() - 1]
	tr.pts.append(p)
	tr.t.append(0.0)
	for k in 2:      # a few embers shaken off the tip
		motes.append({"p": p, "v": Vector2(randf_range(-22, 22), randf_range(-46, -8)), "life": 0.0, "max": randf_range(0.45, 0.9),
			"col": Color(1.0, 0.8, 0.45), "size": randf_range(1.2, 2.6)})

func _end_stroke(read: bool) -> void:
	if not drawing:
		return
	drawing = false
	var tr: Dictionary = trails[trails.size() - 1]
	tr.live = false
	if not read:
		return
	var got := Trace.best(stroke, Spells.sigils(self))
	last = got
	if got.id == "":
		if stroke.size() >= 6 and Trace.path_length(stroke) > 90.0:      # a real try: a puff of cold sparks (a tap or a twitch is ignored)
			_fizzle(tr)
		else:
			trails.erase(tr)
		return
	var col := Spells.colour(got.id)
	tr.col = col
	tr.boost = 1.0
	var end: Vector2 = stroke[stroke.size() - 1]
	pop.append({"p": end, "age": 0.0, "col": col})
	for k in 14:
		var a := randf() * TAU
		motes.append({"p": end, "v": Vector2(cos(a), sin(a)) * randf_range(30, 110), "life": 0.0, "max": randf_range(0.5, 1.1), "col": col, "size": randf_range(1.5, 3.2)})
	_chime(true)
	Spells.cast(room, cam, got.id)
	cast.emit(got.id)

func _fizzle(tr: Dictionary) -> void:
	tr.col = Color(0.55, 0.55, 0.78)
	for q in tr.pts:
		if randf() < 0.18:
			motes.append({"p": q, "v": Vector2(randf_range(-14, 14), randf_range(10, 60)), "life": 0.0, "max": randf_range(0.6, 1.2), "col": Color(0.6, 0.62, 0.85), "size": randf_range(1.0, 2.2)})
	_chime(false)
	fizzled.emit()

func _chime(ok: bool) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://audio/wings/chime.ogg")
	p.volume_db = -16.0 if ok else -26.0
	p.pitch_scale = 1.0 if ok else 0.62
	p.bus = &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# --- the picture

func _process(dt: float) -> void:
	var want := 1.0 if active else 0.0
	fade_in = move_toward(fade_in, want, dt * 4.0)
	veil.color.a = 0.16 * fade_in
	if hand != null:
		hand.modulate.a = 0.9 if active else 0.6
	for tr in trails:
		tr.age += dt if not tr.live else 0.0
		for i in tr.t.size():
			tr.t[i] += dt
	trails = trails.filter(func(tr): return tr.live or tr.age < FADE)
	for m in motes:
		m.life += dt
		m.p += m.v * dt
		m.v.y += 20.0 * dt
	motes = motes.filter(func(m): return m.life < m.max)
	for r in pop:
		r.age += dt
	pop = pop.filter(func(r): return r.age < 0.7)
	canvas.queue_redraw()

func _draw_trails() -> void:
	for tr in trails:
		var base: Color = tr.col
		var pts: Array = tr.pts
		var fade := 1.0 if tr.live else clampf(1.0 - tr.age / FADE, 0.0, 1.0)
		var boost := 1.0 + float(tr.boost) * 0.8 * clampf(1.0 - tr.age / 0.4, 0.0, 1.0)
		for i in range(1, pts.size()):
			var a := clampf(1.0 - float(tr.t[i]) / (FADE * 1.4), 0.0, 1.0) * fade
			if a <= 0.01:
				continue
			var w := 1.0
			canvas.draw_line(pts[i - 1], pts[i], Color(base.r, base.g, base.b, 0.10 * a * boost), 16.0 * w, true)
			canvas.draw_line(pts[i - 1], pts[i], Color(base.r, base.g, base.b, 0.26 * a * boost), 8.0 * w, true)
			canvas.draw_line(pts[i - 1], pts[i], Color(1.0, 0.97, 0.88, 0.85 * a), 2.4 * w, true)
		if tr.live and pts.size() > 0:
			var tip: Vector2 = pts[pts.size() - 1]
			canvas.draw_circle(tip, 11.0, Color(base.r, base.g, base.b, 0.18))
			canvas.draw_circle(tip, 5.0, Color(1.0, 0.95, 0.8, 0.7))
	for m in motes:
		var k: float = 1.0 - m.life / m.max
		canvas.draw_circle(m.p, m.size * (0.6 + k), Color(m.col.r, m.col.g, m.col.b, 0.8 * k))
	for r in pop:
		var k: float = r.age / 0.7
		canvas.draw_arc(r.p, 10.0 + 70.0 * k, 0.0, TAU, 40, Color(r.col.r, r.col.g, r.col.b, 0.5 * (1.0 - k)), 3.0 * (1.0 - k) + 1.0, true)
