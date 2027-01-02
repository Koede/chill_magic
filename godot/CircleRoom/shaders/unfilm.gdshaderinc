// The web room draws its windows with their own colours, untouched by its film. The film (scripts/light_look.gd: AgX,
// contrast 1.5, white 12) runs over everything, so this undoes it: give the colour wanted on screen (linear), get back
// what to hand to ALBEDO. The eye's own stopping down still works on it, as it does on the room round it.
uniform float film_exposure = 0.63;
vec3 unfilm(vec3 c) {
	const mat3 inset = mat3(vec3(0.544814746, 0.140416948, 0.088810420), vec3(0.373787398, 0.754137555, 0.178871756), vec3(0.081397855, 0.105445497, 0.732317824));
	const mat3 outset = mat3(vec3(1.964887412, -0.299313365, -0.164352743), vec3(-0.855988496, 1.326397965, -0.238183969), vec3(-0.108898916, -0.027084600, 1.402536712));
	const float contrast = 1.5, white = 12.0, mid = 0.1841865, top = 1.0 - mid;
	float p = pow(mid, contrast);
	float toe = (1.0 / mid - 1.0) * p;
	float slope = contrast * pow(mid, contrast - 1.0) * toe / ((p + toe) * (p + toe));
	float w = (white - mid) * (white - mid) / top * slope;
	vec3 y = clamp(inverse(outset) * clamp(c, vec3(0.0), vec3(0.93)), vec3(0.0), vec3(0.97));
	vec3 low = pow(toe * y / (vec3(1.0) - y), vec3(1.0 / contrast));
	vec3 r = y - vec3(mid);      // the shoulder: slope s (1 + s / w) = r (1 + slope s / top)
	vec3 b = slope * (vec3(1.0) - r / top);
	vec3 s = (-b + sqrt(max(b * b + 4.0 * slope / w * r, vec3(0.0)))) * w / (2.0 * slope);
	vec3 x = mix(low, s + vec3(mid), step(vec3(mid), y));
	return max(inverse(inset) * x, vec3(0.0)) / film_exposure;
}
