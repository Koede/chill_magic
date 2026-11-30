// A soft additive blob, turned to the camera: candle flames, halos, dust.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint = vec3(1.0, 0.48, 0.12);
uniform float strength = 1.0;
uniform float sharpness = 2.0;
void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	ALBEDO = tint * strength;
	ALPHA = pow(clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0), sharpness);
}
