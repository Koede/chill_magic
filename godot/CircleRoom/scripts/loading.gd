extends CanvasLayer
## The screen you see while a room loads (autoload "Loading"), instead of black. Slot.change_scene goes through here.
## The room's file and its big models load on another thread first, so the little flame keeps moving; the last part,
## when the room puts itself together, holds still for a moment. The very first launch shows art/loading.png, which is
## a still of this same card.

const MODELS := {
	"main": ["CircleRoom", "Elenwe", "Juniper", "BedLinen"],
	"bath": ["LanternBath", "LBTake", "PipeSet"],
}
const NAMES := {"main": "the circle room", "bath": "the Lantern Bath", "observatory": "the observatory", "potion-lab": "the potion lab",
	"greenhouse": "the greenhouse", "garden": "the garden", "library": "the library", "entrance-hall": "the Entrance Hall",
	"dining-hall": "the Grand Dining Hall", "kitchen": "the Kitchen", "laundry": "the Laundry", "infirmary": "the Infirmary",
	"headmaster-office": "the Headmaster's Office", "bell-tower": "the Bell Tower", "boathouse": "the Boathouse", "post-room": "the Post Room", "cove-hut": "the Cove Hut", "rooftops": "the rooftops",
	"fountain-court": "the Fountain Court", "tree-court": "the Tree Court", "apiary-court": "the Apiary Court", "cloister-walk": "the Cloister Walk", "west-corridor": "the West Corridor",
	"lantern-alcoves": "the Lantern Alcoves", "herb-garth": "the Herb Garth", "orchard-court": "the Orchard Court", "founders-court": "the Founders' Court", "washing-court": "the Washing Court",
	"sea-terrace": "the Sea Terrace", "corvain": "Corvain", "cliff-garden": "the Cliff Garden", "moonwell-pavilion": "the Moonwell Pavilion",
	"headmaster": "the Headmaster's Office", "elenwes-room": "Elenwë's room", "common-room": "the Common Room", "rain-room": "the Rain Room", "wine-cellar": "the Wine Cellar",
	"dungeon-archive": "the Dungeon Archive", "catacomb": "the Catacomb Chamber", "tide-cistern": "the Tide Cistern", "deep-stacks": "the Deep Stacks", "bindery": "the Bindery",
	"lecture-hall": "the Lecture Hall", "spell-gallery": "the Spell Practice Gallery", "scriptorium": "the Scriptorium", "attic": "the Attic Loft",
	"library-balcony": "the Top Balcony", "library-restricted": "the Restricted Section", "charms": "Charms and Divination",
	"portrait-hall": "the Portrait Hall", "candle-alcove": "the Candle Alcove", "east-hall": "the East Hall", "lamp-alcove": "the Lamp Alcove", "undercroft": "the Undercroft",
	"whispering-passage": "the Whispering Passage", "hall-of-hours": "the Hall of Hours", "cartographers-room": "the Cartographer's Room", "crooked-stair": "the Crooked Stair", "clerestory-walk": "the Clerestory Walk", "owl-loft": "the Owl Loft", "bell-gallery": "the Bell Gallery", "gull-turret": "the Gull Turret", "pillar-hall": "the Hall of Pillars", "drip-passage": "the Drip Passage", "copyists-chute": "the Copyists' Chute", "trimmers-cell": "the Lamp-Trimmer's Cell", "cartographers-closet": "the Cartographer's Closet", "ringers-nook": "the Ringers' Nook", "green-room": "the Green Room"}

## a picture of each room, by lamplight (art/cards/<room>.jpg, made with scripts/godot/make_cards.py from what_is.gd's
## pictures); a room without one shows the plain card
const CARD := "res://art/cards/%s.jpg"

const TIPS := ["The stove likes a match, and the kettle likes the stove.", "Press T to turn the hour, and R to change the rain.",
	"Hold Esc to leave a long moment.", "Candles can be lit from a match while it still burns.", "Some books are worth tipping."]

