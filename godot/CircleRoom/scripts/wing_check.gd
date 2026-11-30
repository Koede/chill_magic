extends Node
## A walking-and-using check for a wing room, with simulated key presses:
##   godot --path . res://scenes/wings/observatory.tscn -- --wingtest      (pictures go to shots/)

var bad := 0
var good_count := 0
var shots := true
@onready var room = get_parent()
@onready var me = room.player

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if good:
		good_count += 1
	else:
		bad += 1

func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func tap(k: Key) -> void:
	press(k, true)
	await frames(2)
	press(k, false)
	await frames(2)

func shot(n: String) -> void:
	await frames(4)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s_%s.png" % [room.id, n])

func aim_at(at: Vector3) -> void:
	var from := Vector3(me.pos.x, room.data.eye + me.height(me.pos), me.pos.y)
	var d := at - from
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)

# points on a thing worth looking at
func marks(i: int) -> Array:
	if room.data.kit != "tower":
		return [me.thing_pos(i)]
	var out := []
	var all := AABB()
	var first := true
	for m in me.meshes[i]:
		if not (m.is_visible_in_tree() or m.has_meta("aim_hidden")):
			continue
		var box: AABB = m.global_transform * m.mesh.get_aabb()
		all = box if first else all.merge(box)
		first = false
		out.append(box.get_center())
		var f: PackedVector3Array = m.mesh.get_faces()
		for j in range(0, f.size(), maxi(3, f.size() / 4 / 3 * 3)):
			out.append(m.global_transform * ((f[j] + f[j + 1] + f[j + 2]) / 3.0))
		if out.size() > 60:
			break
	if not first:
		out.push_front(all.get_center())
	return out

## walk somewhere (on cells you can really reach) from which E would use thing i
func find_spot(i: int) -> bool:
	var targets := marks(i)
	if targets.is_empty():
		return false
	var lv: int = room.data.ix[i].get("level", 0)
	me.level = lv
	var cells: Array = reach[lv]
	var c: Vector3 = targets[0]
	var near_ := cells.duplicate()
	near_.sort_custom(func(a, b): return absf(a.distance_to(Vector2(c.x, c.z)) - 1.3) < absf(b.distance_to(Vector2(c.x, c.z)) - 1.3))
	for j in mini(near_.size(), 500):
		var p: Vector2 = near_[j]
		if p.distance_to(Vector2(c.x, c.z)) > float(room.data.ix[i].range) + 1.5:
			continue
		me.pos = p
		me.floor_y = me.height(p)
		me._place()
		for k in (targets.size() if j < 40 else 1):
			aim_at(targets[k])
			me._place()
			me.force_update_transform()
			if me.look() == i:
				return true
	return false

var reach := []

## every cell you can walk to from the door (or from where each stair puts you)
func flood() -> void:
	var g: Dictionary = room.data.grid
	for lv in g.levels.size():
		var start := Vector2i(roundi((me.pos.x - g.x0) / g.cell), roundi((me.pos.y - g.z0) / g.cell))
		var seeds := [start]
		if lv > 0:
			seeds = []
			for t in room.data.ix:
				for s in t.steps:
					if int(s.level) == lv and s.has("cam"):
						var c: Array = s.cam[s.cam.size() - 1]
						seeds.append(Vector2i(roundi((c[1] - g.x0) / g.cell), roundi((c[3] - g.z0) / g.cell)))
		var seen := {}
		var todo := []
		for s in seeds:
			seen[s] = true
			todo.append(s)
		var out := []
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			var p := Vector2(g.x0 + c.x * g.cell, g.z0 + c.y * g.cell)
			if c.x % 3 == 0 and c.y % 3 == 0:
				out.append(p)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if not seen.has(n) and me.cell(g.x0 + n.x * g.cell, g.z0 + n.y * g.cell, lv):
					seen[n] = true
					todo.append(n)
		reach.append(out)

