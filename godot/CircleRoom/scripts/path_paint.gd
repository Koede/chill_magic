extends RefCounted
## How a material takes traced light (scripts/path_light.gd). Godot works out its own fill light and reflections inside
## each material; while the tracer runs, a copy of the material's own shader is used that leaves those out and adds what
## the rays found instead. The material itself is not touched: its colours, pictures and every script that changes them go
## on working, and restore() puts its own shader back.

const MODE := "ambient_light_disabled"
const NEEDS := """
global uniform sampler2D path_a : filter_nearest, repeat_disable;
global uniform sampler2D path_b : filter_nearest, repeat_disable;
global uniform sampler2D path_s : filter_nearest, repeat_disable;
global uniform vec4 path_k;
global uniform vec4 path_eye;
global uniform vec4 path_fill;
"""
const TAIL := """
	{
		vec3 pth_n = NORMAL, pth_m = NORMAL;
		MAPPED
		mat3 pth_w = mat3(INV_VIEW_MATRIX);
		vec3 pth_wn = pth_w * pth_n, pth_wm = pth_w * pth_m;
		float pth_on = path_k.x * step(distance(CAMERA_POSITION_WORLD, path_eye.xyz), path_eye.w);
		vec4 pth_a = texture(path_a, SCREEN_UV), pth_b = texture(path_b, SCREEN_UV), pth_s = texture(path_s, SCREEN_UV);
		const uint PTH_BAD = 0x7f800000u;      // what is not a number is no light: the glow would spread one such pixel over half the picture
		if (any(equal(floatBitsToUint(pth_a) & uvec4(PTH_BAD), uvec4(PTH_BAD))) || any(equal(floatBitsToUint(pth_b) & uvec4(PTH_BAD), uvec4(PTH_BAD)))) { pth_a = vec4(0.0); pth_b = vec4(0.0); }
		if (any(equal(floatBitsToUint(pth_s) & uvec4(PTH_BAD), uvec4(PTH_BAD)))) { pth_s = vec4(0.0); }
		float pth_g = pth_a.w - 0.5 * pth_b.y;
		vec3 pth_c = max(vec3(pth_g + 0.5 * pth_b.x - 0.0, pth_b.y + pth_g, pth_g - 0.5 * pth_b.x), vec3(0.0));
		vec3 pth_d = pth_a.xyz / max(pth_a.w, 1e-5);
		float pth_f = clamp(length(pth_d) * 3.0 - 2.0, 0.0, 1.0);
		vec3 pth_dn = normalize(pth_d + pth_wn * 1e-3);
		float pth_r = mix((1.0 + dot(pth_wm, pth_wn)) * 0.5, max(dot(pth_wm, pth_dn), 0.0) / max(dot(pth_wn, pth_dn), 0.15), pth_f);
		vec3 pth_dif = mix(path_fill.rgb, pth_c * clamp(pth_r, 0.0, 2.0) * path_k.y, pth_on);
		float pth_y = dot(pth_dif, vec3(0.25, 0.5, 0.25));
		pth_dif *= pth_y > path_k.w ? (1.0 + log(pth_y / path_k.w)) * path_k.w / pth_y : 1.0;
		vec3 pth_rd = pth_w * reflect(-VIEW, pth_m);
		vec3 pth_far = mix(path_fill.rgb, pth_c * mix(1.0, max(dot(pth_rd, pth_dn), 0.0) * 1.6, pth_f) * path_k.z, pth_on);
		vec3 pth_ref = mix(mix(path_fill.rgb, pth_s.rgb * path_k.z, pth_on), pth_far, smoothstep(0.5, 0.65, ROUGHNESS));
		vec3 pth_f0 = mix(vec3(0.16 * SPECULAR * SPECULAR), ALBEDO, METALLIC);
		vec4 pth_q = ROUGHNESS * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
		float pth_z = min(pth_q.x * pth_q.x, exp2(-9.28 * clamp(dot(pth_m, VIEW), 0.0, 1.0))) * pth_q.x + pth_q.y;
		vec2 pth_ab = vec2(-1.04, 1.04) * pth_z + pth_q.zw;
		vec3 pth_all = (pth_dif * ALBEDO * (1.0 - METALLIC) + pth_ref * max(pth_f0 * pth_ab.x + pth_ab.y * clamp(pth_f0.g * 50.0, 0.0, 1.0), vec3(0.0))) SHADE;
		if (!any(equal(floatBitsToUint(pth_all) & uvec3(PTH_BAD), uvec3(PTH_BAD)))) { EMISSION += min(pth_all, vec3(64.0)); }
	}
"""
const MAPPED := """{ vec3 pth_t = NORMAL_MAP * 2.0 - 1.0; pth_t.z = sqrt(max(0.0, 1.0 - dot(pth_t.xy, pth_t.xy)));
		pth_m = normalize(mix(NORMAL, TANGENT * pth_t.x + BINORMAL * pth_t.y + NORMAL * pth_t.z, NORMAL_MAP_DEPTH)); }"""

