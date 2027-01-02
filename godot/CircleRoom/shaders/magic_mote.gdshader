// One speck of magic: a pin-bright heart, a soft halo in the spell's colour and a small four-pointed glint that comes and
// goes, each on its own beat. Faces you whatever turns it. `stretch` draws it out upright (a falling drop of light).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float power = 2.2;
uniform float glint = 1.0;
uniform float stretch = 1.0;
varying flat float beat;
varying vec4 own;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	float seed = fract(float(INSTANCE_ID) * 0.61803);
	beat = pow(0.5 + 0.5 * sin(TIME * (5.0 + 7.0 * seed) + seed * 40.0), 3.0);
	own = COLOR;
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	vec3 up = stretch > 1.01 ? vec3(0.0, 1.0, 0.0) : INV_VIEW_MATRIX[1].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * s, 0.0), vec4(up * s * stretch, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	// one that drifts into your eye fades rather than fills the view
	own.a *= smoothstep(0.12, 0.4, length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float heart = exp(-r * r * 42.0);
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 3.0) * 0.32;
	vec2 q = abs(p);
	float cross_ = exp(-q.x * 34.0) * pow(max(1.0 - q.y, 0.0), 3.0) + exp(-q.y * 34.0) * pow(max(1.0 - q.x, 0.0), 3.0);
	float k = heart * (0.7 + 0.6 * beat) + halo + cross_ * beat * glint * 0.7;
	vec3 c = tint * own.rgb;
	ALBEDO = c * k * power + vec3(1.0) * heart * 0.9;
	ALPHA = own.a * clamp(k * 2.0, 0.0, 1.0);
}
