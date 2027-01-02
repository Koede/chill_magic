// The moon that comes when it is asked (spell_moon.gd): a soft crescent in a halo, thin cloud passing over it, and under it
// a fall of silver light. UV runs over one tall card that turns to you but stays upright; the moon hangs near its top.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "magic_common.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.75, 0.85, 1.0);
uniform float power = 0.0;
uniform vec2 card = vec2(2.0, 3.0);      // metres
uniform float moon = 0.13;               // its radius
void vertex() {
	vec3 to = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	to.y = 0.0;
	to = normalize(to + vec3(0.0, 0.0, 1e-5));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(cross(vec3(0.0, 1.0, 0.0), to), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(to, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - 0.5) * card * vec2(1.0, -1.0);
	p.y -= card.y * 0.5 - card.x * 0.5;      // the moon at the middle of the card's top square
	float r = length(p);
	float aa = fwidth(r) + 0.002;
	float disc = 1.0 - smoothstep(moon - aa, moon + aa, r);
	float bite = smoothstep(moon * 0.92 - 0.012, moon * 0.92 + 0.045, length(p - vec2(moon * 0.5, moon * 0.18)) + 0.006 * mnoise(p * 90.0));
	float seas = mix(0.3, 0.9, smoothstep(0.3, 0.62, mfbm(p * 21.0 + 4.0))) * (0.75 + 0.35 * mnoise(p * 120.0));      // its seas and its rough bright land
	seas *= sqrt(max(1.0 - r * r / (moon * moon), 0.0)) * 0.35 + 0.65;
	float halo = exp(-r * 6.5) * 0.5 + exp(-pow((r - moon * 2.7) * 11.0, 2.0)) * 0.03;
	float veil = mfbm(p * vec2(3.0, 9.0) + vec2(TIME * 0.05, 0.0));
	float k = disc * (bite * seas * 0.95 + 0.035) + halo * (0.6 + 0.7 * veil);
	// the light falling from it: long soft shafts that widen and waver
	float down = clamp(-p.y / (card.y - card.x * 0.5), 0.0, 1.0);
	float wide = mix(0.1, card.x * 0.42, down);
	float u = p.x / wide;
	float shaft = exp(-u * u * 1.6) * smoothstep(0.0, 0.12, down) * pow(1.0 - down, 1.3);
	shaft *= 0.35 + 0.9 * mnoise(vec2(u * 4.0 + TIME * 0.1, TIME * 0.13)) * mnoise(vec2(u * 9.0 - TIME * 0.07, 4.0));
	k += shaft * 0.34;
	float side = smoothstep(0.5, 0.36, abs(UV.x - 0.5)) * smoothstep(0.0, 0.1, UV.y);
	ALBEDO = mheat(tint, k * 1.5) * power;
	ALPHA = clamp(k * 1.5, 0.0, 1.0) * side * clamp(power, 0.0, 1.0);
}
