extends RefCounted
## The castle's one rainy-day switch (preload it as RainyDay: no class name, so a fresh checkout needs no re-import). When it rains, people move indoors (residents.gd reads data/residents.json "rain"):
## the library fills, the dining hall gets its tea table, the Entrance Hall keeps only the one who minds the drips, the
## greenhouse takes the gardener in and the garden (and the observatory) go quiet; the garden also turns misty (wing_garden.gd).
##
## The flag lives in Engine meta "castle_rain" (true or false; absent until a room has been entered) so every room agrees
## and it survives going through a door. wing.gd sets it from the mood you choose (set_mood) and starts a room in the
## weather the castle already has. Any other weather system only has to call RainyDay.set_raining(bool).

const META := "castle_rain"

## Is this mood a rainy one? Garden moods are rain_drizzle, rain_steady, rain_storm (rain_off and rain_fog are dry);
## the other wings use drizzle, rain, storm. The hours (time_night ...) and "gold", "day" are dry.
static func is_rain(mood_id: String) -> bool:
	return mood_id in ["drizzle", "rain", "storm", "rain_drizzle", "rain_steady", "rain_storm"]

static func raining() -> bool:
	return bool(Engine.get_meta(META, false))

static func known() -> bool:
	return Engine.has_meta(META)

static func set_raining(on: bool) -> void:
	Engine.set_meta(META, on)

## The mood a room opens in: its own habit (`habit`) when the castle has no weather yet, else the castle's weather.
static func start_mood(moods: Array, habit: int) -> int:
	if not known() or moods.is_empty():
		return habit
	var want := raining()
	if is_rain(str(moods[habit].id)) == want:
		return habit
	var best := -1
	for i in moods.size():
		var id := str(moods[i].id)
		if is_rain(id) != want:
			continue
		# rain: the steady one; dry: golden hour, then day
		if want and id in ["rain", "rain_steady"]:
			return i
		if not want and id in ["gold", "time_golden", "day", "time_day"]:
			return i
		if best < 0:
			best = i
	return best if best >= 0 else habit
