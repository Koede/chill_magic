extends Node
## The hallway beyond the blue door, walked (FWI-213, 214, 215): grid_run.py --headless --path <godot/CircleRoom> -- --hallwaytest
## Out of the tower and to the stair head and back on foot, no key pressed at the door and no loading screen; every push
## at its edges; every walkable spot clear of what is built; each thing in it answers; the two of them walk it and remark.
## With a window: -- --hallwaytest --look[=u,y,z,tu,ty,tz;...] [--sky=hour,rain] [--out=<dir>] takes pictures only, and
## --hallwaytest --perf measures the frame at 1280 x 800 from its dearest places.

const EDGE := 0.17          # the nearest anything built may come to the middle of you

var room: Node
var run: Node3D
var me
var bad := 0
var good_count := 0
var scene_id := 0
var loaded := false          # the loading screen came up at some point
var jumps := 0.0             # the longest single step seen
var off_floor := 0.0
var tris := []               # [a, b, c] of everything built round the walkway, in the hallway's own frame
var bins := {}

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

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

func tap(k: Key) -> void:
	key(k, true)
	await frames(2)
	key(k, false)
	await frames(2)

func here() -> Vector2:
	return run.local(me.pos)

func put(u: float, z: float, dir := 1.0, pitch := -0.05) -> void:
	me.pos = run.plan(u, z)
	me.floor_y = me.floor_at(me.pos)
	me.yaw = run.facing(dir)
	me.pitch = pitch

## walk on your own two feet toward a place of the hallway; true when you get there
func walk(u: float, z: float, within := 0.12, seconds := 20.0, each := Callable()) -> bool:
	var goal: Vector2 = run.plan(u, z)
	var t := 0.0
	var arrived := false
	key(KEY_W, true)
	while t < seconds:
		var d: Vector2 = goal - me.pos
		if d.length() < within:
			arrived = true
			break
		me.yaw = atan2(-d.x, -d.y)
		var was: Vector2 = me.pos
		await frames(1)
		t += get_process_delta_time()
		jumps = maxf(jumps, me.pos.distance_to(was))
		if run.holds(me.pos):
			off_floor = maxf(off_floor, absf(me.floor_y - run.floor_y))
		loaded = loaded or Loading.showing
		if each.is_valid():
			each.call()
	key(KEY_W, false)
	await frames(1)
	return arrived

## hold forward on one heading for a while, wherever it takes you
func push(heading: Vector2, seconds: float) -> void:
	me.yaw = atan2(-heading.x, -heading.y)
	key(KEY_W, true)
	var t := 0.0
	while t < seconds:
		await frames(1)
		t += get_process_delta_time()
	key(KEY_W, false)
	await frames(1)

func _ready() -> void:
	run = get_parent()
	room = run.room
	me = room.player
	scene_id = room.get_instance_id()
	await wait(1.5)
	var args := Slot.args(self)
	for a in args:
		if a.begins_with("--sky="):
			var v := a.trim_prefix("--sky=").split_floats(",")
			var sky = room.get_node("Sky")
			sky.run = false
			sky.hour = v[0]
			sky.set_rain(int(v[1]))
			sky._hour_targets()
			sky.snap()
	if args.has("--perf"):
		await perf()
		Slot.finish(self, 0)
		return
	for a in args:
		if a == "--look" or a.begins_with("--look="):
			await look(a.trim_prefix("--look").trim_prefix("="))
			Slot.finish(self, 0)
			return
	var tower := shown()
	var merge = room.get_node_or_null("ShadowMerge")
	var until := Time.get_ticks_msec() + 60000
	while merge != null and (merge.waiting or not merge.queue.is_empty() or merge.patches.is_empty()) and Time.get_ticks_msec() < until:
		await frames(5)
	var patches: int = merge.patches.size() if merge != null else 0
	var gathered: int = merge.gathered if merge != null else 0
	await the_way(tower)
	if merge != null:
		ok("the tower's merged shadows survive the walk: put away and brought back, none is put back", gathered > 1000 and merge.patches.size() == patches and merge.put_back == 0, [gathered, patches, merge.patches.size(), merge.put_back])
	await edges()
	await clear()
	await lit()
	await uses()
	await arrivals()
	await company()
	await sounds()
	print("HALLWAY CHECK DONE: %d passed, %d failed" % [good_count, bad])
	Slot.finish(self, bad)

