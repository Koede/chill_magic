extends CanvasLayer
## The settings, over any room: an open book (design bible section 9) whose chapters are Sound, Picture, Comfort and Keys.
## The left page holds the settings, the right one says what the one you are on does; in Keys, the left page is where the
## keys are moved and the right one the controller's buttons. Walking past a chapter's last line turns to the next.
## Esc or the pad's Start opens it; Esc, B or Start closes it. Mouse, keys and controller all work it.
## While it is up the room is not paused (you can hear what the sliders do), but it hears no keys (Slot.hold).

const KEYS := [
	["Walk", "W A S D or arrows, Shift to hurry", "Left stick, LT or L3 to hurry"],
	["Look", "Mouse", "Right stick"],
	["Use, talk, sit, choose (hold on the pipe)", "E", "A"],
	["Close, back one step (at the pipe too)", "Esc", "B"],
	["Look about at the pipe", "Hold the right mouse button", "Right stick"],
	["Cast a spell: hold, then draw its sigil", "Hold Q, drag the mouse or a finger", ""],
	["Ask her over / pop a smoke shape", "F", "X"],
	["Call them for a run-up hug", "G", "Y"],
	["The hour: night, dawn, golden", "T", ""],
	["The rain: drizzle, steady, storm", "R", ""],
	["Hold the clock or let it run", "H", ""],
	["The season: spring, summer, autumn, winter", "Y", ""],
	["Move in a menu", "W S or arrows", "Stick or D-pad"],
	["Numbered choices", "1 to 9", "D-pad, then A"],
	["Stand up early in the bath", "Q", "LB"],
	["Leave the bath", "Backspace", "Back / View"],
	["Settings", "Esc", "Start"],
	["Full screen", "F11", ""],
	["Sound off and on", "M", ""],
	["The castle map (only what you have seen); A and D change floor", "N", ""],
	["Your journal (in the castle's rooms)", "J", ""],
	["Camera out and away (photo mode)", "P", "Right stick click"],
	["In photo mode: take it", "E, Space or a click", "A"],
	["In photo mode: zoom, tilt", "Wheel or Z X; , and .", "RB, LB"],
	["In photo mode: look, soft focus, stand in", "Tab; V; F", "Back, X"],
	["Look through the album (at the desk)", "E", "A"],
]
const SLIDERS := {"master": ["Volume", 0.0, 1.0], "music": ["Music", 0.0, 1.0], "ambience": ["Rain and rooms", 0.0, 1.0], "effects": ["Little sounds", 0.0, 1.0],
	"look": ["Look speed", 0.2, 2.5], "fov": ["Field of view", 50.0, 95.0], "text": ["Subtitle size", 0.8, 1.6]}
const SWITCHES := {"mute": "Sound off", "captions": "Say sounds in words", "invert": "Look up and down reversed", "cozy_mode": "Cozy mode", "sway": "Head moves as you walk", "flashes": "Lightning flashes",
	"hurry_toggle": "Press once to hurry", "rumble": "Controller shakes", "limit_sides": "Wide screens: no stretched sides", "fullscreen": "Full screen", "vsync": "No tearing (V-Sync)"}
const CHOICES := {"quality": "Picture quality", "upscale": "Drawn size", "frames": "Most frames a second", "season": "Season"}
const CHAPTERS := [
	["Sound", ["master", "music", "ambience", "effects", "mute", "captions"]],
	["Picture", ["quality", "upscale", "frames", "vsync", "fullscreen", "limit_sides", "season"]],
	["Comfort", ["look", "invert", "fov", "text", "sway", "flashes", "hurry_toggle", "rumble", "cozy_mode"]],
	["Keys", []],
]
const ABOUT := {
	"master": "How loud everything is.", "music": "The music box, the gramophone and the evening music.", "ambience": "The rain, the sea, the fires and each room's own air.",
	"effects": "Doors, pages, cups, footsteps.", "mute": "Silence, until you turn it back. M does this anywhere.",
	"captions": "Thunder, a knock, a cat, a door: written small in the corner, with the side it came from.",
	"quality": "", "upscale": "Draws the room smaller and brings it back to full size with FSR 2. Each step is a good deal faster and a little softer. By itself, only a large window at High or Ultra is drawn smaller.",
	"frames": "A limit keeps the computer cool and quiet. 0 is no limit.", "vsync": "Each picture waits for the screen. Turn it off if the mouse feels late.",
	"fullscreen": "F11 does this anywhere.", "limit_sides": "On a very wide screen the edges of the view would bend. This keeps them straight by seeing a little less to the sides.",
	"season": "The castle keeps the calendar's season, or one you like best.",
	"look": "How far your head turns for a movement of the mouse or the stick.", "invert": "Mouse up looks down.", "fov": "How wide you see. Wider can help if walking makes you queasy.",
	"text": "How large words are written.", "sway": "Your eye dips as each foot lands and drifts as you breathe. Off, you glide.",
	"flashes": "Off, lightning is one slow, dim glow and never flickers.", "hurry_toggle": "Press hurry once to go faster until you stop, in place of holding it.",
	"rumble": "Doors and thunder are felt in the controller.", "cozy_mode": "No key prompts, no hints at secrets, and nothing is timed.",
	"keys": "Choose a line, then press the key you would rather use. If that key already does something, the two change places. The arrows, Enter and Esc always work.",
}
const LOOKS := ["Low: for old or built-in graphics. Drawn at three quarters, with plain light.", "Medium: smooth edges and glow.",
	"High: light that bounces between near things, reflections, shaded corners and sunlight in the air.",
	"Ultra: every ray of light is followed as it is in life (path tracing), on cards that can. On others, High at its finest."]
