// Real boughs, leaves and fern fronds (model/forest, photographed from CC0 scans) on bent cards: the picture cut out,
// light coming through the thin of it, and the forest's own wind, wet and tint (forest_common). Vertex colour tints the
// picture (white leaves it alone), vertex alpha is how much it sways.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/forest_common.gdshaderinc"

uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D leaf_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float through = 0.55;         // how much sun comes through
uniform float grown = 0.0;            // above 0: a scanned mesh with no paint of its own sways by its height over this many metres

void vertex() {
	vec4 col = COLOR;
	if (grown > 0.0) {
		col = vec4(1.0, 1.0, 1.0, clamp(VERTEX.y / grown, 0.0, 1.0));
	}
	vec3 c;
	float g;
	forest_vertex(VERTEX, NORMAL, vec4(1.0, 1.0, 1.0, max(col.a, 0.13)), INSTANCE_CUSTOM, MODEL_MATRIX, c, g);
	vcol = c * col.rgb;
	vglow = g;
}

void fragment() {
	vec4 t = texture(leaf, UV);
	// the small mips of a cut-out thin away to nothing: fill them back in, so a far tree keeps its weight
	vec2 px = UV * vec2(textureSize(leaf, 0));
	float mip = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = clamp(t.a * (1.0 + mip * 0.16), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 c = t.rgb * pow(vcol, vec3(2.2)) * (1.0 - 0.3 * wet);
	ALBEDO = c;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;      // the card's own rounded normal from both sides: a bough, not a sheet
	NORMAL_MAP = texture(leaf_nor, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.72 - 0.3 * wet;
	SPECULAR = 0.3;
	BACKLIGHT = c * vec3(1.0, 1.1, 0.6) * through;
	EMISSION = c * 0.10 * (1.0 - glow_at_night);      // daylight passed from needle to needle inside the crown
}
