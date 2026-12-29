extends RefCounted
## The castle's one sky: the hour, the weather and the season, shared by every room so that going through a door never
## changes the weather (design bible section 10, "the rain is a character"; prompt section 4: day and night, weather and
## seasons all run, and the player can pause or set the time).
##
## Before this each room kept its own: the circle room had its clock, the library always started in rain, the Entrance
## Hall in rain at night, the garden at golden hour, whatever it was like outside the door you had just come through.
## Now the first room you are in sets the sky, every other room starts from it and picks the look of its own that fits
## (mood_for), and choosing a look in a room (its number keys, T, R) sets the sky for all of them (chose).
##
## Kept per running copy of the game (on its viewport), so the four copies in the debug grid never share a sky. The
## hour runs on its own, an hour every 75 s as in the circle room, also while you are in a room with no clock of its own.
## The season follows the calendar unless you choose one in the settings (Settings "season"), or Y moves it on.
## preload it; no class name, so a fresh checkout needs no re-import to know it.

const HOUR_SECONDS := 75.0
const KINDS := ["clear", "drizzle", "rain", "storm", "fog", "snow"]
const SEASONS := ["spring", "summer", "autumn", "winter"]
## the hour each part of the day is set to when a room asks for it (the circle room's own T hours where it has them)
const AT := {"night": 22.0, "dawn": 6.5, "day": 12.0, "golden": 17.5}
## the rain each kind is, on the circle room's three steps (drizzle, steady, storm): snow and fog fall as its quietest
const CIRCLE_RAIN := {"clear": 0, "drizzle": 0, "rain": 1, "storm": 2, "fog": 0, "snow": 0}
const FROM_CIRCLE := ["drizzle", "rain", "storm"]
## snow lying about in winter: what is left of the last fall, how fast a fall builds it, how fast rain takes it away
const SETTLED := 0.45
const BUILD := 1.0 / 70.0
const WASH := 1.0 / 420.0

## a room's look, and what choosing it says of the sky: [the weather it is, the part of the day it is]; "" leaves it be
const MOODS := {
	"drizzle": ["drizzle", "night"], "rain": ["rain", "night"], "storm": ["storm", ""],
	"gold": ["clear", "golden"], "time_dawn": ["", "dawn"], "time_day": ["", "day"], "time_gold": ["", "golden"],
	"time_golden": ["", "golden"], "time_night": ["", "night"], "time_moon": ["clear", "night"],
	"rain_off": ["clear", ""], "rain_drizzle": ["drizzle", ""], "rain_steady": ["rain", ""], "rain_storm": ["storm", ""],
	"rain_fog": ["fog", ""], "rain_snow": ["snow", ""],
	"day": ["clear", "day"], "night": ["clear", "night"],
}

static func _s(n: Node) -> Dictionary:
	var vp := n.get_viewport()
	if vp == null:
		return {"hour": 22.0, "t0": 0, "run": true, "kind": "rain", "live": false, "snow": 0.0, "season": -1, "frame": -1}
	if not vp.has_meta("weather"):
		vp.set_meta("weather", {"hour": 22.0, "t0": Time.get_ticks_msec(), "run": true, "kind": "rain", "live": false,
			"snow": -1.0, "season": -1, "frame": -1})
	return vp.get_meta("weather")

## true once a room has set the sky in this game: until then a room starts the way it always has, and tells the rest
static func live(n: Node) -> bool:
	return _s(n).live

## the castle clock (scripts/castle_time.gd, autoload CastleTime) keeps the hour where it is there; until then, this does
static func _clock(n: Node) -> Node:
	return n.get_node_or_null("/root/CastleTime") if n.is_inside_tree() else null

static func hour(n: Node) -> float:
	var c := _clock(n)
	if c != null and c.has_method("at"):      # this copy's own clock (the debug grid runs four)
		return float(c.at(n).hour)
	if c != null and c.get("hour") != null:
		return float(c.get("hour"))
	var s := _s(n)
	if not s.run:
		return s.hour
	return fposmod(s.hour + (Time.get_ticks_msec() - s.t0) / 1000.0 / HOUR_SECONDS, 24.0)

static func running(n: Node) -> bool:
	var c := _clock(n)
	if c != null and c.has_method("at"):
		return bool(c.at(n).run)
	if c != null and c.get("run") != null:
		return bool(c.get("run"))
	return _s(n).run

static func set_hour(n: Node, h: float) -> void:
	var c := _clock(n)
	if c != null and c.has_method("set_hour"):
		c.set_hour(n, fposmod(h, 24.0))      # CastleTime.set_hour(node, hour): this copy's own clock
	elif c != null and c.get("hour") != null:
		c.set("hour", fposmod(h, 24.0))
	var s := _s(n)
	s.hour = fposmod(h, 24.0)
	s.t0 = Time.get_ticks_msec()
	s.live = true

static func set_run(n: Node, on: bool) -> void:
	var c := _clock(n)
	if c != null and c.has_method("at"):
		c.at(n).run = on
	elif c != null and c.get("run") != null:
		c.set("run", on)
	var h := hour(n)
	var s := _s(n)
	s.run = on
	set_hour(n, h)

static func kind(n: Node) -> String:
	var s := _s(n)
	if s.kind == "snow" and season(n) != "winter":      # the season has turned under it
		s.kind = "rain"
	return s.kind

