extends Node
## How the game is lit and photographed (2 Jan 2027, the photoreal pass): one film, one way of filling shadow, one air.
##   film(env)          the tone mapper and the colour grade. AgX: a bright flame goes to white instead of orange, and deep
##                      shadow keeps its colour. Exposures made for the old ACES film are kept: multiply them by EV.
##   lamp(light)        a flame or a bulb has a size: its shadow is sharp at the foot of a thing and soft further off
##   watch(room, env)   the node: an indoor room's fill light comes from above and below (shaders/room_sky.gdshader) instead
##                      of the same from everywhere, taken from whatever the room, its style and the hour last asked of the
##                      ambient; and the room's air, which shows the sun coming in (volumetric fog, High quality only)
## GI, reflections and smoothing are the renderer's own settings and are not set here.

const WindowSky := preload("res://scripts/window_sky.gd")

const EV := 1.3              # ACES to AgX: middle grey lands where it did
const FILLS := {"sunlit": 0.3, "library": 0.6, "tower": 0.5, "court": 0.6, "library-balcony": 1.0, "entrance-hall": 0.85}      # the hand-made rooms have their own sun and lamps
const FILL := 0.5           # how much of the old flat ambient is kept as fill
const BOUNCE := "fake_bounce"      # group: lights that stand in for bounced light (a real GI can put them out)

var env: Environment
var room: Node
var sky_m: ShaderMaterial
var fill := FILL
var _had := Color(-1, 0, 0)
var _ratio := [Vector3.ONE, Vector3.ONE]      # from above, from below, against the mean

static func film(e: Environment, warm := 0.35) -> void:
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_agx_white = 12.0
	e.tonemap_agx_contrast = 1.5
	# the grade: shadows a breath cool, lights a breath warm; white stays white
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.0, 0.0))
	g.set_color(1, Color(1.0, 1.0 - 0.02 * warm, 1.0 - 0.06 * warm))
	g.add_point(0.22, Color(0.214, 0.219, 0.228))
	g.add_point(0.6, Color(0.606, 0.6, 0.6 - 0.035 * warm))
	var lut := GradientTexture1D.new()
	lut.gradient = g
	e.adjustment_enabled = true
	e.adjustment_color_correction = lut
	e.adjustment_saturation = 1.1
	e.glow_enabled = true
	e.glow_normalized = false
	e.glow_intensity = 0.35
	e.glow_strength = 1.0
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.2
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	e.ssao_enabled = true
	e.ssao_intensity = 2.4
	e.ssao_power = 1.4
	e.ssao_light_affect = 0.08

## the eye gets used to a room: a white one in full sun is stopped down, a dark one opened up a little (never so far that
## night stops being night). It works on top of each room's own exposure
static func eye(w: WorldEnvironment, typical := 0.16, down := 0.55, up := 1.2) -> void:
	var a := CameraAttributesPractical.new()
	a.auto_exposure_enabled = true
	a.auto_exposure_scale = typical
	a.auto_exposure_min_sensitivity = typical / up / 0.00125      # the engine's own measure: 100 is a mean of 0.125
	a.auto_exposure_max_sensitivity = typical / down / 0.00125
	a.auto_exposure_speed = 1.4
	w.camera_attributes = a

static func lamp(l: Light3D, size := 0.05) -> void:
	if l is DirectionalLight3D:
		l.light_angular_distance = 0.55
	else:
		l.light_size = size
	l.shadow_blur = 1.0

## what a lamp falls on (its light_cull_mask), or its size, changed while it may be shining. It has to be put out for the
## change: the engine counts which lamp touches which thing, loses count otherwise, and says so a thousand times over
static func reach(l: Light3D, mask: int, size := -1.0) -> void:
	if l.light_cull_mask == mask and (size < 0.0 or l.light_size == size):
		return
	RenderingServer.instance_set_visible(l.get_instance(), false)
	l.light_cull_mask = mask
	if size >= 0.0:
		l.light_size = size
	if l.is_inside_tree():
		RenderingServer.instance_set_visible(l.get_instance(), l.is_visible_in_tree())

## the same for a thing the lamps light: which layers it is drawn on, without touching the node's own
static func wear(n: GeometryInstance3D, layers: int) -> void:
	var i := n.get_instance()
	RenderingServer.instance_set_visible(i, false)
	RenderingServer.instance_set_layer_mask(i, layers)
	if n.is_inside_tree():
		RenderingServer.instance_set_visible(i, n.is_visible_in_tree() and not n.has_meta("joined_up"))      # (one joined with others by fewer_draws.gd stays out of the picture)

static func watch(r: Node, e: Environment) -> Node:
	var n: Node = load("res://scripts/light_look.gd").new()
	n.name = "LightLook"
	n.room = r
	n.env = e
	n.process_priority = 400      # after the hours (rhythm.gd) and the styles have had their say
	r.add_child(n)
	n._begin()
	return n