## keys that may be moved, by what they do. (What each room listens for stays the same: Settings._translate)
const MOVABLE := [[KEY_W, "Walk forward"], [KEY_S, "Walk back"], [KEY_A, "Step left"], [KEY_D, "Step right"], [KEY_SHIFT, "Hurry"], [KEY_E, "Use, talk, sit, choose"],
	[KEY_F, "Ask her over, shape smoke"], [KEY_G, "Call them for a hug"], [KEY_Q, "Cast a spell, stand up"], [KEY_T, "The hour"], [KEY_R, "The rain"], [KEY_H, "Hold the clock"],
	[KEY_Y, "The season"], [KEY_N, "The castle map"], [KEY_J, "Your journal"], [KEY_P, "Photo mode"], [KEY_M, "Sound off and on"]]
const INK := Color(0.2, 0.13, 0.09)
const FAINT := Color(0.42, 0.31, 0.22)
const WINE := Color(0.46, 0.11, 0.13)
const PAPER := Color(0.91, 0.85, 0.73)

var open := false
var rows := {}            # key -> the control that shows it
var order := []           # controls in the order the keys walk them
var where := {}           # control -> its chapter
var dim := ColorRect.new()
var pages := []           # the left pages, one a chapter
var ribbons := []
var chapter := 0
var note := Label.new()
var pad_page: Control     # the controller's buttons, on the right page of Keys
var asking := 0           # the key being moved, while its new one is waited for
var key_buttons := {}
var stick_was := {}
var mouse_was := Input.MOUSE_MODE_CAPTURED      # a menu of the room's own may want the pointer free

func _ready() -> void:
	layer = 20
	dim.color = Color(0.02, 0.015, 0.03, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(centre)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 0)
	centre.add_child(all)
	var marks := HBoxContainer.new()      # the chapters' ribbons, out of the top of the book
	marks.add_theme_constant_override("separation", 10)
	all.add_child(marks)
	marks.add_child(_gap(34))
	for c in CHAPTERS.size():
		var r := Button.new()
		r.text = CHAPTERS[c][0]
		r.focus_mode = Control.FOCUS_NONE
		r.custom_minimum_size = Vector2(118, 34)
		r.pressed.connect(func(): _go(order.filter(func(x): return where.get(x, -1) == c)[0]))
		ribbons.append(r)
		marks.add_child(r)
	var cover := PanelContainer.new()
	cover.add_theme_stylebox_override("panel", _sheet(Color(0.2, 0.07, 0.07), 10, 9))
	all.add_child(cover)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 3)
	cover.add_child(spread)
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", _sheet(PAPER, 5, 22))
	left.custom_minimum_size = Vector2(590, 520)
	spread.add_child(left)
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", _sheet(PAPER.darkened(0.03), 5, 24))
	right.custom_minimum_size = Vector2(400, 520)
	spread.add_child(right)
	for c in CHAPTERS.size():
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 6)
		page.add_child(_text(CHAPTERS[c][0], 27, WINE))
		left.add_child(page)
		pages.append(page)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 7)
		page.add_child(grid)
		for k in CHAPTERS[c][1]:
			if SLIDERS.has(k):
				_slider(grid, k, c)
			elif SWITCHES.has(k):
				_switch(grid, k, c)
			else:
				_choice(grid, k, c)
	_keys_page(pages[3].get_child(1))
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	right.add_child(side)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(350, 0)
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", INK)
	side.add_child(note)
	pad_page = _pad_page()
	side.add_child(pad_page)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(fill)
	for b in [["resume", "Back to the room", close], ["quit", "Leave the game", _leave]]:
		var button := _button_of(b[1])
		button.pressed.connect(b[2])
		side.add_child(button)
		rows[b[0]] = button
		order.append(button)
		button.focus_entered.connect(_says.bind(b[0]))
	turn(0)
	Settings.apply_quality(get_node("../.."))

