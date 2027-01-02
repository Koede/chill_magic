// A breath of light going outward: one thin bright front with a torn wake behind it. Laid flat (ripples on unseen water)
// or turned to you, as the script sets it. `age` runs 0 to 1. `rings` above 1 sends that many, one inside another.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "magic_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float age = 0.0;
uniform float rings = 1.0;
uniform float power = 1.0;
uniform bool facing = false;
void vertex() {
	if (facing) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 dir = p / max(r, 0.001);
	float torn = mfbm(dir * 4.0 + vec2(7.3, 1.9) + r * 2.0 + age * 1.5);
	float k = 0.0;
	for (float i = 0.0; i < rings; i += 1.0) {
		float t = clamp(age * (1.0 + 0.35 * (rings - 1.0)) - i * 0.28, 0.0, 1.0);
		if (t <= 0.0) continue;
		float front = 0.92 * (1.0 - pow(1.0 - t, 2.6));
		float d = r - front;
		float line = exp(-abs(d) * mix(70.0, 34.0, t)) * smoothstep(0.3, 0.75, torn);      // never a whole circle: it breaks up as it goes
		float wake = d < 0.0 ? exp(d * 9.0) * smoothstep(0.25, 0.8, torn) * 0.5 : 0.0;
		k += (line + wake) * (1.0 - t) * (1.0 - t) / (1.0 + i * 0.5);
	}
	ALBEDO = mheat(tint, k * 1.8) * power;
	ALPHA = clamp(k * 1.6, 0.0, 1.0) * smoothstep(1.0, 0.94, r);
}
