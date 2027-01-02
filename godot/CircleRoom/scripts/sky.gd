extends Node
## Weather and the hour in the circle room, as in web/bedroom/playable.html: drizzle, steady rain or storm; night, dawn
## and golden hour, with the clock running (an hour takes 75 s). Feeds the window panes, the daylight, the lanterns, the
## painted roof, the sky over the open roof and the 3D world outside (scripts/outside.gd), and how the weather sounds.
## T sets the hour, R changes the rain, H holds the clock or lets it run.

const Weather := preload("res://scripts/weather.gd")      # the castle's one sky: this room's rain and hour go with you
const RAIN := [0.25, 0.6, 1.0]
const RAIN_NAMES := ["drizzle", "steady rain", "storm"]
const TOD := ["night", "dawn", "golden hour"]
const HOUR_AT := [22.0, 6.5, 17.5]
const HOUR_SECONDS := 75.0
const PARALLAX := 0.12
const TURN := deg_to_rad(55.0)      # turns the room so the big bay faces out the way the headland's own big window does
# The weather's sound, all of it under "Wrenhaven, Quietly" (music.gd). Volumes in dB.
# What each recording of drizzle, steady rain and storm is turned by, over the layer's own steady level:
const RAIN_TRIM := [-6.0, 0.0, 2.0]
const WINDOW_TRIM := [-4.0, 0.0, 4.0]
const OPEN_DB := -11.0       # the rain heard in the open, with the roof wound right back
const CURTAIN_DB := -9.0     # what drawn curtains take off the big bay's patter
const WIND_DB := -20.0       # the storm's wind (and 4 dB more with the roof open)
const RATTLE_DB := -14.0     # a gust shaking a window
const THUNDER_DB := {"near": -12.0, "mid": -14.0, "far": -16.0}
const THUNDER_AFTER := [3.0, 10.0]      # seconds after the flash (design bible section 10): the nearer, the sooner

var rain := 1
var tod := 0
var hour := 22.0
var run := true
var rain_level := 0.6
var gold := 0.0
var dawn := 0.0
var gold_t := 0.0
var dawn_t := 0.0
var flash := 0.0
var ext_k := 0.0      # whether the 3D world shows behind the glass: from the first frame it is drawn
var met := false      # the world outside has been put straight to this hour and weather

var room: Node3D
var outside: SubViewport
var dome := MeshInstance3D.new()
var dome_m := ShaderMaterial.new()
var panes := []             # [mesh instance, material]
var env: Environment
var daylight: SpotLight3D
var night_lamps := []       # [entry of room.lamps, its brightness at night]
var roof_mats := []         # [material, its glow as exported]
var rain_sounds := []       # {at: [drizzle, steady, storm players], db: its steady volume, window, bay}
var open_air := []          # the rain heard in the open: [drizzle, steady, storm players]
var wind: AudioStreamPlayer
var thunder := []           # claps on their way: [seconds still to go, "near", "mid" or "far"]
var claps := 0              # thunder heard so far (for the checks)
var _next_rattle := 8.0
var other_light := Vector3()      # the room's ambient light that does not come from the sky
var note := Label.new()
var note_t := 0.0
var t := 0.0
var _flash2 := 0.0
var _next_flash := 12.0
var _said_tod := 0
var _said_rain := 1
var _nights := -1

func setup(r: Node3D) -> void:
	room = r
	process_priority = 100      # after the walker has moved the eye
	var fix = load("res://scripts/room_fix.gd").new()
	add_child(fix)
	fix.setup(room)
	outside = load("res://scripts/outside.gd").new()
	add_child(outside)
	for c in room.get_children():
		if c is WorldEnvironment:
			env = c.environment
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(i)
			if m is ShaderMaterial and m.shader.resource_path.ends_with("window.gdshader"):
				m.set_shader_parameter("ext_tex", outside.get_texture())
				m.set_shader_parameter("film_exposure", env.tonemap_exposure)
				panes.append([mi, m])
	_dome()
	_lights()
	_roof()
	_weather_sounds()
	_take_clock()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(note)
	note.position = Vector2(24, 96)
	note.modulate.a = 0.0
	note.add_theme_font_size_override("font_size", 20)
	note.add_theme_color_override("font_shadow_color", Color.BLACK)
	note.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	_from_castle()

## the sky as it is in the rest of the castle, when you come back to the room from it (scripts/weather.gd)
var _arrived := false     # came in from another room: keep.gd's saved sky gives way to the castle's on the first frame
func _from_castle() -> void:
	if not Weather.live(self):
		return
	_arrived = true
	recall(Weather.hour(self), Weather.CIRCLE_RAIN[Weather.kind(self)], Weather.running(self))

