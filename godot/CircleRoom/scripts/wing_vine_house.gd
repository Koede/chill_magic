extends "res://scripts/hidden_room.gd"
## The Vine House (behind the too-neat ivy in the Garden): the Founders' vine, and a brick wall of iron vine-eyes, nine
## by five. Pump the rain butt (or prop the roof light open when it rains) and the shoot swells: three ties a castle
## day. Turn the shoot to choose which way it goes, tie it in to the next eye, pinch out the tip to fork it. Over
## days you draw your own espalier across the wall; the seasons dress it, and old wood carries grapes.

const COLS := 9
const ROWS := 5
const DIRS := [[0, 1], [1, 0], [0, -1], [-1, 0]]
const DIR_NAMES := ["upward", "to the right", "downward", "to the left"]

var vine: Node3D
var tip_glow: OmniLight3D
var arrow: Node3D
var roof_light: Node3D
var rain: AudioStreamPlayer
var leaf_fall: CPUParticles3D

func _init() -> void:
	KEYS = {"pump the rain butt": "pump", "prop the roof light": "roof", "turn the shoot": "turn", "tie the shoot in": "tie",
		"pinch out the tip": "pinch", "pick a grape": "grape", "read Tobiah's pruning ledger": "ledger", "saw the vine back": "saw"}

var view: ShaderMaterial

## "a long glass lean-to against a warm brick wall": old brick behind the vine and at both ends, a herringbone floor,
## and on the garden side a low brick wall with tall verdigris glazing and the garden itself beyond it, at this hour
func _dress() -> void:
	shell_light = 0.6
	var brick := skin("red_brick", Color("c8aa96"), 1.1, 0.9, 1.2)
	paint(["n_wall_n", "n_wall_w", "n_wall_e"], brick)
	paint(["n_floor"], skin("herringbone_brick", Color("e8cdb0"), 1.2, 0.85))
	view = ShaderMaterial.new()
	view.shader = load("res://shaders/orchard_view.gdshader")
	view.set_shader_parameter("table", 0.0)
	view.set_shader_parameter("bars", 0.0)
	paint(["n_wall_s", "n_ceiling"], view)
	put_away(["cornice_", "skirt_", "win"])
	var stone := skin("dressed_stone", Color("d8ccb0"), 0.7)
	var green := mat(Color(0.2, 0.42, 0.36), 0.55, 0.4)
	box(root, Vector3(9.0, 0.88, 0.1), brick, Vector3(4.5, 0.44, 2.76))
	box(root, Vector3(9.0, 0.07, 0.17), stone, Vector3(4.5, 0.915, 2.73))
	for k in 13:      # the glazing bars, each pair under a little pointed head
		var x := k * 0.75
		box(root, Vector3(0.05, 1.28, 0.05), green, Vector3(x, 1.59, 2.74))
		if k < 12:
			bent(root, [Vector3(x, 1.86, 2.74), Vector3(x + 0.19, 2.06, 2.74), Vector3(x + 0.375, 2.14, 2.74), Vector3(x + 0.56, 2.06, 2.74), Vector3(x + 0.75, 1.86, 2.74)], 0.016, green)
	for y in [1.42, 2.2]:
		box(root, Vector3(9.0, 0.06, 0.06), green, Vector3(4.5, y, 2.73))
	# a row of clay pots along the sill, one to every other light
	var clay := skin("clay_plaster", Color("c0704a"), 0.5)
	var bloom := mat(Color(0.8, 0.12, 0.14), 0.6, 0.0, 0.25)
	var frond := mat(Color(0.2, 0.42, 0.16), 0.9)
	for k in 6:
		var at := Vector3(0.75 + k * 1.5, 0.95, 2.71)
		cyl(root, 0.09, 0.062, 0.15, clay, at + Vector3(0, 0.075, 0))
		cyl(root, 0.102, 0.102, 0.03, clay, at + Vector3(0, 0.15, 0))
		for j in 7:
			var a := j * TAU / 7.0 + k
			ball(root, 0.055, frond, at + Vector3(cos(a) * 0.07, 0.2, sin(a) * 0.04), Vector3(1, 0.5, 1))
		for j in 3:
			ball(root, 0.035, bloom, at + Vector3((j - 1) * 0.055, 0.27 + (j % 2) * 0.04, 0.0))
	for x in [2.4, 6.6]:
		lamp(root, Vector3(x, 1.9, 1.0), Color(1.0, 0.74, 0.5), 0.6, 3.6)

