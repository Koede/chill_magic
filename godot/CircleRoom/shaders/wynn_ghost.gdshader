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
uniform bool shorts = false;              // the shell that is her shorts: only waist to just above the knee, no arms
// Only the legs below her knees are drawn with the see-through variant of this shader (wynn_ghost.gd adds the one
// line that writes alpha). As written here nothing is ever see-through.
uniform float mist_top = -10.0;           // rest height where the mist begins; far below the floor means none
uniform float mist_bottom = -11.0;
// 0 standing or seated with her shins hanging, 1 kneeling with them folded back under her (wynn_ghost.gd, FWI-166):
// then the knee itself, the end that faces you under her hem, thins away at once with no pale rim, so it never reads
// as a cut-off leg
uniform float fold = 0.0;
uniform bool garment = false;             // this surface is her dress
// where she is dressed, in her rest pose: x wrist (out from the middle), y collar, z waist, w hem. The skin there is
// drawn as cloth too, so no skin can ever show through the dress, at any seam, in any pose.
uniform vec4 dressed = vec4(0.0, -10.0, -10.0, -10.0);
uniform float yoke = -10.0;               // rest height of the lower edge of her shoulder capelet
uniform vec3 cloth : source_color = vec3(0.16, 0.27, 0.52);
uniform vec3 trim : source_color = vec3(0.55, 0.72, 0.98);
uniform float energy = 1.0;               // pulse, speech and breath, set every frame
varying vec3 rest;
varying float arm;

void vertex() {
	rest = CUSTOM0.xyz;
	arm = CUSTOM0.w;
	if (shorts) {
		VERTEX += NORMAL * 0.004;
	}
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
	if (shorts && (rest.y > 1.03 || rest.y < 0.56 || arm >= 0.5)) {
		discard;
	}
	float edge = 0.0;
	float mist_alpha = 1.0;
	float top = mist_top + 0.04 * fold;
	if (rest.y < top) {
		// from the knee down she thins smoothly into vapour, with slow soft curls rising through it
		float keep = smoothstep(mix(mist_bottom, mist_top - 0.1, fold), top, rest.y);
		vec3 p = vec3(rest.x * 17.0, rest.y * 9.0 - TIME * 0.45, rest.z * 17.0);
		float n = noise(p) * 0.7 + noise(p * 2.1) * 0.3;
		mist_alpha = clamp(keep + (n - 0.5) * 1.3 * keep * (1.0 - keep), 0.0, 1.0);
		edge = (1.0 - keep) * 0.75 * (1.0 - fold);
	}
	float ax = abs(rest.x);
	float aa = max(fwidth(rest.y), 0.0006);      // a pixel, in her rest pose: the bands and stitches are drawn smooth
	// under the dress: from above the shorts' lower edge to the collar, and down the arms to the wrists
	bool covered = rest.y > 0.57 && rest.y < dressed.y + 0.11 * step(0.085, ax) && ax < dressed.x;
	bool fabric = garment || covered;
	vec3 base = tex.rgb * tint;
	vec3 light = glow;
	float edge_light = rim_strength;
	if (fabric) {
		// a stylised dress: pleated skirt with stitched stars, sash, shoulder capelet, and pale bands at every edge
		base = cloth;
		light = vec3(0.34, 0.5, 0.72);
		edge_light = 0.42;
		float turn = atan(rest.x, rest.z) / 6.28318;
		if (rest.y < dressed.z - 0.02) {
			base *= 0.78 + 0.3 * smoothstep(-0.5, 0.5, sin(turn * 6.28318 * 18.0));
			vec2 cell = vec2(turn * 44.0, rest.y * 17.0);
			cell.x += 0.5 * mod(floor(cell.y), 2.0);
			vec2 at = fract(cell) - 0.5;
			float star = max(0.0, 0.12 - abs(at.x) - abs(at.y) * 0.55) + max(0.0, 0.12 - abs(at.y) - abs(at.x) * 0.55);
			base = mix(base, trim, smoothstep(0.02, 0.05, star) * step(dressed.w + 0.07, rest.y));
		}
		float cape = yoke - 0.014 * abs(sin(rest.x * 48.0));
		float in_cape = (1.0 - smoothstep(0.205, 0.215, ax)) * smoothstep(cape - aa, cape + aa, rest.y);
		base = mix(base, cloth * 0.55, in_cape);
		base = mix(base, trim, in_cape * (1.0 - smoothstep(cape + 0.012, cape + 0.014 + aa, rest.y)));
		base = mix(base, cloth * 0.45, 1.0 - smoothstep(0.028 - aa, 0.028 + aa, abs(rest.y - dressed.z)));
		float edges = 1.0 - smoothstep(0.0045, 0.0045 + aa, abs(abs(rest.y - dressed.z) - 0.028));
		edges = max(edges, 1.0 - smoothstep(dressed.w + 0.024 - aa, dressed.w + 0.024 + aa, rest.y));
		edges = max(edges, 1.0 - smoothstep(0.004, 0.004 + aa, abs(rest.y - dressed.w - 0.045)));
		edges = max(edges, smoothstep(dressed.y - 0.016 - aa, dressed.y - 0.016 + aa, rest.y) * (1.0 - smoothstep(0.085, 0.09, ax)));
		edges = max(edges, step(dressed.x - 0.04, ax) * (1.0 - step(dressed.x + 0.03, ax)));
		base = mix(base, trim * 0.85, edges);
		if (!garment && rest.y < dressed.z - 0.1 && ax < 0.25) {
			// her shorts, and the thighs under them: the same blue cloth as the dress, with its pale band at the leg
			base = mix(cloth * 0.82, trim * 0.85, 1.0 - smoothstep(0.58 - aa, 0.58 + aa, rest.y));
		}
		if (garment && arm > 0.5) {
			base = trim * 0.9;      // the bow at her waist
		}
	}
	if (fold > 0.0 && !garment && ax < 0.25 && rest.y < 0.66 && rest.y > 0.3) {
		// kneeling, her knee ends face you under the hem: drawn as the skirt's own shadowed cloth with no pale band,
		// so they read as dress folded over her knees and never as cut-off legs (FWI-166)
		float k = fold * smoothstep(0.66, 0.6, rest.y);
		base = mix(base, cloth * 0.62, k);
		light = mix(light, vec3(0.3, 0.44, 0.64), k);
		edge_light *= 1.0 - 0.8 * k;
	}
	float inside = FRONT_FACING ? 1.0 : 0.0;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.6) * inside;
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// slow bands of light that climb her, like breath
	float shimmer = noise(vec3(world.x * 5.0, world.y * 7.0 - TIME * 0.55, world.z * 5.0));
	// and threads of it, fine as the light on a pool's floor, drifting through cloth and hair (her face is left calm)
	vec3 wq = vec3(world.x * 13.0, world.y * 9.0 - TIME * 0.35, world.z * 13.0);
	float thread = pow(1.0 - abs(noise(wq + noise(wq * 0.6) * 1.7) * 2.0 - 1.0), 12.0) * (fabric || two_sided ? 1.0 : 0.0);
	ALBEDO = base * mix(0.55, 1.0, inside);
	ROUGHNESS = 1.0;
	EMISSION = (base * light * (0.75 + 0.5 * shimmer) * mix(0.4, 1.0, inside)
			+ rim * fres * edge_light
			+ rim * thread * 0.16 * inside
			+ rim * edge * 0.55) * energy;
	// MIST_ALPHA
}
