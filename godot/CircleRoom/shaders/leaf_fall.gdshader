// A leaf coming down: a real one's outline and veins, curled along its midrib, turning over as it rocks, with the sun coming
// through it. No two are the same colour.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/fx_noise.gdshaderinc"
uniform vec3 young : source_color = vec3(0.62, 0.50, 0.12);
uniform vec3 old : source_color = vec3(0.52, 0.23, 0.08);
varying flat float seed;
void vertex() {
	seed = fx_h(vec2(float(INSTANCE_ID), 5.0));
	vec2 p = UV * 2.0 - 1.0;
	float t = TIME * (0.9 + seed * 1.3) + seed * 60.0;
	vec3 v = vec3(p.x * 0.8, 0.0, p.y) * 0.034 * (0.7 + 0.7 * seed);
	v.y += abs(p.x) * 0.009 - p.y * p.y * 0.006;
	float a = sin(t * 1.7) * 0.9, b = t * 0.8 + cos(t) * 0.7, c = cos(t * 1.3 + 2.0) * 0.8;
	mat3 rx = mat3(vec3(1, 0, 0), vec3(0, cos(a), sin(a)), vec3(0, -sin(a), cos(a)));
	mat3 ry = mat3(vec3(cos(b), 0, -sin(b)), vec3(0, 1, 0), vec3(sin(b), 0, cos(b)));
	mat3 rz = mat3(vec3(cos(c), sin(c), 0), vec3(-sin(c), cos(c), 0), vec3(0, 0, 1));
	mat3 r = ry * rx * rz;
	VERTEX = r * v;
	NORMAL = r * normalize(vec3(-sign(p.x) * 0.35, 1.0, 0.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float y = p.y * 0.5 + 0.5;
	float teeth = abs(fract(y * 11.0) - 0.5) * 0.10;
	float half_ = 1.35 * pow(y, 0.55) * pow(max(1.0 - y, 0.0), 0.85) + teeth * (1.0 - y) - 0.02;
	float stem = step(abs(p.x), 0.05) * step(y, 0.14);
	if (abs(p.x) > half_ && stem < 0.5) discard;
	float rib = smoothstep(0.06, 0.0, abs(p.x));
	float vein = smoothstep(0.12, 0.0, abs(fract(y * 6.0 - abs(p.x) * 1.4) - 0.5)) * 0.5;
	float blot = fx_fbm(p * 3.0 + seed * 20.0);
	vec3 c = mix(young, old, clamp(seed * 1.2 + (blot - 0.5) * 0.9, 0.0, 1.0));
	c *= 0.75 + 0.45 * blot;
	c = mix(c, c * 1.45 + 0.03, max(rib, vein) * 0.6);
	ALBEDO = c;
	BACKLIGHT = c * vec3(0.9, 0.75, 0.3) * (1.0 - 0.5 * rib);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
