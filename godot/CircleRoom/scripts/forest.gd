extends Node3D
## The forest outside the castle (docs/world_plan.md, "the forest path"): out through the Founders' Court's north gate, a
## hemlock tunnel opens on the graveyard clearing (lych-gate, the ruined chapel's gable, Wynn's grave under the one maple),
## then the path switchbacks down through misty Pacific Northwest woods toward Corvain and the sea, which shows only in
## slots between the trunks (docs/art_direction_forest_corvain.md). Wynn sleeps by day and walks by night, and will walk
## with you if you ask. Two side-trail mouths: leg 1 to the Antler Glade, leg 3 to the Moon Circle, the Elder Cedar and,
## unmarked, a reading nook somebody made in a fallen log.
##   W A S D walk, Shift hurries, mouse looks, E uses what the line at the bottom says, F the other choice where there is
##   one, T the hour, R the weather, N the map. The forest keeps the castle's clock and weather (scripts/weather.gd).
## Built by scripts/forest_build.gd from scripts/forest_world.gd (the land) and scripts/forest_mesh.gd (the shapes).
## Checked by scripts/forest_check.gd (-- --foresttest).

const FxRain := preload("res://scripts/fx_rain.gd")
const FxStorm := preload("res://scripts/fx_storm.gd")
const Build := preload("res://scripts/forest_build.gd")
const Bough := preload("res://scripts/bough_mesh.gd")
const World := preload("res://scripts/forest_world.gd")
const Castle := preload("res://scripts/castle.gd")
const LightLook := preload("res://scripts/light_look.gd")
const Subtitles := preload("res://scripts/subtitles.gd")
const Weather := preload("res://scripts/weather.gd")
const Roof := preload("res://scripts/rooftops.gd")
const Journal := preload("res://scripts/journal.gd")
const Sound := preload("res://scripts/forest_sound.gd")
const Ghosts := preload("res://scripts/forest_ghosts.gd")

const EYE := 1.62
const BODY := 0.26
const WALK := 1.5      # the art direction paces the walk at about a metre a second, an easy stroll
const HURRY := 3.0
const MOON_DIR := Vector3(-0.5, 0.55, 0.65)
const KIND_WX := {"clear": 0, "drizzle": 1, "rain": 2, "storm": 3, "fog": 0, "snow": 0}
const WEATHERS := [{"w": 0.0, "rain": 0.0}, {"w": 0.45, "rain": 0.3}, {"w": 0.8, "rain": 0.65}, {"w": 1.0, "rain": 1.0}]
const AT_HOUR := [23.0, 6.5, 17.5, 12.0]
const STORM_GREY := {"zen": "1d2430", "hor": "3c4859", "cloud_col": "2b3342", "fog": "2a3240"}

var id := "forest"
var mood := 0
var data := {"moods": [{"id": "day"}]}      # the music (scripts/music.gd) reads what the sky is like from here

var build: Build
var world: World
var cam: Camera3D
var env := Environment.new()
var sky_m := ShaderMaterial.new()
var sun_light := DirectionalLight3D.new()
var moon_light := DirectionalLight3D.new()
var hand_lamp := OmniLight3D.new()
var sea: MeshInstance3D
var sea_m := ShaderMaterial.new()

var pos := Vector2(0.0, 1.5)
var yaw := PI
var pitch := -0.05
var floor_y := 0.0
var eye := EYE
var bob := 0.0
var clock := 0.0
var stepped := 0.0
var speed := 0.0

var hour_i := 3
var hour_f := 12.0
var wx := 0
var fog_k := 0.0
var cur := {}
var night := 0.0          # 0 by day, 1 deep night (lamps, ghosts, glow)
var frozen_sky := false   # a check or a picture holds the sky where it set it

var things := []
var seated := {}
var zooming := false
var leaving := false
var held := ""
var hint := Label.new()
var note := Label.new()
var note_t := 0.0
var rain: GPUParticles3D
var bolt: FxStorm
var trail_lights := []    # the first wisps on the side trails, at dusk
var sound: Node
var ghosts: Node
var flash := 0.0
var next_flash := 14.0
var thunder := []
var in_ring := -1
var pixie_t := 0.0
var pixies: MultiMeshInstance3D
var pixie_at := Vector3.ZERO
var gust := 0.0
var gust_t := 6.0
var last_place := ""
var carrying := ""        # "rabbit" once you have found Tilly's rabbit
var wisp: OmniLight3D     # the wisp you freed: your little lantern
var wisp_orb: MeshInstance3D

func _ready() -> void:
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X
	var t0 := Time.get_ticks_msec()
	build = Build.new()
	build.setup(self)
	world = build.world
	print("forest built in %d ms: %d trees, %s" % [Time.get_ticks_msec() - t0, build.trees, str(build.counts)])
	_environment()
	_camera()
	_hud()
	_rain()
	_trail_lights()
	_pixies()
	sound = Sound.new()
	sound.name = "ForestSound"
	add_child(sound)
	sound.setup(self)
	ghosts = Ghosts.new()
	ghosts.name = "Ghosts"
	add_child(ghosts)
	ghosts.setup(self)
	_things()
	var from: String = vp.get_meta("castle_arrive", "")
	vp.remove_meta("castle_arrive")
	for a in Slot.args(self):
		if from == "" and a.begins_with("--arrive="):
			from = a.trim_prefix("--arrive=")
	_arrive(from)
	if Journal.has(self, "forest:wisp_freed"):
		_wisp_companion()
	Journal.place(self, "forest", "the Forest Path")
	_follow_castle()
	cur = _goal()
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
	var castle_map = load("res://scripts/castle_map.gd").new()
	extras.add_child(castle_map)
	castle_map.setup(self, "forest")
	Settings.apply_quality(self)
	if Slot.has(self, "--foresttest"):
		add_child(load("res://scripts/forest_check.gd").new())
	if Slot.has(self, "--fpslog"):
		add_child(load("res://scripts/perf_log.gd").new())
	for a in Slot.args(self):
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))

