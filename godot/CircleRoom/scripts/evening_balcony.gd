extends Node3D
## The observatory balcony at night, for stargazing with Elenwë and Juniper (scripts/evening.gd). Built far out from the
## circle room in its own scene, inside its own sky, so no loading screen: a round stone balcony with a balustrade, the
## dome and its little door behind you, a brass telescope on legs, two lanterns, the sea far below with the moon on it,
## dark headlands, and Wrenhaven's own six constellations (the observatory's, scripts/wing_observatory.gd) laid round
## the sky in front of you.

const Obs := preload("res://scripts/wing_observatory.gd")
const AT := Vector3(140.0, 30.0, 0.0)      # the balcony floor's centre: well out of sight of the room
const R := 2.5                              # the balcony's radius
const SKY_R := 46.0
# where each constellation sits on this sky, seen from the balcony: degrees round from straight out (-z), and up
const PLACE := {"the Wren": [-78, 22], "the Lantern": [-46, 36], "the Heron": [-12, 54], "the Kettle": [20, 34],
	"the Owl": [50, 58], "the Teacup": [78, 30]}
const MOON := [-28.0, 24.0]

var cons := []          # {name, dir, mesh (the lines), stars (MultiMesh), lit}
var lit := -1           # the constellation in the middle of your view, or -1
var shooting: MeshInstance3D
var trail := []         # the shooting star's tail: dots that follow it, fainter and smaller
var shoot_t := -1.0
var shoot_from := Vector3()
var shoot_to := Vector3()
var lanterns := []

static func dir_of(round_deg: float, up_deg: float) -> Vector3:
	var a := deg_to_rad(round_deg)
	var u := deg_to_rad(up_deg)
	return Vector3(sin(a) * cos(u), sin(u), -cos(a) * cos(u)).normalized()

static func eye() -> Vector3:
	return AT + Vector3(0, 1.62, 0.35)

func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _glow_mat(c: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _dot()
	m.emission_enabled = false
	m.albedo_color = Color(c.r * energy, c.g * energy, c.b * energy, c.a)
	return m

static var _dot_tex: ImageTexture
static func _dot() -> ImageTexture:
	if _dot_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := clampf(exp(-d * d * 9.0) + 0.35 * exp(-d * d * 2.2), 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, d))
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex

func _box(size: Vector3, at: Vector3, m: Material, turn := 0.0) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	mi.rotation.y = turn
	add_child(mi)
	return mi

func _cyl(top: float, bottom: float, h: float, at: Vector3, m: Material, sides := 24) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.position = at
	add_child(mi)
	return mi

func build() -> void:
	position = AT
	_sky()
	_sea()
	_stone()
	_telescope()
	_lights()
	_constellations()
	_shooting_star()
	visible = false

# ---------------------------------------------------------------- the sky, the sea and the land
func _sky() -> void:
	var s := SphereMesh.new()
	s.radius = SKY_R
	s.height = SKY_R * 2.0
	s.radial_segments = 48
	s.rings = 24
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
varying vec3 dir;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() { dir = normalize(VERTEX); }
void fragment() {
	vec3 d = normalize(dir);
	float up = clamp(d.y, -0.2, 1.0);
	vec3 deep = vec3(0.010, 0.016, 0.040);
	vec3 low = vec3(0.045, 0.070, 0.125);
	vec3 col = mix(low, deep, smoothstep(-0.02, 0.55, up));
	// the moon's halo, and the band of the Milky Way
	vec3 moon = normalize(vec3(sin(radians(-28.0)) * cos(radians(24.0)), sin(radians(24.0)), -cos(radians(-28.0)) * cos(radians(24.0))));
	col += vec3(0.10, 0.12, 0.16) * pow(max(dot(d, moon), 0.0), 18.0);
	vec3 band_n = normalize(vec3(0.55, 0.35, 0.75));
	float band = exp(-pow(dot(d, band_n) * 4.2, 2.0));
	col += vec3(0.05, 0.055, 0.08) * band * smoothstep(0.0, 0.3, up);
	// a fine field of small stars, more of them in the band
	vec3 cell = floor(d * 260.0);
	float h = hash(cell);
	float star = step(0.9965 - band * 0.004, h) * smoothstep(0.02, 0.2, up);
	vec3 f = fract(d * 260.0) - 0.5;
	star *= smoothstep(0.32, 0.0, length(f));
	col += vec3(0.75, 0.8, 1.0) * star * (0.5 + 0.8 * hash(cell + 3.1)) * (0.7 + 0.3 * sin(TIME * (1.0 + 3.0 * hash(cell + 7.0)) + h * 40.0));
	ALBEDO = col;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 1.6, 0)
	add_child(mi)
	# the moon itself
	var moon := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(5.0, 5.0)
	moon.mesh = q
	moon.material_override = _glow_mat(Color(1.0, 0.97, 0.88), 1.6)
	moon.position = Vector3(0, 1.6, 0) + dir_of(MOON[0], MOON[1]) * (SKY_R - 3.0)
	add_child(moon)

