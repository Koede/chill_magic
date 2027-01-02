extends CanvasLayer
## Casting by tracing. Hold Q (or tap the little hand on a touch screen) and the cursor comes back: draw a sigil with the
## mouse or a finger and let go. The stroke hangs in the air as a burning thread, and its tip lights the room in front of
## you as you draw. A shape that is close enough to one you know casts it (scripts/spell_trace.gd reads it): your shaky
## line draws itself true, flares, and gathers into the spark that leaves. Anything else burns away into cold sparks. No mana, no
## cooldown: the only limit is how fast you can draw. Drawing never harms or alarms; it is a pastime like the pipe.
##   created by wing_walk.gd (the player's eye), under the room.

const Trace := preload("res://scripts/spell_trace.gd")
const Spells := preload("res://scripts/spells.gd")
const KEY := KEY_Q
const FADE := 1.1              # seconds a trail takes to go
const TRUE := 0.16             # seconds for an understood stroke to draw itself true
const GATHER := 0.3            # and then to gather into its middle
const WIDE := 17.0             # pixels from the thread to the edge of its glow
const MOST_MOTES := 260
const AHEAD := 0.6             # metres in front of your eye the stroke is taken to hang
const AMBER := Color(1.0, 0.66, 0.28)
const TRACE := preload("res://shaders/magic_trace.gdshader")
const MIN_STEP := 3.0          # pixels between points kept

signal cast(id: String)
signal fizzled

var room: Node3D
var cam: Camera3D
var active := false            # cast mode is on (the cursor is free)
var drawing := false
var stroke: Array = []         # Vector2 screen points of the stroke being drawn
var trails: Array = []         # [{line: Line2D, pts, goal: [Vector2] (the true sigil, once read), mid, col, age, live}]
var motes: Array = []          # drifting sparks: {p, v, life, max, col, size}
var pop := []                  # rings: {p, age, col}
var canvas: Control
var veil: ColorRect
var hand: Button
var fade_in := 0.0
var tip_light: OmniLight3D      # the light of the stroke on the room
var tip_want := 0.0
var dot: Texture2D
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
	dot = Soft.texture()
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
	trails.append({"pts": [p], "goal": [], "mid": p, "col": AMBER, "age": 0.0, "live": true, "line": _line(p)})
	_light(p)

func extend(p: Vector2) -> void:
	if not drawing:
		return
	if (stroke[stroke.size() - 1] as Vector2).distance_to(p) < MIN_STEP:
		return
	stroke.append(p)
	var tr: Dictionary = trails[trails.size() - 1]
	tr.pts.append(p)
	tr.line.add_point(p)
	_light(p)
	if motes.size() < MOST_MOTES:      # embers shaken off the tip, some of them carried on the way it was going
		var on: Vector2 = (p - (stroke[stroke.size() - 2] as Vector2)).normalized()
		motes.append({"p": p, "v": on * randf_range(0, 60) + Vector2(randf_range(-26, 26), randf_range(-34, 14)), "life": 0.0,
			"max": randf_range(0.4, 1.1), "col": AMBER, "size": randf_range(1.0, 2.4)})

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
			tr.line.queue_free()
			trails.erase(tr)
		return
	var col := Spells.colour(got.id)
	tr.col = col
	tr.goal = _true(stroke, got.id)
	tr.mid = _middle(tr.goal)
	_even(tr)
	for q in tr.pts:      # the whole stroke throws off sparks as it is understood
		if randf() < 0.45 and motes.size() < MOST_MOTES:
			var out: Vector2 = (q - tr.mid).normalized().rotated(randf_range(-0.5, 0.5))
			motes.append({"p": q, "v": out * randf_range(20, 150), "life": 0.0, "max": randf_range(0.4, 1.0), "col": col, "size": randf_range(1.0, 2.8)})
	pop.append({"p": tr.mid, "age": -TRUE, "col": col})
	if tip_light != null:
		tip_light.light_color = col
		tip_light.global_position = _place(tr.mid)
		tip_light.light_energy = 1.1
	cam.set_meta("sigil_at", _place(tr.mid))      # where the spark leaves from (spell_fx.gd hand)
	_chime(true)
	Spells.cast(room, cam, got.id)
	cam.remove_meta("sigil_at")
	cast.emit(got.id)