## a few pictures from your own eyes, then quit (a dev tool):
##   -- --shots="x,z,yaw_deg,pitch_deg,hour[,weather];..." [--out=<folder>]   yaw 0 looks toward +z, down the path
func _shots(list: String) -> void:
	var out := "res://shots/forest"
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	frozen_sky = true
	var i := 0
	for v in list.split(";", false):
		var f := v.split(",")
		pos = Vector2(float(f[0]), float(f[1]))
		yaw = deg_to_rad(float(f[2])) + PI
		pitch = deg_to_rad(float(f[3]))
		hour_f = float(f[4])
		wx = int(f[5]) if f.size() > 5 else 0
		floor_y = world.floor_at(pos.x, pos.y)
		cur = {}
		RenderingServer.render_loop_enabled = false      # the sky and the light settle undrawn, then a few drawn frames
		for k in 40:
			if k == 32:
				RenderingServer.render_loop_enabled = true
			await get_tree().process_frame
		print("  triangles %d, draws %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var img := get_viewport().get_texture().get_image()
		img.save_jpg("%s/forest_%d.jpg" % [out, i], 0.88)
		print("SHOT %s/forest_%d.jpg" % [out, i])
		i += 1
	get_tree().quit()

func _arrive(from: String) -> void:
	if from == "forest/corvain":      # up from Corvain: just short of its arch, looking back up the path
		var b: Vector3 = build.spots.corvain_in
		pos = Vector2(b.x, b.z)
		yaw = build.spots.corvain_in_yaw.x
		floor_y = world.floor_at(pos.x, pos.y)
		return
	# through the Forest Gate (the only way in for now): just inside it, looking down the hemlock tunnel
	pos = Vector2(0.0, 1.5)
	yaw = PI
	floor_y = world.floor_at(pos.x, pos.y)

# ---------------------------------------------------------------- sky, light, weather
func _environment() -> void:
	sky_m.shader = load("res://shaders/rooftop_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_m
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	LightLook.film(env, 0.1)
	env.glow_bloom = 0.06      # lights bloom a little in wet air
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH      # the art direction gives the fog as distances: full grey at fog_end
	env.fog_depth_begin = 4.0
	env.fog_depth_curve = 1.6
	env.fog_sky_affect = 0.85
	env.fog_aerial_perspective = 0.35
	env.ssao_radius = 1.4
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	LightLook.watch(self, env)
	LightLook.eye(w, 0.2, 0.7, 1.15)
	env.volumetric_fog_density = 0.006      # the air between the trunks: the sun comes down through it in shafts
	env.volumetric_fog_length = 56.0
	env.volumetric_fog_anisotropy = 0.7
	env.volumetric_fog_ambient_inject = 0.12
	for l in [sun_light, moon_light]:
		l.shadow_enabled = true
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		l.directional_shadow_max_distance = 48.0
		LightLook.lamp(l)
		l.light_volumetric_fog_energy = 1.6 if l == sun_light else 0.5
		l.light_specular = 0.3
		add_child(l)
	moon_light.light_color = Color("b9c6ff")
	sea_m.shader = load("res://shaders/forest_sea.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000, 6000)
	sea = MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = sea_m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position = Vector3(0, World.SEA_Y, 2900.0)
	add_child(sea)

func _camera() -> void:
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 1400.0
	add_child(cam)
	cam.current = true
	hand_lamp.light_color = Color(1.0, 0.78, 0.5)
	hand_lamp.omni_range = 9.0
	hand_lamp.omni_attenuation = 1.3
	hand_lamp.light_energy = 0.0
	hand_lamp.shadow_enabled = false
	hand_lamp.position = Vector3(0.35, -0.45, -0.3)
	cam.add_child(hand_lamp)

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
		l.custom_minimum_size.x = 820
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.offset_bottom = -70
	note.offset_bottom = -128
	Subtitles.prompt(hint)
	Subtitles.prompt(note)
	note.visible = false

func _rain() -> void:
	rain = FxRain.new(true, 5600, Vector2(0.9, 0.35))      # the trees take the wind; the fallen giant and the boughs are a roof
	add_child(rain)
	bolt = FxStorm.new()
	bolt.far = 900.0
	bolt.high = 380.0
	bolt.foot = World.SEA_Y
	add_child(bolt)

func _glow_material(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	return m

## the first wisps of the evening, where the side trails leave the path (the art direction's only "made" light besides the
## gate lantern and Wynn): a few slow teal motes at dusk and through the night
func _trail_lights() -> void:
	var dot := SphereMesh.new()
	dot.radius = 0.03
	dot.height = 0.06
	dot.radial_segments = 4
	dot.rings = 2
	dot.material = _glow_material(Color(0.55, 0.9, 0.95), 3.0)
	for p in build.trail_wisps:
		var f := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(4, 0.8, 4)
		pm.gravity = Vector3.ZERO
		pm.initial_velocity_min = 0.03
		pm.initial_velocity_max = 0.12
		pm.spread = 180.0
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.5
		pm.turbulence_noise_scale = 3.0
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0))
		fade.add_point(0.4, Color(1, 1, 1, 1))
		fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
		var gt := GradientTexture1D.new()
		gt.gradient = fade
		pm.color_ramp = gt
		f.process_material = pm
		f.draw_pass_1 = dot
		f.amount = 9
		f.lifetime = 9.0
		f.preprocess = 9.0
		f.position = p
		f.emitting = false
		f.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 6, 12))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		trail_lights.append(f)

## pixies: a ring of little lights that dance round a mushroom ring when you stand in it at night
func _pixies() -> void:
	var dot := SphereMesh.new()
	dot.radius = 0.04
	dot.height = 0.08
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = _glow_material(Color(1.0, 0.75, 0.95), 5.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dot
	mm.instance_count = 14
	pixies = MultiMeshInstance3D.new()
	pixies.multimesh = mm
	pixies.visible = false
	pixies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pixies)

func _sky_kind() -> void:
	fog_k = 1.0 if Weather.kind(self) == "fog" else 0.0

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
	data.moods[0].id = ["night", "dawn", "gold", "day"][hour_i] if wx == 0 else ["rain", "rain", "storm"][wx - 1]

