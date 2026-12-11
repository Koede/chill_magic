extends Camera3D
## First-person walking on the web room's own floor plan (collide() and DEN.floorY in web/bedroom/playable.html).

const BODY := 0.26
const EYE := 1.62
const Subtitles := preload("res://scripts/subtitles.gd")
const THEM := 0.4          # how near you can walk to one of them
const GALLERY := 2.34
const KEYS := {KEY_1: "desk", KEY_2: "tea", KEY_3: "lamps", KEY_4: "sky", KEY_5: "shut", KEY_6: "ladder"}

var room: Node3D
var pos := Vector2()      # x and z
var yaw := 0.0
var pitch := 0.0
var floor_y := 0.0
var bob := 0.0
var up := false
var hint := Label.new()
var debug_keys := false       # 1 to 6 work the furniture from anywhere: only with -- --debugkeys, or a check that asks
var target := ""
var together                # scripts/together.gd: the menu, the bed, and where it points your eyes
var hands                   # scripts/room_things.gd: matches, the bench and shelf, seats, tea, pages, the hidden places
var bubble = null           # scripts/bubble_kitchen.gd (its walking numbers), unless -- --nobubble
var run = null              # scripts/castle_run.gd: the hallway beyond the blue door
var sight = null            # scripts/sight.gd: the room's solid pieces, for what you can see and how near a wall you stand
var sight_wait := 6         # frames before it is gathered: the room is whole by then

func _ready() -> void:
	Settings.home_view(self, 68.0)
	near = 0.03
	far = 60
	current = true
	debug_keys = Slot.has(self, "--debugkeys")
	if load("res://scripts/bubble_kitchen.gd").on(self):
		bubble = load("res://scripts/bubble_kitchen.gd")
	var s: Array = room.data.spawn
	pos = Vector2(s[0], s[2])
	yaw = room.data.yaw
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -70
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	Subtitles.prompt(hint)
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)

func occupied() -> bool:
	return together != null and (together.busy or together.in_bed)

func _unhandled_input(e: InputEvent) -> void:
	if occupied() and not (e is InputEventKey and e.pressed and e.physical_keycode in [KEY_ESCAPE, KEY_F11]):
		if e is InputEventMouseMotion and together.in_bed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_turn(e.relative)
			if together.cam.get("rest", false):
				together.cam.erase("look")      # turning your head takes the view over
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn(e.relative)
	elif e is InputEventMouseButton and e.pressed:
		var live := Slot.click_live(self)
		Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
		if live and e.button_index == MOUSE_BUTTON_LEFT:
			use()      # click to use what you are looking at, as E does
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k == KEY_E or k == KEY_ENTER:      # Esc and F11 belong to scripts/settings_menu.gd
			use()
		elif k == KEY_F and room.NAMES.has(target):
			room.folk.call_over(target)
		elif k == KEY_F and target.begins_with("run:who:"):
			run.send_back(target.get_slice(":", 2))
		elif k == KEY_G and together != null and not in_hall():
			together.hug_greet(["elenwe", "juniper"])
		elif debug_keys and KEYS.has(k):
			if KEYS[k] == "ladder":
				rolled = false      # worked from afar, it stays as you left it
			room.flip(KEYS[k])

func _turn(relative: Vector2) -> void:
	var by: Vector2 = Settings.look(relative)
	yaw -= by.x
	pitch = clampf(pitch - by.y, -1.4, 1.4)

func key(a: Key, b: Key) -> float:
	return 1.0 if Slot.down(self, a) or Slot.down(self, b) else 0.0

func _process(dt: float) -> void:
	dt = minf(dt, DebugFilm.max_step)
	_sight_gather()
	_ladder_home(dt)
	if occupied():
		if hands != null and together.in_bed:
			hands.stand(true)
		_directed(dt)
		return
	if hands != null and hands.holding():      # a page, a seat or a fade holds you where you are
		hands.hold(dt)
		target = "" if hands.reading != "" or hands.nook.fading else look()
		Subtitles.say_prompt(hint, "" if target == "" else "E   " + words(target))
		return
	var f := key(KEY_W, KEY_UP) - key(KEY_S, KEY_DOWN)
	var s := key(KEY_D, KEY_RIGHT) - key(KEY_A, KEY_LEFT)
	var wish := Vector2(-sin(yaw) * f + cos(yaw) * s, -cos(yaw) * f - sin(yaw) * s).limit_length(1.0)
	var step := (2.6 if Slot.down(self, KEY_SHIFT) else 1.55) * dt
	var was := pos
	pos = collide(pos + wish * step)
	if wish != Vector2.ZERO:
		pos = _round_them(pos)
		pos = _eye_clear(was, pos)
	bob += wish.length() * step * 3.4
	floor_y = lerpf(floor_y, GALLERY if up else floor_at(pos), minf(1.0, dt * (5.0 if up or floor_y > 0.05 else 10.0)))
	position = Vector3(pos.x, EYE + floor_y + sin(bob * 2.0) * 0.012, pos.y)
	rotation = Vector3(pitch, yaw, 0)
	target = look()
	var say := "" if target == "" else "E   " + words(target)
	if room.NAMES.has(target) and room.folk != null and room.folk.figures.has(target):
		say += "      F   " + ("send her back" if room.folk.figures[target].mode in ["coming", "with_you"] else "ask her over")
	Subtitles.say_prompt(hint, say)

