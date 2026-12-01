// Towels and the settee throw in the Lantern Bath, in the game's stylised look: soft flat colour with a faint ribbed
// weave drawn in code (no photo texture), a woven border stripe a little in from each end, and edges that roll over and darken instead of
// ending in a sharp slab. `edge` is how far this point is from the cloth's free edge (metres, from the mesh or worked
// out from its box); `along` runs across the towel for the stripes. Wet below the bath's surface.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 colour : source_color = vec3(0.95, 0.93, 0.88);
uniform vec3 stripe : source_color = vec3(0.56, 0.69, 0.58);
uniform float tiles = 7.0;            // repeats a metre
uniform bool from_box = false;        // a baked slab: edge and stripes come from where it sits in its own box
uniform vec3 box_lo = vec3(-0.5);
uniform vec3 box_hi = vec3(0.5);
uniform float water_line = -0.12;
uniform bool bands = true;            // false for plain linen: no stripes
varying vec3 local;
varying vec3 local_n;
varying vec3 world;
varying vec2 info;                    // x: distance to the free edge, y: 0..1 along the towel

void vertex() {
	local = VERTEX;
	local_n = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	info = UV2;
}

void fragment() {
	// a gentle rib across the towel, the only pattern in the cloth
	float rib = 0.5 + 0.5 * sin((local.x + local.y + local.z) * tiles * 40.0);
	vec3 tex = vec3(0.5 + 0.12 * rib);
	float edge = info.x;
	float along = info.y;
	if (from_box) {
		vec3 size = max(box_hi - box_lo, vec3(0.001));
		vec3 k = (local - box_lo) / size;
		// the long side runs along the towel; the two short ones are its ends
		float lx = size.x, ly = size.y, lz = size.z;
		float longest = max(lx, max(ly, lz));
		along = longest == lx ? k.x : (longest == ly ? k.y : k.z);
		vec3 d = min(local - box_lo, box_hi - local);
		// distance to the nearest edge of the slab (where two faces meet), for the rolled look
		float m1 = min(d.x, min(d.y, d.z));
		float m2 = d.x + d.y + d.z - m1 - max(d.x, max(d.y, d.z));
		edge = m2;
	}
	float ends = min(along, 1.0 - along);
	float band = smoothstep(0.075, 0.08, ends) * (1.0 - smoothstep(0.115, 0.12, ends));
	float thin = smoothstep(0.125, 0.128, ends) * (1.0 - smoothstep(0.134, 0.137, ends));
	vec3 base = colour * (0.72 + 0.5 * tex.g);
	if (!bands) {
		band = 0.0;
		thin = 0.0;
		edge = 1.0;
	}
	base = mix(base, stripe * (0.75 + 0.4 * tex.g), max(band, thin));
	// the rolled edge: a little darker in the crease, a highlight on the roll itself
	float roll = 1.0 - smoothstep(0.0, 0.012, edge);
	base *= mix(1.0, 0.8, roll) + 0.08 * smoothstep(0.004, 0.009, edge) * (1.0 - smoothstep(0.009, 0.016, edge));
	float wet = smoothstep(water_line + 0.03, water_line - 0.005, world.y);
	ALBEDO = base * mix(1.0, 0.7, wet);
	ROUGHNESS = mix(0.97, 0.6, wet);
	AO = mix(1.0, 0.75, roll);
}
