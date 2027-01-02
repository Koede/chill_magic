extends Node
## A controller, speaking to the rooms the way the keyboard does (as web/game/pad.js does), so every script understands it
## without knowing about it: buttons and the left stick become the game's own keys, sent through Slot; the right stick
## turns your head. The buttons are Godot InputMap actions ("pad_..."), so they can be changed in one place.

const BUTTONS := {
	"pad_use": [JOY_BUTTON_A, KEY_E], "pad_back": [JOY_BUTTON_B, KEY_ESCAPE], "pad_ask": [JOY_BUTTON_X, KEY_F],
	"pad_hug": [JOY_BUTTON_Y, KEY_G], "pad_early": [JOY_BUTTON_LEFT_SHOULDER, KEY_Q], "pad_leave": [JOY_BUTTON_BACK, KEY_BACKSPACE],
	"pad_up": [JOY_BUTTON_DPAD_UP, KEY_UP], "pad_down": [JOY_BUTTON_DPAD_DOWN, KEY_DOWN],
	"pad_left": [JOY_BUTTON_DPAD_LEFT, KEY_LEFT], "pad_right": [JOY_BUTTON_DPAD_RIGHT, KEY_RIGHT],
	"pad_hurry": [JOY_BUTTON_LEFT_STICK, KEY_SHIFT],
	"pad_photo": [JOY_BUTTON_RIGHT_STICK, KEY_P], "pad_zoom": [JOY_BUTTON_RIGHT_SHOULDER, KEY_Z],      # photo mode (photo_mode.gd)
}
const NAMES := {"pad_use": "A", "pad_back": "B", "pad_ask": "X", "pad_hug": "Y", "pad_early": "LB", "pad_zoom": "RB"}      # as prompts say them
const NEEDS := "  (needs a keyboard)"
const BOX := "Needs a keyboard, B closes. "
const MOVE := 0.35       # how far the left stick goes before you walk
const DEAD := 0.15       # the right stick's dead middle
const TURN := 2.6        # radians a second at full tilt and look speed 1
## what you feel in the controller when a sound of this name starts: [the light motor, the heavy one, seconds]
const SHAKE := {"door_": [0.28, 0.12, 0.2], "thunder_": [0.3, 0.55, 1.1], "bell_": [0.2, 0.25, 0.5], "gate_": [0.3, 0.4, 0.35], "stone_": [0.2, 0.4, 0.4], "cork": [0.3, 0.0, 0.08], "foghorn_": [0.1, 0.3, 1.4]}

var menu                 # scripts/settings_menu.gd
var body: Node           # whatever has yaw and pitch: the walker, or the bath
var axes := {}
var held := {}           # key -> {source: true}, so the trigger and L3 can share Shift
var was_open := false
static var used := false      # the last thing touched was a controller
static var lean := Vector2.ZERO      # the left stick past its dead middle, for how fast and which way you walk (gait.gd)

## a shake of the controller, if one is in use and the settings allow it
static func shake(light: float, heavy: float, secs: float) -> void:
	if used and Settings.values.rumble:
		for d in Input.get_connected_joypads():
			Input.start_joy_vibration(d, light, heavy, secs)

static func felt(sound: String) -> void:
	if used:
		for s in SHAKE:
			if sound.begins_with(s):
				shake(SHAKE[s][0], SHAKE[s][1], SHAKE[s][2])
				return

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
	lean = Vector2.ZERO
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

func _input(e: InputEvent) -> void:
	if menu != null and menu.open:
		return
	if e is InputEventKey and e.pressed and not e.has_meta("pad"):
		used = false
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > MOVE:
		used = true
	if e is InputEventJoypadMotion:
		axes[e.axis] = e.axis_value
		var l := Vector2(axes.get(JOY_AXIS_LEFT_X, 0.0), axes.get(JOY_AXIS_LEFT_Y, 0.0))
		lean = l.normalized() * clampf(remap(l.length(), MOVE, 0.92, 0.3, 1.0), 0.3, 1.0) if l.length() > MOVE else Vector2.ZERO
		if e.axis == JOY_AXIS_LEFT_X:
			_key(KEY_A, e.axis_value < -MOVE, "stick")
			_key(KEY_D, e.axis_value > MOVE, "stick")
		elif e.axis == JOY_AXIS_LEFT_Y:
			_key(KEY_W, e.axis_value < -MOVE, "stick")
			_key(KEY_S, e.axis_value > MOVE, "stick")
		elif e.axis == JOY_AXIS_TRIGGER_LEFT:
			_key(KEY_SHIFT, e.axis_value > 0.5, "trigger")
	elif e is InputEventJoypadButton:
		for a in BUTTONS:
			if e.is_action(a):
				_key(BUTTONS[a][1], e.pressed, a)

func _process(dt: float) -> void:
	var open: bool = menu != null and menu.open
	if open and not was_open:
		release()
	was_open = open
	if used:
		_say_keyboard()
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

# typing wants a keyboard: the choices that open a text box say so, and so does the box (B closes it)
func _say_keyboard() -> void:
	var them = get_node("../..").get("together")
	if them == null:
		return
	if them.menu_open:
		for item in them.menu_items:
			if str(item[1]) == "type" and not item[0].text.ends_with(NEEDS):
				item[0].text += NEEDS
				them.fit_menu()
	if them.entry.visible and not them.entry.placeholder_text.begins_with(BOX):
		them.entry.placeholder_text = BOX + them.entry.placeholder_text

func _exit_tree() -> void:
	release()
