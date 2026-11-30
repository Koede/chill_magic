// The sky over the open roof (domeBase and domeRain in the web room): the painted weather colour, then the 3D world
// outside once it has drawn, with the rain falling into the room's own sky.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
#include "res://shaders/unfilm.gdshaderinc"
uniform sampler2D ext_tex : source_color, hint_default_black, filter_linear, repeat_disable;
uniform sampler2D rain_tex : filter_linear, repeat_enable;
uniform float ext_k = 0.0;
uniform float opacity = 0.0;
uniform float rain = 0.0;
uniform float fall = 0.0;
uniform vec3 base : source_color = vec3(0.1, 0.14, 0.27);
uniform float gold = 0.0;
uniform vec3 high_gold : source_color = vec3(0.56, 0.45, 0.74);
uniform vec3 mid_gold : source_color = vec3(0.86, 0.62, 0.72);
uniform vec3 low_gold : source_color = vec3(1.0, 0.72, 0.46);
varying vec3 local;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { local = VERTEX; }
void fragment() {
	vec3 d = normalize(local);
	vec3 col = mix(base, texture(ext_tex, clamp(SCREEN_UV, vec2(0.001), vec2(0.999))).rgb, ext_k);
	// At golden hour the web room's sky overhead is one flat colour. Here it is graded: peach round the rim where it is
	// low toward the sun, through rose to lavender overhead, with long thin cloud lit from below.
	if (gold > 0.001) {
		float sunward = 0.5 + 0.5 * dot(normalize(d.xz + vec2(0.0001)), vec2(0.087, 0.996));      // the low sun, bearing 85 degrees
		float height = d.y + 0.22 * (0.5 - sunward);      // from the floor you only see the upper half of the sky
		vec3 sky = mix(low_gold, mid_gold, smoothstep(0.68, 0.87, height));
		sky = mix(sky, high_gold, smoothstep(0.86, 1.03, height));
		vec2 flat_ = d.xz / (d.y + 0.35);
		float cloud_ = smoothstep(0.5, 0.85, vn(flat_ * vec2(2.0, 7.0) + 4.0) * 0.65 + vn(flat_ * vec2(5.0, 17.0)) * 0.35);
		sky = mix(sky, mix(vec3(1.0, 0.8, 0.62), vec3(0.82, 0.6, 0.66), clamp(height, 0.0, 1.0)), cloud_ * 0.45);
		sky += vec3(0.16, 0.07, 0.0) * pow(sunward, 3.0) * clamp(1.2 - height, 0.0, 1.0);
		col = mix(col, sky, gold);
	}
	// the streaks wrap ten times round and three times up, and meet without a join
	vec2 uv = vec2(atan(d.z, d.x) / 6.2831853 * 10.0, acos(clamp(d.y, -1.0, 1.0)) / 1.5707963 * 3.0 - fall);
	float a = textureLod(rain_tex, uv, 0.0).a;
	col = mix(col, vec3(0.578, 0.680, 0.871), a * rain * 0.6);
	ALBEDO = unfilm(col);
	ALPHA = opacity;
}
