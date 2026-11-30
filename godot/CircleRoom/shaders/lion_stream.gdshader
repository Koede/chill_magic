shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
// The lion's stream: a thin tube with streaks running down it.
uniform float flow = 1.0;
void fragment() {
	float s = 0.5 + 0.5 * sin(UV.y * 40.0 - TIME * 14.0 + UV.x * 6.0);
	ALBEDO = vec3(0.85, 0.95, 0.97);
	ALPHA = (0.35 + 0.35 * s) * flow;
}
