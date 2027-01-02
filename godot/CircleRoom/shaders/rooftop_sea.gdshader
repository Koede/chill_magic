// The sea far below the castle: a real swell with chop on it, the sky and the glitter path of the moon or the sun in it,
// white horses in a blow, a pale edge where it meets the horizon. Laid on one big plane that follows you.
shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/water_common.gdshaderinc"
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
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// the sky these uniforms describe, as the water sees it
vec3 sky_of(float up) { return mix(hor, deep * 1.5, pow(clamp(up, 0.0, 1.0), 0.5)); }
void fragment() {
	vec3 to = wpos - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 v = -to / dist;
	float px = dist * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) / max(sqrt(max(v.y, 0.0)), 0.12);
	float wind = clamp(rough, 0.0, 1.0);
	vec2 slope;
	float crest, var, height;
	wc_sea(wpos.xz, TIME, wind, 0.6, px, slope, crest, var, height);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 md = normalize(moon_dir), sd = normalize(sun_dir);
	float nv = max(dot(n, v), 0.02);
	float f = wc_fresnel(nv, var);
	vec3 r = reflect(-v, n);
	vec3 sky = sky_of(abs(r.y) + sqrt(var) * 0.9);
	// what comes back up out of the water: its own dark green-blue, brighter where a crest is thin and the sun is behind it
	float lum = dot(hor, vec3(0.3, 0.5, 0.2));
	vec3 body = mix(deep * 0.35, vec3(0.012, 0.060, 0.072) * lum * 1.1, 0.6);
	float thin = clamp(crest * 5.0 + 0.15, 0.0, 1.0) * pow(max(dot(-v, normalize(vec3(sd.x, 0.15, sd.z))), 0.0), 3.0);
	body += vec3(0.05, 0.34, 0.27) * thin * sun_i * 0.55;
	vec3 c = mix(body, sky, f);
	c += glitter * moon_i * min(wc_glitter(v, md, slope, var) * 0.55, 30.0);
	c += vec3(1.0, 0.72, 0.45) * sun_i * min(wc_glitter(v, vec3(sd.x, max(sd.y, 0.02), sd.z), slope, var) * 0.7, 40.0);
	// white horses, where the wind stands a crest up too steep to hold; far off only their share of the brightness is left
	float caps = smoothstep(0.38, 0.95, wind);
	float break_ = smoothstep(0.08, 0.3, crest * 1.6 + 0.45 * (wc_fbm(wpos.xz * 0.06 + TIME * 0.03) - 0.5)) * caps;
	float near = smoothstep(1.6, 0.2, px);
	float foam = break_ * mix(0.45, wc_lace(wpos.xz * 0.8, TIME, 0.35 + 0.6 * break_), near);
	vec3 white = mix(hor, vec3(lum), 0.5) * 1.25 + vec3(0.5, 0.52, 0.6) * moon_i * 0.12 + vec3(1.0, 0.8, 0.6) * sun_i * 0.2;
	c = mix(c, white, clamp(foam, 0.0, 0.9));
	c += vec3(0.55, 0.6, 0.8) * flash * (0.12 + 0.7 * f + 0.4 * foam);
	// where the sea meets the sky it takes the sky's own colour
	c = mix(c, hor, smoothstep(2500.0, 7000.0, dist));
	ALBEDO = c;
}
