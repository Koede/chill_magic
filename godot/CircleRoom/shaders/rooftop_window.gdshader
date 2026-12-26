// A window seen from outside (18 Dec 2026 rebuild): real glass, not a painted card. The pane is a smooth dielectric
// (black albedo, low roughness) so by day it shows the sky's own reflection, as glass does, and the lead cames are
// metal with their own relief. Behind the glass is the room, ray-traced as a box (interior mapping): floor, ceiling, side
// walls and back wall, lit by the lamp whose colour is the instance colour, so the room moves with the eye. Alpha 0 is
// an unlit room: only a little of the sky's light gets in. `glow` follows the hour. Arched over its top 28%.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;
uniform float glow = 1.0;
uniform float time_k = 0.0;
uniform vec3 sky : source_color = vec3(0.05, 0.07, 0.14);
varying vec4 col;
varying vec2 size;      // the window's width and height in metres
varying vec3 vt;        // the eye's direction in the window's own frame (x along, y up, z out of the wall)
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex() {
	col = COLOR;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;      // the eye, in the quad's frame
	vt = (cam - VERTEX) * vec3(size, 1.0);
}
void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float px = p.x - 0.5;
	if (p.y > 0.72) {
		float ay = (p.y - 0.72) / 0.28;
		if (length(vec2(px * 2.0, ay)) > 1.0) { discard; }
	}
	float seed = h21(floor(vec2(col.r * 91.0, col.g * 57.0)) + floor(size * 13.0));
	bool lit = col.a > 0.5;
	// ---- the room behind: a box from 0.7 m either side of the window, its floor 0.9 m under the sill, 2.2 m deep
	vec3 o = vec3(p * size, 0.0);
	vec3 d = normalize(-vt);
	float depth = 1.6 + seed * 1.4;
	vec3 lo = vec3(-0.7 - seed * 0.6, -0.9, -depth);
	vec3 hi = vec3(size.x + 0.7 + seed * 0.4, size.y + 0.7, 0.0);
	vec3 tx = vec3((d.x > 0.0 ? hi.x : lo.x) - o.x, (d.y > 0.0 ? hi.y : lo.y) - o.y, lo.z - o.z) / d;
	float tmin = min(tx.x, min(tx.y, tx.z));
	vec3 h = o + d * tmin;
	vec3 lamp = vec3(size.x * (0.3 + 0.4 * seed), size.y * 0.55, -depth * 0.55);
	float fall = 1.0 / (1.0 + 0.9 * dot(h - lamp, h - lamp));
	vec3 surf;
	vec2 g;      // a coordinate across the surface hit, for its texture
	if (tmin == tx.y && d.y < 0.0) {
		g = h.xz;
		float board = step(0.92, fract(h.x * 5.5 + floor(h.z * 0.8) * 0.37));
		surf = vec3(0.42, 0.27, 0.16) * (0.85 + 0.15 * h21(floor(h.xz * vec2(5.5, 0.8)))) * (1.0 - 0.6 * board);      // oak boards
	} else if (tmin == tx.y) {
		g = h.xz;
		float beam = step(0.86, fract(h.x * 0.9));
		surf = mix(vec3(0.82, 0.78, 0.7), vec3(0.3, 0.2, 0.13), beam);      // limewashed ceiling between dark beams
	} else if (tmin == tx.x) {
		g = h.zy;
		float shelf = step(0.9, fract(h.y * 2.4)) * step(0.4, seed);
		vec3 books = vec3(0.45 + 0.3 * h21(floor(h.zy * vec2(14.0, 2.4)))) * vec3(0.9, 0.55, 0.4);
		surf = mix(vec3(0.74, 0.68, 0.58), books, step(0.4, seed) * step(h.y, size.y + 0.2)) * (1.0 - 0.5 * shelf);
	} else {
		g = h.xy;
		float pic = step(abs(h.x - size.x * 0.5), 0.35) * step(abs(h.y - size.y * 0.62), 0.25) * step(0.6, seed);
		surf = mix(vec3(0.78, 0.71, 0.6), vec3(0.35, 0.3, 0.22), pic);      // plastered back wall, perhaps a painting
	}
	vec3 inside = lit ? surf * col.rgb * glow * (0.18 + 1.5 * fall) : surf * sky * 0.35;
	float flick = 0.94 + 0.06 * sin(TIME * (1.5 + seed * 3.0) + seed * 40.0) * (0.5 + 0.5 * sin(TIME * 0.31 + seed * 9.0));
	inside *= lit ? flick : 1.0;
	// a curtain drawn part way at either side, lit through from the room
	float curtain = smoothstep(0.02, 0.0, p.x - 0.1 - 0.06 * seed) + smoothstep(0.02, 0.0, 0.9 - 0.05 * seed - p.x);
	curtain *= step(0.3, seed);
	vec3 cloth = (lit ? col.rgb * glow * 0.55 : sky * 0.2) * mix(vec3(0.7, 0.22, 0.16), vec3(0.62, 0.45, 0.18), step(0.65, seed));
	inside = mix(inside, cloth * (0.8 + 0.2 * sin(p.x * 90.0)), clamp(curtain, 0.0, 1.0));
	// ---- the lead: the frame, mullion and transom of the light, and a quarry grid of cames
	float bar = max(step(abs(px), 0.03), step(abs(p.y - 0.42), 0.02));
	bar = max(bar, max(step(0.94, abs(px) * 2.0), step(p.y, 0.035)));
	vec2 q = vec2(p.x * max(2.0, floor(size.x / 0.18)), p.y * max(3.0, floor(size.y / 0.2)));
	vec2 qe = abs(fract(q) - 0.5);
	float came = max(step(0.46, qe.x), step(0.46, qe.y));
	float metal = max(bar, came);
	// each quarry of old glass sits at its own slight angle, so the reflection breaks up a little from pane to pane
	vec2 tilt = (vec2(h21(floor(q)), h21(floor(q) + 7.0)) - 0.5) * 0.06;
	NORMAL_MAP = bar > 0.5 ? vec3(0.5, 0.5, 1.0) : metal > 0.5 ? vec3(0.5 + (qe.x > qe.y ? sign(fract(q.x) - 0.5) * 0.25 : 0.0), 0.5 + (qe.y >= qe.x ? sign(fract(q.y) - 0.5) * 0.25 : 0.0), 1.0) : vec3(0.5 + tilt.x, 0.5 + tilt.y, 1.0);
	ALBEDO = metal > 0.5 ? vec3(0.09, 0.09, 0.095) : vec3(0.0);
	METALLIC = metal > 0.5 ? 0.6 : 0.0;
	ROUGHNESS = metal > 0.5 ? 0.55 : 0.04;
	SPECULAR = 0.5;
	// glass passes about nine-tenths of the room's light; a lit room at night is far brighter than anything outside
	EMISSION = metal > 0.5 ? vec3(0.0) : inside * 0.9;
}
