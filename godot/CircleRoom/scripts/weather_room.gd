extends Node3D
## The castle's one sky (scripts/weather.gd) in the exported rooms (wing.gd): a room starts in the weather and hour it is
## outside, follows them while you are in it, and tells the rest of the castle when you choose a look of its own (its
## number keys, T and G). And what each room makes of it, so the weather is felt and not only seen through glass:
##
## - the library's enchanted sky panel shows the sky as it is (shaders/sky_panel.gdshader), not clear stars in a storm;
## - rain and storms get into the Entrance Hall: a drip from the fanlight into Wynn's copper pail, wet flagstones that
##   creep in under the great doors and spread in a storm, and gusts that rattle the doors and lean the candle flames;
## - in winter snow lies on the garden's cedars, walls and paths (shaders/snow_cover.gdshader), falls when it snows,
##   and the Tree Court's old maple through the Dining Hall windows is bare and white, green in spring and summer;
## - every window agrees: the halls' painted views and the library's panes get the season's snow and the falling flakes.
##
## Y moves the season on (for this game; the settings keep one for good). Checks: -- --weathertest (weather_check.gd).

const Weather := preload("res://scripts/weather.gd")
const LEAK_AT := Vector3(5.35, 0.0, 9.98)       # Wynn's pail, by the great doors, under the corner of the lintel that lets the rain in
const LEAK_FROM := 3.3                          # where the drop gathers, on the fanlight's inner sill
const DOORS := Vector3(5.95, 0.0, 10.22)        # where the rain gets in: under the right-hand leaf of the great doors
const SEEP := {"clear": 0.0, "drizzle": 0.0, "rain": 0.45, "storm": 1.0, "fog": 0.0, "snow": 0.15}
const DRIP_EVERY := {"rain": 2.8, "storm": 0.95}

var room: Node3D
var follow := true            # off in the self-checks, which choose their looks themselves
var applying := false         # a look this chose to follow the sky: it does not set the sky back
var _sig := ""
var _kind := ""              # the weather it last saw
var _look_t := 0.0
var t := 0.0
# the library
var panel: ShaderMaterial
# the garden and the halls' windows
var covers := []              # snow_cover materials laid over things
var flakes: GPUParticles3D
var snow_now := 0.0
# the Entrance Hall
var puddle: ShaderMaterial
var pail_water: MeshInstance3D
var drop: MeshInstance3D
var drip_t := 1.0
var fall_t := -1.0
var ring := 9.0
var wet := 0.0
var pail_fill := 0.25
var plink: AudioStreamPlayer3D
var wind: AudioStreamPlayer3D
var gust := 0.0
var next_gust := 6.0
var dipped := {}              # light -> [what it had, what a gust left it at]
var drips := 0                # (for the checks)
var gusts := 0

func setup(r: Node3D) -> void:
	room = r
	name = "Weather"
	process_priority = 50     # after the room's own flames have flickered
	# A gust's dip is the very last thing done to the lamps in a frame and is undone before anything else in the next, so
	# nobody (rhythm.gd keeps each lamp's own level) ever takes a dipped lamp for the lamp itself.
	_turn(-300, _give_back)
	_turn(300, _lean_flames)
	follow = not Slot.testing(r) or Slot.has(r, "--weathertest")
	for a in Slot.args(r):       # --weather=storm,22[,winter]: start in this sky (pictures, checks)
		if a.begins_with("--weather="):
			var v := a.trim_prefix("--weather=").split(",")
			if v.size() > 2:
				Weather.set_season(r, v[2])
			Weather.set_kind(r, v[0])
			if v.size() > 1:
				Weather.set_hour(r, float(v[1]))
			Weather.set_run(r, false)
	if Slot.has(r, "--weathertest") and not r.get_viewport().has_meta("weather_check"):
		r.get_viewport().set_meta("weather_check", true)
		add_child(load("res://scripts/weather_check.gd").new())
	match room.id:
		"library":
			_panel()
		"entrance-hall":
			_leak()
		"garden":
			_garden()

## the room's first look: the sky's, when there is one yet; else its own as always, and that becomes the sky
func start(own: int) -> void:
	if room.data.moods.is_empty():
		return
	if (Weather.live(room) or (follow and room.court_sky != null)) and _weathered():
		_apply(true, true)
	else:
		if _hour_look() != "" and follow:
			own = maxi(_index(_hour_look()), 0)
		# a room that does not follow the sky leaves it alone: walking into Corvain or the pavilion used to turn the whole
		# castle's clock to their own hour
		applying = not _weathered()
		room.set_mood(own, true)
		applying = false
		if room.court_sky != null:
			Weather.chose(room, room.court_sky.weather)
	_sig = _signature()

