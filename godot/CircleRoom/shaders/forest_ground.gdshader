// The forest floor: scanned moss, twigs and needles, and the trodden earth of the path, mixed and tinted by the vertex colour.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float wet = 0.0;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
varying vec3 vcol;
varying vec3 wnrm;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vcol = COLOR.rgb;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 paint = pow(vcol, vec3(2.2));      // the paint is written as sRGB hex (art direction 2.2); ALBEDO is linear
	vec2 a = wpos.xz * 0.42;
	vec2 b = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * wpos.xz * 0.27 + 0.4;      // turned and larger: the two together never show a repeat
	float swap = smoothstep(0.35, 0.65, vnoise(wpos.xz * 0.55));
	vec3 floor_c = mix(texture(litter, a).rgb, texture(litter, b).rgb, swap);
	vec3 path_c = mix(texture(path, a * 1.3).rgb, texture(path, b * 1.3).rgb, swap);
	floor_c *= vec3(0.50, 0.60, 0.58);      // the picture was taken in full sun: bring it to a wood's damp floor
	vec2 floor_n = mix(texture(litter_nor, a).rg, texture(litter_nor, b).rg, swap) * 2.0 - 1.0;
	vec2 path_n = mix(texture(path_nor, a * 1.3).rg, texture(path_nor, b * 1.3).rg, swap) * 2.0 - 1.0;
	// how trodden: brown paint is path and bare loam, green is moss; the litter's own light and dark frays the edge
	float trod = smoothstep(0.02, 0.10, vcol.r - vcol.g + (dot(floor_c, vec3(0.33)) - 0.10) * 0.25) * smoothstep(0.34, 0.46, vcol.r);
	vec3 c = mix(floor_c, path_c * 1.25, trod);
	float lum = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, paint * (lum / 0.13), 0.45);
	c *= 0.8 + 0.4 * vnoise(wpos.xz * 0.23);
	vec2 bump = mix(floor_n, path_n, trod);
	vec3 n = normalize(wnrm + vec3(bump.x, 0.0, -bump.y) * 0.9);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = c * (1.0 - 0.42 * wet);
	ROUGHNESS = 0.92 - (0.3 + 0.25 * trod) * wet;
	SPECULAR = 0.3;
}
