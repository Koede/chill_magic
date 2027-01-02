// The forest's wet hollows: black peat water with the trees and the sky lying in it, duckweed gathered at the rim, and the
// rain's rings when it gets through the canopy. (pond.gdshader, darker, with its own skin.)
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
#include "res://shaders/water_common.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.035, 0.05, 0.04);
uniform vec3 shallow : source_color = vec3(0.16, 0.14, 0.08);      // peat brown, where it thins over the mud
uniform vec3 weed : source_color = vec3(0.27, 0.36, 0.12);
uniform float rain = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec2 g = wc_still(wp.xz, TIME, 0.35) * clamp(1.0 - dist * 0.03, 0.2, 1.0);
	if (rain > 0.01 && dist < 18.0) g += wc_rings(wp.xz, TIME, rain * 0.7) * smoothstep(18.0, 7.0, dist);
	float rim = smoothstep(0.55, 0.98, length(UV - vec2(0.25, 0.75)) * 4.0);      // (the top of a cylinder keeps its picture in that corner)
	// duckweed: rafts of pinhead leaves, thick at the rim, open in the middle
	float raft = smoothstep(0.52, 0.6, wc_fbm(wp.xz * 1.1 + 3.0) + 0.3 * rim - 0.05);
	vec2 leaf = fract(wp.xz * 55.0) - 0.5;
	float one = wc_h21(floor(wp.xz * 55.0));
	float grain = mix(smoothstep(0.5, 0.35, length(leaf + (one - 0.5) * 0.3)), 0.8, clamp(dist * 0.12, 0.0, 1.0));
	float w = raft * step(0.12, one) * grain;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, vec3(0.0, 1.0, 0.0), w), 0.0)).xyz);
	ALBEDO = mix(mix(deep, shallow, rim * 0.7), weed * (0.6 + 0.6 * one), w);
	ROUGHNESS = mix(0.04, 0.6, w);
	SPECULAR = mix(0.3, 0.4, w);
	ALPHA = mix(0.93, 1.0, w) - 0.35 * rim * (1.0 - w);
}
