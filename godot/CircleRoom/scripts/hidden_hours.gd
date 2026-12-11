extends Node
## What the hidden rooms do to the rest of the castle, hour by hour (milestone 4). discover.gd adds one of these to
## every room. When the castle's hour changes:
##   - where bells can be heard, they play the tune you locked to this watch in the Tune Barrel (wing_tune_barrel.gd)
##   - if the patchwork sheet is flying from the Weather Bellows, the sky changes its mind every three hours

const Disc := preload("res://scripts/discover.gd")
const Weather := preload("res://scripts/weather.gd")
const BELL_ROOMS := ["bell-gallery", "ringers-nook", "gull-turret", "east-hall", "hall-of-hours", "tune-barrel", "entrance-hall", "cloister-walk"]
const SEMI := [9.0, 7.0, 4.0, 2.0, 0.0]

var room: Node
var last := -1

func _process(_dt: float) -> void:
	if room == null or not room.is_inside_tree():
		return
	var h := int(Weather.hour(room))
	if last < 0:
		last = h
		return
	if h == last:
		return
	last = h
	var hid = Disc.memory.get("hidden")
	if not hid is Dictionary:
		return
	var sky = hid.get("weather-bellows")
	if sky is Dictionary and sky.get("auto", false) and h % 3 == 0:
		Weather.set_kind(room, ["clear", "clear", "drizzle", "rain", "fog", "snow", "storm"][randi() % 7])
	var barrel = hid.get("tune-barrel")
	if barrel is Dictionary and barrel.get("tunes") is Dictionary and str(room.get("id")) in BELL_ROOMS:
		var watch := "dawn" if h >= 6 and h < 11 else ("day" if h >= 11 and h < 20 else "night")
		var tune = barrel.tunes.get(watch)
		if tune is Array:
			_play(tune, -14.0 if str(room.get("id")) in ["entrance-hall", "cloister-walk", "east-hall"] else -8.0)

func _play(tune: Array, db: float) -> void:
	var muffled := -12.0 if Weather.kind(room) == "snow" else 0.0
	for k in tune.size():
		var row := int(tune[k])
		if row < 0 or row > 4:
			continue
		get_tree().create_timer(k * 0.55).timeout.connect(func(): if is_instance_valid(room): room.sfx("chime", 0, db, pow(2.0, (SEMI[row] - 5.0 + muffled) / 12.0)))
	if Weather.kind(room) == "storm":      # the wind adds one stray bell
		get_tree().create_timer(3.1).timeout.connect(func(): if is_instance_valid(room): room.sfx("chime", 0, db - 4.0, pow(2.0, -8.0 / 12.0)))
