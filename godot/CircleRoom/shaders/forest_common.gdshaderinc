// Shared by the forest's shaders (scripts/forest.gd drives the uniforms): a cel-banded light, wind through the leaves,
// a wet darkening in rain, and the glow of the moonshrooms at night.
uniform float wind = 0.35;
uniform float gust = 0.0;
uniform vec2 wind_dir = vec2(0.9, 0.4);
uniform float wet = 0.0;
uniform float glow_at_night = 0.0;
uniform float tint_amount = 0.12;     // value ±12 percent per instance (art direction 8.1)
uniform float hue_amount = 0.105;     // hue ±6 degrees per instance, in radians
uniform vec3 moss_col = vec3(0.31, 0.384, 0.22);      // sRGB like the vertex paint it mixes with
varying vec3 vcol;
varying float vglow;

// a small hue turn about the grey axis (YIQ), so each trunk's bark sits a few degrees off its family colour
vec3 hue_turn(vec3 c, float a) {
	vec3 yiq = mat3(vec3(0.299, 0.596, 0.211), vec3(0.587, -0.274, -0.523), vec3(0.114, -0.322, 0.312)) * c;
	float ca = cos(a);
	float sa = sin(a);
	yiq.yz = vec2(yiq.y * ca - yiq.z * sa, yiq.y * sa + yiq.z * ca);
	return mat3(vec3(1.0, 1.0, 1.0), vec3(0.956, -0.272, -1.106), vec3(0.621, -0.647, 1.703)) * yiq;
}

// custom: x value shift, y wind phase (and moss coverage 0.2 to 0.9 on bark), z glow, w hue shift
void forest_vertex(inout vec3 vtx, vec3 nrm, vec4 col, vec4 custom, mat4 model, out vec3 out_col, out float out_glow) {
	vec3 wp = (model * vec4(vtx, 1.0)).xyz;
	float w = col.a;
	float ph = dot(wp.xz, vec2(0.13, 0.09)) + TIME * (0.9 + gust * 1.6) + custom.y * 6.2831;
	float s = sin(ph) * 0.6 + sin(ph * 2.37 + 1.7) * 0.28 + sin(ph * 0.31) * 0.5;
	float k = w * (wind + gust * 0.8) * 0.16 * (0.4 + clamp(vtx.y, 0.0, 12.0) * 0.12);
	vtx.xz += wind_dir * s * k;
	vtx.y -= abs(s) * k * 0.15;
	float has = step(0.0001, dot(custom, custom));      // a single built piece (no instance data) keeps its own colour
	float t = (custom.x - 0.5) * 2.0 * tint_amount * has;
	vec3 c = hue_turn(col.rgb, (custom.w - 0.5) * 2.0 * hue_amount * has) * (1.0 + t);
	// moss on the north side first (+z is north here: the forest lies north of the castle), on bark below the boughs
	float bark = step(col.g, col.r + 0.02) * (1.0 - step(0.12, col.a));
	vec3 wn = normalize((model * vec4(nrm, 0.0)).xyz);
	float moss = mix(0.2, 0.9, custom.y);
	float north = smoothstep(-0.2, 0.8, wn.z) * smoothstep(9.0, 1.0, vtx.y);
	c = mix(c, moss_col * (0.85 + 0.3 * custom.x), has * bark * clamp(north * moss * 1.1, 0.0, 0.85));
	out_col = c;
	out_glow = custom.z;
}
