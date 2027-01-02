extends Node
## How fast and how fine each picture quality is, on a real graphics card, in whatever room is open:
##   godot --path . res://scenes/wings/common-room.tscn --resolution 2560x1440 -- --looktest --out=C:/somewhere [--hour=15] [--levels=2,3]
## For each level: a few seconds to settle, then half a turn on the spot while frames are timed; one picture a level; a
## table in the log and in <out>/look_<room>.txt. Started by render_look.gd. Saves nothing of yours.

const SETTLE := 4.0
const TIMED := 5.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()

func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.get_slice("=", 1)
	return d

func _run() -> void:
	var tree := get_tree()
	var vp := get_viewport()
	var look = Settings.look_after
	var out := _arg("out", "user://look")
	DirAccess.make_dir_recursive_absolute(out)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	await tree.create_timer(6.0).timeout      # the room opens
	var room: String = tree.current_scene.scene_file_path.get_file().get_basename()
	var lines := ["%s, %s, %dx%d, rays %s" % [room, RenderingServer.get_video_adapter_name(), vp.size.x, vp.size.y, look.traces()]]
	for q in Array(_arg("levels", "0,1,2,3").split(",")).map(func(s): return int(s)):
		Settings.values.quality = q
		Settings.apply_quality(tree.current_scene)
		var from := Time.get_ticks_msec()
		var worst := 0.0
		while look.reader != null and (not look.reader.ready_to_trace or look._on < 1.0) and Time.get_ticks_msec() - from < 90000:
			worst = maxf(worst, await _frame())
		var opened := (Time.get_ticks_msec() - from) / 1000.0
		await tree.create_timer(SETTLE).timeout
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s_%d.png" % [out, room, q])
		var me = tree.current_scene.get("player")
		if not me is Object:
			me = tree.current_scene
		var yaw = me.get("yaw")
		var all := []
		var gpu := 0.0
		var cpu := 0.0
		var t := 0.0
		while t < TIMED:
			var ms: float = await _frame()
			t += ms / 1000.0
			all.append(ms)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
			if yaw is float:
				me.yaw = yaw + PI * t / TIMED
		if yaw is float:
			me.yaw = yaw
		all.sort()
		lines.append("%-7s %6.1f fps   middle %5.2f ms   1 in 100 %6.2f ms   card %5.2f ms   drawing on the processor %5.2f ms   video memory %5d MB   %d draws%s" % [Settings.QUALITY[q], all.size() / t, all[all.size() / 2], all[mini(all.size() - 1, int(all.size() * 0.99))], gpu / all.size(), cpu / all.size(),
			int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"" if look.reader == null else "   rays ready after %.1f s, longest frame then %.0f ms, %d bounces at 1/%d" % [opened, worst, look.effect.bounces, look.effect.half]])
	for l in lines:
		print("LOOK ", l)
	var f := FileAccess.open("%s/look_%s.txt" % [out, room], FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	tree.quit()

func _frame() -> float:
	var a := Time.get_ticks_usec()
	await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0
