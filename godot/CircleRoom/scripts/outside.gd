extends SubViewport
## The world outside the windows: the headland of web/tower/exterior.html (bluff, lake, redwoods, lighthouse, far castle,
## ferry, cottage) in its own World3D, so none of its light reaches the room. scripts/sky.gd says where you stand, which
## way you look and what the weather is; the window panes and the open roof lay this picture on in screen space.
## Left out: the tower itself and everything fixed to it, which the bedroom's windows never look back at in earnest.

const SEA := -18.0
const LH := 118.0                          # bearing of the lighthouse
const WCAM := Vector3(0, 12.78, 2.35)      # the seat at the big window
const COTTAGE := Vector2(27.5, 44.5)
const BENCH := Vector2(4.0, 7.6)
const DETAIL := Vector2(22, 40)            # nearer than these, the fir's finest and middle models (the web room's 48 and 118 cost too much here)
const TREES_KEPT := "res://model/kitchen/redwood_lods.scn"
var trees_from := ""
const TREES := "../../web/assets/forest/redwood_lods.glb"      # the web room's own fir models; plain cones if missing
const PATH := [[4.0, 1.45], [5.6, 2.0], [7.6, 2.3], [10, .6], [12.3, -3], [11.4, -7.5], [13, -12], [17, -17], [18.2, -24], [15, -32], [17, -42], [22, -56], [26, -75]]
const BRANCH := [[7.4, 2.4], [8.0, 4.6], [7.0, 6.6], [5.3, 7.3]]
const SUN_K := {"night": 2.6, "rain": 1.6, "golden": 1.15, "storm": 1.3}
const AMB_K := {"night": 2.2, "rain": 2.0, "golden": 1.35, "storm": 1.9}
const MOODS := {      # web/tower/kit.js
	"night": {"sky0": "0b1030", "sky1": "262a5e", "sea0": "0e1d42", "sea1": "2e3f7a", "cliff": "18172a", "amb": "4d5596", "amb_i": .32, "sun": "9fb0ff", "sun_i": .3,
		"stars": 1.0, "moon": 1.0, "disc": 0.0, "rain": 0.0, "cloud": .15, "beam": 1.0, "fog": "0b0e22", "fog_d": .018, "lamp": 1.0, "exposure": 1.0, "rough": .25},
	"rain": {"sky0": "1d2533", "sky1": "3d4858", "sea0": "1f2b3a", "sea1": "4a5a6c", "cliff": "1f2230", "amb": "5f6c80", "amb_i": .3, "sun": "a6b4c8", "sun_i": .2,
		"stars": 0.0, "moon": 0.0, "disc": 0.0, "rain": .65, "cloud": .85, "beam": 1.0, "fog": "2a3240", "fog_d": .03, "lamp": 1.0, "exposure": 1.0, "rough": .45},
	"golden": {"sky0": "5f4688", "sky1": "ffb072", "sea0": "7d5274", "sea1": "ffb37a", "cliff": "46334f", "amb": "d9a07e", "amb_i": .42, "sun": "ffc283", "sun_i": 1.4,
		"stars": 0.0, "moon": 0.0, "disc": 1.0, "rain": 0.0, "cloud": .55, "beam": 0.0, "fog": "c88a74", "fog_d": .012, "lamp": .5, "exposure": .95, "rough": .2},
	"storm": {"sky0": "20252f", "sky1": "4a5360", "sea0": "252f3c", "sea1": "56677a", "cliff": "22242f", "amb": "596274", "amb_i": .26, "sun": "9aa4b8", "sun_i": .15,
		"stars": 0.0, "moon": 0.0, "disc": 0.0, "rain": 1.0, "cloud": 1.0, "beam": 1.0, "fog": "1d222c", "fog_d": .04, "lamp": 1.0, "exposure": 1.0, "rough": .7},
}

var mood := ""
var flash := 0.0          # lightning, set from outside
var now := {}             # the mood as it stands, easing toward the one asked for
var cam := Camera3D.new()
var tree_count := 0
var real_trees := false
var env := Environment.new()
var sun := DirectionalLight3D.new()
var pano := ShaderMaterial.new()
var lake := ShaderMaterial.new()
var rain_m := ShaderMaterial.new()
var lid_m: StandardMaterial3D
var beam := Node3D.new()
var beams := []
var lamp_sprite: MeshInstance3D
var ship := Node3D.new()
var glowers := []         # things whose brightness follows the lamps: callables taking k, .45 at golden hour to 1.35 at night
var t := 0.0
var rng := RandomNumberGenerator.new()
var noise := PackedFloat32Array()
var path_pts := PackedVector2Array()
var glow_shader: Shader = preload("res://shaders/glow.gdshader")

func _init() -> void:
	own_world_3d = true
	size = Vector2i(720, 450)
	positional_shadow_atlas_size = 0
	render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _ready() -> void:
	rng.seed = 20
	noise.resize(4096)
	for i in 4096:
		noise[i] = rng.randf()
	path_pts = _spline(PATH, 150)
	path_pts.append_array(_spline(BRANCH, 12))
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 16.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 8.0
	env.fog_depth_curve = 1.8
	env.fog_sky_affect = 0.0
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	sun.shadow_enabled = false
	sun.light_specular = 0.2
	add_child(sun)
	cam.far = 400.0
	cam.near = 0.05
	cam.position = WCAM + Vector3(0, 0, 1.6)
	add_child(cam)
	_sky()
	_ground()
	_tufts()
	_walls()
	_shrubs()
	_forest()
	_undergrowth()
	_lake()
	_lighthouse()
	_cottage()
	_ship()
	_rain()
	set_mood("rain")
	_ease(1000.0)