## the look that fits the hour, in a room that goes by the clock and not by the weather: Corvain; Elenwë's room, the Study and the
## kitchen, which opened on a bright morning at ten at night. "" in any other
func _hour_look() -> String:
	var h := Weather.hour(room)
	var day := h >= 6.0 and h < 17.75
	match room.id:
		"corvain": return Weather.garden_hour(room)
		"elenwes-room": return "morning" if day else "lamplight"
		"kitchen": return "morning_bake" if day else "night_embers"
		"study": return "work" if day else "fireside"
	return ""

func _weathered() -> bool:
	if room.court_sky != null:      # every courtyard, but the pavilion where it is always a moonlit night
		return not room.data.get("night", false)
	return room.id in ["library", "entrance-hall", "dining-hall", "greenhouse", "observatory"]

## a look was chosen in the room (wing.gd set_mood)
func chose(mood_id: String) -> void:
	if applying:
		return
	Weather.chose(room, mood_id)
	_sig = _signature()

func _signature() -> String:
	if room.id in ["kitchen", "elenwes-room", "study"]:      # these go by the hour alone: a change of weather or season leaves the look you chose
		return _hour_look()
	var k := Weather.kind(room)
	var g := _hour_look() if _hour_look() != "" else (Weather.garden_hour(room) if room.court_sky != null else Weather.period(room))
	return "%s|%s|%s" % [k, g, Weather.season(room)]

## put the room's looks to the sky
func _apply(quiet: bool, first := false) -> void:
	if _hour_look() != "":
		var at := _index(_hour_look())
		if at >= 0 and at != room.mood and (room.id != "corvain" or str(room.data.moods[maxi(room.mood, 0)].id).begins_with("time_")):
			applying = true
			room.set_mood(at, true)
			applying = false
		return
	if not _weathered():
		return
	applying = true
	if room.court_sky != null:
		var h := _index(Weather.garden_hour(room))
		var w := _index(Weather.garden_weather(Weather.kind(room)))
		if h >= 0 and (first or room.court_sky.hour != room.data.moods[h].id):
			room.set_mood(h, true)
		if w >= 0 and (first or room.court_sky.weather != room.data.moods[w].id):
			room.set_mood(w, quiet)
		elif not quiet and h >= 0:
			room.say(room.data.moods[h].label, 2.0)
	else:
		var i := _index(Weather.mood_for(room, room.id, []))
		if i >= 0 and (first or i != room.mood):
			room.set_mood(i, quiet)
	applying = false

func _index(id: String) -> int:
	for i in room.data.moods.size():
		if room.data.moods[i].id == id:
			return i
	if id == "rain_snow" and room.court_sky != null:      # the courts' recordings never had snow: drizzle's grey sky, no rain
		var m: Dictionary = room.data.moods[_index("rain_drizzle")].duplicate(true)
		m.id = "rain_snow"
		m.key = "6"
		m.label = "snow"
		m.toast = "Snow is falling."
		room.data.moods.append(m)
		return room.data.moods.size() - 1
	return -1

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or e.physical_keycode != KEY_Y:
		return
	if room.player.has_method("occupied") and room.player.occupied():
		return
	var s := Weather.next_season(room)
	room.say({"spring": "Spring: green buds, soft rain and flowers in the jars", "summer": "Summer: long light evenings", "autumn": "Autumn: red leaves, squash on the tables and the first storms",
		"winter": "Winter: snow on the garden, cedar and candles indoors"}[s], 3.0)
	_sig = ""
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	t += dt
	Weather.tick(room, dt)
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = 0.5
		var s := _signature()
		if s != _sig:
			if follow or _sig == "":
				_apply(_sig == "")
			_sig = s
	var k := Weather.kind(room)
	if Weather.live(room) and k != _kind:
		if _kind != "" and _hour_look() != "" and follow:
			room.weather_turned()
		_kind = k
	snow_now = lerpf(snow_now, Weather.snow(room), minf(1.0, dt * 0.8))
	for m in covers:
		m.set_shader_parameter("cover", snow_now)
	_windows(k)
	if panel != null:
		_sky_panel(k, dt)
	if puddle != null:
		_leaking(k, dt)
	if flakes != null:
		flakes.emitting = k == "snow"