# the tower's own pieces and whether each is seen
func shown() -> Dictionary:
	var out := {}
	for c in room.get_children():
		if c is Node3D and c != run:
			out[c] = c.visible
	return out

func the_way(tower: Dictionary) -> void:
	var mid: float = run.W / 2.0
	put(-1.55, mid, -1.0)      # your back to it
	await wait(1.2)
	ok("in the den the blue door is shut and the hallway is not drawn", run.open == 0.0 and not run.hall.visible, [run.open, run.hall.visible])
	ok("the door's leaf and case are all there", run.pivot.get_child_count() >= 20 and run.door.get_child_count() >= 6, [run.pivot.get_child_count(), run.door.get_child_count()])
	key(KEY_W, false)
	me.yaw = run.facing(1.0)
	var opened_at := [99.0]
	var through := await walk(0.8, mid, 0.12, 8.0, func():
		if run.open > 0.9 and opened_at[0] > 50.0:
			opened_at[0] = here().x)
	ok("the door opens by itself as you near it, and you walk through", through and opened_at[0] < -0.2, ["open by u =", snappedf(opened_at[0], 0.01), "you", here()])
	var out := true
	for p in [[3.0, 1.1], [6.5, 1.0], [10.0, 1.0], [13.0, 1.0], [15.3, 1.0], [run.L - 0.4, 1.0]]:
		out = out and await walk(p[0], p[1])
	ok("on foot to the stair head", out, here())
	ok("far down it the door has shut behind you and the tower is put away", run.open == 0.0 and run.away and shown().values().count(true) <= 2, [run.open, run.away, shown().values().count(true)])
	ok("the library shows below only where there is somewhere to see it from", not run.below.visible, here())
	var back := true
	for p in [[13.0, 1.0], [8.0, 1.0], [4.0, 1.1]]:
		back = back and await walk(p[0], p[1])
	ok("the library is below again on the way home", run.below.visible and run.hall.visible)
	opened_at[0] = -99.0
	back = back and await walk(0.5, mid, 0.12, 20.0, func():
		if run.open > 0.9 and opened_at[0] < -50.0:
			opened_at[0] = here().x)
	back = back and await walk(-1.2, mid)
	ok("and home again through the door, which opened for you", back and opened_at[0] > 0.5, ["open from u =", snappedf(opened_at[0], 0.01), here()])
	await wait(1.5)
	ok("the door shuts behind you", run.open == 0.0 and not run.hall.visible, run.open)
	var now := shown()
	var lost: Array = tower.keys().filter(func(c): return is_instance_valid(c) and tower[c] and not now.get(c, false))
	ok("everything of the tower is seen again", not run.away and lost.is_empty(), lost.map(func(c): return str(c.name)))
	ok("one walk: no loading screen, the same room all the way", not loaded and get_tree().current_scene.get_instance_id() == scene_id if not Slot.grid(self) else not loaded)
	ok("no jump on the way and the floor stays level", jumps < 0.2 and off_floor < 0.02, [snappedf(jumps, 0.001), snappedf(off_floor, 0.001)])

# is where you are somewhere you may be?
func within_walls() -> bool:
	var q := here()
	return run.holds(me.pos) and q.y > 0.24 - 0.001 and q.y < run.W - 0.36 and q.x < run.L - 0.24

