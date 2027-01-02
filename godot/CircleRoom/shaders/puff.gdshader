// One puff of smoke or steam, turned to you: a ball of it rather than a disc, so the light that reaches it falls on one side
// and comes through the other; torn at the edge, more as it gets older; melting into whatever it drifts against.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
#include "res://shaders/fx_noise.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.8, 0.82, 0.85, 0.4);
uniform float wispy = 0.5;       // 0 thick smoke, 1 steam that is mostly gaps
uniform float glow = 0.0;        // what it keeps in the dark
uniform float soft = 0.25;       // metres over which it melts into a wall
uniform float through = 1.2;     // how brightly a light behind it shows
varying flat float seed;
varying float age;
void vertex() {
	seed = fx_h(vec2(float(INSTANCE_ID), 17.0));
	age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	float s = length(MODEL_MATRIX[0].xyz);
	float turn = seed * 6.2831853 + INSTANCE_CUSTOM.x + TIME * (seed - 0.5) * 0.25;
	mat4 spin = mat4(vec4(cos(turn), sin(turn), 0.0, 0.0), vec4(-sin(turn), cos(turn), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]) * spin;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX) / max(s, 0.0001);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r2 = dot(q, q);
	vec2 at = q * 1.25 + seed * 31.0;
	float warp = fx_fbm(at + vec2(0.0, TIME * 0.12));
	float n = fx_fbm(at * 1.5 + warp * 1.2 - vec2(0.0, TIME * 0.18));
	float ridge = 1.0 - abs(n * 2.0 - 1.0) * 1.6;
	float ball = max(1.0 - r2, 0.0);
	float torn = mix(n, ridge * n * 1.5, wispy);
	float d = ball * (0.75 + 0.5 * torn) - (1.0 - torn) * mix(0.35, 0.85, wispy) * (0.6 + 0.6 * age);
	d = smoothstep(0.0, 0.55, d) * smoothstep(0.0, 0.25, ball);
	float raw = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	vec4 b = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float gap = VERTEX.z - b.z / b.w;
	vec3 bump = vec3(q.x, -q.y, sqrt(ball) + 0.25) + vec3(warp - 0.5, n - 0.5, 0.0) * 0.9;
	NORMAL = normalize(bump);
	ALBEDO = tint.rgb * COLOR.rgb * (0.82 + 0.3 * n);
	EMISSION = tint.rgb * COLOR.rgb * glow;
	ROUGHNESS = 1.0;
	ALPHA = clamp(d * tint.a * COLOR.a, 0.0, 1.0) * clamp(gap / soft, 0.0, 1.0) * smoothstep(0.12, 0.5, -VERTEX.z);
}
void light() {
	float front = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
	float behind = pow(max(dot(-VIEW, LIGHT), 0.0), 5.0) * (1.0 - ALPHA * 0.6);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (front * front * 0.32 + behind * through * 0.5);
}
