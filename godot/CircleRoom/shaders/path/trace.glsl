#[raygen]
#version 460
#extension GL_EXT_ray_tracing : enable
#include "path_common.glslinc"

layout(set = 1, binding = 0) uniform sampler2D depth_tex;
layout(set = 1, binding = 1) uniform sampler2D normal_tex;
layout(set = 1, binding = 2, rgba16f) uniform restrict writeonly image2D out_a;       // light arriving: direction * brightness, brightness
layout(set = 1, binding = 3, rgba16f) uniform restrict writeonly image2D out_b;       // its colour (Co, Cg), how near the first thing is
layout(set = 1, binding = 4, rgba16f) uniform restrict writeonly image2D out_s;       // mirrored light, how far it came
layout(set = 1, binding = 5, rgba32f) uniform restrict writeonly image2D out_g;       // guide: distance, flat normal (octahedral, packed), roughness, mapped normal (packed)

layout(location = 0) rayPayloadEXT Hit hit;

const float PI = 3.14159265;
uint seed;
uint pcg() { seed = seed * 747796405u + 2891336453u; uint w = ((seed >> ((seed >> 28u) + 4u)) ^ seed) * 277803737u; return (w >> 22u) ^ w; }
float rnd() { return float(pcg() >> 8) * (1.0 / 16777216.0); }
float luma(vec3 c) { return dot(c, vec3(0.25, 0.5, 0.25)); }
// one number that is not a number would spread over the whole picture, through the memory of earlier frames and the glow
bool broken(vec3 c) { return any(equal(floatBitsToUint(c) & 0x7f800000u, uvec3(0x7f800000u))); }
vec2 oct(vec3 n) { n /= abs(n.x) + abs(n.y) + abs(n.z); vec2 o = n.z >= 0.0 ? n.xy : (1.0 - abs(n.yx)) * mix(vec2(-1.0), vec2(1.0), greaterThanEqual(n.xy, vec2(0.0))); return o; }
float pack(vec3 n) { vec2 o = round((oct(n) * 0.5 + 0.5) * 4095.0); return o.x * 4096.0 + o.y; }
mat3 frame_of(vec3 n) { float s = n.z >= 0.0 ? 1.0 : -1.0; float a = -1.0 / (s + n.z); float b = n.x * n.y * a; return mat3(vec3(1.0 + s * n.x * n.x * a, s * b, -s * n.x), vec3(b, s + n.y * n.y * a, -n.y), n); }

vec3 view_at(ivec2 p, out float raw) {
	raw = texelFetch(depth_tex, p, 0).r;
	vec2 ndc = (vec2(p) + 0.5) / vec2(fr.size.zw) * 2.0 - 1.0;
	float z = -fr.lens_z.y / (raw + fr.lens_z.x);      // (Godot keeps depth the other way round, 1 near and 0 far, and its lens already has the picture's top at the top)
	return vec3(-z * (ndc.x + fr.lens.z) / fr.lens.x, -z * (ndc.y + fr.lens.w) / fr.lens.y, z);
}

vec3 sky(vec3 d) { return d.y > 0.0 ? mix(fr.sky_side.rgb, fr.sky_up.rgb, d.y) : mix(fr.sky_side.rgb, fr.sky_down.rgb, -d.y); }

// the light one lamp would throw on a point, before anything is in the way
vec3 lamp_light(Lamp l, vec3 p, vec3 n, vec3 spot, out vec3 to, out float far) {
	if (l.colour_kind.w > 1.5) {
		to = -l.dir_cone.xyz; far = 400.0;
		return l.colour_kind.rgb * max(dot(n, to), 0.0);
	}
	vec3 v = spot - p; far = length(v); to = v / max(far, 1e-4);
	if (l.colour_kind.w > 2.5)      // a window: the sky's light from the whole of the glass
		return l.colour_kind.rgb * max(dot(n, to), 0.0) * abs(dot(to, normalize(cross(l.dir_cone.xyz, l.fall.xyz)))) * l.at_range.w / (3.14159265 * max(far * far, 0.15));
	float d = length(l.at_range.xyz - p);
	float nd = d / l.at_range.w; nd *= nd; nd *= nd; nd = max(1.0 - nd, 0.0);
	float a = nd * nd * pow(max(d, 0.05), -l.fall.x);
	if (l.colour_kind.w > 0.5) {
		float c = max(dot(-to, l.dir_cone.xyz), l.dir_cone.w);
		a *= 1.0 - pow(max(1e-4, (1.0 - c) / (1.0 - l.dir_cone.w)), l.fall.y);
	}
	return l.colour_kind.rgb * a * max(dot(n, to), 0.0);
}

