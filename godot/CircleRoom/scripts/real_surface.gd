extends StandardMaterial3D
## A scanned surface that takes a colour: the styles' walls, floors and joinery, and whatever a model left flat. It is a
## plain StandardMaterial3D (so reflections, bounce light and path tracing all know it) over a picture set in
## model/polish/tex, laid by the metre, its brightness evened out first (data/surfaces.json) so that a tint lands on the
## colour it names. It answers set_shader_parameter() by the names style_surface.gdshader used, so a style's kit can
## still ask for its own tint, scale or stain.

const TEX := "res://model/polish/tex/%s/%s.jpg"

## style_surface.gdshader's solid grains -> the scan (turned a quarter for `flip`). The grains that are magic (runes,
## gold seams, stars, veins, glass, vines, pearl scales) stay drawn.
const GRAIN := {"stone": "granite", "flags": "flagstone_floor", "rock": "cave_rock", "ashlar": "ashlar", "plaster": "plaster", "boards": "boards",
	"planks": "boards", "tile": "terracotta", "grate": "grate", "quilt": "quilt", "limestone": "limestone", "sandstone": "limestone",
	"panel": "panelling", "carpet": "cloth", "moss": "moss", "pebble": "pebbles", "beams": "beams", "coffer": "coffer", "timber": "timber",
	"checker": "checker", "brick": "brick"}
## the grains that stay drawn (style_surface.gdshader) -> the scan that lies under the drawing, and how much of it shows
const UNDER := {"leaf": ["moss", 0.5], "patch": ["stone", 0.7], "raw": ["granite", 0.9], "carved": ["timber_turned", 1.0], "starmap": ["stone", 0.7],
	"stars": ["plaster", 0.9], "dome": ["plaster", 0.9], "polished": ["stone", 0.5], "scales": ["stone", 0.6], "needles": ["moss", 1.0]}
const TURNED := {"boards": "boards_turned", "timber": "timber_turned"}
## how deep the scan's relief reads, where 1 is not right
const RELIEF := {"plaster": 1.3, "timber": 1.2, "ashlar": 0.9, "quilt": 0.9, "cloth": 1.0}

static var _sets := {}
static var _second := {}      # the second colour's small pictures

@export_storage var key := "plaster"
@export_storage var tint := Color(0.8, 0.8, 0.8)
@export_storage var tint2 := Color(0.5, 0.5, 0.5)
@export_storage var size := 1.0
@export_storage var rough := 0.85
@export_storage var moss := 0.0
@export_storage var stain := 0.0
@export_storage var wet := 0.0
@export_storage var bump := 1.0
@export_storage var lift := 0.0
var by_uv := false                     # this one goes by the mesh's own metre UVs
var _twin: StandardMaterial3D          # the same surface for meshes that have them

static func sets() -> Dictionary:
	if _sets.is_empty():
		_sets = JSON.parse_string(FileAccess.get_file_as_string("res://data/surfaces.json"))
	return _sets

## the scan for a style's part, or "" where the surface is magic and stays drawn
static func scan_for(grain: String, tint_: Color, metal: float, rough_: float) -> String:
	if GRAIN.has(grain):
		return GRAIN[grain]
	if grain != "none":
		return ""
	if metal > 0.25:
		return "metal"
	if tint_.h > 0.02 and tint_.h < 0.13 and tint_.s > 0.4 and tint_.v < 0.6:
		return "timber"
	return "stone" if rough_ >= 0.8 and tint_.s < 0.35 else "plaster"

## the photographed surface under a drawn one
static func under(m: ShaderMaterial, grain: String) -> void:
	if not UNDER.has(grain):
		return
	var k: String = UNDER[grain][0]
	var s: Dictionary = sets()[k]
	var like: String = s.get("like", k)
	m.set_shader_parameter("scan_a", load(TEX % [k, "albedo"]))
	m.set_shader_parameter("scan_n", load(TEX % [like, "normal"]))
	m.set_shader_parameter("scan_r", load(TEX % [like, "rough"]))
	m.set_shader_parameter("scan_k", float(UNDER[grain][1]))
	m.set_shader_parameter("scan_is", Vector3(float(s.metres), 0.2126 * float(s.mean[0]) + 0.7152 * float(s.mean[1]) + 0.0722 * float(s.mean[2]), float(s.rough)))

static func make(key_: String, tint_: Color, rough_ := 0.85, metal := 0.0, more := {}) -> StandardMaterial3D:
	var m: StandardMaterial3D = load("res://scripts/real_surface.gd").new()
	m.key = key_
	m.tint = tint_
	m.tint2 = tint_ * 0.6
	m.rough = rough_
	m.metallic = metal
	for k in more:
		m.take(k, more[k])
	m.lay()
	return m

