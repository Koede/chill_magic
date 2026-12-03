extends Node
## The kitchen room's own check. start() builds the room (always, unless -- --nobubble); with -- --bubbletest it also
## takes pictures and walks the stair, or with --nobubble shows the room as it was. --out=<folder>, --only=pictures,
## hours, walks, welcome or speed.

const B := preload("res://scripts/bubble_kitchen.gd")

var room
var me
var bad := 0
var out := "res://shots/bubble"
var on := false
var drop_key := false

static func start(r) -> void:
	if B.on(r):
		var b = B.new()
		r.add_child(b)
		b.setup(r)
	if Slot.has(r, "--bubbletest"):
		var c = load("res://scripts/bubble_check.gd").new()
		c.room = r
		r.add_child(c)

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	if not good:
		bad += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

func shot(title: String) -> void:
	if DisplayServer.get_name() == "headless":
		return      # nothing is ever drawn there, so the wait below would never end
	await frames(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, title])

# stand at a place and look at a point
func view(at: Vector2, to: Vector3) -> void:
	me.pos = at
	me.floor_y = me.floor_at(at)
	var eye := Vector3(at.x, me.EYE + me.floor_y, at.y)
	var d := to - eye
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())

# a camera where you could not stand
func fly(title: String, at: Vector3, to: Vector3, fov := 75.0) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.near = 0.03
	room.add_child(cam)
	cam.global_position = at
	cam.look_at(to, Vector3.UP if absf((to - at).normalized().y) < 0.95 else Vector3(0, 0, -1))
	cam.make_current()
	await shot(title)
	me.make_current()
	cam.queue_free()

func new2(th: float, r: float) -> Vector2:
	return B.flat2(B.mid() + B.dir(th) * r)

func new3(th: float, r: float, y: float) -> Vector3:
	return B.mid() + B.dir(th) * r + Vector3(0, B.FLOOR + y, 0)

func old2(th: float, r: float) -> Vector2:
	return B.flat2(B.C + B.dir(th) * r)

func old3(th: float, r: float, y: float) -> Vector3:
	return B.C + B.dir(th) * r + Vector3(0, y, 0)

func hour(i: int) -> void:
	var sky = room.get_node("Sky")
	sky.run = false
	sky.set_rain(0)
	sky.set_tod(i)
	sky.snap()

func _ready() -> void:
	me = room.player
	on = B.on(self)
	var only := ""
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(3.0).timeout
	# the opening greeting would take the camera
	for i in 60:
		if not me.occupied():
			break
		await get_tree().create_timer(0.5).timeout
	if only in ["", "pictures"] and on:
		await _pictures()
	if only in ["", "hours"]:
		await _hours()
	if only in ["", "walks"] and on:
		await _walks()
		await _sounds()
	if only in ["", "seats"] and on:
		await _seats()
	if only in ["", "cracks"] and on:
		await _cracks()
	if only == "hints" and on:
		await _hints()
	if only in ["", "stair"] and on:
		await _stair()
	if only == "traps" and on:
		await _traps()
	if only == "desk" and on:
		await _desk()
	if only == "welcome" and on:
		await _welcome()
	if only in ["", "speed"]:
		await _speed()
	print("bubble check: %d failed" % bad)
	Slot.finish(self, bad)

func _pictures() -> void:
	hour(2)
	var shots := [
		["01_main_floor_to_arch", old2(20, 1.0), old3(200, 2.3, 1.1)],
		["02_up_the_stair", old2(200, 1.2), new3(200, 1.0, 1.0)],
		["03_threshold_under_the_soffit", new2(20, 1.6), new3(200, 1.6, 1.0)],
		["04_middle_toward_bay", new2(20, 1.3), new3(135, 3.0, 0.9)],
		["05_middle_back_to_arch", new2(200, 1.6), new3(20, 2.6, 1.0)],
		["06_middle_toward_nook", new2(110, 1.6), new3(275, 3.0, 0.8)],
		["07_alcove_bay_sea_view", new2(135, 1.3), new3(135, 3.4, 0.95)],
		["08_alcove_stove", new2(215, 1.2), new3(215, 3.0, 0.8)],
		["09_alcove_nook", new2(275, 1.2), new3(275, 3.4, 0.8)],
		["10_alcove_wash_stand", new2(150, 1.3), new3(175, 2.7, 0.8)],
		["11_juniper_up_there", new2(60, 1.7), new3(215, 0.75, 0.6)],
		["12_downstairs_fireplace", old2(315, 1.1), old3(135, 2.4, 0.9)],
		["19_hearth_window", old2(315, 0.8), old3(135, 2.5, 1.45)],
		["13_main_floor_arch_from_the_side", old2(90, 1.2), old3(215, 2.2, 1.3)],
		["14_threshold_looking_out", new2(20, 1.25), old3(20, 1.0, 0.6)],
		["16_looking_down_from_the_ledge", new2(345, 1.95), old3(20, 1.4, 0.4)],
		["17_dressed_wall_pantry_shelf", new2(220, 1.3), new3(88, 2.4, 1.1)],
		["18_dressed_wall_bookcase", new2(110, 1.4), new3(318, 2.4, 1.1)],
	]
	for v in shots:
		view(v[1], v[2])
		await shot(v[0])
	var m := (B.mid() + B.C) * 0.5
	await fly("15_from_above", m + Vector3(0, 2.6, 0) + B.dir(B.TH) * 2.2, B.mid() + Vector3(0, 0.5, 0), 100)
	# FWI-144: the kitchen from outside, its walls, alcove boxes and roof
	await fly("20_outside_from_the_bay_side", B.mid() + B.dir(120) * 8.0 + Vector3(0, 4.5, 0), B.mid() + Vector3(0, 2.0, 0), 70)
	await fly("21_outside_from_the_nook_side", B.mid() + B.dir(300) * 8.0 + Vector3(0, 3.0, 0), B.mid() + Vector3(0, 2.0, 0), 70)

