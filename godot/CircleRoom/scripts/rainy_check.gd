extends Node
## Rainy-day check: godot --headless --path . res://scenes/wings/<room>.tscn -- --rainytest
## Who is in this room follows the castle's weather (rainy_day.gd, data/residents.json "rain"): flipping the room's mood
## from dry to rain and back brings the right people in and sends the right people out, the weather flag follows the mood,
## nobody shares a spot with anybody in any room in either weather (the Entrance Hall must not crowd), and the Entrance Hall
## keeps at most one person on a rainy day while the library fills. Run once per wing; headless works (no figures are
## built there, so this reads the room's resident list).

const RainyDay := preload("res://scripts/rainy_day.gd")

@onready var room = get_parent()
var bad := 0

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

## the people this room should hold in the given weather, worked out from the data alone
func expected(all: Array, built: Array, here: String, on: bool) -> Array:
	var out := []
	for rec in all:
		var rn = rec.get("rain")
		var where: String = rec.room
		var fb: String = rec.fallback
		if on and rn is Dictionary and rn.has("room"):
			where = rn.room
			fb = ""
		if (where == here) if where in built else (fb == here):
			out.append(rec.id)
	out.sort()
	return out

func ids(res) -> Array:
	var out := []
	for r in res.records:
		out.append(r.id)
	out.sort()
	return out

func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	var here: String = room.id
	var res = room.get_node_or_null("Residents")
	if res == null:
		ok("residents loaded", false, "no Residents node")
		Slot.finish(self, bad)
		return
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/residents.json")).residents
	var dry := -1
	var wet := -1
	for i in room.data.moods.size():
		var m := str(room.data.moods[i].id)
		if RainyDay.is_rain(m):
			if wet < 0 or m in ["rain", "rain_steady"]:
				wet = i
		elif dry < 0 or m in ["gold", "rain_off", "day", "time_day"]:
			dry = i
	ok("%s has a dry and a rainy mood" % here, dry >= 0 and wet >= 0, "dry %d, rain %d" % [dry, wet])
	if dry < 0 or wet < 0:
		Slot.finish(self, bad)
		return
	for round in 2:       # twice, to show it goes back and forth
		load("res://scripts/weather.gd").set_kind(room, "clear")      # (a look that names only an hour leaves the rain be)
		room.set_mood(dry, true)
		ok("%s dry (round %d): flag follows the mood" % [here, round + 1], not RainyDay.raining())
		await get_tree().process_frame
		ok("%s dry: the right people" % here, ids(res) == expected(all, res.BUILT, here, false), str(ids(res)))
		room.set_mood(wet, true)
		ok("%s rain (round %d): flag follows the mood" % [here, round + 1], RainyDay.raining())
		await get_tree().process_frame
		ok("%s rain: the right people" % here, ids(res) == expected(all, res.BUILT, here, true), str(ids(res)))
		if here == "entrance-hall":
			ok("entrance hall does not crowd in the rain", ids(res).size() <= 1, str(ids(res)))
		if here == "library":
			ok("library is busy in the rain", ids(res).size() >= 8, "%d people" % ids(res).size())
		if here == "garden":
			ok("garden is empty in the rain", ids(res).is_empty(), str(ids(res)))
	# a rainy room hands a rainy castle to the next one
	room.set_mood(wet, true)
	ok("a room opens in the castle's weather", RainyDay.start_mood(room.data.moods, dry) == wet or not RainyDay.is_rain(str(room.data.moods[wet].id)), "")
	load("res://scripts/weather.gd").set_kind(room, "clear")
	room.set_mood(dry, true)
	ok("...and in a dry one", not RainyDay.is_rain(str(room.data.moods[RainyDay.start_mood(room.data.moods, wet)].id)), "")
	# nobody shares a spot, in any room, in either weather
	for on in [false, true]:
		var by_room := {}
		for rec in all:
			var rn = rec.get("rain")
			var where: String = rec.room if rec.room in res.BUILT else rec.fallback
			var spot = rec.spot
			if on and rn is Dictionary and rn.has("room"):
				where = rn.room
				spot = rn.spot
			if spot == null:
				continue
			if not by_room.has(where):
				by_room[where] = []
			by_room[where].append([rec.id, Vector2(spot[0], spot[2])])
		var worst := 99.0
		var pair := ""
		for w in by_room:
			var l: Array = by_room[w]
			for i in l.size():
				for j in range(i + 1, l.size()):
					var d: float = l[i][1].distance_to(l[j][1])
					if d < worst:
						worst = d
						pair = "%s/%s in %s" % [l[i][0], l[j][0], w]
		ok("nobody shares a spot (%s)" % ("rain" if on else "dry"), worst >= 1.0, "closest %.2f m: %s" % [worst, pair])
	Slot.finish(self, bad)
