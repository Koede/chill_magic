// Outside the windows: an evening sky and sea, rain falling past, drops running down the pane.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 world;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float streaks(vec2 uv, float n, float speed) {
	vec2 g = vec2(uv.x * n, uv.y * n * 0.18 + TIME * speed);
	float col = floor(g.x);
	g.y += hash(vec2(col, n)) * 7.0;
	float here = step(0.78, hash(vec2(col, floor(g.y))));
	return here * smoothstep(0.12, 0.0, abs(fract(g.x) - 0.5)) * fract(g.y) * (1.0 - fract(g.y)) * 4.0;
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(world - CAMERA_POSITION_WORLD);
	vec3 low = vec3(0.10, 0.14, 0.20), high = vec3(0.012, 0.022, 0.05), sea = vec3(0.004, 0.009, 0.015);
	vec3 c = mix(low, high, clamp(d.y * 2.5, 0.0, 1.0));
	c = mix(mix(sea, low * 0.45, clamp(1.0 + d.y * 12.0, 0.0, 1.0)), c, smoothstep(-0.03, 0.0, d.y));
	vec2 sky = vec2(atan(d.x, d.z) * 3.0, d.y * 3.0);
	float r = streaks(sky, 22.0, 3.2) * 0.04 + streaks(sky + 3.1, 41.0, 4.5) * 0.025 + streaks(vec2(world.x + world.z, world.y), 38.0, 0.55) * 0.035;
	ALBEDO = c + vec3(0.8, 0.9, 1.0) * r;
}