func TH_() -> float:
	return B.TH

func _hours() -> void:
	if DisplayServer.get_name() == "headless":
		print("NOT RUN hours: brightness is read from the picture, so it needs a window")
		return
	for i in 3:
		hour(i)
		view(old2(0, 1.0), old3(160, 2.2, 1.0))
		var kitchen = room.get_node_or_null("BubbleKitchen")
		var parts := [] if kitchen == null else [kitchen.window_sun, kitchen.get_node_or_null("HearthWindow")].filter(func(x): return x != null)
		for with_window in ([false, true] if not parts.is_empty() else [true]):
			for x in parts:      # FWI-146: the same view without the hearth window and its sun, then with them
				x.visible = with_window
			await frames(30)
			var tag: String = ("after_" if on else "before_") + ("" if with_window or parts.is_empty() else "nowindow_") + ["night", "dawn", "golden"][i]
			await shot("main_" + tag)
			print("brightness %s %.4f" % [tag, _brightness()])
		if on:
			view(new2(100, 1.6), new3(250, 2.0, 0.8))
			await shot("new_after_" + ["night", "dawn", "golden"][i])

# hold W and steer through the points
func _brightness() -> float:
	var img := get_viewport().get_texture().get_image()
	img.resize(64, 36, Image.INTERPOLATE_LANCZOS)
	var sum := 0.0
	for y in 36:
		for x in 64:
			sum += img.get_pixel(x, y).get_luminance()
	return sum / (64 * 36)

func _walk(title: String, points: Array) -> void:
	press(KEY_W, true)
	var highest := 0.0
	var leap := 0.0
	var lost := 0
	var held := false
	var was: float = me.floor_y
	for p in points:
		var left := 600
		while me.pos.distance_to(p) > 0.15 and left > 0:
			var d: Vector2 = p - me.pos
			me.yaw = atan2(-d.x, -d.y)
			if not Slot.down(me, KEY_W):      # another window opening takes the focus, and the engine then lets go of every key
				lost += 1 if held else 0      # (a key pressed this frame is only seen on the next)
				press(KEY_W, true)
			held = held or Slot.down(me, KEY_W)
			await get_tree().process_frame
			leap = maxf(leap, absf(me.floor_y - was))
			was = me.floor_y
			highest = maxf(highest, me.floor_y)
			left -= 1
			if drop_key and left == 594:      # what the engine does to held keys when another window takes the focus
				press(KEY_W, false)
		if left == 0:
			var was_down: bool = Slot.down(me, KEY_W)
			press(KEY_W, false)
			ok(title, false, "stuck at %s on the way to %s" % [me.pos, p] + "; W held: %s, window focused: %s, taken: %s, holding: %s, could step to %s" % [was_down, DisplayServer.window_is_focused(), me.occupied(), me.hands.holding(), me.collide(me.pos + (p - me.pos).normalized() * 0.05)])
			return
	press(KEY_W, false)
	if lost > 0:
		print("NOTE the keyboard was let go %d times during: %s" % [lost, title])
	ok(title, true, "highest floor %.2f, largest step in one frame %.3f" % [highest, leap])

func _walks() -> void:
	# FWI-271: everything the kitchen shows comes from inside the project, so an exported game has it too
	var kitchen = room.get_node("BubbleKitchen")
	var inside: bool = kitchen.loaded.all(func(p): return p.begins_with("res://model/kitchen/") and ResourceLoader.get_dependencies(p).is_empty())
	print("kitchen: %d books, %d jars" % [kitchen.book_xf.size(), kitchen.jar_xf.size()])
	ok("the shelves and the fire pit come from inside the project, whole", kitchen.loaded.size() == 5 and inside, kitchen.loaded)
	view(old2(20, 0.8), old3(TH_(), 2.0, 1.0))
	await frames(5)
	await _walk("you walk up the stair", [old2(TH_(), 1.2), new2(20, 1.2), new2(80, 1.6)])
	ok("you are on the new floor", absf(me.floor_y - B.FLOOR) < 0.03, me.floor_y)
	await _walk("you walk all round the tea table", [new2(120, 1.7), new2(170, 1.7), new2(215, 1.9), new2(270, 1.7), new2(330, 1.7), new2(20, 1.2)])
	await _walk("you walk down again", [new2(20, 1.5), old2(TH_(), 1.2), old2(90, 0.6)])
	ok("you are back on the main floor", absf(me.floor_y) < 0.03, me.floor_y)
	await _desk()
	for th in range(0, 360, 5):      # push outward from everywhere: never out through a wall, never off the floor
		for from in [new2(th, 0.9), old2(th, 1.2)]:
			var p: Vector2 = me.collide(from)
			for i in 40:
				var v: Vector2 = p - (B.flat2(B.mid()) if from == new2(th, 0.9) else B.flat2(B.C))
				p = me.collide(p + v.normalized() * 0.08)
			var r_new := p.distance_to(B.flat2(B.mid()))
			var r_old := p.distance_to(B.flat2(B.C))
			var den := p.distance_to(Vector2(B.C.x + 2.27, B.C.z - 2.04)) < 1.2
			var closet: bool = p.x > 2.8 and absf(p.y - B.C.z) < 0.3
			if r_new > B.R2 and r_old > B.RAD and not den and not closet:
				ok("pushed out at bearing %d" % th, false, p)
	view(old2(45, 1.5), old3(TH_(), 2.0, 1.0))
	for who in ["elenwe", "juniper"]:
		await _girl(who)

