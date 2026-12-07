// Bath clothes drawn on a body, so they follow it through every pose (design bible section 20, rows 38, 41, 42):
// - Elenwë's opaque, full-coverage sage swimsuit, ported from SUIT_GLSL in web/bathhouse/lb-figures.js: an athletic top
//   with full cups, a wide under-band and straps, and high-waisted full-seat bottoms. A shell 4 mm out from her body;
//   the outline is worked out per pixel in her rest pose.
// - with `shorts`, Wynn's plain shorts under her skirt, from the same shell.
// - with `wrap`, your own linen bathing wrap from the neck to just above the knees: drawn in place of your body, skin
//   and cloth in one surface, so no skin can ever show through it.
// Every one is drawn in the game's stylised look: flat colour, bound and rolled edges that catch the light and a little
// shadow where they lie, no photo texture, and goes darker and glossier where it is wet: under the water, and for a
// while after (`damp`). Wet or dry it stays fully opaque: there is no ALPHA in this shader.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 colour : source_color = vec3(0.357, 0.541, 0.447);
uniform bool shorts = false;      // plain shorts from the waist to above the knee, worn under a skirt
uniform int style = 0;            // 0 sage sport suit, 1 slate crossed-halter bikini (Elenwe), 2 terry towel bandeau and wrap skirt (Wynn)
uniform float fit = 1.0;          // body-size factor for figures not built like Elenwe (Juniper is about 5% smaller)
uniform bool wrap = false;        // your linen wrap: the whole torso and the thighs, only the arms and lower legs free
uniform sampler2D skin : source_color, filter_linear_mipmap;      // your arms and shins, with the wrap
uniform vec3 trim : source_color = vec3(0.89, 0.81, 0.64);
uniform float water_line = -0.12; // the bath's surface, in the world
uniform float damp = 0.0;         // 0 dry, 1 just out of the water: the whole garment, slowly drying
varying vec3 rest;
varying float arm;
varying vec3 world;
varying vec3 rest_n;

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// the crossed-halter bikini of web/bathhouse/lb-figures.js (HALTER_GLSL): plunge-cut cups joined by a thin string, straps
// crossing at the breastbone to the nape, a thin back band and a low high-leg brief
float halter(vec3 p, float a) {
	float ax = abs(p.x), y = p.y, bk = smoothstep(-0.03, 0.05, p.z);
	float inner = 0.012 + (y - 1.105) * 0.55;
	float hi = 1.20 + 0.04 * smoothstep(0.064, 0.135, ax);
	float cup = (bk < 0.45) ? min(min(y - 1.105, hi - y), min(ax - inner, 0.14 - ax)) : -1.0;
	float band = (max(bk, step(0.13, ax)) >= 0.35) ? (0.012 - abs(y - 1.165)) : -1.0;
	float str = min((0.006 - abs(y - 1.112)), 0.04 - ax);
	str = (bk < 0.45) ? str : -1.0;
	float s1 = 0.0065 - seg(p.xy, vec2(0.064, 1.20), vec2(-0.035, 1.31));
	float s2 = 0.0065 - seg(p.xy, vec2(-0.064, 1.20), vec2(0.035, 1.31));
	float st = (bk < 0.45) ? max(s1, s2) : -1.0;
	float ring = (bk + step(0.05, ax) >= 0.3) ? min(0.006 - abs(y - 1.31), 0.06 - ax) : -1.0;
	float top = max(max(cup, band), max(max(str, st), ring));
	float wf = 0.955 + 0.02 * smoothstep(0.0, 0.16, ax);
	float waist = mix(wf, 0.985, bk);
	float u = smoothstep(0.03, 0.17, ax);
	float leg = mix(mix(0.80, 0.935, u), mix(0.80, 0.905, u), bk);
	float bot = min(waist - y, y - leg);
	float arm_cut = (0.5 - a) * 0.06 + step(1.24, y) * step(ax, 0.104);
	return min(max(top, bot), arm_cut);
}

// Wynn's white towel (LB towelOutfit): a bandeau and a short wrap skirt, riding a little higher on her left hip
float towel(vec3 p, float a) {
	float ax = abs(p.x), y = p.y, bk = smoothstep(-0.03, 0.05, p.z);
	float top = min(y - 1.112, (1.222 - 0.014 * smoothstep(0.05, 0.0, ax) * (1.0 - bk)) - y);
	float hem = mix(0.80 + 0.08 * smoothstep(-0.10, 0.10, p.x), 0.82, bk);
	float bot = min(0.985 - y, y - hem);
	return min(max(top, bot), (0.5 - a) * 0.06);
}

