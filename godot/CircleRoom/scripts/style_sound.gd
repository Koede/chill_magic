extends RefCounted
## The fifteen styles' made sounds (FWI-325): each style's quiet bed as a seamless loop, and the small notes its play
## rule sounds. Built once as buffers, as room_air.gd's own made sounds are (no recordings, no generator streams).
##   loop("stones")           -> the bed room_air.bed plays for "made:style_stones"
##   note("bell", 262.0)      -> a one-shot at that pitch
## Every loop closes on itself: its tones turn a whole number of times in the loop, its noise is crossfaded end into
## start, and its small events (drips, ticks, chirps) are written round the end. Each is built only when first asked.

const RATE := 22050
const XF := 6615          # 0.3 s of noise past the end, folded back over the start
const LOOPS := ["stones", "drips", "keep", "leaves", "glass_wind", "whispers", "hall", "hush", "kettle", "greenhouse",
	"ticking", "shimmer", "eaves", "crackle", "wild"]
const NOTES := ["bell", "glass", "stone", "chime", "creak", "tick", "pluck", "drip", "whoosh"]
static var made := {}

# scaled so the loudest sample sits at `peak`, then written as 16 bit mono
static func _wav(samples: PackedFloat32Array, looped: bool, peak := 0.3) -> AudioStreamWAV:
	var hi := 0.0001
	for v in samples:
		if v > hi:
			hi = v
		elif -v > hi:
			hi = -v
	var k := peak / hi * 32767.0
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, clampi(int(samples[i] * k), -32767, 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

static func _rng(seed_: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return rng

static func _buf(secs: float, extra := 0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE) + extra)
	return out

# a noise buffer made XF samples too long: its tail is faded over its head (equal power), so the end runs into the start
static func _seam(x: PackedFloat32Array) -> void:
	var n := x.size() - XF
	for i in XF:
		var a := float(i) / XF
		x[i] = x[i] * sqrt(a) + x[n + i] * sqrt(1.0 - a)
	x.resize(n)

# a finished loop is a ring, so it may start anywhere: start it where two neighbours are closest and the line is
# straightest, so the join itself is as small a step as the sound allows (the sound is not changed)
static func _turn(x: PackedFloat32Array) -> PackedFloat32Array:
	var best := 0
	var least := 1e9
	for i in range(2, mini(4096, x.size() - 1)):
		var c := absf(x[i] - x[i - 1]) + absf(x[i + 1] - 2.0 * x[i] + x[i - 1]) + absf(x[i] - 2.0 * x[i - 1] + x[i - 2])
		if c < least:
			least = c
			best = i
	if best == 0:
		return x
	var out := x.slice(best)
	out.append_array(x.slice(0, best))
	return out

# a steady sine added through the whole loop, a whole number of turns, with a slow swell that also closes
# (swells = how many in the loop, depth 0..1); the swell is stepped in short straight pieces, not worked per sample
static func _sine(out: PackedFloat32Array, f: float, amp: float, ph := 0.0, swells := 0, depth := 0.0, sph := 0.0) -> void:
	var n := out.size()
	var w := TAU * roundf(f * n / RATE) / n
	var sw := TAU * swells / n
	var a := amp * (1.0 - depth * (0.5 - 0.5 * cos(sph)))
	for b in range(0, n, 64):
		var e := mini(b + 64, n)
		var a1 := amp * (1.0 - depth * (0.5 - 0.5 * cos(sw * e + sph)))
		var da := (a1 - a) / (e - b)
		for i in range(b, e):
			out[i] += a * sin(w * i + ph)
			a += da
		a = a1

# a sine gliding from f0 to f1, rising to peak and dying away, written round the loop's end (room_air._tone)
static func _ping(out: PackedFloat32Array, at: float, f0: float, f1: float, glide: float, peak: float, d: float, rise := 0.002) -> void:
	var n := out.size()
	var from := int(at * RATE)
	var phase := 0.0
	var len_ := mini(int((rise + d * 1.8) * RATE), n)
	var ratio := f1 / f0
	for i in len_:
		var t := float(i) / RATE
		phase += TAU * f0 * pow(ratio, minf(1.0, t / glide)) / RATE
		out[(from + i) % n] += sin(phase) * peak * (t / rise if t < rise else exp(-(t - rise) * 4.0 / d)) * minf(1.0, (len_ - i) / 64.0)

# a puff of filtered noise (room_air._burst and its filters), written round the loop's end. round_ = a soft rise and
# fall over d seconds (a breath, a syllable); otherwise a straight rise, then it dies away
static func _puff(out: PackedFloat32Array, rng: RandomNumberGenerator, at: float, type: String, f: float, q: float, peak: float, d: float, rise := 0.002, round_ := false) -> void:
	var n := out.size()
	var w := TAU * minf(f, RATE * 0.45) / RATE
	var a := sin(w) / (2.0 * (q if type == "bandpass" else pow(10.0, q / 20.0)))
	var c := cos(w)
	var b0 := a
	var b1 := 0.0
	var b2 := -a
	if type == "lowpass":
		b0 = (1.0 - c) / 2.0
		b1 = 1.0 - c
		b2 = b0
	elif type == "highpass":
		b0 = (1.0 + c) / 2.0
		b1 = -1.0 - c
		b2 = b0
	var a0 := 1.0 / (1.0 + a)
	var c2 := 2.0 * c
	var am := 1.0 - a
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var from := int(at * RATE)
	var len_ := mini(int((d if round_ else rise + d * 1.6) * RATE), n)
	var k := 4.0 / d
	for i in len_:
		var x := rng.randf() - 0.5
		var y := (b0 * x + b1 * x1 + b2 * x2 + c2 * y1 - am * y2) * a0
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		var t := float(i) / RATE
		var env := 0.0
		if round_:
			env = sin(PI * i / len_)
			env *= env
		else:
			env = (t / rise if t < rise else exp(-(t - rise) * k)) * minf(1.0, (len_ - i) / 64.0)
		out[(from + i) % n] += y * peak * env

# ---------------------------------------------------------------- the fifteen beds
# stones humming: 55, 82.5, 110 and 165 Hz, each with a near twin so they beat slowly against each other
static func _stones() -> PackedFloat32Array:
	var out := _buf(8.0)
	var n := out.size()
	var k := TAU / n      # one turn in the loop
	var a1 := k * 440.0
	var a2 := k * 441.0
	var b1 := k * 660.0
	var b2 := k * 662.0
	var c1 := k * 880.0
	var c2 := k * 883.0
	var d1 := k * 1320.0
	var d2 := k * 1321.0
	for i in n:
		out[i] = 0.6 * sin(a1 * i) + 0.4 * sin(a2 * i + 1.0) + 0.7 * sin(b1 * i + 0.4) + 0.45 * sin(b2 * i + 2.1) \
			+ 0.7 * sin(c1 * i + 1.3) + 0.5 * sin(c2 * i + 3.0) + 0.5 * sin(d1 * i + 0.7) + 0.35 * sin(d2 * i + 4.0)
	return out

# a cave: a faint low rumble, and now and then a drip whose echo comes back three times, quieter each time
static func _drips() -> PackedFloat32Array:
	var rng := _rng(3251)
	var out := _buf(12.0, XF)
	var l1 := 0.0
	var l2 := 0.0
	for i in out.size():
		l1 += (rng.randf() - 0.5 - l1) * 0.04
		l2 += (l1 - l2) * 0.05
		out[i] = l2 * 0.75
	_seam(out)
	var at := 0.6
	while at < 11.4:
		var f := rng.randf_range(650.0, 1500.0)
		var p := rng.randf_range(0.45, 1.0)
		for e in 4:
			_ping(out, at + e * 0.14, f * (1.0 - 0.03 * e), f * (1.9 - 0.2 * e), 0.05, 0.25 * p * pow(0.36, e), 0.05 + 0.02 * e, 0.002 + 0.004 * e)
		at += rng.randf_range(0.8, 2.7)
	return out

# a thick-walled room: very low noise, almost nothing
static func _keep() -> PackedFloat32Array:
	var rng := _rng(3252)
	var out := _buf(8.0, XF)
	var l1 := 0.0
	var l2 := 0.0
	for i in out.size():
		l1 += (rng.randf() - 0.5 - l1) * 0.045
		l2 += (l1 - l2) * 0.06
		out[i] = l2
	_seam(out)
	return out

# leaves: high soft noise that swells and flutters, and a few birds far off
static func _leaves() -> PackedFloat32Array:
	var rng := _rng(3253)
	var out := _buf(12.0, XF)
	var n := out.size() - XF
	var lo := 0.0
	var hi := 0.0
	var k := 0.0
	var sw := TAU / n
	for b in range(0, out.size(), 128):
		var swell := 0.3 + 0.45 * (0.5 - 0.5 * cos(sw * 2.0 * b + 1.0)) + 0.25 * (0.5 - 0.5 * cos(sw * 3.0 * b + 2.6))
		for i in range(b, mini(b + 128, out.size())):
			var x := rng.randf() - 0.5
			lo += (x - lo) * 0.3
			hi += (x - lo - hi) * 0.4
			k += (x - k) * 0.0015
			out[i] = hi * swell * clampf(0.55 + k * 40.0, 0.12, 1.0)
	_seam(out)
	for c in [[1.7, 3700.0, 3], [6.4, 4300.0, 2], [9.8, 3300.0, 3]]:
		for j in c[2]:
			_ping(out, c[0] + j * 0.15, c[1] + 250.0 * j, c[1] - 700.0 + 250.0 * j, 0.09, 0.05, 0.07, 0.012)
	return out

# high airy wind, with glass singing faintly in it
static func _glass_wind() -> PackedFloat32Array:
	var rng := _rng(3254)
	var out := _buf(10.0, XF)
	var n := out.size() - XF
	var lo := 0.0
	var hi := 0.0
	var k := 0.0
	var sw := TAU / n
	for b in range(0, out.size(), 128):
		var swell := 0.35 + 0.4 * (0.5 - 0.5 * cos(sw * b + 0.5)) + 0.25 * (0.5 - 0.5 * cos(sw * 3.0 * b + 4.0))
		for i in range(b, mini(b + 128, out.size())):
			var x := rng.randf() - 0.5
			lo += (x - lo) * 0.45
			hi += (x - lo - hi) * 0.4
			k += (x - k) * 0.0008
			out[i] = hi * swell * clampf(0.6 + k * 45.0, 0.2, 1.0)
	_seam(out)
	_sine(out, 1568.0, 0.018, 0.0, 2, 0.9, 0.3)
	_sine(out, 2349.3, 0.014, 1.0, 3, 0.9, 2.2)
	_sine(out, 3136.0, 0.009, 2.0, 5, 0.95, 4.1)
	return out

# soft whispering that is never words: breaths of noise shaped like syllables, in short runs with long gaps
static func _whispers() -> PackedFloat32Array:
	var rng := _rng(3255)
	var out := _buf(14.0)
	var at := 0.5
	while at < 12.6:
		var near := rng.randf_range(0.35, 1.0)
		var count := rng.randi_range(3, 7)
		var mouth := rng.randf_range(0.85, 1.2)
		for s in count:
			var d := rng.randf_range(0.09, 0.24)
			var p := near * (0.5 + 0.5 * sin(PI * (s + 0.5) / count))
			if rng.randf() < 0.25:      # an s or a sh
				_puff(out, rng, at, "bandpass", rng.randf_range(3800.0, 6000.0) * mouth, 2.0, 0.5 * p, d * 0.8, 0.002, true)
			else:
				var f := rng.randf_range(700.0, 1900.0) * mouth
				_puff(out, rng, at, "bandpass", f, 3.0, p, d, 0.002, true)
				_puff(out, rng, at, "bandpass", f * rng.randf_range(1.9, 2.8), 4.0, 0.45 * p, d, 0.002, true)
			at += d * rng.randf_range(0.75, 1.1) + (0.12 if rng.randf() < 0.2 else 0.0)
		at += rng.randf_range(0.9, 2.4)
	return out

# a big warm hall: a low murmur that never settles, and a far wooden tick with the hall's tail on it
static func _hall() -> PackedFloat32Array:
	var rng := _rng(3256)
	var out := _buf(12.0, XF)
	var l0 := 0.0
	var l1 := 0.0
	var l2 := 0.0
	var k := 0.0
	for i in out.size():
		var x := rng.randf() - 0.5
		l0 += (x - l0) * 0.12
		l1 += (l0 - l1) * 0.1
		l2 += (l1 - l2) * 0.022
		k += (x - k) * 0.0006
		out[i] = (l1 - l2) * clampf(0.65 + k * 45.0, 0.3, 1.0)
	_seam(out)
	for h in [[2.3, 1.0], [7.1, 0.7], [10.2, 0.85]]:
		_puff(out, rng, h[0], "bandpass", 1250.0, 3.0, 0.2 * h[1], 0.012, 0.001)
		_ping(out, h[0], 520.0, 390.0, 0.03, 0.04 * h[1], 0.03)
		_puff(out, rng, h[0] + 0.01, "bandpass", 620.0, 0.9, 0.035 * h[1], 0.55, 0.03)
	return out

# near silence: a paper-soft noise
static func _hush() -> PackedFloat32Array:
	var rng := _rng(3257)
	var out := _buf(8.0, XF)
	var l1 := 0.0
	var l2 := 0.0
	for i in out.size():
		var x := rng.randf() - 0.5
		l1 += (x - l1) * 0.35
		l2 += (l1 - l2) * 0.08
		out[i] = l1 - l2
	_seam(out)
	return out

# a kettle nearly boiling: a hiss that swells and falls, water turning over under it, and a slow clock
static func _kettle() -> PackedFloat32Array:
	var rng := _rng(3258)
	var out := _buf(12.0, XF)
	var n := out.size() - XF
	var lo := 0.0
	var hi := 0.0
	var g := 0.0
	var k := 0.0
	var sw := TAU / n
	for b in range(0, out.size(), 128):
		var swell := 0.3 + 0.5 * (0.5 - 0.5 * cos(sw * b + 2.0)) + 0.2 * (0.5 - 0.5 * cos(sw * 2.0 * b + 0.3))
		for i in range(b, mini(b + 128, out.size())):
			var x := rng.randf() - 0.5
			lo += (x - lo) * 0.4
			hi += (x - lo - hi) * 0.35
			g += (x - g) * 0.05
			k += (x - k) * 0.004
			out[i] = (hi * 0.5 + g * clampf(k * 28.0, 0.0, 1.0) * 1.1) * swell
	_seam(out)
	for j in 8:
		var tock := j % 2 == 1
		_puff(out, rng, j * 1.5 + 0.4, "bandpass", 1700.0 if tock else 2200.0, 4.0, 0.7, 0.008, 0.001)
		_ping(out, j * 1.5 + 0.4, 900.0 if tock else 1150.0, 800.0 if tock else 1000.0, 0.02, 0.06, 0.02, 0.001)
	return out

# a bee passing: a low rough buzz that drifts in pitch, rising and falling over d seconds
static func _bee(out: PackedFloat32Array, at: float, d: float, f: float, peak: float) -> void:
	var n := out.size()
	var from := int(at * RATE)
	var len_ := int(d * RATE)
	var phase := 0.0
	for i in len_:
		var u := float(i) / len_
		var t := float(i) / RATE
		phase += TAU * f * (1.04 - 0.08 * u + 0.03 * sin(TAU * 0.9 * t) + 0.012 * sin(TAU * 5.3 * t)) / RATE
		var env := sin(PI * u)
		out[(from + i) % n] += (sin(phase) + 0.55 * sin(2.0 * phase + 0.6) + 0.3 * sin(3.0 * phase + 1.1)) \
			* (0.72 + 0.28 * sin(TAU * 27.0 * t)) * env * env * peak

# a greenhouse: damp air, slow drips landing on leaves, and a bee that comes and goes
static func _greenhouse() -> PackedFloat32Array:
	var rng := _rng(3259)
	var out := _buf(12.0, XF)
	var l1 := 0.0
	var l2 := 0.0
	for i in out.size():
		var x := rng.randf() - 0.5
		l1 += (x - l1) * 0.12
		l2 += (l1 - l2) * 0.03
		out[i] = (l1 - l2) * 0.22
	_seam(out)
	var at := 0.9
	while at < 11.3:
		var p := rng.randf_range(0.5, 1.0)
		_puff(out, rng, at, "bandpass", rng.randf_range(450.0, 900.0), 2.0, 0.5 * p, 0.03, 0.002)
		_ping(out, at, rng.randf_range(230.0, 300.0), 170.0, 0.04, 0.12 * p, 0.045, 0.003)
		if rng.randf() < 0.5:
			var f := rng.randf_range(1000.0, 1500.0)
			_ping(out, at + rng.randf_range(0.05, 0.09), f, f * 1.5, 0.03, 0.035 * p, 0.03)
		at += rng.randf_range(1.1, 2.6)
	_bee(out, 1.8, 3.6, 205.0, 0.04)
	_bee(out, 8.0, 2.4, 188.0, 0.024)
	return out

# a clock room: tick, tock, one each second, and gears turning faintly underneath
static func _ticking() -> PackedFloat32Array:
	var rng := _rng(3260)
	var out := _buf(8.0, XF)
	var n := out.size() - XF
	var l1 := 0.0
	var l2 := 0.0
	var teeth := TAU * 14.0 / RATE
	var w1 := TAU * 98.0 / RATE
	for i in out.size():
		var x := rng.randf() - 0.5
		l1 += (x - l1) * 0.22
		l2 += (l1 - l2) * 0.09
		out[i] = (l1 - l2) * (0.5 + 0.5 * sin(teeth * i)) * 0.11
	_seam(out)
	for i in n:
		out[i] += 0.008 * sin(w1 * i) * (1.0 + 0.5 * sin(teeth * i))
	for j in 8:
		var tock := j % 2 == 1
		_puff(out, rng, j + 0.25, "bandpass", 1900.0 if tock else 2600.0, 5.0, 0.5, 0.007, 0.0008)
		_ping(out, j + 0.25, 1050.0 if tock else 1400.0, 950.0 if tock else 1300.0, 0.02, 0.07, 0.016, 0.0008)
		_puff(out, rng, j + 0.25, "bandpass", 700.0, 1.2, 0.03, 0.09, 0.004)
	return out

# a slow high cluster of sines, each swelling in its own time, the lowest two beating
static func _shimmer() -> PackedFloat32Array:
	var out := _buf(8.0)
	_sine(out, 1318.5, 1.0, 0.0, 1, 0.8, 0.0)
	_sine(out, 1320.25, 0.6, 1.0, 2, 0.7, 2.0)
	_sine(out, 1975.5, 0.7, 2.0, 3, 0.9, 4.0)
	_sine(out, 2637.0, 0.5, 0.5, 5, 0.9, 5.2)
	_sine(out, 3520.0, 0.22, 4.0, 3, 0.95, 3.0)
	return out

# rain on the roof just overhead, heard through it: many soft thuds run together, and a low wash
static func _eaves() -> PackedFloat32Array:
	var rng := _rng(3262)
	var out := _buf(10.0, XF)
	var n := out.size() - XF
	var p1 := 0.0
	var p2 := 0.0
	var wash := 0.0
	var sw := TAU / n
	for b in range(0, out.size(), 128):
		var dens := 0.0045 * (0.8 + 0.2 * sin(sw * b + 1.0) + 0.12 * sin(sw * 3.0 * b))
		var inv := 2.0 / dens
		for i in range(b, mini(b + 128, out.size())):
			var x := rng.randf()
			var hit := 0.0
			if x < dens:
				hit = x * inv - 1.0
				hit *= hit * hit * 30.0
			p1 += (hit - p1) * 0.13
			p2 += (p1 - p2) * 0.13
			wash += (x - 0.5 - wash) * 0.04
			out[i] = p2 + wash * 0.8
	_seam(out)
	return out

# a faint warm hum, and small magical crackles in ones and twos
static func _crackle() -> PackedFloat32Array:
	var rng := _rng(3263)
	var out := _buf(10.0)
	var n := out.size()
	var k := TAU / n
	var a1 := k * 1100.0
	var a2 := k * 1102.0
	var b1 := k * 1650.0
	var c1 := k * 2203.0
	for i in n:
		out[i] = 0.035 * (sin(a1 * i) + 0.7 * sin(a2 * i + 1.0) + 0.6 * sin(b1 * i + 2.0) + 0.3 * sin(c1 * i))
	var at := 0.5
	while at < 9.5:
		for j in rng.randi_range(1, 3):
			var t := at + j * rng.randf_range(0.03, 0.11)
			var p := rng.randf_range(0.3, 1.0)
			_puff(out, rng, t, "bandpass", rng.randf_range(2500.0, 6500.0), 1.5, 0.75 * p, rng.randf_range(0.003, 0.01), 0.0006)
			if rng.randf() < 0.45:
				var f := rng.randf_range(2400.0, 5000.0)
				_ping(out, t, f, f * 1.25, 0.03, 0.035 * p, 0.05, 0.001)
		at += rng.randf_range(0.5, 1.9)
	return out

# two or three slow tones that bend away from their pitch and come back, over soft breathing
static func _wild() -> PackedFloat32Array:
	var rng := _rng(3264)
	var out := _buf(10.0, XF)
	var n := out.size() - XF
	var l1 := 0.0
	var l2 := 0.0
	var sw := TAU / n
	for b in range(0, out.size(), 128):
		var breath := sin(sw * 1.5 * b)
		breath = 0.2 + 0.8 * breath * breath
		for i in range(b, mini(b + 128, out.size())):
			var x := rng.randf() - 0.5
			l1 += (x - l1) * 0.25
			l2 += (l1 - l2) * 0.05
			out[i] = (l1 - l2) * breath * 0.55
	_seam(out)
	# each tone: f0 + d * sin(turns round the loop), so its phase is f0's own plus a cosine and it closes exactly
	var w1 := TAU * roundf(196.0 * 10.0) / n
	var w2 := TAU * roundf(261.63 * 10.0) / n
	var w3 := TAU * roundf(392.0 * 10.0) / n
	var d1 := 13.0 * 10.0 / 1.0
	var d2 := 18.0 * 10.0 / 2.0
	var d3 := 22.0 * 10.0 / 3.0
	for b in range(0, n, 64):
		var g1 := 0.05 * (0.35 + 0.65 * (0.5 - 0.5 * cos(sw * 2.0 * b)))
		var g2 := 0.04 * (0.25 + 0.75 * (0.5 - 0.5 * cos(sw * 3.0 * b + 2.0)))
		var g3 := 0.022 * (0.1 + 0.9 * (0.5 - 0.5 * cos(sw * b + 4.0)))
		for i in range(b, mini(b + 64, n)):
			out[i] += g1 * sin(w1 * i - d1 * cos(sw * i)) + g2 * sin(w2 * i - d2 * cos(sw * 2.0 * i + 1.5)) \
				+ g3 * sin(w3 * i - d3 * cos(sw * 3.0 * i + 3.5))
	return out

## a style's bed, by styles.json sound.bed: a seamless loop, built the first time it is asked for
static func loop(kind: String) -> AudioStreamWAV:
	if not kind in LOOPS:
		kind = "keep"
	var key := "loop " + kind
	if made.has(key):
		return made[key]
	var out: PackedFloat32Array
	var peak := 0.3
	match kind:
		"stones": out = _stones()
		"drips": out = _drips()
		"leaves": out = _leaves()
		"glass_wind": out = _glass_wind()
		"whispers": out = _whispers()
		"hall": out = _hall()
		"hush":
			out = _hush()
			peak = 0.12
		"kettle": out = _kettle()
		"greenhouse": out = _greenhouse()
		"ticking": out = _ticking()
		"shimmer": out = _shimmer()
		"eaves": out = _eaves()
		"crackle": out = _crackle()
		"wild": out = _wild()
		_:
			out = _keep()
			peak = 0.2
	made[key] = _wav(_turn(out), true, peak)
	return made[key]

# ---------------------------------------------------------------- the notes
# one ringing part of a struck thing: a sine that dies away at its own rate (left out if too high to be made)
static func _part(out: PackedFloat32Array, f: float, amp: float, rate: float, ph := 0.0) -> void:
	if f > RATE * 0.45:
		return
	var w := TAU * f / RATE
	var k := exp(-rate / RATE)
	var e := amp
	for i in out.size():
		out[i] += e * sin(w * i + ph)
		e *= k

# a short rise at the start, and a fade at the very end so the cut is never heard
static func _shape(out: PackedFloat32Array, rise: float, fade: float) -> void:
	var n := out.size()
	var r := mini(int(rise * RATE), n)
	for i in r:
		out[i] *= float(i) / r
	var f := mini(int(fade * RATE), n)
	for i in f:
		out[n - 1 - i] *= float(i) / f

## a small made sound at a pitch: bell, glass, stone, chime, creak, tick, pluck, drip, whoosh
static func note(kind: String, hz := 440.0) -> AudioStreamWAV:
	if not kind in NOTES:
		kind = "chime"
	if not hz > 20.0:      # also catches a pitch that is not a number
		hz = 20.0
	hz = minf(hz, 8000.0)
	var key := "note %s %d" % [kind, int(hz)]
	if made.has(key):
		return made[key]
	var rng := _rng(hash(kind) + int(hz))
	var out: PackedFloat32Array
	match kind:
		"bell":      # struck bronze: partials that are not a harmonic row, the low ones ringing longest
			out = _buf(3.6)
			_part(out, hz, 1.0, 1.0)
			_part(out, hz * 1.003, 0.3, 1.1, 1.0)      # a bell is never quite round: its hum warbles
			_part(out, hz * 2.0, 0.6, 1.5)
			_part(out, hz * 2.4, 0.45, 2.1)
			_part(out, hz * 3.0, 0.3, 2.9)
			_part(out, hz * 4.2, 0.2, 4.2)
			_part(out, hz * 5.4, 0.12, 6.0)
			_shape(out, 0.0025, 0.12)
		"glass":      # a wine glass: nearly one pure tone, two close modes beating
			out = _buf(2.0)
			_part(out, hz, 1.0, 2.3)
			_part(out, hz + 2.3, 0.55, 2.5, 0.8)
			_part(out, hz * 2.32, 0.1, 6.0)
			_part(out, hz * 4.25, 0.04, 12.0)
			_shape(out, 0.003, 0.08)
		"stone":      # a soft mallet on a singing stone: a round tone with breath in it
			out = _buf(2.5)
			_part(out, hz, 1.0, 1.9)
			_part(out, hz * 2.0, 0.16, 5.0)
			_part(out, hz * 3.01, 0.07, 9.0)
			_puff(out, rng, 0.0, "bandpass", hz, 7.0, 3.2, 0.9, 0.02)
			_puff(out, rng, 0.0, "bandpass", minf(hz * 4.0, 6000.0), 1.0, 0.12, 0.25, 0.01)
			_shape(out, 0.014, 0.1)
		"creak":      # a board: a rough saw of a tone sliding up, sticking and slipping
			out = _buf(0.4)
			var rough := 0.0
			var phase := 0.0
			var soft := 0.0
			var res := 0.0
			var n := out.size()
			for i in n:
				var u := float(i) / n
				rough += (rng.randf() - 0.5 - rough) * 0.012
				phase = fmod(phase + hz * (0.78 + 0.42 * u + 2.2 * rough) / RATE, 1.0)
				soft += (2.0 * phase - 1.0 - soft) * 0.3
				res += (soft - res) * 0.06
				out[i] = (soft - res) * clampf(0.55 + 9.0 * rough, 0.1, 1.2) * pow(sin(PI * u), 0.7)
			_shape(out, 0.01, 0.03)
		"tick":      # a clock's tick: a click of wood and a breath of pitch
			out = _buf(0.2)
			_puff(out, rng, 0.0, "bandpass", hz, 4.0, 1.0, 0.008, 0.0008)
			_ping(out, 0.0, hz, hz * 0.9, 0.02, 0.12, 0.016, 0.0008)
			_puff(out, rng, 0.0, "bandpass", hz * 0.35, 1.2, 0.05, 0.08, 0.004)
		"pluck":      # a soft plucked string: a harmonic row, the high ones gone first
			out = _buf(1.6)
			for h in range(1, 8):
				_part(out, hz * h, sin(PI * h * 0.22) / pow(h, 1.3), 2.2 + 1.5 * h)
			_shape(out, 0.004, 0.06)
		"drip":      # a water drip, its pitch rising a little as it lands
			out = _buf(0.3)
			_ping(out, 0.0, hz, hz * 1.3, 0.06, 1.0, 0.07, 0.002)
			_ping(out, 0.0, hz * 0.5, hz * 0.42, 0.03, 0.2, 0.03, 0.003)
			_puff(out, rng, 0.0, "bandpass", minf(hz * 4.0, 7000.0), 1.0, 0.06, 0.015, 0.001)
		"whoosh":      # a soft airy swell; hz is how bright it is
			out = _buf(0.8)
			var l1 := 0.0
			var l2 := 0.0
			var n := out.size()
			for i in n:
				var u := float(i) / n
				var env := sin(PI * pow(u, 0.6))
				var a := clampf(TAU * hz * (0.5 + 0.9 * env) / RATE, 0.01, 0.9)
				l1 += (rng.randf() - 0.5 - l1) * a
				l2 += (l1 - l2) * a
				out[i] = l2 * env * env
			_shape(out, 0.02, 0.05)
		_:      # chime: a small bright bar
			out = _buf(1.4)
			_part(out, hz, 1.0, 3.4)
			_part(out, hz * 2.756, 0.45, 7.5)
			_part(out, hz * 5.404, 0.2, 15.0)
			_puff(out, rng, 0.0, "bandpass", minf(hz * 6.0, 8000.0), 1.5, 0.25, 0.004, 0.0005)
			_shape(out, 0.0012, 0.05)
	made[key] = _wav(out, false, 0.6)
	return made[key]
