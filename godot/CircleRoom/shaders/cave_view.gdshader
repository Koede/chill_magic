// Out through the mouth of the Seal Slip: the cove, the open sea and Gull Rock Light, by where you look (so it shifts
// as you move), by the castle's hour and weather (scripts/wing_seal_slip.gd).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float day = 1.0;     // 0 night .. 1 noon
uniform float dusk = 0.0;
uniform float rain = 0.0;
uniform float facing = 0.0;     // which way the opening looks: 0 is +z, PI is -z
varying vec3 world;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(world - CAMERA_POSITION_WORLD);
	float az = mod(atan(d.x, d.z) - facing + PI, TAU) - PI, y = d.y + 0.03;
	vec3 zen = mix(vec3(0.015, 0.025, 0.07), vec3(0.30, 0.46, 0.62), day);
	vec3 hor = mix(vec3(0.07, 0.10, 0.19), vec3(0.72, 0.80, 0.82), day);
	hor = mix(hor, vec3(0.86, 0.46, 0.30), dusk);
	hor = mix(hor, hor * vec3(0.55, 0.6, 0.66), rain);
	zen = mix(zen, hor * 0.7, rain);
	vec3 c = mix(hor, zen, pow(clamp(y * 2.2, 0.0, 1.0), 0.6));
	float cl = fbm(vec2(az * 3.0 + TIME * 0.006, y * 9.0));
	c = mix(c, hor * 1.1, smoothstep(0.45, 0.75, cl) * (0.35 + 0.4 * rain) * step(0.0, y));
	float night = 1.0 - smoothstep(0.1, 0.5, day);
	vec2 md = vec2(az - 0.2, y - 0.2);
	c += vec3(0.8, 0.85, 1.0) * night * (1.0 - rain) * (smoothstep(0.024, 0.020, length(md)) + exp(-length(md) * 14.0) * 0.25);
	if (y < 0.0) {      // the sea: darker close in, long swells, the light broken on it
		float dist = 0.06 / max(-y, 0.004);
		vec3 sea = mix(vec3(0.02, 0.05, 0.08), vec3(0.10, 0.27, 0.30), day);
		c = mix(sea, hor * 0.75, smoothstep(0.0, 6.0, dist) * 0.85);
		float swell = vnoise(vec2(az * 14.0 * dist + TIME * 0.2, dist * 9.0 - TIME * (0.6 + rain)));
		c *= 0.82 + 0.36 * swell;
		float path = exp(-abs(az - 0.2) * 7.0) * step(0.62, vnoise(vec2(az * 160.0, dist * 40.0 + TIME * 2.0)));
		c += mix(vec3(0.5, 0.6, 0.85), vec3(1.0, 0.95, 0.8), day) * path * (0.5 - 0.35 * rain);
		c = mix(c, vec3(0.55, 0.63, 0.66) * (0.3 + day * 0.7), rain * 0.7 * step(0.88, vnoise(vec2(az * 60.0 * dist, dist * 30.0 - TIME * 3.0))));
	}
	// Gull Rock and its light
	float a = az + 0.14;
	float rock = 0.022 * exp(-pow(a * 13.0, 2.0)) * (0.7 + 0.6 * vnoise(vec2(a * 90.0, 2.0)));
	vec3 stone = mix(vec3(0.012, 0.018, 0.03), vec3(0.16, 0.18, 0.19), day);
	if (y < rock && y > -0.006) c = stone;
	float tower = step(abs(a), 0.0055 - (y - 0.02) * 0.04) * step(0.012, y) * step(y, 0.082);
	c = mix(c, mix(stone, vec3(0.82, 0.8, 0.74), 0.25 + 0.6 * day), tower);
	float lamp = length(vec2(a, y - 0.09));
	float turn = pow(max(0.0, sin(TIME * 0.9)), 24.0);
	float on = max(night, max(dusk, rain * 0.8));
	c = mix(c, vec3(1.0, 0.86, 0.5), smoothstep(0.012, 0.006, lamp) * (0.35 + 0.65 * on));
	c += vec3(1.0, 0.82, 0.5) * on * (exp(-lamp * 60.0) * 0.5 + turn * exp(-abs(y - 0.09) * 130.0) * exp(-abs(a) * 4.0));
	c += vec3(0.6, 0.66, 0.72) * rain * 0.25 * step(0.93, vnoise(vec2((az + y * 0.25) * 420.0, y * 14.0 + TIME * 9.0)));
	ALBEDO = c * 0.72;
}
