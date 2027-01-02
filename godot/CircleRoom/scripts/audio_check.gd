extends SceneTree
## The sound of every room (FWI-82, FWI-254): each recording named in the scripts and the rooms' data is there and not
## empty, every player is on a bus that exists and answers to the settings, every room in every mood has its bed and
## does not clip, footsteps fall on the floor that is under you, each room has its echo, the four pieces of music play,
## and a door neither cuts a sound off nor starts one over.
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/audio_check.gd -- --audiotest [--only=greenhouse,doors]
## Headless: it checks what plays, where and how loud on the buses. It cannot judge how anything sounds.

const ROOMS := {"main": "res://main.tscn", "bath": "res://scenes/bath.tscn"}
## what the web rooms play -> the recording here ("" made in code), or why it is not here yet
## the rooms with slates overhead: the observatory, and the third floor under the roof (the attic, the library's top balcony and its restricted section; design bible, the castle)
const ROOF_OVERHEAD := ["observatory", "attic", "library-balcony", "library-restricted"]
const WEB := {"rain on the window": "rain_window_steady.ogg", "rain on the roof": "rain_roof_slate_steady.ogg", "rain on glass": "wings/rain/rain_greenhouse_glass.ogg",
	"thunder": "wings/weather/thunder_mid.ogg", "storm wind": "wind_storm.ogg", "fire": "fire_small.ogg", "clock tick": "clock_tick.ogg", "door": "door_creak_open.ogg",
	"tea pour": "tea_pour.ogg", "kettle": "kettle_boil_whistle.ogg", "pipe": "pipe_puff.ogg", "match": "match_strike.ogg", "page turn": "wings/paper/page_turn_1.ogg",
	"sea": "sea_surf_distant.ogg", "owl": "owl_hoot_distant.ogg", "foghorn": "foghorn_distant.ogg", "cloth": "cloth_blanket_1.ogg"}
