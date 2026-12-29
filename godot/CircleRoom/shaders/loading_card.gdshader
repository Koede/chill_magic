// The picture behind the loading card (scripts/loading.gd): the room you are on your way to, seen by candlelight. It
// fills the screen whatever its shape, drifts a little, warms and dims, and goes dark behind the words so they read.
shader_type canvas_item;
uniform sampler2D pic : source_color, filter_linear, repeat_disable;
uniform float shown = 0.0;        // 0 the plain card (as the first launch shows it), 1 the picture
uniform float drift = 0.0;        // 0 to 1 over a long load
uniform vec2 screen = vec2(1152.0, 648.0);
uniform vec2 pic_size = vec2(1280.0, 720.0);
uniform vec3 ground : source_color = vec3(0.075, 0.052, 0.04);
void fragment() {
	vec2 k = screen / pic_size;
	vec2 span = k / max(k.x, k.y);                     // the part of the picture that fits, cut to the screen's shape
	span *= mix(1.0, 0.955, drift);                    // slowly closer
	vec2 uv = 0.5 + (UV - 0.5) * span + vec2(0.004, -0.006) * drift;
	vec3 c = textureLod(pic, uv, 0.0).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g) * vec3(1.12, 0.94, 0.72), 0.35) * vec3(1.04, 0.95, 0.84);
	vec2 d = (UV - vec2(0.5, 0.54)) * vec2(screen.x / screen.y, 1.0);
	float words = 1.0 - smoothstep(0.16, 0.78, length(d * vec2(0.82, 1.0)));   // the dark behind the candle and the words
	float edge = smoothstep(0.45, 1.05, length((UV - 0.5) * vec2(1.25, 1.35)));
	c *= mix(0.92, 0.12, words) * mix(1.0, 0.45, edge);
	c = mix(ground, c + ground * mix(0.25, 0.9, words), shown);
	COLOR = vec4(c, COLOR.a);
}