# during a moment, or in bed, the scene says where your head is and what you look at
func _directed(dt: float) -> void:
	var cam: Dictionary = together.cam
	var k: float = 1.0 - exp(-float(cam.get("k", 3.0)) * dt * together.quick)
	# in bed your eyes are on the pillow unless the scene moves them, never back where you stood
	var at: Vector3 = together.bed_eye() if together.in_bed else Vector3(pos.x, EYE + floor_at(pos), pos.y)
	if cam.has("pos"):
		at = cam.pos.call()
	position = position.lerp(at, minf(1.0, k * 1.5)) if cam.has("k") and cam.k < 30.0 else at
	if cam.has("look"):
		var to: Vector3 = cam.look.call() - position
		if to.length() > 0.02:
			yaw = lerp_angle(yaw, atan2(-to.x, -to.z), k)
			pitch = lerpf(pitch, atan2(to.y, Vector2(to.x, to.z).length()), k)
	rotation = Vector3(pitch, yaw, together.roll)
	target = ""
	Subtitles.say_prompt(hint, "E   be with them" if together.in_bed and not together.busy else "")

func ladder_point() -> Vector3:
	var t := smoothstep(0.0, 1.0, room.parts.ladder.t)
	var a := deg_to_rad(lerpf(room.LADDER_PARK, room.LADDER_OUT, t))
	var r := lerpf(room.LADDER_FOOT + 0.06, 1.0, t)
	return Vector3(room.data.centre[0] + sin(a) * r, 1.25, room.data.centre[2] - cos(a) * r)

# the ladder is solid wherever it stands, its foot and its rails up to the top of your head, or your eyes go inside it
# (FWI-273)
func _off_ladder(p: Vector2) -> Vector2:
	var t := smoothstep(0.0, 1.0, room.parts.ladder.t)
	var a := deg_to_rad(lerpf(room.LADDER_PARK, room.LADDER_OUT, t))
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var out := Vector2(sin(a), -cos(a))
	var side := Vector2(-out.y, out.x)
	var q := Vector2((p - c).dot(out), (p - c).dot(side))
	var low := Vector2(lerpf(room.LADDER_FOOT, 0.8, t) - 0.05, -0.215)
	var high := Vector2(lerpf(room.LADDER_FOOT + 0.14, 1.2, t), 0.215)
	var edge := q.clamp(low, high)
	var v := q - edge
	if v.length() >= BODY:
		return p
	if v.length() > 0.0001:
		q = edge + v.normalized() * BODY
	else:      # inside it: out by the nearest side
		var gaps := [q.x - low.x, high.x - q.x, q.y - low.y, high.y - q.y]
		match gaps.find(gaps.min()):
			0: q.x = low.x - BODY
			1: q.x = high.x + BODY
			2: q.y = low.y - BODY
			3: q.y = high.y + BODY
	return c + out * q.x + side * q.y

# once you have climbed down, or rolled it out and walked off, it rolls back to its place; while you are up on the gallery
# it waits for you where you climb
var rolled := false       # you (or a saved visit) rolled it out, so it will take itself back
var climbed := false      # you have been up and come down since
var ladder_wait := 0.0

func _ladder_home(dt: float) -> void:
	var p: Dictionary = room.parts.ladder
	if up or (hands != null and hands.nook.inside):
		p.on = true
		rolled = true
		ladder_wait = 0.0
		return
	var l := ladder_point()
	if not (rolled and p.on) or not (climbed or Vector2(l.x - pos.x, l.z - pos.y).length() > 1.9):
		ladder_wait = 0.0
		return
	ladder_wait += dt
	if ladder_wait > (1.5 if climbed else 8.0):
		p.on = false      # quietly: nobody remarks on a ladder putting itself away
		rolled = false
		climbed = false

