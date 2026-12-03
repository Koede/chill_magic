extends SceneTree
## The sound of every room (FWI-82, FWI-254): each recording named in the scripts and the rooms' data is there and not
## empty, every player is on a bus that exists and answers to the settings, every room in every mood has its bed and
## does not clip, footsteps fall, and a door neither cuts a sound off nor starts one over.
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/audio_check.gd -- --audiotest [--only=greenhouse,doors]
## Headless: it checks what plays, where and how loud on the buses. It cannot judge how anything sounds.

const ROOMS := {"main": "res://main.tscn", "bath": "res://scenes/bath.tscn"}
## what the web rooms play -> the recording here ("" made in code), or why it is not here yet
const WEB := {"rain on the window": "rain_window_steady.ogg", "rain on the roof": "rain_roof_slate_steady.ogg", "rain on glass": "wings/rain/rain_greenhouse_glass.ogg",
	"thunder": "wings/weather/thunder_mid.ogg", "storm wind": "wind_storm.ogg", "fire": "fire_small.ogg", "clock tick": "clock_tick.ogg", "door": "door_creak_open.ogg",
	"tea pour": "tea_pour.ogg", "kettle": "kettle_boil_whistle.ogg", "pipe": "pipe_puff.ogg", "match": "match_strike.ogg", "page turn": "wings/paper/page_turn_1.ogg",
	"sea": "sea_surf_distant.ogg", "owl": "owl_hoot_distant.ogg", "foghorn": "foghorn_distant.ogg", "cloth": "cloth_blanket_1.ogg"}
const WEB_MISSING := {"Rain on Slate (the rain music)": "only three of the four pieces are ported", "gravel, moss and metal footsteps": "no recordings; rug and fir stand in",
	"voice clips": "companions have small notes instead"}

var bad := 0
var only := PackedStringArray()

func _initialize() -> void:
	_run.call_deferred()

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	if not good:
		bad += 1

# the mixer runs on the clock, the game flat out: this keeps the two together
func real(secs: float) -> void:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < until:
		OS.delay_msec(12)
		await process_frame

func frames(n: int) -> void:
	for i in n:
		await process_frame

func wants(part: String) -> bool:
	return only.is_empty() or part in only

func players() -> Array:
	return current_scene.find_children("*", "AudioStreamPlayer", true, false) + current_scene.find_children("*", "AudioStreamPlayer3D", true, false)

func name_of(p) -> String:
	return p.stream.resource_path.get_file() if p.stream != null else "(no stream)"

func looping(s: AudioStream) -> bool:
	return s != null and (s.get("loop") == true or (s is AudioStreamWAV and s.loop_mode != AudioStreamWAV.LOOP_DISABLED))

func find_script(n: Node, file: String) -> Node:
	if n.get_script() != null and n.get_script().resource_path.get_file() == file:
		return n
	for c in n.get_children():
		var f := find_script(c, file)
		if f != null:
			return f
	return null

func open(path: String) -> void:
	change_scene_to_file(path)
	await frames(3)
	while current_scene == null:
		await process_frame
	await real(1.6)

