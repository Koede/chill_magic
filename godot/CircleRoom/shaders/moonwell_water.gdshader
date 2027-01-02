// The Moonwell's still pool: deep dark water that is mostly reflection. Two slow sets of ripples (summed analytic
// waves, so the normal is exact, not a painted map) break up the sky and the dome in it; rain adds rings that spread
// from random points. Fresnel and the sky's own radiance do the rest (no screen tricks).
shader_type spatial;
render_mode cull_back;
#include "res://shaders/water_common.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.012, 0.02, 0.035);
uniform float rain = 0.0;        // 0 still, 1 a storm of rings
uniform float stir = 0.35;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wc_still(wpos.xz, TIME, stir) + (rain > 0.01 ? wc_rings(wpos.xz, TIME, rain) : vec2(0.0));
	vec3 nw = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = deep;
	ROUGHNESS = 0.03;
	METALLIC = 0.0;
	SPECULAR = 0.65;
}
