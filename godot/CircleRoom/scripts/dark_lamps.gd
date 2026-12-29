extends Node
## A lamp that gives no light throws no shadows either (29 Dec 2026). The engine draws the room again for every lamp whose
## shadows are on, six times over for a hanging one, whether it is lit or not: by day three unlit lamps were most of what a
## room of the castle cost to draw. This watches the lamps of the scene it is put in and puts their shadows out and back
## with their light. Nothing you can see changes. `--darklamps=0` leaves them be.

const Slot := preload("res://scripts/slot.gd")

var room: Node
var least := 0.004         # below this a lamp counts as out
var lamps := []
var wait := 1.0
var scans := 0

static func watch(r: Node, least_ := 0.004, shelves := []) -> void:
	if Slot.has(r, "--darklamps=0"):
		return
	var n: Node = load("res://scripts/dark_lamps.gd").new()
	n.name = "DarkLamps"
	n.room = r
	n.process_priority = 300      # after the hours have dimmed them (rhythm.gd, 200)
	n.least = least_
	r.add_child(n)
	if not shelves.is_empty():
		n.still_shelves(shelves)
	else:
		n.own_cups.call_deferred()      # (before fewer_draws.gd joins the pieces up)

## a lamp on a wall or a chain hides its own bowl from the floor: its flame is as big as the bowl is. Here the flame is a
## point, and the bowl threw a black disc a metre and a half across under each
func own_cups() -> void:
	var up: Array[Vector3] = []
	for l: OmniLight3D in room.find_children("*", "OmniLight3D", true, false):
		if l.shadow_enabled and l.global_position.y > 1.7:
			up.append(l.global_position)
	var done := 0
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.skin != null or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		if maxf(b.size.x, maxf(b.size.y, b.size.z)) > 0.42:
			continue
		var at := b.get_center()
		for l in up:
			if Vector2(at.x - l.x, at.z - l.z).length() < 0.16 and at.y < l.y and at.y > l.y - 0.5:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				done += 1
				break
	if done > 0:
		print("dark lamps: %d bowls let their own light by" % done)

## the shelves of a library, spine to spine: a thousand small pieces that shade nothing but each other
func still_shelves(under: Array, small := 0.1) -> void:
	var done := 0
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		var s := m.get_aabb().size * m.global_basis.get_scale()
		var most := maxf(s.x, maxf(s.y, s.z))
		if most < small or (most < 0.45 and str(m.get_parent().name) in under):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			done += 1
	print("dark lamps: %d small pieces throw no shadow" % done)

func _process(dt: float) -> void:
	wait -= dt
	if wait > 0.0:
		return
	wait = 0.2
	if scans in [0, 20, 60]:      # as the room stands, and twice more for what is added late
		lamps = room.find_children("*", "OmniLight3D", true, false) + room.find_children("*", "SpotLight3D", true, false)
	scans += 1
	for l in lamps:
		if not is_instance_valid(l):
			continue
		var out: bool = l.light_energy < least
		if out and l.shadow_enabled:
			l.shadow_enabled = false
			l.set_meta("dark", true)
		elif not out and l.has_meta("dark"):
			l.shadow_enabled = true
			l.remove_meta("dark")