var showing := false
var shown_for := ""          # the last room it covered (the self-check reads it)
var back := ColorRect.new()
var art := ColorRect.new()        # the picture behind it all (shaders/loading_card.gdshader)
var _art_t := -1.0                # seconds since its picture was put up, -1 with none
var flame := ColorRect.new()      # the 2D candle flame (shaders/loading_flame.gdshader)
var candle := Control.new()
var name_ := Label.new()
var words := Label.new()
var tip := Label.new()
var line := Control.new()         # how far the loading has got
var progress := 0.0
var _shown := 0.0
var _t := 0.0
var _kept := []              # holds the loaded models until the room has taken them
var slipping := false        # going through an open arch: no card, the last frame held for a moment (slip)
var _asked := {}             # paths asked for on a thread and not yet taken (ask, got)
var _spare := []             # what forget let go of, held one room longer
var _held: CanvasLayer       # the frame held on screen while an arch's room puts itself together

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	back.color = Color(0.075, 0.052, 0.04)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var am := ShaderMaterial.new()
	am.shader = load("res://shaders/loading_card.gdshader")
	art.material = am
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.visible = false
	back.add_child(art)
	_place(candle, -40, 40, -22, 96)
	candle.draw.connect(_draw_candle)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/loading_flame.gdshader")
	flame.material = m
	_place(flame, -150, 150, -245, 55)      # the wick sits 0.74 of the way down: the top of the candle
	_words(name_, "Wrenhaven", 44, Color(0.97, 0.89, 0.72), 136, "res://art/fonts/IMFellEnglish-Regular.ttf")
	_words(words, "", 22, Color(0.88, 0.80, 0.66), 186, "res://art/fonts/EBGaramond-Italic-Variable.ttf")
	_place(line, -150, 150, 230, 234)
	line.draw.connect(func():
		line.draw_rect(Rect2(0, 1, line.size.x, 1), Color(0.6, 0.45, 0.25, 0.35))
		line.draw_rect(Rect2(line.size.x * 0.5 * (1.0 - _shown), 0.5, line.size.x * _shown, 2), Color(1.0, 0.76, 0.42, 0.95)))
	_words(tip, "", 19, Color(0.74, 0.66, 0.53), 270, "res://art/fonts/EBGaramond-Variable.ttf")
	visible = false

# somewhere on the card, measured from the middle of the screen
func _place(c: Control, left: float, right: float, top: float, bottom: float) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.offset_left = left
	c.offset_right = right
	c.offset_top = top
	c.offset_bottom = bottom
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(c)

func _words(l: Label, text: String, size: int, colour: Color, top: float, font: String) -> void:
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	if ResourceLoader.exists(font):
		l.add_theme_font_override("font", load(font))
	_place(l, -480, 480, top - size, top + size)

# a stub of wax with a pool on top and a run down one side, in a brass dish
func _draw_candle() -> void:
	var wax := Color(0.86, 0.76, 0.56)
	var dark := Color(0.42, 0.30, 0.20)
	for i in 48:      # shaded from side to side, lit from above
		var x := 16.0 + i
		var k := sin(PI * (i + 0.5) / 48.0)
		candle.draw_rect(Rect2(x, 26, 1.5, 62), dark.lerp(wax, k * 0.9))
		candle.draw_rect(Rect2(x, 26, 1.5, 14), Color(1.0, 0.66, 0.32, 0.30 * k))
	candle.draw_set_transform(Vector2(40, 26), 0.0, Vector2(1.0, 0.24))
	candle.draw_circle(Vector2.ZERO, 24.0, wax.lightened(0.12))
	candle.draw_circle(Vector2.ZERO, 17.0, Color(1.0, 0.82, 0.50))
	candle.draw_set_transform(Vector2.ZERO)
	candle.draw_rect(Rect2(24, 27, 7, 22), wax.lightened(0.06))
	candle.draw_circle(Vector2(27.5, 50), 4.5, wax.lightened(0.06))
	candle.draw_set_transform(Vector2(40, 90), 0.0, Vector2(1.0, 0.22))
	candle.draw_circle(Vector2.ZERO, 40.0, Color(0.46, 0.32, 0.13))
	candle.draw_circle(Vector2(0, -8), 32.0, Color(0.66, 0.49, 0.21))
	candle.draw_set_transform(Vector2.ZERO)

func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	var m := flame.material as ShaderMaterial
	var flick := 0.93 + 0.05 * sin(_t * 11.0) + 0.04 * sin(_t * 23.7 + 1.3) + 0.03 * sin(_t * 4.1)
	m.set_shader_parameter("t", _t)
	m.set_shader_parameter("flicker", clampf(flick, 0.8, 1.05))
	candle.modulate = Color(1, 1, 1).darkened((1.0 - flick) * 0.6)
	if _art_t >= 0.0:      # it comes up over the plain card, so nothing jumps, and drifts while you wait
		_art_t += minf(dt, 0.05)      # (a held frame must not make it jump either)
		var am := art.material as ShaderMaterial
		am.set_shader_parameter("shown", smoothstep(0.0, 0.45, _art_t) * (0.97 + 0.05 * (flick - 0.93)))
		am.set_shader_parameter("drift", 1.0 - exp(-_art_t / 14.0))
		am.set_shader_parameter("screen", art.size)
	_shown = move_toward(_shown, progress, dt * 1.6)
	line.queue_redraw()

