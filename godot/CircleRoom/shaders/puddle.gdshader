// Wet flagstones inside the Entrance Hall's great doors (scripts/weather_room.gd): the rain that gets in under them in a
// storm, spreading from the threshold, darker and glossy, with rings where the fanlight's drip misses the pail and a
// shiver across it when a gust gets under the doors. Nothing shows when it is dry.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform float wet = 0.0;              // 0 dry, 1 a storm's worth
uniform float gust = 0.0;
uniform float ring = 9.0;             // seconds since the last drop landed
uniform vec2 door = vec2(0.5, 0.42);  // the threshold's middle, from this patch's middle (x, z)
uniform vec2 pail = vec2(-0.9, 0.3);
uniform vec3 sheen : source_color = vec3(0.26, 0.30, 0.40);      // the windows' night sky, caught low in the wet
varying vec2 at;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }

void vertex() { at = VERTEX.xz; }

void fragment() {
	// a tongue of water from under the doors, longer and wider the wetter it is, with a ragged edge along the joints
	vec2 d = at - door;
	float reach = 0.25 + 1.05 * wet;
	float wide = 0.6 + 0.9 * wet;
	float shape = 1.0 - length(vec2(d.x / wide, max(0.0, -d.y) / reach));
	shape += (fbm(at * 3.5) - 0.5) * 0.55;
	// the splash ring round the pail: drops that bounce off its rim
	float near_pail = 1.0 - length(at - pail) / (0.18 + 0.32 * wet);
	shape = max(shape, near_pail + (fbm(at * 6.0 + 3.0) - 0.5) * 0.4);
	float a = smoothstep(0.0, 0.18, shape) * smoothstep(0.02, 0.15, wet);
	float pool = smoothstep(0.25, 0.55, shape);           // standing water in the dips, the rest only damp
	// ripples: a ring out from where the last drop hit, and a shiver from the doors in a gust
	float r = length(at - pail - vec2(0.12, 0.05));
	float wave = sin(r * 70.0 - ring * 18.0) * exp(-ring * 2.2) * smoothstep(ring * 0.35 + 0.05, ring * 0.35 - 0.05, r);
	float shiver = gust * sin((d.y + d.x * 0.3) * 40.0 + TIME * 22.0) * exp(-max(0.0, -d.y) * 2.0);
	vec2 tilt = vec2(wave * 0.35 + shiver * 0.12, wave * 0.35 - shiver * 0.2) * pool;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xyz);
	ALBEDO = vec3(0.025, 0.024, 0.022);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = sheen * (0.25 + 1.6 * fres) * pool * (0.6 + 0.8 * abs(wave + shiver));
	ROUGHNESS = mix(0.45, 0.03, pool);
	SPECULAR = 0.6;
	ALPHA = a * mix(0.45, 0.82, pool);
}