func edges() -> void:
	var worst := Vector2(9, -9)       # nearest the outer wall, farthest toward the library
	var out := []
	var u := 0.55
	var n := 0
	while u < run.L - 0.2:
		for side in [1.0, -1.0]:
			put(u, 1.05)
			await frames(2)
			await push(run.r * side, 0.9)
			var q := here()
			worst = Vector2(minf(worst.x, q.y), maxf(worst.y, q.y))
			if not within_walls() or absf(me.floor_y - run.floor_y) > 0.02:
				out.append([snappedf(u, 0.01), side, q])
		n += 1
		u += 0.29 if u < run.bay[0] else 0.55
	ok("pushing at the rail, the arches, the windows and both walls, you stay on the floor (%d places, both sides)" % n, out.is_empty(), [out.slice(0, 6), "z from %.2f to %.2f" % [worst.x, worst.y]])
	var far := []
	for z in [0.4, 0.8, 1.0, 1.2, 1.5]:
		put(run.L - 0.8, z)
		await frames(2)
		await push(run.f, 1.2)
		far.append(snappedf(here().x, 0.01))
	ok("you cannot walk into the stair or through the end wall", far.all(func(x): return x <= run.L - 0.24), far)
	# slantwise into every corner at your own end, the door open
	var corner := []
	for a in [-2.6, -2.0, -1.2, 1.2, 2.0, 2.6]:
		put(0.9, 1.0)
		await frames(2)
		await push(run.f.rotated(a), 1.2)
		if not (run.holds(me.pos) or here().x < 0.05):
			corner.append([a, here()])
		elif run.holds(me.pos) and here().x > 0.38 and not within_walls():
			corner.append([a, here()])
	ok("nor past the corners by your door", corner.is_empty(), corner)

# ---------------------------------------------------------------- nothing clips
func gather() -> void:
	if not tris.is_empty():
		return
	var inv: Transform3D = run.global_transform.affine_inverse()
	var found: Array = run.find_children("*", "GeometryInstance3D", true, false)
	for n in found:
		if run.below.is_ancestor_of(n) or n.has_meta("soft") or (n is MeshInstance3D and n.mesh is QuadMesh and n.material_override is ShaderMaterial):
			continue
		var mesh: Mesh = null
		var places: Array = []
		if n is MeshInstance3D:
			if n.mesh == null or not n.visible and n.get_parent() == run.hall:
				continue
			mesh = n.mesh
			places = [inv * n.global_transform]
		elif n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			for t: Transform3D in n.get_meta("places", []):
				places.append(inv * n.global_transform * t)
		if mesh == null:
			continue
		var leaf: bool = run.pivot.is_ancestor_of(n)
		for s in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix = a[Mesh.ARRAY_INDEX]
			if ix == null or ix.is_empty():
				ix = PackedInt32Array(range(v.size()))
			for t: Transform3D in places:
				for i in range(0, ix.size() - 2, 3):
					var tri := [t * v[ix[i]], t * v[ix[i + 1]], t * v[ix[i + 2]]]
					var lo: float = minf(tri[0].y, minf(tri[1].y, tri[2].y))
					var hi: float = maxf(tri[0].y, maxf(tri[1].y, tri[2].y))
					if hi < 0.06 or lo > 2.3:
						continue
					var id := tris.size()
					tris.append([tri[0], tri[1], tri[2], "%s %s" % [n.get_class(), ((tri[0] + tri[1] + tri[2]) / 3.0).snapped(Vector3.ONE * 0.01)], leaf])
					var from := floori(minf(tri[0].x, minf(tri[1].x, tri[2].x)) / 0.5 - 0.6)
					var to := floori(maxf(tri[0].x, maxf(tri[1].x, tri[2].x)) / 0.5 + 0.6)
					for b in range(maxi(from, -4), mini(to, 40) + 1):
						bins.get_or_add(b, []).append(id)

