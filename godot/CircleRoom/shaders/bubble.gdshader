shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
// A soap bubble: nearly clear in the middle, a rainbow fringe at the rim (thin-film fresnel), hue drifting with height and time.
// Wynn's translucent rainbow bubbles and the drifting ones over the tub.
uniform float rim_power = 2.2;
uniform float rim_alpha = 0.75;
uniform float base_alpha = 0.04;
// Whose cloud this is: where she stands (xyz, her feet) and how wide the part of her is that the cloud leaves clear to see (w,
// metres; 0 for bubbles that are nobody's). A bubble between you and her is only a faint ring: the cloud stays thick round
// her and no longer hides her (FWI-151).
uniform vec4 her = vec4(0.0);
varying float hue_seed;
varying vec3 world;
void vertex() {
	hue_seed = fract(sin(dot(vec2(float(INSTANCE_ID), 3.17), vec2(12.9898, 78.233))) * 43758.5453);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 film = 0.5 + 0.5 * cos(6.28318 * (f * 1.4 + hue_seed + TIME * 0.05 + vec3(0.0, 0.33, 0.67)));
	ALBEDO = mix(vec3(1.0), film, f);
	ALPHA = clamp(base_alpha + f * rim_alpha, 0.0, 1.0);
	if (her.w > 0.0) {
		vec3 eye = INV_VIEW_MATRIX[3].xyz;
		vec2 to_her = her.xz - eye.xz;
		float far = max(length(to_her), 0.05);
		vec2 way = to_her / far;
		vec2 seen = world.xz - eye.xz;
		float along = max(dot(seen, way), 0.01);
		float aside = abs(seen.x * way.y - seen.y * way.x) * far / along;      // how far from her middle, at her distance
		float up = eye.y + (world.y - eye.y) * far / along - her.y;
		float over = (1.0 - smoothstep(her.w * 0.7, her.w * 1.25, aside)) * step(along, far + 0.05) * (1.0 - smoothstep(1.75, 1.9, up));
		ALPHA *= 1.0 - 0.8 * over;
	}
}
