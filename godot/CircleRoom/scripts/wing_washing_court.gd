extends "res://scripts/court_kit.gd"
## The Washing Court, dyers' day (26 Dec 2026). It was twelve flat cream boards. Now the lines hang cloth that stirs:
## indigo tie-dye, saffron stripes, madder spots, a patch quilt and a night-sky sheet, with shirts and stockings between.
## Three dye vats steep along the south wall, soap bubbles lift off the tub, and after dark one sheet is lit from behind
## and shows who has been hiding among the washing: a child, and a very small cat.

const CLOTH := """shader_type spatial;
render_mode cull_disabled;
uniform int kind = 0;
uniform int cut = 0;
uniform vec3 base : source_color;
uniform vec3 ink : source_color;
uniform float shadow_on = 0.0;
uniform float seed_ = 0.0;
varying vec2 q;
void vertex() {
	q = UV;
	float d = UV.y;
	float w = sin(TIME * 1.7 + VERTEX.x * 2.3 + seed_) * 0.09 + sin(TIME * 3.1 + VERTEX.x * 6.0 + seed_ * 2.0) * 0.025;
	VERTEX.z += w * d * d + sin(VERTEX.x * 14.0 + seed_) * 0.022 * d;
	NORMAL = normalize(vec3(-cos(TIME * 1.7 + VERTEX.x * 2.3 + seed_) * 0.2 * d - cos(VERTEX.x * 14.0 + seed_) * 0.3 * d, 0.0, 1.0));
}
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec2 u = q;
	if (cut == 1) {      // a shirt
		bool body = abs(u.x - 0.5) < 0.27;
		bool arm = u.y < 0.36 - abs(u.x - 0.5) * 0.15 && u.y > abs(u.x - 0.5) * 0.2;
		if (!(body || arm) || length((u - vec2(0.5, 0.0)) * vec2(1.0, 1.4)) < 0.13) discard;
	}
	if (cut == 2) {      // a stocking
		if (!(abs(u.x - 0.4) < 0.18 || (u.y > 0.74 && u.x > 0.22 && u.x < 0.92))) discard;
	}
	vec3 c = base;
	if (kind == 1) {      // tie-dye rings
		vec2 cell = fract(u * vec2(3.0, 3.6) + vec2(0.0, step(0.5, fract(u.x * 1.5)) * 0.5)) - 0.5;
		float r = length(cell) + (h(floor(u * 90.0)) - 0.5) * 0.06;
		c = mix(base, ink, smoothstep(0.05, 0.0, abs(r - 0.3) - 0.05) + smoothstep(0.13, 0.08, r));
	} else if (kind == 2) {
		c = mix(base, ink, step(0.55, fract(u.y * 7.0 + sin(u.x * 9.0) * 0.12)));
	} else if (kind == 3) {
		c = mix(base, ink, smoothstep(0.2, 0.16, length(fract(u * vec2(7.0, 9.0)) - 0.5)));
	} else if (kind == 4) {      // patch quilt, stitched
		vec2 id = floor(u * vec2(4.0, 5.0));
		float k = h(id + seed_);
		c = k < 0.25 ? vec3(0.45, 0.07, 0.07) : k < 0.5 ? vec3(0.06, 0.16, 0.32) : k < 0.75 ? vec3(0.62, 0.42, 0.08) : vec3(0.13, 0.26, 0.11);
		vec2 e = abs(fract(u * vec2(4.0, 5.0)) - 0.5);
		if (max(e.x, e.y) > 0.43 && fract((u.x + u.y) * 60.0) < 0.6) c = vec3(0.8, 0.72, 0.55);
	} else if (kind == 5) {      // a sheet of stars
		vec2 id = floor(u * vec2(11.0, 13.0));
		vec2 f = fract(u * vec2(11.0, 13.0)) - 0.5;
		if (h(id) > 0.7 && abs(f.x) * abs(f.y) < 0.012 && length(f) < 0.45) c = ink;
		if (length((u - vec2(0.72, 0.28)) * vec2(1.0, 1.2)) < 0.13 && length((u - vec2(0.77, 0.25)) * vec2(1.0, 1.2)) > 0.12) c = ink;
	}
	c *= 0.93 + 0.07 * sin(u.x * 38.0 + seed_) - 0.1 * smoothstep(0.93, 1.0, u.y);
	vec3 e = vec3(0.0);
	if (shadow_on > 0.01) {
		vec2 p = vec2(u.x, u.y * 1.2);
		float s = length(p - vec2(0.36, 0.62)) - 0.085;      // the child's head, body, arm
		s = min(s, max(abs(p.x - 0.36) - 0.05 - (p.y - 0.7) * 0.2, abs(p.y - 0.89) - 0.19));
		s = min(s, length((p - vec2(0.46, 0.8)) * vec2(0.5, 2.2)) - 0.045);
		s = min(s, length((p - vec2(0.68, 1.01)) * vec2(1.0, 1.25)) - 0.085);      // the cat
		s = min(s, length(p - vec2(0.66, 0.9)) - 0.048);
		s = min(s, max(abs(p.x - 0.632) - (p.y - 0.815) * 0.4, abs(p.y - 0.85) - 0.035));
		s = min(s, max(abs(p.x - 0.688) - (p.y - 0.815) * 0.4, abs(p.y - 0.85) - 0.035));
		s = min(s, length((p - vec2(0.775, 0.99)) * vec2(2.6, 0.8)) - 0.06);
		float lit = smoothstep(0.75, 0.05, length(p - vec2(0.55, 0.7)));
		e = vec3(1.0, 0.55, 0.18) * lit * smoothstep(-0.008, 0.012, s) * shadow_on * 1.1;
		c *= mix(1.0, 0.35, shadow_on * (1.0 - smoothstep(-0.008, 0.012, s)));
	}
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = 0.95;
	BACKLIGHT = c * 0.5;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}"""

