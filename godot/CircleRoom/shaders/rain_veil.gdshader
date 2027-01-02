// The rain you cannot pick out drop by drop: three veils of it at 16, 27 and 46 m, each hidden by whatever stands nearer
// than it does, thickening and thinning as the squalls cross. One box round the eye; the far rain is drawn in the glass
// of it from the way you look, so it costs the same however much of it there is.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float amount = 0.0;
uniform vec3 tint : source_color = vec3(0.6, 0.66, 0.74);
uniform vec2 wind = vec2(1.6, 0.5);
varying vec3 world;
float h11(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float raw = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 b = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw * 2.0 - 1.0, 1.0);
#else
	vec4 b = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
#endif
	float behind = length(b.xyz / b.w);
	vec3 d = normalize(world - CAMERA_POSITION_WORLD);
	float flat_ = max(length(d.xz), 0.05);
	float az = atan(d.x, d.z);
	float lean = dot(wind, vec2(cos(az), -sin(az))) * 0.09;
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float dist = 16.0 * pow(1.7, fi);
		float y = d.y / flat_ * dist;                                // metres up or down at that veil
		float across = az * dist + lean * y * 1.0;                   // metres round it, leaning with the wind
		float cell = 0.16 + 0.05 * fi;
		float id = floor(across / cell);
		float r = h11(id + fi * 57.0);
		float x = fract(across / cell) - 0.5 - (r - 0.5) * 0.6;
		float fall = (y + TIME * (9.0 + 3.5 * r)) / (1.5 + 1.3 * r) + r * 37.0;
		float drop = fract(fall);
		float alive = step(h11(floor(fall) * 3.7 + id), 0.55);
		float wide = max(0.035, fwidth(across / cell) * 0.8);
		float line = smoothstep(wide, 0.0, abs(x)) * smoothstep(0.0, 0.1, drop) * smoothstep(0.42, 0.25, drop) * alive * (0.035 / wide);
		// whole turns only, so the squalls meet themselves behind you without a seam
		float squall = 0.6 + 0.22 * sin(az * 2.0 + TIME * 0.11 + fi * 2.1) + 0.2 * sin(az * 5.0 - TIME * 0.17 + fi * 4.0) + 0.12 * sin(az * 11.0 + TIME * 0.29 + fi);
		float seen = smoothstep(dist - 1.5, dist + 2.0, behind);
		a += (line * 0.34 + 0.035 * squall * (1.0 + fi * 0.5)) * squall * seen;
	}
	float pole = 1.0 - smoothstep(0.55, 0.9, abs(d.y));      // straight up and straight down the veils would pinch to a point
	ALBEDO = tint;
	ALPHA = clamp(a * amount * pole, 0.0, 0.6);
}
