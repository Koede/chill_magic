// The heart of a spell as it flies: a hot little sun with a breathing corona and uneven rays that turn slowly. `points`
// above 2 gives it that many clean arms (the wish-star); 0 leaves it round and restless.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "magic_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float power = 1.0;
uniform float points = 0.0;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fall = pow(clamp(1.0 - r, 0.0, 1.0), 2.0);
	float heart = exp(-r * r * 90.0);
	// noise walked round a circle, so the corona has no seam
	vec2 ring = vec2(cos(a), sin(a));
	float corona = mfbm(ring * 2.6 + vec2(TIME * 0.9, r * 3.0 - TIME * 2.4));
	float rays = pow(mnoise(ring * 6.0 + TIME * 0.7), 3.0);
	float k = fall * (0.2 + 0.75 * corona * smoothstep(0.75, 0.05, r)) + rays * fall * 0.9;
	if (points > 2.0) {
		float w = a + TIME * 0.5;
		float arm = pow(abs(cos(w * points * 0.5)), 24.0);
		float arm2 = pow(abs(sin(w * points * 0.5)), 60.0) * 0.5;
		k = fall * 0.28 + (arm + arm2) * pow(clamp(1.0 - r, 0.0, 1.0), 1.6) * 1.5;
	}
	ALBEDO = mheat(tint, k * 2.4) * power + vec3(1.0, 0.98, 0.94) * heart * 3.0 * power;
	ALPHA = clamp((k * 2.0 + heart) * power, 0.0, 1.0) * smoothstep(1.0, 0.8, r);
}
