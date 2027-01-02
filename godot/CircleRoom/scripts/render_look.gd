extends Node
## How finely the picture is made, for whichever room you are in (a child of the Settings autoload):
##   Low       no smoothing, three-quarter size, no corner shading or glow: old and built-in graphics
##   Medium    smooth edges, glow
##   High      corner shading, light bounced between near surfaces, reflections of what is on screen, finer edges and shadows
##   Ultra     path tracing on the card's ray hardware (path_light.gd): every bounce, shadow and reflection followed.
##             Where the card cannot, Ultra is High with every one of those at its finest.
## Smaller drawing ("upscale" in the settings) is brought back to full size by FSR 2, which smooths edges too.
## Check: `-- --look=3` picks a level for one run; `-- --looktest` times and photographs every level (look_check.gd).

const PATH_LIGHT := "res://scripts/path_light.gd"      # (loaded only where the card can trace: the web build does not know the names in them)
const PATH_SCENE := "res://scripts/path_scene.gd"
const GLOBALS := ["path_a", "path_b", "path_s"]
const ULTRA := 3
const TIERS := [
	{"msaa": Viewport.MSAA_DISABLED, "smaa": false, "scale": 0.75, "atlas": 2048, "sun": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "ssao": false, "glow": false, "ssil": false, "ssr": 0, "fine": RenderingServer.ENV_SSAO_QUALITY_LOW, "aniso": Viewport.ANISOTROPY_4X, "lod": 2.0},
	{"msaa": Viewport.MSAA_2X, "smaa": false, "scale": 1.0, "atlas": 4096, "sun": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "ssao": false, "glow": true, "ssil": false, "ssr": 0, "fine": RenderingServer.ENV_SSAO_QUALITY_MEDIUM, "aniso": Viewport.ANISOTROPY_8X, "lod": 1.0},
	{"msaa": Viewport.MSAA_4X, "smaa": true, "scale": 1.0, "atlas": 4096, "sun": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "ssao": true, "glow": true, "ssil": true, "ssr": 48, "fine": RenderingServer.ENV_SSAO_QUALITY_MEDIUM, "aniso": Viewport.ANISOTROPY_16X, "lod": 0.75},
	{"msaa": Viewport.MSAA_4X, "smaa": true, "scale": 1.0, "atlas": 8192, "sun": 8192, "soft": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "ssao": true, "glow": true, "ssil": true, "ssr": 128, "fine": RenderingServer.ENV_SSAO_QUALITY_ULTRA, "aniso": Viewport.ANISOTROPY_16X, "lod": 0.5},
]
const UPSCALE := [0.0, 1.0, 0.77, 0.67, 0.5]      # Settings.UPSCALE; the first works it out:
const PLENTY := [0.0, 0.0, 2.2, 1.6]      # how many million pixels each level draws at most by itself; a bigger window is filled by FSR 2
const SLOW := 1.0 / 28.0        # a frame longer than this, for WAIT seconds, and the tracer does a little less
const WAIT := 5.0
const GAIN := [1.0, 2.5]        # how far the eye gets used to a room: the traced light is raised toward the brightness the room was lit for
const SHOULDER := [0.8, 3.0]      # light past this (or this many times the room's fill) rises ever more slowly, as film does beside a window
const USED := 1.2               # and how fast, a second

var scene: Node                 # the room being looked after
var env: Environment
var level := -1
var effect                      # path_light.gd
var reader                      # path_scene.gd
var comp: Compositor
var _had := {}                  # the room's own corner shading and bounce, to put back
var _on := 0.0
var _gain := -1.0
var _slow := 0.0
var _for := Vector2i.ZERO       # the window the level was last worked out for
var hold := false               # the self-check's: everything on but the traced light itself (trace_check.gd)

func _ready() -> void:
	name = "RenderLook"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1100
	if "--looktest" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/look_check.gd").new())
	if "--tracetest" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/trace_check.gd").new())