# ---------------------------------------------------------------- the files
func _files() -> void:
	var count := 0
	var dirs := ["res://audio"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".ogg"):
				continue
			count += 1
			var s: AudioStream = load(d + "/" + f)
			if s == null or s.get_length() < 0.05 or not FileAccess.file_exists(d + "/" + f + ".import"):
				ok("%s loads and is not empty" % f, false)
	ok("every recording in audio/ loads, is imported and is not empty", count > 60, "%d files" % count)
	# named in the scripts: a whole path, a file handed to a room's sound(), or a wing's sfx()
	var named := {}
	var buses := {}
	var whole := RegEx.create_from_string("\"res://audio/([^\"%]+\\.ogg)\"")
	var part := RegEx.create_from_string("(?:sound|_loop)\\(\"([^\"%]+\\.ogg)\"")
	var bare := RegEx.create_from_string("_sound\\(\"([a-z_0-9]+)\"")
	var sfx := RegEx.create_from_string("sfx(?:\\.bind)?\\(\"([a-z_0-9/]+[a-z0-9])\", ?(\\d+)")
	var bus := RegEx.create_from_string("bus = &\"(\\w+)\"")
	var own := RegEx.create_from_string("set_bus_name\\(\\w+, \"(\\w+)\"")
	var made := []
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd") or f.ends_with("_check.gd"):
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + f)
		for r in [whole, part]:
			for m in r.search_all(text):
				named["res://audio/" + m.get_string(1)] = f
		if f == "pipe_ritual.gd":
			for m in bare.search_all(text):
				named["res://audio/%s.ogg" % m.get_string(1)] = f
		for m in sfx.search_all(text):
			_sfx(named, m.get_string(1), int(m.get_string(2)), f)
		for m in bus.search_all(text):
			buses[m.get_string(1)] = f
		for m in own.search_all(text):      # a room's own, made as it opens: there while you are in it (_routed)
			made.append(m.get_string(1))
	var wing = load("res://scripts/wing.gd")
	for id in wing.AMBIENT:
		for mood in wing.AMBIENT[id]:
			for e in wing.AMBIENT[id][mood]:
				named[wing.wing_sound(e[0])] = "wing.gd AMBIENT " + id
	for id in wing.STEPS:
		for i in wing.STEPS[id][1]:
			named[wing.wing_sound(wing.STEPS[id][0] % (i + 1))] = "wing.gd STEPS " + id
	var air = load("res://scripts/room_air.gd")
	for f in air.FILES.values():
		named[f] = "room_air.gd"
	for n in air.NOW_AND_THEN:
		named["res://audio/%s.ogg" % n] = "room_air.gd"
	for n in ["near", "mid", "far"]:
		named["res://audio/wings/weather/thunder_%s.ogg" % n] = "sky.gd"
	for kind in ["drizzle", "steady", "storm"]:
		named["res://audio/wings/rain/rain_window_%s.ogg" % kind] = "sky.gd"
	for surface in ["fir", "rug"]:
		for i in range(1, 5):
			named["res://audio/footstep_%s_%d.ogg" % [surface, i]] = "room_air.gd"
	for id in wing.ROOMS:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://model/wings/%s.json" % id))
		if data != null:
			_data(named, data, id + ".json")
	var lost: Array = named.keys().filter(func(p): return not ResourceLoader.exists(p))
	ok("every recording the scripts and rooms name is there", named.size() > 60 and lost.is_empty(), "%d named, missing %s" % [named.size(), lost.map(func(p): return [p, named[p]])])
	var none: Array = buses.keys().filter(func(b): return AudioServer.get_bus_index(b) < 0 and not b in made)
	ok("every bus the scripts name exists", buses.size() > 1 and none.is_empty(), [buses.keys(), none])
	for what in WEB:
		ok("web sound: " + what, ResourceLoader.exists("res://audio/" + WEB[what]))
	for what in WEB_MISSING:
		print("SKIP web sound: %s  %s (FWI-49)" % [what, WEB_MISSING[what]])
	for kind in ["bubble", "drip", "bird", "frog", "chime", "gust", "splash"]:
		var s: AudioStreamWAV = air.stream(kind)
		var top := 0
		for i in s.data.size() / 2:
			top = maxi(top, absi(s.data.decode_s16(i * 2)))
		ok("made sound %s is heard and does not clip" % kind, top > 1500 and top < 32000, [top, s.get_length()])

func _sfx(named: Dictionary, file: String, variants: int, where: String) -> void:
	var wing = load("res://scripts/wing.gd")
	if variants == 0:
		named[wing.wing_sound(file)] = where
	for i in variants:
		named[wing.wing_sound(file.left(-1) + str(i + 1))] = where

