// What every open water in the game shares: a sea of fourteen wave trains from a 70 m swell to half-metre chop, each a
// little warped by the ones before it so nothing repeats, and the optics of a rough water surface. Waves too small for the
// pixel they fall in are not drawn (they would crawl); what they would have done to the light is handed back as `var`, the
// spread of slopes, and the glitter and the mirror of the sky are softened by it instead.
float wc_h21(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(65536));
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n >> 8u) / 16777216.0;
}
float wc_vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(wc_h21(i), wc_h21(i + vec2(1, 0)), f.x), mix(wc_h21(i + vec2(0, 1)), wc_h21(i + vec2(1, 1)), f.x), f.y);
}
float wc_fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	mat2 m = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) { s += a * wc_vn(p); p = m * p * 2.07 + 11.3; a *= 0.5; }
	return s;
}
// wind 0 (a still morning) to 1 (a storm); px is how many metres of water one pixel covers
void wc_sea(vec2 p, float t, float wind, float heading, float px, out vec2 slope, out float crest, out float var, out float height) {
	slope = vec2(0.0);
	crest = 0.0;
	height = 0.0;
	var = 0.0006 + 0.0025 * wind;              // the ripples finer than any of these
	float L = mix(38.0, 74.0, wind);
	// long crests wander and break off: without this the trains cross in a ruled lattice seen from high up
	vec2 q = p + 16.0 * (vec2(wc_vn(p * 0.017), wc_vn(p * 0.017 + 31.0)) - 0.5) + 2.6 * (vec2(wc_vn(p * 0.11 + 5.0), wc_vn(p * 0.11 + 47.0)) - 0.5) * clamp(2.0 - px, 0.0, 1.0);
	float gusts = 0.65 + 0.7 * wc_vn(p * 0.013 + t * 0.02);      // the wind comes in patches: cat's-paws on the water
	for (int i = 0; i < 19; i++) {
		if (L < px * 2.0 && i > 12) break;      // the last five are ripples a hand across: only what is at your feet has them
		float fi = float(i);
		float k = 6.2831853 / L;
		float spread = mix(0.4, 1.9, min(fi / 11.0, 1.0));
		float a = heading + (wc_h21(vec2(fi * 3.0 + 1.0, 7.0)) - 0.5) * 2.0 * spread;
		vec2 d = vec2(cos(a), sin(a));
		float steep = mix(0.030, 0.085, wind) * (1.0 + 0.25 * sin(fi * 1.7)) * (fi > 4.0 ? gusts : 1.0);
		steep *= 0.3 + 1.4 * wc_vn(q * (0.42 / L) + vec2(fi * 13.7, fi * 5.3));      // each train comes in groups of its own
		steep *= mix(1.0, 0.7, clamp((fi - 7.0) / 6.0, 0.0, 1.0) * wind);
		float ph = dot(d, q) * k - sqrt(9.81 * k) * t + wc_h21(vec2(fi, 19.0)) * 6.2831853;
		float sharp = mix(0.6, 1.3, wind);      // crests narrow, troughs wide
		float w = exp(sharp * (sin(ph) - 1.0));
		float dw = w * cos(ph) * sharp;
		float keep = clamp(1.6 - 3.2 * px / L, 0.0, 1.0);
		slope += d * dw * steep * 1.5 * keep;
		var += steep * steep * 0.4 * (1.0 - keep * keep);
		height += (w - 0.45) * steep * 1.5 / k * keep;
		crest += (w - 0.5) * keep * steep * (fi < 6.0 ? 1.15 : 0.12);
		q -= d * dw * steep * 1.3 / k;
		L *= 0.7;
	}
}
// how much of the sky a rough sea gives back, seen at this angle (Bruneton's fit)
float wc_fresnel(float cos_v, float var) {
	float s = sqrt(var);
	return 0.02 + 0.98 * pow(1.0 - clamp(cos_v, 0.0, 1.0), 5.0 * exp(-2.69 * s)) / (1.0 + 22.7 * pow(s, 1.5));
}
// the glitter of a small bright light: the share of the surface's little slopes that happen to throw it at you
float wc_glitter(vec3 v, vec3 l, vec2 slope, float var) {
	vec3 h = normalize(v + l);
	if (h.y < 0.05 || l.y < -0.05) return 0.0;
	vec2 d = -h.xz / h.y + slope;
	float p = exp(-dot(d, d) / (2.0 * var)) / (6.2831853 * var);
	float f = 0.02 + 0.98 * pow(1.0 - max(dot(v, h), 0.0), 5.0);
	return f * p / (4.0 * max(v.y, 0.06) * h.y * h.y * h.y * h.y);
}
// foam as it really lies: a lace of bubbles with holes that grow as it ages
float wc_lace(vec2 p, float t, float much) {
	vec2 q = p + 0.5 * vec2(wc_vn(p * 0.9 + t * 0.1), wc_vn(p * 0.9 - t * 0.1 + 7.0));
	float a = abs(wc_vn(q * 1.7) - 0.5) * 2.0;
	float b = abs(wc_vn(q * 4.1 + 3.0) - 0.5) * 2.0;
	float c = wc_vn(q * 11.0 + 5.0);
	float lace = (1.0 - a) * 0.55 + (1.0 - b) * 0.35 + c * 0.25;
	return smoothstep(1.05 - much, 1.3 - 0.75 * much, lace);
}
// light bent through the surface and gathered in bright nets on whatever lies under it
float wc_caustic(vec2 p, float t) {
	vec2 i = p;
	float c = 1.0;
	for (int n = 0; n < 4; n++) {
		float s = t * (1.0 - 3.5 / float(n + 1));
		i = p + vec2(cos(s - i.x) + sin(s + i.y), sin(s - i.y) + cos(s + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + s) / 0.005), p.y / (cos(i.y + s) / 0.005)));
	}
	c = 1.17 - pow(c / 4.0, 1.4);
	return clamp(pow(abs(c), 8.0), 0.0, 1.5);
}
// the rings of falling rain on standing water: the slope they add, for rain 0 to 1
vec2 wc_rings(vec2 p, float t, float rain) {
	vec2 g = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float cell_m = layer == 0 ? 0.34 : 0.21;
		vec2 o0 = float(layer) * vec2(3.7, 1.9);
		vec2 cell = floor((p + o0) / cell_m);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 c = cell + vec2(float(x), float(y));
				float seed = wc_h21(c + float(layer) * 91.0);
				float clock = t * (1.1 + 0.5 * seed) + seed * 9.0;
				float turn = floor(clock);                // each time it falls somewhere else in its cell
				float life = fract(clock);
				if (wc_h21(c + turn * 7.0 + 3.0) > rain) continue;
				vec2 o = (c + vec2(wc_h21(c + turn + 3.1), wc_h21(c - turn + 7.7))) * cell_m - o0;
				vec2 d = p - o;
				float r = length(d);
				float front = life * cell_m * 0.95;
				float x_ = (r - front) * 130.0;
				float wave = sin(x_) * exp(-x_ * x_ * 0.05) * (1.0 - life) * (1.0 - life);
				g += (r > 0.0001 ? d / r : vec2(0.0)) * wave * 0.42;
			}
		}
	}
	return g;
}
// the small stir of sheltered water: seven little trains of ripples going every way
vec2 wc_still(vec2 p, float t, float stir) {
	vec2 g = vec2(0.0);
	p += 0.25 * vec2(wc_vn(p * 1.3 + t * 0.05), wc_vn(p * 1.3 - t * 0.05 + 9.0));
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float a = fi * 2.39996 + 0.7;
		vec2 d = vec2(cos(a), sin(a));
		float k = 3.2 * pow(1.45, fi);
		g += d * cos(dot(d, p) * k - sqrt(9.81 * k) * 0.45 * t + fi * 1.7) * 0.03 / (1.0 + fi * 0.3);
	}
	return g * stir;
}
