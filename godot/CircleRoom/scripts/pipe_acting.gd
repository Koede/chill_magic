class_name PipeActing
extends Node
## How the two helpers look while they smoke: eyes closing on the draw, a contented moment holding it, the smoke let
## out with chin up, now and then a small cough with a hand to the mouth, and the other one asking if she is alright.
## It lays faces and small body movements over whatever bath_folk.gd has just posed, so it must run after it.

const ASK := {
	"elenwe": ["Are you alright??", "Wynn? Are you alright??", "Oh! Are you alright??"],
	"wynn": ["Are you alright??", "Elenwë? Are you alright??", "Goodness, are you alright??"],
}
const ASK_YOU := ["Are you alright??", "Oh! Are you alright?? Sit up a little."]
const REPLY := {
	"elenwe": ["Perfectly. [cough] That was entirely deliberate. [giggle]", "Quite alright. The smoke and I had a difference of opinion. [snort] Ow, my nose.", "Fine, fine. [giggle] Stop looking so pleased."],
	"wynn": ["[cough] I am a ghost. I have no idea how that happened. [giggle]", "Yes. [cough] Do not you dare write that down. [snort]", "Alright, yes. [giggle] I merely forgot how breathing goes."],
}
const GIGGLE := {                      # what the other one says once the afterglow has her giggling too
	"elenwe": ["[snort] Oh no, I snorted. Nobody saw that.", "[giggle] Stop it, you are making it worse."],
	"wynn": ["[giggle] I am sorry, I cannot stop. It is the hands. It is always the hands.", "[soft snort] How undignified. I adore it."],
}
const SHAPES := ["Fcl_EYE_Close", "Fcl_MTH_U", "Fcl_MTH_O", "Fcl_MTH_A", "Fcl_MTH_Fun", "Fcl_BRW_Fun", "Fcl_BRW_Sorrow", "Fcl_BRW_Surprised"]
const PULSES := [0.0, 0.34, 0.78]       # the three little jerks of a cough

var p                                   # the pipe ritual
var b
var acts := {}                          # "elenwe"/"wynn" -> {"name", "t", "secs", "at"}
var shown := {}                         # smoothed face and body values
var coughed := {}
var asked := 0
var peak_close := {}                    # how far each one's eyes have closed on a draw (the self-check reads it)
var _streams := {}

func setup(ritual) -> void:
	p = ritual
	b = ritual.b
	process_priority = 20

func act(who: String, name_: String, secs: float, at := "") -> void:
	if acts.has(who) and acts[who].name == "cough" and name_ != "cough":
		return
	acts[who] = {"name": name_, "t": 0.0, "secs": secs, "at": at}

func doing(who: String) -> String:
	return acts[who].name if acts.has(who) else ""

# one of them coughs; a moment later the other asks after her, and she answers
func cough(who: String) -> void:
	coughed[who] = coughed.get(who, 0) + 1
	acts[who] = {"name": "cough", "t": 0.0, "secs": 1.8, "at": ""}
	sound(who)
	var other: String = "wynn" if who == "elenwe" else "elenwe"
	if not b.folk.has(p.WHO[other]):
		return
	_later(1.0, func():
		asked += 1
		act(other, "worried", 3.4, who)
		_line(other, ASK[other]))
	_later(3.6, func():
		_line(who, REPLY[who])
		act(who, "laugh", 2.6, other)
		act(other, "laugh", 2.6, who))
	_later(6.4, func(): afterglow(who, false))
	_later(7.4, func(): _line(other, GIGGLE[other]))

# the loose, goofy, mellow stretch after a puff: heavy half-lids, slow blinks, a slumped lolling head, giggle fits, and a line
func afterglow(who: String, say_ := true) -> void:
	if acts.has(who) and acts[who].name == "cough":
		return
	act(who, "giddy", 7.0)
	if say_:
		_later(1.6, func(): p.say(who, "buzz"))

# you held it far too long: they both look, and one asks
func you_coughed() -> void:
	sound("you")
	_later(0.9, func():
		var who: String = "wynn" if randf() < 0.5 and b.folk.has("second") else "elenwe"
		asked += 1
		act(who, "worried", 3.0)
		_line(who, ASK_YOU))

func _line(who: String, pool: Array) -> void:
	b.use._note("%s: %s" % [p.NAMES[who], pool[randi() % pool.size()]], 4.0)
	if b.actors != null:
		b.actors.talk(p.WHO[who])

func _later(secs: float, fn: Callable) -> void:
	get_tree().create_timer(secs / p.quick).timeout.connect(func():
		if p.active:
			fn.call())

func reset() -> void:
	acts.clear()
	for who in shown:
		var f = _figure(who)
		if f != null:
			for s in SHAPES:
				b.actors._shape(f, s, 0.0)
	shown.clear()

func _figure(who: String):
	if b.actors == null or not b.actors.folk_ids.has(p.WHO[who]):
		return null
	return b.actors.folk_ids[p.WHO[who]]