static func set_kind(n: Node, k: String) -> void:
	if not k in KINDS:
		return
	if k == "snow" and season(n) != "winter":
		k = "drizzle"
	var s := _s(n)
	s.kind = k
	s.live = true

## night, dawn, day or golden (the circle room's own bands: its golden hour runs into the evening, its night is long)
static func period_of(h: float) -> String:
	if h >= 20.5 or h < 5.0:
		return "night"
	if h < 8.5:
		return "dawn"
	if h < 16.0:
		return "day"
	return "golden"

static func period(n: Node) -> String:
	return period_of(hour(n))

# --- the season

static func calendar_season(month: int) -> String:
	return SEASONS[int(posmod(month - 3, 12) / 3)]       # March to May spring, and so on: Wren's Point is in the north

static func season(n: Node) -> String:
	var s := _s(n)
	if s.season >= 0:
		return SEASONS[s.season]
	for a in Slot.args(n):
		if a.begins_with("--season="):
			var w := a.trim_prefix("--season=")
			if w in SEASONS:
				return w
	var chosen := 0
	var settings = n.get_node_or_null("/root/Settings")
	if settings != null:
		chosen = int(settings.values.get("season", 0))
	if chosen > 0:
		return SEASONS[clampi(chosen - 1, 0, 3)]
	if Slot.testing(n):
		return "autumn"      # a check sees the same castle whatever the month
	return calendar_season(Time.get_date_dict_from_system().month)

## Y: the next season, for this game (the settings keep a chosen one for good)
static func next_season(n: Node) -> String:
	var i := (SEASONS.find(season(n)) + 1) % 4
	_s(n).season = i
	_s(n).snow = SETTLED if i == 3 else 0.0
	kind(n)
	return SEASONS[i]

## "" goes back to the settings' choice (or the calendar)
static func set_season(n: Node, w: String) -> void:
	if w == "":
		_s(n).season = -1
		_s(n).snow = -1.0
		kind(n)
	elif w in SEASONS:
		_s(n).season = SEASONS.find(w)
		_s(n).snow = SETTLED if w == "winter" else 0.0
		kind(n)

# --- snow lying about

## how much snow lies on the ground and the branches, 0 to 1: none out of winter, some from the last fall all winter
static func snow(n: Node) -> float:
	var s := _s(n)
	if season(n) != "winter":
		return 0.0
	if s.snow < 0.0:
		s.snow = 1.0 if s.kind == "snow" else SETTLED
	return s.snow

## once a frame from any room: snow builds while it falls and rain slowly takes it back to what is left from before
static func tick(n: Node, dt: float) -> void:
	var s := _s(n)
	var f := Engine.get_process_frames()
	if s.frame == f:
		return
	s.frame = f
	if season(n) != "winter":
		return
	var now := snow(n)
	var k := kind(n)
	if k == "snow":
		s.snow = minf(1.0, now + dt * BUILD)
	elif k in ["rain", "storm"] and now > SETTLED * 0.6:
		s.snow = maxf(SETTLED * 0.6, now - dt * WASH * (2.0 if k == "storm" else 1.0))

# --- rooms

## which of a room's looks (ids, as its data lists them) fits the sky now; "" when none says anything of the weather
static func mood_for(n: Node, room_id: String, ids: Array) -> String:
	var k := kind(n)
	var p := period(n)
	var night := p == "night"
	var wet := "storm" if k == "storm" else ("rain" if k == "rain" else "drizzle")
	match room_id:
		"entrance-hall", "dining-hall":
			if k == "storm" or night:
				return wet
			return {"dawn": "time_dawn", "day": "time_day", "golden": "time_gold"}[p]
		"library":
			if k == "storm" or night:
				return wet
			return "gold"
		"greenhouse":
			return k if k in ["rain", "storm"] else "day"
		"observatory":
			if not night:
				return "day"
			return "night" if k in ["clear", "snow"] else "drizzle"
		"garden":
			return garden_weather(k)
	return ""

## the garden chooses its hour and its weather apart
static func garden_hour(n: Node) -> String:
	var p := period(n)
	if p == "night":
		return "time_moon" if kind(n) == "clear" else "time_night"
	return {"dawn": "time_dawn", "day": "time_day", "golden": "time_golden"}[p]

static func garden_weather(k: String) -> String:
	return {"clear": "rain_off", "drizzle": "rain_drizzle", "rain": "rain_steady", "storm": "rain_storm", "fog": "rain_fog",
		"snow": "rain_snow"}.get(k, "rain_drizzle")

## a look was chosen in a room: the sky becomes it everywhere
static func chose(n: Node, mood_id: String) -> void:
	if not MOODS.has(mood_id):      # brewing, cooling: nothing of the sky
		return
	var m: Array = MOODS[mood_id]
	if m[0] != "":
		set_kind(n, m[0])
	elif m[1] in ["golden", "dawn", "day"] and kind(n) == "storm":      # sun through a storm: it has eased off
		set_kind(n, "drizzle")
	if m[1] != "" and period(n) != m[1]:
		set_hour(n, AT[m[1]])
	_s(n).live = true

static func describe(n: Node) -> String:
	return "%s, %s, %s (%.1f h), snow %.2f" % [season(n), kind(n), period(n), hour(n), snow(n)]
