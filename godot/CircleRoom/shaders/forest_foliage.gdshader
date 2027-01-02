// Trunks, logs, roots, mushrooms and small leaves: vertex colour for the paint, vertex alpha for how much it sways.
// Anything brown wears scanned furrowed bark (model/forest/bark), laid on upright from the two sides, in its own colour.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shaders/forest_common.gdshaderinc"

uniform vec3 lying_log = vec3(17.0, 45.0, 2.7);      // the fallen giant (World.THROAT_Z0, Z1, half width): its grain runs along it
uniform sampler2D bark_pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 c;
	float g;
	forest_vertex(VERTEX, NORMAL, COLOR, INSTANCE_CUSTOM, MODEL_MATRIX, c, g);
	vcol = c;
	vglow = g;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = pow(vcol, vec3(2.2));      // vertex paint is sRGB hex (art direction 2.2); ALBEDO is linear
	float woody = smoothstep(-0.075, 0.02, vcol.r - vcol.g) * smoothstep(0.02, 0.06, vcol.r - vcol.b) * smoothstep(0.80, 0.68, vcol.r);
	float green = smoothstep(0.0, 0.05, vcol.g - vcol.r);      // the mossed olives
	float worn = woody;
	// pale greys are cut stone: the graves, the markers, the chapel
	float stony = (1.0 - smoothstep(0.05, 0.09, max(abs(vcol.r - vcol.b), abs(vcol.r - vcol.g)))) * smoothstep(0.26, 0.36, vcol.r);
	float rough = 0.7;
	vec3 nrm_w = normalize(wnrm) * (FRONT_FACING ? 1.0 : -1.0);
	if (worn > 0.01) {
		vec3 p = wpos;
		vec3 n = wnrm;
		float deep = 1.0;
		if (wpos.z > lying_log.x && wpos.z < lying_log.y && abs(wpos.x) < lying_log.z) {
			p = wpos.xzy;      // the fallen giant: the grain runs along it
			n = wnrm.xzy;
			deep = 0.0;
		}
		// picture coordinates: across the trunk and up it, from the side and from the front, each where it faces
		vec2 w = pow(abs(n.xz) + 0.001, vec2(3.0));
		w /= w.x + w.y;
		vec2 ua = vec2(p.z * sign(n.x), -p.y) * 0.55;
		vec2 ub = vec2(-p.x * sign(n.z), -p.y) * 0.55 + vec2(0.37, 0.21);
		vec3 bark = texture(bark_pic, ua).rgb * w.x + texture(bark_pic, ub).rgb * w.y;
		vec3 bn = (texture(bark_nor, ua).rgb * w.x + texture(bark_nor, ub).rgb * w.y) * 2.0 - 1.0;
		float lum = dot(bark, vec3(0.3, 0.6, 0.1));
		const float MEAN = 0.115;      // the bark picture's own middle
		vec3 own = mix(bark * (dot(c, vec3(0.3, 0.6, 0.1)) / MEAN), c * (lum / MEAN), 0.55);
		float m = smoothstep(0.52, 0.72, vn(wpos.xz * 1.3 + wpos.y * vec2(0.9, 1.7)) + (0.12 - lum) * 0.8) * 0.55;
		m = max(m * deep, green * 0.8);
		own = mix(own, texture(moss_pic, wpos.xz * 0.8 + wpos.y * vec2(0.5, 0.8)).rgb * 0.9, clamp(m, 0.0, 0.85));
		if (deep < 0.5) {
			own *= vec3(0.62, 0.52, 0.47);      // dim red rot: the bore is the dark before the clearing
		}
		c = mix(c, own, worn);
		vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), nrm_w) + vec3(0.0001));
		vec3 up = deep > 0.5 ? cross(nrm_w, across) : vec3(0.0, 0.0, 1.0);
		float depth = 1.1 * worn * (1.0 - m * 0.6);
		nrm_w = normalize(nrm_w + (across * bn.x + up * bn.y) * depth);
		rough = mix(0.7, 0.92, worn);
	}
	if (stony > 0.01) {
		vec3 w = pow(abs(nrm_w), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec3 st = texture(stone_pic, wpos.zy * vec2(0.8, -0.8)).rgb * w.x + texture(stone_pic, wpos.xz * 0.8).rgb * w.y + texture(stone_pic, wpos.xy * vec2(0.8, -0.8)).rgb * w.z;
		c = mix(c, mix(st, c * (dot(st, vec3(0.3, 0.6, 0.1)) / 0.16), 0.5) * 0.9, stony);
		rough = mix(rough, 0.88, stony);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm_w, 0.0)).xyz);
	c *= 1.0 - 0.4 * wet;
	ALBEDO = c;
	ROUGHNESS = rough - 0.35 * wet;
	SPECULAR = 0.35;
	EMISSION = vec3(0.31, 0.88, 0.71) * vglow * glow_at_night * 1.6;      // foxfire #4FE0B5 (F5)
	// the shadow side never drops to black (art direction 2.1): a little cool fill by day
	EMISSION += (ALBEDO * 0.14 + vec3(0.001, 0.003, 0.0035)) * (1.0 - glow_at_night);
}
