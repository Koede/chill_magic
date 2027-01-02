// The stroke your hand leaves in the air (scripts/spell_cast.gd, a Line2D): a hot thread with light running along it, a
// second thinner thread winding round it, and a soft glow that is wider than both. `flash` whitens it as it is understood,
// `gone` burns it away.
shader_type canvas_item;
render_mode blend_add, unshaded;
#include "magic_common.gdshaderinc"
uniform vec3 tint = vec3(1.0, 0.84, 0.5);
uniform float length_px = 100.0;
uniform float flash = 0.0;
uniform float gone = 0.0;
uniform float fade = 1.0;
void fragment() {
	float x = UV.x * length_px;
	float y = UV.y * 2.0 - 1.0;
	float n = mnoise(vec2(x * 0.035 - TIME * 2.2, 1.0)) - 0.5;
	float glow = pow(max(1.0 - abs(y), 0.0), 2.6) * 0.42;
	float core = exp(-abs(y - n * 0.12) * 17.0);
	float wind = exp(-abs(y - 0.34 * sin(x * 0.075 - TIME * 5.0)) * 24.0) * 0.5;
	float run = pow(mnoise(vec2(x * 0.022 - TIME * 3.4, 6.0)), 3.0) * 1.5;
	// the last of the stroke, under your fingertip, is the hottest
	float tip = exp(-(1.0 - UV.x) * length_px * 0.02);
	float k = glow * (0.8 + 0.5 * run) + core * (0.85 + run + tip * 0.8) + wind * (0.6 + run);
	k *= 1.0 + flash * 0.5;
	float burn = mfbm(vec2(x * 0.05, y * 1.5 + 2.0));
	float keep = smoothstep(gone * 1.2 - 0.15, gone * 1.2, burn);
	float ends = smoothstep(0.0, min(14.0 / max(length_px, 1.0), 0.5), UV.x);
	COLOR = vec4(tint * k + vec3(1.0, 0.95, 0.85) * max(core * (0.55 + 0.25 * flash) - 0.1, 0.0), 1.0) * keep * ends * fade;
	COLOR.a = clamp(COLOR.a, 0.0, 1.0);
}