const WEB_MISSING := {"voice clips": "companions have small notes instead", "murmur of voices, leaves, simmer and water beds": "the recordings and the calls stand alone"}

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
	for kind in ["bubble", "drip", "bird", "frog", "chime", "gust", "splash", "thud", "scrape", "candle", "hum82", "hum196", "chatter1", "chatter2", "chatter3"]:
		var s: AudioStreamWAV = air.stream(kind)
		var top := 0
		for i in s.data.size() / 2:
			top = maxi(top, absi(s.data.decode_s16(i * 2)))
		ok("made sound %s is heard and does not clip" % kind, top > 1500 and top < 32000, [top, s.get_length()])
	# the echo grows with the room: the same walls ring longer, wetter and later in a 22 m hall with a 7 m ceiling than in a small alcove
	for kind in air.ECHOES:
		var hall: Array = air.sized(air.ECHOES[kind], Vector3(22.1, 7.0, 6.6))
		var nook: Array = air.sized(air.ECHOES[kind], Vector3(6.0, 3.6, 6.0))
		ok("echo %s grows with the room" % kind, hall[0] >= nook[0] and hall[2] >= nook[2] and hall[3] > nook[3] and hall[0] <= 0.98 and hall[2] <= 0.4 and hall[3] <= 90.0, [nook, hall])
	ok("an echo for no known size is the preset as it stands", air.sized(air.ECHOES.hall, Vector3.ZERO) == air.ECHOES.hall)
	for id in load("res://scripts/wing.gd").ROOMS:
		var plan: Dictionary = load("res://scripts/castle.gd").room(id)      # (the web rooms with no size in it keep the preset as it stands)
		ok(id + ": it has an echo, and a real size to scale it by where the plan gives one", air.ECHOES.has(air.ECHO_OF.get(id, "room")) and plan.get("size", [0, 0, 0]).size() == 3)
	for surface in air.SURFACES.keys() + ["splash"]:
		var levels := []
		var good := true
		for k in 4:
			var w: AudioStreamWAV = air.footstep(surface, k)
			var top := 0
			var loud := 0.0      # the loudest tenth of a second
			var sum := 0.0
			var n := w.data.size() / 2
			for i in n:
				var v := w.data.decode_s16(i * 2) / 32768.0
				top = maxi(top, absi(w.data.decode_s16(i * 2)))
				sum += v * v
				if i >= 2205:
					var out := w.data.decode_s16((i - 2205) * 2) / 32768.0
					sum -= out * out
				loud = maxf(loud, sum / 2205.0)
			var tail := 0
			for i in range(n - 20, n):
				tail = maxi(tail, absi(w.data.decode_s16(i * 2)))
			levels.append([snappedf(linear_to_db(top / 32768.0), 0.1), snappedf(linear_to_db(sqrt(loud)), 0.1)])
			good = good and top > 5000 and top < 32000 and tail < 4000
		ok("made step on %s: four of them, none clips or ends in a click" % surface, good, "peak, loudest 100 ms (dB): %s" % [levels])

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
	_echoed("circle room", "snug", "circle", false)      # (its style, star-glass, sets its echo)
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
	_echoed("tower hallway", "stone")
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
	ok("bath: and wet, with the water over them", air.under == "wetstone" and air.water.stream != null and air.water.bus == &"Effects", air.under)
	_echoed("bath", "room", "bath", false)      # (crystal-cave)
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
	_echoed(id, load("res://scripts/room_air.gd").ECHO_OF[id], id)
	var slates: bool = room.AMBIENT.get(id, {}).values().any(func(l): return l.any(func(e): return e[0].contains("rain_roof")))
	ok(id + ": rain on a roof only where there is one overhead", slates == (id in ROOF_OVERHEAD))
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
		if room.data.moods.is_empty():      # a room with no moods (the little rooms, the labyrinth's walks): once, as it is
			air.due[k] = 0.0
			await frames(2)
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
		ok("garden: no bird sings in a storm, and the music is the rain's", air.heard.get("bird", 0) == had and find_script(room, "music.gd").piece == "rain" and room.air.beds.any(func(b): return b[1].ends_with("rain_ambient_storm.ogg")), find_script(room, "music.gd").piece)
		room.set_mood(range(room.data.moods.size()).filter(func(i): return room.data.moods[i].id == "time_night")[0], true)
		await real(0.2)
		ok("garden: choosing an hour keeps the storm's sound", room.air.beds.any(func(b): return b[1].ends_with("rain_ambient_storm.ogg")))
	var kinds: Array = air.EVENTS.get(id, []).map(func(e): return e[0])
	ok(id + ": each of its now-and-then sounds is heard", kinds.all(func(k): return air.heard.get(k, 0) > 0), air.heard)
	for e in air.MORE.get(id, []):
		ok(id + ": its own loop plays, " + e[0].get_file(), air.beds.any(func(b): return b[1] == e[0] and b[0].playing and b[0].bus == &"Ambience"), air.beds.map(func(b): return b[1].get_file()))
	if air.FIRE_AT.has(id):
		var me = room.player
		var fire_bed = null
		for i in room.data.moods.size():      # the lab's fire burns only while something brews or cools
			if room.data.moods[i].id in ["brewing", "cooling"]:
				room.set_mood(i, true)
				break
		await real(1.2)
		for b in air.beds:
			if b[1].get_file().begins_with("fire"):
				fire_bed = b[0]
		ok(id + ": its fire is a bed that works by distance", fire_bed != null and air.fire_db.has(fire_bed), air.fire_db.size())
		if fire_bed != null:
			var was_pos: Vector2 = me.pos
			me.pos = air.FIRE_AT[id] + Vector2(0.8, 0.0)
			await real(1.6)
			var near_db: float = fire_bed.volume_db
			me.pos = air.FIRE_AT[id] + Vector2(7.0, 0.0)
			await real(1.6)
			var far_db: float = fire_bed.volume_db
			ok(id + ": the fire crackles louder at the grate than across the room", near_db > far_db + 4.0 and near_db < 0.0, [near_db, far_db])
			ok(id + ": the fire's gain falls with distance and never runs away", air.fire_gain(0.0) <= 2.0 and air.fire_gain(0.5) > air.fire_gain(3.0) and air.fire_gain(3.0) > air.fire_gain(9.0) and air.fire_gain(99.0) >= 0.1)
			me.pos = was_pos
	var music := find_script(room, "music.gd")
	var pieces := {}
	for i in room.data.moods.size():
		room.set_mood(i, true)
		await frames(2)
		var m: String = room.data.moods[i].id
		var raining: bool = room.extra.weather in music.RAINY if id == "garden" else m in music.RAINY and id != "library"
		pieces[m] = [music.piece, raining]
	ok(id + ": \"Rain on Slate\" when it rains, and only then", pieces.values().all(func(p): return (p[0] == "rain") == p[1]), pieces)
	if id == "library":
		var me = room.player
		var was_at := [me.pos, me.level]
		me.level = 1
		me.pos = Vector2(10.5, 6.8)
		me.floor_y = me.height(me.pos)
		me._place()
		await real(0.3)
		ok("library: \"Lantern Light\" in the lantern nook", music.piece == "night", [music.piece, me.position])
		me.level = was_at[1]
		me.pos = was_at[0]
		me.floor_y = me.height(me.pos)
		me._place()
		await real(0.3)
		ok("library: and the main theme again outside it", music.piece == "wrenhaven", music.piece)
	if id == "garden":
		_floors(room)
		await _walk_on(room, Vector2(24.7, 9), PI / 2, ["gravel"])
		await _walk_on(room, Vector2(18, 5), PI / 2, ["grass"])
		await _walk_on(room, Vector2(9.75, 10.9), 2.84, ["moss"])
	elif id == "greenhouse":
		await _walk_on(room, Vector2(room.data.spawn.x, room.data.spawn.z), room.data.spawn.yaw, ["wetstone"])
	elif id == "observatory":
		var g = load("res://scripts/room_air.gd")
		ok("observatory: boards, the rug under the cushions and the brass in the floor", g.ground(id, Vector2(-3, 0.3)) == "" and g.ground(id, Vector2(-1, 1.5)) == "rug" and g.ground(id, Vector2(0, -2.33)) == "metal" and g.ground(id, Vector2(0, -3.0)) == "metal")
		var me = room.player      # the cushions fill the middle of the rug: an open spot of it, with room to take a step
		var spot := Vector2.INF
		var facing := 0.0
		for i in 400:
			var at: Vector2 = g.NEST + Vector2.from_angle(i * 0.7) * (0.4 + 1.4 * i / 400.0)
			for turn in 8:
				var ahead := Vector2(-sin(turn * PI / 4), -cos(turn * PI / 4))
				if spot == Vector2.INF and [0.0, 0.1, 0.2, 0.3, 0.4].all(func(d): var q: Vector2 = at + ahead * d; return me.cell(q.x, q.y, 0) and g.ground(id, q) == "rug"):
					spot = at
					facing = turn * PI / 4
		ok("observatory: there is open rug to walk on", spot != Vector2.INF, spot)
		if spot != Vector2.INF:
			await _walk_on(room, spot, facing, ["rug"])
		await _walk_on(room, Vector2(-3, 0.3), 0.0, ["", "metal"])
	else:
		ok(id + ": its steps are left to wing.gd and the room", load("res://scripts/room_air.gd").ground(id, Vector2(1, 1)) == "")