func _begin() -> void:
	var d = room.get("data")
	if d is Dictionary and d.has("kit"):
		fill = FILLS.get(d.id) if FILLS.has(d.id) else FILLS.get("sunlit" if d.kit == "halls" and d.physical else d.kit, FILL)
	if env.background_mode != Environment.BG_SKY:
		if env.sky == null:
			env.sky = Sky.new()
		sky_m = ShaderMaterial.new()
		sky_m.shader = load("res://shaders/room_sky.gdshader")
		env.sky.sky_material = sky_m
		env.sky.radiance_size = Sky.RADIANCE_SIZE_64
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 1.0
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_hemi()
	_air()
	for t in [0.3, 3.0]:      # as the room stands, and once more for what its people and doors bring
		await get_tree().create_timer(t).timeout
		if not is_inside_tree():
			return
		_flames()

## every lamp the room hangs, whoever made it: a flame's size for its shadow, and a little of it seen in the air
func _flames() -> void:
	for l: Light3D in room.find_children("*", "Light3D", true, false):
		if l.has_meta("look") or l is DirectionalLight3D or l.is_class("AreaLight3D") or l.is_in_group(BOUNCE):
			continue
		l.set_meta("look", true)
		if l.light_size == 0.0:
			reach(l, l.light_cull_mask, 0.05)
		l.light_volumetric_fog_energy = minf(l.light_volumetric_fog_energy, 0.5)
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):      # glass lets the light by
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and m.mesh != null and m.mesh.get_surface_count() == 1:
			for q in [m.get_active_material(0), m.mesh.surface_get_material(0)]:      # (its own too: frost or rain may be laid over it)
				var p := q as BaseMaterial3D
				if p != null and p.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS] and p.albedo_color.a < 0.75:
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _hemi() -> void:
	var up := Vector3.ZERO
	var down := Vector3.ZERO
	var lights = room.get("ambient_lights")
	if lights is Dictionary:
		for n in lights:
			var l: Dictionary = lights[n]
			var c := Vector3(l.color[0], l.color[1], l.color[2])
			up += c * float(l.intensity)
			down += (Vector3(l.ground[0], l.ground[1], l.ground[2]) if l.has("ground") and l.type == "hemisphere" else c) * float(l.intensity)
	var mean := (up + down) * 0.5
	if mean.length() < 0.001:
		_ratio = [Vector3(1.15, 1.15, 1.15), Vector3(0.7, 0.66, 0.6)]
		return
	var m := (mean.x + mean.y + mean.z) / 3.0
	# only how much comes from each side; its colour is the ambient's own
	var u := clampf((up.x + up.y + up.z) / 3.0 / m, 1.0, 1.35)
	_ratio = [Vector3.ONE * u, Vector3(1.06, 1.0, 0.9) * maxf(2.0 - u, 0.5)]

func _air() -> void:
	env.volumetric_fog_enabled = _thick()
	env.volumetric_fog_density = 0.007
	env.volumetric_fog_albedo = Color(0.95, 0.95, 0.95)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 28.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	if env.background_mode == Environment.BG_SKY:      # out of doors: thinner, further, and the sky is in it
		env.volumetric_fog_density = 0.004
		env.volumetric_fog_length = 72.0
		env.volumetric_fog_ambient_inject = 0.25

func _thick() -> bool:
	return Settings.values.quality >= 2 and RenderingServer.get_current_rendering_method() == "forward_plus"

func _process(_dt: float) -> void:
	if env.volumetric_fog_enabled != _thick():      # the picture quality was changed in the settings
		env.volumetric_fog_enabled = _thick()
	if sky_m == null:
		return
	var c := env.ambient_light_color
	var panes = room.get("windows")
	if panes is Array and not panes.is_empty() and room.get("sky_from_clock"):      # by night what is left between the lamps is nearly nothing
		var s := WindowSky.at(float(CastleTime.at(room).get("hour", 12.0)))
		c = c.darkened(0.28 * (1.0 - maxf(s.day, 0.7 * s.gold)))
	if absf(c.r - _had.r) + absf(c.g - _had.g) + absf(c.b - _had.b) < 0.012:
		return
	_had = c
	var l := c.srgb_to_linear()
	var grey := l.r * 0.3 + l.g * 0.59 + l.b * 0.11
	var v := Vector3(l.r, l.g, l.b).lerp(Vector3.ONE * grey, 0.5) * fill      # plaster is white: the lamps are what is warm
	sky_m.set_shader_parameter("up", v * _ratio[0])
	sky_m.set_shader_parameter("side", v)
	sky_m.set_shader_parameter("down", v * _ratio[1])
