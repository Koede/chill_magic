extends "res://scripts/passage_kit.gd"
## The Drip Passage, the singing cave (26 Dec 2026): teeth of stone from floor and roof, threads of glow-worms overhead,
## and five stone bowls under five long stalactites, each with its own note. Every so often the cave drips a little song;
## tap the bowls in the same order and the whole roof lights.

const BOWLS := [[3.0, -1], [5.6, 1], [7.6, -1], [11.0, 1], [15.2, -1]]      # [x, -1 the north wall, +1 the south]
const NOTES := [0.5, 0.6, 0.67, 0.75, 0.9]
const SONG := [2, 0, 3, 1]
const BOWL_Y := 0.86

var bowls := []       # [water material, light, ripple, drop, how bright, next drip]
var answered := []
var wait := 6.0
var song_at := -1     # which note of the song is sounding
var song_t := 0.0
var sung := false
var awake := 0.0      # the roof lit by the right answer
var worm_mats: Array = []

func setup(r: Node3D) -> void:
	if not begin(r, 2612):
		return
	indoors = true
	clear_polish(func(s, at): return s.y >= 0.25 or at.y > 1.9)      # dressed blocks and ribs: this is raw rock
	_teeth()
	_worms()
	_bowls()

func _teeth() -> void:
	var stone := mat("#4a5c58", 0.5)
	var wet := mat("#62807a", 0.18, 0.1)
	for k in 190:
		var x := rng.randf_range(0.5, 17.6)
		var s := -1.0 if rng.randf() < 0.5 else 1.0
		var up := rng.randf() < 0.62
		var z := 0.6 + s * rng.randf_range(0.36 if up else 0.5, 0.62)
		var h := rng.randf_range(0.1, 0.55 if up else 0.4)
		if x < 1.1 or x > 16.9:
			h *= 0.4
		var tip := 0.004
		var base := rng.randf_range(0.03, 0.09)
		var m := stone if k % 3 else wet
		if up:
			cyl(tip, base, h, Vector3(x, 2.22 - h / 2.0, z), m, 7)
		else:
			cyl(base, tip, h, Vector3(x, h / 2.0, z), m, 7)
	# swollen rock along the walls, so the way is never straight
	var rough := mat("#35453f", 0.85)
	for k in 70:
		var s := -1.0 if k % 2 else 1.0
		var b := ball(rng.randf_range(0.16, 0.38), Vector3(rng.randf_range(0.6, 17.4), rng.randf_range(0.1, 2.1), 0.6 + s * 0.72), rough, rng.randf_range(0.6, 1.3), 14)
		b.scale.z = 0.55
		b.rotation.x = rng.randf_range(-0.4, 0.4)

func _worms() -> void:
	var thread := shine("#2a6a62", 0.5)
	var bead := glow("#6affd8", 1.3, 1.3)
	worm_mats.append(bead)
	var at: Array[Vector3] = []
	for k in 150:
		var p := Vector3(rng.randf_range(0.8, 17.2), 2.18, rng.randf_range(0.14, 1.06))
		var h := rng.randf_range(0.05, 0.34)
		rod(p, p - Vector3(0, h, 0), 0.0015, thread, 3)
		at.append(p - Vector3(0, h, 0))
	var xf: Array[Transform3D] = []
	for p in at:
		xf.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.6, 1.4)), p))
	_multi(ball_mesh(0.012, 6), bead, xf, [])
	for x in [4.0, 9.0, 13.5]:
		var l := _light(Vector3(x, 1.95, 0.6), 2.6)
		l.light_color = Color("4ae0c0")
		l.light_energy = 0.45
	motes(at.slice(0, 60), "p.y = -fract(TIME * 0.12 + s) * 1.4; p.x = sin(TIME * 0.4 + s * 40.0) * 0.03;", 0.006, "#7ad8d0", 0.7, 0.7)