func _fizzle(tr: Dictionary) -> void:
	tr.col = Color(0.42, 0.5, 0.85)
	for q in tr.pts:
		if randf() < 0.3 and motes.size() < MOST_MOTES:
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
		if not tr.live:
			tr.age += dt
		_dress(tr)
	for tr in trails:
		if not tr.live and tr.age >= _lasts(tr):
			tr.line.queue_free()
	trails = trails.filter(func(tr): return tr.live or tr.age < _lasts(tr))
	if tip_light != null:
		tip_want = 0.42 * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.021)) if drawing else 0.0
		tip_light.light_energy = lerpf(tip_light.light_energy, tip_want, 1.0 - exp(-dt * (12.0 if drawing else 5.0)))
		tip_light.visible = tip_light.light_energy > 0.004
	for m in motes:
		m.life += dt
		m.p += m.v * dt
		m.v *= exp(-dt * 1.6)
		m.v.y += 46.0 * dt
	motes = motes.filter(func(m): return m.life < m.max)
	for r in pop:
		r.age += dt
	pop = pop.filter(func(r): return r.age < 0.6)
	canvas.queue_redraw()

func _draw_trails() -> void:
	if drawing:
		var tip: Vector2 = stroke[stroke.size() - 1]
		var k := 0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.03)
		_dab(tip, 34.0 * k, Color(AMBER, 0.4))
		_dab(tip, 9.0, Color(1.0, 0.95, 0.85, 0.95))
		_glint(tip, 26.0 * k, Color(1.0, 0.85, 0.6, 0.7))
	for m in motes:
		var k: float = 1.0 - m.life / m.max
		var tw := 0.6 + 0.4 * sin(m.life * 40.0 + m.size * 9.0)
		_dab(m.p, m.size * 4.0 * (0.4 + 0.6 * k), Color(m.col, 0.5 * k))
		_dab(m.p, m.size * 1.3, Color(Color.WHITE.lerp(m.col, 0.35), k * tw))
	for r in pop:
		if r.age < 0.0:
			continue
		var k: float = r.age / 0.6
		var out := 1.0 - pow(1.0 - k, 2.0)
		_dab(r.p, 56.0 * (1.0 - out) + 8.0, Color(r.col, 0.6 * (1.0 - k)))
		_glint(r.p, 110.0 * (1.0 - out) + 8.0, Color(r.col.lerp(Color.WHITE, 0.5), 0.8 * (1.0 - k)))

