extends Node
## Soft music: the web game's own four pieces (web/shared/music.js, written for this game), played live. Chords and
## melodies are copied from there; the small instruments are made here as short samples and played, pitched, through
## Godot's AudioStreamPolyphonic. "Wrenhaven, Quietly" keeps the circle room, "Golden Hour" the bath, and "Lantern
## Light" comes in when you are in bed. A piece plays through, rests a while, and returns (design bible section 14),
## and the music dips while the room plays a tune of its own. In the other rooms the hour and the weather choose
## between them, "Rain on Slate" when it rains. A piece the next room shares goes on there from where it was (it plays
## on while the room loads).

const RATE := 22050
const LEVEL := -7.0           # the whole soundtrack
const DUCKED := -26.0
const NOTE := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
const QUALITY := {"": [0, 4, 7], "m": [0, 3, 7], "maj7": [0, 4, 7, 11], "m7": [0, 3, 7, 10], "7": [0, 4, 7, 10],
	"m9": [0, 3, 7, 10, 14], "9": [0, 4, 7, 10, 14], "sus4": [0, 5, 7], "7sus4": [0, 5, 7, 10], "6": [0, 4, 7, 9],
	"maj9": [0, 4, 7, 11, 14], "13": [0, 4, 10, 14, 21]}
# instrument: [loudness, attack s, release s (0: it rings by itself)]
const VOICES := {"celesta": [0.22, 0.0, 0.0], "musicbox": [0.2, 0.0, 0.0], "harp": [0.3, 0.0, 0.0],
	"flute": [0.12, 0.09, 0.3], "strings": [0.045, 1.1, 1.2], "bass": [0.14, 0.04, 0.4],
	"piano": [0.22, 0.0, 0.35], "kick": [0.3, 0.0, 0.0], "brush": [0.06, 0.0, 0.0], "hat": [0.016, 0.0, 0.0]}
const LOOPED := ["flute", "strings", "bass"]      # their sample goes round for as long as the note is held
const DRUMS := ["kick", "brush", "hat"]           # no pitch of their own
const RAINY := ["drizzle", "rain", "storm", "rain_drizzle", "rain_steady", "rain_storm"]
const WOW := 7.0              # "Rain on Slate"'s piano wavers like an old tape, so many cents
const PIECES := {
	"wrenhaven": {"bpm": 66.0, "meter": 4, "trim": 0.75, "first": ["celesta", 12, 0.9], "second": ["flute", 0, 0.8], "bars": [
		["F", "C5:1.5 A4:0.5 F4:1 A4:1"], ["C/E", "G4:2 E4:1 G4:1"], ["Dm", "F4:1.5 E4:0.5 D4:1 A4:1"], ["Bb", "F4:3 r:1"],
		["F/A", "A4:1 C5:1 F5:1.5 E5:0.5"], ["Gm7", "D5:2 Bb4:1 G4:1"], ["Bbmaj7", "A4:1.5 Bb4:0.5 C5:1 D5:1"], ["Csus4:2 C:2", "C5:3 r:1"],
		["F", "C5:1.5 A4:0.5 F4:1 A4:1"], ["Am", "C5:2 E5:1 C5:1"], ["Bb", "D5:1.5 C5:0.5 Bb4:1 F4:1"], ["F/A", "A4:2 C5:1 A4:1"],
		["Gm7", "Bb4:1.5 A4:0.5 G4:1 D5:1"], ["Dm7", "C5:1.5 A4:0.5 F4:1 A4:1"], ["Bb:2 C:2", "G4:2 A4:1 E4:1"], ["F", "F4:4"]]},
	"golden": {"bpm": 84.0, "meter": 3, "trim": 0.9, "first": ["flute", 0, 0.85], "second": ["celesta", 0, 0.8], "bars": [
		["Dmaj7", "F#5:2 A5:1"], ["E/D", "G#5:2 F#5:0.5 E5:0.5"], ["Bm7", "F#5:1.5 D5:1.5"], ["Gmaj7", "B4:3"],
		["Dmaj7/F#", "A4:1 D5:1 F#5:1"], ["Em7", "G5:1.5 F#5:0.5 E5:1"], ["Gmaj7", "D5:1 B4:1 D5:1"], ["A7sus4:2 A:1", "E5:2 r:1"],
		["Gmaj7", "B5:2 A5:1"], ["F#m7", "A5:1.5 F#5:1.5"], ["Em7", "G5:1 E5:1 B4:1"], ["Dmaj7", "C#5:2 D5:1"],
		["Bm7", "D5:1 F#5:1 A5:1"], ["E9", "G#5:2 F#5:1"], ["Gmaj7", "F#5:1.5 E5:0.5 D5:1"], ["Asus4:2 A7:1", "E5:3"]]},
	"night": {"bpm": 54.0, "meter": 4, "trim": 1.0, "first": ["musicbox", 12, 0.8], "second": ["flute", 0, 0.7], "bars": [
		["Am9", "E5:2 B4:1 C5:1"], ["Am9", "A4:4"], ["Fmaj7", "C5:1 E5:1 A5:2"], ["Fmaj7", "G5:2 E5:2"],
		["Cmaj7", "B4:2 C5:1 D5:1"], ["Cmaj7", "E5:4"], ["G6", "D5:1.5 B4:0.5 G4:2"], ["G6", "r:4"],
		["Dm9", "F5:2 E5:1 D5:1"], ["Dm9", "C5:2 A4:2"], ["Am", "C5:1 B4:1 A4:2"], ["Am", "E4:4"],
		["Fmaj7", "A4:1 C5:1 E5:2"], ["Fmaj7", "D5:2 C5:2"], ["E7sus4", "B4:4"], ["E7", "G#4:3 r:1"]]},
	# lo-fi felt piano, a soft brushed beat and an old record's crackle; its tune is a short motif made anew each time round
	"rain": {"bpm": 70.0, "meter": 4, "trim": 0.62, "repeats": 4, "swing": 0.08, "bars": [
		["Fmaj9", ""], ["Em7", ""], ["Dm9", ""], ["Cmaj9", ""], ["Bbmaj7", ""], ["Am7", ""], ["Dm9", ""], ["G13", ""]]},
}

