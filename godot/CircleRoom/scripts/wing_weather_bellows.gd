extends "res://scripts/hidden_room.gd"
## The Weather Bellows (through the back of the Laundry's airing cupboard): the castle's weather is a sheet flying from
## the top of this flue. Take a folded sheet off its peg and it hangs on the hoist line; tread the bellows three times
## and it goes up the flue and out, and the castle's weather becomes that sheet's weather. The sheet that was flying
## drifts down and folds itself back on its peg. The seventh sheet is made of everyone's offcuts: fly that one and the
## sky chooses for itself, and changes every few hours (hidden_hours.gd).

const SHEETS := ["sun", "drizzle", "rain", "storm", "fog", "snow", "patchwork"]
const KIND := ["clear", "drizzle", "rain", "storm", "fog", "snow", ""]
const TINT := [Color(1.0, 0.85, 0.4), Color(0.7, 0.78, 0.85), Color(0.4, 0.5, 0.7), Color(0.25, 0.25, 0.4), Color(0.85, 0.87, 0.88), Color(0.97, 0.98, 1.0), Color(0.8, 0.5, 0.5)]
const NOTES := ["Any day. — H.", "Good for the beans.", "Not on wash day.", "Not on a Monday.", "Mind the stairs.", "ONLY after asking me. I have to get the washing in.", "Everyone's offcuts. Let it choose."]

var folded := []
var flying_sheet: MeshInstance3D
var quilt: MeshInstance3D
var plank: MeshInstance3D
var window_glow: OmniLight3D
var pane: MeshInstance3D
var gust: CPUParticles3D
var hung := -1
var treads := 0

func _init() -> void:
	KEYS = {"tread the bellows": "tread", "look out of the round window": "window"}
	for k in SHEETS.size():
		KEYS["the %s sheet" % SHEETS[k]] = "s%d" % k

const CLOTH := ["c9b48e", "a4544a", "5f7a86", "c79a45", "7d8a5a", "d8c9ae", "7a5670", "b5714a"]

var pleats := []      # the four walls of canvas, each squeezed by the breath

var cloths := {}

func _cloth(k: int, fold := false) -> StandardMaterial3D:
	var key := k % CLOTH.size() + (100 if fold else 0)
	if not cloths.has(key):      # the far face of every pleat is a shade darker, so the folds read
		var c := Color(CLOTH[k % CLOTH.size()])
		cloths[key] = skin("rough_linen", c.darkened(0.2) if fold else c.lightened(0.12), 0.45, 1.0, 1.3)
	return cloths[key]