# For self-checks. Loading takes real time and a check's clock runs far faster, so they wait by the wall clock: until
# `arrived` says so and the card has gone, for at most `limit` real seconds.
func wait_for(arrived: Callable, limit := 90.0) -> bool:
	var tree := get_tree()
	var until := Time.get_ticks_msec() + int(limit * 1000.0)
	while showing or not arrived.call():
		if Time.get_ticks_msec() > until:
			return false
		await tree.process_frame
	return true

func _exit_tree() -> void:
	_spare.clear()

# --- loading on a thread, shared by the card (go), an arch (slip) and what is seen through an arch (glimpse.gd)

## start loading `path` on another thread, once, unless it is already asked for. Without a screen (the headless checks)
## it is loaded here and now: the stand-in renderer there keeps its meshes in a list only one thread may touch, and a
## room being built while a model loads beside it would tangle them
func ask(path: String) -> void:
	if _asked.has(path) or not ResourceLoader.exists(path):
		return
	if DisplayServer.get_name() == "headless":
		_asked[path] = load(path)
	elif ResourceLoader.load_threaded_request(path) == OK:
		_asked[path] = true

## has it finished (or failed, or was never asked)? Never waits
func done(path: String) -> bool:
	return not _asked.has(path) or not _asked[path] is bool or ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS

## what was loaded for `path` (once it is done; a path never asked is loaded here and now)
func got(path: String) -> Resource:
	if not _asked.has(path):
		return load(path) if ResourceLoader.exists(path) else null
	var was = _asked[path]
	_asked.erase(path)
	return ResourceLoader.load_threaded_get(path) if was is bool else was

## let go of what was asked for and is no longer wanted (a room you did not go on to), once its thread is done. Held
## until the next time: a model just taken from its thread still has its meshes to be made on this one, and dropped at
## once it would free them half made (and the renderer would hand their places to others)
func forget(keep: Array) -> void:
	_spare.clear()
	for p in _asked.keys():
		if not p in keep and done(p):
			_spare.append(got(p))

## a room's scene and its model, in that order
func wanted(path: String) -> Array:
	var id := path.get_file().get_basename()
	var out := [path]
	for m in MODELS.get(id, [id] if path.contains("/wings/") else []):
		var file := "res://model/%s%s.glb" % ["wings/" if path.contains("/wings/") else "", m]
		if ResourceLoader.exists(file):
			out.append(file)
	return out

## wait (a frame at a time) for all of them, keeping them in _kept; `progress` follows
func _fetch(paths: Array) -> void:
	var tree := get_tree()
	for w in paths:
		ask(w)
	for i in paths.size():
		var w: String = paths[i]
		var part := []
		while _asked.get(w) is bool and ResourceLoader.load_threaded_get_status(w, part) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			progress = maxf(progress, 0.9 * (i + float(part[0] if not part.is_empty() else 0.0)) / paths.size())
			await tree.process_frame
		progress = maxf(progress, 0.9 * (i + 1.0) / paths.size())
		_kept.append(got(w))

## what the card calls a room: its name in NAMES, else its own title in data/castle.json ("The Study" -> "the Study")
func name_of(id: String) -> String:
	if NAMES.has(id):
		return NAMES[id]
	var castle = JSON.parse_string(FileAccess.get_file_as_string("res://data/castle.json"))
	var title := str(castle.rooms.get(id, {}).get("title", "")) if castle is Dictionary and castle.has("rooms") else ""
	if title == "":
		return "the next room"
	return "the " + title.substr(4) if title.begins_with("The ") else title

func _picture(id: String) -> void:
	art.visible = false
	_art_t = -1.0
	if DisplayServer.get_name() == "headless" or not ResourceLoader.exists(CARD % id):      # (nobody to see it, and the stand-in renderer is shy of threads: ask)
		return
	var t: Texture2D = load(CARD % id)
	if t == null:
		return
	var am := art.material as ShaderMaterial
	am.set_shader_parameter("pic", t)
	am.set_shader_parameter("pic_size", t.get_size())
	am.set_shader_parameter("shown", 0.0)
	art.visible = true
	_art_t = 0.0

