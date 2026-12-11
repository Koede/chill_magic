// Swimwear cut by scripts/swim_tailor.gd: real PBR cloth on a real mesh. The cloth, the rolled bindings and the hardware
// are separate surfaces; this shader draws the first two.
//  - albedo, normal and roughness come from the fabric's own maps (art/swim, made by scripts/make_swim_textures.py), the
//    garment's colour multiplied into a neutral weave so one knit serves every colour
//  - a soft sheen at grazing angles, as stretch knit has
//  - top-stitching along every cut edge (the distance to the edge is in COLOR.g) and the seams down her sides and back,
//    drawn from the cut pose's coordinates (CUSTOM0), each a groove in the normal and a lighter thread in the colour
//  - darker, glossier cloth where it is wet: under the water, and for a while after (`damp`); never see-through
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_gray, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 colour : source_color = vec3(0.247, 0.361, 0.525);
uniform vec3 thread : source_color = vec3(0.89, 0.81, 0.64);
uniform float normal_depth = 1.0;
uniform float sheen = 0.35;
uniform bool seams = true;
uniform float water_line = -0.12;
uniform float damp = 0.0;
varying vec3 rest;
varying float kind;
varying vec3 world;

void vertex() {
	rest = CUSTOM0.xyz;
	kind = CUSTOM0.w;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	bool binding = kind > 0.5;
	float wet = max(smoothstep(water_line + 0.035, water_line - 0.005, world.y), damp);
	vec2 uv = UV;
	vec3 weave = texture(albedo_tex, uv).rgb;
	vec3 nm = texture(normal_tex, uv).rgb;
	float rough = texture(rough_tex, uv).r;
	vec3 cloth = colour * weave * 1.4;      // the weave is a neutral grey a little under white: lifted so the garment keeps its colour
	float edge = COLOR.g * 0.02;          // metres from the cut edge
	float stitched = 0.0;
	float groove = 0.0;
	if (!binding) {
		// top-stitching 4 mm in from the binding: dashes 3 mm long, 6 mm apart in a line
		float line = 1.0 - smoothstep(0.00018, 0.0005, abs(edge - 0.0042));
		float dash = step(0.5, fract((uv.x + uv.y) * 16.0));
		stitched = line * dash * step(0.0012, edge);
		if (seams) {
			// side seams where front meets back, and the centre-back seam: a flat-felled seam is a ridge with a stitch
			float side = 1.0 - smoothstep(0.0004, 0.0011, abs(rest.z - 0.008));
			side *= smoothstep(0.045, 0.08, abs(rest.x));
			float back = (1.0 - smoothstep(0.0004, 0.0011, abs(rest.x))) * smoothstep(0.02, 0.035, rest.z);
			groove = max(side, back);
		}
		// the elastic band is a deeper cloth, ribbed where it is gathered
		cloth *= mix(1.0, 0.9, COLOR.r);
	} else {
		cloth = colour * weave * 1.5;
	}
	cloth = mix(cloth, thread * mix(0.9, 1.0, weave.r), stitched * 0.85);
	cloth = mix(cloth, cloth * 0.78, groove);
	vec3 n = nm * 2.0 - 1.0;
	n.xy *= normal_depth * mix(1.0, 0.55, wet);
	n.xy += vec2(0.0, groove * 0.5 * sin(rest.y * 600.0));
	NORMAL_MAP = normalize(n) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = cloth * mix(1.0, 0.6, wet);
	EMISSION = cloth * 0.16 * (1.0 - wet);      // the bath is dim and steamy: a little of the cloth's own colour, as the linen wrap has
	ROUGHNESS = mix(rough, 0.3, wet);
	SPECULAR = mix(0.45, 0.7, wet);
	RIM = sheen * (1.0 - wet);
	RIM_TINT = 0.55;
}
