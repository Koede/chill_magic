// Lit vapour: what trails a ghost (wynn_ghost.gd). Worn into curls like smoke, but it gives light instead of hiding it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "magic_common.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.4, 0.74, 0.9, 0.2);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying flat float seed;
varying vec4 own;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	seed = fract(float(INSTANCE_ID) * 0.61803);
	own = COLOR;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = mpuff(p, seed, TIME * 1.4);
	float z = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	ALBEDO = tint.rgb * own.rgb * (0.55 + 0.6 * d);
	ALPHA = clamp(tint.a * own.a * d, 0.0, 1.0) * smoothstep(0.0, 0.1, gap);
}
