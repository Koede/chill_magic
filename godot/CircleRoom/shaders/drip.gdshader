// A drip from a ceiling or a gargoyle: a bead that lets go and draws out as it gains speed.
shader_type spatial;
render_mode skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying float keep;
void vertex() {
	float age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	float s = 0.0035;
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 side = normalize(cross(up, at));
	VERTEX = at + side * (UV.x - 0.5) * 2.0 * s + up * (0.5 - UV.y) * (s * 2.4 + 0.11 * age);
	NORMAL = normalize(side * (UV.x - 0.5) * 1.6 + normalize(-at) * 0.6);
	keep = COLOR.a;
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0, y = UV.y;
	float w = pow(y, 0.6) * smoothstep(1.0, 0.88, y);
	float b = smoothstep(w, w * 0.6, x);
	float rim = smoothstep(0.3, 1.0, x / max(w, 0.01));
	ALBEDO = vec3(0.06, 0.07, 0.08);
	EMISSION = vec3(0.0);
	ROUGHNESS = 0.04;
	SPECULAR = 0.6;
	ALPHA = b * keep * mix(0.28, 0.75, rim);
}