## room_id: a wing room, whose echo is its style's (or its kind's) made bigger or smaller for the room's real size
## room_id names the style whose echo the room has; a wing's is sized to the room, the circle room's and the bath's (their own scenes) are the style's as it stands
func _echoed(room: String, kind: String, room_id := "", sized := true) -> void:
	var bus := AudioServer.get_bus_index("Effects")
	var found := []
	for k in AudioServer.get_bus_effect_count(bus):
		var e := AudioServer.get_bus_effect(bus, k)
		if e is AudioEffectReverb:
			found.append(e)
	var air = load("res://scripts/room_air.gd")
	var want: Array = air.ECHOES[kind]
	if room_id != "":
		var plan: Array = load("res://scripts/castle.gd").room(room_id).get("size", [])
		var size := Vector3(float(plan[0]), float(plan[1]), float(plan[2])) if plan.size() == 3 else Vector3.ZERO
		var slug: String = load("res://scripts/style.gd").of(room_id)
		if slug != "":
			var r: Dictionary = load("res://scripts/style.gd").spec(slug).sound.reverb
			want = [float(r.room_size), float(r.damping), float(r.wet), want[3]]
		if sized:
			want = air.sized(want, size)
	ok(room + ": one echo on your steps, the " + kind + " one", found.size() == 1 and absf(found[0].room_size - want[0]) < 0.001 and absf(found[0].wet - want[2]) < 0.001, found.map(func(e): return [e.room_size, e.wet]))

