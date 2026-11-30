shader_type spatial;
// Clothes painted on a body (scripts/own_body.gd): where the vertex colour is opaque it is cloth, solid and matt;
// where it is clear the skin texture shows.
render_mode cull_back;

uniform sampler2D skin : source_color, hint_default_white;

void fragment() {
	vec3 cloth = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	float covered = step(0.5, COLOR.a);
	ALBEDO = mix(texture(skin, UV).rgb, cloth, covered);
	ROUGHNESS = mix(0.8, 1.0, covered);
}
