shader_type canvas_item;
// Photo mode's "looks" (scripts/photo_mode.gd): a gentle grade laid over the finished picture, drawn live in the viewfinder
// and so kept in the photograph. 0 natural (untouched), 1 warm, 2 faded film, 3 black and white, 4 cool dusk.
render_mode blend_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int look = 0;
uniform float vignette : hint_range(0.0, 1.0) = 0.0;

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	if (look == 1) {            // warm: candle-lit, a little lifted in the shadows
		c = mix(vec3(luma(c)), c, 1.08) * vec3(1.07, 1.0, 0.88);
		c = c + vec3(0.018, 0.008, 0.0);
	} else if (look == 2) {     // faded film: lower contrast, milk in the blacks, greens pulled toward gold
		float l = luma(c);
		c = mix(vec3(l), c, 0.72);
		c = c * 0.86 + vec3(0.075, 0.062, 0.05);
		c.g += 0.012;
		c.b -= 0.015;
	} else if (look == 3) {     // black and white, with a soft S in it
		float l = luma(c);
		l = smoothstep(0.0, 1.0, l) * 0.35 + l * 0.65;
		c = vec3(l);
	} else if (look == 4) {     // cool dusk: blue shadows, nothing hard
		float l = luma(c);
		c = mix(vec3(l), c, 0.9) * vec3(0.9, 0.97, 1.1) + vec3(0.0, 0.004, 0.018);
	}
	float edge = distance(SCREEN_UV, vec2(0.5)) * 1.35;
	c *= 1.0 - vignette * smoothstep(0.45, 1.05, edge);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
