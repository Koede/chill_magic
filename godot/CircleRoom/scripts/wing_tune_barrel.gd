extends "res://scripts/hidden_room.gd"
## The Tune Barrel (above the Ringers' Nook): the castle's own music box. Twelve beats round the barrel, a brass peg in
## any beat chooses one of the five bells for it, the weight turns the barrel once round and the hammers ring your tune.
## Lock a tune to a watch (dawn, day, night) and the castle's bells play it every hour of that watch, wherever you can
## hear bells (hidden_hours.gd). The hole stopped with wax is the cracked bell: it wakes the Headmaster.

const BEATS := 12
const BELLS := ["Little Ned", "Agnes", "the Brothers", "Old Margery", "Tom"]     # top row (highest) to bottom
const SEMI := [9.0, 7.0, 4.0, 2.0, 0.0]
const CRACKED_BEAT := 6          # beat 7, the middle row: stopped with wax
const CRACKED_ROW := 2
const CENTRE := Vector3(3.0, 0.0, 2.6)
const R := 0.9
const COMB_ANGLE := PI / 2.0     # the hammers stand on the east side of the barrel
const STEP := 0.62               # seconds a beat
const WATCHES := ["dawn", "day", "night"]

var barrel: Node3D
var pegs := []                   # beat -> peg mesh (or null)
var hammers := []
var weight: Node3D
var dial_hand: Node3D
var playing := -1.0              # seconds into a playing, or -1
var last_beat := -1

func _init() -> void:
	KEYS = {"let the weight go": "go", "turn the watch dial": "dial", "lock this tune": "lock", "sweep the barrel": "sweep",
		"read the ringers' pinning book": "book"}
	for k in BEATS:
		KEYS["beat %d of 12" % (k + 1)] = "beat%d" % k

var bells := []      # [pivot, swing]
var gears := []      # [node, rate]

