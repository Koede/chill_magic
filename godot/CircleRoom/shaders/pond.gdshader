// Standing water under the sky (the garden's pond, the forest's black hollows, a full basin): still enough to hold the sky
// and the lamps, ringed when it rains, and clear at the edge, where you see the bottom bend before it goes dark.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx, shadows_disabled;
#include "res://shaders/water_common.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 deep : source_color = vec3(0.03, 0.06, 0.06);
uniform float clear = 0.9;        // metres you can see down
uniform float rain = 0.0;
uniform float stir = 0.7;
uniform vec2 flow = vec2(0.0);
uniform float solid = 0.0;        // 1: a pool modelled as a lid, with nothing under it to see
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float eye_depth(vec2 uv, mat4 inv) {
	float raw = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	vec4 b = inv * vec4(uv * 2.0 - 1.0, raw, 1.0);
	return -b.z / b.w;
}
void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 v = -to / dist;
	float calm = clamp(1.0 - dist * 0.02, 0.25, 1.0);
	vec2 g = wc_still(wp.xz - flow * TIME, TIME, stir) * calm;
	if (rain > 0.01 && dist < 22.0) g += wc_rings(wp.xz, TIME, rain) * smoothstep(22.0, 8.0, dist);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	float here = -VERTEX.z;
	float room_ = clamp(eye_depth(SCREEN_UV, INV_PROJECTION_MATRIX) - here, 0.0, 1.0);
	vec2 bend = SCREEN_UV + NORMAL.xy * vec2(1.0, -1.0) * 0.05 * room_ / max(here * 0.4, 1.0);
	float through = eye_depth(bend, INV_PROJECTION_MATRIX) - here;
	if (through < 0.0) { bend = SCREEN_UV; through = eye_depth(bend, INV_PROJECTION_MATRIX) - here; }
	float path = clamp(through, 0.0, 60.0) * dist / max(here, 0.01);
	vec3 pass = exp(-path / clear * vec3(1.5, 0.8, 0.95));
	pass *= 1.0 - solid;
	vec3 bed = textureLod(screen_tex, bend, clamp(path, 0.0, 2.5)).rgb;
	ALBEDO = deep * (1.0 - pass);
	EMISSION = bed * pass * (1.0 - f);
	ROUGHNESS = 0.05;
	SPECULAR = 0.3;
	METALLIC = 0.0;
	ALPHA = max(smoothstep(0.0, 0.015, path), solid);
}
