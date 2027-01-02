extends Node
## Autoload "Settings": what you chose in the settings menu (scripts/settings_menu.gd), kept in user://settings.cfg.
## Sound goes through the buses in default_bus_layout.tres; every player the rooms make is put on the right one here.
## While a self-check runs (Slot.testing) nothing is read from or written to your files: everything is at its default.

const Pad := preload("res://scripts/pad.gd")
const PATH := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "music": 0.8, "ambience": 1.0, "effects": 1.0, "look": 1.0, "invert": false, "quality": 2, "fullscreen": false, "mute": false, "text": 1.0, "cozy_mode": false, "season": 0, "fov": 68.0, "limit_sides": true,
	"sway": true, "rumble": true, "flashes": true, "captions": false, "hurry_toggle": false, "frames": 0, "vsync": true, "upscale": 0, "keys": {}}
const BUSES := {"master": "Master", "music": "Music", "ambience": "Ambience", "effects": "Effects"}
const MOUSE := 0.0025      # radians per mouse pixel at look speed 1
const QUALITY := ["Low", "Medium", "High", "Ultra"]      # scripts/render_look.gd
const UPSCALE := ["By itself", "Full size", "Quality", "Balanced", "Fast"]      # smaller drawing brought up by FSR 2
const FRAMES := [0, 30, 60, 90, 120, 144]
const SEASON := ["As the calendar", "Spring", "Summer", "Autumn", "Winter"]      # scripts/weather.gd
const AMBIENT := ["rain_", "fire_", "clock_", "sea_", "wind_", "window_", "thunder_", "beam_", "owl_", "foghorn_"]

const FADE := 1.2          # seconds for one room's air to give way to the next one's
const DOOR_DB := -13.0     # a door, about as loud as every room's own

var values := DEFAULTS.duplicate()
var faders := {}           # bus -> AudioEffectAmplify
var carried := []          # the old room's loops, still heard until the new room's have come up
var captions              # scripts/captions.gd
var ear                   # scripts/ear.gd
var look_after            # scripts/render_look.gd
var door_at := -100000     # when a door was last heard, in ticks

func _enter_tree() -> void:
	get_tree().node_added.connect(_route)

func _ready() -> void:
	look_after = load("res://scripts/render_look.gd").new()      # how finely the picture is made, up to path tracing
	add_child(look_after)
	get_window().window_input.connect(_translate)
	ear = load("res://scripts/ear.gd").new()
	add_child(ear)
	var top := AudioEffectHardLimiter.new()      # a storm, a fire, a bell and a door at once never crackle
	top.ceiling_db = -0.6
	AudioServer.add_bus_effect(0, top)
	captions = load("res://scripts/captions.gd").new()
	add_child(captions)
	get_viewport().size_changed.connect(refresh_view)      # a wider or narrower window changes how far the sides may reach
	for n in ["Ambience", "Music"]:      # how far each is faded while you go through a door (arrived, hush_music)
		faders[n] = AudioEffectAmplify.new()
		AudioServer.add_bus_effect(AudioServer.get_bus_index(n), faders[n])
	if not Slot.testing(self):
		var f := ConfigFile.new()
		if f.load(PATH) == OK:
			read(f)
		elif DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():
			_first_look()
	for a in OS.get_cmdline_user_args():      # for the camera checks, for this run only (never saved)
		if a.begins_with("--fov="):
			values.fov = clampf(a.trim_prefix("--fov=").to_float(), 50.0, 95.0)
		elif a.begins_with("--look="):
			values.quality = clampi(a.trim_prefix("--look=").to_int(), 0, 3)
		elif a == "--nolimitsides":
			values.limit_sides = false
	for k in BUSES:
		_volume(k)
	if values.fullscreen:
		_window()
	_pace()

func read(f: ConfigFile) -> void:
	for k in DEFAULTS:
		var v = f.get_value("settings", k, DEFAULTS[k])
		if typeof(v) == typeof(DEFAULTS[k]):
			values[k] = v

func written() -> ConfigFile:
	var f := ConfigFile.new()
	for k in values:
		f.set_value("settings", k, values[k])
	return f

func save() -> void:
	if not Slot.testing(self):
		written().save(PATH)

func put(k: String, v) -> void:
	values[k] = v
	if BUSES.has(k):
		_volume(k)
	elif k == "mute":
		_volume("master")
	elif k == "fullscreen":
		_window()
	elif k == "frames" or k == "vsync":
		_pace()
	elif k == "fov" or k == "limit_sides":
		refresh_view()
	save()

func _volume(k: String) -> void:
	var i := AudioServer.get_bus_index(BUSES[k])
	if i < 0:
		return
	var v: float = clampf(values[k], 0.0, 1.0)
	AudioServer.set_bus_mute(i, v <= 0.001 or k == "master" and values.mute)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
	if k == "ambience":      # what follows you through a door is the room's air too
		i = AudioServer.get_bus_index("Crossing")
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))

