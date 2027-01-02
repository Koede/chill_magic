// A speck of dust. It is hardly there until light finds it: it shows where a sunbeam or a lamp reaches it, most of all with
// the light behind it, and winks as it turns. Never smaller than a pixel (it dims instead), never a blob at your nose.
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, ambient_light_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.86);
uniform float size = 0.0028;
uniform float glow = 0.05;
uniform float gain = 1.0;
varying float keep;
void vertex() {
	float seed = fract(float(INSTANCE_ID) * 0.61803);
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float w0 = size * (0.5 + 1.1 * seed * seed);
	float pixel = 2.0 * max(-at.z, 0.05) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float w = max(w0, pixel * 1.1);
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
	VERTEX = at + vec3(UV * 2.0 - 1.0, 0.0) * w;
	NORMAL = vec3(0.0, 0.0, 1.0);
	float wink = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TIME * (0.7 + 1.6 * seed) + seed * 40.0), 3.0);
	keep = COLOR.a * wink * clamp(w0 / w, 0.15, 1.0) * smoothstep(0.25, 0.9, -at.z) * smoothstep(9.0, 5.0, -at.z);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = tint;
	EMISSION = tint * glow;
	ROUGHNESS = 1.0;
	ALPHA = smoothstep(1.0, 0.15, r) * keep;
}
void light() {
	float behind = pow(max(dot(-VIEW, LIGHT), 0.0), 4.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.16 + 1.5 * behind) * gain;
}
