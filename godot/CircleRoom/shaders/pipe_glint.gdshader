// A bright mote in the smoke: stars, fireflies, drizzle, petals and the ember's glow. A pin-bright heart in a soft halo, and
// a small glint that comes and goes.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 tint;
varying flat float beat;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	float seed = fract(float(INSTANCE_ID) * 0.61803);
	tint = COLOR;
	beat = pow(0.5 + 0.5 * sin(TIME * (3.0 + 5.0 * seed) + seed * 40.0), 4.0);
	s *= 1.5;      // room for the glint round the speck
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - 0.5) * 3.0;
	float r = length(p);
	float heart = exp(-r * r * 9.0);
	float halo = pow(clamp(1.0 - r / 1.5, 0.0, 1.0), 2.5) * 0.45;
	vec2 q = abs(p) / 1.5;
	float cross_ = exp(-q.x * 36.0) * pow(max(1.0 - q.y, 0.0), 3.0) + exp(-q.y * 36.0) * pow(max(1.0 - q.x, 0.0), 3.0);
	float k = heart + halo + cross_ * beat * 0.8;
	ALBEDO = tint.rgb * (1.0 + 1.6 * heart) + vec3(1.0) * heart * heart * 0.9;
	ALPHA = clamp(tint.a * k, 0.0, 1.0);
}
