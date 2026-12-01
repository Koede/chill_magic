// Stars, steam and drops: soft dots always facing you. Sized in pixels (like three.js without attenuation) or in metres.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float size = 2.0;
uniform bool attenuate = false;
uniform vec3 tint = vec3(1.0);
uniform float opacity = 1.0;
uniform float glow = 1.0;
uniform float horizon = -1000.0;      // stars lower than this (height over distance) have set
varying vec4 own;
void vertex() {
	own = COLOR;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	if (at.y < horizon * length(at.xz)) own.a = 0.0;
	vec4 centre = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	if (attenuate) {
		POSITION = PROJECTION_MATRIX * (centre + vec4(VERTEX.xy * size, 0.0, 0.0));
	} else {
		vec4 p = PROJECTION_MATRIX * centre;
		p.xy += VERTEX.xy * size * 2.0 / VIEWPORT_SIZE * vec2(1.0, -1.0) * p.w;
		POSITION = p;
	}
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float soft = r < 0.4 ? mix(1.0, 0.5, r / 0.4) : mix(0.5, 0.0, clamp((r - 0.4) / 0.6, 0.0, 1.0));
	ALBEDO = tint * own.rgb * glow;
	ALPHA = soft * opacity * own.a;
}
