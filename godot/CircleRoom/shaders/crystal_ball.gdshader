shader_type spatial;
// the crystal ball in the Charms classroom (wing_charms.gd): a solid ball of glass. You see the room through it upside down,
// as you do through any glass ball, until the mist turning inside it thickens (`cloud`); faint light runs about in the mist,
// and `shown` draws the teacup it shows you, always facing you. The mist is stepped through along the bent ray, so it has
// depth and slides as you walk round it.
render_mode specular_schlick_ggx, cull_back;
#include "magic_common.gdshaderinc"
uniform float cloud = 0.0;
uniform float shown = 0.0;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 into = -normalize(VIEW);
	vec3 rd = refract(into, n, 1.0 / 1.5);
	float deep = max(-2.0 * dot(rd, n), 0.0);      // how far the ray runs in a ball of radius 1
	mat3 to_world = mat3(INV_VIEW_MATRIX);
	vec3 p = to_world * n;
	vec3 d = to_world * rd;
	// the mist, from the near side to the far
	float through = 1.0;
	vec3 glow = vec3(0.0);
	float gap = deep / 16.0;
	float start = mh2(FRAGCOORD.xy) * gap;
	float turn = TIME * 0.12;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	for (int i = 0; i < 16; i++) {
		vec3 q = p + d * (start + gap * float(i));
		float r = length(q);
		q.xz = spin * q.xz;
		float body = mfbm3(q * 2.1 + vec3(0.0, -TIME * 0.06, mnoise3(q * 1.3 + TIME * 0.05) * 1.6));
		float dens = smoothstep(0.5 - 0.3 * cloud, 0.82 - 0.12 * cloud, body) * smoothstep(1.0, 0.75, r) * (1.5 + 4.0 * cloud);
		float a = 1.0 - exp(-dens * gap);
		vec3 tone = mix(vec3(0.1, 0.16, 0.42), vec3(0.5, 0.47, 0.86), body);
		// threads of light that wander in it
		float vein = pow(1.0 - abs(mnoise3(q * 3.1 + vec3(TIME * 0.22, 0.0, 4.0)) * 2.0 - 1.0), 14.0);
		glow += through * a * (tone * (0.5 + 0.12 * cloud) + vec3(0.5, 0.75, 1.3) * vein * (0.6 + 0.4 * cloud));
		through *= 1.0 - a;
	}
	// the room behind, bent through the glass: turned over, and softer toward the edge
	float rim = 1.0 - clamp(dot(n, -into), 0.0, 1.0);
	vec2 off = -n.xy * vec2(1.0, -1.0) * (0.06 + 0.12 * rim * rim) * 1.5;
	vec3 behind = textureLod(screen, clamp(SCREEN_UV + off, 0.001, 0.999), 1.5 + 2.5 * rim).rgb * vec3(0.86, 0.92, 1.0);
	vec3 col = behind * through * (1.0 - 0.45 * rim) + glow;
	// the teacup
	vec2 s = n.xy / 0.5;
	float cup = smoothstep(0.03, -0.03, abs(s.x) - mix(0.34, 0.62, smoothstep(-0.55, 0.25, s.y))) * smoothstep(-0.53, -0.47, s.y) * smoothstep(0.31, 0.25, s.y);
	float handle = smoothstep(0.09, 0.05, abs(length(vec2(s.x - 0.62, s.y + 0.02)) - 0.24)) * smoothstep(0.45, 0.55, s.x);
	float saucer = smoothstep(0.05, 0.0, abs(s.y + 0.6)) * smoothstep(0.85, 0.75, abs(s.x));
	float steam = smoothstep(0.12, 0.0, abs(s.x - 0.16 * (mnoise(vec2(s.y * 2.4 - TIME * 0.9, 2.0)) - 0.5) * 2.0)) * smoothstep(0.34, 0.5, s.y) * smoothstep(1.2, 0.5, s.y);
	float pic = clamp(max(max(cup * (0.75 + 0.25 * s.y), handle), saucer) + steam * 0.45, 0.0, 1.0);
	pic *= 0.8 + 0.35 * mfbm(s * 3.0 + TIME * 0.3);      // drawn in mist, not painted
	col = mix(col, vec3(1.0, 0.8, 0.5) * 1.3, pic * shown);
	ALBEDO = vec3(0.01);
	EMISSION = col + vec3(0.35, 0.5, 0.9) * pow(rim, 4.0) * 0.35;
	ROUGHNESS = 0.02;
	SPECULAR = 0.6;
}