## whether this card can follow rays in hardware
static func traces() -> bool:
	if not ClassDB.class_exists("RDHitGroup") or RenderingServer.get_current_rendering_method() != "forward_plus":
		return false
	var d = RenderingServer.get_rendering_device()
	return d != null and d.has_feature(12)      # RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE

func _process(dt: float) -> void:
	var now := get_tree().current_scene
	if now != scene:
		_stop()
		scene = now
		level = -1
	if scene == null or not scene.is_inside_tree():
		return
	var want: int = get_parent().values.quality
	if want != level or env == null or env != get_viewport().find_world_3d().environment or _for != get_viewport().size:
		apply(want)
	if reader != null:
		_follow(dt)

## is the room you are in drawn as it will stay? (loading.gd keeps its card up until then)
func settled() -> bool:
	return scene == get_tree().current_scene and (reader == null or reader.ready_to_trace and _on >= 1.0)

## one level of TIERS, on the window and the room in it. From the settings, and by itself in every new room
func apply(q: int) -> void:
	var vp := get_viewport()
	var e := vp.find_world_3d().environment
	if scene == null:
		scene = get_tree().current_scene
	if e == null or scene == null:
		return
	if e != env:
		env = e
		_had = {"ssil": e.ssil_enabled, "ssil_power": e.ssil_intensity, "ssr": e.ssr_enabled}
	level = q
	var t: Dictionary = TIERS[clampi(q, 0, ULTRA)]
	var traced := q >= ULTRA and traces()
	var full := RenderingServer.get_current_rendering_method() == "forward_plus"
	var size: float = UPSCALE[clampi(Settings.values.upscale, 0, UPSCALE.size() - 1)] if q > 0 else 1.0
	_for = vp.size
	if size == 0.0:
		size = sqrt(PLENTY[clampi(q, 0, ULTRA)] * 1e6 / maxf(float(_for.x) * _for.y, 1.0)) if full and q >= 2 else 1.0
		size = clampf(snappedf(size, 0.01), 0.5, 1.0) if size < 0.93 else 1.0
	var up := size < 1.0
	# the tracer's own smoothing over time cannot use MSAA's many samples, and FSR 2 does that work anyway
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if full and (traced or up) else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = size if up else t.scale
	vp.msaa_3d = Viewport.MSAA_DISABLED if full and (traced or up) else t.msaa
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if t.smaa and full and not traced and not up else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.positional_shadow_atlas_size = t.atlas
	vp.anisotropic_filtering_level = t.aniso
	vp.mesh_lod_threshold = t.lod
	vp.use_debanding = q > 0
	RenderingServer.directional_shadow_atlas_set_size(t.sun, false)
	RenderingServer.positional_soft_shadow_filter_set_quality(t.soft)
	RenderingServer.directional_soft_shadow_filter_set_quality(t.soft)
	RenderingServer.environment_set_ssao_quality(t.fine, true, 0.5, 2, 50, 300)
	RenderingServer.environment_set_ssil_quality(t.fine, true, 0.5, 4, 50, 300)
	env.glow_enabled = t.glow
	env.ssao_enabled = t.ssao and not traced      # (the traced light knows its own corners)
	env.ssil_enabled = (t.ssil or _had.ssil and q >= 2) and not traced and full
	env.ssil_intensity = _had.ssil_power if _had.ssil else 0.8
	env.ssr_enabled = t.ssr > 0 and not traced and full
	if t.ssr > 0:
		env.ssr_max_steps = t.ssr
	if traced:
		_start()
	else:
		_stop()