# --- every window agrees

## the halls' painted views (hall_outside.gdshader) and the library's panes (wing_window.gdshader): the season's
## snow on the ground and the trees, the maple's leaves by the season, and snow falling past instead of rain
func _windows(k: String) -> void:
	var views: Array = room.extra.get("views") if room.extra != null and room.extra.get("views") != null else []
	var season := Weather.SEASONS.find(Weather.season(room))
	for m in views:
		m.set_shader_parameter("snow", snow_now)
		m.set_shader_parameter("season", float(season))
		m.set_shader_parameter("flakes", 1.0 if k == "snow" else 0.0)
		if k == "snow":
			m.set_shader_parameter("rain", 0.0)
	for w in room.windows:
		w.set_shader_parameter("uSnow", snow_now)
		w.set_shader_parameter("uFlakes", 1.0 if k == "snow" else 0.0)
		if k == "snow":
			w.set_shader_parameter("uRain", 0.05)

# --- the library's sky panel

func _panel() -> void:
	var vault: MeshInstance3D = room.nodes.get("n205")
	if vault == null or vault.mesh == null:
		return
	panel = ShaderMaterial.new()
	panel.shader = load("res://shaders/sky_panel.gdshader")
	var copy := MeshInstance3D.new()
	copy.name = "SkyPanel"
	copy.mesh = vault.mesh
	copy.material_override = panel
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vault.get_parent().add_child(copy)
	copy.transform = vault.transform

static func _bump(a: float, b: float, c: float, d: float, x: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))

## the parts of the day by the hour, softly into each other (the panel's colours)
static func day_parts(h: float) -> Dictionary:
	var dawn := _bump(4.6, 6.2, 7.6, 9.0, h)
	var gold := _bump(15.4, 17.0, 19.8, 21.0, h)
	var day := _bump(7.6, 9.2, 15.6, 17.4, h)
	var night := clampf(1.0 - dawn - gold - day, 0.0, 1.0)
	return {"night": night, "dawn": dawn, "day": day, "gold": gold}

const CLOUD := {"clear": 0.12, "drizzle": 0.6, "rain": 0.85, "storm": 1.0, "fog": 0.95, "snow": 0.8}
const RAIN := {"clear": 0.0, "drizzle": 0.3, "rain": 0.6, "storm": 1.0, "fog": 0.0, "snow": 0.0}

var sp := {}      # the panel's values as they ease toward the sky's

func _ease_to(key: String, want: float, rate: float, dt: float) -> float:
	sp[key] = lerpf(sp.get(key, want), want, minf(1.0, dt * rate))
	panel.set_shader_parameter(key, sp[key])
	return sp[key]

func _sky_panel(k: String, dt: float) -> void:
	var p := day_parts(Weather.hour(room))
	for key in p:
		_ease_to(key, p[key], 1.5, dt)
	_ease_to("cloud", CLOUD[k], 0.8, dt)
	_ease_to("rain", RAIN[k], 0.8, dt)
	_ease_to("flakes", 1.0 if k == "snow" else 0.0, 1.0, dt)
	var f = room.extra.get("flash") if room.extra != null else null
	panel.set_shader_parameter("flash", float(f) if f != null else 0.0)
	# at night it is only a faint glow, as the web room's was; by day it lights the vault
	_ease_to("bright", 0.6 + 0.2 * (1.0 - p.night) + (0.25 if k == "clear" else 0.0) * p.night, 1.0, dt)

# --- the garden in winter

func _garden() -> void:
	var sh: Shader = load("res://shaders/snow_cover.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = sh
	covers.append(mat)
	covers.append(preload("res://scripts/bough_mesh.gd").fir_material())      # the boughs carry their own snow
	for g in room.find_children("*", "GeometryInstance3D", true, false):
		if not (g is MeshInstance3D or g is MultiMeshInstance3D) or not _takes_snow(g):
			continue
		g.material_overlay = mat
	flakes = preload("res://scripts/fx_snow.gd").new(2600, 11.0)
	add_child(flakes)
	if Weather.season(room) == "winter":
		_index("rain_snow")      # 6 makes it snow

## only solid, lit things hold snow: not water, flames, glows, glass, the sky or anything see-through
static func _takes_snow(g: GeometryInstance3D) -> bool:
	if g.material_override != null and not g.material_override is BaseMaterial3D:
		return false
	var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g.multimesh != null else null)
	if mesh == null or mesh.get_aabb().size.length() > 1000.0:
		return false
	for i in mesh.get_surface_count():
		var m: Material = g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)
		if g.material_override != null:
			m = g.material_override
		if m == null:
			continue
		if not m is BaseMaterial3D:
			return false
		if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
			return false
		if m.metallic > 0.5 or m.roughness < 0.12:      # brass, glass and water
			return false
	return true