# ---------------------------------------------------------------- the shape of the land
static func sm(a: float, b: float, x: float) -> float:
	var k := clampf((x - a) / (b - a), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

static func edge_z(x: float) -> float:
	return 11.5 + .0034 * x * x + 1.4 * sin(x * .21 + .6) + .7 * sin(x * .55 + 2.0) + 38.0 * exp(-pow((x - 28.0) / 8.0, 2))

static func sea_s(x: float, z: float) -> float:      # > 0 is over the edge
	return z - edge_z(x) + 1.1 * sin(x * .8 + z * .15) + .5 * sin(x * 1.9 + 1.3)

static func ground_y(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var und := (.35 * sin(x * .11 + 1.0) * cos(z * .09) + .18 * sin(x * .31 + z * .27)) * sm(5, 16, r)
	var hill := (2.2 + .9 * sin(x * .05 + 1.0)) * (1.0 - exp(-maxf(0.0, -z - 18.0) * .035))
	var s := sea_s(x, z)
	var y := und + hill - .3 * sm(-2.5, 0, s)
	if s > 0.0:
		y -= 27.0 * (.5 * sm(0, 2, s) + .5 * sm(2.4, 5.6, s))
	return y

func _vn(x: float, y: float) -> float:
	var xi := floori(x)
	var yi := floori(y)
	var fx := x - xi
	var fy := y - yi
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := noise[((xi * 73856093) ^ (yi * 19349663)) & 4095]
	var b := noise[(((xi + 1) * 73856093) ^ (yi * 19349663)) & 4095]
	var c := noise[((xi * 73856093) ^ ((yi + 1) * 19349663)) & 4095]
	var d := noise[(((xi + 1) * 73856093) ^ ((yi + 1) * 19349663)) & 4095]
	return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy

func _spline(pts: Array, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var last := pts.size() - 1
	for i in n + 1:
		var at := float(i) / n * last
		var k := mini(int(at), last - 1)
		var q := []
		for j in [k - 1, k, k + 1, k + 2]:
			var p: Array = pts[clampi(j, 0, last)]
			q.append(Vector2(p[0], p[1]))
		out.append(q[1].cubic_interpolate(q[2], q[0], q[3], at - k))
	return out

func _near_path(x: float, z: float, d: float) -> bool:
	for p in path_pts:
		if absf(p.x - x) < d and absf(p.y - z) < d:
			return true
	return false

# how thick the redwood forest is at a spot: none on the cliff edge, round the tower, south of the big window or at the cottage
func _forest_d(x: float, z: float) -> float:
	var s := sea_s(x, z)
	if s > -3.5 or (z > 2.0 and absf(x) < 2.5 + .45 * z) or Vector2(x, z).distance_to(COTTAGE) < 9.0:
		return 0.0
	var clear := Vector2(x - 26.9, z + 10.9).length()
	if clear < 9.0:
		return 0.0
	return sm(7.2, 12.5, Vector2(x, z).length()) * (.7 + .3 * sm(-4, -14, s)) * (.55 + .45 * sm(0, 9, clear)) * (.85 + .3 * _vn(x * .06 + 3.0, z * .06))

static func polar(r: float, deg: float, y := 0.0) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)) * r, y, sin(deg_to_rad(deg)) * r)

