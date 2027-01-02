extends Node
## Checks the settings screen, the controller, saving and the sound, with made-up key and pad events:
##   godot --path . -- --settingstest            (circle room)
##   godot --path . res://scenes/bath.tscn -- --settingstest
## Your own settings and saves are neither read nor written (Slot.testing); the last check looks that they are untouched.

const FILES := ["user://settings.cfg", "user://room.cfg", "user://together.json"]

var bad := 0
@onready var x = get_parent()
@onready var room = x.get_parent()

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

func tap(k: Key) -> void:
	press(k, true)
	await frames(3)
	press(k, false)
	await frames(3)

func button(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	Slot.send(self, e)
	await frames(3)

func click(b: JoyButton) -> void:
	await button(b, true)
	await button(b, false)

func stick(axis: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	Slot.send(self, e)
	await frames(3)

func stamps() -> Array:
	return FILES.map(func(p): return FileAccess.get_md5(p) if FileAccess.file_exists(p) else "none")

# where "you" are: the walker in the circle room, the room itself in the bath
func body() -> Node:
	return x.pad.body

func clear_start() -> void:
	var b := body()
	if x.keep.is_bath():
		b.pos = Vector2(room.data.spawn[0], room.data.spawn[2])
		b.yaw = room.data.yaw
		return
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	b.pos = c + Vector2(0.4, -0.3)
	b.yaw = PI / 2
	b.floor_y = 0.0

func walked(start: Callable, stop: Callable) -> float:
	clear_start()
	await frames(3)
	var a: Vector2 = body().pos
	await start.call()
	await wait(0.6)
	await stop.call()
	return a.distance_to(body().pos)

func _ready() -> void:
	var before := stamps()
	var bath: bool = x.keep.is_bath()
	await wait(2.0)
	var menu = x.menu
	# --- sound
	for n in ["Music", "Ambience", "Effects"]:
		ok("bus " + n, AudioServer.get_bus_index(n) > 0)
	var players: Array = room.find_children("*", "AudioStreamPlayer", true, false) + room.find_children("*", "AudioStreamPlayer3D", true, false)
	var loose := players.filter(func(p): return p.bus == &"Master")
	ok("every player is on its own bus", players.size() > 3 and loose.is_empty(), "%d players, %d loose" % [players.size(), loose.size()])
	ok("rain goes to Ambience", Settings.bus_for("res://audio/rain_window_steady.ogg") == "Ambience" and Settings.bus_for("res://audio/music_box_lullaby.ogg") == "Music" and Settings.bus_for("res://audio/tea_pour.ogg") == "Effects")
	var heard := {"Music": -200.0, "Ambience": -200.0, "Master": -200.0}
	for i in 300:
		await get_tree().process_frame
		for n in heard:
			heard[n] = maxf(heard[n], AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(n), 0))
		if i > 120 and x.music.notes > 8 and heard.Music > -60.0:
			break
	await wait(2.0)
	for i in 60:
		await get_tree().process_frame
		for n in heard:
			heard[n] = maxf(heard[n], AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(n), 0))
	ok("the room's music plays", x.music.piece == ("golden" if bath else "wrenhaven") and x.music.notes > 5 and heard.Music > -60.0, "%s, %d notes, %.1f dB" % [x.music.piece, x.music.notes, heard.Music])
	ok("the rain and air are heard, nothing clips", heard.Ambience > -60.0 and (heard.Master < 0.5 or Slot.grid(self)), "air %.1f dB, loudest %.1f dB" % [heard.Ambience, heard.Master])
	var made := 0
	for p in x.music.PIECES:
		for line in x.music.PIECES[p].bars:
			for token in line[0].split(" "):
				made += x.music.voicing(x.music.chord(token.split(":")[0]), 53).size()
	if not Slot.grid(self):
		var master := AudioServer.get_bus_index("Master")
		await tap(KEY_M)
		var off: bool = AudioServer.is_bus_mute(master) and Settings.values.mute
		await tap(KEY_M)
		ok("M turns the sound off and on", off and not AudioServer.is_bus_mute(master))
	ok("every chord can be read", made > 100 and x.music.midi("A4") == 69 and x.music.midi("Bb4") == 70, made)
	# --- settings
	ok("checks start from the defaults", Settings.values == Settings.DEFAULTS, Settings.values)
	var music_bus := AudioServer.get_bus_index("Music")
	Settings.put("music", 0.5)
	ok("music volume", absf(AudioServer.get_bus_volume_db(music_bus) - linear_to_db(0.5)) < 0.01, AudioServer.get_bus_volume_db(music_bus))
	Settings.put("music", 0.0)
	ok("music off", AudioServer.is_bus_mute(music_bus))
	var f := Settings.written()
	Settings.put("music", Settings.DEFAULTS.music)
	var g := ConfigFile.new()
	g.parse(f.encode_to_text())
	Settings.read(g)
	ok("settings read back", Settings.values.music == 0.0)
	Settings.put("music", Settings.DEFAULTS.music)
	Settings.put("look", 2.0)
	ok("look speed and reverse", Settings.look(Vector2(100, 100)).is_equal_approx(Vector2(0.5, 0.5)))
	Settings.put("invert", true)
	ok("reversed", Settings.look(Vector2(0, 100)).y < 0.0)
	Settings.put("look", 1.0)
	Settings.put("invert", false)
	# --- the screen, by keyboard
	await tap(KEY_ESCAPE)
	ok("Esc opens the settings", menu.open and menu.dim.visible)
	var gone: float = await walked(func(): press(KEY_W, true), func(): press(KEY_W, false))
	ok("the room hears no keys meanwhile", gone < 0.01, gone)
	menu.order[0].grab_focus()
	await tap(KEY_LEFT)
	ok("left turns the volume down", is_equal_approx(Settings.values.master, 0.9), Settings.values.master)
	await tap(KEY_D)
	ok("D turns it up again", is_equal_approx(Settings.values.master, 1.0), Settings.values.master)
	for i in menu.order.find(menu.rows.quality):
		await tap(KEY_DOWN)
	ok("down walks the rows", get_viewport().gui_get_focus_owner() == menu.rows.quality)
	await tap(KEY_LEFT)
	await tap(KEY_LEFT)
	var low: bool = Settings.values.quality == 0
	var world: Array = room.get_children().filter(func(n): return n is WorldEnvironment)
	if not Slot.grid(self):
		low = low and get_viewport().scaling_3d_scale < 1.0 and not world[0].environment.ssao_enabled
	ok("low quality", low)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	ok("high quality", Settings.values.quality == 2 and (Slot.grid(self) or world[0].environment.ssao_enabled and get_viewport().scaling_3d_scale == 1.0))
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_absolute("res://shots")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/settings_%s.png" % ("bath" if bath else "room"))
	await tap(KEY_ESCAPE)
	ok("Esc closes it", not menu.open)
	gone = await walked(func(): press(KEY_W, true), func(): press(KEY_W, false))
	ok("keys come back", gone > 0.4, gone)
	# --- keys of your own: forward moved to I, and back again
	await tap(KEY_ESCAPE)
	menu._go(menu.key_buttons[KEY_W])
	ok("the book turns to the keys", menu.chapter == 3 and menu.pages[3].visible and not menu.pages[0].visible)
	menu.key_buttons[KEY_W].pressed.emit()
	await tap(KEY_I)
	ok("a key can be moved", Settings.key_at(KEY_W) == KEY_I and menu.asking == 0, Settings.values.keys)
	menu.key_buttons[KEY_S].pressed.emit()
	await tap(KEY_I)
	ok("one that is taken changes places", Settings.key_at(KEY_S) == KEY_I and Settings.key_at(KEY_W) == KEY_S, Settings.values.keys)
	Settings.put("keys", {KEY_W: KEY_I})
	await tap(KEY_ESCAPE)
	if not Slot.grid(self):
		gone = await walked(func(): press(KEY_I, true), func(): press(KEY_I, false))
		ok("the new key walks", gone > 0.4, gone)
		await wait(0.4)
		gone = await walked(func(): press(KEY_W, true), func(): press(KEY_W, false))
		ok("the old one no longer does", gone < 0.05, gone)
		ok("prompts say your keys", Settings.say_keys("W   on      F   ask her over") == "I   on      F   ask her over", Settings.say_keys("W   on      F   ask her over"))
	Settings.put("keys", {})
	# --- a sound behind a wall
	var far := AudioStreamPlayer3D.new()
	far.stream = load("res://audio/fire_small.ogg")
	add_child(far)
	Settings.ear.muffle(far, true)
	ok("a sound behind a wall is muffled, and still the settings' to turn", far.bus == &"Ambience behind" and AudioServer.get_bus_send(AudioServer.get_bus_index(far.bus)) == &"Ambience", far.bus)
	Settings.ear.muffle(far, false)
	ok("and clear again once you see it", far.bus == &"Ambience", far.bus)
	ok("sounds have words", load("res://scripts/captions.gd").words("thunder_mid.ogg") == "thunder rolls" and load("res://scripts/captions.gd").words("footstep_fir_1.ogg") == "")
	far.queue_free()
	# --- the head stays still when asked
	Settings.put("sway", false)
	var gait = load("res://scripts/gait.gd").new()
	gait.v = Vector2(0, -1.5)
	gait.met(Vector2(0, -0.02), 0.016)
	ok("no head movement when it is off", gait.head(0.0, 0.016) == Vector3.ZERO and gait.tilt == Vector2.ZERO)
	Settings.put("sway", true)
	var help: Array = menu.KEYS.map(func(k): return k[1] + " " + k[0])
	ok("the key help names the hug, the hour and the weather", help.any(func(h): return h.begins_with("G ") and "hug" in h) and ["T ", "R ", "H "].all(func(k): return help.any(func(h): return h.begins_with(k))), help)
	var panel: Control = menu.dim.get_child(0).get_child(0)
	ok("the whole screen fits", panel.size.y <= get_viewport().get_visible_rect().size.y, [panel.size, get_viewport().get_visible_rect().size])
	# --- the controller
	ok("pad buttons are InputMap actions", InputMap.has_action("pad_use") and InputMap.action_get_events("pad_use").size() == 1)
	gone = await walked(func(): await stick(JOY_AXIS_LEFT_Y, -1.0), func(): await stick(JOY_AXIS_LEFT_Y, 0.0))
	ok("left stick walks", gone > 0.4, gone)
	await wait(0.4)      # you come to rest over part of a step (gait.gd)
	var rest: Vector2 = body().pos
	await wait(0.3)
	ok("letting go stops", body().pos.distance_to(rest) < 0.01 and not Slot.down(self, KEY_W))
	var slow := gone
	await stick(JOY_AXIS_TRIGGER_LEFT, 1.0)
	gone = await walked(func(): await stick(JOY_AXIS_LEFT_Y, -1.0), func(): await stick(JOY_AXIS_LEFT_Y, 0.0))
	await stick(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok("the trigger hurries", gone > slow * 1.2 and not Slot.down(self, KEY_SHIFT), [slow, gone])
	var yaw: float = body().yaw
	await stick(JOY_AXIS_RIGHT_X, 1.0)
	await wait(0.4)
	await stick(JOY_AXIS_RIGHT_X, 0.0)
	ok("right stick looks", body().yaw < yaw - 0.3, yaw - body().yaw)
	await button(JOY_BUTTON_A, true)
	ok("A holds E down", Slot.down(self, KEY_E))
	await button(JOY_BUTTON_A, false)
	ok("and lets it go", not Slot.down(self, KEY_E))
	await click(JOY_BUTTON_B)
	ok("B does not open the settings", not menu.open)
	await click(JOY_BUTTON_START)
	ok("Start opens the settings", menu.open)
	menu.order[0].grab_focus()
	await click(JOY_BUTTON_DPAD_DOWN)
	ok("D-pad walks the rows", get_viewport().gui_get_focus_owner() == menu.order[1])
	var was: float = Settings.values.music
	await stick(JOY_AXIS_LEFT_X, -1.0)
	await stick(JOY_AXIS_LEFT_X, -0.9)
	await stick(JOY_AXIS_LEFT_X, 0.0)
	ok("one push, one step", is_equal_approx(Settings.values.music, was - 0.1), [was, Settings.values.music])
	Settings.put("music", Settings.DEFAULTS.music)
	menu.rows.invert.grab_focus()
	await click(JOY_BUTTON_A)
	ok("A ticks a box", Settings.values.invert)
	await click(JOY_BUTTON_A)
	await click(JOY_BUTTON_B)
	ok("B closes it", not menu.open and not Settings.values.invert)
	await _subtitles(bath)
	if bath:
		await _pipe_menu()
		await _bath_save()
	else:
		await _room_use()
		await _typing()
		await _room_save()
	ok("your files are untouched", stamps() == before and x.keep.off, [before, stamps()] if stamps() != before else "")
	print("SETTINGS CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

func _room_use() -> void:
	var me = room.player
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var at: Vector3 = room.parts.shut.pos
	var spot := Vector2(at.x, at.z)
	me.pos = spot + (c - spot).normalized() * 0.8
	me.floor_y = me.floor_at(me.pos)      # the curtains are up in the kitchen bubble: aim from the floor you stand on
	var d: Vector2 = spot - me.pos
	me.yaw = atan2(-d.x, -d.y)
	me.pitch = atan2(at.y - me.EYE - me.floor_y, 0.8)
	await frames(4)
	var on: bool = room.parts.shut.on
	await click(JOY_BUTTON_A)
	ok("A uses what you look at", room.parts.shut.on != on, me.target)
	var steps: int = x.air.steps
	clear_start()
	await frames(3)
	press(KEY_W, true)
	await wait(1.2)
	press(KEY_W, false)
	ok("footsteps on the boards", x.air.steps > steps and x.air.step.stream != null, x.air.steps - steps)
	room.together.bed_say = 999.0
	room.together.bed_kiss = 999.0
	room.together.in_bed = true
	await frames(3)
	var night: String = x.music.piece
	room.together.in_bed = false
	await frames(3)
	ok("the bed has its own music", night == "night" and x.music.piece == "wrenhaven")

func _room_save() -> void:
	var me = room.player
	clear_start()
	me.pitch = 0.2
	await frames(4)
	var spot: Vector2 = me.pos
	var yaw: float = me.yaw
	room.flip("desk")
	var desk: bool = room.parts.desk.on
	room.together.violet = true
	var sky = room.get_node("Sky")
	await tap(KEY_H)
	sky.set_tod(2)
	sky.set_rain(2)
	var hour: float = sky.hour
	var f := ConfigFile.new()
	x.keep.snapshot(f)
	var text := f.encode_to_text()
	sky.recall(3.0, 0, true)
	room.flip("desk")
	room.together.violet = false
	me.pos = spot + Vector2(-0.5, 0.2)
	me.yaw = 0.0
	me.pitch = 0.0
	var g := ConfigFile.new()
	g.parse(text)
	x.keep.restore(g, false)
	ok("furniture comes back", room.parts.desk.on == desk and room.parts.desk.t == (1.0 if desk else 0.0))
	var hands = room.player.hands
	var hearth: Dictionary = g.get_value("circle", "hearth")
	ok("candles and stove are written down", hearth.candles.size() == hands.fire.CANDLES.size() and hearth.stove == hands.fire.target)
	var bench: bool = g.get_value("circle", "bench")
	hands.cozy.bench.on = not bench
	x.keep.restore(g, false)
	ok("the reading bench comes back", hands.cozy.bench.on == bench)
	ok("the violet is still in your hand", room.together.violet)
	ok("the hour and the weather come back", is_equal_approx(sky.hour, hour) and sky.rain == 2 and not sky.run and sky.tod == 2 and sky.rain_level == sky.RAIN[2], [sky.hour, sky.rain, sky.run])
	ok("coming through a door leaves you at the door", me.pos.distance_to(spot) > 0.4)
	x.keep.restore(g, true)
	ok("a new visit puts you where you were", me.pos.distance_to(spot) < 0.05 and is_equal_approx(me.yaw, yaw) and is_equal_approx(me.pitch, 0.2), [me.pos, spot])
	room.together.back_at = spot + Vector2(0.1, 0.0)
	room.together.in_bed = true
	var in_bed := ConfigFile.new()
	x.keep.snapshot(in_bed)
	room.together.in_bed = false
	ok("in bed, the spot beside it is kept", in_bed.get_value("circle", "pos").is_equal_approx(spot + Vector2(0.1, 0.0)))

# FWI-97: one subtitle style, a colour for the speaker, your size, and off people's faces
func _subtitles(bath: bool) -> void:
	var subs = x.get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("subtitles.gd"))[0]
	var l: Label = room.use.note if bath else room.together.say_label
	var say := func(text: String):
		if bath:
			room.use._note(text, 60.0)
		else:
			l.text = text
	# look away from everyone: the line sits low
	var cam := get_viewport().get_camera_3d()
	var who: Node3D = room.folk["elenwe"] if bath else room.folk.figures.elenwe.node
	say.call("Elenwë: The kettle has only just boiled, and the rain is not going anywhere.")
	await frames(4)
	var screen: Vector2 = get_viewport().get_visible_rect().size
	ok("lines have a backing", l.get_theme_stylebox("normal") == subs.box and subs.box.bg_color.a > 0.4)
	ok("the backing hugs the words, on screen", l.visible and l.size.x < screen.x * 0.85 and l.position.x >= 0.0 and l.get_rect().end.y <= screen.y, l.get_rect())
	ok("her colour", l.get_theme_color("font_color") == subs.WHO["Elenwë"])
	say.call("Juniper:  Tea?")
	await frames(4)
	ok("and hers", l.get_theme_color("font_color") == subs.WHO["Juniper"])
	var size := l.get_theme_font_size("font_size")
	var tall := l.size.y
	Settings.put("text", 1.5)
	await frames(4)
	ok("the size setting", l.get_theme_font_size("font_size") == roundi(size * 1.5) and l.size.y > tall, [size, l.get_theme_font_size("font_size")])
	Settings.put("text", 1.0)
	# a close-up with her face where the line would be
	var skel: Skeleton3D = Folk._find_skel(who)
	var head: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")).origin + Vector3.UP * 0.07
	var close := Camera3D.new()
	close.fov = 45
	room.add_child(close)
	var ahead: Vector3 = -who.global_basis.z.normalized()
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var eye := head + ahead * 0.55
	# aimed above her, so that her face is low on the screen
	close.look_at_from_position(eye, head + Vector3.UP * 0.55 * tan(deg_to_rad(close.fov * 0.27)))
	close.current = true
	await frames(6)
	var seen: Array = subs.faces()
	var over: float = subs.covered([l.get_rect()], seen)
	ok("in a close-up the line keeps off her face", not seen.is_empty() and subs.top and over == 0.0 and l.position.y < screen.y * 0.4, [seen, l.get_rect()])
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://shots/subtitle_%s.png" % ("bath" if bath else "room"))
	close.queue_free()
	cam.current = true
	say.call("")
	await frames(3)
	ok("no words, no box", not l.visible)

# FWI-115: with a controller, the typing choices say a keyboard is needed
func _typing() -> void:
	var them = room.together
	await click(JOY_BUTTON_LEFT_STICK)
	them.choose("", [["Say something…", "type"], ["That's all for now", "bye"]])
	await frames(4)
	ok("a pad is told typing needs a keyboard", them.menu_items[0][0].text.ends_with(x.pad.NEEDS) and not them.menu_items[1][0].text.ends_with(x.pad.NEEDS), them.menu_items[0][0].text)
	await click(JOY_BUTTON_DPAD_DOWN)
	await click(JOY_BUTTON_A)
	ok("and can pick another choice", not them.menu_open)
	them.entry.placeholder_text = "Your name"
	them.entry.visible = true
	await frames(4)
	ok("the box says so too", them.entry.placeholder_text.begins_with(x.pad.BOX), them.entry.placeholder_text)
	them.entry.visible = false

# FWI-108: the pipe's choices, and keeping the room while a ritual is on
func _pipe_menu() -> void:
	var p = room.pipe_ritual
	var m = p.get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("pipe_menu.gd"))[0]
	p.start()
	await frames(4)
	ok("the first plant is marked", p.step == "pick" and m.index == 0 and p.list.get_child(0).modulate == m.MARKED, m.index)
	await tap(KEY_S)
	await tap(KEY_E)
	ok("S walks the choices and E takes one", p.herbs == [p.data.order[1]], p.herbs)
	await tap(KEY_ENTER)
	ok("Enter takes the marked one", p.step == "grind", [p.step, p.herbs])
	await tap(KEY_ESCAPE)
	ok("Esc goes back one step, keeping the pipe out", p.active and p.step == "pick" and p.herbs.is_empty() and not x.menu.open, [p.step, p.herbs])
	await tap(KEY_ESCAPE)
	ok("at the start it asks before ending", p.active and m.asking and m.index == 0, p.hint.text)
	await tap(KEY_E)
	ok("keeping on is the first answer", p.active and not m.asking and p.step == "pick")
	await tap(KEY_1)
	await tap(KEY_1)
	await click(JOY_BUTTON_A)
	p._step("pinch")
	await frames(3)
	ok("at the tray nothing is marked, so E works the tray", m.index == -1, m.index)
	await tap(KEY_E)
	ok("a pinch", p.pinches == 1, p.pinches)
	p._step("smoke")
	await frames(3)
	await tap(KEY_ESCAPE)
	ok("a lit bowl is not lost by one Esc", p.active and m.asking)
	await tap(KEY_BACKSPACE)
	ok("Backspace is ignored during the ritual", p.active and room.is_inside_tree())
	await click(JOY_BUTTON_B)
	ok("B answers no", p.active and not m.asking)
	await tap(KEY_ESCAPE)
	await tap(KEY_S)
	await tap(KEY_E)
	ok("and yes sets it all down", not p.active and not room.use.locked)
	room.wash.on = true
	await tap(KEY_BACKSPACE)
	await wait(0.3)
	ok("Backspace is ignored during the wash", room.is_inside_tree())
	room.wash.on = false

func _bath_save() -> void:
	clear_start()
	await frames(4)
	var spot: Vector2 = room.pos
	var yaw: float = room.yaw
	var f := ConfigFile.new()
	x.keep.snapshot(f)
	room.pos = spot + Vector2(0.0, -0.6)
	room.yaw = 0.0
	var g := ConfigFile.new()
	g.parse(f.encode_to_text())
	x.keep.restore(g, true)
	ok("a new visit puts you where you were", room.pos.distance_to(spot) < 0.05 and is_equal_approx(room.yaw, yaw) and g.get_value("game", "scene") == x.keep.BATH, [room.pos, spot])
	room.use.locked = true
	var busy := ConfigFile.new()
	x.keep.snapshot(busy)
	room.use.locked = false
	ok("the middle of a wash is not saved as a spot", not busy.has_section_key("bath", "pos"))
