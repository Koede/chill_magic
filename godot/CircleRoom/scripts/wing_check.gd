extends Node
const CastleS := preload("res://scripts/castle.gd")
## A walking-and-using check for a wing room, with simulated key presses:
##   godot --path . res://scenes/wings/observatory.tscn -- --wingtest      (pictures go to shots/)
## and, with --wingcliptest, the clip and trap check further down.

var bad := 0
var good_count := 0
var shots := true
@onready var room = get_parent()
@onready var me = room.player

## fewer_draws.gd: a joined piece that is hidden or moved is out of its big mesh, and draws itself when it is seen again
func _drawn_together() -> void:
	var fewer := room.get_node_or_null("FewerDraws")
	if fewer == null or fewer._pieces.size() < 2:
		return
	var was: int = fewer._pieces.size()
	var p: Array = fewer._pieces[0]
	var n: MeshInstance3D = p[0]
	var mesh: ArrayMesh = fewer._groups[p[1]].mesh
	var size := mesh.get_faces().size()
	n.visible = false
	var gone: bool = fewer._pieces.size() == was - 1 and not n.has_meta("joined_up")
	n.visible = true
	var q: Array = fewer._pieces[0]
	var moved: MeshInstance3D = q[0]
	var home := moved.position
	moved.position.y += 0.01
	for i in fewer._pieces.size() / fewer.PER_FRAME + 2:
		await get_tree().process_frame
	ok("a joined piece that changes is drawn by itself again", gone and not n.has_meta("joined_up") and not moved.has_meta("joined_up") and mesh.get_faces().size() == size,
		[gone, was, fewer._pieces.size()])
	moved.position = home

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(about))
	Slot.result(self, what, good)
	if good:
		good_count += 1
	else:
		bad += 1

var keys := {}         # held down by the check

func press(k: Key, down: bool) -> void:
	if down:
		keys[k] = keys.get(k, false)     # true once the press has been seen
	else:
		keys.erase(k)
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

# Another game window taking the keyboard makes Godot let go of every key (it did, intermittently, in the four-window grid:
# W "did not move" you in the garden, and a stand-up never came, leaving the next uses with nothing to do). Hold on.
func _process(_dt: float) -> void:
	for k in keys:
		if Slot.down(self, k):
			keys[k] = true
		elif keys[k]:
			keys[k] = false
			var e := InputEventKey.new()
			e.physical_keycode = k
			e.keycode = k
			e.pressed = true
			Slot.send(self, e)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

