// A lit window seen from outside: arched or square, mullions and a lead-light grid, the colour of whatever lamp is
// behind it (the instance colour; alpha 0 is a dark pane that holds a little of the sky). `glow` follows the hour.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform float glow = 1.0;
uniform float time_k = 0.0;
uniform vec3 sky : source_color = vec3(0.05, 0.07, 0.14);
varying vec4 col;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() { col = COLOR; }
void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float px = p.x - 0.5;
	if (p.y > 0.72) {
		float ay = (p.y - 0.72) / 0.28;
		if (length(vec2(px * 2.0, ay)) > 1.0) { discard; }
	}
	float bar = max(step(abs(px), 0.035), step(abs(p.y - 0.42), 0.025));
	bar = max(bar, max(step(0.93, abs(px) * 2.0), step(p.y, 0.04)));
	float grid = max(step(abs(fract(p.x * 4.0) - 0.5), 0.02), step(abs(fract(p.y * 5.0) - 0.5), 0.02)) * 0.35;
	float seed = h21(floor(vec2(col.r * 91.0, col.g * 57.0)));
	float flick = 0.92 + 0.08 * sin(TIME * (1.5 + seed * 3.0) + seed * 40.0) * (0.5 + 0.5 * sin(TIME * 0.31 + seed * 9.0));
	vec3 lit = col.rgb * glow * flick * (1.0 - 0.3 * grid) * (0.8 + 0.4 * p.y);
	vec3 dark = sky * (0.5 + 0.8 * p.y) * (1.0 - 0.4 * grid);
	vec3 c = mix(dark, lit, step(0.5, col.a));
	c = mix(c, vec3(0.02, 0.018, 0.016), bar * 0.92);
	ALBEDO = c;
}
