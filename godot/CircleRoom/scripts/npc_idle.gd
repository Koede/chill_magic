extends Node
## The life of a resident or villager (a child of the figure): where it goes, where it looks, and what it does while it stands.
## The body itself (planted feet, weight, breath, eyes, blinks, hands) is scripts/body_motion.gd; this decides.
##   it notices you a moment after you come near, meets your eye and looks away again as people do, turns to you if you stand close,
##   and sometimes waves; alone, it looks about, shifts its weight, clasps its hands or sees to a cuff
##   it strolls near home (residents.gd sets `wander`) or walks a route somebody puts in `queue` (crowd.gd, companion_walk.gd)
##   speak(text) moves its mouth and hands to the words; regard(who) has it look at somebody else

const Body := preload("res://scripts/body_motion.gd")
const SEE := 4.5
const NEAR := 2.8                       # inside this it turns its body to you, and back when you leave
const MAX_YAW := deg_to_rad(68.0)
const MAX_PITCH := deg_to_rad(24.0)
const SLOW := 1.3                       # and coming to a stop at the end of a walk
const HALT := 3.2                       # and when it has to stop now

var fig: Node3D
var skel: Skeleton3D
var body                                # body_motion.gd
var base_yaw := 0.0                     # the way it faces when nothing turns it; anyone may set this, and it turns there on its feet
var t := randf() * 10.0
var turn := 0.0                         # its turn from base_yaw, towards you
var wander := 0.0                       # metres from home it strolls (0 = stands); residents.gd sets these
var home := Vector3.ZERO
var host: Node
var queue := []                         # the waypoints of the walk in hand
var wait := 3.0                         # seconds left to stand at a place
var walking := false
var speed := 0.85                       # metres a second: an unhurried walk
var pick_up := 1.5                      # metres a second, each second, setting off; more for someone keeping up with you
var v := 0.0                            # the speed it has now
var every_frame := false                # a check wants the body worked out every frame, seen or not

var _yaw := 0.0
var _yaw_v := 0.0
var _wrote := 0.0
var _go := Vector3.ZERO
var _way := 0.0                         # the heading it is walking on
var _owed := 0.0
# looking
var _aware := -1.0                      # seconds since it noticed you; below 0 it has not
var _notice := 0.0
var _contact := true
var _look_t := 0.0
var _away := Vector2.ZERO
var _spot := Vector2.ZERO
var _spot_t := 0.0
var _regard: Node3D
var _regard_t := 0.0
var _next_gesture := 6.0
var _warm := 0.0                        # how pleased it is to see you, fading
var _hello := false

func _ready() -> void:
	fig = get_parent()
	base_yaw = fig.rotation.y
	_yaw = base_yaw
	_wrote = _yaw
	body = Body.make(fig, hash(str(fig.name)) if fig.has_meta("resident") else 0)
	if body == null:
		set_process(false)
		return
	skel = body.skel
	wait = 2.0 + randf() * 4.0
	_next_gesture = randf_range(3.0, 14.0)
	if not body.upright:
		body.take("lap")

## it says this (its mouth and hands go with the words)
func speak(text: String) -> void:
	if body != null:
		body.say(text)

## it looks at someone else for a while: whoever it is talking with
func regard(who: Node3D, secs := 4.0) -> void:
	_regard = who
	_regard_t = secs

## speak() for a figure, if it has a life at all
static func speak_as(figure: Node, text: String) -> void:
	if figure == null:
		return
	for c in figure.get_children():
		if c.has_method("speak"):
			c.speak(text)
			return

static func of(figure: Node) -> Node:
	if figure != null:
		for c in figure.get_children():
			if c.has_method("regard"):
				return c
	return null

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or delta <= 0.0:
		return
	t += delta
	var to := cam.global_position - (fig.global_position + Vector3(0, body.height * 0.93, 0))
	var d := Vector2(to.x, to.z).length()
	_walk(delta, d)
	_face_about(delta, to, d)
	_look(delta, to, d)
	_fidget(delta, d)
	body.v = v
	body.go = _go
	# out of sight it is worked out a few times a second, far off a little less often than every frame
	_owed += delta
	var due := 0.0
	if not every_frame:
		if d > 3.0 and not cam.is_position_in_frustum(fig.global_position + Vector3(0, 0.9, 0)) and not cam.is_position_in_frustum(fig.global_position + Vector3(0, 1.6, 0)):
			due = 0.1
		elif d > 16.0:
			due = 0.04
	if _owed >= due:
		body.apply(_owed)
		_owed = 0.0