# ---------------------------------------------------------------- little builders
func _mat(c: Color, rough := 1.0, vertex := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = 0.2
	m.vertex_color_use_as_albedo = vertex
	return m

func _lit(c: Color) -> StandardMaterial3D:       # a lamp or lit window: shows its own colour
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _put(mesh: Mesh, m: Material, at: Vector3, parent: Node = null, rot := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if m != null:
		mi.material_override = m
	mi.position = at
	mi.rotation = rot
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(mi)
	return mi

func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _cyl(top: float, bottom: float, h: float, seg := 12, caps := true) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 0
	c.cap_top = caps
	c.cap_bottom = caps
	return c

func _ball(seg := 8, rings := 5) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = seg
	s.rings = rings
	return s

# the web room roughens its rocks and bushes by pushing the corners in and out
func _lump(mesh: PrimitiveMesh, amount: float, f: float) -> ArrayMesh:
	var arrays := mesh.get_mesh_arrays()
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var n := 1.0 + amount * (sin(p.x * f + p.y * 1.7) * sin(p.z * f * 1.3 + p.y) + .5 * sin((p.x + p.z) * f * 2.1))
		v[i] = Vector3(p.x * n, p.y, p.z * n)
	arrays[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	st.set_smooth_group(-1)      # flat faces, like broken stone
	for i in index:
		st.add_vertex(v[i])
	st.generate_normals()
	return st.commit()

# a soft additive blob turned to the camera; returns its mesh, whose material takes "strength"
func _glow(c: Color, size_: Vector2, strength: float, at: Vector3, parent: Node = null, sharp := 1.8) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = glow_shader
	var l := c.srgb_to_linear()
	m.set_shader_parameter("tint", Vector3(l.r, l.g, l.b))
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("sharpness", sharp)
	var q := _put(QuadMesh.new(), m, at, parent)
	q.scale = Vector3(size_.x, size_.y, 1)
	return q

func _many(mesh: Mesh, m: Material, xf: Array, colours: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_colors:
			mm.set_instance_color(i, colours[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	if m != null:
		n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _xf(at: Vector3, rot: Vector3, s: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(s), at)

func rr(a: float, b: float) -> float:
	return rng.randf_range(a, b)

# ---------------------------------------------------------------- the pieces
func _sky() -> void:
	pano.shader = load("res://shaders/panorama.gdshader")
	var c := _cyl(120, 120, 120, 64, false)
	_put(c, pano, Vector3(0, 3.2, 0))
	lid_m = _lit(Color.BLACK)
	lid_m.disable_fog = true
	lid_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var d := PlaneMesh.new()
	d.size = Vector2(250, 250)
	_put(d, lid_m, Vector3(0, 63.1, 0), null, Vector3(PI, 0, 0))

func _ground() -> void:
	var xs := []
	var zs := []
	var x := -170.0
	while x < 170.0:
		xs.append(x)
		var a := absf(x + .01)
		x += .8 if a < 38.0 else .8 + (a - 38.0) * .14
	xs.append(170.0)
	var z := -170.0
	while z < 170.0:
		zs.append(z)
		if z >= 3.0 and z < 58.0:
			z += .6
		elif z >= -30.0 and z < 3.0:
			z += 1.0
		else:
			z += 1.0 + (-30.0 - z if z < -30.0 else z - 58.0) * .14
	zs.append(170.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zz in zs:
		for xx in xs:
			st.set_color(_ground_colour(xx, zz))
			st.add_vertex(Vector3(xx, ground_y(xx, zz), zz))
	var nx := xs.size()
	for j in zs.size() - 1:
		for i in nx - 1:
			var a := j * nx + i
			for k in [a, a + 1, a + nx, a + nx, a + 1, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	var m := _mat(Color.WHITE, 1.0, true)
	m.vertex_color_is_srgb = true
	_put(st.commit(), m, Vector3.ZERO)

# the web room's painted ground, worked out at each corner of the mesh instead of on a picture
func _ground_colour(x: float, z: float) -> Color:
	var s := sea_s(x, z)
	var n := _vn(x * .33, z * .33)
	var n2 := _vn(x * 1.9, z * 1.9)
	var sp := (noise[(int(x * 31.0) + int(z * 57.0)) & 4095] - .5) * 14.0
	var gm := n * .65 + n2 * .35
	var dry := sm(-5, -1.2, s) * .45
	var c := Vector3(lerpf(lerpf(50, 96, gm), 128, dry) + sp, lerpf(lerpf(82, 118, gm), 124, dry) + sp, lerpf(lerpf(42, 58, gm), 70, dry) + sp * .6)
	var tr := sm(-1.0 + (n2 - .5) * .9, -.2 + (n2 - .5) * .9, s)
	if tr > 0.0:
		var band := .5 + .5 * sin(s * 6.5 + n * 7.0)
		var wet := sm(3.0, 4.4, s)
		var k := (.74 + .26 * band) * (1.0 - wet * .5)
		var rock := Vector3(lerpf(96, 62, n2) * k, lerpf(90, 60, n2) * k, lerpf(98, 72, n2) * k + wet * 6.0)
		if s > 1.9 and s < 2.5 and n > .5:
			rock = rock.lerp(Vector3(70, 96, 50), .6)      # a grassy ledge
		c = c.lerp(rock, tr)
	var fd := minf(1.0, _forest_d(x, z) * 1.8)      # the forest floor: shade, moss and needle duff
	if fd > 0.0:
		c = c.lerp(Vector3(lerpf(30, 70, n2) + sp, lerpf(42, 50, n2) + sp, lerpf(24, 34, n2) + sp * .6), fd * .8)
	if s < -.5 and x > -2.0 and absf(x - 10.0) < 22.0 and z < 12.0:
		var near := 100.0
		for p in path_pts:
			near = minf(near, p.distance_squared_to(Vector2(x, z)))
		c = c.lerp(Vector3(124, 106, 80), .85 * (1.0 - sm(.3, 1.2, sqrt(near))))
	return Color(c.x / 255.0, c.y / 255.0, c.z / 255.0)

func _tufts() -> void:
	var cone := _cyl(0.0, .06, .42, 3, false)
	var xf := []
	var col := []
	var tries := 0
	while xf.size() < 3200 and tries < 9000:
		tries += 1
		var a := rr(0, TAU)
		var r := 3.9 + pow(rng.randf(), 1.5) * 36.0
		var x := cos(a) * r
		var z := sin(a) * r
		if sea_s(x, z) > -.5 or _near_path(x, z, .7) or _forest_d(x, z) > .5:
			continue
		var s := rr(.6, 1.5)
		xf.append(_xf(Vector3(x, ground_y(x, z) + .17 * s, z), Vector3(rr(-.5, -.1), rr(0, TAU), rr(.1, .5)), Vector3(s, s * rr(.7, 1.4), s)))
		col.append(Color(rr(.1, .2), rr(.17, .27), rr(.05, .09)))
	_many(cone, _mat(Color.WHITE, 1.0, true), xf, col)

# the low dry-stone wall along the edge, with one tumbled stretch, and the bench looking out over the lake
func _walls() -> void:
	var xf := []
	var col := []
	var put := func(at: Vector3, rot: Vector3, s: Vector3):
		xf.append(_xf(at, rot, s))
		var v := rr(.62, 1.0)
		col.append(Color(.27 * v, .25 * v, .23 * v))
	var x := -18.0
	var k := 0
	while x < 10.5:
		var z := edge_z(x) - 3.3
		var ang := atan2(edge_z(x + .1) - edge_z(x), .1)
		var cx := cos(ang)
		var sz := sin(ang)
		var gy := ground_y(x, z)
		var fallen := x > -10.0 and x < -7.6
		for c in (1 if fallen else 3):
			for sd in [-.12, .12]:
				var off := (c % 2) * .18
				put.call(Vector3(x + cx * off - sz * sd, gy + .09 + c * .19, z + sz * off + cx * sd), Vector3(0, -ang + rr(-.12, .12), 0), Vector3(rr(.3, .42), rr(.17, .21), rr(.22, .28)))
		if not fallen:
			for off in [0.0, .18]:
				put.call(Vector3(x + cx * off, gy + .7, z + sz * off), Vector3(0, -ang, rr(.15, .4)), Vector3(.11, rr(.22, .3), .46))
		elif k % 2 == 1:
			put.call(Vector3(x + rr(-.4, .4), gy + .08, z + rr(.4, .9)), Vector3(rr(-.3, .3), rr(0, TAU), rr(-.3, .3)), Vector3(.34, .18, .26))
		x += .36 * cx
		k += 1
	_many(_box(1, 1, 1), _mat(Color.WHITE, 1.0, true), xf, col)
	var oak := _mat(Color("6b4e36"), .85)
	var b := Node3D.new()
	b.position = Vector3(BENCH.x, ground_y(BENCH.x, BENCH.y), BENCH.y)
	b.rotation.y = .12
	add_child(b)
	for z in [-.13, 0.0, .13]:
		_put(_box(1.6, .035, .11), oak, Vector3(0, .46, z), b)
	for y in [.62, .8]:
		_put(_box(1.6, .1, .03), oak, Vector3(0, y, -.24 - (y - .5) * .25), b, Vector3(-.25, 0, 0))
	for sx in [-.7, .7]:
		_put(_box(.07, .46, .07), oak, Vector3(sx, .23, .15), b)
		_put(_box(.07, .92, .07), oak, Vector3(sx, .46, -.27), b, Vector3(-.12, 0, 0))

func _shrubs() -> void:
	var leaf := [_mat(Color("3f5f34")), _mat(Color("55773a")), _mat(Color("2f4a30"))]
	var bark := _mat(Color("3b2c24"))
	var blob := _lump(_ball(10, 6), .16, 2.3)
	var list := [[-9.5, -6.5, 1.0, true], [-6.5, 7.6, 1.0], [9.2, 6.3, .9], [-12.0, 2.5, 1.2], [14.5, -6.5, 1.0], [7.0, -9.5, .8], [-15.5, 9.5, 1.1], [-3.5, -11.0, .9], [20.0, 9.0, 1.1], [24.0, 36.0, 1.0], [31.5, 40.0, .9]]
	for p in list:
		var tree: bool = p.size() > 3
		var s: float = p[2]
		var g := Node3D.new()
		g.position = Vector3(p[0], ground_y(p[0], p[1]) - .05, p[1])
		g.rotation.y = -atan2(-.6, .8)      # local +x is downwind
		add_child(g)
		var top: float = (2.6 if tree else .7) * s
		var pts := [Vector3.ZERO, Vector3(.1 * s, top * .45, 0), Vector3(.7 * s, top * .85, 0), Vector3(1.5 * s, top, 0)]
		for i in 3:
			var d: Vector3 = pts[i + 1] - pts[i]
			var th: float = (.13 if tree else .06) * s
			_put(_cyl(th, th, d.length(), 6), bark, (pts[i] + pts[i + 1]) * .5, g, Vector3(0, 0, atan2(-d.x, d.y)))
		var n := 9 if tree else 6
		for i in n:
			var f := float(i) / (n - 1)
			var bs: float = (.95 if tree else .6) * s * (1.0 - f * .45) * rr(.85, 1.15)
			_put(blob, leaf[i % 3], Vector3((.5 if tree else -.2) * s + f * (2.4 if tree else 1.5) * s, top * (1.0 if tree else .8) + sin(f * 3.1) * .25 * s, rr(-.35, .35) * s), g,
				Vector3(rr(-.4, .4), rr(0, TAU), -.25), Vector3(bs * 1.5, bs * .72, bs * 1.1))

# about 900 redwoods in 30-degree sectors, each tree given its level of detail by how far it stands from the window
func _forest() -> void:
	var lods := _tree_models()
	var bins := {}
	var z0 := -112.0
	var x := -112.0
	while x < 112.0:
		var z := z0
		while z < 60.0:
			var px := x + rr(-1, 1) * 3.3 * .45
			var pz := z + rr(-1, 1) * 3.3 * .45
			z += 3.3
			if rng.randf() > _forest_d(px, pz) * 1.25 or _near_path(px, pz, 2.2):
				continue
			var big := rng.randf()
			var young := big < .38
			var sy := rr(.9, 1.9) if young else (rr(3.2, 4.2) if big > .9 else rr(2.0, 3.2))
			var sxz := rr(.8, 1.3) if young else rr(1.2, 2.1)
			var xf := _xf(Vector3(px, ground_y(px, pz) - .15, pz), Vector3(rr(-.025, .025), rr(0, TAU), rr(-.025, .025)), Vector3(sxz, sy, sxz))
			var d := Vector2(px - WCAM.x, pz - WCAM.z - 1.6).length()
			if d > 140.0 or (d > 70.0 and rng.randf() < .5):      # thinner where the haze takes them
				continue
			var key := [mini(11, int((atan2(pz, px) + PI) / TAU * 12.0)), rng.randi() % 3, 0 if d < DETAIL.x else (1 if d < DETAIL.y else 2)]
			if not bins.has(key):
				bins[key] = []
			bins[key].append(xf)
			tree_count += 1
		x += 3.3
	for key in bins:
		for piece in lods[key[1]][key[2]]:
			_many(piece[0], piece[1], bins[key])

# lods[variant][level] = [[mesh, material or null], ...]
func _tree_models() -> Array:
	var file := ProjectSettings.globalize_path("res://").path_join(TREES).simplify_path()
	var out := []
	# FWI-271: the model lies outside the project, where an exported game has nothing: a copy is kept inside it (made by
	# -- --bakekitchen from the original)
	var scene: Node = null
	if ResourceLoader.exists(TREES_KEPT) and not Slot.has(self, "--bakekitchen"):
		scene = load(TREES_KEPT).instantiate()
		trees_from = TREES_KEPT
	elif FileAccess.file_exists(file):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(file, state) == OK:
			scene = doc.generate_scene(state)
			trees_from = file
			if Slot.has(self, "--bakekitchen"):
				for c in scene.find_children("*", "", true, false):
					c.owner = scene
				var done := {}      # its pictures packed without loss: whole, and a third of the size
				for mi in scene.find_children("*", "MeshInstance3D", true, false):
					for k in mi.mesh.get_surface_count():
						var m: BaseMaterial3D = mi.mesh.surface_get_material(k) as BaseMaterial3D
						if m == null:
							continue
						for slot_ in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION, BaseMaterial3D.TEXTURE_ORM]:
							var tex: Texture2D = m.get_texture(slot_)
							if tex == null or tex is PortableCompressedTexture2D:
								continue
							if not done.has(tex):
								var small := PortableCompressedTexture2D.new()
								small.keep_compressed_buffer = true      # or it has nothing left to save
								small.create_from_image(tex.get_image(), PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
								done[tex] = small
							m.set_texture(slot_, done[tex])
				var kept := PackedScene.new()
				kept.pack(scene)
				DirAccess.make_dir_recursive_absolute(TREES_KEPT.get_base_dir())
				print("bake %s: %s" % [TREES_KEPT, error_string(ResourceSaver.save(kept, TREES_KEPT, ResourceSaver.FLAG_COMPRESS))])
	if scene != null:
		for v in "abc":
			var levels := []
			for level in 3:
				var node := scene.find_child("redwood_%s_LOD%d" % [v, level], true, false)
				var pieces := []
				if node != null:
					var meshes := node.find_children("*", "MeshInstance3D", true, false)
					if node is MeshInstance3D:
						meshes.append(node)
					for mi in meshes:
						var mesh: Mesh = mi.mesh
						for i in mesh.get_surface_count():
							var m := mesh.surface_get_material(i)
							if m is BaseMaterial3D:
								var n := m.resource_name.to_lower()
								if n.contains("bark") or n.contains("trunk") or n.contains("dead"):
									m.albedo_color = Color("d49a78").linear_to_srgb()
						pieces.append([mesh, null])
				levels.append(pieces)
			out.append(levels)
		scene.free()
		if out.all(func(levels): return levels.all(func(p): return not p.is_empty())):
			real_trees = true
			return out
	out = []
	var trunk := ArrayMesh.new()
	var needles := ArrayMesh.new()
	for part in [[trunk, _cyl(.35, .6, 18, 7), 9.0, Color("6e4a38")], [needles, _cyl(0.0, 3.0, 15, 8), 11.0, Color("243d2a")]]:
		var arrays: Array = part[1].get_mesh_arrays()
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i].y += part[2]
		arrays[Mesh.ARRAY_VERTEX] = v
		part[0].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		part[0].surface_set_material(0, _mat(part[3]))
	for i in 3:
		out.append([[[trunk, null], [needles, null]], [[trunk, null], [needles, null]], [[needles, null]]])
	return out

# the forest floor and the shore: ferns, bushes, fallen logs, rocks, reeds, and low mist between the trunks
func _undergrowth() -> void:
	var scatter := func(mesh: Mesh, m: Material, n: int, place: Callable):
		var xf := []
		var col := []
		var tries := 0
		while xf.size() < n and tries < n * 6:
			tries += 1
			var got = place.call()
			if got != null:
				xf.append(got[0])
				col.append(got[1])
		_many(mesh, m, xf, col)
	var ok := func(x: float, z: float, least: float) -> bool:
		return _forest_d(x, z) > least and not _near_path(x, z, 1.2) and Vector2(x, z).length() > 5.0
	var plain := _mat(Color.WHITE, 1.0, true)
	var open := _mat(Color.WHITE, 1.0, true)
	open.cull_mode = BaseMaterial3D.CULL_DISABLED
	scatter.call(_cyl(0.0, .5, .9, 5, false), open, 2600, func():      # ferns
		var x := rr(-95, 95); var z := rr(-95, 45)
		if not ok.call(x, z, .25): return null
		var s := rr(.6, 1.6)
		return [_xf(Vector3(x, ground_y(x, z) - .05 + .45 * s, z), Vector3(rr(-.2, .2), rr(0, TAU), rr(-.2, .2)), Vector3(s * 1.3, s, s * 1.3)), Color(rr(.06, .14), rr(.2, .34), rr(.05, .1))])
	scatter.call(_ball(8, 5), plain, 700, func():      # bushes and brambles
		var x := rr(-95, 95); var z := rr(-95, 45)
		if not ok.call(x, z, .35): return null
		var s := rr(.5, 1.4)
		return [_xf(Vector3(x, ground_y(x, z) + s * .3, z), Vector3(rr(0, 3), rr(0, 3), 0), Vector3(s * 1.2, s * .7, s)), Color(rr(.07, .16), rr(.16, .28), rr(.05, .1))])
	scatter.call(_cyl(.3, .38, 1, 7), plain, 120, func():      # fallen logs, mossy on top
		var x := rr(-95, 95); var z := rr(-95, 45)
		if not ok.call(x, z, .45): return null
		var length := rr(3, 9); var r := rr(.5, 1.3)
		var b := Basis.from_euler(Vector3(rr(-.06, .06), rr(0, TAU), rr(-.1, .1))) * Basis.from_scale(Vector3(length, r, r)) * Basis(Vector3.BACK, PI / 2)
		var mossy := rng.randf() < .55
		return [Transform3D(b, Vector3(x, ground_y(x, z) + r * .3, z)), Color(.18, .3, .12) if mossy else Color(.32, .22, .17)])
	scatter.call(_lump(_ball(8, 5), .25, 2.0), plain, 420, func():      # boulders and shingle along the waterline
		var x := rr(-110, 110); var z := edge_z(x) + rr(-5, -.5); var s := sea_s(x, z)
		if s > -.4 or s < -6.0: return null
		var r := pow(rng.randf(), 2.5) * 1.1 + .15; var v := rr(.3, .55)
		return [_xf(Vector3(x, ground_y(x, z) + r * .15, z), Vector3(rr(0, 3), rr(0, 3), rr(0, 3)), Vector3(r * rr(1, 1.8), r * .6, r * rr(1, 1.5))), Color(v, v * .98, v * .95)])
	scatter.call(_cyl(0.0, .04, 1.4, 3, false), plain, 2400, func():      # reeds in the shallows
		var x := rr(-110, 110); var z := edge_z(x) + rr(-4, 0); var s := sea_s(x, z)
		if s > -.3 or s < -4.0: return null
		var k := rr(.6, 1.6)
		return [_xf(Vector3(x, ground_y(x, z) - .05 + .7 * k, z), Vector3(rr(-.15, .15), rr(0, TAU), rr(-.2, .2)), Vector3(k, k, k)), Color(rr(.28, .42), rr(.34, .46), rr(.12, .2))])
	var grad := GradientTexture2D.new()
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(.5, .5)
	grad.fill_to = Vector2(.5, 1.0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	grad.gradient = g
	var mist := _lit(Color("c9d6d2", .09))
	mist.albedo_texture = grad
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mist.billboard_keep_scale = true
	mist.disable_fog = true
	for i in 40:
		var a := rr(0, TAU)
		var r := rr(12, 62)
		var x := cos(a) * r
		var z := sin(a) * r
		if _forest_d(x, z) < .3:
			continue
		var w := rr(14, 28)
		_put(QuadMesh.new(), mist, Vector3(x, ground_y(x, z) + rr(1.5, 4), z), null, Vector3.ZERO, Vector3(w, w * .35, 1))

func _lake() -> void:
	lake.shader = load("res://shaders/lake.gdshader")
	var rock3 := polar(70, LH)
	var rocks := PackedVector3Array([Vector3(6, 48, 3.4), Vector3(-9, 58, 2.8), Vector3(-20, 44, 4), Vector3(rock3.x, rock3.z, 7.6)])
	lake.set_shader_parameter("u_rocks", rocks)
	var p := PlaneMesh.new()
	p.size = Vector2(240, 240)
	_put(p, lake, Vector3(0, SEA, 0))
	var stone := _mat(Color("55525c"))
	for i in 3:      # sea stacks
		var h: float = [13.0, 9.0, 15.0][i]
		var r := rocks[i]
		var stack := _cyl(r.z * .32, r.z * 1.35, h + 6.0, 10)
		stack.rings = 5
		_put(_lump(stack, .22, 1.1), stone, Vector3(r.x, SEA - 6.0 + (h + 6.0) / 2.0, r.y), null, Vector3(0, i * 2.0, 0), Vector3(1, 1, .75))
	# the low sun, sitting on the water in the middle of the big window at golden hour
	var suns := [_glow(Color("fff0c8"), Vector2(14, 14), 0.0, polar(112, 88, 2.5)), _glow(Color("ffb070"), Vector2(46, 46), 0.0, polar(112, 88, 2.5))]
	glowers.append(func(k: float):
		var g := clampf((1.35 - k) / .9, 0.0, 1.0)
		suns[0].material_override.set_shader_parameter("strength", g)
		suns[1].material_override.set_shader_parameter("strength", g * .55))

func _lighthouse() -> void:
	var g := Node3D.new()
	g.position = polar(70, LH)
	g.rotation.y = .4
	add_child(g)
	var dark := _mat(Color("2e2a33"), .6)
	var crag := _cyl(4.4, 8.6, 24, 18)
	crag.rings = 7
	_put(_lump(crag, .12, .6), _mat(Color("55525c")), Vector3(0, -10.4, 0), g)
	_put(_cyl(4.5, 4.7, .2, 14), _mat(Color("3d5a34")), Vector3(0, 1.6, 0), g)
	var white := _mat(Color("e9dcc4"), .8)
	var red := _mat(Color("b5653a"), .8)
	var y := 1.7
	var edges := [0.0, 8.0, 16.0, 28.0, 36.0, 48.0, 56.0, 64.0]      # the painted bands
	for i in 7:
		var a: float = edges[i] / 64.0
		var b: float = edges[i + 1] / 64.0
		_put(_cyl(lerpf(1.85, 1.2, b), lerpf(1.85, 1.2, a), (b - a) * 7.3, 20, false), red if i % 2 == 1 else white, Vector3(0, y + (a + b) * .5 * 7.3, 0), g)
	_put(_cyl(1.8, 1.5, .2, 20), dark, Vector3(0, 9.05, 0), g)
	var rail := TorusMesh.new()
	rail.inner_radius = 1.72
	rail.outer_radius = 1.78
	_put(rail, dark, Vector3(0, 9.7, 0), g)
	var lantern := _lit(Color("fff1c0"))
	lantern.disable_fog = true
	_put(_cyl(.95, .95, 1.5, 8), lantern, Vector3(0, 9.95, 0), g)
	for k in 8:
		_put(_box(.06, 1.5, .06), dark, Vector3(cos(k * .785 + .39) * .97, 9.95, sin(k * .785 + .39) * .97), g)
	_put(_cyl(0.0, 1.3, 1.1, 8), dark, Vector3(0, 11.25, 0), g)
	_put(_box(2.6, 1.7, 2), _mat(Color("d9cdb3")), Vector3(2.6, 2.5, .6), g)
	_put(_cyl(0.0, 2.1, 1, 4), _mat(Color("454a5a")), Vector3(2.6, 3.85, .6), g, Vector3(0, PI / 4, 0), Vector3(1, 1, .8))
	glowers.append(func(k: float): lantern.albedo_color = Color(1.0, .945, .753) * minf(1.0, .5 + k * .6))
	# its lamp and beams: a lens throws two, back to back, and each flares as it sweeps across the window
	beam.position = polar(70, LH, 10)
	add_child(beam)
	for spec in [[5.0, 90.0, 0.0], [2.2, 110.0, 0.0], [2.2, 110.0, PI]]:
		var turn := Node3D.new()
		turn.rotation.y = spec[2]
		beam.add_child(turn)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/beam.gdshader")
		m.set_shader_parameter("reach", spec[1])
		var cone := _cyl(0.0, spec[0], spec[1], 32, false)
		cone.rings = 12
		_put(cone, m, Vector3(spec[1] * .5, 0, 0), turn, Vector3(0, 0, PI / 2))
		beams.append(m)
	lamp_sprite = _glow(Color("fff3c4"), Vector2(10, 10), 1.0, beam.position, null, 2.2)

func _cottage() -> void:
	var c := Node3D.new()
	c.position = Vector3(COTTAGE.x, ground_y(COTTAGE.x, COTTAGE.y) - .05, COTTAGE.y)
	c.rotation.y = -.35
	add_child(c)
	_put(_box(5, 2.3, 3.4), _mat(Color("d6cbb4")), Vector3(0, 1.15, 0), c)
	var roof := PrismMesh.new()      # thatch, gable to the sea
	roof.size = Vector3(3.96, 1.7, 5.5)
	_put(roof, _mat(Color("6b5a3c")), Vector3(0, 3.1, 0), c, Vector3(0, PI / 2, 0))
	_put(_box(.6, 1.6, .6), _mat(Color("6a6468")), Vector3(1.9, 3.3, 0), c)
	var pane := _lit(Color("ffcf7a"))
	var halos := []
	for p in [[-1.2, 1.71, 0.0], [1.3, 1.71, 0.0], [-2.51, 0.0, -PI / 2], [0.0, -1.71, PI]]:
		_put(QuadMesh.new(), pane, Vector3(p[0], 1.3, p[1]), c, Vector3(0, p[2], 0), Vector3(.75, .8, 1))
		if halos.size() < 3:
			halos.append(_glow(Color("ffb060"), Vector2(3.2, 3.2), .4, Vector3(p[0] * 1.08, 1.3, p[1] * 1.12), c))
	_put(QuadMesh.new(), _mat(Color("5a3a2a")), Vector3(0, .85, 1.715), c, Vector3.ZERO, Vector3(.8, 1.7, 1))
	var light := OmniLight3D.new()
	light.light_color = Color("ffb066")
	light.omni_range = 7.0
	light.position = Vector3(COTTAGE.x - .2, 1.5, COTTAGE.y + 2.6)
	add_child(light)
	glowers.append(func(k: float):
		pane.albedo_color = Color("ffcf7a") * minf(1.0, .35 + k * .75)
		light.light_energy = 1.1
		for h in halos:
			h.material_override.set_shader_parameter("strength", .42 * k))

func _ship() -> void:      # the ferry, lantern at the masthead
	add_child(ship)
	var hull := _mat(Color("3a2a24"), .9)
	_put(_box(5.2, 1.5, 1.6), hull, Vector3(0, .2, 0), ship)
	for side in [-1.0, 1.0]:
		var prow := PrismMesh.new()
		prow.size = Vector3(1.5, 1.1, 1.6)
		prow.left_to_right = .5
		_put(prow, hull, Vector3(side * 3.1, .4, 0), ship, Vector3(0, 0, -side * PI / 2))
	_put(_cyl(.06, .08, 6, 6), _mat(Color("4a3a2c")), Vector3(.3, 3.8, 0), ship)
	var canvas := _mat(Color("b9a888"))
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	for sail in [[Vector3(.45, 1.5, 0), Vector3(3.3, 1.7, 0), Vector3(.45, 6.4, 0)], [Vector3(.15, 1.6, 0), Vector3(-2.9, 1.3, 0), Vector3(.15, 5.6, 0)]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in sail:
			st.set_normal(Vector3.BACK)
			st.add_vertex(v)
		_put(st.commit(), canvas, Vector3.ZERO, ship)
	var lamps := [_glow(Color("ffc470"), Vector2(3.4, 3.4), 1.0, Vector3(.3, 6.9, 0), ship), _glow(Color("ffc470"), Vector2(1.8, 1.8), 1.0, Vector3(-2.6, 1.6, 0), ship)]
	glowers.append(func(k: float):
		for l in lamps:
			l.material_override.set_shader_parameter("strength", .35 + k * .5))

func _rain() -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 2400:
		var a := rr(0, TAU)
		var r := 4.1 + pow(rng.randf(), .7) * 14.0
		var y := rr(-4, 10)
		var speed := rr(7, 10)
		v.append(Vector3(cos(a) * r, y, sin(a) * r))
		v.append(Vector3(cos(a) * r - .03, y, sin(a) * r))
		uv.append(Vector2(speed, 0))
		uv.append(Vector2(speed, 1))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	rain_m.shader = load("res://shaders/outside_rain.gdshader")
	_put(mesh, rain_m, Vector3.ZERO).extra_cull_margin = 20.0

# ---------------------------------------------------------------- weather
func set_mood(name_: String) -> void:
	mood = name_

# three.js HSL, which the web room uses to turn the sea colours into a lake's
static func _hsl(c: Color, hue: float) -> Color:
	var hi := maxf(c.r, maxf(c.g, c.b))
	var lo := minf(c.r, minf(c.g, c.b))
	var l := (hi + lo) / 2.0
	var s := 0.0 if hi == lo else (hi - lo) / (1.0 - absf(2.0 * l - 1.0))
	s = minf(.55, s * .8 + .1)
	var chroma := (1.0 - absf(2.0 * l - 1.0)) * s
	var base := Color.from_hsv(hue, 1.0, 1.0)
	return Color(l + chroma * (base.r - .5), l + chroma * (base.g - .5), l + chroma * (base.b - .5))

func _target(name_: String) -> Dictionary:
	var m: Dictionary = MOODS[name_]
	var out := {}
	for k in m:
		out[k] = Color(m[k]) if m[k] is String else m[k]
	var s0 := Color(m.sea0).srgb_to_linear()
	var s1 := Color(m.sea1).srgb_to_linear()
	out.lake_far = _hsl(s1.lerp(s0, .27), .47).linear_to_srgb()
	out.lake_near = _hsl(s0 * .8, .47).linear_to_srgb()
	out.foam = s1.lerp(Color.WHITE, .5 if name_ == "golden" else .42).linear_to_srgb()
	out.glint = .5 if m.moon > 0.0 else (.9 if m.disc > 0.0 else 0.0)
	out.glint_az = deg_to_rad(88.0 if m.disc > 0.0 else 70.0)
	out.glint_w = .09 if m.disc > 0.0 else .012
	out.glint_c = Color("ffc078") if m.disc > 0.0 else Color("cfd4ee")
	out.sun_az = 95.0 if m.disc > 0.0 else 70.0
	out.sun_h = 10.0 if m.disc > 0.0 else 40.0
	out.sun_k = SUN_K[name_]
	out.amb_k = AMB_K[name_]
	return out

var _goals := {}

func _ease(dt: float) -> void:
	if not _goals.has(mood):
		_goals[mood] = _target(mood)
	var goal: Dictionary = _goals[mood]
	var f := 1.0 - exp(-2.0 * dt)
	for k in goal:
		now[k] = goal[k] if not now.has(k) else lerp(now[k], goal[k], f)
	for k in ["sky0", "sky1", "sea0", "sea1", "cliff"]:
		var c: Color = now[k]
		pano.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	pano.set_shader_parameter("stars", now.stars)
	pano.set_shader_parameter("moon", now.moon)
	pano.set_shader_parameter("sun_disc", now.disc)
	pano.set_shader_parameter("cloud", now.cloud)
	pano.set_shader_parameter("lamp", now.lamp)
	lid_m.albedo_color = now.sky0
	for p in [["u_near", "lake_near"], ["u_far", "lake_far"], ["u_foam", "foam"], ["u_glint_c", "glint_c"], ["u_glint", "glint"], ["u_az", "glint_az"], ["u_gw", "glint_w"], ["u_rough", "rough"]]:
		lake.set_shader_parameter(p[0], now[p[1]])
	sun.light_color = now.sun
	sun.light_energy = now.sun_i * now.sun_k
	sun.look_at_from_position(polar(60, now.sun_az, now.sun_h), Vector3(0, 4, 0))
	env.ambient_light_color = (now.amb as Color).lerp(Color("2a2018"), .25)
	env.ambient_light_energy = now.amb_i * now.amb_k + flash * 2.2
	env.tonemap_exposure = now.exposure * .8
	env.fog_light_color = now.fog
	var thick: float = now.fog_d * .35
	env.fog_depth_end = 1.5 / thick
	env.fog_density = .89
	rain_m.set_shader_parameter("amount", now.rain)

var held := 0.0      # time not drawn, up to a moment: a world drawn every other frame keeps its pace (FWI-153)

func _process(dt: float) -> void:
	if render_target_update_mode == SubViewport.UPDATE_DISABLED:
		held = minf(held + dt, 0.1)
		return
	dt += held
	held = 0.0
	t += dt
	_ease(dt)
	lake.set_shader_parameter("u_t", t)
	var k := lerpf(.45, 1.35, clampf((now.lamp - .5) * 2.0, 0.0, 1.0))
	for g in glowers:
		g.call(k)
	# one turn every nine seconds; how squarely each beam points at the window decides how hard it flares
	beam.rotation.y = t * .7
	var to := cam.position - beam.position
	to.y = 0.0
	to = to.normalized()
	var face := cos(beam.rotation.y) * to.x - sin(beam.rotation.y) * to.z
	var f1 := pow(maxf(0.0, face), 10)
	var f2 := pow(maxf(0.0, -face), 10)
	var strength: float = now.beam
	var glare := [.04, .07 + .5 * f1, .07 + .5 * f2]
	for i in 3:
		beams[i].set_shader_parameter("strength", glare[i] * strength)
		beams[i].set_shader_parameter("tint", Color(1.0, .953, .769) * minf(1.0, strength))
	lamp_sprite.material_override.set_shader_parameter("strength", (.6 + .4 * maxf(f1, f2)) * strength)
	lamp_sprite.scale = Vector3.ONE * 10.0 * (1.0 + .9 * maxf(f1, f2))
	# the ferry rides the swell and creeps along the far water
	var a := deg_to_rad(84.0 + sin(t * .004) * 8.0)
	var rough: float = now.rough
	ship.position = Vector3(cos(a) * 92.0, SEA - .5 + sin(t * .8) * (.25 + rough * .3), sin(a) * 92.0)
	ship.rotation = Vector3(sin(t * .6) * .05 * (1.0 + rough), .25, sin(t * .8 + 1.0) * .06 * (1.0 + rough))
