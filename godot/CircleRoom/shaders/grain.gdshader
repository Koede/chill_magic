// Painted timber laid by the metre in the world, its grain running along `along` on every face (the web's stair treads
// stretched one picture over each block, so the grain smeared). Used by scripts/entrance_dress.gd.
shader_type spatial;
render_mode cull_back;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.66, 0.53, 0.34);
uniform vec3 along = vec3(1.0, 0.0, 0.0);
uniform float metres = 1.6;        // one picture's length along the grain
uniform float across = 0.45;       // and across it
uniform float rough = 0.6;
varying vec3 wpos;
varying vec3 wnorm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 a = normalize(along);
	vec3 n = normalize(wnorm);
	vec3 side = cross(n, a);
	if (length(side) < 0.2) { side = cross(n, vec3(0.0, 1.0, 0.0)); }      // end grain
	if (length(side) < 0.2) { side = cross(n, vec3(1.0, 0.0, 0.0)); }
	side = normalize(side);
	// the picture's streaks run up it (v), so v goes along the grain
	vec2 uv = vec2(dot(wpos, side) / across, dot(wpos, a) / metres);
	vec3 c = texture(grain, uv).rgb;
	ALBEDO = c * tint;
	ROUGHNESS = rough;
}
