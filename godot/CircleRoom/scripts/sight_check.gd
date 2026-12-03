extends "res://scripts/check.gd"
## FWI-77 and FWI-273 (room sweep): prompts only for what is in view, and your eye kept out of walls.
##   godot --path . -- --sighttest        pictures go to shots/sight_*.png

func at_eye(p: Vector2, look: Vector3) -> void:
	me.pos = p
	me.floor_y = me.floor_at(p)
	me.position = Vector3(p.x, me.EYE + me.floor_y, p.y)
	var d: Vector3 = look - me.position
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(3)

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(3.0)
	var S = me.sight
	ok("the sight mesh is gathered", S != null and S.faces > 1000, S.faces if S != null else -1)
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	# ---- FWI-77: a prompt needs the thing on screen
	var spot := Vector2(-0.2, 2.2)
	await at_eye(spot, Vector3(-0.5, 3.5, 3.0))      # the ceiling by the wall pier
	ok("no 'get into bed' while you look at the ceiling", me.target != "bed", me.target)
	await at_eye(Vector2(0.6, 1.0), Vector3(-1.9, 0.9, 1.2))
	await shot("sight_bed_in_view")
	print("bed in view target: ", me.target, " | raw: ", me.hands.pick(me._look()), " eye ", me.position)
	for k in ["desk", "tea", "sky", "shut", "ladder"]:
		var pt = me._point_of(k)
		if pt != null:
			var from := Vector2(pt.x, pt.z) + (c - Vector2(pt.x, pt.z)).normalized() * 0.9
			await at_eye(from, pt)
			var raw: String = me.hands.pick(me._look())
			print("look at ", k, ": prompt '", me.target, "' raw '", raw, "'")
	var look_away := ["strike", "violet", "desk", "tea", "sky", "shut", "lamps", "ladder", "bed", "elenwe", "juniper"]
	var seen := 0
	for k in look_away:
		await at_eye(c + Vector2(0.3, 0.3), Vector3(c.x, 5.0, c.y))      # straight up at the dome
		if me.target == k and k != "lamps":      # the lanterns hang up there
			seen += 1
	ok("looking straight up offers nothing on the floor", seen == 0, seen)
	await at_eye(c, Vector3(c.x, 0.0, c.y + 0.01) + Vector3(0, -3, 0))
	ok("looking at the floor offers no roof wheel", me.target != "sky", me.target)
	# ---- FWI-273: the sweep's spots in walls (pier, kitchen bookcase, niche): walk at each, the eye stays clear
	var walls := {"pier": [Vector2(-0.9, 2.9), Vector2(-0.9, 2.2)], "kitchen_bookcase": [Vector2(2.1, 5.7), Vector2(2.1, 4.9)], "kitchen_ledge": [Vector2(2.0, 4.0), Vector2(2.0, 2.9)], "kitchen_west": [Vector2(-2.1, 5.4), Vector2(-1.2, 5.4)]}
	for k in walls:
		var at: Vector2 = walls[k][0]
		var from: Vector2 = walls[k][1]
		var y: float = me.EYE + me.floor_at(at)
		var open: float = S.nearest(Vector3(at.x, y, at.y), 1.0)[0]
		await at_walk(from, at - from)
		await wait(2.0)
		press(KEY_W, false)
		var e := Vector3(me.pos.x, me.EYE + me.floor_at(me.pos), me.pos.y)
		var near: float = S.nearest(e, 1.0)[0]
		ok("walking at the " + k + " keeps the eye clear", near >= S.CLEAR - 0.015, [me.pos, near, "spot alone was", open])
		await shot("sight_" + k)
	# you can still walk about: the same walk, with and without the eye rule, ends in the same place
	var ends := []
	for off in [false, true]:
		var keep = me.sight
		if off:
			me.sight = null
		await at_walk(Vector2(2.4, 0.15), Vector2(-1, 0.3))
		await wait(1.5)
		press(KEY_W, false)
		ends.append(me.pos)
		me.sight = keep
	ok("the eye rule does not stop an ordinary walk", ends[0].distance_to(ends[1]) < 0.3, ends)
	print("SIGHT CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

func at_walk(from: Vector2, dir: Vector2) -> void:
	me.pos = from
	me.floor_y = me.floor_at(from)
	me.yaw = atan2(-dir.x, -dir.y)
	me.pitch = 0.0
	press(KEY_W, true)
	await frames(2)