func _sheet(colour: Color, round: int, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_corner_radius_all(round)
	s.set_content_margin_all(margin)
	s.border_color = colour.darkened(0.18)
	s.set_border_width_all(1)
	return s

func _gap(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c

## ink on paper, underlined in wine where you are
func _inked(c: Control) -> void:
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(n, INK if n == "font_color" else WINE)
	c.add_theme_font_size_override("font_size", 17)
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0, 0, 0, 0.05)
	plain.set_corner_radius_all(4)
	plain.content_margin_left = 10
	plain.content_margin_right = 10
	plain.content_margin_top = 2
	plain.content_margin_bottom = 2
	var on := plain.duplicate()
	on.bg_color = Color(WINE, 0.13)
	on.border_color = WINE
	on.border_width_bottom = 2
	for n in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
		c.add_theme_stylebox_override(n, plain if n in ["normal", "disabled"] else on)
	c.add_theme_stylebox_override("focus", on)

func _button_of(t: String) -> Button:
	var b := Button.new()
	b.text = t
	_inked(b)
	return b

## open the book at a chapter
func turn(to: int) -> void:
	chapter = posmod(to, CHAPTERS.size())
	asking = 0
	for c in pages.size():
		pages[c].visible = c == chapter
		var s := _sheet(WINE if c == chapter else Color(0.33, 0.12, 0.12), 6, 4)
		s.corner_radius_bottom_left = 0
		s.corner_radius_bottom_right = 0
		for n in ["normal", "hover", "pressed"]:
			ribbons[c].add_theme_stylebox_override(n, s)
		ribbons[c].add_theme_color_override("font_color", PAPER if c == chapter else PAPER.darkened(0.3))
		ribbons[c].add_theme_font_size_override("font_size", 17)
	pad_page.visible = chapter == 3
	_says("keys" if chapter == 3 else CHAPTERS[chapter][1][0])
	_show_keys()

func _says(key: String) -> void:
	if key == "quality":
		note.text = LOOKS[clampi(Settings.values.quality, 0, 3)]
		if Settings.values.quality == 3 and Settings.look_after != null:
			note.text += "\n\n" + ("This card can." if Settings.look_after.traces() else "This card cannot, so this is High at its finest.")
	else:
		note.text = ABOUT.get(key, "")

func _slider(grid: GridContainer, k: String, c: int) -> void:
	var s: Array = SLIDERS[k]
	var bar := HSlider.new()
	bar.min_value = s[1]
	bar.max_value = s[2]
	bar.step = 1.0 if k == "fov" else 0.1
	bar.custom_minimum_size = Vector2(230, 24)
	bar.value = Settings.values[k]
	var groove := _sheet(INK.lightened(0.35), 2, 0)
	groove.content_margin_top = 2
	groove.content_margin_bottom = 2
	bar.add_theme_stylebox_override("slider", groove)
	var filled := groove.duplicate()
	filled.bg_color = WINE
	bar.add_theme_stylebox_override("grabber_area", filled)
	bar.add_theme_stylebox_override("grabber_area_highlight", filled)
	var amount := _text(_percent(bar.value, k), 15, FAINT)
	bar.value_changed.connect(func(v):
		Settings.put(k, v)
		amount.text = _percent(v, k))
	_row(grid, k, s[0], bar, c, amount)

# a tick box that also says On or Off, since an empty box is hard to see
func _switch(grid: GridContainer, k: String, c: int) -> void:
	var box := CheckBox.new()
	_inked(box)
	box.button_pressed = Settings.values[k]
	box.text = "On" if box.button_pressed else "Off"
	box.toggled.connect(func(on):
		box.text = "On" if on else "Off"
		Settings.put(k, on))
	_row(grid, k, SWITCHES[k], box, c)

func _choice(grid: GridContainer, k: String, c: int) -> void:
	var b := OptionButton.new()
	_inked(b)
	for w in {"quality": Settings.QUALITY, "upscale": Settings.UPSCALE, "season": Settings.SEASON, "frames": Settings.FRAMES.map(func(f): return "As many as it can" if f == 0 else str(f))}[k]:
		b.add_item(w)
	b.selected = maxi(0, Settings.FRAMES.find(int(Settings.values.frames)) if k == "frames" else mini(int(Settings.values[k]), b.item_count - 1))
	b.item_selected.connect(func(i): _option(b, i))
	_row(grid, k, CHOICES[k], b, c)

func _row(grid: GridContainer, key: String, title: String, c: Control, page: int, beside: Control = null) -> void:
	grid.add_child(_text(title, 17, INK))
	grid.add_child(c)
	grid.add_child(beside if beside != null else Control.new())
	rows[key] = c
	order.append(c)
	where[c] = page
	c.focus_entered.connect(_says.bind(key))
	c.mouse_entered.connect(_says.bind(key))

# ---------------------------------------------------------------- moving the keys
func _keys_page(grid: GridContainer) -> void:
	grid.columns = 4
	grid.add_theme_constant_override("v_separation", 5)
	for k in MOVABLE:
		grid.add_child(_text(k[1], 15, INK))
		var b := _button_of("")
		b.custom_minimum_size = Vector2(88, 0)
		b.pressed.connect(_ask.bind(k[0]))
		grid.add_child(b)
		key_buttons[k[0]] = b
		order.append(b)
		where[b] = 3
	var back := _button_of("As they were")
	back.pressed.connect(func():
		Settings.put("keys", {})
		_show_keys())
	rows["keys_back"] = back
	order.append(back)
	where[back] = 3
	grid.add_child(_text("All the keys", 15, INK))
	grid.add_child(back)

func _ask(key: int) -> void:
	asking = key
	_show_keys()

func _show_keys() -> void:
	for k in key_buttons:
		key_buttons[k].text = "press a key" if asking == k else OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(Settings.key_at(k)) if DisplayServer.get_name() != "headless" else Settings.key_at(k))

