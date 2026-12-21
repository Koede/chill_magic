// Trees, ferns, rocks, logs, mushrooms: vertex colour for the paint, vertex alpha for how much it sways.
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
#include "res://shaders/forest_common.gdshaderinc"

void vertex() {
	vec3 c;
	float g;
	forest_vertex(VERTEX, NORMAL, COLOR, INSTANCE_CUSTOM, MODEL_MATRIX, c, g);
	vcol = c;
	vglow = g;
}

void fragment() {
	vec3 c = vcol;
	c *= 1.0 - 0.32 * wet;
	ALBEDO = pow(c, vec3(2.2));      // vertex paint is sRGB hex (art direction 2.2); ALBEDO is linear
	ROUGHNESS = 0.7 - 0.25 * wet;
	EMISSION = vec3(0.31, 0.88, 0.71) * vglow * glow_at_night * 1.6;      // foxfire #4FE0B5 (F5)
}
