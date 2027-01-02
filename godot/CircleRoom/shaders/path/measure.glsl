#[compute]
#version 450
// How bright the traced light is over the picture, from a sparse grid of it: the eye's own getting used to a room
// (render_look.gd) works from this.
layout(local_size_x = 1, local_size_y = 1) in;
layout(set = 0, binding = 0) uniform sampler2D light;
layout(set = 0, binding = 1, std430) restrict writeonly buffer Out { vec4 found; };
void main() {
	ivec2 s = textureSize(light, 0);
	float sum = 0.0, n = 0.0;
	for (int y = 0; y < 24; y++) for (int x = 0; x < 40; x++) {
		float l = texelFetch(light, ivec2((vec2(x, y) + 0.5) / vec2(40.0, 24.0) * vec2(s)), 0).w;
		if (l > 0.0) { sum += min(l, 2.0); n += 1.0; }
	}
	found = vec4(sum / max(n, 1.0), n, 0.0, 0.0);
}
