extends Node
## Photo mode, in the circle room: P (or a click of the right stick) lifts every bit of interface off the screen and
## leaves a viewfinder. Mouse and W A S D still move you; the wheel (or Z and X) zooms, comma and full stop tilt, Tab changes
## the look, V softens whatever is behind what you are focused on, F asks them to stand in front of you. E, Space, Enter or
## a click takes the picture; Esc, P or B puts the camera away. The picture is kept in the album (scripts/album.gd), which
## lies on the desk.
##
## Whoever is in the shot notices: they are named in the caption, and they say something. The look is a screen shader
## (shaders/photo_look.gdshader) drawn over the finished picture, so it is in the photograph too.

const Subtitles := preload("res://scripts/subtitles.gd")
var FOV_HOME: float:      # your own everyday view, so a photo's zoom starts from what you play with
	get:
		return Settings.view_fov(68.0)
const FOV_NEAR := 22.0
const FOV_FAR := 85.0
const TILT_MAX := deg_to_rad(20.0)
const SEE := 7.5            # farthest from the lens that one of them counts as in the picture
const EDGE := 0.03          # how far in from the edge of the picture a head must be
const LOOKS := ["Natural", "Warm", "Faded film", "Black and white", "Cool dusk"]
const VIGNETTE := [0.0, 0.25, 0.4, 0.3, 0.3]      # each look's own corners
const WIDEST := 2560        # a bigger window is kept at this width
const KEEP_SECS := 3.0      # how long the picture just taken stays in the corner
const SHOT_KEYS := [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]

const REACT := {
	"elenwe": [
		"Oh. Was I looking? I do hope I was looking.",
		"A likeness of me. Do be kind with it, dear.",
		"I shall remember to blink next time.",
		"Keep that one. I think I smiled in that one.",
		"Hold it a moment longer, next time. I was only just ready.",
	],
	"juniper": [
		"Wait, did I blink? I always blink!",
		"Ooh, that's the good side. Both sides are the good side.",
		"Is my hair doing the thing? It's doing the thing.",
		"One more! One more where I'm not mid-word!",
		"Put it in the book, put it in the book.",
	],
}
# when both are in it: [who, what], in order
const BOTH := [
	[["elenwe", "Do stand still, Juniper."], ["juniper", "I am standing! I am standing so hard!"]],
	[["juniper", "Closer! Squish in!"], ["elenwe", "There is no need to squish. There is a perfectly good gap."]],
	[["elenwe", "All three of us, then. I like that."], ["juniper", "Four, if you count the teapot."]],
	[["juniper", "Say tea! No, say cheese! Say tea and cheese!"], ["elenwe", "I shall say nothing and look serene."]],
]
const SOLO_IN_BED := ["Both of us, and the quilt. That's a good one.", "Keep it by the book where you can find it."]
const DONE := {"elenwe": "I did not think I would like being kept like this. I find I do.", "juniper": "We should fill the whole book! Front to back!"}
const NO_ROOM := "There is not room to stand anyone in front of you here."

var room
var me                      # walker.gd
var album                   # album.gd
var on := false
var look := 0
var soft := false
var tilt := 0.0
var fov_goal := FOV_HOME
var shots := 0              # taken since the camera came out
var taking := false
var last_meta := {}         # what the last picture was
var last_said := ""

var layer := CanvasLayer.new()      # the look, over the picture
var hud_layer := CanvasLayer.new()
var shade := ColorRect.new()
var look_mat := ShaderMaterial.new()
var hud := Control.new()
var info := Label.new()
var keys := Label.new()
var talk := Label.new()
var flash := ColorRect.new()
var print_card := PanelContainer.new()
var print_pic := TextureRect.new()
var print_cap := Label.new()
var hidden := []            # canvas layers put away while the camera is out
var attrs: CameraAttributesPractical
var focus := 3.0
var shutter: AudioStreamWAV
var fade: Tween
var print_t: Tween
var talk_t: Tween

func setup(r, a) -> void:
	room = r
	me = r.player
	album = a
	look = int(album.prefs.get("look", 0))
	soft = bool(album.prefs.get("soft", false))
	shutter = _shutter_sound()
	_ui()

