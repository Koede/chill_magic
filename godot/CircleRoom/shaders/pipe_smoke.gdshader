// A puff of the pipe's smoke, tinted by its instance colour: a card worn into slow curls (magic_common mpuff), lit a little
// from above and darker underneath, and softened where it meets a thing so no card ever shows an edge.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "magic_common.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec4 tint;
varying flat float seed;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	tint = COLOR;
	seed = fract(float(INSTANCE_ID) * 0.61803);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = mpuff(p, seed, TIME);
	float above = mpuff(p + vec2(0.0, -0.22), seed, TIME);
	float lit = 1.0 + clamp(d - above, -0.5, 0.5) * 0.9;
	float z = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	ALBEDO = tint.rgb * lit;
	ALPHA = clamp(tint.a * d * 1.05, 0.0, 1.0) * smoothstep(0.0, 0.07, gap);
}
