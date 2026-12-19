extends Node3D
## The rooftop walk (design bible 5.21): a night route over Wrenhaven's leads, battlements, bridge, balcony and a lookout
## tower, with the sea, the moon and every lit window below. You come out of the tower hallway by the stair-turret door
## (scripts/castle_run.gd) and walk it as a loop; the Top Balcony's tall door goes over the Moon Bridge to the Moonwell Pavilion.
##   W A S D walk, Shift hurries, mouse looks, E uses what the line at the bottom says, T the hour, R the weather,
##   Backspace goes back in. The weather and hour feed the sky, the sea, the stone and the sound.
## What is built is in scripts/rooftop_build.gd (the castle) and scripts/rooftop_mesh.gd (its solid shapes); this file is
## the weather, the walking and what you can do. The walkable ground is a list of zones (strips, discs, spiral arcs)
## with a height each, so a rail or a drop can never be walked through whatever the view looks like.

const Build := preload("res://scripts/rooftop_build.gd")
const Castle := preload("res://scripts/castle.gd")
const Subtitles := preload("res://scripts/subtitles.gd")

const EYE := 1.62
const BODY := 0.24
const WALK := 1.5
const HURRY := 2.6
const MOON_DIR := Vector3(-0.78, 0.42, -0.45)

# the hours: [sky top, horizon, below, cloud, fog, ambient] as web colours, then the numbers
const HOURS := [
	{"name": "night", "zen": "060b24", "hor": "202c58", "under": "050912", "cloud_col": "202846", "fog": "18214a", "amb": "5563b0", "sun_col": "ffb070",
		"moon": 1.0, "sun": 0.0, "stars": 1.0, "cloud": 0.14, "fog_d": 0.0011, "amb_e": 0.6, "moon_l": 0.9, "sun_l": 0.0, "sun_dir": Vector3(0.7, -0.3, 0.1), "win": 1.0, "lamp": 1.0, "exposure": 1.0},
	{"name": "dawn", "zen": "2b3f7d", "hor": "f6a98a", "under": "3b3552", "cloud_col": "c07f93", "fog": "e8a08a", "amb": "9d8fb0", "sun_col": "ffb68a",
		"moon": 0.22, "sun": 1.0, "stars": 0.12, "cloud": 0.34, "fog_d": 0.0021, "amb_e": 0.8, "moon_l": 0.0, "sun_l": 1.6, "sun_dir": Vector3(0.9, 0.1, -0.2), "win": 0.5, "lamp": 0.55, "exposure": 0.95},
	{"name": "golden hour", "zen": "3d4f8f", "hor": "ffb26e", "under": "4a3b42", "cloud_col": "e08f68", "fog": "e6a070", "amb": "c89b80", "sun_col": "ffc283",
		"moon": 0.0, "sun": 1.0, "stars": 0.0, "cloud": 0.42, "fog_d": 0.0017, "amb_e": 0.8, "moon_l": 0.0, "sun_l": 1.9, "sun_dir": Vector3(-0.86, 0.11, 0.38), "win": 0.4, "lamp": 0.4, "exposure": 0.95},
	{"name": "day", "zen": "3c6db3", "hor": "b6cde3", "under": "52606e", "cloud_col": "e9edf3", "fog": "b4c4d6", "amb": "9fb2cc", "sun_col": "fff0d8",
		"moon": 0.0, "sun": 1.0, "stars": 0.0, "cloud": 0.4, "fog_d": 0.0011, "amb_e": 1.0, "moon_l": 0.0, "sun_l": 2.6, "sun_dir": Vector3(0.25, 0.86, 0.45), "win": 0.12, "lamp": 0.0, "exposure": 0.85},
]
## the castle clock's hours each look is at (scripts/castle_time.gd); between them the sky blends, so it is never a
## different hour on the roof from the one inside
const AT_HOUR := [23.0, 6.5, 17.5, 12.0]
## [hour, look]: the day's keyframes, night round to night
const DAY_KEYS := [[0.0, 0], [4.6, 0], [6.5, 1], [9.0, 3], [15.4, 3], [17.5, 2], [19.2, 2], [21.0, 0], [24.0, 0]]
const KIND_WX := {"clear": 0, "drizzle": 1, "rain": 2, "storm": 3, "fog": 0, "snow": 0}
const Weather := preload("res://scripts/weather.gd")
const WEATHERS := [
	{"name": "clear", "w": 0.0, "rain": 0.0},
	{"name": "drizzle", "w": 0.45, "rain": 0.3},
	{"name": "steady rain", "w": 0.8, "rain": 0.65},
	{"name": "storm", "w": 1.0, "rain": 1.0},
]
const STORM_GREY := {"zen": "1d2430", "hor": "3c4859", "cloud_col": "2b3342", "fog": "2a3240"}