func go(path: String) -> void:
	if showing or slipping:
		return
	showing = true
	var id := path.get_file().get_basename()
	shown_for = id
	words.text = "On the way to %s..." % name_of(id)
	_picture(id)
	back.modulate.a = 1.0
	progress = 0.0
	_shown = 0.0
	tip.text = TIPS.pick_random()
	visible = true
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame      # it is on screen now
	if tree.current_scene != null:
		Settings.leaving(tree.current_scene)
	tree.paused = true            # nothing can be touched in the room you are leaving
	# the card keeps loading on a thread, headless too: loading the next room here and now (ask) left the process
	# spinning at exit in --bathsteps-test, where Backspace goes back to the circle room
	var wanted_ := wanted(path)
	for w in wanted_:
		ResourceLoader.load_threaded_request(w)
	for i in wanted_.size():
		var w: String = wanted_[i]
		var part := []
		while ResourceLoader.load_threaded_get_status(w, part) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			progress = maxf(progress, 0.9 * (i + float(part[0] if not part.is_empty() else 0.0)) / wanted_.size())
			await tree.process_frame
		progress = maxf(progress, 0.9 * (i + 1.0) / wanted_.size())
		_kept.append(ResourceLoader.load_threaded_get(w))
	await Settings.hush_music()
	tree.paused = false
	var scene: PackedScene = _kept[0]
	if scene == null:
		push_error("loading: could not load " + path)
	else:
		# at Ultra the room is first read for the path tracer, and that goes several times quicker while nothing is drawn
		get_viewport().disable_3d = DisplayServer.get_name() != "headless" and Settings.values.quality >= 3 and Settings.look_after != null and Settings.look_after.traces()
		tree.change_scene_to_packed(scene)
		for i in 4:
			await tree.process_frame
		await _settle()
	progress = 1.0
	_kept.clear()
	Settings.arrived()
	var fade := create_tween()
	fade.tween_property(back, "modulate:a", 0.0, 0.35)
	await fade.finished
	visible = false
	showing = false

## a room's first frames are long ones: the card makes its shaders ready, and at Ultra its light is read (render_look.gd).
## They pass behind the card, for as long as they last, up to a limit: a slow computer is not kept waiting for ever
func _settle() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var look = Settings.look_after
	var vp := get_viewport()
	var from := Time.get_ticks_msec()
	while look != null and look.reader != null and is_instance_valid(look.reader) and not look.reader.ready_to_trace and Time.get_ticks_msec() - from < 20000:
		look.reader.hurry = true
		await get_tree().process_frame
	if look != null and look.reader != null and is_instance_valid(look.reader):
		look.reader.hurry = false
	vp.disable_3d = false
	from = Time.get_ticks_msec()
	var even := 0
	while even < 5 and Time.get_ticks_msec() - from < 5000:
		var a := Time.get_ticks_msec()
		await get_tree().process_frame
		even = even + 1 if Time.get_ticks_msec() - a < 70 and (look == null or look.settled()) else 0

## Through an open arch (arch_way.gd): no card and no fade. The next room has been loading on a thread since you came into
## this one, so all that is left is for it to put itself together; for that moment the last frame of this room is held
## on screen, and then let go. Its sounds go on with you as through a door, without the creak.
func slip(path: String) -> void:
	if showing or slipping:
		return
	slipping = true
	_kept.clear()
	var tree := get_tree()
	_hold(tree.root)
	if tree.current_scene != null:
		var heard := Settings.door_at
		Settings.door_at = Time.get_ticks_msec()      # an arch has no door to be heard
		Settings.leaving(tree.current_scene)
		Settings.door_at = heard
	tree.paused = true
	await _fetch(wanted(path))
	tree.paused = false
	var scene: PackedScene = _kept[0]
	if scene == null:
		push_error("loading: could not load " + path)
	else:
		tree.change_scene_to_packed(scene)
		for i in 3:
			await tree.process_frame
	_kept.clear()
	Settings.arrived()
	if _held != null:
		_held.queue_free()
		_held = null
	slipping = false

# the frame on screen now, kept there above the rooms (below this card) until let go
func _hold(vp: Viewport) -> void:
	var img: Image = vp.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if img == null or img.is_empty():
		return
	_held = CanvasLayer.new()
	_held.layer = 119
	_held.process_mode = Node.PROCESS_MODE_ALWAYS
	var still := TextureRect.new()
	still.texture = ImageTexture.create_from_image(img)
	still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	still.stretch_mode = TextureRect.STRETCH_SCALE
	still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held.add_child(still)
	add_child(_held)
