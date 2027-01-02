shader_type spatial;
// The fifteen building styles' painted surfaces (FWI-325; scripts/style.gd). One drawn, stylised grain per surface, laid in
// world metres so it needs no UVs and no pictures: stone with drawn joints, trowelled plaster, boards, quilting, woven vine,
// star-glass. `grain` picks the drawing (style.gd GRAINS). The grains still drawn here are the magic ones (runes, star maps,
// gold seams, scales, leaves); `scan_*` lays a photographed surface under the drawing (real_surface.gd UNDER), row 103.

uniform int grain = 0;
uniform vec3 tint : source_color = vec3(0.8);
uniform vec3 tint2 : source_color = vec3(0.5);     // joints, the second colour of a checker, moss, bars
uniform vec3 accent : source_color = vec3(1.0, 0.8, 0.5);
uniform float glow = 0.0;          // how brightly the accent drawing shines (runes, seams, stars, veins)
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float scale = 1.0;         // bigger = bigger pattern
uniform float moss = 0.0;          // 0..1 moss in the joints and low on the wall
uniform float wet = 0.0;           // 0..1 damp sheen
uniform float bump = 1.0;          // relief of the joints
uniform float stain = 0.0;         // 0..1 tea stains / age
uniform float flip = 0.0;          // 1 turns the grain a quarter turn (boards across, not along)
uniform vec3 near_at = vec3(0.0, -99.0, 0.0);   // where you stand: accents wake near you
uniform float near_r = 3.0;
uniform float near_glow = 0.0;     // extra accent brightness close to near_at
uniform float pulse = 0.0;         // set by the style each frame (a clock's tick, the moon's phase)
uniform vec3 centre = vec3(0.0);   // room centre, for rings and star maps
uniform float lift = 0.0;          // the surface gives off a little of its own colour (emission = tint * lift): dark walls off black at night
uniform float inlay_rough = 0.3;   // the star map's and the polished floor's inlay: how rough
uniform float inlay_metal = 0.7;   // and how metal (the polished floor's is all of it, the star map's a third)
uniform int shape = 0;             // fish scales (grain 29): 0 round, 1 pointed, 2 hexagon, 3 square-diamond, 4 two shapes in alternate rows
uniform vec2 beam_glint = vec2(0.0);     // fish scales: the lighthouse beam's glint ripple up the spiral (strength, phase 0..1), round `centre`

