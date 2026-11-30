extends Node
## A controller, speaking to the rooms the way the keyboard does (as web/game/pad.js does), so every script understands it
## without knowing about it: buttons and the left stick become the game's own keys, sent through Slot; the right stick
## turns your head. The buttons are Godot InputMap actions ("pad_..."), so they can be changed in one place.

const BUTTONS := {
	"pad_use": [JOY_BUTTON_A, KEY_E], "pad_back": [JOY_BUTTON_B, KEY_ESCAPE], "pad_ask": [JOY_BUTTON_X, KEY_F],
	"pad_wave": [JOY_BUTTON_Y, KEY_G], "pad_early": [JOY_BUTTON_LEFT_SHOULDER, KEY_Q], "pad_leave": [JOY_BUTTON_BACK, KEY_BACKSPACE],
	"pad_up": [JOY_BUTTON_DPAD_UP, KEY_UP], "pad_down": [JOY_BUTTON_DPAD_DOWN, KEY_DOWN],
	"pad_left": [JOY_BUTTON_DPAD_LEFT, KEY_LEFT], "pad_right": [JOY_BUTTON_DPAD_RIGHT, KEY_RIGHT],
	"pad_hurry": [JOY_BUTTON_LEFT_STICK, KEY_SHIFT],
}
const MOVE := 0.35       # how far the left stick goes before you walk
const DEAD := 0.15       # the right stick's dead middle
const TURN := 2.6        # radians a second at full tilt and look speed 1

var menu                 # scripts/settings_menu.gd
var body: Node           # whatever has yaw and pitch: the walker, or the bath
var axes := {}
var held := {}           # key -> {source: true}, so the trigger and L3 can share Shift
var pick := 0            # the highlighted row of the pipe's choices
var was_open := false
var used := false        # a controller has been touched, so show its highlight

static func map_actions() -> void:
	if InputMap.has_action("pad_use"):
		return
	for a in BUTTONS:
		InputMap.add_action(a)
		var e := InputEventJoypadButton.new()
		e.button_index = BUTTONS[a][0]
		e.device = -1       # any controller
		InputMap.action_add_event(a, e)

func _ready() -> void:
	map_actions()
	Input.joy_connection_changed.connect(_connection)

func _connection(_device: int, connected: bool) -> void:
	if not connected:
		release()

func release() -> void:
	axes.clear()
	for k in held.keys():
		for s in held[k].keys():
			_key(k, false, s)

func _key(k: Key, down: bool, source: String) -> void:
	var by: Dictionary = held.get_or_add(k, {})
	var before := not by.is_empty()
	if down:
		by[source] = true
	else:
		by.erase(source)
	if before == not by.is_empty():
		return
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	e.set_meta("pad", true)
	Slot.send(self, e)

# the pipe's choices are numbered and have no key to walk them, so the pad walks them here
func _pipe():
	var p = get_node("../..").get("pipe_ritual")
	return p if p != null and p.active and not p.options.is_empty() else null

func _input(e: InputEvent) -> void:
	if menu != null and menu.open:
		return
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > MOVE:
		used = true
	if e is InputEventJoypadMotion:
		axes[e.axis] = e.axis_value
		if e.axis == JOY_AXIS_LEFT_X:
			_key(KEY_A, e.axis_value < -MOVE, "stick")
			_key(KEY_D, e.axis_value > MOVE, "stick")
		elif e.axis == JOY_AXIS_LEFT_Y:
			_key(KEY_W, e.axis_value < -MOVE, "stick")
			_key(KEY_S, e.axis_value > MOVE, "stick")
		elif e.axis == JOY_AXIS_TRIGGER_LEFT:
			_key(KEY_SHIFT, e.axis_value > 0.5, "trigger")
	elif e is InputEventJoypadButton:
		var pipe = _pipe()
		if pipe != null and e.pressed:
			var n: int = pipe.options.size()
			if e.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
				pick = posmod(pick + (1 if e.button_index == JOY_BUTTON_DPAD_DOWN else -1), n)
				return
			if e.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				pipe.choose_(mini(pick, n - 1))
				return
		for a in BUTTONS:
			if e.is_action(a):
				_key(BUTTONS[a][1], e.pressed, a)

func _process(dt: float) -> void:
	var open: bool = menu != null and menu.open
	if open and not was_open:
		release()
	was_open = open
	var pipe = _pipe()
	if pipe != null and used:
		var rows: Array = pipe.list.get_children()
		for i in rows.size():
			rows[i].modulate = Color(1.0, 0.8, 0.45) if i == mini(pick, rows.size() - 1) else Color.WHITE
	if open or body == null:
		return
	var stick := Vector2(axes.get(JOY_AXIS_RIGHT_X, 0.0), axes.get(JOY_AXIS_RIGHT_Y, 0.0))
	if stick.length() < DEAD:
		return
	# squared, so small tilts look gently
	var turn: Vector2 = stick * stick.length() * TURN * minf(dt, 0.05) / Settings.MOUSE
	var by: Vector2 = Settings.look(turn)
	body.yaw -= by.x
	body.pitch = clampf(body.pitch - by.y, -1.4, 1.4)

func _exit_tree() -> void:
	release()
