extends Node
## The pipe's choices behave like the companion menu: the pointer is free to click them, W S or the arrows walk them, E or
## Enter takes the marked one, numbers still work. Where E does something at the tray (pinch, strike, draw), nothing is
## marked until you walk to a choice, so E keeps doing that. Esc backs out one step and asks before it ends the ritual.
## Hold the right mouse button to look about. A child of pipe_ritual.gd (added by extras.gd), so it hears keys first.

const MARKED := Color(1.0, 0.8, 0.5)
const PLAIN := Color(0.85, 0.85, 0.88)

var p                     # pipe_ritual.gd
var index := -1           # the marked choice, -1 for none
var asking := false       # "set it all down?" is up
var _rows: Array = []     # the choices last seen, to notice new ones
var _was := false

func _ready() -> void:
	p = get_parent()

# new choices: start on the first where choosing is all there is to do, otherwise on none
func sync() -> void:
	if is_same(p.options, _rows):
		return
	_rows = p.options
	asking = asking and not _rows.is_empty() and str(_rows[0][0]) == "Keep going"
	index = 0 if (asking or p.step == "pick") and not _rows.is_empty() else -1
	var buttons: Array = p.list.get_children()
	for i in buttons.size():
		buttons[i].mouse_entered.connect(func(): mark(i))
	mark(index)

func mark(i: int) -> void:
	index = i
	var buttons: Array = p.list.get_children()
	for k in buttons.size():
		buttons[k].modulate = MARKED if k == i else PLAIN

func _process(_dt: float) -> void:
	if p.active != _was:
		_was = p.active
		asking = false
		_rows = []
		Slot.mouse(self, Input.MOUSE_MODE_VISIBLE if _was else Input.MOUSE_MODE_CAPTURED)
	if p.active:
		sync()

func _input(e: InputEvent) -> void:
	if not p.active or not (e is InputEventKey and e.pressed and not e.echo):
		return
	sync()
	var k: int = e.physical_keycode
	var n: int = p.options.size()
	if k == KEY_ESCAPE:
		back()
	elif n > 0 and k in [KEY_W, KEY_UP, KEY_S, KEY_DOWN]:
		var down: bool = k in [KEY_S, KEY_DOWN]
		mark(posmod(index + (1 if down else -1), n) if index >= 0 else (0 if down else n - 1))
	elif (k == KEY_E or k == KEY_ENTER) and index >= 0 and index < n:
		p.choose_(index)
	else:
		return      # numbers, E at the tray, F and the rest are the ritual's own
	get_viewport().set_input_as_handled()

# one step back; where there is nothing to step back to without losing the bowl, ask
func back() -> void:
	if asking:
		resume()
		return
	if index >= 0 and p.step != "pick":
		mark(-1)
		return
	match p.step:
		"pick":
			if p.herbs.is_empty():
				ask()
				return
			p.herbs.pop_back()
			p.ground.visible = not p.herbs.is_empty()
			p._step("pick")
		"grind":
			p.herbs.pop_back()
			p.amount = 0.0
			p.busy = 0.0
			p.helped = ""
			p.ground.visible = not p.herbs.is_empty()
			p._step("pick")
		"pinch":
			p.pinches = 0
			p.amount = 0.0
			p.helped = ""
			p._step("grind")
		"pack":
			p.pinches = 0
			p.presses = 0
			p.fill.visible = false
			p.thumb.visible = false
			p.ground.visible = true
			p._step("pinch")
		"strike":
			p.presses = 0
			p._step("pack")
		"light":
			p.lit = false
			p.amount = 0.0
			p.ember_k = 0.0
			p.match_stick.visible = false
			p.pipe.global_transform = p.pipe_home
			if p.helped == "wynn":
				p.helped = ""
			p._view(Vector3(p.AT.x, p.AT.y + 0.5, p.AT.z - 0.5), -0.74)
			p._step("strike")
		_:
			ask()

func ask() -> void:
	asking = true
	p.hint.text = "Set it all down?  The bowl will be lost."
	p._choices([["Keep going", resume], ["Set it all down", p.stop]])
	sync()

func resume() -> void:
	asking = false
	p._step(p.step)
	sync()

# the pointer stays free; the right button, held, turns your head (bath.gd looks only while the mouse is captured)
func _unhandled_input(e: InputEvent) -> void:
	if p.active and e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			Slot.mouse(self, Input.MOUSE_MODE_CAPTURED if e.pressed else Input.MOUSE_MODE_VISIBLE)
		get_viewport().set_input_as_handled()