static func cut(poly: PackedVector3Array, y: float, keep: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := (a.y - y) * keep
		var db := (b.y - y) * keep
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out

# how near, across the floor, what stands between knee and brow comes to a spot: [metres, which piece]
func nearest(q: Vector2) -> Array:
	var best := 9.0
	var what := ""
	for id in bins.get(floori(q.x / 0.5), []):
		var t: Array = tris[id]
		if t[4]:
			continue      # the swinging leaf has its own clearance
		var poly := cut(cut(PackedVector3Array([t[0], t[1], t[2]]), 0.15, 1.0), 1.75, -1.0)
		if poly.is_empty():
			continue
		var flat := PackedVector2Array()
		for p in poly:
			flat.append(Vector2(p.x, p.z))
		var d := 9.0
		for i in flat.size():
			d = minf(d, Geometry2D.get_closest_point_to_segment(q, flat[i], flat[(i + 1) % flat.size()]).distance_to(q))
		if d < best:
			best = d
			what = t[3]
	return [best, what]

func clear() -> void:
	put(1.5, 1.0)
	await wait(1.2)
	gather()
	var tight := []
	var spots := 0
	var least := 9.0
	var u := 0.1
	while u < run.L:
		var z := 0.1
		while z < run.W:
			var p: Vector2 = run.plan(u, z)
			if run.holds(p) and me.collide(p).distance_to(p) < 0.001:
				spots += 1
				var n := nearest(Vector2(u, z))
				least = minf(least, n[0])
				if n[0] < EDGE:
					tight.append(["u %.2f z %.2f" % [u, z], snappedf(n[0], 0.01), n[1]])
			z += 0.08
		u += 0.08
	await frames(1)
	ok("nothing built comes within %.2f m of you anywhere you can stand (%d spots, %d triangles)" % [EDGE, spots, tris.size()], spots > 1200 and tight.is_empty(), [tight.size(), tight.slice(0, 12), "nearest %.2f" % least])
	var narrow := []
	u = 0.5
	while u < run.L - 0.4:      # a way through of at least 0.7 m for you and one beside you
		var run_len := 0.0
		var widest := 0.0
		var z := 0.0
		while z < run.W:
			var p: Vector2 = run.plan(u, z)
			run_len = run_len + 0.02 if me.collide(p).distance_to(p) < 0.001 else 0.0
			widest = maxf(widest, run_len)
			z += 0.02
		if widest + 2.0 * 0.26 < 0.7:
			narrow.append([snappedf(u, 0.01), snappedf(widest, 0.01)])
		u += 0.1
	ok("the walkway is at least 0.7 m wide all along", narrow.is_empty(), narrow.slice(0, 8))

# ---------------------------------------------------------------- what you can use
func aim(at: Vector3) -> void:
	var from := Vector3(me.pos.x, me.EYE + me.floor_y, me.pos.y)
	var d := at - from
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)

## the lamps alight, wherever you are: two with shadows at most, and few without
func lit() -> void:
	var worst := [0, 0, 0.0]
	var u := 0.6
	while u < run.L - 0.3:
		put(u, 1.0)
		await frames(3)
		var on: Array = run.find_children("*", "OmniLight3D", true, false).filter(func(l): return l.is_visible_in_tree() and l.light_energy > 0.01)
		var shaded := on.filter(func(l): return l.shadow_enabled).size()
		if on.size() > worst[0]:
			worst = [on.size(), maxi(shaded, worst[1]), u]
		else:
			worst[1] = maxi(shaded, worst[1])
		u += 0.8
	ok("at most 2 lamps with shadows and 10 alight in all, anywhere along it", worst[0] <= 10 and worst[0] >= 3 and worst[1] <= 2, "most %d alight at u %.1f, %d with shadows" % [worst[0], worst[2], worst[1]])