func build() -> void:
	_dress()
	if not state.get("wood") is Array:
		_bare()
	var iron := mat(Color(0.18, 0.18, 0.2), 0.5, 0.7)
	for c in COLS:
		for r in ROWS:
			ring(root, 0.042, 0.011, mat(Color(0.72, 0.74, 0.76), 0.45, 0.3, 0.2), _eye(c, r) + Vector3(0, 0, 0.02), Vector3(PI / 2, 0, 0))
	# the glass roof sloping down from the wall, with its ribs, and the roof light on a brass rod
	var glass := mat(Color(0.7, 0.85, 0.85), 0.05, 0.0, 0.0, 0.18)
	box(root, Vector3(9.0, 0.03, 3.1), glass, Vector3(4.5, 2.75, 1.4), Vector3(0.42, 0, 0))
	for k in 10:
		box(root, Vector3(0.04, 0.05, 3.1), iron, Vector3(k * 1.0, 2.77, 1.4), Vector3(0.42, 0, 0))
	roof_light = Node3D.new()
	roof_light.position = Vector3(4.5, 2.95, 0.95)
	root.add_child(roof_light)
	box(roof_light, Vector3(0.9, 0.03, 0.8), mat(Color(0.75, 0.9, 0.9), 0.05, 0.0, 0.0, 0.3), Vector3(0, 0, 0.4))
	rod(root, Vector3(4.5, 2.2, 1.9), Vector3(4.5, 2.6, 1.6), 0.012, mat(Color(0.8, 0.62, 0.26), 0.3, 0.8))
	# twine, thermometer, the pump handle
	ball(root, 0.07, mat(Color(0.75, 0.65, 0.45), 0.9), Vector3(2.2, 1.9, 0.12))
	box(root, Vector3(0.05, 0.3, 0.02), mat(Color(0.9, 0.9, 0.86), 0.5), Vector3(7.6, 1.6, 0.06))
	rod(root, Vector3(8.45, 0.95, 2.35), Vector3(8.45, 1.3, 2.1), 0.02, iron)
	vine = Node3D.new()
	root.add_child(vine)
	tip_glow = lamp(root, Vector3.ZERO, Color(0.6, 1.0, 0.5), 0.5, 1.2)
	arrow = Node3D.new()
	root.add_child(arrow)
	box(arrow, Vector3(0.03, 0.22, 0.02), mat(Color(0.7, 1.0, 0.55), 0.5, 0.0, 2.5), Vector3(0, 0.2, 0))
	box(arrow, Vector3(0.1, 0.03, 0.02), mat(Color(0.7, 1.0, 0.55), 0.5, 0.0, 2.5), Vector3(0, 0.31, 0))
	lamp(root, Vector3(4.5, 2.4, 1.6), Color(0.85, 0.95, 0.9), 0.8, 6.0)
	leaf_fall = motes(root, Vector3(4.5, 2.0, 0.4), Color(0.75, 0.3, 0.12), 14, Vector3(4.0, 0.5, 0.2), -0.25, 0.02, 5.0)
	leaf_fall.emitting = false
	rain = bed("rain/rain_greenhouse_glass", -40.0)
	state.roof = state.get("roof", false)
	roof_light.rotation.x = -0.7 if state.roof else 0.0
	_water_free()
	_grow()
	found("Found the Vine House behind the ivy in the Garden. The Founders' vine is yours to train.")

func _bare() -> void:
	state.wood = []          # [c0, r0, c1, r1, day tied]
	state.tips = [[0, 0]]
	state.heading = 0
	state.turn = 0
	state.ties = 0
	state.watered = -1
	state.pumps = 0

func _eye(c: int, r: int) -> Vector3:
	return Vector3(0.7 + c * 0.95, 0.55 + r * 0.5, 0.1)

func _tip() -> Array:
	return state.tips[int(state.turn) % state.tips.size()]

## rain through the open roof light waters the vine for nothing
func _water_free() -> void:
	if state.roof and weather() in ["drizzle", "rain", "storm"] and int(state.watered) != day():
		state.watered = day()
		state.ties = 3
		save()
		later(1.5, func(): say("Rain is coming in at the open roof light and running down the trunk. The shoot has swelled: three buds, three ties today.", 5.0))

