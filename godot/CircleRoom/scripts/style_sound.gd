extends RefCounted
## The fifteen styles' made sounds (FWI-325): each style's quiet bed as a seamless loop, and the small notes its play
## rule sounds. Built once as buffers, as room_air.gd's own made sounds are (no recordings, no generator streams).
##   loop("stones")           -> the bed room_air.bed plays for "made:style_stones"
##   note("bell", 262.0)      -> a one-shot at that pitch

const RATE := 22050
static var made := {}

static func _wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	w.data = bytes
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

## a style's bed, by styles.json sound.bed (placeholder hum until each is written)
static func loop(kind: String) -> AudioStreamWAV:
	var key := "loop " + kind
	if made.has(key):
		return made[key]
	var secs := 8.0
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	for i in out.size():
		var t := float(i) / RATE
		out[i] = 0.05 * sin(TAU * 55.0 * t) * (0.6 + 0.4 * sin(TAU * t / secs))
	made[key] = _wav(out, true)
	return made[key]

## a small made sound at a pitch
static func note(kind: String, hz := 440.0) -> AudioStreamWAV:
	var key := "note %s %d" % [kind, int(hz)]
	if made.has(key):
		return made[key]
	var secs := 1.6
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	for i in out.size():
		var t := float(i) / RATE
		out[i] = 0.5 * exp(-t * 4.0) * (sin(TAU * hz * t) + 0.4 * sin(TAU * hz * 2.76 * t) * exp(-t * 6.0))
	made[key] = _wav(out, false)
	return made[key]
