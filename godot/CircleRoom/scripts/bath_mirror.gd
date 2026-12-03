class_name BathMirror
extends Node3D
## The steamed mirror and its wipe (web/bathhouse/lb-furnish.js, lb-scene.js wipe). The glass shows the real room from a mirrored
## eye (a small SubViewport), blurred and dim under a fog layer; a figure-eight of your hand paints the fog clear, and there the
## room is sharp. The fog slowly creeps back. Owner: bath.gd. Press E on the mirror: bath_use.gd calls start_wipe().

const GL_X := 0.040
const Z0 := 4.58        # u = 0 (viewer's left)
const Z1 := 2.42
const Y0 := 1.15
const Y1 := 2.81
const CW := 256
const CH := 192
const SPOT := [1.15, 3.50, PI / 2]   # where you stand to wipe: a step back, so the cleared glass is mid-screen
const WIPE_V := 0.36                 # height of the wipe on the glass (0 bottom, 1 top): a little above your eyes
const UNSEEN := 2                    # render layer the mirrored eye leaves out: your own body has no head to show
const REFOG := 0.02                  # fog regained per second per unit of steam

var b: Node3D
var fog_img: Image
var fog_tex: ImageTexture
var clear := PackedFloat32Array()
var noise := PackedFloat32Array()
var dirty := false
var any_clear := false
var wiping := false
var fog_quad: MeshInstance3D
var refl_quad: MeshInstance3D
var vp: SubViewport
var rcam: Camera3D
var fog_base := 0.78
var _refl_t := 0.0
var _tex_t := 0.0

func setup(bath: Node3D) -> void:
	b = bath
	clear.resize(CW * CH)
	noise.resize(CW * CH)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in noise.size():
		noise[i] = rng.randf()
	fog_img = Image.create(CW, CH, false, Image.FORMAT_RGBA8)
	fog_tex = ImageTexture.create_from_image(fog_img)
	# the reflection: a second small viewport that shares the bath's world and looks from behind the glass
	vp = SubViewport.new()
	vp.size = Vector2i(320, 246)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.world_3d = b.get_viewport().find_world_3d()
	add_child(vp)
	rcam = Camera3D.new()
	rcam.cull_mask = 0xFFFFF & ~UNSEEN
	# plain light for the mirrored eye: the room tonemaps the picture once more when it draws the glass
	var env: Environment = vp.world_3d.environment
	if env != null:
		env = env.duplicate()
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.glow_enabled = false
		env.ssao_enabled = false
		rcam.environment = env
	vp.add_child(rcam)
	if b.body != null and b.body.ready_ok:
		for m in b.body.root.find_children("*", "MeshInstance3D", true, false):
			m.layers = UNSEEN
	_hide_still_fog()
	var cx := (Z0 + Z1) / 2.0
	var cy := (Y0 + Y1) / 2.0
	var size := Vector2(Z0 - Z1, Y1 - Y0)
	refl_quad = _quad(size, GL_X + 0.0195, cy, cx)
	var rm := ShaderMaterial.new()
	rm.shader = _refl_shader()
	rm.set_shader_parameter("tex", vp.get_texture())
	rm.set_shader_parameter("fog", fog_tex)
	refl_quad.material_override = rm
	fog_quad = _quad(size, GL_X + 0.021, cy, cx)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_texture = fog_tex
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.render_priority = 2
	fog_quad.material_override = fm
	# trails of old condensation that never fully clear, then the starting fog
	for t in [[0.18, 0.92, 0.35], [0.47, 0.96, 0.22], [0.83, 0.90, 0.30], [0.66, 0.97, 0.18]]:
		var n := 50
		for k in n + 1:
			var f := float(k) / n
			_stamp(t[0] + sin(f * 9.0) * 0.004, t[1] - f * t[2], 0.004, 0.55)
	_paint()

