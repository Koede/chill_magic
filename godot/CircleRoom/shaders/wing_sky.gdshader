// The courtyards' sky, as web/courtyards/court-kit.js paints it: sun, moon, stars and drifting cloud.
shader_type sky;
uniform vec3 uTop; uniform vec3 uHor; uniform vec3 uGnd; uniform vec3 uSunDir; uniform vec3 uSunCol;
uniform vec3 uMoonDir; uniform vec3 uCloudLit; uniform vec3 uCloudDark;
uniform vec3 uEnvTop = vec3(0.4); uniform vec3 uEnvHor = vec3(0.5); uniform vec3 uEnvGnd = vec3(0.1);
uniform float uLand = 0.0;      // 1: the sea and wooded headlands below, for rooms with none of their own
uniform float uStars; uniform float uCloud; uniform float uMoon; uniform float uFlash; uniform float uMist;
// A hash of the whole-numbered lattice point. The web page's fract() hash came out differently for one point in the two
// cells that share it (the compiler folds i + 1 into the product), so the clouds broke into tiles.
float h21(vec2 p) {
	ivec2 q = ivec2(floor(p + 0.5));
	uint n = uint(q.x) * 1597334677u ^ uint(q.y) * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float(n ^ (n >> 16u)) / 4294967295.0;
}
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * vn(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 17.1; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 col = mix(uHor, uTop, pow(clamp(h, 0.0, 1.0), 0.45));
	col = mix(col, uGnd, smoothstep(0.0, 0.35, -h));
	float s = max(dot(d, uSunDir), 0.0);
	col += uSunCol * (pow(s, 900.0) * 6.0 + pow(s, 16.0) * 0.30 + pow(s, 3.0) * 0.10);
	float m = dot(d, uMoonDir);
	col += vec3(0.80, 0.88, 1.0) * uMoon * (smoothstep(0.99935, 0.99965, m) * 1.6 + pow(max(m, 0.0), 50.0) * 0.10 + pow(max(m, 0.0), 6.0) * 0.02);
	if (h > 0.0) {
		vec2 sp = vec2(atan(d.x, d.z), asin(clamp(d.y, -1.0, 1.0))) * 150.0;
		vec2 cell = floor(sp); float r = h21(cell);
		vec2 f = fract(sp) - 0.5; float star = step(0.985, r) * (1.0 - smoothstep(0.0, 0.22, length(f))) * (0.5 + 0.5 * h21(cell + 7.0));
		col += vec3(0.9, 0.93, 1.0) * star * uStars * (1.0 - uCloud * 0.8) * smoothstep(0.02, 0.2, h);
		vec2 uv = d.xz / (h + 0.14) * 0.9 + vec2(TIME * 0.010, TIME * 0.004);
		float n = fbm(uv * 1.25), n2 = fbm(uv * 2.1 + 9.3 + TIME * 0.01);
		float c = smoothstep(0.64 - 0.38 * uCloud, 0.94 - 0.34 * uCloud, n);
		float shade = clamp(n2 * 1.35 + uCloud * 0.35 - 0.15, 0.0, 1.0);
		vec3 cc = mix(uCloudLit, uCloudDark, shade);
		cc += uSunCol * pow(s, 5.0) * 0.6 * (1.0 - shade);
		col = mix(col, cc, c * smoothstep(0.0, 0.14, h) * (1.0 - uMist * 0.3));
		col += vec3(0.65, 0.72, 1.0) * uFlash * (0.35 + c * 1.4);
	}
	col = mix(col, uHor * 0.95 + vec3(0.04), uMist * (1.0 - smoothstep(0.0, 0.55, h)) * 0.85);
	if (uLand > 0.5) {
		float az = atan(d.x, d.z);
		vec3 haze = uHor * 0.92;
		// the sea, paler toward the horizon
		if (h < 0.0) {
			float k = clamp(-h * 4.0, 0.0, 1.0);
			float wave = vn(vec2(az * 70.0, 3.0 / (-h + 0.04) + TIME * 0.35));
			col = mix(haze, uGnd * vec3(0.7, 0.95, 1.15), pow(k, 0.5)) * (0.94 + 0.1 * wave);
		}
		// three ranges of headland, each nearer, darker and lower, with firs along the nearest two
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			vec2 at = vec2(sin(az), cos(az));
			float ridge = 0.075 - 0.05 * fi + 0.13 * (fbm(at * (2.0 + fi * 1.4) + 11.0 * fi) - 0.5);
			float firs = i == 0 ? 0.0 : (0.012 + 0.012 * fi) * pow(abs(fract(az * (26.0 + 9.0 * fi)) - 0.5) * 2.0, 1.5) * (0.5 + 0.8 * vn(vec2(az * 40.0, fi)));
			float edge = ridge + firs;
			vec3 wood = mix(haze, uGnd * vec3(0.55, 0.8, 0.6), 0.35 + 0.3 * fi);
			col = mix(col, wood + uFlash * 0.05, smoothstep(edge + 0.002, edge - 0.002, h));
		}
	}
	if (AT_CUBEMAP_PASS && uLand > 0.5) {      // brass and glass go on reflecting the room's own warm surroundings
		col = h > 0.0 ? mix(uEnvHor, uEnvTop, sqrt(h)) : mix(uEnvHor, uEnvGnd, sqrt(-h));
	}
	COLOR = col;
}
