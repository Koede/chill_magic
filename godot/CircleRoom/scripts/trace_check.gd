extends Node
## Does the path tracer see the room the picture shows? For a graphics card on which Ultra looks wrong: every stage of it
## is read back and written down in numbers, to lay beside those of a machine where it is right:
##   godot --path . res://scenes/wings/common-room.tscn --resolution 640x355 -- --tracetest --out=C:/somewhere
## Lines beginning TRACE, and a picture of each way of drawing. Started by render_look.gd. Saves nothing of yours.

var out := "user://look"
var look
var wait := 50        # frames each picture is given to settle (--frames=)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()

func _say(s: String) -> void:
	print("TRACE ", s)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run() -> void:
	look = Settings.look_after
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--frames="):
			wait = int(a.trim_prefix("--frames="))
	DirAccess.make_dir_recursive_absolute(out)
	var tree := get_tree()
	await tree.create_timer(6.0).timeout
	var rd := RenderingServer.get_rendering_device()
	_say("%s on %s, %s, %s" % [tree.current_scene.scene_file_path.get_file(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), get_viewport().size])
	_quality(2, 1)
	await _picture("high")
	_quality(2, 2)
	await _picture("high_fsr")
	_quality(3, 1)
	var from := Time.get_ticks_msec()
	while look.reader == null or not look.reader.ready_to_trace or look._on < 1.0:
		await tree.process_frame
		if Time.get_ticks_msec() - from > 240000:
			_say("never ready")
			tree.quit()
			return
	tree.paused = true      # from here on nothing moves
	var e = look.effect
	await _picture("ultra")
	_say("size %s, traced %s, bounces %d, lamps %d, pieces %d, pictures %d, sky %s, fill %s, gain %.2f, bright %.3f" % [e._size, e._traced(), e.bounces, look.reader.lamp_count, look.reader._pieces.size(), look.reader._sheets, e.sky, e.fill, look._gain, e.brightness])
	for k in ["ra", "rb", "rs", "ta", "tb", "ts", "ha0", "hb0", "hs0", "hm0", "ua", "ub", "us", "f0", "f1", "f2"]:
		_stats(rd, k, e._tex[k], e._size if k.begins_with("f") else e._traced())
	_buffers(rd)
	look.hold = true
	await _picture("ultra_fill_only")
	look.hold = false
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	await _picture("ultra_no_fsr")
	for ask in [[1, "straight rays: how far, how far in the picture, same facing"], [2, "straight rays: colour"], [3, "straight rays: glow"]]:
		e.peek = ask[0]
		await _frames(4)
		await RenderingServer.frame_post_draw
		_say(ask[1])
		_stats(rd, "ra", e._tex.ra, e._traced())
		if ask[0] == 1:
			_agree(rd, e._tex.ra, e._traced())
	tree.quit()

func _quality(q: int, up: int) -> void:
	Settings.values.quality = q
	Settings.values.upscale = up
	Settings.apply_quality(get_tree().current_scene)

func _read(rd: RenderingDevice, t: RID, s: Vector2i) -> Image:
	return Image.create_from_data(s.x, s.y, false, Image.FORMAT_RGBAH, rd.texture_get_data(t, 0))