func _goal() -> Dictionary:
	var h: Dictionary = Roof.look_at_hour(hour_f)
	var w: Dictionary = WEATHERS[wx]
	var k: float = w.w
	var g := {}
	for key in ["zen", "hor", "under", "cloud_col", "fog", "amb", "sun_col"]:
		var c := Color(h[key])
		if STORM_GREY.has(key):
			c = c.lerp(Color(STORM_GREY[key]), k * 0.75)
		if fog_k > 0.0 and key in ["hor", "zen", "fog", "cloud_col", "amb"]:
			c = c.lerp(Color(h.fog).lerp(Color(0.6, 0.64, 0.68) * (0.25 + 0.75 * h.amb_e * (1.0 - h.stars * 0.8)), 0.5), fog_k * (0.75 if key != "zen" else 0.45))
		g[key] = c
	# the forest's own air: greener and bluer than the open sky, and thicker
	g.fog = (g.fog as Color).lerp(Color(0.42, 0.52, 0.5) * (0.3 + 0.7 * h.amb_e) * (1.0 - 0.8 * h.stars), 0.45)
	var nk := clampf(h.stars, 0.0, 1.0)      # foxfire night (F5): violet fog and sky, a teal-touched ambient, never flat blue
	g.fog = (g.fog as Color).lerp(Color("3a3358"), 0.85 * nk)
	g.hor = (g.hor as Color).lerp(Color("3a3358"), 0.55 * nk)
	g.zen = (g.zen as Color).lerp(Color("17142a"), 0.45 * nk)
	g.amb = (g.amb as Color).lerp(Color("4a4a78").lerp(Color("4fe0b5"), 0.15), 0.45 * nk)
	g.amb = (g.amb as Color).lerp(Color(0.42, 0.55, 0.45), 0.3)
	g.moon = h.moon * (1.0 - 0.8 * k) * (1.0 - 0.6 * fog_k)
	g.sun = h.sun * (1.0 - 0.75 * k)
	g.stars = h.stars * (1.0 - k) * (1.0 - 0.9 * fog_k)
	g.cloud = maxf(h.cloud, 0.3 + 0.7 * k)
	g.fog_end = fog_end(hour_f, wx, fog_k)
	g.amb_e = maxf(h.amb_e * (1.0 - 0.25 * k) * lerpf(0.55, 0.8, k), 0.2)      # the night's ambient floor: dark, never black
	g.moon_l = h.moon_l * (1.0 - 0.8 * k) * 0.8
	g.sun_l = h.sun_l * (1.0 - 0.9 * k) * 2.4      # the sun is the light; what the sky fills in is stops below it
	g.lamp = clampf(h.lamp * (1.0 + 0.3 * k) + 0.4 * fog_k, 0.0, 1.3)
	g.exposure = h.exposure * (1.08 if h.stars < 0.5 else 1.25)
	g.rain = w.rain
	g.wet = maxf(k, 0.35 * fog_k)
	g.sun_dir = h.sun_dir
	g.rough = 0.25 + 0.6 * k
	g.night = clampf(h.stars, 0.0, 1.0)
	g.shafts = h.sun * (1.0 - k) * (1.0 - fog_k) * (1.0 - h.stars)
	return g

## how far you can see (docs/art_direction_forest_corvain.md, "fog"): dawn 45 m, morning 60, golden hour 70, dusk 35,
## night 25; drizzle pulls it to 40, rain and storm to 28; the fog weather to 18 (the side trails' night distance)
static func fog_end(h: float, weather: int, fog: float) -> float:
	var keys := [[0.0, 25.0], [5.0, 25.0], [6.5, 45.0], [9.0, 60.0], [15.5, 62.0], [17.5, 70.0], [19.5, 35.0], [21.5, 25.0], [24.0, 25.0]]
	var d := 25.0
	for i in keys.size() - 1:
		if h >= keys[i][0] and h <= keys[i + 1][0]:
			d = lerpf(keys[i][1], keys[i + 1][1], smoothstep(keys[i][0], keys[i + 1][0], h))
			break
	if weather == 1:
		d = minf(d, 40.0)
	elif weather >= 2:
		d = minf(d, 28.0)
	return lerpf(d, minf(d, 18.0), fog)

func _ease_to(goal: Dictionary, dt: float) -> void:
	var f := 1.0 - exp(-1.6 * dt)
	for key in goal:
		if not cur.has(key):
			cur[key] = goal[key]
		elif goal[key] is Color or goal[key] is Vector3:
			cur[key] = cur[key].lerp(goal[key], f)
		else:
			cur[key] = lerpf(cur[key], goal[key], f)

