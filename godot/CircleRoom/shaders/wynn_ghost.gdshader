// Wynn the ghost (scripts/wynn_ghost.gd): one solid shell with a light of its own. It is drawn in the opaque pass and
// never writes ALPHA, so nothing can sort wrongly and nothing under her clothes can show: the ghost is told by colour,
// a pale rim light, a slow pulse and shimmer. Only below the knees (mist_top, in her rest pose) does she come apart
// into drifting mist. Her own stylised textures are kept.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(0.1, 0.3, 0.4);      // the light inside her
uniform vec3 rim : source_color = vec3(0.6, 0.9, 1.0);
uniform float rim_strength = 0.8;
uniform float cut = 0.0;                  // hair and other cut-outs: texture alpha under this is left out
uniform bool two_sided = false;           // cloth and hair have an inside; skin never shows its back faces
uniform float mist_top = -10.0;           // rest height where the mist begins; far below the floor means none
uniform float mist_bottom = -11.0;
uniform float hem = -10.0;                // rest height of the dress hem; far below the floor means no trim
uniform vec3 trim : source_color = vec3(0.55, 0.72, 0.98);
uniform float energy = 1.0;               // pulse, speech and breath, set every frame
varying vec3 rest;

void vertex() {
	rest = CUSTOM0.xyz;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec4 tex = texture(albedo_map, UV);
	if (tex.a < cut || (!two_sided && !FRONT_FACING)) {
		discard;
	}
	float edge = 0.0;
	if (rest.y < mist_top) {
		// long streaks that rise and tear away, thinner the lower they are
		float keep = smoothstep(mist_bottom, mist_top, rest.y);
		vec3 p = vec3(rest.x * 34.0, rest.y * 11.0 - TIME * 0.7, rest.z * 34.0);
		float n = clamp((noise(p) * 0.7 + noise(p * 2.3) * 0.3 - 0.2) / 0.6, 0.0, 0.999);
		if (n >= keep) {
			discard;
		}
		edge = (1.0 - smoothstep(0.0, 0.35, keep - n)) + (1.0 - keep) * 0.7;
	}
	vec3 base = tex.rgb * tint;
	if (rest.y < hem + 0.024 || abs(rest.y - hem - 0.045) < 0.004) {
		base = trim;
	}
	float inside = FRONT_FACING ? 1.0 : 0.0;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.6) * inside;
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// slow bands of light that climb her, like breath
	float shimmer = noise(vec3(world.x * 5.0, world.y * 7.0 - TIME * 0.55, world.z * 5.0));
	ALBEDO = base * mix(0.55, 1.0, inside);
	ROUGHNESS = 1.0;
	EMISSION = (base * glow * (0.75 + 0.5 * shimmer) * mix(0.4, 1.0, inside)
			+ rim * fres * rim_strength
			+ rim * edge * 0.55) * energy;
}