func uses() -> void:
	var stands := {"run:rail": [2.2, 1.4], "run:far": [run.L - 0.9, 1.0], "run:down": [run.run.doors.down.at * run.L, 0.8], "run:roof": [run.run.doors.roof.at * run.L, 0.8],
		"run:charms": [run.run.doors.charms.at * run.L, 0.9], "run:west": [run.run.doors.west.at * run.L, 0.9], "run:seat": [run.run.seat, 0.9]}
	for t in run.things:
		var s: Array = stands[t.id]
		put(s[0], s[1])
		await frames(3)
		aim(run.global_transform * (t.at as Vector3))
		await wait(0.4)
		ok("%s is seen and offered" % t.id, me.target == t.id and me.hint.text.contains(t.words), [me.target, me.hint.text])
		if t.id == "run:west" and not run.run.doors.west.has("closed"):
			# the West Wing door is the Great Stair's arch now (FWI-319): E takes you out of the hallway, so it is not pressed
			# here (the scene would go from under this check); it is a way out that leads back
			var door: Dictionary = load("res://scripts/castle.gd").door(run.run.doors.west.to)
			ok("run:west goes out to a built room that leads back", ResourceLoader.exists("res://scenes/wings/entrance-hall.tscn") and door.get("to", "") == "circle/run_west" and door.get("live", false), door.get("to", ""))
		elif t.id in ["run:rail", "run:charms", "run:west"]:
			room.speech.text = ""
			await tap(KEY_E)
			var want: String = run.run.rail if t.id == "run:rail" else run.run.doors[t.id.trim_prefix("run:")].closed
			ok("%s answers" % t.id, room.speech.text == want, room.speech.text)
		elif t.id == "run:seat":
			await tap(KEY_E)
			await wait(3.0)
			var eye: Vector3 = run.global_transform.affine_inverse() * me.position
			var near := 9.0
			for id in bins.get(floori(eye.x / 0.5), []):
				var tri: Array = tris[id]
				var p := Plane(tri[0], tri[1], tri[2])
				if p.normal.length() > 0.5:
					var hit = p.project(eye)
					if Geometry3D.ray_intersects_triangle(eye, (hit - eye).normalized(), tri[0], tri[1], tri[2]) != null:
						near = minf(near, eye.distance_to(hit))
					for k in 3:
						near = minf(near, Geometry3D.get_closest_point_to_segment(eye, tri[k], tri[(k + 1) % 3]).distance_to(eye))
			ok("you sit in the window seat, your eye clear of everything", me.hands.seat.get("id", "") == "run:seat" and near > 0.06 and eye.y > 0.9 and eye.y < 1.4, [me.hands.seat.get("id", ""), eye, snappedf(near, 0.01)])
			await tap(KEY_S)
			await wait(0.6)
			ok("a step gets you up, on the floor", me.hands.seat.is_empty() and within_walls() and absf(me.floor_y - run.floor_y) < 0.03, [here(), me.floor_y])
	ok("no use of the blue door is offered: it opens by itself", run.things.all(func(t): return not t.words.contains("blue")))

func arrivals() -> void:
	for ref in ["circle/run_far", "circle/run_down"]:
		put(-1.2, run.W / 2.0)
		await wait(1.5)
		room.get_viewport().set_meta("castle_arrive", ref)
		run._arrive()
		await wait(0.5)
		var d: String = load("res://scripts/castle.gd").door(ref).run
		var a: Array = run.run.doors[d].arrive
		var at := here()
		var ahead := Vector2(-sin(me.yaw), -cos(me.yaw))
		var open_ahead := range(1, 16).all(func(k): var p: Vector2 = me.pos + ahead * k * 0.1; return me.collide(p).distance_to(p) < 0.01)
		ok("arriving at %s: on its spot, facing home along open floor" % ref, at.distance_to(Vector2(a[0], a[1])) < 0.2 and open_ahead and ahead.dot(run.f) < -0.9 and run.hall.visible and not room.get_viewport().has_meta("castle_arrive"), [at, open_ahead])
	var far: Dictionary = load("res://scripts/castle.gd").door("entrance-hall/gallery")
	ok("the two ways down lead to built rooms that lead back", ResourceLoader.exists("res://scenes/wings/entrance-hall.tscn") and run.run.doors.far.to == "entrance-hall/gallery" and far.to == "circle/run_far" and load("res://scripts/castle.gd").door(run.run.doors.down.to).get("live", false) and load("res://scripts/castle.gd").door(run.run.doors.down.to).get("to", "").get_slice("/", 0) == "library-balcony" and load("res://scripts/castle.gd").door("library-balcony/bedroom").get("to", "") == "circle/run_down")      # down to the library, up its stair to the balcony, whose blue door comes back here

