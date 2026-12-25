// Wet sea-cave rock, painted by world position (no UVs, no pictures), with the green caustics that the water throws up
// onto the walls and roof (scripts/wing_seal_slip.gd).
shader_type spatial;
render_mode cull_disabled;
uniform vec3 dark : source_color = vec3(0.10, 0.13, 0.14);
uniform vec3 pale : source_color = vec3(0.34, 0.37, 0.34);
uniform vec3 weed : source_color = vec3(0.10, 0.22, 0.14);
uniform vec3 caustic : source_color = vec3(0.25, 0.85, 0.65);
uniform float glow = 0.11;
varying vec3 world;
float h31(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float ripple(vec2 p, float t) {
	p += vec2(sin(p.y * 1.7 + t), cos(p.x * 1.3 - t * 0.8)) * 0.55;
	float a = 1.0 - abs(sin(p.x * 2.1 + t * 0.6) + sin(p.y * 2.4 - t * 0.5)) * 0.5;
	return pow(clamp(a, 0.0, 1.0), 9.0);
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(world * 2.3) * 0.6 + noise(world * 9.0) * 0.3 + noise(world * 31.0) * 0.1;
	float strata = noise(vec3(world.x * 0.6, world.y * 5.0, world.z * 0.6));
	vec3 c = mix(dark, pale, clamp(n * 1.3 - 0.25 + (strata - 0.5) * 0.5, 0.0, 1.0));
	float tide = 1.0 - smoothstep(0.02, 0.5, world.y + (noise(world * 3.0) - 0.5) * 0.3);
	c = mix(c, weed, tide * step(2.9, world.z) * 0.85);
	c *= 1.0 - tide * 0.35;
	ALBEDO = c;
	ROUGHNESS = mix(0.85, 0.25, tide);
	float near = smoothstep(0.6, 4.2, world.z) * (1.0 - smoothstep(1.2, 3.4, world.y) * 0.55);
	vec2 q = vec2(world.x + world.z * 0.6, world.y + world.z * 0.7);
	float light = ripple(q * 2.3, TIME * 0.8) * (0.4 + 0.8 * noise(world * 1.4 + TIME * 0.2)) + ripple(q * 3.7 + 3.1, -TIME * 0.6) * 0.35;
	EMISSION = caustic * light * near * glow;
}
