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
	await get_tree().create_timer(4.0).timeout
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
