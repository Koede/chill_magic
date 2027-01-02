extends Node
## How finely the picture is made, for whichever room you are in (a child of the Settings autoload):
##   Low       no smoothing, three-quarter size, no corner shading or glow: old and built-in graphics
##   Medium    smooth edges, glow
##   High      corner shading, light bounced between near surfaces, reflections off what is on screen, soft shadows
##   Ultra     path tracing on the card's ray hardware (path_light.gd): every bounce, shadow and reflection followed.
##             Where the card cannot, Ultra is High with the finest settings and Godot's own bounced light.
## Check: `-- --look=3` picks a level for one run; `--pathcheck` prints what the tracer found.

const PATH_LIGHT := "res://scripts/path_light.gd"      # (loaded only where the card can trace: the web build does not know the names in them)
const PATH_SCENE := "res://scripts/path_scene.gd"
const GLOBALS := ["path_a", "path_b", "path_s"]
const ULTRA := 3
const GAIN := [1.0, 3.5]        # how far the eye gets used to a room: the traced light is raised toward the brightness the room was lit for
const USED := 1.2               # and how fast, a second

var scene: Node                 # the room being looked after
var env: Environment
var level := -1
var effect                      # path_light.gd
var reader                      # path_scene.gd
var comp: Compositor
var _had := {}                  # the room's own numbers, to put back
var _on := 0.0
var _gain := -1.0
var _slow := 0.0

func _ready() -> void:
	name = "RenderLook"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1100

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
	if want != level or env == null:
		_find_env()
		if env != null:
			apply(want)
	if reader != null:
		_follow(dt)

func _find_env() -> void:
	env = null
	for c in scene.get_children():
		if c is WorldEnvironment and c.environment != null:
			env = c.environment
			return

func apply(q: int) -> void:
	level = q
	if q >= ULTRA and traces():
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
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_on = 0.0
	_gain = -1.0
	_follow_fill()
	RenderingServer.global_shader_parameter_set("path_k", Vector4(0.0, 1.0, 1.0, 0.0))
	reader = load(PATH_SCENE).new()
	scene.add_child(reader)
	reader.ranges = effect.ranges()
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

func _follow_fill() -> void:
	var c := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	effect.fill = c
	effect.sky = [c * 1.15, c, c * 0.7]
	RenderingServer.global_shader_parameter_set("path_fill", Vector4(c.r, c.g, c.b, 1.0))

func _follow(dt: float) -> void:
	if not is_instance_valid(reader):
		reader = null
		return
	var vp := get_viewport()
	effect.fit_to(Vector2i(Vector2(vp.size) * vp.scaling_3d_scale))
	var cam := vp.get_camera_3d()
	if cam == null:
		return
	if cam.compositor != comp:
		cam.compositor = comp
	_follow_fill()
	if effect.frames > 2:
		_on = minf(1.0, _on + dt * 1.5)
	if effect.brightness > 0.0 and effect.frames > 4:
		var c: Color = effect.fill
		var g := clampf((c.r * 0.25 + c.g * 0.5 + c.b * 0.25) * 0.9 / maxf(effect.brightness, 1e-4), GAIN[0], GAIN[1])
		_gain = g if _gain < 0.0 or _on < 0.5 else lerpf(_gain, g, 1.0 - exp(-USED * dt))
	var k := maxf(_gain, 1.0)
	RenderingServer.global_shader_parameter_set("path_k", Vector4(_on, k, sqrt(k), 0.0))
	RenderingServer.global_shader_parameter_set("path_eye", Vector4(cam.global_position.x, cam.global_position.y, cam.global_position.z, 0.6))