func set_shader_parameter(k: String, v) -> void:
	take(k, v)
	lay()
	if _twin != null:
		_twin.set_shader_parameter(k, v)

## this surface for a mesh: by its UVs where they are laid by the metre (uv_lay.gd marks it), projected where not. The two
## look the same and change together; UVs are cheaper to draw and are what path tracing reads.
func on(mesh: Mesh) -> StandardMaterial3D:
	if mesh == null or not mesh.has_meta("uv_metres"):
		return self
	if _twin == null:
		_twin = make(key, tint, rough, metallic, {"tint2": tint2, "scale": size, "moss": moss, "stain": stain, "wet": wet, "bump": bump, "lift": lift})
		_twin.by_uv = true
		_twin.lay()
	return _twin

func get_shader_parameter(k: String):
	match k:
		"scale": return size
		"metal": return metallic
		"tint", "tint2", "rough", "moss", "stain", "wet", "bump", "lift": return get(k)
	return null

func take(k: String, v) -> void:
	match k:
		"tint", "tint2":
			set(k, v if v is Color else Color(v.x, v.y, v.z))
		"rough", "moss", "stain", "wet", "bump", "lift":
			set(k, float(v))
		"scale":
			size = float(v)
		"metal":
			metallic = float(v)
		"flip":
			if float(v) > 0.5 and TURNED.has(key):
				key = TURNED[key]
	# (accent, glow, near_at, pulse, centre: a real surface has no drawing to light)

## the colour that, over this scan, comes out as c
static func over(c: Color, key_: String) -> Color:
	var mean: Array = sets()[key_].mean
	var l := c.srgb_to_linear()
	return Color(l.r / float(mean[0]), l.g / float(mean[1]), l.b / float(mean[2])).linear_to_srgb()

func lay() -> void:
	var s: Dictionary = sets()[key]
	var like: String = s.get("like", key)
	if albedo_texture == null or albedo_texture.resource_path != TEX % [key, "albedo"]:
		albedo_texture = load(TEX % [key, "albedo"])
		normal_enabled = true
		normal_texture = load(TEX % [like, "normal"])
		roughness_texture = load(TEX % [like, "rough"])
		roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		ao_enabled = bool(s.orm)
		ao_texture = roughness_texture if ao_enabled else null
		ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		ao_light_affect = 0.25
		uv1_world_triplanar = true
		uv1_triplanar_sharpness = 12.0
		texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		resource_name = "real_" + key
	uv1_triplanar = not by_uv
	albedo_color = over(tint, key)
	# the scan's own gloss, pulled most of the way to how rough the style says the surface is
	var r := lerpf(1.0, rough / maxf(float(s.rough), 0.05), 0.75)
	roughness = clampf(r * (1.0 - 0.45 * wet), 0.05, 1.0)
	metallic_specular = lerpf(0.5, 0.65, wet)
	normal_scale = float(RELIEF.get(key, 1.0)) * bump
	uv1_scale = Vector3.ONE / (float(s.metres) * size)
	emission_enabled = lift > 0.0
	if emission_enabled:
		emission = tint
		emission_energy_multiplier = lift
	_age(like)

## the second colour: beams in their plaster, moss in the damp places, tea stains
func _age(like: String) -> void:
	var mask := "beams" if key == "beams" else "age"
	var strength := 1.0 if key == "beams" else maxf(moss, stain * 0.5)
	detail_enabled = strength > 0.02
	if not detail_enabled:
		return
	detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	detail_mask = load(TEX % [mask, "mask"])
	detail_normal = load(TEX % [like, "normal"])      # the relief goes on under the stain
	detail_albedo = _picture(key if key == "beams" else ("moss" if moss >= stain * 0.5 else "plaster"), tint2, strength)

static func _picture(of: String, c: Color, strength: float) -> Texture2D:
	var k := "%s|%s|%.2f" % [of, "" if of == "moss" else c.to_html(false), strength]
	if _second.has(k):
		return _second[k]
	var img: Image = load(TEX % [of, "albedo"]).get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGBA8)
	var by: Color = (Color.WHITE if of == "moss" else over(c, of)).srgb_to_linear()
	for y in 128:
		for x in 128:
			var p := img.get_pixel(x, y).srgb_to_linear()
			var q := Color(p.r * by.r, p.g * by.g, p.b * by.b).linear_to_srgb().clamp()
			img.set_pixel(x, y, Color(q.r, q.g, q.b, strength))
	img.generate_mipmaps()
	_second[k] = ImageTexture.create_from_image(img)
	return _second[k]