var id := "rooftops"
var mood := 0
var data := {"moods": [{"id": "night"}]}      # the music (scripts/music.gd) reads what the sky is like from here

var hour_i := 0
var wx := 0
var hour_f := 23.0     # the castle clock's hour, which the sky follows
var fog_k := 0.0       # the castle's fog, and its snow (falling, and lying on the tops)
var snow_fall := 0.0
var snow_lie := 0.0
var cur := {}
var cam: Camera3D
var env := Environment.new()
var sky_m := ShaderMaterial.new()
var sea_m := ShaderMaterial.new()
var sea: MeshInstance3D
var moon_light := DirectionalLight3D.new()
var sun_light := DirectionalLight3D.new()
var build: RefCounted
var mats := {}

var pos := Vector2()
var yaw := 0.0
var pitch := 0.0
var floor_y := 0.0
var eye := EYE
var bob := 0.0
var clock := 0.0

var zones := []
var blocks := []
var things := []
var lamps := []       # [light, its energy at night, its energy by day]
var glows := []       # [sprite, strength]: lamp halos
var win_mat: ShaderMaterial
var stone_mats := []
var windows := []
var smokes := []
var seated := {}
var zoom := 0.0
var zooming := false
var lit := {"balcony": true}

var hint := Label.new()
var note := Label.new()
var note_t := 0.0
var toast_t := 0.0
var held := ""
var leaving := false

var rain: GPUParticles3D
var rain_m: ParticleProcessMaterial
var snowfall: GPUParticles3D
var wind: AudioStreamPlayer
var rain_snd := []
var seas: AudioStreamPlayer
var flash := 0.0
var next_flash := 14.0
var thunder := []
var stepped := 0.0
var next_owl := 25.0
var shoot_t := -1.0
var next_shoot := 18.0
var spy_target := 0.0
var beam_rot := 0.0
var lighthouse_beam: Node3D
var ferry: Node3D
var bell_t := 0.0

func _ready() -> void:
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X
	build = Build.new()
	build.setup(self)
	_environment()
	_camera()
	_hud()
	_weather_nodes()
	_sounds()
	_things()
	var from: String = vp.get_meta("castle_arrive", "")
	vp.remove_meta("castle_arrive")
	var spot: Array = [1.0, 0.45, PI / 2.0] if from.get_slice("/", 1) != "balcony" else [1.2, -21.0, PI / 2.0]
	pos = Vector2(spot[0], spot[1])
	yaw = spot[2]
	pitch = -0.04
	floor_y = _floor(pos, 0.0 if from.get_slice("/", 1) != "balcony" else Build.H)
	_goal_now()
	_apply(1000.0)
	_place()
	var extras := Node.new()
	extras.name = "Extras"
	add_child(extras)
	extras.add_child(load("res://scripts/music.gd").new())
	var pad = load("res://scripts/pad.gd").new()
	pad.body = self
	extras.add_child(pad)
	var menu = load("res://scripts/settings_menu.gd").new()
	extras.add_child(menu)
	pad.menu = menu
	var castle_map = load("res://scripts/castle_map.gd").new()      # N: the castle as far as you know it
	extras.add_child(castle_map)
	castle_map.setup(self, "rooftops")
	Settings.apply_quality(self)
	if Slot.has(self, "--rooftest"):
		add_child(load("res://scripts/rooftop_check.gd").new())
	if Slot.has(self, "--viewshots"):
		add_child(load("res://scripts/view_shots.gd").new())      # a picture from your own eyes (dev tool)
	if Slot.has(self, "--fpslog"):
		add_child(load("res://scripts/perf_log.gd").new())        # frame rate at the way in (dev tool)

