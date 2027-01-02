// One flake, turned to you: a soft clump for the far ones, six-armed when it drifts close. Lit by the lamps it falls past.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform float glow = 0.12;
varying vec2 kind;
varying float keep;
void vertex() {
	kind = INSTANCE_CUSTOM.xy;
	float s = 0.016 + 0.022 * INSTANCE_CUSTOM.x;
	float turn = INSTANCE_CUSTOM.y * 6.28 + TIME * (INSTANCE_CUSTOM.x - 0.5) * 2.0;
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float pixel = 2.0 * max(-at.z, 0.05) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float w = max(s, pixel * 1.3);
	mat2 m = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX = at + vec3(m * (UV * 2.0 - 1.0) * w, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
	keep = COLOR.a * INSTANCE_CUSTOM.w * clamp(s * s / (w * w), 0.2, 1.0) * smoothstep(0.25, 1.0, -at.z);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float arms = pow(abs(cos(atan(q.y, q.x) * 3.0)), 6.0);
	float star = smoothstep(1.0, 0.2, r) * mix(0.35, 1.0, arms) + smoothstep(0.35, 0.0, r);
	float clump = pow(max(1.0 - r, 0.0), 1.3) * 1.3;
	ALBEDO = vec3(0.93, 0.95, 1.0);
	EMISSION = vec3(0.8, 0.87, 1.0) * glow;
	ROUGHNESS = 1.0;
	ALPHA = clamp(mix(clump, star, step(0.6, kind.x)), 0.0, 1.0) * keep * 0.9 * step(r, 1.0);
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.25; }
