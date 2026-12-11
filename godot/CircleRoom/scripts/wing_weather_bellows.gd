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

func build() -> void:
	if not state.has("flying"):
		state.flying = maxi(KIND.find(weather()), 0)
	var wood := mat(Color(0.42, 0.3, 0.18), 0.8)
	# pleated canvas walls: patches of different cloth between timber ribs
	for k in 16:
		var c := Color.from_hsv(fposmod(0.08 + k * 0.21, 1.0), 0.25, 0.75)
		box(root, Vector3(0.28, 3.4, 0.05), mat(c, 0.95), Vector3(0.02, 1.7, 0.15 + k * 0.25), Vector3(0, 0.5 if k % 2 == 0 else -0.5, 0))
	for k in 6:
		box(root, Vector3(0.08, 3.5, 0.1), wood, Vector3(k * 1.0, 1.75, 0.04))
	# the quilted ceiling, which breathes, and the flue with its strip of sky
	quilt = box(root, Vector3(4.8, 0.12, 3.8), mat(Color(0.75, 0.6, 0.5), 0.95), Vector3(2.5, 3.3, 2.0))
	for k in 5:
		box(quilt, Vector3(4.8, 0.02, 0.03), mat(Color(0.5, 0.35, 0.3), 0.9), Vector3(0, -0.07, -1.6 + k * 0.8))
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
	ring(root, 0.36, 0.05, wood, Vector3(2.2, 1.6, 3.97), Vector3(PI / 2, 0, 0))
	pane = cyl(root, 0.32, 0.32, 0.02, mat(Color(0.7, 0.85, 1.0), 0.1, 0.0, 1.0, 0.6), Vector3(2.2, 1.6, 3.98), Vector3(PI / 2, 0, 0), 20)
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