static var kept := {}         # the piece, and where it had got to, as you left the last room
static var samples := {}      # [instrument, octave] -> AudioStreamWAV, kept between rooms

var room: Node
var player := AudioStreamPlayer.new()
var piece := ""
var bar := 0
var cycle := 0
var clock := 0.0
var next_bar := 2.0
var waiting := []             # notes still to come: [time, instrument, midi, seconds, strength]
var sounding := []            # held notes: {id, start, end, db, attack, release}
var notes := 0                # how many have been played (for the check)
var played := {}              # instrument -> how many of them (for the check)
var motif := []               # "Rain on Slate"'s tune just now: [beat, which note of the chord, beats]
var unmade := []              # its samples still to be made, one a frame in the pause before it starts: [instrument, octave]

func _ready() -> void:
	if room == null:
		room = get_node("../..")
	process_mode = Node.PROCESS_MODE_ALWAYS      # a door does not stop it
	var s := AudioStreamPolyphonic.new()
	s.polyphony = 48
	player.stream = s
	player.bus = &"Music"
	player.volume_db = LEVEL
	add_child(player)
	player.play()
	play(mood())
	if kept.get("piece", "") == piece:
		bar = kept.bar
		cycle = kept.cycle
		next_bar = clock + maxf(0.6, kept.wait)

func _exit_tree() -> void:
	kept = {"piece": piece, "bar": bar, "cycle": cycle, "wait": next_bar - clock}

func mood() -> String:
	if room.get("wash") != null:
		return "golden"
	if room.get("together") == null:
		return _wing_mood()
	return "night" if room.together.in_bed else "wrenhaven"

# roomPiece in web/shared/rooms.js: the library keeps the main theme, the nook behind it "Lantern Light"
func _wing_mood() -> String:
	if room.id == "library":
		var extra = room.get("extra")
		return "night" if extra != null and extra.get("nook") == true else "wrenhaven"
	if room.mood < 0:
		return "wrenhaven"
	var m: String = room.data.moods[room.mood].id
	var court = room.get("court_sky")      # (the forest and the rooftops have none)
	if court != null:
		m = court.weather if court.weather in ["rain_drizzle", "rain_steady", "rain_storm"] else court.hour
	if m in RAINY:
		return "rain"
	if m in ["night", "time_night", "time_moon"]:
		return "night"
	return "golden" if m in ["gold", "time_golden"] else "wrenhaven"

