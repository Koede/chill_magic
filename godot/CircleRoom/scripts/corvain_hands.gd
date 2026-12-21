extends Node
## What a wing lacks: the circle room's "things" (room_things.gd) as far as corvain_play.gd and the crowd's villagers need them.
## add(id, pos, reach, label, act, extra) registers a thing; the one you face, within reach, shows "E  <label>" and E uses it.
## A thing whose label is "" is not offered. A page open on the wing's reader (room.panel) or a seat taken holds E back.

var room: Node3D
var list: Array = []
var best := -1
var _prompt: Label

func setup(r: Node3D) -> void:
	room = r
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_prompt = Label.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -120.0
	_prompt.offset_left = -300.0
	_prompt.offset_right = 300.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 20)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	_prompt.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.05))
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.visible = false
	layer.add_child(_prompt)

func add(id: String, pos: Callable, reach: float, label: Callable, act: Callable, extra := {}) -> void:
	var t := {"id": id, "pos": pos, "range": reach, "label": label, "act": act}
	t.merge(extra, true)
	list.append(t)

func find(id: String) -> Dictionary:
	for t in list:
		if t.id == id:
			return t
	return {}

## the index of the thing to use from `eye` looking along `ahead`, or -1: in reach, ahead of you (or close), the nearest first
func pick(eye: Vector3, ahead: Vector3) -> int:
	var top := -1
	var top_score := -1e9
	for i in list.size():
		var t: Dictionary = list[i]
		var p: Vector3 = t.pos.call()
		if p == Vector3.INF:
			continue
		var d := p - eye
		var dist := d.length()
		if dist > float(t.range) or str(t.label.call()) == "":
			continue
		var facing := d.normalized().dot(ahead) if dist > 0.01 else 1.0
		if facing < 0.35 and dist > 1.0:
			continue
		var score := facing * 2.0 - dist / float(t.range)
		if score > top_score:
			top_score = score
			top = i
	return top

func _busy() -> bool:
	if room == null:
		return false
	var w = room.get("player")
	# the room's own thing (a shop bell, the pavilion bench) being faced has the E key, as its prompt says
	if w != null and w.get("seat") != null and not w.seat.is_empty():
		return true      # sat down: E gets you up
	if w != null and int(w.get("target") if w.get("target") != null else -1) >= 0:
		return true
	return room.get("panel") != null and room.panel.visible

func _process(_dt: float) -> void:
	best = -1
	var cam := get_viewport().get_camera_3d()
	if cam != null and not _busy():
		best = pick(cam.global_position, -cam.global_basis.z)
	_prompt.visible = best >= 0
	if best >= 0:
		_prompt.text = "E   " + str(list[best].label.call())

func _input(e: InputEvent) -> void:
	if best >= 0 and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E and not _busy():
		get_viewport().set_input_as_handled()
		list[best].act.call()
