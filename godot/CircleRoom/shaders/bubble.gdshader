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
// A bubble nearer your eyes than near.x is not seen, and it is whole from near.y (metres; zero for none), so a cloud never
// billows into your face (FWI-132). strength fades all of them.
uniform vec2 near = vec2(0.0);
uniform float strength = 1.0;
varying float hue_seed;
varying vec3 world;
void vertex() {
	hue_seed = fract(sin(dot(vec2(float(INSTANCE_ID), 3.17), vec2(12.9898, 78.233))) * 43758.5453);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	// thin-film colour (FWI-132): the soap film is thicker at the bottom, where it drains, and swirls slowly across the
	// bubble, so bands of magenta, gold and green wander over it instead of one even fringe
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float swirl = sin(wn.x * 5.0 + TIME * 0.7 + hue_seed * 6.28) * 0.5 + sin(wn.z * 4.0 - wn.y * 3.0 - TIME * 0.45) * 0.5;
	float thick = 0.55 - 0.35 * wn.y + 0.18 * swirl + hue_seed * 0.3 + f * 0.9;
	vec3 film = 0.5 + 0.5 * cos(6.28318 * (thick * 1.6 + vec3(0.0, 0.33, 0.67)));
	film = mix(vec3(dot(film, vec3(0.333))), film, 1.35);      // a little richer than plain
	float band = 0.35 + 0.65 * f;
	ALBEDO = mix(vec3(1.0), clamp(film, 0.0, 1.0), band);
	// the window's light caught on the film: one bright point, and a fainter one low on the far side
	vec3 n = normalize(NORMAL);
	float glint = pow(max(dot(n, vec3(-0.42, 0.55, 0.72)), 0.0), 90.0) + 0.45 * pow(max(dot(n, vec3(0.45, -0.58, 0.68)), 0.0), 60.0);
	ALBEDO = mix(ALBEDO, vec3(1.0), clamp(glint, 0.0, 1.0));
	ALPHA = clamp(base_alpha + f * rim_alpha + glint * 0.75 + 0.05 * (0.5 + 0.5 * swirl), 0.0, 1.0) * strength;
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
	if (near.y > 0.0) {
		ALPHA *= smoothstep(near.x, near.y, distance(INV_VIEW_MATRIX[3].xyz, world));
	}
}