func _apply(dt: float) -> void:
	_ease_to(_goal(), dt)
	night = cur.night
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
	env.fog_depth_end = cur.fog_end
	env.fog_density = 1.0
	env.fog_light_energy = lerpf(1.0, 0.62, clampf(cur.sun_l, 0.0, 1.0))      # far trees sink into the sky's own brightness, never whiter than it
	env.ambient_light_color = cur.amb
	env.ambient_light_energy = cur.amb_e + flash * 2.0
	env.tonemap_exposure = cur.exposure * LightLook.EV
	moon_light.light_energy = cur.moon_l * 0.75
	moon_light.visible = cur.moon_l > 0.02
	moon_light.global_transform = Transform3D(Basis.looking_at(-MOON_DIR.normalized(), Vector3.UP), Vector3.ZERO)
	sun_light.light_energy = cur.sun_l
	sun_light.light_color = cur.sun_col
	sun_light.visible = cur.sun_l > 0.02
	var sd: Vector3 = (cur.sun_dir as Vector3).normalized()
	if sd.y < 0.15:
		sd = Vector3(sd.x, 0.15, sd.z).normalized()      # low sun still comes over the canopy
	sun_light.global_transform = Transform3D(Basis.looking_at(-sd, Vector3.UP if absf(sd.y) < 0.99 else Vector3.FORWARD), Vector3.ZERO)
	hand_lamp.light_energy = 0.45 * night + 0.2 * fog_k
	var lamp: float = cur.lamp
	build.pane_mat.emission_energy_multiplier = 3.0 * lamp
	for l in build.lamps:
		l[0].light_energy = l[1] * lamp
	for m in [build.foliage, build.ground] + Bough.materials():
		m.set_shader_parameter("wet", cur.wet)
	for m in Bough.materials():
		m.set_shader_parameter("cover", 0.0)      # (the garden's snow: the wood has none)
		m.set_shader_parameter("glow_at_night", clampf(night * 1.2 + fog_k * 0.4, 0.0, 1.0))
		m.set_shader_parameter("wind", 0.3 + 0.7 * cur.rain)
		m.set_shader_parameter("gust", gust)
	build.foliage.set_shader_parameter("glow_at_night", clampf(night * 1.2 + fog_k * 0.4, 0.0, 1.0))
	build.foliage.set_shader_parameter("wind", 0.3 + 0.7 * cur.rain)
	build.foliage.set_shader_parameter("gust", gust)
	var rm = get_meta("ridge_mat") if has_meta("ridge_mat") else null
	if rm != null:
		rm.set_shader_parameter("horizon", (cur.fog as Color).lerp(cur.hor, 0.5))
		rm.set_shader_parameter("ridge", (cur.zen as Color).lerp(Color(0.2, 0.26, 0.32), 0.5).darkened(0.2))
		rm.set_shader_parameter("haze", clampf(1.25 - cur.fog_end / 80.0, 0.2, 0.95))
	var shaft := float(cur.shafts)
	for s in build.shafts:
		s[2].set_shader_parameter("strength", 0.11 * shaft)
		s[2].set_shader_parameter("tint", (cur.sun_col as Color).lerp(Color(1, 0.95, 0.8), 0.4))
		s[0].visible = shaft > 0.02
	var mist_col: Color = (cur.fog as Color).lightened(0.15)
	for m in build.mists:
		m.material_override.set_shader_parameter("tint", mist_col)
	for p in build.knot_drips:
		p.emitting = cur.rain > 0.2
	rain.emitting = cur.rain > 0.02
	rain.amount_ratio = clampf(cur.rain, 0.05, 1.0)
	rain.tint((cur.fog as Color).lightened(0.05))
	build.water.set_shader_parameter("rain", clampf(cur.rain, 0.0, 1.0))
	var wisps_out := hour_f > 18.5 or hour_f < 5.0
	for f in trail_lights:
		f.emitting = wisps_out and cur.rain < 0.5
	for m in build.ankle_mists:
		m.visible = night > 0.25 or hour_f > 18.5
	build.foxfire_mat.albedo_color = Color("4a2e1e").lerp(Build.FOXFIRE.darkened(0.75), night)      # by day the veins are only wood
	build.foxfire_mat.emission_energy_multiplier = 1.6 * clampf(night * 1.2 - 0.1, 0.0, 1.0)
	var sun_in := float(cur.sun_l) > 0.1 and night < 0.3 and float(cur.rain) < 0.2
	for sp in build.sun_spots:
		sp.visible = sun_in
		sp.transparency = clampf(1.0 - float(cur.sun_l) * 0.6, 0.2, 0.9)

## the shafts stand along the sun: a pair of crossed sheets from the canopy down to the ground
func _orient_shafts() -> void:
	var sd: Vector3 = (cur.sun_dir as Vector3).normalized()
	if sd.y < 0.25:
		sd = Vector3(sd.x, 0.25, sd.z).normalized()
	for s in build.shafts:
		var mi: MeshInstance3D = s[0]
		if not mi.visible:
			continue
		var up := sd
		var side := up.cross(Vector3.UP if absf(up.y) < 0.98 else Vector3.RIGHT).normalized()
		if mi.get_meta("cross") == 1:
			side = side.rotated(up, PI * 0.5)
		var fwd := side.cross(up).normalized()
		mi.global_transform = Transform3D(Basis(side, up, fwd), s[1])

# ---------------------------------------------------------------- what can be used
func say(text: String, secs := 0.0) -> void:
	note.text = text
	note.visible = true
	note_t = secs if secs > 0.0 else clampf(3.0 + text.length() * 0.055, 4.5, 13.0)

func add_thing(t: Dictionary) -> void:
	things.append(t)