func _pad_page() -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", -2)
	g.add_child(_text("On a controller", 16, WINE))
	g.add_child(Control.new())
	for k in KEYS:
		if k[2] != "":
			var what := _text(k[0].get_slice(" (", 0), 13, INK)
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.custom_minimum_size = Vector2(190, 0)
			g.add_child(what)
			g.add_child(_text(k[2].replace(", LT or L3 to hurry", ", LT"), 13, FAINT))
	return g

# a self-check mashing keys must not shut the game under itself
func _leave() -> void:
	if Slot.testing(self):
		close()
	else:
		Slot.quit(self)

func _percent(v: float, key := "") -> String:
	return "%d°" % roundi(v) if key == "fov" else "%d%%" % roundi(v * 100)

func _text(t: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

## the season the castle keeps: as the calendar has it, or one you like best (Y changes it for one game only)
func set_season(i: int) -> void:
	Settings.put("season", i)
	var room := get_node("../..")
	if i > 0:
		preload("res://scripts/weather.gd").set_season(room, preload("res://scripts/weather.gd").SEASONS[i - 1])
	else:
		preload("res://scripts/weather.gd").set_season(room, "")

func _option(f: OptionButton, n: int) -> void:
	match rows.find_key(f):
		"season": set_season(n)
		"frames": Settings.put("frames", Settings.FRAMES[n])
		"upscale":
			Settings.put("upscale", n)
			Settings.apply_quality(get_node("../.."))
		_: set_quality(n)

func set_quality(i: int) -> void:
	Settings.put("quality", i)
	Settings.apply_quality(get_node("../.."))
	_says("quality")

func show_menu() -> void:
	if open:
		return
	open = true
	dim.visible = true
	_show_full()
	Slot.hold(self, true)
	turn(0)
	mouse_was = Input.MOUSE_MODE_CAPTURED      # Esc only opens this when no menu of the room's own wanted it, so closing gives the look back
	Slot.mouse(self, Input.MOUSE_MODE_VISIBLE)
	order[0].grab_focus()

func _show_full() -> void:
	rows.fullscreen.set_pressed_no_signal(Settings.values.fullscreen)
	rows.fullscreen.text = "On" if Settings.values.fullscreen else "Off"

func close() -> void:
	if not open:
		return
	open = false
	dim.visible = false
	asking = 0
	var f := get_viewport().gui_get_focus_owner()
	if f != null:
		f.release_focus()
	Slot.hold(self, false)
	Slot.mouse(self, mouse_was)
	# the grid's copies share one mixer: what a key-mashing check turned down must not silence its neighbours
	if Slot.testing(self) and get_parent().get_children().all(func(n): return n.get_script() == null or not n.get_script().resource_path.ends_with("extras_check.gd")):
		for k in Settings.DEFAULTS:
			if Settings.values[k] != Settings.DEFAULTS[k]:
				Settings.put(k, Settings.DEFAULTS[k])

func _exit_tree() -> void:
	if open:
		Slot.hold(self, false)

# Keys and pad buttons come here before the room's own scripts hear them (this node is added last).
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		Settings.put("fullscreen", not Settings.values.fullscreen)
		_show_full()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		if open:
			close()
		else:
			show_menu()
		get_viewport().set_input_as_handled()
		return
	if asking != 0 and open and e is InputEventKey:      # the next key pressed takes the work over; Esc leaves it
		if e.pressed and not e.echo:
			var real: int = e.get_meta("real", e.physical_keycode)
			if real == KEY_ESCAPE or Settings.move_key(asking, real):
				asking = 0
			_show_keys()
		get_viewport().set_input_as_handled()
		return
	if open and e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_go(order.filter(func(c): return where.get(c, -1) == posmod(chapter + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), CHAPTERS.size()))[0])
		get_viewport().set_input_as_handled()
		return
	if not open or not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	var dir := Vector2i()
	if e is InputEventJoypadMotion:
		# one step each time the stick is pushed over
		if e.axis != JOY_AXIS_LEFT_X and e.axis != JOY_AXIS_LEFT_Y:
			return
		var now: int = int(signf(e.axis_value)) if absf(e.axis_value) > 0.6 else 0
		if now == stick_was.get(e.axis, 0):
			return
		stick_was[e.axis] = now
		dir = Vector2i(now, 0) if e.axis == JOY_AXIS_LEFT_X else Vector2i(0, now)
	elif not e.is_pressed():
		return
	elif e.is_action("ui_cancel") or _button(e, JOY_BUTTON_B):
		close()
		return
	elif e.is_action("ui_up") or (e is InputEventKey and e.physical_keycode == KEY_W):
		dir.y = -1
	elif e.is_action("ui_down") or (e is InputEventKey and e.physical_keycode == KEY_S):
		dir.y = 1
	elif e.is_action("ui_left") or (e is InputEventKey and e.physical_keycode == KEY_A):
		dir.x = -1
	elif e.is_action("ui_right") or (e is InputEventKey and e.physical_keycode == KEY_D):
		dir.x = 1
	elif e.is_action("ui_accept") or _button(e, JOY_BUTTON_A) or (e is InputEventKey and e.physical_keycode == KEY_E):
		press(get_viewport().gui_get_focus_owner())
		return
	if dir != Vector2i():
		move(dir)

