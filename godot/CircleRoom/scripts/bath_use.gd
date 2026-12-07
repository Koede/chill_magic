class_name BathUse
extends Node
## Looking-at-a-thing-and-pressing-E for the bath. Ports the hit boxes and labels of web/bathhouse/lb-scene.js (use1 calls) and the
## rest seats (RSEATS). Boxes are [w, h, d, x, y, z] like the web's hitBox. Owner is bath.gd (needs: cam, pos, floor_y, eye, say()).

var owner_bath: Node3D
var items: Array = []
var label: Label
var note: Label
var note_t := 0.0
var current := -1
var seat = null          # RSEATS entry while sitting
var seat_ret := Vector2()

const RSEATS := [
	{"id": "settee", "label": "sit on the settee", "box": [1.0, 0.5, 0.9, 3.20, 0.62, 5.85], "x": 3.20, "z": 5.95, "y": 0.44, "yaw": PI, "out": [3.20, 5.10]},
	{"id": "poufE", "label": "sit on the pouf", "box": [0.5, 0.45, 0.5, 3.95, 0.45, 6.50], "x": 3.95, "z": 6.50, "y": 0.42, "yaw": 0.0, "out": [3.95, 6.05]},
	{"id": "poufW", "label": "sit on the pouf", "box": [0.5, 0.45, 0.5, 2.45, 0.45, 6.50], "x": 2.45, "z": 6.50, "y": 0.42, "yaw": 0.0, "out": [2.45, 6.05]},
	{"id": "rimE", "label": "sit on the edge of the bath", "box": [0.9, 0.3, 0.5, 4.10, 0.2, 1.40], "x": 4.10, "z": 1.40, "y": 0.04, "yaw": PI / 2, "out": [4.10, 1.40]},
	{"id": "rimW", "label": "sit on the edge of the bath", "box": [0.9, 0.3, 0.5, 2.30, 0.2, 1.40], "x": 2.30, "z": 1.40, "y": 0.04, "yaw": -PI / 2, "out": [2.30, 1.40]},
]
var sinks_on := [false, false]
var duck_in := false
var locked := false                 # the wash scene holds the camera: no walking, no pointing
var prompt: Callable = Callable()   # returns null or [label, fn]: the wash's one prompt that rides in front of you
var on_tub: Callable = Callable()   # set by the wash scene: called when you step down into the bath

func setup(b: Node3D) -> void:
	owner_bath = b
	var layer := CanvasLayer.new()
	add_child(layer)
	label = _mk_label(layer, 0.86, 22)
	back_prompt(label, 0.86)
	note = _mk_label(layer, 0.74, 18)
	for r in RSEATS:
		_add(r.box, r.label, func(): _sit(r), 2.4, func(): return seat == null and not _taken(r))
	_add([0.5, 0.25, 0.5, 0.36, 1.0, 2.85], "wash your hands and face at the basin", func(): _note("Warm and a little scented. Hands and face, done."), 2.0, func(): return seat == null)
	_add([0.5, 0.25, 0.5, 0.36, 1.0, 4.15], "turn the tap", _tap, 2.0, func(): return seat == null)
	_add([0.06, 1.0, 1.0, 0.07, 1.98, 3.5], "wipe the mirror", func(): owner_bath.mirror.start_wipe(), 2.2, func(): return seat == null)
	_add([0.3, 0.3, 0.3, 4.59, 0.59, 4.69], "put the duck in the water", func(): _duck(), 2.4, func(): return seat == null and not duck_in)
	_nautilus()
	_add([0.3, 0.3, 0.3, 1.81, 0.59, 4.69], "hold the shell to your ear", func(): _note("The sea, or the plumbing. Both are older than you."), 2.4, func(): return seat == null)
	_add([0.4, 0.5, 0.4, 6.37, 1.60, 5.20], "read the House Rules", func(): _note("1 Hands and face first. 2 Down the steps slowly; the second one knows. 3 Bubbles are not optional. 4 Everyone stays decent. 5 Tea afterwards. Always. 6 Kindly leave Bartholomew alone. W."), 2.6, func(): return seat == null)
	_add([0.9, 1.5, 0.3, 1.2, 0.75, -0.1], "duck back out to the circle room", func(): _hatch(), 2.4, func(): return seat == null)
	for t in [[0.9, 0.3, 1.0, 2.15, -0.1, 3.3], [0.8, 0.5, 0.5, 3.2, -0.2, 1.55]]:
		_add(t, "step down into the bath", _tub, 3.0, func(): return seat == null)

func _mk_label(layer: CanvasLayer, y: float, size: int) -> Label:
	var l := Label.new()
	l.anchor_left = 0.1; l.anchor_right = 0.9; l.anchor_top = y; l.anchor_bottom = y + 0.08
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(l)
	return l

## The card behind a prompt, as the wing rooms have it (wing.gd): dark, rounded, hugging the words, centred, its top at
## this share of the screen's height; without it a prompt is lost over a pale dress or the tea table (FWI-125). The label
## shows only while it has words, so no empty card is left on screen.
static func back_prompt(l: Label, top: float) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.1, 0.07, 0.04, 0.86)
	s.border_color = Color(0.94, 0.84, 0.63, 0.3)
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(18)
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	l.add_theme_stylebox_override("normal", s)
	l.anchor_left = 0.5
	l.anchor_right = 0.5
	l.anchor_top = top
	l.anchor_bottom = top
	l.offset_left = 0.0
	l.offset_right = 0.0
	l.offset_top = 0.0
	l.offset_bottom = 0.0
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = l.text != ""