func tune_of_the_room() -> bool:
	var t = room.get("together")
	if t == null:      # the bath, and the other rooms: the Dining Hall's lute
		var extra = room.get("extra")
		return extra != null and extra.has_method("tune_playing") and extra.tune_playing()
	var tunes: Array = [t.music]
	var hands = room.player.hands      # and the two music boxes
	if hands != null:
		tunes += [hands.cozy.player, hands.nook.music]
	return tunes.any(func(p): return p != null and p.playing)

# let what is sounding fade, and start a piece in a moment
func play(name_: String) -> void:
	piece = name_
	bar = 0
	cycle = 0
	motif = _motif()
	if name_ == "rain":
		unmade = [["piano", 4], ["piano", 5], ["piano", 6], ["piano", 7], ["kick", 0], ["brush", 0], ["hat", 0], ["crackle", 0]]
	waiting.clear()
	for v in sounding:
		v.end = minf(v.end, clock)
	next_bar = clock + 2.0

func _process(dt: float) -> void:
	clock += dt
	if mood() != piece:
		play(mood())
	if not unmade.is_empty():
		var want: Array = unmade.pop_back()
		sample(want[0], want[1])
	player.volume_db = move_toward(player.volume_db, DUCKED if tune_of_the_room() else LEVEL, dt * 20.0)
	if clock >= next_bar:
		_bar(maxf(next_bar, clock - 0.1))      # after a stall, carry on from now
	var out := player.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if out == null:
		return
	var i := 0
	while i < waiting.size():
		if waiting[i][0] <= clock:
			_note(out, waiting[i])
			waiting.remove_at(i)
		else:
			i += 1
	for k in range(sounding.size() - 1, -1, -1):
		var v: Dictionary = sounding[k]
		var rise: float = clampf((clock - v.start) / v.attack, 0.0, 1.0) if v.attack > 0.0 else 1.0
		var fall: float = 1.0 - clampf((clock - v.end) / v.release, 0.0, 1.0)
		if fall <= 0.0:
			out.stop_stream(v.id)
			sounding.remove_at(k)
		else:
			out.set_stream_volume(v.id, v.db + linear_to_db(maxf(rise * fall, 0.001)))
			if v.has("wow"):
				out.set_stream_pitch_scale(v.id, v.wow * pow(2.0, WOW * sin(TAU * 0.45 * clock) / 1200.0))

func _note(out: AudioStreamPlaybackPolyphonic, n: Array) -> void:
	if n[1] == "crackle":      # the old record under the rain: it comes up with the piece and goes when it rests
		var hiss := out.play_stream(sample("crackle", 0), 0.0, -60.0)
		if hiss != AudioStreamPlaybackPolyphonic.INVALID_ID:
			sounding.append({"id": hiss, "start": clock, "end": INF, "db": linear_to_db(0.5), "attack": 2.0, "release": 2.0, "crackle": true})
		return
	var voice: Array = VOICES[n[1]]
	var drum: bool = n[1] in DRUMS
	var octave := 0 if drum else roundi(n[2] / 12.0)
	var db: float = linear_to_db(voice[0] * n[4] * PIECES[piece].trim)
	var pitch := 1.0 if drum else pow(2.0, (n[2] - octave * 12) / 12.0)
	var id := out.play_stream(sample(n[1], octave), 0.0, db - (60.0 if n[1] in LOOPED else 0.0), pitch)
	if id == AudioStreamPlaybackPolyphonic.INVALID_ID:
		return
	notes += 1
	played[n[1]] = played.get(n[1], 0) + 1
	if voice[2] > 0.0:      # damped when its time is up
		var v := {"id": id, "start": clock, "end": clock + n[3], "db": db, "attack": voice[1], "release": voice[2]}
		if n[1] == "piano":
			v.wow = pitch
		sounding.append(v)

# ---------------------------------------------------------------- the score
# "F#5" -> its MIDI number
static func midi(name_: String) -> int:
	var sharp := 0
	if name_.substr(1, 1) == "#":
		sharp = 1
	elif name_.substr(1, 1) == "b":
		sharp = -1
	return 12 * (int(name_.right(1)) + 1) + NOTE[name_.left(1)] + sharp

