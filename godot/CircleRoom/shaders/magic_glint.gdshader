// A glint on a small thing that is worth a look: for most of the time nothing at all, then for half a breath a fine star
// crosses it, as the light does on a turned edge. Each keeps its own time, from where it stands. `eager` makes them come
// quickly (the finding charm, discover.gd).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.58);
uniform float power = 1.0;
uniform float eager = 0.0;
varying flat float k;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	float seed = fract(dot(MODEL_MATRIX[3].xyz, vec3(3.17, 5.31, 7.73)));
	float every = mix(5.5 + 3.0 * seed, 1.3 + 0.6 * seed, eager);
	float u = fract(TIME / every + seed) * every;      // seconds into this turn
	k = smoothstep(0.0, 0.18, u) * smoothstep(0.75, 0.2, u);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = k * 0.5 - 0.25;      // it turns a little as it passes
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float r = length(p);
	vec2 q = abs(p);
	float arms = exp(-q.x * 46.0) * pow(max(1.0 - q.y, 0.0), 4.0) + exp(-q.y * 46.0) * pow(max(1.0 - q.x, 0.0), 4.0) * 0.7;
	float heart = exp(-r * r * 120.0);
	float v = (arms * 1.1 + heart * 0.7 + pow(max(1.0 - r, 0.0), 4.0) * 0.12) * k;
	ALBEDO = (tint * v * 1.8 + vec3(1.0) * heart * k * 0.6) * power;
	ALPHA = clamp(v * 1.5 * power, 0.0, 1.0);
}
