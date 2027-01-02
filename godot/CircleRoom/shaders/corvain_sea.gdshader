// The sea you can walk down to (Corvain's harbour, the boathouse): the same swell as the castle's far sea, with the bottom
// showing through the shallows, bent and greening as it deepens, foam washing at whatever stands in it, and white caps in a
// blow. The real sun and moon light it. Driven by wing_corvain.gd (the hour and the weather).
// Not drawn where a boat's hull has marked the stencil (hull_mask.gdshader), so the inside of a floating boat is dry.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx, fog_disabled, ambient_light_disabled, shadows_disabled;
stencil_mode read, compare_not_equal, 1;
#include "res://shaders/water_common.gdshaderinc"
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.30, 0.62, 0.64);
uniform vec3 deep : source_color = vec3(0.07, 0.30, 0.32);
uniform float scale = 1.0;         // over 1: a smaller, tighter sea, for sheltered water
uniform float strength = 0.55;     // how much wind is on it
uniform float foam = 0.0;          // 0 calm to 1 white-capped
uniform vec3 haze : source_color = vec3(0.6, 0.67, 0.73);      // the sky low down over the sea
uniform float glint = 0.0;         // moonlight on the swell, 0 by day to 1 at night
uniform float storm = 0.0;
uniform float clear = 2.2;         // metres down you can see
uniform float haze_from = 160.0;
uniform float haze_to = 2200.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float eye_depth(vec2 uv, mat4 inv) {
	float raw = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	vec4 b = inv * vec4(uv * 2.0 - 1.0, raw, 1.0);
	return -b.z / b.w;
}
void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 v = -to / dist;
	float wind = clamp(strength * 0.42 + storm * 0.25, 0.0, 1.0);
	float px = dist * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) / max(sqrt(abs(v.y)), 0.12);
	vec2 slope;
	float crest, var, height;
	wc_sea(wp.xz * scale, TIME, wind, 0.6, px * scale, slope, crest, var, height);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	if (v.y < 0.0) n = -n;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = wc_fresnel(max(dot(n, v), 0.02), var);
	// the bottom, seen through the surface: bent by it, and going green and then dark with the water in the way
	float here = -VERTEX.z;
	vec2 bend = SCREEN_UV + NORMAL.xy * vec2(1.0, -1.0) * 0.06 * clamp(eye_depth(SCREEN_UV, INV_PROJECTION_MATRIX) - here, 0.0, 1.0) / max(here * 0.25, 1.0);
	float through = eye_depth(bend, INV_PROJECTION_MATRIX) - here;
	if (through < 0.0) { bend = SCREEN_UV; through = eye_depth(bend, INV_PROJECTION_MATRIX) - here; }
	float path = clamp(through, 0.0, 400.0) * dist / max(here, 0.01);          // metres of water along your look
	float down = path * abs(v.y);                           // and straight down
	vec3 pass = exp(-path / clear * vec3(1.9, 0.75, 0.62));
	vec3 bed = textureLod(screen_tex, bend, clamp(path * 0.5, 0.0, 3.0)).rgb;
	bed *= 1.0 + 1.4 * wc_caustic(wp.xz * 1.3, TIME * 0.7) * exp(-down * 0.5) * smoothstep(0.02, 0.3, down) * (1.0 - glint) * (1.0 - storm) * smoothstep(40.0, 8.0, dist);
	vec3 low = haze;
	vec3 high = haze * vec3(0.42, 0.5, 0.62);
	vec3 r = reflect(-v, n);
	vec3 sky = mix(low, high, pow(clamp(abs(r.y) + sqrt(var) * 0.8, 0.0, 1.0), 0.55));
	float bright = dot(haze, vec3(0.3, 0.5, 0.2));
	vec3 body = mix(deep, shallow, clamp(0.25 + crest * 2.5, 0.0, 1.0)) * bright * 0.5;
	// foam: the wash round rocks, piles and the shore, in and out with the swell, and the white caps further out
	float surge = clamp(0.3 + 0.16 * sin(TIME * 0.75 + wp.x * 0.13 + wp.z * 0.09) + 0.2 * height + 0.12 * storm, 0.1, 0.75);
	float wash = smoothstep(surge, surge * 0.15, down) * smoothstep(-0.01, 0.03, down) * smoothstep(90.0, 30.0, dist);
	float cap = smoothstep(0.06, 0.28, crest * 1.5 + 0.4 * (wc_fbm(wp.xz * 0.07 * scale + TIME * 0.03) - 0.5) + 0.06 * storm) * foam;
	float near = smoothstep(1.4, 0.15, px);
	float white = max(wash * wc_lace(wp.xz * 2.2, TIME, 0.35 + 0.6 * wash), cap * mix(0.5, wc_lace(wp.xz * 0.9, TIME, 0.35 + 0.6 * cap), near));
	white = clamp(white, 0.0, 0.92);
	float far_ = smoothstep(haze_from, haze_to, dist);
	vec3 lit = mix(bed * pass + body * (1.0 - pass), sky, f);
	lit += vec3(0.42, 0.52, 0.78) * glint * 0.05 * (0.4 + f);
	EMISSION = mix(lit * (1.0 - white), haze, far_ * 0.75);
	ALBEDO = mix(shallow * 0.10 * (1.0 - pass.g), vec3(0.85, 0.88, 0.9), white) * (1.0 - far_ * 0.75);
	EMISSION += vec3(0.85, 0.88, 0.9) * white * bright * 0.55 * (1.0 - far_ * 0.75);      // foam takes the sky's light too
	ROUGHNESS = mix(clamp(pow(2.0 * var, 0.25), 0.08, 1.0), 0.9, white);
	SPECULAR = 0.25;
	METALLIC = 0.0;
	ALPHA = smoothstep(0.0, 0.02, down);      // the water's edge dies away on the stone without a cut line
}
