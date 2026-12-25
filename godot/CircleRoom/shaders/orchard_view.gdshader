// The Orchard Court seen from the Hour Bay, at a given hour: sky with the sun or moon where it would be, the orchard
// round the court and the long white table below, by where you look (scripts/wing_hour_bay.gd).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float hour = 12.0;
uniform float rain = 0.0;
uniform float table = 1.0;    // the Orchard Court's long table (the Vine House looks at open grass)
uniform float bars = 1.0;     // painted-on glazing bars
varying vec3 world;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
// round crowns shoulder to shoulder: how far inside a tree's head this view is (negative outside), and which tree
vec2 crowns(float az, float y) {
	float best = -1.0, which = 0.0;
	for (int k = -2; k <= 2; k++) {
		float i = floor(az * 8.0) + float(k);
		float h = h21(vec2(i, 7.0));
		vec2 c = vec2((i + 0.2 + 0.6 * h) / 8.0, 0.03 + 0.07 * h21(vec2(i, 2.0)));
		float r = 0.09 + 0.07 * h21(vec2(i, 5.0));
		float in_ = 1.0 - length(vec2(az, y) - c) / r + (vnoise(vec2(az, y) * 55.0) - 0.5) * 0.22;
		if (in_ > best) { best = in_; which = h; }
	}
	return vec2(best, which);
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(world - CAMERA_POSITION_WORLD);
	float az = atan(d.x, d.z), y = d.y;
	float day = smoothstep(4.5, 8.0, hour) * (1.0 - smoothstep(18.0, 21.0, hour));
	float warm = max(exp(-pow(hour - 6.3, 2.0) * 0.8), exp(-pow(hour - 18.3, 2.0) * 0.8));
	vec3 zen = mix(vec3(0.05, 0.07, 0.2), vec3(0.3, 0.46, 0.78), day);
	vec3 hor = mix(vec3(0.16, 0.17, 0.36), vec3(0.74, 0.85, 0.90), day);
	hor = mix(hor, vec3(1.0, 0.48, 0.20), warm);
	zen = mix(zen, vec3(0.38, 0.26, 0.52), warm * 0.6);
	hor = mix(hor, vec3(0.45, 0.5, 0.56) * (0.25 + 0.75 * day), rain);
	zen = mix(zen, hor * 0.7, rain);
	vec3 c = mix(hor, zen, pow(clamp(y * 1.5, 0.0, 1.0), 0.6));
	// sun by day, moon by night, crossing from one side to the other
	float t = mod(hour - 6.0, 12.0) / 12.0;
	vec2 sun = vec2(mix(-2.4, 2.4, t), 0.08 + 0.55 * sin(t * PI));
	float r = length(vec2(az, y) - sun);
	c += (day > 0.2 || warm > 0.3 ? vec3(1.0, 0.86, 0.6) : vec3(0.75, 0.8, 1.0)) * (smoothstep(0.06, 0.05, r) + exp(-r * 6.0) * 0.3) * (1.0 - rain);
	c += vec3(0.9) * step(0.985, vnoise(vec2(az * 90.0, y * 90.0))) * (1.0 - day) * (1.0 - warm) * (1.0 - rain) * step(0.15, y);
	// the orchard wall of trees
	float light = 0.34 + 1.1 * day;
	vec2 tree = crowns(az, y);
	if (tree.x > 0.0 || y < 0.02) {
		float lit = clamp(0.5 + (y - 0.05) * 3.5 + (vnoise(vec2(az, y) * 26.0) - 0.5) * 0.7, 0.0, 1.0);
		c = mix(vec3(0.035, 0.09, 0.06), mix(vec3(0.17, 0.30, 0.10), vec3(0.28, 0.33, 0.09), tree.y), lit) * (0.25 + light);
		c = mix(c, c * vec3(1.5, 0.9, 0.6), warm);
		vec2 cell = vec2(az, y) * 30.0;
		float lamp = smoothstep(0.22, 0.08, length(fract(cell) - 0.5)) * step(0.88, h21(floor(cell)));
		c += vec3(1.0, 0.62, 0.22) * lamp * (1.0 - day) * step(17.0, hour) * 2.0;
	}
	if (y < -0.08) {      // the court's grass, and the long table running away across it
		vec2 g = vec2(d.x, d.z) / max(0.05, -y);
		c = mix(vec3(0.10, 0.19, 0.07), vec3(0.17, 0.28, 0.09), vnoise(g * 2.0) * 0.7 + vnoise(g * 11.0) * 0.3) * light;
		float across = abs(g.y - 2.6), along = abs(g.x);
		if (table > 0.5 && along < 3.0 && across < 0.42) {
			c = vec3(0.92, 0.9, 0.84) * light;
			float place = step(0.86, vnoise(vec2(g.x * 6.0, g.y * 9.0)));
			c = mix(c, vec3(0.6, 0.2, 0.14) * light, place);
			float candle = step(abs(fract(g.x * 1.4) - 0.5), 0.05) * step(abs(g.y - 2.6), 0.05);
			c += vec3(1.0, 0.7, 0.3) * candle * (1.0 - day) * step(17.0, hour) * 2.5;
		} else if (table > 0.5 && along < 3.0 && across < 0.72 && abs(fract(g.x * 1.6) - 0.5) < 0.22) {
			c = vec3(0.28, 0.18, 0.11) * light;
		}
	}
	c += vec3(0.6, 0.66, 0.72) * rain * 0.3 * step(0.92, vnoise(vec2((az + y * 0.2) * 260.0, y * 12.0 + TIME * 8.0)));
	c = mix(c, c * vec3(0.75, 0.9, 1.5), (1.0 - day) * (1.0 - warm));      // moonlight, not black
	c += vec3(0.008, 0.018, 0.045) * (1.0 - day);
	// the glazing: fine iron bars
	float bar = step(0.94, fract(world.y * 1.55 + 0.1)) * bars;
	c = mix(c, vec3(0.05, 0.07, 0.06), bar);
	ALBEDO = c;
}
