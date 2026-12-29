extends Camera3D
const Subtitles := preload("res://scripts/subtitles.gd")
## You in one of the wing rooms: first-person walking on the web room's own floor (a grid saved from its collision),
## its way of choosing what you are looking at, sitting down, and the moments when the room moves your eyes.

var room: Node3D
var pos := Vector2()
var yaw := 0.0
var pitch := 0.0
var level := 0
var floor_y := 0.0
var bob := 0.0
var stride := 0.0
var target := -1
var seat := {}        # while sat down or lying: {i, k, view, play}
var ride := {}        # while a use is moving your eyes: {play, cam, from, mode}
var lean: Node = null    # close_look.gd while you lean in to a thing
var held := false:    # a room's own code (the telescope) has the camera
	set(v):
		held = v
		held_at = Vector2(yaw, pitch)
var held_at := Vector2()
var meshes := {}      # thing -> its MeshInstance3Ds, for aiming at
var sight = null      # scripts/sight.gd: the room's solid pieces, so a prompt needs its thing in view and your eye stays out of walls
var sight_wait := 8   # frames before it is gathered: the room (and what its own script adds) is whole by then

func _ready() -> void:
	Settings.home_view(self, room.data.fov)
	near = 0.04
	far = 200.0
	current = true
	var s: Dictionary = room.data.spawn
	pos = Vector2(s.x, s.z)
	yaw = s.yaw
	pitch = s.pitch
	_step_clear()
	for i in room.data.ix.size():
		var list := []
		for n in room.data.ix[i].get("nodes", []):
			if room.nodes.has(n) and room.nodes[n] is MeshInstance3D:
				list.append(room.nodes[n])
		meshes[i] = list
	_own_meshes()
	_stand_height()
	_place()
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	var cast := preload("res://scripts/spell_cast.gd").new()      # hold Q and trace a sigil (Luma, hearthe, so far)
	cast.name = "SpellCast"
	room.add_child(cast)
	cast.setup(room, self)
	(func(): Slot.ignore_mouse(room)).call_deferred()      # the room's words and cards never eat the look

## A piece of a thing that is a thing of its own (a herb jar on the brewing table) answers for itself alone. The web
## kit hands such pieces to whichever was named last, which leaves the jars out of reach there.
func _own_meshes() -> void:
	var size := {}
	for i in meshes:
		size[i] = meshes[i].size()
	var owner_ := {}
	for i in meshes:
		for m in meshes[i]:
			if not owner_.has(m) or size[i] < size[owner_[m]]:
				owner_[m] = i
	for i in meshes:
		meshes[i] = meshes[i].filter(func(m): return owner_[m] == i or size[owner_[m]] == size[i])

# --- what is in view, and keeping your eye out of walls (the circle room's FWI-77 and FWI-273, for every wing room)

func _sight_gather() -> void:
	if sight != null:
		return
	sight_wait -= 1
	if sight_wait > 0:
		return
	var skip: Array = []
	for i in room.data.ix.size():           # what a thing swings or slides far (doors, ladders, lids) is not a wall; a drawer is
		for st in room.data.ix[i].steps:
			for tr in st.tracks:
				if _moves_far(tr.k):
					skip.append(room.nodes.get(tr.n))
	for n in room.data.spins:
		skip.append(room.nodes.get(n.n))
	for n in room.data.sways:
		skip.append(room.nodes.get(n.n))
	var res = room.get_node_or_null("Residents")
	if res != null:
		skip.append(res)
	var roots: Array = []      # the room's model, and whatever its own script built on it (not you, the people, the settings)
	for c in room.get_children():
		if c is Node3D and c != self and c.name != "Residents" and not c.is_in_group("walk_companion"):
			roots.append(c)
	sight = load("res://scripts/sight.gd").gather(roots, skip, Vector3(room.data.spawn.x, 2.0, room.data.spawn.z), 80.0)
	if bob == 0.0 and seat.is_empty() and ride.is_empty() and not has_meta("arch_arrived"):      # walked in through an arch: left where you are
		_roomy_start()

var roomy_moved := 0.0   # how far the way in was moved to somewhere roomy (castle_check allows for it)
const ROOMY := 0.9      # metres of open space round your eye at the way in, or you start nose to a wall or a picture
const FREE := 3.0       # metres of open view ahead at the way in