bool seen(vec3 p, vec3 to, float far, uint mask) {
	hit.t = 1.0; hit.spread = 0.0;
	traceRayEXT(tlas, gl_RayFlagsTerminateOnFirstHitEXT | gl_RayFlagsSkipClosestHitShaderEXT, mask, 0, 0, 0, p, 0.0, to, far, 0);
	return hit.t < 0.0;
}

// one lamp, picked by how much it would give here, and whether it can be seen. which: 0 every lamp, 1 only those with no shadow map
vec3 lamps_at(vec3 p, vec3 n, int which, out vec3 to) {
	float sum = 0.0, far = 0.0; vec3 got = vec3(0.0); float got_w = 1.0; float stop = 0.0; uint mask = 1u; to = n;
	for (int i = 0; i < fr.count.y; i++) {
		Lamp l = lamps[i];
		if (which == 1 && l.fall.w < 0.0) continue;
		vec3 r = vec3(rnd(), rnd(), rnd()) * 2.0 - 1.0;
		vec3 t; float f;
		vec3 c = lamp_light(l, p, n, l.at_range.xyz + (l.colour_kind.w > 2.5 ? l.dir_cone.xyz * r.x + l.fall.xyz * r.y : r * l.fall.z), t, f);
		float w = luma(c);
		if (!(w > 1e-5 && w < 1e6)) continue;
		sum += w;
		if (rnd() * sum < w) { got = c; got_w = w; to = t; far = f; stop = abs(l.fall.w); mask = l.fall.w < 0.0 ? 2u : 1u; }
	}
	if (sum <= 0.0 || !seen(p, to, max(far - stop, 0.01), mask)) return vec3(0.0);
	return got * (sum / got_w);
}

vec3 shade_path(vec3 p, vec3 d, float spread, bool mirror, out float first) {
	vec3 sum = vec3(0.0), carry = vec3(1.0);
	first = 60.0;
	for (int b = 0; b <= fr.count.z; b++) {
		hit.spread = spread;
		traceRayEXT(tlas, gl_RayFlagsNoneEXT, 1, 0, 0, 0, p, 0.0, d, 200.0, 0);
		if (hit.t < 0.0) { sum += carry * sky(d); break; }
		if (b == 0) { first = hit.t; if (!mirror) sum += fr.fill.rgb * fr.sky_side.w * clamp(first / 2.5, 0.0, 1.0); }      // a little of the room's own fill, as far as it can reach in
		vec3 n = hit.n, alb = hit.albedo, glow = hit.glow;
		vec3 at = p + d * hit.t + n * (0.002 + hit.t * 0.0005);
		sum += carry * (mirror && b == 0 ? glow : min(glow * hit.spread, vec3(8.0)));
		carry *= alb;
		if (b == fr.count.z || max(carry.r, max(carry.g, carry.b)) < 0.02) { sum += carry * fr.fill.rgb * fr.sky_up.w; break; }
		vec3 to;
		sum += carry * lamps_at(at, n, 0, to);
		float u = rnd(), a = rnd() * 2.0 * PI, r = sqrt(u);
		p = at; d = normalize(frame_of(n) * vec3(r * cos(a), r * sin(a), sqrt(1.0 - u))); spread = 0.3; mirror = false;
	}
	if (broken(sum)) return vec3(0.0);
	float l = luma(sum);
	return l > fr.fill.w ? sum * (fr.fill.w / l) : sum;
}

