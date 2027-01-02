extends MeshInstance3D
## The streak a moving spell leaves: a strip that always faces you, along the way its head has been. Give it a path
## (seconds since it set out -> a place in the world), how long it runs and how long what it leaves lasts; it frees itself.
##   Ribbon.run(room, path, run_secs, colour, width, last_secs) -> the node

const SHADER := preload("res://shaders/magic_ribbon.gdshader")
const STEP := 1.0 / 90.0      # the head is sampled this finely, so a slow frame does not make a corner
const MOST := 120

var path: Callable
var run_secs := 1.0
var last := 0.5
var width := 0.05
var t := 0.0
var _at := PackedVector3Array()      # old end first
var _born := PackedFloat32Array()
var _im := ImmediateMesh.new()
var _mat := ShaderMaterial.new()
var _next := 0.0

static func run(room: Node3D, way: Callable, secs: float, col: Color, wide := 0.05, lasts := 0.45, power := 1.0) -> MeshInstance3D:
	var r: MeshInstance3D = load("res://scripts/spell_ribbon.gd").new()
	r.path = way
	r.run_secs = secs
	r.width = wide
	r.last = lasts
	r._mat.shader = SHADER
	r._mat.set_shader_parameter("tint", col)
	r._mat.set_shader_parameter("power", power)
	r._mat.set_shader_parameter("seed", randf() * 50.0)
	r.mesh = r._im
	r.material_override = r._mat
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.top_level = true
	room.add_child(r)
	r.global_transform = Transform3D.IDENTITY
	return r

func _process(dt: float) -> void:
	t += dt
	while _next <= minf(t, run_secs):
		_at.append(path.call(_next))
		_born.append(_next)
		_next += maxf(STEP, last / MOST)
	var old := 0
	while old < _born.size() and t - _born[old] > last:
		old += 1
	if old > 0:
		_at = _at.slice(old)
		_born = _born.slice(old)
	if t > run_secs + last:
		queue_free()
		return
	_build()

func _build() -> void:
	_im.clear_surfaces()
	var n := _at.size()
	var cam := get_viewport().get_camera_3d()
	if n < 2 or cam == null:
		return
	var eye := cam.global_position
	var span := 0.0
	for i in range(1, n):
		span += _at[i].distance_to(_at[i - 1])
	if span < 0.002:
		return
	_mat.set_shader_parameter("span", span)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var side := Vector3.RIGHT
	for i in n:
		var along := _at[mini(i + 1, n - 1)] - _at[maxi(i - 1, 0)]
		var s := along.cross(eye - _at[i])
		if s.length_squared() > 1e-10:
			side = s.normalized()
		var young := clampf(1.0 - (t - _born[i]) / last, 0.0, 1.0)
		var u := i / float(n - 1)
		var w := width * (0.25 + 0.75 * young) * (1.0 - 0.6 * smoothstep(0.9, 1.0, u))
		w = maxf(w, eye.distance_to(_at[i]) * 0.0022)      # far off it stays a soft line, not a broken row of dots
		for k in 2:
			_im.surface_set_color(Color(1, 1, 1, young))
			_im.surface_set_uv(Vector2(u, float(k)))
			_im.surface_add_vertex(_at[i] + side * (w if k == 1 else -w))
	_im.surface_end()
