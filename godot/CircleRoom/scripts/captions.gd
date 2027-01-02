extends CanvasLayer
## Sounds in words ("Say sounds in words" in the settings): a few quiet lines at the top left, each with where it comes from.
## Settings._route hands over every player as a room adds it; what is written comes from the file's name.

const SAY := {"thunder_near": "thunder cracks close by", "thunder_mid": "thunder rolls", "thunder_far": "thunder, far off", "thunder_distant": "thunder, far off",
	"door_creak": "a door creaks", "door_stone": "a stone door grinds open", "wardrobe": "a wardrobe opens", "drawer_": "a drawer slides", "tea_pour": "tea is poured", "music_box": "a music box plays", "gramophone": "a gramophone crackles", "beam_creak": "the beams creak", "foghorn_": "a foghorn, out at sea", "owl_": "an owl calls", "bell_": "a bell rings", "clock_strike": "the clock strikes",
	"window_rattle": "the windows rattle", "wind_storm": "the storm wind rises", "rain_": "rain on the glass", "fire_": "a fire crackles", "sea_": "waves below",
	"kettle": "the kettle sings", "purr": "a cat purrs", "meow": "a cat mews", "knock": "a knock", "cork": "a cork pops", "drip": "water drips", "gull": "gulls cry",
	"chime": "a chime", "page_": "a page turns", "match_": "a match is struck", "splash": "a splash", "laugh": "soft laughter", "giggle": "a giggle", "sigh": "a sigh", "hum_": "someone hums"}
const KEEP := 3.5          # seconds a line stays
const AGAIN := 25.0        # and how long before the same one is said again
const MOST := 3

var _said := {}            # words -> when, in seconds
var _box := VBoxContainer.new()

func _ready() -> void:
	name = "Captions"
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)

static func words(file: String) -> String:
	for k in SAY:
		if file.contains(k):
			return SAY[k]
	return ""

func heard(player: Node, file: String) -> void:
	var w := words(file)
	var now := Time.get_ticks_msec() / 1000.0
	if w == "" or now - float(_said.get(w, -1000.0)) < AGAIN:
		return
	await get_tree().process_frame      # by then it has been put in its place and begun
	if not is_instance_valid(player) or not player.is_inside_tree() or not player.playing or Settings.heard(player) < -45.0:
		return
	_said[w] = now
	var l := Label.new()
	l.text = "[" + w + _where(player) + "]"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", roundi(19 * Settings.values.text))
	l.add_theme_color_override("font_color", Color(0.96, 0.93, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.modulate.a = 0.0
	_box.add_child(l)
	while _box.get_child_count() > MOST:
		_box.get_child(0).free()
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.25)
	t.tween_interval(KEEP)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)

func _where(p: Node) -> String:
	var cam := get_viewport().get_camera_3d()
	if not p is AudioStreamPlayer3D or cam == null:
		return ""
	var v: Vector3 = cam.global_transform.affine_inverse() * p.global_position
	if Vector2(v.x, v.z).length() < 1.2:
		return ""
	if absf(v.x) > absf(v.z):
		return ", to your right" if v.x > 0.0 else ", to your left"
	return ", behind you" if v.z > 0.0 else ", ahead"
