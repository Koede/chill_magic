extends Node
## Their small voices, as in web/bedroom/playable.html (blip and giggle): a soft note every third letter while one of them
## speaks, higher for Juniper, and four quick ones for a giggle. A line's cue ("[dry]", "[soft]" ...) sets the pace and
## pitch, as it does the web page's spoken voice. No words are ever voiced.

const BASE := {"elenwe": 294.0, "juniper": 392.0}
const CUES := {"[dry]": 0.95, "[soft]": 0.93, "[slow]": 0.9, "[bright]": 1.05, "[quick]": 1.08}
const GAP := 3.0 / 36.0       # the page writes 36 letters a second and sounds every third

var streams := {}             # who -> six notes
var players := {}
var who := ""
var left := 0                 # notes still to sound for this line
var gap := GAP
var rate := 1.0
var wait_ := 0.0
var blips := 0                # counted for the self-check
var giggles := 0

func _ready() -> void:
	for g in BASE:
		streams[g] = []
		for i in 6:
			streams[g].append(_note(BASE[g] * pow(2.0, i / 12.0)))
		var p := AudioStreamPlayer.new()
		p.bus = &"Effects"
		p.max_polyphony = 4
		add_child(p)
		players[g] = p

# a triangle wave that falls a little, in and out quickly
func _note(f: float) -> AudioStreamWAV:
	const RATE := 22050
	var n := int(0.13 * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += f * pow(0.9, minf(1.0, t / 0.09)) / RATE
		var env := t / 0.012 if t < 0.012 else pow(0.0133, minf(1.0, (t - 0.012) / 0.098))
		data.encode_s16(i * 2, int((4.0 * absf(fposmod(phase, 1.0) - 0.5) - 1.0) * env * 0.04 * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s

static func notes_in(text: String) -> int:
	var n := 0
	for i in range(1, text.length(), 3):
		var c := text[i].to_lower()
		if c >= "a" and c <= "z":
			n += 1
	return n

func speak(name_: String, text: String, cue := "") -> void:
	who = name_
	rate = CUES.get(cue, 1.0)
	gap = GAP / rate
	left = notes_in(text)
	wait_ = 0.0

func giggle(name_: String) -> void:
	giggles += 1
	who = name_
	rate = 1.0
	gap = 0.11
	left = 4
	wait_ = 0.0

func stop() -> void:
	left = 0

func _process(dt: float) -> void:
	if left <= 0:
		return
	wait_ -= dt
	if wait_ > 0.0:
		return
	wait_ = gap
	left -= 1
	blips += 1
	var p: AudioStreamPlayer = players[who]
	p.stream = streams[who].pick_random()
	p.pitch_scale = rate
	p.play()