# the exported room holds a frozen copy of the web page's fogged glass (a flat white sheet and its veil): take them out
func _hide_still_fog() -> void:
	for c in b.room_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var box: AABB = mi.global_transform * mi.get_aabb()
		var at := box.get_center()
		if at.x > 0.045 and at.x < 0.07 and absf(at.y - 1.98) < 0.05 and absf(at.z - 3.5) < 0.05 and box.size.x < 0.005:
			mi.visible = false

func _quad(size: Vector2, x: float, y: float, z: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = Vector3(x, y, z)
	m.rotation.y = PI / 2     # faces +x, into the room; local +x runs toward -z, so u = 0 is z 4.58
	return m

func _refl_shader() -> Shader:
	var s := Shader.new()
	# the mirrored eye's picture is flipped left to right; where the fog lies thick it is smeared as well
	s.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform sampler2D fog : filter_linear, repeat_disable;
void fragment() {
	vec2 at = vec2(1.0 - UV.x, UV.y);
	float r = 0.045 * smoothstep(0.05, 0.75, texture(fog, UV).a);
	vec3 c = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 2.4, d = sqrt((float(i) + 0.5) / 16.0);
		c += texture(tex, at + vec2(cos(a), sin(a) * 1.3) * d * r).rgb;
	}
	ALBEDO = c / 16.0 * 1.25;
}
"""
	return s

# --- painting. u, v in 0..1 with v = 0 at the bottom of the glass
func _stamp(u: float, v: float, r: float, amt: float) -> void:
	var cx := u * CW
	var cy := (1.0 - v) * CH
	var pr := r * CW
	var x0 := maxi(0, int(cx - pr) - 1)
	var x1 := mini(CW - 1, int(cx + pr) + 1)
	var y0 := maxi(0, int(cy - pr) - 1)
	var y1 := mini(CH - 1, int(cy + pr) + 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(x - cx, y - cy).length() / pr
			if d < 1.0:
				var k := (1.0 - d) * 2.2
				var i := y * CW + x
				clear[i] = minf(1.0, maxf(clear[i], minf(1.0, k) * amt))
	any_clear = true
	dirty = true

func _paint() -> void:
	var px := fog_img.get_data()
	var base := fog_base
	for i in clear.size():
		var n := noise[i]
		var o := i * 4
		px[o] = int(clampf(0.36 + n * 0.07, 0, 1) * 255.0)
		px[o + 1] = int(clampf(0.38 + n * 0.07, 0, 1) * 255.0)
		px[o + 2] = int(clampf(0.39 + n * 0.06, 0, 1) * 255.0)
		px[o + 3] = int(clampf((1.0 - clear[i]) * base, 0, 1) * 255.0)
	fog_img.set_data(CW, CH, false, Image.FORMAT_RGBA8, px)
	fog_tex.update(fog_img)
	dirty = false

# 0..1 across the glass to a world point
func world_at(u: float, v: float) -> Vector3:
	return Vector3(0.065, lerpf(Y0, Y1, v), lerpf(Z0, Z1, u))

func set_fog(v: float) -> void:
	fog_base = clampf(v, 0.0, 1.0)
	dirty = true

func cleared_amount() -> float:
	var n := 0
	for i in range(0, clear.size(), 7):
		if clear[i] > 0.5:
			n += 1
	return float(n) / (clear.size() / 7.0)

# --- the wipe. E on the mirror: you step up to it, your hand draws a figure eight, you see yourself, and let go.
func start_wipe() -> void:
	if wiping or b.use.locked:
		return
	wiping = true
	b.use.locked = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(b, "pos", Vector2(SPOT[0], SPOT[1]), 0.8)
	tw.tween_property(b, "floor_y", 0.0, 0.8)
	tw.tween_property(b, "eye", 1.62, 0.8)
	tw.tween_property(b, "yaw", fposmod(float(SPOT[2]) + PI, TAU) - PI, 0.8)
	tw.tween_property(b, "pitch", 0.05, 0.8)
	await tw.finished
	if b.wash != null:
		b.wash.say("elenwe", "mirror")
	var t := 0.0
	var dur := 1.8
	while t < dur:
		var dt := get_process_delta_time()
		t += dt
		var k := clampf(t / dur, 0.0, 1.0)
		# figure eight around the middle of the glass
		var a := k * TAU
		_stamp(0.5 + 0.16 * sin(a), WIPE_V + 0.07 * sin(2.0 * a), 0.12, 1.0)
		if b.body != null:
			# you stand a step back, so your hand only follows the stroke, low at the right edge of what you see
			b.body.reach("R", b.cam.global_transform * Vector3(0.40 + 0.05 * sin(a), -0.27 + 0.04 * sin(2.0 * a), -0.5))
		await get_tree().process_frame
	if b.wash != null:      # whoever else is in the room answers her
		b.wash.say("second", "mirror")
	else:
		b.use._note("A clear stripe, and the warm room in it. Pink, damp, and much improved.", 5.0)
	if b.body != null:
		b.body.reach("R", null)
	await get_tree().create_timer(2.0).timeout
	wiping = false
	b.use.locked = false

var _first := 0
func _process(dt: float) -> void:
	# fog creeps back toward its resting level, a little faster in a steamy room
	if any_clear:
		var gain: float = REFOG * dt * (1.0 + b.water.steam_level)
		var changed := false
		for i in clear.size():
			if clear[i] > 0.0:
				clear[i] = maxf(0.0, clear[i] - gain)
				changed = true
		any_clear = changed
		dirty = true if changed else dirty
	_tex_t += dt
	if dirty and _tex_t > 0.12:
		_tex_t = 0.0
		_paint()
	# nothing has been drawn into its picture yet: until it has, what shows is whatever was left in the card's memory
	if _first < 4:
		_first += 1
		refl_quad.visible = _first == 4
		_aim_reflection()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	# the mirrored room is drawn only while you are near enough to see it: often while the glass is clear, now and then at rest
	_refl_t += dt
	var eye: Vector3 = b.cam.global_position
	if _refl_t > (1.0 / 12.0 if wiping or any_clear else 0.3) and eye.x > 0.2 and eye.distance_to(_centre()) < 5.5:
		_refl_t = 0.0
		_aim_reflection()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE

# a window seen from behind the glass: the eye sits as far behind it as yours is in front and looks straight out through it,
# the glass itself as its frame. Everything between that eye and the glass (the wall) is cut away by the near plane.
func _aim_reflection() -> void:
	var eye: Vector3 = b.cam.global_position
	var face := GL_X + 0.02
	var virt := Vector3(2.0 * face - eye.x, eye.y, eye.z)
	var near := face + 0.03 - virt.x
	rcam.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2), virt)      # looking along +x; its right is +z
	var grow := near / (face - virt.x)
	var c := _centre()
	rcam.set_frustum((Y1 - Y0) * grow, Vector2(c.z - eye.z, c.y - eye.y) * grow, near, 40.0)

func _centre() -> Vector3:
	return Vector3(GL_X, (Y0 + Y1) / 2.0, (Z0 + Z1) / 2.0)

# for the self-checks: how much the colours differ across the wiped part of the mirrored picture (0 is one flat colour)
func reflection_spread() -> float:
	if DisplayServer.get_name() == "headless":
		return -1.0
	var img := vp.get_texture().get_image()
	var seen: Array[Vector3] = []
	var sum := Vector3.ZERO
	for iy in 24:
		for ix in 24:
			var u := 0.28 + 0.44 * ix / 23.0
			var v := WIPE_V - 0.17 + 0.34 * iy / 23.0
			var col := img.get_pixel(int((1.0 - u) * (img.get_width() - 1)), int((1.0 - v) * (img.get_height() - 1)))
			seen.append(Vector3(col.r, col.g, col.b))
			sum += seen[-1]
	var mean := sum / seen.size()
	var square := 0.0
	for p in seen:
		square += p.distance_squared_to(mean)
	return sqrt(square / seen.size())