## the middle, the most, how much of it is nothing at all or not a number; then the picture in 8 x 5 squares
func _stats(rd: RenderingDevice, k: String, t: RID, s: Vector2i) -> void:
	var im := _read(rd, t, s)
	var step := maxi(1, s.x / 320)
	var n := 0
	var none := 0
	var bad := 0
	var most := Color(-1e9, -1e9, -1e9, -1e9)
	var least := Color(1e9, 1e9, 1e9, 1e9)
	var sq := []
	for i in 40:
		sq.append([Color(0, 0, 0, 0), 0])
	for y in range(0, s.y, step):
		for x in range(0, s.x, step):
			var c := im.get_pixel(x, y)
			n += 1
			if not (is_finite(c.r) and is_finite(c.g) and is_finite(c.b) and is_finite(c.a)):
				bad += 1
				continue
			if c == Color(0, 0, 0, 0):
				none += 1
			most = Color(maxf(most.r, c.r), maxf(most.g, c.g), maxf(most.b, c.b), maxf(most.a, c.a))
			least = Color(minf(least.r, c.r), minf(least.g, c.g), minf(least.b, c.b), minf(least.a, c.a))
			var q: Array = sq[mini(x * 8 / s.x, 7) + mini(y * 5 / s.y, 4) * 8]
			q[0] += c
			q[1] += 1
	_say("%s: nothing %.1f%%, broken %.2f%%, from %s to %s" % [k, 100.0 * none / n, 100.0 * bad / n, least, most])
	_say("%s| %s" % [k, " | ".join(sq.map(func(q): return "%.2f %.2f %.2f %.2f" % [q[0].r / maxi(q[1], 1), q[0].g / maxi(q[1], 1), q[0].b / maxi(q[1], 1), q[0].a / maxi(q[1], 1)]))])

## is what the card holds of the room what was sent to it
func _buffers(rd: RenderingDevice) -> void:
	var r = look.reader
	var inst := rd.buffer_get_data(r.insts_buf, 0, r._top * 32)
	var mats := rd.buffer_get_data(r.mats_buf, 0, r._mat_bytes.size())
	_say("on the card as sent: pieces %s, materials %s; triangles %d of %d, corners %d of %d" % [inst == r._inst_bytes.slice(0, r._top * 32), mats == r._mat_bytes, r._used.index / 12, r._caps.index / 12, r._used.norm / 12, r._caps.norm / 12])
	var n := 0
	var wrong := {"index": 0, "norm": 0, "uv": 0}
	for key in r._surfaces:
		var s: Dictionary = r._surfaces[key]
		n += 1
		if s.is_empty() or n % 8 != 0 or not is_instance_valid(key[0]):
			continue
		var a: Array = key[0].surface_get_arrays(key[1])
		if a[Mesh.ARRAY_INDEX] != null and rd.buffer_get_data(r.index_buf, s.first_index * 4, a[Mesh.ARRAY_INDEX].size() * 4) != a[Mesh.ARRAY_INDEX].to_byte_array():
			wrong.index += 1
		if rd.buffer_get_data(r.norm_buf, s.first_vertex * 12, a[Mesh.ARRAY_NORMAL].size() * 12) != a[Mesh.ARRAY_NORMAL].to_byte_array():
			wrong.norm += 1
		if a[Mesh.ARRAY_TEX_UV] != null and rd.buffer_get_data(r.uv_buf, s.first_vertex * 8, a[Mesh.ARRAY_TEX_UV].size() * 8) != a[Mesh.ARRAY_TEX_UV].to_byte_array():
			wrong.uv += 1
	_say("shapes looked at %d, wrong on the card: %s" % [n / 8, wrong])

func _agree(rd: RenderingDevice, t: RID, s: Vector2i) -> void:
	var im := _read(rd, t, s)
	var n := 0
	var same := 0
	var facing := 0
	var missed := 0
	for y in range(0, s.y, 3):
		for x in range(0, s.x, 3):
			var c := im.get_pixel(x, y)
			n += 1
			if c.a < 0.5:
				missed += 1
			elif absf(c.r - c.g) < 0.03 + c.g * 0.02:
				same += 1
				facing += 1 if c.b > 0.8 else 0
	_say("the ray meets what the picture shows: %.1f%%, facing the same way %.1f%%, met nothing %.1f%%" % [100.0 * same / n, 100.0 * facing / n, 100.0 * missed / n])

func _picture(k: String) -> void:
	await _frames(wait)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png("%s/trace_%s.png" % [out, k])
	im.convert(Image.FORMAT_RGBF)
	im.resize(8, 5, Image.INTERPOLATE_LANCZOS)
	var l := []
	for y in 5:
		for x in 8:
			var c := im.get_pixel(x, y)
			l.append("%.2f %.2f %.2f" % [c.r, c.g, c.b])
	_say("picture %s| %s" % [k, " | ".join(l)])
