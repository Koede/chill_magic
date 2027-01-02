// Laid over a thing a spell is holding (material_overlay): its edges catch the spell's colour and slow bands climb it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "magic_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float power = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);
	float flow = mfbm(vec2((at.x + at.z) * 14.0, at.y * 11.0 - TIME * 1.1));
	float band = smoothstep(0.55, 0.75, flow);
	float k = rim * 1.1 + band * 0.32 + 0.05;
	ALBEDO = mheat(tint, k) * power;
	ALPHA = clamp(k * power, 0.0, 1.0);
}