func _things() -> void:
	var s: Dictionary = build.spots
	add_thing({"id": "gate", "at": s.gate + Vector3(0, 1.4, 0), "half": Vector3(2.2, 1.4, 0.4), "range": 4.0, "words": "go back through the Forest Gate", "act": _go_in, "travel": true})
	add_thing({"id": "corvain", "at": s.corvain, "half": Vector3(2.4, 1.6, 0.5), "range": 5.0, "words": "go on down into Corvain", "travel": true, "act": _go_corvain})
	# the two benches and the swing
	for b in ["grave", "view"]:
		var at: Vector3 = s["bench_" + b]
		var by: float = s["bench_" + b + "_yaw"].x
		add_thing({"id": "bench_" + b, "at": at + Vector3(0, 0.5, 0), "half": Vector3(0.9, 0.4, 0.3), "range": 2.6, "words": "sit on the mossy bench", "act": func(): sit(at, by + PI, 1.05)})
	add_thing({"id": "swing", "at": s.swing_node + Vector3(0, 0.6, 0), "half": Vector3(0.4, 0.4, 0.3), "range": 2.4, "words": "sit on the swing", "act": func(): sit(s.swing_node, s.nook_yaw.x + PI, 1.0, true)})
	add_thing({"id": "spyglass", "at": s.spyglass + Vector3(0, 1.2, 0), "half": Vector3(0.3, 0.25, 0.3), "range": 2.6, "words": "look through the spyglass", "act": _spyglass})
	# the Moon Circle, the Antler Glade, the Elder Cedar
	add_thing({"id": "moon_altar", "at": s.moon_altar + Vector3(0, 0.6, 0), "half": Vector3(1.1, 0.3, 1.1), "range": 2.8, "words": "rest a hand on the altar stone", "act": _moon_altar})
	add_thing({"id": "antler", "at": s.antler_altar + Vector3(0, 0.8, 0), "half": Vector3(1.1, 0.4, 1.1), "range": 3.0, "words": "bow to the stump", "act": _bow,
		"alt_words": "touch the antlers", "alt": _touch_antlers})
	add_thing({"id": "cedar_hollow", "at": s.cedar_hollow, "half": Vector3(0.6, 0.9, 0.4), "range": 3.0, "words": "knock on the little door", "act": _hollow})
	# the reading nook
	var nyaw: float = s.nook_yaw.x
	add_thing({"id": "nook_cushion", "at": s.nook_cushion, "half": Vector3(0.5, 0.3, 0.5), "range": 2.4, "words": "curl up on the cushion", "act": func(): sit(s.nook_cushion - Vector3(0, 0.5, 0), nyaw - PI * 0.5, 0.75)})
	add_thing({"id": "nook_books", "at": s.nook_books, "half": Vector3(0.3, 0.2, 0.3), "range": 2.4, "words": "take a book from the pile", "act": _read_book})
	add_thing({"id": "nook_tea", "at": s.nook_tea, "half": Vector3(0.15, 0.15, 0.15), "range": 2.4, "words": "open the tea tin", "act": func():
		say("Smoky black tea and a folded note: 'Help yourself. Put the lid back on or the slugs get in. Whoever was here before you.'")
		Journal.add(self, "forest", "forest:nook", "Found a reading nook in a hollow log past the Moon Circle, with somebody's tea.", "find")})
	add_thing({"id": "nook_lamp", "at": s.nook_lamp, "half": Vector3(0.2, 0.25, 0.2), "range": 2.4,
		"words": func(): return "put out the lantern" if build.nook_lamp.light_energy > 0.0 else "light the little lantern", "act": func(): set_nook_lamp(build.nook_lamp.light_energy <= 0.0)})
	# the graveyard
	add_thing({"id": "angel", "at": s.angel + Vector3(0, 1.0, 0), "half": Vector3(0.7, 0.5, 0.7), "range": 3.0, "words": "read the plinth", "act": func():
		say("Carved under the weeping angel: FOR ALL WHO WERE LOVED AND THEN FORGOTTEN. And someone has scratched underneath, much later: you weren't, though.")})
	add_thing({"id": "chapel", "at": s.chapel + Vector3(0, 2.0, 0.6), "half": Vector3(1.6, 1.6, 0.6), "range": 4.0, "words": "look through the chapel window", "act": func():
		say("No roof, no floor to speak of: ferns where the pews were, and a hemlock growing up through the aisle. Someone has set a jam jar of moss on the sill, as if for a service.")
		Journal.add(self, "forest", "forest:chapel", "Looked into the ruined chapel at the end of the graveyard. A hemlock is growing up the aisle.", "find"),
		"alt_words": func(): return "say good evening to the raven" if night > 0.3 else "", "alt": func():
			say("The raven on the gable looks at you for a long moment, then says, quite clearly, 'Hm.' It is the most judgement you have ever received from a bird.")
			sound.once("wings/castle/beam_creak_2", -18.0, s.raven, 1.6)})
	add_thing({"id": "wynn_grave", "at": s.wynn_grave_stone, "half": Vector3(0.45, 0.8, 0.2), "range": 2.6, "words": "read the slate", "act": func():
		say("WYNN, KEEPER OF THE CASTLE'S BOOKS. She never lost a page. (One was misfiled, and she would like that on the record.) The roses are fresh. They always are.")
		Journal.add(self, "forest", "forest:wynn_grave", "Read Wynn's gravestone in the forest graveyard. Somebody keeps leaving her fresh roses.", "find"),
		"alt_words": func(): return "" if Journal.has(self, "forest:wynn_rose") else "straighten the roses", "alt": func():
			say("You set the roses straight in their jar. Somewhere behind you a page turns, though there is no book open but the stone one.")
			Journal.add(self, "forest", "forest:wynn_rose", "Straightened the roses on Wynn's grave.", "kind")})
	add_thing({"id": "wisp_jar", "at": s.wisp_jar, "half": Vector3(0.15, 0.15, 0.15), "range": 2.4,
		"words": func(): return "" if Journal.has(self, "forest:wisp_freed") else "open the little lantern and free the wisp",
		"act": _free_wisp, "alt_words": "leave it be", "alt": func(): say("The wisp hums against the glass. It does not seem unhappy. It does seem to be watching you.")})
	for c in build.candles:
		var cd: Dictionary = c
		add_thing({"id": cd.id, "at": cd.at + Vector3(0, 0.2, 0), "half": Vector3(0.08, 0.12, 0.08), "range": 2.0, "cone": 0.3,
			"words": func(): return "snuff the candle" if cd.lit else "light a candle", "act": func(): set_candle(cd, not cd.lit)})
	# the slug that needs help across the path, on the first switchback leg
	var sp := world.path_at(112.0)
	sp.x += 0.5
	sp.y = world.height(sp.x, sp.z)
	build.add_inst("slug", 0, sp, Vector3.ONE * 1.5, 0.4)
	build._commit_batches()
	spots_slug = sp
	add_thing({"id": "slug", "at": sp + Vector3(0, 0.05, 0), "half": Vector3(0.15, 0.06, 0.1), "range": 2.2, "cone": 0.35,
		"words": func(): return "" if Journal.has(self, "forest:slug") else "help the banana slug across", "act": func():
		say("You lift it on a leaf to the far verge. It looks back at you with both eye-stalks, which is the slug word for thank you.")
		Journal.add(self, "forest", "forest:slug", "Helped a banana slug across the forest path. It was very slow about saying thank you.", "kind"),
		"alt_words": "let it take its time", "alt": func(): say("It will be there till Tuesday. It has made its peace with that.")})
	add_thing({"id": "bell", "at": s.bell, "half": Vector3(0.25, 0.3, 0.25), "range": 6.0, "cone": 0.2, "words": "ring the chapel bell",
		"act": func():
			say("One low note rolls out over the stones and into the trees. Somewhere far down the hill, very faintly, a harbour bell answers.")
			sound.chime(0.5)
			Journal.add(self, "forest", "forest:bell", "Rang the bell on the Stump Chapel. A harbour bell answered from Corvain.", "find")})
	add_thing({"id": "throat_sign", "at": s.throat_sign, "half": Vector3(0.55, 0.2, 0.1), "range": 3.0, "words": "read the sign",
		"act": func(): say("THE FOREST PATH. Corvain, downhill, about forty minutes on foot (or four, if you hurry). Through the old cedar, then the graveyard. Mind the residents.")})
	_trail_notes()
	ghosts.things()

var spots_slug := Vector3.ZERO