## "the bell works": old stone, a timber bell frame over your head with the great bells hung in it, and the going
## wheels on the walls, turning
func _dress(oak: Material, iron: Material) -> void:
	shell_light = 0.9
	paint(["n_wall_"], skin("dressed_stone", Color("a89a86"), 1.4, 0.95))
	paint(["n_floor"], skin("old_wood_floor", Color("b89870"), 1.6, 0.8))
	paint(["n_ceiling"], skin("dark_wood", Color("33261c"), 1.5, 0.9))
	put_away(["cornice_", "skirt_"])
	var beam := skin("oak", Color("a07e58"), 1.0, 0.75)
	lamp(root, Vector3(1.0, 2.7, 4.4), Color(1.0, 0.72, 0.42), 1.0, 4.5)
	lamp(root, Vector3(5.0, 2.7, 2.6), Color(1.0, 0.72, 0.42), 0.9, 4.0)
	for z in [0.9, 4.8]:
		box(root, Vector3(6.0, 0.24, 0.22), beam, Vector3(3.0, 3.86, z))
	for x in [0.9, 5.1]:
		box(root, Vector3(0.22, 0.24, 6.0), beam, Vector3(x, 3.66, 3.0))
		for z in [0.9, 4.8]:      # knee braces down to the walls
			var wx: float = 0.05 if x < 3.0 else 5.95
			rod(root, Vector3(wx, 2.85, z), Vector3(x, 3.6, z), 0.07, beam)
	var bronze := mat(Color(0.56, 0.42, 0.2), 0.38, 0.85)
	for b in [[Vector2(0.95, 0.95), 0.48], [Vector2(5.05, 0.95), 0.4], [Vector2(5.05, 4.75), 0.55], [Vector2(0.95, 4.75), 0.36], [Vector2(1.0, 2.85), 0.3]]:
		var at: Vector2 = b[0]
		var r: float = b[1]
		var pivot := Node3D.new()
		pivot.position = Vector3(at.x, 3.62, at.y)
		root.add_child(pivot)
		var prof := [[0.0, -0.1], [0.34, -0.12], [0.52, -0.22], [0.6, -0.45], [0.66, -1.0], [0.8, -1.3], [1.0, -1.45], [0.93, -1.5]]
		surf(pivot, bronze, 24, prof.size() - 1, func(u: float, v: float) -> Vector3:
			var q: Array = prof[mini(int(round(v * (prof.size() - 1))), prof.size() - 1)]
			return Vector3(cos(-u * TAU) * q[0] * r, q[1] * r - 0.04, sin(-u * TAU) * q[0] * r))
		(pivot.get_child(0) as MeshInstance3D).material_override = bronze.duplicate()
		(pivot.get_child(0).material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		ring(pivot, r * 1.0, 0.025, bronze, Vector3(0, -1.47 * r - 0.04, 0))
		box(pivot, Vector3(r * 1.5, 0.14, 0.16), beam, Vector3(0, 0.0, 0))
		rod(pivot, Vector3(0, -0.3 * r, 0), Vector3(0, -1.5 * r, 0), 0.018, iron)
		ball(pivot, 0.09 * r, iron, Vector3(0, -1.52 * r, 0))
		bells.append([pivot, 0.0])
	for g in [[Vector3(0.09, 2.45, 3.4), 0.66, 0.12], [Vector3(0.11, 1.78, 4.25), 0.34, -0.24], [Vector3(5.91, 2.6, 2.2), 0.8, -0.1], [Vector3(5.89, 1.72, 1.45), 0.3, 0.27]]:
		var at: Vector3 = g[0]
		var r: float = g[1]
		var w := Node3D.new()
		w.position = at
		w.rotation.z = PI / 2.0      # its axle runs out of the wall
		root.add_child(w)
		var spin := Node3D.new()
		w.add_child(spin)
		var steel := mat(Color(0.5, 0.42, 0.28), 0.4, 0.8)
		ring(spin, r, 0.055, steel)
		cyl(spin, 0.09, 0.09, 0.1, steel)
		for i in 6:
			box(spin, Vector3(r * 2.0 - 0.06, 0.035, 0.04), steel, Vector3.ZERO, Vector3(0, i * PI / 6.0, 0))
		var teeth := int(r * 34.0)
		for i in teeth:
			var a := TAU * i / teeth
			box(spin, Vector3(0.07, 0.05, 0.05), steel, Vector3(cos(a) * (r + 0.025), 0, sin(a) * (r + 0.025)), Vector3(0, -a, 0))
		gears.append([spin, g[2]])

func build() -> void:
	if not state.get("pegs") is Array or state.pegs.size() != BEATS:
		state.pegs = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
	if not state.get("tunes") is Dictionary:
		state.tunes = {}
	if not state.has("watch"):
		state.watch = "day"
	var oak := mat(Color(0.42, 0.28, 0.16), 0.6)
	var dark := mat(Color(0.16, 0.12, 0.09), 0.8)
	var brass := mat(Color(0.78, 0.6, 0.26), 0.3, 0.8)
	var iron := mat(Color(0.2, 0.2, 0.22), 0.5, 0.6)
	var wax := mat(Color(0.92, 0.86, 0.66), 0.4)
	_dress(oak, iron)
	# the spindle, floor to roof, and the barrel on it
	rod(root, CENTRE + Vector3(0, 0, 0), CENTRE + Vector3(0, 4.2, 0), 0.06, iron)
	cyl(root, 0.5, 0.6, 0.35, dark, CENTRE + Vector3(0, 0.17, 0), Vector3.ZERO, 12)
	barrel = Node3D.new()
	barrel.position = CENTRE
	root.add_child(barrel)
	var w := 2.0 * R * tan(PI / BEATS) + 0.01
	for k in BEATS:
		var a := k * TAU / BEATS
		var f := Node3D.new()
		f.rotation.y = a
		barrel.add_child(f)
		box(f, Vector3(w, 2.0, 0.08), oak if k % 2 == 0 else mat(Color(0.37, 0.24, 0.14), 0.6), Vector3(0, 1.4, R))
		text(f, str(k + 1), 0.004, Color(0.95, 0.85, 0.6), Vector3(0, 2.28, R + 0.05))
		for row in 5:
			var hole_m: Material = wax if (k == CRACKED_BEAT and row == CRACKED_ROW) else dark
			cyl(f, 0.032, 0.032, 0.02, hole_m, Vector3(0, _row_y(row), R + 0.045), Vector3(PI / 2, 0, 0), 8)
		var peg := cyl(f, 0.03, 0.03, 0.16, brass, Vector3(0, 0, R + 0.1), Vector3(PI / 2, 0, 0), 8)
		peg.visible = false
		pegs.append(peg)
	for y in [0.38, 2.42]:
		cyl(barrel, R + 0.05, R + 0.05, 0.06, dark, Vector3(0, y, 0), Vector3.ZERO, BEATS)
	# the comb: five hammers on a post, wires going up through the floor... the roof, to the bells
	var post := Vector3(CENTRE.x + sin(COMB_ANGLE) * (R + 0.42), 0, CENTRE.z + cos(COMB_ANGLE) * (R + 0.42))
	box(root, Vector3(0.12, 2.5, 0.3), oak, post + Vector3(0.08, 1.25, 0))
	for row in 5:
		var h := Node3D.new()
		h.position = post + Vector3(-0.02, _row_y(row), 0)
		root.add_child(h)
		box(h, Vector3(0.26, 0.03, 0.03), iron, Vector3(-0.13, 0, 0))
		box(h, Vector3(0.07, 0.09, 0.09), brass, Vector3(-0.27, 0, 0))
		hammers.append(h)
		rod(root, post + Vector3(0.05, _row_y(row), 0.1), post + Vector3(0.05, 4.2, 0.1 + row * 0.02), 0.006, iron)
	# the weight on its chain, the watch dial, the peg tin, a lantern
	weight = Node3D.new()
	weight.position = Vector3(5.3, 0, 0.9)
	root.add_child(weight)
	rod(weight, Vector3(0, 1.0, 0), Vector3(0, 4.2, 0), 0.015, iron)
	box(weight, Vector3(0.34, 0.42, 0.34), mat(Color(0.45, 0.44, 0.42), 0.9), Vector3(0, 0.85, 0))
	ring(root, 0.12, 0.02, brass, Vector3(5.3, 1.6, 0.75), Vector3(PI / 2, 0, 0))
	var dial := Vector3(0.12, 1.35, 1.0)
	cyl(root, 0.2, 0.2, 0.04, mat(Color(0.9, 0.86, 0.74), 0.5), dial, Vector3(0, 0, PI / 2), 24)
	for k in 3:
		var a := k * TAU / 3.0
		text(root, WATCHES[k].to_upper(), 0.0018, Color(0.2, 0.14, 0.1), dial + Vector3(0.03, cos(a) * 0.13, sin(a) * 0.13), Vector3(0, PI / 2, 0))
	dial_hand = Node3D.new()
	dial_hand.position = dial + Vector3(0.04, 0, 0)
	root.add_child(dial_hand)
	box(dial_hand, Vector3(0.01, 0.15, 0.02), mat(Color(0.15, 0.1, 0.08)), Vector3(0, 0.07, 0))
	cyl(root, 0.1, 0.1, 0.12, mat(Color(0.5, 0.48, 0.44), 0.4, 0.6), Vector3(5.2, 0.68, 5.45))
	lamp(root, Vector3(3.0, 3.6, 2.6), Color(1.0, 0.8, 0.55), 0.9, 6.0)
	lamp(root, Vector3(3.0, 2.2, 0.5), Color(0.75, 0.82, 1.0), 0.5, 3.5)    # the louvres: grey daylight from the gallery
	motes(root, Vector3(3.0, 2.0, 1.0), Color(1.0, 0.9, 0.7), 18, Vector3(1.5, 1.0, 0.8), 0.01, 0.008, 6.0)
	_show()
	found("Found the Tune Barrel in the bell works: pin a tune, let the weight go, and the castle's bells play it.")

func _row_y(row: int) -> float:
	return 2.15 - row * 0.35

func _show() -> void:
	for k in BEATS:
		var row: int = state.pegs[k]
		pegs[k].visible = row >= 0
		if row >= 0:
			pegs[k].position.y = _row_y(row)
	dial_hand.rotation.x = -WATCHES.find(state.watch) * TAU / 3.0

func press(key: String, _i: int) -> void:
	if key.begins_with("beat"):
		if playing >= 0.0:
			say("Not while it is turning: you would lose a finger, and the tune.")
			return
		var k := int(key.trim_prefix("beat"))
		var row: int = state.pegs[k] + 1
		if row > 4:
			row = -1
		state.pegs[k] = row
		_show()
		if row < 0:
			sfx("foley/drawer_open", -14.0, 1.8)
			say("You pull the peg out of beat %d. It rests." % (k + 1), 2.0)
		else:
			_ring(row, k)
			if k == CRACKED_BEAT and row == CRACKED_ROW:
				say("You push the peg through the wax. 'NOT this one. It wakes the Headmaster. R.' Too late now.", 4.0)
			else:
				say("Beat %d: %s." % [k + 1, BELLS[row]], 1.8)
		save()
	elif key == "go":
		if playing >= 0.0:
			return
		if state.pegs.all(func(r): return r < 0):
			say("You let the weight go, and the barrel turns once round in perfect silence. You have pinned nothing. It was very restful.")
		playing = 0.0
		last_beat = -1
		sfx("castle/beam_creak_1", -6.0, 0.8)
		var t := tw()
		t.tween_property(weight, "position:y", -0.45, STEP * BEATS + 1.0)
		t.tween_property(weight, "position:y", 0.0, 2.0)
	elif key == "dial":
		state.watch = WATCHES[(WATCHES.find(state.watch) + 1) % 3]
		var was := dial_hand.rotation.x
		_show()
		var goal := was - fposmod(was - dial_hand.rotation.x, TAU)      # always round the same way
		dial_hand.rotation.x = was
		tw().tween_property(dial_hand, "rotation:x", goal, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sfx("castle/clock_tick", -8.0)
		var has: bool = state.tunes.has(state.watch)
		say("The dial clicks round to %s.%s" % [state.watch.to_upper(), " A tune is locked to it already." if has else " Nothing is locked to it yet."], 2.5)
		save()
	elif key == "lock":
		if state.pegs.all(func(r): return r < 0):
			say("There is nothing pinned to lock. The bells would just stand there, embarrassed.")
			return
		state.tunes[state.watch] = state.pegs.duplicate()
		save()
		note(SEMI[0] + 12.0, -10.0)
		say("Locked to the %s watch. From now on, every hour of the %s, the castle's bells will play your tune." % [state.watch, state.watch], 5.0)
		if state.tunes.size() == 3:
			keepsake("tune_barrel_peg", "a brass tune peg", "A brass peg from the Tune Barrel, warm from your pocket. All three watches play your tunes now.", [0.85, 0.65, 0.3])
	elif key == "sweep":
		state.pegs = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
		_show()
		save()
		sfx("foley/drawer_open", -8.0, 1.3)
		say("Every peg rattles back into the tin. The barrel is a clean page.", 2.5)
	elif key == "book":
		read(["[font_size=24]The Ringers' Pinning Book[/font_size]\n\n[i]Pinned in the front, in five hands over eighty years[/i]",
			"[b]The bells, top row to bottom[/b]\n\nLittle Ned (high and cheeky)\nAgnes (clear)\nthe Brothers (two bells cast as one, they argue)\nOld Margery (patient)\nTom (the big one, low, makes the gallery hum)\n\nTwelve beats round the barrel. One peg a beat. Let the weight go, and she plays it once round.",
			"[b]Tunes worth pinning[/b]\n\n[i]Kettle's On[/i]: Tom, rest, Margery, Brothers, Agnes, rest, Agnes, Brothers, Margery, rest, Tom, Tom.\n\n[i]Bedtime[/i]: Agnes, Brothers, Margery, rest, Brothers, Margery, Tom, rest, rest, Tom, rest, rest.\n\n[i]Ned Being Silly[/i]: Ned, rest, Ned, rest, Ned, Ned, Ned, Agnes, Tom, rest, Ned, rest.",
			"[b]On the watch dial[/b]\n\nTurn the dial to a watch and lock the tune to it, and the bells play it on every hour of that watch. Dawn is six till eleven, day is eleven till eight, night the rest. Please do not lock Ned Being Silly to the night watch again. R.",
			"[b]On the waxed hole[/b]\n\nBeat seven, the middle row. The cracked bell. We stopped it after the business with the Headmaster's teeth. R."])
	labels()

func labels() -> void:
	for k in BEATS:
		var row: int = state.pegs[k]
		label("beat%d" % k, "beat %d of 12: %s" % [k + 1, ("pin a bell" if row < 0 else "%s (press for the next bell)" % BELLS[row])])
	label("go", "let the weight go" if playing < 0.0 else "the barrel is turning")
	label("dial", "turn the watch dial (%s)" % state.watch)
	label("lock", "lock this tune to the %s watch" % state.watch)

func _ring(row: int, beat: int) -> void:
	if beat == CRACKED_BEAT and row == CRACKED_ROW:
		note(-6.0, -4.0)     # a fifth flat, and cracked
		note(-5.0, -9.0)
	else:
		note(SEMI[row] - 5.0, -5.0)
	if row < bells.size():
		bells[row][1] = 1.0      # and its bell swings overhead
	var h: Node3D = hammers[row]
	var t := tw()
	t.tween_property(h, "rotation:z", -0.5, 0.06)
	t.tween_property(h, "rotation:z", 0.0, 0.2)

func tick(dt: float) -> void:
	for g in gears:
		(g[0] as Node3D).rotate_y(dt * float(g[1]) * (6.0 if playing >= 0.0 else 1.0))
	for i in bells.size():
		bells[i][1] = maxf(0.0, float(bells[i][1]) - dt * 0.25)
		(bells[i][0] as Node3D).rotation.x = sin(t * 4.2 + i) * 0.3 * float(bells[i][1])
	if playing < 0.0:
		return
	playing += dt
	var wind := 0.8
	if playing < wind:
		barrel.rotation.y = lerp_angle(0.0, COMB_ANGLE, playing / wind)
		return
	var tt := playing - wind
	barrel.rotation.y = COMB_ANGLE - tt / STEP * TAU / BEATS
	var b := int(floor(tt / STEP + 0.5))
	if b != last_beat and b < BEATS:
		last_beat = b
		if state.pegs[b] >= 0:
			_ring(state.pegs[b], b)
	if tt > STEP * BEATS:
		playing = -1.0
		barrel.rotation.y = wrapf(barrel.rotation.y, -PI, PI)
		var back := tw()
		back.tween_property(barrel, "rotation:y", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
		if state.pegs[CRACKED_BEAT] == CRACKED_ROW and not state.get("woke", false):
			state.woke = true
			save()
			room.keep("Pinned the cracked bell in the Tune Barrel. Somewhere below, the Headmaster sat up in his chair.")
			later(1.5, func(): say("Far below, a door. Then a voice, rather muffled, saying 'WHO pinned the cracked bell?' Then the door again.", 5.0))
		labels()
