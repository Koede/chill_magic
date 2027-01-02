// The forest's boulders: the scan's own picture, moss settling on whatever faces up (and north), wet in the rain.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/forest_common.gdshaderinc"

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
varying vec3 wnrm;
varying float mossy;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	mossy = INSTANCE_CUSTOM.y;
	vcol = vec3(1.0 + (INSTANCE_CUSTOM.x - 0.5) * 0.3);
}

void fragment() {
	vec3 s = texture(stone, UV).rgb * vcol;
	float rough_edge = dot(s, vec3(0.5)) * 2.0;
	float m = smoothstep(0.35, 0.75, wnrm.y * 0.8 + max(wnrm.z, 0.0) * 0.25 + (mossy - 0.5) * 0.7 - rough_edge * 0.5 + 0.15);
	vec3 green = texture(moss, wpos.xz * 0.9 + wpos.y * 0.5).rgb;
	ALBEDO = mix(s, green, m) * (1.0 - 0.4 * wet);
	NORMAL_MAP = texture(stone_nor, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.4, m);
	ROUGHNESS = mix(0.85, 0.95, m) - 0.45 * wet * (1.0 - m);
	SPECULAR = 0.4;
}
