extends Node
## Matches, candles and the stove, step by step as in the web room (strike(), the candles and the stove in
## web/bedroom/playable.html): strike a match, carry the flame to a wick or the laid stove, watch it catch. The room starts
## as the web room does: stove laid and cold, four candles lit and three waiting. A lit stove brings the kettle to the
## boil: it whistles once, steams, and now and then the steam takes the shape of a small wren.

# where each flame stands (recW() of each candle plus its height), whether it starts lit, and the part it needs open.
# The web's reach of 1.5 stops short of the second sill candle (by 3 cm) and the one behind the bed, so those two reach further.
const CANDLES := [
	{"id": "win", "pos": Vector3(3.396, 0.625, 3.519), "lit": true},
	{"id": "sill", "pos": Vector3(3.669, 0.575, 3.254), "lit": false, "reach": 1.65},
	{"id": "little", "pos": Vector3(-0.245, 1.197, -0.651), "lit": true},
	{"id": "bed", "pos": Vector3(-2.95, 1.415, 0.68), "lit": false, "reach": 2.6},
	{"id": "desk", "pos": Vector3(1.66, 0.885, -1.43), "lit": false, "needs": "desk"},
	{"id": "books", "pos": Vector3(-0.362, 0.895, 3.486), "lit": true},
	{"id": "closet", "pos": Vector3(4.81, 0.905, 0.7), "lit": true},
]
const MATCH_TIME := 9.0
var STOVE := Vector3(1.36, 0.4, 3.5)         # recW('fire', 0, .4, 2.3), the fire's own light
var KETTLE := Vector3(1.26, 0.98, 3.95)      # where the steam wren leaves the spout

var hands
var room
var candles := []          # {pos, level, target, glows: [], lamp: Array or null, needs}
var match_left := 0.0
var just_lit := ""         # the wick your match caught last, while the match still burns
var match_node: Node3D
var match_flame: Node3D
var match_light: OmniLight3D
var level := 0.0           # the stove: 0 cold, 1 burning
var target := 0.0
var flames: Array = []     # the meshes behind the stove window
var embers: Array = []     # [material, its full glow]
var hearth: BaseMaterial3D # the glow behind the little window in the stove door
var fire_lamp = null       # the room's lamp entry for the stove: [light, energy, phase]
var fire_energy := 0.0
var fire_sound: AudioStreamPlayer3D
var boil := 0.0
var sang := false
var kettle: Array = []     # steam.gd's kettle wisps
var wren: MeshInstance3D
var wren_next := 18.0
var wren_t := 99.0

func setup(h) -> void:
	hands = h
	room = h.room
	var quads := []
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is QuadMesh:
			quads.append(mi)
		elif mi.mesh != null:
			var over := mi.get_surface_override_material(0)
			if over is ShaderMaterial and over.shader.resource_path.ends_with("fire.gdshader"):
				flames.append(mi)
			elif (mi.global_transform * mi.get_aabb().get_center()).distance_to(STOVE) < 0.8:
				var m := mi.mesh.surface_get_material(0)
				if m is BaseMaterial3D and m.emission_enabled:
					var own: BaseMaterial3D = m.duplicate()
					mi.set_surface_override_material(0, own)
					embers.append([own, own.emission_energy_multiplier])
	var kept = Engine.get_meta("hearth") if Engine.has_meta("hearth") and not Slot.testing(self) else null
	for i in CANDLES.size():
		var spec: Dictionary = CANDLES[i]
		var lit: bool = spec.lit if kept == null else kept.candles[i]
		var c := {"id": spec.id, "pos": spec.pos, "needs": spec.get("needs", ""), "level": float(lit), "target": float(lit), "glows": [], "lamp": null}
		for q in quads:
			if q.global_position.distance_to(spec.pos) < 0.012:
				c.glows.append(q)
		for l in room.lamps:
			if l[0].global_position.distance_to(spec.pos + Vector3(0, 0.025, 0)) < 0.02:
				c.lamp = [l, l[1]]
				if spec.id == "little":
					_ease_off(c)
		candles.append(c)
		_candle(c)
		hands.add("candle_" + c.id, hands.at(c.pos), spec.get("reach", 1.5), _candle_words.bind(c), light_candle.bind(c))
	for l in room.lamps:
		if l[0].global_position.distance_to(STOVE) < 0.2:
			fire_lamp = l
			fire_energy = l[1]
	for p: AudioStreamPlayer3D in room.find_children("*", "AudioStreamPlayer3D", true, false):
		if p.stream != null and p.stream.resource_path.ends_with("fire_small.ogg"):
			if p.global_position.distance_to(STOVE) < 0.2:
				fire_sound = p
			else:
				p.stop()      # only the stove crackles; the lanterns do not
	for s in room.get_children():
		if s.get_script() != null and s.get_script().resource_path.ends_with("/steam.gd"):
			for p in s.get_children():
				if not p in s.tea:
					kettle.append(p)
	if kept != null:
		target = kept.stove
		level = target
		boil = target
		sang = target > 0.5
	var door: MeshInstance3D = room.nodes.get("n197")
	if door != null:
		hearth = door.mesh.surface_get_material(0).duplicate()
		door.set_surface_override_material(0, hearth)
	_match()
	_wren()
	_stove()
	hands.add("stove", hands.at(STOVE), 2.0, func(): return "" if target > 0.0 else _match_words("light the stove"), light_stove)

