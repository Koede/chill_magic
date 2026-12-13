extends Node3D
## What a room's real windows look out on, for rooms high in the castle (11 Dec 2026, the roof audit): the rooftops' own
## sky (shaders/rooftop_sky.gdshader) as the room's background and their sea (rooftop_sea) as a wide plane far below
## that follows the camera, both on the castle clock (Rooftops.look_at_hour) and its weather, plus daylight that falls in
## through each window as a shadowed spot. Used by the Gull Turret and the Attic Loft (wing_gull_turret.gd,
## wing_attic.gd). setup(room, sea_y); add_sun(from, to) per window, in the room's space.

const Rooftops := preload("res://scripts/rooftops.gd")
const Weather := preload("res://scripts/weather.gd")
const WindowSky := preload("res://scripts/window_sky.gd")

var room: Node3D
var sky_m: ShaderMaterial
var sea_m: ShaderMaterial
var sea: MeshInstance3D
var sea_y := -38.0
var suns: Array[SpotLight3D] = []
var sun_k := 2.4                # how strong the daylight through one window is at noon
var wet := 0.0                  # 0 dry .. 1 storm, as last looked
var day := 0.0                  # 0 night .. 1 broad day, as last looked
var _t := 0.0

func setup(r: Node3D, y: float) -> void:
	room = r
	sea_y = y
	name = "OutsideView"
	sky_m = ShaderMaterial.new()
	sky_m.shader = load("res://shaders/rooftop_sky.gdshader")
	var env: Environment = room.get("env")
	if env != null:
		var sky := Sky.new()
		sky.sky_material = sky_m
		env.sky = sky
		env.background_mode = Environment.BG_SKY
	sea_m = ShaderMaterial.new()
	sea_m.shader = load("res://shaders/rooftop_sea.gdshader")
	sea = MeshInstance3D.new()
	sea.name = "sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(6000, 6000)
	sea.mesh = pm
	sea.material_override = sea_m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	sea.position = Vector3(0.0, sea_y, 0.0)

## a window's daylight: a spot standing outside at `from`, aimed in at `to` (room space)
func add_sun(from: Vector3, to: Vector3, angle := 34.0) -> SpotLight3D:
	var sp := SpotLight3D.new()
	sp.name = "daylight%d" % suns.size()
	add_child(sp)
	sp.global_position = room.global_transform * from
	sp.look_at(room.global_transform * to, Vector3.UP)
	sp.spot_angle = angle
	sp.spot_range = from.distance_to(to) + 4.0
	sp.spot_attenuation = 0.4
	sp.shadow_enabled = true
	sp.light_energy = 0.0
	suns.append(sp)
	return sp

func hour() -> float:
	return float(CastleTime.at(room).get("hour", 12.0))

func _process(dt: float) -> void:
	if sea == null:
		return
	var cam := room.get_viewport().get_camera_3d()
	if cam != null:
		sea.global_position = Vector3(cam.global_position.x, sea_y, cam.global_position.z)
	_t -= dt
	if _t <= 0.0:
		_t = 2.0
		look()

func look() -> void:
	var h: Dictionary = Rooftops.look_at_hour(hour())
	var k := Weather.kind(room)
	wet = {"drizzle": 0.4, "rain": 0.75, "storm": 1.0, "fog": 0.6}.get(k, 0.0)
	var grey := Color("5a6270")
	var zen := Color(h.zen).lerp(grey.darkened(0.3), wet * 0.6)
	var hor := Color(h.hor).lerp(grey, wet * 0.6)
	sky_m.set_shader_parameter("zen", zen)
	sky_m.set_shader_parameter("hor", hor)
	sky_m.set_shader_parameter("under", Color(h.under))
	sky_m.set_shader_parameter("sun_col", Color(h.sun_col))
	sky_m.set_shader_parameter("cloud_col", Color(h.cloud_col).lerp(grey, wet * 0.5))
	sky_m.set_shader_parameter("moon_dir", Rooftops.MOON_DIR.normalized())
	sky_m.set_shader_parameter("sun_dir", h.sun_dir)
	sky_m.set_shader_parameter("moon_i", h.moon * (1.0 - wet))
	sky_m.set_shader_parameter("sun_i", h.sun * (1.0 - wet * 0.8))
	sky_m.set_shader_parameter("stars", h.stars * (1.0 - wet))
	sky_m.set_shader_parameter("cloud", lerpf(h.cloud, 0.95, wet))
	sea_m.set_shader_parameter("deep", zen.darkened(0.35))
	sea_m.set_shader_parameter("hor", hor)
	sea_m.set_shader_parameter("moon_dir", Rooftops.MOON_DIR.normalized())
	sea_m.set_shader_parameter("sun_dir", h.sun_dir)
	sea_m.set_shader_parameter("moon_i", h.moon * (1.0 - wet))
	sea_m.set_shader_parameter("sun_i", h.sun * (1.0 - wet * 0.8))
	sea_m.set_shader_parameter("rough", 0.3 + 0.6 * wet)
	# the room's air thickens over the sea far below into the horizon's own colour (left as the room's pale fog light,
	# the glass showed grey at night)
	var env: Environment = room.get("env")
	if env != null and env.fog_enabled:
		env.fog_light_color = hor.lerp(zen, 0.3)
	# the sky as bright as it is on the leads: the room's own exposure (and the lift wing.gd gives a plain painted
	# background) would otherwise blow a soft room's daylight sky out to a blank white
	if env != null:
		env.background_energy_multiplier = float(h.get("exposure", 1.0)) / maxf(0.2, env.tonemap_exposure)
	if env != null and Slot.has(room, "--viewdebug"):
		print("VIEW ", room.name, " h ", hour(), " exp ", env.tonemap_exposure, " bgE ", env.background_energy_multiplier, " bg ", env.background_mode, " fog ", env.fog_enabled, " ", env.fog_mode, " ", env.fog_density, " sky_aff ", env.fog_sky_affect, " glow ", env.glow_enabled, " adj ", env.adjustment_enabled, " ", env.adjustment_brightness, " vol ", env.volumetric_fog_enabled, " sat ", env.adjustment_saturation, " cc ", env.adjustment_color_correction, " glowI ", env.glow_intensity, " bloom ", env.glow_bloom, " thr ", env.glow_hdr_threshold, " amb ", env.ambient_light_source, " ", env.ambient_light_color, " ", env.ambient_light_energy, " sky ", env.sky, " skymat ", env.sky.sky_material if env.sky else null, " hor ", hor, " zen ", zen)
	var ws := WindowSky.at(hour(), wet > 0.3)
	day = ws.day
	for sp in suns:
		sp.light_energy = (sun_k * ws.day + sun_k * 0.5 * ws.gold) * (1.0 - 0.55 * wet)
		sp.light_color = Color(1.0, 0.97, 0.92).lerp(Color(1.0, 0.72, 0.45), ws.gold).lerp(Color(0.8, 0.85, 0.92), wet)
		sp.visible = ws.day + ws.gold > 0.02