func settle() -> void:
	var waited := 0.0
	while not room.plays.is_empty() and waited < 20.0:
		await wait(0.25)
		waited += 0.25
	await frames(3)

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(1.5)
	await shot("00_start")
	var spawn: Vector2 = me.pos
	var yaw0: float = me.yaw
	flood()
	ok("there is floor to walk on", reach[0].size() > 40, reach.map(func(r): return r.size()))
	for i in 3:
		me.yaw = yaw0 + (i + 1) * PI / 2.0
		me.pitch = 0.05
		await shot("00_look%d" % (i + 1))
	me.yaw = yaw0
	me.pitch = 0.5
	await shot("00_up")
	# walking: the longest straight way from the door
	var best := 0.0
	var way := 0.0
	for i in 16:
		var a := i * TAU / 16.0
		var d := Vector2(-sin(a), -cos(a))
		var n := 0.0
		while n < 3.0 and me.cell(spawn.x + d.x * (n + 0.1), spawn.y + d.y * (n + 0.1), 0):
			n += 0.1
		if n > best:
			best = n
			way = a
	me.yaw = way
	me.pitch = -0.1
	me.pos = spawn
	press(KEY_W, true)
	await wait(0.6)
	press(KEY_W, false)
	await frames(3)
	ok("W walks forward", me.pos.distance_to(spawn) > minf(0.5, best * 0.5), me.pos.distance_to(spawn))
	press(KEY_W, true)
	press(KEY_SHIFT, true)
	await wait(5.0)
	press(KEY_W, false)
	press(KEY_SHIFT, false)
	await frames(3)
	ok("walls and furniture stop you", me.cell(me.pos.x, me.pos.y, 0), me.pos)
	await shot("00_wall")

	# use everything, as many times as it takes to go once round; what is locked is tried again afterwards
	# doors are tried last, since they take you out of the room
	var doors := []
	var todo := []
	for i in room.data.ix.size():
		var leads: bool = room.data.ix[i].steps.any(func(s): return s.events.any(func(e): return e.type == "go" and (e.to in room.ROOMS or e.to in room.EXITS.get(room.id, []))))
		if leads:
			doors.append(i)
		else:
			todo.append(i)
	var alike := {}     # a wall of drawers: a few are used in full, the rest only looked at
	for round_ in 2:
		var later := []
		if round_ == 1 and not todo.is_empty():
			# a way may have opened since the first look (the garden's salmonberries)
			reach = []
			me.level = 0
			me.pos = spawn
			flood()
		for i in todo:
			var t: Dictionary = room.data.ix[i]
			if t.steps.is_empty() or (room.extra != null and room.extra.has_method("owns") and room.extra.owns(i)):
				continue    # the room's own check tries those
			var name_ := "%02d %s" % [i, str(room.labels[i] if room.labels[i] != null else t.label)]
			if not me.usable(i):
				later.append(i)
				continue
			var found_ := find_spot(i)
			if not found_:
				if round_ == 0:
					later.append(i)
				else:
					ok("can be looked at: " + name_, false)
				continue
			await frames(2)
			alike[t.label] = alike.get(t.label, 0) + 1
			if alike[t.label] > 4:
				ok("can be looked at: " + name_, me.target == i)
				continue
			var n: int = mini(t.steps.size(), 12)
			var did := true
			var said := ""
			for k in n:
				if k > 0:
					if not me.usable(i):
						break
					if not find_spot(i):
						break
					await frames(2)
				if me.target != i:
					did = false
					break
				var before: int = room.log_events.size()
				var step_i: int = room.cursor[i]
				await tap(KEY_E)
				var step: Dictionary = t.steps[clampi(room.cursor[i] - 1, 0, t.steps.size() - 1)]
				await settle()
				var fired: int = room.log_events.size() - before
				var changed: bool = fired > 0 or not step.tracks.is_empty() or step.has("cam")
				did = did and room.cursor[i] != step_i and changed and fired >= step.events.size()
				if fired > 0:
					said = str(room.log_events[before].type)
				if room.panel.visible:
					did = did and room.page.text.length() > 10
					if k == 0:
						await shot("use%02d_page" % i)
					for p in room.pages.size() - 1:
						await tap(KEY_RIGHT)
					await tap(KEY_E)
					ok("page closes: " + name_, not room.panel.visible)
				if room.extra != null and me.held:
					if k == 0:
						await shot("use%02d_eye" % i)
					await tap(KEY_E)
					ok("looking away: " + name_, not me.held)
				if k == 0 or k == 3:
					await shot("use%02d_%d" % [i, k])
				if not me.seat.is_empty():
					ok("sits: " + name_, me.position.distance_to(Vector3(step.view.x, step.view.y, step.view.z)) < 0.2, me.position)
					press(KEY_S, true)
					await frames(3)
					press(KEY_S, false)
					await wait(0.8)
					ok("walking gets up: " + name_, me.seat.is_empty() and me.cell(me.pos.x, me.pos.y, me.level), me.pos)
					break
				if t.steps.size() <= 1:
					break
				if step.has("cam"):
					break
			ok("E uses: " + name_, did, [said, "%d uses" % n])
		todo = later
	for i in todo:
		if not room.data.ix[i].steps.is_empty() and not (room.extra != null and room.extra.has_method("seated_use")):
			print("SKIP (never offered) %02d %s" % [i, room.data.ix[i].label])
	me.level = 0
	me.pos = spawn
	me._stand_height()
	me.yaw = yaw0
	me.pitch = 0.1
	for key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_T, KEY_G]:
		var was: int = room.mood
		if not room.data.moods.any(func(m): return m.key == OS.get_keycode_string(key)):
			continue
		await tap(key)
		await wait(0.6)
		var has: String = room.data.moods[room.mood].key
		ok("mood key " + OS.get_keycode_string(key), has == OS.get_keycode_string(key), room.data.moods[room.mood].id)
		await shot("mood_" + str(room.data.moods[room.mood].id))
	if room.extra != null and room.extra.has_method("check"):
		await room.extra.check(self)
	print("FPS ", Engine.get_frames_per_second(), "  draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	# a door out of the room (or Backspace) takes you where it says
	var tree := get_tree()
	var id_: String = room.id
	var door: int = -1
	var want := "res://main.tscn"
	for i in doors:
		if me.usable(i) and find_spot(i):
			door = i
			var go: Array = room.data.ix[i].steps[0].events.filter(func(e): return e.type == "go")
			if go[0].to in room.ROOMS:
				want = "res://scenes/wings/%s.tscn" % go[0].to
			break
		ok("door can be looked at: " + str(room.data.ix[i].label), false)
	if not Slot.grid(self):
		await frames(2)
		if door >= 0:
			ok("door offers itself: " + str(room.labels[door]), me.target == door)
			await shot("door")
		reparent(tree.root)
		await tap(KEY_E if door >= 0 else KEY_BACKSPACE)
		await wait(4.0)
		var now: String = tree.current_scene.scene_file_path if tree.current_scene != null else ""
		ok("the door leads on" if door >= 0 else "Backspace returns to the circle room", now == want, now)
		if want != "res://main.tscn":
			await tap(KEY_BACKSPACE)
			await wait(4.0)
			ok("Backspace returns to the circle room", tree.current_scene.scene_file_path == "res://main.tscn")
	print("CHECK DONE %s: %d passed, %d failed" % [id_, good_count, bad])
	Slot.finish(self, bad)