func _data(named: Dictionary, x, where: String) -> void:
	if x is Dictionary:
		if x.get("type") == "sfx":
			_sfx(named, x.name, int(x.get("variants", 0)), where)
		for v in x.values():
			_data(named, v, where)
	elif x is Array:
		for v in x:
			_data(named, v, where)

# ---------------------------------------------------------------- the buses and the settings
func _buses() -> void:
	var settings = root.get_node("Settings")
	for n in ["Music", "Ambience", "Effects", "Crossing"]:
		var i := AudioServer.get_bus_index(n)
		ok("bus %s goes to Master, not muted, between -6 and 0 dB" % n, i > 0 and AudioServer.get_bus_send(i) == &"Master" and not AudioServer.is_bus_mute(i) and AudioServer.get_bus_volume_db(i) <= 0.0 and AudioServer.get_bus_volume_db(i) >= -6.0, AudioServer.get_bus_volume_db(i) if i > 0 else "missing")
	var was = settings.values.ambience
	settings.put("ambience", 0.0)
	ok("rain and rooms turned off silences the room and what crosses a door", AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Crossing")))
	settings.put("ambience", 0.5)
	ok("and half is half on both", absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Crossing")) - linear_to_db(0.5)) < 0.01 and absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience")) - linear_to_db(0.5)) < 0.01)
	settings.put("ambience", was)
	ok("thunder, wind and rattling windows are the room's air", settings.bus_for("a/thunder_near.ogg") == "Ambience" and settings.bus_for("a/wind_storm.ogg") == "Ambience" and settings.bus_for("a/window_rattle_gust.ogg") == "Ambience")

# ---------------------------------------------------------------- the rooms
# loudness over some real seconds: bus -> [rms dB, peak dB]
var caps := {}
func listen(secs: float) -> Dictionary:
	var sums := {}
	for n in caps:
		caps[n].clear_buffer()
		sums[n] = [0.0, 0, 0.0]
	var until := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < until:
		OS.delay_msec(12)
		await process_frame
		for n in caps:
			for v in caps[n].get_buffer(caps[n].get_frames_available()):
				sums[n][0] += (v.x * v.x + v.y * v.y) * 0.5
				sums[n][1] += 1
				sums[n][2] = maxf(sums[n][2], maxf(absf(v.x), absf(v.y)))
	var out := {}
	for n in caps:
		out[n] = [snappedf(linear_to_db(sqrt(sums[n][0] / maxi(1, sums[n][1]))), 0.1), snappedf(linear_to_db(maxf(sums[n][2], 0.000001)), 0.1)]
	return out

func _level(what: String) -> void:
	var got := await listen(2.0)
	print("LEVEL %s: music rms/peak %s, ambience rms/peak %s" % [what, got.Music, got.Ambience])
	ok(what + ": the room's air is heard and does not clip", got.Ambience[0] > -48.0 and got.Ambience[1] < -1.0 and db_to_linear(got.Ambience[1]) + db_to_linear(got.Music[1]) < 1.0, got)

func _routed(room: String) -> void:
	var all := players()
	var lost: Array = all.filter(func(p): return p.bus == &"Master" or AudioServer.get_bus_index(p.bus) < 0)
	ok(room + ": every player is on a bus that exists, none straight to Master", all.size() > 1 and lost.is_empty(), "%d players, %s" % [all.size(), lost.map(name_of)])
	var loops: Array = all.filter(func(p): return looping(p.stream) and p.playing and not p.stream_paused)
	var apart := range(AudioServer.bus_count).filter(func(i): return i > 0 and not AudioServer.get_bus_send(i) in [&"Master", &"Ambience", &"Effects", &"Music"])
	ok(room + ": every bus leads to one the settings turn", apart.is_empty(), apart)
	ok(room + ": it has a bed that plays", loops.size() > 0, loops.map(func(p): return "%s %.0f" % [name_of(p), p.volume_db]))
	var music := find_script(current_scene, "music.gd")
	ok(room + ": it has music on the music bus", music != null and music.player.playing and music.player.bus == &"Music" and music.piece != "", music.piece if music else "none")

