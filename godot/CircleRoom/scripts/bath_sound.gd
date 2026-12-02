class_name BathSound
extends Node
## The bath's sound. The web bath synthesises its water and pops on WebAudio (web/bathhouse/lb-sound.js); here they are small
## procedural samples (filtered noise for pours and splashes, a sine blip for drips) plus the room's own recordings:
## rain on the window, the stove fire, the tea pour. Hooks: pour(on), splash(), drip(), tea_pour(). Volumes are guesses.

const RATE := 22050
const NEAR_DB := 6.0       # how much louder than written a looping sound may get right beside your ear
var pour_player: AudioStreamPlayer3D
var over_player: AudioStreamPlayer3D
var lap_player: AudioStreamPlayer3D
var splash_stream: AudioStreamWAV
var drip_stream: AudioStreamWAV
var tea: AudioStreamPlayer3D
var drip_t := 3.0
var bath: Node3D
var voice: Node                  # Elenwë's small voice (voice.gd); Wynn's is her own, in wynn_ghost.gd
var heard := {}                  # kind -> how many (for the check)
var _said := ""
var _take := ""
var _take_t := -1.0
var pouring := false

static func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

static func _noise(secs: float, lp: float, seed_: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var n := int(secs * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	for i in n:
		y += (rng.randf_range(-1.0, 1.0) - y) * lp     # one-pole low-pass: smaller lp, darker water
		out[i] = y
	# crossfade the tail into the head so the loop has no click
	var f := int(0.2 * RATE)
	for i in f:
		var k := float(i) / f
		out[n - f + i] = out[n - f + i] * (1.0 - k) + out[i] * k
	return out

func setup(parent: Node3D) -> void:
	# running water from the lion's mouth (LMOUTH in lb-water.js)
	pour_player = _player3d(parent, Vector3(3.20, 0.2, 4.30), _wav(_noise(2.0, 0.22, 7), true), -9.0, 8.0)
	over_player = _player3d(parent, Vector3(3.20, 0.45, 1.75), pour_player.stream, -12.0, 6.0)      # a jug over your head
	# a faint lap of tub water, always on
	lap_player = _player3d(parent, Vector3(3.2, -0.1, 3.0), _wav(_noise(3.0, 0.04, 21), true), -26.0, 6.0)
	lap_player.play(Settings.clock_at(lap_player.stream))
	# rain on the window and the stove fire, from the circle room's own recordings
	bath = parent
	voice = preload("res://scripts/voice.gd").new()
	add_child(voice)
	_loop3d(parent, "res://audio/rain_window_steady.ogg", Vector3(3.2, 1.6, 7.0), -9.0, 10.0)
	_loop3d(parent, "res://audio/fire_small.ogg", Vector3(6.05, 0.78, 3.0), -12.0, 5.0)
	tea = AudioStreamPlayer3D.new()
	tea.stream = load("res://audio/tea_pour.ogg")
	tea.volume_db = -6.0
	tea.max_db = tea.volume_db
	tea.position = Vector3(4.38, 0.55, 6.27)
	parent.add_child(tea)
	# one-shots
	var sp := _noise(0.6, 0.35, 5)
	for i in sp.size():
		var t := float(i) / sp.size()
		sp[i] *= pow(1.0 - t, 2.2) * 0.9
	splash_stream = _wav(sp, false)
	var dr := PackedFloat32Array()
	dr.resize(int(0.12 * RATE))
	for i in dr.size():
		var t := float(i) / RATE
		dr[i] = sin(TAU * (900.0 + 2200.0 * t) * t) * exp(-t * 38.0) * 0.5
	drip_stream = _wav(dr, false)

func _player3d(parent: Node3D, at: Vector3, stream: AudioStream, db: float, dist: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.max_db = db + NEAR_DB
	p.max_distance = dist
	p.unit_size = 2.0
	p.position = at
	parent.add_child(p)
	return p

func _loop3d(parent: Node3D, path: String, at: Vector3, db: float, dist: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = true
	var p := _player3d(parent, at, s, db, dist)
	p.play(Settings.clock_at(s))

func pour(on: bool) -> void:
	pouring = on
	if on:
		pour_player.play()
	else:
		pour_player.stop()

# the plain wash's hair pour (the recorded wash sounds its own through pour())
func pour_over(on: bool) -> void:
	if on:
		over_player.play()
	elif over_player.playing:
		over_player.stop()

func _one(stream: AudioStream, at: Vector3, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.max_db = db          # never louder than written: seated, your ear is on top of them and they all piled up past full scale (FWI-266)
	p.unit_size = 2.0
	p.position = at
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()

func splash(at: Vector3) -> void:
	_one(splash_stream, at, -8.0)

func tea_pour() -> void:
	tea.play()

var soft := {}
var last_soft := {}

# little cues from the recorded wash, made like the rest: a bubble's blip, a lathering brush, a towel
func _cue_stream(kind: String) -> AudioStreamWAV:
	if not soft.has(kind):
		var secs: float = {"scrub": 0.16, "cloth": 0.35}[kind]
		var s := _noise(maxf(secs, 0.25), 0.6 if kind == "scrub" else 0.09, 31 if kind == "scrub" else 47)
		s.resize(int(secs * RATE))
		for i in s.size():
			s[i] *= sin(PI * i / s.size()) * (0.5 if kind == "scrub" else 0.8)
		soft[kind] = _wav(s, false)
	return soft[kind]

func _quiet(kind: String, stream: AudioStream, db: float, gap: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last_soft.get(kind, -9.0) < gap:
		return
	last_soft[kind] = now
	_one(stream, Vector3(3.2, 0.3, 1.8), db)

func pop() -> void:
	_quiet("pop", drip_stream, -24.0, 0.12)

func scrub() -> void:
	_quiet("scrub", _cue_stream("scrub"), -22.0, 0.14)

func cloth() -> void:
	_quiet("cloth", _cue_stream("cloth"), -16.0, 0.5)

# the recorded wash's small sounds that nothing else answers: her giggle, the splashes, taps, the chime and the cup
func cue(kind: String, what: String) -> void:
	heard[kind] = heard.get(kind, 0) + 1
	match kind:
		"giggle":
			if what == "elenwe":
				voice.giggle(what)
		"splash":
			_quiet("splash", splash_stream, -16.0, 0.15)
		"chime":
			_quiet("chime", load("res://scripts/music.gd").sample("celesta", 6), -28.0, 0.5)
		"tap":
			_quiet("tap", load("res://audio/wings/foley/rocking_chair_creak_1.ogg" if what == "creak" else "res://audio/cup_clink_1.ogg"), -20.0, 0.2)
		"file":
			if what.begins_with("tea/cup_clink"):
				_quiet("cup", load("res://audio/cup_clink_1.ogg"), -10.0, 0.2)

func _listen() -> void:
	if bath.use != null and bath.use.note.text != _said:
		_said = bath.use.note.text
		if _said.begins_with("Elenwë:"):
			voice.speak("elenwe", _said.substr(7))
		else:
			voice.stop()
	var wash = bath.wash
	if wash is BathTake and wash.playing and not wash.take.is_empty():
		if wash.take_name != _take or wash.t < _take_t:
			_take = wash.take_name
			_take_t = -1.0
		for e in wash.take.events:
			if e[0] > _take_t and e[0] <= wash.t and e[1] == "snd":
				cue(str(e[2][0]), str(e[2][1]) if e[2].size() > 1 else "")
		_take_t = wash.t
	else:
		_take = ""

func _process(dt: float) -> void:
	_listen()
	# the lion drips between pours (and a little while pouring)
	drip_t -= dt
	if drip_t <= 0.0:
		drip_t = randf_range(2.5, 6.0)
		_one(drip_stream, Vector3(3.20, -0.1, 4.2), -18.0 if not pouring else -26.0)
