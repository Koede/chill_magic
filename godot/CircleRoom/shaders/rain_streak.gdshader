// A falling drop: a thread of water drawn along its own fall. Never thinner than a pixel (it fades instead, so the far rain
// is a soft veil and not a crawl of broken dots), clear of your nose, and lit: a lamp behind it makes it flare.
shader_type spatial;
render_mode skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform float width = 0.0032;
uniform float exposure_s = 0.034;      // how long the eye's shutter is open: the streak's length is the fall in that time
uniform float opacity = 0.55;
uniform float glow = 0.05;             // what it keeps in the dark
varying float keep;
void vertex() {
	vec3 vel = INSTANCE_CUSTOM.xyz;
	float size = INSTANCE_CUSTOM.w;
	vec3 head = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 along = (VIEW_MATRIX * vec4(vel, 0.0)).xyz * exposure_s;
	float dist = max(-head.z, 0.05);
	float w0 = width * (0.6 + 0.9 * size);
	float pixel = 2.0 * dist / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float w = max(w0, pixel * 0.9);
	vec3 mid = head - along * (1.0 - UV.y);
	vec3 side = cross(along, mid);
	side = length(side) > 0.00001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	VERTEX = mid + side * (UV.x - 0.5) * w * 2.0;
	NORMAL = normalize(-mid);
	keep = clamp(w0 / w, 0.12, 1.0) * smoothstep(0.5, 2.2, dist) * (0.55 + 0.45 * size);
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float body = (1.0 - x * x) * smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.94, UV.y);
	ALBEDO = vec3(0.74, 0.82, 0.92);
	EMISSION = vec3(0.6, 0.7, 0.85) * glow;
	ROUGHNESS = 1.0;
	ALPHA = opacity * keep * body;
}
void light() {
	float through = max(dot(-VIEW, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.1 + 1.6 * pow(through, 10.0));
}