func _main() -> void:
	await open(ROOMS.main)
	var room = current_scene
	var sky = room.get_node("Sky")
	sky.run = false
	sky.set_process(false)
	await real(0.5)
	_routed("circle room")
	await _level("circle room, steady rain")
	sky.set_process(true)
	sky.set_rain(2)
	sky.snap()
	await frames(3)
	var rain: Array = players().filter(func(p): return name_of(p).begins_with("rain_") and p.playing and not p.stream_paused)
	ok("a storm sounds like a storm at every window and roof, the kitchen's too", rain.size() >= 3 and rain.all(func(p): return name_of(p).ends_with("storm.ogg") and p.bus == &"Ambience"), rain.map(func(p): return "%s %.0f" % [name_of(p), p.volume_db]))
	var bay: Array = players().filter(func(p): return p.stream is AudioStreamOggVorbis and p.stream.loop and p.playing and not p.stream_paused and p.bus != &"Ambience")
	ok("no loop of the room's air is on another bus", bay.is_empty(), bay.map(name_of))
	sky.set_process(false)
	await real(0.4)
	await _level("circle room, storm")
	sky.set_process(true)
	sky.set_rain(1)
	sky.snap()
	await frames(3)
	sky.set_process(false)
	await real(0.4)
	# recordings' own mean levels: slates -16, window -25 dB
	var settings = root.get_node("Settings")
	var roof: Array = players().filter(func(p): return name_of(p) == "rain_roof_slate_steady.ogg" and p.playing and not p.stream_paused)
	var panes: Array = players().filter(func(p): return name_of(p) == "rain_window_steady.ogg" and p.playing and not p.stream_paused)
	ok("under the roof, the rain on the slates is louder than on the windows", roof.size() == 1 and panes.size() >= 2 and panes.all(func(p): return settings.heard(p) - 25.0 < roof[0].volume_db - 16.0), panes.map(func(p): return settings.heard(p)))
	var h = room.player.hands
	if room.player.bubble != null:
		ok("the stove, kettle and tea sounds come from the kitchen upstairs", h.fire.STOVE.y > 0.6 and h.fire.KETTLE.y > 0.9 and h.cozy.TEA_AT.y > 0.3 and h.fire.fire_sound != null and h.fire.fire_sound.global_position.distance_to(h.fire.STOVE) < 0.3, [h.fire.STOVE, h.fire.KETTLE, h.cozy.TEA_AT])
	var air := find_script(room, "room_air.gd")
	h.fire.target = 1.0
	h.fire.level = 1.0
	await real(0.3)
	ok("the lit stove and the downstairs fire are as loud as each other close by", air.hearth == null or (h.fire.fire_sound.playing and absf(h.fire.fire_sound.volume_db - air.hearth.volume_db) < 2.0), [h.fire.fire_sound.volume_db, air.hearth.volume_db if air.hearth else 0.0])
	await _steps(room.player, air, "circle room")

func _steps(who: Node, air: Node, room: String) -> void:
	var before: int = air.steps
	var from: Vector2 = who.pos
	for i in 12:
		who.pos = from + Vector2(0.08, 0) * (i % 2)      # to and fro on the spot: nothing to bump into
		await frames(2)
	for i in 12:
		air.last = who.pos - Vector2(0.15, 0)
		await frames(1)
	who.pos = from
	ok(room + ": footsteps fall as you walk", air.steps > before and air.step.bus == &"Effects", [before, air.steps, name_of(air.step)])