func _free_ahead(at: Vector2, yaw_: float) -> float:
	var eye := Vector3(at.x, float(room.data.eye) + floor_y, at.y)
	var dir := Vector3(-sin(yaw_), 0.0, -cos(yaw_))
	var hit: Dictionary = sight.tri.intersect_segment(eye, eye + dir * 12.0)
	return 12.0 if hit.is_empty() else eye.distance_to(hit.position)

## FWI-77/273 for the way in: where you arrive is somewhere with room round you, looking down the room
func _roomy_start() -> void:
	if sight == null or sight.tri == null:
		return
	var y0: float = room.data.eye + floor_y
	var here: float = sight.nearest(Vector3(pos.x, y0, pos.y), ROOMY)[0]
	var ahead := _free_ahead(pos, yaw)
	if here >= ROOMY and ahead >= FREE:
		return
	var best := pos
	var best_score := -1e9
	var keep := pos
	for ring in range(0, 40):       # out to 3.2 m, a ring every 8 cm
		for k in (1 if ring == 0 else 16):
			var p := pos + Vector2.from_angle(k * TAU / 16.0 + ring) * ring * 0.08
			if not cell(p.x, p.y, level):
				continue
			var d: float = sight.nearest(Vector3(p.x, y0, p.y), ROOMY)[0]
			if d < ROOMY:
				continue
			var score := -pos.distance_to(p)
			if score > best_score:
				best_score = score
				best = p
		if best_score > -1e8:
			break
	roomy_moved = pos.distance_to(best)
	pos = best
	# turn toward the longest open view, leaving your first look alone if it is already open
	if _free_ahead(pos, yaw) < FREE:
		var far := -1.0
		var turn := yaw
		for k in 24:
			var a := yaw + k * TAU / 24.0
			var f := _free_ahead(pos, a)
			var dir := Vector2(-sin(a), -cos(a))
			if not range(1, 11).all(func(m): return cell(pos.x + dir.x * m * 0.1, pos.y + dir.y * m * 0.1, level)):
				f *= 0.2      # no floor to walk onto: a long view over a table or a rail is not a way into the room
			if f > far + 0.01:
				far = f
				turn = a
		yaw = turn
	_place()

## a track's keys are [x, y, z, qx, qy, qz, qw, ...]: does it move a node more than 60 cm, or turn it more than 35 degrees?
func _moves_far(keys: Array) -> bool:
	if keys.size() < 2:
		return false
	var a: Array = keys[0]
	for k in keys:
		if Vector3(k[0] - a[0], k[1] - a[1], k[2] - a[2]).length() > 0.6:
			return true
		if absf(Quaternion(a[3], a[4], a[5], a[6]).normalized().dot(Quaternion(k[3], k[4], k[5], k[6]).normalized())) < 0.95:
			return true
	return false

## is the thing at `p` on screen with nothing solid in front of it? (small `own`: a wing thing is a point on its piece)
func in_view(p: Vector3, own := 0.35) -> bool:
	if sight == null or sight.tri == null:
		return true
	return sight.sees(self, p, own)

## where a thing sits for the view check: the middle of its box, else its point
func thing_view_point(i: int):
	var t: Dictionary = room.data.ix[i]
	if t.has("box"):
		return t.box[0]
	if t.has("pos"):
		return room.v3(t.pos)
	return null

# --- the floor

## A room may lay a floor of its own over the grid (the Great Stair, scripts/great_stair.gd): an object kept as the room's
## meta "floor_hook", with open(x, z, level) -> 1 open, 0 shut, -1 not mine; and floor_at(p, level) -> height, or NAN where it
## is not its floor. It works from floor_y, where you stand now, so a spiral that passes over itself gives the pass you are on.
var hook = null

func _hook():
	if hook == null and room.has_meta("floor_hook"):
		hook = room.get_meta("floor_hook")
	return hook

func cell(x: float, z: float, lv: int) -> bool:
	if _hook() != null:
		var o: int = hook.open(x, z, lv)
		if o >= 0:
			return o == 1
	var g: Dictionary = room.data.grid
	var i := roundi((x - g.x0) / g.cell)
	var j := roundi((z - g.z0) / g.cell)
	if i < 0 or j < 0 or i >= g.nx or j >= g.nz:
		return false
	return g.levels[lv].cells[j * int(g.nx) + i] == "1"

