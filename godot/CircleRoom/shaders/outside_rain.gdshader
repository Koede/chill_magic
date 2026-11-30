// Rain in a ring round the tower (web/tower/kit.js): line segments that fall and come round again.
// UV.x is each drop's speed; UV.y is 1 at the foot of its streak.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
uniform float amount = 0.0;
void vertex() { VERTEX.y = mod(VERTEX.y - UV.x * TIME + 4.0, 14.0) + 1.0 - UV.y * 0.35; }
void fragment() { ALBEDO = vec3(0.58, 0.72, 0.82); ALPHA = amount * 0.45; }
