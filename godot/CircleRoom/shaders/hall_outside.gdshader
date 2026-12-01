// The sea, sky and lighthouse past the castle halls' windows and doors, by where you look (so it moves as you do), painted
// flat and soft like the rooms. With `glass` it is a window pane: the same view, bent by rain running down the glass.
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
varying vec3 world;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
vec3 view(vec3 d) {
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
	if (y < 0.0) {
		float k = clamp(-y * 3.2, 0.0, 1.0);
		c = mix(hor * 0.62 + sea * 0.2, sea, pow(k, 0.5));
		float w = vnoise(vec2(az * 46.0, 2.2 / (-y + 0.025) + TIME * 0.5));
		c += shine * 0.10 * smoothstep(0.62, 0.85, w) * (1.0 - k * 0.5);
		float path = exp(-abs(az - (sun > 0.0 ? -0.25 : 0.3)) * 9.0);
		c += shine * max(moon, sun) * path * 0.22 * smoothstep(0.45, 0.8, w);
	}
	// the lighthouse on the point
	vec2 lp = vec2(az - 0.62, y);
	c = mix(c, hor * 0.25, step(abs(lp.x), 0.007) * step(0.0, lp.y) * step(lp.y, 0.075));
	float sweep = pow(0.5 + 0.5 * cos(TIME * 0.55), 24.0);
	c += vec3(1.0, 0.85, 0.55) * lamp * exp(-length(lp - vec2(0.0, 0.08)) * 90.0) * (0.8 + 2.0 * sweep);
	c += vec3(1.0, 0.85, 0.55) * lamp * sweep * exp(-length(lp - vec2(0.0, 0.08)) * 9.0) * 0.18;
	return c;
}
vec3 drops(vec2 uv, float sc) {
	vec2 g = uv * vec2(sc, sc * 0.2);
	float r = h21(vec2(floor(g.x), 7.0));
	g.y += TIME * (0.10 + 0.4 * r) + r * 17.0;
	vec2 id = floor(g), f = fract(g) - 0.5;
	float n = h21(id + sc);
	if (n > 0.22 + 0.4 * rain) { return vec3(0.0); }
	float x = f.x - (n - 0.5) * 0.5 - sin(uv.y * 9.0 + n * 6.28) * 0.1;
	float up = f.y + 0.2;
	float head = smoothstep(0.16, 0.05, length(vec2(x, up / 0.3)));
	float trail = smoothstep(0.07, 0.0, abs(x)) * smoothstep(0.0, 0.05, up) * smoothstep(0.65, 0.0, up) * 0.6;
	return vec3(x * 6.0 * head, up * head, max(head, trail));
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(world - CAMERA_POSITION_WORLD);
	vec3 c;
	if (glass > 0.5) {
		vec2 uv = world.xy + world.zz;
		vec3 a = drops(uv, 11.0) + drops(uv * 1.3 + 4.0, 23.0);
		c = view(normalize(d + vec3(a.xy * 0.22, 0.0)));
		c = mix(c, hor * 0.8, 0.10 + 0.10 * rain);       // a little mist on the pane
		c += hor * a.z * 0.30;
	} else { c = view(d); }
	ALBEDO = c * bright;
}