# "Dmaj7/F#" -> {root, bass, tones}
static func chord(sym: String) -> Dictionary:
	var halves := sym.split("/")
	var head: String = halves[0]
	var n := 2 if head.length() > 1 and head[1] in ["#", "b"] else 1
	var root := posmod(midi(head.left(n) + "0"), 12)
	var bass := root if halves.size() < 2 else posmod(midi(halves[1] + "0"), 12)
	return {"root": root, "bass": bass, "tones": QUALITY[head.substr(n)]}

# the chord's notes packed into the octave starting at lo
static func voicing(c: Dictionary, lo: int) -> Array:
	var out := []
	for t in c.tones:
		var n: int = lo + posmod(c.root + t - lo, 12)
		if not out.has(n):
			out.append(n)
	out.sort()
	return out

static func low(c: Dictionary, lo: int) -> int:
	return lo + posmod(c.bass - lo, 12)

func _bar(at: float) -> void:
	var p: Dictionary = PIECES[piece]
	var beat: float = 60.0 / p.bpm
	var add := func(inst: String, b: float, m: int, beats: float, vel: float):
		var t := at + b * beat
		if p.has("swing"):      # the off-beats lag, and no hand is quite on time or quite even
			if absf(fmod(b, 1.0) - 0.5) < 0.001:
				t += p.swing * beat
			t += randf_range(-0.006, 0.006)
			vel = minf(1.0, vel * randf_range(0.92, 1.08))
		waiting.append([t, inst, m, beats * beat, vel])
	if piece == "rain" and not sounding.any(func(v): return v.has("crackle") and v.end > clock) and not waiting.any(func(w): return w[1] == "crackle"):
		waiting.append([at, "crackle", 0, 0.0, 1.0])
	var start := 0.0
	for token in p.bars[bar][0].split(" "):
		var parts: PackedStringArray = token.split(":")
		var beats: float = float(parts[1]) if parts.size() > 1 else p.meter - start
		_accompany(add, chord(parts[0]), start, beats)
		start += beats
	var line: Array = p.get("first" if cycle == 0 else "second", [])
	var b := 0.0
	for token in p.bars[bar][1].split(" ", false):
		var parts: PackedStringArray = token.split(":")
		if parts[0] != "r":
			add.call(line[0], b, midi(parts[0]) + line[1], float(parts[1]) * 0.95, line[2])
		b += float(parts[1])
	next_bar = at + p.meter * beat
	bar += 1
	if bar >= p.bars.size():
		bar = 0
		cycle += 1
		motif = _motif()
		if cycle >= p.get("repeats", 2):
			cycle = 0
			for v in sounding:
				if v.has("crackle"):
					v.end = minf(v.end, next_bar + 4.0)
			next_bar += randf_range(35.0, 80.0)      # silence between pieces

# a new two-bar rhythm each time round
static func _motif() -> Array:
	var out := []
	var b := 0.5 if randf() < 0.5 else 1.0
	while b < 3.6:
		var d: float = [0.5, 0.5, 1.0, 1.5].pick_random()
		out.append([b, randi() % 5, d])
		b += d + (0.5 if randf() < 0.3 else 0.0)
	return out

# "Rain on Slate": the chord on one and again just before three, a beat from the second time through, and the motif
func _slate(add: Callable, c: Dictionary, beat: float, beats: float) -> void:
	for n in voicing(c, 53):
		add.call("piano", beat, n, 1.5, 0.45)
		add.call("piano", beat + 2.5, n, 1.2, 0.32)
	add.call("bass", beat, low(c, 36), 2.3, 0.6)
	add.call("bass", beat + 2.5, low(c, 36) + (7 if randf() < 0.3 else 0), 1.3, 0.45)
	if cycle >= 1:
		add.call("kick", beat, 0, 0.0, 0.9)
		add.call("kick", beat + 2.5, 0, 0.0, 0.6)
		if randf() < 0.3:
			add.call("kick", beat + 1.75, 0, 0.0, 0.35)
		add.call("brush", beat + 1, 0, 0.0, 0.8)
		add.call("brush", beat + 3, 0, 0.0, 0.8)
		for i in int(beats * 2):
			add.call("hat", beat + i * 0.5, 0, 0.0, 0.5 if i % 2 else 0.8)
	if bar % 2 == 0 or randf() < 0.35:      # the right hand rests every other bar or so
		var pool: Array = (voicing(c, 72) + voicing(c, 84)).filter(func(n): return n <= 88)
		for m in motif:
			add.call("piano", beat + m[0], pool[mini(pool.size() - 1, m[1])], m[2], randf_range(0.4, 0.55))