## A mouse button, pressed and let go, as a test sends it (wing_walk.gd answers the press).
func click(button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		Slot.send(self, e)
		await frames(2)

## The first plain thing (a single step) of a room is used with the mouse alone: a click does what E does (wing_walk.gd).
var mouse_i := -1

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
	var from := Vector3(me.pos.x, room.data.eye + me.height(me.pos) + me._style_eye(), me.pos.y)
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

## the room's style may move your eye where you now stand (a duck under a beam, a soft floor: style.gd eye_offset),
## easing over a few frames after find_spot() put you there: once it has settled, aim at thing i again if need be
func steady(i: int) -> void:
	if room.style == null or me.target == i:
		return
	for k in 6:
		await frames(8)
		if me.target == i:
			return
		var targets := marks(i)
		for t in targets.slice(0, 40):
			aim_at(t)
			me._place()
			me.force_update_transform()
			if me.look() == i:
				break
	await frames(2)

var reach := []

## where a stair you walk (no film of it) sets you on an upper floor
func landings(lv: int) -> Array:
	return room.extra.landings(lv) if room.extra != null and room.extra.has_method("landings") else []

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
			for p in landings(lv):
				seeds.append(Vector2i(roundi((p.x - g.x0) / g.cell), roundi((p.y - g.z0) / g.cell)))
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
	if Slot.has(self, "--wingcliptest"):
		await clips()
		return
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
	await wait(0.9)      # (you gather pace: gait.gd)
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
	await _drawn_together()
	await shot("00_wall")

	# use everything, as many times as it takes to go once round; what is locked is tried again afterwards
	# doors are tried last, since they take you out of the room
	var doors := []
	var todo := []
	for i in room.data.ix.size():
		var leads: bool = room.data.ix[i].steps.any(func(s): return s.events.any(func(e): return e.type == "go" and (e.to in room.ROOMS or e.to == "rooftops" or CastleS.room(str(e.to)).get("scene", "").begins_with("res://scenes/") and not CastleS.room(str(e.to)).get("scene", "").begins_with("res://scenes/wings/") or e.to in room.EXITS.get(room.id, []))))
		if leads:
			doors.append(i)
		else:
			todo.append(i)
	for i in todo:
		var ti: Dictionary = room.data.ix[i]
		if ti.steps.size() == 1 and ti.steps[0].get("mode", "") != "sit" and me.usable(i) and not (room.extra != null and room.extra.has_method("owns") and room.extra.owns(i)):
			mouse_i = i
			break
	var alike := {}     # a wall of drawers: a few are used in full, the rest only looked at
	for round_ in 2:
		var later := []
		if round_ == 1 and not todo.is_empty():
			# a way may have opened since the first look (the garden's salmonberries), or may need opening again after the
			# first round shut it (the Dining Hall's curtain)
			if room.extra != null and room.extra.has_method("open_ways"):
				await room.extra.open_ways(self)
			reach = []
			me.level = 0
			me.pos = spawn
			flood()
		for i in todo:
			var t: Dictionary = room.data.ix[i]
			if t.steps.is_empty() or (room.extra != null and room.extra.has_method("owns") and room.extra.owns(i)):
				continue    # the room's own check tries those
			if room.extra != null and room.extra.has_method("checked_elsewhere") and room.extra.checked_elsewhere(i):
				continue    # a stair's landings: its own check walks them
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
			await steady(i)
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
					await steady(i)
				if me.target != i:
					did = false
					break
				var before: int = room.log_events.size()
				var step_i: int = room.cursor[i]
				if i == mouse_i and k == 0:
					await click()
				else:
					await tap(KEY_E)
				var step: Dictionary = t.steps[clampi(room.cursor[i] - 1, 0, t.steps.size() - 1)]
				await settle()
				var fired: int = room.log_events.size() - before
				var changed: bool = fired > 0 or not step.tracks.is_empty() or step.has("cam")
				did = did and room.cursor[i] != step_i and changed and fired >= step.events.size()
				if i == mouse_i and k == 0:
					ok("a click uses: " + name_, did)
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
					var seat_at := Vector3(step.view.x, step.view.y, step.view.z)
					var glide := 0.0      # the eye glides to the seat: from across a big hall that takes a moment
					while glide < 2.0 and me.position.distance_to(seat_at) >= 0.2:
						await get_tree().process_frame
						glide += get_process_delta_time()
					ok("sits: " + name_, me.position.distance_to(seat_at) < 0.2, me.position)
					# walking only gets you up once the sitting has begun (half a second of its film, wing_walk.gd); with photos
					# on, the film's time runs in small fixed steps, so wait for that rather than for the clock (the slow walk
					# on Forest's PC pressed S too early and every other seat after it seemed dead)
					var w8 := 0.0
					while not me.ride.is_empty() and me.ride.play.t <= 0.55 and w8 < 5.0:
						await frames(1)
						w8 += 1.0 / 60.0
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
	await quick_seats()
	if room.extra != null and room.extra.has_method("check"):
		await room.extra.check(self)
	# a controller: the right stick turns your head, the left one walks
	var was_yaw: float = me.yaw
	me._step_clear()
	for axis in [[JOY_AXIS_RIGHT_X, 1.0], [JOY_AXIS_RIGHT_X, 0.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis[0]
		e.axis_value = axis[1]
		Slot.send(self, e)
		await wait(0.3)
	ok("the controller's right stick looks round", absf(wrapf(me.yaw - was_yaw, -PI, PI)) > 0.1, me.yaw - was_yaw)
	var from: Vector2 = me.pos
	var moved := 0.0
	for k in 4:
		for v in [-1.0, 0.0]:
			var e := InputEventJoypadMotion.new()
			e.axis = JOY_AXIS_LEFT_Y
			e.axis_value = v
			Slot.send(self, e)
			await wait(0.3)
		moved = maxf(moved, me.pos.distance_to(from))
		me.yaw += PI / 2.0
	ok("the controller's left stick walks", moved > 0.2, moved)
	# the mouse look: nothing on screen sits in its way, and the settings screen hands the look back
	var eaters := Slot.mouse_eaters(room)
	ok("no words or cards on screen eat the mouse look", eaters.is_empty(), str(eaters))
	# Esc: a page first, then the settings screen
	var menu = room.get_node("Extras").get_child(1)
	room.read(["a page"])
	await tap(KEY_ESCAPE)
	ok("Esc closes a page and no more", not room.panel.visible and not menu.open)
	await tap(KEY_ESCAPE)
	ok("Esc opens the settings screen", menu.open)
	var stood: Vector2 = me.pos
	press(KEY_W, true)
	await wait(0.3)
	press(KEY_W, false)
	ok("the room hears no keys meanwhile", me.pos == stood)
	await tap(KEY_ESCAPE)
	ok("Esc closes it again", not menu.open)
	ok("closing it gives the look back to the mouse", menu.mouse_was == Input.MOUSE_MODE_CAPTURED)
	await tap(KEY_M)
	ok("M turns the sound off", Settings.values.mute)
	await tap(KEY_M)
	ok("M turns it on again", not Settings.values.mute)
	print("FPS ", Engine.get_frames_per_second(), "  draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	# a door out of the room (or Backspace) takes you where it says
	var tree := get_tree()
	var id_: String = room.id
	var scene: String = room.scene_file_path
	var had: Array = room.journal.duplicate()
	var secret: bool = not room.secrets.is_empty()
	var left: Dictionary = room.extra.left() if room.extra != null and room.extra.has_method("left") else {}
	var door: int = -1
	var want := "res://main.tscn"
	for i in doors:
		if me.usable(i) and find_spot(i):
			door = i
			var go: Array = room.data.ix[i].steps[0].events.filter(func(e): return e.type == "go")
			if go[0].to in room.ROOMS:
				want = "res://scenes/wings/%s.tscn" % go[0].to
			elif go[0].to == "rooftops":      # the Moonwell Pavilion's Moon Bridge
				want = "res://scenes/rooftops.tscn"
			elif str(CastleS.room(str(go[0].to)).get("scene", "")).begins_with("res://scenes/"):      # a scene room of its own (Corvain's gate to the forest)
				want = str(CastleS.room(str(go[0].to)).scene)
			break
		ok("door can be looked at: " + str(room.data.ix[i].label), false)
	if not Slot.grid(self):
		await frames(2)
		if door >= 0:
			await steady(door)
			ok("door offers itself: " + str(room.labels[door]), me.target == door)
			await shot("door")
		reparent(tree.root)
		var there := func(path: String) -> bool: return tree.current_scene != null and tree.current_scene.scene_file_path == path
		await tap(KEY_E if door >= 0 else KEY_BACKSPACE)
		await Loading.wait_for(there.bind(want))
		await wait(4.0)
		var now: String = tree.current_scene.scene_file_path if tree.current_scene != null else ""
		ok("the door leads on" if door >= 0 else "Backspace returns to the circle room", now == want, now)
		if want != "res://main.tscn" and not want.begins_with("res://scenes/forest"):      # the forest has no Backspace home
			await tap(KEY_BACKSPACE)
			await Loading.wait_for(there.bind("res://main.tscn"))
			await wait(4.0)
			ok("Backspace returns to the circle room", there.call("res://main.tscn"))
		# what a room remembers: go back in and look
		if left.is_empty() and not had.is_empty() and scene != "":
			Slot.change_scene(self, scene)
			await Loading.wait_for(there.bind(scene))
			await wait(1.0)
			room = tree.current_scene
			ok("the room remembers its journal and secrets", room.journal == had and (room.secrets.size() > 0) == secret, [room.journal.size(), room.secrets.size()])
		if not left.is_empty():
			Slot.change_scene(self, scene)
			await Loading.wait_for(there.bind(scene))
			await wait(1.0)
			room = tree.current_scene
			me = room.player
			room.extra.remembered(self, left)
	print("CHECK DONE %s: %d passed, %d failed" % [id_, good_count, bad])
	Slot.finish(self, bad)

# ---------------------------------------------------------------- clips and traps
## Clips and traps in a wing room, measured and photographed (pictures go to shots/clip/):
##   grid_run.py --scene res://scenes/wings/<room>.tscn -- --wingcliptest --room=<room>
## It walks every cell you can reach, sits on every seat and moves every moving part, against the room's real triangles:
## does the eye pass into something, do you stand in something solid, is the floor where your feet are, do moving parts
## go through still ones, and can you always walk away again.
##   --out=<folder>              where the pictures go
##   --survey                    also photograph the room from every place you can stand
##   --look=x,y,z,tx,ty,tz;...   only take these pictures (from, towards), with --mood=<n> if wanted, after --use=<n>,...

const EYE := 0.08          # the near plane's corner, at 70 degrees and 16:9, is 7 cm from the eye
const NOTICE := 3          # cells; fewer is a grazed corner of the collision grid
## looked at and meant to be, with the reason
const KNOWN := {
	"observatory": {
		"moving part: n266 (Turn the orrery’s dial (now:) through n238": "the dial is a band let into the orrery's drum, turning about the drum's own middle",
		"moving part: n278 (Turn the orrery’s dial (now:) through n277": "the chart unrolls off its own roller",
	},
	"greenhouse": {"moving part: n932 (Winch the hanging garden dow) through n931": "the winch's handle is fixed to its own drum"},
	"potion-lab": {"moving part: n435 (Grind something in the morta) through n434": "the pestle grinds in its own mortar"},
}

var space: PhysicsDirectSpaceState3D
var bodies := {}           # RID -> node name
var seen := []             # per level: Vector2i -> true, every cell you can walk to
var out := "res://shots/clip"
func photo(n: String, from: Vector3, at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var c := Camera3D.new()
	c.fov = room.data.fov
	c.near = 0.04
	c.far = 200.0
	add_child(c)
	c.global_position = from
	if from.distance_to(at) > 0.01:
		var d := (at - from).normalized()
		c.look_at(at, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	c.make_current()
	room.ui.visible = false
	await frames(3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(800, int(800.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.save_jpg("%s/%s_%s.jpg" % [out, room.id, n.validate_filename().replace(" ", "_")], 0.85)
	me.make_current()
	c.queue_free()
	room.ui.visible = true

# --- the room's triangles, for asking about

func solid(m: Material) -> bool:
	if m is BaseMaterial3D:
		return m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and not m.resource_name.begins_with("fx_")
	if m is ShaderMaterial and m.shader != null and m.shader.resource_path.ends_with("grain.gdshader"):
		return true      # painted timber laid in the world (the Entrance Hall's stair): solid wood
	return m == null

func _bodies(n: Node) -> void:
	if n == self or n == me:
		return
	if n is MeshInstance3D and n.mesh != null and (n.is_visible_in_tree() or opened(n)) and not n.has_meta("soft"):
		var faces := PackedVector3Array()
		for s in n.mesh.get_surface_count():
			if n.mesh is ArrayMesh and n.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			if not solid(n.get_active_material(s)):
				continue
			var a: Array = n.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
				for i in a[Mesh.ARRAY_INDEX]:
					faces.append(v[i])
			else:
				faces.append_array(v)
		_body(str(n.name), faces, n.global_transform, leafy(n))
	elif n is MultiMeshInstance3D and n.multimesh != null and not n.has_meta("soft"):
		var f: PackedVector3Array = n.multimesh.mesh.get_faces()
		for i in n.multimesh.instance_count:
			_body(str(n.get_parent().name) + "#", f.duplicate(), n.global_transform * n.multimesh.get_instance_transform(i), true)
	for c in n.get_children():
		_bodies(c)

## hidden until a use opens the way to it (the library's nook, behind its bookcase): as solid as the rest once you can
## stand there
var opened_ := {}
func opened(n: Node3D) -> bool:
	if opened_.is_empty():
		for t in room.data.ix:
			for s in t.steps:
				if s.has("grid"):
					for tr in s.tracks:
						if tr.k[0][11] < 0.5 and tr.k[-1][11] > 0.5 and room.nodes.has(tr.n):
							opened_[room.nodes[tr.n]] = true
		opened_[self] = true
	var at: Node = n
	while at != null and at != room:
		if opened_.has(at):
			return true
		if at is Node3D and not at.visible:
			return false
		at = at.get_parent()
	return false

## leaves, fronds and grass: cut-out cards and scattered copies. You may brush through them, though not with your eye.
func leafy(n: MeshInstance3D) -> bool:
	if n.has_meta("leafy"):
		return true
	for s in n.mesh.get_surface_count():
		var m := n.get_active_material(s)
		if m is BaseMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			return true
	return false

func _body(name_: String, faces: PackedVector3Array, t: Transform3D, soft := false) -> void:
	if faces.is_empty():
		return
	for i in faces.size():
		faces[i] = t * faces[i]
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var b := StaticBody3D.new()
	b.collision_layer = 2 if soft else 1
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.add_child(cs)
	add_child(b)
	bodies[b.get_rid()] = name_

func touching(shape: Shape3D, at: Vector3, mask := 3) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = mask
	q.shape = shape
	q.transform = Transform3D(Basis(), at)
	var list := []
	for h in space.intersect_shape(q, 16):
		if bodies.has(h.rid):
			list.append(bodies[h.rid])
	return list

func ray(a: Vector3, b: Vector3, mask := 3) -> Dictionary:
	if a.distance_to(b) < 0.0005:
		return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	q.hit_back_faces = true
	var h := space.intersect_ray(q)
	if not h.is_empty():
		h["node"] = bodies.get(h.rid, "?")
	return h

# --- where you can walk

func flood_cells(lv: int, from: Array) -> Dictionary:
	var did := {}
	var todo := from.duplicate()
	for s in from:
		did[s] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			var p := place(n)
			if not did.has(n) and me.cell(p.x, p.y, lv):
				did[n] = true
				todo.append(n)
	return did

func place(c: Vector2i) -> Vector2:
	var g: Dictionary = room.data.grid
	return Vector2(g.x0 + c.x * g.cell, g.z0 + c.y * g.cell)

func at_cell(p: Vector2) -> Vector2i:
	var g: Dictionary = room.data.grid
	return Vector2i(roundi((p.x - g.x0) / g.cell), roundi((p.y - g.z0) / g.cell))

func ground(p: Vector2, lv: int) -> float:
	var was: int = me.level
	me.level = lv
	var h: float = me.height(p)
	me.level = was
	return h

## every floor a use can leave behind, laid over each other
func union() -> Array:
	var out := []
	var raw: Array = room.get_meta("raw_cells") if Slot.has(self, "--bake") and room.has_meta("raw_cells") else room.data.grid.levels.map(func(l): return l.cells)
	for lv in raw.size():
		var b: PackedByteArray = raw[lv].to_ascii_buffer()
		for t in room.data.ix:
			for s in t.steps:
				if s.has("grid"):
					var o: PackedByteArray = s.get("raw_grid", s.grid)[lv].to_ascii_buffer() if Slot.has(self, "--bake") else s.grid[lv].to_ascii_buffer()
					for i in mini(b.size(), o.size()):
						if o[i] == 49:
							b[i] = 49
		out.append(b.get_string_from_ascii())
	return out

var start_cell := Vector2i()

func floor_cells() -> void:
	seen = []
	start_cell = at_cell(me.pos)
	var was: Array = room.data.grid.levels.map(func(l): return l.cells)
	var all := union()
	for lv in all.size():
		room.data.grid.levels[lv].cells = all[lv]
	for lv in room.data.grid.levels.size():
		var from := []
		if lv == 0:
			from = [at_cell(me.pos)]
		else:
			for t in room.data.ix:
				for s in t.steps:
					if int(s.level) == lv and s.has("cam"):
						var c: Array = s.cam[-1]
						if me.cell(c[1], c[3], lv):
							from.append(at_cell(Vector2(c[1], c[3])))
			for p in landings(lv):
				from.append(at_cell(p))
		seen.append(flood_cells(lv, from))
	for lv in was.size():
		room.data.grid.levels[lv].cells = was[lv]

func clips() -> void:
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await wait(1.5)
	for a in Slot.args(self):
		if a.begins_with("--mood="):
			for i in a.trim_prefix("--mood=").split_floats(","):      # an hour, then a weather
				room.set_mood(int(i), true)
			await wait(0.5)
	if Slot.has(self, "--perf") or Slot.has(self, "--perf=split"):
		await perf()
		Slot.finish(self, 0)
		return
	for a in Slot.args(self):
		if a.begins_with("--dark="):       # with these lights out: --dark=n1390,...
			for n in a.trim_prefix("--dark=").split(","):
				room.lights[n].visible = false
		if a.begins_with("--use="):        # work these things first, one after another: --use=81,91
			for i in a.trim_prefix("--use=").split_floats(","):
				room.use(int(i))
				await settle()
				room.close_page()
	for a in Slot.args(self):
		if a.begins_with("--look="):
			var n := 0
			for p in a.trim_prefix("--look=").split(";", false):
				var v := p.split_floats(",")
				await photo("look%02d" % n, Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
				n += 1
			Slot.finish(self, 0)
			return
	print("COST triangles drawn ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"  draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	floor_cells()
	if Slot.has(self, "--survey"):
		await survey()
	_bodies(room)
	space = room.get_world_3d().direct_space_state
	await get_tree().physics_frame
	await get_tree().physics_frame
	await walked()
	if Slot.has(self, "--bake"):
		Slot.finish(self, 0)
		return
	await moving()
	await seats()
	ways_out()
	print("CLIPS DONE %s: %d passed, %d failed, %d meshes, floor %s" % [room.id, good_count, bad, bodies.size(), seen.map(func(s): return s.size())])
	Slot.finish(self, bad)

func survey() -> void:
	var gap := int(ceil((2.6 if room.id == "garden" else 1.9 if room.id == "library" else 1.4) / room.data.grid.cell))
	var n := 0
	for lv in seen.size():
		for c in seen[lv]:
			if posmod(c.x, gap) != gap / 2 or posmod(c.y, gap) != gap / 2:
				continue
			var p := place(c)
			var eye := Vector3(p.x, ground(p, lv) + room.data.eye, p.y)
			var turn := 0.0 if (c.x / gap + c.y / gap) % 2 == 0 else PI / 4.0
			for k in 4:
				var a := turn + k * PI / 2.0
				await photo("s%d_%03d_%d" % [lv, n, k], eye, eye + Vector3(sin(a), -0.12, cos(a)))
			print("SURVEY %d at (%.2f, %.2f) level %d" % [n, p.x, p.y, lv])
			n += 1

# hits grouped by what was hit, each told once with a picture
func tell(what: String, hits: Dictionary, least := NOTICE) -> void:
	var n := 0
	var names: Array = hits.keys()
	names.sort_custom(func(a, b): return hits[a].size() > hits[b].size())
	for h in names:
		if hits[h].size() < least or KNOWN.get(room.id, {}).has("%s: %s" % [what, h]):
			continue
		n += 1
		var e: Array = hits[h][hits[h].size() / 2]
		print("CLIP %s: %s, %d places, e.g. %s -> %s" % [what, h, hits[h].size(), e[0], e[1]])
		if n <= 24:
			await photo("%s_%s" % [what, h], e[0], e[1])
	ok("%s: %s" % [room.id, what], n == 0, "%d things" % n)

func middle(h: String, from: Vector3) -> Vector3:
	var node = room.nodes.get(h)
	if not node is MeshInstance3D or node.mesh == null:
		return from + Vector3(0.01, -1, 0)
	var box: AABB = node.global_transform * node.mesh.get_aabb()
	var p := from.clamp(box.position, box.end)
	return p if p.distance_to(from) > 0.05 else box.get_center()

func note(hits: Dictionary, h: String, from: Vector3, at: Vector3) -> void:
	if not hits.has(h):
		hits[h] = []
	hits[h].append([from, at])

## nodes that a use moves or hides: where they stand is the use's business, not the floor's
func movers(opening_only := false) -> Dictionary:
	var out := {}
	for t in room.data.ix:
		for s in t.steps:
			if opening_only and not t.steps.any(func(x): return x.has("grid")):
				continue
			for tr in s.tracks:
				if room.nodes.has(tr.n) and not opened_.has(room.nodes[tr.n]):
					out.merge(family(room.nodes[tr.n]))
	return out

func walked() -> void:
	var eye_hits := {}
	var body_hits := {}
	var floor_hits := {}
	var ball := SphereShape3D.new()
	ball.radius = EYE
	var cap := CapsuleShape3D.new()
	cap.radius = 0.12
	cap.height = 0.9
	var moving_ := movers()
	var opens := movers(true)      # doors and bookcases that open a way: where they stand shut is still floor
	var shut := []           # per level: cell indices to take off the floor (--bake)
	var raw: Array = room.get_meta("raw_cells") if room.has_meta("raw_cells") else room.data.grid.levels.map(func(l): return l.cells)
	for lv in seen.size():
		var bad_cells := {}
		for c in seen[lv]:
			# a cell only a use opens (a door swung back, a bush pushed aside) may hold that use's moving part while it is
			# still shut, as you cannot stand there yet; anything else in it is a clip
			var base: bool = raw[lv][c.y * int(room.data.grid.nx) + c.x] == "1"
			var p := place(c)
			var y := ground(p, lv)
			var eye := Vector3(p.x, y + room.data.eye, p.y)
			var told := {}
			for dy in [0.0, -0.16, -0.3]:       # standing up starts lower; leaves only count at eye height
				for h in touching(ball, eye + Vector3(0, dy, 0), 3 if dy == 0.0 else 1):
					if not told.has(h) and ((base and not opens.has(h)) or not moving_.has(h)):
						told[h] = true
						note(eye_hits, h, eye, middle(h, eye))
						bad_cells[c] = true
			for h in touching(cap, Vector3(p.x, y + 0.85, p.y), 1):
				if (base and not opens.has(h)) or not moving_.has(h):
					note(body_hits, h, eye + Vector3(0.0, 0.3, 0.0), middle(h, Vector3(p.x, y + 0.85, p.y)))
					bad_cells[c] = true
			var down := ray(eye, eye - Vector3(0, room.data.eye + 0.6, 0), 1)
			if down.is_empty():
				note(floor_hits, "nothing underfoot", eye, eye - Vector3(0.3, 1.6, 0.3))
			elif down.position.y > y + 0.2 and ((base and not opens.has(down.node)) or not moving_.has(down.node)):
				note(floor_hits, "standing in " + down.node, eye, down.position + Vector3(0.1, 0, 0.1))
				bad_cells[c] = true
			elif down.position.y < y - 0.12:
				note(floor_hits, "floating over " + down.node, eye, down.position + Vector3(0.1, 0, 0.1))
		shut.append(bad_cells)
	if Slot.has(self, "--bake"):
		bake(shut)
		return
	await tell("eye goes into", eye_hits)
	await tell("body goes into", body_hits)
	await tell("floor", floor_hits)

## write model/wings/<room>_keep.json: the cells to take off the web room's floor, and the pockets that leaves cut off
func bake(shut: Array) -> void:
	var g: Dictionary = room.data.grid
	var levels := []
	var raw: Array = room.get_meta("raw_cells") if room.has_meta("raw_cells") else g.levels.map(func(l): return l.cells)
	var union_ := union()
	for lv in seen.size():
		var b: PackedByteArray = union_[lv].to_ascii_buffer()
		for c in shut[lv]:
			b[c.y * int(g.nx) + c.x] = 48
		# what can still be reached from where you come in (the door, or the top of each stair)
		g.levels[lv].cells = b.get_string_from_ascii()
		var from := []
		if lv == 0:
			from.append(start_cell)
		for t in room.data.ix:
			for s in t.steps:
				if int(s.get("level", 0)) == lv and s.has("cam"):
					var e: Array = s.cam[-1]
					if me.cell(e[1], e[3], lv):
						from.append(at_cell(Vector2(e[1], e[3])))
				if s.has("view") and s.mode == "sit" and lv == int(s.get("level", 0)):
					pass
		if lv > 0:
			for p in landings(lv):
				from.append(at_cell(p))
		# a thing used from a place (the library's teapot nook) must keep somewhere to stand within reach
		if room.data.kit != "tower":
			for t in room.data.ix:
				if int(t.get("level", 0)) != lv or not t.has("pos") or t.steps.is_empty():
					continue
				var at := Vector2(t.pos[0], t.pos[2])
				var up: float = g.levels[lv].y + room.data.eye - float(t.pos[1])
				var reach_ := sqrt(maxf(0.0, float(t.range) * float(t.range) - up * up)) - 0.1
				var near_cells: Array = seen[lv].keys().filter(func(c): return place(c).distance_to(at) < reach_)
				if not near_cells.is_empty() and near_cells.all(func(c): return shut[lv].has(c)):
					for c in near_cells:
						shut[lv].erase(c)
						b[c.y * int(g.nx) + c.x] = 49
					g.levels[lv].cells = b.get_string_from_ascii()
					print("BAKE level %d: %d cells kept open to reach %s" % [lv, near_cells.size(), t.label])
		var still := flood_cells(lv, from)
		# A larger piece the blocked cells have cut off (a gazebo, a stair top) is a real place: open the fewest blocked
		# cells that join it back on. Small pockets are only gaps behind furniture, and go.
		var cut := {}
		for c in seen[lv]:
			if not shut[lv].has(c) and not still.has(c):
				cut[c] = true
		var pockets := []
		var done := {}
		for c in cut:
			if done.has(c):
				continue
			var piece := {c: true}
			var todo := [c]
			done[c] = true
			while not todo.is_empty():
				var q: Vector2i = todo.pop_back()
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = q + d
					if cut.has(n) and not done.has(n):
						done[n] = true
						piece[n] = true
						todo.append(n)
			pockets.append(piece)
		var reopened := 0
		for piece in pockets:
			if piece.size() < 40:
				continue
			# breadth-first through blocked cells, from the piece to anywhere already reachable
			var prev := {}
			var todo: Array = piece.keys()
			for c in todo:
				prev[c] = c
			var hit := Vector2i(-1, -1)
			var i := 0
			while i < todo.size() and hit.x < 0:
				var q: Vector2i = todo[i]
				i += 1
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = q + d
					if prev.has(n) or not seen[lv].has(n):
						continue
					prev[n] = q
					if still.has(n):
						hit = n
						break
					if shut[lv].has(n):
						todo.append(n)
			while hit.x >= 0 and prev[hit] != hit:
				if shut[lv].has(hit):
					shut[lv].erase(hit)
					reopened += 1
				hit = prev[hit]
			for c in piece:
				still[c] = true
		if reopened > 0:
			print("BAKE level %d: %d blocked cells opened again to keep places joined" % [lv, reopened])
		var cells := []
		for c in seen[lv]:
			if shut[lv].has(c) or not still.has(c):
				cells.append(c.y * int(g.nx) + c.x)
		cells.sort()
		levels.append(cells)
		g.levels[lv].cells = raw[lv]
		print("BAKE level %d: %d of %d cells off (%d in something, %d cut off)" % [lv, cells.size(), seen[lv].size(), shut[lv].size(), cells.size() - shut[lv].size()])
	var f := FileAccess.open("res://model/wings/%s_keep.json" % room.id, FileAccess.WRITE)
	f.store_string(JSON.stringify({"room": room.id, "nx": int(g.nx), "made_by": "wing_check.gd --wingcliptest --bake", "levels": levels}))
	f.close()

# --- things that move: sweep some of each one's corners along its way and see what they cross

func corners(n: Node3D) -> PackedVector3Array:
	var list := PackedVector3Array()
	var all: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		all.append(n)
	for m in all:
		if m.mesh == null or m.mesh.get_surface_count() == 0 or m.has_meta("soft") or not solid(m.get_active_material(0)):
			continue
		var f: PackedVector3Array = m.mesh.get_faces()
		var back: Transform3D = n.global_transform.affine_inverse() * m.global_transform
		for i in range(0, f.size(), maxi(1, f.size() / 60)):
			list.append(back * f[i])
	return list

func family(n: Node) -> Dictionary:
	var own := {str(n.name): true}
	for m in n.find_children("*", "MeshInstance3D", true, false):
		own[str(m.name)] = true
	return own

func sweep(hits: Dictionary, what: String, own: Dictionary, last: PackedVector3Array, now: PackedVector3Array) -> void:
	for j in mini(last.size(), now.size()):
		var h := ray(last[j], now[j])
		# a corner sliding along what it rests on (a cushion on the rug) only touches it
		if not h.is_empty() and not own.has(h.node) and h.position.distance_to(last[j]) > 0.005:
			var side: Vector3 = (me.position - h.position) * Vector3(1, 0, 1)
			note(hits, "%s through %s" % [what, h.node], h.position + side.limit_length(1.3) + Vector3(0, 0.4, 0), h.position)

func key_at(keys: Array, t: float) -> Array:
	var i := 0
	while i < keys.size() - 1 and keys[i + 1][0] <= t:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[mini(i + 1, keys.size() - 1)]
	var w := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0) if b[0] > a[0] else 0.0
	var q := Quaternion(a[4], a[5], a[6], a[7]).normalized().slerp(Quaternion(b[4], b[5], b[6], b[7]).normalized(), w)
	var out := []
	for j in 12:
		out.append(lerpf(a[j], b[j], w))
	out[4] = q.x
	out[5] = q.y
	out[6] = q.z
	out[7] = q.w
	return out

func moving() -> void:
	var hits := {}
	for i in room.data.ix.size():
		for s in room.data.ix[i].steps:
			var own := {}        # what moves in this use may touch itself
			for tr in s.tracks:
				if room.nodes.has(tr.n):
					own.merge(family(room.nodes[tr.n]))
			if room.extra != null and room.extra.has_method("steps_aside"):
				for n in room.extra.steps_aside(i):
					own[str(n.name)] = true
			# every piece of the use moves together, as it does in play (the winch's chains ride on the ring they hang)
			var parts := []
			var times := {}
			for tr in s.tracks:
				var n = room.nodes.get(tr.n)
				if n is Node3D:
					parts.append({"tr": tr, "n": n, "was": n.transform, "c": corners(n), "last": PackedVector3Array()})
					for k in tr.k:
						times[k[0]] = true
			var order := times.keys()
			order.sort()
			for at in order:
				for p in parts:
					var k := key_at(p.tr.k, at)
					p.shown = k[8] >= 0.01 and k[11] >= 0.5
					if p.shown:
						p.n.transform = Transform3D(Basis(Quaternion(k[4], k[5], k[6], k[7]).normalized()) * Basis.from_scale(Vector3(k[8], k[9], k[10])), Vector3(k[1], k[2], k[3]))
				for p in parts:
					if not p.shown:
						p.last = PackedVector3Array()
						continue
					var now := PackedVector3Array()
					for q in p.c:
						now.append(p.n.global_transform * q)
					sweep(hits, "%s (%s)" % [p.tr.n, str(room.data.ix[i].label).left(28)], own, p.last, now)
					p.last = now
			for p in parts:
				p.n.transform = p.was
	for s in room.spins:
		var n: Node3D = s.n
		var c := corners(n)
		if c.is_empty():
			continue
		var own := family(n)
		var last := PackedVector3Array()
		var q0: Quaternion = n.quaternion
		for k in 61:
			n.quaternion = (Quaternion(s.axis, TAU * k / 60.0) * q0).normalized()
			var now := PackedVector3Array()
			for p in c:
				now.append(n.global_transform * p)
			sweep(hits, "%s (turning)" % s.id, own, last, now)
			last = now
		n.quaternion = q0
	for id in room.sways:
		var n = room.nodes.get(id)
		if not n is Node3D:
			continue
		var c := corners(n)
		var own := family(n)
		var was: Transform3D = n.transform
		var last := PackedVector3Array()
		for k in room.sways[id].k:
			n.transform = Transform3D(Basis(Quaternion(k[3], k[4], k[5], k[6]).normalized()) * Basis.from_scale(Vector3(k[7], k[8], k[9])), Vector3(k[0], k[1], k[2]))
			var now := PackedVector3Array()
			for p in c:
				now.append(n.global_transform * p)
			sweep(hits, "%s (swaying)" % id, own, last, now)
			last = now
		n.transform = was
	await tell("moving part", hits, 2)

# --- sitting down, getting up and being left somewhere

func spot_for(i: int) -> bool:
	var t: Dictionary = room.data.ix[i]
	var marks := []
	if room.data.kit == "tower":
		for m in me.meshes[i]:
			if m.is_visible_in_tree() or m.has_meta("aim_hidden"):
				marks.append((m.global_transform * m.mesh.get_aabb()).get_center())
	else:
		marks = [me.thing_pos(i)]
	if marks.is_empty():
		return false
	var lv: int = t.get("level", 0)
	me.level = lv
	var c: Vector3 = marks[0]
	var flat := Vector2(c.x, c.z)
	var near_: Array = seen[lv].keys().map(func(k): return place(k))
	near_ = near_.filter(func(p): return p.distance_to(flat) < float(t.range) + 1.0)
	near_.sort_custom(func(a, b): return absf(a.distance_to(flat) - 1.2) < absf(b.distance_to(flat) - 1.2))
	for j in range(0, near_.size(), 5):
		me.pos = near_[j]
		me.floor_y = me.height(me.pos)
		for at in marks.slice(0, 12):
			var d: Vector3 = at - Vector3(me.pos.x, room.data.eye + me.height(me.pos) + me._style_eye(), me.pos.y)
			me.yaw = atan2(-d.x, -d.z)
			me.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)
			me._place()
			me.force_update_transform()
			if me.look() == i:
				return true
	return false

func free_to_walk(what: String) -> void:
	var from: Vector2 = me.pos
	var far_ := 0.0
	var y: float = me.yaw
	for k in 4:
		me.yaw = y + k * PI / 2.0
		press(KEY_W, true)
		await wait(0.4)
		press(KEY_W, false)
		await frames(2)
		far_ = maxf(far_, me.pos.distance_to(from))
	ok("you can walk away: " + what, far_ > 0.25 and me.seat.is_empty(), "%s moved %.2f" % [from, far_])
	if far_ <= 0.25:
		await photo("stuck_" + what.left(24), Vector3(from.x, room.data.eye + 0.6, from.y), Vector3(from.x, 0.4, from.y + 0.01))

## A player sits and gets straight up again with E, seat after seat (found on the slow walk on Forest's PC, 5 Dec 2026:
## after getting up, the next seats in the Library did nothing for a while). Every seat must answer E at once.
func quick_seats() -> void:
	var n := 0
	for i in room.data.ix.size():
		var t: Dictionary = room.data.ix[i]
		if t.steps.is_empty() or t.steps[0].get("mode", "") != "sit" or not room.enabled[i] or n >= 5:
			continue
		if not find_spot(i):
			continue
		n += 1
		await frames(2)
		await steady(i)
		var aimed: int = me.target
		await tap(KEY_E)
		await wait(1.0)
		ok("E sits you down at once: %s (%d)" % [t.label, i], not me.seat.is_empty(), "aimed at %d, seat %s, plays %d" % [aimed, me.seat.get("i", -1), room.plays.size()])
		await tap(KEY_E)
		await wait(0.4)
		ok("E gets you up again: %s (%d)" % [t.label, i], me.seat.is_empty(), me.seat.get("i", -1))
		me.stand()      # (if it failed, so the next seat starts standing)

func seats() -> void:
	var ball := SphereShape3D.new()
	ball.radius = EYE
	var hits := {}
	for i in room.data.ix.size():
		var t: Dictionary = room.data.ix[i]
		var k := -1
		for j in t.steps.size():
			if t.steps[j].has("cam") and t.steps[j].mode != "eye":
				k = j
				break
		if k < 0:
			continue
		for s in t.steps:
			if s.has("cam") and s.mode == "walk":
				var end: Array = s.cam[-1]
				# the film may end a hair off the floor's edge: the room steps you onto the nearest floor (wing_walk.gd)
				var near_floor := false
				for j in 25:
					var p := Vector2(end[1], end[3]) + Vector2.from_angle(j * TAU / 24.0) * (0.0 if j == 24 else 0.25)
					near_floor = near_floor or me.cell(p.x, p.y, int(s.level))
				ok("the way ends on floor: " + str(t.label), near_floor, [end[1], end[2], end[3]])
		room.enabled[i] = true
		room.labels[i] = t.steps[k].label
		if not spot_for(i):
			print("NOTE no place found to use %s" % t.label)
			continue
		var back: Vector2 = me.pos
		room.cursor[i] = k
		room.use(i)
		var waited := 0.0
		while (room.busy(i) or not me.ride.is_empty()) and waited < 25.0:
			await frames(1)
			waited += 1.0 / 30.0
			for h in touching(ball, me.position):
				note(hits, "%s, into %s" % [str(t.label).left(30), h], me.position, me.position - me.global_basis.z)
		if not me.seat.is_empty():
			await photo("sat_%02d" % i, me.position, me.position - me.global_basis.z)
			press(KEY_S, true)
			await frames(3)
			press(KEY_S, false)
			await wait(0.6)
			ok("getting up puts you on floor: " + str(t.label), me.seat.is_empty() and me.cell(me.pos.x, me.pos.y, me.level), [back, me.pos])
			me.stand()
		await free_to_walk(str(t.label))
		room.plays.clear()
		me.ride = {}
	await tell("sitting", hits, 2)

## places that close over you: a use that changes the floor while you stand on it
func ways_out() -> void:
	for i in room.data.ix.size():
		for s in room.data.ix[i].steps:
			if not s.has("grid"):
				continue
			var g: Dictionary = room.data.grid
			for lv in s.grid.size():
				var shut := []
				for c in seen[lv]:
					if s.grid[lv][c.y * int(g.nx) + c.x] != "1":
						shut.append(place(c))
				if shut.is_empty():
					continue
				var was: String = g.levels[lv].cells
				me.level = lv
				var caught := 0
				for p in shut:
					g.levels[lv].cells = was
					me.pos = p
					var play := {"i": -1, "k": 0, "step": {"dur": 0.0, "events": [], "tracks": [], "lights": [], "labels": {}, "enabled": {}, "grid": s.grid}, "t": 0.0, "e": 0, "was_labels": {}, "was_enabled": {}, "lights": {}}
					room._step_play(play, 0.1)
					if not me.cell(me.pos.x, me.pos.y, lv):
						caught += 1
				g.levels[lv].cells = was
				ok("the floor closing leaves you free: " + str(room.data.ix[i].label), caught == 0, "%d cells close, %d catch you, e.g. %s" % [shut.size(), caught, shut[0]])

## --perf: what a frame costs from a few fixed places (the door, looking four ways, and the middle of the room), at
## 1280x800's worth of pixels on Medium (--quality=0..2 to change): the whole frame by the wall clock (no vsync, no
## photographs, real speed), the scripts' share of it, the renderer's CPU and GPU time, draw calls (those for shadows
## apart) and triangles, each averaged over 90 frames. --perf=split also turns one thing off at a time in the dearest view.
const PERF := ["frame", "scripts", "cpu", "gpu", "draws", "shadow draws", "triangles"]
var perf_eye: Camera3D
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
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var s: Dictionary = room.data.spawn
	var views := []
	for k in 4:
		views.append([Vector3(s.x, room.data.eye, s.z), s.yaw + k * PI / 2.0])
	var g: Dictionary = room.data.grid
	var mid := Vector2(g.x0 + g.nx * g.cell / 2.0, g.z0 + g.nz * g.cell / 2.0)
	views.append([Vector3(mid.x, room.data.eye, mid.y), s.yaw])
	perf_eye = Camera3D.new()      # its own: the observatory's telescope takes yours
	perf_eye.fov = room.data.fov
	perf_eye.near = 0.04
	perf_eye.far = 200.0
	add_child(perf_eye)
	perf_eye.make_current()
	var total := PackedFloat64Array([0, 0, 0, 0, 0, 0, 0])
	var worst := 0.0
	var dear := 0
	await wait(2.0)
	for v in views.size():
		var sum := await cost(views[v], vp)
		for i in 7:
			total[i] += sum[i] / views.size()
		if sum[0] > worst:
			worst = sum[0]
			dear = v
		print("PERF view (%.1f, %.1f) yaw %.2f: %s" % [views[v][0].x, views[v][0].z, views[v][1], costs(sum)])
	print("PERF %s mean: %s, dearest view %.2f ms" % [room.id, costs(total), worst])
	if Slot.has(self, "--perf=split"):
		await restless()
		var v: Array = views[dear]
		print("PERF split, all on: ", costs(await cost(v, vp)))
		var lights: Array = room.lights.values()
		var shadowed := lights.filter(func(l): return l.shadow_enabled)
		for l in shadowed:
			l.shadow_enabled = false
		print("PERF split, no shadows: ", costs(await cost(v, vp)))
		for l in shadowed:
			l.shadow_enabled = true
			for o in shadowed:
				o.shadow_enabled = o == l
			print("PERF split, only the shadow of %s: %s" % [l.get_parent().name, costs(await cost(v, vp))])
		for l in shadowed:
			l.shadow_enabled = true
		var shown := lights.filter(func(l): return l.visible)
		for l in shown:
			l.visible = false
		print("PERF split, no lights: ", costs(await cost(v, vp)))
		for l in shown:
			l.visible = true
		room.set_process(false)
		print("PERF split, room still: ", costs(await cost(v, vp)))
		if room.extra != null:
			room.extra.set_process(false)
		print("PERF split, room and extra still: ", costs(await cost(v, vp)))
		me.set_process(false)
		print("PERF split, you too: ", costs(await cost(v, vp)))
		room.ui.visible = false
		print("PERF split, no words: ", costs(await cost(v, vp)))
		room.env.glow_enabled = false
		print("PERF split, no glow: ", costs(await cost(v, vp)))
		vp.msaa_3d = Viewport.MSAA_DISABLED
		print("PERF split, no msaa: ", costs(await cost(v, vp)))
		var clear := []
		for n in room.find_children("*", "GeometryInstance3D", true, false):
			if n.visible and n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0 and n.get_active_material(0) is BaseMaterial3D and n.get_active_material(0).transparency != 0:
				clear.append(n)
		for n in clear:
			n.visible = false
		print("PERF split, no see-through things (%d): %s" % [clear.size(), costs(await cost(v, vp))])

## What keeps the shadow maps from being kept: a light redraws its shadow whenever a piece that casts one moves in its
## reach, or is drawn with a shader that runs on TIME.
func restless() -> void:
	var was := {}
	var casters := []
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if n.is_visible_in_tree() and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters.append(n)
			was[n] = n.global_transform
			var mats := [n.material_override]
			if n is MeshInstance3D and n.mesh != null:
				for i in n.mesh.get_surface_count():
					mats.append(n.get_active_material(i))
			for m in mats:
				if m is ShaderMaterial and m.shader != null and "TIME" in m.shader.code:
					print("PERF restless shader: %s %s" % [room.get_path_to(n), m.shader.resource_path])
	var was_lights := {}
	for l in room.lights.values():
		was_lights[l] = l.global_transform
	await wait(0.5)
	var moved := []
	for l in room.lights.values():
		if was_lights[l] != l.global_transform:
			print("PERF a light moves: ", room.get_path_to(l))
	for n in casters:
		if n.global_transform != was[n]:
			moved.append(str(room.get_path_to(n)))
	print("PERF %d casters, %d of them move by themselves: %s" % [casters.size(), moved.size(), moved.slice(0, 60)])

func costs(c: PackedFloat64Array) -> String:
	return "frame %.2f ms  scripts %.2f  render cpu %.2f  gpu %.2f  draws %d (shadows %d)  triangles %d" % Array(c)

func cost(view: Array, vp: Viewport) -> PackedFloat64Array:
	perf_eye.global_position = view[0]
	perf_eye.rotation = Vector3(-0.05, view[1], 0)
	await wait(1.2)
	var c := PackedFloat64Array([0, 0, 0, 0, 0, 0, 0])
	var rid := vp.get_viewport_rid()
	await RenderingServer.frame_post_draw
	var t0 := Time.get_ticks_usec()
	for f in 90:
		await RenderingServer.frame_post_draw
		c[2] += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		c[3] += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		c[4] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		c[5] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		c[6] += RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	c[0] = (Time.get_ticks_usec() - t0) / 1000.0
	c[1] = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 * 90.0     # the engine's own figure for the last second
	for i in 7:
		c[i] /= 90.0
	return c
