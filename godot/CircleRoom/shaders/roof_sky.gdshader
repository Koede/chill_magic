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
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec3 d = normalize(local);
	vec3 col = mix(base, texture(ext_tex, clamp(SCREEN_UV, vec2(0.001), vec2(0.999))).rgb, ext_k);
	// the streaks wrap ten times round and three times up, and meet without a join
	vec2 uv = vec2(atan(d.z, d.x) / 6.2831853 * 10.0, acos(clamp(d.y, -1.0, 1.0)) / 1.5707963 * 3.0 - fall);
	float a = textureLod(rain_tex, uv, 0.0).a;
	col = mix(col, vec3(0.578, 0.680, 0.871), a * rain * 0.6);
	ALBEDO = unfilm(col);
	ALPHA = opacity;
}
