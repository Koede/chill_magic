extends CanvasLayer
## One calm settings screen over either room: volume, look speed, picture quality, full screen and the list of keys.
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
const SLIDERS := [["master", "Volume", 0.0, 1.0], ["music", "Music", 0.0, 1.0], ["ambience", "Rain and rooms", 0.0, 1.0], ["effects", "Little sounds", 0.0, 1.0], ["look", "Look speed", 0.2, 2.5], ["fov", "Field of view", 50.0, 95.0], ["text", "Subtitle size", 0.8, 1.6]]

var open := false
var rows := {}            # key -> the control that shows it
var order := []           # controls in the order the keys walk them
var dim := ColorRect.new()
var stick_was := {}
var mouse_was := Input.MOUSE_MODE_CAPTURED      # a menu of the room's own may want the pointer free

func _ready() -> void:
	layer = 20
	dim.color = Color(0.02, 0.015, 0.03, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(centre)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.055, 0.075, 0.96)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 6)
	panel.add_child(all)
	all.add_child(_text("Settings", 24, Color(1.0, 0.9, 0.7)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	var body := HBoxContainer.new()      # the settings on the left, the keys beside them: stacked, they were taller than the screen
	body.add_theme_constant_override("separation", 36)
	all.add_child(body)
	body.add_child(grid)
	for s in SLIDERS:
		var bar := HSlider.new()
		bar.min_value = s[2]
		bar.max_value = s[3]
		bar.step = 0.1
		bar.custom_minimum_size = Vector2(260, 24)
		bar.value = Settings.values[s[0]]
		var amount := _text(_percent(bar.value, s[0]), 15, Color(0.82, 0.86, 0.9))
		bar.value_changed.connect(func(v):
			Settings.put(s[0], v)
			amount.text = _percent(v, s[0]))
		_row(grid, s[0], s[1], bar, amount)
	var mute := CheckBox.new()
	mute.button_pressed = Settings.values.mute
	_switch(mute, "mute")
	_row(grid, "mute", "Sound off", mute)
	var invert := CheckBox.new()
	invert.button_pressed = Settings.values.invert
	_switch(invert, "invert")
	_row(grid, "invert", "Look up and down reversed", invert)
	var cozy := CheckBox.new()
	cozy.button_pressed = Settings.cozy()
	_switch(cozy, "cozy_mode")
	_row(grid, "cozy_mode", "Cozy mode: no prompts, nothing timed", cozy)
	var quality := OptionButton.new()
	for q in Settings.QUALITY:
		quality.add_item(q)
	quality.selected = Settings.values.quality
	quality.item_selected.connect(func(i): set_quality(i))
	_row(grid, "quality", "Picture quality", quality)
	var season := OptionButton.new()
	for w in Settings.SEASON:
		season.add_item(w)
	season.selected = clampi(int(Settings.values.season), 0, Settings.SEASON.size() - 1)
	season.item_selected.connect(func(i): set_season(i))
	_row(grid, "season", "Season", season)
	var sides := CheckBox.new()
	sides.button_pressed = Settings.values.limit_sides
	_switch(sides, "limit_sides")
	_row(grid, "limit_sides", "Wide screens: keep the sides from stretching", sides)
	var full := CheckBox.new()
	full.button_pressed = Settings.values.fullscreen
	_switch(full, "fullscreen")
	_row(grid, "fullscreen", "Full screen", full)
	var keys := GridContainer.new()
	keys.columns = 3
	keys.add_theme_constant_override("h_separation", 18)
	keys.add_theme_constant_override("v_separation", -3)
	for h in ["", "Keys", "Controller"]:
		keys.add_child(_text(h, 15, Color(1.0, 0.86, 0.6)))
	for k in KEYS:
		for i in 3:
			keys.add_child(_text(k[i], 14, Color(0.85, 0.85, 0.88)))
	body.add_child(keys)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	all.add_child(buttons)
	for b in [["resume", "Back to the room", close], ["quit", "Leave the game", _leave]]:
		var button := Button.new()
		button.text = b[1]
		button.pressed.connect(b[2])
		buttons.add_child(button)
		rows[b[0]] = button
		order.append(button)
	Settings.apply_quality(get_node("../.."))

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

func _row(grid: GridContainer, key: String, title: String, c: Control, note: Control = null) -> void:
	grid.add_child(_text(title, 16, Color(0.95, 0.92, 0.84)))
	grid.add_child(c)
	grid.add_child(note if note != null else Control.new())
	rows[key] = c
	order.append(c)

# a tick box that also says On or Off, since an empty box is hard to see in the dim
func _switch(box: CheckBox, key: String) -> void:
	box.text = "On" if box.button_pressed else "Off"
	box.toggled.connect(func(on):
		box.text = "On" if on else "Off"
		Settings.put(key, on))

## the season the castle keeps: as the calendar has it, or one you like best (Y changes it for one game only)
func set_season(i: int) -> void:
	Settings.put("season", i)
	var room := get_node("../..")
	if i > 0:
		preload("res://scripts/weather.gd").set_season(room, preload("res://scripts/weather.gd").SEASONS[i - 1])
	else:
		preload("res://scripts/weather.gd").set_season(room, "")

func _option(f: OptionButton, n: int) -> void:
	if f == rows.get("season"):
		set_season(n)
	else:
		set_quality(n)

func set_quality(i: int) -> void:
	Settings.put("quality", i)
	Settings.apply_quality(get_node("../.."))

func show_menu() -> void:
	if open:
		return
	open = true
	dim.visible = true
	_show_full()
	Slot.hold(self, true)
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
		order[posmod(i + (dir.y if dir.y != 0 else 1), order.size())].grab_focus()
	elif f is HSlider:
		f.value += f.step * dir.x
	elif f is OptionButton:
		var n := clampi(f.selected + dir.x, 0, f.item_count - 1)
		f.selected = n
		_option(f, n)
	elif f is Button and not f is CheckBox:
		order[posmod(i + dir.x, order.size())].grab_focus()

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
