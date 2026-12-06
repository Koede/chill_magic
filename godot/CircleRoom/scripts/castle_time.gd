extends Node
## The castle's one clock (autoload CastleTime): the hour carries from room to room, so a candle lit at dusk in the
## Entrance Hall is still lit when you come back from the library, and the halls go quiet after midnight wherever you
## are. An hour takes 75 s, as it always has in the circle room (sky.gd), whose T and H keys set and hold this clock.
##
## Read it with CastleTime.hour and CastleTime.run (the game's own clock), or CastleTime.at(node) for the clock of the
## copy of the game that node is in: in the debug grid (scripts/slot.gd) four copies run side by side and each keeps
## its own hour, so a check in one cell turning the hour does not move the others.
## phase(hour) names the part of the day; hour_changed fires once a whole hour has struck.
## Saved in user://clock.cfg (never while a self-check runs), with how many days have passed.

signal hour_changed(hour: int)

const HOUR_SECONDS := 75.0
const START := 22.0          # a new game begins at night, as the circle room always has
const PATH := "user://clock.cfg"
const EVERY := 10.0
## where each part of the day begins (hours, 0-24); phase() walks these from the top
const PHASES := [[5.0, "dawn"], [8.5, "day"], [17.0, "dusk"], [20.0, "evening"], [23.0, "late"]]

var hour := START
var run := true
var day := 0
var loaded := false         # the clock was read back from the last time you played
var _clocks := {}           # a grid cell's viewport -> {hour, run, day, driver}
var _main := {"hour": START, "run": true, "day": 0, "driver": null}
var _left := EVERY
var _struck := int(START)
var _checking := false      # a self-check is running: see _process
var _free_running := false  # --clockruns: let it run even then

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_checking = _testing()
	_free_running = "--clockruns" in OS.get_cmdline_user_args()
	_flags(_main, OS.get_cmdline_user_args())
	_mirror()
	_struck = int(_main.hour)
	if _testing():
		return
	var f := ConfigFile.new()
	if f.load(PATH) == OK:
		_main.hour = fposmod(float(f.get_value("clock", "hour", START)), 24.0)
		_main.run = bool(f.get_value("clock", "run", true))
		_main.day = int(f.get_value("clock", "day", 0))
		loaded = true
	_flags(_main, OS.get_cmdline_user_args())     # --hour= and --holdclock win over the saved clock
	_mirror()
	_struck = int(_main.hour)

## --hour=H starts the clock at that hour, --holdclock holds it (for pictures and checks)
static func _flags(c: Dictionary, args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("--hour="):
			c.hour = fposmod(float(a.trim_prefix("--hour=")), 24.0)
		elif a == "--holdclock":
			c.run = false

## the clock of the copy of the game `n` is in, as a Dictionary {hour, run, day}
func at(n: Node) -> Dictionary:
	var vp := n.get_viewport() if n != null and n.is_inside_tree() else null
	if vp == null or not vp.has_meta("slot"):
		return _main
	if not _clocks.has(vp):
		_clocks[vp] = {"hour": START, "run": true, "day": 0, "driver": null}
		_flags(_clocks[vp], vp.get_meta("args") if vp.has_meta("args") else PackedStringArray())
	return _clocks[vp]

## set the hour (and whether it runs) for `n`'s copy of the game
func set_hour(n: Node, h: float, flows = null) -> void:
	var c := at(n)
	var was := float(c.hour)
	c.hour = fposmod(h, 24.0)
	if flows != null:
		c.run = bool(flows)
	if c == _main:
		_mirror()
		if int(was) != int(c.hour):
			_struck = int(c.hour)
			hour_changed.emit(_struck)

## a room that keeps the hour itself (the circle room's sky.gd) says so: the clock then follows it and does not run on its own
func drive(n: Node) -> void:
	at(n).driver = n

static func phase(h: float) -> String:
	var name_: String = "night"
	for p in PHASES:
		if h >= p[0]:
			name_ = p[1]
	return name_

## hours from a to b going forward round the clock (0 to 24)
static func ahead(a: float, b: float) -> float:
	return fposmod(b - a, 24.0)

## true if the hour h lies in the stretch from a to b, going forward (a stretch can run past midnight)
static func within(h: float, a: float, b: float) -> bool:
	return ahead(a, h) < ahead(a, b)

var _seen := [START, true]      # hour and run as last written to the plain fields

func _mirror() -> void:
	hour = _main.hour
	run = _main.run
	day = _main.day
	_seen = [hour, run]

func _process(dt: float) -> void:
	# someone outside may have written the plain fields (a check, the weather): take them as the main clock's
	# (only what changed since this clock last wrote them, so a change made through at() is not undone)
	if not is_equal_approx(hour, _seen[0]) or run != _seen[1]:
		_main.hour = fposmod(hour, 24.0)
		_main.run = run
	for c in [_main] + _clocks.values():
		# while a self-check runs, a room without its own clock holds the hour it was given (a check sets the hour it needs)
		if c.run and not _driven(c) and (_free_running or (not _checking and c == _main)):
			_advance(c, dt / HOUR_SECONDS)
	for vp in _clocks.keys():
		if not is_instance_valid(vp):
			_clocks.erase(vp)
	_mirror()
	if int(_main.hour) != _struck:
		_struck = int(_main.hour)
		hour_changed.emit(_struck)
	_left -= dt
	if _left <= 0.0:
		_left = EVERY
		save()

func _driven(c: Dictionary) -> bool:
	return c.driver != null and is_instance_valid(c.driver) and c.driver.is_inside_tree()

static func _advance(c: Dictionary, by: float) -> void:
	var h: float = c.hour + by
	if h >= 24.0:
		c.day += 1
	c.hour = fposmod(h, 24.0)

## the driver moved the hour on by itself: a day is counted when it passes midnight
func follow(n: Node, h: float, flows: bool) -> void:
	var c := at(n)
	if float(c.hour) > 20.0 and h < 4.0:
		c.day += 1
	c.hour = fposmod(h, 24.0)
	c.run = flows
	if c == _main:
		_mirror()

func save() -> void:
	if _testing():
		return
	var f := ConfigFile.new()
	f.set_value("clock", "hour", _main.hour)
	f.set_value("clock", "run", _main.run)
	f.set_value("clock", "day", _main.day)
	f.save(PATH)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		save()

func _testing() -> bool:
	for a in OS.get_cmdline_args():
		if a.ends_with("grid.tscn"):
			return true
	for a in OS.get_cmdline_user_args():
		if a.ends_with("test") or a.begins_with("--") and a.contains("test"):
			return true
	return false
