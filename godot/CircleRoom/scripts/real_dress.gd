extends RefCounted
## Real material on whatever a room still shows as one flat colour (most of the generated models, and the small things the
## room scripts build). Once the room is whole, every plain surface is looked at, by its name and then by its colour, and
## wears the scan it is made of: timber, cut stone, iron and brass, plaster, cloth, leather. Its colour stays the colour
## it was given (real_surface.gd over()). Only the shared pictures of model/polish/tex are used, so it costs no memory
## a room does not already pay. Pass --flat to see the room without it.
##
## A material a script made is dressed where it stands, never swapped, so a script that goes on fading or lighting it still
## has hold of it. Left alone: glass, flames, anything see-through, glowing, unlit or with a picture of its own, leaves and
## petals, eyes and faces, and things under 4 cm.

const Real := preload("res://scripts/real_surface.gd")
const SMALL := 0.04

## what a name says a thing is made of ("" leaves it alone); the first that matches
const NAMES := [
	["", "glass|water|flame|fire|glow|eye|pupil|face|skin|hair|mouth|leaf|leaves|petal|bloom|flower|lily|herb|shrub|canopy|stem|stalk|thrift|lawn|grass|moss|apple|fruit|owl|cat|bee|bird|feather|wick|pf_|mw_|pool|sea|sky|star|moon|rain|smoke|steam"],
	["metal", "lamp|lantern|chain|iron|brass|hoop|hinge|hook|nail|bell$|bellrim|bellcrown|clapper|gnomon|dial|tick|hand|handle|knob|ring|tripod|finial|bracket|grate|stove|pipe|needle"],
	["cloth", "cushion|bed|quilt|blanket|pillow|sheet|rug|carpet|runner|banner|curtain|drape|towel|hammock|rope|cord|tassel|twine|sack|cloth|line$|net"],
	["straw", "straw|bale|thatch|wisp"],
	["wood", "wain|bench|shelf|desk|table|stool|chair|beam|rafter|post|plank|door|trunk|crate|barrel|winfr|mull|transom|hive|cc_|tleg|leg|frame|prop_|board|rack|chest|lectern|perch|counter|pigeonhole|oar|boat|stand"],
	["stone", "pil|pl_|column|capital|base|plinth|arch|rib|corbel|lav|winsl|sill|baluster|tile|threshold|well|planter|key|abacus|shaft|boss|step|wall|floor"],
	["plaster", "ceiling|cornice|skirt"],
]
static var _rules := []

static func room(root: Node) -> int:
	if OS.get_cmdline_user_args().has("--flat"):
		return 0
	var done := 0
	for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or n.has_meta("bare"):      # (meta "bare": a script's word that this one is meant flat)
			continue
		if n.skin != null or n.mesh is QuadMesh or n.mesh is PlaneMesh:
			continue
		if n.material_override != null:
			if _flat(n.material_override) and _big(n):
				done += int(_dress(n.material_override, n, _of(n, n.material_override)))
			continue
		for i in n.mesh.get_surface_count():
			var m := n.get_active_material(i)
			if m != null and _flat(m) and _big(n):
				done += int(_dress(m, n, _of(n, m)))
	return done

static func _flat(m: Material) -> bool:
	return m is StandardMaterial3D and m.get_script() == null and m.albedo_texture == null and not m.normal_enabled \
		and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED \
		and not m.emission_enabled and not m.vertex_color_use_as_albedo and not m.refraction_enabled and m.roughness > 0.12

static func _big(n: MeshInstance3D) -> bool:
	return (n.get_aabb().size * n.global_basis.get_scale()).length() > SMALL

static func _of(n: MeshInstance3D, m: StandardMaterial3D) -> String:
	if _rules.is_empty():
		for e in NAMES:
			var r := RegEx.new()
			r.compile(e[1])
			_rules.append([e[0], r])
	var said := str(n.name).to_lower()
	if not said.begins_with("@") and not said.begins_with("meshinstance"):
		for r in _rules:
			if r[1].search(said) != null:
				return _sane(r[0], m)
	return by_colour(m.albedo_color, m.metallic, m.roughness)

## a name can mislead (a brass tile, a green bench): metal is metal whatever it is called, and wood is never blue
static func _sane(kind: String, m: StandardMaterial3D) -> String:
	if kind == "":
		return ""
	if m.metallic > 0.3:
		return "metal"
	if kind == "wood" and m.albedo_color.s < 0.12:
		return "stone" if m.albedo_color.v < 0.75 else "plaster"
	return kind

## with no name to go by: what a thing of this colour most likely is
static func by_colour(c: Color, metal: float, rough: float) -> String:
	if metal > 0.3:
		return "metal"
	if c.s > 0.2 and c.h > 0.17 and c.h < 0.45:      # green: a plant, and its leaves keep their own look
		return ""
	if c.h > 0.02 and c.h < 0.14 and c.s > 0.28 and c.v < 0.72:
		return "wood"
	if c.s < 0.2 and c.v < 0.3:
		return "metal"
	if c.s < 0.25 and c.v < 0.78:
		return "stone"
	return "cloth" if rough > 0.94 else "plaster"

## kind -> [scan, metres a picture spans, how deep its relief reads]
const WEAR := {"wood": ["timber", 0.9, 1.0], "stone": ["stone", 1.4, 1.0], "metal": ["metal", 0.9, 0.8], "cloth": ["cloth", 0.3, 1.0],
	"plaster": ["plaster", 1.4, 1.0], "straw": ["cedar_rafter", 0.35, 1.2], "leather": ["book_leather", 0.35, 1.0]}

static func _dress(m: StandardMaterial3D, n: MeshInstance3D, kind: String) -> bool:
	if kind == "":
		return false
	var w: Array = WEAR[kind]
	var size := n.get_aabb().size * n.global_basis.get_scale()
	var key: String = w[0]
	if key == "timber" and size.y > maxf(size.x, size.z) * 1.2:      # the grain runs the way the piece is long
		key = "timber_turned"
	# (a material a script made may sit on meshes with no UVs too, so only a model's own goes by them)
	wear(m, key, float(w[1]), float(w[2]), n.global_basis.get_scale(), n.material_override == null and n.mesh.has_meta("uv_metres"))
	return true

## put a scan on a plain material, keeping the colour it comes out as
## `by_uv`: the mesh has UVs laid by the metre (uv_lay.gd); otherwise the scan is projected from three sides
static func wear(m: StandardMaterial3D, key: String, metres: float, relief := 1.0, scale := Vector3.ONE, by_uv := false) -> void:
	var s: Dictionary = Real.sets()[key]
	var like: String = s.get("like", key)
	m.albedo_color = Color(Real.over(m.albedo_color, key), m.albedo_color.a)
	m.albedo_texture = load(Real.TEX % [key, "albedo"])
	m.normal_enabled = true
	m.normal_texture = load(Real.TEX % [like, "normal"])
	m.normal_scale = relief
	m.roughness_texture = load(Real.TEX % [like, "rough"])
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = clampf(m.roughness / maxf(float(s.rough), 0.05), 0.05, 1.0)
	if s.orm:
		m.ao_enabled = true
		m.ao_texture = m.roughness_texture
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_light_affect = 0.25
	m.uv1_triplanar = not by_uv
	m.uv1_world_triplanar = false
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = (Vector3.ONE if by_uv else scale.abs()) / metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