## beyond the blue door
func in_hall() -> bool:
	return run != null and not up and run.holds(pos)

func look() -> String:
	if in_hall():
		return run.look()
	var found := _look()
	var k: String = found if hands == null else hands.pick(found)
	return k if _in_view(k) else ""

func _look() -> String:
	var l := ladder_point()
	var flat := Vector2(l.x - pos.x, l.z - pos.y)
	if up:
		if room.wings.facing(self):
			return "wings"
		return "ladder" if flat.length() < 1.3 else ""
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	var best := ""
	var score := 0.72
	var bed := Vector3(-1.9, 0.7, 1.2) - position
	if Vector2(bed.x, bed.z).length() < 2.3 and ahead.dot(Vector2(bed.x, bed.z).normalized()) > 0.85:
		best = "bed"
		score = 0.85
	if flat.length() < 1.5 and ahead.dot(flat.normalized()) > score:
		best = "ladder"
		score = ahead.dot(flat.normalized())
	if together != null:
		for thing in together.things():
			var to_it: Vector3 = thing.pos - position
			var facing := (-global_basis.z).dot(to_it.normalized())
			if to_it.length() < thing.range and facing > maxf(score, 0.965):
				best = thing.id
				score = facing
	for who in room.NAMES:
		# judged across the floor: they sit and kneel, so their height says little about where you must look
		var at: Vector3 = room.person_pos(who)
		var to := Vector2(at.x, at.z) - pos
		var d := ahead.dot(to.normalized())
		# looking right at her wins over the ladder parked just beyond her (it is only picked at under 1.5 m)
		if to.length() < 1.6 and d > 0.8 and (d > score or (best == "ladder" and d > 0.93)):
			best = who
			score = d
	for k in room.parts:
		var p: Dictionary = room.parts[k]
		if p.pos == null:
			continue
		var to: Vector3 = p.pos - position
		var d := (-global_basis.z).dot(to.normalized())
		if to.length() < p.range and d > score:
			best = k
			score = d
	return best

func words(k: String) -> String:
	if k.begins_with("run:"):
		return run.words(k)
	if hands != null and hands.words(k) != "":
		return hands.words(k)
	if together != null:
		for thing in together.things():
			if thing.id == k:
				return thing.label
	if k == "bed":
		return "get into bed"
	if k == "wings":
		return "take the tower stair"
	if room.NAMES.has(k):
		return "talk to " + room.NAMES[k]
	if k != "ladder":
		return room.WORDS[k][1 if room.parts[k].on else 0]
	if up:
		return "climb down"
	return "climb the ladder" if room.parts.ladder.on else "roll the ladder out"

func use() -> void:
	if target == "":
		return
	if target.begins_with("run:"):
		run.use(target)
		return
	if hands != null and hands.use(target):
		return
	if together != null and target in ["hairpin", "violet"]:
		together.take(target)
		return
	if together != null and target == "bed":
		together.get_into_bed()
		return
	if together != null and room.NAMES.has(target):
		together.talk_to(target)
		return
	if target == "wings":
		room.wings.open()
		return
	if room.NAMES.has(target):
		room.say(target, ["hello", "hello", "idle", "stare"].pick_random())
	elif target != "ladder":
		room.flip(target)
	elif up:
		up = false
		climbed = true
		pos = collide(pos)
	elif room.parts.ladder.on:
		up = true
		climbed = false
	else:
		rolled = true
		climbed = false
		room.flip("ladder")

func collide(p: Vector2) -> Vector2:
	if run != null and not up:
		var through = run.collide(p)
		if through != null:
			return through
	if bubble != null and not up and not (hands != null and hands.nook.inside and p.x > 30.0):
		return _bubble_collide(p)
	return _tower_collide(p)

# ---------------------------------------------------------------- the kitchen bubble (scripts/bubble_kitchen.gd)
# You come and go only by its stair; either side of the stair, under the arch, the ledge has a rail.
func in_bubble(q: Vector2) -> bool:
	var v: Vector2 = bubble.rel(q)
	if v.length() > bubble.R2 - BODY - 0.02:
		return false
	return absf(bubble.off_axis(v)) <= bubble.PHI or bubble.tower_r(q) >= bubble.SOFFIT + BODY

func _tower_ok(q: Vector2) -> bool:
	return _tower_collide(q).distance_to(q) < 0.0001

const REACH := 0.5         # the farthest one step may push you aside
func _nearest_floor(p: Vector2, instead: Vector2) -> Vector2:
	for ring in range(1, 14):
		for i in 24:
			var q := p + Vector2.RIGHT.rotated(i * TAU / 24.0) * ring * 0.05
			if _tower_ok(q) or in_bubble(q):
				return q
	return instead

