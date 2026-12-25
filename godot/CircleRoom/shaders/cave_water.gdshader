// The water under the boathouse: clear teal with light coming up through it (scripts/wing_seal_slip.gd).
shader_type spatial;
render_mode cull_disabled;
uniform vec3 deep : source_color = vec3(0.02, 0.16, 0.17);
uniform vec3 lit : source_color = vec3(0.16, 0.72, 0.56);
varying vec3 world;
float wave(vec2 p) { return sin(p.x * 3.1 + TIME * 1.1) * sin(p.y * 2.7 - TIME * 0.9) + 0.5 * sin((p.x + p.y) * 6.3 + TIME * 1.8); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz;
	float e = 0.06;
	float dx = (wave(p + vec2(e, 0.0)) - wave(p - vec2(e, 0.0))) / (2.0 * e);
	float dz = (wave(p + vec2(0.0, e)) - wave(p - vec2(0.0, e))) / (2.0 * e);
	vec3 n = normalize(vec3(-dx * 0.035, 1.0, -dz * 0.035));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float well = exp(-length((p - vec2(3.5, 4.6)) * vec2(0.55, 1.0)));
	float web = pow(clamp(1.0 - abs(wave(p * 1.4)) * 0.9, 0.0, 1.0), 5.0);
	ALBEDO = deep;
	EMISSION = lit * (well * 0.28 + web * (0.02 + well * 0.18));
	ROUGHNESS = 0.06;
	ALPHA = 0.82;
}