## "a bellows the size of a room: pleated canvas walls on timber ribs, every pleat patched in a different cloth"
func _dress() -> void:
	shell_light = 1.0
	paint(["n_wall_"], _cloth(0))
	paint(["n_floor"], skin("old_wood_floor", Color("8a6a4e"), 1.6, 0.85))
	put_away(["cornice_", "skirt_", "n_ceiling", "win"])      # the hall window hid the round one
	var wood := skin("oak", Color("9a7450"), 0.8, 0.7)
	lamp(root, Vector3(1.2, 2.3, 1.4), Color(1.0, 0.82, 0.58), 1.0, 4.5)
	lamp(root, Vector3(3.9, 2.3, 2.4), Color(1.0, 0.82, 0.58), 1.0, 4.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40317
	# [origin, along, inward, length, depth, [clear panels as from, to, bottom, top]]
	for w in [[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), 5.0, 0.055, []],
			[Vector3(0, 0, 4), Vector3(1, 0, 0), Vector3(0, 0, -1), 5.0, 0.16, [[1.72, 2.68, 1.1, 2.08]]],
			[Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0), 4.0, 0.16, []],
			[Vector3(5, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), 4.0, 0.16, [[2.4, 3.6, 0.0, 2.05]]]]:
		var node := Node3D.new()
		node.basis = Basis(w[1], Vector3.UP, w[2])
		node.position = w[0]
		root.add_child(node)
		var fold := Node3D.new()      # squeezed by itself: scaling a mirrored wall's own node would flip it outside
		node.add_child(fold)
		pleats.append(fold)
		var n := int(float(w[3]) / 0.25)
		var step: float = float(w[3]) / n
		for i in n:
			var z0: float = w[4] if i % 2 else 0.006
			var z1: float = 0.006 if i % 2 else w[4]
			var x0: float = i * step
			var y := 0.0
			while y < 3.3:
				var h := rng.randf_range(0.45, 1.15)
				var top := minf(3.3, y + h)
				var runs := [[y, top]]
				for c in w[5]:      # leave the door and the round window clear
					if x0 + step > c[0] and x0 < c[1]:
						runs = [[y, minf(top, c[2])], [maxf(y, c[3]), top]]
				var cloth := _cloth(rng.randi() % CLOTH.size(), i % 2 == 1)
				for run in runs:
					var lo: float = run[0]
					var hi: float = run[1]
					if hi - lo < 0.02:
						continue
					surf(fold, cloth, 1, 1, func(u: float, v: float) -> Vector3:
						return Vector3(x0 + u * step, lerpf(lo, hi, v), lerpf(z0, z1, u)), true)
					rod(fold, Vector3(x0, hi, z0 + 0.004), Vector3(x0 + step, hi, z1 + 0.004), 0.006, wood)
				y = top
	for k in 6:      # timber ribs up the long walls and on into the ceiling
		var x := 0.04 + k * 0.984
		for side in [[0.075, 1.0], [3.83, -1.0]]:
			var z: float = side[0]
			if side[1] < 0.0 and x > 1.55 and x < 2.85:
				continue
			if side[1] > 0.0:
				continue      # (the sheets hang along the north wall)
			bent(root, [Vector3(x, 0, z), Vector3(x, 2.7, z), Vector3(x, 3.1, z - 0.18), Vector3(x, 3.25, z - 0.5)], 0.04, wood)
	for y in [0.06, 2.95]:
		for z in [0.1, 3.82]:
			rod(root, Vector3(0.05, y, z), Vector3(4.95, y, z), 0.035, wood)