# ------------------------------------------------------------------ turning

func _face_about(delta: float, to: Vector3, d: float) -> void:
	if absf(wrapf(fig.rotation.y - _wrote, -PI, PI)) > 0.001:      # somebody turned the figure itself
		_yaw = fig.rotation.y
		_yaw_v = 0.0
	# close to you it turns its body, not just its head; it does not shuffle round after every step you take
	if d < NEAR and _aware > 0.35 and not walking and body.legs:
		var rel := wrapf(atan2(-to.x, -to.z) - _parent_yaw() - base_yaw, -PI, PI)
		if absf(wrapf(rel - turn, -PI, PI)) > 0.5:
			turn = clampf(rel * 0.85, -deg_to_rad(80), deg_to_rad(80))
	elif walking or d > NEAR + 0.6:
		turn = 0.0
	var goal := base_yaw + turn
	var most := 2.8 if v > 0.2 else 1.9
	var err := wrapf(goal - _yaw, -PI, PI)
	_yaw_v += (clampf(err * 4.5, -most, most) - _yaw_v) * (1.0 - exp(-9.0 * delta))
	_yaw += _yaw_v * delta
	fig.rotation.y = _yaw
	_wrote = fig.rotation.y

func _parent_yaw() -> float:
	var p := fig.get_parent() as Node3D
	return p.global_rotation.y if p != null else 0.0

# ------------------------------------------------------------------ looking

func _toward(to: Vector3) -> Vector2:
	var rel := wrapf(atan2(-to.x, -to.z) - fig.global_rotation.y, -PI, PI)
	return Vector2(rel, atan2(to.y, maxf(Vector2(to.x, to.z).length(), 0.15)))

func _look(delta: float, to: Vector3, d: float) -> void:
	_regard_t -= delta
	_look_t -= delta
	_spot_t -= delta
	_warm = move_toward(_warm, 0.14, delta * 0.07)
	var you := _toward(to)
	# you are noticed a beat after you come into its view, or at once if you come right up to it
	if d < SEE and (absf(you.x) < deg_to_rad(115) or d < 1.2):
		if _aware < 0.0:
			_notice -= delta
			if _notice <= 0.0:
				_aware = 0.0
				_contact = true
				_look_t = randf_range(2.0, 4.0)
				_warm = 0.55
				_hello = not _hello and d > 2.0 and not walking and randf() < 0.3
				if _hello and body.upright and not body.held.R:
					body.take("wave")
		else:
			_aware += delta
	elif d > SEE + 0.8 or _aware < 0.0:
		_aware = -1.0
		_notice = randf_range(0.15, 0.55)
	var want := _spot
	body.look_rate = 1.0
	body.smile = 0.05
	if _regard_t > 0.0 and is_instance_valid(_regard) and _regard.is_inside_tree():
		var at := _regard.global_position + Vector3(0, 1.5, 0) - (fig.global_position + Vector3(0, body.height * 0.93, 0))
		want = _toward(at)
		if _look_t <= 0.0:
			_contact = not _contact
			_look_t = randf_range(2.0, 4.5) if _contact else randf_range(0.5, 1.3)
			_away = Vector2(randf_range(-0.4, 0.4), randf_range(-0.25, 0.08))
		if not _contact:
			want += _away
		body.smile = 0.12
	elif _aware >= 0.0 and absf(you.x) < deg_to_rad(120):
		# people do not stare: a look, a glance aside, and back. Speaking, they look away more; further off, they look less
		if _look_t <= 0.0:
			_contact = not _contact
			if _contact:
				_look_t = randf_range(1.6, 3.4) if body.talking() > 0.0 else (randf_range(2.6, 6.0) if d < NEAR else randf_range(1.2, 2.6))
			else:
				_look_t = randf_range(0.5, 1.5) if d < NEAR else randf_range(1.8, 5.0)
				_away = Vector2((1.0 if randf() < 0.5 else -1.0) * randf_range(0.18, 0.5), randf_range(-0.3, 0.1))
		want = you if _contact else you + _away
		body.smile = _warm if d < NEAR + 0.6 else _warm * 0.5
		body.look_rate = 1.25 if _contact else 0.9
	elif walking:
		if _spot_t <= 0.0:          # mostly where it is going, now and then something to the side
			_spot_t = randf_range(1.0, 3.2)
			_spot = Vector2(randf_range(-0.7, 0.7), randf_range(-0.1, 0.15)) if randf() < 0.3 else Vector2(0.0, randf_range(-0.2, -0.04))
		want = _spot + Vector2(wrapf(atan2(-_go.x, -_go.z) - fig.global_rotation.y, -PI, PI) * 1.1, 0.0)
	elif _spot_t <= 0.0:
		_spot_t = randf_range(1.2, 5.0)
		_spot = Vector2(randfn(0.0, 0.38), randfn(-0.06, 0.13))
		want = _spot
	body.gaze = Vector2(clampf(want.x, -MAX_YAW, MAX_YAW), clampf(want.y, -MAX_PITCH, MAX_PITCH))