func _grow() -> void:
	for c in vine.get_children():
		c.queue_free()
	var s := season()
	var bark := mat(Color(0.36, 0.25, 0.16), 0.9)
	var leaf := mat({"spring": Color(0.55, 0.8, 0.35), "summer": Color(0.2, 0.5, 0.18), "autumn": Color(0.75, 0.25, 0.1), "winter": Color(0.4, 0.3, 0.2)}[s] as Color, 0.8)
	var grape := mat(Color(0.35, 0.12, 0.4) if s == "autumn" else Color(0.55, 0.75, 0.3), 0.3)
	rod(vine, Vector3(0.6, 0.0, 0.2), _eye(0, 0), 0.07, bark)
	var today := day()
	for w in state.wood:
		var a := _eye(int(w[0]), int(w[1]))
		var b := _eye(int(w[2]), int(w[3]))
		var age: int = today - int(w[4])
		rod(vine, a, b, 0.018 + minf(age, 6) * 0.004, bark)
		if s != "winter":
			for k in 2:
				var p := a.lerp(b, 0.3 + k * 0.4)
				box(vine, Vector3(0.14, 0.12, 0.01), leaf, p + Vector3(0.05 * (k * 2 - 1), 0.07, 0.03), Vector3(0, 0, 0.5 * (k * 2 - 1)))
		if age >= 2 and s in ["summer", "autumn"]:
			var g := a.lerp(b, 0.5) + Vector3(0, -0.12, 0.04)
			for k in 5:
				ball(vine, 0.025, grape, g + Vector3((k % 2) * 0.035 - 0.017, -(k / 2) * 0.035, 0))
	for tp in state.tips:
		ball(vine, 0.03 + 0.012 * int(state.ties), mat(Color(0.6, 0.9, 0.4), 0.5, 0.0, 1.0), _eye(int(tp[0]), int(tp[1])) + Vector3(0, 0, 0.03))
	leaf_fall.emitting = s == "winter" or s == "autumn"
	var tp2: Array = _tip()
	tip_glow.position = _eye(int(tp2[0]), int(tp2[1])) + Vector3(0, 0, 0.2)
	arrow.position = _eye(int(tp2[0]), int(tp2[1])) + Vector3(0, 0, 0.06)
	arrow.rotation.z = -int(state.heading) * PI / 2

func _used(c: int, r: int) -> bool:
	if c == 0 and r == 0:
		return true
	for w in state.wood:
		if int(w[2]) == c and int(w[3]) == r:
			return true
	return false

