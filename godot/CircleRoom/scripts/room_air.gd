extends Node
## The air of each room, from the recordings in assets/audio: the sea under the tower and now and then a rafter, the
## foghorn or (at night) an owl in the circle room, the crackle of its small downstairs fire, a soft wash of rain over the
## bath, each other room's beds (wing.gd AMBIENT) and what is heard there now and then (web/shared/rooms.js), and your
## footsteps in the circle room and the bath. (The other rooms' steps are in wing_walk.gd. Rain on the roof and windows,
## the stove and the clock are the rooms' own, in room.gd and bath_sound.gd; how the weather sounds is in sky.gd.)

const STRIDE := 0.72
const RUN_STRIDE := 1.1
const NOW_AND_THEN := ["beam_creak_1", "beam_creak_2", "owl_hoot_distant", "foghorn_distant"]
const FADE := 1.0
## room -> [sound, at least and at most so many seconds apart, dB, the moods it is for (none: any)]
const EVENTS := {
	"observatory": [["creak", 25.0, 60.0, -24.0, []], ["gust", 10.0, 30.0, -28.0, []], ["owl", 60.0, 120.0, -26.0, ["night"]]],
	"potion-lab": [["bubble", 0.4, 1.6, -30.0, ["brewing"]], ["bubble", 3.0, 8.0, -34.0, ["cooling"]], ["clink", 8.0, 22.0, -30.0, []], ["drip", 3.0, 7.0, -30.0, []]],
	"greenhouse": [["drip", 3.0, 9.0, -28.0, []], ["chime", 20.0, 50.0, -32.0, []], ["bird", 30.0, 80.0, -34.0, ["day"]]],
	"garden": [["bird", 3.0, 9.0, -32.0, ["time_dawn", "time_day", "time_golden"]], ["frog", 3.0, 10.0, -32.0, ["time_night", "time_moon"]],
		["chime", 12.0, 30.0, -32.0, ["time_night", "time_moon"]], ["owl", 30.0, 80.0, -24.0, ["time_night", "time_moon"]]],
	"bath": [["bubble", 4.0, 10.0, -32.0, []], ["splash", 25.0, 60.0, -28.0, []]],
}
const FILES := {"creak": "res://audio/beam_creak_1.ogg", "owl": "res://audio/owl_hoot_distant.ogg", "clink": "res://audio/cup_clink_1.ogg"}

static var made := {}      # sound -> AudioStreamWAV, kept between rooms

var room: Node
var beds := []             # the loops: [player, path]
var step := AudioStreamPlayer.new()
var gone := 0.0
var last := Vector2()
var steps := 0
var next := 0.0
var id := ""
var due := []              # seconds to each of the room's EVENTS
var heard := {}            # sound -> how often (for the check)
var hearth: AudioStreamPlayer3D      # the downstairs fire's crackle (only with the kitchen upstairs)

func _ready() -> void:
	var wing := room != null
	if not wing:
		room = get_node("../..")
	var bath: bool = room.get("wash") != null
	id = room.id if wing else ("bath" if bath else "circle")
	for e in EVENTS.get(id, []):
		due.append(randf_range(e[1], e[2]))
	if not wing:
		bed([["res://audio/%s.ogg" % ("rain_ambient_drizzle" if bath else "sea_surf_distant"), -22.0 if bath else -20.0]], 0.0)
		step.volume_db = -17.0
		step.bus = &"Effects"
		add_child(step)
		last = room.pos if bath else room.player.pos
	if id != "circle":
		return
	next = randf_range(25.0, 60.0)
	_hearth.call_deferred()      # once the room is built: made sooner, it would be carried upstairs with the old bay

# the small fireplace raised on the old bay's sill (bubble_kitchen.gd _downstairs): quieter than the stove
func _hearth() -> void:
	var kitchen = load("res://scripts/bubble_kitchen.gd")
	if not kitchen.on(room):
		return
	var s: AudioStreamOggVorbis = load("res://audio/fire_small.ogg")
	s.loop = true
	hearth = AudioStreamPlayer3D.new()
	hearth.stream = s
	hearth.volume_db = -9.0
	hearth.unit_size = 1.2
	hearth.max_db = -4.0
	hearth.max_distance = 4.0
	hearth.position = kitchen.frame(135.0, kitchen.C) * Vector3(0, 0.62, 2.45)
	room.add_child(hearth)
	hearth.play(fmod(Settings.clock_at(s) + s.get_length() * 0.5, s.get_length()))      # the stove plays the same recording: not in step with it

# the loops that should be heard now: [path, dB] each. One already playing goes on, at its new level; the rest fade.
func bed(want: Array, secs := FADE) -> void:
	var keep := []
	for b in beds:
		var w: Array = want.filter(func(e): return e[0] == b[1])
		var t: Tween = b[0].create_tween()
		if w.is_empty():
			t.tween_property(b[0], "volume_db", -60.0, secs)
			t.tween_callback(b[0].queue_free)
		else:
			t.tween_property(b[0], "volume_db", w[0][1], secs)
			keep.append(b)
	beds = keep
	for e in want:
		if beds.any(func(b): return b[1] == e[0]) or not ResourceLoader.exists(e[0]):
			continue
		var s: AudioStreamOggVorbis = load(e[0])
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -50.0 if secs > 0.0 else e[1]
		add_child(p)
		p.play(Settings.clock_at(s))
		if secs > 0.0:
			p.create_tween().tween_property(p, "volume_db", e[1], secs)
		beds.append([p, e[0]])