func _accompany(add: Callable, c: Dictionary, beat: float, beats: float) -> void:
	if piece == "rain":
		_slate(add, c, beat, beats)
		return
	if piece == "night":
		# the drone and pad change only every two bars, with the chord
		if bar % 2 == 0:
			add.call("strings", beat, low(c, 33), beats * 2, 0.5)
			for n in voicing(c, 52):
				add.call("strings", beat, n, beats * 2, 0.3)
		# stars: now and then a high note
		for i in int(beats):
			if randf() < 0.18:
				add.call("celesta", beat + i + (0.5 if randf() < 0.5 else 0.0), [81, 84, 86, 88, 91, 93].pick_random(), 1.0, 0.35)
		if randf() < 0.5:
			add.call("harp", beat, low(c, 45), 2.0, 0.3)
		return
	var gold := piece == "golden"
	var lo := 50 if gold else 53
	var soft := (0.45 if cycle == 1 else 0.3) if gold else 0.45
	for n in voicing(c, 57 if gold else 53):
		add.call("strings", beat, n, beats, soft)
	if not gold:
		add.call("bass", beat, low(c, 36), beats, 0.5)
	elif cycle == 1:
		add.call("flute", beat, voicing(c, 62)[0], beats, 0.35)
	# a harp arpeggio in half beats
	var rising: Array = [low(c, lo - 12)] + voicing(c, lo) + voicing(c, lo + 12)
	var shape: Array = [0, 1, 2, 3, 4, 3] if gold else [0, 1, 2, 3, 2, 1, 0]
	for i in roundi(beats / 0.5):
		var k: int = 0 if i == 0 else 1 + shape[(i - 1) % shape.size()]
		var strength: float = (0.42 if gold else 0.3) * (1.0 if i == 0 else randf_range(0.75, 1.0))
		add.call("harp", beat + i * 0.5, rising[mini(k, rising.size() - 1)], 1.5, strength)

