extends Node
## The frame rate, room by room, from the places that cost the most (FWI-320 part E, FWI-33, FWI-53). A dev tool:
##   godot --path . res://scenes/wings/<room>.tscn --resolution 5120x1440 -- --fpslog [--out=<folder>] [--spots="x,z,yaw,pitch[,level];..."]
##         [--frames=90] [--probes] [--fov=68] [--nolimitsides]
## It stands at each spot (the way in, then the room's doors' arrival places, then a turn of the head from the middle, or the
## spots you give), turns your head a quarter of a circle while it counts frames, and prints one PERF line per spot:
## average and slowest-1% frame time, the graphics card's own time for the frame, draw calls, objects, triangles and video memory.
## With --probes every spot is measured again with one thing off at a time (shadows, 4x smoothing, full resolution, the lights,
## the glass and water look) so the dearest thing shows. The numbers go to <out>/perf_<room>_<w>x<h>.json too. Run it on the PC
## (scripts/godot/perf_run.py runs it for every room); in the cloud the card is a software one and only the counts mean anything.
## Frames are measured with vertical sync off, so this is what the card could do, not what it is held to.

var room
var me
var out := "user://perf"
var frames := 90
var probes := false
var rows: Array = []

func _ready() -> void:
	room = get_parent()
	var spots := ""
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--spots="):
			spots = a.trim_prefix("--spots=")
		elif a.begins_with("--frames="):
			frames = maxi(10, a.trim_prefix("--frames=").to_int())
		elif a == "--probes":
			probes = true
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for i in 30:
		await get_tree().process_frame
	me = room.get("player")
	if me == null:
		me = get_viewport().get_camera_3d()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var list := _spots(spots)
	for sp in list:
		await _go_to(sp)
		var base := await _measure(sp.name, "")
		rows.append(base)
		if probes:
			for p in ["shadows", "msaa", "scale", "lights", "glass"]:
				var undo := _probe(p)
				rows.append(await _measure(sp.name, p))
				undo.call()
	_write()
	get_tree().quit()

## the places: the way in, the doors' arrival places, and the middle looked at all round
func _spots(given: String) -> Array:
	var list := []
	if given != "":
		var k := 0
		for p in given.split(";", false):
			var v := p.split(",")
			list.append({"name": "spot%d" % k, "pos": Vector2(float(v[0]), float(v[1])), "yaw": deg_to_rad(float(v[2])), "pitch": deg_to_rad(float(v[3])), "level": int(v[4]) if v.size() > 4 else 0})
			k += 1
		return list
	list.append({"name": "way_in", "pos": me.pos, "yaw": me.yaw, "pitch": me.pitch, "level": int(me.get("level") if me.get("level") != null else 0)})
	var id := str(room.get("id")) if room.get("id") != null else "circle"
	var Castle := load("res://scripts/castle.gd")
	var seen := {}
	for dn in Castle.room(id).get("doors", {}):
		var d: Dictionary = Castle.room(id).doors[dn]
		var a: Array = d.get("arrive", [])
		if a.size() == 4 and not seen.has(str(a)):
			seen[str(a)] = true
			list.append({"name": "door_" + dn, "pos": Vector2(a[0], a[1]), "yaw": float(a[2]), "pitch": 0.0, "level": int(a[3])})
	for st in Castle.room(id).get("stair", {}).get("shots", []):      # the grand stair's named places (rooms[entrance-hall].stair.shots)
		var eye: Array = st.eye
		var look: Array = st.look
		var dv := Vector3(look[0] - eye[0], look[1] - eye[1], look[2] - eye[2])
		list.append({"name": "stair_" + str(st.name), "pos": Vector2(eye[0], eye[2]), "yaw": atan2(-dv.x, -dv.z), "pitch": atan2(dv.y, Vector2(dv.x, dv.z).length()), "level": 0, "eye_y": float(eye[1])})
	return list