static func _flakes(spread: float, amount: int) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.name = "Snowfall"
	f.emitting = false
	f.amount = amount
	f.lifetime = 5.0
	f.preprocess = 5.0
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(spread, 0.3, spread)
	f.direction = Vector3(0.15, -1, 0.05)
	f.spread = 18.0
	f.gravity = Vector3.ZERO
	f.initial_velocity_min = 0.7
	f.initial_velocity_max = 1.3
	f.angular_velocity_min = -90.0
	f.angular_velocity_max = 90.0
	f.scale_amount_min = 0.6
	f.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.92, 0.94, 1.0, 0.85)
	m.albedo_texture = _flake_tex()
	q.material = m
	f.mesh = q
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f

static func _flake_tex() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	return ImageTexture.create_from_image(img)

# --- rain in the Entrance Hall

func _leak() -> void:
	# the wet flagstones: one patch inside the great doors, and the pail's splashes round it
	puddle = ShaderMaterial.new()
	puddle.shader = load("res://shaders/puddle.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.6, 1.6)
	var p := MeshInstance3D.new()
	p.name = "WetFlagstones"
	p.mesh = plane
	p.material_override = puddle
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(5.2, 0.006, 9.6)
	add_child(p)
	puddle.set_shader_parameter("door", Vector2(DOORS.x - p.position.x, DOORS.z - p.position.z))
	puddle.set_shader_parameter("pail", Vector2(LEAK_AT.x - p.position.x, LEAK_AT.z - p.position.z))
	# Wynn's copper pail
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.62, 0.36, 0.22)
	copper.metallic = 0.75
	copper.roughness = 0.38
	copper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pail := MeshInstance3D.new()
	pail.name = "Pail"
	var body := CylinderMesh.new()
	body.top_radius = 0.15
	body.bottom_radius = 0.12
	body.height = 0.26
	body.cap_top = false
	body.radial_segments = 24
	pail.mesh = body
	pail.material_override = copper
	pail.position = LEAK_AT + Vector3(0, 0.13, 0)
	add_child(pail)
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.142
	torus.outer_radius = 0.16
	torus.rings = 24
	rim.mesh = torus
	rim.material_override = copper
	rim.position = Vector3(0, 0.13, 0)
	pail.add_child(rim)
	var handle := MeshInstance3D.new()
	var arc := TorusMesh.new()
	arc.inner_radius = 0.145
	arc.outer_radius = 0.155
	arc.rings = 24
	handle.mesh = arc
	handle.material_override = copper
	handle.rotation = Vector3(PI / 2.0, 0.0, 0.25)
	handle.position = Vector3(0, 0.12, 0)
	handle.scale = Vector3(1.0, 1.0, 1.0)
	pail.add_child(handle)
	pail_water = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.135
	disc.bottom_radius = 0.135
	disc.height = 0.004
	pail_water.mesh = disc
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.05, 0.06, 0.07)
	water.roughness = 0.04
	water.metallic_specular = 0.9
	pail_water.material_override = water
	pail.add_child(pail_water)
	# the drop
	drop = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.008
	ball.height = 0.026
	drop.mesh = ball
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.7, 0.8, 0.9, 0.55)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.roughness = 0.05
	dm.emission_enabled = true
	dm.emission = Color(0.25, 0.22, 0.2)
	drop.material_override = dm
	drop.visible = false
	add_child(drop)
	# the sounds: a plink into the pail, the storm's wind under the doors
	plink = AudioStreamPlayer3D.new()
	plink.stream = _plink()
	plink.volume_db = -16.0
	plink.max_distance = 14.0
	plink.unit_size = 2.0
	plink.position = LEAK_AT + Vector3(0, 0.2, 0)
	add_child(plink)
	wind = AudioStreamPlayer3D.new()
	wind.stream = load("res://audio/wind_storm.ogg")
	wind.volume_db = -60.0
	wind.max_distance = 22.0
	wind.unit_size = 4.0
	wind.position = DOORS + Vector3(0, 0.3, 0.2)
	add_child(wind)
	var start: float = SEEP.get(Weather.kind(room), 0.0) if Weather.live(room) else 0.0
	wet = start
	pail_fill = 0.25 + 0.4 * start

