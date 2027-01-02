extends Node
## -- --weathertest, from the library (tools/run_godot_checks.sh weather): the castle's one sky (scripts/weather.gd) and
## what the rooms make of it (scripts/weather_room.gd). Every room asked to pick its look from the same sky, the library
## following a change while you stand in it and setting the sky when you choose a look, the sky panel, the seasons and
## the snow that lies in winter, then the Entrance Hall's leak in a storm.

const Weather := preload("res://scripts/weather.gd")
var failures := 0
var room: Node3D

func ok(what: String, good: bool, got: Variant = null) -> void:
	print(("PASS " if good else "FAIL ") + what + ("" if good or got == null else "  " + str(got)))
	if not good:
		failures += 1
	Slot.result(self, what, good)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	room = get_parent().get_parent()
	await wait(1.0)
	if room.id == "entrance-hall":
		await hall()
		return
	if room.data.kit == "court":
		await court()
		return
	if room.id in ["elenwes-room", "kitchen"]:
		await by_the_clock()
		return
	var me: Node = room.weather
	ok("the library has the castle's sky in it", me != null and me.follow)
	ok("the library's sky panel is drawn over the vault", me.panel != null and room.find_child("SkyPanel", true, false) != null)
	# what each room makes of one sky
	Weather.set_season(room, "autumn")
	Weather.set_run(room, false)
	var cases := [["storm", 14.0, "entrance-hall", "storm"], ["rain", 22.0, "entrance-hall", "rain"], ["clear", 7.0, "dining-hall", "time_dawn"],
		["drizzle", 12.0, "library", "gold"], ["fog", 23.0, "library", "drizzle"], ["clear", 23.0, "observatory", "night"],
		["rain", 23.0, "observatory", "drizzle"], ["clear", 12.0, "greenhouse", "day"], ["storm", 12.0, "greenhouse", "storm"],
		["fog", 12.0, "garden", "rain_fog"]]
	for c in cases:
		Weather.set_kind(room, c[0])
		Weather.set_hour(room, c[1])
		ok("%s at %d h is %s in the %s" % [c[0], int(c[1]), c[3], c[2]], Weather.mood_for(room, c[2], []) == c[3], Weather.mood_for(room, c[2], []))
	# the room follows the sky while you are in it
	Weather.set_kind(room, "storm")
	Weather.set_hour(room, 22.0)
	await wait(1.2)
	ok("a storm outside is a storm in the library", room.data.moods[room.mood].id == "storm", room.data.moods[room.mood].id)
	Weather.set_kind(room, "drizzle")
	Weather.set_hour(room, 17.5)
	await wait(1.2)
	ok("golden hour outside is golden hour in the library", room.data.moods[room.mood].id == "gold", room.data.moods[room.mood].id)
	ok("following the sky does not change it", Weather.kind(room) == "drizzle" and Weather.period(room) == "golden", Weather.describe(room))
	# a look chosen in the room is the sky
	for i in room.data.moods.size():
		if room.data.moods[i].id == "rain":
			room.set_mood(i)
	ok("choosing rain in the library makes it rain at night everywhere", Weather.kind(room) == "rain" and Weather.period(room) == "night", Weather.describe(room))
	ok("and the Entrance Hall would show it", Weather.mood_for(room, "entrance-hall", []) == "rain")
	await wait(1.5)
	ok("the panel is dark and clouded on a rainy night", me.sp.get("night", 0.0) > 0.8 and me.sp.get("cloud", 0.0) > 0.6, me.sp)
	Weather.set_kind(room, "clear")
	Weather.set_hour(room, 12.0)
	await wait(3.0)
	ok("and light and clearing at midday", me.sp.get("day", 0.0) > 0.7 and me.sp.get("cloud", 1.0) < 0.6, me.sp)
	# seasons and snow
	Weather.set_season(room, "summer")
	Weather.set_kind(room, "snow")
	ok("no snow out of winter", Weather.kind(room) != "snow" and Weather.snow(room) == 0.0, Weather.describe(room))
	Weather.set_season(room, "winter")
	ok("in winter snow lies from the last fall", absf(Weather.snow(room) - Weather.SETTLED) < 0.01, Weather.snow(room))
	Weather.set_kind(room, "snow")
	await wait(2.0)
	ok("and builds while it snows", Weather.snow(room) > Weather.SETTLED, Weather.snow(room))
	ok("snow in the library is its quietest look", room.data.moods[room.mood].id in ["gold", "drizzle"], room.data.moods[room.mood].id)
	Weather.set_season(room, "spring")
	ok("spring takes the snow away, and it rains instead", Weather.snow(room) == 0.0 and Weather.kind(room) == "rain", Weather.describe(room))
	ok("the calendar's seasons", Weather.calendar_season(12) == "winter" and Weather.calendar_season(4) == "spring" and Weather.calendar_season(8) == "summer" and Weather.calendar_season(10) == "autumn")
	Slot.finish(self, failures)

