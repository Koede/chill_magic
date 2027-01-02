#[compute]
#version 450
#include "clean_common.glslinc"
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D in_a;
layout(set = 0, binding = 1) uniform sampler2D in_b;
layout(set = 0, binding = 2) uniform sampler2D in_s;
layout(set = 0, binding = 3) uniform sampler2D guide;
layout(set = 0, binding = 4) uniform sampler2D memory;
layout(set = 0, binding = 5, rgba16f) uniform restrict writeonly image2D out_a;
layout(set = 0, binding = 6, rgba16f) uniform restrict writeonly image2D out_b;
layout(set = 0, binding = 7, rgba16f) uniform restrict writeonly image2D out_s;
layout(push_constant) uniform Step { int far; int pass; int pad0; int pad1; } st;

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(p, cam.size.xy))) return;
	vec4 g = texelFetch(guide, p, 0), a = texelFetch(in_a, p, 0), b = texelFetch(in_b, p, 0), s = texelFetch(in_s, p, 0), m = texelFetch(memory, p, 0);
	if (g.x <= 0.0) { imageStore(out_a, p, a); imageStore(out_b, p, b); imageStore(out_s, p, s); return; }
	vec2 px = vec2(cam.size.zw / cam.size.xy), full = vec2(cam.size.zw);
	vec3 n = unpack(g.y), mn = unpack(g.w), at = world_from((vec2(p) * px + 0.5) / full, g.x);
	// how unsure the light here still is: wide and trusting while new, close and careful once it has settled
	float var = max(m.y - a.w * a.w, 0.0) / max(m.z, 1.0);
	float sig = sqrt(var) * 3.0 + a.w * mix(1.5, 0.12, clamp(m.z / 24.0, 0.0, 1.0)) * (st.pass == 0 ? 1.0 : 0.6) + 1e-4;
	// mirrored light only spreads as far as its roughness would
	float reach = (0.35 + 90.0 * g.z * g.z) * clamp(s.a / (s.a + g.x) * 2.0, 0.15, 1.0) * mix(2.0, 1.0, clamp(m.w / 12.0, 0.0, 1.0));
	float spread = float(st.far), ss = exp(-spread * spread / (reach * reach + 1e-3) * 0.5);
	vec4 ta = a, tb = b, ts = s; float w = 1.0, wsp = 1.0; float ls = luma(log2(s.rgb + 0.02));
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		if (x == 0 && y == 0) continue;
		ivec2 q = p + ivec2(x, y) * st.far;
		if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, cam.size.xy))) continue;
		vec4 qg = texelFetch(guide, q, 0);
		if (qg.x <= 0.0) continue;
		vec3 d = world_from((vec2(q) * px + 0.5) / full, qg.x) - at;
		float k = (x == 0 || y == 0) ? 0.5 : 0.25;
		float off = abs(dot(d, n)) / (0.004 + g.x * 0.004);
		float wn = pow(max(dot(n, unpack(qg.y)), 0.0), 24.0);
		float geo = k * exp(-off) * wn;
		if (geo < 1e-4) continue;
		vec4 qa = texelFetch(in_a, q, 0);
		float wd = geo * exp(-abs(qa.w - a.w) / sig);
		ta += qa * wd; tb += texelFetch(in_b, q, 0) * wd; w += wd;
		if (ss > 0.02) {
			vec4 qs = texelFetch(in_s, q, 0);
			float ws = k * exp(-off) * ss * pow(max(dot(mn, unpack(qg.w)), 0.0), mix(400.0, 24.0, sqrt(g.z))) * exp(-abs(qg.z - g.z) * 12.0) * exp(-abs(luma(log2(qs.rgb + 0.02)) - ls) * 0.6);
			ts += qs * ws; wsp += ws;
		}
	}
	imageStore(out_a, p, ta / w); imageStore(out_b, p, tb / w); imageStore(out_s, p, ts / wsp);
}
