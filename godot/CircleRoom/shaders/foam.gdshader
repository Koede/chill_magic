shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Bath foam: a raft of many tiny bubbles. Soft white and slightly milky, a faint soap-film colour where the dome turns
// away from you, a thin bright rim, and a little darker where it sinks into the water. Never see-through enough to
// matter, never used as clothing (bubbles are decoration only, design bible section 20, row 42).
uniform float glow = 0.06;      // its own light: more for foam seen falling against a dim room
varying float seed;
varying float height;
void vertex() {
	seed = INSTANCE_CUSTOM.a + COLOR.a;
	height = VERTEX.y;
}
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	vec3 film = 0.5 + 0.5 * cos(6.28318 * (f * 1.2 + seed + TIME * 0.03 + vec3(0.0, 0.33, 0.67)));
	vec3 white = vec3(0.93, 0.95, 0.97) * mix(0.82, 1.0, smoothstep(0.0, 0.6, height));
	ALBEDO = mix(white, mix(white, film, 0.35), f);
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	ALPHA = mix(0.9, 0.55, f);
	EMISSION = white * glow;
}
