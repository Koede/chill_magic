extends RefCounted
## Luma, hearthe: the lamp or candle you are facing that is out catches, from a spark that leaves your hand. It lights
## what the castle has let go out (rhythm.gd: yours until the castle changes its mind). If everything in view already
## burns, nothing is wasted: a few warm sparks, and the nearest flame leans towards you.

const RANGE := 7.0
const CONE := 1.15            # radians either side of where you look (about 65 degrees)
const EASE := 0.9             # seconds for a lamp to come up
const FLIGHT := 0.45          # seconds for the spark to cross

## the lights of this room, as {name, light, target, out}: `target` is the energy data gives it, in data units
static func candidates(room: Node3D) -> Array:
	var out := []
	for l in room.data.lights:
		if l.type in ["hemisphere", "ambient", "directional"] or not room.lights.has(l.n):
			continue
		var lt: Light3D = room.lights[l.n]
		if not is_instance_valid(lt):
			continue
		var dark: bool = (not lt.visible) or lt.light_energy < 0.02
		out.append({"n": l.n, "light": lt, "target": float(l.get("intensity", 1.0)), "out": dark})
	return out

## the best light to answer to: nearest to the middle of your view, out ones first
static func pick(room: Node3D, cam: Camera3D) -> Dictionary:
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	var best := {}
	var best_score := INF
	for c in candidates(room):
		var to: Vector3 = (c.light as Light3D).global_position - from
		var d := to.length()
		if d > RANGE or d < 0.05:
			continue
		var ang := fwd.angle_to(to / d)
		if ang > CONE:
			continue
		var score := ang * 3.0 + d * 0.15 + (0.0 if c.out else 10.0)
		if score < best_score:
			best_score = score
			best = c
	return best

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var c := pick(room, cam)
	var hand := cam.global_position + (-cam.global_basis.z) * 0.5 + cam.global_basis.x * 0.18 - cam.global_basis.y * 0.2
	if c.is_empty():
		_spark(room, hand, hand + (-cam.global_basis.z) * 1.4 + Vector3(0, 0.25, 0), null, 0.0)
		return {"hit": null, "found": false}
	var lt: Light3D = c.light
	var at := lt.global_position
	if not c.out:      # already burning: a spark goes to it and it brightens for a breath, nothing more
		_spark(room, hand, at, lt, 0.0)
		return {"hit": at, "found": false}
	_spark(room, hand, at, lt, c.target)
	var first: bool = room.get_meta("luma_note", true)
	room.set_meta("luma_note", false)
	var Journal = preload("res://scripts/journal.gd")
	Journal.add(room, str(room.data.id), "spell:luma", str(preload("res://scripts/spells.gd").defs().luma.journal), "magic")
	return {"hit": at, "found": true, "first": first}

## a bead of light from `a` to `b` along a lifted curve; where it lands the lamp (if there is one) comes up
static func _spark(room: Node3D, a: Vector3, b: Vector3, lt: Light3D, target: float) -> void:
	var bead := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.018
	m.height = 0.036
	m.radial_segments = 10
	m.rings = 5
	bead.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.86, 0.55)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.3)
	mat.emission_energy_multiplier = 4.0
	bead.material_override = mat
	bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(bead)
	bead.global_position = a
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.4)
	glow.light_energy = 0.5
	glow.omni_range = 1.2
	glow.shadow_enabled = false
	bead.add_child(glow)
	var lift := Vector3(0, 0.18 + a.distance_to(b) * 0.08, 0)
	var tw := room.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(bead):
			return
		var p := a.lerp(b, t) + lift * sin(t * PI)
		bead.global_position = p
		bead.scale = Vector3.ONE * (1.0 + 0.5 * sin(t * PI)), 0.0, 1.0, FLIGHT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if is_instance_valid(bead):
			bead.queue_free()
		if lt != null and is_instance_valid(lt):
			_catch(room, lt, target))

## the light comes up (or, if it was already lit, swells and settles). `n` is its name in the room
static func _catch(room: Node3D, lt: Light3D, target: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://audio/wings/candle/wick_catch.ogg")
	p.volume_db = -14.0
	p.unit_size = 2.0
	p.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	lt.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	var tw := room.create_tween()
	if target <= 0.0:      # already burning: brighten and settle
		var e0 := lt.light_energy
		tw.tween_property(lt, "light_energy", e0 * 1.5, 0.25)
		tw.tween_property(lt, "light_energy", e0, 0.6)
		return
	var full := float(lt.get_meta("energy", 0.0))      # what the room gave this lamp, so it burns like the others
	if full <= 0.0:
		full = target
	tw.tween_method(func(t: float):
		if is_instance_valid(lt):
			lt.visible = true
			lt.light_energy = maxf(0.02, full * t)
			lt.set_meta("hand", Engine.get_process_frames()), 0.0, 1.0, EASE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)      # lit by you: rhythm.gd lets it be
