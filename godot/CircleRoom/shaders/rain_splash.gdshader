// Where a drop lands: a ring that runs out over the wet stone (UV2.x 0) and a little crown thrown up from it, turned to
// you (UV2.x 1). CUSTOM.xyz is the slope it landed on, .w its size; COLOR.a its age.
shader_type spatial;
render_mode skip_vertex_transform, blend_add, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform float opacity = 0.55;
uniform float glow = 0.05;
varying float age;
varying float keep;
varying float crown;
varying float seed;
void vertex() {
	age = clamp(COLOR.a, 0.0, 1.0);
	crown = UV2.x;
	vec3 n = INSTANCE_CUSTOM.xyz;
	n = length(n) > 0.1 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	float size = 0.6 + 0.8 * INSTANCE_CUSTOM.w;
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(sin(dot(at.xz, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 q = UV * 2.0 - 1.0;
	vec3 p;
	if (crown < 0.5) {
		vec3 t = normalize(cross(n, abs(n.x) < 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0)));
		vec3 b = cross(n, t);
		p = at + n * 0.006 + (t * q.x + b * q.y) * 0.085 * size;
	} else {
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		p = at + n * 0.004 + right * q.x * 0.05 * size + vec3(0.0, 1.0, 0.0) * UV.y * 0.085 * size;
	}
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float dist = -VERTEX.z;
	keep = smoothstep(13.0, 5.0, dist) * smoothstep(0.3, 0.9, dist);
}
void fragment() {
	float a = 0.0;
	if (crown < 0.5) {
		float r = length(UV * 2.0 - 1.0);
		float front = sqrt(age) * 0.72;
		float off = (r - front) / (0.05 + 0.07 * age);
		float inner = (r - front * 0.6) / 0.06;
		a = (exp(-off * off) + 0.4 * exp(-inner * inner)) * (1.0 - age) * 0.5 * smoothstep(1.0, 0.9, r);
	} else {
		float t = age * 1.25;
		for (int i = 0; i < 5; i++) {      // the beads it throws, each on its own arc
			float k = (float(i) - 2.0) / 2.0 + (fract(seed * 17.0 + float(i) * 0.37) - 0.5) * 0.4;
			float up = (2.3 + 1.1 * fract(seed * 31.0 + float(i) * 0.61)) * t - 3.2 * t * t;
			vec2 d = vec2((UV.x * 2.0 - 1.0) - k * t * 0.85, (UV.y - up) * 1.7);
			a += smoothstep(0.13, 0.03, length(d)) * step(0.0, up);
		}
		a = min(a, 1.0) * (1.0 - age * age);
	}
	ALBEDO = vec3(0.78, 0.85, 0.94);
	EMISSION = vec3(0.6, 0.7, 0.85) * glow;
	ROUGHNESS = 1.0;
	ALPHA = a * keep * opacity;
}
void light() {
	float through = max(dot(-VIEW, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.3 + 0.8 * pow(through, 6.0));
}