# FWI-256: walking by the desk threw you up into the kitchen. One step of your feet moves you one step, never across the
# room: from all over the main floor in every direction, and with the keys along the desk, folded up and down.
# FWI-179: climbing to Juniper in her kitchen draws her welcome and looking into the downstairs fire a word from Elenwë,
# once each in a visit
func _welcome() -> void:
	var t = room.together
	var folk = room.folk
	var b = room.get_children().filter(func(c): return c.get_script() == B)[0]
	var f: Dictionary = folk.figures.juniper
	var below := func(): view(old2(90, 0.9), old3(90, 2.0, 1.2))
	var up := func(): view(new2(150, 1.0), new3(330, 2.0, 1.2))
	below.call()
	t.ambient = false
	folk.told = new2(120, 1.6)
	folk._set_off(f, folk.home_point(f) if f.mode == "home" else f.at, folk.told, "strolling")
	for i in 2400:
		await get_tree().process_frame
		if f.mode != "strolling":
			break
	ok("Juniper is in her kitchen", b.in_kitchen(f.at), f.at)
	t.ambient = true
	# a line from one of the room's lists (both companions), matched on its last words, as cues like [giggles] are dropped
	var tail := func(key: String) -> Array:
		var out := []
		for who in ["elenwe", "juniper"]:
			for l in t.data.extra[who].room.get(key, []):
				out.append(String(l).right(18))
		return out
	var said := func(key: String) -> bool:
		t.murmured = ""
		var ends: Array = tail.call(key)
		for i in 120:
			t.idle_in = 999.0
			await get_tree().create_timer(0.1).timeout
			for e in ends:
				if t.murmured.containsn(e):
					return true
		return false
	var hushed := func():
		for i in 200:
			if t.talking <= 0.0 and not t.busy:
				return
			await get_tree().create_timer(0.1).timeout
	await hushed.call()
	ok("nothing of it is said while you are downstairs", not await said.call("upstairs"), t.murmured)
	await hushed.call()
	up.call()
	ok("coming up into the kitchen, one of them remarks on it", await said.call("upstairs"), t.murmured)
	await hushed.call()
	ok("and Juniper welcomes you to her kitchen after it", await said.call("kitchen"), t.murmured)
	await hushed.call()
	below.call()
	await frames(10)
	up.call()
	ok("and neither is said again at the next climb", not await said.call("upstairs") and not await said.call("kitchen"), t.murmured)
	await hushed.call()
	var fire: Vector3 = B.frame(135, B.C) * Vector3(0, 0.7, 2.5)
	var from: Vector2 = B.flat2(fire).move_toward(B.flat2(B.C), 1.3)
	view(from, fire)
	ok("looking into the downstairs fire draws a line about the little fire", await said.call("smallFire"), [t.murmured, from, me.floor_y, me.position.distance_to(fire)])
	await hushed.call()
	below.call()
	await frames(10)
	view(from, fire)
	ok("and only the once", not await said.call("smallFire"), t.murmured)
	folk.told = null
	t.ambient = false

func _desk() -> void:
	var desk: Dictionary = room.parts.desk
	var was_on: bool = desk.on
	for open_ in [false, true]:
		desk.on = open_
		await get_tree().create_timer(1.6).timeout
		var worst := 0.0
		var where := []
		var leaps := 0
		for ix in 60:
			for iz in 60:
				var from: Vector2 = B.flat2(B.C) + Vector2(ix - 30, iz - 30) * 0.075
				if not me.clear_at(from):
					continue
				for a in 16:
					var by := Vector2.RIGHT.rotated(a * PI / 8.0) * 0.06
					var to: Vector2 = me.collide(from + by)
					var d := to.distance_to(from)
					if d > 0.45:
						leaps += 1
					if d > worst:
						worst = d
						where = [from, to]
		ok("no step on the main floor throws you across it (desk %s)" % ("down" if open_ else "up"), leaps == 0, "%d leaps, longest %.2f m %s" % [leaps, worst, where])
		for path in [[-70, 70, 1.5], [70, -70, 1.75], [-60, 60, 1.95], [0, 0, 2.2], [20, 20, 2.2], [-20, -20, 2.2], [45, 45, 2.2], [-45, -45, 2.2]]:
			view(me.collide(old2(path[0] if path[0] != path[1] else path[0], 1.5 if path[0] != path[1] else 0.6)), old3(0, 2.0, 1.0))
			press(KEY_W, true)
			var far := 0.0
			var high := 0.0
			for i in 90:
				var goal := old2(lerpf(path[0], path[1], i / 89.0), path[2] + 0.1)
				var d: Vector2 = goal - me.pos
				me.yaw = atan2(-d.x, -d.y)
				var last: Vector2 = me.pos
				await get_tree().process_frame
				far = maxf(far, me.pos.distance_to(last))
				high = maxf(high, me.floor_y)
			press(KEY_W, false)
			ok("walking by the desk keeps you there (%d to %d at %.2f, desk %s)" % [path[0], path[1], path[2], "down" if open_ else "up"], far < 0.45 and high < 0.05, "longest step %.2f m, highest floor %.2f, at %s" % [far, high, me.pos])
	desk.on = was_on

