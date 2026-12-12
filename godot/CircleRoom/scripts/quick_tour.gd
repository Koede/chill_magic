extends Node
## Dev tool: four shots round the arrival spot of a wing room (--quicktour --out=<folder>).
func _ready() -> void:
	var room = get_parent()
	var me = room.player
	var out := "res://shots/tour"
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var at := ""
	for a in Slot.args(self):
		if a.begins_with("--at="):
			at = a.trim_prefix("--at=")      # x,z,yaw_deg,pitch_deg;... : the player stood there, looking that way
	for a in Slot.args(self):
		if a.begins_with("--mood="):      # the room's own look by id (night, drizzle...), as its mood switch picks it
			var want := a.trim_prefix("--mood=")
			for i in room.data.moods.size():
				if str(room.data.moods[i].id) == want:
					room.set_mood(i, true)
	await get_tree().create_timer(4.0).timeout
	if at != "":
		var n := 0
		for spot in at.split(";"):
			var v := spot.split_floats(",")
			me.pos = Vector2(v[0], v[1])
			me.yaw = deg_to_rad(v[2])
			me.pitch = deg_to_rad(v[3])
			me._place()
			for i in 10:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_at%d.png" % [out, room.id, n])
			n += 1
		print("TOUR DONE ", room.id)
		Slot.finish(self, 0)
		return
	var y0: float = me.yaw
	for k in 4:
		me.yaw = y0 + k * PI / 2
		me.pitch = deg_to_rad(-8)
		me._place()
		for i in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, room.id, k])
	print("TOUR DONE ", room.id)
	Slot.finish(self, 0)
