shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Bath foam: a raft of many tiny bubbles. Soft white and slightly milky, a faint soap-film colour where the dome turns
// away from you, a thin bright rim, and a little darker where it sinks into the water. Never see-through enough to
// matter, never used as clothing (bubbles are decoration only, design bible section 20, row 42).
uniform float glow = 0.06;      // its own light: more for foam seen falling against a dim room
varying float seed;
varying float height;
varying float swirl;
void vertex() {
	seed = INSTANCE_CUSTOM.a + COLOR.a;
	height = VERTEX.y;
	swirl = VERTEX.x * 0.31 + VERTEX.z * 0.23 + VERTEX.y * 0.4;      // the film's colour runs across a patch
}
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	vec3 film = 0.5 + 0.5 * cos(6.28318 * (f * 1.2 + seed + swirl + TIME * 0.03 + vec3(0.0, 0.33, 0.67)));
	vec3 white = vec3(0.93, 0.95, 0.97) * mix(0.74, 1.0, smoothstep(0.0, 0.55, height));      // shaded where they crowd
	ALBEDO = mix(mix(white, film, 0.14), mix(white, film, 0.65), f);
	float glint = pow(max(dot(normalize(NORMAL), vec3(-0.42, 0.55, 0.72)), 0.0), 60.0);       // a wet point of light
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	ALPHA = mix(0.9, 0.62, f);
	EMISSION = white * glow + film * f * 0.07 + vec3(glint * 0.4);
}
