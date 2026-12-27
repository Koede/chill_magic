extends Node3D
## Small things that only said what they did (26 Dec 2026): now you see and hear it happen, at the thing itself. Tea
## pours and steams, a coin goes into the wishing stone, an apple drops to your hand, a cask answers a knock, the lute
## gives up a few notes, a lamp chain works its lamp, a shop bell rings and a light comes on inside.

const EFFECTS := {"pour a cup of tea": "tea", "pour yourself the tea": "tea", "make a wish": "wish", "pick an apple": "apple",
	"knock on a cask": "knock", "dip a hand": "splash", "smell the herbs": "herbs", "wake the lute": "lute",
	"greet the owl": "owl", "take a practice wand": "wand", "pull the lamp chain": "lamp", "ring the bell at": "bell"}

var room: Node3D
var keepers: Node3D      # Corvain's shopkeepers (shopkeepers.gd)
var off := {}      # lamp chain: thing -> {light: energy} it put out

func setup(r: Node3D) -> void:
	room = r
	if room.id == "corvain":
		keepers = load("res://scripts/shopkeepers.gd").new()
		add_child(keepers)
		keepers.setup(room)

func used(i: int, step: Dictionary) -> void:
	var label := str(step.label)
	var t: Dictionary = room.data.ix[i]
	if not t.has("pos") or room.player == null or not step.lights.is_empty() or not step.tracks.is_empty():      # (the export already does it)
		return
	var at := Vector3(t.pos[0], t.pos[1], t.pos[2])
	for key in EFFECTS:
		if label.begins_with(key):
			call("_" + EFFECTS[key], i, at)
			return

# ------------------------------------------------------------------ each one

func _tea(_i: int, at: Vector3) -> void:
	room.sfx("tea/tea_pour", 0, -8.0, 1.0)
	var amber := _mat(Color(0.62, 0.34, 0.1, 0.85), 0.5)
	for k in 26:      # the stream, drop after drop
		_fly(_bit(0.007, amber), at + Vector3(0, 0.26, 0), at + Vector3(0.01, 0.02, 0), 0.0, 0.3, k * 0.045)
	var steam := _mat(Color(0.95, 0.95, 0.95, 0.16))
	for k in 18:
		var from := at + Vector3(randf_range(-0.03, 0.03), 0.06, randf_range(-0.03, 0.03))
		_fly(_bit(0.022, steam), from, from + Vector3(randf_range(-0.08, 0.08), randf_range(0.3, 0.5), randf_range(-0.08, 0.08)), 0.0, 2.2, 0.7 + k * 0.16, 2.6)
	_after(1.5, func(): room.sfx("tea/cup_clink_1", 0, -14.0, 1.1))

func _wish(_i: int, at: Vector3) -> void:
	var cam: Vector3 = room.player.position
	_fly(_bit(0.022, _mat(Color("f2c14e"), 1.6), Vector3(1, 0.25, 1)), cam + Vector3(0, -0.3, 0), at, 0.55, 0.8, 0.0)
	_after(0.8, func():
		room.sfx("chime", 0, -12.0, 1.3)
		var light := _mat(Color(0.6, 0.85, 1.0, 0.55), 2.0)
		for k in 3:
			_ripple(at, light, 0.45 + k * 0.2, k * 0.25)
		for k in 16:
			var from := at + Vector3(randf_range(-0.2, 0.2), 0.02, randf_range(-0.2, 0.2))
			_fly(_bit(0.01, light), from, from + Vector3(0, randf_range(0.5, 1.2), 0), 0.0, 2.4, randf() * 0.8))

