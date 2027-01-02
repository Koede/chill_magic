#[compute]
#version 450
#include "clean_common.glslinc"
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D now_a;
layout(set = 0, binding = 1) uniform sampler2D now_b;
layout(set = 0, binding = 2) uniform sampler2D now_s;
layout(set = 0, binding = 3) uniform sampler2D now_g;
layout(set = 0, binding = 4) uniform sampler2D was_a;
layout(set = 0, binding = 5) uniform sampler2D was_b;
layout(set = 0, binding = 6) uniform sampler2D was_s;
layout(set = 0, binding = 7) uniform sampler2D was_g;
layout(set = 0, binding = 8) uniform sampler2D was_m;
layout(set = 0, binding = 9, rgba16f) uniform restrict writeonly image2D out_a;
layout(set = 0, binding = 10, rgba16f) uniform restrict writeonly image2D out_b;
layout(set = 0, binding = 11, rgba16f) uniform restrict writeonly image2D out_s;
layout(set = 0, binding = 12, rgba16f) uniform restrict writeonly image2D out_m;      // quick average, square of brightness, frames remembered, the same for mirrored light

bool was_here(vec3 at, out vec2 uv, out float dist) {
	vec3 v = (cam.was * vec4(at, 1.0)).xyz;
	dist = -v.z;
	vec2 ndc = vec2(v.x * cam.was_lens.x, v.y * cam.was_lens.y) / max(dist, 1e-4) - cam.was_lens.zw;
	uv = ndc * 0.5 + 0.5;
	return dist > 0.01 && all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
}

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(p, cam.size.xy))) return;
	vec4 g = texelFetch(now_g, p, 0), a = texelFetch(now_a, p, 0), b = texelFetch(now_b, p, 0), s = texelFetch(now_s, p, 0);
	if (g.x <= 0.0) { imageStore(out_a, p, vec4(0.0)); imageStore(out_b, p, vec4(0.0)); imageStore(out_s, p, vec4(0.0)); imageStore(out_m, p, vec4(0.0)); return; }
	vec2 here = (vec2(p * cam.how.z) + 0.5) / vec2(cam.size.zw);
	vec3 n = unpack(g.y), at = world_from(here, g.x);
	float tol = 0.01 + g.x * 0.012;

	vec4 ha = vec4(0.0), hb = vec4(0.0), hm = vec4(0.0), hs = vec4(0.0); float sum = 0.0;
	vec2 uv; float dist;
	if (cam.how.y == 0 && was_here(at, uv, dist)) {
		vec2 t = (uv * vec2(cam.size.zw) - 0.5) / float(cam.how.z); ivec2 i = ivec2(floor(t)); vec2 f = fract(t);
		for (int k = 0; k < 4; k++) {
			ivec2 o = ivec2(k & 1, k >> 1), q = clamp(i + o, ivec2(0), cam.size.xy - 1);
			vec4 wg = texelFetch(was_g, q, 0);
			if (wg.x <= 0.0 || abs(wg.x - dist) > tol * 2.0 || dot(unpack(wg.y), n) < 0.85) continue;
			float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y) + 1e-3;
			vec4 wa = texelFetch(was_a, q, 0), wb = texelFetch(was_b, q, 0), wm = texelFetch(was_m, q, 0), ws = texelFetch(was_s, q, 0);
			if (broken(wa) || broken(wb) || broken(wm) || broken(ws)) continue;
			ha += wa * w; hb += wb * w; hm += wm * w; hs += ws * w; sum += w;
		}
	}
	// the neighbourhood now: what the light here can be, so an old frame that no longer fits is let go
	float m1 = 0.0, m2 = 0.0; vec3 s1 = vec3(0.0), s2 = vec3(0.0); float c = 0.0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		ivec2 q = clamp(p + ivec2(x, y), ivec2(0), cam.size.xy - 1);
		vec4 qg = texelFetch(now_g, q, 0);
		if (qg.x <= 0.0 || abs(qg.x - g.x) > tol * 6.0) continue;
		float l = texelFetch(now_a, q, 0).w; vec3 sp = log2(texelFetch(now_s, q, 0).rgb + 0.02);
		m1 += l; m2 += l * l; s1 += sp; s2 += sp * sp; c += 1.0;
	}
	m1 /= c; m2 /= c; s1 /= c; s2 /= c;

	float most = float(cam.how.x), len = 1.0, quick = a.w, sq = a.w * a.w, slen = 1.0;
	if (sum > 0.01) {
		ha /= sum; hb /= sum; hm /= sum; hs /= sum;
		len = min(hm.z + 1.0, most);
		quick = mix(hm.x, mix(a.w, m1, 0.5), 1.0 / min(len, 8.0));
		float dev = sqrt(max(m2 - m1 * m1, 0.0)) / 5.0 + 0.02 * quick + 0.002;
		float held = clamp(ha.w, quick - dev * 3.0, quick + dev * 3.0);
		if (ha.w > 1e-5) { float k = held / ha.w; if (abs(k - 1.0) > 0.25) len = max(len * 0.7, min(len, 8.0)); ha *= k; hb.xy *= k; }
		float al = 1.0 / len;
		a = mix(ha, a, al); b = mix(hb, b, al); sq = mix(hm.y, sq, al);
		slen = min(hm.w + 1.0, most);
	}
	// mirrored light moves with what is in the mirror, not with the mirror: look for it where that was
	if (s.a > 0.0 && g.z < 0.35 && cam.how.y == 0) {
		vec3 eye = normalize(at - cam.cam[3].xyz);
		if (was_here(at + eye * s.a * (1.0 - g.z * 2.0), uv, dist)) {
			vec2 t = uv * vec2(cam.size.zw) / float(cam.how.z); ivec2 q = clamp(ivec2(t), ivec2(0), cam.size.xy - 1);
			vec4 wg = texelFetch(was_g, q, 0);
			if (wg.x > 0.0 && dot(unpack(wg.y), n) > 0.9) { vec4 h = textureLod(was_s, t / vec2(cam.size.xy), 0.0); if (!broken(h)) { hs = h; slen = min(texelFetch(was_m, q, 0).w + 1.0, most); } }
		}
	}
	if (slen > 1.0) {
		vec3 dev = sqrt(max(s2 - s1 * s1, vec3(0.0))) * mix(1.2, 2.5, smoothstep(0.1, 0.4, g.z)) + 0.1;
		hs.rgb = max(exp2(clamp(log2(hs.rgb + 0.02), s1 - dev, s1 + dev)) - 0.02, vec3(0.0));
		float longest = mix(6.0, most, smoothstep(0.0, 0.3, g.z));
		slen = min(slen, longest);
		s = mix(hs, s, 1.0 / slen);
	}
	vec4 m = vec4(quick, sq, len, slen);
	if (broken(a) || broken(b) || broken(s) || broken(m)) { a = vec4(0.0); b = vec4(0.0); s = vec4(0.0); m = vec4(0.0, 0.0, 1.0, 1.0); }
	imageStore(out_a, p, a); imageStore(out_b, p, b); imageStore(out_s, p, s); imageStore(out_m, p, m);
}
