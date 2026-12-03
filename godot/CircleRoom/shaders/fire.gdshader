// The flames behind the stove window, from web/bedroom/playable.html (FIRE_FS): tongues that taper and lean,
// red at the edges and pale at the heart.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float u_level = 0.95;
uniform float heat = 2.4;
float ss(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
// whole-number arithmetic, so two cells that share a corner always agree about it: a fraction-and-sine hash does not
// on every graphics card, and the flames break into blocks
float h21(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(32768));
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n >> 8u) / 16777216.0;
}
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return 0.55 * vn(p) + 0.3 * vn(p * 2.1 + 3.0) + 0.15 * vn(p * 4.3 + 9.0); }
void fragment() {
	vec2 uv = UV;      // the model keeps the web room's own: v = 0 at the bottom
	float x = (uv.x - 0.5) * 2.0;
	float n = fbm(vec2(uv.x * 3.5, uv.y * 2.6 - TIME * 1.7)); float n2 = fbm(vec2(uv.x * 7.0 + 3.0, uv.y * 5.0 - TIME * 2.9));
	float h = u_level * (0.62 + 0.5 * n); float w = 1.0 - uv.y / max(h, 0.001);
	float body = ss(0.0, 0.55, w) * ss(1.0, 0.15, abs(x + (n2 - 0.5) * 0.7 * uv.y) / (0.8 * max(w, 0.0) + 0.06)) * step(uv.y, h);
	float core = body * (0.55 + 0.9 * n2);
	vec3 c = mix(vec3(0.85, 0.12, 0.01), vec3(1.0, 0.5, 0.08), ss(0.1, 0.6, core)); c = mix(c, vec3(1.0, 0.88, 0.5), ss(0.65, 1.15, core));
	ALBEDO = pow(c, vec3(2.2)) * body * heat;
	ALPHA = body;
}