func height(p: Vector2) -> float:
	if _hook() != null:
		var h: float = hook.floor_at(p, level)
		if not is_nan(h):
			return h
	var g: Dictionary = room.data.grid
	var y: float = g.levels[level].y
	if g.heights.is_empty():
		return y
	var wide := int(ceil(g.nx / 2.0))
	var i := clampi(roundi((p.x - g.x0) / (g.cell * 2.0)), 0, wide - 1)
	var j := clampi(roundi((p.y - g.z0) / (g.cell * 2.0)), 0, int(g.heights.size() / wide) - 1)
	return y + g.heights[j * wide + i]

## a way in that starts up against the furniture: the web room's collision nudges you out, so find the nearest floor.
## Also after anything that may leave you off the floor (a ride, getting up, a floor that changes under you).
func _step_clear() -> void:
	if cell(pos.x, pos.y, level):
		return
	for ring in range(1, 80):     # up to 6 m: a ladder rolled away can leave a whole stretch of balcony
		for k in 24:
			var p := pos + Vector2.from_angle(k * TAU / 24.0) * ring * 0.08
			if cell(p.x, p.y, level):
				pos = p
				return

func _stand_height() -> void:
	floor_y = height(pos)

## one step, sliding along whatever is in the way
## People of the castle are not walked through: a step that brings you within 0.5 m of one, closer than you were, is not taken
## (you slide round them with the other axis, as along a wall).
func _person_in_the_way(to: Vector2) -> bool:
	var res = room.get_node_or_null("Residents")
	if res == null:
		return false
	var company = room.get_node_or_null("WalkWith")      # Elenwë, when she walks with you (companion_walk.gd): she steps aside, but you do not go through her
	var who: Array = res.people.values().duplicate()
	if company != null and company.fig != null and company.fig.visible:
		who.append(company.fig)
	for fig in who:
		var p: Vector3 = fig.global_position
		if absf(p.y - floor_y) > 1.6:      # on another floor: the gallery is not blocked by whoever stands in the hall below
			continue
		var now := Vector2(p.x, p.z).distance_to(pos)
		var then := Vector2(p.x, p.z).distance_to(to)
		if then < 0.5 and then < now:
			return true
	return false

func walk_to(to: Vector2) -> void:
	var was := pos
	_walk_to(to)
	if sight != null and sight.tri != null and ride.is_empty() and seat.is_empty() and pos != was:
		var y: float = room.data.eye + floor_y + _style_eye()
		var r: Vector3 = sight.step(Vector3(was.x, y, was.y), Vector3(pos.x, y, pos.y))
		pos = Vector2(r.x, r.z)

func _walk_to(to: Vector2) -> void:
	if _person_in_the_way(to):
		var a := Vector2(to.x, pos.y)
		var b := Vector2(pos.x, to.y)
		if cell(a.x, a.y, level) and not _person_in_the_way(a):
			pos = a
		elif cell(b.x, b.y, level) and not _person_in_the_way(b):
			pos = b
		return
	if cell(to.x, to.y, level):
		pos = to
	elif cell(to.x, pos.y, level):
		pos.x = to.x
	elif cell(pos.x, to.y, level):
		pos.y = to.y

# --- input

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or room.panel.visible:
			return
		if held:
			_holder().nudge(e.relative)
			return
		var by: Vector2 = Settings.look(e.relative)      # your look speed, and up and down reversed if you like
		yaw -= by.x
		pitch = clampf(pitch - by.y, -1.45, 1.45)
	elif e is InputEventMouseButton and e.pressed:
		var live := Slot.click_live(self)
		Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
		if room.panel.visible:
			if e.button_index == MOUSE_BUTTON_LEFT:
				room.turn(1)
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				room.turn(-1)
		elif live and e.button_index == MOUSE_BUTTON_LEFT:
			_key(KEY_E)      # click to use what you are looking at, take a seat or let go of what you hold
		elif live and e.button_index == MOUSE_BUTTON_RIGHT:
			_key(KEY_ESCAPE)      # right click: get up, or let go
	elif e is InputEventKey and e.pressed and not e.echo:
		var mine: bool = room.panel.visible or held or not seat.is_empty()
		_key(e.physical_keycode)
		if mine and e.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()      # else the settings screen would open on it too