var cloth: Shader
var shadow_sheet: ShaderMaterial

func hang(x: float, z: float, w: float, h: float, kind: int, base: String, ink: String, cut := 0) -> ShaderMaterial:
	var p := PlaneMesh.new()
	p.orientation = PlaneMesh.FACE_Z
	p.size = Vector2(w, h)
	p.subdivide_width = 18
	p.subdivide_depth = 12
	var m := ShaderMaterial.new()
	m.shader = cloth
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("cut", cut)
	m.set_shader_parameter("base", Color(base))
	m.set_shader_parameter("ink", Color(ink))
	m.set_shader_parameter("seed_", rng.randf() * TAU)
	_mesh(p, m, Vector3(x, 2.33 - h / 2.0, z))
	for side in [-0.42, 0.42]:
		if cut == 0 or side < 0.0:
			box(Vector3(0.025, 0.09, 0.035), Vector3(x + side * w if cut == 0 else x, 2.35, z), mat("8a6438"))
	return m

func setup(r: Node3D) -> void:
	if not begin(r, 7719):
		return
	drop("^sheet")
	var old := RegEx.create_from_string("^lin\\d")      # the polish layer's flat paper washing
	for n in r.find_children("*", "Node3D", true, false):
		if old.search(str(n.name)) != null:
			(n as Node3D).visible = false
	cloth = Shader.new()
	cloth.code = CLOTH
	hang(2.9, 3.0, 1.15, 1.45, 1, "1d3f78", "e8ecf2")
	hang(3.95, 3.0, 0.6, 0.75, 0, "e9e2d0", "ffffff", 1)
	hang(4.85, 3.0, 0.95, 1.25, 2, "d98a12", "8a2f14")
	hang(5.65, 3.0, 0.24, 0.55, 3, "9b2228", "f2e6d0", 2)
	hang(5.95, 3.0, 0.24, 0.55, 3, "9b2228", "f2e6d0", 2)
	shadow_sheet = hang(7.15, 3.0, 1.7, 1.7, 0, "efe8d6", "ffffff")
	hang(8.65, 3.0, 0.6, 0.75, 0, "6f9a8a", "ffffff", 1)
	hang(9.45, 3.0, 0.75, 1.0, 3, "c2553f", "f6e8cc")
	hang(2.8, 6.0, 0.9, 1.15, 3, "5a2d6e", "e8d9a0")
	hang(4.3, 6.0, 1.55, 1.6, 4, "808080", "ffffff")
	hang(5.6, 6.0, 0.55, 0.7, 0, "b8432f", "ffffff", 1)
	hang(6.85, 6.0, 1.35, 1.5, 5, "14214a", "f4d98a")
	hang(8.1, 6.0, 0.24, 0.55, 2, "2f6f5e", "e8e0c8", 2)
	hang(9.15, 6.0, 1.05, 1.3, 1, "8c1f4a", "f3c9a0")
	_vats()
	_baskets()
	_bunting()
	var from: Array[Vector3] = []
	for i in 70:
		from.append(Vector3(10.0 + rng.randf_range(-0.3, 0.3), 0.7, 7.5 + rng.randf_range(-0.3, 0.3)))
	motes(from, "float u = fract(TIME * (0.05 + s * 0.06) + s * 7.0); p = vec3(-u * u * 4.0 * s + sin(TIME + s * 30.0) * 0.25, u * 3.6, -u * 2.5 * fract(s * 7.0) + cos(TIME * 0.8 + s * 50.0) * 0.2); VERTEX *= (0.5 + s) * sin(u * 3.1416);", 0.032, "9fc8e8", 0.55, 0.35)
	lamp(Vector3(7.15, 1.5, 2.3), 3.2, "ffa040")

