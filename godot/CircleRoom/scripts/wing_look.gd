extends Node
## A few chosen pictures of a wing room, to look at a thing in each of its moods (a dev tool, as the sweep's pictures).
##   xvfb-run godot --path . res://scenes/wings/<room>.tscn -- --winglook --room=<room> --moods=0,3 --views="x,z,level,yaw_deg,pitch_deg;..." --out=<folder>
##   [--use=<ix index>: after the last mood's views, use that thing and shoot the views again, *_used.png]

func arg(name_: String) -> String:
	for a in Slot.args(self):
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return ""

func frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func _ready() -> void:
	var room = get_parent()
	var me = room.player
	var out := arg("--out=") if arg("--out=") != "" else "res://shots/look"
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(3.0).timeout
	var moods: PackedStringArray = arg("--moods=").split(",") if arg("--moods=") != "" else PackedStringArray(["0"])
	var views: PackedStringArray = arg("--views=").split(";")
	for m in moods:
		room.set_mood(int(m), true)
		await get_tree().create_timer(1.5).timeout
		var k := 0
		for v in views:
			var f := v.split_floats(",")
			me.level = int(f[2])
			me.pos = Vector2(f[0], f[1])
			me.floor_y = me.height(me.pos)
			me.yaw = deg_to_rad(f[3])
			me.pitch = deg_to_rad(f[4])
			me._place()
			await frames(6)
			get_viewport().get_texture().get_image().save_png("%s/%s_m%s_v%d.png" % [out, room.id, m, k])
			if Slot.has(self, "--archpair"):      # the same view with the arches as they were (fine_arch.gd)
				for p in room.get_meta("fine_arches", []):
					p[0].visible = false
					for n in p[1]:
						n.visible = true
				await frames(6)
				get_viewport().get_texture().get_image().save_png("%s/%s_m%s_v%d_plain.png" % [out, room.id, m, k])
				for p in room.get_meta("fine_arches", []):
					p[0].visible = true
					for n in p[1]:
						n.visible = false
			k += 1
		if arg("--use=") != "" and m == moods[moods.size() - 1]:      # then use a thing (its ix index) and shoot the same views again
			room.use(int(arg("--use=")))
			await get_tree().create_timer(3.0).timeout
			k = 0
			for v in views:
				var f := v.split_floats(",")
				me.level = int(f[2])
				me.pos = Vector2(f[0], f[1])
				me.floor_y = me.height(me.pos)
				me.yaw = deg_to_rad(f[3])
				me.pitch = deg_to_rad(f[4])
				me._place()
				await frames(6)
				get_viewport().get_texture().get_image().save_png("%s/%s_m%s_v%d_used.png" % [out, room.id, m, k])
				k += 1
	print("WINGLOOK DONE ", room.id)
	Slot.finish(self, 0)
