#[compute]
#version 450
#include "clean_common.glslinc"
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D in_a;
layout(set = 0, binding = 1) uniform sampler2D in_b;
layout(set = 0, binding = 2) uniform sampler2D in_s;
layout(set = 0, binding = 3) uniform sampler2D guide;
layout(set = 0, binding = 4) uniform sampler2D depth_tex;
layout(set = 0, binding = 5) uniform sampler2D normal_tex;
layout(set = 0, binding = 6, rgba16f) uniform restrict writeonly image2D out_a;
layout(set = 0, binding = 7, rgba16f) uniform restrict writeonly image2D out_b;
layout(set = 0, binding = 8, rgba16f) uniform restrict writeonly image2D out_s;

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(p, cam.size.zw))) return;
	float raw = texelFetch(depth_tex, p, 0).r;
	if (raw <= 0.0) { imageStore(out_a, p, vec4(0.0)); imageStore(out_b, p, vec4(0.0)); imageStore(out_s, p, vec4(0.0)); return; }
	float dist = cam.lens_z.y / (raw + cam.lens_z.x);
	vec4 nr = texelFetch(normal_tex, p, 0);
	vec3 mn = normalize(mat3(cam.cam) * (nr.xyz * 2.0 - 1.0));
	vec2 uv = (vec2(p) + 0.5) / vec2(cam.size.zw); vec3 at = world_from(uv, dist);
	vec2 k = vec2(cam.size.zw) / vec2(cam.size.xy), t = vec2(p) / k; ivec2 i = ivec2(floor(t)); vec2 f = fract(t);
	vec4 a = vec4(0.0), b = vec4(0.0), s = vec4(0.0); float w = 0.0, ws = 0.0; float near = 1e9; ivec2 best = i;
	for (int y = -1; y <= 2; y++) for (int x = -1; x <= 2; x++) {
		ivec2 q = i + ivec2(x, y);
		if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, cam.size.xy))) continue;
		vec4 g = texelFetch(guide, q, 0);
		if (g.x <= 0.0) continue;
		vec3 gn = unpack(g.y), d = world_from((vec2(q) * k + 0.5) / vec2(cam.size.zw), g.x) - at;
		float off = abs(dot(d, gn)), far = length(vec2(x, y) - f);
		float score = off + length(d) * 0.1 + (1.0 - max(dot(gn, mn), 0.0)) * 0.05 * dist;
		if (score < near) { near = score; best = q; }
		float l = exp(-far * far * 1.3) * exp(-off / (0.003 + dist * 0.003)) * (0.02 + max(dot(gn, mn), 0.0));
		float lw = l * l * l;
		a += texelFetch(in_a, q, 0) * l; b += texelFetch(in_b, q, 0) * l; w += l;
		float m = exp(-far * far * 2.5) * exp(-off / (0.003 + dist * 0.003)) * pow(max(dot(unpack(g.w), mn), 0.0), 40.0) + lw * 1e-3;
		s += texelFetch(in_s, q, 0) * m; ws += m;
	}
	if (w < 1e-3) { a = texelFetch(in_a, best, 0); b = texelFetch(in_b, best, 0); w = 1.0; }
	if (ws < 1e-6) { s = texelFetch(in_s, best, 0); ws = 1.0; }
	imageStore(out_a, p, a / w); imageStore(out_b, p, b / w); imageStore(out_s, p, s / ws);
}