# FWI-178: each hint followed on foot to the thing it hints at, by the keys and E only
func _face(at: Vector3) -> void:
	var d: Vector3 = at - me.position
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(4)

func _press_e() -> void:
	press(KEY_E, true)
	await frames(2)
	press(KEY_E, false)
	await frames(2)

# walk to the nearest place from which looking at it offers it, then press E
func _follow(title: String, at: Vector3, id: String) -> bool:
	var spots := []
	for r in [0.6, 0.8, 1.0, 1.2]:
		for k in 24:
			var p: Vector2 = B.flat2(at) + Vector2.RIGHT.rotated(k * TAU / 24.0) * r
			if me.clear_at(p) and me.floor_at(p) < 0.1:
				spots.append(p)
	spots.sort_custom(func(x, y): return x.distance_to(old2(0, 0.0)) < y.distance_to(old2(0, 0.0)))
	var instead := {}
	var start := old2(0, 0.2) if B.tower_r(B.flat2(at)) < B.RAD + 0.2 else old2(48, 1.3)
	for p in spots:
		view(me.collide(start), at)
		await frames(3)
		me.pos = p      # (which place offers it; the walk there is done once it is known)
		await frames(3)
		await _face(at)
		if me.target == id:
			view(me.collide(start), at)
			await frames(3)
			await _walk("walk to " + title, [p] if start == old2(0, 0.2) else [Vector2(room.data.centre[0] + room.data.den.z, room.data.centre[2] - room.data.den.x), p])
			await _face(at)
			ok("the prompt is there: " + title, me.target == id, me.target)
			await _press_e()
			return true
		instead[me.target] = int(instead.get(me.target, 0)) + 1
	ok("the prompt is there: " + title, false, "%d places, offered instead %s" % [spots.size(), instead])
	return false

# what each place round `at`, with your eyes within `reach` of it, offers when you look at it: {what: [places]}
func _offers(at: Vector3, reach: float) -> Dictionary:
	var got := {}
	for r in [0.6, 0.8, 1.0, 1.2]:
		for k in 24:
			var p: Vector2 = B.flat2(at) + Vector2.RIGHT.rotated(k * TAU / 24.0) * r
			if not (me.clear_at(p) and me.floor_at(p) < 0.1):
				continue
			view(p, at)
			await frames(3)
			me.pos = p
			await frames(2)
			await _face(at)
			if me.position.distance_to(at) > reach:
				continue
			if not got.has(me.target):
				got[me.target] = []
			got[me.target].append(p)
	return got

func _tally(got: Dictionary) -> Dictionary:
	var n := {}
	for k in got:
		n[k] = got[k].size()
	return n

# Pip sits by the reading bench: furniture you are facing comes before talking to him, and he can still be talked to
func _beside_pip() -> void:
	var h = me.hands
	var talk: Dictionary = h.find("talk_pip")
	ok("Pip sits in the circle room and can be talked to", not talk.is_empty())
	if talk.is_empty():
		return
	var got := await _offers(h.cozy.bench_point(0, 0.46, 1.68), h.find("seat_part").range)
	ok("looking at the bench offers it, never Pip", got.has("seat_part") and not got.has("talk_pip"), _tally(got))
	h.cozy.bench.on = true
	await get_tree().create_timer(2.0).timeout
	for part in [["push it back in", h.cozy.bench_point(0, 0.3, 1.4), "seat_part"], ["sit on it", h.cozy.bench_point(0, 0.8, 1.62), "bench_sit"]]:
		got = await _offers(part[1], h.find(part[2]).range)
		ok("with the bench out you can %s, and Pip is not offered instead" % part[0], got.has(part[2]) and not got.has("talk_pip"), _tally(got))
	var from: Array = got.get("bench_sit", [])
	if not from.is_empty():      # sit, and E must get you up again though Pip is in front of you
		view(from[0], h.cozy.bench_point(0, 0.8, 1.62))
		await frames(3)
		me.pos = from[0]
		await _face(h.cozy.bench_point(0, 0.8, 1.62))
		await _press_e()
		await get_tree().create_timer(2.5).timeout
		ok("sitting on the bench, E offers to get up, not Pip", h.seat.get("id") == "bench" and me.target == "stand", me.target)
		await _press_e()
		ok("and you get up", h.seat.is_empty(), me.target)
	h.cozy.bench.on = false
	await get_tree().create_timer(2.0).timeout
	var face: Vector3 = talk.pos.call()
	got = await _offers(face, talk.range)
	var places := 0
	for k in got:
		places += got[k].size()
	ok("looking at Pip offers talking to him from most places", got.get("talk_pip", []).size() * 2 > places, _tally(got))
	if got.has("talk_pip"):
		var folk = room.find_child("Residents", true, false)
		var p: Vector2 = got.talk_pip[0]
		view(p, face)
		await frames(3)
		me.pos = p
		await _face(face)
		await _press_e()
		ok("and E talks to him", folk != null and folk.said.has("pip"), me.target)

