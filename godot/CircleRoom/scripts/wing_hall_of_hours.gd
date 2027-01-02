extends Node
## Winding the great clock (26 Dec 2026): the arm-long key goes in and turns three times, the pendulum wakes into a wide
## swing, the great hands race round the dial, and the hall strikes. The clock is the export's (make_maze_rooms.py "grandclock").

const PIVOT := Vector3(12.0, 2.5, 1.73)      # where the pendulum hangs
const DIAL := Vector3(12.0, 5.2, 1.76)

var room: Node3D
var _busy := false

func setup(r: Node3D) -> void:
	room = r

func used(_i: int, step: Dictionary) -> void:
	if str(step.label) != "wind the great clock" or _busy:
		return
	_busy = true
	_key()
	var bob := []
	for n in room.find_children("gc_rod*", "MeshInstance3D", true, false) + room.find_children("gc_bob*", "MeshInstance3D", true, false):
		bob.append([n, n.global_transform])
	var hands := []
	for n in room.find_children("hand*", "MeshInstance3D", true, false):
		var c: Vector3 = (n.global_transform * n.get_aabb()).get_center()
		if c.distance_to(DIAL) < 1.2:
			hands.append([n, n.global_transform, 12.0 if n.get_aabb().size.length() > 1.0 else 1.0])
	var t := room.create_tween()
	t.tween_method(func(s: float):
		var swing := Basis(Vector3.BACK, sin(s * 3.1) * 0.22 * minf(s, 1.0) * clampf((9.0 - s) / 3.0, 0.0, 1.0))
		for e in bob:
			e[0].global_transform = Transform3D(swing, PIVOT - swing * PIVOT) * (e[1] as Transform3D)
		var w := ease(clampf((s - 1.6) / 5.0, 0.0, 1.0), -2.0)      # the hands go once the key has been turned
		for e in hands:
			var spin := Basis(Vector3.BACK, -TAU * w * float(e[2]))
			e[0].global_transform = Transform3D(spin, DIAL - spin * DIAL) * (e[1] as Transform3D), 0.0, 9.0, 9.0)
	t.tween_callback(func(): _busy = false)
	for k in 6:
		_after(2.0 + k * 0.55, func(): room.sfx("chime", 0, -10.0, 0.5 + 0.07 * (k % 3)))

## the key: as long as your arm, three turns in the case door, and away
func _key() -> void:
	var key := Node3D.new()
	key.position = Vector3(12.0, 1.45, 2.5)
	room.add_child(key)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d0a850")
	m.metallic = 0.8
	m.roughness = 0.35
	for part in [[Vector3(0.05, 0.05, 0.7), Vector3(0, 0, -0.3)], [Vector3(0.36, 0.06, 0.06), Vector3(0, 0.11, 0.06)],
			[Vector3(0.36, 0.06, 0.06), Vector3(0, -0.11, 0.06)], [Vector3(0.06, 0.28, 0.06), Vector3(-0.17, 0, 0.06)],
			[Vector3(0.06, 0.28, 0.06), Vector3(0.17, 0, 0.06)], [Vector3(0.05, 0.14, 0.1), Vector3(0, -0.07, -0.6)]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0]
		mi.mesh = b
		mi.material_override = m
		mi.position = part[1]
		mi.set_meta("aim_hidden", true)
		mi.set_meta("sight_skip", true)
		key.add_child(mi)
	var t := key.create_tween()
	t.tween_property(key, "position:z", 2.33, 0.4).set_trans(Tween.TRANS_SINE)
	for k in 3:
		t.tween_callback(func(): room.sfx("castle/clock_tick", 0, -2.0, 0.5))
		t.tween_property(key, "rotation:z", -TAU * (k + 1), 0.45).set_trans(Tween.TRANS_BACK)
	t.tween_interval(0.5)
	t.tween_property(key, "position:z", 3.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(key.queue_free)

func _after(secs: float, f: Callable) -> void:
	var t := room.create_tween()
	t.tween_interval(secs)
	t.tween_callback(f)
