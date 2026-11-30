// The flames behind the stove window.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float n = noise(uv * vec2(5, 4) - vec2(0, TIME * 2.2)) * 0.65 + noise(uv * 11.0 - vec2(0, TIME * 4.0)) * 0.35;
	float f = clamp((n - uv.y * 0.6) * 2.2, 0.0, 1.0) * clamp(1.6 - abs(uv.x - 0.5) * 3.2, 0.0, 1.0);
	ALBEDO = mix(vec3(0.9, 0.14, 0.01), vec3(1.0, 0.6, 0.18), f) * f * 2.0;
}