func _hints() -> void:
	var h = me.hands
	var door: Vector3 = room.nodes["n1522"].global_transform * room.nodes["n1522"].get_aabb().get_center()
	print("hints: ", h.SECRETS.map(func(x): return x.id))
	# "between the desk and the cushion cupboard"
	if await _follow("the panelling between the desk and the cushion cupboard", h.cozy.bench_point(0, 0.46, 1.68), "seat_part"):
		ok("the bench hint leads to the reading bench", h.found("bench"))
	var th: float = fposmod(B.bearing(h.cozy.bench_point(0, 0.46, 1.68) - B.C), 360.0)
	print("hint places: the bench is at bearing %.0f (the desk is 0)" % th)
	h.cozy.bench.on = false
	await _beside_pip()
	# "the little shelf by the blue door"
	if await _follow("the turning shelf", h.cozy.shelf_point(-0.19, 1.24, 1.68), "box_part"):
		ok("the music box hint leads to the turning shelf", h.found("box"))
	var shelf: Vector3 = h.cozy.shelf_point(0, 1.24, 1.7)
	ok("the shelf is by the blue door", B.flat2(shelf).distance_to(B.flat2(door)) < 2.4, B.flat2(shelf).distance_to(B.flat2(door)))
	# "the books up on the gallery": the ladder, the gallery, the green book
	view(me.collide(old2(45, 1.0)), me.ladder_point())
	await frames(4)
	for i in 2:      # roll it out, climb it
		if me.up:
			break
		me.yaw = atan2(-(me.ladder_point().x - me.pos.x), -(me.ladder_point().z - me.pos.y))
		me.pitch = 0.0
		await frames(4)
		await _press_e()
		await get_tree().create_timer(3.0).timeout
		me.pos = me.collide(me.pos)
	ok("E climbs the ladder to the gallery", me.up)
	if me.up:
		await frames(60)
		var book: Vector3 = h.nook.lever_point()
		var th_book: float = B.bearing(book - B.C)
		press(KEY_W, true)
		for i in 900:
			var now: float = B.bearing(Vector3(me.pos.x, 0, me.pos.y) - B.C)
			var left := wrapf(th_book - now, -180.0, 180.0)
			if absf(left) < 6.0:
				break
			var next := old2(now + signf(left) * 12.0, 1.8)
			me.yaw = atan2(-(next.x - me.pos.x), -(next.y - me.pos.y))
			if not Slot.down(me, KEY_W):
				press(KEY_W, true)
			await get_tree().process_frame
		press(KEY_W, false)
		await frames(20)
		await _face(book)
		ok("the gallery hint leads to the green book", me.target == "green_book", me.target)
		await _press_e()
		ok("and it opens", h.found("gallery"))

# the stair, up and down, in five lanes across it, walking and running, coming at it from either side of the arch
func _stair() -> void:
	drop_key = Slot.has(self, "--dropkey")
	for run in [false, true]:
		if run:
			press(KEY_SHIFT, true)
		for lane in [-18.0, -9.0, 0.0, 9.0, 18.0]:
			for from in [-45.0, 40.0]:
				view(me.collide(old2(TH_() + from, 1.2)), old3(TH_(), 2.0, 1.0))
				await frames(8)
				var foot := B.flat2(B.mid() + B.dir(TH_() + 180.0 + lane) * 2.25)
				var top := B.flat2(B.mid() + B.dir(TH_() + 180.0 + lane) * 0.95)
				var how := "%s, lane %d, from %s" % ["running" if run else "walking", lane, "the hearth" if from < 0.0 else "the bed"]
				await _walk("up the stair " + how, [foot, top])
				await frames(40)
				ok("and you are up", absf(me.floor_y - B.FLOOR) < 0.06, me.floor_y)
				await _walk("down the stair " + how, [foot, old2(TH_() - from, 1.2)])
				await frames(40)
				ok("and you are down", absf(me.floor_y) < 0.06, me.floor_y)
		if run:
			press(KEY_SHIFT, false)
	drop_key = false

# nowhere on either floor or the stair may hold you: from every clear spot some direction of a small step must move you
func _traps() -> void:
	var p0 := Vector2(1.535654, 1.688786)
	var d0 := (old2(90, 0.6) - p0).normalized()
	for size in [0.005, 0.01, 0.026, 0.05, 0.1, 0.16]:
		print("probe step %.3f from the stuck place: %s" % [size, me.collide(p0 + d0 * size)])
	print("probe tower_ok %s in_bubble %s clear %s occupied %s holding %s up %s key %s" % [me._tower_ok(p0), me.in_bubble(p0), me.clear_at(p0), me.occupied(), me.hands.holding(), me.up, Slot.down(self, KEY_W)])
	var held := []
	var slow := []
	for ix in 150:
		for iz in 190:
			var from := Vector2(-2.3 + ix * 0.037, -1.1 + iz * 0.045)
			if not me.clear_at(from):
				continue
			for size in [0.01, 0.05, 0.16]:
				var free := 0
				for a in 16:
					if me.collide(from + Vector2.RIGHT.rotated(a * PI / 8.0) * size).distance_to(from) > size * 0.5:
						free += 1
				if free == 0:
					held.append([from, size])
				elif free < 4:
					slow.append([from, size, free])
	ok("nowhere holds you", held.is_empty(), "%d places %s" % [held.size(), held.slice(0, 6)])
	print("tight places: %d %s" % [slow.size(), slow.slice(0, 6)])