func _key(k: Key) -> void:
	if k == KEY_F11:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if room.panel.visible:
		if k in [KEY_E, KEY_ENTER, KEY_ESCAPE, KEY_J]:
			room.close_page()
		elif k in [KEY_RIGHT, KEY_D]:
			room.turn(1)
		elif k in [KEY_LEFT, KEY_A]:
			room.turn(-1)
		return
	if held:
		if k in [KEY_E, KEY_ENTER, KEY_ESCAPE, KEY_BACKSPACE]:
			_holder().release()
			return
		if lean == null:
			return
		lean.release()      # any other key: stand back, then do what it does
	if k == KEY_BACKSPACE:
		room.leave()
	elif k == KEY_J:
		room.open_journal()
	elif k == KEY_ESCAPE:
		if not seat.is_empty():
			stand()
	elif k == KEY_E or k == KEY_ENTER:
		if not seat.is_empty():
			if not (room.extra != null and room.extra.has_method("seated_use") and room.extra.seated_use()):
				stand()
		elif ride.is_empty() and target >= 0:
			room.use(target)
	elif room.extra != null and room.extra.has_method("key_used") and room.extra.key_used(k):
		pass
	else:
		_mood_key(k)

## whoever has your eyes while they are held
func _holder() -> Node:
	return lean if lean != null else room.extra

func _mood_key(k: Key) -> void:
	var name_ := OS.get_keycode_string(k)
	var same := []
	for i in room.data.moods.size():
		if room.data.moods[i].key == name_:
			same.append(i)
	if same.is_empty():
		return
	var at: int = same.find(room.mood)
	if at < 0 and room.court_sky != null:
		at = same.find_custom(func(i): return room.data.moods[i].id in [room.court_sky.hour, room.court_sky.weather])
	room.set_mood(same[(at + 1) % same.size()])

# --- using things

## the room has started a use: follow its camera if it moves yours
func follow(i: int, step: Dictionary, play: Dictionary) -> void:
	if step.mode == "eye":
		return
	if step.mode == "sit":
		seat = {"i": i, "k": play.k, "play": play, "view": step.view, "back": [pos, yaw, pitch, level]}
	if step.has("cam"):
		var c: Array = step.cam[0]
		ride = {"play": play, "cam": step.cam, "mode": step.mode, "level": int(step.level),
			"off": [position - Vector3(c[1], c[2], c[3]), wrapf(yaw - c[4], -PI, PI), pitch - c[5]]}

func stand() -> void:
	if seat.is_empty():
		return
	# getting up: what the thing says goes back to how it was, and the next use sits you down again
	room.cursor[seat.i] = seat.k
	for k in seat.play.was_labels:
		room.labels[k] = seat.play.was_labels[k]
	for k in seat.play.was_enabled:
		room.enabled[k] = seat.play.was_enabled[k]
	room.plays.erase(seat.play)
	pos = seat.back[0]
	level = seat.back[3]
	pitch = clampf(pitch, -0.6, 0.6)
	seat = {}
	ride = {}
	_step_clear()     # where you sat from may have closed since (a door, the ladder, a floor the room took back)
	_stand_height()
	floor_y -= 0.3

func _ride_camera() -> void:
	var cam: Array = ride.cam
	var t: float = ride.play.t
	var i := 0
	while i < cam.size() - 1 and cam[i + 1][0] <= t:
		i += 1
	var a: Array = cam[i]
	var b: Array = cam[mini(i + 1, cam.size() - 1)]
	var w := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0) if b[0] > a[0] else 0.0
	var at := Vector3(a[1], a[2], a[3]).lerp(Vector3(b[1], b[2], b[3]), w)
	# it was filmed from somewhere else in the room: ease from where you stand into the film
	var keep := 1.0 - smoothstep(0.0, 0.8, t)
	position = at + ride.off[0] * keep
	yaw = lerp_angle(a[4], b[4], w) + ride.off[1] * keep
	pitch = lerpf(a[5], b[5], w) + ride.off[2] * keep

