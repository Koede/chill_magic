// A lightning bolt's channel: a white-hot thread in a violet sheath, drawn as ribbons that turn to you (scripts/fx_storm.gd).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power = 0.0;
uniform float grown = 1.0;      // how far down it has come, 0 cloud to 1 ground
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 dir = normalize(NORMAL);
	vec3 side = normalize(cross(dir, at - CAMERA_POSITION_WORLD));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + side * (UV.x - 0.5) * UV2.x, 1.0)).xyz;
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float core = smoothstep(0.16, 0.05, x);
	float sheath = pow(1.0 - x, 3.0);
	ALBEDO = (vec3(0.95, 0.97, 1.0) * core * 14.0 + vec3(0.42, 0.45, 1.0) * sheath * 1.5) * power * UV2.y;
	ALPHA = step(UV.y, grown);
}