# FWI-143: every seat up here is offered when you look at it, E sits you down on it at the right height looking in, and E
# stands you up on the kitchen floor again
func _seats() -> void:
	var h = me.hands
	if not room.parts.tea.on:
		room.flip("tea")
		await get_tree().create_timer(3.2).timeout
	for id in ["tea_cushion", "tea0", "tea1", "tea2", "bay", "nook_sit"]:
		var t: Dictionary = {}
		for x in h.list:
			if x.id == id:
				t = x
		if t.is_empty():
			continue
		var at: Vector3 = t.pos.call()
		if not h.cozy._free(at):
			print("seat %s is Juniper's just now" % id)
			continue
		var offered := false
		var instead := {}
		for k in 108:      # some place round it, near or a step back, from which looking at it offers it
			var from: Vector2 = B.flat2(at) + Vector2.RIGHT.rotated(k * PI / 18.0) * [0.45, 0.75, 1.1][k / 36]
			if not me.clear_at(from) or absf(me.floor_at(from) - B.FLOOR) > 0.02:
				continue
			view(from, at)
			await frames(3)
			if me.target == id:
				offered = true
				break
			instead[me.target] = [from, snappedf(me.position.distance_to(at), 0.01)]
		ok("seat %s is offered" % id, offered, me.target if offered else [at, instead])
		if not offered:
			continue
		me.use()
		await get_tree().create_timer(1.8).timeout
		var sat: bool = not h.seat.is_empty() and h.seat.id in [id, id.trim_suffix("_sit")]
		var eye: Vector3 = me.position
		ok("you sit there", sat and eye.y > B.FLOOR + 0.35 and eye.y < B.FLOOR + 1.5 and B.flat2(eye).distance_to(B.flat2(at)) < 0.9, [h.seat.get("id", ""), eye])
		h.stand()
		await get_tree().create_timer(1.0).timeout
		ok("and stand up again up here", h.seat.is_empty() and absf(me.floor_at(me.pos) - B.FLOOR) < 0.02 and me.clear_at(me.pos), me.pos)

# FWI-145, FWI-188: a marker colour behind everything must never show, from all round the kitchen and through its arch
func _cracks() -> void:
	if DisplayServer.get_name() == "headless":
		print("NOT RUN cracks: they are read from the picture, so it needs a window")
		return
	hour(0)
	var sky = room.get_node("Sky")
	var glow: bool = sky.env.glow_enabled
	var back: Color = sky.env.background_color
	# FWI-144: the kitchen's outside walls and roof would hide every crack behind them; they are left out while it looks
	var shell = room.get_node("BubbleKitchen").outside_node
	if shell != null:
		shell.visible = false
	var stops := [new2(20, 1.5), new2(80, 1.7), new2(135, 1.5), new2(200, 1.7), new2(275, 1.7), new2(330, 1.7), old2(20, 1.2), old2(110, 1.3), old2(290, 1.2), old2(200, 1.6)]
	var found := []
	var total := 0
	var coloured := 0
	for i in stops.size():
		for k in 8:
			for pitch in [-0.6, 0.05, 0.55]:
				view(me.collide(stops[i]), old3(0, 1.0, 1.0))
				me.yaw = k * TAU / 8.0
				me.pitch = pitch
				await frames(2)
				sky.env.glow_enabled = false
				sky.env.background_color = Color(1, 0, 1)
				await frames(2)
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				var n := 0
				var where := Vector2.ZERO
				var seen_at := []
				for y in range(0, img.get_height(), 2):
					for x in range(0, img.get_width(), 2):
						var c := img.get_pixel(x, y)
						if c.r > 0.5 and c.b > 0.5 and c.g < 0.2:
							seen_at.append(Vector2i(x, y))
				if not seen_at.is_empty():      # the same view without the marker: a pixel that is still purple is a thing of that colour, not a hole
					sky.env.background_color = Color.BLACK
					await frames(3)
					await RenderingServer.frame_post_draw
					var plain := get_viewport().get_texture().get_image()
					for at in seen_at:
						var c := plain.get_pixelv(at)
						if c.r > 0.5 and c.b > 0.5 and c.g < 0.2:
							coloured += 1
						else:
							n += 1
							where += Vector2(at)
				total += n
				if n > 0:
					var eye: Vector3 = me.position
					var ray: Vector3 = me.project_ray_normal(where / n * Vector2(get_viewport().get_visible_rect().size) / Vector2(img.get_size()))
					found.append([n, eye, ray, "%d_%d_%d" % [i, k, int(pitch * 100)]])
					if n > 0:
						var mark := img.duplicate()
						for at in seen_at:
							for dx in range(-9, 10):
								for e in [Vector2i(dx, -9), Vector2i(dx, 9), Vector2i(-9, dx), Vector2i(9, dx)]:
									var q: Vector2i = at + e
									if q.x >= 0 and q.y >= 0 and q.x < mark.get_width() and q.y < mark.get_height():
										mark.set_pixelv(q, Color.YELLOW)
						img = mark
						img.save_png("%s/crack_%s.png" % [out, found[-1][3]])
	sky.env.background_color = back
	sky.env.glow_enabled = glow
	if shell != null:
		shell.visible = true
	found.sort_custom(func(a, b): return a[0] > b[0])
	for f in found.slice(0, 14):
		print("crack %d pixels from %s toward %s view %s" % f)
	ok("nothing shows through round the kitchen", total <= 4, "%d pixels in %d views; %d more were things of that colour" % [total, found.size(), coloured])