func _apple(_i: int, at: Vector3) -> void:
	room.sfx("foley/cloth_pillow_1", 0, -10.0, 1.5)
	var apple := _bit(0.045, _mat(Color("b3261e"), 0.0, 0.35), Vector3(1, 0.92, 1))
	var leaf := _bit(0.02, _mat(Color("4d7a2a")), Vector3(1.4, 0.2, 0.7))
	leaf.reparent(apple)
	leaf.position = Vector3(0.02, 0.045, 0)
	apple.position = at + Vector3(0, 0.45, 0)
	var t := apple.create_tween()
	t.tween_interval(0.15)
	t.tween_method(func(w: float):      # down off the bough and into your hand, wherever your hand has got to
		var cam: Camera3D = room.player
		var hand := cam.global_transform * Vector3(0.16, -0.17, -0.45)
		apple.global_position = (at + Vector3(0, 0.45, 0)).lerp(hand, w) + Vector3(0, sin(w * PI) * 0.18, 0), 0.0, 1.0, 0.75)
	t.tween_callback(func(): room.sfx("foley/footstep_fir_1", 0, -16.0, 1.9))
	t.tween_method(func(_w: float): apple.global_position = room.player.global_transform * Vector3(0.16, -0.17, -0.45), 0.0, 1.0, 2.2)
	for k in 2:      # and two bites
		t.tween_callback(func(): room.sfx("paper/page_riffle", 0, -14.0, 1.8))
		t.tween_property(apple, "scale", Vector3.ONE * (0.7 - k * 0.3), 0.08)
		t.tween_interval(0.7)
	t.tween_callback(apple.queue_free)

func _knock(_i: int, at: Vector3) -> void:
	var full := randf() < 0.5      # some are full and some are not: you can hear which
	for k in 2:
		_after(k * 0.32, func():
			room.sfx("foley/wardrobe_door", 0, -6.0, 0.55 if full else 1.05)
			var dust := _mat(Color(0.7, 0.62, 0.5, 0.5))
			for j in 10:
				var from := at + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.2), randf_range(-0.2, 0.2))
				_fly(_bit(0.006, dust), from, from + Vector3(randf_range(-0.1, 0.1), -0.5, randf_range(-0.1, 0.1)), 0.0, 1.2, 0.0))
	_after(1.0, func(): room.say("Full to the bung. It barely answers." if full else "Hollow. Somebody has been helping themselves.", 3.5))

func _splash(_i: int, at: Vector3) -> void:
	room.sfx("tea/tea_pour", 0, -16.0, 0.75)
	var water := _mat(Color(0.7, 0.85, 0.95, 0.7), 0.3)
	for k in 3:
		_ripple(at, water, 0.3 + k * 0.1, k * 0.3)
	for k in 22:
		var to := at + Vector3(randf_range(-0.35, 0.35), -0.05, randf_range(-0.35, 0.35))
		_fly(_bit(0.012, water), at, to, randf_range(0.15, 0.4), 0.7, randf() * 0.2)

func _herbs(_i: int, at: Vector3) -> void:
	room.sfx("paper/page_riffle", 0, -18.0, 0.7)
	var cam: Vector3 = room.player.position
	for k in 34:      # leaves and seed, carried up to your face
		var green := _mat([Color("7fae4c"), Color("a3c468"), Color("b79ad6")][k % 3], 0.35)
		var from := at + Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.1), randf_range(-0.4, 0.4))
		var to := cam.lerp(from, 0.25) + Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.2), randf_range(-0.25, 0.25))
		_fly(_bit(0.009, green, Vector3(1.6, 0.3, 0.8)), from, to, 0.25, randf_range(1.6, 3.0), randf() * 0.7)

func _lute(_i: int, at: Vector3) -> void:
	var gold := _mat(Color("ffd27a"), 1.8)
	var tune := [1.0, 1.26, 1.5, 1.89, 1.68, 1.26]      # it only knows the one
	for k in tune.size():
		_after(k * 0.36, func():
			room.sfx("chime", 0, -13.0, tune[k])
			var note := _bit(0.028, gold, Vector3(1.15, 0.85, 0.5))
			var stem := _bit(0.028, gold, Vector3(0.14, 2.2, 0.14))
			stem.reparent(note)
			stem.position = Vector3(0.03, 0.055, 0)
			var from := at + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
			_fly(note, from, from + Vector3(randf_range(-0.5, 0.5), 0.9, randf_range(-0.5, 0.5)), 0.0, 2.2, 0.0))

func _owl(_i: int, at: Vector3) -> void:
	room.sfx("../owl_hoot_distant", 0, -2.0, 1.15)
	var feather := _mat(Color("d8ccb4"))
	for k in 7:      # it ruffles, and pays you a feather or two
		var from := at + Vector3(randf_range(-0.15, 0.15), randf_range(0.0, 0.2), randf_range(-0.15, 0.15))
		_fly(_bit(0.022, feather, Vector3(0.35, 0.1, 1.6)), from, Vector3(from.x + randf_range(-0.6, 0.6), 0.05, from.z + randf_range(-0.6, 0.6)), 0.15, randf_range(2.5, 4.0), k * 0.12)

