// What the magic shaders share: cheap hashes, value noise and a soft line. Everything magical glows in its own colour
// and only its heart goes pale, so a spell's hue still reads through the bloom.
float mh1(float p) { p = fract(p * 0.1031); p *= p + 33.33; return fract(p * (p + p)); }
float mh2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float mnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mh2(i), mh2(i + vec2(1.0, 0.0)), f.x), mix(mh2(i + vec2(0.0, 1.0)), mh2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float mfbm(vec2 p) { return mnoise(p) * 0.55 + mnoise(p * 2.03 + 7.1) * 0.3 + mnoise(p * 4.1 + 3.3) * 0.15; }
// the distance d from a line of half width w, as a lit filament: a crisp heart and a soft fall-off
float mline(float d, float w) { return smoothstep(w, w * 0.35, d) + 0.3 * exp(-d / (w * 3.0)); }
// colour for a brightness: the hue, going pale only where it is hottest
vec3 mheat(vec3 tint, float k) { return tint * k + vec3(1.0, 0.96, 0.9) * max(k - 0.85, 0.0) * 0.8; }
float mh3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float mnoise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(mh3(i), mh3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(mh3(i + vec3(0.0, 1.0, 0.0)), mh3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(mh3(i + vec3(0.0, 0.0, 1.0)), mh3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(mh3(i + vec3(0.0, 1.0, 1.0)), mh3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
float mfbm3(vec3 p) { return mnoise3(p) * 0.55 + mnoise3(p * 2.1 + 5.2) * 0.3 + mnoise3(p * 4.3 + 1.7) * 0.15; }
// how thick a small puff of vapour is at p (-1 to 1 across its card): a soft ball worn into curls that slowly turn over,
// so a crowd of them reads as one drifting body and never as a heap of discs. `seed` sets each apart
float mpuff(vec2 p, float seed, float t) {
	float r = length(p);
	float a = seed * 40.0 + t * (seed - 0.5) * 0.5;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float n = mfbm(q * 1.7 + vec2(seed * 31.0, t * 0.22));
	float curl = mfbm(q * 3.4 + n * 1.8 - vec2(t * 0.1, seed * 17.0));
	float ball = smoothstep(1.0, 0.0, r);
	return ball * smoothstep(0.22, 0.78, ball * 0.75 + curl * 0.62);
}
