// The library's enchanted sky panel down the middle of the barrel vault (web/library/index.html vaultSky): it used to be a
// painted field of clear stars in every weather. Now it shows the sky over the castle as it is (scripts/weather.gd):
// stars on a clear night, cloud drifting over a rainy one, lightning in a storm, the silver of a wet day, golden hour,
// dawn, and snow falling past it in winter. Drawn on a copy of the vault's own mesh, only where its pictures had the panel.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque, world_vertex_coords;

uniform float u0 = 0.38;             // the panel's edges across the vault's own picture
uniform float u1 = 0.62;
uniform float drop = 0.012;          // metres below the vault, toward the room
uniform float night = 1.0;           // the parts of the day, together about 1
uniform float dawn = 0.0;
uniform float day = 0.0;
uniform float gold = 0.0;
uniform float cloud = 0.6;
uniform float rain = 0.6;
uniform float flash = 0.0;
uniform float flakes = 0.0;          // snow falling
uniform float moon = 0.6;
uniform float bright = 1.0;
varying vec2 at;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }

void vertex() {
	VERTEX.y -= drop;
	at = VERTEX.xz;
}

void fragment() {
	if (UV.x < u0 || UV.x > u1) { discard; }
	float across = (UV.x - u0) / (u1 - u0);                  // 0 to 1 over the panel
	vec2 p = at * 0.22;
	// the sky's own colour, overhead
	vec3 c = vec3(0.012, 0.018, 0.045) * night
		+ mix(vec3(0.20, 0.22, 0.34), vec3(0.62, 0.46, 0.48), 0.5 + 0.5 * sin(at.x * 0.18)) * dawn
		+ vec3(0.28, 0.36, 0.48) * day
		+ mix(vec3(0.32, 0.30, 0.48), vec3(0.95, 0.58, 0.32), 0.35 + 0.3 * sin(at.x * 0.15 + 1.0)) * gold;
	// stars and the moon's glow, where the cloud lets them through
	float drift = TIME * (0.010 + 0.025 * rain);
	float cl = fbm(p * 1.3 + vec2(drift, drift * 0.4));
	float thick = smoothstep(0.62 - 0.55 * cloud, 0.9 - 0.35 * cloud, cl);
	vec2 sg = at * 9.0;
	float r = h21(floor(sg));
	float star = step(0.93, r) * smoothstep(0.24, 0.0, length(fract(sg) - 0.5)) * (0.4 + 0.6 * h21(floor(sg) + 3.7));
	star *= 0.75 + 0.25 * sin(TIME * (1.0 + 3.0 * r) + r * 40.0);                 // twinkling
	c += vec3(0.85, 0.9, 1.0) * star * night * (1.0 - thick) * 1.4;
	c += vec3(0.55, 0.6, 0.75) * moon * night * exp(-length(at - vec2(3.0, 5.0)) * 0.35) * 0.18 * (1.0 - 0.6 * thick);
	// the cloud itself: lit from below by the day, dark and heavy in rain, silvered by the moon at night
	vec3 lit = vec3(0.075, 0.08, 0.10) * night + vec3(0.44, 0.45, 0.49) * day + vec3(1.0, 0.70, 0.52) * gold + vec3(0.75, 0.62, 0.66) * dawn;
	vec3 dark = lit * mix(0.75, 0.38, rain);
	vec3 cloudc = mix(lit, dark, smoothstep(0.45, 0.95, cl + 0.25 * rain));
	cloudc *= 0.65 + 0.7 * fbm(p * 3.1 - vec2(drift * 2.0, 0.0));        // billows, lit unevenly
	c = mix(c, cloudc, thick * (0.6 + 0.4 * cloud));
	// lightning inside the cloud
	c += vec3(0.75, 0.82, 1.0) * flash * (0.35 + 1.4 * thick * cl);
	// rain sliding over the panel, as over glass
	vec2 rg = vec2(at.x * 26.0, at.y * 3.0 + TIME * (2.0 + 2.5 * rain));
	float col_ = floor(rg.x);
	float run = step(0.82 - 0.35 * rain, h21(vec2(col_, floor(rg.y + h21(vec2(col_, 4.0)) * 9.0)))) * smoothstep(0.32, 0.0, abs(fract(rg.x) - 0.5));
	c += (lit * 0.6 + vec3(0.04)) * run * rain * 0.35 * (1.0 - flakes);
	// snow drifting past
	for (int i = 0; i < 2; i++) {
		float s = 7.0 + float(i) * 6.0;
		vec2 fg = at * s + vec2(sin(TIME * 0.5 + at.y) * 0.6, TIME * (0.6 + 0.3 * float(i)));
		float fl = step(0.86, h21(floor(fg) + float(i) * 17.0)) * smoothstep(0.22, 0.05, length(fract(fg) - 0.5));
		c += vec3(0.85, 0.88, 0.95) * fl * flakes * (0.35 + 0.65 * (day + gold + dawn) + 0.25 * night);
	}
	// a thin gilt frame, and the edge going soft into it
	float edge = min(across, 1.0 - across);
	c *= smoothstep(0.0, 0.06, edge) * 0.85 + 0.15;
	c = mix(vec3(0.42, 0.30, 0.14) * (0.25 + 0.75 * (day + gold)), c, smoothstep(0.012, 0.024, edge));
	ALBEDO = c * bright;
}