# walk a little way from a spot and see what the steps fell on
func _walk_on(room: Node, at: Vector2, yaw: float, floors: Array) -> void:
	var me = room.player
	var air = room.air
	me.level = 0
	me.pos = at
	me.yaw = yaw
	me.floor_y = me.height(at)
	me.gait.phase = 0.95      # a foot about to land
	me._place()
	air.under = ""
	var before: int = air.steps
	var made_before := room.get_children().filter(func(c): return c is AudioStreamPlayer).size()
	var down := InputEventKey.new()
	down.physical_keycode = KEY_W
	down.keycode = KEY_W
	down.pressed = true
	Input.parse_input_event(down)
	for i in 400:
		await process_frame
		if air.steps > before or me.pos.distance_to(at) > 0.8:
			break
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)
	if floors == ["", "metal"]:      # boards are wing.gd's own sound
		ok("%s: walking the boards at %s sounds the room's own step" % [room.id, at], air.under in floors and room.get_children().filter(func(c): return c is AudioStreamPlayer).size() >= made_before and me.pos.distance_to(at) > 0.5, [air.under, me.pos])
	else:
		ok("%s: walking at %s, the step is %s" % [room.id, at, floors[0]], air.steps > before and air.under in floors and air.step.playing, [air.under, me.pos, name_of(air.step)])

# the garden's paths as exported: the middle of every triangle of a gravel or moss ribbon is that underfoot
func _floors(room: Node) -> void:
	var g = load("res://scripts/room_air.gd")
	for r in [["gravel", ["n8", "n9", "n10", "n11", "n12"]], ["moss", ["n13"]]]:
		var all := 0
		var good := 0
		for name_ in r[1]:
			var m: MeshInstance3D = room.nodes[name_]
			var faces := m.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var p: Vector3 = m.global_transform * ((faces[i] + faces[i + 1] + faces[i + 2]) / 3.0)
				var at := Vector2(p.x, p.z)
				if at.distance_to(g.POND) <= 3.45 or at.distance_to(g.GAZEBO) <= 2.4:
					continue
				all += 1
				var under: String = g.ground("garden", at)
				if under == r[0] or (r[0] == "moss" and under == "gravel"):      # where it leaves the gravel
					good += 1
		ok("garden: the %s you see is the %s you hear" % [r[0], r[0]], all > 20 and good >= all * 0.95, "%d of %d" % [good, all])

# the four pieces, each a few bars into its second time round, measured on the music bus
func _music() -> void:
	await open("res://scenes/wings/observatory.tscn")
	var room = current_scene
	var music := find_script(room, "music.gd")
	var levels := {}
	for p in [["day", "wrenhaven"], ["night", "night"], ["drizzle", "rain"], ["gold", "golden"]]:
		if p[1] == "golden":
			await open(ROOMS.bath)
			room = current_scene
			music = find_script(room, "music.gd")
		else:
			room.set_mood(range(room.data.moods.size()).filter(func(i): return room.data.moods[i].id == p[0])[0], true)
			await frames(2)
		music.cycle = 1
		music.bar = 0
		music.waiting.clear()
		music.played.clear()
		music.next_bar = music.clock + 0.05
		await real(1.5)
		var got := await listen(9.0)
		levels[p[1]] = got.Music
		print("LEVEL music %s: rms/peak %s, notes %s" % [p[1], got.Music, music.played])
		ok("music %s plays and does not clip" % p[1], music.piece == p[1] and got.Music[0] > -50.0 and got.Music[1] < -3.0, [music.piece, got.Music])
		if p[1] == "rain":
			ok("\"Rain on Slate\": piano, bass, kick, brush, hat and the record's crackle", ["piano", "bass", "kick", "brush", "hat"].all(func(i): return music.played.get(i, 0) > 0) and music.sounding.any(func(v): return v.has("crackle")), music.played)
			music.bar = 7
			music.cycle = 3
			music.waiting.clear()
			var at: float = music.clock + 0.05
			music.next_bar = at
			await real(0.4)
			ok("\"Rain on Slate\" goes round four times and then rests, the crackle going with it", music.cycle == 0 and music.next_bar - at > 35.0 and music.sounding.filter(func(v): return v.has("crackle")).all(func(v): return v.end < music.next_bar), [music.cycle, music.next_bar - at])
	ok("\"Rain on Slate\" sits with the other pieces (within 6 dB of their mean)", absf(levels.rain[0] - (levels.wrenhaven[0] + levels.night[0] + levels.golden[0]) / 3.0) < 6.0, levels)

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
		var door_to: String = {"potion-lab.tscn": "potion-lab", "main.tscn": "circle", "bath.tscn": "bath"}[to.get_file()]      # (each has its style's echo)
		_echoed("after the door to " + to.get_file(), {"potion-lab.tscn": "stone", "main.tscn": "snug", "bath.tscn": "room"}[to.get_file()], door_to, to.get_file() == "potion-lab.tscn")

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
	if wants("music"):
		await _music()
	if wants("doors"):
		await _doors()
	print("AUDIO CHECK DONE, failures: ", bad)
	quit(1 if bad > 0 else 0)