func _window() -> void:
	if Slot.testing(self):      # a test never takes your screen or cursor
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

# Cozy mode: a calm way to be in the castle. No key prompts (what you look at is only named, softly), no nudges
# about secrets, the match burns far longer; nothing is timed. It is only ever turned on by you, in the settings.
func cozy() -> bool:
	return bool(values.get("cozy_mode", false))

# how bright lightning starts: with flashes turned down it is a slow, single glow
func strike() -> float:
	return 1.0 if values.flashes else 0.3

# ---------------------------------------------------------------- keys of your own
# The rooms all listen for the keys they were written with. A key you have moved is turned back into that one on its way in
# (_translate), so nothing else needs to know. What may be moved is settings_menu.gd's MOVABLE.
const KEPT := [KEY_ESCAPE, KEY_F11, KEY_ENTER, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_BACKSPACE]      # never given away

func key_at(key: int) -> int:
	return values.keys.get(key, key)

## give `key`'s work to another: if that one has work of its own, the two change places
func move_key(key: int, to: int) -> bool:
	if KEPT.has(to) or to == KEY_NONE:
		return false
	var was := key_at(key)
	var other := _means(to)
	var keys: Dictionary = values.keys.duplicate()
	keys[key] = to
	if other != KEY_NONE and other != key:
		keys[other] = was
	for k in keys.keys():
		if keys[k] == k:
			keys.erase(k)
	put("keys", keys)
	return true

## which of the rooms' keys this one on the keyboard stands for now
func _means(real: int) -> int:
	for k in values.keys:
		if values.keys[k] == real:
			return k
	return KEY_NONE if values.keys.has(real) else real

func _translate(e: InputEvent) -> void:
	if e is InputEventKey and not values.keys.is_empty() and not e.has_meta("pad") and not e.has_meta("real"):
		e.set_meta("real", e.physical_keycode)
		var k := _means(e.physical_keycode)
		if k != e.physical_keycode:
			e.physical_keycode = k
			e.keycode = k

func key_name(key: int) -> String:
	if Pad.used:
		for a in Pad.BUTTONS:
			if Pad.BUTTONS[a][1] == key and Pad.NAMES.has(a):
				return Pad.NAMES[a]
	var at := key_at(key)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(at) if DisplayServer.get_name() != "headless" else at)

## "E   open the door      F   ask her over", with the keys you use, or the controller's buttons while you hold one
func say_keys(text: String) -> String:
	if values.keys.is_empty() and not Pad.used:
		return text
	var parts := text.split("      ")
	for i in parts.size():
		var p := parts[i]
		if p.length() == 1 and p[0] >= "A" and p[0] <= "Z":
			parts[i] = key_name(p.unicode_at(0))
		elif p.length() > 4 and p.substr(1, 3) == "   " and p[0] >= "A" and p[0] <= "Z":
			parts[i] = key_name(p.unicode_at(0)) + p.substr(1)
	return "      ".join(parts)

# turning your head: radians for a mouse movement
func look(relative: Vector2) -> Vector2:
	var k: float = MOUSE * values.look
	return Vector2(relative.x * k, relative.y * k * (-1.0 if values.invert else 1.0))

# how wide you see. "fov" is the up-and-down view in degrees (68 is how the rooms were made). Past about 2.2 to 1 (an
# ultrawide screen) the sides would stretch and bend, so "limit_sides" keeps the side-to-side view within WIDEST degrees.
const FOV_HOME := 68.0
const WIDEST := 120.0
func view_fov(base: float = FOV_HOME) -> float:
	var v := 2.0 * atan(tan(deg_to_rad(base * 0.5)) * tan(deg_to_rad(values.fov * 0.5)) / tan(deg_to_rad(FOV_HOME * 0.5)))
	v = rad_to_deg(v)
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	if values.limit_sides and size.y > 1.0:
		var cap := rad_to_deg(2.0 * atan(tan(deg_to_rad(WIDEST * 0.5)) / (size.x / size.y)))
		v = minf(v, maxf(cap, 40.0))
	return v

# a camera's everyday view (not a zoom, a telescope or a seat): it keeps its base so a change in settings can reach it
func home_view(cam: Camera3D, base: float = FOV_HOME) -> void:
	cam.set_meta("fov_base", base)
	cam.fov = view_fov(base)
	cam.set_meta("fov_set", cam.fov)

func refresh_view() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.has_meta("fov_base") and absf(cam.fov - float(cam.get_meta("fov_set"))) < 0.01:
		home_view(cam, float(cam.get_meta("fov_base")))

# the picture quality, for the room you are in and the window it is drawn in: scripts/render_look.gd
func apply_quality(room: Node) -> void:
	if not Slot.grid(room) and look_after != null:
		look_after.apply(values.quality)

