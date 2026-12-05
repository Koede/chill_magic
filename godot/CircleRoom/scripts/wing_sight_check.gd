extends Node
## Every wing room: a prompt needs its thing on screen with nothing solid between, and your eye stays out of walls.
##   godot --headless --path . res://scenes/wings/<room>.tscn -- --wingsighttest --room=<room>
## Prints, per room: the solid pieces gathered, how much floor you can still walk to (eye kept 20 cm off any surface)
## against how much the floor plan says, the clearance at the way in, and how many of 16 turns at the start show a prompt.

var STRIDE := 6

func frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _ready() -> void:
	var room = get_parent()
	var me = room.player
	await frames(30)
	var S = me.sight
	var bad := []
	var sp: Dictionary = room.data.spawn
	var eye_start := Vector3(me.pos.x, room.data.eye + me.floor_y, me.pos.y)
	print("WINGSIGHT %s: the way in moved %.2f m from the recorded spot and turned %.0f degrees; the eye is now %.2f m from the nearest surface, %.1f m of open view ahead" % [room.id, me.pos.distance_to(Vector2(sp.x, sp.z)), rad_to_deg(absf(angle_difference(me.yaw, sp.yaw))), S.nearest(eye_start, 2.0)[0] if S != null else -1.0, me._free_ahead(me.pos, me.yaw) if S != null else -1.0])
	if S == null or S.faces < 200:
		bad.append("sight mesh missing or tiny: %s" % [S.faces if S != null else -1])
	var g: Dictionary = room.data.grid
	var open_cells := 0
	for l in g.levels:
		open_cells += (l.cells as String).count("1")
	STRIDE = 2 if open_cells < 12000 else 6      # a small room wants a finer look (16 cm), a big one 48 cm
	# the floor you can walk to from the way in, with and without the eye kept clear
	var out := {}
	for with_sight in [false, true]:
		var total := 0
		for lv in g.levels.size():
			me.level = lv
			var cells := {}      # every 6th cell each way (about 0.5 m): enough to tell what the clearance closes off
			for j in range(0, int(g.nz), STRIDE):
				for i in range(0, int(g.nx), STRIDE):
					if g.levels[lv].cells[j * int(g.nx) + i] == "1":
						cells[Vector2i(i, j)] = true
			if cells.is_empty():
				continue
			var start: Vector2i = cells.keys()[0]
			if lv == 0:
				var s: Dictionary = room.data.spawn
				var best := 1e9
				for c in cells.keys():
					var d := Vector2(g.x0 + c.x * g.cell, g.z0 + c.y * g.cell).distance_to(Vector2(s.x, s.z))
					if d < best:
						best = d
						start = c
			var seen := {start: true}
			var todo: Array = [start]
			while not todo.is_empty():
				var c: Vector2i = todo.pop_back()
				for d in [Vector2i(STRIDE, 0), Vector2i(-STRIDE, 0), Vector2i(0, STRIDE), Vector2i(0, -STRIDE)]:
					var q: Vector2i = c + d
					if seen.has(q) or not cells.has(q):
						continue
					var a := Vector2(g.x0 + c.x * g.cell, g.z0 + c.y * g.cell)
					var b := Vector2(g.x0 + q.x * g.cell, g.z0 + q.y * g.cell)
					if with_sight and S != null and S.tri != null:
						var y: float = room.data.eye + float(g.levels[lv].y)
						var r: Vector3 = S.step(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y))
						if Vector2(r.x, r.z).distance_to(b) > 0.01:
							continue
					seen[q] = true
					todo.append(q)
			total += seen.size()
		out[with_sight] = total
	me.level = 0
	var share := float(out[true]) / maxf(1.0, float(out[false]))
	print("WINGSIGHT %s: %d faces; walkable %d cells of %d (%.0f%%)" % [room.id, S.faces if S != null else 0, out[true], out[false], share * 100.0])
	if share < 0.5:
		bad.append("the eye clearance closes off over half the floor (%.0f%%)" % (share * 100.0))
	# the way in: how near a surface is your eye, and does the first view show a prompt out of sight
	me.pos = Vector2(room.data.spawn.x, room.data.spawn.z)
	me.floor_y = me.height(me.pos)
	var near: float = S.nearest(Vector3(me.pos.x, room.data.eye + me.floor_y, me.pos.y), 1.0)[0] if S != null else 9.0
	print("WINGSIGHT %s: at the way in your eye is %.2f m from the nearest surface" % [room.id, near])
	# a thing behind a solid floor or wall: stand under the gallery and look up at the lute (dining hall), or through the stair to the doors
	if room.id == "dining-hall":
		var lute: int = -1
		for i in room.data.ix.size():
			if str(room.labels[i]) == "wake the lute":
				lute = i
		if lute >= 0:
			var from := Vector2(14.9, 2.5)
			me.level = 0
			me.pos = from
			me.floor_y = me.height(from)
			var d: Vector3 = me.thing_pos(lute) - Vector3(from.x, room.data.eye + me.floor_y, from.y)
			me.yaw = atan2(-d.x, -d.z)
			me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			me._place()
			for mode in ["sight", "none"]:
				me.sight = S if mode == "sight" else null
				await frames(3)
				print("WINGSIGHT dining-hall: standing under the gallery and looking up at the lute, ", mode, ": prompt '", room.hint.text if room.hint.visible else "", "'")
			me.sight = S
	# 16 turns at 3 spots (the way in, and two more inside the room): how many show a prompt, with the view check and without
	var spots: Array[Vector2] = [me.pos]
	var lv0: String = g.levels[0].cells
	var picks := 0
	for j in range(0, int(g.nz), 9):
		for i in range(0, int(g.nx), 9):
			if lv0[j * int(g.nx) + i] == "1" and picks < 400:
				picks += 1
				if picks % 130 == 1:
					spots.append(Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell))
	var shown := {}
	for mode in ["sight", "none"]:
		me.sight = S if mode == "sight" else null
		var n := 0
		for p in spots:
			me.pos = p
			me.floor_y = me.height(p)
			for k in 16:
				me.yaw = TAU * k / 16.0
				me.pitch = 0.0
				me._place()
				await frames(2)
				if room.hint.visible and room.hint.text != "":
					n += 1
		shown[mode] = n
	me.sight = S
	print("WINGSIGHT %s: prompts shown in %d of %d views with the view check, %d without" % [room.id, shown.sight, spots.size() * 16, shown.none])
	# the sweep's own pictures (shots.json from scripts/wing_sweep.gd): stand where each was taken and see what the prompt says now
	var replay := ""
	for a in Slot.args(self):
		if a.begins_with("--replay="):
			replay = a.trim_prefix("--replay=")
	if Slot.has(self, "--nosight"):      # the same walk with the view check off, to see what it changes
		me.sight = null
	if replay != "" and FileAccess.file_exists(replay):
		var rec: Array = JSON.parse_string(FileAccess.get_file_as_string(replay)).shots
		var had := 0
		var gone := 0
		var kept := 0
		var fresh := 0
		var gone_text := {}
		var tight := 0
		var tight_at := {}
		for s in rec:
			me.level = int(s.level)
			me.pos = Vector2(s.x, s.z)
			me.floor_y = me.height(me.pos)
			me.yaw = deg_to_rad(s.yaw)
			me.pitch = deg_to_rad(s.pitch)
			me._place()
			await frames(2)
			var now: String = room.hint.text if room.hint.visible else ""
			if S != null and S.nearest(me.global_position, 0.3)[0] < 0.2:
				tight += 1
				tight_at[Vector2(snappedf(s.x, 0.1), snappedf(s.z, 0.1))] = true
			var was: String = str(s.prompt)
			if was != "":
				had += 1
				if now == "":
					gone += 1
					gone_text[was] = gone_text.get(was, 0) + 1
				else:
					kept += 1
			elif now != "":
				fresh += 1
		print("WINGSIGHT %s replay %s: %d of %d pictures had a prompt; now %d still do, %d no longer do, %d new" % [room.id, replay.get_base_dir().get_file(), had, rec.size(), kept, gone, fresh])
		print("WINGSIGHT %s replay: %d of %d pictures were taken with the eye within 20 cm of a surface (%d places)" % [room.id, tight, rec.size(), tight_at.size()])
		# can a player walk to those places? straight from the way in, in 4 cm steps, through the room's own collision and the eye clearance
		for at in tight_at:
			me.level = 0
			me.pos = Vector2(sp.x, sp.z)
			me.floor_y = me.height(me.pos)
			for k in 400:
				var d: Vector2 = at - me.pos
				if d.length() < 0.04:
					break
				me.walk_to(me.pos + d.normalized() * 0.04)
			var stopped: float = me.pos.distance_to(at)
			print("WINGSIGHT %s: walking straight from the way in toward (%.1f, %.1f), where the eye was inside a surface: you stop %.2f m short, eye %.2f m from the nearest surface" % [room.id, at.x, at.y, stopped, S.nearest(Vector3(me.pos.x, room.data.eye + me.floor_y, me.pos.y), 1.0)[0]])
		var top := gone_text.keys()
		top.sort_custom(func(a, b): return gone_text[a] > gone_text[b])
		for k in top.slice(0, 6):
			print("WINGSIGHT   gone x%d: %s" % [gone_text[k], k])
	for b in bad:
		print("WINGSIGHT FAIL %s: %s" % [room.id, b])
	print("WINGSIGHT DONE %s %s" % [room.id, "FAIL" if not bad.is_empty() else "ok"])
	Slot.finish(self, 1 if not bad.is_empty() else 0)
