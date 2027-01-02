extends "res://scripts/wing_tree_court.gd"
## Shared pieces for the rooms' dressing scripts (26 Dec 2026, "fill more thin places"): flat and lit materials, simple
## solids, instanced scatter, drifting motes and the day/night response. `--nodress` leaves a room as it was.

var night_mats: Array = []      # [material, day energy, night energy]
var night := false
var t := 0.0
var indoors := false            # a room with no moods: lamps burn steadily
var _mats := {}

func begin(r: Node3D, seed_: int) -> bool:
	if Slot.has(self, "--nodress"):
		return false
	room = r
	rng.seed = seed_
	return true

## hide the kit's meshes whose name matches the pattern (a regular expression)
func drop(pattern: String) -> void:
	var re := RegEx.create_from_string(pattern)
	for n in room.find_children("*", "MeshInstance3D", true, false):
		if re.search(str(n.name)) != null:
			(n as MeshInstance3D).visible = false

func mat(hex: String, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var key := "%s %f %f" % [hex, rough, metal]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = rough
		m.metallic = metal
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]

## a material that shines, more by night
func glow(hex: String, day: float, at_night: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = Color(hex)
	m.emission_energy_multiplier = day
	night_mats.append([m, day, at_night])
	return m

func box(size: Vector3, at: Vector3, m: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var n := _mesh(b, m, at)
	n.rotation = turn
	return n

func cyl(r0: float, r1: float, h: float, at: Vector3, m: Material, sides := 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return _mesh(c, m, at)

func ball_mesh(r: float, segs := 10, tall := 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * tall
	s.radial_segments = segs
	s.rings = maxi(3, segs / 2)
	return s

func ball(r: float, at: Vector3, m: Material, tall := 1.0, segs := 12) -> MeshInstance3D:
	return _mesh(ball_mesh(r, segs, tall), m, at)

func rod(a: Vector3, b: Vector3, r: float, m: Material, sides := 6) -> void:
	_limb(PackedVector3Array([a, a.lerp(b, 0.5), b]), r, r, m, sides)

func sag(a: Vector3, b: Vector3, drop_: float, k := 17) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in k:
		var u := float(i) / (k - 1)
		pts.append(a.lerp(b, u) + Vector3(0, -drop_ * sin(u * PI), 0))
	return pts

## a pointed leaf or petal lying along +x
func leaf_mesh(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var a := Vector3.ZERO
	var l := Vector3(length * 0.45, 0.006, width / 2.0)
	var rr := Vector3(length * 0.45, 0.006, -width / 2.0)
	var tip := Vector3(length, 0, 0)
	for v in [a, l, tip, a, tip, rr]:
		st.add_vertex(v)
	return st.commit()

func spin(at: Vector3, size := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf_range(-0.9, 0.9))).scaled(Vector3.ONE * size), at)

func shades(a: String, b: String, n := 17) -> Array:
	var out: Array = []
	for i in n:
		out.append(Color(a).lerp(Color(b), rng.randf()).srgb_to_linear())
	return out

## scatter `mesh` in coloured copies; the colours are used in turn
func scatter(mesh: Mesh, at: Array[Transform3D], cols: Array, rough := 0.8) -> void:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rough
	if mesh is SphereMesh and mesh.radius < 0.045 and at.size() > 300:
		mesh = _bead(mesh.radius, mesh.height * 0.5)
	_multi(mesh, m, at, cols)

## a bud or a bloom a few centimetres across, by the thousand: eight smooth-shaded sides. (The Fountain Court's wisteria was
## 15 thousand little spheres of 48, drawn again for the sun's shadow: most of nineteen million triangles.)
func _bead(r: float, half: float) -> ArrayMesh:
	var p := PackedVector3Array([Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r), Vector3(0, half, 0), Vector3(0, -half, 0)])
	var n := PackedVector3Array()
	for v in p:
		n.append(v.normalized())
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4, 1, 0, 5, 2, 1, 5, 3, 2, 5, 0, 3, 5])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## points that move by themselves. `path` is GLSL that sets `p` (a vec3 offset) from TIME and `s` (0..1, own to each)
func motes(origins: Array[Vector3], path: String, size: float, hex: String, day: float, at_night: float) -> void:
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
uniform float power = 1.0;
varying flat float beat;
void vertex() {
	float s = fract(float(INSTANCE_ID) * 0.6180339);
	beat = pow(0.5 + 0.5 * sin(TIME * (1.5 + 3.0 * s) + s * 40.0), 4.0);
	// a soft speck turned to you: a pin of light in its own halo
	VERTEX = inverse(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y);
	vec3 p = vec3(0.0);
	%s
	VERTEX += p;
}
void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float r = length(q);
	float heart = exp(-r * r * 26.0);
	float cross_ = exp(-q.x * 30.0) * pow(max(1.0 - q.y, 0.0), 3.0) + exp(-q.y * 30.0) * pow(max(1.0 - q.x, 0.0), 3.0);
	float k = heart + pow(max(1.0 - r, 0.0), 3.0) * 0.3 + cross_ * beat * 0.35;
	ALBEDO = (tint * (1.0 + heart) + vec3(0.6) * heart) * power;
	ALPHA = clamp(k, 0.0, 1.0);
}""" % path
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("tint", Color(hex))
	m.set_shader_parameter("power", day)
	night_mats.append([m, day, at_night])
	var at: Array[Transform3D] = []
	for o in origins:
		at.append(Transform3D(Basis(), o))
	var card := QuadMesh.new()
	card.size = Vector2.ONE * size * 7.0
	_multi(card, m, at, [])
	var mmi := get_child(get_child_count() - 1) as MultiMeshInstance3D
	mmi.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(40, 20, 40))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func lamp(at: Vector3, reach: float, hex := "ffb35c") -> void:
	var l := _light(at, reach)
	l.light_color = Color(hex)
	lamps.append(l)

func _process(dt: float) -> void:
	if room == null:
		return
	t += dt
	var id: String = "" if room.mood < 0 else str(room.data.moods[room.mood].id)
	night = id in ["time_night", "time_moon"]
	var dim := 1.3 if night else (0.7 if id.begins_with("rain") or id in ["time_dawn", "time_golden"] else 0.2)
	if indoors:
		dim = 0.7
	for i in lamps.size():
		lamps[i].light_energy = dim * (1.0 + 0.07 * sin(t * 2.1 + i * 1.7))
	for e in night_mats:
		var v: float = e[2] if night else e[1]
		if e[0] is ShaderMaterial:
			e[0].set_shader_parameter("power", v)
		else:
			e[0].emission_energy_multiplier = v
	tick(dt)

func tick(_dt: float) -> void:
	pass