# FWI-168: what you hear of the stove, the kettle and the tea comes from where they now stand, up in the kitchen
func _sounds() -> void:
	var h = me.hands
	var up_here := func(p: Vector3) -> bool: return B.flat2(p).distance_to(B.flat2(B.mid())) < B.R2 + 1.6 and p.y > B.FLOOR - 0.05
	ok("the stove's sounds come from the kitchen", up_here.call(h.fire.STOVE) and h.fire.fire_sound != null and up_here.call(h.fire.fire_sound.global_position), [h.fire.STOVE, h.fire.fire_sound.global_position if h.fire.fire_sound else null])
	ok("the kettle whistles and its wren rises in the kitchen", up_here.call(h.fire.KETTLE) and h.fire.kettle.all(func(p): return up_here.call(p.global_position)), h.fire.KETTLE)
	ok("the tea clinks and pours at the table up there", up_here.call(h.cozy.TEA_AT + Vector3.UP * 0.45) and h.cozy.tea_liquid.all(func(l): return up_here.call(l[0].global_position)), h.cozy.TEA_AT)
	var k = room.get_node("BubbleKitchen")
	var sky = room.get_node("Sky")
	var roof: Array = sky.rain_sounds.filter(func(x): return x.at[1] == k.roof_rain)
	ok("the weather drives the kitchen's own roof", roof.size() == 1 and roof[0].at.all(func(p): return up_here.call(p.global_position)), roof.size())
	var was_rain: int = sky.rain
	var runs: bool = sky.run
	sky.run = false
	if roof.size() == 1:
		for r in 3:      # drizzle, steady and storm each have their own recording: that one is heard, and no other
			sky.set_rain(r)
			sky.snap()
			await frames(5)
			var heard: Array = range(3).filter(func(i): return roof[0].at[i].playing and not roof[0].at[i].stream_paused and roof[0].at[i].volume_db > -40.0)
			ok("rain is heard on the kitchen's own roof, following the weather: %s" % ["drizzle", "steady", "storm"][r], heard == [r], heard)
	sky.set_rain(was_rain)
	sky.snap()
	sky.run = runs
	k.creak_in = 0.0
	await frames(2)
	ok("its rafters creak now and then", k.rafter.stream != null and k.creak_in > 30.0 and k.rafter.position.y > B.FLOOR + 2.0, k.rafter.position)
	ok("the hints point to the blue door, not the stove", not str(h.SECRETS).contains("by the stove"))

func _girl(who: String) -> void:
	var folk = room.folk
	var f: Dictionary = folk.figures[who]
	var head: int = f.skel.find_bone("J_Bip_C_Head")
	var goals := [new2(120, 1.6), old2(90 if who == "elenwe" else 300, 0.9)]
	if who == "juniper":
		goals.reverse()
	for g in goals:
		for i in 900:      # a hug or a moment from the last arrival finishes first
			if room.together == null or not room.together.busy:
				break
			await get_tree().process_frame
		folk.told = g
		folk._set_off(f, folk.home_point(f) if f.mode == "home" else f.at, g, "strolling")
		var reach: Vector2 = f.path[-1] if not f.path.is_empty() else Vector2.INF
		var length := 0.0
		for i in maxi(0, f.path.size() - 1):
			length += f.path[i].distance_to(f.path[i + 1])
		ok("%s has a way to %s" % [who, "the new room" if g == new2(120, 1.6) else "the main floor"], reach.distance_to(g) < 0.2, "%.1f m" % length)
		var left := 1500
		var still := 0
		var longest := 0
		var was: Vector2 = f.at
		var top := 0.0
		var shown := false
		var clear := 9.0
		while f.mode == "strolling" and left > 0:
			await get_tree().process_frame
			left -= 1
			still = still + 1 if f.at.distance_to(was) < 0.0001 else 0
			longest = maxi(longest, still)
			was = f.at
			# the crown of her head while she is under the opening (the head bone is the base of the skull)
			var tr: float = B.tower_r(f.at)
			var th: float = B.bearing(Vector3(f.at.x, 0, f.at.y) - B.C)
			if tr > 1.95 and tr < B.SOFFIT + 0.05 and B.arch_height(th) > 0.0:
				var crown: float = (f.skel.global_transform * f.skel.get_bone_global_pose(head).origin).y + 0.2
				top = maxf(top, crown)
				clear = minf(clear, B.arch_height(th) - crown)
				if not shown and tr > 2.2:
					shown = true
					await fly("walk_%s_%s" % [who, "up" if g == new2(120, 1.6) else "down"], old3(80, 1.3, 1.6), old3(TH_(), 2.0, 1.1))
		ok("%s arrives" % who, left > 0 and f.at.distance_to(g) < 0.25, "%.2f m from the goal, ground %.2f, highest crown under the arch %.2f, least room over her head %.2f, longest pause %d frames, ended %s" % [f.at.distance_to(g), f.ground, top, clear, longest, f.mode])
		ok("%s fits under the arch" % who, clear > 0.0, "%.2f m to spare" % clear)
		f.mode = "looking"
		f.stay = 99.0
	folk.go_home(who)
	var wait := 1500
	while f.mode != "home" and wait > 0:
		await get_tree().process_frame
		wait -= 1
	ok("%s goes home" % who, wait > 0, folk.position_of(who))
	folk.told = null