# ---------------------------------------------------------------- the sky, the lights, the weather
func _environment() -> void:
	sky_m.shader = load("res://shaders/rooftop_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_m
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 8.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	for l in [moon_light, sun_light]:
		l.shadow_enabled = true
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		l.directional_shadow_max_distance = 60.0
		l.shadow_blur = 1.4
		l.light_specular = 0.6
		add_child(l)
	moon_light.light_color = Color("b9c6ff")
	sea_m.shader = load("res://shaders/rooftop_sea.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(16000, 16000)
	sea = MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = sea_m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position.y = Build.SEA
	add_child(sea)

func _camera() -> void:
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 9000.0
	add_child(cam)
	cam.current = true

func _hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	for l in [hint, note]:
		layer.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 760
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.offset_bottom = -70
	note.offset_bottom = -128
	Subtitles.prompt(hint)
	Subtitles.prompt(note)
	note.visible = false

func _weather_nodes() -> void:
	# rain: streaks that fall round you, thin and pale
	rain = GPUParticles3D.new()
	rain_m = ParticleProcessMaterial.new()
	rain_m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_m.emission_box_extents = Vector3(16, 0.5, 16)
	rain_m.direction = Vector3(0.18, -1, 0.05)
	rain_m.spread = 2.0
	rain_m.initial_velocity_min = 17.0
	rain_m.initial_velocity_max = 21.0
	rain_m.gravity = Vector3(0, -4, 0)
	var streak := BoxMesh.new()
	streak.size = Vector3(0.012, 0.75, 0.012)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.75, 0.82, 1.0, 0.32)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak.material = sm
	rain.process_material = rain_m
	rain.draw_pass_1 = streak
	rain.amount = 3200
	rain.lifetime = 1.0
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-30, -22, -30), Vector3(60, 44, 60))
	rain.emitting = false
	rain.position = Vector3(0, 9, 0)
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(rain)
	# snow: soft flakes that drift and wander down, in winter's snow
	snowfall = GPUParticles3D.new()
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(14, 0.5, 14)
	sp.direction = Vector3(0.15, -1, 0.05)
	sp.spread = 12.0
	sp.initial_velocity_min = 0.6
	sp.initial_velocity_max = 1.2
	sp.gravity = Vector3(0.12, -0.5, 0.0)
	sp.turbulence_enabled = true
	sp.turbulence_noise_strength = 0.6
	sp.turbulence_noise_scale = 3.0
	sp.scale_min = 0.6
	sp.scale_max = 1.3
	var flake := QuadMesh.new()
	flake.size = Vector2(0.045, 0.045)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_texture = Build.new().flake_tex()
	fm.albedo_color = Color(0.95, 0.97, 1.0, 0.9)
	flake.material = fm
	snowfall.process_material = sp
	snowfall.draw_pass_1 = flake
	snowfall.amount = 2600
	snowfall.lifetime = 9.0
	snowfall.preprocess = 9.0
	snowfall.local_coords = false
	snowfall.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40))
	snowfall.emitting = false
	snowfall.position = Vector3(0, 6, 0)
	snowfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(snowfall)

func _hour() -> Dictionary:
	return HOURS[hour_i]

## what the sky, light and sea should be, hour and weather together
func _look_at(hf: float) -> Dictionary:
	return look_at_hour(hf)

## the sky's look at an hour of the castle clock, blended between the presets (also used by rooms with real windows
## onto the sea, wing_gull_turret.gd)
static func look_at_hour(hf: float) -> Dictionary:
	for i in DAY_KEYS.size() - 1:
		var a: Array = DAY_KEYS[i]
		var b: Array = DAY_KEYS[i + 1]
		if hf >= a[0] and hf <= b[0]:
			var t: float = (hf - a[0]) / maxf(b[0] - a[0], 0.001)
			t = t * t * (3.0 - 2.0 * t)
			var A: Dictionary = HOURS[a[1]]
			var B: Dictionary = HOURS[b[1]]
			var out := {}
			for key in A:
				var va = A[key]
				var vb = B[key]
				if va is String and key != "name":
					out[key] = Color(va).lerp(Color(vb), t).to_html(false)
				elif va is float or va is int:
					out[key] = lerpf(va, vb, t)
				elif va is Vector3:
					out[key] = (va as Vector3).slerp(vb, t) if (va as Vector3).normalized().dot((vb as Vector3).normalized()) > -0.95 else (va as Vector3).lerp(vb, t)
				else:
					out[key] = va if t < 0.5 else vb
			return out
	return HOURS[0]