func _bubble_collide(p: Vector2) -> Vector2:
	var B = bubble
	var o: Vector2 = B.flat2(B.mid())
	var c: Vector2 = B.flat2(B.C)
	if not (in_bubble(p) or _tower_ok(p)):
		var v := p - o
		var lim: float = B.R2 - BODY - 0.02
		var inside: float = minf(v.length(), lim - 0.002)      # a hair inside the wall, or rounding makes it count as through it
		# pushed out of one thing into another (the desk's stool and the wall): pushed again until it is clear of both
		var settled := p
		for i in 8:
			if _tower_ok(settled):
				break
			settled = _tower_collide(settled)
		var tries := [settled, o + v.normalized() * inside, c + (p - c).normalized() * (B.SOFFIT + BODY + 0.001)]
		for s in [-1.0, 1.0]:      # onto the stair, at the same distance from the bubble's middle
			tries.append(o + B.flat2(B.dir(B.TH + 180.0 + s * B.PHI)) * inside)
		var best: Vector2 = tries[0]
		var near := INF
		for q in tries:
			if (in_bubble(q) or _tower_ok(q)) and q.distance_to(p) < near:
				best = q
				near = q.distance_to(p)
		if near > REACH and B.tower_r(p) < B.SOFFIT + BODY:      # nothing clear close by: the nearest bit of floor, never one across the room (FWI-256)
			best = _nearest_floor(p, best)
		p = best
	# the stair's sides: its rails from the ledge down to the foot (out under the bubble's ceiling, a single low step, open)
	for side in [-1.0, 1.0]:
		var d: Vector2 = B.flat2(B.dir(B.TH + 180.0 + side * B.PHI))
		var on: Vector2 = o + d * clampf((p - o).dot(d), B.R_TOP, B.R_FOOT)
		var away := p - on
		if away.length() < BODY and away.length() > 0.0001 and B.tower_r(on) < B.SOFFIT + BODY:
			p = on + away.normalized() * BODY
	# the tea table, and Juniper's cushion beside it
	for circle in [[o, 0.36], [B.juniper_spot(), 0.2]]:
		var w: Vector2 = p - circle[0]
		if w.length() < circle[1] + BODY and w.length() > 0.0001:
			p = circle[0] + w.normalized() * (circle[1] + BODY)
	return p

func _tower_collide(p: Vector2) -> Vector2:
	var d: Dictionary = room.data
	var den: Dictionary = d.den
	var c := Vector2(d.centre[0], d.centre[2])
	if hands != null and hands.nook.inside and p.x > 30.0:
		return hands.nook.collide(p)
	if up:
		var r := p - c
		return c + (r.normalized() if r.length() > 0.001 else Vector2.RIGHT) * clampf(r.length(), 1.6, d.radius - 0.42)
	var rad: float = d.radius
	var lim := rad - BODY - 0.02
	var o := p - c
	var dc := Vector2(c.x + den.z, c.y - den.x)
	var e := p - dc
	var dlim: float = den.r - BODY - 0.02
	if o.length() > lim and e.length() > dlim:
		var q := Vector2(c.y - p.y, p.x - c.x)      # plan axes
		var u := Vector2(cos(deg_to_rad(den.th)), sin(deg_to_rad(den.th)))
		var al := q.dot(u)
		var lt := q.y * u.x - q.x * u.y
		var lw := rad * sin(deg_to_rad(den.half)) - BODY - 0.02
		var aisle := q.y > 1.5 and absf(q.x) < 0.14 and q.y < 3.3
		var steps: bool = al > 1.5 and al < den.d and absf(lt) < lw
		if not aisle and not steps:
			var qa := Vector2(clampf(q.x, -0.14, 0.14), clampf(q.y, 1.5, 3.3))
			var sa := clampf(al, 1.5, den.d)
			var sl := clampf(lt, -lw, lw)
			var da := q.distance_to(qa)
			var dt := o.length() - lim
			var dd := e.length() - dlim
			var ds := Vector2(al - sa, lt - sl).length()
			var m := minf(minf(da, dt), minf(dd, ds))
			if m == ds:
				var w := Vector2(sa * u.x - sl * u.y, sa * u.y + sl * u.x)
				p = Vector2(c.x + w.y, c.y - w.x)
			elif m == da:
				p = Vector2(c.x + qa.y, c.y - qa.x)
			elif m == dd:
				p = dc + e.normalized() * dlim
			else:
				p = c + o.normalized() * lim
	for b in (d.solids if hands == null else d.solids + hands.cozy.solids()):
		var edge := Vector2(clampf(p.x, b.x0, b.x1), clampf(p.y, b.z0, b.z1))
		var v := p - edge
		if v.length() >= BODY:
			continue
		if v.length() > 0.0001:
			p = edge + v.normalized() * BODY
		else:
			var m2 := minf(minf(p.x - b.x0, b.x1 - p.x), minf(p.y - b.z0, b.z1 - p.y))
			if is_equal_approx(m2, p.x - b.x0):
				p.x = b.x0 - BODY
			elif is_equal_approx(m2, b.x1 - p.x):
				p.x = b.x1 + BODY
			elif is_equal_approx(m2, p.y - b.z0):
				p.y = b.z0 - BODY
			else:
				p.y = b.z1 + BODY
	return _off_ladder(p)

