shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
// A floating hull's waterline: drawn before the water (a lower render priority), invisible, it marks the stencil where the
// boat displaces the water so corvain_sea.gdshader is not drawn inside her.
stencil_mode write, compare_always, 1;
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
