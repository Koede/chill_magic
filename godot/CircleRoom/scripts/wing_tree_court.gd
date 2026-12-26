extends Node3D
## The Tree Court's yew (26 Dec 2026). The kit's tree was a smooth post under four green balloons. This is the old yew the
## room's words speak of: a trunk of many strands wound round one another with a hollow where someone keeps a candle,
## roots over the floor, long boughs that rise and then sweep down, needle sprays and red arils, lanterns hung from the
## boughs, and the founders' initials cut in the bark where you put your hand. `--noyew` shows the old tree.

const C := Vector3(5.5, 0.0, 5.5)
const BARK := """shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float a = atan(wp.z - 5.5, wp.x - 5.5);
	float ridge = n(vec2(a * 14.0 + wp.y * 2.0 + n(wp.xz * 3.0) * 2.0, wp.y * 2.2));
	float fine = n(vec2(a * 40.0, wp.y * 9.0) + wp.xz * 6.0);
	float moss = smoothstep(0.55, 0.75, n(wp.xz * 2.2 + wp.y)) * smoothstep(1.6, 0.0, wp.y);
	vec3 c = mix(vec3(0.13, 0.075, 0.055), vec3(0.46, 0.27, 0.18), ridge * ridge + 0.15 * fine);
	ALBEDO = mix(c, vec3(0.16, 0.24, 0.07), moss * 0.8);
	ROUGHNESS = 0.92;
}"""
const NEEDLES := """shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(TIME * 0.9 + w.x * 1.7 + w.z * 1.3) * 0.02 * length(VERTEX.xz) * 3.0;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	BACKLIGHT = COLOR.rgb * 0.6;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}"""

