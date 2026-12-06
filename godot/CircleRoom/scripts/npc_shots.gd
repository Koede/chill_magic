extends Node
## Pictures of the residents in a room: godot --path . res://scenes/wings/<room>.tscn -- --shotlist="x,y,z,tx,ty,tz;..." [--out=<folder>] [--weather=dry|rain]
## Each picture is from (x,y,z) towards (tx,ty,tz); with no list it looks at every resident here from 2.6 m away, at the eye height of the room.
const RainyDay := preload("res://scripts/rainy_day.gd")
@onready var room = get_parent()

func _ready() -> void:
	var out := "res://shots/npc"
	var list := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--shotlist="):
			list = a.trim_prefix("--shotlist=")
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(2.0).timeout
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weather="):      # the room's weather: the people who keep to other rooms in the rain come or go
			var want := a.trim_prefix("--weather=") == "rain"
			for k in room.data.moods.size():
				var id := str(room.data.moods[k].id)
				if RainyDay.is_rain(id) == want and (id in ["rain", "rain_steady", "gold", "time_golden", "day", "time_day"] or want == RainyDay.is_rain(str(room.data.moods[room.mood].id))):
					room.set_mood(k, true)
					break
			await get_tree().create_timer(1.5).timeout
	var shots := []
	if list != "":
		for p in list.split(";", false):
			var f := p.split(",")
			shots.append([Vector3(float(f[0]), float(f[1]), float(f[2])), Vector3(float(f[3]), float(f[4]), float(f[5]))])
	else:
		var res = room.get_node_or_null("Residents")
		if res != null:
			for id in res.people:
				var fig: Node3D = res.people[id]
				for idle in fig.get_children():
					if idle.get("wander") != null:
						idle.wander = 0.0              # stand still for the picture (a stroller would be caught walking off)
						idle.queue.clear()
						idle.walking = false
				var aim := fig.global_position + Vector3(0, 1.2, 0)
				var fwd := -fig.global_transform.basis.z
				var eye := fig.global_position + fwd * 2.6 + Vector3(0, 1.45, 0)
				# facing a wall or a window: walk the camera round her until nothing solid is between
				for k in 8:
					var dir := fwd.rotated(Vector3.UP, deg_to_rad(40.0 * ((k + 1) / 2) * (1 if k % 2 == 0 else -1)))
					var at := fig.global_position + dir * 2.6 + Vector3(0, 1.45, 0)
					var q := PhysicsRayQueryParameters3D.create(aim, at)
					if room.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
						eye = at
						break
				shots.append([eye, aim, id])
	var i := 0
	for s in shots:
		var c := Camera3D.new()
		c.fov = 60
		c.near = 0.04
		room.add_child(c)
		c.global_position = s[0]
		c.look_at(s[1], Vector3.UP)
		c.make_current()
		if room.get("ui") != null:
			room.ui.visible = false
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var name_: String = str(s[2]) if s.size() > 2 else str(i)
		img.save_jpg("%s/%s_%s.jpg" % [out, room.get("id") if room.get("id") != null else "room", name_], 0.88)
		c.queue_free()
		i += 1
	print("NPCSHOTS done ", i)
	get_tree().quit()