func _match_words(with_flame: String) -> String:
	return with_flame if match_left > 0.0 else "strike a match"

func _candle_words(c: Dictionary) -> String:
	if c.id == just_lit and match_left > 0.0 and c.level > 0.5:
		return "pass a finger by the flame"
	if c.target > 0.0 or (c.needs != "" and room.parts[c.needs].t < 0.9):
		return ""
	return _match_words("touch the flame to the wick")

func strike() -> void:
	match_left = MATCH_TIME
	hands.sound("match_strike.ogg", -4.0)

func light_candle(c: Dictionary) -> void:
	if c.target > 0.0:
		just_lit = ""
		hands.touched("elenwe", "pokedCandle")
		return
	if match_left <= 0.0:
		strike()
		return
	c.target = 1.0
	c.level = 0.08
	just_lit = c.id
	_keep()
	hands.noticed("candle")
	await get_tree().create_timer(0.5).timeout
	hands.sound("wick_catch.ogg", -4.0, c.pos)

func light_stove() -> void:
	if match_left <= 0.0:
		strike()
		return
	target = 1.0
	_keep()
	hands.sound("fire_ignite_whoosh.ogg", -2.0, STOVE)
	hands.noticed("stove")

func _keep() -> void:
	if not Slot.testing(self):
		Engine.set_meta("hearth", {"candles": candles.map(func(c): return c.target > 0.0), "stove": target})

# the little window's candle stands deep in its recess, a hand from the plaster: at its full strength, from there, the
# reveal beside it burned out to white (FWI-128). Its light is gentler and stands a little forward of the flame.
func _ease_off(c: Dictionary) -> void:
	var light: Node3D = c.lamp[0][0]
	var middle: Vector3 = room.v3(room.data.centre)
	var inward := Vector3(middle.x - light.global_position.x, 0, middle.z - light.global_position.z).normalized()
	light.global_position += inward * 0.07 + Vector3(0, 0.03, 0)
	c.lamp[1] *= 0.45
	c.lamp[0][1] = c.lamp[1]

func _candle(c: Dictionary) -> void:
	for q in c.glows:
		q.visible = c.level > 0.01
		# the flame grows from a bead; its halo with it
		if not q.has_meta("size"):
			q.set_meta("size", q.scale)
		var size: Vector3 = q.get_meta("size")
		q.scale = size * (0.4 + 0.6 * c.level)
	if c.lamp != null:
		c.lamp[0][1] = c.lamp[1] * c.level

func _stove() -> void:
	for f in flames:
		f.visible = level > 0.02
	for e in embers:
		e[0].emission_energy_multiplier = e[1] * (0.12 + 0.88 * level)
	if hearth != null:
		hearth.albedo_color = Color(0.05 + 0.5 * level, 0.03 + 0.14 * level, 0.02).linear_to_srgb()
	if fire_lamp != null:
		fire_lamp[1] = fire_energy * (0.03 + 0.97 * level)
	if fire_sound != null:
		fire_sound.volume_db = -9.0 + linear_to_db(maxf(level, 0.0001))
		fire_sound.stream_paused = level < 0.02