func _ui() -> void:
	layer.layer = 6
	layer.visible = false
	add_child(layer)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	look_mat.shader = load("res://shaders/photo_look.gdshader")
	shade.material = look_mat
	layer.add_child(shade)
	hud_layer.layer = 12
	hud_layer.visible = false
	add_child(hud_layer)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_frame)
	hud_layer.add_child(hud)
	for l in [info, keys, talk]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_stylebox_override("normal", Subtitles.backing(StyleBoxFlat.new()))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_color", Color(0.97, 0.93, 0.84))
		hud.add_child(l)
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info.offset_left = 44
	info.offset_bottom = -34
	info.add_theme_font_size_override("font_size", 18)
	keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	keys.offset_bottom = -34
	keys.add_theme_font_size_override("font_size", 16)
	keys.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	talk.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	talk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	talk.grow_vertical = Control.GROW_DIRECTION_BEGIN
	talk.offset_bottom = -110
	talk.custom_minimum_size = Vector2(700, 0)
	talk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	talk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	talk.add_theme_font_size_override("font_size", 22)
	talk.modulate.a = 0.0
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	# the print that has just come out of the camera, in the corner
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.96, 0.94, 0.89)
	card.set_content_margin_all(8)
	card.content_margin_bottom = 26
	card.shadow_color = Color(0, 0, 0, 0.45)
	card.shadow_size = 10
	print_card.add_theme_stylebox_override("panel", card)
	print_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	print_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	print_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	print_card.offset_right = -44
	print_card.offset_bottom = -60
	print_card.rotation = deg_to_rad(-3.0)
	print_card.pivot_offset = Vector2(120, 90)
	print_card.modulate.a = 0.0
	print_pic.custom_minimum_size = Vector2(240, 150)
	print_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	print_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_card.add_child(print_pic)
	hud.add_child(print_card)

# ---------------------------------------------------------------- keys
func can_start() -> bool:
	if on or taking or room == null or me == null:
		return false
	if get_viewport().has_meta("menu"):
		return false      # the settings screen is up
	var t = room.together
	if t != null and (t.busy or t.menu_open):
		return false
	if me.hands != null and (me.hands.reading != "" or me.hands.nook.fading):
		return false
	if album != null and album.open:
		return false
	return true

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_P and not (on and taking):
		if on:
			leave()
		elif can_start():
			enter()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if not on:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k in SHOT_KEYS:
			snap()
		elif k == KEY_ESCAPE:
			leave()
		elif k == KEY_TAB or k == KEY_BACKSPACE:
			set_look((look + 1) % LOOKS.size())
		elif k == KEY_V:
			set_soft(not soft)
		elif k == KEY_F:
			stand_in()
		elif k == KEY_SLASH:
			tilt = 0.0
		elif k == KEY_G or k == KEY_1 or k == KEY_2 or k == KEY_3 or k == KEY_4 or k == KEY_5 or k == KEY_6:
			pass      # nothing starts a moment, or folds the furniture, from behind the camera
		else:
			return
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_by(-1.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.0)
		elif e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			snap()
		else:
			return
		get_viewport().set_input_as_handled()

func zoom_by(steps: float) -> void:
	fov_goal = clampf(fov_goal * pow(1.12, steps), FOV_NEAR, maxf(FOV_HOME, minf(FOV_FAR, Settings.view_fov(FOV_FAR)) if Settings.values.limit_sides else FOV_FAR))      # zooming out stops at the wide-screen limit too

# ---------------------------------------------------------------- coming out, going away
func enter() -> void:
	on = true
	shots = 0
	hidden = []
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c != layer and c != hud_layer and c.visible:
			hidden.append(c)
			c.visible = false
	layer.visible = true
	hud_layer.visible = true
	fov_goal = me.fov if me.fov > 1.0 else FOV_HOME
	_look_uniforms()
	if soft:
		_dof(true)
	_texts()
	_fade(0.0, 1.0, 0.35)
	if me.hands != null:
		me.hands.sound("cloth_blanket_1.ogg", -26.0)

