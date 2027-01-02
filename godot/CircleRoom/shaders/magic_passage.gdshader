// Going through a magic door (great_stair.gd): threads of light rush in from the edges of your sight, close to white in the
// middle, and draw off again on the other side. `k` is how far it has closed (0 to 1).
shader_type canvas_item;
render_mode unshaded;
#include "magic_common.gdshaderinc"
uniform float k = 0.0;
uniform float aspect = 1.6;
uniform vec3 tint : source_color = vec3(0.55, 0.76, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) + 0.7 * k * (1.0 - min(r, 1.0));
	vec2 dir = vec2(cos(a), sin(a));
	float far = log(max(r, 0.02));
	float t1 = mnoise(dir * 9.0 + vec2(far * 1.4 + TIME * 2.6, 0.0));
	float t2 = mnoise(dir * 21.0 + vec2(far * 2.2 + TIME * 4.2, 5.0));
	float threads = pow(t1, 4.0) * 1.4 + pow(t2, 6.0) * 1.8;
	float edge = mix(1.9, -0.3, k);      // the light closes from the edges to the middle
	float veil = smoothstep(edge, edge + 0.9, r + 0.25 * (mfbm(dir * 2.0 + TIME * 0.5) - 0.5));
	float reach = smoothstep(edge - 0.7, edge + 0.3, r);
	float heart = exp(-r * r * 5.0) * smoothstep(0.35, 0.95, k);
	float all = clamp(veil + threads * reach + heart, 0.0, 1.0);
	vec3 c = mix(tint * (0.45 + threads), vec3(0.93, 0.96, 1.0), smoothstep(0.55, 1.0, k) * 0.8 + heart * 0.5);
	COLOR = vec4(c, max(all * smoothstep(0.0, 0.1, k), smoothstep(0.88, 1.0, k)));
}