func _goal() -> Dictionary:
	var h: Dictionary = _look_at(hour_f)
	var w: Dictionary = WEATHERS[wx]
	var k: float = w.w
	var g := {}
	for key in ["zen", "hor", "under", "cloud_col", "fog", "amb", "sun_col"]:
		var c := Color(h[key])
		if STORM_GREY.has(key):
			var grey := Color(STORM_GREY[key])
			c = c.lerp(grey, k * (0.85 if hour_i == 0 else 0.7))
		if fog_k > 0.0 and key in ["hor", "zen", "fog", "cloud_col", "amb"]:
			c = c.lerp(Color(h.fog).lerp(Color(0.6, 0.64, 0.68) * (0.25 + 0.75 * h.amb_e * (1.0 - h.stars * 0.8)), 0.5), fog_k * (0.75 if key != "zen" else 0.45))
		g[key] = c
	g.moon = h.moon * (1.0 - 0.8 * k)
	g.sun = h.sun * (1.0 - 0.75 * k)
	g.stars = h.stars * (1.0 - k)
	g.cloud = maxf(h.cloud, 0.3 + 0.7 * k)
	g.fog_d = h.fog_d + 0.0042 * k + 0.028 * fog_k
	g.stars *= 1.0 - 0.9 * fog_k
	g.moon *= 1.0 - 0.6 * fog_k
	g.amb_e = h.amb_e * (1.0 - 0.2 * k)
	g.moon_l = h.moon_l * (1.0 - 0.8 * k)
	g.sun_l = h.sun_l * (1.0 - 0.78 * k)
	g.win = h.win * (1.0 + 0.2 * k)
	g.lamp = h.lamp * (1.0 + 0.25 * k)
	g.exposure = h.exposure
	g.rain = w.rain
	g.snow = snow_fall
	g.lie = snow_lie
	g.wet = maxf(k, 0.35 * fog_k)
	g.sun_dir = h.sun_dir
	g.rough = 0.25 + 0.6 * k
	return g

func _goal_now() -> void:
	hour_f = AT_HOUR[hour_i]
	Weather.set_hour(self, hour_f)
	var k := Weather.kind(self) if is_inside_tree() else "clear"
	if KIND_WX.get(k, 0) != wx:
		Weather.set_kind(self, ["clear", "drizzle", "rain", "storm"][wx])
	_sky_kind()
	cur = _goal()
	_name_mood()

func _name_mood() -> void:
	data.moods[0].id = ["night", "dawn", "gold", "day"][hour_i] if wx == 0 else ["rain", "rain", "storm"][wx - 1]

## the fog and the snow of the castle's weather, which have no step of their own on the roof's four
func _sky_kind() -> void:
	var k := Weather.kind(self)
	fog_k = 1.0 if k == "fog" else 0.0
	snow_fall = 1.0 if k == "snow" else 0.0
	snow_lie = Weather.snow(self)

## once a frame: the roof keeps the castle's hour and weather, whatever room set them
func _follow_castle() -> void:
	Weather.tick(self, get_process_delta_time())
	hour_f = Weather.hour(self)
	var best := 0
	var bd := 99.0
	for i in AT_HOUR.size():
		var d := absf(angle_difference(hour_f / 24.0 * TAU, AT_HOUR[i] / 24.0 * TAU))
		if d < bd:
			bd = d
			best = i
	hour_i = best
	var was := wx
	wx = KIND_WX.get(Weather.kind(self), 0)
	if wx == 3 and was != 3:
		next_flash = 3.0
	_sky_kind()
	_name_mood()

func _ease_to(goal: Dictionary, dt: float) -> void:
	var f := 1.0 - exp(-1.6 * dt)
	for key in goal:
		if not cur.has(key):
			cur[key] = goal[key]
		elif goal[key] is Color or goal[key] is Vector3:
			cur[key] = cur[key].lerp(goal[key], f)
		else:
			cur[key] = lerpf(cur[key], goal[key], f)