# ------------------------------------------------------------------ small things to do

func _fidget(delta: float, d: float) -> void:
	if not body.upright:
		if body.gesture == "":
			body.take("lap")
		return
	if walking or body.gesture != "" or body.talking() > 0.0:
		return
	_next_gesture -= delta
	if _next_gesture > 0.0:
		return
	_next_gesture = randf_range(7.0, 22.0)
	if body.held.L or body.held.R:
		return
	body.take(["clasp", "clasp", "cuff", "belt"].pick_random() if d > NEAR else ["clasp", "clasp", "belt"].pick_random())

# ------------------------------------------------------------------ walking

func _left_to_go() -> float:
	var at := fig.position
	var sum := 0.0
	for p in queue:
		sum += Vector2(p.x - at.x, p.z - at.z).length()
		at = p
		if sum > 2.5:
			break
	return sum

## Wandering: stand a while, then walk to another spot near home along a route that keeps clear of furniture (residents.gd route), stand again.
## It stops and stays put while you are near (you are being talked to). It gathers speed, rounds its corners and slows to arrive.
func _walk(delta: float, d_player: float) -> void:
	if wander > 0.0 and host != null:
		if not walking:
			if d_player < 2.2:
				wait = maxf(wait, 1.5)               # you are here: it stays and looks at you
			wait -= delta
			if wait <= 0.0:
				_pick()
		elif d_player < 1.3:
			queue.clear()                             # you stepped in front of it: it stops where it is
			walking = false
			wait = 3.0
	if walking and queue.is_empty():
		walking = false
	if not walking:
		if v > 0.0:
			v = move_toward(v, 0.0, HALT * delta)
			fig.position += _local(_go) * v * delta
		return
	while queue.size() > 1 and Vector2(queue[0].x - fig.position.x, queue[0].z - fig.position.z).length() < 0.34:
		queue.pop_front()                     # look past the near points of the grid's zigzag: the corner is rounded
	var to: Vector3 = queue[0] - fig.position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.025:
		queue.pop_front()
		if queue.is_empty():
			walking = false
			wait = 5.0 + randf() * 9.0
		return
	# it steers: the way it goes swings round to the next point, tighter the nearer that is, so a corner is walked as a curve
	var heading := atan2(-to.x, -to.z)
	if v < 0.05:
		_way = heading
	else:
		_way += clampf(wrapf(heading - _way, -PI, PI), -1.0, 1.0) * minf(1.0, delta * maxf(4.0, v * 5.0) * (1.0 + 2.5 * smoothstep(0.45, 0.1, dist)))
	if dist > 0.15:
		base_yaw = wrapf(_way, -PI, PI)
	var off := absf(wrapf(_way - _yaw, -PI, PI))
	var miss := absf(wrapf(heading - _way, -PI, PI))
	var want := minf(speed, sqrt(2.0 * SLOW * _left_to_go()) + 0.06)
	if off > 1.0 and dist > 0.15 and v < 0.3:
		want = 0.0                            # turn before setting off
	elif dist > 0.15:
		want *= lerpf(1.0, 0.5, smoothstep(0.35, 1.2, maxf(off, miss)))
	v = move_toward(v, want, (pick_up if want > v else HALT) * delta)
	var dir := Vector3(-sin(_way), 0.0, -cos(_way))
	fig.position += dir * minf(v * delta, dist)
	_go = _global(dir)

func _global(dir: Vector3) -> Vector3:
	return dir.rotated(Vector3.UP, _parent_yaw())

func _local(dir: Vector3) -> Vector3:
	return dir.rotated(Vector3.UP, -_parent_yaw())

func _pick() -> void:
	for i in 8:
		var a := randf() * TAU
		var target := home + Vector3(cos(a), 0, sin(a)) * (0.8 + randf() * (wander - 0.8))
		var route: Array = host.route(fig.position, target)
		if route.size() >= 2 and route.size() < 60:
			queue = route
			queue.pop_front()
			walking = true
			return
	wait = 6.0
