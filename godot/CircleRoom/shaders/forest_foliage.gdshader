// Trees, ferns, rocks, logs, mushrooms: vertex colour for the paint, vertex alpha for how much it sways.
shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
#include "res://shaders/forest_common.gdshaderinc"

uniform vec3 lying_log = vec3(17.0, 45.0, 2.7);      // the fallen giant (World.THROAT_Z0, Z1, half width): its grain runs along it
varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
// upright streaks, laid on from the two sides so they run down a trunk whichever way it faces
float streaks(vec3 p, vec3 n, float across, float along) {
	vec2 a = abs(n.xz) + 0.001;
	return (vn(vec2(p.z * across, p.y * along)) * a.x * a.x + vn(vec2(p.x * across, p.y * along)) * a.y * a.y) / dot(a, a);
}

void vertex() {
	vec3 c;
	float g;
	forest_vertex(VERTEX, NORMAL, COLOR, INSTANCE_CUSTOM, MODEL_MATRIX, c, g);
	vcol = c;
	vglow = g;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = vcol;
	// painted grain, so no surface reads as one flat card: furrowed bark on the browns and the mossed olives, a soft
	// mottle on leaf and stone. It fades out with distance before it can shimmer.
	float near = 1.0 - smoothstep(14.0, 34.0, length(VERTEX));
	float woody = smoothstep(-0.075, 0.02, vcol.r - vcol.g) * smoothstep(0.62, 0.5, vcol.r);
	if (near > 0.0) {
		vec3 p = wpos;
		vec3 n = wnrm;
		float across = 9.0;
		float deep = 1.0;
		if (wpos.z > lying_log.x && wpos.z < lying_log.y && abs(wpos.x) < lying_log.z) {
			p = wpos.xzy;      // broad wandering grain down the bore, gentle so it reads as wood and not as speed
			p.xz += vec2(vn(vec2(wpos.z * 0.7, wpos.y * 2.0)), vn(vec2(wpos.z * 0.6, wpos.x * 2.0))) * 0.16;
			n = wnrm.xzy;
			across = 4.0;
			deep = 0.55;
		}
		float ridge = streaks(p, n, across, 0.9);
		float furrow = smoothstep(0.42, 0.22, ridge);
		float plate = streaks(p, n, 3.2, 2.6);
		float mossy = smoothstep(0.55, 0.75, vn(wpos.xz * 1.3 + wpos.y * vec2(0.9, 1.7)));
		vec3 bark = c * (1.0 + deep * ((ridge - 0.5) * 0.55 + (plate - 0.5) * 0.3 - furrow * 0.28));
		bark = mix(bark, moss_col * (0.8 + 0.5 * plate), mossy * (deep < 1.0 ? 0.12 : 0.45));
		if (deep < 1.0) {
			// inside the giant: long split checks in the red rot, with a paler splinter lip along each
			float line = streaks(p, n, 5.5, 0.45);
			bark *= vec3(0.68, 0.6, 0.55);      // dim red rot: the bore is the dark before the clearing
			bark *= 1.0 - 0.3 * (1.0 - smoothstep(0.01, 0.04, abs(line - 0.45))) + 0.18 * (1.0 - smoothstep(0.02, 0.05, abs(line - 0.54)));
		}
		float speck = streaks(wpos, wnrm, 6.0, 6.0);
		vec3 leaf = c * (1.0 + (speck - 0.5) * 0.3);
		c = mix(c, mix(leaf, bark, woody), near);
	}
	c *= 1.0 - 0.32 * wet;
	ALBEDO = pow(c, vec3(2.2));      // vertex paint is sRGB hex (art direction 2.2); ALBEDO is linear
	ROUGHNESS = 0.7 - 0.25 * wet;
	EMISSION = vec3(0.31, 0.88, 0.71) * vglow * glow_at_night * 1.6;      // foxfire #4FE0B5 (F5)
	// the shadow side never drops to black (art direction 2.1): a little cool fill by day, so boughs seen from under
	// or edge-on are deep green, not holes cut in the picture
	EMISSION += (ALBEDO * 0.22 + vec3(0.003, 0.009, 0.010)) * (1.0 - glow_at_night);
}
