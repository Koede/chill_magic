// Weathered ashlar for the rooftop walk, laid by where a thing stands in the world (no UVs needed): coursed blocks on
// the walls, big flags on the tops, moss in the joints, a dark wet streak under every ledge. `lead` turns it into
// sheet lead with its seams and rolls.
shader_type spatial;
uniform vec3 tint : source_color = vec3(0.50, 0.47, 0.43);
uniform float course = 0.30;
uniform float lead = 0.0;
uniform float wet = 0.0;       // rain: darker, glossier
uniform float moss = 0.35;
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
	vec3 n = abs(wnor);
	bool top = wnor.y > 0.6;
	vec2 uv = n.y > n.x && n.y > n.z ? wpos.xz : (n.x > n.z ? wpos.zy : wpos.xy);
	float ch = top ? 0.7 : course;
	if (lead > 0.5) { ch = 1.1; }
	float row = floor(uv.y / ch);
	float len = ch * (top ? 1.0 : 1.7 + 1.3 * h21(vec2(row, 7.0)));
	if (lead > 0.5) { len = 0.62; }
	float x = uv.x / len + h21(vec2(row, 3.0)) * 9.0;
	vec2 id = vec2(floor(x), row);
	vec2 f = vec2(fract(x), fract(uv.y / ch));
	float edge = min(min(f.x, 1.0 - f.x) * len, min(f.y, 1.0 - f.y) * ch);
	float stone = smoothstep(0.005, 0.02, edge);
	float shade = 0.78 + 0.4 * h21(id);
	float weather = fbm(uv * 1.6 + id);
	vec3 c = tint * shade * (0.8 + 0.4 * weather);
	if (lead > 0.5) {
		c = tint * (0.85 + 0.2 * h21(id)) * (0.9 + 0.2 * vn(uv * 9.0));
		stone = mix(1.0, stone, 0.9);
	}
	// moss gathers low in the joints and on the tops
	float m = moss * smoothstep(0.55, 0.9, fbm(uv * 2.3 + 11.0)) * (top ? 1.0 : 0.6) * (1.0 - stone * 0.5);
	c = mix(c, vec3(0.13, 0.20, 0.08), m * (1.0 - lead));
	// the wet streaks that run down a wall
	float streak = smoothstep(0.55, 0.9, vn(vec2(uv.x * 5.0, uv.y * 0.35))) * (top ? 0.0 : 0.35);
	c *= 1.0 - streak;
	c *= mix(0.55, 1.0, stone);      // mortar a shade darker, not black
	c *= 1.0 - 0.45 * wet;
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.35, wet) * (lead > 0.5 ? 0.6 : 1.0);
	METALLIC = lead > 0.5 ? 0.35 : 0.0;
	SPECULAR = 0.35;
}