# ---------------------------------------------------------------- the instruments, each made at one C and pitched
static func sample(inst: String, octave: int) -> AudioStreamWAV:
	var key := [inst, octave]
	if samples.has(key):
		return samples[key]
	if inst in ["crackle", "piano"] or inst in DRUMS:
		samples[key] = _lofi(inst, octave)
		return samples[key]
	var f := 440.0 * pow(2.0, (octave * 12 - 69) / 12.0)
	var held: bool = inst in LOOPED
	var out := PackedFloat32Array()
	out.resize(RATE if held else RATE * 5 / 2)
	if inst == "harp":
		# Karplus-Strong: a burst of soft noise going round a string-length delay
		var n := maxi(2, roundi(RATE / f))
		var soft := 0.0
		var rho := pow(0.001, n / (RATE * clampf(3.2 - (octave * 12 - 48) * 0.06, 1.0, 3.2)))
		for i in out.size():
			if i < n:
				soft += 0.35 * (randf_range(-1.0, 1.0) - soft)
				out[i] = soft
			else:
				out[i] = rho * 0.5 * (out[i - n] + out[maxi(0, i - n - 1)])
	else:
		# [pitch ratio, loudness, decay s]
		var partials: Array = {"celesta": [[1, 1, 1.8], [2, 0.22, 0.5], [3, 0.06, 0.25], [4.2, 0.12, 0.1]],
			"musicbox": [[1, 1, 1.3], [3.91, 0.25, 0.3], [8.5, 0.08, 0.1]],
			"flute": [[1, 1, 0], [2, 0.16, 0], [3, 0.05, 0]],
			"strings": [[1, 0.6, 0], [2, 0.18, 0], [3, 0.08, 0], [4, 0.04, 0]],
			"bass": [[1, 1, 0], [3, 0.04, 0]]}[inst]
		for p in partials:
			# a held note loops one second, so every pitch in it is a whole number of hertz; strings get a second voice a hertz off
			for detune in ([0, 1] if inst == "strings" else [0]):
				var hz: float = roundf(f * p[0]) + detune if held else f * p[0]
				if hz > RATE * 0.45:
					continue
				for i in out.size():
					var t := float(i) / RATE
					out[i] += sin(TAU * hz * t) * p[1] * (1.0 if held else exp(-t / p[2]) * minf(1.0, t / 0.003))
	var peak := 0.001
	for v in out:
		peak = maxf(peak, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(out.size() * 2)
	for i in out.size():
		var fade := 1.0 if held else minf(1.0, float(out.size() - i) / (RATE * 0.1))
		bytes.encode_s16(i * 2, int(out[i] / peak * fade * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if held:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = out.size()
	samples[key] = w
	return w

# "Rain on Slate"'s own instruments, after web/shared/music.js: a felt piano, kick, brush, hat and a record's crackle
static func _lofi(inst: String, octave: int) -> AudioStreamWAV:
	var secs: float = {"piano": 2.5, "kick": 0.4, "brush": 0.3, "hat": 0.1, "crackle": 7.0}[inst]
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(inst) + octave
	var phase := 0.0
	var y := 0.0
	if inst == "crackle":
		for i in out.size():
			y += 0.3 * (rng.randf_range(-1.0, 1.0) - y)
			out[i] = y * 0.012
		for k in 90:      # the pops and ticks
			var at := rng.randi_range(0, out.size() - 200)
			var a := (0.35 if rng.randf() < 0.15 else 0.1) * (-1.0 if rng.randf() < 0.5 else 1.0)
			for j in 40:
				out[at + j] += a * exp(-j / 6.0) * (-0.6 if j % 2 else 1.0)
	elif inst == "kick":
		for i in out.size():
			var t := float(i) / RATE
			phase += TAU * 105.0 * pow(0.4, minf(1.0, t / 0.12)) / RATE
			out[i] = sin(phase) * minf(1.0, t / 0.003) * exp(-maxf(0.0, t - 0.003) / 0.09)
	elif inst == "brush" or inst == "hat":
		var x := PackedFloat32Array()
		x.resize(out.size())
		for i in x.size():
			x[i] = rng.randf_range(-0.5, 0.5)
		var brush := inst == "brush"
		var air = load("res://scripts/room_air.gd")
		x = air.filtered(x, "bandpass" if brush else "highpass", 2200.0 if brush else 7000.0, 0.5 if brush else 0.7)
		var rise := 0.006 if brush else 0.001
		for i in out.size():
			var t := float(i) / RATE
			out[i] = x[i] * minf(1.0, t / rise) * exp(-maxf(0.0, t - rise) / (0.05 if brush else 0.012))
	else:      # two soft triangles a hair apart and two partials, darkening as it dies, and the felt hammer
		var f := 440.0 * pow(2.0, (octave * 12 - 69) / 12.0)
		var tau := maxf(0.5, 1.6 - (octave * 12 - 48) * 0.035)
		var low := 0.0
		var hammer := 0.0
		for i in out.size():
			var t := float(i) / RATE
			var tone := asin(sin(TAU * f * t)) * 2.0 / PI + 0.6 * asin(sin(TAU * f * 1.00231 * t)) * 2.0 / PI
			tone += 0.25 * sin(TAU * f * 2.0 * t) + (0.08 * sin(TAU * f * 3.0 * t) if f * 3.0 < RATE * 0.45 else 0.0)
			var cut := 600.0 + f * 0.8 + (1540.0 - f * 0.8) * exp(-t / 0.4)
			var k := 1.0 - exp(-TAU * minf(cut, RATE * 0.45) / RATE)
			y += k * (tone - y)
			low += k * (y - low)
			hammer += 0.23 * (rng.randf_range(-1.0, 1.0) - hammer)
			out[i] = low * minf(1.0, t / 0.004) * exp(-t / tau) + 0.35 * hammer * exp(-t / 0.012) * minf(1.0, t / 0.002)
	var peak := 0.001
	for v in out:
		peak = maxf(peak, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(out.size() * 2)
	for i in out.size():
		if inst == "crackle":      # at its own level: the pops are meant to be faint
			bytes.encode_s16(i * 2, int(clampf(out[i], -1.0, 1.0) * 32000.0))
		else:
			bytes.encode_s16(i * 2, int(out[i] / peak * minf(1.0, float(out.size() - i) / (RATE * 0.02)) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if inst == "crackle":
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = out.size()
	return w