## seven trail notes, about one per thirty metres of path at most (the art direction: no more than one thing per 25 m)
func _trail_notes() -> void:
	# [metres along the main path, which side (+ right), text]
	var notes := [
		[10.0, 1.0, "A note pinned to a stake, in loopy handwriting: 'Welcome to the Wood! Rules: (1) stay on the path after dark, (2) say good evening to the ghosts, they're terribly polite, (3) do NOT feed the slugs your biscuits. They will follow you home. M., third year.' There is a doodle of a slug wearing a crown."],
		[60.0, 1.0, "'The librarian walks here after dark. Ask her nicely and she'll walk with you. She knows every root on the path and will tell you about all of them.'"],
		[106.0, -1.0, "'DON'T. (everyone)' And underneath, in different ink: 'It's fine by day. Probably. Bow to the stump and it'll know you're nice.' An arrow points off between the trees."],
		[136.0, 1.0, "'Climb the roots and look up, then out. No, further. There. THE SEA.'"],
		[182.0, -1.0, "'Stand in the ring at night. Trust me. R.' A tiny drawing of a mushroom with a hat on. An arrow points along a darker trail."],
		[212.0, 1.0, "'Best seat in the wood. On a clear day you can see the sea. On a foggy day you can see fog. Both are nice.'"],
		[246.0, -1.0, "'Past the Moon Circle the ferns part if you're patient. Somebody made a reading nook out there. Bring your own tea (or borrow theirs, they never notice).'"],
	]
	var b := preload("res://scripts/forest_mesh.gd").B.new()
	var placed := 0
	for n in notes:
		var s0: float = n[0]
		if s0 > world.main_len - 4.0:
			continue
		var c := world.path_at(s0)
		var d := world.path_dir(s0)
		var right := Vector2(-d.y, d.x) * float(n[1])
		var x := c.x + right.x * 1.6
		var z := c.z + right.y * 1.6
		var y := world.height(x, z)
		var at := Vector3(x, y, z)
		var face := Vector3(-right.x, 0, -right.y) * 0.05
		b.rod(at, at + Vector3(0, 1.15, 0), 0.04, 0.035, Color(0.3, 0.24, 0.17, 0.0), 5)
		b.box(at + Vector3(0, 1.0, 0) + face, Vector3(0.22, 0.28, 0.01), Color(0.92, 0.88, 0.76, 0.0), atan2(right.x, right.y))
		b.box(at + Vector3(0, 1.12, 0) + face * 1.2, Vector3(0.02, 0.02, 0.02), Color(0.7, 0.2, 0.2, 0.0))
		build.block(x, z, 0.12)
		var txt: String = n[2]
		var nid := "note%d" % int(s0)
		placed += 1
		add_thing({"id": nid, "at": at + Vector3(0, 1.0, 0), "half": Vector3(0.15, 0.18, 0.1), "range": 2.4, "words": "read the trail note", "act": func():
			say(txt)
			Journal.add(self, "forest", "forest:" + nid, "Read a trail note: " + txt.substr(0, 90) + ("…" if txt.length() > 90 else ""), "read")})
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = build.foliage
	mi.name = "TrailNotes"
	add_child(mi)
	build.counts["trail_notes"] = placed

func set_nook_lamp(on: bool) -> void:
	build.nook_lamp.light_energy = 0.9 if on else 0.0
	build.nook_pane.material_override.emission_energy_multiplier = 3.0 if on else 0.0
	sound.once("wings/candle/match_strike" if on else "wings/candle/candle_blow_out", -12.0)
	if on:
		Journal.add(self, "forest", "forest:nook_lamp", "Lit the little lantern in the reading nook. It made the whole log feel like a room.", "kind")

func set_candle(c: Dictionary, on: bool, quiet := false) -> void:
	c.lit = on
	c.flame.visible = on
	c.light.light_energy = (0.9 if c.big else 0.6) if on else 0.0
	if quiet:
		return
	sound.once("wings/candle/match_strike" if on else "wings/candle/candle_blow_out", -12.0)
	if on:
		var lit := 0
		for k in build.candles:
			lit += 1 if k.lit else 0
		if lit >= 6:
			Journal.add(self, "forest", "forest:candles", "Lit candles in the graveyard for people I never met. It seemed the thing to do.", "kind")

func sit(at: Vector3, facing: float, eye_h: float, swing := false) -> void:
	seated = {"out": pos, "eye": eye_h, "swing": swing, "y": at.y}
	pos = Vector2(at.x, at.z)
	floor_y = at.y
	yaw = facing
	pitch = -0.05
	say("You sit. The forest carries on around you.", 2.5)

func _stand() -> void:
	var s := seated
	seated = {}
	if s.has("out"):
		pos = s.out
		floor_y = world.floor_at(pos.x, pos.y)

func _spyglass() -> void:
	zooming = true
	yaw = build.spots.spyglass_yaw.x
	pitch = -0.08
	say("Through the glass, framed between two cedars: the sea, grey-green and enormous, and far out a white spark that might be Gull Rock Light.", 5.0)
	Journal.add(self, "forest", "forest:spyglass", "Looked at the sea through the brass spyglass by the view bench.", "find")

func _moon_altar() -> void:
	if night > 0.5 and wx < 2:
		say("The stone hums under your palm, low as a cat. Round the ring the moonshrooms brighten, and something small and bright begins to dance.")
		_start_pixies(build.spots.moon_altar, 3.4)
		Journal.add(self, "forest", "forest:moon_circle", "Touched the altar in the Moon Circle at night. It hummed, and pixies danced.", "magic")
	else:
		say("The stone is warm, though no sun has reached it. There is a crescent cut in the top, worn smooth by hands.")

func _bow() -> void:
	say("You bow. Somewhere in the hemlocks something much taller than you bows back; you hear the creak of it, and then nothing.")
	Journal.add(self, "forest", "forest:bowed", "Bowed to the stump in the Antler Glade. Something bowed back.", "secret")

func _touch_antlers() -> void:
	say("The antler is cold as a well. All at once the wind drops, every bird stops, and the mist comes up round your knees. You take your hand back. Slowly, the birds start again.")
	gust = 1.0
	sound.once("wings/castle/beam_creak_2", -6.0, build.spots.antler_altar + Vector3(8, 4, -6), 0.6)

func _hollow() -> void:
	if not Journal.has(self, "forest:rabbit_found") and ghosts.wants_rabbit():
		carrying = "rabbit"
		Journal.add(self, "forest", "forest:rabbit_found", "Found a small stuffed rabbit with one button eye in the Elder Cedar's hollow.", "find")
		say("Inside the hollow: a lantern, a shelf of acorns, a very small chair, and, tucked behind the chair, a stuffed rabbit with one button eye. You take it, carefully.")
		sound.once("wings/foley/cloth_pillow_1", -10.0)
	else:
		say("You knock. Nobody answers, so you peep: a tiny room in the tree, a lantern, a shelf of acorns sorted by size, a very small chair. A note on the chair: 'Back soon. The Tenant.'")
		Journal.add(self, "forest", "forest:hollow", "Peeked into the Elder Cedar's hollow. Somebody small lives there.", "find")

