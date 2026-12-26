extends Node3D
## Seats that only said a line now sit you down (26 Dec 2026). The room exports give "sit on the bench" a sentence and no
## sitting; here such a step is made into a real one: your eye goes to the seat, faced back out at where you stood, and
## E or a step gets you up. Sit still a while and something comes to see you: a wren by day, a pale moth at night, a
## small green frog when it rains. It goes when you get up, or if you look about too sharply.

const WORDS := {"sit ": 1.12, "rest ": 1.05, "curl ": 0.92, "lie ": 0.6}
const RainyDay := preload("res://scripts/rainy_day.gd")
const WAIT := 7.0

var room: Node3D
var still := 0.0
var last := Vector2()
var guest: Node3D
var kind := ""
var spot := Vector3()      # where the guest settles
var from := Vector3()
var age := 0.0
var leaving := -1.0
var came := false          # once a sitting

func setup(r: Node3D) -> void:
	room = r

## the step to play for thing i: a sitting made from its words, or the step as it was
func seated_step(i: int, step: Dictionary) -> Dictionary:
	var t: Dictionary = room.data.ix[i]
	var label := str(t.label)
	var eye := 0.0
	for w in WORDS:
		if label.begins_with(w):
			eye = WORDS[w]
	if eye == 0.0 or (not step.has("made") and (step.mode == "sit" or step.has("cam"))) or step.events.any(func(e): return e.type == "go") or room.player == null:
		return step
	var p = room.player
	var seat := _seat_at(i)
	var me: Vector3 = p.position
	var back := Vector2(me.x - seat.x, me.z - seat.z)
	if back.length() < 0.25:
		back = Vector2(sin(p.yaw), cos(p.yaw))
	back = back.normalized()
	var at := Vector3(seat.x + back.x * 0.12, p.floor_y + eye, seat.z + back.y * 0.12)
	var yaw := atan2(-back.x, -back.y)
	var pitch := 0.42 if eye < 0.7 else -0.08
	var made := step      # written into the room's own step, so whatever holds it sees the seat (worked afresh each sitting)
	made.made = true
	made.mode = "sit"
	made.dur = 1.1
	made.level = p.level
	made.view = {"x": at.x, "y": at.y, "z": at.z}
	made.cam = [[0.0, at.x, at.y, at.z, yaw, pitch], [1.1, at.x, at.y, at.z, yaw, pitch]]
	made.labels = {str(i): "get up"}
	made.enabled = {}
	room.sfx("foley/cloth_sheets_2", 0, -14.0, randf_range(0.85, 1.0))
	return made

func _seat_at(i: int) -> Vector3:
	var t: Dictionary = room.data.ix[i]
	if t.has("pos"):
		return Vector3(t.pos[0], t.pos[1], t.pos[2])
	var sum := Vector3()
	var n := 0
	for m in room.player.meshes.get(i, []):
		sum += (m as MeshInstance3D).global_transform * (m as MeshInstance3D).mesh.get_aabb().get_center()
		n += 1
	return sum / n if n > 0 else room.player.position

# ------------------------------------------------------------------ who comes

func _process(dt: float) -> void:
	var p = room.player
	if p == null:
		return
	if guest != null:
		_live(dt)
	if p.seat.is_empty():
		still = 0.0
		came = false
		if guest != null and leaving < 0.0:
			_leave()
		return
	var look := Vector2(p.yaw, p.pitch)
	var turned := look.distance_to(last)
	last = look
	if turned > 0.05 and guest != null and leaving < 0.0:
		_leave()
	still = 0.0 if turned > 0.01 else still + dt
	if still > WAIT and guest == null and not came and p.ride.is_empty():
		_come(p)