func _sea() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(180, 180)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 col = vec3(0.012, 0.024, 0.045);
	// the moon's path on the water toward you
	vec2 m = vec2(sin(radians(-28.0)), -cos(radians(-28.0)));
	vec2 rel = wp.xz - vec2(140.0, 0.0);
	float along = dot(rel, m);
	float across = abs(rel.x * m.y - rel.y * m.x);
	float glint = smoothstep(0.75, 1.0, sin(wp.x * 2.1 + TIME * 0.9) * sin(wp.z * 1.7 - TIME * 0.7) * 0.5 + 0.5);
	float path = exp(-across * across / (4.0 + along * 0.4)) * smoothstep(0.0, 20.0, along);
	col += vec3(0.55, 0.6, 0.7) * path * glint * 0.8 + vec3(0.03, 0.04, 0.06) * path;
	ALBEDO = col;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = p
	mi.material_override = m
	mi.position = Vector3(0, -28.0, 0)
	add_child(mi)
	# headlands: low dark hills round the bay, and the castle's own rock below you
	var land := _mat(Color(0.02, 0.025, 0.03), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 9:
		var a := deg_to_rad(-150.0 + i * 37.0 + rng.randf_range(-8, 8))
		var dist := rng.randf_range(30.0, 40.0)
		var hill := SphereMesh.new()
		hill.radius = rng.randf_range(6.0, 11.0)
		hill.height = hill.radius * rng.randf_range(0.7, 1.1)
		var mi2 := MeshInstance3D.new()
		mi2.mesh = hill
		mi2.material_override = land
		mi2.position = Vector3(sin(a) * dist, -28.0, -cos(a) * dist)
		mi2.scale = Vector3(1.8, 1.0, 1.0)
		mi2.rotation.y = a
		add_child(mi2)
	_cyl(9.0, 14.0, 29.0, Vector3(0, -15.0, 6.0), land, 18)
	# a lighthouse winking far round the bay
	var lh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	lh.mesh = q
	lh.material_override = _glow_mat(Color(1.0, 0.8, 0.5), 2.0)
	lh.position = Vector3(-28.0, -21.0, -27.0)
	lh.name = "lighthouse"
	add_child(lh)

# ---------------------------------------------------------------- the balcony itself
func _stone() -> void:
	var stone := _mat(Color(0.42, 0.40, 0.37), 0.92)
	var dark := _mat(Color(0.26, 0.25, 0.24), 0.95)
	var copper := _mat(Color(0.22, 0.42, 0.36), 0.55, 0.6)
	var wood := _mat(Color(0.30, 0.18, 0.10), 0.7)
	# the floor: flagstones in rings
	_cyl(R, R - 0.15, 0.3, Vector3(0, -0.15, 0), stone, 48)
	for ring in [0.9, 1.7]:
		var t := TorusMesh.new()
		t.inner_radius = ring - 0.006
		t.outer_radius = ring + 0.006
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = dark
		mi.scale = Vector3(1, 0.2, 1)
		mi.position = Vector3(0, 0.001, 0)
		add_child(mi)
	# corbels under the rim
	for i in 18:
		var a := deg_to_rad(-180.0 + i * 20.0)
		_box(Vector3(0.22, 0.4, 0.5), Vector3(sin(a) * (R - 0.2), -0.45, -cos(a) * (R - 0.2)), dark, -a)
	# the balustrade round the front: rail, balusters and posts
	var arc := 230.0
	var n := 36
	for i in n + 1:
		var a := deg_to_rad(-arc / 2.0 + arc * i / n)
		var p := Vector3(sin(a) * (R - 0.12), 0, -cos(a) * (R - 0.12))
		if i % 6 == 0:
			_box(Vector3(0.16, 1.02, 0.16), p + Vector3(0, 0.51, 0), stone, -a)
			_cyl(0.06, 0.09, 0.12, p + Vector3(0, 1.08, 0), stone, 10)
		else:
			_cyl(0.035, 0.05, 0.86, p + Vector3(0, 0.45, 0), stone, 8)
	for i in n:
		var a0 := deg_to_rad(-arc / 2.0 + arc * i / n)
		var a1 := deg_to_rad(-arc / 2.0 + arc * (i + 1) / n)
		var p0 := Vector3(sin(a0) * (R - 0.12), 0.96, -cos(a0) * (R - 0.12))
		var p1 := Vector3(sin(a1) * (R - 0.12), 0.96, -cos(a1) * (R - 0.12))
		var rail := _box(Vector3(0.14, 0.07, p0.distance_to(p1) + 0.01), (p0 + p1) * 0.5, stone)
		rail.look_at_from_position(rail.position, p1, Vector3.UP)
		rail.position = (p0 + p1) * 0.5
	# the dome behind you: a drum of stone, a copper dome, a slot, and the little door with warm light
	_cyl(3.2, 3.2, 3.4, Vector3(0, 1.7, 5.6), stone, 40)
	var dome := SphereMesh.new()
	dome.radius = 3.3
	dome.height = 3.3
	dome.is_hemisphere = true
	var dm := MeshInstance3D.new()
	dm.mesh = dome
	dm.material_override = copper
	dm.position = Vector3(0, 3.4, 5.6)
	add_child(dm)
	_box(Vector3(0.7, 3.6, 0.2), Vector3(0.6, 4.6, 2.75), dark, 0.18)
	_box(Vector3(1.0, 2.0, 0.12), Vector3(0, 1.0, 2.43), wood)
	var door_glow := _box(Vector3(0.82, 1.84, 0.02), Vector3(0, 0.95, 2.36), _mat(Color(1.0, 0.72, 0.42), 1.0))
	var dg: StandardMaterial3D = door_glow.material_override
	dg.emission_enabled = true
	dg.emission = Color(1.0, 0.62, 0.3)
	dg.emission_energy_multiplier = 1.4
	_box(Vector3(1.2, 0.14, 0.3), Vector3(0, 2.07, 2.42), stone)
	# a bench against the drum, a folded blanket and the cocoa pot on a tray
	_box(Vector3(1.6, 0.08, 0.42), Vector3(-1.7, 0.45, 1.95), wood, 0.45)
	_box(Vector3(0.08, 0.45, 0.36), Vector3(-2.3, 0.22, 1.66), wood, 0.45)
	_box(Vector3(0.08, 0.45, 0.36), Vector3(-1.1, 0.22, 2.24), wood, 0.45)
	_box(Vector3(0.5, 0.1, 0.36), Vector3(-1.5, 0.54, 2.05), _mat(Color(0.55, 0.16, 0.14), 1.0), 0.45)
	_cyl(0.07, 0.08, 0.16, Vector3(-2.0, 0.57, 1.82), _mat(Color(0.75, 0.73, 0.70), 0.3, 0.2), 16)

func _telescope() -> void:
	var brass := _mat(Color(0.72, 0.55, 0.26), 0.35, 0.9)
	var wood := _mat(Color(0.30, 0.18, 0.10), 0.7)
	var base := Vector3(1.55, 0, -0.75)
	for i in 3:
		var a := deg_to_rad(i * 120.0 + 20.0)
		var leg := _cyl(0.018, 0.025, 1.28, base + Vector3(sin(a) * 0.25, 0.6, -cos(a) * 0.25), wood, 8)
		leg.rotation = Vector3(cos(a) * 0.22, 0, sin(a) * 0.22)
	var tube := _cyl(0.055, 0.075, 1.2, base + Vector3(0, 1.32, 0), brass, 20)
	tube.rotation = Vector3(-1.05, -0.4, 0)
	_cyl(0.085, 0.085, 0.06, base + Vector3(0, 1.32, 0), brass, 20)

func _lights() -> void:
	# lanterns on two posts, a warm spill from the door, and the moon's cool light from in front
	for x in [-1, 1]:
		var a := deg_to_rad(x * 95.0)
		var p := Vector3(sin(a) * (R - 0.12), 1.24, -cos(a) * (R - 0.12))
		var cage := _box(Vector3(0.16, 0.22, 0.16), p, _mat(Color(0.12, 0.1, 0.08), 0.6, 0.5))
		cage.name = "lantern"
		var flame := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.34, 0.34)
		flame.mesh = q
		flame.material_override = _glow_mat(Color(1.0, 0.66, 0.32), 1.4)
		flame.position = p
		add_child(flame)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.68, 0.38)
		o.light_energy = 0.9
		o.omni_range = 4.5
		o.position = p + Vector3(0, 0.05, 0)
		add_child(o)
		lanterns.append([o, flame])
	var door := OmniLight3D.new()
	door.light_color = Color(1.0, 0.6, 0.3)
	door.light_energy = 1.1
	door.omni_range = 4.0
	door.position = Vector3(0, 1.1, 1.9)
	add_child(door)
	var moon := OmniLight3D.new()
	moon.light_color = Color(0.62, 0.72, 0.95)
	moon.light_energy = 0.55
	moon.omni_range = 14.0
	moon.omni_attenuation = 0.6
	moon.position = dir_of(MOON[0], MOON[1]) * 7.0 + Vector3(0, 1.0, 0)
	add_child(moon)

