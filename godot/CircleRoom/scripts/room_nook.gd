extends Node
## The room's hidden place, from web/bedroom/playable.html. On the gallery a green book tips and a case swings aside onto a
## small pocket room (a folded note, a tin, a music box, somewhere to sit); a fade carries you in and out. (The web room's
## second one, a panel in the bubble den that gave after three rounds, is gone here: the seashell is the way to the bath.)

const AT := Vector3(70.0, 0.0, 70.0)     # the pocket room is built far from the tower
const GY := 2.34
const GD := GY + 0.14
const RAD := 2.25
const DOOR_BEARING := 215.0
const LEVER_BEARING := 168.0
const NOOK_BOX := [79, 83, 79, 76]
const BOX_NOTES := [88, 91, 95, 93, 91, 88, 91, 86, 88, 91, 95, 98, 95, 91, 93, 88]      # the web's list, an octave up

var hands
var room
var me
var open := false
var swing := 0.0
var inside := false
var fading := false
var tin := false
var box_left := 0.0
var lever: Node3D
var door_case: Node3D
var box_lid: Node3D
var tin_lid: Node3D
var rest := {}
var glow: MeshInstance3D
var lamp: OmniLight3D
var music: AudioStreamPlayer

func setup(h) -> void:
	hands = h
	room = h.room
	me = h.me
	lever = room.nodes["n1712"]
	door_case = room.nodes["n1652"]
	box_lid = room.nodes["n2936"]
	tin_lid = room.nodes["n2942"]
	for n in [lever, door_case, box_lid, tin_lid]:
		rest[n] = n.transform
	# warm light spills round the case when it stands open
	glow = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.64, 2.0)
	glow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.8, 0.51))
	grad.set_color(1, Color(0.27, 0.16, 0.07))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.55)
	tex.fill_to = Vector2(0.5, 1.17)
	m.albedo_texture = tex
	glow.material_override = m
	glow.visible = false
	var frame: Node3D = door_case.get_parent()
	frame.add_child(glow)
	glow.position = Vector3(RAD - 0.16, GD + 1.0, 0)
	glow.rotation.y = -PI / 2.0
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.omni_range = 5.5
	lamp.omni_attenuation = 1.6
	lamp.position = AT + Vector3(0.05, 1.85, -0.05)
	lamp.visible = false
	room.add_child(lamp)
	_things()

func door_point() -> Vector3:
	var a := deg_to_rad(DOOR_BEARING)
	return hands.plan(1.9 * cos(a), GD + 1.1, 1.9 * sin(a))

func lever_point() -> Vector3:
	var a := deg_to_rad(LEVER_BEARING)
	return hands.plan((RAD - 0.2) * cos(a), GD + 0.73, (RAD - 0.2) * sin(a))

func _on_gallery() -> bool:
	return me.up and not inside

func _things() -> void:
	hands.add("green_book", hands.at(lever_point()), 1.2,
		func(): return ("push the green book back" if open else "tip the green book") if _on_gallery() else "",
		func():
			open = not open
			hands.sound("door_creak_open.ogg" if open else "drawer_open.ogg", -8.0)
			if open:
				hands.touched("elenwe", "touchedBooks"), {"wide": true, "pri": 0.2})
	hands.add("step_through", hands.at(door_point()), 1.9,
		func(): return "step through" if _on_gallery() and swing > 0.9 else "", step_through)
	hands.add("step_back", hands.at(AT + Vector3(0, 1.0, 1.0)), 1.6,
		func(): return "go back out to the gallery" if inside else "", step_back)
	hands.add("nook_note", hands.at(AT + Vector3(-0.02, 0.6, -0.7)), 1.4,
		func(): return "read the folded note" if inside else "", func(): hands.read("nookNote"))
	hands.add("nook_tin", hands.at(AT + Vector3(0.85, 0.5, -0.97)), 1.5,
		func(): return ("close the tin" if tin else "open the little tin") if inside else "",
		func():
			tin = not tin
			hands.sound("drawer_open.ogg", -8.0)
			if tin:
				hands.read("nookTin")
				hands.touched("juniper", "touchedTea"))
	hands.add("nook_box", hands.at(AT + Vector3(-0.2, 0.65, -0.67)), 1.3,
		func(): return "wind the music box" if inside and box_left <= 0.0 else "", wind)
	# its cushions and the reading chair
	var look: Callable = hands.at(AT + Vector3(-0.1, 0.6, -0.55))
	for s in [["nook_a", "sit down on the cushion", Vector3(-0.75, 0.08, 0.4), 0.58, look], ["nook_b", "sit down on the cushion", Vector3(-0.45, 0.08, 0.75), 0.58, look], ["nook_chair", "sit in the reading chair", Vector3(0.62, 0.5, -0.56), 0.62, hands.at(AT + Vector3(0.62, 0.95, 0.6))]]:
		var spot: Vector3 = AT + s[2]
		var up: float = s[3]
		var id: String = s[0]
		var words: String = s[1]
		var to: Callable = s[4]
		hands.add(id, hands.at(spot), 1.6,
			func(): return words if inside and hands.seat.is_empty() else "",
			func(): hands.sit({"id": id, "eye": hands.at(spot + Vector3(0, up, 0)), "look": to, "ok": func(): return inside, "out": Vector2(AT.x, AT.z + 0.3)}), {"pri": -0.05})

