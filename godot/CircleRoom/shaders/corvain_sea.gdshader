shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx, fog_disabled;
// Corvain's open sea: sea_water.gdshader with the engine fog off (it fogged the whole sea into the sky) and its own haze,
// chop and white caps driven by wing_corvain.gd (the hour and the weather). Was: Open water (the boathouse slip and the sea): the bath water's surface, not drawn where a boat's hull has marked the
// stencil (hull_mask.gdshader), so the water stops at the planking and the inside of a floating boat is dry.
stencil_mode read, compare_not_equal, 1;
uniform sampler2D n1 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D n2 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.30, 0.62, 0.64);
uniform vec3 deep : source_color = vec3(0.07, 0.30, 0.32);
uniform float scale = 0.9;
uniform float strength = 0.55;
uniform float foam = 0.0;      // 0 calm to 1 white-capped
uniform vec3 haze : source_color = vec3(0.6, 0.57, 0.52);
uniform float haze_from = 160.0;
uniform float haze_to = 2200.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wp.xz * scale;
	vec3 a = texture(n1, uv + TIME * vec2(0.031, 0.022)).xyz;
	vec3 b = texture(n2, uv * 1.17 + vec2(0.37, 0.11) + TIME * vec2(-0.024, 0.029)).xyz;
	NORMAL_MAP = normalize(mix(a, b, 0.5));
	NORMAL_MAP_DEPTH = strength;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	vec3 nn = mix(a, b, 0.5);
	float cap = foam * smoothstep(0.1, 0.32, length((nn.xy - 0.5) * 2.0) - 0.12);
	vec3 c = mix(mix(deep, shallow, 0.5 + 0.5 * f), vec3(0.86, 0.9, 0.9), cap * 0.8);
	float far_ = smoothstep(haze_from, haze_to, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO = mix(c, haze, far_ * 0.85);
	ALPHA = clamp(mix(0.62, 0.92, f) + cap * 0.3 + far_ * 0.1, 0.0, 1.0);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	METALLIC = 0.0;
}