## put everything to the mood as it stands
func _apply(dt: float) -> void:
	_ease_to(_goal(), dt)
	for k in ["zen", "hor", "under", "cloud_col", "sun_col"]:
		sky_m.set_shader_parameter(k, cur[k])
	sky_m.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	sky_m.set_shader_parameter("sun_dir", cur.sun_dir)
	sky_m.set_shader_parameter("moon_i", cur.moon)
	sky_m.set_shader_parameter("sun_i", cur.sun)
	sky_m.set_shader_parameter("stars", cur.stars)
	sky_m.set_shader_parameter("cloud", cur.cloud)
	sky_m.set_shader_parameter("flash", flash)
	sea_m.set_shader_parameter("deep", (cur.zen as Color).darkened(0.35))
	sea_m.set_shader_parameter("hor", cur.hor)
	sea_m.set_shader_parameter("moon_dir", MOON_DIR.normalized())
	sea_m.set_shader_parameter("sun_dir", cur.sun_dir)
	sea_m.set_shader_parameter("moon_i", cur.moon)
	sea_m.set_shader_parameter("sun_i", cur.sun)
	sea_m.set_shader_parameter("rough", cur.rough)
	sea_m.set_shader_parameter("flash", flash)
	env.fog_light_color = cur.fog
	env.fog_density = cur.fog_d
	env.ambient_light_color = cur.amb
	env.ambient_light_energy = cur.amb_e + flash * 2.0
	env.tonemap_exposure = cur.exposure
	moon_light.light_energy = cur.moon_l
	moon_light.visible = cur.moon_l > 0.02
	moon_light.global_transform = Transform3D(Basis.looking_at(-MOON_DIR.normalized(), Vector3.UP), Vector3.ZERO)
	sun_light.light_energy = cur.sun_l
	sun_light.light_color = cur.sun_col
	sun_light.visible = cur.sun_l > 0.02
	sun_light.global_transform = Transform3D(Basis.looking_at(-(cur.sun_dir as Vector3).normalized(), Vector3.UP), Vector3.ZERO)
	win_mat.set_shader_parameter("glow", 1.7 * cur.win)
	win_mat.set_shader_parameter("sky", (cur.hor as Color).darkened(0.62))      # dark glass holds a dim sky, never a hole
	for m in stone_mats:
		m.set_shader_parameter("wet", cur.wet)
		m.set_shader_parameter("snow", cur.lie)
	for l in lamps:
		l[0].light_energy = l[1] * cur.lamp * (1.0 if l[0].visible else 0.0)
	for g in glows:
		g[0].material_override.set_shader_parameter("strength", g[1] * clampf(cur.lamp, 0.1, 1.3) * (1.0 if g[0].visible else 0.0))
	rain.emitting = cur.rain > 0.02
	rain.amount_ratio = clampf(cur.rain, 0.05, 1.0)
	if rain.emitting:
		rain_m.gravity = Vector3(0, -4, 0)
	snowfall.emitting = cur.snow > 0.05
	snowfall.amount_ratio = clampf(cur.snow, 0.05, 1.0)
	_mix_sound()

# ---------------------------------------------------------------- sound
func _loop(file: String, db: float, bus := "") -> AudioStreamPlayer:
	var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % file)
	s = s.duplicate()
	s.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p

func _sounds() -> void:
	seas = _loop("sea_surf_distant", -22.0)
	seas.play(randf() * 20.0)
	wind = _loop("wind_storm", -80.0)
	wind.play(randf() * 20.0)
	for f in ["wings/rain/rain_ambient_drizzle", "wings/rain/rain_roof_slate_drizzle", "wings/rain/rain_ambient_storm"]:
		var p := _loop(f, -80.0)
		p.play(randf() * 10.0)
		rain_snd.append(p)

func _mix_sound() -> void:
	var r: float = cur.rain
	var gust := clampf((r - 0.6) / 0.4, 0.0, 1.0)
	var drizzle := clampf(1.0 - absf(r - 0.3) / 0.35, 0.0, 1.0) if r > 0.02 else 0.0
	var steady := clampf(1.0 - absf(r - 0.65) / 0.35, 0.0, 1.0) if r > 0.02 else 0.0
	rain_snd[0].volume_db = -80.0 if drizzle < 0.02 else -17.0 + 20.0 * log(drizzle) / log(10.0)
	rain_snd[1].volume_db = -80.0 if steady < 0.02 else -15.0 + 20.0 * log(steady) / log(10.0)
	rain_snd[2].volume_db = -80.0 if gust < 0.02 else -13.0 + 20.0 * log(gust) / log(10.0)
	wind.volume_db = -80.0 if r < 0.55 else -22.0 + 6.0 * gust
	seas.volume_db = -22.0 - 5.0 * clampf(cur.rain, 0.0, 1.0) + 3.0 * clampf((pos.x + 14.0) / -10.0, 0.0, 1.0)