const Plain := preload("res://scripts/path_plain.gd")

static var _made := {}         # the shader's own text -> [the copy, the plain one]: the same few dozen come up again in every room
static var _taken := {}        # Material -> [which shader it had: RID or switches, whether it has a copy, the copy, its own]
static var fresh := 0          # copies made so far: the card needs a moment for each new one (path_scene.gd makes one a frame)
static var _not_ours := {}     # the shaders a ShaderMaterial brought itself
static var _new := []          # taken just now: put on once more a moment later, for the engine sets a new material's own shader at the end of the frame

static func _own(m: Material) -> Variant:
	if m is BaseMaterial3D:
		return Plain.switches(m)
	return m.shader.get_rid() if m is ShaderMaterial and m.shader != null else RID()

static func slipped(m: Material) -> bool:
	return m != null and (not _taken.has(m) or _taken[m][0] != _own(m))

## give a material its copy. false: it stays as it is (glass, glow, smoke, what shines by itself)
static func take(m: Material) -> bool:
	if m == null:
		return false
	var own = _own(m)
	if _taken.has(m) and _taken[m][0] == own:
		return _taken[m][1]
	var two := _copy(m) if _wants(m) else [RID(), RID()]
	_taken[m] = [own, two[0].is_valid(), two[0], two[1]]
	if two[0].is_valid():
		RenderingServer.material_set_shader(m.get_rid(), two[0])
		_new.append([m, 3])
	return two[0].is_valid()

static func settle() -> void:
	for i in range(_new.size() - 1, -1, -1):
		_new[i][1] -= 1
		if _new[i][1] <= 0:
			var m = _new[i][0]
			if _taken.has(m) and _taken[m][1]:
				RenderingServer.material_set_shader(m.get_rid(), _taken[m][2])
			_new.remove_at(i)

static func restore() -> void:
	for m in _taken:
		if _taken[m][1]:
			RenderingServer.material_set_shader(m.get_rid(), _taken[m][3])
	_taken.clear()
	_new.clear()

## the copies themselves, when the game closes
static func done() -> void:
	restore()
	for code in _made:
		for r in _made[code]:
			if r.is_valid() and not _not_ours.has(r):
				RenderingServer.free_rid(r)
	_made.clear()

static func _wants(m: Material) -> bool:
	if m is BaseMaterial3D:
		return m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and m.blend_mode == BaseMaterial3D.BLEND_MODE_MIX and m.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
	return m is ShaderMaterial and m.shader != null

static func _copy(m: Material) -> Array:
	var code: String = Plain.code(m) if m is BaseMaterial3D else RenderingServer.shader_get_code(m.shader.get_rid())
	if _made.has(code):
		return _made[code]
	var to := RID()
	var own := RID()
	var text := patched(code)
	if text != "":
		to = RenderingServer.shader_create()
		RenderingServer.shader_set_code(to, text)
		if m is ShaderMaterial:
			own = m.shader.get_rid()
			_not_ours[own] = true
			for u in m.shader.get_shader_uniform_list():
				if u.type == TYPE_OBJECT:
					var t = m.shader.get_default_texture_parameter(u.name)
					if t != null:
						RenderingServer.shader_set_default_texture_parameter(to, u.name, t.get_rid())
		else:
			own = RenderingServer.shader_create()
			RenderingServer.shader_set_code(own, code)
	_made[code] = [to, own]
	fresh += 1 if to.is_valid() else 0
	return _made[code]

