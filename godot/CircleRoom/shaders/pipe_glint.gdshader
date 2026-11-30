// A bright mote in the smoke: stars, fireflies, drizzle, petals and the ember's glow.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 tint;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	tint = COLOR;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float f = smoothstep(1.0, 0.0, r);
	ALBEDO = tint.rgb * (1.0 + 2.0 * f * f);
	ALPHA = tint.a * f;
}