void main() {
	ivec2 q = ivec2(gl_LaunchIDEXT.xy);
	ivec2 p = min(q * int(fr.lens_z.z + 0.5), fr.size.zw - 1);
	seed = uint(q.x) * 1973u + uint(q.y) * 9277u + uint(fr.count.x) * 26699u | 1u; pcg(); pcg();
	float raw;
	vec3 v = view_at(p, raw);
	if (raw <= 0.0) { imageStore(out_a, q, vec4(0.0)); imageStore(out_b, q, vec4(0.0)); imageStore(out_s, q, vec4(0.0)); imageStore(out_g, q, vec4(0.0)); return; }
	vec4 nr = texelFetch(normal_tex, p, 0);
	vec3 m = nr.xyz * 2.0 - 1.0; float ml = length(m); m = ml > 1e-3 ? m / ml : -normalize(v);
	float rough = nr.w > 0.5 ? 1.0 - nr.w : nr.w;
	rough = clamp(rough / (127.0 / 255.0), 0.0, 1.0);
	// the surface's own flat facing, from its neighbours: the nearer of the two on each side
	float r0; vec3 l = view_at(p + ivec2(-1, 0), r0) - v, r = view_at(p + ivec2(1, 0), r0) - v, u = view_at(p + ivec2(0, -1), r0) - v, d = view_at(p + ivec2(0, 1), r0) - v;
	vec3 hx = p.x > 0 && (abs(l.z) < abs(r.z) || p.x >= fr.size.z - 1) ? -l : r, hy = p.y > 0 && (abs(u.z) < abs(d.z) || p.y >= fr.size.w - 1) ? u : -d;
	vec3 flat_n = cross(hx, hy); float fl = length(flat_n); flat_n = fl > 1e-12 ? flat_n / fl : m;
	if (dot(flat_n, v) > 0.0) flat_n = -flat_n;
	if (dot(flat_n, m) < 0.5) flat_n = m;
	mat3 rot = mat3(fr.cam);
	vec3 n = normalize(rot * flat_n), mn = normalize(rot * m), eye = normalize(rot * v), at = (fr.cam * vec4(v, 1.0)).xyz;
	float dist = -v.z;
	at += n * (0.003 + dist * 0.0015);

	float a = rnd() * 2.0 * PI, uu = rnd(), rr = sqrt(uu), first;
	vec3 dir = normalize(frame_of(n) * vec3(rr * cos(a), rr * sin(a), sqrt(1.0 - uu)));
	vec3 c = shade_path(at, dir, 0.25, false, first);
	float y = luma(c);
	vec4 la = vec4(dir * y, y);
	vec3 spec_lamp = vec3(0.0);
	if (fr.count.w == 1) {      // lamps with no shadow map of their own light the room from here
		vec3 to; vec3 e = lamps_at(at, n, 1, to);
		float ly = luma(e);
		if (ly > 0.0) {
			c += e; la += vec4(to * ly, ly); y += ly;
			vec3 h = normalize(to - eye); float al = max(rough * rough, 0.03), nh = max(dot(mn, h), 0.0), nl = max(dot(mn, to), 0.0), nv = max(dot(mn, -eye), 0.05);
			float dd = al * al / (PI * pow(nh * nh * (al * al - 1.0) + 1.0, 2.0)), gg = 0.5 / (nl * (nv * (1.0 - al) + al) + nv * (nl * (1.0 - al) + al) + 1e-4);
			spec_lamp = e / max(dot(n, to), 0.05) * nl * min(PI * dd * gg, 30.0) * 0.4;
		}
	}
	if (broken(la.xyz) || broken(vec3(la.w, c.r, c.b)) || broken(c)) { la = vec4(0.0); c = vec3(0.0); }
	if (la.w > fr.fill.w * 4.0) { float over = fr.fill.w * 4.0 / la.w; la *= over; c *= over; }
	imageStore(out_a, q, la);
	imageStore(out_b, q, vec4(c.r - c.b, c.g - 0.5 * (c.r + c.b), min(first, 60.0), 0.0));

	vec3 s = vec3(0.0); float sd = 0.0;
	if (rough < 0.65) {
		float al = max(rough * rough, 0.0005); vec3 rd = reflect(eye, mn);
		if (rough > 0.03) {      // one of the directions this roughness would mirror (the visible part of the GGX lobe)
			mat3 f = frame_of(mn); vec3 ve = -eye * f; vec3 vh = normalize(vec3(al * ve.xy, ve.z));
			float ph = 2.0 * PI * rnd(), z = (1.0 - rnd()) * (1.0 + vh.z) - vh.z, st = sqrt(clamp(1.0 - z * z, 0.0, 1.0));
			vec3 h = vec3(st * cos(ph), st * sin(ph), z) + vh; h = normalize(f * normalize(vec3(al * h.xy, max(h.z, 1e-4))));
			rd = reflect(eye, h);
		}
		if (dot(rd, n) < 0.01) rd = normalize(rd + n * (0.02 - dot(rd, n)));
		s = shade_path(at, rd, 0.001 + al * 0.5, true, sd);
	}
	if (!broken(spec_lamp)) s += spec_lamp;
	float sl = luma(s); if (sl > fr.fill.w * 2.0) s *= fr.fill.w * 2.0 / sl;
	imageStore(out_s, q, vec4(s, sd));
	imageStore(out_g, q, vec4(dist, pack(n), rough, pack(mn)));
}

#[miss]
#version 460
#extension GL_EXT_ray_tracing : enable
#include "path_common.glslinc"
layout(location = 0) rayPayloadInEXT Hit hit;
void main() { hit.t = -1.0; }

