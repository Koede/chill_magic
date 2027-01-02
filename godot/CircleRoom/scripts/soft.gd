class_name Soft
extends RefCounted
## One soft round texture and the billboard material that uses it: steam, foam and droplets.

static var _tex: GradientTexture2D

static func texture() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.55, Color(1, 1, 1, 0.5))
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.width = 64
		_tex.height = 64
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
	return _tex

static func material(col: Color, billboard := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	m.albedo_texture = texture()
	m.vertex_color_use_as_albedo = true
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.12
	return m

static func _shade(file: String, set_: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	for k in set_:
		m.set_shader_parameter(k, set_[k])
	return m

## smoke or steam, lit by whatever lamps and daylight reach it (`wispy` 0 smoke to 1 steam); the particle's own colour and fade
## still tint it. For a QuadMesh in either kind of emitter.
static func puff(col: Color, wispy := 0.5, soft_edge := 0.25, glow := 0.0) -> ShaderMaterial:
	return _shade("puff", {"tint": col, "wispy": wispy, "soft": soft_edge, "glow": glow})

## dust that shows where the light finds it
static func mote(col := Color(1.0, 0.95, 0.86), gain := 1.0, glow := 0.05) -> ShaderMaterial:
	return _shade("mote", {"tint": col, "gain": gain, "glow": glow})

static func leaf() -> ShaderMaterial:
	return _shade("leaf_fall", {})

static func drip() -> ShaderMaterial:
	return _shade("drip", {})

## a candle's flame for an upright card (see candle_flame.gdshader)
static func flame(tint := Vector3(1.0, 0.62, 0.22), strength := 3.5) -> ShaderMaterial:
	return _shade("candle_flame", {"tint": tint, "strength": strength})

## the glow of a modelled flame: blue at the wick, a dim heart, gold, orange at the tip. Lathed flames carry v up their height.
static var _ramp: GradientTexture2D
static func flame_ramp() -> GradientTexture2D:
	if _ramp == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.14, 0.34, 0.6, 0.85, 1.0])
		g.colors = PackedColorArray([Color(0.05, 0.12, 0.5), Color(0.28, 0.16, 0.12), Color(0.85, 0.5, 0.19), Color(0.9, 0.62, 0.3), Color(0.7, 0.3, 0.07), Color(0.4, 0.1, 0.01)])
		_ramp = GradientTexture2D.new()
		_ramp.gradient = g
		_ramp.width = 4
		_ramp.height = 64
		_ramp.fill_from = Vector2(0, 0)
		_ramp.fill_to = Vector2(0, 1)
	return _ramp
