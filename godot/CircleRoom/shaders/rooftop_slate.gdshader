// Slate roofs from a scanned PBR set (albedo, normal, roughness), laid in courses down each pitch: `down` is the way
// the water runs on the ground plan, so the rows always run level along the roof and the tile lips face down-slope.
// `cone` lays fish-scale slates round a turret's cap instead (angle round, and height up the cap, from `centre`).
// A slow tint varies the slates so no two roofs repeat, a little moss and lichen grows low by the eaves, and rain
// (wet) darkens them and makes them shine.
shader_type spatial;
uniform sampler2D slate_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate_rough : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 down = vec2(0.0, 1.0);
uniform float slope = 1.232;             // slope length per metre of run (1 / cos of the pitch)
uniform float cone = 0.0;
uniform vec3 centre = vec3(0.0);
uniform float size = 2.2;                // metres one picture of slates covers
uniform vec3 tint : source_color = vec3(0.86, 0.9, 1.0);
uniform float moss = 0.25;
uniform float wet = 0.0;
uniform float snow = 0.0;           // lying snow (the castle weather's, in winter), on whatever faces up
varying vec3 wpos;
varying vec3 wnor;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 N = normalize(wnor);
	vec2 u;
	vec3 T;      // world direction of u.x
	vec3 B;      // world direction of u.y (down the slope)
	if (cone > 0.5) {
		vec2 d = wpos.xz - centre.xz;
		float r = max(length(d), 0.001);
		// courses round the cap at a fixed width, so the scales get no smaller toward the top than real ones do
		u = vec2(atan(d.y, d.x) * max(r, 0.35), (centre.y - wpos.y) * 1.3);
		T = normalize(vec3(-d.y, 0.0, d.x));
		B = normalize(cross(N, T));
		if (B.y > 0.0) { B = -B; }
	} else {
		vec2 across = vec2(-down.y, down.x);
		u = vec2(dot(wpos.xz, across), dot(wpos.xz, down) * slope);
		T = normalize(vec3(across.x, 0.0, across.y));
		B = normalize(cross(N, T));
		if (B.y > 0.0) { B = -B; }
	}
	vec2 uv = u / size;
	vec3 c = texture(slate_albedo, uv).rgb * tint;
	vec3 tn = texture(slate_normal, uv).rgb * 2.0 - 1.0;
	float rough = texture(slate_rough, uv).g;
	// the picture's v runs down its rows, as u.y runs down the slope; its green channel points up the picture
	vec3 nw = normalize(T * tn.x - B * tn.y + N * tn.z);
	// slow variation of the slates' grey, and the odd green-aged patch
	float big = vn(u * 0.21);
	c *= 0.84 + 0.32 * big;
	float aged = smoothstep(0.62, 0.85, vn(u * 0.5 + 9.0));
	c = mix(c, c * vec3(0.8, 1.0, 0.82), aged * 0.5);
	// moss low by the eaves and in patches
	float m = moss * smoothstep(0.6, 0.85, vn(u * 0.9 + 3.0)) ;
	c = mix(c, texture(moss_albedo, u * 0.6).rgb * 0.6, m);
	rough = mix(rough, 0.95, m);
	c *= 1.0 - 0.38 * wet;
	// snow settles on what faces up, thinner where the wind takes it
	float lie = snow * smoothstep(0.25, 0.7, N.y) * smoothstep(0.25, 0.6, vn(wpos.xz * 1.7) * 0.6 + snow * 0.55);
	c = mix(c, vec3(0.86, 0.88, 0.92), lie);
	ALBEDO = c;
	ROUGHNESS = clamp(mix(rough, 0.14, wet * 0.85), 0.05, 1.0);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