## the library's top floor beyond the tower's blue door (scripts/castle_run.gd)
func _hallway() -> void:
	await open(ROOMS.main)
	var room = current_scene
	var sky = room.get_node("Sky")
	sky.run = false
	var run = room.player.run
	for rain in [1, 2]:
		sky.set_rain(rain)
		sky.snap()
		for u in [3.0, 15.0]:
			room.player.pos = run.plan(u, 1.0)
			room.player.floor_y = run.floor_y
			await real(1.0)
			await _level("tower hallway %s, %s" % ["at the rail" if u < 10.0 else "by the window seat", sky.RAIN_NAMES[rain]])
	_routed("tower hallway")
	await _steps(room.player, find_script(room, "room_air.gd"), "tower hallway")
	var air := find_script(room, "room_air.gd")
	ok("tower hallway: the steps are boards", name_of(air.step).begins_with("footstep_fir"), name_of(air.step))

func _bath() -> void:
	await open(ROOMS.bath)
	var b = current_scene
	await real(0.5)
	_routed("bath")
	await _level("bath")
	ok("bath: no roof overhead, no rain on slates", players().all(func(p): return not name_of(p).begins_with("rain_roof")))
	var air := find_script(b, "room_air.gd")
	await _steps(b, air, "bath")
	ok("bath: the steps are stone", name_of(air.step).begins_with("footstep_stone"), name_of(air.step))
	var sound = b.sound
	sound.cue("giggle", "elenwe")
	await real(0.3)
	ok("bath: Elenwë giggles", sound.voice.giggles == 1 and sound.voice.blips > 0, sound.voice.blips)
	for c in [["splash", ""], ["chime", ""], ["tap", "creak"], ["tap", "clank"], ["file", "tea/cup_clink_"]]:
		var n: int = sound.get_child_count()
		sound.last_soft.clear()
		sound.cue(c[0], c[1])
		ok("bath: the wash's %s %s is heard" % c, sound.get_child_count() > n)
	var blips: int = sound.voice.blips
	b.use._note("Elenwë: The lanterns have been lit an hour.")
	await real(0.5)
	ok("bath: she has a voice", sound.voice.blips > blips, sound.voice.blips)

func _tap(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)

func _wing(id: String) -> void:
	await open("res://scenes/wings/%s.tscn" % id)
	var room = current_scene
	_routed(id)
	var slates: bool = room.AMBIENT.get(id, {}).values().any(func(l): return l.any(func(e): return e[0].contains("rain_roof")))
	ok(id + ": rain on a roof only where there is one overhead", slates == (id == "observatory"))
	ok(id + ": it has the sounds of its own floor", room.STEPS.has(id))
	await _tap(KEY_M)
	var quiet := AudioServer.is_bus_mute(0)
	await _tap(KEY_M)
	ok(id + ": M turns the sound off and on", quiet and not AudioServer.is_bus_mute(0))
	var was := {}
	for i in room.data.moods.size():
		for b in room.air.beds:
			was[b[1]] = b[0]
		room.set_mood(i, true)
		var again: Array = room.air.beds.filter(func(b): return was.has(b[1]) and is_instance_valid(was[b[1]]) and not was[b[1]].is_queued_for_deletion() and was[b[1]] != b[0])
		ok("%s, %s: has a bed, and none is started over" % [id, room.data.moods[i].id], room.air.beds.size() > 0 and again.is_empty(), room.air.beds.map(func(b): return b[1].get_file()))
		was.clear()
		room.set_mood(i, true)
		await real(1.4)
		await _level("%s, %s" % [id, room.data.moods[i].id])
	var air = room.air
	for k in air.due.size():
		for m in room.data.moods.size():
			room.set_mood(m, true)
			air.due[k] = 0.0
			await frames(2)
	if id == "garden":
		for m in ["time_day", "rain_storm"]:
			room.set_mood(range(room.data.moods.size()).filter(func(i): return room.data.moods[i].id == m)[0], true)
		await real(0.2)
		var had: int = air.heard.get("bird", 0)
		air.due[0] = 0.0
		await frames(3)
		ok("garden: no bird sings in a storm, and the music is the rain's", air.heard.get("bird", 0) == had and find_script(room, "music.gd").piece == "night" and room.air.beds.any(func(b): return b[1].ends_with("rain_ambient_storm.ogg")), find_script(room, "music.gd").piece)
		room.set_mood(range(room.data.moods.size()).filter(func(i): return room.data.moods[i].id == "time_night")[0], true)
		await real(0.2)
		ok("garden: choosing an hour keeps the storm's sound", room.air.beds.any(func(b): return b[1].ends_with("rain_ambient_storm.ogg")))
	var kinds: Array = air.EVENTS.get(id, []).map(func(e): return e[0])
	ok(id + ": each of its now-and-then sounds is heard", kinds.all(func(k): return air.heard.get(k, 0) > 0), air.heard)