# ---------------------------------------------------------------- path tracing
func _start() -> void:
	if reader != null:
		return
	if effect == null:
		effect = load(PATH_LIGHT).new()
		if not effect.works():
			effect = null
			return
		for i in GLOBALS.size():
			RenderingServer.global_shader_parameter_add(GLOBALS[i], RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, effect.out[i])
		for g in ["path_k", "path_eye", "path_fill"]:
			RenderingServer.global_shader_parameter_add(g, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
		comp = Compositor.new()
		comp.compositor_effects = [effect]
	_on = 0.0
	_gain = -1.0
	_follow_fill()
	RenderingServer.global_shader_parameter_set("path_k", Vector4(0.0, 1.0, 1.0, 1.0))
	reader = load(PATH_SCENE).new()
	reader.lands = effect.lands
	scene.add_child(reader)
	reader.setup(scene)
	effect.scene = reader
	effect.frames = 0

func _stop() -> void:
	if reader != null:
		if is_instance_valid(reader):
			reader.queue_free()
		effect.scene = null
	reader = null
	if scene != null and is_instance_valid(scene):
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.compositor == comp:
			cam.compositor = null

## what light there is before any lamp or window is counted: from above, from the side and from below. Rays that leave the
## room bring this back, and what the tracer does not reach keeps it
var _sky_wait := 0.0
func _follow_fill(dt := 0.0) -> void:
	var k := env.background_energy_multiplier
	var look = scene.get_node_or_null("LightLook")
	var c := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	if look != null and look.sky_m != null:      # indoors: light_look.gd says it in so many words
		var at := ["up", "side", "down"].map(func(n): return look.sky_m.get_shader_parameter(n))
		if at.all(func(v): return v is Vector3):
			effect.sky = at.map(func(v): return Color(v.x * k, v.y * k, v.z * k))
			c = effect.sky[1]
	elif env.background_mode == Environment.BG_SKY and env.sky != null and env.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR:
		_sky_wait -= dt
		if _sky_wait <= 0.0 or effect.sky.is_empty():      # out of doors: a tiny picture of the sky itself, now and then
			_sky_wait = 4.0
			var im := RenderingServer.environment_bake_panorama(env.get_rid(), true, Vector2i(8, 8))
			if im != null and not im.is_empty():
				effect.sky = [0, 3, 6].map(func(y):
					var s := Color(0, 0, 0)
					for x in 8:
						s += im.get_pixel(x, y)
					return s / 8.0)
		c = effect.sky[1]
	else:
		effect.sky = [c * 1.15, c, c * 0.7]
	effect.fill = c
	RenderingServer.global_shader_parameter_set("path_fill", Vector4(c.r, c.g, c.b, 1.0))

func _follow(dt: float) -> void:
	if not is_instance_valid(reader):
		reader = null
		return
	var vp := get_viewport()
	effect.fit_to(effect.wants if effect.wants != Vector2i.ZERO else Vector2i(Vector2(vp.size) * vp.scaling_3d_scale))
	_slow = _slow + dt if dt > SLOW and _on >= 1.0 else maxf(0.0, _slow - dt * 2.0)
	if _slow > WAIT and effect.ease():
		_slow = 0.0
	var cam := vp.get_camera_3d()
	if cam == null:
		return
	if cam.compositor != comp:
		cam.compositor = comp
	_follow_fill(dt)
	if effect.frames > 2:
		_on = minf(1.0, _on + dt * 1.5)
	if effect.brightness > 0.0 and effect.frames > 4:
		var c: Color = effect.fill
		var g := clampf((c.r * 0.25 + c.g * 0.5 + c.b * 0.25) * 0.9 / maxf(effect.brightness, 1e-4), GAIN[0], GAIN[1])
		_gain = g if _gain < 0.0 or _on < 0.5 else lerpf(_gain, g, 1.0 - exp(-USED * dt))
	var k := maxf(_gain, 1.0)
	RenderingServer.global_shader_parameter_set("path_k", Vector4(_on if not hold else 0.0, k, sqrt(k), maxf(SHOULDER[0], SHOULDER[1] * (effect.fill.r + effect.fill.g * 2.0 + effect.fill.b) * 0.25)))
	RenderingServer.global_shader_parameter_set("path_eye", Vector4(cam.global_position.x, cam.global_position.y, cam.global_position.z, 0.6))

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and effect != null:
		load("res://scripts/path_paint.gd").done()
