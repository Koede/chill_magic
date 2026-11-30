class_name BathMirror
extends Node3D
## The steamed mirror and its wipe (web/bathhouse/lb-furnish.js, lb-scene.js wipe). A fog layer over the glass is painted clear by a
## figure-eight of your hand; the cleared glass shows the real room from a mirrored eye (small, 128 x 96, so it stays soft).
## The fog slowly creeps back. Owner: bath.gd. Press E on the mirror: bath_use.gd calls start_wipe().

const GL_X := 0.040
const Z0 := 4.58        # u = 0 (viewer's left)
const Z1 := 2.42
const Y0 := 1.15
const Y1 := 2.81
const CW := 256
const CH := 192
const SPOT := [0.72, 3.50, PI / 2]   # where you stand to wipe (the web stands at x 0.95 and reaches; the Godot arm is shorter, so a step closer)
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
var refl_alpha := 0.0
var fog_base := 0.85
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
	vp.size = Vector2i(128, 98)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.world_3d = b.get_viewport().world_3d
	add_child(vp)
	rcam = Camera3D.new()
	rcam.near = 0.05
	rcam.far = 40
	vp.add_child(rcam)
	var cx := (Z0 + Z1) / 2.0
	var cy := (Y0 + Y1) / 2.0
	var size := Vector2(Z0 - Z1, Y1 - Y0)
	refl_quad = _quad(size, GL_X + 0.0195, cy, cx)
	var rm := ShaderMaterial.new()
	rm.shader = _refl_shader()
	rm.set_shader_parameter("tex", vp.get_texture())
	rm.set_shader_parameter("alpha", 0.0)
	refl_quad.material_override = rm
	refl_quad.visible = false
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
	# the mirrored eye looks through the glass from behind it, so its picture is flipped left to right
	s.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;\nuniform sampler2D tex : source_color, filter_linear;\nuniform float alpha = 0.0;\nvoid fragment() { ALBEDO = texture(tex, vec2(1.0 - UV.x, UV.y)).rgb; ALPHA = alpha; }\n"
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
		px[o] = int(clampf(0.84 + n * 0.08, 0, 1) * 255.0)
		px[o + 1] = int(clampf(0.88 + n * 0.07, 0, 1) * 255.0)
		px[o + 2] = int(clampf(0.90 + n * 0.06, 0, 1) * 255.0)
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
	var seen := false
	while t < dur:
		var dt := get_process_delta_time()
		t += dt
		var k := clampf(t / dur, 0.0, 1.0)
		# figure eight around the middle of the glass
		var a := k * TAU
		var u := 0.5 + 0.20 * sin(a)
		var v := 0.55 + 0.17 * sin(2.0 * a) * 0.5 + 0.0
		v = 0.55 + 0.16 * sin(a * 2.0) * 0.5
		_stamp(u, v, 0.075, 1.0)
		if b.body != null:
			b.body.reach("R", world_at(u, v) + Vector3(0.02, 0, 0))
		if not seen and k > 0.55:
			seen = true
			_show_reflection(true)
		await get_tree().process_frame
	b.use._note("A clear stripe, and your own face in it. Pink, damp, and much improved.", 5.0)
	if b.body != null:
		b.body.reach("R", null)
	await get_tree().create_timer(2.0).timeout
	wiping = false
	b.use.locked = false

func _show_reflection(on: bool) -> void:
	refl_quad.visible = on or refl_alpha > 0.0
	create_tween().tween_property(self, "refl_alpha", 1.0 if on else 0.0, 1.0)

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
	if refl_quad.visible:
		(refl_quad.material_override as ShaderMaterial).set_shader_parameter("alpha", refl_alpha * clampf(cleared_amount() * 40.0, 0.0, 1.0))
		_refl_t += dt
		if _refl_t > 1.0 / 12.0:
			_refl_t = 0.0
			_aim_reflection()
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		if refl_alpha <= 0.0 and not wiping and not any_clear:
			refl_quad.visible = false

# a window seen from behind the glass: the camera sits as far behind it as you stand in front, looking through the glass
func _aim_reflection() -> void:
	var eye: Vector3 = b.cam.global_position
	var virt := Vector3(2.0 * (GL_X + 0.02) - eye.x, eye.y, eye.z)
	var centre := Vector3(GL_X, (Y0 + Y1) / 2.0, (Z0 + Z1) / 2.0)
	rcam.global_position = virt
	var d := centre - virt
	if d.length() < 0.05:
		return
	rcam.look_at(centre, Vector3.UP)
	rcam.fov = rad_to_deg(2.0 * atan((Y1 - Y0) * 0.5 / maxf(0.2, d.length())))