# ---------------------------------------------------------------- through the doors
func _door(to: String) -> void:
	var settings = root.get_node("Settings")
	var loading = root.get_node("Loading")
	var cam_heard: Array = players().filter(func(p): return p.playing and not p.stream_paused and looping(p.stream) and settings.heard(p) > -55.0)
	var one := AudioStreamPlayer.new()
	one.stream = load("res://audio/beam_creak_1.ogg")
	current_scene.add_child(one)
	one.play()
	await real(0.2)
	settings.door_at = -100000
	loading.go(to)
	await frames(3)
	var gone: Array = settings.get_children().filter(func(c): return c is AudioStreamPlayer)
	ok("door to %s: what you hear goes with you" % to.get_file(), settings.carried.size() >= cam_heard.size() and cam_heard.size() > 0, [cam_heard.map(name_of), gone.map(name_of)])
	ok("door to %s: a short sound is not cut off, and the door is heard" % to.get_file(), gone.any(func(c): return name_of(c) == "beam_creak_1.ogg" and c.playing) and gone.any(func(c): return name_of(c) == "door_creak_open.ogg" and c.playing))
	while loading.showing:
		OS.delay_msec(8)
		await process_frame
	await real(2.0)
	ok("door to %s: the new room has come up and the old one has gone" % to.get_file(), settings.carried.is_empty() and absf(settings.faders.Ambience.volume_db) < 0.1 and absf(settings.faders.Music.volume_db) < 0.1 and current_scene.scene_file_path == to, [settings.faders.Ambience.volume_db, current_scene.scene_file_path])
	var off := []
	for p in players():
		if looping(p.stream) and p.playing and not p.stream_paused and p.stream is AudioStreamOggVorbis and p.stream.resource_path.get_file() != "fire_small.ogg" and p.bus == &"Ambience":
			var l: float = p.stream.get_length()
			var d := absf(p.get_playback_position() - settings.clock_at(p.stream))
			if minf(d, l - d) > 0.6:
				off.append([name_of(p), snappedf(d, 0.01)])
	ok("door to %s: the recordings go on from where they are, none starts over" % to.get_file(), off.is_empty(), off)

func _doors() -> void:
	await open("res://scenes/wings/observatory.tscn")
	for to in ["res://scenes/wings/potion-lab.tscn", ROOMS.main, ROOMS.bath]:
		await _door(to)

func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	for n in ["Music", "Ambience"]:      # after the room fades, before the settings
		var c := AudioEffectCapture.new()
		c.buffer_length = 0.5
		AudioServer.add_bus_effect(AudioServer.get_bus_index(n), c)
		caps[n] = c
	await frames(2)
	if wants("files"):
		_files()
	if wants("buses"):
		_buses()
	if wants("main"):
		await _main()
	if wants("hallway"):
		await _hallway()
	if wants("bath"):
		await _bath()
	for id in load("res://scripts/wing.gd").ROOMS:
		if wants(id):
			await _wing(id)
	if wants("doors"):
		await _doors()
	print("AUDIO CHECK DONE, failures: ", bad)
	quit(1 if bad > 0 else 0)
