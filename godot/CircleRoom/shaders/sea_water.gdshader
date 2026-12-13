shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
// Open water (the boathouse slip and the sea): the bath water's surface, not drawn where a boat's hull has marked the
// stencil (hull_mask.gdshader), so the water stops at the planking and the inside of a floating boat is dry.
stencil_mode read, compare_not_equal, 1;
uniform sampler2D n1 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D n2 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.30, 0.62, 0.64);
uniform vec3 deep : source_color = vec3(0.07, 0.30, 0.32);
uniform float scale = 0.9;
uniform float strength = 0.55;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wp.xz * scale;
	vec3 a = texture(n1, uv + TIME * vec2(0.031, 0.022)).xyz;
	vec3 b = texture(n2, uv * 1.17 + vec2(0.37, 0.11) + TIME * vec2(-0.024, 0.029)).xyz;
	NORMAL_MAP = normalize(mix(a, b, 0.5));
	NORMAL_MAP_DEPTH = strength;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shallow, 0.5 + 0.5 * f);
	ALPHA = clamp(mix(0.62, 0.92, f), 0.0, 1.0);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	METALLIC = 0.0;
}