func _speed() -> void:
	hour(0)
	var spots := {"main floor, toward the stove or stair": [old2(0, 0.9), old3(200, 2.0, 1.0)], "main floor, toward the bed": [old2(90, 0.9), old3(270, 2.0, 1.0)]}
	if on:
		spots["new room, toward the bay"] = [new2(20, 1.3), new3(135, 2.4, 0.9)]
		spots["new room, toward the main room"] = [new2(200, 1.6), new3(20, 2.4, 0.9)]
	for s in spots:
		view(spots[s][0], spots[s][1])
		await frames(30)
		var from := Time.get_ticks_usec()
		await frames(200)
		var ms := (Time.get_ticks_usec() - from) / 200000.0
		print("speed %s, %s: %.1f ms (%.0f fps), %d draws" % ["with" if on else "without", s, ms, 1000.0 / ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var merge = room.get_node_or_null("ShadowMerge")
	if merge != null:
		for i in 12000:
			if not merge.waiting and merge.queue.is_empty():
				break
			await get_tree().process_frame
		ok("the still pieces' shadows are gathered", merge.gathered > 500, "%d pieces in %d patches" % [merge.gathered, merge.patches.size()])
	for s in spots:
		view(spots[s][0], spots[s][1])
		for on_ in ([false, true] if merge != null else [true]):
			if merge != null:
				merge.show_merged(on_)
			await _cost(s + (" merged" if merge != null and on_ else ""))
			if merge != null:
				await shot("merge_%d_%s" % [spots.keys().find(s), "after" if on_ else "before"])
	if merge != null:
		ok("nothing gathered moved by itself", merge.put_back == 0, merge.put_back)
	if Slot.has(self, "--lights"):
		await _cost_of_lights(room)
	if on:      # FWI-153: what the view back through the arch costs, piece by piece (each put back after)
		view(new2(200, 1.6), new3(20, 2.4, 0.9))
		var fire = me.hands.fire
		var day: SpotLight3D = null
		for l in room.find_children("*", "SpotLight3D", true, false):
			if l.shadow_enabled:
				day = l
		var fix: Node3D = room.get_node_or_null("MeshFix")
		await _draws("as built (stove cold, its shadow off)")
		var sky_ = room.get_node_or_null("Sky")
		if sky_ != null:      # FWI-153: the world outside the far windows drawn every frame again, as before
			print("arch view: nearest glass in view %.1f m, drawn at half rate beyond %.1f m" % [sky_.glass_near, sky_.far_glass])
			var far: float = sky_.far_glass
			sky_.far_glass = INF
			await _draws("the world outside drawn every frame")
			sky_.far_glass = far
		fire.target = 1.0
		fire.level = 1.0
		await _draws("stove burning (its shadow on)")
		fire.target = 0.0
		fire.level = 0.0
		if day != null:
			day.shadow_enabled = false
			await _draws("bay daylight's shadow off too")
			day.shadow_enabled = true
		if fix != null:
			fix.visible = false
			await _draws("mesh_fix's own added pieces hidden (%d meshes)" % fix.find_children("*", "GeometryInstance3D", true, false).size())
			fix.visible = true

# what one view costs: time, draws and triangles for the picture itself and for the shadows
func _cost(what: String) -> void:
	await frames(20)
	var v := get_viewport()
	var from := Time.get_ticks_usec()
	await frames(100)
	var ms := (Time.get_ticks_usec() - from) / 100000.0
	var of := func(t: int, i: int) -> int: return v.get_render_info(t, i)
	print("cost %s: %.1f ms; picture %d draws %d k triangles; shadows %d draws %d k triangles" % [what, ms,
		of.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), of.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		of.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), of.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])

# every shadowed light, its shadow put out alone: what each one costs
func _cost_of_lights(root: Node) -> void:
	for l in root.find_children("*", "Light3D", true, false):
		if l.shadow_enabled and l.is_visible_in_tree():
			l.shadow_enabled = false
			await _cost("without the shadow of %s at %s, reach %.1f" % [l.name, l.global_position, l.get_param(Light3D.PARAM_RANGE)])
			l.shadow_enabled = true

func _draws(what: String) -> void:
	await frames(20)
	var from := Time.get_ticks_usec()
	await frames(100)
	var ms := (Time.get_ticks_usec() - from) / 100000.0
	print("arch view, %s: %d draws, %.1f ms" % [what, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), ms])