# how often the picture is drawn
func _pace() -> void:
	if Slot.testing(self) or OS.get_cmdline_args().has("--fixed-fps"):
		return
	Engine.max_fps = values.frames
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)

# the first time the game is opened: what this computer's graphics can carry (High unless it is built in)
func _first_look() -> void:
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: values.quality = 1
		RenderingDevice.DEVICE_TYPE_CPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: values.quality = 0

func bus_for(path: String) -> String:
	var file := path.get_file()
	if file.begins_with("music"):
		return "Music"
	for a in AMBIENT:
		if file.begins_with(a):
			return "Ambience"
	return "Effects"

func _route(n: Node) -> void:
	if not (n is AudioStreamPlayer or n is AudioStreamPlayer3D):
		return
	if n.stream != null:
		var file: String = n.stream.resource_path.get_file()
		if file.begins_with("door_"):
			door_at = Time.get_ticks_msec()
		Pad.felt(file)
		if values.captions and captions != null:
			captions.heard(n, file)
	if n is AudioStreamPlayer3D and ear != null:
		ear.add(n)
	if n.bus != &"Master":
		return
	n.bus = bus_for(n.stream.resource_path if n.stream != null else "")

# ---------------------------------------------------------------- through a door (scripts/loading.gd)
# A looping recording is at the same place in every room that plays it, as though it had never stopped: rooms start
# theirs here.
func clock_at(s: AudioStream) -> float:
	var l := s.get_length() if s != null else 0.0
	return fmod(Time.get_ticks_msec() / 1000.0, l) if l > 0.0 else 0.0

# how loud a player is where you stand
func heard(p: Node) -> float:
	if p is AudioStreamPlayer:
		return p.volume_db
	var cam: Camera3D = p.get_viewport().get_camera_3d()
	if cam == null:
		return -80.0
	var d := maxf(0.01, cam.global_position.distance_to(p.global_position))
	if p.max_distance > 0.0 and d >= p.max_distance:
		return -80.0
	return minf(p.volume_db + linear_to_db(p.unit_size / d), p.max_db) + (linear_to_db(1.0 - d / p.max_distance) if p.max_distance > 0.0 else 0.0)

func _follow(s: AudioStream, db: float, bus: StringName, from := 0.0) -> AudioStreamPlayer:
	var c := AudioStreamPlayer.new()
	c.stream = s
	c.volume_db = db
	c.bus = bus
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(c)
	c.play(from)
	return c

# you are leaving: what can be heard goes with you, short sounds to their end and the room's air until the next room's
# has come up. (The music keeps itself going, music.gd.)
func leaving(scene: Node) -> void:
	for p in scene.find_children("*", "AudioStreamPlayer", true, false) + scene.find_children("*", "AudioStreamPlayer3D", true, false):
		var s: AudioStream = p.stream
		if s == null or s is AudioStreamPolyphonic or not p.playing or p.stream_paused:
			continue
		var db := heard(p)
		if db < -60.0:
			continue
		var c := _follow(s, db, p.bus if p.bus in [&"Music", &"Effects", &"Effects behind"] else &"Crossing", p.get_playback_position())
		c.pitch_scale = p.pitch_scale
		p.stop()
		if s.get("loop") == true or s.get_length() > 12.0 or (s is AudioStreamWAV and s.loop_mode != AudioStreamWAV.LOOP_DISABLED):
			carried.append(c)
		else:
			c.finished.connect(c.queue_free)
	if Time.get_ticks_msec() - door_at > 8000:      # whichever way you went, a door is heard once
		var d := _follow(load("res://audio/door_creak_open.ogg"), DOOR_DB, &"Effects")
		d.finished.connect(d.queue_free)
	faders.Ambience.volume_db = -60.0

# the music dies away before the old room is taken down, and the new room's starts from there
func hush_music() -> void:
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(faders.Music, "volume_db", -60.0, 0.35)
	await t.finished

# the new room is up: its air rises as the old one's falls
func arrived() -> void:
	faders.Music.volume_db = 0.0
	var scene := get_tree().current_scene
	if scene != null:      # 3D players only begin after the room's long first frame: back to the clock, before they are heard
		for p in scene.find_children("*", "AudioStreamPlayer3D", true, false):
			if p.stream != null and p.stream.get("loop") == true and p.playing and not p.stream_paused and not p.stream.resource_path.ends_with("fire_small.ogg"):
				p.seek(clock_at(p.stream))
	var t := create_tween().set_parallel()
	t.tween_method(func(k: float): faders.Ambience.volume_db = linear_to_db(maxf(k, 0.001)), 0.0, 1.0, FADE)
	for c in carried:
		var from := db_to_linear(c.volume_db)
		t.tween_method(func(k: float): c.volume_db = linear_to_db(maxf(from * k, 0.0001)), 1.0, 0.0, FADE)
		t.finished.connect(c.queue_free)
	carried = []
