// Slate roofs: staggered tiles, each its own grey, the odd one green with age. `cone` lays them round a turret's cap
// (angle and slope length from `centre`) instead of straight down a pitch.
shader_type spatial;
uniform vec2 down = vec2(0.0, 1.0);      // the way the water runs, on the ground plan
uniform float slope = 1.232;             // slope length per metre of run (1 / cos of the pitch)
uniform float cone = 0.0;
uniform vec3 centre = vec3(0.0);
uniform float wet = 0.0;
varying vec3 wpos;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u;
	if (cone > 0.5) {
		vec2 d = wpos.xz - centre.xz;
		float r = length(d);
		float rows = 0.2;
		float ring = floor((wpos.y - centre.y) * 1.25 / rows);
		float arc = atan(d.y, d.x) * max(r, 0.4);
		u = vec2(arc, (wpos.y - centre.y) * 1.25);
	} else {
		vec2 across = vec2(-down.y, down.x);
		u = vec2(dot(wpos.xz, across), dot(wpos.xz, down) * slope);
	}
	float rows = 0.22;
	float row = floor(u.y / rows);
	float x = u.x / 0.3 + h21(vec2(row, 1.0)) * 5.0 + (mod(row, 2.0) < 1.0 ? 0.5 : 0.0);
	vec2 id = vec2(floor(x), row);
	vec2 f = vec2(fract(x), fract(u.y / rows));
	float edge = min(min(f.x, 1.0 - f.x) * 0.3, f.y * rows);
	float tile = smoothstep(0.003, 0.016, edge);
	float shade = 0.7 + 0.6 * h21(id);
	vec3 c = vec3(0.22, 0.25, 0.29) * shade;
	c = mix(c, vec3(0.13, 0.22, 0.15), step(0.88, h21(id + 4.0)) * 0.75);
	c = mix(c, vec3(0.30, 0.27, 0.22), step(0.97, h21(id + 9.0)) * 0.6);      // the odd rusty tile
	c += vec3(0.05, 0.05, 0.06) * smoothstep(0.7, 1.0, f.y) * tile;      // the lit lower lip of each tile
	c *= mix(0.4, 1.0, tile);
	c *= 0.8 + 0.4 * vn(u * 1.3);
	c *= 1.0 - 0.4 * wet;
	ALBEDO = c;
	ROUGHNESS = mix(0.5, 0.18, wet);
	SPECULAR = 0.6;
}
