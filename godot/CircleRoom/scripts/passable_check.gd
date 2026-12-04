extends "res://scripts/check_base.gd"
## Everywhere you should be able to walk, you can (FWI-86):
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --passable-test
## The floor is flooded from where you start with the walker's own collision, so every area and every thing's spot comes
## from the game itself. Each thing must have somewhere to stand within its reach, and your own body is then walked there
## with the walk key. The companions' own routing is asked for a way to the same places, the bath attendants are watched
## along their walks, and the way between the two rooms is taken both ways.

const CELL := 0.08
const SNAG := 90            # frames of walking with no headway that count as stuck
const IN_BOX := 0.08        # an attendant's middle this far inside a piece of furniture is walking through it

var from_of := {}           # cell -> the cell it was reached from
var origin := Vector2()

func at(c: Vector2i) -> Vector2:
	return origin + Vector2(c) * CELL

# every cell you can walk to from `start`, as the walker's collision has it
func flood(start: Vector2, free: Callable) -> void:
	origin = start
	from_of = {Vector2i.ZERO: Vector2i.ZERO}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	while i < queue.size() and queue.size() < 40000:
		var c := queue[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not from_of.has(n) and free.call(at(n)) and free.call(at(c).lerp(at(n), 0.5)):
				from_of[n] = c
				queue.append(n)

func path_to(c: Vector2i) -> Array:
	var out := []
	while c != Vector2i.ZERO:
		out.push_front(at(c))
		c = from_of[c]
	return out

# the reached cell nearest to a spot whose eye there is within reach of it: null for none
func stand_for(pos: Vector3, reach: float, eye: Callable, flat := false):
	var best = null
	var near := 1e9
	for c in from_of:
		var e: Vector3 = eye.call(at(c))
		var d := pos - e
		if flat:
			d.y = 0.0
		if d.length() <= reach and d.length() < near:
			near = d.length()
			best = c
	return best

# your own body along a path with the walk key; "" if it arrives, else where it stuck
func walk(me, start: Vector2, path: Array, turn: Callable) -> String:
	me.pos = start
	await frames(3)
	var marks := []
	for i in path.size():
		if i % 3 == 2 or i == path.size() - 1:
			marks.append(path[i])
	press(KEY_W, true)
	var stuck := 0
	var best := 1e9
	while not marks.is_empty():
		var to: Vector2 = marks[0] - me.pos
		if to.length() < 0.14:
			marks.pop_front()
			best = 1e9
			stuck = 0
			continue
		turn.call(atan2(-to.x, -to.y))
		await get_tree().process_frame
		var d: float = me.pos.distance_to(marks[0]) if not marks.is_empty() else 0.0
		if d < best - 0.003:
			best = d
			stuck = 0
		else:
			stuck += 1
			if stuck > SNAG:
				press(KEY_W, false)
				return "stuck at %s making for %s" % [me.pos, marks[0]]
	press(KEY_W, false)
	await frames(2)
	return ""

func _ready() -> void:
	Engine.set_meta("greeted", true)
	await _circle()
	await _bath()
	await _doors()
	skip("the hallway, the castle rooms and the secret nook", "walked by --hallwaytest, --castletest and --thingstest")
	done("PASSABLE")

# the seat from which your eye is within reach of a thing: "" for none
func from_a_seat(me, h, pos: Vector3, reach: float) -> String:
	for s in h.list:
		var p: Vector3 = s.pos.call()
		if p.distance_to(pos) > reach + 1.0:
			continue
		me.pos = me.collide(Vector2(p.x, p.z))
		me.floor_y = me.floor_at(me.pos)
		await frames(2)
		if not str(s.label.call()).begins_with("sit"):
			continue
		s.act.call()
		await wait(2.0)
		var near: float = me.global_position.distance_to(pos)
		h.stand(true)
		await wait(0.3)
		if near <= reach:
			return s.id
	return ""

func go_to(path: String) -> Node:
	get_tree().change_scene_to_file(path)
	await wait(2.5)
	return get_tree().current_scene

func _circle() -> void:
	var room := await go_to("res://main.tscn")
	var me = room.player
	var h = me.hands
	var t = room.together
	t.tidy()
	t.ambient = false
	t.hello_in = {"elenwe": 1e9, "juniper": 1e9}
	var start: Vector2 = me.pos
	var free := func(p: Vector2) -> bool: return me.collide(p).distance_to(p) < 0.012
	var eye := func(p: Vector2) -> Vector3: return Vector3(p.x, me.floor_at(p) + me.EYE, p.y)
	var ladder_up := func() -> Vector2:
		var l: Vector3 = me.ladder_point()
		return Vector2(l.x, l.z)
	for state in ["with everything put away", "with the desk, tea table, bench and lanterns out"]:
		var out_: bool = state.contains("out")
		for k in ["desk", "tea", "lamps"]:
			var part: Dictionary = room.parts[k]
			part.on = out_
			part.t = 1.0 if out_ else 0.0
			room._pose(part)
		h.cozy.bench.on = out_
		me.up = false
		await wait(3.0)
		me.pos = me.collide(start)
		me.floor_y = me.floor_at(me.pos)
		flood(me.pos, free)
		var areas := {"the tower floor": 0, "the bubble den": 0, "the bubble kitchen": 0}
		for c in from_of:
			var p := at(c)
			if me.bubble != null and me.in_bubble(p) and me.floor_at(p) > 0.15:
				areas["the bubble kitchen"] += 1
			elif me.floor_at(p) < -0.3:
				areas["the bubble den"] += 1
			else:
				areas["the tower floor"] += 1
		for a in areas:
			ok("%s: %s can be walked into" % [state, a], areas[a] > 40, "%d cells of %.2f m" % [areas[a], CELL])
		var targets := []      # [name, pos, reach, flat]
		for s in h.list:
			targets.append([s.id, s.pos.call(), s.range, s.flat])
		for k in room.parts:
			if room.parts[k].pos != null and k != "ladder":
				targets.append(["the " + k, room.parts[k].pos, room.parts[k].range, false])
		for who in room.NAMES:
			targets.append([who, room.person_pos(who) + Vector3(0, 1.0, 0), 1.6, true])
		targets.append(["the ladder", me.ladder_point(), 1.5, true])
		var goals := []      # [name, cell]
		var above := []
		var elsewhere := []
		for g in targets:
			var pos: Vector3 = g[1]
			if pos.x > 30.0:
				elsewhere.append(g[0])
				continue
			if pos.y > room.player.GALLERY - 0.2 and me.bubble == null or pos.y > me.GALLERY + 0.2:
				above.append(g)
				continue
			var c = stand_for(pos, g[2], eye, g[3])
			if c == null:
				above.append(g)
				continue
			goals.append([g[0], c])
		var walked := 0
		for g in goals:
			if state.contains("away") or g[0] in ["stool", "tea_cushion", "tea0", "tea1", "bench_sit", "the desk", "the tea"]:
				var why: String = await walk(me, me.collide(start), path_to(g[1]), func(y): me.yaw = y)
				ok("%s: you can walk to %s" % [state, g[0]], why == "", why)
				walked += 1
			else:
				ok("%s: there is a place to stand within reach of %s" % [state, g[0]], true)
		ok("%s: your body was walked about" % state, walked > 3, walked)
		# the companions' own way to the same places
		if not out_:
			for who in room.folk.figures:
				var f: Dictionary = room.folk.figures[who]
				var home: Vector2 = room.folk.home_point(f)
				var lost := []
				var asked := 0
				for g in goals:
					var to := at(g[1])
					if not room.folk.open_at(to) or to.distance_to(home) < 0.5:
						continue
					asked += 1
					var way: Array = room.folk._route(home, to)
					if way.is_empty() or way[-1].distance_to(to) > 0.35:
						lost.append([g[0], to, "no way" if way.is_empty() else "ends %.2f m short" % way[-1].distance_to(to)])
				ok("%s can find her own way to the places you can stand" % who, asked > 5 and lost.is_empty(), "%d asked, not reached: %s" % [asked, lost])
		# what the ground floor did not reach must be reached from the gallery
		var below := from_of
		var below_origin := origin
		me.up = true
		var foot: Vector2 = ladder_up.call()
		flood(me.collide(foot), free)
		ok("%s: the gallery can be walked round" % state, from_of.size() > 200, from_of.size())
		var high := func(p: Vector2) -> Vector3: return Vector3(p.x, me.GALLERY + me.EYE, p.y)
		for g in above:
			var c = stand_for(g[1], g[2], high, g[3])
			if c != null:
				ok("%s: %s can be reached from the gallery" % [state, g[0]], true)
				continue
			var best := 1e9
			for cell in below:
				var d: Vector3 = g[1] - eye.call(below_origin + Vector2(cell) * CELL)
				if g[3]:
					d.y = 0.0
				best = minf(best, d.length())
			if not out_:
				skip("%s: %s from where you stand" % [state, g[0]], "judged with the furniture out, seats and all (%.2f m standing, reach %.2f)" % [best, g[2]])
				continue
			me.up = false
			var seat: String = await from_a_seat(me, h, g[1], g[2])
			me.up = true
			ok("%s: %s can be reached, standing, from the gallery or from a seat" % [state, g[0]], seat != "",
				"it is at %s, reach %.2f; the nearest your eye gets standing is %.2f m; %s" % [g[1], g[2], best, "from the seat " + seat if seat != "" else "no seat brings it nearer"])
		me.up = false
		if not elsewhere.is_empty():
			skip("%s: %d things in the secret nook" % [state, elsewhere.size()], "it has its own floor, played by --thingstest")

func _bath() -> void:
	var b := await go_to("res://scenes/bath.tscn")
	var start: Vector2 = b.pos
	# The floor is what the bath lets you stand on, the two attendants included (FWI-105): you go round them, never through,
	# so the cell nearest a thing may be where one of them stands (Wynn by the tap). Asked of the bath's own functions; you
	# are taken as coming from well outside her ring, because from inside it you are only eased out.
	var free := func(p: Vector2) -> bool:
		return b._collide(p).distance_to(p) < 0.012 and b._round_them(p + Vector2(10.0, 0.0), p, 0.0).distance_to(p) < 0.012
	flood(b._collide(start), free)
	ok("the bath floor can be walked", from_of.size() > 800, "%d cells" % from_of.size())
	var eye := func(p: Vector2) -> Vector3: return Vector3(p.x, b._floor(p) + b.EYE, p.y)
	var n := 0
	for it in b.use.items:
		if it.has("who"):
			continue
		var box: AABB = it.box
		var best = null
		var near := 1e9
		for c in from_of:
			var e: Vector3 = eye.call(at(c))
			var d := e.distance_to(e.clamp(box.position, box.end))
			if d <= it.range and d < near:
				near = d
				best = c
		n += 1
		if best == null:
			ok("bath: \"%s\" can be reached" % it.label, false, "nowhere to stand within %.1f m of %s" % [it.range, box.get_center()])
			continue
		var why: String = await walk(b, b._collide(start), path_to(best), func(y): b.yaw = y)
		ok("bath: you can walk to \"%s\" (%d)" % [it.label, n], why == "", why)
		# and there, looking at it, its own prompt shows, not that of somebody standing between (FWI-105)
		var to: Vector3 = box.get_center() - b.cam.global_position
		b.yaw = atan2(-to.x, -to.z)
		b.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await frames(3)
		ok("bath: standing there, \"%s\" (%d) has its prompt" % [it.label, n], b.use.current >= 0 and is_same(b.use.items[b.use.current], it),
			"\"%s\" from %s" % [b.use.label.text, b.pos])
	# the attendants along their walks: never through the furniture
	var actors = b.actors
	for who in actors.folk_ids:
		var f: Dictionary = actors.folk_ids[who]
		if f.ghost:
			skip("bath: %s's walks" % b.second_name, "she floats (as in the web bath)")
			continue
		var table: Dictionary = actors.anim.spots["elenwe" if who == "elenwe" else "second"]
		var name_: String = who if who == "elenwe" else b.second_name
		actors.go(who, "idle", true)
		await wait(0.5)
		var last := "idle"
		for spot in table:
			if spot == last:
				continue
			var goal: Dictionary = table[spot]
			var began := Vector2(f.node.position.x, f.node.position.z)
			actors.go(who, spot)
			var through := {}
			var left := 40.0
			while left > 0.0 and not f.move.is_empty():
				await get_tree().process_frame
				left -= get_process_delta_time()
				var p := Vector2(f.node.position.x, f.node.position.z)
				if p.distance_to(began) < 0.5 or p.distance_to(Vector2(goal.x, goal.z)) < 0.5:
					continue
				for box in b.data.boxes:
					var deep := minf(minf(p.x - box.x0, box.x1 - p.x), minf(p.y - box.z0, box.z1 - p.y))
					if deep > IN_BOX:
						var key := "box %.1f..%.1f x %.1f..%.1f" % [box.x0, box.x1, box.z0, box.z1]
						through[key] = maxf(through.get(key, 0.0), snappedf(deep, 0.01))
			ok("bath: %s walks from \"%s\" to \"%s\" and gets there" % [name_, last, spot], f.move.is_empty(), Vector2(f.node.position.x, f.node.position.z))
			ok("bath: %s goes round the furniture on the way to \"%s\"" % [name_, spot], through.is_empty(), "metres inside: %s" % through)
			last = spot
			await wait(1.0)

# through the hatch to the bath and back again, as you would
func _doors() -> void:
	var room := await go_to("res://main.tscn")
	room.open_shell()
	ok("the circle room's way to the bath takes you there", await arrive("res://scenes/bath.tscn"), get_tree().current_scene)
	if get_tree().current_scene.scene_file_path != "res://scenes/bath.tscn":
		return
	get_tree().current_scene.use._hatch()
	ok("and the pine hatch brings you back", await arrive("res://main.tscn"), get_tree().current_scene)

# rooms load in real time, however fast the check's clock runs
func arrive(path: String) -> bool:
	var until := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now != null and now.scene_file_path == path and now.is_node_ready():
			await wait(1.0)
			return true
	return false