func _button(e: InputEvent, b: JoyButton) -> bool:
	return e is InputEventJoypadButton and e.button_index == b

func move(dir: Vector2i) -> void:
	var f := get_viewport().gui_get_focus_owner()
	var i := order.find(f)
	if dir.y != 0 or i < 0:
		_go(order[posmod(i + (dir.y if dir.y != 0 else 1), order.size())])
	elif f is HSlider:
		f.value += f.step * dir.x
	elif f is OptionButton:
		var n := clampi(f.selected + dir.x, 0, f.item_count - 1)
		f.selected = n
		_option(f, n)
	elif f is Button and not f is CheckBox:
		order[posmod(i + dir.x, order.size())].grab_focus()

## to a setting, turning to its chapter first
func _go(c: Control) -> void:
	if where.has(c) and where[c] != chapter:
		turn(where[c])
	c.grab_focus()

func press(f: Control) -> void:
	if f is CheckBox:
		f.button_pressed = not f.button_pressed
	elif f is OptionButton:
		var n: int = (f.selected + 1) % f.item_count
		f.selected = n
		_option(f, n)
	elif f is Button:
		f.pressed.emit()

# M: sound off and on, as in the web room (not in the debug grid, where the copies share one mixer).
# Esc opens the screen, but only when nothing in the room wanted that Esc (a menu, a moment, the pipe). The pad's B is not an opener.
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_M and not Slot.grid(self):
		rows.mute.button_pressed = not rows.mute.button_pressed
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE and not e.has_meta("pad"):
		show_menu()
		get_viewport().set_input_as_handled()
