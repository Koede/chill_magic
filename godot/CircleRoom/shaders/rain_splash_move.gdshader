// A splash only stays where it was made and grows old: COLOR.a is its age, 0 to 1. Its slope and size ride in CUSTOM.
shader_type particles;
render_mode keep_data, disable_force, disable_velocity;
void start() { COLOR = vec4(1.0, 1.0, 1.0, 0.0); }
void process() { 
	COLOR.a += DELTA / LIFETIME;
	if (COLOR.a >= 1.0) ACTIVE = false;
}