func _read_book() -> void:
	var books := [
		"'A Field Guide to Moss, Volume Two.' Someone has pressed a fern in chapter four and written 'this one' next to it.",
		"'The Tide and the Moon, A Correspondence.' It is letters. They are, unexpectedly, very romantic.",
		"'Ghosts: A Polite Introduction.' Chapter one: 'Never ask how they died. Ask what they liked to read.'",
		"A notebook of drawings of banana slugs. Thirty pages of slugs. The slug asleep, the slug annoyed, the slug wearing a tiny hat.",
		"'Pressed Flowers of the Coast.' A pressed fern falls out, and a ticket stub for a boat to Gull Rock.",
	]
	say(books[randi() % books.size()])
	sound.once("book_close", -10.0)

func _free_wisp() -> void:
	if Journal.has(self, "forest:wisp_freed"):
		return
	Journal.add(self, "forest", "forest:wisp_freed", "Let a wisp out of a lantern in the graveyard. It decided to stay with me.", "kind")
	say("You lift the little latch. The wisp pours out like light poured from a jug, circles you twice, and settles at your shoulder. It seems to have decided you are its lantern now. Or it is yours.")
	sound.chime(1.4)
	_wisp_companion()

func _wisp_companion() -> void:
	if wisp != null:
		return
	wisp = OmniLight3D.new()
	wisp.light_color = Color(0.55, 0.85, 1.0)
	wisp.omni_range = 6.0
	wisp.light_energy = 0.8
	wisp_orb = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.06
	sph.height = 0.12
	wisp_orb.mesh = sph
	wisp_orb.material_override = build.ghost_mat
	wisp_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wisp.add_child(wisp_orb)
	add_child(wisp)
	wisp.position = cam.position + Vector3(0.5, -0.2, 0.5)

func _start_pixies(at: Vector3, r: float) -> void:
	pixie_t = 22.0
	pixie_at = at
	pixies.set_meta("r", r)
	pixies.visible = true
	sound.chime(1.0)

func _go_corvain() -> void:
	if leaving:
		return
	leaving = true
	ghosts.leaving()
	sound.once("door_creak_open", -8.0)
	Castle.travel(self, "corvain/gate")

func _go_in() -> void:
	if leaving:
		return
	leaving = true
	ghosts.leaving()
	sound.once("door_creak_open", -8.0)
	Castle.travel(self, "founders-court/gate")

func _look_at_thing() -> int:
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
		for k in 3:
			p = (eyep + dir * maxf(0.1, dir.dot(p - eyep))).clamp(c - half, c + half)
		var d := eyep.distance_to(p)
		if eyep.distance_to(eyep.clamp(c - half, c + half)) > float(t.range) or d < 0.001:
			continue
		var turn := acos(clampf(dir.dot((p - eyep) / d), -1.0, 1.0))
		if turn < float(t.get("cone", 0.42)) and turn + d * 0.004 < least:
			if _words(t) == "":
				continue
			least = turn + d * 0.004
			best = i
	return best

func _words(t: Dictionary) -> String:
	return str(t.words.call()) if t.words is Callable else str(t.words)

func use_thing(i: int, alt := false) -> void:
	var t: Dictionary = things[i]
	if alt:
		if t.has("alt"):
			t.alt.call()
	else:
		t.act.call()

func thing(id_: String) -> int:
	for i in things.size():
		if things[i].id == id_:
			return i
	return -1

