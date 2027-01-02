// The spell written large where it lands: the very sigil you drew, inside a ring of small runes. It is written on by a
// bright nib (`drawn` 0 to 1), its rings turn against each other (`turn`), and it goes out in flakes (`gone` 0 to 1).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "magic_common.gdshaderinc"
const int MOST = 42;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform vec2 pts[42];            // the stroke, centred, about -1 to 1
uniform int count = 0;
uniform float drawn = 1.0;
uniform float gone = 0.0;
uniform float turn = 0.0;
uniform float power = 1.0;
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, e = b - a; return length(q - e * clamp(dot(q, e) / max(dot(e, e), 1e-6), 0.0, 1.0)); }
// a made-up rune in a unit cell: an upright and two or three strokes picked by its number
float rune(vec2 p, float id) {
	float d = seg(p, vec2(0.0, -0.7), vec2(0.0, 0.7));
	float h = mh1(id * 7.3 + 1.0), g = mh1(id * 3.1 + 5.0);
	float s = h > 0.5 ? 1.0 : -1.0;
	d = min(d, seg(p, vec2(0.0, 0.7 - h * 0.8), vec2(0.45 * s, 0.35 - h * 0.6)));
	d = min(d, seg(p, vec2(0.45 * s, 0.35 - h * 0.6), vec2(0.0, -g * 0.5)));
	if (g > 0.45) d = min(d, seg(p, vec2(-0.4, -0.3 - 0.3 * g), vec2(0.4, -0.1 - 0.5 * g)));
	return d;
}
// a filament w wide seen with pixels px wide: too fine to draw, it dims instead of thickening
float wire(float d, float w, float px) { float v = w + px * 0.7; return mline(d, v) * w / v; }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y * 2.0 - 1.0);
	float r = length(p);
	float px = max(length(dFdx(p)), length(dFdy(p)));
	float a0 = atan(p.x, -p.y) / TAU + 0.5;
	float ink = 0.0, nib = 0.0;
	// the rings, drawn on from the foot both ways
	float half_ = abs(a0 - 0.5) * 2.0;
	float on = smoothstep(0.0, 0.03, drawn * 1.05 - (1.0 - half_));
	ink += (wire(abs(r - 0.93), 0.008, px) * 1.5 + wire(abs(r - 0.72), 0.005, px)) * on;
	nib += exp(-abs(r - 0.93) * 30.0) * exp(-abs(drawn * 1.05 - (1.0 - half_)) * 40.0) * step(drawn, 0.99);
	// the runes between them
	vec2 q = rot(turn) * p;
	float cells = 20.0;
	float a = atan(q.y, q.x) / TAU * cells;
	float id = floor(a);
	vec2 cell = vec2((fract(a) - 0.5) * 2.6, (r - 0.825) / 0.058);
	float lit = 0.55 + 0.45 * sin(TIME * 3.0 + id * 2.1);
	ink += (1.0 - smoothstep(0.06, 0.2 + px * 16.0, rune(cell, id))) * 0.2 / (0.2 + px * 16.0) * step(abs(r - 0.825), 0.075) * lit * on * 0.9;
	// three small beads riding the inner ring the other way
	vec2 w = rot(-turn * 1.7) * p;
	float b3 = mod(atan(w.y, w.x) + PI, TAU / 3.0) - PI / 3.0;
	ink += exp(-length(vec2(b3 * 0.72, r - 0.72)) * 44.0) * 1.6 * on;
	// the sigil itself, written in order
	if (r < 0.74) {
		float d = 10.0;
		float upto = drawn * float(count - 1);
		for (int i = 0; i < count - 1; i++) {
			float f = upto - float(i);
			if (f <= 0.0) break;
			vec2 s = pts[i], e = mix(pts[i], pts[i + 1], min(f, 1.0));
			d = min(d, seg(p, s, e));
			if (f < 1.0) nib += exp(-length(p - e) * 24.0) * 2.0;
		}
		ink += wire(d, 0.013, px) * 1.7;
	}
	// not ink but embers: it crawls and winks along its length
	ink *= 0.35 + 1.1 * mnoise(p * 19.0 + vec2(TIME * 0.9, -TIME * 1.3)) * (0.6 + 0.8 * mnoise(p * 47.0 - TIME * 2.0));
	// it goes out in flakes, each with a bright edge
	float n = mfbm(p * 7.0 + 3.0);
	float keep = smoothstep(gone * 1.15 - 0.12, gone * 1.15, n);
	float edge = keep * (1.0 - smoothstep(gone * 1.15, gone * 1.15 + 0.1, n)) * step(0.001, gone);
	float k = (ink * (0.85 + 1.2 * edge) + nib) * keep + 0.05 * (1.0 - smoothstep(0.0, 0.95, r)) * (1.0 - gone);
	ALBEDO = mheat(tint, k * 1.25) * power;
	ALPHA = clamp(k * 1.4, 0.0, 1.0) * smoothstep(1.0, 0.97, r);
}
