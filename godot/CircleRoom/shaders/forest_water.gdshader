// The brook and the tarn: dark clear water with slow ripples, bright where it runs over stones.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.05, 0.16, 0.16);
uniform vec3 shallow : source_color = vec3(0.2, 0.36, 0.32);
uniform float flow = 0.5;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 1.6;
	float a = vnoise(p + vec2(0.0, -TIME * flow)) ;
	float b = vnoise(p * 2.1 + vec2(TIME * 0.2, -TIME * flow * 1.4));
	float r = a * 0.6 + b * 0.4;
	NORMAL_MAP = vec3(r, vnoise(p + 9.0), 1.0) * 0.5 + 0.25;
	NORMAL_MAP_DEPTH = 0.6;
	float edge = 1.0 - smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	vec3 c = mix(deep, shallow, edge * 0.8 + r * 0.25);
	float foam = smoothstep(0.78, 0.9, r) * 0.35 * flow;
	ALBEDO = c + vec3(foam);
	ALPHA = 0.8 - 0.25 * edge;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
}
