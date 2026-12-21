extends Node
## The forest's sound (scripts/forest.gd): wind in the leaves, the brook where it runs, birds by day and a dawn chorus,
## crickets and frogs at night, rain on the canopy, the sea far below as you get near it, and the little sounds of the
## things you do. The birds, insects, brook, leaves, frogs and chimes are made here from numbers, so no recordings are added;
## rain, thunder, the owl, footsteps and the sea reuse the castle's own.

const RATE := 22050
const World := preload("res://scripts/forest_world.gd")

var host: Node3D
var leaves: AudioStreamPlayer
var brook: AudioStreamPlayer3D
var crickets: AudioStreamPlayer
var seas: AudioStreamPlayer
var wind: AudioStreamPlayer
var rain_snd := []
var birds := []
var frog: AudioStreamWAV
var chime_wav: AudioStreamWAV
var splash_wav: AudioStreamWAV
var next_bird := 3.0
var next_frog := 4.0
var next_owl := 30.0
var rng := RandomNumberGenerator.new()

func setup(h: Node3D) -> void:
	host = h
	rng.seed = 77
	leaves = _player(_leaves(), -22.0)
	crickets = _player(_crickets(), -80.0)
	brook = AudioStreamPlayer3D.new()
	brook.stream = _brook()
	brook.unit_size = 2.0
	brook.max_distance = 22.0
	brook.volume_db = -20.0
	add_child(brook)
	brook.play()
	seas = _loop("sea_surf_distant", -80.0)
	wind = _loop("wind_storm", -80.0)
	for f in ["wings/rain/rain_ambient_drizzle", "wings/rain/rain_ambient_steady", "wings/rain/rain_ambient_storm"]:
		rain_snd.append(_loop(f, -80.0))
	for i in 5:
		birds.append(_bird(i))
	frog = _frog()
	chime_wav = _chime()
	splash_wav = _splash()

# ---------------------------------------------------------------- players
func _player(s: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.play(rng.randf() * 2.0)
	return p

func _loop(file: String, db: float) -> AudioStreamPlayer:
	var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % file)
	s = s.duplicate()
	s.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.play(rng.randf() * 10.0)
	return p

func once(file: String, db: float, at := Vector3.INF, pitch := 1.0) -> void:
	var path := "res://audio/%s.ogg" % file
	if not ResourceLoader.exists(path):
		return
	play(load(path), db, at, pitch)

func play(s: AudioStream, db: float, at := Vector3.INF, pitch := 1.0) -> void:
	var p
	if at == Vector3.INF:
		p = AudioStreamPlayer.new()
	else:
		p = AudioStreamPlayer3D.new()
		p.unit_size = 5.0
		p.max_db = 3.0
		p.position = at
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func footstep(wade: bool, bridge: bool) -> void:
	if wade:
		play(splash_wav, -18.0, Vector3.INF, rng.randf_range(1.3, 1.7))
		return
	once("footstep_fir_%d" % (rng.randi() % 4 + 1), -22.0 if not bridge else -18.0, Vector3.INF, rng.randf_range(0.62, 0.74) if not bridge else rng.randf_range(0.95, 1.05))

func splash(at: Vector3) -> void:
	play(splash_wav, -6.0, at, rng.randf_range(0.8, 1.1))

func chime(pitch: float) -> void:
	play(chime_wav, -12.0, Vector3.INF, pitch)

func gust(k: float) -> void:
	pass

