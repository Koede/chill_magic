// The streak a moving spell leaves (scripts/spell_ribbon.gd builds the strip). UV.x runs from the old end (0) to the head
// (1), UV.y across. Bright threads run through a soft body, and the old end frays and goes out.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "magic_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float power = 1.0;
uniform float seed = 0.0;
uniform float span = 1.0;        // metres along the whole strip, so the threads keep their size
void fragment() {
	float along = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float x = along * span;
	float young = COLOR.a;
	float body = pow(max(1.0 - abs(y), 0.0), 2.2);
	float n = mnoise(vec2(x * 7.0 - TIME * 3.0, seed));
	float m = mnoise(vec2(x * 11.0 - TIME * 4.5, seed + 9.0));
	float t1 = exp(-abs(y - (n - 0.5) * 1.1) * 16.0);
	float t2 = exp(-abs(y + (m - 0.5) * 1.3) * 22.0);
	float fray = smoothstep(0.0, 0.35, young - mfbm(vec2(x * 9.0 - TIME, y * 1.6 + seed)) * (1.0 - young) * 0.9);
	float k = (body * 0.28 + (t1 * 0.9 + t2 * 0.6) * smoothstep(1.0, 0.6, abs(y))) * fray * young;
	k += exp(-abs(y) * 9.0) * pow(young, 5.0) * 1.1;
	ALBEDO = mheat(tint, k * 1.7) * power;
	ALPHA = clamp(k * 1.6, 0.0, 1.0);
}
