// The sea, sky and lighthouse past the castle halls' windows and doors, by where you look (so it moves as you do), painted
// flat and soft like the rooms. With `glass` it is a window pane: the same view, bent by rain running down the glass.
// With `court` it is the Tree Court north of the Dining Hall: the cloister across it, the old maple and the fountain.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 zen : source_color = vec3(0.07, 0.09, 0.17);
uniform vec3 hor : source_color = vec3(0.20, 0.24, 0.34);
uniform vec3 sea : source_color = vec3(0.06, 0.09, 0.14);
uniform vec3 shine : source_color = vec3(0.5, 0.55, 0.7);
uniform float moon = 1.0;
uniform float sun = 0.0;
uniform float lamp = 1.0;
uniform float cloud = 0.7;
uniform float rain = 0.6;
uniform float glass = 0.0;
uniform float bright = 1.0;
uniform float court = 0.0;
// the season (scripts/weather_room.gd): 0 spring, 1 summer, 2 autumn, 3 winter; snow lying (0 to 1) and snow falling
uniform float season = 2.0;
uniform float snow = 0.0;
uniform float flakes = 0.0;
varying vec3 world;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
vec3 across(vec3 d) {
	float az = atan(d.x, -d.z), y = d.y;
	float day = clamp(dot(hor, vec3(0.3, 0.55, 0.15)) * 1.4, 0.07, 1.0);
	vec3 c = mix(hor, zen, pow(clamp(y * 1.4, 0.0, 1.0), 0.55));
	float cl = fbm(vec2(az * 3.0 + TIME * 0.004, y * 7.0));
	c = mix(c, c * 0.62 + hor * 0.14, cloud * smoothstep(0.35, 0.75, cl));
	vec2 md = vec2(az + 0.2, y - 0.42);
	c += shine * moon * (smoothstep(0.034, 0.030, length(md)) * 0.9 + exp(-length(md) * 9.0) * 0.18) * (1.0 - cloud * 0.5 * cl);
	// the far range: slate roofs and a corner turret over a stone arcade, a lamp lit in some of its bays
	float roof = 0.175 + 0.11 * smoothstep(0.075, 0.062, abs(az + 0.62)) + max(0.0, 0.09 - abs(az + 0.62) * 1.5);
	if (y < roof) {
		c = vec3(0.075, 0.092, 0.125) * (0.35 + day) * (0.9 + 0.2 * step(0.5, fract(y * 70.0)));
		c = mix(c, vec3(0.62, 0.66, 0.74) * (0.25 + day), snow * smoothstep(roof - 0.05, roof - 0.01, y) * (0.7 + 0.3 * vnoise(vec2(az * 90.0, y * 40.0))));
	}
	if (y < 0.105) {
		vec3 stone = vec3(0.30, 0.255, 0.20) * (0.16 + day * 0.85) * (0.92 + 0.16 * vnoise(vec2(az * 40.0, y * 80.0)));
		c = stone;
		float bay = az / 0.19;
		float u = fract(bay) - 0.5;
		float seed = h21(vec2(floor(bay), 3.0));
		float arch = 0.015 + sqrt(max(0.0, 0.115 - u * u)) * 0.17;
		float open = step(abs(u), 0.34) * step(y, arch) * step(-0.095, y);
		vec3 dark = stone * 0.30;
		dark += vec3(1.0, 0.55, 0.2) * lamp * step(0.55, seed) * exp(-length(vec2(u * 0.19, (y + 0.025) * 1.3)) * 34.0) * 0.8;
		c = mix(c, dark, open);
		c = mix(c, stone * 1.18, step(abs(u), 0.40) * step(arch, y) * step(y, arch + 0.01));
		float pane = step(abs(u - 0.02), 0.09) * step(0.07, y) * step(y, 0.09);
		c = mix(c, mix(dark, vec3(0.9, 0.58, 0.26), lamp * step(0.7, h21(vec2(floor(bay), 9.0)))), pane);
		c = mix(c, stone * 1.2, step(abs(y - 0.103), 0.0025));
	}
	// the lawn, its gravel walk and what the maple has dropped
	if (y < -0.095) {
		vec2 g = vec2(d.x, d.z) / max(0.05, -y) * 1.3;
		vec3 lawn = vec3(0.075, 0.135, 0.050) * (0.2 + day) * (0.8 + 0.45 * fbm(g * 2.0));
		lawn = mix(lawn, vec3(0.22, 0.19, 0.15) * (0.2 + day), smoothstep(0.5, 0.35, abs(g.y + 9.0 + sin(g.x * 0.4))));
		vec3 fallen = mix(vec3(0.45, 0.12, 0.02), vec3(0.65, 0.36, 0.04), h21(floor(g * 6.0))) * (0.18 + day * 0.8);
		float under = exp(-length(vec2((az - 0.1) * 2.2, (y + 0.17) * 6.0)));
		lawn = mix(lawn, vec3(0.10, 0.17, 0.05) * (0.2 + day) * (0.8 + 0.45 * fbm(g * 2.0)), step(season, 1.5));      // spring and summer grass
		float leaves_down = season > 1.5 && season < 2.5 ? 1.0 : (season > 2.5 ? 0.35 : 0.0);
		c = mix(lawn, fallen, step(0.93 - 0.5 * under, vnoise(g * 6.0)) * leaves_down);
		vec3 white = vec3(0.66, 0.70, 0.78) * (0.22 + day * 0.95);
		c = mix(c, white, smoothstep(0.15, 0.45, snow + (fbm(g * 1.5) - 0.5) * 0.6) * step(0.01, snow));
	}
	// the fountain
	vec2 f = vec2(az + 0.30, y);
	vec3 wet = vec3(0.26, 0.26, 0.25) * (0.2 + day);
	c = mix(c, wet, smoothstep(1.06, 0.98, length((f - vec2(0.0, -0.135)) / vec2(0.105, 0.030))));
	c = mix(c, wet * 0.45 + hor * 0.35, smoothstep(1.06, 0.96, length((f - vec2(0.0, -0.124)) / vec2(0.088, 0.017))));
	c = mix(c, wet * 1.1, step(abs(f.x), 0.011) * step(-0.125, f.y) * step(f.y, -0.045));
	c = mix(c, wet * 1.25, smoothstep(1.08, 0.95, length((f - vec2(0.0, -0.045)) / vec2(0.04, 0.011))));
	float jet = exp(-abs(abs(f.x) - 0.022 * sqrt(max(0.0, -f.y - 0.03) * 20.0)) * 420.0) * step(-0.11, f.y) * step(f.y, -0.03);
	c += hor * jet * (0.35 + 0.25 * vnoise(vec2(f.x * 300.0, f.y * 90.0 + TIME * 5.0)));
	// the old maple in its autumn colours
	float lean = az - 0.12 + y * 0.12;
	float trunk = step(abs(lean + 0.01 * sin(y * 30.0)), 0.017 + max(0.0, -0.13 - y) * 0.35) * step(-0.185, y) * step(y, 0.12);
	trunk = max(trunk, step(abs(lean - (y - 0.0) * 0.9), 0.006) * step(0.0, y) * step(y, 0.13));
	trunk = max(trunk, step(abs(lean + (y + 0.02) * 0.8), 0.006) * step(-0.02, y) * step(y, 0.12));
	c = mix(c, vec3(0.075, 0.045, 0.028) * (0.35 + day), trunk);
	float crown = 9.0;
	vec3 clumps[7] = vec3[](vec3(0.12, 0.23, 0.13), vec3(-0.03, 0.17, 0.095), vec3(0.27, 0.17, 0.105), vec3(0.10, 0.34, 0.085), vec3(-0.08, 0.27, 0.075), vec3(0.28, 0.28, 0.08), vec3(0.13, 0.12, 0.08));
	for (int i = 0; i < 7; i++) {
		crown = min(crown, length(vec2(az - clumps[i].x, (y - clumps[i].y) * 1.15)) - clumps[i].z);
	}
	float sway = sin(TIME * (0.5 + 1.5 * rain) + y * 20.0) * 0.004 * (0.3 + rain);
	vec2 q = vec2(az + sway, y) * 34.0;
	float leaves = vnoise(q) * 0.6 + vnoise(q * 2.6) * 0.4;
	float cover = smoothstep(0.012, -0.008, crown + (leaves - 0.5) * 0.085);
	vec3 leaf = mix(vec3(0.28, 0.035, 0.015), vec3(0.58, 0.16, 0.012), smoothstep(0.32, 0.62, fbm(q * 0.33)));
	leaf = mix(leaf, vec3(0.76, 0.40, 0.025), smoothstep(0.58, 0.78, fbm(q * 0.27 + 5.0)));
	if (season < 0.5) {          // spring: new leaves, pale green, and blossom
		leaf = mix(vec3(0.20, 0.36, 0.08), vec3(0.42, 0.58, 0.16), smoothstep(0.32, 0.62, fbm(q * 0.33)));
		leaf = mix(leaf, vec3(0.92, 0.78, 0.80), step(0.86, vnoise(q * 3.1)));
		cover *= 0.85;
	} else if (season < 1.5) {   // summer: the whole crown, dark and full
		leaf = mix(vec3(0.07, 0.20, 0.04), vec3(0.18, 0.36, 0.07), smoothstep(0.32, 0.62, fbm(q * 0.33)));
	}
	leaf *= (0.17 + day * 0.85) * (0.65 + 0.7 * leaves) * (0.85 + 1.2 * clamp(y - 0.16, -0.12, 0.2));
	if (season > 2.5) {          // winter: the crown is bare twigs, with snow along the tops of the boughs
		float twig = smoothstep(0.55, 0.62, vnoise(q * 1.7)) * smoothstep(0.66, 0.6, vnoise(q * 1.7 + 0.2));
		twig = max(twig, smoothstep(0.012, 0.0, abs(vnoise(vec2(az * 14.0, y * 9.0)) - 0.5) * 0.08));
		float bare = cover * twig;
		c = mix(c, vec3(0.06, 0.04, 0.03) * (0.35 + day), bare * 0.9);
		float lying = cover * smoothstep(0.5, 0.75, vnoise(q * 0.9 + vec2(0.0, 0.6))) * smoothstep(0.1, 0.5, snow);
		c = mix(c, vec3(0.70, 0.74, 0.82) * (0.22 + day * 0.95), lying * 0.85);
		cover = 0.0;
	}
	c = mix(c, leaf, cover);
	// leaves on their way down
	vec2 fall = vec2(az * 26.0 + sin(TIME * 0.7 + y * 14.0) * 0.5, y * 26.0 + TIME * 0.8);
	vec2 cell = floor(fall);
	float drop = step(0.93, h21(cell)) * smoothstep(0.16, 0.08, length(fract(fall) - 0.5)) * step(abs(az - 0.1), 0.38) * step(-0.1, y) * step(y, 0.12);
	c = mix(c, vec3(0.68, 0.24, 0.02) * (0.2 + day), drop * step(1.5, season) * step(season, 2.5));
	// rain across the court
	vec2 r = vec2((az + y * 0.12) * 150.0, y * 11.0 + TIME * (7.0 + 4.0 * rain));
	float streak = step(0.9 - 0.3 * rain, h21(vec2(floor(r.x), floor(r.y + h21(vec2(floor(r.x), 1.0)))))) * smoothstep(0.35, 0.05, abs(fract(r.x) - 0.5));
	c += hor * streak * 0.28 * rain;
	return c;
}
// snow falling past the window, in three depths
vec3 falling(vec3 c, vec3 d) {
	if (flakes < 0.01) { return c; }
	float az = atan(d.x, -d.z), y = d.y;
	for (int i = 0; i < 3; i++) {
		float sc = 30.0 + float(i) * 28.0;
		vec2 g = vec2(az * sc + sin(TIME * (0.4 + 0.2 * float(i)) + y * 6.0) * 0.8, y * sc + TIME * (1.2 + 0.7 * float(i)));
		float f = step(0.9, h21(floor(g) + float(i) * 13.0)) * smoothstep(0.3, 0.08, length(fract(g) - 0.5));
		c = mix(c, vec3(0.80, 0.83, 0.90) * (0.45 + 0.55 * clamp(dot(hor, vec3(0.3, 0.55, 0.15)) * 1.6, 0.0, 1.0)), f * flakes * (0.9 - 0.2 * float(i)));
	}
	return c;
}
vec3 view(vec3 d) {
	if (court > 0.5) { return falling(across(d), d); }
	float az = atan(d.x, d.z), y = d.y;
	vec3 c = mix(hor, zen, pow(clamp(y * 1.5, 0.0, 1.0), 0.55));
	float cl = fbm(vec2(az * 3.0 + TIME * 0.004, y * 8.0));
	c = mix(c, c * 0.62 + hor * 0.14, cloud * smoothstep(0.35, 0.75, cl) * smoothstep(-0.02, 0.12, y));
	vec2 md = vec2(az - 0.3, (y - 0.30));
	c += shine * moon * (smoothstep(0.036, 0.032, length(md)) * 0.9 + exp(-length(md) * 9.0) * 0.18) * (1.0 - cloud * 0.5 * cl);
	vec2 sd = vec2(az + 0.25, y - 0.10);
	c += shine * sun * (smoothstep(0.05, 0.045, length(sd)) + exp(-length(sd) * 4.0) * 0.45);
	// headlands along the far shore
	float ridge = 0.018 + 0.030 * fbm(vec2(az * 5.0, 3.0)) * smoothstep(0.02, 0.45, abs(az));
	c = mix(c, hor * 0.42 + sea * 0.2, smoothstep(0.004, 0.0, y - ridge));
	c = mix(c, mix(hor, vec3(0.75, 0.78, 0.85), 0.5) * 0.8, snow * 0.6 * smoothstep(0.004, 0.0, y - ridge) * smoothstep(ridge - 0.012, ridge - 0.002, y));
	if (y < 0.0) {
		float k = clamp(-y * 3.2, 0.0, 1.0);
		c = mix(hor * 0.62 + sea * 0.2, sea, pow(k, 0.5));
		float w = vnoise(vec2(az * 60.0, 3.4 / (-y + 0.02) + TIME * 0.6));
		c += shine * 0.06 * smoothstep(0.62, 0.95, w) * (1.0 - k * 0.5);
		float path = exp(-abs(az - (sun > 0.0 ? -0.25 : 0.3)) * 9.0);
		c += shine * max(moon, sun) * path * 0.22 * smoothstep(0.45, 0.8, w);
	}
	// the lighthouse on the point
	vec2 lp = vec2(az - 0.62, y);
	c = mix(c, hor * 0.25, step(abs(lp.x), 0.007) * step(0.0, lp.y) * step(lp.y, 0.075));
	float sweep = pow(0.5 + 0.5 * cos(TIME * 0.55), 24.0);
	c += vec3(1.0, 0.85, 0.55) * lamp * exp(-length(lp - vec2(0.0, 0.08)) * 90.0) * (0.8 + 2.0 * sweep);
	c += vec3(1.0, 0.85, 0.55) * lamp * sweep * exp(-length(lp - vec2(0.0, 0.08)) * 9.0) * 0.18;
	return falling(c, d);
}
// running drops: each column of cells holds at most a few, at its own speed and wobble, so no regular columns of dashes
vec3 drops(vec2 uv, float sc) {
	vec2 g = uv * vec2(sc, sc * 0.2);
	float r = h21(vec2(floor(g.x), 7.0));
	g.y += TIME * (0.05 + 0.25 * r) * (0.5 + rain) + r * 17.0;
	vec2 id = floor(g), f = fract(g) - 0.5;
	float n = h21(id + sc);
	if (n > 0.03 + 0.12 * rain) { return vec3(0.0); }
	float x = f.x - (h21(id + 3.1) - 0.5) * 0.7 - sin(uv.y * 7.0 + n * 40.0) * 0.06;
	float up = f.y + 0.25 * (h21(id + 9.7) - 0.5);
	float head = smoothstep(0.13, 0.04, length(vec2(x, up / 0.32)));
	float trail = smoothstep(0.04, 0.0, abs(x)) * smoothstep(0.0, 0.06, up) * smoothstep(0.3, 0.0, up) * 0.25;
	return vec3(x * 6.0 * head, up * head, max(head, trail));
}
// beads that cling to the pane: round, scattered, a little lit at their lower edge
vec3 beads(vec2 uv, float sc) {
	vec2 g = uv * sc;
	vec2 id = floor(g), f = fract(g);
	float n = h21(id * 1.7 + sc);
	if (n > 0.10 + 0.45 * rain) { return vec3(0.0); }
	vec2 at = vec2(h21(id + 1.3), h21(id + 5.9)) * 0.6 + 0.2;
	float size = 0.08 + 0.16 * h21(id + 2.2);
	vec2 d = f - at;
	float b = smoothstep(size, size * 0.55, length(d));
	return vec3(d * 5.0 * b, b);
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(world - CAMERA_POSITION_WORLD);
	vec3 c;
	if (glass > 0.5) {
		vec2 uv = world.xy + world.zz;
		vec3 a = drops(uv, 9.0);
		vec3 bd = beads(uv, 34.0) + beads(uv * 1.7 + 2.0, 61.0);
		c = view(normalize(d + vec3((a.xy + bd.xy) * 0.18, 0.0)));
		c = mix(c, hor * 0.8, 0.10 + 0.10 * rain);       // a little mist on the pane
		c += (hor + shine * 0.25) * a.z * 0.18;
		c *= 1.0 - 0.28 * bd.z * smoothstep(-0.2, 0.3, bd.y);      // a bead darkens where it bends the view, lit at its foot
		c += shine * 0.14 * bd.z * smoothstep(0.1, -0.4, bd.y);
	} else { c = view(d); }
	ALBEDO = c * bright;
}