func _add(box: Array, text: String, fn: Callable, rng: float, enabled: Callable) -> void:
	items.append({"box": AABB(Vector3(box[3] - box[0] / 2, box[4] - box[1] / 2, box[5] - box[2] / 2), Vector3(box[0], box[1], box[2])), "label": text, "fn": fn, "range": rng, "enabled": enabled})

func add_item(box: Array, text: String, fn: Callable, rng: float, enabled: Callable) -> void:
	_add(box, text, fn, rng, enabled)

func add_person(who: String, name_: String, fn: Callable) -> void:
	items.append({"who": who, "label": "talk to " + name_, "fn": fn, "range": 2.6, "enabled": func(): return seat == null, "box": AABB()})

## Every spoken line is cleaned here before it is shown: stage cues such as [giggles] are directions, not words.
static func clean(line: String) -> String:
	var bare := RegEx.create_from_string("\\[[^\\]]*\\]").sub(line, "", true)
	return RegEx.create_from_string(" {2,}").sub(bare, " ", true).replace(": ,", ":").strip_edges()

func _note(t: String, secs := 5.0) -> void:
	note.text = clean(t)
	note_t = secs

func _tap() -> void:
	sinks_on[1] = not sinks_on[1]
	_note("The tap runs." if sinks_on[1] else "The tap is off.", 2.5)

func _tub() -> void:
	if on_tub.is_valid():
		on_tub.call()

func _hatch() -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://audio/door_stone.ogg") if ResourceLoader.exists("res://audio/door_stone.ogg") else null
	if p.stream:
		add_child(p)
		p.play()
	await get_tree().create_timer(0.7).timeout
	Slot.change_scene(self, "res://main.tscn")

func _duck() -> void:
	duck_in = true
	_note("The duck floats. It has clearly done this before.")

# one of them is on it or only just getting up from it (FWI-105)
func _taken(r: Dictionary) -> bool:
	return owner_bath.folk.values().any(func(n): return Vector2(n.position.x - r.x, n.position.z - r.z).length() < 0.55)

func _sit(r: Dictionary) -> void:
	seat = r
	seat_ret = owner_bath.pos
	owner_bath.pos = Vector2(r.x, r.z)
	owner_bath.yaw = r.yaw
	owner_bath.pitch = 0.0
	owner_bath.floor_y = r.y
	owner_bath.eye = 1.05

func stand() -> void:
	if seat == null:
		return
	owner_bath.pos = Vector2(seat.out[0], seat.out[1])
	owner_bath.eye = owner_bath.EYE
	seat = null

func _target_box(it: Dictionary) -> AABB:
	if it.has("who") and owner_bath.folk.has(it.who):
		var p: Vector3 = owner_bath.folk[it.who].position
		return AABB(p + Vector3(-0.35, 0.0, -0.35), Vector3(0.7, 1.8, 0.7))
	return it.box

func _process(dt: float) -> void:
	if seat != null and not locked:
		for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			if Slot.down(self, k):
				stand()
				break
	var cam: Camera3D = owner_bath.cam
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z
	current = -1
	var best := 1e9
	var pr = prompt.call() if prompt.is_valid() else null
	if locked:
		label.text = ("[E] " + pr[0]) if pr != null else ""
		label.visible = label.text != ""
		_tick_note(dt)
		return
	for i in items.size():
		var it: Dictionary = items[i]
		if it.has("who") and not owner_bath.folk.has(it.who):
			continue
		if not it.enabled.call():
			continue
		var box := _target_box(it)
		var hit = box.intersects_ray(from, dir)
		if hit != null and from.distance_to(hit) <= it.range and from.distance_to(hit) < best:
			best = from.distance_to(hit)
			current = i
	if seat != null:
		label.text = "[W A S D] stand up"
		if pr != null and pr[0].begins_with("ask for"):
			label.text = "[E] " + pr[0] + "   ·   [W A S D] stand up"
	elif current >= 0:
		label.text = "[E] " + items[current].label
	else:
		label.text = ""
	label.visible = label.text != ""
	_tick_note(dt)

func _tick_note(dt: float) -> void:
	note_t = maxf(0.0, note_t - dt)
	if note_t == 0.0:
		note.text = ""

func _unhandled_input(e: InputEvent) -> void:
	var clicked: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Slot.click_live(self)      # a click is E
	if clicked or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E):
		var pr = prompt.call() if prompt.is_valid() else null
		if pr != null:
			pr[1].call()
		elif not locked and current >= 0:
			items[current].fn.call()

# the shell you hold to your ear: Forest's pick, the Nautilus shell by Poly by Google (CC-BY 3.0, CREDITS.md), standing
# on its rim among the candles where the web's little stand-in lay
func _nautilus() -> void:
	var old: Node = owner_bath.find_child("n1194", true, false)
	if old == null:
		return
	old.visible = false
	var shell: Node3D = load("res://model/shells/nautilus.glb").instantiate()
	owner_bath.add_child(shell)
	shell.scale = Vector3.ONE * 0.075      # the model is 1.68 long
	shell.rotation.y = PI / 2.0            # its spiral to the room
	shell.global_position = Vector3(1.81, 0.59 + 0.816 * 0.075, 4.69)