func _wand(_i: int, at: Vector3) -> void:
	room.sfx("chime", 0, -16.0, 2.0)
	var hues := [Color("8fd0ff"), Color("ffd27a"), Color("c9a0ff")]
	var hue: Color = hues[randi() % 3]      # a different temper every time
	var spark := _mat(hue, 2.5)
	for k in 40:
		var to := at + Vector3(randf_range(-0.8, 0.8), randf_range(-0.4, 0.9), randf_range(-0.8, 0.8))
		_fly(_bit(0.007, spark), at, to, 0.1, randf_range(0.6, 1.4), k * 0.012)
	_flash(at, hue, 1.4, 1.2)

func _lamp(i: int, at: Vector3) -> void:
	room.sfx("foley/drawer_open", 0, -18.0, 2.0)
	if off.has(i):
		for l in off[i]:
			create_tween().tween_property(l, "light_energy", off[i][l], 0.15)
		off.erase(i)
		return
	var near: Light3D = null
	for l in room.find_children("*", "OmniLight3D", true, false):
		if l.visible and l.light_energy > 0.01 and l.global_position.distance_to(at) < 1.8 and (near == null or l.global_position.distance_to(at) < near.global_position.distance_to(at)):
			near = l
	if near == null:
		_flash(at + Vector3(0, 0.3, 0), Color("ffca7a"), 0.8, 6.0)
		return
	off[i] = {near: near.light_energy}
	create_tween().tween_property(near, "light_energy", 0.0, 0.15)

func _bell(i: int, at: Vector3) -> void:
	var note := 1.3 + 0.11 * (i % 7)      # every shop its own bell
	for k in 2:
		_after(k * 0.22, func(): room.sfx("chime", 0, -9.0 - k * 5.0, note))
	if keepers != null and keepers.answer(str(room.data.ix[i].label)):
		return
	var me: Vector3 = room.player.position
	var glow := at.lerp(me, 0.15)
	_after(1.1, func():
		room.sfx("foley/footstep_fir_%d" % (randi() % 4 + 1), 0, -14.0, 0.8)
		_flash(glow, Color("ffb860"), 1.6, 6.0))

# ------------------------------------------------------------------ the small parts

func _mat(c: Color, glow := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func _bit(r: float, m: Material, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mi.mesh = mesh
	mi.material_override = m
	mi.scale = s
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("aim_hidden", true)
	mi.set_meta("sight_skip", true)
	add_child(mi)
	return mi

## from here to there in an arc, after a wait, and gone when it lands
func _fly(n: Node3D, from: Vector3, to: Vector3, arc: float, secs: float, wait: float, grow := 1.0) -> void:
	n.position = from
	n.visible = false
	var size := n.scale
	var t := n.create_tween()
	t.tween_interval(maxf(wait, 0.001))
	t.tween_callback(n.show)
	t.tween_method(func(w: float):
		n.position = from.lerp(to, w) + Vector3(0, sin(w * PI) * arc, 0)
		n.scale = size * lerpf(1.0, grow, w) * (1.0 if w < 0.8 else (1.0 - w) * 5.0), 0.0, 1.0, secs)
	t.tween_callback(n.queue_free)

func _ripple(at: Vector3, m: Material, wide: float, wait: float) -> void:
	var mi := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.94
	ring.outer_radius = 1.0
	mi.mesh = ring
	mi.material_override = m
	mi.position = at
	mi.scale = Vector3.ONE * 0.02
	mi.set_meta("aim_hidden", true)
	mi.set_meta("sight_skip", true)
	add_child(mi)
	var t := mi.create_tween()
	t.tween_interval(maxf(wait, 0.001))
	t.tween_property(mi, "scale", Vector3(wide, 0.02, wide), 0.9).set_ease(Tween.EASE_OUT)
	t.tween_callback(mi.queue_free)

func _flash(at: Vector3, c: Color, energy: float, secs: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 0.0
	l.omni_range = 3.5
	l.position = at
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "light_energy", energy, 0.3)
	t.tween_interval(secs * 0.5)
	t.tween_property(l, "light_energy", 0.0, secs * 0.5)
	t.tween_callback(l.queue_free)

func _after(secs: float, f: Callable) -> void:
	if secs <= 0.0:
		f.call()
		return
	var t := create_tween()      # dies with the room, so nothing fires into a room that has gone
	t.tween_interval(secs)
	t.tween_callback(f)
