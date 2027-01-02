// How a snowflake falls: slowly, rocking from side to side on air it is hardly heavier than, and it lies a moment where it
// lands before it melts into the rest.
shader_type particles;
render_mode keep_data;
uniform vec3 box = vec3(13.0, 7.0, 13.0);
uniform vec2 wind = vec2(0.5, 0.15);
float h11(uint n) {
	n = (n ^ (n >> 16u)) * 0x45d9f3bu;
	n = (n ^ (n >> 16u)) * 0x45d9f3bu;
	return float((n ^ (n >> 16u)) & 0xffffffu) / 16777215.0;
}
void start() {
	uint s = NUMBER * 7u + RANDOM_SEED;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + (vec3(h11(s), h11(s + 1u), h11(s + 2u)) * 2.0 - 1.0) * vec3(box.x, 1.0, box.z);
	CUSTOM = vec4(h11(s + 3u), h11(s + 4u), 0.0, 1.0);      // size, phase, lying, fade
	COLOR = vec4(1.0, 1.0, 1.0, 0.0);
	if (h11(s + 5u) > AMOUNT_RATIO) ACTIVE = false;
}
void process() {
	if (COLLIDED && CUSTOM.z < 0.5) {
		TRANSFORM[3].xyz += COLLISION_NORMAL * COLLISION_DEPTH;
		CUSTOM.z = 1.0;
	}
	if (CUSTOM.z > 0.5) {
		VELOCITY = vec3(0.0);
		CUSTOM.w -= DELTA * 0.7;
		if (CUSTOM.w <= 0.0) ACTIVE = false;
	} else {
		float p = CUSTOM.y * 6.283;
		float gust = 0.6 + 0.5 * sin(TIME * 0.5 + TRANSFORM[3].x * 0.15) + 0.3 * sin(TIME * 1.3 + TRANSFORM[3].z * 0.2);
		vec2 rock = vec2(sin(TIME * (1.1 + CUSTOM.y) + p), cos(TIME * (0.9 + CUSTOM.x) + p * 1.7)) * 0.35;
		VELOCITY = vec3(wind.x * gust + rock.x, -(0.75 + 0.6 * CUSTOM.x), wind.y * gust + rock.y);
	}
	COLOR.a = min(COLOR.a + DELTA * 2.0, 1.0);
}