func wind() -> void:
	if box_left > 0.0:
		return
	box_left = 8.2
	hands.sound("drawer_open.ogg", -10.0)
	if music == null:
		music = AudioStreamPlayer.new()
		music.bus = &"Music"
		music.stream = hands.cozy.melody(BOX_NOTES, 0.42, 0.14)
		add_child(music)
	music.play()
	hands.noticed("room.musicBox")

# a short fade to black, the move, and back
func _through(move: Callable) -> void:
	if fading:
		return
	fading = true
	var tw := create_tween()
	tw.tween_property(hands.veil, "color:a", 1.0, 0.7)
	await tw.finished
	move.call()
	var back := create_tween()
	back.tween_property(hands.veil, "color:a", 0.0, 0.5)
	await back.finished
	fading = false

func step_through() -> void:
	_through(func():
		inside = true
		me.up = false
		me.pos = Vector2(AT.x, AT.z + 0.6)
		me.floor_y = 0.0
		me.yaw = 0.0
		me.pitch = 0.0
		hands.sound("cloth_blanket_1.ogg", -10.0))

func step_back() -> void:
	_through(func():
		hands.stand(true)
		inside = false
		me.up = true
		var a := deg_to_rad(DOOR_BEARING)
		var p: Vector3 = hands.plan(1.72 * cos(a), 0, 1.72 * sin(a))
		me.pos = Vector2(p.x, p.z)
		me.floor_y = GY
		var t := door_point()
		me.yaw = atan2(-(t.x - p.x), -(t.z - p.z))
		me.pitch = 0.0)

# the pocket room: a small walk between the shelves and the way out
func collide(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, AT.x - 1.0, AT.x + 1.0), clampf(p.y, AT.z - 0.55, AT.z + 0.85))

func _process(dt: float) -> void:
	if room == null:
		return
	swing = move_toward(swing, 1.0 if open else 0.0, maxf(absf((1.0 if open else 0.0) - swing) * dt * 1.6, dt * 0.01))
	var e := smoothstep(0.0, 1.0, swing)
	door_case.transform = Transform3D(Basis(Vector3.UP, -1.75 * e), rest[door_case].origin)
	lever.transform = Transform3D(Basis(Vector3.BACK, 0.5 * smoothstep(0.0, 1.0, minf(1.0, swing * 3.0))), rest[lever].origin)
	glow.visible = swing > 0.02
	if box_left > 0.0:
		box_left -= dt
	box_lid.transform = Transform3D(rest[box_lid].basis * Basis(Vector3.RIGHT, -1.2 if box_left > 0.0 else 0.0), rest[box_lid].origin)
	tin_lid.transform = Transform3D(rest[tin_lid].basis * Basis(Vector3.RIGHT, -1.3 if tin else 0.0), rest[tin_lid].origin)
	lamp.visible = inside
	if inside:
		lamp.light_energy = (2.6 + sin(room.clock * 7.1) * 0.12 + sin(room.clock * 13.7) * 0.07) / PI