func _bowls() -> void:
	var rock := mat("#6a7c76", 0.6)
	for i in BOWLS.size():
		var x: float = BOWLS[i][0]
		var z: float = 0.6 + BOWLS[i][1] * 0.42
		cyl(0.09, 0.05, BOWL_Y - 0.06, Vector3(x, (BOWL_Y - 0.06) / 2.0, z), rock, 9)
		cyl(0.08, 0.16, 0.1, Vector3(x, BOWL_Y - 0.05, z), rock, 11)
		cyl(0.004, 0.11, 0.8, Vector3(x, 1.82, z), mat("#7a9a92", 0.15, 0.1), 9)
		var water := shine("#2ac8b0", 0.3)
		cyl(0.13, 0.13, 0.008, Vector3(x, BOWL_Y + 0.003, z), water, 24)
		var rm := TorusMesh.new()
		rm.inner_radius = 0.085
		rm.outer_radius = 0.1
		var ripple := airy(_mesh(rm, shine("#b0fff0", 1.2), Vector3(x, BOWL_Y + 0.012, z))) as MeshInstance3D
		ripple.visible = false
		var drop_ := airy(ball(0.016, Vector3(x, 1.4, z), shine("#c8fff4", 1.4), 1.5, 8)) as MeshInstance3D
		var l := _light(Vector3(x, 1.12, z - BOWLS[i][1] * 0.1), 1.5)
		l.light_color = Color("5affd0")
		l.light_energy = 0.15
		bowls.append([water, l, ripple, drop_, 0.0, rng.randf_range(1.0, 6.0)])
		add_thing("tap the stone bowl", Vector3(x, BOWL_Y + 0.05, z), _tap.bind(i), 2.2)

func _ring(i: int, db: float) -> void:
	bowls[i][4] = 1.0
	room.sfx("chime", 0, db, NOTES[i])

func _tap(i: int) -> void:
	_ring(i, -12.0)
	song_at = -1
	answered.append(i)
	while answered.size() > SONG.size():
		answered.pop_front()
	if answered == SONG and not sung:
		sung = true
		awake = 1.0
		for k in BOWLS.size():
			bowls[k][4] = 1.6
		found_one("The cave sings it back, all of it, and every thread of light on the roof comes awake. Somewhere far down the crack, something claps.",
			"The Drip Passage has a song, and you can sing it back")
	else:
		room.say(["A low round note.", "A note like a spoon on a cup.", "A note in the middle of things.", "A clear note; the roof brightens a moment.", "A very small high note."][i], 1.6)
		wait = 7.0

func tick(dt: float) -> void:
	# the cave's own song, when you have been quiet a while
	wait -= dt
	if wait <= 0.0 and song_at < 0:
		song_at = 0
		song_t = 0.0
		answered.clear()
	if song_at >= 0:
		song_t -= dt
		if song_t <= 0.0:
			if song_at >= SONG.size():
				song_at = -1
				wait = 14.0
			else:
				_ring(SONG[song_at], -18.0)
				song_at += 1
				song_t = 0.75
	awake = maxf(0.0, awake - dt * 0.06)
	for m in worm_mats:
		m.emission_energy_multiplier = 1.3 + awake * 4.0
	for b in bowls:
		b[4] = maxf(0.0, b[4] - dt * 0.9)
		b[0].albedo_color = Color("#2ac8b0") * (0.3 + b[4] * 1.6)
		b[1].light_energy = 0.15 + b[4] * 1.5 + awake * 0.8
		b[2].visible = b[4] > 0.05
		b[2].scale = Vector3.ONE * (1.45 - b[4] * 0.9)
		b[5] -= dt
		var fall: float = b[5]
		b[3].visible = fall < 0.5
		b[3].position.y = BOWL_Y + 0.56 * clampf(fall / 0.5, 0.0, 1.0)
		if fall <= 0.0:
			b[5] = rng.randf_range(3.0, 8.0)
			b[4] = maxf(b[4], 0.3)

func script_of_uses() -> Array:
	var first: int = spots.keys().min()
	return SONG.map(func(i): return [first + i, 0.3])
