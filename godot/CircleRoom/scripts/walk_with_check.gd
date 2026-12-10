extends "res://scripts/check_base.gd"
## --walkwithtest, from the Entrance Hall (with --walkwith): Elenwë walks the castle with you (companion_walk.gd).
## She comes in by the door a moment after you, follows your footsteps a polite distance behind and always on the floor,
## holds back when you stop, steps out of your way, waits where she is asked to and comes again, goes home when asked,
## and says her piece about a room once. Her lines are short and nothing in them is more than romantic.
##   godot --path . res://scenes/wings/entrance-hall.tscn -- --walkwithtest --walkwith

const WalkWith := preload("res://scripts/walk_with.gd")
var room: Node
var me
var ww

func _ready() -> void:
	room = get_parent()
	await frames(12)
	me = room.player
	ww = room.get_node_or_null("WalkWith")
	ok("she is in the room when she walks with you", ww != null and ww.fig != null, ww)
	if ww == null or ww.fig == null:
		done("WALKWITH")
		return
	ok("she is not in yet: she comes in by the door after you", not ww.fig.visible and ww.mode == "door")
	await wait(2.0)
	ok("a moment later she is in", ww.fig.visible and ww.mode == "follow")
	var d0 := _gap()
	ok("she stands a step behind you, not on you", d0 > 0.5 and d0 < 3.0, d0)
	ok("her feet are on the floor", _grounded(), [ww.fig.position.y, me.floor_y])
	# --- walk ahead: she follows, polite, always on walkable floor
	var dir := Vector2(-sin(me.yaw), -cos(me.yaw))
	var worst := 0.0
	var best := 99.0
	var off := 0
	for i in 240:
		var to: Vector2 = me.pos + dir * 0.05
		if not me.cell(to.x, to.y, 0):
			break
		me.pos = to
		me.floor_y = me.height(me.pos)
		await frames(1)
		var g := _gap()
		if i > 60:
			worst = maxf(worst, g)
			best = minf(best, g)
		if not me.cell(ww.fig.position.x, ww.fig.position.z, int(me.level)):
			off += 1
	ok("walking, she keeps up and keeps back (between 0.7 and 4 m behind)", best > 0.7 and worst < 4.0, [best, worst])
	ok("she is on walkable floor the whole way", off == 0, off)
	# --- stop: she holds back
	await wait(4.0)
	var held := _gap()
	ok("you stop and she stops, a polite way behind", held > 1.2 and held < 2.8, held)
	# --- back into her: she steps aside, you never go through her
	var toward: Vector2 = (Vector2(ww.fig.position.x, ww.fig.position.z) - me.pos).normalized()
	var through := false
	for i in 80:
		var to: Vector2 = me.pos + toward * 0.06
		if me._person_in_the_way(to):
			continue
		if me.cell(to.x, to.y, 0):
			me.pos = to
		await frames(1)
		if _gap() < 0.3:
			through = true
	ok("walking into her, you do not go through her", not through, _gap())
	# --- asked to wait here, she stays; asked to come, she comes
	ww._choose(1)
	var at: Vector3 = ww.fig.position
	ok("asked to wait, she is waiting", ww.mode == "stay" and WalkWith.state(room).stay_room == room.id)
	var far: Vector2 = me.pos + Vector2(0, -3.0)
	if me.cell(far.x, far.y, 0):
		me.pos = far
	await wait(2.0)
	ok("and stays where she was left", ww.fig.position.distance_to(at) < 0.2, ww.fig.position.distance_to(at))
	ww._choose(2)
	await wait(3.0)
	ok("asked to come, she follows again", ww.mode == "follow" and _gap() < 4.0 and WalkWith.on(room), [ww.mode, _gap()])
	# --- the Great Stair: you climb two landings, on foot; she is on the stair behind you, on its treads, never far
	var stair = room.extra.get("stair") if room.extra != null else null
	if stair != null and stair.get("S") != null:
		ww._choose(2)
		var S: Dictionary = stair.S
		me.level = 0
		me.pos = Vector2(2.4, float(S.arch.z))
		me.floor_y = 0.0
		me._place(1.0)
		await wait(1.5)
		var far_max := 0.0
		var off_max := 0.0
		var jammed := false
		var L: Array = stair.L
		var line: float = S.r_line
		var u := 90.0
		var targets := [Vector2(-0.5, float(S.arch.z)), Vector2(stair.pt(90.0, line, 0.0).x, stair.pt(90.0, line, 0.0).z)]
		while u < 90.0 + 420.0 and not jammed:
			if not targets.is_empty():
				var to: Vector2 = targets[0]
				if me.pos.distance_to(to) <= 0.03:
					targets.pop_front()
				else:
					var was: Vector2 = me.pos
					me.walk_to(me.pos + (to - me.pos).limit_length(0.05))
					me._place(1.0)
					jammed = me.pos.distance_to(was) < 0.001
			else:
				u += 1.0
				var p: Vector3 = stair.pt(u, line, 0.0)
				targets.append(Vector2(p.x, p.z))
			await get_tree().physics_frame
			if ww.fig != null and ww.fig.visible:
				far_max = maxf(far_max, _gap())
				off_max = maxf(off_max, maxf(ww.fig.position.y - me.floor_y - 0.3, me.floor_y - ww.fig.position.y - 2.5))      # behind you on the spiral: level with you or a little below, never above, never a floor away
		ok("you climbed the stair on foot", not jammed and me.floor_y > 2.0, me.floor_y)
		await wait(2.0)
		ok("she is on the stair with you, behind you, within a few metres", _gap() < 5.0 and ww.fig.position.y > 1.0, [_gap(), ww.fig.position.y, me.floor_y])
		ok("her feet stayed on the treads all the way up (level with you or a little below, never a turn away)", off_max <= 0.0, off_max)
		ok("she never fell far behind", far_max < 6.5, far_max)
	else:
		skip("she walks up the Great Stair behind you", "this room has no stair")
	# --- what she says
	ok("her lines are in the file, short, one room's each", ww.words.get("rooms", {}).size() >= 10 and ww.words.get("general", []).size() >= 6)
	var long := []
	for k in ["join", "stay", "come", "home", "arrive", "general", "quiet", "late"]:
		for l in ww.words.get(k, []):
			if str(l).split(" ", false).size() > 28:
				long.append(l)
	for r in ww.words.get("rooms", {}):
		for l in ww.words.rooms[r]:
			if str(l).split(" ", false).size() > 28:
				long.append(l)
	ok("every line is short", long.is_empty(), long.slice(0, 2))
	ww.remark_t = 0.0
	room.toast_t = 0.0
	await frames(3)
	ok("she says something about this room, once", WalkWith.state(room).said.has("room:" + room.id) or ww.told > 0, WalkWith.state(room).said)
	# --- home
	ww._choose(3)
	await frames(2)
	ok("asked to go home, she goes, and is not walking with you any more", ww.fig == null and not WalkWith.on(room) and WalkWith.state(room).stay_room == "")
	WalkWith.begin(room)      # a self-check leaves nothing behind
	WalkWith.end(room)
	done("WALKWITH")

func _gap() -> float:
	return Vector2(ww.fig.position.x, ww.fig.position.z).distance_to(me.pos)

func _grounded() -> bool:
	return absf(ww.fig.position.y - me.height(Vector2(ww.fig.position.x, ww.fig.position.z))) < 0.25