# you go round them, never through: at home their seats are solid, up and about they are too
func _round_them(p: Vector2) -> Vector2:
	if up or room.folk == null or not room.folk.get("figures") is Dictionary:
		return p
	for who in room.folk.figures:
		var f: Dictionary = room.folk.figures[who]
		if f.get("mode", "home") in ["home", "scene_lie"]:
			continue
		var v: Vector2 = p - f.at
		if v.length() < THEM:
			p = collide(f.at + (v.normalized() if v.length() > 0.01 else Vector2.RIGHT) * THEM)
	return p

# is this spot on the floor (not in a wall or a piece of furniture)? Used to send Elenwë and Juniper walking.
func clear_at(p: Vector2) -> bool:
	var was := up
	up = false
	var q := collide(p)
	up = was
	return q.distance_to(p) < 0.02

func floor_at(p: Vector2) -> float:
	if run != null and run.holds(p):
		return run.floor_y
	if bubble != null:
		var y: float = bubble.floor_at(p)
		if not is_nan(y):
			return y
	var den: Dictionary = room.data.den
	var q := Vector2(room.data.centre[2] - p.y - den.x, p.x - room.data.centre[0] - den.z)
	if q.length() > den.r:
		return 0.0
	var b := wrapf(rad_to_deg(q.angle()) - den.back, -180.0, 180.0)
	if absf(b) > den.phi + 2:
		return den.y
	var k := floori((den.r - q.length()) / den.step)
	return den.y if k >= 2 else -(k + 1) * den.rise


# ---------------------------------------------------------------- what is in view, and keeping your eye out of walls
# FWI-77: a prompt is for something on screen with nothing solid in front of it. FWI-273: your eye stays CLEAR from any wall,
# pier, bookcase or rail, whatever the floor plan says is walkable.
func _sight_gather() -> void:
	if sight != null:
		return
	sight_wait -= 1
	if sight_wait > 0:
		return
	var skip: Array = []
	for k in room.parts:
		for m in room.parts[k].moves:
			skip.append(m.n)
	for p in room.data.people:
		skip.append(room.nodes.get(p.node))
	skip.append(room.nodes.get("n1520"))      # the blue door swings
	var roots: Array = [room.get_child(0), room.get_node_or_null("BubbleKitchen")]      # the room's model, and the kitchen built on it
	sight = load("res://scripts/sight.gd").gather(roots, skip, Vector3(room.data.centre[0], 2.0, room.data.centre[2]), 14.0)

func _eye_clear(was: Vector2, to: Vector2) -> Vector2:
	if sight == null or up or (run != null and run.holds(to)) or (hands != null and hands.nook.inside):
		return to
	var y := EYE + floor_y
	var r: Vector3 = sight.step(Vector3(was.x, y, was.y), Vector3(to.x, y, to.y))
	return Vector2(r.x, r.z)

func _point_of(k: String):
	if k == "" or k == "stand" or k == "wings" or k.begins_with("run:"):
		return null
	if k == "bed":
		return Vector3(-1.9, 0.7, 1.2)
	if k == "ladder":
		return ladder_point()
	if room.NAMES.has(k):
		return room.person_pos(k) + Vector3(0, 1.0, 0)
	if hands != null:
		var t: Dictionary = hands.find(k)
		if not t.is_empty():
			return t.pos.call()
	if room.parts.has(k) and room.parts[k].pos != null:
		return room.parts[k].pos
	return null

func _in_view(k: String) -> bool:
	if sight == null or up or in_hall() or (hands != null and hands.nook.inside):
		return true
	var p = _point_of(k)
	if p == null:
		return true
	var own := 0.9 if k in ["bed", "desk", "tea"] or room.NAMES.has(k) else 0.45
	return sight.sees(self, p, own)