func build() -> void:
	if not state.has("flying"):
		state.flying = maxi(KIND.find(weather()), 0)
	var wood := mat(Color(0.42, 0.3, 0.18), 0.8)
	_dress()
	# the quilted ceiling, which breathes, and the flue with its strip of sky
	quilt = box(root, Vector3(5.0, 0.12, 4.0), _cloth(3), Vector3(2.5, 3.3, 2.0))
	for i in 6:      # the quilt: thirty puffed squares of thirty cloths
		for j in 5:
			var c := Vector3(-2.083 + i * 0.833, -0.065, -1.6 + j * 0.8)
			surf(quilt, _cloth(i * 3 + j * 5 + j / 3), 8, 8, func(u: float, v: float) -> Vector3:
				var puff := pow(sin(u * PI) * sin(v * PI), 0.45)
				return c + Vector3((u - 0.5) * 0.82, -0.14 * puff, (v - 0.5) * 0.79))
	box(root, Vector3(0.7, 0.3, 0.7), mat(Color(0.7, 0.85, 1.0), 0.5, 0.0, 2.0), Vector3(2.4, 3.55, 1.2))
	rod(root, Vector3(2.4, 0.9, 1.2), Vector3(2.4, 3.6, 1.2), 0.008, mat(Color(0.8, 0.75, 0.6), 0.9))
	cyl(root, 0.05, 0.09, 0.3, mat(Color(0.8, 0.62, 0.26), 0.3, 0.8), Vector3(2.4, 0.75, 1.2))
	# seven pegs, seven folded sheets
	for k in SHEETS.size():
		var x := 0.55 + k * 0.65
		cyl(root, 0.02, 0.02, 0.14, wood, Vector3(x, 1.75, 0.1), Vector3(PI / 2, 0, 0))
		folded.append(box(root, Vector3(0.34, 0.4, 0.07), mat(TINT[k], 0.9), Vector3(x, 1.52, 0.14)))
		text(root, SHEETS[k].to_upper() + "\n" + NOTES[k], 0.0012, Color(0.15, 0.1, 0.08), Vector3(x, 1.15, 0.08))
	flying_sheet = box(root, Vector3(0.6, 0.8, 0.02), mat(Color.WHITE, 0.9), Vector3(2.4, 1.3, 1.2))
	flying_sheet.visible = false
	plank = box(root, Vector3(1.4, 0.06, 0.45), wood, Vector3(2.4, 0.12, 2.3), Vector3(0.12, 0, 0))
	# the round window on the Washing Court
	box(root, Vector3(1.25, 0.98, 0.04), skin("oak", Color("7a5a3e"), 0.8, 0.7), Vector3(2.125, 1.59, 3.95))      # the timber it is let into
	ring(root, 0.36, 0.05, wood, Vector3(2.2, 1.6, 3.91), Vector3(PI / 2, 0, 0))
	pane = cyl(root, 0.32, 0.32, 0.02, mat(Color(0.7, 0.85, 1.0), 0.1, 0.0, 1.0, 0.6), Vector3(2.2, 1.6, 3.92), Vector3(PI / 2, 0, 0), 20)
	var wash := RandomNumberGenerator.new()      # two washing lines, seen small across the court
	wash.seed = 61
	for line in [[1.74, 0.25], [1.54, 0.27]]:
		var ly: float = line[0]
		rod(root, Vector3(2.2 - line[1], ly, 3.9), Vector3(2.2 + line[1], ly, 3.9), 0.003, wood)
		var lx: float = 2.2 - line[1] + 0.04
		while lx < 2.2 + line[1] - 0.07:
			var sw := wash.randf_range(0.05, 0.1)
			var sh := wash.randf_range(0.07, 0.14)
			box(root, Vector3(sw, sh, 0.004), mat(Color(CLOTH[wash.randi() % CLOTH.size()]), 0.9), Vector3(lx + sw * 0.5, ly - sh * 0.5, 3.9))
			lx += sw + 0.025
	rod(root, Vector3(2.2, 1.28, 3.89), Vector3(2.2, 1.92, 3.89), 0.012, wood)
	window_glow = lamp(root, Vector3(2.2, 1.6, 3.6), Color(0.8, 0.9, 1.0), 0.8, 3.0)
	gust = motes(root, Vector3(2.4, 1.6, 1.2), Color(1, 1, 1), 40, Vector3(0.2, 0.8, 0.2), 3.0, 0.012, 1.2)
	gust.emitting = false
	lamp(root, Vector3(2.5, 2.6, 2.4), Color(1.0, 0.85, 0.65), 0.9, 5.0)
	_show()
	found("Found the Weather Bellows behind the Laundry's airing cupboard. The castle's weather is a sheet on a line.")

func _show() -> void:
	for k in SHEETS.size():
		folded[k].visible = k != int(state.flying) and k != hung
	flying_sheet.visible = hung >= 0
	if hung >= 0:
		(flying_sheet.material_override as StandardMaterial3D).albedo_color = TINT[hung]
		flying_sheet.position.y = 1.3 + treads * 0.7
	var k2 := maxi(KIND.find(weather()), 0)
	(pane.material_override as StandardMaterial3D).albedo_color = Color(TINT[k2].r, TINT[k2].g, TINT[k2].b, 0.6)
	(pane.material_override as StandardMaterial3D).emission = TINT[k2]
	window_glow.light_color = TINT[k2]

