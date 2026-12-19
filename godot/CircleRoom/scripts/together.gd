extends Node
## Being with them: the menu (talk, flirt, hold, kiss, pat, dance, stay close, say something) and the bed (get in,
## goodnight kisses, a hand on the quilt, tucking in, a story, sleep, getting up), ported from the "company" part of
## web/bedroom/playable.html with its own lines (data/together.json). Affectionate and flirtatious, never sexual.
## Everyone here is an adult. Hearts are kept in user://together.json.

const NAMES := {"elenwe": "Elenwë", "juniper": "Juniper"}
const SAVE := "user://together.json"
const KINDS := {"flags": {}, "facts": [], "miles": [], "said": [], "today": {}, "name": "", "mood": "", "day": "",
	"remember": true, "visits": 0, "last": 0.0, "days": 0, "streak": 0, "met": 0.0, "nights": 0}      # what each saved thing is
const SAFETY_MIN := 5.0       # seconds the real-world safety message stays before it can be closed at all
const LEAVE_HOLD := 0.8       # seconds Esc is held to leave a long moment
const HEART_SECS := 1.6       # a floating heart lasts so long,
const HEART_RISE := 90.0      # rises so far,
const HEART_EDGE := 24.0      # and keeps so far inside the screen
const DANCE_R := 0.36         # half the distance between you as you turn
const KISS_LIDS := 0.5        # how far your eyes close in a kiss: her closed eyes still read
const WORDS := [["\\b(love|adore)\\b", {"elenwe": ["Oh. ...You can't just say that and stand there. Come here.", "And I, you. I've had a long time to learn what that word weighs. I mean it."], "juniper": ["You WHAT. Say it again. Slowly. I'm going to faint into the kettle.", "I love you too! There, I said it first. Second. I said it second. It still counts."]}, 4],
	["\\b(lonely|alone|sad|down|tired|hard day|rough)\\b", {"elenwe": ["Then stay by me a while. You don't have to be anything this evening. And tomorrow, let one person out there know how you are. You deserve company in daylight too."], "juniper": ["C'mere. That's allowed, you know. Feeling like that. We've got you tonight. And tell a real-life someone tomorrow, okay? Even a little bit. Then come tell me how it went."]}, 3],
	["\\b(beautiful|pretty|cute|gorgeous|lovely)\\b", {"elenwe": ["Flatterer. ...Go on.", "My ears have gone pink. You did that on purpose."], "juniper": ["I KNOW. I mean, thank you! I mean... say more.", "Stoppp. Don't stop."]}, 2],
	["\\b(kiss)\\b", {"elenwe": ["You only have to ask, {pet}. Press close and ask."], "juniper": ["Yes! Any time! That's what the kiss option is for, silly."]}, 1],
	["\\b(hi|hello|hey|good (evening|morning|night))\\b", {"elenwe": ["Hello, {pet}. I like the way you say it."], "juniper": ["Hi! Hi hi hi."]}, 1],
	["\\b(thank)", {"elenwe": ["You never need to thank me. But I do like it."], "juniper": ["You're welcome! What for? Doesn't matter! You're welcome!"]}, 1],
	["\\b(name|who are you)\\b", {"elenwe": ["Elenwë. I keep the castle, and lately I keep you."], "juniper": ["Juniper Wren! Tea mage, stove keeper, left side of the bed."]}, 0],
	["\\?$", {"elenwe": ["Hm. Ask me again when we're in bed and I'll give you the long answer.", "A good question. I'll think on it. I have the time."], "juniper": ["Ooh. I'd have to ask the leaves. They'll say yes. They always say yes about you.", "Good question! No idea! Tea?"]}, 1]]
const ANY := {"elenwe": ["Mm. Tell me more of that.", "I like hearing you talk. Go on.", "Is that so? Sit with me and say the rest."], "juniper": ["Uh-huh! And then?", "I'm listening. I'm a great listener. I have big ears. Not as big as Elenwë's.", "Tell me everything."]}

var room
var me                      # the walker camera
var folk                    # circle_walk.gd
var data: Dictionary
var memory := {"elenwe": {"love": 0, "kisses": 0}, "juniper": {"love": 0, "kisses": 0}, "nights": 0}
var used := {}
var busy := false           # a moment is playing
var in_bed := false
var follow := {}
var quick := 1.0            # the self-check runs the waits faster

# camera direction: {"pos": Callable or null, "look": Callable, "k": float}
var cam := {}
var lids := 0.0
var lids_to := 0.0
var glow := 0.0
var glow_to := 0.0
var dim := 0.0
var dim_to := 0.0
var roll := 0.0
var roll_to := 0.0

var ui := CanvasLayer.new()
var say_label := Label.new()
var you_label := Label.new()
var hearts := Label.new()
var panel := PanelContainer.new()
var box := VBoxContainer.new()
var entry := LineEdit.new()
var lid_top := ColorRect.new()
var lid_bottom := ColorRect.new()
var tint := ColorRect.new()
var dusk := ColorRect.new()
var menu_open := false
var scroll := ScrollContainer.new()
var safety_open := false
var safety_since := 0            # real milliseconds when the safety message went up
var safety_ui: Control
var safety_note: Label
var safety_button: Button
signal safety_closed
var floating := []               # hearts still rising: {label, from, age}
var spins := 0                   # waltzes finished with a spin (the checks count them)
var lights_before := {}          # lamps and candles as they were before you were tucked in
var leaving := false             # you held Esc: the moment hurries to its own ending
var left_early := false          # the moment just ended was one you left
var esc_held := 0.0
var leave_fade := 0.0
var leave_hint: Label
var menu_index := 0
var menu_items := []
signal chosen(value)
signal hurried
var hurry := false

var linen: Node3D
var covers := []             # the walking-time bedclothes, hidden while you are in bed
var bed_say := 0.0
var bed_kiss := 0.0
var back_at := Vector2()
var back_yaw := 0.0
var sounds := {}
var music: AudioStreamPlayer

func setup(r) -> void:
	room = r
	me = room.player
	folk = room.folk
	me.together = self
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/together.json"))
	if FileAccess.file_exists(SAVE) and not Slot.testing(self):
		var kept = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if kept is Dictionary:
			take_saved(kept)
	_ui()
	_bed_things()
	_hud()

# what was saved, taken in value by value: one of the wrong kind (a damaged or very old save) is left aside
func take_saved(kept: Dictionary) -> void:
	for k in kept:
		if k == "version":      # of the file, not something they remember
			continue
		var v = kept[k]
		if NAMES.has(k):
			if v is Dictionary:
				for field in v:
					if not field in ["love", "kisses", "pts"] or v[field] is float or v[field] is int:
						memory[k][field] = v[field]
		elif not KINDS.has(k) or _kind(v) == _kind(KINDS[k]):
			memory[k] = v