# ---------------------------------------------------------------- Wrenhaven's six
func _constellations() -> void:
	var centre := Vector3(0, 1.6, 0)
	for c in Obs.CONS:
		var name_: String = c[0]
		var place: Array = PLACE[name_]
		var mid := dir_of(place[0], place[1])
		var pts := []
		for o in c[3]:
			pts.append(centre + dir_of(place[0] + o[0] * 1.3, place[1] + o[1] * 1.3) * (SKY_R - 4.0))
		# the stars: a little brighter than the field
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		mm.mesh = q
		mm.instance_count = pts.size()
		for i in pts.size():
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.25 if i == 0 else 0.85)), pts[i]))
		var stars := MultiMeshInstance3D.new()
		stars.multimesh = mm
		stars.material_override = _glow_mat(Color(0.85, 0.9, 1.0), 1.5)
		stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stars)
		# the figure: lines from star to star, faint until you find it
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		for i in pts.size() - 1:
			im.surface_add_vertex(pts[i])
			im.surface_add_vertex(pts[i + 1])
		im.surface_end()
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		lm.albedo_color = Color(0.6, 0.75, 1.0, 0.0)
		var lines := MeshInstance3D.new()
		lines.mesh = im
		lines.material_override = lm
		lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lines)
		cons.append({"name": name_, "dir": mid, "lines": lm, "stars": stars.material_override, "glow": 0.0, "found": false, "at": centre + mid * (SKY_R - 4.0)})

