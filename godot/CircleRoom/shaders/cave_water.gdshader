// The water under the boathouse: clear teal with the daylight outside coming up through it in moving nets
// (scripts/wing_seal_slip.gd). It lifts and settles with the sea beyond the piles.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
#include "res://shaders/water_common.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.02, 0.16, 0.17);
uniform vec3 lit : source_color = vec3(0.16, 0.72, 0.56);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world.xz;
	vec3 v = normalize(CAMERA_POSITION_WORLD - world);
	vec2 g = wc_still(p, TIME, 1.3) + wc_still(p * 0.35 + 5.0, TIME * 0.6, 0.8);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	float well = exp(-length((p - vec2(3.5, 4.6)) * vec2(0.55, 1.0)));
	vec2 under = p - v.xz / max(v.y, 0.25) * 0.5 + g * 0.6;      // the nets lie below the surface and shift as you move
	float web = wc_caustic(under * 2.6, TIME * 0.8);
	ALBEDO = deep * 0.7;
	EMISSION = lit * (well * 0.24 + web * (0.05 + well * 0.3)) * (1.0 - f);
	ROUGHNESS = 0.05;
	SPECULAR = 0.3;
	ALPHA = mix(0.78, 0.97, f);
}
