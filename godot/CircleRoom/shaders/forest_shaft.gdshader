// A shaft of light through the canopy: two crossed sheets, bright along the middle, streaked, fading at both ends.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.7);
uniform float strength = 0.0;
uniform float seed = 0.0;
float hash(float p) { return fract(sin(p * 127.1) * 43758.5453); }
void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float streak = 0.55 + 0.45 * sin(UV.x * 23.0 + seed * 9.0) * sin(UV.x * 7.0 + seed * 3.0 + TIME * 0.15);
	float along = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float near = smoothstep(1.5, 8.0, length(VERTEX));
	ALBEDO = tint;
	ALPHA = pow(across, 1.6) * streak * along * near * strength;
}
