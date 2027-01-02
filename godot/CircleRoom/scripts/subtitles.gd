extends Node
## One style for every spoken line in both rooms: a soft backing that hugs the words, a colour for who is speaking, a
## size you can set (settings, "Subtitle size"), and a place low on the screen that moves to the top when it would lie
## across somebody's face. The rooms' scripts only set a label's text; this lays the labels out afterwards.

const SIZE := 22.0                     # at 100%
const LOW := 0.815                     # where the lowest line ends, as a share of the screen: above the prompts
const HIGH := 0.09                     # where the first line starts when they go up top
const WIDEST := 900.0
const GAP := 8.0
const WHO := {"Elenwë": Color(0.80, 0.93, 0.72), "Juniper": Color(1.0, 0.76, 0.78), "Wynn": Color(0.74, 0.86, 1.0),
	"Maren": Color(0.90, 0.80, 1.0), "you": Color(0.88, 0.89, 0.92)}
const OTHER := Color(1.0, 0.93, 0.80)  # narration: nobody's colour

var room: Node
var lines: Array = []                  # labels, the lowest first
var top := false                       # whether the lines are up top just now
var box := StyleBoxFlat.new()
var skels: Array = []                 # the people's skeletons, looked for now and then
var looked := 0.0

# the soft dark card the words sit on
static func backing(into: StyleBoxFlat) -> StyleBoxFlat:
	into.bg_color = Color(0.05, 0.04, 0.06, 0.66)
	into.set_corner_radius_all(12)
	into.content_margin_left = 16
	into.content_margin_right = 16
	into.content_margin_top = 6
	into.content_margin_bottom = 8
	into.shadow_color = Color(0, 0, 0, 0.25)
	into.shadow_size = 6
	return into

# the same backing for an E prompt, so it can be read over a pale dress or the tea table (FWI-125). A room calls this once
# on its prompt's label, then say_prompt() instead of setting the text: with nothing to say there is no empty card.
static func prompt(l: Label) -> void:
	l.add_theme_stylebox_override("normal", backing(StyleBoxFlat.new()))
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = l.text != ""

static func say_prompt(l: Label, text: String) -> void:
	if text != "" and Settings.cozy():
		text = cozy_words(text)
		l.modulate.a = 0.62
	else:
		text = Settings.say_keys(text)
		l.modulate.a = 1.0
	l.text = text
	l.visible = text != ""

# Cozy mode names what you are looking at and leaves out the keys: "E   light the stove      F   ask her over" is just
# "light the stove". E and F still do what they did (the settings say so).
static func cozy_words(text: String) -> String:
	var first := text.split("      ")[0]
	if first.length() > 3 and first[1] == " " and first.substr(1, 3) == "   ":
		first = first.substr(4)
	return "·  " + first.strip_edges() + "  ·"

func _ready() -> void:
	room = get_node("../..")
	process_priority = 200             # after the cameras have moved
	backing(box)
	if room.get("use") != null:
		lines = [room.use.note]
	else:
		lines = [room.speech, room.together.say_label, room.together.you_label]
	for l: Label in lines:
		l.add_theme_stylebox_override("normal", box)
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func colour(text: String) -> Color:
	for who in WHO:
		if text.begins_with(who + ":") or text.begins_with(who + "   "):
			return WHO[who]
	return OTHER

# everybody's face as it appears on the screen
func faces() -> Array:
	var out := []
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return out
	if skels.is_empty() or Time.get_ticks_msec() - looked > 1000.0:
		looked = Time.get_ticks_msec()
		skels = room.find_children("*", "Skeleton3D", true, false)
	for skel in skels:
		if not is_instance_valid(skel):
			continue
		var head: int = skel.find_bone("J_Bip_C_Head")
		if head < 0 or not skel.is_visible_in_tree():
			continue
		var at: Vector3 = skel.global_transform * skel.get_bone_global_pose(head).origin + Vector3.UP * 0.07
		if cam.is_position_behind(at) or at.distance_to(cam.global_position) < 0.25:      # behind you, or your own
			continue
		var middle := cam.unproject_position(at)
		var half := middle.distance_to(cam.unproject_position(at + cam.global_basis.y * 0.13))
		out.append(Rect2(middle - Vector2(half, half), Vector2(half, half) * 2.0))
	return out

# the room a face takes from these boxes
static func covered(boxes: Array, on: Array) -> float:
	var area := 0.0
	for a: Rect2 in boxes:
		for f: Rect2 in on:
			area += a.intersection(f).get_area()
	return area

func _process(_dt: float) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var wide := minf(WIDEST, screen.x * 0.8)
	var middle := screen.x * 0.5
	var together = room.get("together")
	if together != null and together.panel.visible:      # keep clear of the menu on the right
		wide = minf(wide, together.panel.position.x - 40.0)
		middle = minf(middle, (together.panel.position.x - 12.0) * 0.5)
	var shown := []
	var sizes := []
	for l: Label in lines:
		l.visible = l.text != ""
		if not l.visible or l.modulate.a < 0.02:      # said and faded
			continue
		var size := roundi(SIZE * Settings.values.text)
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", colour(l.text))
		var words := l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, wide - 40.0, size)
		shown.append(l)
		sizes.append(Vector2(minf(wide, ceilf(words.x) + 40.0), ceilf(words.y) + box.content_margin_top + box.content_margin_bottom))
	if shown.is_empty():
		top = false
		return
	var low := []
	var y := screen.y * LOW
	for s: Vector2 in sizes:
		y -= s.y
		low.append(Rect2(Vector2(middle - s.x * 0.5, y), s))
		y -= GAP
	var high := []
	y = screen.y * HIGH
	for i in range(sizes.size() - 1, -1, -1):      # up top they read downwards in the same order
		high.push_front(Rect2(Vector2(middle - sizes[i].x * 0.5, y), sizes[i]))
		y += sizes[i].y + GAP
	var seen := faces()
	var here := covered(high if top else low, seen)
	if here > 0.0 and covered(low if top else high, seen) < here:
		top = not top
	elif top and covered(low, seen) == 0.0:
		top = false
	var places: Array = high if top else low
	for i in shown.size():
		var l: Label = shown[i]
		var at: Rect2 = places[i]
		l.set_anchors_preset(Control.PRESET_TOP_LEFT)
		l.custom_minimum_size = Vector2(at.size.x, 0)
		l.position = at.position
		l.size = at.size
