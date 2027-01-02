// A wood fire, on a card (the stove window, the halls' hearths). Three sheets of flame one behind another, each torn by air
// that rises faster than it does: fat and white-gold where the gas first burns, orange above, red and ragged at the tips,
// where licks break off and go out; a thread of blue at the root; sparks. Every fire burns in its own time.
// v = 0 is the bottom (the cards are turned over where they are made).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/fx_noise.gdshaderinc"
uniform float u_level = 0.95;
uniform float heat = 2.4;
varying flat float seed;
varying vec3 eye;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(dot(floor(at * 20.0), vec3(0.137, 0.271, 0.391))) * 40.0;
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX;
}
// x: how much burning gas lies here; y: how hot it is
vec2 sheet(vec2 p, float s, float t) {
	float y = p.y;
	float sway = (fx_fbm(vec2(y * 1.3 - t * 1.1, s)) - 0.5) * (0.15 + 1.1 * y);
	float x = p.x + sway;
	// the tongues: where along the log it is burning hard just now
	float tongue = fx_vn(vec2(x * 2.3 + s * 3.0, t * 0.9 + s)) * 0.62 + fx_vn(vec2(x * 4.9 + s, t * 1.7)) * 0.38;
	float tall = u_level * (0.34 + 0.72 * tongue) * (1.0 - 0.55 * x * x);
	float up = y / max(tall, 0.02);
	vec2 q = vec2(x * 2.6 + s, y * 1.7 - t * 2.1);
	float warp = fx_fbm(q + 4.0);
	float tear = fx_fbm(q * vec2(1.5, 1.0) + vec2(warp * 1.3, -t * 0.7));
	float body = 1.0 - up - pow(abs(x), 2.6) * (0.75 + y);
	float d = body * 1.15 + (tear - 0.5) * (0.35 + 1.5 * clamp(up, 0.0, 1.4));
	float gas = smoothstep(0.02, 0.4, d) * smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.8, y) * smoothstep(1.0, 0.82, abs(p.x));
	// dark rifts run up through it where the air gets in, and it is not yet hot just off the wood
	float rift = smoothstep(0.30, 0.68, fx_fbm(vec2(x * 4.2 + s * 2.0 + warp, y * 1.5 - t * 1.6)));
	float h = clamp(d * 0.95, 0.0, 1.0) * mix(0.42, 1.0, rift) * smoothstep(-0.08, 0.20, y);
	return vec2(gas * mix(0.55, 1.0, rift), h);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, UV.y);
	vec2 lean = eye.xy / max(abs(eye.z), 0.3) * vec2(0.10, 0.03);      // the sheets slide past one another as you move
	vec3 c = vec3(0.0);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i) - 1.0;
		vec2 f = sheet(vec2(p.x + lean.x * fi, p.y) * vec2(1.0 + 0.06 * fi, 1.0), seed + fi * 7.3, TIME * (1.0 + 0.07 * fi) + seed);
		float h = f.y;
		// what soot glows like as it cools: pale gold, orange, a red you only see against the dark
		vec3 glow = mix(vec3(0.42, 0.035, 0.002), vec3(1.0, 0.27, 0.028), smoothstep(0.05, 0.4, h));
		glow = mix(glow, vec3(1.25, 0.62, 0.17), smoothstep(0.4, 0.75, h));
		glow = mix(glow, vec3(1.45, 1.05, 0.52), smoothstep(0.75, 1.0, h));
		c += glow * f.x * (0.12 + 0.88 * h * h) * 0.34;
		a += f.x * 0.45;
	}
	float root = smoothstep(0.20, 0.03, p.y) * smoothstep(0.0, 0.06, p.y) * smoothstep(0.9, 0.3, abs(p.x));
	c += vec3(0.01, 0.03, 0.10) * root * (0.4 + 0.6 * fx_vn(vec2(p.x * 6.0 + seed, TIME * 2.0))) * u_level;
	// sparks: a crackle throws one up now and then, it swings in the draught and dies
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		float clock = TIME * (0.34 + 0.11 * fx_h(vec2(fk, 3.0))) + fk * 0.37 + seed;
		float n = floor(clock), life = fract(clock);
		if (fx_h(vec2(n, fk + 11.0)) > 0.45) continue;
		float sx = (fx_h(vec2(n, fk)) - 0.5) * 0.9 + sin(life * 9.0 + fk * 2.0) * 0.07 * life;
		vec2 d = (p - vec2(sx, 0.12 + life * 0.85)) * vec2(1.0, 1.1);
		c += vec3(1.6, 0.6, 0.14) * smoothstep(0.016, 0.003, length(d)) * (1.0 - life) * 2.2 * u_level;
	}
	a = clamp(a + max(c.r, c.b) * 0.3, 0.0, 1.0);
	ALBEDO = c * heat;
	ALPHA = a;
}
