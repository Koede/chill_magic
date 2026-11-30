// Elenwë's opaque, full-coverage sage swimsuit (design bible section 20, row 38), ported from SUIT_GLSL in
// web/bathhouse/lb-figures.js: an athletic top with full cups, a wide band and straps, and high-waisted full-seat
// bottoms. It is a shell 4 mm out from her body; the outline is worked out per pixel in her rest pose.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 colour : source_color = vec3(0.357, 0.541, 0.447);
uniform bool shorts = false;      // plain shorts from the waist to above the knee, worn under a skirt
varying vec3 rest;
varying float arm;

void vertex() {
	rest = CUSTOM0.xyz;
	arm = CUSTOM0.w;
	VERTEX += NORMAL * 0.004;
}

float suit(vec3 p, float a) {
	float ax = abs(p.x), y = p.y, bk = smoothstep(-0.03, 0.05, p.z);
	float neck = mix(1.262, 1.302, smoothstep(0.0, 0.045, ax));
	float edge = mix(mix(neck, 1.236, smoothstep(0.100, 0.128, ax)), 1.214, bk);
	float strap = 0.0175 - abs(ax - 0.0825);
	float top = min(y - 1.100, max(edge - y, strap));
	float waist = mix(0.990, 1.002, bk);
	float u = smoothstep(0.02, 0.15, ax);
	float leg = mix(mix(0.785, 0.915, u), mix(0.785, 0.845, u), bk);
	float bottom = min(waist - y, y - leg);
	float arm_cut = (0.5 - a) * 0.06 + step(1.24, y) * step(ax, 0.104);
	return min(max(top, bottom), arm_cut);
}

void fragment() {
	float cover = shorts ? min(min(1.03 - rest.y, rest.y - 0.56), (0.5 - arm) * 0.06) : suit(rest, arm);
	if (cover < 0.0) {
		discard;
	}
	float band = (1.0 - smoothstep(0.026, 0.032, rest.y - 1.112)) * step(1.06, rest.y);
	float waist_band = (1.0 - smoothstep(0.014, 0.019, mix(0.990, 1.002, smoothstep(-0.03, 0.05, rest.z)) - rest.y)) * step(rest.y, 1.05);
	ALBEDO = shorts ? colour : colour * mix(1.0, 0.76, band) * mix(1.0, 0.84, waist_band);
	ROUGHNESS = 0.85;
}
