// leaded diamond quarries over a window pane (the web's leadTex, room.js): thin grey cames drawn by distance in metres,
// so they stay narrow and crisp up close and thin out smoothly far off, instead of a magnified 256-pixel picture
shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform vec2 size = vec2(1.3, 3.05);       // the pane, metres
uniform float cell = 0.115;                // diamond pitch along each diagonal, metres
uniform float width = 0.007;               // came width, metres
uniform vec3 lead : source_color = vec3(0.34, 0.34, 0.36);

void fragment() {
	vec2 p = UV * size;
	float a = (p.x + p.y) / cell;
	float b = (p.x - p.y) / cell;
	float da = abs(fract(a + 0.5) - 0.5) * cell * 0.7071;
	float db = abs(fract(b + 0.5) - 0.5) * cell * 0.7071;
	float d = min(da, db);
	float aa = max(fwidth(d), 1e-5);
	float half_w = width * 0.5;
	float cover = clamp((half_w - d) / aa + 0.5, 0.0, 1.0) * min(1.0, width / aa);
	float ridge = 1.0 - clamp(d / half_w, 0.0, 1.0);      // the came's rounded back catches the light along its middle
	ALBEDO = lead * (0.75 + 0.45 * ridge);
	METALLIC = 0.25;
	ROUGHNESS = 0.45;
	ALPHA = cover;
}