func leave() -> void:
	if not on:
		return
	on = false
	for c in hidden:
		if is_instance_valid(c):
			c.visible = true
	hidden = []
	layer.visible = false
	hud_layer.visible = false
	_dof(false)
	tilt = 0.0
	Settings.home_view(me, 68.0)
	if me.rotation.z != 0.0 and not me.occupied():
		me.rotation.z = 0.0
	album.save_prefs({"look": look, "soft": soft})
	if shots > 0 and room.folk != null:
		var who := _in_frame_names()
		if who.is_empty():
			who = _near_names()
		if not who.is_empty():
			var one: String = who.pick_random()
			_say(one, DONE[one], true)

func _exit_tree() -> void:
	if on:
		for c in hidden:
			if is_instance_valid(c):
				c.visible = true

func _fade(from: float, to: float, secs: float) -> void:
	if fade != null:
		fade.kill()
	hud.modulate.a = from
	fade = create_tween()
	fade.tween_property(hud, "modulate:a", to, secs)

# ---------------------------------------------------------------- the viewfinder
func set_look(i: int) -> void:
	look = i
	_look_uniforms()
	_texts()

func set_soft(v: bool) -> void:
	soft = v
	_dof(v)
	_texts()

func _look_uniforms() -> void:
	look_mat.set_shader_parameter("look", look)
	look_mat.set_shader_parameter("vignette", VIGNETTE[look])

func _dof(v: bool) -> void:
	if not v or not on:
		me.attributes = null
		attrs = null
		return
	attrs = CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_amount = 0.09
	me.attributes = attrs

func _texts() -> void:
	var zoom: float = FOV_HOME / me.fov if me.fov > 1.0 else 1.0
	var bits := ["%.1f×" % zoom, LOOKS[look]]
	if soft:
		bits.append("soft focus")
	if absf(tilt) > 0.005:
		bits.append("tilt %d°" % roundi(rad_to_deg(tilt)))
	info.text = "   ·   ".join(bits)
	var line := "E snap    wheel zoom    , .  tilt    Tab look    V soft focus    F stand in    P put away"
	if not Input.get_connected_joypads().is_empty():
		line = "A snap    RB zoom in    LB zoom out    Back look    X stand in    B put away"
	keys.text = line

func _draw_frame() -> void:
	var s := hud.size
	var inset := Vector2(s.x * 0.045, s.y * 0.06)
	var arm := minf(s.x, s.y) * 0.05
	var c := Color(1, 1, 1, 0.82)
	var r := Rect2(inset, s - inset * 2.0)
	for corner in [[r.position, 1.0, 1.0], [Vector2(r.end.x, r.position.y), -1.0, 1.0], [Vector2(r.position.x, r.end.y), 1.0, -1.0], [r.end, -1.0, -1.0]]:
		var p: Vector2 = corner[0]
		hud.draw_line(p, p + Vector2(arm * corner[1], 0), c, 2.0, true)
		hud.draw_line(p, p + Vector2(0, arm * corner[2]), c, 2.0, true)
	var faint := Color(1, 1, 1, 0.14)
	for i in [1, 2]:
		var x: float = r.position.x + r.size.x * i / 3.0
		var y: float = r.position.y + r.size.y * i / 3.0
		hud.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), faint, 1.0)
		hud.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), faint, 1.0)
	var mid := s * 0.5
	hud.draw_line(mid + Vector2(-9, 0), mid + Vector2(9, 0), c, 1.5)
	hud.draw_line(mid + Vector2(0, -9), mid + Vector2(0, 9), c, 1.5)

