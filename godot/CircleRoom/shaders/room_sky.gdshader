// What an indoor room is lit by from nowhere in particular: the ceiling's light from above, the floor's bounce from
// below, the walls between (scripts/light_look.gd). It is never seen, only reflected and gathered.
shader_type sky;
uniform vec3 up = vec3(0.3);
uniform vec3 side = vec3(0.25);
uniform vec3 down = vec3(0.15);
void sky() {
	float y = EYEDIR.y;
	COLOR = y > 0.0 ? mix(side, up, smoothstep(0.0, 0.75, y)) : mix(side, down, smoothstep(0.0, 0.65, -y));
}