void vertex() {
	rest = CUSTOM0.xyz * fit;
	arm = CUSTOM0.w;
	rest_n = NORMAL;
	VERTEX += NORMAL * (wrap ? 0.0 : 0.004);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float suit(vec3 p, float a) {
	float ax = abs(p.x), y = p.y, bk = smoothstep(-0.03, 0.05, p.z);
	float neck = mix(1.262, 1.302, smoothstep(0.0, 0.045, ax));
	float edge = mix(mix(neck, 1.236, smoothstep(0.100, 0.128, ax)), 1.214, bk);
	float strap = 0.0175 - abs(ax - 0.0825);
	float top = min(y - 1.100, max(edge - y, strap));
	float waist = mix(0.990, 1.002, bk);
	// the leg openings, cut high along the crease where her legs join (measured on her model: the skin hands over to the
	// thigh bones about here), so seated or kneeling the bottoms stay on her hips and never reach down her thighs. A
	// covered gusset between, and the full seat behind, a little higher at the outside than before.
	float front = mix(0.795, 0.905, smoothstep(0.03, 0.09, ax)) + 0.025 * smoothstep(0.10, 0.16, ax);
	float behind = mix(0.79, 0.87, smoothstep(0.04, 0.16, ax));
	float opening = y - mix(front, behind, bk);
	float bottom = min(min(waist - y, opening), y - 0.74);
	float arm_cut = (0.5 - a) * 0.06 + step(1.24, y) * step(ax, 0.104);
	return min(max(top, bottom), arm_cut);
}

void fragment() {
	float cover = shorts ? min(min(1.03 - rest.y, rest.y - 0.56), (0.5 - arm) * 0.06) : (style == 1 ? halter(rest, arm) : (style == 2 ? towel(rest, arm) : suit(rest, arm)));
	if (wrap) {
		cover = min(rest.y - 0.66, (0.6 - arm) * 0.1);
	}
	// wet: below the water, with a soft wicking line a little above it, or still damp from the bath
	float wet = max(smoothstep(water_line + 0.035, water_line - 0.005, world.y), damp);
	vec3 cloth;
	float rough;
	float strength = 0.6;
	if (cover < 0.0 && style != 0 && !wrap) {
		discard;
	}
	if (!wrap && style != 0) {
		float knit = style == 1
			? 1.0 - 0.10 * smoothstep(0.098, 0.125, abs(rest.x)) * step(rest.y, 1.25) * step(1.10, rest.y) * step(rest.z, 0.0) * (0.5 + 0.5 * sin(rest.y * 380.0))
			: (0.93 + 0.07 * sin(rest.x * 40.0 + rest.y * 25.0)) * (1.0 - 0.14 * smoothstep(0.05, 0.0, length(rest.xy - vec2(0.0, 1.17))) * step(rest.z, 0.0));
		cloth = colour * knit;
		rough = style == 2 ? 1.0 : 0.85;
		strength = 0.0;
		if (style == 2) {
			EMISSION = vec3(0.125, 0.235, 0.267) * 0.25 * (1.0 - wet);
		}
		ALBEDO = cloth * mix(1.0, style == 2 ? 0.8 : 0.62, wet);
		ROUGHNESS = mix(rough, 0.32, wet);
		SPECULAR = mix(0.4, 0.65, wet);
		NORMAL_MAP_DEPTH = 0.0;
	} else if (!wrap) {
		if (cover < 0.0) {
			discard;
		}
		// the under-band of the top and the waistband: double-layered, a shade deeper
		float band = (1.0 - smoothstep(0.026, 0.032, rest.y - 1.112)) * step(1.06, rest.y);
		float waist_band = (1.0 - smoothstep(0.014, 0.019, mix(0.990, 1.002, smoothstep(-0.03, 0.05, rest.z)) - rest.y)) * step(rest.y, 1.05);
		// every edge is bound: a rolled 5 mm hem that is lighter on its crown and shadowed just inside
		float hem = 1.0 - smoothstep(0.0, 0.006, cover);
		float lip = smoothstep(0.004, 0.008, cover) * (1.0 - smoothstep(0.008, 0.013, cover));
		cloth = shorts ? colour : colour * mix(1.0, 0.8, band) * mix(1.0, 0.86, waist_band);
		cloth *= mix(1.0, 1.12, hem) * mix(1.0, 0.82, lip);
		rough = 0.78;
		if (!shorts) {
			// a fine knit rib running down the cloth, and soft pull lines where the band and waistband hold it (FWI-131)
			float rib = sin(rest.x * 980.0 + rest.z * 520.0);
			float pull = sin(atan(rest.x, rest.z) * 22.0) * (1.0 - smoothstep(0.0, 0.05, abs(rest.y - 1.09))) * step(1.06, rest.y)
					+ sin(atan(rest.x, rest.z) * 16.0) * (1.0 - smoothstep(0.0, 0.04, abs(rest.y - 0.97))) * step(rest.y, 1.0);
			cloth *= 1.0 + 0.035 * rib - 0.05 * max(pull, 0.0);
			NORMAL_MAP = normalize(vec3(0.5 + 0.18 * rib + 0.08 * pull, 0.5, 1.0));
			strength = 0.35;
			// a small tied bow at the front of the top, between the cups, in the binding's colour
			vec2 b = vec2(rest.x, rest.y - 1.128);
			float front_k = step(-0.02, -rest.z);
			float wing = step(abs(b.y) * 1.6, 0.012 - abs(abs(b.x) - 0.011) * 0.9) * step(abs(b.x), 0.024);
			float knot = step(length(b * vec2(1.0, 1.3)), 0.0055);
			float tails = step(abs(abs(b.x) - 0.004 - (-b.y - 0.004) * 0.35), 0.0028) * step(b.y, -0.004) * step(-0.03, b.y);
			float bow = max(max(wing, knot), tails) * front_k;
			cloth = mix(cloth, colour * mix(1.18, 0.95, knot) * (1.0 - 0.18 * smoothstep(0.004, 0.012, abs(b.x)) * wing), bow);
			NORMAL_MAP = mix(NORMAL_MAP, normalize(vec3(0.5 + sign(b.x) * 0.25 * wing, 0.5 - 0.2 * knot, 1.0)), bow);
		}
	} else if (cover < 0.0) {
		// your arms and shins: skin, a little glossy when wet
		cloth = texture(skin, UV).rgb * mix(1.0, 1.36, wet);
		rough = 0.7;
	} else {
		// linen: a stripe in the weave, a sash tied at the waist, a rolled and tucked top edge, soft folds in the skirt, a bound hem
		float weave_k = 0.92 + 0.08 * step(0.5, fract(rest.y * 55.0)) + 0.04 * step(0.5, fract(rest.x * 55.0));
		float sash = step(abs(rest.y - 1.04), 0.024);
		float knot = step(abs(rest.y - 1.04), 0.04) * step(length(rest.xz - vec2(0.09, 0.09)), 0.035);
		float roll = smoothstep(1.375, 1.39, rest.y) * (1.0 - smoothstep(1.405, 1.42, rest.y));        // the tuck under your arms
		float above = smoothstep(1.405, 1.42, rest.y);
		float hem = 1.0 - step(0.022, cover);
		float fold = rest.y < 1.0 ? sin(atan(rest.x, rest.z) * 9.0 + rest.y * 4.0) * smoothstep(1.0, 0.72, rest.y) : 0.0;
		cloth = mix(colour * weave_k, trim * weave_k, max(max(sash, knot), hem));
		cloth *= 1.0 + 0.16 * roll - 0.06 * above + 0.07 * fold;
		rough = 1.0;
		NORMAL_MAP = vec3(0.5 + 0.06 * fold + 0.12 * roll, 0.5, 1.0);
		EMISSION = cloth * 0.1 * (1.0 - wet);
	}
	ALBEDO = cloth * mix(1.0, 0.62, wet);
	if (wrap && cover >= 0.0) {
		// seen through the water a dark wet linen would fade into it and leave your knees on their own: it keeps its colour
		EMISSION += cloth * 1.1 * smoothstep(water_line, water_line - 0.08, world.y);
	}
	ROUGHNESS = mix(rough, 0.32, wet);
	SPECULAR = mix(0.4, 0.65, wet);
	NORMAL_MAP_DEPTH = strength * mix(1.0, 0.55, wet);
}