func press(key: String, _i: int) -> void:
	match key:
		"pump":
			if int(state.watered) == day():
				say("The butt gurgles. The vine has had its drink today: come back tomorrow, or leave the roof light open for the rain.", 4.0)
				return
			state.pumps = int(state.pumps) + 1
			sfx("tea/tea_pour", -6.0, 0.8)
			if int(state.pumps) >= 3:
				state.pumps = 0
				state.watered = day()
				state.ties = 3
				say("Third pump. Water runs down the channel to the trunk, and the shoot's tip swells into three fat buds. Three ties today.", 4.5)
			else:
				say("The handle creaks, and water coughs up the pipe. (%d of 3)" % int(state.pumps), 2.0)
		"roof":
			state.roof = not state.roof
			tw().tween_property(roof_light, "rotation:x", -0.7 if state.roof else 0.0, 0.8)
			sfx("castle/beam_creak_2", -8.0)
			say("You prop the roof light open on its brass rod. If it rains, the vine waters itself." if state.roof else "You let the roof light down. Snug.", 3.5)
			_water_free()
		"turn":
			state.heading = (int(state.heading) + 1) % 4
			say("You bend the shoot gently: it will go %s." % DIR_NAMES[int(state.heading)], 2.0)
		"tie":
			if int(state.ties) <= 0:
				say("The shoot has no growing left in it today. Pump the rain butt (three pumps), once a day.", 3.5)
				return
			var tp: Array = _tip()
			var d: Array = DIRS[int(state.heading)]
			var c := int(tp[0]) + int(d[0])
			var r := int(tp[1]) + int(d[1])
			if c < 0 or c >= COLS or r < 0 or r >= ROWS:
				say("There is no wall left that way. Turn the shoot.", 2.5)
				return
			if _used(c, r):
				say("That eye already has wood tied to it. Turn the shoot another way.", 2.5)
				return
			state.wood.append([int(tp[0]), int(tp[1]), c, r, day()])
			state.tips[int(state.turn) % state.tips.size()] = [c, r]
			state.ties = int(state.ties) - 1
			state.turn = int(state.turn) + 1
			sfx("foley/cloth_sheets_2", -10.0, 1.5)
			note(4.0 + r * 2.0, -16.0)
			say("A twist of twine, and the shoot is tied in. It will be wood by tomorrow. (%d left today)" % int(state.ties), 2.5)
			if state.wood.size() == 44:
				if keepsake("vine_grape", "a pressed vine leaf", "The whole wall of the Vine House, trained by you, eye by eye.", [0.4, 0.7, 0.3]):
					room.keep("Trained the Founders' vine across the whole wall of the Vine House.")
		"pinch":
			if state.tips.size() >= 4:
				say("Four shoots is as many as she will carry. Tobiah's ledger is firm on this.", 3.0)
				return
			var tp3: Array = _tip()
			if tp3 in state.tips.slice(0, 0):
				return
			state.tips.append([int(tp3[0]), int(tp3[1])])
			say("You pinch out the tip between finger and thumb. Tomorrow it will fork: two shoots to steer, turn and turn about.", 4.0)
		"grape":
			var ripe := false
			for w in state.wood:
				if day() - int(w[4]) >= 2:
					ripe = true
			var s := season()
			if not ripe or not s in ["summer", "autumn"]:
				say({"spring": "Only leaf buds yet, sticky and bright. Grapes come on wood two days old, in summer.", "summer": "No bunches yet: they come on wood at least two days old.",
					"autumn": "No bunches yet: they come on wood at least two days old.", "winter": "Bare wood, and your own pattern showing plain against the brick. Nothing to pick till summer."}[s] as String, 4.0)
				return
			sfx("tea/cup_clink_1", -14.0, 2.0)
			say("Purple, warm from the brick, and so sweet it makes your ears ring." if s == "autumn" else "Green, hard, and so sour your whole face folds up. Tobiah's ledger did say autumn.", 4.0)
		"ledger":
			read(["[font_size=24]Tobiah's Pruning Ledger[/font_size]\n\n[i]The Founders' vine. Every trainer's shape, sketched in pencil[/i]",
				"[b]How[/b]\n\nPump the butt three times, once a day: three buds, three ties. Bend the shoot the way you want it, tie it in to the next eye. Pinch the tip to fork it. Leave the roof light propped in wet weather and she waters herself.\n\nFruit comes on wood two days old. Green in summer. Wait for autumn.",
				"[b]Shapes, so far[/b]\n\n1911, a fan.\n1954, a heart, for someone.\n1987, tried to spell TOBIAH, ran out of wall at TOBI.\n2003, a perfectly straight line, by the Headmaster, who then lost interest.\n\nThis year: %d ties, and counting." % state.wood.size(),
				"[i]On the last page:[/i] 'If you make a mess of it, saw her back to the trunk. She does not mind. She has been sawn back by better people than you. — T.R.'"])
			return
		"saw":
			if not state.get("sure", false):
				state.sure = true
				say("Saw the whole vine back to the trunk and start again? Press again if you mean it.", 4.0)
				return
			var keep_roof: bool = state.roof
			_bare()
			state.roof = keep_roof
			state.sure = false
			sfx("foley/rocking_chair_creak_3", -6.0, 1.6)
			say("Back to the trunk. She does not mind. One green shoot, and a whole wall to draw on.", 4.0)
	if key != "saw":
		state.sure = false
	save()
	_grow()

func labels() -> void:
	label("turn", "turn the shoot (it will go %s)" % DIR_NAMES[int(state.heading)])
	label("tie", "tie the shoot in (%d left today)" % int(state.ties))
	label("roof", "let the roof light down" if state.roof else "prop the roof light open")
	label("pump", "pump the rain butt" if int(state.watered) != day() else "the rain butt (watered today)")
	label("saw", "saw the vine back to the trunk" if not state.get("sure", false) else "yes: saw it all back")

func tick(_dt: float) -> void:
	view.set_shader_parameter("hour", hour())
	view.set_shader_parameter("rain", 1.0 if weather() in ["rain", "storm"] else (0.6 if weather() == "drizzle" else 0.0))
	tip_glow.light_energy = 0.4 + sin(t * 2.0) * 0.2
	if rain != null:
		var wet := {"drizzle": -16.0, "rain": -10.0, "storm": -6.0}
		rain.volume_db = lerpf(rain.volume_db, wet.get(weather(), -60.0), 0.02)