#[closest_hit]
#version 460
#extension GL_EXT_ray_tracing : enable
#extension GL_EXT_nonuniform_qualifier : enable
#include "path_common.glslinc"
layout(location = 0) rayPayloadInEXT Hit hit;
hitAttributeEXT vec2 bary;

vec4 picture(int t, vec2 uv, float per_m) {
	float texels = per_m * float(textureSize(tex[nonuniformEXT(t)], 0).x);
	return textureLod(tex[nonuniformEXT(t)], uv, log2(max(texels * hit.spread * gl_HitTEXT, 1.0)));
}

void main() {
	Inst it = insts[gl_InstanceCustomIndexEXT];
	Mat m = mats[it.mat];
	uint i = it.first_index + uint(gl_PrimitiveID) * 3u;
	uvec3 v = uvec3(index[i], index[i + 1u], index[i + 2u]) + it.first_vertex;
	vec3 b = vec3(1.0 - bary.x - bary.y, bary);
	vec3 n = vec3(norms[v.x * 3u], norms[v.x * 3u + 1u], norms[v.x * 3u + 2u]) * b.x + vec3(norms[v.y * 3u], norms[v.y * 3u + 1u], norms[v.y * 3u + 2u]) * b.y + vec3(norms[v.z * 3u], norms[v.z * 3u + 1u], norms[v.z * 3u + 2u]) * b.z;
	n = n * mat3(gl_WorldToObjectEXT); float nl = length(n); n = nl > 1e-9 ? n / nl : -gl_WorldRayDirectionEXT;
	if (dot(n, gl_WorldRayDirectionEXT) > 0.0) n = -n;
	vec3 alb = m.albedo.rgb * it.tint.rgb, glow = m.glow.rgb;
	if (m.tex.x >= 0 || m.tex.y >= 0) {
		vec2 uv; float per_m;
		if (m.uv_scale.w > 0.5) {
			vec3 w = gl_WorldRayOriginEXT + gl_WorldRayDirectionEXT * gl_HitTEXT, a = abs(n);
			vec3 s = w * m.uv_scale.xyz + m.uv_offset.xyz;
			uv = a.y > a.x && a.y > a.z ? s.xz : (a.x > a.z ? s.zy : s.xy); uv.y = -uv.y; per_m = m.uv_scale.x;
		} else {
			uv = vec2(uvs[v.x * 2u], uvs[v.x * 2u + 1u]) * b.x + vec2(uvs[v.y * 2u], uvs[v.y * 2u + 1u]) * b.y + vec2(uvs[v.z * 2u], uvs[v.z * 2u + 1u]) * b.z;
			uv = uv * m.uv_scale.xy + m.uv_offset.xy; per_m = it.density * m.uv_scale.x;
		}
		if (m.tex.x >= 0) alb *= picture(m.tex.x, uv, per_m).rgb;
		if (m.tex.y >= 0) glow *= picture(m.tex.y, uv, per_m).rgb;
	}
	hit.t = gl_HitTEXT; hit.n = n; hit.albedo = min(alb, vec3(0.92)); hit.glow = glow; hit.spread = m.glow.a > 0.5 ? m.glow.a - 1.0 : 1.0;
}

#[any_hit]
#version 460
#extension GL_EXT_ray_tracing : enable
#extension GL_EXT_nonuniform_qualifier : enable
#include "path_common.glslinc"
layout(location = 0) rayPayloadInEXT Hit hit;
hitAttributeEXT vec2 bary;
void main() {      // leaves, lace and grilles: what the picture leaves clear lets the ray by
	Inst it = insts[gl_InstanceCustomIndexEXT];
	Mat m = mats[it.mat];
	if (m.tex.x < 0) return;
	uint i = it.first_index + uint(gl_PrimitiveID) * 3u;
	uvec3 v = uvec3(index[i], index[i + 1u], index[i + 2u]) + it.first_vertex;
	vec3 b = vec3(1.0 - bary.x - bary.y, bary);
	vec2 uv = vec2(uvs[v.x * 2u], uvs[v.x * 2u + 1u]) * b.x + vec2(uvs[v.y * 2u], uvs[v.y * 2u + 1u]) * b.y + vec2(uvs[v.z * 2u], uvs[v.z * 2u + 1u]) * b.z;
	if (textureLod(tex[nonuniformEXT(m.tex.x)], uv * m.uv_scale.xy + m.uv_offset.xy, 1.0).a < m.albedo.a) ignoreIntersectionEXT;
}