var room: Node3D
var lamps: Array[OmniLight3D] = []
var glass: StandardMaterial3D
var rng := RandomNumberGenerator.new()
var sprays: Array[Transform3D] = []

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noyew"):
		return
	room = r
	rng.seed = 1127
	for pat in ["canopy*", "trunk*", "leaves*"]:
		for n in r.find_children(pat, "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = false
	for n in r.find_children("*", "MeshInstance3D", true, false):      # the polish layer's green balls round the old crown
		var mi := n as MeshInstance3D
		if mi.mesh is SphereMesh and (mi.mesh as SphereMesh).radius > 0.5 and mi.global_position.distance_to(C + Vector3.UP * 4.5) < 2.5:
			mi.visible = false
	var bark := _shaded(BARK)
	_trunk(bark)
	_boughs(bark)
	_foliage()
	_hollow()
	_initials()

func _shaded(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	return m

func _mesh(mesh: Mesh, m: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = at
	add_child(i)
	return i

## a tube that thins from r0 to r1
func _limb(pts: PackedVector3Array, r0: float, r1: float, m: Material, sides := 8) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.RIGHT
	var last := pts.size() - 1
	for k in pts.size():
		var along := (pts[mini(k + 1, last)] - pts[maxi(k - 1, 0)]).normalized()
		side = (side - along * side.dot(along)).normalized()
		var rad := lerpf(r0, r1, float(k) / last)
		for i in sides + 1:
			var out := side.rotated(along, TAU * i / sides)
			st.set_normal(out)
			st.add_vertex(pts[k] + out * rad)
	for k in last:
		for i in sides:
			var j := k * (sides + 1) + i
			for v in [j, j + 1, j + sides + 1, j + 1, j + sides + 2, j + sides + 1]:
				st.add_index(v)
	_mesh(st.commit(), m)

func _polar(a: float, rad: float, y: float) -> Vector3:
	return C + Vector3(cos(a) * rad, y, sin(a) * rad)

func _trunk(bark: Material) -> void:
	var core := CylinderMesh.new()
	core.bottom_radius = 0.5
	core.top_radius = 0.36
	core.height = 4.6
	_mesh(core, bark, C + Vector3(0, 2.3, 0))
	for s in 13:
		var a0 := TAU * s / 13.0 + 0.12
		var pts := PackedVector3Array()
		for k in 17:
			var t := k / 16.0
			var y := t * 4.7
			var a := a0 + t * 1.5 + sin(t * 7.0 + s) * 0.12
			var rad := 0.44 + 0.62 * pow(maxf(0.0, 1.0 - y / 0.9), 2.0) + 0.22 * pow(t, 3.0) + sin(y * 3.1 + s * 2.0) * 0.04
			# the strands part round the hollow, which looks west, at whoever comes in
			var w := wrapf(a - PI, -PI, PI)
			if absf(w) < 0.55 and y > 0.55 and y < 1.9:
				a = PI + (0.55 if w >= 0.0 else -0.55)
			pts.append(_polar(a, rad, y))
		_limb(pts, rng.randf_range(0.15, 0.23), rng.randf_range(0.07, 0.11), bark)
	for s in 8:      # roots, going to ground under the bench
		var a := TAU * s / 8.0 + rng.randf_range(-0.2, 0.2)
		var pts := PackedVector3Array()
		for k in 9:
			var t := k / 8.0
			pts.append(_polar(a + sin(t * 5.0 + s) * 0.14, 0.55 + t * rng.randf_range(1.0, 1.25), 0.32 * pow(1.0 - t, 2.0) + 0.005))
		_limb(pts, 0.2, 0.015, bark)

func _boughs(bark: Material) -> void:
	var hang: Array[Vector3] = []
	for s in 11:
		var a := TAU * s / 11.0 + rng.randf_range(-0.15, 0.15)
		var reach := rng.randf_range(2.8, 3.9)
		var y0 := 3.0 + 1.5 * float(s % 3) / 2.0
		var pts := PackedVector3Array()
		for k in 13:
			var t := k / 12.0
			var y := y0 + sin(t * PI) * 1.1 - pow(t, 2.5) * rng.randf_range(0.7, 0.9)
			pts.append(_polar(a + sin(t * 4.0 + s) * 0.18, 0.35 + reach * t, y))
		_limb(pts, 0.17, 0.02, bark, 6)
		for k in range(4, 13):
			for j in 17:
				var spread := 0.62 * (1.0 - 0.4 * k / 12.0)
				var at := pts[k] + Vector3(rng.randfn(0.0, spread * 0.55), rng.randf_range(-0.45, 0.2), rng.randfn(0.0, spread * 0.55))
				sprays.append(_spray_at(at, rng.randf_range(0.8, 1.3)))
		if s % 2 == 0:
			hang.append(pts[8 + (s % 3)])
	for s in 900:      # the crown over the fork
		var d := Vector3(rng.randfn(), absf(rng.randfn()), rng.randfn()).normalized() * pow(rng.randf(), 0.35)
		sprays.append(_spray_at(C + Vector3(d.x * 2.2, 4.4 + d.y * 2.1, d.z * 2.2), rng.randf_range(1.0, 1.5)))
	_lanterns(hang)

func _spray_at(at: Vector3, size: float) -> Transform3D:
	var out := at - C
	var b := Basis(Vector3.UP, atan2(-out.z, out.x) + rng.randf_range(-0.7, 0.7)) * Basis(Vector3.BACK, rng.randf_range(-0.6, 0.15)) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5))
	return Transform3D(b.scaled(Vector3.ONE * size), at)

## one spray: a twig along +x with flat needles down both sides
func _spray_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 11:
		var x := k * 0.034 - 0.1
		for side in [-1.0, 1.0]:
			var tip := Vector3(x + 0.085, rng.randf_range(-0.03, 0.01), side * (0.13 - 0.006 * k))
			st.set_normal(Vector3.UP)
			for v in [Vector3(x, 0, 0), tip, Vector3(x + 0.042, 0, 0)]:
				st.add_vertex(v)
	return st.commit()

func _multi(mesh: Mesh, m: Material, xforms: Array[Transform3D], cols: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cols.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, cols[i % cols.size()])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	add_child(n)

func _foliage() -> void:
	var cols: Array = []
	for i in 29:
		cols.append(Color("24452a").lerp(Color("6d8a3a"), pow(rng.randf(), 2.0)).srgb_to_linear())
	_multi(_spray_mesh(), _shaded(NEEDLES), sprays, cols)
	var aril := SphereMesh.new()
	aril.radius = 0.017
	aril.height = 0.034
	aril.radial_segments = 8
	aril.rings = 4
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("d8342a")
	red.emission_enabled = true
	red.emission = Color("7a1008")
	var at: Array[Transform3D] = []
	for i in 420:
		var s: Transform3D = sprays[rng.randi() % sprays.size()]
		at.append(Transform3D(Basis(), s.origin + Vector3(rng.randf_range(-0.08, 0.08), -0.05, rng.randf_range(-0.08, 0.08))))
	_multi(aril, red, at, [])

func _lanterns(hang: Array[Vector3]) -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("26211d")
	iron.metallic = 0.6
	glass = StandardMaterial3D.new()
	glass.albedo_color = Color("ffcf7a")
	glass.emission_enabled = true
	glass.emission = Color("ffa640")
	for p in hang:
		var y := rng.randf_range(2.15, 2.5)
		var foot := Vector3(p.x, minf(y, p.y - 0.4), p.z)
		_limb(PackedVector3Array([p, foot + Vector3(0, 0.3, 0)]), 0.008, 0.008, iron, 4)
		var cap := CylinderMesh.new()
		cap.top_radius = 0.01
		cap.bottom_radius = 0.14
		cap.height = 0.11
		cap.radial_segments = 6
		_mesh(cap, iron, foot + Vector3(0, 0.26, 0))
		var body := CylinderMesh.new()
		body.top_radius = 0.1
		body.bottom_radius = 0.07
		body.height = 0.2
		body.radial_segments = 6
		_mesh(body, glass, foot + Vector3(0, 0.1, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamps.append(_light(foot, 3.6))

func _light(at: Vector3, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color("ffb35c")
	l.omni_range = reach
	add_child(l)
	return l

## the hollow: a dark arched mouth between the strands, a candle burning in it
func _hollow() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("140b07")
	var mouth := SphereMesh.new()
	mouth.radius = 0.5
	mouth.height = 1.0
	var m := _mesh(mouth, dark, C + Vector3(-0.43, 1.2, 0))
	m.scale = Vector3(0.24, 1.3, 0.62)
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color("e8dcc0")
	for c in [[0.0, 0.2], [0.11, 0.12], [-0.1, 0.09]]:
		var stick := CylinderMesh.new()
		stick.top_radius = 0.028
		stick.bottom_radius = 0.032
		stick.height = c[1]
		var foot := C + Vector3(-0.58, 0.72, c[0])
		_mesh(stick, wax, foot + Vector3(0, c[1] / 2.0, 0))
		var flame := SphereMesh.new()
		flame.radius = 0.016
		flame.height = 0.06
		var f := StandardMaterial3D.new()
		f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		f.albedo_color = Color(1.6, 1.1, 0.5)
		_mesh(flame, f, foot + Vector3(0, c[1] + 0.035, 0))
	var ledge := BoxMesh.new()
	ledge.size = Vector3(0.2, 0.05, 0.42)
	_mesh(ledge, _shaded(BARK), C + Vector3(-0.56, 0.69, 0))
	var glow := _light(C + Vector3(-0.72, 1.0, 0), 2.0)
	glow.light_energy = 0.7

## three sets of initials, on a pale scar in the bark, on the north side, where you put your hand
func _initials() -> void:
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("9a7452")
	var scar := SphereMesh.new()
	scar.radius = 0.5
	scar.height = 1.0
	var s := _mesh(scar, pale, C + Vector3(0, 1.3, -0.6))
	s.scale = Vector3(0.5, 0.62, 0.16)
	var t := Label3D.new()
	t.text = "I.M.\nA.W.\nC.S."
	t.font_size = 64
	t.pixel_size = 0.0021
	t.modulate = Color("3a2214")
	t.outline_size = 0
	t.shaded = true
	t.position = C + Vector3(0, 1.3, -0.69)
	t.rotation.y = PI
	add_child(t)

func _process(_dt: float) -> void:
	if room == null or lamps.is_empty():
		return
	var id: String = "" if room.mood < 0 else room.data.moods[room.mood].id
	var night := id in ["time_night", "time_moon"]
	var dim := 1.5 if night else (0.8 if id.begins_with("rain") or id in ["time_dawn", "time_golden"] else 0.25)
	var t := Time.get_ticks_msec() / 1000.0
	for i in lamps.size():
		lamps[i].light_energy = dim * (1.0 + 0.06 * sin(t * 2.3 + i * 1.9))
	glass.emission_energy_multiplier = 0.6 + dim
