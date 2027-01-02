extends Node3D
## Lightning you can see: a forked bolt from the cloud to the sea or the hills, grown in an instant, two or three strokes down
## the same channel, and gone. strike() is for places that keep their own storm clock (the rooftops, the forest);
## `storming` makes it keep one itself (the courts, Corvain), with its own light on the stones and its thunder after.

signal struck(after: float)      # lightning fell; its thunder comes `after` seconds later

var storming := false
var far := 620.0
var high := 300.0
var foot := 0.0                  # the height it comes down to
var bolt: MeshInstance3D
var mat := ShaderMaterial.new()
var light: DirectionalLight3D
var bright := 1.1                # the flash on the ground
var _t := 99.0
var _next := 6.0
var _strokes: Array = []
var rng := RandomNumberGenerator.new()

func _init(own_light := false) -> void:
	name = "Lightning"
	rng.randomize()
	mat.shader = load("res://shaders/bolt.gdshader")
	bolt = MeshInstance3D.new()
	bolt.top_level = true
	bolt.visible = false
	bolt.material_override = mat
	bolt.extra_cull_margin = 100.0
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	if own_light:
		light = DirectionalLight3D.new()
		light.light_color = Color(0.72, 0.78, 1.0)
		light.light_energy = 0.0
		light.shadow_enabled = false
		light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		light.visible = false
		add_child(light)

## a bolt somewhere in front of you or off to a side (`way`, radians; left out, it chooses)
func strike(way := INF) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fwd := -cam.global_transform.basis.z
	var a := atan2(fwd.x, fwd.z) + rng.randf_range(-1.1, 1.1) if way == INF else way
	var dist := minf(far * rng.randf_range(0.6, 1.0), cam.far * 0.8)
	var at := cam.global_position + Vector3(sin(a), 0, cos(a)) * dist
	at.y = foot
	bolt.global_position = at
	bolt.mesh = _channel(dist)
	_t = 0.0
	_strokes = [[0.0, 1.0]]
	for i in rng.randi_range(1, 2):
		_strokes.append([_strokes[-1][0] + rng.randf_range(0.07, 0.13), rng.randf_range(0.45, 0.8)])
	if light != null:
		light.look_at_from_position(at + Vector3(0, high, 0), cam.global_position, Vector3.UP)

func _channel(dist: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := dist * 0.018
	var top := Vector3(rng.randf_range(-0.2, 0.2) * high, high, rng.randf_range(-0.2, 0.2) * high)
	_branch(st, _jag(top, Vector3.ZERO, 6, high * 0.11), wide, 1.0, 0.0, 1.0, 2)
	return st.commit()

## a line broken again and again, each break half as far out as the last
func _jag(a: Vector3, b: Vector3, times: int, sway: float) -> PackedVector3Array:
	var pts := PackedVector3Array([a, b])
	for n in times:
		var out := PackedVector3Array()
		for i in pts.size() - 1:
			out.append(pts[i])
			out.append(pts[i].lerp(pts[i + 1], rng.randf_range(0.4, 0.6)) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.3), rng.randf_range(-1, 1)) * sway)
		out.append(pts[-1])
		pts = out
		sway *= 0.52
	return pts

func _branch(st: SurfaceTool, pts: PackedVector3Array, wide: float, lit: float, g0: float, g1: float, depth: int) -> void:
	var n := pts.size() - 1
	for i in n:
		var dir := (pts[i + 1] - pts[i]).normalized()
		for c in [[i, 0.0], [i, 1.0], [i + 1, 1.0], [i, 0.0], [i + 1, 1.0], [i + 1, 0.0]]:
			var k: float = float(c[0]) / n
			st.set_normal(dir)
			st.set_uv(Vector2(c[1], lerpf(g0, g1, k)))
			st.set_uv2(Vector2(wide * (1.0 if depth == 2 else lerpf(1.0, 0.3, k)), lit * (1.0 if depth == 2 else 1.0 - 0.7 * k)))
			st.add_vertex(pts[c[0]])
	if depth == 0:
		return
	for j in rng.randi_range(2, 4):
		var at := rng.randi_range(int(n * 0.12), int(n * 0.75))
		var k := float(at) / n
		var run := high * rng.randf_range(0.12, 0.34) * (0.6 if depth == 1 else 1.0)
		var a := rng.randf() * TAU
		var tip := pts[at] + Vector3(cos(a) * 0.75, -rng.randf_range(0.45, 0.9), sin(a) * 0.75) * run
		_branch(st, _jag(pts[at], tip, 4, run * 0.13), wide * 0.55, lit * 0.45, lerpf(g0, g1, k), minf(lerpf(g0, g1, k) + 0.3, 1.0), depth - 1)

func _process(dt: float) -> void:
	if storming:
		_next -= dt
		if _next <= 0.0:
			_next = rng.randf_range(9.0, 24.0)
			strike()
			struck.emit(rng.randf_range(2.5, 9.0))
	if _t > 1.0:
		return
	_t += dt
	var p := 0.0
	for s in _strokes:
		if _t >= s[0]:
			p = maxf(p, s[1] * exp(-(_t - s[0]) * 9.0))
	bolt.visible = p > 0.01 and _t < 0.9
	mat.set_shader_parameter("power", p)
	mat.set_shader_parameter("grown", clampf(_t / 0.03 + 0.25, 0.0, 1.0))
	if light != null:
		light.visible = bolt.visible
		light.light_energy = p * bright
