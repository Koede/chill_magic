// The forest floor: vertex colour for moss, loam and the path, with a fine speckle of needles and leaves on top.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform float wet = 0.0;
varying vec3 wpos;
varying vec3 vcol;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vcol = COLOR.rgb;
}
void fragment() {
	float n = vnoise(wpos.xz * 1.7) * 0.5 + vnoise(wpos.xz * 5.3) * 0.3 + vnoise(wpos.xz * 17.0) * 0.2;
	float needles = step(0.86, hash(floor(wpos.xz * 9.0))) * 0.10;
	vec3 c = vcol * (0.82 + n * 0.36) + vec3(needles * 0.8, needles * 0.5, needles * 0.2);
	c *= 1.0 - 0.38 * wet;
	ALBEDO = pow(c, vec3(2.2));      // the paint is written as sRGB hex (art direction 2.2); ALBEDO is linear
	ROUGHNESS = 0.9 - 0.3 * wet;
}