static func _plink() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var n := int(0.16 * rate)
	data.resize(n * 2)
	for i in n:
		var s := float(i) / rate
		var v := sin(TAU * (700.0 + 2600.0 * s) * s) * exp(-s * 30.0) * 0.45 + sin(TAU * 1900.0 * s) * exp(-s * 70.0) * 0.12
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _leaking(k: String, dt: float) -> void:
	# the wet creeps in slowly and dries more slowly still
	var want: float = SEEP.get(k, 0.0)
	wet = move_toward(wet, want, dt * (0.02 if want > wet else 0.006))
	puddle.set_shader_parameter("wet", wet)
	puddle.set_shader_parameter("gust", gust)
	# the drip: only in rain, quicker in a storm
	var every: float = DRIP_EVERY.get(k, 0.0)
	if every > 0.0 and fall_t < 0.0:
		drip_t -= dt
		if drip_t <= 0.0:
			drip_t = every * randf_range(0.8, 1.25)
			fall_t = 0.0
	if fall_t >= 0.0:
		fall_t += dt
		var h := LEAK_FROM - 0.5 * 9.8 * fall_t * fall_t
		var floor_y := 0.26 * pail_fill + 0.02
		drop.visible = true
		drop.position = Vector3(LEAK_AT.x, maxf(h, floor_y), LEAK_AT.z)
		drop.scale = Vector3(1.0, 1.0 + minf(fall_t * 2.5, 1.2), 1.0)
		if h <= floor_y:
			fall_t = -1.0
			drop.visible = false
			ring = 0.0
			drips += 1
			pail_fill = minf(0.85, pail_fill + 0.004)
			plink.pitch_scale = randf_range(0.9, 1.15) * (1.0 + pail_fill * 0.35)      # higher as the pail fills
			plink.play()
	ring += dt
	puddle.set_shader_parameter("ring", ring)
	pail_water.position.y = -0.13 + 0.26 * pail_fill
	pail_water.scale = Vector3.ONE * (0.82 + 0.18 * pail_fill)
	# gusts at the great doors: the wind gets under them, the doors knock, the candles lean
	var storm := 1.0 if k == "storm" else (0.25 if k == "rain" else 0.0)
	wind.volume_db = lerpf(wind.volume_db, -60.0 if storm <= 0.0 else -24.0 + 8.0 * storm + 10.0 * gust, minf(1.0, dt * 2.0))
	if storm > 0.0 and not wind.playing:
		wind.play(Settings.clock_at(wind.stream))
	elif storm <= 0.0 and wind.playing and wind.volume_db < -55.0:
		wind.stop()
	if k == "storm":
		next_gust -= dt
		if next_gust <= 0.0:
			next_gust = randf_range(7.0, 18.0)
			gust = 1.0
			gusts += 1
			room.sfx("../window_rattle_gust", 0, -10.0, randf_range(0.85, 1.05))
	gust = maxf(0.0, gust - dt * 0.6)

class Turn extends Node:
	var does: Callable
	func _process(_dt: float) -> void:
		does.call()

func _turn(when: int, does: Callable) -> void:
	var n := Turn.new()
	n.does = does
	n.process_priority = when
	add_child(n)

func _give_back() -> void:
	for l in dipped.keys():
		if is_instance_valid(l) and is_equal_approx(l.light_energy, dipped[l][1]):
			l.light_energy = dipped[l][0]
	dipped.clear()

## the candle and lantern light dips and steadies again through a gust
func _lean_flames() -> void:
	if gust <= 0.01:
		return
	for l in room.lights.values():
		if l is OmniLight3D and l.visible and l.omni_range < 9.0:
			var was: float = l.light_energy
			var k := 1.0 - 0.45 * gust * (0.6 + 0.4 * sin(t * 23.0 + l.position.x * 3.0))
			l.light_energy = was * k
			dipped[l] = [was, l.light_energy]