## and the other way: this room's hour, rain and clock are the castle's, and snow lies on the headland in winter
var _season := ""
var snow_cover: ShaderMaterial
var flakes: CPUParticles3D
func _to_castle(dt: float) -> void:
	if _arrived:
		_arrived = false
		recall(Weather.hour(self), Weather.CIRCLE_RAIN[Weather.kind(self)], Weather.running(self))
		snap()
	Weather.tick(self, dt)
	if absf(Weather.hour(self) - hour) > 0.01 or Weather.running(self) != run:
		Weather.set_hour(self, hour)
		if Weather.running(self) != run:
			Weather.set_run(self, run)
	if Weather.CIRCLE_RAIN[Weather.kind(self)] != rain:
		Weather.set_kind(self, Weather.FROM_CIRCLE[rain])
	var season := Weather.season(self)
	if season != _season:
		_season = season
		_winter(season == "winter")
	if snow_cover != null:
		snow_cover.set_shader_parameter("cover", Weather.snow(self))
	if flakes != null:
		flakes.emitting = Weather.kind(self) == "snow"
		flakes.global_position = outside.cam.global_position + Vector3(0, 3.0, 0)

func _winter(on: bool) -> void:
	if snow_cover == null:
		snow_cover = ShaderMaterial.new()
		snow_cover.shader = load("res://shaders/snow_cover.gdshader")
		snow_cover.set_shader_parameter("grain", 0.6)
		flakes = preload("res://scripts/weather_room.gd")._flakes(14.0, 1600)
		flakes.scale_amount_max = 2.2
		outside.add_child(flakes)
	for g in outside.find_children("*", "GeometryInstance3D", true, false):
		if (g is MeshInstance3D or g is MultiMeshInstance3D) and preload("res://scripts/weather_room.gd")._takes_snow(g):
			g.material_overlay = snow_cover if on else null

# the castle's clock (castle_time.gd) is where the hour lives between rooms: this room takes it up as it opens, and from
# then on keeps it, the T and H keys included
func _take_clock() -> void:
	var c: Dictionary = CastleTime.at(self)
	hour = c.hour
	run = c.run
	_hour_targets()
	gold = gold_t
	dawn = dawn_t
	_said_tod = tod
	CastleTime.drive(self)

func _dome() -> void:
	var s := SphereMesh.new()      # a whole ball: Godot closes a half ball with a flat lid, which would lie across the room
	s.radius = 30.0
	s.height = 60.0
	dome_m.shader = load("res://shaders/roof_sky.gdshader")
	dome_m.render_priority = -10
	dome_m.set_shader_parameter("ext_tex", outside.get_texture())
	dome_m.set_shader_parameter("rain_tex", _streaks())
	dome_m.set_shader_parameter("film_exposure", env.tonemap_exposure)
	dome.mesh = s
	dome.material_override = dome_m
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.position = Vector3(room.data.centre[0], 3.0, room.data.centre[2])
	dome.visible = false
	add_child(dome)

