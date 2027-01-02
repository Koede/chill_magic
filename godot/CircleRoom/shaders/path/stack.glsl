#[compute]
#version 450
// Lays one of the room's pictures on a sheet of the stack the rays look things up in (scripts/path_scene.gd), once for
// every size it is kept at. Kept as square roots, so that the darks stay smooth in eight bits.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0) uniform sampler2D from;
layout(set = 1, binding = 0, rgba8) uniform restrict writeonly image2DArray to;
layout(push_constant) uniform How { int sheet; int size; int pad0; int pad1; } how;

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(p, ivec2(how.size)))) return;
	vec2 big = vec2(textureSize(from, 0));
	float lod = max(log2(max(big.x, big.y) / float(how.size * 4)), 0.0);
	vec4 sum = vec4(0.0);
	for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) sum += textureLod(from, (vec2(p) + (vec2(x, y) + 0.5) * 0.25) / float(how.size), lod);
	sum /= 16.0;
	imageStore(to, ivec3(p, how.sheet), vec4(sqrt(clamp(sum.rgb, vec3(0.0), vec3(1.0))), sum.a));
}
