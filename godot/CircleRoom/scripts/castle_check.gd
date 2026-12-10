extends Node
## The castle's doors, walked (FWI-212): grid_run.py --headless --scene res://scenes/wings/entrance-hall.tscn -- --castletest
## For every room the layout says is built, each live door with a `to` is stood at, used with E, and must leave you in the
## right room, on its arrival spot, on floor you can walk away on, and able to come back by the door you came in by. Doors that
## are shut say their line. A door to the tower comes out in the hallway beyond the blue door (castle_run.gd), and the way
## back is the one beside you there. Every room must have a way on foot to the tower: nobody is stranded.

const Castle := preload("res://scripts/castle.gd")

var bad := 0
var good_count := 0
var leads := {}      # room id -> rooms its doors were seen to reach
var walks := {}      # room id -> lines: how far it is on foot from one of its doors to another

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(about))
	Slot.result(self, what, good)
	if good:
		good_count += 1
	else:
		bad += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func tap(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Slot.send(self, e)
		await frames(2)

func here() -> Node:
	return get_tree().current_scene

## the scene, once it is up and ready
func arrive(path: String, was: int, seconds := 60.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)     # rooms load in real time, however fast the check runs
	while Time.get_ticks_msec() < until:
		if here() != null and here().get_instance_id() != was and here().scene_file_path == path and here().is_node_ready() and (here().get("player") != null or path.ends_with("rooftops.tscn")) and not Loading.showing:
			await frames(8)
			return true
		await frames(1)
	return false

func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/castle_%s.png" % n)

# metres on foot between two spots of this room on one floor, by its walking grid; below 0 for no way
func walk_length(me, a: Vector2, b: Vector2, lv: int) -> float:
	var g: Dictionary = here().data.grid
	var cell_of := func(p: Vector2) -> Vector2i: return Vector2i(roundi((p.x - g.x0) / g.cell), roundi((p.y - g.z0) / g.cell))
	var start: Vector2i = cell_of.call(a)
	var goal: Vector2i = cell_of.call(b)
	var far := {start: 0.0}
	var todo: Array[Vector2i] = [start]
	var i := 0
	while i < todo.size():
		var c := todo[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n: Vector2i = c + d
			var long: float = far[c] + Vector2(d).length()
			if long < far.get(n, 1e18) - 0.001 and me.cell(g.x0 + n.x * g.cell, g.z0 + n.y * g.cell, lv):
				far[n] = long
				todo.append(n)
	return far[goal] * g.cell if far.has(goal) else -1.0

# every pair of this room's live doors
func measure(id: String, doors: Dictionary) -> void:
	var names: Array = doors.keys().filter(func(n): return Castle.live(id, doors[n]) and doors[n].has("arrive"))
	var lines := []
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: Array = doors[names[i]].arrive
			var b: Array = doors[names[j]].arrive
			var pair := "%s: door '%s' to door '%s'" % [id, names[i], names[j]]
			if int(a[3]) != int(b[3]):
				lines.append(pair + ": on different floors (by its stair)")
				continue
			var m := walk_length(here().player, Vector2(a[0], a[1]), Vector2(b[0], b[1]), int(a[3]))
			lines.append(pair + (": %.1f m" % m if m >= 0.0 else ": no way on foot on that floor"))
	walks[id] = lines

# floor you can walk to from where you stand, on this floor
func reach(me, lv: int, from: Vector2) -> Dictionary:
	var g: Dictionary = here().data.grid
	var start := Vector2i(roundi((from.x - g.x0) / g.cell), roundi((from.y - g.z0) / g.cell))
	var seen := {}
	var todo := []
	if me.cell(from.x, from.y, lv):
		seen[start] = true
		todo.append(start)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and me.cell(g.x0 + n.x * g.cell, g.z0 + n.y * g.cell, lv):
				seen[n] = true
				todo.append(n)
	return seen

## stand where door i of this room can be used, on floor that is joined to where you are
## a spot on any floor the room's own floor hook has near the thing, looking at it: the nearest spots first, each on the floor
## that is nearest the thing's height
func _stand_on_hook(i: int, r: Node, me: Node) -> bool:
	var hook = r.get_meta("floor_hook")
	var at: Vector3 = me.thing_pos(i)
	var spots := []
	for x in range(-26, 27):
		for z in range(-26, 27):
			var p := Vector2(at.x + x * 0.1, at.z + z * 0.1)
			var ys: Array = hook.floors(p)
			for y in ys:      # the floor hook works from the floor you stand on: try each floor here as if you stood on it
				if absf(float(y) - (at.y - float(r.data.eye))) >= 1.2:
					continue
				me.floor_y = float(y)
				if hook.open(p.x, p.y, 0) == 1:
					spots.append([p, absf(float(y) - (at.y - float(r.data.eye))), p.distance_to(Vector2(at.x, at.z))])
					break
	spots.sort_custom(func(a, b): return a[2] < b[2])
	me.level = 0
	for k in range(0, mini(spots.size(), 3000), 3):
		var p: Vector2 = spots[k][0]
		var ys: Array = hook.floors(p)
		var y := INF
		for f in ys:
			if absf(float(f) - (at.y - float(r.data.eye))) < absf(y - (at.y - float(r.data.eye))):
				y = float(f)
		me.pos = p
		me.floor_y = y
		var d: Vector3 = at - Vector3(p.x, r.data.eye + y, p.y)
		me.yaw = atan2(-d.x, -d.z)
		me.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)
		me._place()
		me.force_update_transform()
		if me.look() == i:
			return true
	var why := ""
	if not spots.is_empty():
		var p0: Vector2 = spots[0][0]
		me.pos = p0
		me.floor_y = hook.floors(p0)[0] if not hook.floors(p0).is_empty() else 0.0
		me._place()
		why = " usable %s in_sight %s range %.2f" % [me.usable(i), me.in_sight(i), me.position.distance_to(at)]
	print("STAND %s: thing %d at %s, %d hook spots, nearest looks at %s%s" % [r.id, i, at, spots.size(), me.look(), why])
	return false

func stand_at(i: int) -> bool:
	var r = here()
	var me = r.player
	if r.has_meta("floor_hook"):      # a room whose floor is worked out (the Great Stair): stand on the floors it has, not the grid's
		return _stand_on_hook(i, r, me)
	var g: Dictionary = r.data.grid
	var lv := int(r.data.ix[i].get("level", 0))
	var floor_ := reach(me, me.level, me.pos)
	if lv != me.level:
		# the hall's stair joins its floors; the library's first gallery is where its top stair arrives; elsewhere a floor's
		# own way up has put you there
		floor_ = reach(me, lv, Vector2(12.8, 1.2)) if r.id == "entrance-hall" and (Vector2i(160, 20) in floor_) else {}
		var up: Array = Castle.door("library/top").get("arrive", [])
		if r.id == "library" and lv == int(up[3]):
			floor_ = reach(me, lv, Vector2(up[0], up[1]))
	var at: Vector3 = me.thing_pos(i)
	var cells := floor_.keys()
	cells.sort_custom(func(a, b): return Vector2(g.x0 + a.x * g.cell - at.x, g.z0 + a.y * g.cell - at.z).length_squared() < Vector2(g.x0 + b.x * g.cell - at.x, g.z0 + b.y * g.cell - at.z).length_squared())
	me.level = lv
	for j in range(0, mini(cells.size(), 4000), 7):
		var c: Vector2i = cells[j]
		me.pos = Vector2(g.x0 + c.x * g.cell, g.z0 + c.y * g.cell)
		me._stand_height()
		var d: Vector3 = at - Vector3(me.pos.x, r.data.eye + me.floor_y, me.pos.y)
		me.yaw = atan2(-d.x, -d.z)
		me.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)
		me._place()
		me.force_update_transform()
		if me.look() == i:
			return true
	print("STAND %s: thing %d at %s, %d floor cells from %s, nearest looks at %s" % [r.id, i, at, cells.size(), me.pos, me.look()])
	return false

