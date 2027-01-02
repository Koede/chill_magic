extends Node
## Fixed-view pictures of one wing for the visual-check runner (scripts/godot/visual_check.py), a dev tool:
##   godot --path . res://scenes/wings/<room>.tscn -- --visualshots --spec="day:0;day:180;night:0;rain:0" --out=<folder>
## Each entry is <mood kind>:<turn in degrees from the way you arrive>, or <mood kind>@x,z,yaw_degrees to stand at (x,z)
## and face yaw (0 looks toward -z, 90 toward -x, 180 toward +z). Kinds: day, night, rain, storm (the wing's own
## mood that fits; a wing without one keeps the mood it opened in and says so). The mood is snapped, not ramped: a
## wing's extra may define snap() to jump its slow fades (Corvain's night and rain). Prints one VISUALSHOT line per
## picture (file, mood id asked, mood id used) and a final VISUALSHOTS done n.
const KINDS := {
	"day": ["time_day", "day", "time_golden", "gold"],
	"night": ["time_night", "time_moon", "night", "moon"],
	"rain": ["rain_steady", "rain", "rain_drizzle", "drizzle"],
	"storm": ["rain_storm", "storm", "rain_steady", "rain"],
}
var room

func _ready() -> void:
	room = get_parent()
	var out := "res://shots/visual"
	var spec := "day:0;day:90;day:180;day:270"
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--spec="):
			spec = a.trim_prefix("--spec=")
		elif a.begins_with("--weather="):      # the castle's weather for these pictures (weather.gd KINDS)
			preload("res://scripts/weather.gd").set_kind(room, a.trim_prefix("--weather="))
	DirAccess.make_dir_recursive_absolute(out)
	for i in 20:
		await get_tree().process_frame
	for c in room.get_children():
		if c is CanvasLayer:
			c.visible = false
	var me = room.get("player")
	var base_yaw: float = me.yaw
	var base_pitch: float = me.pitch
	var n := 0
	for item in spec.split(";", false):
		var at := item.split("@")
		var kv := at[0].split(":")
		var kind := kv[0]
		var turn := deg_to_rad(float(kv[1])) if kv.size() > 1 else 0.0
		var used := _mood(kind)
		me.yaw = base_yaw + turn
		me.pitch = base_pitch
		if at.size() > 1:
			var f := at[1].split(",")
			me.pos = Vector2(float(f[0]), float(f[1]))
			me.yaw = deg_to_rad(float(f[2]))
			me.pitch = 0.0
			if me.has_method("_step_clear"):
				me._step_clear()
			if me.has_method("_stand_height"):
				me._stand_height()
		if me.has_method("_place"):
			me._place()
		for i in 24:      # long enough for rain to be falling all the way down
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var file := "%s/%s_%d.jpg" % [out, str(room.get("id")), n]
		img.save_jpg(file, 0.9)
		print("VISUALSHOT ", file, " kind=", kind, " mood=", used, " turn=", int(rad_to_deg(turn)))
		n += 1
	print("VISUALSHOTS done ", n)
	get_tree().quit()

func _mood(kind: String) -> String:
	var moods: Array = room.data.moods
	if moods.is_empty():
		return "none"
	var pick := -1
	for want in KINDS.get(kind, []):
		for k in moods.size():
			if str(moods[k].id) == want:
				pick = k
				break
		if pick >= 0:
			break
	if pick < 0:
		return "kept:" + str(moods[room.mood].id)
	room.set_mood(pick, true)
	if room.extra != null and room.extra.has_method("snap"):
		room.extra.snap()
	return str(moods[pick].id)
