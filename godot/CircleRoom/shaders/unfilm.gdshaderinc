// The web room draws its windows with their own colours, untouched by its film. Godot's ACES film runs over everything,
// so this undoes it: give the colour wanted on screen (linear), get back what to hand to ALBEDO.
uniform float film_exposure = 0.63;
vec3 unfilm(vec3 c) {
	// the fit Godot's tone mapper uses, run backwards; white = 6, as room.gd sets it
	const mat3 rrt = mat3(vec3(0.59719, 0.07600, 0.02840), vec3(0.35458, 0.90834, 0.13383), vec3(0.04823, 0.01566, 0.83777));
	const mat3 odt = mat3(vec3(1.60475, -0.10208, -0.00327), vec3(-0.53108, 1.10813, -0.07276), vec3(-0.07367, -0.00605, 1.07602));
	float wx = 6.0 * 1.8;
	float white = (wx * (wx + 0.0245786) - 0.000090537) / (wx * (0.983729 * wx + 0.4329510) + 0.238081);
	vec3 y = clamp(inverse(odt) * (clamp(c, vec3(0.0), vec3(0.93)) * white), vec3(0.0), vec3(0.99));
	vec3 a = vec3(1.0) - y * 0.983729, b = vec3(0.0245786) - y * 0.4329510, k = -(vec3(0.000090537) + y * 0.238081);
	vec3 x = (-b + sqrt(max(b * b - 4.0 * a * k, vec3(0.0)))) / (2.0 * a);
	return max(inverse(rrt) * x, vec3(0.0)) / (1.8 * film_exposure);
}