func _head(f: Dictionary) -> Vector3:
	var skel: Skeleton3D = f.skel
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")).origin

func _add(f: Dictionary, bone: String, q: Quaternion) -> void:
	var skel: Skeleton3D = f.skel
	var i := skel.find_bone(bone)
	if i < 0:
		return
	var parent := skel.get_bone_parent(i)
	var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	var local := (above.inverse() * Basis(q) * above).get_rotation_quaternion()
	skel.set_bone_pose_rotation(i, local * skel.get_bone_pose_rotation(i))

# called by the ritual each frame, after it has moved the hands
func step(dt: float) -> void:
	for who in p.WHO:
		var f = _figure(who)
		if f == null:
			continue
		var want := {"eyes": 0.12, "u": 0.0, "o": 0.0, "a": 0.0, "smile": 0.25, "happy": 0.0, "sad": 0.0, "wide": 0.0, "back": 0.0, "tilt": 0.0, "turn": 0.0}
		var jerk := 0.0
		var hand := 0.0
		var loose: float = clampf(p.level * 2.0, 0.0, 1.0)      # the more she has had, the looser she sits
		var clock: float = Time.get_ticks_msec() / 1000.0 + float(who.hash() % 7)
		want.eyes += 0.2 * loose + 0.12 * loose * maxf(0.0, sin(clock * 0.8))   # heavy lids, a slow blink now and then
		want.smile += 0.35 * loose
		want.tilt += loose * (0.05 + 0.04 * sin(clock * 0.9))
		want.back -= 0.03 * loose                               # a little slump
		want.turn += loose * 0.07 * sin(clock * 0.55)
		if acts.has(who):
			var s: Dictionary = acts[who]
			s.t += dt
			var t: float = s.t
			match s.name:
				"reach":        # she looks to the pipe and leans to meet it
					want.merge({"u": 0.2, "back": -0.05, "wide": 0.15}, true)
				"draw":         # eyes close, lips round the stem, the chest fills
					var k := minf(1.0, t / 0.9)
					want.merge({"eyes": k, "u": 0.65, "back": 0.09 * k, "tilt": 0.05, "smile": 0.0}, true)
				"hold":         # a moment to enjoy it
					want.merge({"eyes": 1.0, "smile": 0.8, "happy": 0.4, "back": 0.08, "tilt": 0.16}, true)
				"blow":         # chin up, a long slow breath out
					want.merge({"eyes": 0.75, "o": 0.55, "back": 0.03, "tilt": 0.2, "smile": 0.0}, true)
				"bliss":
					want.merge({"eyes": 0.8 if t < s.secs * 0.6 else 0.3, "smile": 1.0, "happy": 0.7, "tilt": 0.08, "back": 0.04}, true)
				"coy":          # caught out: a glance away, a small smile, shoulders in
					want.merge({"eyes": 0.3, "smile": 0.75, "happy": 0.3, "turn": (0.35 if who == "wynn" else -0.35), "tilt": 0.14, "back": -0.04, "wide": 0.25}, true)
				"sip":          # lips pursed to a kiss, leaning to the cloud, eyes half shut and now and then a peek at you
					var peek := smoothstep(0.75, 0.95, sin(t * 1.3 + (1.0 if who == "wynn" else 2.4)))
					want.merge({"eyes": lerpf(0.7, 0.15, peek), "u": 1.0, "o": 0.0, "smile": 0.0, "happy": 0.25, "back": -0.1, "tilt": -0.06, "wide": 0.2 * peek}, true)
					if not p.share.is_empty():
						var sk: Skeleton3D = f.skel
						var to_c: Vector3 = sk.global_transform.basis.inverse() * (p.share.centre - _head(f))
						want.turn = clampf(Vector3(0, 0, -1).signed_angle_to(Vector3(to_c.x, 0, to_c.z).normalized(), Vector3.UP), -0.9, 0.9) * 0.8
				"cough":
					for at in PULSES:
						var u: float = (t - at) / 0.26
						if u > 0.0 and u < 1.0:
							jerk = maxf(jerk, sin(u * PI))
					want.merge({"eyes": 0.95 if t < 1.35 else 0.4, "a": 0.7 * jerk, "sad": 0.7, "smile": 0.0}, true)
					hand = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(1.35, 1.8, t))
				"worried":
					want.merge({"eyes": 0.0, "wide": 0.8, "sad": 0.5, "o": 0.15 if t < 0.5 else 0.0, "smile": 0.0, "back": -0.08}, true)
				"giddy":
					var k := minf(1.0, t / 0.8) * (1.0 - smoothstep(s.secs - 1.2, s.secs, t))
					var fit := maxf(0.0, sin(t * 2.3 - 0.6))       # now and then a giggle fit takes her
					fit = smoothstep(0.55, 0.95, fit)
					want.merge({"eyes": (0.5 + 0.12 * sin(t * 1.4)) * k, "smile": 1.0, "happy": 0.7 * k, "back": -0.07 * k, "tilt": (0.15 + 0.07 * sin(t * 1.1)) * k + 0.05 * fit * sin(t * 14.0),
						"a": 0.28 * fit * maxf(0.0, sin(t * 12.0))}, true)
				"laugh":
					want.merge({"eyes": 0.65, "smile": 1.0, "happy": 1.0, "a": 0.25 * maxf(0.0, sin(t * 13.0)) if t < 1.2 else 0.0, "tilt": 0.05 * sin(t * 13.0) if t < 1.2 else 0.0}, true)
			if s.at != "" and _figure(s.at) != null:
				var skel: Skeleton3D = f.skel
				var to: Vector3 = skel.global_transform.basis.inverse() * (_head(_figure(s.at)) - _head(f))
				want.turn = clampf(Vector3(0, 0, -1).signed_angle_to(Vector3(to.x, 0, to.z).normalized(), Vector3.UP), -0.9, 0.9)
			if s.t >= s.secs:
				acts.erase(who)
		if not shown.has(who):
			shown[who] = want.duplicate()
		var v: Dictionary = shown[who]
		var ease_ := 1.0 - exp(-7.0 * dt)
		for key in want:
			v[key] = lerpf(v[key], want[key], 1.0 if key == "a" else ease_)
		var b_ = b.actors
		var blink := 0.0
		for m in f.faces:
			var i: int = m.find_blend_shape_by_name("Fcl_EYE_Close")
			if i >= 0:
				blink = m.get_blend_shape_value(i)
				break
		b_._shape(f, "Fcl_EYE_Close", maxf(blink, v.eyes))
		if doing(who) == "draw" or doing(who) == "hold":
			peak_close[who] = maxf(peak_close.get(who, 0.0), v.eyes)
		b_._shape(f, "Fcl_MTH_U", v.u)
		b_._shape(f, "Fcl_MTH_O", v.o)
		if v.a > 0.01:
			b_._shape(f, "Fcl_MTH_A", v.a)
		b_._shape(f, "Fcl_MTH_Fun", v.smile)
		b_._shape(f, "Fcl_BRW_Fun", v.happy)
		b_._shape(f, "Fcl_BRW_Sorrow", v.sad)
		b_._shape(f, "Fcl_BRW_Surprised", v.wide)
		_add(f, "J_Bip_C_Spine", Quaternion(Vector3.RIGHT, v.back * 0.6 - 0.13 * jerk))
		_add(f, "J_Bip_C_UpperChest", Quaternion(Vector3.RIGHT, v.back - 0.16 * jerk))
		_add(f, "J_Bip_C_Neck", Quaternion(Vector3.UP, v.turn * 0.4) * Quaternion(Vector3.RIGHT, v.tilt * 0.5 - 0.12 * jerk))
		_add(f, "J_Bip_C_Head", Quaternion(Vector3.UP, v.turn * 0.5) * Quaternion(Vector3.RIGHT, v.tilt - 0.2 * jerk))
		if hand > 0.01:
			# the hand that is not holding the pipe comes up in front of her mouth
			var skel: Skeleton3D = f.skel
			var free := "L" if who == "wynn" else "R"
			var at: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_Hand" % free)).origin
			var mouth: Vector3 = skel.global_transform * (skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")) * Vector3(0, -0.035, -0.11))
			p._reach(who, at.lerp(mouth, hand), free)

# ---------------------------------------------------------------- the sound of it, made here (as the web ritual does)
func sound(who: String) -> void:
	if not _streams.has(who):
		_streams[who] = _cough_stream({"elenwe": 640.0, "wynn": 820.0}.get(who, 480.0), who.hash())
	var a := AudioStreamPlayer.new()
	a.stream = _streams[who]
	a.volume_db = -7.0
	a.pitch_scale = randf_range(0.95, 1.06)
	a.finished.connect(a.queue_free)
	add_child(a)
	a.play()

# three short bursts of band-passed breath with a little voice under each
func _cough_stream(pitch: float, seed_: int) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.85)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var w := TAU * pitch * 1.6 / rate
	var alpha := sin(w) / (2.0 * 0.9)
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in n:
		var t := float(i) / rate
		var env := 0.0
		var voice := 0.0
		for k in PULSES.size():
			var u: float = t - PULSES[k] * 0.62
			if u >= 0.0 and u < 0.17:
				var e: float = minf(1.0, u / 0.008) * exp(-u * 28.0) * [1.0, 0.75, 0.55][k]
				env += e
				voice += e * sin(TAU * (pitch * 0.42 - 500.0 * u) * u)
		var x := rng.randf_range(-1.0, 1.0)
		var y := (alpha * x - alpha * x2 + 2.0 * cos(w) * y1 - (1.0 - alpha) * y2) / (1.0 + alpha)
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		var out := clampf((y * 1.5 + voice * 0.35) * env, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(out * 26000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = bytes
	return s
