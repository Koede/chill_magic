extends RefCounted
## Luma, hearthe: the lamp or candle you are facing that is out catches, from a spark that leaves your hand. It lights
## what the castle has let go out (rhythm.gd: yours until the castle changes its mind). If everything in view already
## burns, nothing is wasted: a few warm sparks, and the nearest flame leans towards you.

const Fx := preload("res://scripts/spell_fx.gd")
const RANGE := 7.0
const CONE := 1.15            # radians either side of where you look (about 65 degrees)
const EASE := 0.9             # seconds for a lamp to come up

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
	var hand := Fx.hand(cam)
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

static func _spark(room: Node3D, a: Vector3, b: Vector3, lt: Light3D, target: float) -> void:
	var then := Callable()
	if lt != null:
		then = func():
			if is_instance_valid(lt):
				_catch(room, lt, target)
	Fx.bead(room, a, b, Color(1.0, 0.62, 0.24), then)

## the wick taking: the flame you drew stands over it a moment, a warm breath goes out across the room, and sparks climb
static func _bloom(room: Node3D, at: Vector3, catching: bool) -> void:
	var col := Color(1.0, 0.56, 0.2)
	var cam := room.get_viewport().get_camera_3d()
	if catching and cam != null:
		Fx.glyph(room, at + (cam.global_position - at).normalized() * 0.12, cam.global_position - at, col, "luma", 0.2, 0.25, 0.1, 0.5, 0.7)
		Fx.flash(room, at, col, 1.6, 5.0, 0.07, 0.8)
	var up := Fx.burst(room, at, Color(1.0, 0.5, 0.16), 34 if catching else 14, 1.5, 0.02, 0.55, 0.35)
	up.spread = 32.0
	for k in (3 if catching else 1):      # threads of flame that lick up and go out
		var a0 := randf() * TAU
		var high := randf_range(0.2, 0.34)
		Fx.Ribbon.run(room, func(s: float) -> Vector3:
			var w := a0 + s * 9.0
			return at + Vector3(cos(w) * 0.035 * (1.0 - s), high * s / 0.5, sin(w) * 0.035 * (1.0 - s)), 0.5, col, 0.018, 0.35)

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
	_bloom(room, lt.global_position, target > 0.0)
	var tw := room.create_tween()
	if target <= 0.0:      # already burning: brighten and settle
		var e0 := float(lt.get_meta("leaned", lt.light_energy))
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
