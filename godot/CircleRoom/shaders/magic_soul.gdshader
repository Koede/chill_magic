// A small cold flame that burns on nothing (the Catacomb's six souls): a pale tongue that leans and licks in a blue mantle,
// shreds of it letting go at the top, all inside its own faint mist. The card stands upright and turns to you.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "magic_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.4, 0.62, 1.0);
uniform float power = 1.0;
varying flat float seed;
void vertex() {
	seed = fract(dot(MODEL_MATRIX[3].xz, vec2(3.17, 7.73))) * 20.0;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, vec4(0.0, s, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float y = (p.y + 0.5) / 1.35;      // 0 at its foot, 1 at the tip of the tongue
	float up = clamp(y, 0.0, 1.0);
	float sway = (mnoise(vec2(p.y * 1.6 - TIME * 1.5, seed)) - 0.5) * 0.55 * up + (mnoise(vec2(p.y * 5.0 - TIME * 3.4, seed + 5.0)) - 0.5) * 0.22 * up;
	float x = p.x - sway;
	float wide = 0.3 * sqrt(max(y + 0.02, 0.0)) * pow(max(1.0 - y, 0.0), 0.8) * 1.7;
	float d = abs(x) / max(wide, 0.001);
	float in_ = smoothstep(-0.02, 0.06, y) * smoothstep(1.0, 0.85, y);
	float mantle = exp(-d * d * 1.5) * in_;
	float tongue = exp(-d * d * 7.0) * in_ * smoothstep(0.95, 0.25, y);
	float torn = mfbm(vec2(x * 5.0, p.y * 3.0 - TIME * 1.9) + seed);
	mantle *= mix(1.0, smoothstep(0.3, 0.6, torn), smoothstep(0.3, 0.9, y));
	float r = length(p - vec2(0.0, -0.12));
	float mist = pow(max(1.0 - r, 0.0), 2.2) * (0.5 + 0.7 * mfbm(p * 2.2 + vec2(seed, -TIME * 0.35))) * 0.3;
	float k = mantle * 0.75 + mist;
	ALBEDO = (mheat(tint, k * 1.5) + vec3(0.85, 0.94, 1.0) * tongue * 1.7) * power;
	ALPHA = clamp(k * 1.4 + tongue, 0.0, 1.0) * smoothstep(1.0, 0.8, max(abs(p.x), abs(p.y)));
}