# ---------------------------------------------------------------- the two of them
func company() -> void:
	var folk = room.folk
	var tg = room.together
	var mid: float = run.W / 2.0
	for who in ["elenwe", "juniper"]:
		put(-1.2, mid, -1.0)
		await wait(1.0)
		folk.call_over(who)
		var g: Dictionary = folk.figures[who]
		ok("%s comes when asked" % who, g.mode == "coming", g.mode)
		var said := {}
		var nearest_ := [9.0]
		var strayed := [0]
		var watch := func():
			if g.mode == "hall":
				if tg.talking > 0.0 and tg.murmured != "":
					said[tg.murmured] = true
				if run.holds(g.at) and run.local(g.at).x > 0.8:
					var q: Vector2 = run.local(g.at)
					if q.y < 0.2 or q.y > run.W - 0.3 or q.x > run.L - 0.25:
						strayed[0] += 1
					nearest_[0] = minf(nearest_[0], g.at.distance_to(me.pos))
		await walk(1.0, mid, 0.12, 8.0, watch)
		for p in [[3.0, 1.0], [5.5, 1.0], [8.2, 1.0], [11.5, 1.0], [14.0, 1.0], [15.4, 1.0]]:
			await walk(p[0], p[1], 0.12, 12.0, watch)
			var t := 0.0
			while t < 12.0:      # stand and look: long enough for a word
				await frames(1)
				t += get_process_delta_time()
				watch.call()
		var behind: float = g.at.distance_to(me.pos)
		ok("%s walks the hallway with you" % who, g.mode == "hall" and run.holds(g.at) and behind < 2.2 and run.local(g.at).x > 12.0, [g.mode, run.local(g.at), snappedf(behind, 0.01)])
		ok("%s keeps to the floor and out of your face" % who, strayed[0] == 0 and nearest_[0] > 0.34 and absf(g.node.global_position.y - run.floor_y) < 0.25 and g.node.visible, [strayed[0], snappedf(nearest_[0], 0.01), g.node.global_position.y])
		var mine: Array = run.lines_of(who).map(func(l): return l.line)
		var heard: Array = mine.filter(func(l): return said.keys().any(func(s): return s.contains(tg.fill(who, l))))
		ok("%s remarks on the library, in her own lines" % who, heard.size() >= mine.size() - 1 and heard.size() >= 3 - int(who == "juniper"), ["%d of %d" % [heard.size(), mine.size()], said.keys()])
		for p in [[10.0, 1.0], [4.0, 1.0], [1.0, mid], [-1.3, mid]]:
			await walk(p[0], p[1], 0.12, 15.0, watch)
		var t := 0.0
		while t < 14.0 and (g.mode == "hall" or run.holds(g.at)):
			await frames(1)
			t += get_process_delta_time()
		ok("%s comes back into the tower after you" % who, g.mode in ["coming", "with_you"] and not run.holds(g.at), [g.mode, run.local(g.at)])
		folk.go_home(who)
		t = 0.0
		while t < 40.0 and g.mode != "home":
			await frames(1)
			t += get_process_delta_time()
		ok("%s goes home" % who, g.mode == "home", g.mode)
	# F in the hallway sends her back from there
	var g: Dictionary = folk.figures.elenwe
	put(-1.2, mid, -1.0)
	await wait(1.0)
	folk.call_over("elenwe")
	await walk(0.8, mid)
	await walk(4.0, 1.0)
	await wait(6.0)
	aim(g.node.global_position + Vector3.UP * 1.25)
	await wait(0.4)
	ok("looking at her there, you can talk or send her back", me.target == "run:who:elenwe" and me.hint.text.contains("send her back"), [me.target, me.hint.text, g.mode, run.local(g.at)])
	await tap(KEY_F)
	var t := 0.0
	while t < 60.0 and g.mode != "home":
		await frames(1)
		t += get_process_delta_time()
	ok("sent back, she walks home", g.mode == "home", [g.mode, run.local(g.at)])

