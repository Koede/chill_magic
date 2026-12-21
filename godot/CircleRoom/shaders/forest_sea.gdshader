// (A copy of rooftop_sea.gdshader for the forest, with fog off.) The sea far below the castle: dark swell, the moon's (or the sun's) glitter path, a pale edge where it meets the
// horizon. Laid on one big plane that follows you.
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;      // the forest copy: the sea is the brightest thing in a slot, never fogged out (F7)
uniform vec3 deep : source_color = vec3(0.01, 0.03, 0.08);
uniform vec3 hor : source_color = vec3(0.09, 0.12, 0.24);
uniform vec3 moon_dir = vec3(-0.8, 0.45, -0.35);
uniform vec3 sun_dir = vec3(0.7, 0.05, 0.1);
uniform vec3 glitter : source_color = vec3(0.75, 0.82, 1.0);
uniform float moon_i = 1.0;
uniform float sun_i = 0.0;
uniform float rough = 0.3;
uniform float flash = 0.0;
varying vec3 wpos;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 to = wpos - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 V = -to / dist;
	vec2 p = wpos.xz;
	float t = TIME;
	// a swell, and chop on top of it; the chop calms with distance so the far water stays a smooth sheet
	vec2 g = vec2(vn(p * 0.045 + vec2(t * 0.05, t * 0.03)) - 0.5, vn(p * 0.06 + vec2(-t * 0.04, t * 0.05) + 9.0) - 0.5) * 0.5;
	g += (vec2(vn(p * 0.6 + vec2(t * 0.4, 0.0)) - 0.5, vn(p * 0.55 + vec2(0.0, -t * 0.35) + 4.0) - 0.5)) * 0.22 * (0.4 + rough) / (1.0 + dist * 0.004);
	vec3 n = normalize(vec3(g.x, 1.0, g.y));
	float fres = pow(1.0 - max(dot(n, V), 0.0), 4.0);
	vec3 R = reflect(-V, n);
	vec3 md = normalize(moon_dir);
	vec3 sd = normalize(sun_dir);
	float mm = max(dot(R, md), 0.0);
	float ss = max(dot(R, sd), 0.0);
	vec3 c = mix(deep, hor, fres * 0.9 + 0.1 * clamp(dist / 900.0, 0.0, 1.0));
	vec3 gl = glitter * moon_i * (pow(mm, 1500.0) * 90.0 + pow(mm, 120.0) * 1.1 + pow(mm, 18.0) * 0.12);
	gl += vec3(1.0, 0.72, 0.45) * sun_i * (pow(ss, 700.0) * 60.0 + pow(ss, 60.0) * 1.2 + pow(ss, 8.0) * 0.1);
	c += gl * (0.4 + 0.6 * smoothstep(0.35, 0.8, vn(p * 0.9 + vec2(t * 0.7, -t * 0.4))));
	c += vec3(0.55, 0.6, 0.8) * flash * 0.3;
	// where the sea meets the sky it takes the sky's own colour
	c = mix(c, hor, smoothstep(2500.0, 7000.0, dist));
	ALBEDO = c;
}
