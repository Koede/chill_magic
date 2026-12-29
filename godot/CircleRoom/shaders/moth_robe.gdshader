shader_type spatial;
// the divination robe in the Charms classroom (wing_charms.gd): more holes than cloth, and through the holes the night
render_mode cull_disabled;
uniform vec3 dye : source_color = vec3(0.2, 0.12, 0.34);
varying vec3 op;
void vertex() { op = VERTEX; }
float h31(vec3 p) { p = fract(p * vec3(127.1, 311.7, 74.7)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }
void fragment() {
	vec3 q = op * 13.0 + 1.3 * sin(op.zxy * 9.0 + 2.0) + 0.5 * sin(op.yzx * 37.0);
	float n = sin(q.x) * sin(q.y * 0.9 + 1.0) * sin(q.z * 1.1 + 2.0) + 0.16 * sin(op.y * 90.0 + op.x * 70.0) * sin(op.z * 80.0);
	float worn = mix(0.52, 0.3, smoothstep(1.3, 0.2, op.y));      // most eaten towards the hem
	float hole = smoothstep(worn, worn + 0.03, abs(n));
	float edge = smoothstep(worn - 0.12, worn, abs(n)) * (1.0 - hole);
	float id = fract(floor(q.x * 0.5) * 0.37 + floor(q.y * 0.5) * 0.61);
	vec3 s = op * 46.0;
	vec3 sc = floor(s);
	float star = smoothstep(0.34, 0.0, length(fract(s) - 0.5)) * step(0.8, h31(sc)) * (0.6 + 0.4 * sin(TIME * (1.0 + 3.0 * h31(sc + 4.0)) + h31(sc + 9.0) * 30.0));
	float weave = 0.93 + 0.07 * sin(op.y * 900.0) * sin((op.x + op.z) * 900.0);
	ALBEDO = mix(dye * weave, vec3(0.01, 0.012, 0.03), hole) * (1.0 - 0.45 * edge);
	EMISSION = hole * (vec3(0.015, 0.025, 0.075) + star * mix(vec3(1.0, 0.82, 0.5), vec3(0.75, 0.85, 1.0), id) * 3.0);
	ROUGHNESS = 0.95;
}
