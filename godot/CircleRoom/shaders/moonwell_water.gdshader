// The Moonwell's still pool: deep dark water that is mostly reflection. Two slow sets of ripples (summed analytic
// waves, so the normal is exact, not a painted map) break up the sky and the dome in it; rain adds rings that spread
// from random points. Fresnel and the sky's own radiance do the rest (no screen tricks).
shader_type spatial;
render_mode cull_back;
uniform vec3 deep : source_color = vec3(0.012, 0.02, 0.035);
uniform float rain = 0.0;        // 0 still, 1 a storm of rings
uniform float stir = 0.35;
varying vec3 wpos;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// slope of a sum of gentle waves at p
vec2 waves(vec2 p, float t) {
	vec2 g = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		float ang = fi * 2.39 + 0.7;
		vec2 d = vec2(cos(ang), sin(ang));
		float k = 3.0 + fi * 2.3;
		float a = 0.006 / (1.0 + fi * 0.6);
		g += d * k * a * cos(dot(d, p) * k + t * (0.6 + fi * 0.21));
	}
	return g * stir;
}
// slope of expanding rings from raindrops in cells of 0.35 m
vec2 rings(vec2 p, float t) {
	vec2 g = vec2(0.0);
	vec2 cell = floor(p / 0.35);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float seed = h21(c);
			float life = fract(t * 0.9 + seed);
			vec2 o = (c + vec2(h21(c + 3.1), h21(c + 7.7))) * 0.35;
			vec2 d = p - o;
			float r = length(d);
			float front = life * 0.3;
			float w = exp(-pow((r - front) * 40.0, 2.0)) * (1.0 - life);
			g += (r > 0.0001 ? d / r : vec2(0.0)) * w * 0.6 * step(seed, rain);
		}
	}
	return g;
}
void fragment() {
	vec2 g = waves(wpos.xz, TIME) + rings(wpos.xz, TIME) * rain;
	vec3 nw = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = deep;
	ROUGHNESS = 0.03;
	METALLIC = 0.0;
	SPECULAR = 0.65;
}