func _dab(p: Vector2, r: float, c: Color) -> void:
	canvas.draw_texture_rect(dot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _glint(p: Vector2, r: float, c: Color) -> void:
	canvas.draw_texture_rect(dot, Rect2(p - Vector2(r, 1.2), Vector2(r * 2.0, 2.4)), false, c)
	canvas.draw_texture_rect(dot, Rect2(p - Vector2(1.2, r), Vector2(2.4, r * 2.0)), false, c)

# --- the thread itself

func _line(p: Vector2) -> Line2D:
	var l := Line2D.new()
	l.width = WIDE * 2.0
	l.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	l.texture = dot      # (a Line2D without a picture has no UVs to shade by)
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	var m := ShaderMaterial.new()
	m.shader = TRACE
	l.material = m
	l.add_point(p)
	add_child(l)
	return l

func _lasts(tr: Dictionary) -> float:
	return FADE if tr.goal.is_empty() else TRUE + GATHER

## the thread as it is now: growing, drawing itself true and gathering in, or burning away
func _dress(tr: Dictionary) -> void:
	var m: ShaderMaterial = tr.line.material
	var show: Array = tr.pts
	if not tr.live and not tr.goal.is_empty():
		var k := smoothstep(0.0, TRUE, float(tr.age))
		var g := clampf((float(tr.age) - TRUE) / GATHER, 0.0, 1.0)
		g *= g
		show = []
		for i in tr.goal.size():
			var q: Vector2 = (tr.pts[i] as Vector2).lerp(tr.goal[i], k) - tr.mid
			show.append(tr.mid + q.rotated(g * 1.1) * (1.0 - g))
		tr.line.points = PackedVector2Array(show)
		tr.line.width = WIDE * 2.0 * lerpf(1.0, 0.45, g)
		m.set_shader_parameter("flash", k * (1.0 - 0.4 * g))
		m.set_shader_parameter("fade", 1.0 - smoothstep(0.75, 1.0, g))
	elif not tr.live:
		m.set_shader_parameter("gone", clampf(tr.age / FADE, 0.0, 1.0))
		tr.line.position.y = 16.0 * pow(tr.age / FADE, 2.0)
	elif show.size() > 3:      # as it is drawn, the shake of a hand is eased out of what you see (never out of what is read)
		var soft := show.duplicate()
		for turn in 3:
			var was := soft.duplicate()
			for i in range(1, soft.size() - 1):
				soft[i] = (was[i - 1] as Vector2) * 0.25 + (was[i] as Vector2) * 0.5 + (was[i + 1] as Vector2) * 0.25
		tr.line.points = PackedVector2Array(soft)
	m.set_shader_parameter("tint", Vector3(tr.col.r, tr.col.g, tr.col.b))
	m.set_shader_parameter("length_px", Trace.path_length(show))

func _middle(p: Array) -> Vector2:
	var s := Vector2.ZERO
	for q in p:
		s += q
	return s / maxf(1.0, p.size())

## the stroke evened out to as many points as its goal, so each has a place to go to
func _even(tr: Dictionary) -> void:
	tr.pts = Trace.resample(tr.pts, tr.goal.size())
	while tr.pts.size() < tr.goal.size():
		tr.pts.append(tr.pts[tr.pts.size() - 1])

## the sigil as it should have been: the same size and place as the stroke, begun where you began it and drawn the way you
## drew it, so the line slides home instead of crossing itself
func _true(raw: Array, id: String) -> Array:
	var def: Dictionary = Spells.defs()[id]
	var n := Trace.N
	var want := []
	for q in def.sigil:
		want.append(Vector2(q[0], q[1]))
	want = Trace.resample(want, n)
	var have := Trace.resample(raw, n)
	n = mini(want.size(), have.size())
	var a := _middle(want)
	var b := _middle(have)
	var sa := 0.0
	var sb := 0.0
	for i in n:
		sa += (want[i] as Vector2).distance_to(a)
		sb += (have[i] as Vector2).distance_to(b)
	for i in n:
		want[i] = ((want[i] as Vector2) - a) * (sb / maxf(sa, 0.0001)) + b
	var best := []
	var least := INF
	for way in 2:
		for start in (range(0, n - 1) if def.get("closed", false) else [0]):
			var c := want
			if start > 0:
				c = want.slice(start) + want.slice(1, start + 1)
			var d := 0.0
			for i in range(0, n, 4):
				d += (c[i] as Vector2).distance_squared_to(have[i])
			if d < least:
				least = d
				best = c.duplicate()
		want.reverse()
	return best

# --- its light on the room

func _place(p: Vector2) -> Vector3:
	return cam.project_position(p, AHEAD)

func _light(p: Vector2) -> void:
	if room == null or cam == null or not cam.is_inside_tree():
		return
	if tip_light == null:
		tip_light = OmniLight3D.new()
		tip_light.name = "TraceLight"
		tip_light.light_energy = 0.0
		tip_light.omni_range = 3.4
		tip_light.omni_attenuation = 1.3
		tip_light.shadow_enabled = false
		room.add_child(tip_light)
	tip_light.light_color = AMBER
	tip_light.global_position = _place(p)
