extends "res://scripts/check.gd"
## godot --path . -- --outsidetest : the world outside the windows, the weather and hour keys, the sky over the open roof,
## and no see-through cracks. Pictures go to shots/outside_*.png.

var sky

func look(from: Vector3, to: Vector3) -> void:
	me.pos = Vector2(from.x, from.z)
	me.up = from.y > 3.0
	me.floor_y = me.GALLERY if me.up else me.floor_at(me.pos)
	var d := to - from
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())

func picture() -> Image:
	await frames(4)
	if DisplayServer.get_name() == "headless":
		return null
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

# pixels where the marker colour behind everything shows through
func holes() -> int:
	var img := await picture()
	if img == null:
		return 0
	img.resize(640, 400, Image.INTERPOLATE_NEAREST)
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.r > 0.6 and c.b > 0.6 and c.g < 0.15:
				n += 1
	return n

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(4.0)
	sky = room.get_node("Sky")
	sky.run = false
	var c := Vector3(room.data.centre[0], 0, room.data.centre[2])
	var out: SubViewport = sky.outside
	ok("the world outside has its own world", out.own_world_3d and out.find_world_3d() != get_viewport().find_world_3d())
	# FWI-271: the firs come from inside the project, with every picture the original has
	var kept: Node = load(out.TREES_KEPT).instantiate()
	var pictures := {}
	for mi in kept.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m: BaseMaterial3D = mi.mesh.surface_get_material(k)
			for slot_ in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL]:
				var t: Texture2D = m.get_texture(slot_)
				if t != null:
					pictures[t] = "%dx%d" % [t.get_width(), t.get_height()]
	kept.free()
	ok("the firs come from inside the project, pictures and all", out.trees_from == out.TREES_KEPT and not pictures.is_empty() and pictures.values().all(func(p): return not p.begins_with("0x")), [out.trees_from, pictures.values()])
	ok("the redwoods stand", out.tree_count > 200, [out.tree_count, "fir models" if out.real_trees else "cones"])
	var glass_count := 8 if room.player.bubble != null else 7      # the kitchen adds the window over the hearth (FWI-146)
	ok("all the glass shows it", sky.panes.size() == glass_count, sky.panes.size())
	ok("it has faded in behind the glass", sky.ext_k > 0.9, sky.ext_k)

	var bay := Vector3(1, 0, 1).normalized()
	var eye := c + bay * 1.1 + Vector3.UP * 1.62
	var glass := c + bay * 3.0 + Vector3.UP * 1.35
	look(eye, glass)
	await frames(4)
	var a: Vector3 = out.cam.position
	look(eye + Vector3(-0.5, 0, 0.5), glass)
	await frames(4)
	ok("walking moves the outside eye", out.cam.position.distance_to(a) > 0.04 and out.cam.position.distance_to(a) < 0.2, out.cam.position.distance_to(a))
	ok("looking at the window draws it", out.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	look(c + Vector3.UP * 1.62, c + Vector3(0.1, 0.0, 0.1))
	await frames(4)
	ok("looking at the floor rests it", out.render_target_update_mode == SubViewport.UPDATE_DISABLED)

	# the weather and hour keys
	var was: int = sky.tod
	await tap(KEY_T)
	ok("T sets the hour", sky.tod == (was + 1) % 3, [was, sky.tod])
	var r: int = sky.rain
	await tap(KEY_R)
	ok("R changes the rain", sky.rain == (r + 1) % 3, [r, sky.rain])
	await tap(KEY_H)
	ok("H lets the clock run", sky.run)
	var h: float = sky.hour
	await wait(1.0)
	ok("the clock runs", sky.hour > h, [h, sky.hour])
	await tap(KEY_H)
	ok("H holds it", not sky.run)
	var them = room.together
	if them.has_method("noticed"):
		sky.set_tod(0)
		await frames(3)
		var was_chatty: bool = them.ambient
		them.ambient = true      # checks keep them quiet unless asked
		them._hush()
		them.react_in = 0.0
		sky.set_tod(2)
		await frames(3)
		ok("they remark on the hour", them.talking > 0.0 and them.say_label.text != "", them.say_label.text.left(50))
		them._hush()
		them.ambient = was_chatty
	sky.set_tod(0)
	sky.set_rain(2)
	await frames(3)
	them.memory.nights += 1
	await frames(3)
	ok("a night's sleep ends at dawn in drizzle", sky.tod == 1 and sky.rain == 0, [sky.tod, sky.rain])

	var seen := {}
	var lamp: Light3D = sky.night_lamps[0][0][0]
	var night_energy := 0.0
	for w in [["night", 0, 0], ["rain", 0, 1], ["storm", 0, 2], ["golden", 2, 0], ["dawn", 1, 1]]:
		sky.set_tod(w[1])
		sky.set_rain(w[2])
		sky.snap()
		sky.flash = 0.0
		var want: String = "rain" if w[0] == "dawn" else w[0]
		ok("weather: " + w[0], sky.mood() == want and out.mood == want, sky.mood())
		look(eye, glass)
		await wait(0.6)
		if w[0] == "night":
			night_energy = sky.night_lamps[0][1]
		var img := await picture()
		if img != null:
			img.save_png("res://shots/outside_%s_bay.png" % w[0])
			out.get_texture().get_image().save_png("res://shots/outside_%s_window.png" % w[0])
			seen[w[0]] = out.get_texture().get_image().get_pixel(out.size.x / 2, out.size.y / 4)
		look(c + Vector3(0.1, 1.62, 0.1), c + Vector3(-0.4, 6.0, -0.3))
		if not room.parts.sky.on:
			room.flip("sky")
			await wait(2.6)
		await shot("outside_%s_roof" % w[0])
		ok("open sky: " + w[0], sky.dome.visible and out.cam.position.y > 19.0, out.cam.position.y)
	if seen.size() > 0:
		ok("golden hour and night look different", seen.night.get_luminance() + 0.1 < seen.golden.get_luminance(), [seen.night, seen.golden])
	ok("the lanterns burn low by day", night_energy > 0.0 and sky.night_lamps.all(func(e): return e[0][1] <= e[1] + 0.001), [lamp.light_energy, night_energy])
	# the lighthouse's beam, swung full on the window, stays something you can see through
	sky.set_tod(0)
	sky.set_rain(0)
	sky.snap()
	look(eye, glass)
	await wait(0.4)
	var to: Vector3 = out.cam.position - out.beam.position
	var facing := atan2(-to.z, to.x)
	var worst_glare := 0.0
	for turn in [-0.09, 0.0, 0.09]:
		var images := []
		for lit in [true, false]:
			out.set_process(true)
			out.t = fposmod(facing + turn, TAU) / 0.7
			await frames(2)
			out.set_process(false)
			out.beam.visible = lit
			await frames(2)
			var view := await picture()
			if view != null:
				images.append(out.get_texture().get_image())
		out.beam.visible = true
		if images.size() == 2:
			if turn == 0.0:
				images[0].save_png("res://shots/outside_beam_facing.png")
			var solid := 0
			var total := 0
			for y in range(0, images[0].get_height(), 4):
				for x in range(0, images[0].get_width(), 4):
					var with_beam: Color = images[0].get_pixel(x, y)
					var no_beam: Color = images[1].get_pixel(x, y)
					total += 1
					# well away from the lamp itself, how much of the view the beam all but hides
					if with_beam.get_luminance() - no_beam.get_luminance() > 0.45:
						solid += 1
			worst_glare = maxf(worst_glare, float(solid) / total)
	out.set_process(true)
	ok("the beam stays translucent", worst_glare < 0.02, worst_glare)

	# the golden sky through the roof is graded, not one flat colour
	sky.set_tod(2)
	sky.snap()
	look(c + Vector3(0.1, 1.62, 0.1), c + Vector3(-0.4, 6.0, -0.3))
	if not room.parts.sky.on:
		room.flip("sky")
	await wait(2.8)
	var up := await picture()
	if up != null:
		var seen_sky := []
		for y in range(0, up.get_height(), 12):
			for x in range(up.get_width() / 5, up.get_width() * 4 / 5, 12):
				var px := up.get_pixel(x, y)
				if px.get_luminance() > 0.3:
					seen_sky.append(px.r - px.b)      # how warm
		seen_sky.sort()
		var spread: float = seen_sky[seen_sky.size() * 19 / 20] - seen_sky[seen_sky.size() / 20] if seen_sky.size() > 40 else 0.0
		ok("the golden sky is graded", spread > 0.15, [spread, seen_sky.size()])
		up.save_png("res://shots/outside_golden_graded.png")

	# from the gallery, looking down into the room, the open sky must not lie over it
	sky.set_tod(2)
	sky.set_rain(0)
	sky.snap()
	look(c + Vector3(0.0, 3.96, -1.7), c + Vector3(0.3, 0.5, 0.4))
	sky.dome.visible = true
	await wait(0.6)
	var open_view := await picture()
	if open_view != null:
		sky.set_process(false)
		sky.dome.visible = false
		var bare := await picture()
		sky.set_process(true)
		var changed := 0
		for y in range(open_view.get_height() / 2, open_view.get_height(), 8):
			for x in range(0, open_view.get_width(), 8):
				var with_sky := open_view.get_pixel(x, y)
				var without := bare.get_pixel(x, y)
				if absf(with_sky.r - without.r) + absf(with_sky.g - without.g) + absf(with_sky.b - without.b) > 0.35:
					changed += 1
		var samples := (open_view.get_width() / 8) * (open_view.get_height() / 16)
		ok("the sky does not cover the room below", changed < samples / 20, [changed, samples])
		open_view.save_png("res://shots/outside_gallery_down.png")
	room.flip("sky")
	sky.set_tod(0)
	sky.set_rain(1)
	sky.snap()
	await wait(2.6)
	ok("the roof shuts the sky out", not sky.dome.visible)

	# the stove: laid and cold until a match lights it (room_fire.gd), and the flames rise with it
	look(c + Vector3(0.0, 1.62, 1.3), Vector3(1.36, 0.35, 3.7))
	var fire = me.hands.fire
	var flame: ShaderMaterial = fire.flames[0].get_surface_override_material(0)
	fire.target = 0.0
	fire.level = 0.0
	await frames(3)
	ok("a cold stove has no flames", not fire.flames[0].visible)
	fire.target = 1.0
	await wait(2.0)
	var low: float = flame.get_shader_parameter("u_level")
	await wait(8.0)
	var high: float = flame.get_shader_parameter("u_level")
	ok("the flames grow as it catches", fire.flames[0].visible and low > 0.0 and high > low and high > 0.8, [low, high])
	await shot("outside_stove")

	# no cracks: a marker colour behind everything must never show
	sky.env.background_color = Color(1, 0, 1)
	sky.env.glow_enabled = false
	var kitchen = room.get_node_or_null("BubbleKitchen")
	var shell = kitchen.outside_node if kitchen != null else null
	if shell != null:      # FWI-144: the kitchen's outside walls would hide a crack behind them
		shell.visible = false
	var worst := 0
	var where := ""
	for spot in [Vector3(-0.9, 1.62, -1.65), Vector3(-0.9, 1.62, -0.9), Vector3(-0.15, 1.62, -0.9), Vector3(0.6, 1.62, 0.6), Vector3(-0.7, 3.96, -1.6), Vector3(1.75, 3.96, 0.0), Vector3(-1.75, 3.96, 0.0)]:
		for k in 6:
			var from: Vector3 = c + spot
			var turn := TAU * k / 6.0
			look(from, from + Vector3(-sin(turn), 0.15, -cos(turn)))
			var n := await holes()
			if n > worst:
				worst = n
				where = str([spot, k])
				get_viewport().get_texture().get_image().save_png("res://shots/outside_crack.png")
	ok("no see-through cracks", worst <= 4, [worst, where])
	sky.env.glow_enabled = true
	if shell != null:
		shell.visible = true

	look(eye, glass)
	await wait(2.0)
	print("FPS at the window ", Engine.get_frames_per_second(), "  draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	ok("the room is heard without clipping", peak > -50.0 and (peak < 0.5 or Slot.grid(self)), "loudest %.1f dB" % peak)
	print("CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