## through a door into the tower: you stand in the hallway by that way, facing home, and the way beside you leads back
func hallway(back: Node, id: String, name_: String, d: Dictionary, scene: String) -> void:
	var run = back.player.run
	var me = back.player
	var key: String = Castle.door(d.to).get("run", "")
	var a: Array = run.run.doors.get(key, {}).get("arrive", [])
	ok("%s/%s: you stand in the hallway by that way, on the floor" % [id, name_], a.size() == 3 and run.holds(me.pos) and run.local(me.pos).distance_to(Vector2(a[0], a[1])) < 0.2 and me.collide(me.pos).distance_to(me.pos) < 0.01 and absf(me.floor_y - run.floor_y) < 0.03, [run.local(me.pos), me.floor_y])
	var ahead := Vector2(-sin(me.yaw), -cos(me.yaw))
	ok("%s/%s: you face along open floor, the way home" % [id, name_], ahead.dot(run.f) < -0.9 and range(1, 16).all(func(k): var p: Vector2 = me.pos + ahead * k * 0.1; return me.collide(p).distance_to(p) < 0.01))
	await shot("%s_to_hallway" % id)
	ok("%s/%s: its other side leads back to the same room" % [id, name_], run.run.doors[key].to.get_slice("/", 0) == id, run.run.doors[key].to)
	var spot: Vector2 = Vector2(run.L - 0.9, 1.0) if key == "far" else Vector2(run.run.doors[key].at * run.L, 0.8)
	me.pos = run.plan(spot.x, spot.y)
	var thing: Array = run.things.filter(func(t): return t.id == "run:" + key)
	var seen := false
	if not thing.is_empty():
		var at: Vector3 = run.global_transform * (thing[0].at as Vector3) - Vector3(me.pos.x, me.EYE + me.floor_y, me.pos.y)
		me.yaw = atan2(-at.x, -at.z)
		me.pitch = atan2(at.y, Vector2(at.x, at.z).length())
		await wait(0.4)
		seen = me.target == "run:" + key
	ok("%s/%s: the way back can be walked to" % [id, name_], seen, me.target)
	var was := back.get_instance_id()
	await tap(KEY_E)
	var home := await arrive(scene, was)
	ok("%s/%s: and leads back" % [id, name_], home)
	if home:
		leads.get_or_add("circle", []).append(id)

