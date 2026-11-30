shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
// A soap bubble: nearly clear in the middle, a rainbow fringe at the rim (thin-film fresnel), hue drifting with height and time.
// Wynn's translucent rainbow bubbles and the drifting ones over the tub.
uniform float rim_power = 2.2;
uniform float rim_alpha = 0.75;
uniform float base_alpha = 0.04;
varying float hue_seed;
void vertex() { hue_seed = fract(sin(dot(vec2(float(INSTANCE_ID), 3.17), vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 film = 0.5 + 0.5 * cos(6.28318 * (f * 1.4 + hue_seed + TIME * 0.05 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(vec3(1.0), film, f);
	ALPHA = clamp(base_alpha + f * rim_alpha, 0.0, 1.0);
}
