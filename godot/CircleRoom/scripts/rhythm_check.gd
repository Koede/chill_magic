extends "res://scripts/check_base.gd"
## --rhythmtest, from a wing: walks the castle clock through a day in this room (rhythm.gd) and checks that the candles
## light at dusk, go out late leaving the night light, the big fire sinks to embers, the people go to bed after midnight
## and come back in the morning, and that a candle you light at night stays lit. With --shots, pictures of each hour go
## to shots/rhythm_<room>_<hour>.png.
##   godot --path . -- --room=entrance-hall --rhythmtest [--shots]

var room: Node
var rhythm: Node

func _ready() -> void:
	room = get_parent()
	await frames(10)
	rhythm = room.get_node_or_null("Rhythm")
	ok("the room keeps the castle's hours", rhythm != null and rhythm.candles.size() > 0, [room.id, rhythm.candles.size() if rhythm else 0])
	if rhythm == null or rhythm.candles.is_empty():
		done("RHYTHM")
		return
	var c: Dictionary = CastleTime.at(self)
	c.run = false
	var plan: Dictionary = rhythm.plan
	var n: int = rhythm.candles.size()
	var keep: int = mini(int(plan.keep), n)

	await _at(13.0)
	ok("by day the candles are out", rhythm.burning(0.05) == int(float(plan.day) > 0.05) * n, rhythm.burning(0.05))
	var folk := _people()
	await _at(float(plan.lit) + float(plan.span) * 0.5)
	var half: int = rhythm.burning()
	ok("at dusk they light one by one, nearest the door first", half > 0 and half < n and rhythm.candles[0].f > 0.5 and rhythm.candles[n - 1].f < 0.5, [half, n])
	await _at(float(plan.lit) + float(plan.span) + 0.2)
	ok("in the evening every one burns", rhythm.burning() == n, rhythm.burning())
	ok("the people are up in the evening", _people() == folk, [_people(), folk])
	await _at(float(plan.out) + float(plan.span) + 0.1)
	ok("late at night only the night light is left", rhythm.burning(0.05) == keep and rhythm.burning(0.9) == 0, [rhythm.burning(0.05), keep])
	for h in rhythm.hearths:
		ok("the big fire is down to embers", absf(float(h.f) - float(plan.embers)) < 0.05, h.f)
	await _at(float(plan.quiet) + 0.5)
	var awake := folk.filter(func(id): return id in plan.awake)
	ok("after midnight the people have gone to bed", _people() == awake, [_people(), awake])
	# you light one yourself in the dark: it stays yours
	# (one of the room's own lights, which you light through the room: the castle's wall lanterns are not yours to light)
	var dark: Array = rhythm.candles.filter(func(e): return float(e.target) < 0.5 and room.lights.values().has(e.l))
	if dark.is_empty():
		skip("a candle you light at night stays lit", "every candle here still burns at this hour")
	else:
		var mine: Dictionary = dark[0]
		var l: Light3D = mine.l
		room.set_light(room.lights.find_key(l), {"intensity": 2.0})
		await frames(30)
		ok("a candle you light at night stays lit", l.light_energy > 0.1 and mine.own, [l.light_energy, mine.own])
	await _at(float(plan.morning) + 1.5)
	ok("in the morning the people are back", _people() == folk, [_people(), folk])
	ok("the night light is put out at dawn", rhythm.burning(0.05) == int(float(plan.day) > 0.05) * n, rhythm.burning(0.05))
	c.run = true
	done("RHYTHM")

func _people() -> Array:
	var folk = room.get_node_or_null("Residents")
	if folk == null:
		return []
	var ids: Array = folk.people.keys().map(func(k): return str(k))
	ids.sort()
	return ids

func _at(h: float) -> void:
	CastleTime.set_hour(self, h, false)
	_look(fposmod(h, 24.0))
	await wait(1.6)
	if Slot.has(self, "--shots"):
		await frames(4)
		DirAccess.make_dir_recursive_absolute("res://shots")
		get_viewport().get_texture().get_image().save_png("res://shots/rhythm_%s_%05.2f.png" % [room.id, fposmod(h, 24.0)])

# the room's own look for the hour, so the pictures read right (the rooms' hour looks are picked by the weather's code)
var _night_mood := -1
func _look(h: float) -> void:
	if _night_mood < 0:
		_night_mood = room.mood
	var want := ""
	if h >= 5.0 and h < 8.5:
		want = "time_dawn"
	elif h >= 8.5 and h < 16.5:
		want = "time_day"
	elif h >= 16.5 and h < 19.5:
		want = "time_gold"
	var i: int = -1
	for k in room.data.moods.size():
		if room.data.moods[k].id == want or (want == "time_gold" and room.data.moods[k].id == "gold"):
			i = k
	room.set_mood(i if i >= 0 else _night_mood, true)