func sounds() -> void:
	put(3.0, 1.0)
	await wait(2.0)
	var loops: Array = run.sounds.map(func(s): return s[0])
	var on: Array = loops.filter(func(p): return p.playing and not p.stream_paused)
	ok("from the rail the fire, the clock and the rain are heard from below", on.size() >= 4 and loops.all(func(p): return p.bus != &"Master"), on.map(func(p): return "%s %.0f %s" % [p.stream.resource_path.get_file(), p.volume_db, p.bus]))
	var fire: AudioStreamPlayer3D = run.sounds[0][0]
	var near := fire.volume_db
	put(11.0, 1.0)
	await wait(1.0)
	var mid := fire.volume_db
	put(15.8, 1.0)
	await wait(1.0)
	ok("they fade as the way closes in", near > mid and (fire.stream_paused or fire.volume_db < mid - 10.0), [near, mid, fire.volume_db, fire.stream_paused])
	var air: Node = null
	for n in room.find_children("*", "Node", true, false):
		if n.get_script() != null and n.get_script().resource_path.ends_with("room_air.gd"):
			air = n
	var before: int = air.steps
	await walk(13.0, 1.0)
	ok("your steps fall on boards there", air.steps > before and air.step.stream.resource_path.contains("footstep_fir"), [before, air.steps, air.step.stream.resource_path.get_file()])

# ---------------------------------------------------------------- pictures and the frame (with a window)
## [from u, y, z, toward u, y, z]
const VIEWS := [
	[-1.5, 1.62, 1.15, 0.4, 1.0, 0.8],      # the blue door from the den
	[0.7, 1.62, 1.2, 8.0, 1.0, 1.1],        # out along the rail
	[1.8, 1.62, 1.35, 6.0, -6.0, 6.5],      # down into the library
	[4.6, 1.62, 1.35, 0.5, -5.0, 8.0],      # back toward the hearth
	[4.4, 1.62, 0.95, 10.0, 1.3, 1.3],      # into the arches
	[8.3, 1.62, 0.8, 8.6, -2.0, 6.0],       # through an arch
	[9.6, 1.62, 0.9, 15.0, 1.2, 1.0],       # the narrow windows
	[12.3, 1.62, 1.35, 14.4, 0.7, -0.1],    # the window seat
	[13.2, 1.62, 1.3, 17.6, 1.2, 0.8],      # to the stair head
	[16.4, 1.62, 1.1, 19.5, -0.4, 1.0],     # down the stair
	[16.6, 1.62, 1.0, 8.0, 1.3, 1.1],       # looking home
	[3.2, 1.62, 1.1, 0.0, 1.2, 0.9],        # your door from outside
	[-1.1, 1.62, 0.95, 1.0, 1.2, 0.95],     # the door open, from the den
	[-0.75, 1.62, 1.55, 0.2, 0.9, 0.45],    # its hinge jamb, close
	[1.7, 1.62, 1.45, -0.4, 1.0, 0.7],      # the open door from the hallway
	[3.0, 1.62, 1.5, 6.0, -8.0, 4.2],       # straight down: the western stair and the sofas
	[-0.9, 1.62, 0.95, -4.5, 1.3, 0.95],    # the tower itself from the den, door shut behind you: what the tower costs alone
]

var eye: Camera3D
var canvas: SubViewport        # pictures are taken at the size you play at, whatever the window's cell
func frame_from(v: Array) -> void:
	if eye == null:
		eye = Camera3D.new()
		eye.fov = 68
		eye.near = 0.03
		eye.far = 60
		if canvas != null:
			canvas.add_child(eye)
		else:
			add_child(eye)
	eye.make_current()
	var u: float = v[0]
	me.pos = run.plan(u, clampf(v[2], 0.4, 1.5) if u > 0.4 else v[2])      # a picture from out over the rail is still taken from the gallery
	me.floor_y = run.floor_y
	me.position = run.world(u, v[1], v[2])
	eye.global_position = me.position
	eye.look_at(run.world(v[3], v[4], v[5]))
	me.rotation = eye.rotation
	me.yaw = eye.rotation.y      # the blue door opens for one who makes for it