func _go_to(sp: Dictionary) -> void:
	me.pos = sp.pos
	me.yaw = sp.yaw
	me.pitch = sp.pitch
	if "level" in me:
		me.level = sp.level
	if me.has_method("_step_clear"):
		me._step_clear()
	if me.has_method("_stand_height"):
		me._stand_height()
	if sp.has("eye_y") and "floor_y" in me and room.get("data") != null:
		me.floor_y = sp.eye_y - float(room.data.eye)
	if me.has_method("_place"):
		me._place()
	for i in 20:      # let the room settle: shaders compile on first sight
		await get_tree().process_frame

func _measure(spot: String, probe: String) -> Dictionary:
	var times: Array = []
	var gpu: Array = []
	var yaw0: float = me.yaw
	var vp := get_viewport()
	var last := Time.get_ticks_usec()
	for i in frames:
		me.yaw = yaw0 + (PI * 0.5) * float(i) / frames
		if me.has_method("_place"):
			me._place()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
	me.yaw = yaw0
	times.sort()
	var avg := 0.0
	for t in times:
		avg += t
	avg /= times.size()
	var g := 0.0
	for t in gpu:
		g += t
	g /= maxf(1.0, gpu.size())
	var size := vp.get_visible_rect().size
	var row := {
		"spot": spot, "probe": probe, "fps": snappedf(1000.0 / maxf(avg, 0.001), 0.1), "ms": snappedf(avg, 0.01),
		"ms_slowest_1pct": snappedf(times[mini(times.size() - 1, int(times.size() * 0.99))], 0.01), "gpu_ms": snappedf(g, 0.01),
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"triangles": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"fov": snappedf(get_viewport().get_camera_3d().fov, 0.1), "view": [int(size.x), int(size.y)]}
	print("PERF %s %s%s  %.1f fps  %.2f ms (1%% slowest %.2f)  gpu %.2f ms  draws %d  objects %d  triangles %d  video %.0f MB" % [
		str(room.get("id") if room.get("id") != null else "circle"), spot, (" -" + probe) if probe != "" else "", row.fps, row.ms,
		row.ms_slowest_1pct, row.gpu_ms, row.draws, row.objects, row.triangles, row.video_mb])
	return row

## switch one thing off for a measurement; the Callable puts it back
func _probe(what: String) -> Callable:
	var vp := get_viewport()
	match what:
		"shadows":
			var lit := []
			for l in room.find_children("*", "Light3D", true, false):
				if l.shadow_enabled:
					lit.append(l)
					l.shadow_enabled = false
			return func(): for l in lit: l.shadow_enabled = true
		"msaa":
			var was := vp.msaa_3d
			vp.msaa_3d = Viewport.MSAA_DISABLED
			return func(): vp.msaa_3d = was
		"scale":
			var was := vp.scaling_3d_scale
			vp.scaling_3d_scale = 0.5
			return func(): vp.scaling_3d_scale = was
		"lights":
			var lit := []
			for l in room.find_children("*", "Light3D", true, false):
				if l.visible and not (l is DirectionalLight3D):
					lit.append(l)
					l.visible = false
			return func(): for l in lit: l.visible = true
		"glass":
			var hid := []
			for m in room.find_children("*", "MeshInstance3D", true, false):
				var mat: Material = m.get_active_material(0)
				if mat is BaseMaterial3D and (mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.refraction_enabled):
					if m.visible:
						hid.append(m)
						m.visible = false
			return func(): for m in hid: m.visible = true
	return func(): pass

func _write() -> void:
	var id := str(room.get("id") if room.get("id") != null else "circle")
	var size := get_viewport().get_visible_rect().size
	var win := DisplayServer.window_get_size()
	var data := {"room": id, "window": [win.x, win.y], "gpu": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(),
		"quality": Settings.values.quality, "rows": rows}
	var path := "%s/perf_%s_%dx%d.json" % [out, id, win.x, win.y]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))
		print("PERF written ", ProjectSettings.globalize_path(path) if path.begins_with("user://") or path.begins_with("res://") else path)