func _ready() -> void:
	await wait(1.0)
	var rooms := Castle.layout().rooms as Dictionary
	var only: Array = []      # -- --castletest --only=a,b walks the doors of those rooms alone (the stranded check then reports them only)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	for id in rooms:
		if not only.is_empty() and not id in only:
			continue
		if not ResourceLoader.exists(rooms[id].scene) or not rooms[id].doors.values().any(func(d): return Castle.live(id, d) and d.has("thing")):
			continue
		leads[id] = []
		for name_ in rooms[id].doors:
			var d: Dictionary = rooms[id].doors[name_]
			if not Castle.live(id, d) or not d.has("thing"):
				continue
			var was := here().get_instance_id()
			Slot.change_scene(here(), rooms[id].scene)
			if not await arrive(rooms[id].scene, was):
				ok("%s opens" % id, false)
				continue
			await frames(20)
			var r = here()
			if not walks.has(id):
				measure(id, rooms[id].doors)
			var i := -1
			for e in Castle.doors(r):
				if is_same(e[1], d):
					i = e[0]
			if i < 0:
				ok("%s/%s has a thing in the room" % [id, name_], false, d.thing)
				continue
			if r.extra != null and r.id == "entrance-hall" and name_ == "stair_down":
				r.extra.speak("Ansel Ingrid Corin")
				await wait(3.0)
			if not stand_at(i):
				ok("%s/%s can be walked to and looked at" % [id, name_], false)
				continue
			await frames(3)
			var to: String = d.get("to", "").get_slice("/", 0)
			var target: String = Castle.room(to).get("scene", "") if to != "" else ""
			var before: int = r.log_events.size()
			was = r.get_instance_id()
			await tap(KEY_E)
			if target == "" or not ResourceLoader.exists(target):
				await wait(1.5)
				ok("%s/%s is shut and says so" % [id, name_], here() == r and r.log_events.size() > before and r.toast.text.length() > 20, r.toast.text)
				continue
			if not await arrive(target, was):
				ok("%s/%s leads to %s" % [id, name_, to], false, here().scene_file_path if here() != null else "")
				continue
			leads[id].append(to)
			var back := here()
			ok("%s/%s leads to %s" % [id, name_, to], true)
			if to == "circle":
				await hallway(back, id, name_, d, rooms[id].scene)
			elif to == "rooftops":
				# the roofs walk on their own (rooftop_check.gd walks their doors back); here it is enough that you get there
				leads[id].erase(to)
				leads[id].append("circle")      # the roofs' stair-turret door goes down into Wren Tower
			else:
				var spot: Array = Castle.door(d.to).get("arrive", [])
				var me = back.player
				ok("%s/%s: you stand at its door, on the floor" % [id, name_], spot.size() == 4 and me.pos.distance_to(Vector2(spot[0], spot[1])) < 0.6 + me.roomy_moved and me.level == int(spot[3]) and me.cell(me.pos.x, me.pos.y, me.level), [me.pos, me.level])
				var ahead := Vector2(-sin(me.yaw), -cos(me.yaw))
				# open floor ahead, or (a little room the way in has moved you round, wing_walk._roomy_start) an open view over what is low
				var floor_ahead: bool = range(1, 11).all(func(k): return me.cell(me.pos.x + ahead.x * k * 0.1, me.pos.y + ahead.y * k * 0.1, me.level))
				ok("%s/%s: you face into the room" % [id, name_], floor_ahead or (me.roomy_moved > 0.0 and me._free_ahead(me.pos, me.yaw) >= 1.5), [me.pos, me.yaw])
				await shot("%s_to_%s" % [id, to])
				# and back by the door you came in by
				var j := -1
				for e in Castle.doors(back):
					if e[1].get("to", "").get_slice("/", 0) == id:
						j = e[0]
				ok("%s/%s: its other side is a door too" % [id, name_], j >= 0)
				if j >= 0:
					ok("%s/%s: the way back can be walked to" % [id, name_], stand_at(j))
					await frames(3)
					was = back.get_instance_id()
					await tap(KEY_E)
					ok("%s/%s: and leads back" % [id, name_], await arrive(rooms[id].scene, was))
	# nobody is stranded
	for id in leads:
		var seen := {id: true}
		var todo := [id]
		while not todo.is_empty():
			for n in leads.get(todo.pop_back(), []):
				if not seen.has(n):
					seen[n] = true
					todo.append(n)
		ok("from %s the tower can be walked to" % id, seen.has("circle"), seen.keys())
	var count := 0
	print("walk lengths, door to door inside each built room:")
	for id in walks:
		for line in walks[id]:
			print("WALK " + line)
			count += 1
	ok("walk lengths between the doors of the built rooms are reported", count > 0, count)
	print("CASTLE CHECK DONE: %d passed, %d failed" % [good_count, bad])
	Slot.finish(self, bad)
