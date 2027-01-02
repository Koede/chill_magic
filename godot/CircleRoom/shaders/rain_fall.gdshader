// How a raindrop moves (scripts/fx_rain.gd). It starts in a disc over your head, thicker near you, leans with the gusts, and
// where the height field says it has met a roof, a leaf or the ground it bursts there (the splash emitter) and is gone.
shader_type particles;
render_mode keep_data;
uniform float radius = 13.0;
uniform vec2 wind = vec2(1.6, 0.5);      // metres a second sideways in a full gust
uniform float slow = 8.5;                // the finest drops' fall, metres a second
uniform float fast = 13.5;
uniform float splash_chance = 1.0;
float h11(uint n) {
	n = (n ^ (n >> 16u)) * 0x45d9f3bu;
	n = (n ^ (n >> 16u)) * 0x45d9f3bu;
	return float((n ^ (n >> 16u)) & 0xffffffu) / 16777215.0;
}
void start() {
	uint s = NUMBER * 7u + RANDOM_SEED;
	float size = h11(s);
	float a = h11(s + 1u) * 6.2831853;
	float r = radius * pow(h11(s + 2u), 0.68);      // more of them close by, where each can be seen
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + vec3(cos(a) * r, h11(s + 3u) * 1.5, sin(a) * r);
	float gust = 0.55 + 0.3 * sin(TIME * 0.7) + 0.25 * sin(TIME * 1.9 + 1.3);
	vec2 w = wind * gust * (1.35 - 0.6 * size) + (vec2(h11(s + 4u), h11(s + 5u)) - 0.5) * 0.5;
	VELOCITY = vec3(w.x, -mix(slow, fast, size), w.y);
	TRANSFORM[3].xz -= w * 0.5;      // so the slant does not carry the rain off you
	CUSTOM = vec4(VELOCITY, size);
	if (h11(s + 6u) > AMOUNT_RATIO) ACTIVE = false;
}
void process() {
	if (COLLIDED) {
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY      // the browser has no second emitter to pass the splash to
		uint s = NUMBER * 13u + RANDOM_SEED;
		if (abs(COLLISION_NORMAL.y) > 0.55 && h11(s) < splash_chance) {
			mat4 at = mat4(1.0);
			at[3].xyz = TRANSFORM[3].xyz + COLLISION_NORMAL * COLLISION_DEPTH;
			emit_subparticle(at, vec3(0.0), vec4(1.0), vec4(COLLISION_NORMAL * sign(COLLISION_NORMAL.y), CUSTOM.w)      /* a height field hands back its normal upside down */, FLAG_EMIT_POSITION | FLAG_EMIT_ROT_SCALE | FLAG_EMIT_CUSTOM);
		}
#endif
		ACTIVE = false;
	}
}