# ---------------------------------------------------------------- each frame
func _process(dt: float) -> void:
	if not on:
		return
	var t = room.together
	if t != null and (t.busy or t.menu_open):      # something has begun that is not a photograph
		leave()
		return
	if me.hands != null and me.hands.reading != "":
		leave()
		return
	var zoom_key := (1.0 if Slot.down(self, KEY_X) or Slot.down(self, KEY_Q) else 0.0) - (1.0 if Slot.down(self, KEY_Z) else 0.0)
	if zoom_key != 0.0:
		zoom_by(zoom_key * dt * 6.0)
	var roll := (1.0 if Slot.down(self, KEY_PERIOD) else 0.0) - (1.0 if Slot.down(self, KEY_COMMA) else 0.0)
	if roll != 0.0:
		tilt = clampf(tilt + roll * dt * 0.45, -TILT_MAX, TILT_MAX)
	me.fov = lerpf(me.fov, fov_goal, 1.0 - exp(-10.0 * dt))
	var base: float = room.together.roll if (t != null and me.occupied()) else 0.0
	me.rotation.z = base + tilt
	if attrs != null:
		_refocus(dt)
	_texts()

func _refocus(dt: float) -> void:
	var from: Vector3 = me.global_position
	var want := 4.5
	var dir: Vector3 = -me.global_basis.z
	if me.sight != null and me.sight.tri != null:
		var hit: Dictionary = me.sight.tri.intersect_ray(from, dir)
		if not hit.is_empty():
			want = from.distance_to(hit.position)
	var size := get_viewport().get_visible_rect().size
	var best := 0.3
	for who in _folk():
		var head: Vector3 = room.together.head_of(who)
		if me.is_position_behind(head):
			continue
		var off: float = (me.unproject_position(head) - size * 0.5).length() / size.y
		if off < best:
			best = off
			want = from.distance_to(head)
	focus = lerpf(focus, clampf(want, 0.3, 14.0), 1.0 - exp(-6.0 * dt))
	attrs.dof_blur_far_distance = focus + 0.35
	attrs.dof_blur_far_transition = maxf(1.2, focus * 1.1)
	attrs.dof_blur_near_distance = maxf(0.1, focus - 0.45)
	attrs.dof_blur_near_transition = maxf(0.3, focus * 0.5)

# ---------------------------------------------------------------- who is in the picture
func _folk() -> Array:
	var out := []
	if room.together == null or room.folk == null:
		return out
	for who in ["elenwe", "juniper"]:
		if room.folk.figures.has(who):
			out.append(who)
	return out

func _in_frame_names() -> Array:
	var size := get_viewport().get_visible_rect().size
	var out := []
	for who in _folk():
		var head: Vector3 = room.together.head_of(who)
		var chest := head - Vector3(0, 0.35, 0)
		for p in [head, chest]:
			if me.is_position_behind(p) or p.distance_to(me.global_position) > SEE:
				continue
			var s: Vector2 = me.unproject_position(p) / size
			if s.x < EDGE or s.x > 1.0 - EDGE or s.y < EDGE or s.y > 1.0 - EDGE:
				continue
			if me.sight != null and not me.sight.clear_line(me.global_position, p, 0.6):
				continue
			out.append(who)
			break
	return out

func _near_names() -> Array:
	var out := []
	for who in _folk():
		if room.together.head_of(who).distance_to(me.global_position) < 4.5:
			out.append(who)
	return out

# F: ask them to stand in front of you, one each side
func stand_in() -> void:
	var t = room.together
	if t == null or room.folk == null or me.up or me.occupied() or (me.hands != null and me.hands.nook.inside):
		_info_line(NO_ROOM)
		return
	var ahead := Vector2(-sin(me.yaw), -cos(me.yaw))
	var right := Vector2(cos(me.yaw), -sin(me.yaw))
	var side := -1.0
	var any := false
	for who in _folk():
		var spot := Vector2()
		var found := false
		for far in [1.7, 1.45, 1.2, 1.0]:
			spot = me.pos + ahead * far + right * side * 0.38
			if me.clear_at(spot):
				found = true
				break
		if found:
			room.folk.pose_for(who, spot)
			any = true
		side = 1.0
	if not any:
		_info_line(NO_ROOM)

func _info_line(text: String) -> void:
	_show_talk(Color(1.0, 0.93, 0.8), text, 3.0)

