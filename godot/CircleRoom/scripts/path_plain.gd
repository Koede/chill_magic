extends RefCounted
## The shader Godot writes for a StandardMaterial3D or ORMMaterial3D, written again here from the same switches, so that
## path_paint.gd can add to it: the engine does not let a script read the one it made. The names of the values are the
## engine's own (scene/resources/material.cpp, 4.7), so the material goes on filling them in. "" for the few kinds the
## game does not light this way (refraction, detail layers, point and billboard drawings).

static func code(m: BaseMaterial3D) -> String:
	var orm := m is ORMMaterial3D
	if m.refraction_enabled or m.detail_enabled or m.billboard_mode != 0 or m.use_point_size or m.fixed_size or m.albedo_texture_msdf or m.shadow_to_opacity or m.use_particle_trails or m.uv2_triplanar or m.subsurf_scatter_transmittance_enabled or m.proximity_fade_enabled or m.distance_fade_mode != 0 or m.stencil_mode != 0 or m.grow or m.bent_normal_enabled:
		return ""
	var tri: bool = m.uv1_triplanar
	var f: String = ["filter_nearest", "filter_linear", "filter_nearest_mipmap", "filter_linear_mipmap", "filter_nearest_mipmap_anisotropic", "filter_linear_mipmap_anisotropic"][m.texture_filter] + (", repeat_enable" if m.texture_repeat else ", repeat_disable")
	var c: String = "shader_type spatial;\nrender_mode " + ["blend_mix", "blend_add", "blend_sub", "blend_mul", "blend_premul_alpha"][m.blend_mode]
	c += ", " + ["depth_draw_opaque", "depth_draw_always", "depth_draw_never"][m.depth_draw_mode] + ", " + ["cull_back", "cull_front", "cull_disabled"][m.cull_mode]
	c += ", " + ["diffuse_burley", "diffuse_lambert", "diffuse_lambert_wrap", "diffuse_toon"][m.diffuse_mode] + ", " + ["specular_schlick_ggx", "specular_toon", "specular_disabled"][m.specular_mode]
	if m.subsurf_scatter_enabled and m.subsurf_scatter_skin_mode:
		c += ", sss_mode_skin"
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		c += ", unshaded"
	elif m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX:
		c += ", vertex_lighting"
	if m.no_depth_test:
		c += ", depth_test_disabled"
	if m.disable_receive_shadows:
		c += ", shadows_disabled"
	if m.disable_fog:
		c += ", fog_disabled"
	if m.disable_ambient_light:
		c += ", ambient_light_disabled"
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
		c += ", depth_prepass_alpha"
	var thin: bool = m.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH]
	if thin and m.alpha_antialiasing_mode > 0:
		c += [", alpha_to_coverage", ", alpha_to_coverage_and_one"][m.alpha_antialiasing_mode - 1]
	c += ";\n"
	c += "uniform vec4 albedo : source_color;\nuniform sampler2D texture_albedo : source_color, %s;\nuniform ivec2 albedo_texture_size;\nuniform vec3 uv1_scale;\nuniform vec3 uv1_offset;\nuniform vec3 uv2_scale;\nuniform vec3 uv2_offset;\n" % f
	if orm:
		c += "uniform sampler2D texture_orm : hint_roughness_g, %s;\n" % f
	else:
		c += "uniform float roughness;\nuniform float specular;\nuniform float metallic;\nuniform vec4 metallic_texture_channel;\nuniform sampler2D texture_metallic : hint_default_white, %s;\n" % f
		c += "uniform sampler2D texture_roughness : %s, %s;\n" % [["hint_roughness_r", "hint_roughness_g", "hint_roughness_b", "hint_roughness_a", "hint_roughness_gray"][m.roughness_texture_channel], f]
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		c += "uniform float alpha_scissor_threshold;\n"
	elif m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
		c += "uniform float alpha_hash_scale;\n"
	if thin and m.alpha_antialiasing_mode > 0:
		c += "uniform float alpha_antialiasing_edge;\n"
	if m.emission_enabled:
		c += "uniform sampler2D texture_emission : source_color, hint_default_black, %s;\nuniform vec4 emission : source_color;\nuniform float emission_energy;\n" % f
	if m.normal_enabled:
		c += "uniform sampler2D texture_normal : hint_roughness_normal, %s;\nuniform float normal_scale;\n" % f
	if m.rim_enabled:
		c += "uniform float rim;\nuniform float rim_tint;\nuniform sampler2D texture_rim : hint_default_white, %s;\n" % f
	if m.clearcoat_enabled:
		c += "uniform float clearcoat;\nuniform float clearcoat_roughness;\nuniform sampler2D texture_clearcoat : hint_default_white, %s;\n" % f
	if m.anisotropy_enabled:
		c += "uniform float anisotropy_ratio;\nuniform sampler2D texture_flowmap : hint_anisotropy, %s;\n" % f
	if m.ao_enabled:
		c += "uniform sampler2D texture_ambient_occlusion : hint_default_white, %s;\nuniform vec4 ao_texture_channel;\nuniform float ao_light_affect;\n" % f
	if m.subsurf_scatter_enabled:
		c += "uniform float subsurface_scattering_strength;\nuniform sampler2D texture_subsurface_scattering : hint_default_white, %s;\n" % f
	if m.backlight_enabled:
		c += "uniform vec4 backlight : source_color;\nuniform sampler2D texture_backlight : hint_default_black, %s;\n" % f
	var deep: bool = m.heightmap_enabled and not tri
	if deep:
		c += "uniform sampler2D texture_heightmap : hint_default_black, %s;\nuniform float heightmap_scale;\nuniform int heightmap_min_layers;\nuniform int heightmap_max_layers;\nuniform vec2 heightmap_flip;\n" % f
	if tri:
		c += "uniform float uv1_blend_sharpness;\nvarying vec3 uv1_triplanar_pos;\nvarying vec3 uv1_power_normal;\n"

	c += "void vertex() {\n"
	if m.vertex_color_is_srgb:
		c += "\tif (!OUTPUT_IS_SRGB) { COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045))); }\n"
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX:
		c += "\tROUGHNESS = roughness;\n"
	if tri:
		var world: bool = m.uv1_world_triplanar
		c += "\tvec3 normal = %s;\n" % ("MODEL_NORMAL_MATRIX * NORMAL" if world else "NORMAL")
		c += "\tTANGENT = vec3(0.0, 0.0, -1.0) * abs(normal.x) + vec3(1.0, 0.0, 0.0) * abs(normal.y) + vec3(1.0, 0.0, 0.0) * abs(normal.z);\n"
		c += "\tBINORMAL = vec3(0.0, 1.0, 0.0) * abs(normal.x) + vec3(0.0, 0.0, -1.0) * abs(normal.y) + vec3(0.0, 1.0, 0.0) * abs(normal.z);\n"
		if world:
			c += "\tTANGENT = inverse(MODEL_NORMAL_MATRIX) * normalize(TANGENT);\n\tBINORMAL = inverse(MODEL_NORMAL_MATRIX) * normalize(BINORMAL);\n"
			c += "\tuv1_power_normal = pow(abs(normal), vec3(uv1_blend_sharpness));\n\tuv1_triplanar_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * uv1_scale + uv1_offset;\n"
		else:
			c += "\tTANGENT = normalize(TANGENT);\n\tBINORMAL = normalize(BINORMAL);\n"
			c += "\tuv1_power_normal = pow(abs(NORMAL), vec3(uv1_blend_sharpness));\n\tuv1_triplanar_pos = VERTEX * uv1_scale + uv1_offset;\n"
		c += "\tuv1_power_normal /= dot(uv1_power_normal, vec3(1.0));\n\tuv1_triplanar_pos *= vec3(1.0, -1.0, 1.0);\n"
	else:
		c += "\tUV = UV * uv1_scale.xy + uv1_offset.xy;\n"
	c += "}\n"
	if tri:
		c += "vec4 triplanar_texture(sampler2D p_sampler, vec3 p_weights, vec3 p_pos) {\n\treturn texture(p_sampler, p_pos.xy) * p_weights.z + texture(p_sampler, p_pos.xz) * p_weights.y + texture(p_sampler, p_pos.zy * vec2(-1.0, 1.0)) * p_weights.x;\n}\n"

	c += "void fragment() {\n"
	if not tri:
		c += "\tvec2 base_uv = UV;\n"
	if deep:
		var h := "texture(texture_heightmap, %s).r" if m.heightmap_flip_texture else "1.0 - texture(texture_heightmap, %s).r"
		c += "\t{\n\t\tvec3 view_dir = normalize(normalize(-VERTEX + EYE_OFFSET) * mat3(TANGENT * heightmap_flip.x, -BINORMAL * heightmap_flip.y, NORMAL));\n"
		if m.heightmap_deep_parallax:
			c += "\t\tfloat num_layers = mix(float(heightmap_max_layers), float(heightmap_min_layers), abs(dot(vec3(0.0, 0.0, 1.0), view_dir)));\n\t\tfloat layer_depth = 1.0 / num_layers;\n\t\tfloat current_depth = 0.0;\n"
			c += "\t\tvec2 delta = view_dir.xy * heightmap_scale * 0.01 / num_layers;\n\t\tvec2 ofs = base_uv;\n\t\tfloat depth = %s;\n" % (h % "ofs")
			c += "\t\twhile (current_depth < depth) { ofs -= delta; depth = %s; current_depth += layer_depth; }\n" % (h % "ofs")
			c += "\t\tvec2 prev_ofs = ofs + delta;\n\t\tfloat after_depth = depth - current_depth;\n\t\tfloat before_depth = (%s) - current_depth + layer_depth;\n\t\tbase_uv = mix(ofs, prev_ofs, after_depth / (after_depth - before_depth));\n" % (h % "prev_ofs")
		else:
			c += "\t\tfloat depth = %s;\n\t\tbase_uv -= view_dir.xy * depth * heightmap_scale * 0.01;\n" % (h % "base_uv")
		c += "\t}\n"
	c += "\tvec4 albedo_tex = %s;\n" % _tex("texture_albedo", tri)
	if m.albedo_texture_force_srgb:
		c += "\talbedo_tex.rgb = mix(pow((albedo_tex.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)), albedo_tex.rgb * (1.0 / 12.92), lessThan(albedo_tex.rgb, vec3(0.04045)));\n"
	if m.vertex_color_use_as_albedo:
		c += "\talbedo_tex *= COLOR;\n"
	c += "\tALBEDO = albedo.rgb * albedo_tex.rgb;\n"
	if orm:
		c += "\tvec4 orm_tex = %s;\n\tROUGHNESS = orm_tex.g;\n\tMETALLIC = orm_tex.b;\n" % _tex("texture_orm", tri)
	else:
		var ch: String = ["vec4(1.0, 0.0, 0.0, 0.0)", "vec4(0.0, 1.0, 0.0, 0.0)", "vec4(0.0, 0.0, 1.0, 0.0)", "vec4(0.0, 0.0, 0.0, 1.0)", "vec4(0.333333, 0.333333, 0.333333, 0.0)"][m.roughness_texture_channel]
		c += "\tMETALLIC = dot(%s, metallic_texture_channel) * metallic;\n\tSPECULAR = specular;\n\tROUGHNESS = dot(%s, %s) * roughness;\n" % [_tex("texture_metallic", tri), _tex("texture_roughness", tri), ch]
	if m.normal_enabled:
		c += "\tNORMAL_MAP = %s.rgb;\n\tNORMAL_MAP_DEPTH = normal_scale;\n" % _tex("texture_normal", tri)
	if m.emission_enabled:
		c += "\tvec3 emission_tex = %s.rgb;\n\tEMISSION = (emission.rgb %s emission_tex) * emission_energy;\n" % ["texture(texture_emission, UV2)" if m.emission_on_uv2 else _tex("texture_emission", tri), "+" if m.emission_operator == BaseMaterial3D.EMISSION_OP_ADD else "*"]
	if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		c += "\tALPHA *= albedo.a * albedo_tex.a;\n"
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
		c += "\tALPHA_HASH_SCALE = alpha_hash_scale;\n"
	elif m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		c += "\tALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;\n"
	if thin and m.alpha_antialiasing_mode > 0:
		c += "\tALPHA_ANTIALIASING_EDGE = alpha_antialiasing_edge;\n\tALPHA_TEXTURE_COORDINATE = UV * vec2(albedo_texture_size);\n"
	if m.rim_enabled:
		c += "\tvec2 rim_tex = %s.xy;\n\tRIM = rim * rim_tex.x;\n\tRIM_TINT = rim_tint * rim_tex.y;\n" % _tex("texture_rim", tri)
	if m.clearcoat_enabled:
		c += "\tvec2 clearcoat_tex = %s.xy;\n\tCLEARCOAT = clearcoat * clearcoat_tex.x;\n\tCLEARCOAT_ROUGHNESS = clearcoat_roughness * clearcoat_tex.y;\n" % _tex("texture_clearcoat", tri)
	if m.anisotropy_enabled:
		c += "\tvec3 anisotropy_tex = %s.rga;\n\tANISOTROPY = anisotropy_ratio * anisotropy_tex.b;\n\tANISOTROPY_FLOW = anisotropy_tex.rg * 2.0 - 1.0;\n" % _tex("texture_flowmap", tri)
	if m.ao_enabled:
		c += "\tAO = %s;\n\tAO_LIGHT_AFFECT = ao_light_affect;\n" % ("orm_tex.r" if orm else "dot(%s, ao_texture_channel)" % ("texture(texture_ambient_occlusion, UV2)" if m.ao_on_uv2 else _tex("texture_ambient_occlusion", tri)))
	if m.subsurf_scatter_enabled:
		c += "\tSSS_STRENGTH = subsurface_scattering_strength * %s.r;\n" % _tex("texture_subsurface_scattering", tri)
	if m.backlight_enabled:
		c += "\tBACKLIGHT = backlight.rgb + %s.rgb;\n" % _tex("texture_backlight", tri)
	return c + "}\n"

static func _tex(n: String, tri: bool) -> String:
	return "triplanar_texture(%s, uv1_power_normal, uv1_triplanar_pos)" % n if tri else "texture(%s, base_uv)" % n

## a number that changes when the switches that matter do
static func switches(m: BaseMaterial3D) -> int:
	return m.transparency | m.cull_mode << 3 | m.blend_mode << 5 | m.shading_mode << 8 | int(m.emission_enabled) << 10 | int(m.normal_enabled) << 11 | int(m.uv1_triplanar) << 12 | int(m.roughness_texture_channel) << 13 | int(m.vertex_color_use_as_albedo) << 16 | int(m.rim_enabled) << 17 | int(m.ao_enabled) << 18 | int(m.clearcoat_enabled) << 19 | int(m.backlight_enabled) << 20
