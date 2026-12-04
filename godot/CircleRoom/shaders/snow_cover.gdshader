// Snow lying on whatever faces the sky, laid over a thing's own material (GeometryInstance3D.material_overlay), so the
// garden's cedars, walls and paths and the headland outside the circle room's windows whiten in winter (scripts/weather.gd).
// cover 0 is none; at 1 everything that faces up is white, steep faces keep a dusting in their hollows.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform float cover : hint_range(0.0, 1.0) = 0.5;
uniform float lift = 0.006;          // metres off the surface it lies on, so the two never fight
uniform float grain = 1.6;           // drifts and bare patches, per metre
uniform vec3 tint : source_color = vec3(0.90, 0.93, 0.98);
varying vec3 wn;
varying vec3 wp;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }

void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX += NORMAL * lift;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float up = normalize(wn).y;
	float n = fbm(wp.xz * grain + wp.y * 0.3);
	float need = mix(1.05, 0.15, cover);                  // how far up a face must look to hold snow
	float a = smoothstep(need, need + 0.22, up + (n - 0.5) * 0.45);
	a *= smoothstep(0.0, 0.12, cover);
	float sparkle = step(0.995, h21(floor(wp.xz * 90.0) + floor(wp.y * 90.0)));
	ALBEDO = tint * (0.94 + 0.08 * n);
	ROUGHNESS = 0.82 - 0.4 * sparkle;
	SPECULAR = 0.35 + 0.6 * sparkle;
	ALPHA = clamp(a, 0.0, 1.0) * 0.96;
}
