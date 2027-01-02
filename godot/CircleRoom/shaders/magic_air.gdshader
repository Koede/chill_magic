// A push of air you can only see by what it bends: a ring of refraction going outward, with the faintest pale edge.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(0.8, 0.92, 1.0);
uniform float age = 0.0;
uniform float bend = 0.03;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float front = 0.85 * (1.0 - pow(1.0 - age, 2.0));
	float d = (r - front) / 0.2;
	float w = exp(-d * d) * (1.0 - age);
	vec2 off = p / max(r, 0.001) * w * bend * -d;      // pinched at the front, easing to nothing either side
	ALBEDO = texture(screen, SCREEN_UV + off).rgb + tint * w * 0.012;
	ALPHA = smoothstep(0.02, 0.15, w) * smoothstep(1.0, 0.92, r);
}