func _kind(v) -> int:
	return TYPE_FLOAT if v is int else typeof(v)

# ---------------------------------------------------------------- the screen
func _label(y: float, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.anchor_left = 0.12
	l.anchor_right = 0.88
	l.anchor_top = y
	l.anchor_bottom = y + 0.1
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func _full(c: ColorRect, colour: Color) -> void:
	c.color = colour
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(c)

func _ui() -> void:
	add_child(ui)
	_full(tint, Color(1.0, 0.55, 0.62, 0.0))
	_full(dusk, Color(0.02, 0.02, 0.05, 0.0))
	_full(lid_top, Color(0.01, 0.005, 0.01))
	_full(lid_bottom, Color(0.01, 0.005, 0.01))
	say_label = _label(0.72, 22, Color(1.0, 0.92, 0.78))
	you_label = _label(0.64, 18, Color(0.82, 0.86, 0.9))
	hearts = _label(0.02, 20, Color(1.0, 0.7, 0.76))      # read at a glance: bible's subtitle size, lighter pink on its outline (IC-8)
	hearts.anchor_left = 0.015
	hearts.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.055, 0.075, 0.9)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	# a long menu scrolls inside the panel, which never grows taller than the screen
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	panel.add_child(scroll)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.anchor_left = 0.62
	panel.anchor_right = 0.96
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.visible = false
	ui.add_child(panel)
	entry.anchor_left = 0.25
	entry.anchor_right = 0.75
	entry.anchor_top = 0.84
	entry.anchor_bottom = 0.89
	entry.visible = false
	entry.text_submitted.connect(func(t): chosen.emit(t.strip_edges()))
	ui.add_child(entry)
	leave_hint = _label(0.93, 15, Color(0.86, 0.86, 0.9))
	_safety_ui()
	music = AudioStreamPlayer.new()
	music.volume_db = -10.0
	add_child(music)
	sounds.kiss = load("res://scripts/pair_kiss.gd").make_kiss_sound(false, false)      # a soft kiss made from noise, not a chirp
	sounds.cloth = load("res://audio/cloth_blanket_1.ogg")
	sounds.heart = _tone([[70.0, 60.0, 42.0, 0.16], [0.0, 0.0, 0.0, 0.06], [70.0, 60.0, 42.0, 0.16]], 0.6)

