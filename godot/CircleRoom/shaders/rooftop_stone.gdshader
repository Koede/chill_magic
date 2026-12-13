// Weathered stone for the rooftop walk: real scanned PBR sets (albedo, normal, roughness) laid by where a thing stands
// in the world (triplanar, so the hand-made shapes need no UVs), the walls in coursed stone and anything facing up in
// worn flags. On top of that: moss that gathers on the tops and in the lee, a darker wet streak under each ledge,
// a slow large-scale stain so no two stretches of wall repeat, and rain (wet) that darkens and glosses it all.
// `lead` uses the same sets for the lead sheet of the ridge walk (set its textures to the lead set).
shader_type spatial;
uniform sampler2D wall_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_rough : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_rough : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wall_size = 2.4;      // metres one picture of the wall set covers
uniform float top_size = 2.0;       // and of the flags
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 top_tint : source_color = vec3(1.0);
uniform float moss = 0.35;
uniform float streaks = 1.0;
uniform float metal = 0.0;
uniform float rough_k = 1.0;
uniform float wet = 0.0;
uniform float snow = 0.0;           // lying snow (the castle weather's, in winter), on whatever faces up            // rain: darker, glossier
varying vec3 wpos;
varying vec3 wnor;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vn(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 N = normalize(wnor);
	vec3 bw = pow(abs(N), vec3(6.0));
	bw /= bw.x + bw.y + bw.z;
	bool up = N.y > 0.0;
	// the three projections; flipped by the side faced so the stone never reads mirrored
	vec2 ux = vec2(wpos.z * sign(N.x), wpos.y) / wall_size;
	vec2 uz = vec2(-wpos.x * sign(N.z), wpos.y) / wall_size;
	vec2 uy = vec2(wpos.x, wpos.z * sign(N.y)) / (up ? top_size : wall_size);
	vec3 ax = texture(wall_albedo, ux).rgb;
	vec3 az = texture(wall_albedo, uz).rgb;
	vec3 ay = up ? texture(top_albedo, uy).rgb * top_tint : texture(wall_albedo, uy).rgb;
	vec3 nx = texture(wall_normal, ux).rgb * 2.0 - 1.0;
	vec3 nz = texture(wall_normal, uz).rgb * 2.0 - 1.0;
	vec3 ny = (up ? texture(top_normal, uy).rgb : texture(wall_normal, uy).rgb) * 2.0 - 1.0;
	float rx = texture(wall_rough, ux).g;
	float rz = texture(wall_rough, uz).g;
	float ry = up ? texture(top_rough, uy).g : texture(wall_rough, uy).g;
	// whiteout blend of the three tangent-space normals into world space
	nx = vec3(nx.xy * vec2(sign(N.x), 1.0) + N.zy, abs(nx.z) * N.x);
	ny = vec3(ny.xy * vec2(1.0, sign(N.y)) + N.xz, abs(ny.z) * N.y);
	nz = vec3(nz.xy * vec2(-sign(N.z), 1.0) + N.xy, abs(nz.z) * N.z);
	vec3 nw = normalize(nx.zyx * bw.x + ny.xzy * bw.y + nz.xyz * bw.z);
	vec3 c = (ax * bw.x + ay * bw.y + az * bw.z) * tint;
	float r = rx * bw.x + ry * bw.y + rz * bw.z;
	// a broad stain so the repeat never shows: some stretches cleaner, some darker with age
	vec2 big = N.y > 0.6 ? wpos.xz : vec2(wpos.x + wpos.z, wpos.y);
	float stain = fbm(big * 0.18);
	c *= 0.82 + 0.36 * stain;
	// moss: on the tops, and low on the walls where the rain sits
	float top = smoothstep(0.55, 0.9, N.y);
	float mm = moss * smoothstep(0.52, 0.78, fbm(big * 0.9 + 11.0) + 0.25 * top) * (0.45 + 0.55 * top);
	vec3 mc = texture(moss_albedo, (N.y > 0.6 ? wpos.xz : big) * 0.7).rgb;
	c = mix(c, mc * 0.7, mm);
	r = mix(r, 0.95, mm);
	// the dark wet streaks that run down a wall from every ledge
	float streak = smoothstep(0.55, 0.92, vn(vec2(big.x * 3.0, wpos.y * 0.25))) * (1.0 - top) * 0.32 * streaks;
	c *= 1.0 - streak;
	// rain: darker and glossier, more so on the tops where it pools
	float wk = wet * (0.75 + 0.25 * top);
	c *= 1.0 - 0.42 * wk;
	r = mix(r * rough_k, 0.16 + 0.2 * (1.0 - top), wk * 0.85);
	// snow settles on what faces up, thinner where the wind takes it
	float lie = snow * smoothstep(0.45, 0.85, N.y) * smoothstep(0.25, 0.6, vn(wpos.xz * 1.7) * 0.6 + snow * 0.55);
	c = mix(c, vec3(0.86, 0.88, 0.92), lie);
	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.05, 1.0);
	METALLIC = metal;
	SPECULAR = 0.45;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
