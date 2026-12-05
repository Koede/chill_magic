extends Node
## The whole circle room, looked over for a person to judge: one of nine passes of the 3 x 3 room sweep.
##   xvfb-run godot --path . -- --sweeptest --pass=<0..8> [--sky=hour,rain] [--out=<folder>] [--photos=0]
## The reachable floor is split 3 x 3 and every pass stands once in each ninth (nudged differently per pass) and
## photographs eight ways round at eye height (starting at a different angle per pass), up at the ceiling and down at
## the floor in three of them, then lets the clock run (sped up) and photographs every two game seconds while the
## companions move. Nine passes at nine skies over the same room: an issue seen by more of them is more certain.
## Beside the pictures, shots.json lists for each one where it was taken, what the prompt at the bottom said, how long
## the frame took, and where Elenwë and Juniper stood; folk.json follows them through the watch.
## Nothing here passes or fails: a person (or a reviewer) reads the pictures.

var room
var me
var out := "res://shots/sweep"
var cell := 4
var log_ := []
var folk_log := []
var n := 0

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func arg(name_: String) -> String:
	for a in Slot.args(self):
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return ""

func folk_at() -> Dictionary:
	var d := {}
	if room.folk == null:
		return d
	for who in room.folk.figures:
		var f: Dictionary = room.folk.figures[who]
		var at: Vector2 = f.get("at", Vector2())
		d[who] = {"x": snappedf(at.x, 0.01), "z": snappedf(at.y, 0.01), "mode": str(f.get("mode", "")), "clear": me.clear_at(at)}
	return d

func shot(tag: String) -> void:
	var t0 := Time.get_ticks_usec()
	await frames(3)
	var ms := (Time.get_ticks_usec() - t0) / 3000.0
	var img := get_viewport().get_texture().get_image()
	n += 1
	var file := "%02d_%s.png" % [n, tag]
	img.save_png(out + "/" + file)
	log_.append({"file": file, "x": snappedf(me.pos.x, 0.01), "z": snappedf(me.pos.y, 0.01), "yaw": snappedf(rad_to_deg(me.yaw), 1),
		"pitch": snappedf(rad_to_deg(me.pitch), 1), "prompt": me.hint.text, "frame_ms": snappedf(ms, 0.1), "folk": folk_at()})

func stand(p: Vector2, yaw: float, pitch: float) -> void:
	me.pos = p
	me.yaw = yaw
	me.pitch = pitch
	await frames(4)

func _ready() -> void:
	room = get_parent()
	me = room.player
	cell = int(arg("--pass=")) if arg("--pass=") != "" else 0
	if arg("--out=") != "":
		out = arg("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await wait(2.0)
	var sky = room.get_node("Sky")
	var hour := 22.0
	var rain := 0
	if arg("--sky=") != "":
		var v := arg("--sky=").split_floats(",")
		hour = v[0]
		rain = int(v[1])
	sky.run = false
	sky.hour = hour
	sky.set_rain(rain)
	sky._hour_targets()
	sky.snap()
	# the reachable floor, every 20 cm (not the hallway beyond the blue door)
	var pts: Array[Vector2] = []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in range(-60, 61):
		for j in range(-60, 61):
			var p := Vector2(i, j) * 0.2
			if me.run != null and me.run.holds(p):
				continue
			if me.clear_at(p):
				pts.append(p)
				lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
				hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	# only the floor you can walk to from where you came in: pockets behind furniture or inside walls are left out
	var start: Vector2 = me.pos
	var seen := {}
	var all := {}
	for p in pts:
		all[Vector2i(roundi(p.x * 5.0), roundi(p.y * 5.0))] = p
	var first := Vector2i(roundi(start.x * 5.0), roundi(start.y * 5.0))
	var best0 := first
	for k in all:
		if Vector2(k - first).length() < Vector2(best0 - first).length() or not all.has(best0):
			best0 = k
	var todo: Array[Vector2i] = [best0]
	seen[best0] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if all.has(q) and not seen.has(q) and me.collide(all[q]).distance_to(all[q]) < 0.02:
				seen[q] = true
				todo.append(q)
	var cut := pts.size()
	var walk: Array[Vector2] = []
	lo = Vector2(INF, INF)
	hi = Vector2(-INF, -INF)
	for k in seen:
		var p: Vector2 = all[k]
		walk.append(p)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var floor_file := FileAccess.open(out + "/floor.json", FileAccess.WRITE)
	floor_file.store_string(JSON.stringify({"clear": pts.map(func(p): return [p.x, p.y]), "reachable": walk.map(func(p): return [p.x, p.y]), "spawn": [start.x, start.y]}))
	floor_file.close()
	pts = walk
	print("SWEEP floor: %d clear points, %d reachable from the way in" % [cut, pts.size()])
	var size := (hi - lo) / 3.0
	var info := {"pass": cell, "hour": hour, "rain": rain, "mood": sky.mood(), "room_lo": [lo.x, lo.y], "room_hi": [hi.x, hi.y], "floor_points": pts.size()}
	print("SWEEP pass %d: %s" % [cell, JSON.stringify(info)])
	# the whole room, every pass: one spot in each ninth, nudged differently each pass, and the turn started at a different angle
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + cell
	var spots: Array[Vector2] = []
	for cz in 3:
		for cx in 3:
			var want: Vector2 = lo + Vector2((cx + rng.randf_range(0.25, 0.75)) * size.x, (cz + rng.randf_range(0.25, 0.75)) * size.y)
			var best := Vector2(INF, INF)
			for p in pts:
				if p.distance_to(want) < best.distance_to(want):
					best = p
			if best.x != INF and spots.all(func(q): return q.distance_to(best) > 0.4):
				spots.append(best)
	var turn := cell * 5.0
	for s in spots.size():
		var p := spots[s]
		for k in 8:
			await stand(p, deg_to_rad(turn + k * 45.0), 0.0)
			await shot("n%d_y%03d" % [s, int(turn + k * 45)])
		if s % 3 == cell % 3:
			await stand(p, deg_to_rad(turn), deg_to_rad(75.0))
			await shot("n%d_up" % s)
			await stand(p, deg_to_rad(turn), deg_to_rad(-70.0))
			await shot("n%d_down" % s)
	# the clock running: companions stroll, light changes
	if not spots.is_empty():
		await stand(spots[0], 0.0, 0.0)
		sky.run = true
		var t := 0.0
		for k in 10:
			# turn toward whichever companion is nearer, to see them move
			var f := folk_at()
			var near := Vector2(INF, INF)
			for who in f:
				var q := Vector2(float(f[who].x), float(f[who].z))
				if q.distance_to(me.pos) < near.distance_to(me.pos):
					near = q
			if near.x != INF and near.distance_to(me.pos) > 0.3:
				var d: Vector2 = near - me.pos
				me.yaw = atan2(-d.x, -d.y)
				me.pitch = deg_to_rad(-12.0)
			await shot("watch%02d" % k)
			folk_log.append({"t": t, "folk": f, "hour": sky.hour})
			await wait(2.0)
			t += 2.0
	var file := FileAccess.open(out + "/shots.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"info": info, "shots": log_, "folk": folk_log}, "  "))
	file.close()
	print("SWEEP DONE cell %d: %d pictures" % [cell, n])
	Slot.finish(self, 0)
