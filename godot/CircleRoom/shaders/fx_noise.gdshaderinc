// The noise that fire, smoke and steam are torn with. Whole-number hashing, so two cells that share a corner always agree
// about it on every graphics card.
float fx_h(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + ivec2(32768));
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n >> 8u) / 16777216.0;
}
float fx_vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(fx_h(i), fx_h(i + vec2(1, 0)), f.x), mix(fx_h(i + vec2(0, 1)), fx_h(i + vec2(1, 1)), f.x), f.y);
}
float fx_fbm(vec2 p) {
	float a = 0.53, s = 0.0;
	mat2 m = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) { s += a * fx_vn(p); p = m * p * 2.03 + 7.7; a *= 0.5; }
	return s;
}