# ---------------------------------------------------------------- the picture
func snap() -> Dictionary:
	if taking or not on:
		return {}
	taking = true
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c != layer and c != hud_layer and c.visible:      # whatever has turned up since the camera came out
			hidden.append(c)
			c.visible = false
	hud_layer.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	hud_layer.visible = on
	var who := _in_frame_names()
	var meta := _meta(who)
	if img != null:
		img.convert(Image.FORMAT_RGB8)
		if img.get_width() > WIDEST:
			img.resize(WIDEST, roundi(float(img.get_height()) * WIDEST / img.get_width()), Image.INTERPOLATE_LANCZOS)
		meta = album.add(img, meta)
	last_meta = meta
	shots += 1
	_shutter(img, meta)
	if not who.is_empty():
		_react(who)
	taking = false
	return meta

func _meta(who: Array) -> Dictionary:
	var sky = room.get_node_or_null("Sky")
	var rain := 1
	var tod := 0
	var hour := 22.0
	if sky != null:
		rain = sky.rain
		tod = sky.tod
		hour = sky.hour
	var place := ""
	if room.together != null and room.together.in_bed:
		place = "in bed"
	elif me.up:
		place = "up on the gallery"
	elif me.floor_y < -0.3:
		place = "down in the den"
	return {
		"who": who, "rain": rain, "tod": tod, "hour": hour, "look": look, "place": place,
		"zoom": snappedf(FOV_HOME / me.fov, 0.1), "soft": soft,
	}

func _shutter(img: Image, meta: Dictionary) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = shutter
	p.volume_db = -9.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	flash.color.a = 0.85
	create_tween().tween_property(flash, "color:a", 0.0, 0.32)
	if img == null:
		return
	var small := img.duplicate()
	small.resize(320, roundi(320.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	print_pic.texture = ImageTexture.create_from_image(small)
	print_pic.custom_minimum_size = Vector2(240, 240.0 * img.get_height() / img.get_width())
	if print_t != null:
		print_t.kill()
	print_card.modulate.a = 0.0
	print_t = create_tween()
	print_t.tween_property(print_card, "modulate:a", 1.0, 0.25).set_delay(0.2)
	print_t.tween_interval(KEEP_SECS)
	print_t.tween_property(print_card, "modulate:a", 0.0, 0.6)

# whoever is in it says something, one or both of them
func _react(who: Array) -> void:
	for w in who:
		room.together.face(w, "blush", 0.45)
		room.folk.talk(w)
	if who.size() >= 2:
		var pair: Array = BOTH.pick_random()
		_say(pair[0][0], pair[0][1], true)
		get_tree().create_timer(2.4).timeout.connect(func():
			if on:
				_say(pair[1][0], pair[1][1], true))
	else:
		var w: String = who[0]
		if room.together.in_bed:
			_say(w, SOLO_IN_BED.pick_random(), true)
		else:
			_say(w, REACT[w].pick_random(), true)

func _say(who: String, text: String, long := false) -> void:
	last_said = "%s   %s" % [room.NAMES[who], text]
	if on:
		_show_talk(Subtitles.WHO.get(room.NAMES[who], Subtitles.OTHER), last_said, 5.0 if long else 3.5)
	else:
		room.speak_line(room.NAMES[who], text)

func _show_talk(colour: Color, text: String, secs: float) -> void:
	talk.text = text
	talk.add_theme_color_override("font_color", colour)
	if talk_t != null:
		talk_t.kill()
	talk.modulate.a = 1.0
	talk_t = create_tween()
	talk_t.tween_interval(secs)
	talk_t.tween_property(talk, "modulate:a", 0.0, 0.8)

# two short clicks and a settling, made here so no file is needed: a leaf shutter
func _shutter_sound() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.22)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1888
	var low := 0.0
	for i in n:
		var t := float(i) / rate
		var env := 0.0
		for click in [[0.0, 0.010, 0.9], [0.075, 0.016, 0.7]]:
			var d: float = t - click[0]
			if d >= 0.0:
				env += click[2] * exp(-d / click[1] * 3.0)
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.35)      # a little of the top taken off, so it clicks and does not hiss
		var v := clampf((noise * 0.35 + low * 0.65) * env, -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 28000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
