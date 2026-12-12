## Measures the closet glass (room_cozy.gd) against looking at a scene directly: grey and coloured patches from 0.05 to 3.0
## in linear light, seen directly and through the same viewport-and-quad the closet uses, under the room's ACES tonemap.
## Prints the direct and glass pixels and their ratio (1.000 = identical). Variant A is the old glass (8-bit viewport, 1.15 gain),
## B the current one (HDR viewport, no gain).
##   xvfb-run godot --rendering-driver vulkan --resolution 400x120 --path godot/CircleRoom res://scenes/mirror_gain.tscn -- --variant=B
extends Node
# measures how much brighter/darker the closet's glass shows a scene than looking at the scene directly
const LEVELS := [Color(0.05,0.05,0.05), Color(0.15,0.15,0.15), Color(0.3,0.3,0.3), Color(0.6,0.6,0.6), Color(1,1,1), Color(1.8,1.8,1.8), Color(3,3,3), Color(0.8,0.3,0.1), Color(0.2,0.5,0.9), Color(0.1,0.4,0.15)]
var variant := "A"

var root: Window
func _ready() -> void:
	build.call_deferred()

func build() -> void:
	root = get_tree().root
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--variant="): variant = a.substr(10)
	root.size = Vector2i(400, 120)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.5
	env.tonemap_white = 6.0
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var n := LEVELS.size()
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded; uniform vec3 c; void fragment(){ ALBEDO = c; }"
	for i in n:
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1, 1); q.mesh = qm
		var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("c", Vector3(LEVELS[i].r, LEVELS[i].g, LEVELS[i].b)); q.material_override = m
		q.position = Vector3(float(i) - (n - 1) * 0.5, 0, -10); root.add_child(q)
	var dir := Camera3D.new(); dir.fov = 360.0 / PI * atan(float(n) * 0.5 / 10.0 / (1.0 / (float(n) * 0.5 / 0.5))) ; root.add_child(dir)
	# camera that sees exactly the n patches across, 1 high
	var fov_h := 2.0 * atan((float(n) * 0.5) / 10.0)   # horizontal
	var cam_dir := dir
	cam_dir.keep_aspect = Camera3D.KEEP_WIDTH
	cam_dir.fov = rad_to_deg(fov_h)
	cam_dir.position = Vector3(0, 0, 0)
	cam_dir.current = true
	# the glass eye
	var vp := SubViewport.new(); vp.size = Vector2i(400, 120)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = root.world_3d
	if variant == "B": vp.use_hdr_2d = true
	root.add_child(vp)
	var eye := Camera3D.new(); eye.keep_aspect = Camera3D.KEEP_WIDTH; eye.fov = rad_to_deg(fov_h)
	var e2 := env.duplicate(); e2.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e2.tonemap_exposure = 1.0; eye.environment = e2
	vp.add_child(eye)
	var gs := Shader.new()
	if variant == "A":
		gs.code = "shader_type spatial; render_mode unshaded, shadows_disabled; uniform sampler2D tex : source_color, filter_linear, repeat_disable; void fragment(){ ALBEDO = texture(tex, vec2(1.0 - UV.x, UV.y)).rgb * vec3(1.15,1.18,1.2) + vec3(0.004,0.005,0.006); }"
	else:
		gs.code = "shader_type spatial; render_mode unshaded, shadows_disabled; uniform sampler2D tex : filter_linear, repeat_disable; void fragment(){ ALBEDO = texture(tex, vec2(1.0 - UV.x, UV.y)).rgb; }"
	var gm := ShaderMaterial.new(); gm.shader = gs; gm.set_shader_parameter("tex", vp.get_texture())
	var g := MeshInstance3D.new(); var gq := QuadMesh.new(); gq.size = Vector2(float(n), 1.0); g.mesh = gq; g.material_override = gm
	g.position = Vector3(1000, 0, -10); root.add_child(g)
	var cam_g := Camera3D.new(); cam_g.keep_aspect = Camera3D.KEEP_WIDTH; cam_g.fov = rad_to_deg(fov_h); cam_g.position = Vector3(1000, 0, 0); root.add_child(cam_g)
	run.call_deferred(cam_dir, cam_g, n)

func run(cam_dir, cam_g, n) -> void:
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var d: Image = root.get_texture().get_image()
	cam_dir.current = false; cam_g.current = true
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var m: Image = root.get_texture().get_image()
	for i in n:
		var x := int((float(i) + 0.5) / float(n) * d.get_width())
		var xm := d.get_width() - 1 - x     # the glass shows the scene mirrored
		var a := d.get_pixel(x, 60); var b := m.get_pixel(xm, 60)
		print("MIRROR %s patch %d level %s direct %s glass %s ratio %.3f %.3f %.3f" % [variant, i, LEVELS[i], a.to_html(false), b.to_html(false), b.r8 / maxf(1.0, float(a.r8)), b.g8 / maxf(1.0, float(a.g8)), b.b8 / maxf(1.0, float(a.b8))])
	get_tree().quit()
