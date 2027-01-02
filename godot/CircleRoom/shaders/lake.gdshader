// The lake round the headland, from web/tower/exterior.html: a slow swell, foam along the shore and round the rocks,
// and the glitter of the moon or the low sun.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_always, blend_mix;
uniform vec3 u_near : source_color;
uniform vec3 u_far : source_color;
uniform vec3 u_foam : source_color;
uniform vec3 u_glint_c : source_color;
uniform float u_t = 0.0;
uniform float u_rough = 0.4;
uniform float u_glint = 0.0;
uniform float u_az = 1.22;
uniform float u_gw = 0.012;
uniform vec3 u_rocks[4];
varying vec3 world;
float edge_z(float x) { float q = (x - 28.0) / 8.0; return 11.5 + 0.0034 * x * x + 1.4 * sin(x * 0.21 + 0.6) + 0.7 * sin(x * 0.55 + 2.0) + 38.0 * exp(-q * q); }
float ribs(vec2 p) { return 1.1 * sin(p.x * 0.8 + p.y * 0.15) + 0.5 * sin(p.x * 1.9 + 1.3); }
#include "res://shaders/water_common.gdshaderinc"
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz; float r = length(p), far = smoothstep(18.0, 112.0, r);
	if (r > 119.6) discard;
	vec3 col = mix(u_near, u_far, far);
	vec3 v = normalize(CAMERA_POSITION_WORLD - world);
	float px = length(CAMERA_POSITION_WORLD - world) * 0.0022 / max(sqrt(max(v.y, 0.0)), 0.15);
	vec2 slope; float crest, var, high;
	wc_sea(p * 1.6, u_t, u_rough * 0.7, 1.2, px * 1.6, slope, crest, var, high);      // a lake's sea: shorter than the ocean's
	vec3 nn = normalize(vec3(-slope.x, 1.0, -slope.y));
	float fr = wc_fresnel(max(dot(nn, v), 0.02), var);
	col = mix(col * (0.72 + 2.2 * crest), u_far * 1.25, clamp(fr * 1.1, 0.0, 0.8));
	float caps = smoothstep(0.12, 0.3, crest * 1.5) * smoothstep(0.4, 0.9, u_rough);
	col = mix(col, u_foam, caps * 0.6 * (1.0 - far));
	float s = p.y - edge_z(p.x) + ribs(p), surge = sin(u_t * 0.6 + p.x * 0.25) * 0.9 + sin(u_t * 0.37 + p.x * 0.11) * 0.7;
	float lace = vn(p * 1.6 + vec2(0.0, u_t * 0.5)) * vn(p * 0.5 - vec2(u_t * 0.2, 0.0));
	float shore = (1.0 - smoothstep(3.3, 8.5 + surge + u_rough * 2.0, s)) * step(-3.0, s);
	float foam = shore * shore * (0.3 + 2.2 * lace);
	for (int i = 0; i < 4; i++) { float d = length(p - u_rocks[i].xy) - u_rocks[i].z; foam += (1.0 - smoothstep(0.0, 3.0 + surge + u_rough, d)) * (0.25 + 1.8 * lace); }
	col = mix(col, u_foam, clamp(foam, 0.0, 1.0) * 0.85);
	float da = atan(p.y, p.x) - u_az, g = exp(-da * da / u_gw) * smoothstep(14.0, 45.0, r);
	col += u_glint_c * g * u_glint * (0.25 + 2.2 * smoothstep(0.02, 0.12, abs(slope.x) + abs(slope.y)) * vn(p * 1.8 + u_t * vec2(0.5, 0.8)));
	ALBEDO = col;
	ALPHA = 1.0 - smoothstep(92.0, 119.0, r);      // the far edge melts into the painted water
}