func _once(file: String, db: float, at := Vector3.INF, pitch := 1.0) -> void:
	var s: AudioStream = load("res://audio/%s.ogg" % file)
	var p
	if at == Vector3.INF:
		p = AudioStreamPlayer.new()
	else:
		p = AudioStreamPlayer3D.new()
		p.unit_size = 4.0
		p.max_db = 0.0
		p.position = at
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

## the bell: a struck bronze, made from a few partials that ring down, so no recording is needed
func _ring_bell(at: Vector3) -> void:
	var rate := 22050
	var secs := 7.0
	var n := int(rate * secs)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var base := 262.0      # a low C
	var partials := [[0.5, 0.9, 5.0], [1.0, 1.0, 2.6], [1.19, 0.6, 3.4], [1.5, 0.35, 4.2], [2.0, 0.5, 2.2], [2.5, 0.25, 5.0], [2.97, 0.2, 6.0], [4.1, 0.1, 8.0]]
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for p in partials:
			v += p[1] * sin(TAU * base * p[0] * t) * exp(-t / (p[2] * 0.55))
		v *= minf(1.0, t * 400.0) * 0.28
		var s := clampi(int(v * 32767.0), -32768, 32767)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	var p := AudioStreamPlayer3D.new()
	p.stream = wav
	p.unit_size = 6.0
	p.max_db = 0.0
	p.volume_db = -4.0
	p.position = at
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# ---------------------------------------------------------------- what can be used
func _things() -> void:
	things = build.things

func _say(text: String, secs := 0.0) -> void:
	note.text = text
	note.visible = true
	note_t = secs if secs > 0.0 else clampf(3.0 + text.length() * 0.05, 4.5, 11.0)

func _look() -> int:
	var best := -1
	var least := 1e9
	var eyep := cam.global_position
	var dir := -cam.global_basis.z
	for i in things.size():
		var t: Dictionary = things[i]
		if t.has("only") and not t.only.call():
			continue
		var c: Vector3 = t.at
		var half: Vector3 = t.get("half", Vector3(0.1, 0.1, 0.1))
		var p := c
		for k in 3:      # the point of it nearest your line of sight
			p = (eyep + dir * maxf(0.1, dir.dot(p - eyep))).clamp(c - half, c + half)
		var d := eyep.distance_to(p)
		if eyep.distance_to(eyep.clamp(c - half, c + half)) > float(t.range) or d < 0.001:
			continue
		var turn := acos(clampf(dir.dot((p - eyep) / d), -1.0, 1.0))
		if turn < float(t.get("cone", 0.42)) and turn + d * 0.004 < least:
			least = turn + d * 0.004
			best = i
	return best

func use_thing(i: int) -> void:
	var t: Dictionary = things[i]
	t.act.call()

# ---------------------------------------------------------------- walking
func _heights(p: Vector2) -> Array:
	var out := []
	for z in zones:
		var y := _zone_y(z, p)
		if not is_nan(y):
			out.append(y)
	return out

func _zone_y(z: Dictionary, p: Vector2) -> float:
	match z.kind:
		"strip":
			var a: Vector2 = z.a
			var ab: Vector2 = z.b - a
			var len2 := ab.length_squared()
			var t := (p - a).dot(ab) / len2
			if t < 0.0 or t > 1.0:
				return NAN
			var perp := absf((p - a).cross(ab)) / sqrt(len2)
			if perp > z.hw:
				return NAN
			var y0: float = z.y0
			var y1: float = z.y1
			if z.steps > 0:
				var i := mini(int(floor(t * z.steps)), z.steps - 1)
				return y0 + (y1 - y0) * float(i + 1) / z.steps
			return y0 + (y1 - y0) * t + z.hump * sin(PI * t)
		"disc":
			var d: float = (p - z.c).length()
			return z.y if d <= z.r else NAN
		"arc":
			var rel: Vector2 = p - z.c
			var r := rel.length()
			if r < z.r_in or r > z.r_out:
				return NAN
			var phi := atan2(rel.y, rel.x)
			var span: float = z.a1 - z.a0
			var best := NAN
			for k in range(-2, 4):
				var q: float = phi + k * TAU
				if q >= z.a0 and q <= z.a1:
					var y: float = z.y0 + (z.y1 - z.y0) * (q - z.a0) / span
					# two passes over the same spot: the one nearest where you are
					if is_nan(best) or absf(y - floor_y) < absf(best - floor_y):
						best = y
			return best
	return NAN