# a small synthesised sound: each part sweeps from one pitch through another to a third
func _tone(parts: Array, volume: float) -> AudioStreamWAV:
	var rate := 22050
	var bytes := PackedByteArray()
	for p in parts:
		var n := int(p[3] * rate)
		var phase := 0.0
		for i in n:
			var u := float(i) / n
			var f: float = lerpf(p[0], p[1], u * 2.0) if u < 0.5 else lerpf(p[1], p[2], u * 2.0 - 1.0)
			phase += TAU * f / rate
			var v := sin(phase) * sin(PI * u) * volume if p[0] > 0.0 else 0.0
			var at := bytes.size()
			bytes.resize(at + 2)
			bytes.encode_s16(at, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	return w

func sound(kind: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = sounds[kind]
	p.volume_db = -6.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()

func _level(who: String) -> int:
	return mini(5, int(memory[who].love / 20))

func _hud() -> void:
	var text := ""
	for who in NAMES:
		var l := _level(who)
		text += "%s  %s%s\n" % [NAMES[who], "♥".repeat(l), "♡".repeat(5 - l)]
	hearts.text = text

func save() -> void:
	if Slot.testing(self):
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(memory.merged({"version": preload("res://scripts/keep.gd").VERSION}, true)))

func fond(who: String, n: int) -> void:
	var before := _level(who)
	memory[who].love = clampi(int(memory[who].love) + n, 0, 100)
	folk.figures[who].face_to.blush = 1.0
	_hud()
	save()
	_float_heart(who)
	if _level(who) > before and data.upline.has(who):
		await line(who, data.upline[who][_level(who) - 1])

# a heart over her head: always on your screen (at her side of it if she is above or behind you), beside any heart
# still rising, and clear of the spoken lines
func _float_heart(who: String) -> void:
	var at: Vector3 = head_of(who) + Vector3.UP * 0.18
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var h := Label.new()
	h.text = "♥"
	h.add_theme_font_size_override("font_size", 38)
	h.add_theme_color_override("font_color", Color(1.0, 0.5, 0.62))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(h)
	var size := h.get_combined_minimum_size()
	var p: Vector2
	if me.is_position_behind(at):
		p = Vector2(screen.x * (0.85 if (me.global_transform.affine_inverse() * at).x > 0.0 else 0.15), screen.y * 0.45)
	else:
		p = me.unproject_position(at) - size * 0.5
		var face_ := face_on_screen(who)
		if face_.has_area():
			p.y = minf(p.y, face_.position.y - size.y)
			if p.y - HEART_RISE < HEART_EDGE:      # no room over her head: beside it, rising past her cheek
				p.x = face_.end.x + 4.0
				if p.x + size.x > screen.x - HEART_EDGE:
					p.x = face_.position.x - size.x - 4.0
				p.y = face_.get_center().y + HEART_RISE * 0.5
	p.x = clampf(p.x, HEART_EDGE, screen.x - size.x - HEART_EDGE)
	p.y = clampf(p.y, HEART_EDGE + HEART_RISE, screen.y - size.y - HEART_EDGE)
	floating.append({"label": h, "from": p, "age": 0.0})
	_rise_hearts(0.0)

# where her face is on your screen; nothing if it is behind you
func face_on_screen(who: String) -> Rect2:
	var skel: Skeleton3D = folk.figures[who].skel
	var at: Vector3 = head_of(who) + skel.global_basis.y.normalized() * 0.07
	if me.is_position_behind(at) or at.distance_to(me.global_position) < 0.15:
		return Rect2()
	var middle: Vector2 = me.unproject_position(at)
	var half: float = middle.distance_to(me.unproject_position(at + me.global_basis.y * 0.13))
	return Rect2(middle - Vector2(half, half), Vector2(half, half) * 2.0)

func _rise_hearts(dt: float) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var taken_: Array = NAMES.keys().map(face_on_screen).filter(func(r): return r.has_area())      # faces, then hearts placed
	for o: Dictionary in floating.duplicate():
		o.age += dt
		var h: Label = o.label
		var k: float = o.age / HEART_SECS
		if k >= 1.0:
			floating.erase(o)
			h.queue_free()
			continue
		var r := Rect2(o.from - Vector2(0, HEART_RISE * k), h.get_combined_minimum_size())
		# off a line: above it when it is low on the screen, under it when it is up top
		for again in 3:
			for l: Label in [say_label, you_label, room.speech]:
				var line_at := l.get_global_rect()
				if l.text != "" and l.is_visible_in_tree() and line_at.grow(4.0).intersects(r):
					r.position.y = line_at.position.y - r.size.y - 5.0 if line_at.get_center().y > screen.y * 0.5 else line_at.end.y + 5.0
		# and aside from faces and the other hearts: the nearest clear place, left or right, which it then keeps to
		var places := [r.position.x]
		for b: Rect2 in taken_:
			places.append_array([b.position.x - r.size.x - 3.0, b.end.x + 3.0])
		places.sort_custom(func(a, b): return absf(a - r.position.x) < absf(b - r.position.x))
		for x: float in places:
			var q := Rect2(Vector2(x, r.position.y), r.size)
			if x >= HEART_EDGE * 0.5 and q.end.x <= screen.x - HEART_EDGE * 0.5 and not taken_.any(func(b): return b.intersects(q)):
				r = q
				break
		o.from.x = r.position.x
		taken_.append(r)
		h.position = r.position
		h.modulate.a = 1.0 - k

# ---------------------------------------------------------------- words
func pick(list: Array, key: String):
	var seen: Array = used.get_or_add(key, [])
	if seen.size() >= list.size():
		seen.clear()
	var open := []
	for i in list.size():
		if not seen.has(i):
			open.append(i)
	var i: int = open[randi() % open.size()]
	seen.append(i)
	return list[i]

func pet(who: String) -> String:
	var names := []
	for rung in data.companions[who].petNames:
		if _level(who) >= int(rung.hearts):
			names = rung.names
	return names[randi() % names.size()] if names.size() else "dear"

func fill(who: String, text: String) -> String:
	var p := pet(who)
	var s := text.replace("{you}", p).replace("{pet}", p).replace("{other}", NAMES["juniper" if who == "elenwe" else "elenwe"]).replace("{said}", "that")
	return s.substr(0, 1).to_upper() + s.substr(1)

func said(who: String, kind: String):
	var list = data.say[who].get(kind)
	return pick(list, who + kind) if list is Array and list.size() else null

func wait(s: float) -> void:
	var left := s / quick
	hurry = false
	if leaving:
		await get_tree().process_frame
		return
	while left > 0.0 and not hurry and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time()

# she says a line: the words stay up while her mouth moves; E hurries it along
func line(who: String, text, hold := 0.0) -> void:
	if text == null:
		return
	if leaving:
		await get_tree().process_frame
		return
	var s := fill(who, str(text))
	say_label.text = "%s:  %s" % [NAMES[who], s]
	var f: Dictionary = folk.figures[who]
	var secs := hold if hold > 0.0 else 1.2 + s.length() * 0.045
	f.talk = minf(secs, s.length() * 0.05)
	await wait(secs)
	f.talk = 0.0
	say_label.text = ""

func you(text: String) -> void:
	if leaving:
		await get_tree().process_frame
		return
	you_label.text = "you:  " + text
	await wait(minf(2.4, 0.7 + text.length() * 0.03))
	you_label.text = ""

# ---------------------------------------------------------------- the menu
func choose(title: String, options: Array):
	if leaving:      # on your way out: the answer that ends things, or none
		await get_tree().process_frame
		for o in options:
			if str(o[1]) in ["bye", "stop"]:
				return o[1]
		return null
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	if title != "":
		var t := Label.new()
		t.text = title
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(390, 0)
		t.add_theme_font_size_override("font_size", 20)
		t.add_theme_color_override("font_color", Color(1.0, 0.82, 0.62))
		box.add_child(t)
	menu_items = []
	for i in options.size():
		var b := Button.new()
		b.text = "%d   %s" % [(i + 1) % 10, options[i][0]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func(): chosen.emit(options[i][1]))
		b.mouse_entered.connect(func(): _highlight(i))
		box.add_child(b)
		menu_items.append([b, options[i][1]])
	fit_menu()
	panel.visible = true
	menu_open = true
	_highlight(0)
	Slot.mouse(self, Input.MOUSE_MODE_VISIBLE)
	var v = await chosen
	panel.visible = false
	menu_open = false
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	return v

# the whole menu on screen: as tall as its rows, up to the screen's own height, scrolling past that
func fit_menu() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var tall := menu_items.size() > 9
	box.add_theme_constant_override("separation", 0 if tall else 4)
	var want: Vector2 = box.get_combined_minimum_size()
	scroll.custom_minimum_size = Vector2(minf(want.x + 12.0, screen.x * 0.6), minf(want.y, screen.y * 0.94 - 32.0))
	scroll.scroll_vertical = 0
	panel.reset_size()
	var size: Vector2 = panel.get_combined_minimum_size()
	panel.size = size
	panel.position = Vector2(minf(screen.x * 0.62, screen.x - size.x - 12.0), (screen.y - size.y) * 0.5)

func _highlight(i: int) -> void:
	menu_index = i
	for k in menu_items.size():
		menu_items[k][0].modulate = Color(1.0, 0.86, 0.6) if k == i else Color(0.85, 0.85, 0.88)
	if i < menu_items.size() and menu_items[i][0].is_inside_tree() and scroll.is_visible_in_tree():
		scroll.ensure_control_visible.call_deferred(menu_items[i][0])

# ---------------------------------------------------------------- the real-world safety message
# It is not part of the story, so it looks nothing like it: a plain black-on-white card over a darkened screen, which
# stays until you close it on purpose, and cannot be closed at all for the first few seconds.
func _safety_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	safety_ui = ColorRect.new()
	(safety_ui as ColorRect).color = Color(0, 0, 0, 0.94)
	safety_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safety_ui.visible = false
	layer.add_child(safety_ui)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safety_ui.add_child(middle)
	var card := PanelContainer.new()
	var white := StyleBoxFlat.new()
	white.bg_color = Color.WHITE
	white.set_corner_radius_all(8)
	white.set_content_margin_all(36)
	card.add_theme_stylebox_override("panel", white)
	middle.add_child(card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 22)
	card.add_child(rows)
	for part in [["title", 24], ["body", 28], ["note", 18]]:
		var l := Label.new()
		l.name = part[0]
		l.custom_minimum_size = Vector2(760, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", part[1])
		l.add_theme_color_override("font_color", Color.BLACK)
		rows.add_child(l)
	(rows.get_node("title") as Label).text = "Outside the story"
	safety_note = rows.get_node("note")
	safety_button = Button.new()
	safety_button.text = "Close"
	safety_button.custom_minimum_size = Vector2(200, 48)
	safety_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	safety_button.focus_mode = Control.FOCUS_NONE
	safety_button.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var fill_ := StyleBoxFlat.new()
		fill_.bg_color = Color(0.75, 0.75, 0.75) if state == "disabled" else Color.BLACK
		fill_.set_corner_radius_all(6)
		safety_button.add_theme_stylebox_override(state, fill_)
	for key_ in ["font_color", "font_hover_color", "font_pressed_color"]:
		safety_button.add_theme_color_override(key_, Color.WHITE)
	safety_button.add_theme_color_override("font_disabled_color", Color.BLACK)
	safety_button.pressed.connect(close_safety)
	rows.add_child(safety_button)

func safety_ready() -> bool:
	return Time.get_ticks_msec() - safety_since >= int(SAFETY_MIN * 1000.0)

func show_safety(text: String) -> void:
	hush()
	var was := busy
	busy = true
	(safety_ui.find_child("body", true, false) as Label).text = text
	safety_since = Time.get_ticks_msec()
	safety_open = true
	safety_ui.visible = true
	safety_button.disabled = true
	safety_note.text = "Please take a moment."
	Slot.mouse(self, Input.MOUSE_MODE_VISIBLE)
	await safety_closed
	safety_ui.visible = false
	busy = was
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)

# only the button, or Esc, and only once the message has been up a little while
func close_safety() -> void:
	if safety_open and safety_ready():
		safety_open = false
		safety_closed.emit()

# everything playful stops at once: words, glow, music, and (scripts/together_chatter.gd) the small talk
func hush() -> void:
	say_label.text = ""
	you_label.text = ""
	glow = 0.0
	glow_to = 0.0
	lids = 0.0
	lids_to = 0.0
	roll_to = 0.0
	music.stop()
	room.speech_t = 0.0
	for who in NAMES:
		var f: Dictionary = folk.figures[who]
		f.talk = 0.0
		for k in ["blush", "kiss", "wink", "pout", "wide", "shut"]:
			f.face_to[k] = 0.0

# ---------------------------------------------------------------- leaving a long moment
func leave_moment() -> void:
	if leaving or not busy or safety_open:
		return
	leaving = true
	hurry = true
	say_label.text = ""
	you_label.text = ""
	music.stop()
	if entry.visible:
		chosen.emit("")
	elif menu_open:
		var out = null
		for item in menu_items:
			if str(item[1]) in ["bye", "stop"]:
				out = item[1]
		chosen.emit(out)

func _watch_leave(dt: float) -> void:
	var held: bool = busy and not safety_open and Slot.down(self, KEY_ESCAPE)
	esc_held = esc_held + dt if held else 0.0
	if esc_held >= LEAVE_HOLD:
		esc_held = 0.0
		leave_moment()
	if leaving and not busy:
		left_early = true
		leaving = false
	leave_fade = move_toward(leave_fade, 0.75 if leaving else 0.0, dt * 3.0)
	if busy and not leaving and esc_held > 0.15:
		leave_hint.text = "Keep holding Esc to leave" + ".".repeat(1 + int(esc_held / LEAVE_HOLD * 4.0))
	else:
		leave_hint.text = ""
	if safety_open and safety_ready() and safety_button.disabled:
		safety_button.disabled = false
		safety_note.text = "Close this with the button, or Esc, when you are ready."

func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	var k: int = e.physical_keycode
	if safety_open:      # E, Enter and everything else are swallowed: it takes the button or Esc
		if k == KEY_ESCAPE:
			close_safety()
		get_viewport().set_input_as_handled()
		return
	if entry.visible:
		if k == KEY_ESCAPE:
			chosen.emit("")
			get_viewport().set_input_as_handled()
		return
	if menu_open:
		if k >= KEY_0 and k <= KEY_9:
			var i := (k - KEY_1) if k != KEY_0 else 9
			if i < menu_items.size():
				chosen.emit(menu_items[i][1])
		elif k == KEY_W or k == KEY_UP:
			_highlight((menu_index - 1 + menu_items.size()) % menu_items.size())
		elif k == KEY_S or k == KEY_DOWN:
			_highlight((menu_index + 1) % menu_items.size())
		elif k == KEY_E or k == KEY_ENTER:
			chosen.emit(menu_items[menu_index][1])
		elif k == KEY_ESCAPE:
			chosen.emit(null)
		get_viewport().set_input_as_handled()
	elif busy:
		if k == KEY_E or k == KEY_ENTER:
			hurry = true
		get_viewport().set_input_as_handled()
	elif in_bed and (k == KEY_E or k == KEY_ENTER):
		get_viewport().set_input_as_handled()
		bed_menu()

# ---------------------------------------------------------------- bodies
func head_of(who: String) -> Vector3:
	var skel: Skeleton3D = folk.figures[who].skel
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")).origin

func eyes_of(who: String) -> Vector3:
	var skel: Skeleton3D = folk.figures[who].skel
	return skel.global_transform * (skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")) * Vector3(0, 0.064, -0.06))

func mouth_of(who: String) -> Vector3:
	var skel: Skeleton3D = folk.figures[who].skel
	return skel.global_transform * (skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")) * Vector3(0, 0.002, -0.1))

func other(who: String) -> String:
	return "juniper" if who == "elenwe" else "elenwe"

# a clear patch of floor `dist` metres from you, on her side of you if there is room
func spot_near(who: String, dist: float) -> Vector2:
	var from: Vector3 = folk.position_of(who)
	var base: float = (Vector2(from.x, from.z) - me.pos).angle()
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var p: Vector2 = me.pos + Vector2.from_angle(base + turn) * dist
		if me.collide(p).distance_to(p) < 0.02 and folk.open_at(p) and not folk.taken(p, [who]):
			return p
	return me.collide(me.pos + Vector2.from_angle(base) * dist)

func yaw_to_you(p: Vector2) -> float:
	var to: Vector2 = me.pos - p
	return atan2(-to.x, -to.y)

# she gets up, walks round the furniture to you, and stands `dist` away
func come(who: String, dist: float) -> void:
	folk.scene_take(who)
	var f: Dictionary = folk.figures[who]
	var to := spot_near(who, dist)
	folk.scene_walk(who, to, me.pos)
	var left := 14.0
	while not f.path.is_empty() and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	f.at = to
	f.path = []
	folk.scene_pose(who, "stand", to, yaw_to_you(to), 0.4)
	cam = {"look": func(): return eyes_of(who), "k": 3.0}
	await wait(0.45)

func shoulders(who: String, back := 0.0, drop := 0.0) -> Callable:
	var state := {"left": null}
	return func(_t: float) -> Dictionary:
		var right: Vector3 = me.global_basis.x
		right.y = 0
		right = right.normalized()
		var fwd := Vector3.UP.cross(right)
		var c: Vector3 = me.global_position
		var a := c + right * 0.2 - fwd * back
		var b := c - right * 0.2 - fwd * back
		a.y = c.y - 0.2 - drop
		b.y = a.y
		var f: Dictionary = folk.figures[who]
		var left_of_her := Vector3(-cos(f.yaw), 0, sin(f.yaw))
		# which hand goes to which shoulder changes only when it is clearly the other way, or her arms swap each frame
		var across: float = (a - b).dot(left_of_her)
		if state.left == null or absf(across) > 0.12:
			state.left = across > 0.0
		var a_is_left: bool = state.left
		return {"L": a if a_is_left else b, "R": b if a_is_left else a, "pole": Vector3.DOWN}

# her hands to you but never past your eyes: `reach` metres in front of them and a little below. side -1 or 1 keeps
# both to that side of you, 0 spreads them
# `toward` (flat, from you): the way to the two of them when both hold you, so each keeps to her own half wherever your
# view turns; none, the way you look (FWI-232)
func front_hands(who: String, side: float, reach: float, toward := Vector2.ZERO) -> Callable:
	return func(_t: float) -> Dictionary:
		var ahead := Vector3(-sin(me.yaw), 0, -cos(me.yaw))
		if toward != Vector2.ZERO:
			ahead = Vector3(toward.x, 0, toward.y)
		var right := Vector3(-ahead.z, 0, ahead.x)
		var c: Vector3 = me.global_position + ahead * reach + Vector3.DOWN * (0.34 if who == "juniper" else 0.3)
		var half := 0.24 if side == 0.0 else 0.1
		var out := 0.36      # two of them: the inner hands a hand's breadth apart, never in each other's sleeves (FWI-232)
		var a := c + right * (side * out + half)
		var b := c + right * (side * out - half)
		# she faces you, so the one on your right is on her left
		return {"L": a, "R": b, "pole": Vector3.DOWN}

func face(who: String, key: String, v: float) -> void:
	folk.figures[who].face_to[key] = v

# ---------------------------------------------------------------- moments
func _begin() -> void:
	busy = true
	leaving = false
	left_early = false

# lying still: your head is on the pillow, and the view eases from wherever it is toward the foot of the bed, then
# is yours to turn
func bed_rest() -> void:
	cam = {"pos": func(): return bed_eye(), "look": func(): return bed_look(), "k": 2.0, "rest": true}

func _end() -> void:
	cam = {}
	glow_to = 0.0
	lids_to = 0.0
	roll_to = 0.0
	for who in NAMES:
		var f: Dictionary = folk.figures[who]
		f.hands = null
		f.tilt_to = 0.0
		f.nod_to = 0.0
		f.tip_to = 0.0
		f.rise_to = 0.0
		for k in ["kiss", "shut", "wink", "pout", "wide"]:
			f.face_to[k] = 0.0
	say_label.text = ""
	left_early = leaving
	leaving = false
	if not in_bed:
		dim_to = 0.0
	if in_bed:
		bed_rest()
	else:
		me.pos = me.collide(me.pos)
	busy = false

func talk_to(who: String) -> void:
	if busy or in_bed:
		return
	_begin()
	var f: Dictionary = folk.figures[who]
	if folk.away(who):
		folk.scene_take(who)
		folk.scene_pose(who, "stand", f.at, yaw_to_you(f.at), 0.4)
	cam = {"look": func(): return eyes_of(who), "k": 2.5}
	if not used.has(who + "greeted"):
		used[who + "greeted"] = true
		await line(who, said(who, "hello"))
	while true:
		cam = {"look": func(): return eyes_of(who), "k": 2.5}
		var staying: bool = follow.get(who, false)
		var c = await choose(NAMES[who], [["Talk a while", "chat"], ["Flirt with her", "flirt"], ["Hold her", "hug"], ["Kiss her", "kiss"],
			["Pat her head", "pat"], ["Dance with her", "dance"], ["Do something together…", "more"],
			["You can go back" if staying else "Stay close to me", "follow"], ["Say something…", "type"], ["That's all for now", "bye"]])
		if c == null or c == "bye":
			break
		match c:
			"chat":
				await chat(who)
			"flirt":
				await flirt(who)
			"hug":
				await hug(who)
			"kiss":
				await kiss(who)
			"pat":
				await pat(who)
			"dance":
				await dance(who)
			"more":
				await together_more(who)
			"follow":
				follow[who] = not staying
				await line(who, said(who, "followNo" if staying else "followYes"))
				if staying:
					folk.scene_release(who)
					break
				await come(who, 0.9)
			"type":
				await type_to(who)
		if in_bed:
			break
	# she goes back to her own corner unless you asked her to stay
	for n in NAMES:
		if folk.figures[n].mode.begins_with("scene") and not follow.get(n, false):
			folk.scene_release(n)
	_end()

# the second page of the menu: filled in by scripts/together_more.gd
func together_more(_who: String) -> void:
	await read_aloud()

func things() -> Array:
	return []

func take(_id: String) -> void:
	pass

func chat(who: String) -> void:
	var list: Array = data.say[who].chat
	var t: Dictionary = list[0] if not used.has(who + "day") else pick(list.slice(1), who + "chat")
	used[who + "day"] = true
	for a in t.a:
		await line(who, a)
	if t.has("ask"):
		var options := []
		for o in t.ask:
			options.append([o[0], o])
		var r = await choose("", options)
		if r != null:
			await you(r[0])
			await line(who, r[1])
			await fond(who, int(r[2]))
	else:
		await fond(who, 1)
	await load("res://scripts/quests.gd").chat(self, self, who, used.has(who + "chatted"))      # she may mention an errand, or tell you one is done (quests.gd)
	used[who + "chatted"] = true

func flirt(who: String) -> void:
	var f = said(who, "flirt")
	await you(f[0])
	face(who, "blush", 1.0)
	if randf() < 0.35:
		face(who, "wink", 1.0)
		get_tree().create_timer(0.7).timeout.connect(face.bind(who, "wink", 0.0))
	elif randf() < 0.3:
		face(who, "pout", 1.0)
		get_tree().create_timer(1.5).timeout.connect(face.bind(who, "pout", 0.0))
	await line(who, f[1])
	await fond(who, 2)

func hug(who: String) -> void:
	var side := -1.0 if who == "elenwe" else 1.0
	await come(who, 0.55)
	await line(who, said(who, "hugBefore"))
	var close: Vector2 = me.pos + (folk.figures[who].at - me.pos).normalized() * 0.31
	folk.scene_pose(who, "hold", close, yaw_to_you(close), 0.6)
	var f: Dictionary = folk.figures[who]
	f.hands = shoulders(who, 0.14, 0.1 if who == "juniper" else 0.0)
	face(who, "shut", 1.0)
	f.tilt_to = side * 0.2
	var low := 0.0 if who == "elenwe" else -0.1
	cam = {"look": func(): return eyes_of(who) + Vector3(0, low, 0), "k": 2.0}
	glow_to = 0.55
	lids_to = 0.3
	sound("heart")
	await wait(1.1)
	await line(who, said(who, "hug"))
	await fond(who, 3)
	sound("heart")
	await wait(1.8)
	glow_to = 0.0
	lids_to = 0.0
	face(who, "shut", 0.0)
	f.tilt_to = 0.0
	await _step_back(who)

func _step_back(who: String) -> void:
	var f: Dictionary = folk.figures[who]
	var s: Vector2 = me.collide(me.pos + (f.at - me.pos).normalized() * 0.65)
	if not folk.open_at(s):
		s = spot_near(who, 0.65)
	f.hands = null
	folk.scene_pose(who, "stand", s, yaw_to_you(s), 0.55)
	await wait(0.6)

func kiss(who: String) -> void:
	var first: bool = memory[who].kisses == 0
	var tall := who == "elenwe"
	await come(who, 0.56)
	await wait(0.2)
	await line(who, said(who, "kissFirst" if first else "kissBefore"))
	var f: Dictionary = folk.figures[who]
	var close: Vector2 = me.pos + (f.at - me.pos).normalized() * 0.44
	folk.scene_pose(who, "hold", close, yaw_to_you(close), 0.6)
	f.hands = shoulders(who)
	face(who, "blush", 1.0)
	await wait(0.7)
	f.tilt_to = 0.15 if tall else -0.17
	f.tip_to = 0.0 if tall else 0.07
	f.nod_to = -0.12 if tall else 0.14
	cam = {"pos": func():
			var m := mouth_of(who)
			var d: Vector3 = me.global_position - m
			d.y = 0
			d = d.normalized()
			return m + d * 0.2 + Vector3.UP * 0.055,
		"look": func(): return mouth_of(who).lerp(eyes_of(who), 0.65), "k": 1.5}
	await wait(0.85)
	face(who, "shut", 1.0)
	face(who, "kiss", 0.8)
	lids_to = KISS_LIDS
	glow_to = 0.8
	roll_to = -f.tilt_to * 0.5
	await wait(1.15)
	sound("kiss")
	sound("heart")
	memory[who].kisses += 1
	await fond(who, 8 if first else 4)
	await wait(1.9)
	lids_to = 0.0
	glow_to = 0.25
	roll_to = 0.0
	face(who, "kiss", 0.0)
	var away: Vector2 = f.at + (me.pos - f.at).normalized() * 0.55
	cam = {"pos": func(): return Vector3(away.x, 1.62, away.y), "look": func(): return eyes_of(who), "k": 1.8}
	await wait(0.7)
	face(who, "shut", 0.0)
	f.tilt_to = 0.0
	f.tip_to = 0.0
	f.nod_to = 0.0
	await wait(0.5)
	await line(who, said(who, "kissFirstAfter" if first else "kissAfter"))
	glow_to = 0.0
	cam = {"look": func(): return eyes_of(who), "k": 3.0}
	await _step_back(who)
	var o := other(who)
	if randf() < 0.6:
		await line(o, said(o, "kissAside"))

func pat(who: String) -> void:
	await come(who, 0.6)
	cam = {"look": func(): return eyes_of(who) + Vector3(0, 0.05, 0), "k": 3.0}
	await wait(0.4)
	var f: Dictionary = folk.figures[who]
	f.nod_to = -0.22
	face(who, "shut", 1.0)
	face(who, "blush", 0.6)
	for i in 3:
		f.tip_to = -0.012
		sound("cloth")
		await wait(0.45)
		f.tip_to = 0.0
		await wait(0.4)
	await line(who, said(who, "pat"))
	await fond(who, 2)
	f.nod_to = 0.0
	face(who, "shut", 0.0)

func dance(who: String) -> void:
	await come(who, 0.58)
	await line(who, said(who, "danceBefore"))
	var f: Dictionary = folk.figures[who]
	var home_pos: Vector2 = me.pos
	var centre := Vector2(room.data.centre[0], room.data.centre[2])
	# the openest floor there is, wherever the cushions, the ladder and the table stand
	var spot: Vector2 = centre
	var most := -1.0
	for x in range(-8, 9):
		for y in range(-8, 9):
			var p: Vector2 = centre + Vector2(x, y) * 0.1
			var room_: float = minf(folk.clearance(p), DANCE_R + 0.45) - p.distance_to(centre) * 0.02
			if room_ > most:
				most = room_
				spot = p
	dim_to = 1.0
	await wait(0.75)
	# turn on open floor, by the middle of the room
	var turn := 0.0
	folk.scene_pose(who, "hold", spot + Vector2(-DANCE_R, 0), atan2(-1.0, 0.0), 0.2)
	me.pos = spot + Vector2(DANCE_R, 0)
	me.yaw = atan2(1.0, 0.0)
	f.hands = front_hands(who, 0.0, 0.42)
	var state := {"th": 0.0}
	cam = {"pos": func(): return Vector3(spot.x + cos(state.th) * DANCE_R, 1.62 + sin(state.th * 8.0) * 0.012, spot.y + sin(state.th) * DANCE_R),
		"look": func(): return eyes_of(who), "k": 7.0}
	dim_to = 0.0
	face(who, "blush", 0.6)
	music.stream = load("res://audio/music_box_lullaby.ogg")
	music.play()
	var secs := 14.0
	var spoke := 0
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		var dt := get_process_delta_time() * quick
		t += dt
		state.th += dt * 0.75
		var across: Vector2 = spot - Vector2.from_angle(state.th) * DANCE_R
		me.pos = spot + Vector2.from_angle(state.th) * DANCE_R
		folk.scene_pose(who, "hold", across, yaw_to_you(across), 0.0)
		if (spoke == 0 and t > secs * 0.25) or (spoke == 1 and t > secs * 0.6):
			spoke += 1
			var s = said(who, "dance")
			say_label.text = "%s:  %s" % [NAMES[who], fill(who, s)]
			f.talk = 2.5
			if spoke == 2:      # the other one is watching
				var o := other(who)
				say_label.text = "%s:  %s" % [NAMES[o], fill(o, str(said(o, "danceWatch")))]
				folk.figures[o].talk = 2.5
		if leaving or hurry and t > 3.0:
			break
	say_label.text = ""
	# to finish, she lets go and spins once under the last bar
	f.hands = null
	if not leaving:
		var from: float = f.yaw
		var at: Vector2 = f.at
		var round_ := 0.0
		sound("cloth")
		while round_ < 1.0 and not leaving:
			await get_tree().process_frame
			round_ = minf(1.0, round_ + get_process_delta_time() * quick / 1.4)
			folk.scene_pose(who, "hold", at, from + TAU * smoothstep(0.0, 1.0, round_), 0.0)
		spins += 1
	music.stop()
	cam = {"look": func(): return eyes_of(who), "k": 3.0}
	await fond(who, 4)
	await line(who, said(who, "danceAfter"))
	me.pos = me.collide(me.pos)
	await _step_back(who)

func type_to(who: String) -> void:
	for round_ in 40:
		entry.text = ""
		entry.placeholder_text = "Say something to %s (empty line or Esc to stop)" % NAMES[who]
		entry.visible = true
		Slot.mouse(self, Input.MOUSE_MODE_VISIBLE)
		entry.grab_focus()
		var t = await chosen
		entry.visible = false
		Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
		if t == null or str(t) == "":
			return
		await you(str(t))
		var reply := await answer(who, str(t))
		if reply != "":
			await line(who, reply)

func answer(who: String, text: String) -> String:
	for w in WORDS:
		var re := RegEx.create_from_string("(?i)" + w[0])
		if re.search(text) != null:
			if w[2] > 0:
				await fond(who, w[2])
			var list: Array = w[1][who]
			if str(w[0]).contains("beautiful"):
				list = list + data.complimented[who]
			return pick(list, who + w[0])
	return pick(ANY[who], who + "any")

func read_aloud() -> void:
	var who := "elenwe"
	if not in_bed:
		await come(who, 0.85)
		await line(who, pick(data.read.open, "rdo"))
	else:
		await line(who, pick(data.read.bed, "rdb"))
	var more := true
	while more:
		more = false
		var tale: Array = pick(data.tales, "tale")
		await line(who, str(pick(data.read.title, "rdt")).replace("{t}", tale[0]))
		glow_to = 0.3
		for i in tale[1].size():
			lids_to = minf(0.3, 0.08 + i * 0.055)
			await line(who, tale[1][i], 1.1 + tale[1][i].length() * 0.03)
			await wait(0.35)
		await line(who, pick(data.read.ask, "rda"), 0.8)
		var c = await choose("", [["Still here", "a"], ["Barely", "b"], ["Read me another", "m"], ["(say nothing; you are nearly asleep)", "z"]])
		if c == "m":
			await you("One more?")
			await fond(who, 1)
			more = true
		elif c == "a":
			await line(who, pick(data.read.here, "rdh"))
			await fond(who, 3)
		elif c == "b":
			await line(who, pick(data.read.barely, "rdy"))
			await fond(who, 3)
		elif c == "z":
			lids_to = 0.7
			await line(who, pick(data.read.asleep, "rdz"))
			await fond(who, 3)
			if in_bed:
				await sleep()
	lids_to = 0.0
	glow_to = 0.0

# ---------------------------------------------------------------- the bed
func _bed_things() -> void:
	linen = load("res://model/BedLinen.glb").instantiate()
	linen.visible = false
	room.add_child(linen)
	for c in room.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if linen.is_ancestor_of(mi) or not mi.is_inside_tree():
			continue
		var at: Vector3 = mi.global_transform * mi.get_aabb().get_center()
		for h in data.bed.hide:
			if h[0] < -1.4 and absf(h[2] - 1.2) < 1.2 and h[1] < 1.6 and at.distance_squared_to(Vector3(h[0], h[1], h[2])) < 0.0001:
				covers.append(mi)
				break

func bed_eye() -> Vector3:
	return Vector3(data.bed.eye[0], data.bed.eye[1], data.bed.eye[2])

func bed_look() -> Vector3:
	return bed_eye() + Vector3(data.bed.look[0], data.bed.look[1], data.bed.look[2])

func _curtain(to: float) -> void:
	dim_to = to
	await wait(0.75)

func get_into_bed() -> void:
	if busy or in_bed:
		return
	_begin()
	await _curtain(1.0)
	in_bed = true
	back_at = me.pos
	back_yaw = me.yaw
	linen.visible = true
	for c in covers:
		c.visible = false
	for who in NAMES:
		follow[who] = false
		folk.scene_take(who)
		folk.scene_lie(who, data.poses[who].lie)
		folk.figures[who].hands = caress(who)
	cam = {"pos": func(): return bed_eye(), "look": func(): return bed_look(), "k": 60.0}
	me.yaw = data.bed.yaw
	await wait(0.3)
	await _curtain(0.0)
	bed_rest()
	bed_say = 5.0
	bed_kiss = randf_range(120.0, 300.0)
	busy = false

func get_up() -> void:
	busy = true
	await _curtain(1.0)
	lights_back()
	in_bed = false
	linen.visible = false
	for c in covers:
		c.visible = true
	for who in NAMES:
		folk.figures[who].hands = null
		folk.scene_home(who)
	me.pos = back_at
	me.yaw = back_yaw
	me.pitch = 0.0
	cam = {}
	dim_to = 0.0
	_end()

# the height of the quilt over you
func quilt_y(x: float, z: float) -> float:
	var q: Dictionary = data.bed.quilt
	var i := clampi(roundi((x - q.x0) / q.step), 0, int(q.nx) - 1)
	var j := clampi(roundi((z - q.z0) / q.step), 0, int(q.nz) - 1)
	var y: float = q.y[j * int(q.nx) + i]
	return 0.86 if y < 0.0 else y

# her hand over the quilt: up and down your chest, slow circles on your tummy, or resting over your heart
func caress(who: String) -> Callable:
	var side := 1.0 if who == "elenwe" else -1.0
	var phase := 0.0 if who == "elenwe" else 2.1
	return func(t: float) -> Dictionary:
		var f: Dictionary = folk.figures[who]
		var mode: String = "low" if f.rise_to > 0.0 else f.get("caress", "chest")
		var u := 0.5 + 0.3 * sin(t * 0.43 + phase) + 0.15 * sin(t * 0.79 + phase * 2.3)
		var x := lerpf(-2.4, -1.96, clampf(u, 0.0, 1.0))
		var z := 1.2 + side * (0.13 + 0.02 * sin(t * 0.31 + phase * 1.7))
		if mode == "tummy":
			x = -1.98 + side * 0.07 + 0.055 * cos(t * 1.1 + phase)
			z = 1.2 + side * (0.15 + 0.05 * sin(t * 1.1 + phase))
		elif mode == "low":      # leaning up to kiss you, her arm is down out of the way of both your faces
			x = -1.86
			z = 1.2 + side * 0.17
		elif mode == "rest":
			x = -2.27 + side * 0.07
			z = 1.2 + side * 0.12
		var key := "R" if who == "elenwe" else "L"      # the arm on top of her as she lies
		# the arm she lies on stays under the quilt
		return {key: Vector3(x, quilt_y(x, z) + 0.025, z), ("L" if key == "R" else "R"): Vector3(-2.0, 0.72, 1.2 + side * 0.24), "pole": Vector3(1.0, 0.22, 0.0), "flat": Vector3(-0.45, 0.0, -side).normalized()}

func bed_menu() -> void:
	if busy or not in_bed:
		return
	_begin()
	say_label.text = ""
	var c = await choose("", [["Kiss Elenwë", "ke"], ["Kiss Juniper", "kj"], ["Ask them to stroke your chest", "chest"], ["Ask for slow circles on your tummy", "tummy"],
		["Ask them just to hold you", "rest"], ["Ask to be tucked in", "tuck"], ["Ask Elenwë to read to you", "read"], ["Whisper something…", "type"], ["Sleep until morning", "sleep"], ["Get up", "up"]])
	match c:
		"ke":
			await bed_kiss_from("elenwe", false)
		"kj":
			await bed_kiss_from("juniper", false)
		"tuck":
			await tuck_in()
		"read":
			await read_aloud()
		"sleep":
			await sleep()
		"up":
			await get_up()
			return
		"type":
			var w = await choose("Whisper to", [["Elenwë", "elenwe"], ["Juniper", "juniper"]])
			if w != null:
				await type_to(w)
		"chest", "tummy", "rest":
			for who in NAMES:
				folk.figures[who].caress = c
			var g: String = ["elenwe", "juniper"][randi() % 2]
			await line(g, said(g, c))
	bed_rest()
	lids_to = 0.0
	glow_to = 0.0
	roll_to = 0.0
	busy = false

func bed_kiss_from(who: String, hers: bool) -> void:
	var f: Dictionary = folk.figures[who]
	f.rise_to = 1.0
	face(who, "blush", 0.8)
	if not hers:
		await line(who, pick(["Mm? Oh...", "Come here, then.", "Yes."], "bk"), 1.0)
	cam = {"pos": func():
			var m := mouth_of(who)
			return m + (bed_eye() - m).normalized() * 0.22,
		"look": func(): return mouth_of(who).lerp(eyes_of(who), 0.65), "k": 1.3}
	roll_to = (-1.0 if who == "elenwe" else 1.0) * 1.05
	await wait(1.5)
	face(who, "shut", 1.0)
	face(who, "kiss", 0.8)
	lids_to = KISS_LIDS
	glow_to = 0.7
	await wait(0.95)
	sound("kiss")
	memory[who].kisses += 1
	await fond(who, 3)
	await wait(1.5)
	lids_to = 0.0
	glow_to = 0.0
	roll_to = 0.0
	face(who, "kiss", 0.0)
	f.rise_to = 0.0
	cam = {"pos": func(): return bed_eye(), "look": func(): return eyes_of(who), "k": 1.6}
	await wait(0.6)
	face(who, "shut", 0.0)
	await line(who, said(who, "bedKiss"))
	bed_rest()
	await wait(1.1)

# lamps and candles out, with a rustle; what was lit is remembered until you sleep or get up
func lights_out() -> void:
	var candles: Array = room.player.hands.fire.candles
	if lights_before.is_empty():
		lights_before = {"lamps": room.parts.lamps.on, "candles": candles.map(func(c): return c.target)}
	if room.parts.lamps.on:
		room.flip("lamps")
	for c in candles:
		c.target = 0.0
	sound("cloth")

func lights_back() -> void:
	if lights_before.is_empty():
		return
	var candles: Array = room.player.hands.fire.candles
	if room.parts.lamps.on != lights_before.lamps:
		room.flip("lamps")
	for i in candles.size():
		candles[i].target = lights_before.candles[i]
	lights_before = {}

func tuck_in() -> void:
	lights_out()
	dim_to = 0.45
	await tuck_extra("lamps")
	await line("elenwe", data.say.elenwe.tuck[0])
	sound("cloth")
	await line("juniper", data.say.juniper.tuck[0])
	await tuck_extra("tucked")
	music.stream = load("res://audio/music_box_lullaby.ogg")
	music.play()
	await wait(1.5)
	await line("juniper", "♪ mm-hm, mm-hmm, mm…", 4.0)
	lids_to = 0.35
	await line("elenwe", "♪ mm… hm-hmm…", 4.0)
	lids_to = 0.6
	await wait(2.0)
	await tuck_extra("lullaby")
	var c = await choose("", [["Sleep until morning", 1], ["Stay awake a little longer", 0]])
	music.stop()
	if c == 1:
		await sleep()
	else:
		lids_to = 0.0
		dim_to = 0.0

# more to say while tucking in and at lights out: filled in by scripts/together_chatter.gd
func tuck_extra(_stage: String) -> void:
	pass

func sleep() -> void:
	await tuck_extra("goodnight")
	dim_to = 1.0
	lids_to = 1.0
	await wait(3.2)
	lights_out()
	lights_before = {}      # by morning they stay out
	music.stop()
	memory.nights += 1
	await wait(2.6)
	dim_to = 0.0
	lids_to = 0.5
	await wait(1.2)
	lids_to = 0.0
	await line("juniper", said("juniper", "morning"))
	await line("elenwe", said("elenwe", "morning"))
	await fond("elenwe", 2)
	await fond("juniper", 2)

# something soft in the dark, now and then
func bed_murmur() -> void:
	var g: String = ["elenwe", "juniper"][randi() % 2]
	var s = said(g, "whisper")
	say_label.text = "%s:  %s" % [NAMES[g], fill(g, s)]
	folk.figures[g].talk = 2.5
	get_tree().create_timer(5.0).timeout.connect(func():
		if not busy:
			say_label.text = "")

# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	_rise_hearts(dt)
	var k := dt * quick
	lids = lerpf(lids, lids_to, 1.0 - exp(-2.4 * k))
	glow = lerpf(glow, glow_to, 1.0 - exp(-2.2 * k))
	dim = move_toward(dim, dim_to, k * 1.6)
	roll = lerpf(roll, roll_to, 1.0 - exp(-2.0 * k))
	var size: Vector2 = get_viewport().get_visible_rect().size
	lid_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	lid_top.size = Vector2(size.x, lids * 0.54 * size.y)
	lid_bottom.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	lid_bottom.size = Vector2(size.x, lids * 0.54 * size.y)
	lid_bottom.position = Vector2(0, size.y - lid_bottom.size.y)
	tint.color.a = glow * 0.16
	_watch_leave(dt)
	dusk.color.a = maxf(dim, leave_fade)
	# once the view has come to rest in bed, let go of it, so it stays wherever you then turn it
	if in_bed and cam.get("rest", false) and cam.has("look"):
		var to: Vector3 = cam.look.call() - me.position
		if (-me.global_basis.z).angle_to(to) < 0.03:
			cam.erase("look")
	if busy:
		return
	if in_bed:
		bed_say -= k
		bed_kiss -= k
		if bed_kiss < 0.0:
			# now and then, rarely, one of them leans up and kisses you
			bed_kiss = randf_range(240.0, 540.0)
			busy = true
			await bed_kiss_from(["elenwe", "juniper"][randi() % 2], true)
			busy = false
		elif bed_say < 0.0:
			bed_say = randf_range(14.0, 24.0)
			bed_murmur()
	else:
		# keeping near you, when asked to
		for who in NAMES:
			if follow.get(who, false) and folk.figures[who].path.is_empty():
				var p: Vector3 = folk.position_of(who)
				if Vector2(p.x, p.z).distance_to(me.pos) > 1.55:
					folk.scene_take(who)
					folk.scene_walk(who, spot_near(who, 0.95), me.pos)
