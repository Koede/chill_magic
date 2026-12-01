extends Node
## Autoload "Settings": what you chose in the settings menu (scripts/settings_menu.gd), kept in user://settings.cfg.
## Sound goes through the buses in default_bus_layout.tres; every player the rooms make is put on the right one here.
## While a self-check runs (Slot.testing) nothing is read from or written to your files: everything is at its default.

const PATH := "user://settings.cfg"
const DEFAULTS := {"master": 1.0, "music": 0.8, "ambience": 1.0, "effects": 1.0, "look": 1.0, "invert": false, "quality": 2, "fullscreen": false, "mute": false, "text": 1.0}
const BUSES := {"master": "Master", "music": "Music", "ambience": "Ambience", "effects": "Effects"}
const MOUSE := 0.0025      # radians per mouse pixel at look speed 1
const QUALITY := ["Low", "Medium", "High"]
const AMBIENT := ["rain_", "fire_", "clock_", "sea_", "wind_", "window_", "thunder_", "beam_", "owl_", "foghorn_"]

var values := DEFAULTS.duplicate()

func _enter_tree() -> void:
	get_tree().node_added.connect(_route)

func _ready() -> void:
	if not Slot.testing(self):
		var f := ConfigFile.new()
		if f.load(PATH) == OK:
			read(f)
	for k in BUSES:
		_volume(k)
	if values.fullscreen:
		_window()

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
	save()

func _volume(k: String) -> void:
	var i := AudioServer.get_bus_index(BUSES[k])
	if i < 0:
		return
	var v: float = clampf(values[k], 0.0, 1.0)
	AudioServer.set_bus_mute(i, v <= 0.001 or k == "master" and values.mute)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))

func _window() -> void:
	if Slot.testing(self):      # a test never takes your screen or cursor
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

# turning your head: radians for a mouse movement
func look(relative: Vector2) -> Vector2:
	var k: float = MOUSE * values.look
	return Vector2(relative.x * k, relative.y * k * (-1.0 if values.invert else 1.0))

# the picture quality, for one room and the window it is drawn in (High is the rooms as they are made)
func apply_quality(room: Node) -> void:
	if Slot.grid(room):
		return
	var q: int = values.quality
	var vp := room.get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED if q == 0 else Viewport.MSAA_2X
	vp.scaling_3d_scale = 0.75 if q == 0 else 1.0
	vp.positional_shadow_atlas_size = 2048 if q == 0 else 4096
	for c in room.get_children():
		if c is WorldEnvironment:
			c.environment.ssao_enabled = q == 2
			c.environment.glow_enabled = q > 0

func bus_for(path: String) -> String:
	var file := path.get_file()
	if file.begins_with("music"):
		return "Music"
	for a in AMBIENT:
		if file.begins_with(a):
			return "Ambience"
	return "Effects"

func _route(n: Node) -> void:
	if not (n is AudioStreamPlayer or n is AudioStreamPlayer3D) or n.bus != &"Master":
		return
	n.bus = bus_for(n.stream.resource_path if n.stream != null else "")
