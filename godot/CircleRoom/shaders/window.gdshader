// The windows, from web/bedroom/playable.html (WIN_FS): a painted sky and sea with rain falling past, drops beading and
// running down the pane, and behind the glass, once it has drawn, the 3D headland (scripts/outside.gd), laid on in screen space.
// scripts/sky.gd sets the weather, the hour and the outside picture.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/unfilm.gdshaderinc"
uniform sampler2D ext_tex : source_color, hint_default_black, filter_linear, repeat_disable;
uniform float ext_k = 0.0;
uniform float u_time = 0.0;
uniform float u_rain = 0.6;
uniform float u_flash = 0.0;
uniform float u_gold = 0.0;
uniform float u_dawn = 0.0;
uniform float u_warm = 1.0;
varying vec3 world;
varying vec3 wn;
float ss(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
float h11(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
vec3 beads(vec2 uv, float t, float sc, float dens) {
	vec2 g = uv * sc; vec2 id = floor(g); vec2 f = fract(g) - 0.5;
	float n = h21(id + sc); if (n > dens) return vec3(0.0);
	vec2 c = (vec2(h21(id + 3.1), h21(id + 7.7)) - 0.5) * 0.6;
	float life = fract(t * 0.035 * (0.5 + n) + n * 13.0);
	float rad = (0.07 + 0.2 * h21(id + 1.7)) * ss(0.0, 0.1, life) * ss(1.0, 0.85, life);
	vec2 dp = f - c; float m = ss(rad, rad * 0.35, length(dp));
	return vec3(dp / max(rad, 0.001) * m, m);
}
vec3 runs(vec2 uv, float t, float sc, float dens) {
	vec2 g = uv * vec2(sc, sc * 0.22);
	float col = floor(g.x); float r = h11(col * 7.13 + sc);
	g.y += t * (0.22 + 0.55 * r) + r * 17.0;
	vec2 id = floor(g); vec2 f = fract(g) - 0.5;
	float n = h21(id + sc * 3.1); if (n > dens) return vec3(0.0);
	float x = f.x - (n - 0.5) * 0.45 - sin(uv.y * 11.0 + n * 6.28) * 0.13;
	float hy = -0.3 + 0.15 * sin(t * (0.6 + n) + n * 30.0);
	vec2 dp = vec2(x, (f.y - hy) / 0.22);
	float rad = 0.13 + 0.09 * n;
	float head = ss(rad, rad * 0.3, length(dp * vec2(1.0, 0.75)));
	float up = f.y - hy;
	float trail = ss(rad * 0.55, 0.0, abs(x)) * ss(0.0, 0.03, up) * ss(0.8, 0.0, up);
	trail *= 0.55 + 0.45 * sin(up * 60.0 + n * 9.0);
	float m = max(head, trail * 0.6);
	return vec3(dp / rad * head + vec2(x / rad, 0.0) * trail * 0.6, m);
}
vec3 sky_at(vec3 d, float t) {
	float y = d.y; float az = atan(d.x, d.z);
	vec3 zen = mix(mix(vec3(0.060, 0.092, 0.14), vec3(0.20, 0.20, 0.25), u_gold), vec3(0.46, 0.44, 0.56), u_dawn);
	vec3 hor = mix(mix(vec3(0.20, 0.27, 0.32), vec3(0.95, 0.50, 0.22), u_gold), vec3(0.98, 0.68, 0.66), u_dawn);
	float cl = fbm(vec2(az * 2.6 + t * 0.006, y * 7.0 + t * 0.004));
	vec3 col = mix(hor, zen, pow(clamp(y * 1.7 + 0.04, 0.0, 1.0), 0.45));
	col *= 0.62 + 0.7 * cl;
	vec3 sd = normalize(vec3(0.71, 0.06, 1.0));
	float sdot = max(dot(d, sd), 0.0);
	col += u_gold * (vec3(1.0, 0.5, 0.18) * pow(sdot, 6.0) * 1.1 + vec3(1.0, 0.8, 0.5) * pow(sdot, 90.0) * 1.6);
	col += u_flash * vec3(0.75, 0.85, 1.0) * (0.35 + cl);
	vec3 haze = mix(hor, zen, 0.35) * 1.1 + u_flash * 0.3;
	if (y < 0.0) {
		float k = clamp(-y * 5.0, 0.0, 1.0);
		vec3 sea = mix(hor * 0.5, vec3(0.012, 0.026, 0.03) + zen * 0.25, pow(k, 0.4));
		float wv = vnoise(vec2(az * 60.0, 3.0 / (-y + 0.03) + t * 0.6));
		sea *= 0.8 + 0.4 * wv;
		sea += u_gold * vec3(1.0, 0.55, 0.2) * pow(max(1.0 - abs(az - atan(sd.x, sd.z)) * 3.0, 0.0), 3.0) * wv * (1.0 - k) * 0.9;
		col = sea + u_flash * vec3(0.2, 0.25, 0.3) * wv;
	}
	// sea stacks and the far headland
	float st = 0.0;
	st = max(st, 0.085 * (1.0 - pow(abs((az + 0.30) / 0.045), 2.2)));
	st = max(st, 0.050 * (1.0 - pow(abs((az + 0.18) / 0.030), 2.0)));
	st = max(st, 0.120 * (1.0 - pow(abs((az - 0.42) / 0.060), 2.6)));
	st = max(st, 0.028 * (1.0 - pow(abs((az - 0.05) / 0.020), 2.0)));
	st += (vnoise(vec2(az * 90.0, 1.0)) - 0.5) * 0.012 * step(0.001, st);
	float head = 0.035 * ss(0.62, 0.95, az) + 0.02 * ss(-0.7, -1.2, az);
	float land = max(st, head);
	if (y > -0.035 && y < land - 0.02) col = vec3(0.010, 0.012, 0.016) + hor * 0.05;
	// north side: the dark line of the firs
	float firs = 0.09 + 0.05 * vnoise(vec2(az * 40.0, 3.0));
	if (abs(az) > 2.0 && y < firs) col = vec3(0.008, 0.014, 0.012) + hor * 0.03;
	// lighthouse on the headland
	vec3 ld = normalize(vec3(sin(0.86), 0.048, cos(0.86)));
	float la = acos(clamp(dot(d, ld), -1.0, 1.0));
	float sweep = pow(0.5 + 0.5 * cos(t * 0.55), 24.0);
	col += vec3(1.0, 0.9, 0.7) * (exp(-la * 220.0) * (0.35 + 2.2 * sweep) + exp(-la * 14.0) * sweep * 0.22) * (1.0 - 0.75 * u_gold) * (1.0 - 0.85 * u_dawn);
	col = mix(col, haze, exp(-abs(y) * 9.0) * (0.25 + 0.45 * u_rain));
	// rain falling outside
	float fall = vnoise(vec2(az * 240.0 + y * 12.0, y * 9.0 + t * 7.0));
	col += pow(fall, 9.0) * u_rain * 0.06 * (1.0 + 2.0 * u_gold + 3.0 * u_flash);
	return col;
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 dir = normalize(world - CAMERA_POSITION_WORLD);
	float t = u_time;
	// metres across the pane, from where the glass is in the room (the skylights lie flat)
	bool flat_pane = abs(wn.y) > 0.9;
	vec3 u_t = flat_pane ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), wn));
	vec2 uv = flat_pane ? world.xz : vec2(dot(world, u_t), world.y);
	vec3 a = beads(uv, t, 22.0, 0.18 + 0.5 * u_rain);
	vec3 b = beads(uv + 3.7, t, 48.0, 0.15 + 0.45 * u_rain);
	vec3 c = runs(uv, t, 9.0, 0.08 + 0.42 * u_rain * u_rain + 0.1 * u_rain);
	vec3 e = runs(uv + 11.3, t * 1.35, 15.0, 0.32 * u_rain);
	vec2 off = a.xy * 0.9 + b.xy * 0.6 + c.xy + e.xy * 0.8;
	float m = clamp(a.z + b.z * 0.7 + c.z + e.z, 0.0, 1.0);
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 dd = normalize(dir - (u_t * off.x + up * off.y) * 0.55);
	// wet glass blurs what is far: mix a little of a sideways sample
	vec3 col = sky_at(dd, t);
	float mist = 0.12 + 0.2 * u_rain;
	col = mix(col, sky_at(normalize(dir + u_t * 0.04), t), mist * (1.0 - m));
	col *= 1.0 - 0.25 * m * ss(0.2, 1.0, length(off));
	// the world outside, bent a little by the water on the glass
	if (ext_k > 0.001) {
		vec3 ex = texture(ext_tex, clamp(SCREEN_UV + vec2(off.x, -off.y) * 0.012, vec2(0.001), vec2(0.999))).rgb;
		vec3 ex2 = texture(ext_tex, clamp(SCREEN_UV + vec2(0.004, -0.002), vec2(0.001), vec2(0.999))).rgb;
		ex = mix(ex, ex2, mist * (1.0 - m));
		col = mix(col, ex * (1.0 - 0.25 * m * ss(0.2, 1.0, length(off))), ext_k);
	}
	col += vec3(1.0, 0.62, 0.28) * u_warm * m * (0.05 + 0.22 * max(off.y, 0.0));
	col += (h21(FRAGCOORD.xy + t) - 0.5) * 0.003;
	ALBEDO = unfilm(max(col, vec3(0.0)));
}