func _vats() -> void:
	var colours := [["1b3c8c", 3.1], ["a3172c", 4.4], ["e0940c", 5.7]]
	for v in colours:
		var x: float = v[1]
		var at := Vector3(x, 0.0, 8.4)
		cyl(0.4, 0.5, 0.62, at + Vector3(0, 0.31, 0), mat("6a4a2a"), 14)
		for y in [0.14, 0.5]:
			var hoop := TorusMesh.new()
			hoop.inner_radius = 0.42 + y * 0.13
			hoop.outer_radius = 0.455 + y * 0.13
			_mesh(hoop, mat("2a2624", 0.5, 0.7), at + Vector3(0, y, 0))
		cyl(0.46, 0.46, 0.02, at + Vector3(0, 0.6, 0), mat(v[0], 0.12), 20)
		rod(at + Vector3(0.1, 0.45, -0.1), at + Vector3(0.45, 1.25, 0.15), 0.025, mat("9a7a52"))
		ball(0.2, at + Vector3(-0.05, 0.58, 0.0), mat(v[0], 0.5), 0.45)
		for i in 9:      # spills on the flags
			var d := cyl(0.04 + rng.randf() * 0.14, 0.001, 0.008, Vector3(x + rng.randf_range(-0.7, 0.7), 0.012 + i * 0.0004, 7.85 - rng.randf() * 0.6), mat(v[0], 0.25), 10)
			d.scale.z = rng.randf_range(0.5, 1.0)
		# a dipped skein drying on the wall above each vat
		for k in 26:
			var sx := x + (k - 13) * 0.022
			rod(Vector3(sx, 1.95, 8.9), Vector3(sx + rng.randf_range(-0.04, 0.04), 1.05 + rng.randf() * 0.25, 8.82), 0.011, mat(v[0]), 4)
		rod(Vector3(x - 0.4, 1.95, 8.9), Vector3(x + 0.4, 1.95, 8.9), 0.025, mat("5a3c22"))

func _baskets() -> void:
	for b in [Vector2(11.35, 6.2), Vector2(0.65, 6.6), Vector2(8.6, 8.45)]:
		var at := Vector3(b.x, 0.0, b.y)
		cyl(0.24, 0.34, 0.36, at + Vector3(0, 0.18, 0), mat("a9824a"), 12)
		for i in 5:
			var hoop := TorusMesh.new()
			hoop.inner_radius = 0.235 + i * 0.022
			hoop.outer_radius = 0.265 + i * 0.022
			_mesh(hoop, mat("7c5a30"), at + Vector3(0, 0.03 + i * 0.08, 0))
		for i in 4:
			box(Vector3(0.34, 0.07, 0.26), at + Vector3(rng.randf_range(-0.04, 0.04), 0.38 + i * 0.065, rng.randf_range(-0.04, 0.04)), mat(["e8e0cc", "1d3f78", "c2553f", "d9a030"][i]), Vector3(0, rng.randf_range(-0.5, 0.5), 0))

func _bunting() -> void:
	var tints := ["1d3f78", "d98a12", "9b2228", "2f6f5e", "5a2d6e", "e8e0cc"]
	for run in [[Vector3(0.1, 4.4, 1.0), Vector3(11.9, 3.9, 7.0)], [Vector3(0.1, 3.9, 8.0), Vector3(11.9, 4.5, 2.0)]]:
		var line := sag(run[0], run[1], 0.5, 41)
		_limb(line, 0.008, 0.008, mat("4a3a2a"), 4)
		var along: Vector3 = (run[1] - run[0]).normalized()
		for k in range(1, 40):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_normal(along.cross(Vector3.UP).normalized())
			for v in [line[k] - along * 0.11, line[k] + along * 0.11, line[k] + Vector3(0, -0.26, 0)]:
				st.add_vertex(v)
			_mesh(st.commit(), mat(tints[k % tints.size()]))

func tick(dt: float) -> void:
	var now: float = shadow_sheet.get_shader_parameter("shadow_on") if shadow_sheet.get_shader_parameter("shadow_on") != null else 0.0
	shadow_sheet.set_shader_parameter("shadow_on", move_toward(now, 1.0 if night else 0.0, dt * 2.0))