## once a frame: the mix follows the hour, the weather, where you are
func tick(dt: float) -> void:
	var cur: Dictionary = host.cur
	if cur.is_empty():
		return
	var night: float = host.night
	var r: float = cur.get("rain", 0.0)
	var hour: float = host.hour_f
	var gust: float = host.gust
	leaves.volume_db = -24.0 + 9.0 * gust + 5.0 * r
	leaves.pitch_scale = 0.9 + 0.2 * gust
	var drizzle := clampf(1.0 - absf(r - 0.3) / 0.35, 0.0, 1.0) if r > 0.02 else 0.0
	var steady := clampf(1.0 - absf(r - 0.65) / 0.35, 0.0, 1.0) if r > 0.02 else 0.0
	var storm := clampf((r - 0.6) / 0.4, 0.0, 1.0)
	rain_snd[0].volume_db = _db(drizzle, -15.0)
	rain_snd[1].volume_db = _db(steady, -13.0)
	rain_snd[2].volume_db = _db(storm, -12.0)
	wind.volume_db = -80.0 if r < 0.55 else -24.0 + 6.0 * storm
	crickets.volume_db = _db(night * (1.0 - r) * (1.0 - host.fog_k * 0.6), -23.0)
	# the sea: louder as the path nears the coast, and at the overlook
	var p: Vector2 = host.pos
	var near_sea := clampf((p.y - 150.0) / 60.0, 0.0, 1.0)
	var lk: Array = host.world.clearing("bench")
	near_sea = maxf(near_sea, clampf(1.0 - Vector2(lk[2], lk[3]).distance_to(p) / 30.0, 0.0, 1.0) * 0.8)
	var rc: Vector3 = host.build.spots.root_crest      # the first sea view: the surf comes up through the canopy hole
	near_sea = maxf(near_sea, clampf(1.0 - Vector2(rc.x, rc.z).distance_to(p) / 18.0, 0.0, 1.0) * 0.6)
	seas.volume_db = _db(near_sea, -16.0)
	# no streams (art direction 4.6): the "brook" is a soft trickle and drip in the nearer wet hollow
	var best := Vector3.ZERO
	var bd := 1e9
	for h in World.HOLLOWS:
		var d := Vector2(h.x, h.y).distance_squared_to(p)
		if d < bd:
			bd = d
			best = h
	brook.position = Vector3(best.x, host.world.height(best.x, best.y) + 0.2, best.y)
	# birds by day (a chorus at dawn), frogs and the owl at night
	next_bird -= dt
	var day := 1.0 - night
	var chorus := 1.0 + 2.5 * clampf(1.0 - absf(hour - 6.5) / 2.0, 0.0, 1.0)
	if next_bird <= 0.0:
		next_bird = rng.randf_range(2.0, 7.0) / chorus
		if day > 0.4 and r < 0.6:
			var a := rng.randf() * TAU
			var at: Vector3 = host.cam.position + Vector3(cos(a) * rng.randf_range(8.0, 26.0), rng.randf_range(5.0, 14.0), sin(a) * rng.randf_range(8.0, 26.0))
			play(birds[rng.randi() % birds.size()], rng.randf_range(-16.0, -8.0) - 6.0 * r, at, rng.randf_range(0.9, 1.15))
	next_owl -= dt
	if next_owl <= 0.0:
		next_owl = rng.randf_range(30.0, 80.0)
		if night > 0.6 and r < 0.5:
			once("owl_hoot_distant", -14.0, host.cam.position + Vector3(rng.randf_range(-30, 30), 10.0, rng.randf_range(-30, 30)))

func _db(k: float, top: float) -> float:
	return -80.0 if k < 0.02 else top + 20.0 * log(k) / log(10.0)