# ---------------------------------------------------------------- walking
func blocked(p: Vector2) -> bool:
	var cx := int(floor(p.x / 4.0))
	var cz := int(floor(p.y / 4.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var list = build.blocks.get(Vector2i(cx + dx, cz + dz))
			if list == null:
				continue
			for b in list:
				if Vector2(b.x, b.y).distance_to(p) < b.z + BODY:
					return true
	return false

func _inside(p: Vector2) -> bool:
	return absf(p.x) < World.WALK_X and p.y > World.WALK_Z0 and p.y < World.WALK_Z1

func stands(p: Vector2) -> bool:
	if not _inside(p) or blocked(p):
		return false
	var f := world.floor_at(p.x, p.y)
	if absf(f - floor_y) > 0.55:      # a step too steep (a cliff, a bank, the bridge's side)
		return false
	return true

func step(to: Vector2) -> void:
	for cand in [to, Vector2(to.x, pos.y), Vector2(pos.x, to.y)]:
		if cand.distance_to(pos) > 0.0001 and stands(cand):
			pos = cand
			return
	# round a trunk: slide along it
	var d := to - pos
	for a in [0.6, -0.6, 1.1, -1.1]:
		var c: Vector2 = pos + d.rotated(a) * 0.8
		if stands(c):
			pos = c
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
			_press_use(false)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_ENTER:
				_press_use(false)
			KEY_F:
				_press_use(true)
			KEY_T:
				var order := [0, 1, 3, 2]
				hour_i = order[(order.find(hour_i) + 1) % order.size()]
				hour_f = AT_HOUR[hour_i]
				Weather.set_hour(self, hour_f)
				say(["night", "dawn", "golden hour", "day"][hour_i], 2.5)
			KEY_R:
				var kinds := ["clear", "drizzle", "rain", "storm", "fog"]
				var now := Weather.kind(self)
				var nk: String = kinds[(kinds.find(now) + 1) % kinds.size()]
				Weather.set_kind(self, nk)
				_follow_castle()
				say({"clear": "clear", "drizzle": "drizzle", "rain": "steady rain", "storm": "storm", "fog": "fog in the trees"}[nk], 2.5)

func _press_use(alt: bool) -> void:
	if zooming:
		zooming = false
		return
	if not seated.is_empty():
		_stand()
		return
	var i := _look_at_thing()
	if i >= 0:
		use_thing(i, alt)

func _process(dt: float) -> void:
	dt = minf(dt, DebugFilm.max_step)
	clock += dt
	var was := pos
	if seated.is_empty():
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(cos(yaw), -sin(yaw))
		var move := Vector2(_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), _key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
		var dir := side * move.x - fwd * move.y
		if zooming and dir.length() > 0.001:
			zooming = false
		if dir.length() > 0.001:
			var wade := 0.6 if _in_water() else 1.0
			step(pos + dir.normalized() * (HURRY if Slot.down(self, KEY_SHIFT) else WALK) * wade * dt)
		var f := world.floor_at(pos.x, pos.y)
		floor_y = lerpf(floor_y, f, minf(1.0, dt * 10.0))
		var moved := was.distance_to(pos)
		speed = moved / maxf(dt, 0.0001)
		stepped += moved
		bob += moved * 4.2
		if stepped > 0.85:
			stepped = 0.0
			sound.footstep(_in_water(), not is_nan(world.on_bridge(pos.x, pos.y)))
		eye = lerpf(eye, EYE, minf(1.0, dt * 6.0))
	else:
		speed = 0.0
		eye = lerpf(eye, seated.get("eye", 1.05), minf(1.0, dt * 4.0))
		if Slot.down(self, KEY_W) or Slot.down(self, KEY_S) or Slot.down(self, KEY_A) or Slot.down(self, KEY_D):
			_stand()
	_place()
	if not frozen_sky:
		_follow_castle()
	_alive(dt)
	_apply(dt)
	_orient_shafts()
	_prompt()

func _in_water() -> bool:
	return world.hollow_d(pos.x, pos.y) < 0.0      # the wet hollows: squelch, and a little slower

func _place() -> void:
	var b := sin(bob) * 0.03 if seated.is_empty() else 0.0
	var sway := 0.0
	if seated.get("swing", false):
		sway = sin(clock * 1.4) * 0.35
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	cam.position = Vector3(pos.x, eye + floor_y + b, pos.y) + fwd * sway
	cam.rotation = Vector3(pitch + sway * 0.12, yaw, 0)
	var want := 16.0 if zooming else Settings.view_fov(70.0)
	cam.fov = lerpf(cam.fov, want, 0.15)
	sea.position.x = cam.position.x
	for n in get_children():
		if n.has_meta("follow"):
			n.position.x = cam.position.x
			n.position.z = cam.position.z + 120.0
	for m in build.ankle_mists:
		if m.visible:
			m.rotation.y = atan2(cam.position.x - m.position.x, cam.position.z - m.position.z)
	if wisp != null:
		var target := cam.position + Vector3(-sin(yaw + 0.9), 0.0, -cos(yaw + 0.9)) * 0.7 + Vector3(0, -0.15 + sin(clock * 2.1) * 0.08, 0)
		wisp.position = wisp.position.lerp(target, 0.06)
		wisp.light_energy = 0.3 + 0.7 * night

func _prompt() -> void:
	var text := ""
	if not seated.is_empty():
		text = "get up      E" if not seated.get("swing", false) else "get off the swing      E"
	elif zooming:
		text = "lower the glass      E"
	else:
		var i := _look_at_thing()
		if i >= 0:
			var t: Dictionary = things[i]
			text = _words(t) + "      E"
			if t.has("alt_words"):
				var aw: String = t.alt_words.call() if t.alt_words is Callable else str(t.alt_words)
				if aw != "":
					text += "        " + aw + "      F"
	held = text
	Subtitles.say_prompt(hint, text)
	if note_t > 0.0:
		note_t -= get_process_delta_time()
		note.modulate.a = clampf(note_t, 0.0, 1.0)
		if note_t <= 0.0:
			note.visible = false

## the forest's own life: thunder, gusts, the mushroom rings' chime, the pixies, places you come into
func _alive(dt: float) -> void:
	flash = maxf(0.0, flash - dt * 2.6)
	if wx == 3:
		next_flash -= dt
		if next_flash <= 0.0:
			next_flash = randf_range(10.0, 26.0)
			flash = 1.0
			bolt.strike()
			thunder.append(randf_range(2.5, 9.0))
	for k in range(thunder.size() - 1, -1, -1):
		thunder[k] -= dt
		if thunder[k] <= 0.0:
			thunder.remove_at(k)
			sound.once("wings/weather/thunder_" + ["near", "mid", "far"][randi() % 3], -11.0)
	gust_t -= dt
	if gust_t <= 0.0:
		gust_t = randf_range(8.0, 22.0)
		gust = maxf(gust, randf_range(0.3, 0.8) + 0.4 * float(cur.get("rain", 0.0)))
		sound.gust(gust)
	gust = maxf(0.0, gust - dt * 0.25)
	# the mushroom rings: a chime as you step in, pixies if it is night
	var here := -1
	for i in build.mushroom_rings.size():
		var r: Array = build.mushroom_rings[i]
		var c: Vector3 = r[0]
		if Vector2(c.x, c.z).distance_to(pos) < r[1]:
			here = i
	if here != in_ring:
		in_ring = here
		if here >= 0:
			sound.chime(1.2 if here == 0 else 1.6)
			if night > 0.5 and pixie_t <= 0.0:
				var c: Vector3 = build.mushroom_rings[here][0]
				_start_pixies(Vector3(c.x, world.height(c.x, c.z), c.z), build.mushroom_rings[here][1])
				Journal.add(self, "forest", "forest:pixies", "Stood in a mushroom ring at night and the pixies came out to dance.", "magic")
	if pixie_t > 0.0:
		pixie_t -= dt
		var r: float = pixies.get_meta("r", 2.0)
		var fade := clampf(pixie_t / 3.0, 0.0, 1.0) * clampf((22.0 - pixie_t) / 2.0, 0.0, 1.0)
		for i in pixies.multimesh.instance_count:
			var a := clock * (0.9 + 0.1 * (i % 3)) + TAU * i / pixies.multimesh.instance_count
			var rr := r * (0.75 + 0.2 * sin(clock * 1.7 + i))
			var p := pixie_at + Vector3(cos(a) * rr, 0.5 + 0.6 * abs(sin(clock * 2.3 + i * 1.3)), sin(a) * rr)
			pixies.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.3 + fade)), p))
		pixies.visible = pixie_t > 0.0
	# coming into a place: its name, once a visit
	var place := ""
	for c in World.CLEARINGS:
		if Vector2(c[2], c[3]).distance_to(pos) < c[4] + 1.0:
			place = c[0]
	var rc: Vector3 = build.spots.root_crest
	if Vector2(rc.x, rc.z).distance_to(pos) < 2.5:
		place = "root"
	if place != last_place:
		last_place = place
		if place != "":
			ghosts.entered(place)
			if place == "nook":
				Journal.add(self, "forest", "forest:nook_found", "Found the hidden reading nook in the forest.", "find")
	sound.tick(dt)
	ghosts.tick(dt)