# the falling rain seen through the open roof: 420 short streaks on a picture that wraps
func _streaks() -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 420:
		var x := rng.randf() * 256.0
		var y := rng.randf() * 256.0
		var length := rng.randf_range(8, 26)
		var a := rng.randf_range(0.12, 0.5)
		for k in int(length):
			img.set_pixel(posmod(int(x - k * 0.06), 256), posmod(int(y) + k, 256), Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

func _lights() -> void:
	for l in room.find_children("*", "SpotLight3D", true, false):
		if daylight == null:
			daylight = l
	for e in room.lamps:      # the two lanterns and the string of bulbs burn low by day
		var l: OmniLight3D = e[0]
		if is_equal_approx(l.omni_range, 5.5) or (is_equal_approx(l.omni_range, 7.0) and l.shadow_enabled):
			night_lamps.append([e, e[1]])
	for l in room.data.lights:
		if l.type == "ambient" and l.color[2] < l.color[0]:
			other_light += room.v3(l.color) * l.intensity
		elif l.type == "hemisphere":
			other_light += (room.v3(l.color) + room.v3(l.ground)) * 0.5 * l.intensity

# the painted constellations on the sloping roof
func _roof() -> void:
	for p in room.data.parts:
		if p.name != "sky":
			continue
		for move in p.moves:
			if not room.nodes.has(move.node):
				continue
			var n: Node = room.nodes[move.node]
			var meshes := n.find_children("*", "MeshInstance3D", true, false)
			if n is MeshInstance3D:
				meshes.append(n)
			for mi in meshes:
				var m = mi.get_active_material(0)
				if m is BaseMaterial3D and m.emission_enabled and m.emission_texture != null and not roof_mats.any(func(r): return r[0] == m):
					roof_mats.append([m, m.emission_energy_multiplier])

func set_rain(i: int) -> void:
	rain = i
	if i == 2:
		_next_flash = minf(_next_flash, 4.0)

func set_tod(i: int) -> void:
	hour = HOUR_AT[i]
	_hour_targets()
	tod = i

static func _bump(a: float, b: float, c: float, d: float, x: float) -> float:
	return smoothstep(0.0, 1.0, clampf((x - a) / (b - a), 0.0, 1.0)) * (1.0 - smoothstep(0.0, 1.0, clampf((x - c) / (d - c), 0.0, 1.0)))

func _hour_targets() -> void:
	dawn_t = _bump(4.5, 6.2, 7.6, 9.6, hour)
	gold_t = _bump(8.6, 11.0, 17.2, 20.4, hour)
	tod = 1 if dawn_t > 0.5 else (2 if gold_t > 0.5 else 0)

func mood() -> String:
	if tod == 2:
		return "golden"
	if rain == 2:
		return "storm"
	return "rain" if rain >= 1 or tod == 1 else "night"

# as it was when you left (keep.gd): there at once, and nobody remarks on it as a change
func recall(at: float, weather: int, flows: bool) -> void:
	hour = fposmod(at, 24.0)
	set_rain(clampi(weather, 0, RAIN.size() - 1))
	run = flows
	_hour_targets()
	gold = gold_t
	dawn = dawn_t
	rain_level = RAIN[rain]
	_said_tod = tod
	_said_rain = rain
	met = false

# jump straight to the weather and hour asked for (the checks use this)
func snap() -> void:
	gold = gold_t
	dawn = dawn_t
	rain_level = RAIN[rain]
	ext_k = 1.0
	t = maxf(t, 3.0)
	outside.set_mood(mood())
	outside._ease(1000.0)

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if room.player.occupied() or (room.together != null and room.together.menu_open):
		return
	var says := ""
	match e.physical_keycode:
		KEY_T:
			set_tod((tod + 1) % 3)
			says = TOD[tod]
		KEY_R:
			set_rain((rain + 1) % 3)
			says = RAIN_NAMES[rain]
		KEY_H:
			run = not run
			says = "time flows" if run else "time held"
		KEY_Y:
			says = Weather.next_season(self)
		_:
			return
	note.text = says
	note_t = 2.5

func _process(dt: float) -> void:
	t += dt
	note_t = maxf(0.0, note_t - dt)
	note.modulate.a = clampf(note_t, 0.0, 1.0)
	if run:
		hour = fmod(hour + dt / HOUR_SECONDS, 24.0)
		_hour_targets()
	CastleTime.follow(self, hour, run)
	rain_level = _ease(rain_level, RAIN[rain], 0.5, dt)
	gold = _ease(gold, gold_t, 0.45, dt)
	dawn = _ease(dawn, dawn_t, 0.45, dt)
	if rain == 2:
		_next_flash -= dt
		if _next_flash < 0.0:
			_next_flash = randf_range(9, 24)
			flash = Settings.strike()
			_clap()
			_remark("thunder")
			_flash2 = 0.22 if randf() < 0.6 and Settings.values.flashes else 0.0
	if _flash2 > 0.0:
		_flash2 -= dt
		if _flash2 <= 0.0:
			flash = 0.8
	flash = maxf(0.0, flash - dt * (7.0 if flash > 0.5 else 2.2))
	_company()
	_room_light()
	_weather_mix(dt)
	_outside(dt)
	_to_castle(dt)

# as in the web room: one of them remarks on a change in the weather or the hour, and a night's sleep ends at dawn in drizzle
func _company() -> void:
	var them = room.together
	if them == null:
		return
	var nights := int(them.memory.get("nights", 0))
	if _nights >= 0 and nights > _nights:
		set_tod(1)
		set_rain(0)
		_said_tod = tod
		_said_rain = rain
	_nights = nights
	if tod != _said_tod:
		_said_tod = tod
		_remark(["night", "dawn", "gold"][tod])
	if rain != _said_rain:
		_said_rain = rain
		_remark("storm" if rain == 2 else ("weather.rain" if rain == 1 else "weather.drizzle"))

func _remark(what: String) -> void:
	if room.together != null and room.together.has_method("noticed"):
		room.together.noticed(what)

static func _ease(a: float, b: float, k: float, dt: float) -> float:
	return a + (b - a) * (1.0 - exp(-k * dt))

# three.js colours are linear; Godot's light colours are written as on screen
static func _lin(r: float, g: float, b: float) -> Color:
	return Color(r, g, b).linear_to_srgb()

func _room_light() -> void:
	var r := rain_level
	var g := gold
	var w := dawn
	var dim := 1.0 - 0.55 * r
	if daylight != null:
		daylight.light_color = _lin(lerpf(lerpf(0.42, 1.0, g), 0.9, w), lerpf(lerpf(0.6, 0.62, g), 0.7, w), lerpf(lerpf(0.95, 0.3, g), 0.76, w))
		daylight.light_energy = (lerpf(lerpf(24.0, 420.0, g), 330.0, w) * dim + flash * 1600.0) / PI * room.LAMP
	var strength := lerpf(lerpf(0.13, 0.5, g), 0.85, w) * dim + flash * 1.2
	var sum: Vector3 = (Vector3(lerpf(lerpf(0.36, 0.8, g), 0.66, w), lerpf(lerpf(0.45, 0.55, g), 0.56, w), lerpf(lerpf(0.6, 0.42, g), 0.64, w)) * strength + other_light) * room.BOUNCE / PI
	env.ambient_light_color = _lin(sum.x, sum.y, sum.z)
	var night := 1.0 - 0.75 * maxf(g, w)
	for e in night_lamps:
		e[0][1] = e[1] * night
	var stars := (1.25 - 0.55 * r) * (1.0 - 0.93 * g) * (1.0 - 0.88 * w) * (1.0 + 0.06 * sin(t * 1.7))
	var paint := _lin(lerpf(lerpf(0.075, 0.34, g), 0.46, w), lerpf(lerpf(0.1, 0.3, g), 0.42, w), lerpf(lerpf(0.23, 0.5, g), 0.6, w))
	for m in roof_mats:
		m[0].emission_energy_multiplier = m[1] * stars / 0.92
		m[0].albedo_color = paint
	# the stars over the open roof (together_more.gd) pale with cloud and daylight
	if room.together != null and room.together.get("stars") != null:
		var sm: ShaderMaterial = room.together.stars.multimesh.mesh.material
		sm.set_shader_parameter("strength", 2.5 * (1.0 - maxf(g, w)) * clampf(1.3 - 1.4 * r, 0.2, 1.0))

# ---------------------------------------------------------------- how the weather sounds
# The room's own steady loops (room.gd: the slates overhead and the windows) each get a drizzle and a storm recording
# beside them, and the rain level fades between the three. This runs before the kitchen is built, so the new players move
# with the window they belong to.
func _weather_sounds() -> void:
	var base := []
	for c in room.get_children():
		if (c is AudioStreamPlayer or c is AudioStreamPlayer3D) and c.stream != null and c.stream.resource_path.get_file().begins_with("rain_"):
			base.append(c)
	for c in base:
		adopt(c, c is AudioStreamPlayer3D, c is AudioStreamPlayer)
	for file in ["rain_ambient_drizzle", "wings/rain/rain_ambient_steady", "wings/rain/rain_ambient_storm"]:
		open_air.append(_ambient(file))
	wind = _ambient("wind_storm")
	_weather_mix(0.0)

# one steady loop, to follow the weather from now on (bubble_kitchen.gd hands over its own). `opens`: a roof that winds back
func adopt(c: Node, window: bool, opens := false) -> void:
	if c.has_meta("weather"):
		return
	c.set_meta("weather", true)
	c.bus = &"Ambience"
	var files := ["wings/rain/rain_window_drizzle", "", "wings/rain/rain_window_storm"] if window else ["wings/rain/rain_roof_slate_drizzle", "", "rain_roof_slate_storm"]
	var three := [null, c, null]
	for i in [0, 2]:
		var p: Node = c.duplicate(0)
		p.stream = _looping(files[i])
		c.get_parent().add_child(p)
		three[i] = p
	rain_sounds.append({"at": three, "db": c.volume_db, "window": window, "opens": opens, "bay": c.get_meta("bay", false)})

func _looping(file: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % file)
	s.loop = true
	return s

func _ambient(file: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _looping(file)
	p.volume_db = -80.0
	room.add_child(p)
	return p

# how much of the drizzle, the steady and the storm recording to hear at this rain level
static func rain_shares(r: float) -> Array:
	var light := clampf((RAIN[1] - r) / (RAIN[1] - RAIN[0]), 0.0, 1.0)
	var heavy := clampf((r - RAIN[1]) / (RAIN[2] - RAIN[1]), 0.0, 1.0)
	return [light, 1.0 - light - heavy, heavy]

# one loop at a share of its volume; a silent one rests
func _share(p: Node, share: float, db: float) -> void:
	var on := share > 0.001
	if on:
		p.volume_db = db + 10.0 * log(share) / log(10.0)      # shares of power, so a cross-fade keeps its loudness
	if not p.has_meta("begun"):      # once: a paused player says it is not playing, so asking that would start it over and over
		p.set_meta("begun", true)
		if not p.playing:
			p.play(Settings.clock_at(p.stream))
	if p.stream_paused == on:
		p.stream_paused = not on
		if on:      # back in step with the castle's clock, as every loop is, not from where it rested
			p.seek(Settings.clock_at(p.stream))

func _weather_mix(dt: float) -> void:
	var shares := rain_shares(rain_level)
	var open: float = clampf(room.parts.sky.t, 0.0, 1.0)
	var drawn: float = clampf(room.parts.shut.t, 0.0, 1.0)
	for s in rain_sounds:
		for i in 3:
			if s.window:
				_share(s.at[i], shares[i], s.db + WINDOW_TRIM[i] + (CURTAIN_DB * drawn if s.bay else 0.0))
			else:      # the slates stop drumming as the roof winds open
				_share(s.at[i], shares[i] * (1.0 - open if s.opens else 1.0), s.db + RAIN_TRIM[i])
	for i in open_air.size():
		_share(open_air[i], shares[i] * open, OPEN_DB + RAIN_TRIM[i])
	_share(wind, shares[2], WIND_DB + 4.0 * open)
	# a gust rattles one of the windows
	if shares[2] > 0.5:
		_next_rattle -= dt
		if _next_rattle < 0.0:
			_next_rattle = randf_range(18.0, 45.0)
			_rattle(drawn)
	for k in range(thunder.size() - 1, -1, -1):
		thunder[k][0] -= dt
		if thunder[k][0] <= 0.0:
			var near: String = thunder[k][1]
			thunder.remove_at(k)
			claps += 1
			_once(AudioStreamPlayer.new(), "wings/weather/thunder_" + near, THUNDER_DB[near] + 3.0 * open)

func _rattle(drawn: float) -> void:
	var windows := rain_sounds.filter(func(s): return s.window)
	if windows.is_empty():
		return
	var s: Dictionary = windows.pick_random()
	var p := AudioStreamPlayer3D.new()
	p.unit_size = 1.5
	p.max_db = 0.0
	_once(p, "window_rattle_gust", RATTLE_DB + (CURTAIN_DB * drawn if s.bay else 0.0))
	p.global_position = (s.at[1] as AudioStreamPlayer3D).global_position

# lightning has flashed: its thunder is on the way
func _clap() -> void:
	var after := randf_range(THUNDER_AFTER[0], THUNDER_AFTER[1])
	thunder.append([after, "near" if after < 5.0 else ("mid" if after < 8.0 else "far")])

func _once(p: Node, file: String, db: float) -> void:
	p.stream = load("res://audio/%s.ogg" % file)
	p.volume_db = db
	room.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _outside(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var open: float = smoothstep(0.0, 1.0, room.parts.sky.t)
	# the world outside is only drawn while there is glass in view or the roof is off
	var live := open > 0.01 or t < 3.0 or _sees_glass(cam)
	# FWI-153: glass only far off (seen back through the kitchen's arch, say) is small on the screen; its world is drawn
	# every other frame then, at half the cost, the picture between kept as it was
	if live and open <= 0.01 and t >= 3.0 and glass_near > far_glass:
		skip_far = not skip_far
		live = not skip_far
	outside.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	var view := get_viewport().get_visible_rect().size
	var k := minf(1.0, 720.0 / maxf(view.x, view.y))
	var want := Vector2i((view * k).round())
	if outside.size != want:
		outside.size = want
	outside.set_mood(mood())
	outside.flash = flash
	if not met:      # at once: eased there from its first mood, or faded in, the windows began pale and grey (FWI-129)
		met = true
		outside._ease(1000.0)
		ext_k = 1.0
	# where you stand, measured from the big bay, moves the outside eye a little: that is the parallax
	var bay := Vector3(room.data.centre[0] + 2.3 * sin(PI / 4), 1.3, room.data.centre[2] + 2.3 * cos(PI / 4))
	bay += load("res://scripts/bubble_kitchen.gd").bay_shift() if load("res://scripts/bubble_kitchen.gd").on(self) else Vector3.ZERO
	var o := cam.global_position - bay
	var a := deg_to_rad(100.0)
	var eye: Vector3 = outside.WCAM + Vector3(cos(a) * 1.6 + (o.x * cos(TURN) - o.z * sin(TURN)) * PARALLAX, o.y * PARALLAX, sin(a) * 1.6 + (o.x * sin(TURN) + o.z * cos(TURN)) * PARALLAX)
	var fw := -cam.global_basis.z
	var lift := smoothstep(0.0, 1.0, clampf((fw.y - 0.3) / 0.5, 0.0, 1.0))
	eye.y = lerpf(eye.y, 19.6, lift)      # looking up, the outside eye rises above the roof so the sky is what you see
	var yaw := atan2(fw.z, fw.x) + TURN
	var pitch := clampf(asin(clampf(fw.y, -1.0, 1.0)), -1.55, 1.55)
	outside.cam.fov = cam.fov
	outside.cam.position = eye
	outside.cam.look_at(eye + Vector3(cos(yaw) * cos(pitch), sin(pitch), sin(yaw) * cos(pitch)))
	var warm := _fire()
	for p in panes:
		var m: ShaderMaterial = p[1]
		m.set_shader_parameter("u_time", t)
		m.set_shader_parameter("u_rain", rain_level)
		m.set_shader_parameter("u_gold", gold)
		m.set_shader_parameter("u_dawn", dawn)
		m.set_shader_parameter("u_flash", flash)
		m.set_shader_parameter("u_warm", warm)
		m.set_shader_parameter("ext_k", ext_k)
	dome.visible = open > 0.01
	if dome.visible:
		var r := rain_level
		var cloud := r * 0.8
		dome_m.set_shader_parameter("base", _lin(lerpf(lerpf(lerpf(0.012, 0.42, gold), 0.78, dawn), 0.22, cloud), lerpf(lerpf(lerpf(0.02, 0.6, gold), 0.52, dawn), 0.24, cloud), lerpf(lerpf(lerpf(0.06, 0.95, gold), 0.6, dawn), 0.28, cloud)))
		dome_m.set_shader_parameter("opacity", open)
		dome_m.set_shader_parameter("gold", gold * (1.0 - 0.7 * clampf((r - 0.25) / 0.75, 0.0, 1.0)))      # cloud greys it
		dome_m.set_shader_parameter("rain", clampf(r * 1.2, 0.0, 1.0))
		dome_m.set_shader_parameter("fall", fmod(t * (1.1 + 1.4 * r), 1.0))
		dome_m.set_shader_parameter("ext_k", ext_k)

# the flames stand as high as the stove is burning (room_fire.gd lights it), and its glow and the candles' catch the
# drops on the glass, as in the web room
func _fire() -> float:
	var fire = room.player.hands.fire
	if fire == null:
		return 1.2
	for f in fire.flames:
		(f.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("u_level", fire.level * 0.95)
	var lit := 0.0
	for c in fire.candles:
		lit += c.level
	return clampf(lit * 0.22 + fire.level * 0.5 + 0.25, 0.0, 1.4)

var far_glass := 4.5      # metres to the nearest glass in view, beyond which the world outside is drawn at half rate
var glass_near := 0.0
var skip_far := false

func _sees_glass(cam: Camera3D) -> bool:
	var planes := cam.get_frustum()
	var seen := false
	glass_near = INF
	for p in panes:
		var mi: MeshInstance3D = p[0]
		if not mi.is_visible_in_tree():
			continue
		var box := mi.global_transform * mi.get_aabb()
		var inside := true
		for plane in planes:
			# the corner of the box furthest back from this side of the view
			var n: Vector3 = plane.normal
			var corner := Vector3(box.position.x if n.x > 0.0 else box.end.x, box.position.y if n.y > 0.0 else box.end.y, box.position.z if n.z > 0.0 else box.end.z)
			if plane.is_point_over(corner):
				inside = false
				break
		if inside:
			seen = true
			glass_near = minf(glass_near, maxf(0.0, cam.global_position.distance_to(box.get_center()) - box.size.length() * 0.5))
	return seen
