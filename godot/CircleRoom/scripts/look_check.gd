extends Node
## How fast and how fine each picture quality is, on a real graphics card, in whatever room is open:
##   godot --path . res://scenes/wings/common-room.tscn --resolution 2560x1440 -- --looktest --out=C:/somewhere [--hour=15] [--levels=2,3] [--upscale=1] [--costs]
## With Godot's own --gpu-profile before --path it also says what the card spent the time on. For each level: a few seconds to settle, then twice round on the spot while frames are timed; one picture a level; a
## table in the log and in <out>/look_<room>.txt. Started by render_look.gd. Saves nothing of yours.

const SETTLE := 4.0
const TIMED := 5.0
const MADE := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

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
	Settings.values.upscale = int(_arg("upscale", "0"))      # (Settings.UPSCALE: 0 by itself, 1 full size)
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
		var cold: Dictionary = await _turn(vp)      # once round for the first time: what has to be made ready as it comes into view
		var warm: Dictionary = await _turn(vp)      # and again, as it is from then on
		var all: Array = warm.ms
		lines.append("%-7s %6.1f fps   middle %5.2f ms   1 in 100 %6.2f ms   card %5.2f ms   drawing on the processor %5.2f ms   scripts %5.2f ms   video memory %5d MB   %d draws   drawn at %s%s" % [Settings.QUALITY[q], all.size() / warm.t, all[all.size() / 2], all[mini(all.size() - 1, int(all.size() * 0.99))], warm.gpu, warm.cpu,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), Vector2i(Vector2(vp.size) * vp.scaling_3d_scale),
			"" if look.reader == null else "   rays ready after %.1f s, longest frame then %.0f ms, %d bounces at 1/%d" % [opened, worst, look.effect.bounces, look.effect.half]])
		lines.append("        first turn: %d frames over 50 ms, longest %s ms; shaders made ready %s" % [cold.ms.filter(func(x): return x > 50.0).size(), ", ".join(cold.ms.slice(-4).map(func(x): return str(roundi(x)))), cold.made])
		lines.append("        on the card, ms: " + ", ".join(warm.parts.slice(0, 14).map(func(x): return "%s %.2f" % [x[0], x[1]])))
	if "--costs" in OS.get_cmdline_user_args():
		lines.append_array(await _costs())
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

## which scripts cost the most, at Low: each one's nodes are stopped in turn and the frame measured without them; then all of
## them, then the animations and bones too, and last with nothing of the room drawn
func _costs() -> Array:
	Settings.values.quality = 0
	Settings.apply_quality(get_tree().current_scene)
	await get_tree().create_timer(2.0).timeout
	var base: float = await _middle(90)
	var by := {}
	for n in get_tree().root.find_children("*", "", true, false):
		if n != self and n.get_script() != null and (n.is_processing() or n.is_physics_processing()):
			by.get_or_add(n.get_script().resource_path.get_file(), []).append(n)
	var rows := []
	for k in by:
		var live: Array = by[k].filter(func(n): return is_instance_valid(n) and n.is_processing())
		for n in live:
			n.set_process(false)
		rows.append([k, base - await _middle(20), live.size()])
		for n in live:
			if is_instance_valid(n):
				n.set_process(true)
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var l := ["a frame at Low %.2f ms; without one script it is shorter by: %s" % [base, ", ".join(rows.slice(0, 14).map(func(r): return "%s x%d %.2f" % [r[0], r[2], r[1]]))]]
	var all := []
	for k in by:
		all.append_array(by[k].filter(func(n): return is_instance_valid(n) and n != Settings.look_after))
	for n in all:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	l.append("with no scripts %.2f ms" % await _middle(60))
	for s in get_tree().root.find_children("*", "SubViewport", true, false):
		if s.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			l.append("  a view of its own: %s %s" % [s.get_path(), s.size])
			s.render_target_update_mode = SubViewport.UPDATE_DISABLED
	l.append("and no views of their own %.2f ms" % await _middle(60))
	get_tree().current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	l.append("and nothing of the room moving %.2f ms" % await _middle(60))
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		n.shadow_enabled = false
	l.append("and no shadows %.2f ms" % await _middle(60))
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	l.append("and no words on the glass %.2f ms" % await _middle(60))
	get_viewport().disable_3d = true
	l.append("and no room %.2f ms" % await _middle(60))
	return l

func _middle(n: int) -> float:
	var ms := []
	for i in 4:
		await get_tree().process_frame
	while ms.size() < n:
		ms.append(await _frame())
	ms.sort()
	return ms[n / 2]

## once round on the spot: every frame's length (shortest first), what the card spent them on, and what was made ready
func _turn(vp: Viewport) -> Dictionary:
	var scene := get_tree().current_scene
	var me = scene.get("player")
	if not me is Object:
		me = scene
	var yaw = me.get("yaw")
	var rd := RenderingServer.get_rendering_device()
	var d := {"ms": [], "t": 0.0, "gpu": 0.0, "cpu": 0.0, "parts": [], "made": []}
	var before := MADE.map(func(m): return Performance.get_monitor(m))
	var parts := {}
	var n := 0
	while d.t < TIMED:
		var ms: float = await _frame()
		d.t += ms / 1000.0
		d.ms.append(ms)
		d.cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		if rd != null and rd.get_captured_timestamps_count() > 1:
			n += 1
			var c := rd.get_captured_timestamps_count()
			for i in c - 1:
				var took := (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1000000.0
				if took > 0.0 and took < 10000.0:
					var k := rd.get_captured_timestamp_name(i).trim_prefix("> ").trim_prefix("< ")
					if k.begins_with("vp_begin") or k.begins_with("vp_end"):
						k = k.get_slice("_", 1)
					parts[k] = parts.get(k, 0.0) + took
					d.gpu += took
		if yaw is float:
			me.yaw = yaw + TAU * d.t / TIMED
	if yaw is float:
		me.yaw = yaw
	d.ms.sort()
	d.cpu /= d.ms.size()
	d.gpu /= maxi(n, 1)
	d.parts = parts.keys().map(func(k): return [k, parts[k] / n])
	d.parts.sort_custom(func(a, b): return a[1] > b[1])
	for i in MADE.size():
		d.made.append(int(Performance.get_monitor(MADE[i]) - before[i]))
	return d