## the floor under a point: of the floors you could step onto from where you stand (up to a step higher, down a little
## way) the highest, so a stair that rises out of a landing is climbed and one that falls away is followed; NAN if none
func _floor(p: Vector2, near: float) -> float:
	var best := NAN
	for y in _heights(p):
		if y <= near + 0.45 and y >= near - 0.7 and (is_nan(best) or y > best):
			best = y
	return best

func _blocked(p: Vector2) -> bool:
	for b in blocks:
		if (p - b.c).length() < b.r + BODY and (is_nan(b.y) or absf(floor_y - b.y) < 1.6):
			return true
	return false

func _stands(p: Vector2) -> bool:
	if _blocked(p):
		return false
	for o in [Vector2.ZERO, Vector2(BODY, 0), Vector2(-BODY, 0), Vector2(0, BODY), Vector2(0, -BODY)]:
		if is_nan(_floor(p + o, floor_y)):
			return false
	return true

## move toward `to`: round a post or a bell rather than into it, then along an edge rather than stop at it
func _step(to: Vector2) -> void:
	var slid := to
	for b in blocks:
		if not (is_nan(b.y) or absf(floor_y - b.y) < 1.6):
			continue
		var off: Vector2 = slid - b.c
		var least: float = b.r + BODY
		if off.length() < least:
			slid = b.c + (off if off.length() > 0.001 else Vector2(1, 0)).normalized() * least
	for cand in [slid, to, Vector2(slid.x, pos.y), Vector2(pos.x, slid.y)]:
		if _stands(cand):
			pos = cand
			return

func _key(a: Key, b: Key) -> float:
	return 1.0 if Slot.down(self, a) or Slot.down(self, b) else 0.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var by: Vector2 = Settings.look(e.relative) * (0.3 if zooming else 1.0)
		yaw -= by.x
		pitch = clampf(pitch - by.y, -1.4, 1.4)
	elif e is InputEventMouseButton and e.pressed:
		var live := Slot.click_live(self)
		Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
		if live and e.button_index == MOUSE_BUTTON_LEFT:
			_press_use()      # click to use, as E does
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_ENTER:
				_press_use()
			KEY_T:
				# on round the day: night, dawn, day, golden hour (the castle clock moves for every room)
				var order := [0, 1, 3, 2]
				hour_i = order[(order.find(hour_i) + 1) % order.size()]
				hour_f = AT_HOUR[hour_i]
				Weather.set_hour(self, hour_f)
				_say("%s" % HOURS[hour_i].name, 2.5)
			KEY_R:
				var kinds := ["clear", "drizzle", "rain", "storm", "fog"]
				if Weather.season(self) == "winter":
					kinds.append("snow")
				var now := Weather.kind(self)
				var nk: String = kinds[(kinds.find(now) + 1) % kinds.size()]
				Weather.set_kind(self, nk)
				_follow_castle()
				_say({"clear": "clear", "drizzle": "drizzle", "rain": "steady rain", "storm": "storm", "fog": "sea fog", "snow": "snow"}[nk], 2.5)
			KEY_BACKSPACE:
				if seated.is_empty() and not zooming:
					_go_in()

func _press_use() -> void:
	if zooming:
		zooming = false
		return
	if not seated.is_empty():
		_stand()
		return
	var i := _look()
	if i >= 0:
		use_thing(i)

func _go_in() -> void:
	if leaving:
		return
	leaving = true
	_once("door_creak_open", -8.0)
	Castle.travel(self, "circle/run_roof")

func _stand() -> void:
	var s := seated
	seated = {}
	if s.has("out"):
		pos = s.out
		floor_y = _floor(pos, s.get("y", floor_y)) if not is_nan(_floor(pos, s.get("y", floor_y))) else floor_y