uniform sampler2D scan_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_r : filter_linear_mipmap_anisotropic, repeat_enable;      // AO, roughness
uniform float scan_k = 0.0;          // how much of it shows (0: none, and nothing is read)
uniform vec3 scan_is = vec3(2.0, 0.5, 0.8);      // metres across, its average light, its average roughness
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
vec2 h22(vec2 p) {
	float n = h21(p);
	return vec2(n, h21(p + n * 17.7));
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return s;
}
// x: distance to the nearest cell edge, y: the cell's own random number, z: distance to its centre
vec3 voro(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = h22(i + g) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = h21(i + g + 3.7);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d2 - d1, id, d1);
}
vec3 hue(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
// coursed blocks: x = 0 in the joint .. 1 on the face, y = the block's own random number
vec2 blocks(vec2 uv, vec2 size, float joint) {
	vec2 p = uv / size;
	float row = floor(p.y);
	p.x += 0.5 * mod(row, 2.0) + 0.13 * h21(vec2(row, 3.0));
	vec2 f = fract(p);
	vec2 d = min(f, 1.0 - f) * size;
	float face = smoothstep(0.0, joint, min(d.x, d.y));
	return vec2(face, h21(floor(p) + 0.5));
}
float boards_h(vec2 uv, float wide, float long_, out float id) {
	float row = floor(uv.y / wide);
	float x = uv.x + h21(vec2(row, 1.0)) * long_;
	id = h21(vec2(row, floor(x / long_)));
	float dy = min(fract(uv.y / wide), 1.0 - fract(uv.y / wide)) * wide;
	float dx = min(fract(x / long_), 1.0 - fract(x / long_)) * long_;
	return smoothstep(0.0, 0.012, min(dy, dx));
}
float scale_edge(float fx, float sh) {      // how high a scale's lower edge rises above its row's foot, across it (0..1)
	float x = fx - 0.5;
	if (sh < 0.5) { return 0.5 - sqrt(max(0.0, 0.25 - x * x)); }
	if (sh < 1.5) { return pow(abs(x) * 2.0, 0.75) * 0.55; }
	if (sh < 2.5) { return max(0.0, abs(x) - 0.22) * 1.2; }
	return abs(x) * 1.05;
}
float glyph(vec2 uv, float seed) {      // a rune: a stave and two or three strokes off it, in a unit cell
	vec2 p = uv - 0.5;
	float m = smoothstep(0.05, 0.02, abs(p.x)) * step(abs(p.y), 0.36);
	for (int k = 0; k < 3; k++) {
		float r = h21(vec2(seed, float(k) + 1.0));
		float y0 = (r - 0.5) * 0.6;
		float sl = (h21(vec2(seed + 9.0, float(k))) - 0.5) * 1.8;
		float side = h21(vec2(seed + 4.0, float(k))) > 0.5 ? 1.0 : -1.0;
		float t = p.x * side;
		float on = step(0.0, t) * step(t, 0.26);
		m = max(m, on * smoothstep(0.05, 0.02, abs(p.y - y0 - sl * t)));
	}
	return m;
}

void fragment() {
	vec3 an = abs(wn);
	vec2 uv;
	float face = 0.0;      // 0 wall, 1 floor, 2 ceiling
	if (an.y > 0.7) {
		uv = wp.xz;
		face = wn.y > 0.0 ? 1.0 : 2.0;
	} else if (an.x > an.z) {
		uv = vec2(wp.z, wp.y);
	} else {
		uv = vec2(wp.x, wp.y);
	}
	if (flip > 0.5) {
		uv = uv.yx;
	}
	uv /= scale;
	float t = TIME;
	float near = near_glow * smoothstep(near_r, 0.0, distance(wp, near_at));
	vec3 col = tint;
	float h = 0.5;       // relief
	float r = rough;
	float m = metal;
	float em = 0.0;      // accent drawing
	vec3 emc = accent;
	float mott = fbm(uv * 0.7 + 3.1);

	if (grain == 1) {            // standing stone: mottled granite, speckle, lichen
		float n = fbm(uv * 1.3);
		col = tint * (0.8 + 0.4 * n);
		col *= 1.0 - 0.18 * step(0.82, vnoise(uv * 36.0));
		float li = smoothstep(0.56, 0.7, fbm(uv * 0.9 + 7.3));
		col = mix(col, tint2 * (0.85 + 0.3 * vnoise(uv * 9.0)), li * 0.55);
		h = n + 0.2 * vnoise(uv * 9.0);
	} else if (grain == 2) {     // flagstones: irregular slabs, dark joints
		vec3 v = voro(uv * 1.25);
		float edge = smoothstep(0.0, 0.07, v.x);
		col = tint * (0.82 + 0.34 * v.y) * (0.9 + 0.2 * mott);
		col = mix(mix(tint * 0.38, tint2, moss), col, edge);
		h = edge;
		r = mix(1.0, rough, edge);
	} else if (grain == 3) {     // cave rock: strata, damp
		float n = fbm(vec2(uv.x * 0.6, uv.y * 2.2));
		float n2 = fbm(uv * 3.0 + 5.0);
		col = tint * (0.62 + 0.7 * n) * (0.9 + 0.2 * n2);
		float sheen = wet * smoothstep(0.35, 0.7, fbm(uv * 1.7 + 3.0));
		r = mix(rough, 0.22, sheen);
		col *= 1.0 - 0.25 * sheen;
		h = n + 0.4 * n2;
	} else if (grain == 4 || grain == 13 || grain == 28) {   // ashlar / fine limestone and sandstone / brick
		vec2 size = grain == 4 ? vec2(0.62, 0.31) : (grain == 13 ? vec2(0.95, 0.46) : vec2(0.23, 0.075));
		float jw = grain == 28 ? 0.012 : 0.022;
		vec2 b = blocks(uv, size, jw);
		col = tint * (0.86 + 0.26 * b.y) * (0.92 + 0.16 * mott);
		col *= 0.97 + 0.06 * vnoise(uv * 22.0);
		vec3 jc = grain == 13 ? tint * 0.72 : tint * 0.5;
		float low = smoothstep(1.3, 0.0, wp.y) * step(face, 0.5);
		float mm = clamp(moss * ((1.0 - b.x) * 1.4 + low * smoothstep(0.35, 0.7, fbm(uv * 2.3)) + 0.5 * smoothstep(0.6, 0.8, fbm(uv * 1.1 + 2.0))), 0.0, 1.0);
		col = mix(jc, col, b.x);
		col = mix(col, tint2 * (0.8 + 0.4 * vnoise(uv * 14.0)), mm);
		h = b.x;
		r = mix(rough, 1.0, mm);
	} else if (grain == 5) {     // living vine: two layers of almond leaves over twisting woody stems
		float aa = length(fwidth(uv)) * 9.0;
		float twist = uv.x * 1.7 + 0.42 * sin(uv.y * 2.3 + uv.x * 0.9) + 0.25 * vnoise(uv * 2.0);
		float twist2 = uv.x * 1.1 - uv.y * 0.55 + 0.3 * sin(uv.y * 3.7);
		float stem = max(smoothstep(0.09, 0.03, abs(fract(twist) - 0.5)), smoothstep(0.06, 0.02, abs(fract(twist2) - 0.5)));
		col = mix(tint * 0.2, vec3(0.16, 0.11, 0.07), stem * 0.85);
		h = stem * 0.35;
		for (int layer = 0; layer < 2; layer++) {
			float fl = float(layer);
			vec2 p = uv * (8.0 - fl * 1.3) + vec2(fl * 7.3, fl * 3.1);
			vec2 i = floor(p);
			vec2 f = fract(p);
			float top = -1.0;
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 g = vec2(float(x), float(y));
					vec2 o = h22(i + g + fl * 19.0);
					float pri = h21(i + g + 5.1 + fl);
					if (pri < top || (fl > 0.5 && o.y > 0.78)) { continue; }
					vec2 d = f - g - (o * 0.7 + 0.15);
					float an = -1.57 + (h21(i + g + 9.3) - 0.5) * 2.6;      // leaves hang, each a little its own way
					vec2 q = vec2(cos(an) * d.x + sin(an) * d.y, cos(an) * d.y - sin(an) * d.x);
					float len = 0.62 + 0.22 * o.x;
					float u = q.x / len;
					float wide = 0.36 * (1.0 - u * u) * (1.0 - 0.3 * u);
					float inside = smoothstep(-aa * 0.5, aa * 0.5 + 0.02, wide - abs(q.y)) * step(abs(u), 1.0);
					if (inside > 0.5) {
						top = pri;
						vec3 lc = mix(tint * 0.8, tint2 * 0.62, step(0.8, o.x) * 0.8 + pri * 0.25);
						float rib = smoothstep(0.05, 0.015, abs(q.y)) * (1.0 - abs(u));
						float side = q.y > 0.0 ? 1.08 : 0.84;
						col = lc * side * (0.62 + 0.38 * fl) * (0.82 + 0.3 * (u * 0.5 + 0.5)) + tint2 * rib * 0.18;
						h = 0.45 + 0.35 * fl + 0.2 * (1.0 - abs(q.y) / max(wide, 0.01));
						r = 0.55;
					}
				}
			}
		}
		vec3 v = voro(uv * 2.3);      // here and there a little star of blossom
		if (v.y > 0.8) {
			vec2 p = uv * 2.3;
			float bloom = smoothstep(0.11, 0.075, v.z * (1.0 + 0.3 * sin(atan(fract(p.y) - 0.5, fract(p.x) - 0.5) * 5.0)));
			col = mix(col, accent, bloom);
			em = bloom * 0.16;
		}
		col = mix(col, tint * 0.62, smoothstep(0.6, 1.6, aa));
		col *= 0.82 + 0.36 * mott;
	} else if (grain == 6) {     // trowelled plaster, tea-stained with age
		col = tint * (0.93 + 0.12 * mott);
		col *= 0.98 + 0.05 * vnoise(vec2(uv.x * 5.0, uv.y * 1.4));
		float st = stain * smoothstep(0.5, 0.75, fbm(uv * 0.9 + 11.0) + 0.25 * smoothstep(0.6, 0.0, wp.y));
		col = mix(col, tint2, st * 0.5);
		h = 0.5 + 0.2 * mott;
	} else if (grain == 7 || grain == 26) {   // floorboards / one long timber
		float id;
		float gap = grain == 7 ? boards_h(uv, 0.19, 2.6, id) : 1.0;
		if (grain == 26) {
			id = 0.5;
		}
		float lines = vnoise(vec2(uv.x * 1.4, uv.y * 70.0));
		col = tint * (0.8 + 0.36 * id) * (0.93 + 0.12 * lines) * (0.95 + 0.1 * mott);
		col = mix(tint * 0.3, col, gap);
		col = mix(col, tint2, stain * 0.4 * smoothstep(0.55, 0.8, fbm(uv * 0.8 + 4.0)));
		h = gap * (0.9 + 0.1 * lines);
	} else if (grain == 14) {    // oak panelling: raised fields in a frame
		vec2 size = vec2(0.62, 0.92);
		vec2 f = fract(uv / size);
		vec2 d = min(f, 1.0 - f) * size;
		float edge = min(d.x, d.y);
		float field = smoothstep(0.05, 0.085, edge);
		float groove = smoothstep(0.0, 0.012, abs(edge - 0.05));
		float lines = vnoise(vec2(uv.x * 60.0, uv.y * 1.3));
		col = tint * (0.9 + 0.16 * h21(floor(uv / size))) * (0.92 + 0.14 * lines);
		col *= mix(0.55, 1.0, groove) * mix(0.92, 1.06, field);
		h = field * 0.6 + groove * 0.4;
	} else if (grain == 8 || grain == 27) {   // square tiles / two-colour checker
		float s = grain == 8 ? 0.3 : 0.45;
		vec2 c = floor(uv / s);
		vec2 f = fract(uv / s);
		vec2 d = min(f, 1.0 - f) * s;
		float joint = smoothstep(0.0, 0.012, min(d.x, d.y));
		vec3 base = grain == 27 ? mix(tint, tint2, mod(c.x + c.y, 2.0)) : tint;
		col = base * (0.86 + 0.24 * h21(c)) * (0.94 + 0.1 * mott);
		col = mix(base * 0.45, col, joint);
		h = joint;
	} else if (grain == 9) {     // iron grating over the dark
		vec2 f = fract(uv / 0.09);
		vec2 d = min(f, 1.0 - f);
		float bar = smoothstep(0.2, 0.26, 0.5 - min(d.x, d.y));
		float frame = step(fract(uv.x / 0.9), 0.045) + step(fract(uv.y / 0.9), 0.045);
		bar = max(bar, clamp(frame, 0.0, 1.0));
		col = mix(vec3(0.012, 0.01, 0.008), tint * (0.9 + 0.2 * mott), bar);
		h = bar;
		m = metal * bar;
		r = mix(1.0, rough, bar);
	} else if (grain == 10) {    // quilted cloud-soft
		vec2 p = vec2(uv.x + uv.y, uv.x - uv.y) / 0.34;
		vec2 c = floor(p);
		vec2 f = fract(p) - 0.5;
		float puff = cos(f.x * 3.14159) * cos(f.y * 3.14159);
		vec3 base = mix(tint, tint2, 0.5 * step(0.72, h21(c)));
		col = base * (0.86 + 0.18 * puff);
		float stitch = smoothstep(0.035, 0.015, 0.5 - max(abs(f.x), abs(f.y))) * step(0.5, fract((f.x + f.y) * 9.0));
		col *= 1.0 - 0.12 * stitch;
		h = puff;
		r = 1.0;
	} else if (grain == 11) {    // patchwork: mismatched pieces mended with a gold seam
		vec3 v = voro(uv * 0.55 + 2.7);
		float k = v.y * 4.0;
		vec3 pc;
		float ph;
		if (k < 1.0) {           // stone
			vec2 b = blocks(uv, vec2(0.6, 0.3), 0.022);
			pc = mix(vec3(0.3, 0.3, 0.29), vec3(0.56, 0.55, 0.51) * (0.86 + 0.26 * b.y), b.x);
			ph = b.x;
		} else if (k < 2.0) {    // plaster
			pc = vec3(0.86, 0.8, 0.66) * (0.93 + 0.12 * mott);
			ph = 0.6;
		} else if (k < 3.0) {    // boards
			float id;
			float gap = boards_h(uv.yx, 0.19, 2.6, id);
			pc = mix(vec3(0.12, 0.08, 0.05), vec3(0.42, 0.28, 0.17) * (0.8 + 0.36 * id), gap);
			ph = gap;
		} else {                 // brick
			vec2 b = blocks(uv, vec2(0.23, 0.075), 0.012);
			pc = mix(vec3(0.5, 0.46, 0.4), vec3(0.55, 0.27, 0.2) * (0.82 + 0.3 * b.y), b.x);
			ph = b.x;
		}
		col = mix(pc, pc * tint * 1.6, 0.35);
		float seam = smoothstep(0.03, 0.006, v.x);
		float loose = step(0.9, h21(vec2(floor(v.y * 97.0), 2.0)));     // a seam come loose flickers
		em = seam * (0.5 + 0.5 * near) * mix(1.0, 0.55 + 0.45 * sin(t * 9.0 + v.y * 40.0), loose);
		col = mix(col, accent * 0.8, seam);
		h = mix(ph, 1.2, seam);
		r = mix(rough, 0.35, seam);
	} else if (grain == 12) {    // raw new stone with drifting pearly veins
		col = tint * (0.9 + 0.16 * mott) * (0.97 + 0.06 * vnoise(uv * 18.0));
		float v = abs(fbm(uv * 1.5 + vec2(t * 0.012, 0.0)) - 0.5);
		float vein = smoothstep(0.035, 0.0, v);
		emc = mix(accent, hue(fract(uv.x * 0.13 + uv.y * 0.09 + t * 0.03)), 0.6);
		em = vein * (0.6 + 0.4 * near) * (0.75 + 0.25 * sin(t * 0.8 + uv.x * 2.0));
		col = mix(col, emc, vein * 0.5);
		vec2 b = blocks(uv + 0.05 * sin(t * 0.3 + uv.yx * 2.0), vec2(0.85, 0.5), 0.05);
		col *= mix(0.72, 1.0, b.x);
		h = b.x;
	} else if (grain == 15) {    // carved walnut with a band of runes that wakes near you
		float lines = vnoise(vec2(uv.x * 55.0, uv.y * 1.2));
		float plank = step(fract(uv.x / 0.42), 0.02);
		col = tint * (0.88 + 0.2 * h21(vec2(floor(uv.x / 0.42), 1.0))) * (0.9 + 0.16 * lines) * (1.0 - 0.45 * plank);
		float band = step(face, 0.5) * step(abs(fract(wp.y / 1.25) - 0.5), 0.065 / 1.25 * 1.3);
		vec2 g = vec2(uv.x / 0.15, (fract(wp.y / 1.25) - 0.5) * 1.25 / 0.15 + 0.5);
		float ru = band * glyph(vec2(fract(g.x), g.y), floor(g.x) + floor(wp.y / 1.25) * 31.0) * step(0.25, h21(vec2(floor(g.x), 5.0)));
		col = mix(col, tint * 0.45, band * 0.5);
		em = ru * (0.22 + near);
		col = mix(col, accent * 0.6, ru * 0.7);
		h = (1.0 - plank) * (1.0 - 0.8 * ru);
	} else if (grain == 16) {    // carpet
		col = tint * (0.9 + 0.12 * vnoise(uv * 95.0)) * (0.94 + 0.1 * mott);
		r = 1.0;
		h = 0.5 + 0.2 * vnoise(uv * 95.0);
	} else if (grain == 18) {    // a night sky painted (or showing) with stars that twinkle
		col = tint * (0.85 + 0.3 * fbm(uv * 0.5));
		vec3 v = voro(uv * 3.2);
		float star = smoothstep(0.07 + 0.05 * v.y, 0.0, v.z) * step(0.45, v.y);
		em = star * (0.6 + 0.4 * sin(t * (1.0 + 3.0 * v.y) + v.y * 60.0)) * (0.7 + near + pulse);
		col += accent * star * 0.6;
	} else if (grain == 17 || grain == 19) {   // star-map floor of pale stone / polished dark floor with silver inlay
		vec2 q = (wp.xz - centre.xz) / scale;
		float rad = length(q);
		float ring = smoothstep(0.02, 0.008, abs(fract(rad / 0.85) - 0.5) * 0.85);
		float ang = atan(q.y, q.x) / 6.28318 * 12.0;
		float spoke = smoothstep(0.02, 0.008, abs(fract(ang) - 0.5) * rad * 0.52) * step(0.42, rad);
		vec3 v = voro(q * 2.2);
		float star = smoothstep(0.06, 0.02, v.z) * step(0.55, v.y);
		float inlay = clamp(max(max(ring, spoke * 0.7), star), 0.0, 1.0);
		col = tint * (0.93 + 0.12 * mott);
		if (grain == 17) {
			vec2 b = blocks(uv, vec2(0.9, 0.9), 0.014);
			col *= mix(0.72, 1.0, b.x) * (0.94 + 0.1 * b.y);
		}
		col = mix(col, accent * (grain == 19 ? 0.85 : 0.75), inlay);
		em = inlay * (0.12 + 0.6 * near + pulse);
		m = mix(metal, inlay_metal, inlay * (grain == 19 ? 1.0 : 0.3));
		r = mix(rough, inlay_rough, inlay);
		h = 1.0 - inlay * 0.4;
	} else if (grain == 20) {    // charmed glass in iron glazing bars, misted
		vec2 size = vec2(0.55, 0.8);
		vec2 f = fract(uv / size);
		vec2 d = min(f, 1.0 - f) * size;
		float pane = smoothstep(0.018, 0.03, min(d.x, d.y));
		float mist = fbm(uv * 1.6 + vec2(0.0, t * 0.01));
		float drops = smoothstep(0.5, 0.0, f.y) * 0.25;
		col = mix(tint2, tint * (0.82 + 0.25 * mist + 0.1 * uv.y * 0.2), pane);
		em = pane * (0.5 + 0.3 * mist - drops);
		emc = tint;
		r = mix(0.5, rough + 0.25 * mist, pane);
		m = (1.0 - pane) * 0.4;
		h = pane;
	} else if (grain == 21) {    // moss
		float n = fbm(uv * 2.0);
		col = mix(tint, tint2, smoothstep(0.35, 0.65, n)) * (0.82 + 0.34 * vnoise(uv * 15.0));
		h = n + 0.5 * vnoise(uv * 15.0);
		r = 1.0;
	} else if (grain == 22) {    // sand and pebbles
		col = tint * (0.9 + 0.15 * vnoise(uv * 30.0)) * (0.94 + 0.1 * mott);
		vec3 v = voro(uv * 9.0);
		float peb = step(0.58, v.y) * smoothstep(0.02, 0.09, v.x);
		col = mix(col * 0.84, mix(tint, tint2, 0.55) * (0.72 + 0.5 * fract(v.y * 7.0)), peb * 0.9);      // stones of the sand's own colour (they were near black on near white, like camouflage)
		h = 0.4 + 0.6 * peb;
		r = mix(rough, 0.35 + 0.4 * (1.0 - wet), peb);
	} else if (grain == 23) {    // plaster between dark beams
		float beam = step(abs(fract(uv.x / 0.95) - 0.5) * 0.95, 0.075);
		float lines = vnoise(vec2(uv.x * 60.0, uv.y * 1.3));
		col = mix(tint * (0.93 + 0.12 * mott), tint2 * (0.9 + 0.16 * lines), beam);
		h = beam;
	} else if (grain == 24) {    // coffers
		vec2 f = fract(uv / 1.0);
		vec2 d = min(f, 1.0 - f);
		float e = min(d.x, d.y);
		float frame = 1.0 - smoothstep(0.07, 0.085, e);
		float step2 = smoothstep(0.085, 0.16, e);
		col = mix(tint * mix(0.6, 0.86, step2), tint2 * (0.9 + 0.14 * vnoise(vec2(uv.x * 40.0, uv.y * 2.0))), frame);
		h = frame + 0.3 * (1.0 - step2);
	} else if (grain == 29) {    // glazed fish-scale shingles (Corvain's pearl roofs): rows of scales, a dark lap line under each
		vec2 q = uv / vec2(0.24, 0.17);
		float j = floor(q.y);
		float sh = float(shape);
		if (shape == 4) { sh = mod(floor(j * 0.5), 2.0) < 0.5 ? 0.0 : 2.0; }
		float fx = fract(q.x + 0.5 * mod(j, 2.0));
		float v = fract(q.y);
		float e = scale_edge(fx, sh);
		float dist = v - e;
		vec2 cell = vec2(floor(q.x + 0.5 * mod(j, 2.0)), j);
		if (dist < 0.0) {        // under this row's lap: the scale of the row below shows
			float sh2 = shape == 4 ? (mod(floor((j - 1.0) * 0.5), 2.0) < 0.5 ? 0.0 : 2.0) : float(shape);
			float fx2 = fract(q.x + 0.5 * mod(j - 1.0, 2.0));
			dist = v + 1.0 - scale_edge(fx2, sh2);
			cell = vec2(floor(q.x + 0.5 * mod(j - 1.0, 2.0)), j - 1.0);
		}
		float id = h21(cell);
		float lap = smoothstep(0.0, 0.07, dist);
		col = tint * (0.8 + 0.3 * id) * mix(0.45, 1.0, lap) * (0.92 + 0.12 * mott);
		h = smoothstep(0.0, 0.45, dist);
		// moss: on the north faces first, in the laps, in patches
		float north = smoothstep(-0.05, -0.55, wn.z);
		float mm = clamp(moss * (north * 1.2 + 0.25) * smoothstep(0.42, 0.68, fbm(uv * 0.9 + 5.0)) * (1.2 - lap * 0.5), 0.0, 1.0);
		col = mix(col, vec3(0.30, 0.37, 0.2) * (0.8 + 0.3 * mott), mm);
		// pearl: a thin-film sheen that wakes in the glaze when it is wet (C1)
		float ct = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		vec3 irid = 0.5 + 0.5 * cos(6.2832 * (vec3(0.0, 0.33, 0.67) + ct * 1.7 + id * 0.35));
		float sheen = wet * (1.0 - mm) * lap;
		col = mix(col, col * 0.7 + irid * 0.32, sheen * 0.7);
		r = mix(rough, 0.18, sheen);
		em = 0.0;
		emc = irid;
		// the lighthouse beam's ripple (C7): a band of glints running up the spiral, loop by loop
		if (beam_glint.x > 0.001) {
			vec2 dc = wp.xz - centre.xz;
			float az = fract(atan(dc.x, -dc.y) / 6.2832 + 1.0);
			float k = az - wp.y / 16.0;
			float band = exp(-pow((fract(k - beam_glint.y + 0.5) - 0.5) * 22.0, 2.0));
			float spark = step(0.72, h21(cell + floor(t * 6.0)));
			em = beam_glint.x * band * spark * (1.0 - mm) * 2.2;
			emc = mix(vec3(1.0, 0.95, 0.82), irid, 0.4);
		}
	} else {                     // plain painted colour
		col = tint * (0.94 + 0.1 * mott);
	}

	// the photographed surface under the drawing: its light and dark, its gloss, its relief (the inlays stay clean)
	vec3 dx = dFdx(wp);
	vec3 dy = dFdy(wp);
	vec3 scan_bend = vec3(0.0);
	if (scan_k > 0.0) {
		vec3 across = an.y > 0.7 ? vec3(1.0, 0.0, 0.0) : (an.x > an.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
		vec3 down = an.y > 0.7 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
		if (flip > 0.5) {
			vec3 swap = across;
			across = down;
			down = swap;
		}
		float per = 1.0 / scan_is.x;
		vec2 su = vec2(dot(wp, across), dot(wp, down)) * per;
		vec2 sx = vec2(dot(dx, across), dot(dx, down)) * per;      // (by hand: no seam where a wall turns into a floor)
		vec2 sy = vec2(dot(dy, across), dot(dy, down)) * per;
		float k = scan_k * (1.0 - 0.8 * clamp(em, 0.0, 1.0));
		float light = dot(textureGrad(scan_a, su, sx, sy).rgb, vec3(0.2126, 0.7152, 0.0722)) / max(scan_is.y, 0.01);
		vec3 orm = textureGrad(scan_r, su, sx, sy).rgb;
		vec2 nn = textureGrad(scan_n, su, sx, sy).rg * 2.0 - 1.0;
		col *= mix(1.0, light, k);
		r *= mix(1.0, clamp(orm.g / max(scan_is.z, 0.05), 0.5, 1.5), k);
		AO = mix(1.0, orm.r, k);
		AO_LIGHT_AFFECT = 0.25;
		scan_bend = (VIEW_MATRIX * vec4(across * nn.x - down * nn.y, 0.0)).xyz * k;
	}

	ALBEDO = col;
	ROUGHNESS = clamp(mix(r, 0.3, wet * 0.35), 0.04, 1.0);
	METALLIC = m;
	EMISSION = emc * em * glow + tint * lift;
	// the drawn relief, from the height's own slope on screen (no normal pictures)
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	float hx = dFdx(h);
	float hy = dFdy(h);
	vec3 r1 = cross(py, NORMAL);
	vec3 r2 = cross(NORMAL, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (hx * r1 + hy * r2);
	float calm = 1.0 - smoothstep(0.006, 0.03, max(length(dx), length(dy)) / scale);      // far off a drawn joint is finer than a dot of the screen: its relief only glittered
	NORMAL = normalize(normalize(abs(det) * NORMAL - grad * bump * 0.035 * calm) + scan_bend);
}
