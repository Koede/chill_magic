shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
// The lion's stream: a thin tube with streaks running down it. The water poured over your hair (bath_water.gd, HairPour)
// is the same water, seen close: clearer through its middle, bluer, wavering, breaking into runs as it falls and thinning
// to nothing at both ends. The lion's own keeps the defaults, which leave it a plain streaked tube.
uniform float flow = 1.0;
uniform float wobble = 0.0;        // metres it wavers sideways
uniform float fade = 0.0;          // how much of each end thins away (0 none, .5 half each)
uniform float close = 0.0;         // 1: seen close, with a clear middle, bright edges and breaks that run down it
uniform vec3 tint = vec3(0.85, 0.95, 0.97);
uniform float seed = 0.0;          // so two tubes don't waver as one
varying float along;               // 0 at the bottom of a tube one unit tall, 1 at its top
varying float high;                // metres up in the room
void vertex() {
	along = VERTEX.y + 0.5;
	VERTEX.x += wobble * sin(along * 11.0 + TIME * 9.0 + seed);
	VERTEX.z += wobble * cos(along * 8.0 + TIME * 7.0 + seed * 1.7);
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float s = 0.5 + 0.5 * sin(UV.y * 40.0 - TIME * 14.0 + UV.x * 6.0);
	float ends = fade > 0.0 ? smoothstep(0.0, fade, along) * smoothstep(0.0, fade, 1.0 - along) : 1.0;
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float runs = smoothstep(-0.7, 0.5, sin(high * 27.0 + TIME * 22.0 + seed * 3.0) + 0.5 * sin(high * 61.0 + TIME * 37.0 + seed));
	ALBEDO = mix(tint, vec3(1.0), close * edge * edge);
	ALPHA = (0.35 + 0.35 * s) * flow * ends * mix(1.0, (0.4 + 0.6 * edge) * (0.3 + 0.7 * runs), close);
}