func _process(dt: float) -> void:
	dt = minf(dt, DebugFilm.max_step)
	clock += dt
	if seated.is_empty():
		var was := pos
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(cos(yaw), -sin(yaw))
		var move := Vector2(_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), _key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
		var dir := side * move.x - fwd * move.y
		if zooming and dir.length() > 0.001:
			zooming = false
		if dir.length() > 0.001:
			var step_len := (HURRY if Slot.down(self, KEY_SHIFT) else WALK) * dt
			_step(pos + dir.normalized() * step_len)
		var f := _floor(pos, floor_y)
		if not is_nan(f):
			floor_y = lerpf(floor_y, f, minf(1.0, dt * 12.0))
		var moved := was.distance_to(pos)
		stepped += moved
		bob += moved * 5.0
		if stepped > 0.78:
			stepped = 0.0
			_footstep()
		eye = lerpf(eye, EYE, minf(1.0, dt * 6.0))
	else:
		eye = lerpf(eye, seated.get("eye", 1.05), minf(1.0, dt * 4.0))
		if Slot.down(self, KEY_W) or Slot.down(self, KEY_S) or Slot.down(self, KEY_A) or Slot.down(self, KEY_D):
			_stand()
	_place()
	if not frozen_sky:
		_follow_castle()
	_apply(dt)
	_alive(dt)
	_prompt()

func _footstep() -> void:
	var n := randi() % 4 + 1
	_once("footstep_fir_%d" % n, -24.0, Vector3.INF, randf_range(0.74, 0.86))

func _place() -> void:
	var b := sin(bob) * 0.012 if seated.is_empty() else 0.0
	cam.position = Vector3(pos.x, eye + floor_y + b, pos.y)
	cam.rotation = Vector3(pitch, yaw, 0)
	var want := 18.0 if zooming else Settings.view_fov(68.0)
	cam.fov = lerpf(cam.fov, want, 0.2)
	sea.position.x = cam.position.x
	sea.position.z = cam.position.z

func _prompt() -> void:
	var text := ""
	if not seated.is_empty():
		text = "get up      E"
	elif zooming:
		text = "lower the glass      E"
	else:
		var i := _look()
		if i >= 0:
			var t: Dictionary = things[i]
			text = t.words.call() if t.words is Callable else str(t.words)
	if text != held:
		held = text
	Subtitles.say_prompt(hint, text)
	if note_t > 0.0:
		note_t -= get_process_delta_time()
		note.modulate.a = clampf(note_t, 0.0, 1.0)
		if note_t <= 0.0:
			note.visible = false

# ---------------------------------------------------------------- life: lightning, owls, a falling star, the lighthouse
func _alive(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 2.6)
	if wx == 3:
		next_flash -= dt
		if next_flash <= 0.0:
			next_flash = randf_range(9.0, 24.0)
			flash = 1.0
			thunder.append(randf_range(2.5, 9.0))
	for k in range(thunder.size() - 1, -1, -1):
		thunder[k] -= dt
		if thunder[k] <= 0.0:
			var after: float = thunder[k]
			thunder.remove_at(k)
			_once("wings/weather/thunder_" + ["near", "mid", "far"][randi() % 3], -11.0)
	if hour_i == 0 and wx < 2:
		next_owl -= dt
		if next_owl <= 0.0:
			next_owl = randf_range(35.0, 90.0)
			_once("owl_hoot_distant", -20.0, cam.position + Vector3(randf_range(-25, 25), 4.0, randf_range(-25, 25)))
		next_shoot -= dt
		if next_shoot <= 0.0 and shoot_t < 0.0:
			next_shoot = randf_range(40.0, 100.0)
			shoot_t = 0.0
			var side := 1.0 if randf() < 0.5 else -1.0
			var a := randf_range(0.0, TAU)
			sky_m.set_shader_parameter("shoot_from", Vector3(cos(a), 0.78, sin(a)).normalized())
			sky_m.set_shader_parameter("shoot_to", Vector3(cos(a + 0.5 * side), 0.45, sin(a + 0.5 * side)).normalized())
	if shoot_t >= 0.0:
		shoot_t += dt / 1.1
		last_star = clock
		if shoot_t >= 1.0:
			shoot_t = -1.0
			sky_m.set_shader_parameter("shoot", 0.0)
		else:
			sky_m.set_shader_parameter("shoot", shoot_t)
	beam_rot += dt * 0.7
	if lighthouse_beam != null:
		lighthouse_beam.rotation.y = beam_rot
	if ferry != null:
		ferry.position.y = Build.SEA - 0.4 + sin(clock * 0.8) * (0.2 + cur.rough * 0.3)
		ferry.rotation.z = sin(clock * 0.8 + 1.0) * 0.05 * (1.0 + cur.rough)
		ferry.position.x = -190.0 + sin(clock * 0.004) * 40.0
	build.tick(dt)

var last_star := -100.0
var frozen_sky := false      # a check or a picture holds the sky where it set it