func press(key: String, _i: int) -> void:
	if key == "window":
		var w := weather()
		say({"clear": "The Washing Court, bright and dry, every line full and every sheet snapping.", "drizzle": "The Washing Court in a fine drizzle. Somebody has left one sock out. It is getting what it deserves.",
			"rain": "Rain in the Washing Court, straight down, and Mother Hesketh's voice from somewhere saying exactly what she thinks of it.",
			"storm": "The Washing Court in a storm: one forgotten pillowcase going round and round the yard like a ghost with somewhere to be.",
			"fog": "The Washing Court is gone. There is only white, and a clothes-post, and then more white.", "snow": "Snow in the Washing Court, lying along every line. The washing was got in. You asked first, did you not?"}[w] as String, 5.0)
		return
	if key == "tread":
		if hung < 0:
			sfx("castle/beam_creak_1", -8.0)
			_breathe()
			say("The quilt sinks and sighs back. Nothing on the hoist line to send up: take a sheet off its peg first.", 3.5)
			return
		treads += 1
		_breathe()
		sfx("../wind_storm", -16.0 + treads * 3.0, 0.8 + treads * 0.25)
		gust.restart()
		gust.emitting = true
		later(1.0, func(): gust.emitting = false)
		tw().tween_property(flying_sheet, "position:y", 1.3 + treads * 0.7, 0.8).set_trans(Tween.TRANS_BACK)
		if treads < 3:
			say("The ceiling drops and puffs back, and the %s sheet jumps a third of the way up the flue. (%d of 3)" % [SHEETS[hung], treads], 2.5)
			return
		var k := hung
		var was := int(state.flying)
		hung = -1
		treads = 0
		state.flying = k
		state.auto = KIND[k] == ""
		save()
		say("The %s sheet snaps out of the top of the flue and takes the wind. The %s sheet comes drifting down and folds itself on to its peg." % [SHEETS[k], SHEETS[was]], 5.0)
		later(0.9, _show)
		later(2.0, func(): _fly(k))
		return
	var k3 := int(key.trim_prefix("s"))
	if k3 == int(state.flying):
		say("That peg is empty: the %s sheet is up there now, flying." % SHEETS[k3], 3.0)
		return
	hung = k3 if hung != k3 else -1
	treads = 0
	sfx("foley/cloth_sheets_1", -6.0)
	_show()
	say("The %s sheet unfolds on to the hoist line. '%s' Three treads of the bellows will send it up." % [SHEETS[k3], NOTES[k3]] if hung >= 0 else "You fold it back on its peg.", 4.0)

func _fly(k: int) -> void:
	var kind: String = KIND[k]
	if kind == "":
		kind = ["clear", "drizzle", "rain", "fog", "clear", "snow"][randi() % 6]
		say("The patchwork sheet turns over once in the wind, considering. Then: %s. It will change its mind every few hours." % kind, 5.0)
	else:
		say({"clear": "Up the flue, the strip of sky goes blue, and the round window fills with sun.", "drizzle": "A fine drizzle begins to tick on the flue cap.",
			"rain": "Rain starts on the roof, all at once, like applause.", "storm": "The flue howls. Far off, the first thunder. You did check it was not a Monday?",
			"fog": "The strip of sky goes white and soft, and the sounds of the court go far away.", "snow": "The first flakes come spinning down the flue and melt on the quilt."}[kind] as String, 5.0)
	set_weather(kind)
	if kind == "storm":
		later(1.5, func(): sfx("weather/thunder_far", -6.0))
	_show()
	if not state.get("flown") is Dictionary:
		state.flown = {}
	state.flown[str(k)] = true
	if state.flown.size() == 7:
		if keepsake("bellows_patch", "a patch of sky-cloth", "From the Weather Bellows: you have flown every sheet, and the sky did as it was told each time.", [0.6, 0.75, 0.95]):
			room.keep("Flew all seven sheets from the Weather Bellows.")
	save()
	labels()

func _breathe() -> void:
	var q := tw()
	q.tween_property(quilt, "position:y", 2.8, 0.35).set_trans(Tween.TRANS_SINE)
	q.tween_property(quilt, "position:y", 3.3, 0.9).set_trans(Tween.TRANS_BACK)
	var p := tw()
	p.tween_property(plank, "rotation:x", -0.05, 0.2)
	p.tween_property(plank, "rotation:x", 0.12, 0.6)

func labels() -> void:
	for k in SHEETS.size():
		var l := "hang the %s sheet on the hoist line" % SHEETS[k]
		if k == int(state.flying):
			l = "the empty peg (the %s sheet is flying)" % SHEETS[k]
		elif k == hung:
			l = "fold the %s sheet back on its peg" % SHEETS[k]
		label("s%d" % k, l)
	label("tread", "tread the bellows (%d of 3)" % treads if hung >= 0 else "tread the bellows")

func tick(_dt: float) -> void:
	if not is_instance_valid(quilt):
		return
	quilt.scale.y = 1.0 + sin(t * 0.7) * 0.25      # it breathes
	for p in pleats:
		p.scale.z = 1.0 + sin(t * 0.7) * 0.3
