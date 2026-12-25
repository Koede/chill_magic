// Drifting ground mist: a flat soft sheet that fades near the eye so you walk into it rather than through a card.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.7, 0.78, 0.82);
uniform float density = 0.5;
uniform vec2 drift = vec2(0.03, 0.012);
uniform float seed = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 q = UV * 5.0 + vec2(seed * 13.0) + drift * TIME * 20.0;
	float n = vnoise(q) * 0.55 + vnoise(q * 2.3 + 7.0) * 0.3 + vnoise(q * 5.0) * 0.15;
	float r = length(UV - 0.5) * 2.0;
	float fall = smoothstep(1.0, 0.25, r);
	float near = smoothstep(2.5, 9.0, length(VERTEX));
	// melt into the ground and trunks it crosses, and thin out seen edge-on: no ruled lines across the picture
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / 1.4, 0.0, 1.0);
	float flatness = smoothstep(0.02, 0.22, abs(dot(normalize(VIEW), NORMAL)));
	ALBEDO = tint;
	ALPHA = clamp(smoothstep(0.3, 0.85, n) * fall * near * density * soft * flatness, 0.0, 0.7);
}
