extends SceneTree
## Pictures of the labyrinth rooms (godot --path . -s scripts/maze_shots.gd -- --room=<id> --out=<folder> --looks="x,z,yaw,pitch;..." [--hour=<mood>]).
## Needs a window (Xvfb) so there is something to draw: it will not run --headless. Each look is where to stand, which way to face
## (radians, 0 looks to -z) and how far up or down.

func _initialize() -> void:
	var room := "fountain-court"
	var out := "/tmp/maze_shots"
	var looks := "0,0,0,0"
	var mood := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--room="):
			room = a.trim_prefix("--room=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--looks="):
			looks = a.trim_prefix("--looks=")
		elif a.begins_with("--mood="):
			mood = a.trim_prefix("--mood=")
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/wings/%s.tscn" % room)
	_run.call_deferred(room, out, looks, mood)

func _run(room: String, out: String, looks: String, mood: String) -> void:
	for i in 90:
		await process_frame
	var r = current_scene
	while r == null or not r.is_node_ready() or r.get("player") == null:
		await process_frame
		r = current_scene
	await create_timer(3.0).timeout
	if mood != "" and r.weather != null:
		r.weather.chose(mood)
		await create_timer(2.0).timeout
	var n := 0
	for l in looks.split(";", false):
		var p := l.split(",")
		var me = r.player
		me.pos = Vector2(float(p[0]), float(p[1]))
		me.yaw = float(p[2])
		me.pitch = float(p[3])
		me._stand_height()
		me._place()
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, room, n])
		n += 1
	print("shots done ", n)
	quit()
