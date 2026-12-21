extends RefCounted
## Lift, small: a small thing in front of you (a cup, a book, a wand) rises a little way, turns, and is set down again
## where it was. Nothing is taken and nothing moves for good. Small means no longer than 45 cm in any way, off the floor.

const Fx := preload("res://scripts/spell_fx.gd")
const RANGE := 4.0
const CONE := 0.5             # radians either side of where you look (about 30 degrees)
const SIZE := 0.45
const RISE := 0.28
const HOLD := 2.2

static func candidates(room: Node3D) -> Array:
	var out := []
	for n in room.nodes:
		var m = room.nodes[n]
		if not m is MeshInstance3D or m.mesh == null or not m.is_visible_in_tree():
			continue
		var box: AABB = m.mesh.get_aabb()
		var sz: Vector3 = box.size * m.global_transform.basis.get_scale()
		if maxf(sz.x, maxf(sz.y, sz.z)) > SIZE or minf(sz.x, minf(sz.y, sz.z)) < 0.02:
			continue
		var c: Vector3 = m.global_transform * box.get_center()
		if c.y < 0.35 or c.y > 2.4:      # on the floor is not small, and the ceiling is not within reach
			continue
		out.append({"node": m, "at": c})
	return out

static func pick(room: Node3D, cam: Camera3D) -> Dictionary:
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	var best := {}
	var best_score := INF
	for c in candidates(room):
		var to: Vector3 = c.at - from
		var d := to.length()
		if d > RANGE or d < 0.2:
			continue
		var ang := fwd.angle_to(to / d)
		if ang > CONE:
			continue
		var score := ang * 3.0 + d * 0.2
		if score < best_score:
			best_score = score
			best = c
	return best

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var c := pick(room, cam)
	var hand := Fx.hand(cam)
	var col := Color(0.85, 0.78, 0.55)
	if c.is_empty():
		Fx.bead(room, hand, hand + (-cam.global_basis.z) * 1.2 + Vector3(0, 0.3, 0), col, Callable())
		return {"hit": null, "found": false}
	var m: MeshInstance3D = c.node
	Fx.bead(room, hand, c.at, col, func():
		if not is_instance_valid(m) or m.has_meta("lifted"):
			return
		m.set_meta("lifted", true)
		var home := m.position
		var turn := m.rotation
		var tw := room.create_tween()
		tw.tween_property(m, "position:y", home.y + RISE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "rotation:y", turn.y + 0.9, 0.7 + HOLD).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "position:y", home.y + RISE + 0.02, HOLD).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "position:y", home.y, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			if is_instance_valid(m):
				m.position = home
				m.rotation = turn
				m.remove_meta("lifted")))
	preload("res://scripts/journal.gd").add(room, str(room.data.id), "spell:lift", str(preload("res://scripts/spells.gd").defs().lift.journal), "magic")
	return {"hit": c.at, "found": true}