# the match you hold: a stick and its flame, low on the right
func _match() -> void:
	match_node = Node3D.new()
	match_node.position = Vector3(0.2, -0.16, -0.42)
	match_node.visible = false
	hands.me.add_child(match_node)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.0018
	stick.bottom_radius = 0.0018
	stick.height = 0.07
	var wood := StandardMaterial3D.new()
	wood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wood.albedo_color = Color(0.54, 0.42, 0.27)
	var s := MeshInstance3D.new()
	s.mesh = stick
	s.material_override = wood
	s.rotation.z = -0.5
	s.position = Vector3(0.02, -0.05, 0)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match_node.add_child(s)
	var f := MeshInstance3D.new()
	f.mesh = QuadMesh.new()
	f.material_override = room._glow_material([1.0, 0.55, 0.18], 4.0, 1.2)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match_flame = Node3D.new()
	match_flame.position = Vector3(0.04, 0.0, 0)
	match_flame.add_child(f)
	match_node.add_child(match_flame)
	match_light = OmniLight3D.new()
	match_light.light_color = Color(1.0, 0.64, 0.31)
	match_light.omni_range = 4.0
	match_light.omni_attenuation = 2.0
	match_light.position = Vector3(0.2, -0.1, -0.3)
	match_light.visible = false
	hands.me.add_child(match_light)

# the steam wren: a small bird drawn in white, as the web room paints it
func _wren() -> void:
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	for y in 96:
		for x in 96:
			var p := Vector2(x, y)
			var body := (p - Vector2(46, 54)).rotated(0.25) / Vector2(20, 14)
			var inside := body.length() < 1.0 or p.distance_to(Vector2(66, 42)) < 9.5
			inside = inside or Geometry2D.point_is_inside_triangle(p, Vector2(74, 40), Vector2(85, 43), Vector2(74, 46))
			inside = inside or Geometry2D.is_point_in_polygon(p, PackedVector2Array([Vector2(31, 51), Vector2(17, 22), Vector2(27, 21), Vector2(40, 46)]))
			inside = inside or (y >= 66 and y < 76 and (x == 43 or x == 44 or x == 51 or x == 52))
			if inside:
				img.set_pixel(x, y, Color(1, 1, 1, 0.75))
	img.resize(48, 48, Image.INTERPOLATE_BILINEAR)
	img.resize(96, 96, Image.INTERPOLATE_CUBIC)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = ImageTexture.create_from_image(img)
	wren = MeshInstance3D.new()
	wren.mesh = QuadMesh.new()
	wren.material_override = m
	wren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wren.visible = false
	room.add_child(wren)

func _process(dt: float) -> void:
	if room == null:
		return
	var t: float = room.clock
	var rate := 0.32 if target > level else 1.0
	level = lerpf(level, target, 1.0 - exp(-rate * dt))
	_stove()
	for c in candles:
		if absf(c.level - c.target) > 0.001:
			c.level = lerpf(c.level, c.target, 1.0 - exp(-0.9 * dt))
			_candle(c)
		elif c.level != c.target:
			c.level = c.target
			_candle(c)
	if match_left > 0.0:
		match_left -= dt * (0.1 if Settings.cozy() else 1.0)      # cozy mode: a match lasts about a minute and a half
		var k := clampf(match_left / 0.6, 0.0, 1.0) * (0.9 + 0.1 * sin(t * 30.0))
		match_flame.scale = Vector3(0.022, 0.05, 1.0) * maxf(k, 0.001)
		match_light.light_energy = 1.6 / PI * k
	match_node.visible = match_left > 0.0
	match_light.visible = match_left > 0.0
	# the kettle takes a little while to come to the boil
	boil = lerpf(boil, 1.0 if level > 0.5 else 0.0, 1.0 - exp(-(0.08 if level > 0.5 else 0.25) * dt))
	if level < 0.2:
		sang = false
	if boil > 0.92 and not sang:
		sang = true
		hands.sound("kettle_boil_whistle.ogg", -18.0, KETTLE)
	for p in kettle:
		p.emitting = boil > 0.02
		p.amount_ratio = clampf(boil, 0.05, 1.0)
	if boil > 0.9:
		wren_next -= dt
		if wren_next < 0.0:
			wren_next = randf_range(50.0, 95.0)
			wren_t = 0.0
	wren_t += dt
	var u := wren_t / 4.6
	wren.visible = u < 1.0
	if u < 1.0:
		wren.position = KETTLE + Vector3(0.03 * sin(u * 4.0), 0.34 * u, 0.0)
		wren.scale = Vector3.ONE * (0.1 + 0.08 * u)
		var m: StandardMaterial3D = wren.material_override
		var lum := clampf(0.16 + 0.5 * level + 0.35, 0.0, 1.0)
		m.albedo_color = Color(lum, lum * 0.96, lum * 0.9, 0.5 * boil * pow(maxf(0.0, sin(PI * u)), 0.6))