func _process(dt: float) -> void:
	dt = minf(dt, DebugFilm.max_step)
	_sight_gather()
	if lean != null and pos != lean.stood:      # moved from outside (a door, a film): you are not leaning any more
		lean.release()
	if held:
		# a controller turns your head, and here your head is the telescope
		if yaw != held_at.x or pitch != held_at.y:
			_holder().nudge(Vector2(held_at.x - yaw, held_at.y - pitch) / Settings.MOUSE)
			yaw = held_at.x
			pitch = held_at.y
		target = -1
		room.hint.text = ""
		room.hint.visible = false
		room.dot.visible = false
		return
	var f := _axis(KEY_W, KEY_UP) - _axis(KEY_S, KEY_DOWN)
	var s := _axis(KEY_D, KEY_RIGHT) - _axis(KEY_A, KEY_LEFT)
	if room.panel.visible:
		f = 0.0
		s = 0.0
	if not seat.is_empty() and (f != 0.0 or s != 0.0) and (ride.is_empty() or ride.play.t > 0.5):
		stand()
	if not ride.is_empty():
		_ride_camera()
		if ride.play.t >= ride.play.step.dur:
			if ride.mode == "walk":
				level = ride.level
				pos = Vector2(position.x, position.z)
				# a stair or a ladder leaves you where its film ended, which can be a hair off the floor's edge
				_step_clear()
				_stand_height()
			ride = {}
		rotation = Vector3(pitch, yaw, 0)
	elif not seat.is_empty():
		var v: Dictionary = seat.view
		position = position.lerp(Vector3(v.x, v.y, v.z), minf(1.0, dt * 4.0))
		rotation = Vector3(pitch, yaw, 0)
	else:
		var wish := Vector2(-sin(yaw) * f + cos(yaw) * s, -cos(yaw) * f - sin(yaw) * s).limit_length(1.0)
		var speed: float = room.data.run if Slot.down(self, KEY_SHIFT) else room.data.walk
		var step := speed * dt
		var was := pos
		var parts := maxi(1, int(ceil(step / 0.04)))
		for i in parts:
			walk_to(pos + wish * step / parts)
		var went := pos.distance_to(was)
		bob += went * 3.4
		stride += went
		if stride > (1.1 if Slot.down(self, KEY_SHIFT) else 0.65):
			stride = 0.0
			if room.air == null or not room.air.footfall(pos):      # gravel, wet stone, brass: chosen by the floor
				var steps: Array = room.STEPS.get(room.id, ["foley/footstep_fir_%d", 4])
				var own := false      # a rug or a hearthstone of the room's own comes before its style's floor
				if room.extra != null and room.extra.has_method("step_sound") and not room.extra.step_sound(pos, level).is_empty():
					steps = room.extra.step_sound(pos, level)
					own = true
				if not own and room.style != null and room.style.footstep(pos, level):
					steps = []
				if not steps.is_empty():
					room.sfx(steps[0] % (randi() % steps[1] + 1), 0, -9.0 if steps[0].contains("stone") else -13.0, randf_range(0.92, 1.08))
		_place(dt)
	target = look() if seat.is_empty() and ride.is_empty() and not room.panel.visible else -1
	var say := ""
	if target >= 0:
		say = "E   " + str(room.labels[target])
	elif not seat.is_empty():
		say = "E   get up"
	Subtitles.say_prompt(room.hint, say)      # cozy mode drops the key and softens the card
	room.hint.visible = room.hint.text != "" and not room.panel.visible
	room.dot.visible = not room.panel.visible
	room.dot.color = Color(1.0, 0.82, 0.48) if target >= 0 else Color(1.0, 0.94, 0.82, 0.55)

func _place(dt := 1.0) -> void:
	floor_y = lerpf(floor_y, height(pos), minf(1.0, dt * 8.0))
	position = Vector3(pos.x, room.data.eye + floor_y + sin(bob * 2.0) * 0.012 + _style_eye(), pos.y)
	rotation = Vector3(pitch, yaw, 0)

## the room's style may lower or lift your eye: a duck under a low beam, a soft floor, a floating step (scripts/style.gd)
func _style_eye() -> float:
	return room.style.eye_offset if room.style != null else 0.0

func _axis(a: Key, b: Key) -> float:
	return 1.0 if Slot.down(self, a) or Slot.down(self, b) else 0.0

# --- what you are looking at

func usable(i: int) -> bool:
	return room.enabled[i] and room.labels[i] != null and not room.data.ix[i].steps.is_empty()