func look(list: String) -> void:
	var out := "res://shots"
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var views: Array = VIEWS.duplicate()
	if list != "":
		views = Array(list.split(";", false)).map(func(p): return Array(p.split_floats(",")))
	me.set_process(false)
	me.hint.text = ""
	canvas = SubViewport.new()
	canvas.size = Vector2i(1280, 800)
	canvas.world_3d = get_viewport().find_world_3d()
	canvas.msaa_3d = Viewport.MSAA_4X
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	# --skies=hour,rain;hour,rain... takes the same views for each sky in one start (day, night, storm): hall_<sky>_NN.png
	var skies := []
	for a in Slot.args(self):
		if a.begins_with("--skies="):
			skies = Array(a.trim_prefix("--skies=").split(";", false)).map(func(p): return p.split_floats(","))
	for sk in (skies if not skies.is_empty() else [[]]):
		var tag := ""
		if not sk.is_empty():
			var sky = room.get_node("Sky")
			sky.run = false
			sky.hour = sk[0]
			sky.set_rain(int(sk[1]))
			sky._hour_targets()
			sky.snap()
			tag = "%d_%d_" % [int(sk[0]), int(sk[1])]
		for i in views.size():
			frame_from(views[i])
			await wait(1.6)
			await frames(3)
			if DisplayServer.get_name() == "headless":
				continue
			await RenderingServer.frame_post_draw
			canvas.get_texture().get_image().save_png("%s/hall_%s%02d.png" % [out, tag, i])
			print("LOOK hall_%s%02d from %s" % [tag, i, views[i]])

func perf() -> void:
	DebugFilm.interval = 0.0
	DebugFilm.set_process(false)
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	var vp := get_viewport()
	Settings.values.quality = 1
	for a in Slot.args(self):
		if a.begins_with("--quality="):
			Settings.values.quality = int(a.trim_prefix("--quality="))
	Settings.apply_quality(room)
	vp.scaling_3d_scale = clampf(1280.0 / get_window().size.x, 0.25, 2.0)
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	me.set_process(false)
	me.hint.text = ""
	var worst := 0.0
	var total := 0.0
	await wait(3.0)
	for i in VIEWS.size():
		frame_from(VIEWS[i])
		await wait(2.0)
		var c := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		await RenderingServer.frame_post_draw
		var t0 := Time.get_ticks_usec()
		for f in 120:
			await RenderingServer.frame_post_draw
			c[1] += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			c[2] += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			c[3] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			c[4] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			c[5] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		c[0] = (Time.get_ticks_usec() - t0) / 1000.0
		for k in 6:
			c[k] /= 120.0
		worst = maxf(worst, c[0])
		total += c[0]
		print("PERF view %d: frame %.2f ms (%.0f fps)  render cpu %.2f  gpu %.2f  draws %d (shadows %d)  triangles %d" % [i, c[0], 1000.0 / c[0], c[1], c[2], c[3], c[4], c[5]])
	print("PERF hallway at %s, 1280 wide: mean %.2f ms, dearest %.2f ms (%.0f fps)" % [Settings.values.quality, total / VIEWS.size(), worst, 1000.0 / worst])
	var count := 0
	var meshes := 0
	for n in run.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D else null)
		if mesh == null or n.is_queued_for_deletion() or not n.visible:
			continue
		meshes += 1
		for s in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			var ix = a[Mesh.ARRAY_INDEX]
			var many: int = (ix.size() if ix != null and not ix.is_empty() else a[Mesh.ARRAY_VERTEX].size()) / 3
			count += many * (n.multimesh.instance_count if n is MultiMeshInstance3D else 1)
	print("PERF the hallway and the library below: %d drawn pieces, %d triangles" % [meshes, count])
