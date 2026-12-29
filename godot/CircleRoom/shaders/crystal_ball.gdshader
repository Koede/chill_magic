shader_type spatial;
// the crystal ball in the Charms classroom (wing_charms.gd): mist turning in the glass; `cloud` fills it, `shown` draws the
// teacup it shows you, always facing you
render_mode specular_schlick_ggx;
uniform float cloud = 0.0;
uniform float shown = 0.0;
float n3(vec3 p) {
	return sin(p.x * 3.1 + sin(p.y * 2.3 + p.z)) * sin(p.y * 2.7 + sin(p.z * 1.9)) * sin(p.z * 3.3 + sin(p.x * 2.1));
}
void fragment() {
	vec2 q = NORMAL.xy;
	vec3 p = vec3(q * 0.9, TIME * 0.12);
	float m = 0.5 + 0.5 * n3(p + n3(p * 1.4 + 4.0) * 0.7);
	float m2 = 0.5 + 0.5 * n3(p * 1.6 + vec3(0.0, TIME * 0.1, 7.0) + m);
	vec3 deep = vec3(0.035, 0.05, 0.16);
	vec3 mist = mix(vec3(0.16, 0.24, 0.56), vec3(0.62, 0.55, 0.86), m2);
	vec3 col = mix(deep, mist, smoothstep(0.25, 0.95, m) * (0.55 + 0.45 * cloud) + cloud * 0.4);
	vec2 s = q * vec2(1.0, 1.0) / 0.5;
	float cup = step(abs(s.x), mix(0.34, 0.62, smoothstep(-0.55, 0.25, s.y))) * step(-0.5, s.y) * step(s.y, 0.28);
	float handle = smoothstep(0.09, 0.05, abs(length(vec2((s.x - 0.62) * 1.0, s.y + 0.02)) - 0.24)) * step(0.5, s.x);
	float saucer = smoothstep(0.05, 0.0, abs(s.y + 0.6)) * step(abs(s.x), 0.8);
	float steam = smoothstep(0.09, 0.0, abs(s.x - 0.12 * sin(s.y * 6.0 - TIME * 2.0))) * step(0.36, s.y) * smoothstep(1.2, 0.4, s.y);
	col = mix(col, vec3(1.0, 0.86, 0.6), clamp(max(max(cup, handle), saucer) + steam * 0.5, 0.0, 1.0) * shown);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = col * 0.25;
	EMISSION = col * (0.75 + 0.7 * shown) + vec3(0.45, 0.6, 1.0) * rim * 0.7;
	ROUGHNESS = 0.03;
	SPECULAR = 0.9;
}