# what may call now and then just now: the owl keeps to the night
func calls() -> Array:
	var sky = room.get_node_or_null("Sky")
	return NOW_AND_THEN.filter(func(n): return n != "owl_hoot_distant" or sky == null or sky.tod == 0)

func once(s: AudioStream, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.bus = &"Ambience"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# one of a room's now-and-then sounds
func sound(kind: String, db: float) -> void:
	heard[kind] = heard.get(kind, 0) + 1
	once(load(FILES[kind]) if FILES.has(kind) else stream(kind), db)

func _process(dt: float) -> void:
	var now: Array = EVENTS.get(id, [])
	var mood: String = room.data.moods[room.mood].id if not now.is_empty() and id != "bath" else ""
	var wet := ""
	if id == "garden":      # the hour and the weather are two choices there
		mood = room.extra.hour
		wet = room.extra.weather
	for i in now.size():
		due[i] -= dt
		if due[i] <= 0.0:
			due[i] = randf_range(now[i][1], now[i][2])
			if (now[i][4].is_empty() or mood in now[i][4]) and not (now[i][0] == "bird" and wet in ["rain_steady", "rain_storm"]):
				sound(now[i][0], now[i][3])
	if id == "circle":
		next -= dt
		if next <= 0.0:
			next = randf_range(35.0, 90.0)
			once(load("res://audio/%s.ogg" % calls().pick_random()), -18.0)
	if id == "circle" or id == "bath":
		_walk()

func _walk() -> void:
	var bath := id == "bath"
	var at: Vector2 = room.pos if bath else room.player.pos
	var moved: float = at.distance_to(last)
	last = at
	var held: bool = (room.use.seat != null or room.use.locked or room.wash.on) if bath else room.player.occupied()
	if held or moved > 0.5:      # a jump, or a scene moving you, is not walking
		return
	gone += moved
	if gone < (RUN_STRIDE if Slot.down(self, KEY_SHIFT) else STRIDE):
		return
	gone = 0.0
	steps += 1
	if bath:      # wet stone: the stone steps, a little lower
		step.stream = load("res://audio/wings/foley/footstep_stone_%d.ogg" % randi_range(1, 5))
		step.volume_db = -14.0
		step.pitch_scale = randf_range(0.84, 0.94)
		step.play()
		return
	# the sunken den is laid with rugs, the rest is fir boards, and so is the hallway beyond the blue door
	var boards: bool = room.player.floor_y >= -0.1 or room.player.in_hall()
	step.stream = load("res://audio/footstep_%s_%d.ogg" % ["fir" if boards else "rug", randi_range(1, 4)])
	step.pitch_scale = randf_range(0.94, 1.06)
	step.play()

# ---------------------------------------------------------------- small sounds made here, as the web kit makes them
static func stream(kind: String) -> AudioStreamWAV:
	if kind == "chime":
		return load("res://scripts/music.gd").sample("celesta", 6)
	if made.has(kind):
		return made[kind]
	const RATE := 22050
	var secs: float = {"bubble": 0.14, "drip": 0.12, "bird": 0.6, "frog": 0.5, "gust": 4.0, "splash": 0.6}[kind]
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var phase := 0.0
	var low := 0.0
	var k := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var u := t / secs
		match kind:
			"bubble":      # rises as it breaks the surface
				phase += TAU * (260.0 + 900.0 * u * u) / RATE
				out[i] = sin(phase) * sin(PI * u) * (1.0 - u)
			"drip":
				phase += TAU * (900.0 + 2200.0 * t) / RATE
				out[i] = sin(phase) * exp(-t * 38.0) * 0.7
			"bird":        # three quick falling notes
				k = fmod(u * 3.0, 1.0)
				phase += TAU * (3900.0 - 900.0 * k + 350.0 * floorf(u * 3.0)) / RATE
				out[i] = sin(phase) * pow(sin(PI * minf(1.0, k / 0.7)), 2.0) * 0.6
			"frog":        # two croaks
				k = fmod(u * 2.0, 1.0)
				phase += TAU * (430.0 + 60.0 * k) / RATE
				out[i] = sin(phase) * (0.5 + 0.5 * sin(TAU * 38.0 * t)) * pow(maxf(0.0, sin(PI * minf(1.0, k / 0.8))), 0.7) * 0.7
			"gust":        # wind across the dome's slot: low noise that swells and goes
				low += (randf_range(-1.0, 1.0) - low) * (0.02 + 0.05 * sin(PI * u))
				out[i] = low * pow(sin(PI * u), 1.5) * 1.2
			"splash":
				low += (randf_range(-1.0, 1.0) - low) * 0.3
				out[i] = low * pow(1.0 - u, 2.2) * minf(1.0, t / 0.01)
	made[kind] = BathSound._wav(out, false)
	return made[kind]