## usable, and on screen with nothing solid in front of it: what a prompt is offered for (FWI-77). The rooms' own checks ask
## `usable` of a thing they have not yet stood in front of, so the view is a separate question.
func in_sight(i: int) -> bool:
	if room.data.kit == "tower":      # (the tower rooms aim with a ray, which is checked where it lands)
		return true
	var p = thing_view_point(i)
	if p == null:
		return true
	if room.data.kit == "court":      # things lie on the ground out of doors: look at a point above them, and let the ground and its plants be
		return in_view(p + Vector3.UP * 0.35, 0.8)
	return in_view(p)

func thing_pos(i: int) -> Vector3:
	var t: Dictionary = room.data.ix[i]
	if t.has("pos"):
		return room.v3(t.pos)
	# the tower rooms' things are their meshes: the middle of what you would look at
	var box := AABB()
	var first := true
	for m in meshes.get(i, []):
		var node: MeshInstance3D = m
		if node.mesh == null:
			continue
		var b: AABB = node.global_transform * node.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return Vector3.ZERO if first else box.get_center()

func look() -> int:
	if room.data.kit == "tower":
		var seen := _look_ray()
		# a door the castle built into a web-exported room (Castle.add_doors: the study's and Elenwe's way to the Great Stair) has no
		# mesh of the room's own for the ray to land on, so it is looked at by its box, as in the halls
		return seen if seen >= 0 else room.Castle.pick(room, self, true)
	if room.data.kit == "court":
		return _look_court()
	if room.data.kit == "halls":
		return room.Castle.pick(room, self)
	return _look_library()

# the tower rooms: whatever usable thing the middle of your view lands on first, if it is near enough
func _look_ray() -> int:
	var from := global_position
	var dir := -global_basis.z
	var best := -1
	var near_ := 8.0
	for i in meshes:
		if not usable(i):
			continue
		for m in meshes[i]:
			var node: MeshInstance3D = m
			if node.mesh == null or not (node.is_visible_in_tree() or node.has_meta("aim_hidden")):
				continue
			var back := node.global_transform.affine_inverse()
			var o: Vector3 = back * from
			var d: Vector3 = (back.basis * dir).normalized()
			if node.mesh.get_aabb().grow(0.001).intersects_ray(o, d) == null:
				continue
			var tri := _triangles(node.mesh)
			if tri == null:
				continue
			var hit := tri.intersect_ray(o, d)
			if hit.is_empty():
				continue
			var hit_at: Vector3 = node.global_transform * (hit.position as Vector3)
			var far_ := from.distance_to(hit_at)
			if far_ < near_ and sight != null and sight.tri != null and not sight.clear_line(from, hit_at, 0.3):
				continue
			if far_ < near_:
				near_ = far_
				best = i
	if best >= 0 and near_ > room.data.ix[best].range:
		return -1
	return best

var cache := {}
func _triangles(m: Mesh) -> TriangleMesh:
	if not cache.has(m):
		cache[m] = m.generate_triangle_mesh()
	return cache[m]

func _look_court() -> int:
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	var best := -1
	var score := 1e9
	for i in room.data.ix.size():
		if not usable(i) or not in_sight(i):
			continue
		var t: Dictionary = room.data.ix[i]
		var at := thing_pos(i)
		var to := Vector2(at.x, at.z) - pos
		var d := to.length()
		if d > t.range:
			continue
		var facing := 1.0 if d < 0.9 else ahead.dot(to / d)
		if facing < t.cone:
			continue
		var s := d - facing * 0.6
		if s < score:
			score = s
			best = i
	return best

func _look_library() -> int:
	var ahead := -global_basis.z
	var best := -1
	var score := -1e9
	for i in room.data.ix.size():
		if not usable(i) or not in_sight(i):
			continue
		var t: Dictionary = room.data.ix[i]
		if int(t.level) != level:
			continue
		var to := thing_pos(i) - position
		var d := to.length()
		# how far a thing is in reach: from your eye, but a thing lying low (the brass foxes by the hearth, 0.3 m up, range 1.4)
		# is not made out of reach by your eye being a metre and a half above it: the first metre of height is free, so you can
		# stand a comfortable arm's length away instead of pressed against the hearth
		if Vector3(to.x, maxf(absf(to.y) - 1.0, 0.0), to.z).length() > t.range:
			continue
		var facing := ahead.dot(to / maxf(d, 0.001))
		if facing < (0.4 if t.wide else 0.62):
			continue
		var s: float = facing - d * 0.15 - (0.25 if t.wide else 0.0)
		if s > score:
			score = s
			best = i
	return best