func _shooting_star() -> void:
	shooting = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	shooting.mesh = q
	shooting.material_override = _glow_mat(Color(1.0, 0.97, 0.9), 3.0)
	shooting.visible = false
	add_child(shooting)
	for i in 10:
		var d := MeshInstance3D.new()
		d.mesh = q
		d.material_override = _glow_mat(Color(0.9, 0.92, 1.0), 2.4 * (1.0 - i / 10.0))
		d.visible = false
		add_child(d)
		trail.append(d)

func shoot() -> void:
	shoot_from = Vector3(0, 1.6, 0) + dir_of(-30.0, 50.0) * (SKY_R - 5.0)
	shoot_to = Vector3(0, 1.6, 0) + dir_of(15.0, 30.0) * (SKY_R - 5.0)
	shoot_t = 0.0
	shooting.visible = true

func shoot_point() -> Vector3:
	return to_global(shoot_from.lerp(shoot_to, 0.45))

# which constellation is in the middle of this view (a camera's forward, in world space), or -1
func in_view(forward: Vector3) -> int:
	var best := -1
	var near := deg_to_rad(11.0)
	for i in cons.size():
		var a: float = forward.angle_to(cons[i].dir)
		if a < near:
			near = a
			best = i
	return best

func _process(dt: float) -> void:
	if not visible:
		return
	for i in cons.size():
		var c: Dictionary = cons[i]
		var want := 0.75 if i == lit else (0.28 if c.found else 0.0)
		c.glow = lerpf(c.glow, want, 1.0 - exp(-5.0 * dt))
		c.lines.albedo_color.a = c.glow
		var s: float = 1.5 + c.glow * 1.6
		c.stars.albedo_color = Color(0.85 * s, 0.9 * s, 1.0 * s)
	for l in lanterns:
		l[0].light_energy = 0.85 + 0.12 * sin(Time.get_ticks_msec() * 0.011) * sin(Time.get_ticks_msec() * 0.0037)
	var lh := get_node_or_null("lighthouse")
	if lh:
		lh.visible = fmod(Time.get_ticks_msec() * 0.001, 6.0) < 0.6
	if shoot_t >= 0.0:
		shoot_t += dt / 0.9
		var k := clampf(shoot_t, 0.0, 1.0)
		shooting.position = shoot_from.lerp(shoot_to, k)
		var m: StandardMaterial3D = shooting.material_override
		m.albedo_color.a = sin(k * PI)
		shooting.scale = Vector3.ONE * (1.0 + 2.0 * sin(k * PI))
		for i in trail.size():
			var tk := clampf(k - 0.025 * (i + 1), 0.0, 1.0)
			trail[i].visible = k > 0.0 and tk > 0.0
			trail[i].position = shoot_from.lerp(shoot_to, tk)
			trail[i].scale = Vector3.ONE * (1.0 - i / 12.0) * (0.6 + 1.6 * sin(k * PI))
		if shoot_t >= 1.0:
			shoot_t = -1.0
			shooting.visible = false
			for d in trail:
				d.visible = false