# ---------------------------------------------------------------- the made sounds
func _wav(data: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		var s := clampi(int(data[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size()
	return w

## a seamless loop: the last half-second is faded into the first
func _seam(d: PackedFloat32Array, fade: int) -> PackedFloat32Array:
	var n := d.size() - fade
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = d[i]
	for i in fade:
		var t := float(i) / fade
		out[i] = d[i] * t + d[n + i] * (1.0 - t)
	return out

## leaves: soft brown noise, swelling and falling like air moving through a canopy
func _leaves() -> AudioStreamWAV:
	var n := int(RATE * 7.5)
	var d := PackedFloat32Array()
	d.resize(n)
	var a := 0.0
	var b := 0.0
	var hi := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		a += (w - a) * 0.08
		b += (a - b) * 0.25
		hi = a - b
		var swell := 0.55 + 0.3 * sin(t * 0.9) + 0.15 * sin(t * 2.3 + 1.0)
		d[i] = (b * 1.6 + hi * 0.9) * swell * 0.6
	return _wav(_seam(d, RATE / 2), true)

## the brook: bubbling mid-range noise with quick random gurgles
func _brook() -> AudioStreamWAV:
	var n := int(RATE * 5.5)
	var d := PackedFloat32Array()
	d.resize(n)
	var lo := 0.0
	var lo2 := 0.0
	var g := 0.0
	var gt := 0.0
	var gf := 300.0
	var ph := 0.0
	for i in n:
		var w := rng.randf_range(-1.0, 1.0)
		lo += (w - lo) * 0.3
		lo2 += (lo - lo2) * 0.05
		var band := lo - lo2
		gt -= 1.0 / RATE
		if gt <= 0.0:
			gt = rng.randf_range(0.03, 0.18)
			gf = rng.randf_range(250.0, 900.0)
			g = rng.randf_range(0.1, 0.5)
		g *= 0.9993
		gf *= 1.00004
		ph += TAU * gf / RATE
		d[i] = band * 0.9 + sin(ph) * g * 0.25
	return _wav(_seam(d, RATE / 3), true)

## crickets: two of them, a little out of step
func _crickets() -> AudioStreamWAV:
	var n := int(RATE * 4.0)
	var d := PackedFloat32Array()
	d.resize(n)
	for c in 2:
		var f := 4300.0 + c * 450.0
		var period := 0.62 + c * 0.17
		var off := c * 0.23
		for i in n:
			var t := float(i) / RATE
			var tt := fmod(t + off, period)
			if tt < 0.12:
				var pulse := fmod(tt, 0.04)
				if pulse < 0.022:
					var env := sin(PI * pulse / 0.022)
					d[i] += sin(TAU * f * t) * env * 0.18
	return _wav(_seam(d, RATE / 4), true)

## birdsong: five little made-up songs
func _bird(kind: int) -> AudioStreamWAV:
	var notes := []
	match kind:
		0:      # a falling whistle twice
			notes = [[0.0, 0.32, 3400.0, 2500.0], [0.45, 0.32, 3300.0, 2400.0]]
		1:      # a robin-ish phrase
			for i in 6:
				var f := rng.randf_range(2200.0, 3600.0)
				notes.append([i * 0.16, 0.12, f, f * rng.randf_range(0.85, 1.15)])
		2:      # a wren's quick trill
			for i in 14:
				notes.append([i * 0.055, 0.04, 4200.0 + (i % 2) * 500.0, 3900.0])
		3:      # a rising question
			notes = [[0.0, 0.22, 2200.0, 3200.0], [0.3, 0.12, 3200.0, 3000.0], [0.48, 0.25, 2600.0, 3600.0]]
		_:      # a varied thrush: one long buzzy note
			notes = [[0.0, 0.9, 2900.0, 2850.0]]
	var length := 0.0
	for nt in notes:
		length = maxf(length, nt[0] + nt[1])
	var n := int(RATE * (length + 0.1))
	var d := PackedFloat32Array()
	d.resize(n)
	for nt in notes:
		var s0 := int(nt[0] * RATE)
		var cnt := int(nt[1] * RATE)
		var ph := 0.0
		for j in cnt:
			var t := float(j) / cnt
			var f: float = lerpf(nt[2], nt[3], t)
			ph += TAU * f / RATE
			var env := sin(PI * t) * (0.8 + 0.2 * sin(TAU * 30.0 * t * nt[1]))
			var v := sin(ph) * 0.8 + sin(ph * 2.0) * 0.12
			if kind == 4:
				v *= 0.6 + 0.4 * sin(TAU * 55.0 * j / RATE)
			if s0 + j < n:
				d[s0 + j] += v * env * 0.4
	return _wav(d)

func _frog() -> AudioStreamWAV:
	var n := int(RATE * 0.32)
	var d := PackedFloat32Array()
	d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		ph += TAU * lerpf(150.0, 120.0, t) / RATE
		var saw := fmod(ph / TAU, 1.0) * 2.0 - 1.0
		var am := 0.5 + 0.5 * sin(TAU * 28.0 * i / RATE)
		d[i] = saw * am * sin(PI * t) * 0.35
	return _wav(d)

func _chime() -> AudioStreamWAV:
	var n := int(RATE * 2.2)
	var d := PackedFloat32Array()
	d.resize(n)
	var base := 880.0
	var parts := [[1.0, 0.6, 1.2], [2.76, 0.3, 0.6], [5.4, 0.15, 0.35], [1.5, 0.25, 0.9]]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for p in parts:
			v += p[1] * sin(TAU * base * p[0] * t) * exp(-t / p[2])
		# three notes, a little arpeggio
		var t2 := t - 0.18
		if t2 > 0.0:
			v += 0.4 * sin(TAU * base * 1.26 * t2) * exp(-t2 / 0.9)
		var t3 := t - 0.36
		if t3 > 0.0:
			v += 0.35 * sin(TAU * base * 1.5 * t3) * exp(-t3 / 1.0)
		d[i] = v * minf(1.0, t * 300.0) * 0.3
	return _wav(d)

func _splash() -> AudioStreamWAV:
	var n := int(RATE * 0.45)
	var d := PackedFloat32Array()
	d.resize(n)
	var lo := 0.0
	for i in n:
		var t := float(i) / n
		lo += (rng.randf_range(-1.0, 1.0) - lo) * lerpf(0.6, 0.15, t)
		d[i] = lo * exp(-t * 6.0) * 0.8
	return _wav(d)
