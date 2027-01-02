// A candle's flame, or a match's or a lamp's, on a card that stands up and turns to you: blue and nearly clear round the
// wick, a dark heart, the bright body above it drawn to a point, all leaning together when the air moves. The card keeps
// the size it was given; `tint`, `strength` and `sharpness` are glow.gdshader's, so either can stand in for the other.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/fx_noise.gdshaderinc"
uniform vec3 tint = vec3(1.0, 0.62, 0.22);
uniform float strength = 3.5;
uniform float sharpness = 1.3;
varying flat float seed;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(dot(floor(at * 50.0), vec3(0.1371, 0.2713, 0.3917))) * 50.0;
	float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz), sz = length(MODEL_MATRIX[2].xyz);
	vec3 to = CAMERA_POSITION_WORLD - at;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(to.x, 0.0, to.z) + vec3(0.0001, 0.0, 0.0)));
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.35));      // seen from above it does not go flat
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sx, 0.0), vec4(up * sy, 0.0), vec4(cross(right, up) * sz, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);      // y 0 at the wick
	float t = TIME + seed;
	float flick = 0.86 + 0.16 * fx_vn(vec2(t * 2.3, seed)) + 0.06 * sin(t * 19.0) * fx_vn(vec2(t * 0.8, seed + 5.0));
	float y = p.y / flick;
	float lean = (fx_vn(vec2(t * 0.9, seed + 9.0)) - 0.5) * 0.7 + (fx_vn(vec2(t * 4.0 - y * 1.5, seed)) - 0.5) * 0.25;
	float x = p.x - lean * y * y;
	float wide = 0.62 * pow(clamp(y, 0.0, 1.0), 0.42) * pow(clamp(1.0 - y, 0.0, 1.0), 0.72) * 1.55;
	float e = abs(x) / max(wide, 0.001);
	float body = smoothstep(1.0, 0.45, e) * step(0.0, y) * step(y, 1.0);
	float heart = smoothstep(0.34, 0.0, length(vec2(x * 1.5, (y - 0.17) * 1.25))) * 0.72;      // unburnt wax vapour
	float bright = smoothstep(0.1, 0.48, y) * (1.0 - heart) * smoothstep(1.02, 0.7, y + 0.12 * e);
	vec3 c = mix(tint * vec3(1.0, 0.75, 0.5), tint * 0.45 + vec3(0.62, 0.52, 0.36), smoothstep(0.9, 0.2, e) * smoothstep(0.2, 0.5, y));
	c *= bright * strength;
	c += vec3(0.03, 0.12, 0.55) * smoothstep(0.34, 0.02, y) * smoothstep(0.3, 0.9, e) * strength * 0.4;
	float halo = smoothstep(0.0, 0.2, p.y) * smoothstep(1.0, 0.8, p.y) * pow(max(1.0 - length(vec2(p.x, (p.y - 0.42) * 1.5)), 0.0), 2.0);
	ALBEDO = c * body + tint * tint * halo * strength * 0.06;
	ALPHA = clamp(body + halo, 0.0, 1.0);
}
