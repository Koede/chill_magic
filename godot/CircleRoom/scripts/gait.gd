extends RefCounted
## How you walk, in every room alike (wing_walk.gd, walker.gd, rooftops.gd, forest.gd, bath.gd): you gather pace and come
## to rest over part of a step instead of starting and stopping like a switch, your head dips as each foot lands, and you
## breathe when you stand. Head movement is off when `sway` is off in the settings; the weight of the walk is not.
## Each frame: `move()` says how far to go, then `met()` is told how far you got, then `head()` moves the eye.

const Pad := preload("res://scripts/pad.gd")
const GATHER := 0.11       # seconds to most of your pace: under a quarter of a metre is lost to it
const SETTLE := 0.075      # and to a stop
const DIP := 0.011         # metres your eye drops as a foot lands, at a walk; twice that at a run
const SIDE := 0.007        # metres from foot to foot
const ROLL := 0.0016       # radians, the same way
const LEAN := 0.006        # radians into a sidestep
const BREATH := 0.0022     # metres, standing still

var v := Vector2.ZERO      # metres a second, x and z
var phase := 0.0           # footfalls so far: a foot is down at every whole number
var fell := false          # a foot came down this frame
var _much := 0.0           # 0 standing, 1 walking, 2 running
var _lean := 0.0
var _still := 0.0
var _clock := 0.0
var _quiet := false        # a self-check: no breathing, so two pictures of a still room are the same picture

func _init() -> void:
	_quiet = Array(OS.get_cmdline_user_args()).any(func(a): return a.ends_with("test") or a.ends_with("shots"))

## which way the keys or the stick ask for, across the floor, no longer than 1 (a stick half over is a stroll)
static func wish(me: Node, yaw: float) -> Vector2:
	var s := _key(me, KEY_D, KEY_RIGHT) - _key(me, KEY_A, KEY_LEFT)
	var f := _key(me, KEY_W, KEY_UP) - _key(me, KEY_S, KEY_DOWN)
	if (s != 0.0 or f != 0.0) and Pad.lean != Vector2.ZERO:
		s = Pad.lean.x
		f = -Pad.lean.y
	return Vector2(-sin(yaw) * f + cos(yaw) * s, -cos(yaw) * f - sin(yaw) * s).limit_length(1.0)

## are you hurrying: Shift held, or, if the settings say so, Shift pressed once and until you stand still
static var _hurrying := false
static var _was := false
static func hurry(me: Node) -> bool:
	var down: bool = Slot.down(me, KEY_SHIFT)
	if not Settings.values.hurry_toggle:
		return down
	if down and not _was:
		_hurrying = not _hurrying
	_was = down
	if _hurrying and not down and wish(me, 0.0) == Vector2.ZERO:
		_hurrying = false
	return _hurrying

static func _key(me: Node, a: Key, b: Key) -> float:
	return 1.0 if Slot.down(me, a) or Slot.down(me, b) else 0.0

## metres to go this frame, for a top speed of `top`
func move(want: Vector2, top: float, dt: float) -> Vector2:
	want *= top
	var k := GATHER if want != Vector2.ZERO else SETTLE
	v = want + (v - want) * exp(-dt / k)
	if want == Vector2.ZERO and v.length() < 0.05:
		v = Vector2.ZERO
	return v * dt

## how far you really got, and how long your steps are: a wall takes the pace out of you
func met(went: Vector2, dt: float, pace := 0.65) -> void:
	var far := went.length()
	if dt > 0.0 and far < v.length() * dt * 0.98:
		v = went / dt
	var was := floorf(phase)
	phase += far / maxf(0.2, pace)
	fell = floorf(phase) > was
	_much = lerpf(_much, clampf(v.length() / 1.7, 0.0, 2.0), 1.0 - exp(-dt * 7.0))

## you sat down, or were put somewhere
func rest() -> void:
	v = Vector2.ZERO
	fell = false
	_much = 0.0
	_lean = 0.0

## where your eye is beside where it would be if you glided: metres in the world, and `tilt` as [pitch, roll]
var tilt := Vector2.ZERO
func head(yaw: float, dt: float) -> Vector3:
	_clock += dt
	var k := 1.0 if Settings.values.sway else 0.0
	var right := Vector2(cos(yaw), -sin(yaw))
	_lean = lerpf(_lean, clampf(v.dot(right) / 1.7, -1.5, 1.5), 1.0 - exp(-dt * 6.0))
	_still = lerpf(_still, 0.0 if _much > 0.05 or _quiet else 1.0, 1.0 - exp(-dt * 1.5))
	var foot := sin(phase * PI)                    # left, then right
	var down := 0.5 + 0.5 * cos(phase * TAU)       # 1 as the foot lands
	tilt = Vector2(-0.0022 * down * _much, -ROLL * foot * _much - LEAN * _lean) * k
	var up := (-DIP * down * _much + sin(_clock * 1.35) * BREATH * _still) * k
	return Vector3(right.x * foot * SIDE * _much * k, up, right.y * foot * SIDE * _much * k)
