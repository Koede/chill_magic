extends "res://scripts/court_kit.gd"
## For the four passages given a character of their own (26 Dec 2026): things to use that the room's own code answers.

var spots := {}      # thing number -> what it does

## a new thing to look at and use, at `at`, which this room's code answers itself (wing.gd asks owns and take)
func add_thing(label: String, at: Vector3, act: Callable, reach := 2.6) -> int:
	var i: int = room.data.ix.size()
	room.data.ix.append({"label": label, "enabled": true, "kind": "point", "range": reach, "loop": 0, "cone": 0.35, "wide": false, "level": 0, "pos": [at.x, at.y, at.z],
		"steps": [{"dur": 0.1, "tracks": [], "lights": [], "events": [], "labels": {}, "enabled": {}, "mode": "walk", "level": 0, "label": label}]})
	room.labels.append(label)
	room.enabled.append(true)
	room.cursor.append(0)
	if spots.is_empty() and Slot.has(self, "--thingstest"):
		_selftest.call_deferred()
	spots[i] = act
	return i

func owns(i: int) -> bool:
	return spots.has(i)

func take(i: int) -> void:
	spots[i].call()

## take away boxes of the lived-in pass (room_polish.gd) that the new shape replaces; `which` is asked (size, middle)
func clear_polish(which: Callable) -> void:
	for p in room.get_children():
		if str(p.name) != "Polish":
			continue
		for n in p.get_children():
			if n is MeshInstance3D and (n.mesh is BoxMesh or n.mesh.has_meta("box")) and which.call(n.mesh.get_aabb().size, n.position):
				n.visible = false

## something that moves or hangs: never a wall to your eye
func airy(n: Node) -> Node:
	n.set_meta("sight_skip", true)
	return n

func shine(hex: String, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(hex) * energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func found_one(line: String, journal: String) -> void:
	room._event({"type": "secret", "text": line, "journal": journal})

## `--thingstest`: use every new thing the way you would, and say what came of it
func _selftest() -> void:
	await get_tree().create_timer(1.0).timeout
	var bad := 0
	for step in script_of_uses():
		var i: int = resolve(step[0])
		if i < 0 or i >= room.data.ix.size() or not room.enabled[i]:
			print("FAIL thing %d cannot be used" % i)
			bad += 1
		else:
			room.use(i)
		await get_tree().create_timer(step[1]).timeout
	var got: int = room.secrets.size()
	print("%s things %s: %d things, %d secrets" % ["PASS" if bad == 0 and got >= 1 else "FAIL", room.id, spots.size(), got])
	get_tree().quit()

## [thing number, seconds to wait after] in the order that wins the room's secret
func script_of_uses() -> Array:
	return spots.keys().map(func(i): return [i, 1.0])

## a test step's thing; rooms whose things appear later name them another way
func resolve(i: int) -> int:
	return i
