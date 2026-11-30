// The lighthouse's beams: light in wet air, so soft at the edges, thinning with distance, and never a solid shape
// even as it sweeps across the window.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float strength = 0.07;      // the web room's opacity for this beam: about .07 side-on, .57 facing you
uniform float reach = 90.0;         // length of the cone
uniform vec3 tint : source_color = vec3(1.0, 0.953, 0.769);
varying float along;
void vertex() { along = clamp(0.5 - VERTEX.y / reach, 0.0, 1.0); }
void fragment() {
	// the cone's own side seen edge-on fades to nothing, so it has no outline
	float soft = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fade = pow(1.0 - along, 0.9) * smoothstep(3.0, 30.0, length(VERTEX));
	ALBEDO = tint;
	ALPHA = (0.018 + 0.5 * strength * strength) * soft * fade;
}
