// A hand-drawn style candle flame on a flat card: it leans, stretches and gutters on slow noise, with a bright heart,
// a blue root, a wick and a soft glow round it. UV (0.5, 0.74) is the top of the wick.
shader_type canvas_item;

uniform float t = 0.0;
uniform float flicker = 1.0;     // brightness this instant (loading.gd moves the glow with it)

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// 1 inside a teardrop that stands on (0,0), `tall` high and `wide` across, swaying more toward its tip
float drop(vec2 p, float wide, float tall, float lean, float soft) {
	float h = p.y / tall;                                   // 0 at the foot, 1 at the tip
	if (h < -0.18 || h > 1.05) return 0.0;
	float x = p.x - lean * h * h;
	x += (noise(vec2(h * 3.2 - t * 5.5, t * 0.7)) - 0.5) * 0.07 * h;      // ripples travel up the flame
	float round_foot = sqrt(max(0.0, 1.0 - pow((h - 0.22) / 0.40, 2.0)));
	float w = wide * (h < 0.22 ? round_foot : pow(max(0.0, 1.0 - (h - 0.22) / 0.78), 1.15));
	return smoothstep(soft, -soft, abs(x) - w);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.74 - UV.y);      // up is positive
	float slow = noise(vec2(t * 1.3, 4.0)) - 0.5;
	float quick = noise(vec2(t * 8.0, 9.0)) - 0.5;
	float tall = 0.46 * (1.0 + 0.16 * slow + 0.09 * quick);
	float lean = 0.075 * (noise(vec2(t * 1.9, 17.0)) - 0.5) * 2.0;

	float outer = drop(p - vec2(0.0, -0.005), 0.105 * (1.0 - 0.12 * quick), tall, lean, 0.016);
	float inner = drop(p - vec2(0.0, 0.004), 0.066, tall * 0.70, lean * 0.7, 0.014);
	float heart = drop(p - vec2(0.0, 0.016), 0.036, tall * 0.40, lean * 0.45, 0.014);
	float h = clamp(p.y / tall, 0.0, 1.0);

	vec3 col = mix(vec3(1.0, 0.55, 0.11), vec3(0.86, 0.24, 0.04), smoothstep(0.35, 1.0, h));
	col = mix(col, vec3(1.0, 0.78, 0.30), inner);
	col = mix(col, vec3(1.0, 0.96, 0.80), heart);
	float root = (1.0 - smoothstep(0.0, 0.085, p.y)) * outer * (1.0 - heart);
	col = mix(col, vec3(0.24, 0.36, 0.78), root * 0.75);
	float a = outer * (1.0 - 0.45 * smoothstep(0.75, 1.0, h)) * flicker;

	// the glow in the air round it
	float d = length((p - vec2(lean * 0.4, tall * 0.34)) * vec2(1.25, 0.95));
	float glow = pow(max(0.0, 1.0 - d / 0.46), 2.4) * 0.5 * flicker;
	vec3 rgb = mix(vec3(1.0, 0.52, 0.16), col, a);
	float alpha = max(a, glow * (1.0 - a));

	// the wick, charred and curled, its tip still red
	float wx = p.x - 0.012 * smoothstep(0.0, 0.07, p.y);
	float wick = smoothstep(0.008, 0.004, abs(wx)) * step(-0.03, p.y) * step(p.y, 0.065);
	vec3 char_col = mix(vec3(0.10, 0.05, 0.03), vec3(1.0, 0.35, 0.08), smoothstep(0.045, 0.065, p.y));
	rgb = mix(rgb, char_col, wick * 0.9);
	alpha = max(alpha, wick * 0.9);
	COLOR = vec4(rgb, alpha * COLOR.a);
}
