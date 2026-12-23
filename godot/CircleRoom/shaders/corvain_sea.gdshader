shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx, fog_disabled;
// Corvain's open sea: sea_water.gdshader with the engine fog off (it fogged the whole sea into the sky) and its own haze,
// chop and white caps driven by wing_corvain.gd (the hour and the weather). Was: Open water (the boathouse slip and the sea): the bath water's surface, not drawn where a boat's hull has marked the
// stencil (hull_mask.gdshader), so the water stops at the planking and the inside of a floating boat is dry.
stencil_mode read, compare_not_equal, 1;
uniform sampler2D n1 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D n2 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.30, 0.62, 0.64);
uniform vec3 deep : source_color = vec3(0.07, 0.30, 0.32);
uniform float scale = 0.9;
uniform float strength = 0.55;
uniform float foam = 0.0;      // 0 calm to 1 white-capped
uniform vec3 haze : source_color = vec3(0.6, 0.57, 0.52);
uniform float glint = 0.0;      // moonlight on the swell, 0 by day to 1 at night
uniform float storm = 0.0;      // 0 to 1: a storm heaves the sea higher and darker
uniform float haze_from = 160.0;
uniform float haze_to = 2200.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// three scales of the same two drifting noises: a long swell (about 12 m), the chop (about 3 m) and the fine ripple.
	// The fine ripple mips away to nothing past a few dozen metres, so the swell and the chop carry the sea's shape and
	// its white caps at any distance (before, the whole sea was the fine ripple and read as a flat sheet).
	vec2 p = wp.xz * scale;
	vec2 d1 = TIME * vec2(0.031, 0.022);
	vec2 d2 = TIME * vec2(-0.024, 0.029);
	vec2 swell = (texture(n1, p * 0.07 + d1 * 0.4).xy + texture(n2, p * 0.05 + vec2(0.37, 0.11) + d2 * 0.4).xy) - 1.0;
	vec2 chop = (texture(n1, p * 0.3 + d1 * 1.5).xy + texture(n2, p * 0.23 + vec2(0.37, 0.11) + d2 * 1.5).xy) - 1.0;
	vec2 fine = (texture(n1, p + d1).xy + texture(n2, p * 1.17 + vec2(0.37, 0.11) + d2).xy) - 1.0;
	vec2 sl = swell * 1.6 + chop * 1.1 + fine * 0.6;
	NORMAL_MAP = vec3(0.5 + 0.5 * sl.x, 0.5 + 0.5 * sl.y, 1.0);
	NORMAL_MAP_DEPTH = strength;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	// white caps ride the crests of the swell and the chop, broken up by the fine ripple
	float crest = length(swell * 1.2 + chop) - 0.35 + 0.25 * (fine.x + fine.y) + 0.3 * storm;
	float cap = foam * smoothstep(0.0, 0.3, crest);
	// the lit and shaded faces of the swell, so the sea has a shape even before it has foam
	float shade = clamp(0.5 + 0.9 * (swell.x - swell.y) * 0.5, 0.0, 1.0);
	vec3 c = mix(mix(deep, shallow, 0.5 + 0.5 * f), shallow * 1.5, (shade - 0.5) * 0.6 * (0.3 + strength));
	c = mix(c, vec3(0.86, 0.9, 0.9), cap * 0.85);
	float far_ = smoothstep(haze_from, haze_to, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO = mix(c, haze, far_ * 0.7);
	// moonlight: the swell's lit faces glitter silver-blue and a path of sheen runs to the horizon, so the sea is never a flat black band
	EMISSION = vec3(0.42, 0.52, 0.78) * glint * (0.07 + 0.5 * smoothstep(0.5, 0.95, shade) + 0.5 * cap) * (0.6 + 0.4 * f);
	ALPHA = clamp(mix(0.62, 0.92, f) + cap * 0.3 + far_ * 0.1, 0.0, 1.0);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	METALLIC = 0.0;
}
