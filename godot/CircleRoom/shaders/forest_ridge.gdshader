// The far mountains behind the trees: flat blue shapes that melt into the horizon colour at their feet.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_always;
uniform vec3 horizon : source_color = vec3(0.7, 0.78, 0.86);
uniform vec3 ridge : source_color = vec3(0.3, 0.38, 0.5);
uniform float haze = 0.6;
void fragment() {
	float up = clamp(UV.y, 0.0, 1.0);
	ALBEDO = mix(horizon, ridge, smoothstep(0.0, 0.9, up) * (1.0 - haze));
}
