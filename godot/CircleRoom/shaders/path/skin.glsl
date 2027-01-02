#[compute]
#version 450
// One person's mesh in the pose they are in now, for the rays (scripts/path_scene.gd): Godot keeps its own posed copy to itself.
layout(local_size_x = 64) in;
layout(set = 0, binding = 0, std430) restrict readonly buffer Rest { float rest[]; };           // place, then facing
layout(set = 0, binding = 1, std430) restrict readonly buffer Bones { uint bones[]; };
layout(set = 0, binding = 2, std430) restrict readonly buffer Weights { float weights[]; };
layout(set = 0, binding = 3, std430) restrict readonly buffer Pose { vec4 pose[]; };            // three rows a bone
layout(set = 0, binding = 4, std430) restrict writeonly buffer Place { float place[]; };
layout(set = 0, binding = 5, std430) restrict writeonly buffer Norms { float norms[]; };
layout(push_constant) uniform Who { uint count; uint each; uint first; uint rest_normals; } who;
void main() {
	uint v = gl_GlobalInvocationID.x;
	if (v >= who.count) return;
	vec4 a = vec4(0.0), b = vec4(0.0), c = vec4(0.0);
	for (uint i = 0u; i < who.each; i++) {
		float w = weights[v * who.each + i];
		if (w <= 0.0) continue;
		uint k = bones[v * who.each + i] * 3u;
		a += pose[k] * w; b += pose[k + 1u] * w; c += pose[k + 2u] * w;
	}
	vec4 p = vec4(rest[v * 3u], rest[v * 3u + 1u], rest[v * 3u + 2u], 1.0);
	uint o = who.rest_normals + v * 3u;
	vec3 n = vec3(rest[o], rest[o + 1u], rest[o + 2u]);
	place[v * 3u] = dot(a, p); place[v * 3u + 1u] = dot(b, p); place[v * 3u + 2u] = dot(c, p);
	n = normalize(vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)) + vec3(1e-9));
	uint d = (who.first + v) * 3u;
	norms[d] = n.x; norms[d + 1u] = n.y; norms[d + 2u] = n.z;
}