## a shader's text with Godot's own fill light left out and the traced light put in; "" when it is not one that takes it
static func patched(code: String) -> String:
	if not code.contains("shader_type spatial") or code.contains("unshaded") or code.contains("blend_add") or code.contains(MODE) or code.contains("depth_draw_never"):
		return ""
	var modes := RegEx.create_from_string("render_mode\\s+[^;]*;").search(code)
	if modes != null:
		code = code.insert(modes.get_end() - 1, ", " + MODE)
		code = code.insert(modes.get_end() + MODE.length() + 2, NEEDS)
	else:
		var at := code.find(";", code.find("shader_type")) + 1
		code = code.insert(at, "\nrender_mode " + MODE + ";" + NEEDS)
	var f := RegEx.create_from_string("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{").search(code)
	var tail := TAIL.replace("MAPPED", MAPPED if code.contains("NORMAL_MAP") else "").replace("SHADE", "* mix(1.0, AO, 0.6)" if RegEx.create_from_string("\\bAO\\b").search(code) != null else "")
	if f == null:
		return code + "\nvoid fragment() {" + tail + "}\n"
	var deep := 1
	var i := f.get_end()
	while i < code.length() and deep > 0:
		var c := code.unicode_at(i)
		if c == 47 and code.unicode_at(i + 1) == 47:      # a comment may hold a bracket
			i = code.find("\n", i)
			if i < 0:
				return ""
		elif c == 123:
			deep += 1
		elif c == 125:
			deep -= 1
		i += 1
	return code.insert(i - 1, tail)

# ---------------------------------------------------------------- what a ray sees when it lands on one
## does it stop a ray at all
static func solid(m: Material) -> bool:
	if m == null:
		return true
	if m is BaseMaterial3D:
		if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
			return false      # a painted shadow on a floor, rain on a pane
		return m.blend_mode == BaseMaterial3D.BLEND_MODE_MIX and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and m.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA and not m.no_depth_test
	if m is ShaderMaterial and m.shader != null:
		var c: String = m.shader.code
		return not c.contains("blend_add") and not c.contains("blend_mix") and not c.contains("depth_draw_never") and not c.contains("ALPHA =") and not c.contains("blend_mul")
	return false

static func cut(m: Material) -> bool:
	return m is BaseMaterial3D and (m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH) and m.albedo_texture != null

static func describe(m: Material) -> Dictionary:
	var d := {"albedo": Color(0.5, 0.5, 0.5), "glow": Color(0, 0, 0), "cut": 0.0, "scale": Vector3.ONE, "offset": Vector3.ZERO, "around": false, "pic": null, "glow_pic": null}
	if m is BaseMaterial3D:
		d.albedo = m.albedo_color.srgb_to_linear()
		d.pic = m.albedo_texture
		d.scale = m.uv1_scale
		d.offset = m.uv1_offset
		d.around = m.uv1_triplanar
		if cut(m):
			d.cut = m.alpha_scissor_threshold if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.5
		if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			d.glow = d.albedo
			d.glow_pic = d.pic
			d.albedo = Color(0, 0, 0)
			d.pic = d.pic if cut(m) else null
		elif m.emission_enabled:
			d.glow = m.emission.srgb_to_linear() * m.emission_energy_multiplier
			d.glow_pic = m.emission_texture
			if m.emission_texture != null and m.emission_operator == BaseMaterial3D.EMISSION_OP_ADD and m.emission == Color(0, 0, 0):
				d.glow = Color(1, 1, 1) * m.emission_energy_multiplier
	elif m is ShaderMaterial and m.shader != null:
		var file: String = m.shader.resource_path.get_file()
		d.view = file
		if file == "style_surface.gdshader":
			var a := _colour(m, "tint", Color(0.8, 0.8, 0.8))
			d.albedo = a.lerp(_colour(m, "tint2", Color(0.5, 0.5, 0.5)), 0.2)
			d.glow = a * float(_value(m, "lift", 0.0))
		elif m.shader.code.contains("unshaded"):
			d.albedo = Color(0, 0, 0)
			d.glow = Color(0.1, 0.1, 0.12)
			d.bright = clampf(float(_value(m, "bright", 1.0)), 0.0, 2.0)
		else:
			for u in m.shader.get_shader_uniform_list():
				var v = m.get_shader_parameter(u.name)
				if u.type == TYPE_COLOR and v is Color and not d.has("found"):
					d.albedo = v.srgb_to_linear()
					d.found = true
				elif u.type == TYPE_OBJECT and v is Texture2D and d.pic == null and (u.name.contains("alb") or u.name.contains("col") or u.name.contains("base") or u.name.contains("main")):
					d.pic = v
					if not d.has("found"):
						d.albedo = Color(1, 1, 1)
	return d

static func _value(m: ShaderMaterial, k: String, or_else) -> Variant:
	var v = m.get_shader_parameter(k)
	return v if v != null else or_else

static func _colour(m: ShaderMaterial, k: String, or_else: Color) -> Color:
	var v = m.get_shader_parameter(k)
	if v is Color:
		return v.srgb_to_linear()
	if v is Vector3:
		return Color(v.x, v.y, v.z).srgb_to_linear()
	return or_else.srgb_to_linear()