func _come(p) -> void:
	came = true
	var ahead := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	var side := Vector3(ahead.z, 0, -ahead.x)
	spot = Vector3(p.position.x, p.floor_y, p.position.z) + ahead * 1.25 + side * randf_range(-0.35, 0.35)
	kind = "frog" if RainyDay.raining() else ("moth" if CastleTime.hour < 6.0 or CastleTime.hour >= 20.0 else "wren")
	from = spot + side * (1.8 if randf() < 0.5 else -1.8) + Vector3(0, 0.0 if kind == "frog" else 1.4, 0)
	guest = Node3D.new()
	add_child(guest)
	match kind:
		"wren":
			var brown := _mat(Color("7a5236"))
			_ball(guest, 0.055, brown, Vector3(0, 0.07, 0), Vector3(1.0, 0.95, 1.25))
			_ball(guest, 0.035, brown, Vector3(0, 0.125, 0.05))
			_ball(guest, 0.042, _mat(Color("d9c3a0")), Vector3(0, 0.055, 0.025))
			_ball(guest, 0.012, _mat(Color("e0a040")), Vector3(0, 0.122, 0.09), Vector3(0.7, 0.6, 1.8))
			_ball(guest, 0.02, brown, Vector3(0, 0.13, -0.085), Vector3(0.5, 2.2, 0.8))
			for x in [-0.018, 0.018]:
				_ball(guest, 0.007, _mat(Color("15100c")), Vector3(x * 1.4, 0.135, 0.075))
				_ball(guest, 0.006, brown, Vector3(x, 0.014, 0), Vector3(0.6, 3.0, 0.6))
		"frog":
			var green := _mat(Color("5f9a3c"), 0.35)
			_ball(guest, 0.055, green, Vector3(0, 0.045, 0), Vector3(1.1, 0.75, 1.3))
			_ball(guest, 0.038, _mat(Color("c9d88a"), 0.4), Vector3(0, 0.032, 0.03))
			for x in [-0.03, 0.03]:
				_ball(guest, 0.018, green, Vector3(x, 0.085, 0.045))
				_ball(guest, 0.008, _mat(Color("101208"), 0.1), Vector3(x, 0.09, 0.06))
				_ball(guest, 0.028, green, Vector3(x * 2.0, 0.018, -0.035), Vector3(0.8, 0.55, 1.5))
		"moth":
			var wing := _mat(Color("e8e2cc"), 0.8, 0.6)
			_ball(guest, 0.012, _mat(Color("b8ab8a")), Vector3.ZERO, Vector3(1, 1, 2.4))
			for x in [-1.0, 1.0]:
				var hinge := Node3D.new()
				hinge.name = "w%d" % int(x + 1)
				guest.add_child(hinge)
				_ball(hinge, 0.05, wing, Vector3(x * 0.048, 0, 0.014), Vector3(1.0, 0.04, 1.0))
				_ball(hinge, 0.032, wing, Vector3(x * 0.032, 0, -0.035), Vector3(1.0, 0.06, 1.0))
			var l := OmniLight3D.new()
			l.light_color = Color(0.85, 0.9, 1.0)
			l.light_energy = 0.25
			l.omni_range = 0.9
			guest.add_child(l)
	guest.position = from
	age = 0.0
	leaving = -1.0

func _leave() -> void:
	leaving = 0.0
	from = guest.position
	room.sfx("foley/cloth_sheets_2", 0, -26.0, 2.2)

func _live(dt: float) -> void:
	age += dt
	var cam: Vector3 = room.player.position
	if leaving >= 0.0:
		leaving += dt
		var away := from + (from - Vector3(cam.x, from.y, cam.z)).normalized() * leaving * 2.6
		away.y = from.y + (absf(sin(leaving * 9.0)) * 0.25 if kind == "frog" else leaving * leaving * 3.0)
		guest.position = away
		if leaving > 0.9:
			guest.queue_free()
			guest = null
		return
	var w := smoothstep(0.0, 1.0, age / 2.2)
	var at := from.lerp(spot, w)
	match kind:
		"wren":
			at.y += sin(w * PI) * 0.5
			if w >= 1.0:      # little hops, and the head cocked
				var h := fmod(age, 2.7)
				at.y = spot.y + (sin(h / 0.25 * PI) * 0.05 if h < 0.25 else 0.0)
				guest.rotation.z = 0.25 if fmod(age, 5.3) < 0.7 else 0.0
		"frog":
			at.y = spot.y + absf(sin(w * PI * 3.0)) * 0.12
			guest.scale = Vector3(1, 1.0 + (0.08 * sin(age * 7.0) if w >= 1.0 else 0.0), 1)
		"moth":
			at = from.lerp(spot + Vector3(0, 0.85, 0), w) + Vector3(sin(age * 2.3) * 0.18, sin(age * 3.7) * 0.07, cos(age * 1.9) * 0.18) 
			for h in [0, 2]:
				var n := guest.get_node_or_null("w%d" % h)
				if n != null:
					n.rotation.z = sin(age * 26.0) * 0.8 * (h - 1)
	guest.position = at
	var to := cam - at
	guest.rotation.y = atan2(to.x, to.z) if w >= 1.0 else atan2(spot.x - from.x, spot.z - from.z)
	if age - dt < 2.6 and age >= 2.6:
		match kind:
			"wren":
				room.say("A wren. It looks at you sideways, as if you were the small one.", 5.0)
				room.sfx("chime", 0, -22.0, 2.6)
			"frog":
				room.say("A frog, come in out of the rain, or possibly further into it.", 5.0)
				room.sfx("tea/cup_clink_2", 0, -18.0, 0.4)
			"moth":
				room.say("A pale moth comes to see what is sitting so quietly.", 5.0)

func _mat(c: Color, rough := 0.85, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func _ball(parent: Node3D, r: float, m: Material, at: Vector3, s := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.scale = s
	mi.set_meta("aim_hidden", true)
	mi.set_meta("sight_skip", true)
	parent.add_child(mi)