## the Entrance Hall, started in a storm at night (-- --weathertest --weather=storm,22)
func hall() -> void:
	ok("the storm outside is the storm in the hall", room.data.moods[room.mood].id == "storm", room.data.moods[room.mood].id)
	var w: Node = room.weather
	await wait(6.0)
	ok("the rain drips into the pail", w.drips > 0, w.drips)
	ok("the flagstones by the doors are wet", w.wet > 0.5, w.wet)
	ok("the wind is heard under the great doors", w.wind.playing)
	w.gust = 0.0
	w.next_gust = 99.0
	await wait(0.2)
	var before := {}
	for l in room.lights.values():
		if l is OmniLight3D and l.visible and l.omni_range < 9.0 and l.light_energy > 0.02:
			before[l] = l.light_energy
	w.next_gust = 0.0
	await wait(0.3)
	ok("a gust rattles the doors and leans the candle flames", w.gusts > 0 and not w.dipped.is_empty(), [w.gusts, w.dipped.size()])
	w.next_gust = 99.0
	await wait(2.2)
	var sunk := []
	for l in before:
		if l.light_energy < before[l] * 0.4:
			sunk.append([l.name, before[l], l.light_energy])
	ok("and the lamps come back when it has passed", not before.is_empty() and sunk.is_empty(), [before.size(), sunk])
	Weather.set_kind(room, "drizzle")
	Weather.set_hour(room, 23.0)
	await wait(1.5)
	ok("in drizzle the hall follows and the drip stops", room.data.moods[room.mood].id == "drizzle" and w.DRIP_EVERY.get("drizzle", 0.0) == 0.0)
	Slot.finish(self, failures)

# a courtyard: it opens at the castle's hour, and going in does not turn the castle's clock (it used to go to golden hour)
func court() -> void:
	var sky = room.court_sky
	if sky == null:      # Corvain: its hour only
		ok("Corvain opens at the castle's hour", room.data.moods[room.mood].id in ["time_night", "time_moon"] and Weather.period(room) == "night", [room.data.moods[room.mood].id, Weather.describe(room)])
		Slot.finish(self, failures)
		return
	ok("the court opens at the castle's hour, in its weather", sky.hour in ["time_night", "time_moon"] and sky.weather == "rain_steady", [sky.hour, sky.weather])
	ok("and the castle's clock was left alone", Weather.period(room) == "night" and Weather.kind(room) == "rain", Weather.describe(room))
	ok("rain falls in it", sky.rain.emitting)
	var night: float = room.env.ambient_light_color.get_luminance()
	Weather.set_kind(room, "clear")
	Weather.set_hour(room, 12.0)
	await wait(1.2)
	ok("at noon under a clear sky it is day there", sky.hour == "time_day" and sky.weather == "rain_off" and not sky.rain.emitting, [sky.hour, sky.weather])
	ok("and lighter than the night", room.env.ambient_light_color.get_luminance() > night, [room.env.ambient_light_color.get_luminance(), night])
	for i in room.data.moods.size():
		if room.data.moods[i].id == "time_golden":
			room.set_mood(i)
	ok("golden hour chosen in the court is golden hour everywhere", Weather.period(room) == "golden", Weather.describe(room))
	Slot.finish(self, failures)

# Elenwë's room and the kitchen have a morning and a night, and open in the one it is
func by_the_clock() -> void:
	var looks := ["morning", "lamplight"] if room.id == "elenwes-room" else ["morning_bake", "night_embers"]
	ok("at ten at night it is lamplight there", room.data.moods[room.mood].id == looks[1], room.data.moods[room.mood].id)
	Weather.set_hour(room, 9.0)
	await wait(1.2)
	ok("and morning in the morning", room.data.moods[room.mood].id == looks[0], room.data.moods[room.mood].id)
	ok("the castle's clock was left alone", Weather.period(room) == "day", Weather.describe(room))
	Slot.finish(self, failures)
