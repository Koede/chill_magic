extends "res://scripts/hidden_room.gd"
## The Understairs Playhouse (through the Green Room's mirror): a little theatre that puts on the play you choose. Three
## painted wheels in the prompt corner: SCENE (the Sea, the Forest, the Kitchen, the Moon), PLAYER (the Knight, who is
## a coat-stand in a helmet; the Kettle; the Gull; the Small Ghost) and ENDING (Happily, Stormily, With a Dance). Sit in
## the front row or ring for curtain up: the candles sink, the curtain parts, and a short dumb show plays in three
## beats. The caption board spells the title, and Wynn (who has seat C4 and has never missed a night) chalks her review
## on the playbill wall. Forty-eight plays; five of them earn five stars, and one makes her come up and take a bow.

const SCENES := ["the Sea", "the Forest", "the Kitchen", "the Moon"]
const PLAYERS := ["the Knight", "the Kettle", "the Gull", "the Small Ghost"]
const ENDINGS := ["Happily", "Stormily", "With a Dance"]
const BACK := [Color(0.16, 0.32, 0.5), Color(0.16, 0.34, 0.18), Color(0.5, 0.3, 0.16), Color(0.06, 0.07, 0.18)]
const WORDS := {1: ["Brave.", "Puzzling.", "Short."], 2: ["Damp.", "Earnest.", "Noisy."], 3: ["Charming.", "Sincere.", "Promising."],
	4: ["Delightful.", "Moving.", "Splendid."], 5: ["Perfect.", "Unforgettable.", "Again!"]}
const BEST := ["2-1-0", "0-0-1", "3-2-2", "1-2-0", "0-3-1", "3-3-2"]      # scene-player-ending: five stars (the last one: the bow)

var curtain_l: Node3D
var curtain_r: Node3D
var backdrop: MeshInstance3D
var caption: Label3D
var bill: Label3D
var stage_light: OmniLight3D
var house: Array = []        # the floating candles' lights
var flames: Array = []
var scene_bits: Array = []   # one Node3D per scene
var actors: Array = []       # one Node3D per player
var wheel_marks: Array = []
var wynn: Node3D
var wynn_light: OmniLight3D
var fx: CPUParticles3D
var showing := -1.0
var show_len := 24.0
var beat := -1

func _init() -> void:
	KEYS = {"turn the SCENE wheel": "scene", "turn the PLAYER wheel": "player", "turn the ENDING wheel": "ending",
		"ring for curtain up": "go", "read the reviews": "bill"}
	SEATS = {"sit in the front row": "front"}

## A jewel box of a theatre: oxblood velvet and gilt, two boxes on each side, a painted midnight vault full of gold
## stars, a scalloped valance, footlights, and twelve real plush seats where the shell had three red bars.
func _dress() -> void:
	shell_light = 0.75
	var velvet := skin("velour_velvet", Color("8c2832"), 0.9, 0.95, 0.8)
	var wood := skin("dark_wood", Color("8a5a40"), 1.0, 0.6)
	var gilt := mat(Color(0.82, 0.62, 0.25), 0.3, 0.8)
	paint(["n_wall_"], velvet)
	paint(["n_floor"], skin("old_wood_floor", Color("5a3426"), 1.6, 0.75))
	paint(["prop_stage"], skin("old_wood_floor", Color("a87c54"), 1.2, 0.6))
	put_away(["n_ceiling", "cornice_", "skirt_", "prop_row_"])
	# the painted night overhead
	var sky := mat(Color(0.1, 0.16, 0.42), 1.0, 0.0, 0.75)
	surf(root, sky, 32, 2, func(u: float, v: float) -> Vector3:
		return Vector3(u * 6.0, 3.75 + 0.72 * sin(u * PI), v * 9.0))
	var star := mat(Color(1.0, 0.82, 0.42), 0.4, 0.6, 1.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7213
	for k in 130:
		var u := rng.randf_range(0.04, 0.96)
		var at := Vector3(u * 6.0, 3.74 + 0.72 * sin(u * PI), rng.randf_range(2.6, 8.85))
		ball(root, rng.randf_range(0.008, 0.022) if k % 17 else 0.045, star, at)
	for z in [2.55, 5.3, 8.9]:      # gilt ribs
		var pts := []
		for i in 17:
			var u := i / 16.0
			pts.append(Vector3(0.02 + u * 5.96, 3.72 + 0.72 * sin(u * PI), z))
		bent(root, pts, 0.03, gilt)
	# the sides: panelling to the chair rail, gilt pilasters, and a little box above, two to a side
	for side in [0.0, 6.0]:
		var into := 1.0 if side == 0.0 else -1.0
		var x: float = side + into * 0.025
		for run in ([[2.6, 3.1], [4.1, 9.0]] if side == 0.0 else [[4.6, 9.0]]):      # (the way back is in the west wall)
			var mid: float = (run[0] + run[1]) / 2.0
			box(root, Vector3(0.05, 0.85, run[1] - run[0]), wood, Vector3(x, 0.425, mid))
			rod(root, Vector3(x + into * 0.03, 0.86, run[0]), Vector3(x + into * 0.03, 0.86, run[1]), 0.022, gilt)
		rod(root, Vector3(x + into * 0.03, 3.72, 0.0), Vector3(x + into * 0.03, 3.72, 9.0), 0.04, gilt)
		for z in [5.25, 7.65, 8.8]:
			box(root, Vector3(0.05, 2.85, 0.11), gilt, Vector3(x, 2.28, z))
		for zc in [4.25, 6.45]:
			var front := func(a: float, y: float) -> Vector3:
				return Vector3(side + into * 0.48 * sin(a), y, zc - 0.74 * cos(a))
			surf(root, wood, 16, 1, func(u: float, v: float) -> Vector3: return front.call(u * PI, 2.42 + v * 0.46))
			surf(root, wood, 16, 3, func(u: float, v: float) -> Vector3:      # the belly under it
				var a := u * PI
				var k := cos(v * PI / 2.0)
				return Vector3(side + into * 0.48 * sin(a) * k, 2.42 - 0.26 * sin(v * PI / 2.0), zc - 0.74 * cos(a) * k))
			for y in [2.42, 2.9]:
				var pts := []
				for i in 17:
					pts.append(front.call(i / 16.0 * PI, y))
				bent(root, pts, 0.03, gilt)
			for i in range(1, 8):
				ball(root, 0.045, gilt, front.call(i / 8.0 * PI, 2.66), Vector3(1, 1.6, 1))
			surf(root, velvet, 40, 1, func(u: float, v: float) -> Vector3:      # its own little swag
				var a := u * PI
				var drop := 0.14 + 0.12 * absf(sin(u * PI * 3.0))
				return Vector3(side + into * (0.3 * sin(a) + 0.02), 3.6 - v * drop, zc - 0.8 * cos(a)))
			ball(root, 0.035, mat(Color(1.0, 0.75, 0.4), 0.5, 0.0, 3.0), Vector3(side + into * 0.1, 3.05, zc))
		lamp(root, Vector3(side + into * 0.7, 3.0, 5.35), Color(1.0, 0.72, 0.45), 0.9, 4.0)
	lamp(root, Vector3(3.0, 3.3, 5.6), Color(1.0, 0.8, 0.6), 0.8, 5.5)
	# the proscenium: dark wings either side, a lunette over the header, a scalloped valance with a gold fringe
	for x in [0.14, 5.86]:
		box(root, Vector3(0.28, 3.75, 0.2), wood, Vector3(x, 1.875, 2.45))
	surf(root, velvet, 32, 1, func(u: float, v: float) -> Vector3:
		return Vector3(u * 6.0, lerpf(3.78, maxf(3.78, 3.75 + 0.72 * sin(u * PI)), v), 2.44))
	var swag := skin("velour_velvet", Color("b8323c"), 0.7, 0.9, 0.8)
	var hem := func(u: float) -> float:
		return 3.16 - 0.2 * absf(sin(u * PI * 6.0))
	surf(root, swag, 96, 3, func(u: float, v: float) -> Vector3:
		return Vector3(0.62 + u * 4.76, lerpf(3.45, hem.call(u), v), 2.5 + 0.035 * sin(u * 150.0) * v))
	for i in 97:
		ball(root, 0.018, gilt, Vector3(0.62 + i / 96.0 * 4.76, hem.call(i / 96.0) - 0.02, 2.5), Vector3(1, 1.8, 1))
	ball(root, 0.2, gilt, Vector3(3.0, 3.6, 2.62), Vector3(1, 1, 0.3))
	for k in 16:      # a gilt sunburst
		var a := k * TAU / 16.0
		rod(root, Vector3(3.0, 3.6, 2.62), Vector3(3.0 + cos(a) * (0.42 if k % 2 == 0 else 0.3), 3.6 + sin(a) * (0.3 if k % 2 == 0 else 0.22), 2.62), 0.012, gilt)
	# the stage's lip and its footlights
	box(root, Vector3(6.0, 0.55, 0.03), wood, Vector3(3.0, 0.3, 2.515))
	rod(root, Vector3(0.0, 0.6, 2.53), Vector3(6.0, 0.6, 2.53), 0.025, gilt)
	for k in 9:
		var x := 0.9 + k * 0.525
		ball(root, 0.09, gilt, Vector3(x, 0.63, 2.47), Vector3(1, 0.75, 0.5))
		ball(root, 0.03, mat(Color(1.0, 0.8, 0.45), 0.5, 0.0, 3.5), Vector3(x, 0.66, 2.41))
	for x in [1.7, 4.3]:
		lamp(root, Vector3(x, 0.8, 2.75), Color(1.0, 0.75, 0.45), 0.5, 2.6)
	# twelve plush seats in three rows; C4 has a brass plate and a regular
	for row in 3:
		for x in [1.5, 3.0, 3.75, 4.5]:
			_seat(Vector3(x, 0.0, [5.0, 6.1, 7.2][row]), 0.44 + row * 0.04, velvet, wood, gilt)
	box(root, Vector3(0.16, 0.07, 0.012), gilt, Vector3(4.5, 0.88, 7.5))
	text(root, "C4", 0.0011, Color(0.2, 0.12, 0.05), Vector3(4.5, 0.88, 7.508), Vector3.ZERO, true)

func _seat(at: Vector3, h: float, velvet: Material, wood: Material, gilt: Material) -> void:
	box(root, Vector3(0.58, 0.12, 0.46), velvet, at + Vector3(0, h - 0.06, -0.02))
	box(root, Vector3(0.6, 0.06, 0.5), wood, at + Vector3(0, h - 0.15, 0))
	for face in [0.22, 0.285]:      # the back, round-topped, plush in front and behind
		surf(root, velvet, 12, 1, func(u: float, v: float) -> Vector3:
			return at + Vector3((u - 0.5) * 0.56, h + v * (0.4 + 0.12 * sqrt(maxf(0.0, 1.0 - pow(2.0 * u - 1.0, 2.0)))), face))
	var top := []
	for i in 13:
		var u := i / 12.0
		top.append(at + Vector3((u - 0.5) * 0.57, h + 0.4 + 0.12 * sqrt(maxf(0.0, 1.0 - pow(2.0 * u - 1.0, 2.0))), 0.253))
	bent(root, top, 0.034, wood)
	for sx in [-0.31, 0.31]:
		box(root, Vector3(0.06, h + 0.18, 0.06), wood, at + Vector3(sx, (h + 0.18) / 2.0, 0.24))
		box(root, Vector3(0.07, 0.05, 0.42), wood, at + Vector3(sx, h + 0.16, 0.02))
		box(root, Vector3(0.05, h + 0.14, 0.05), wood, at + Vector3(sx, (h + 0.14) / 2.0, -0.18))
		ball(root, 0.035, gilt, at + Vector3(sx, h + 0.2, -0.19))

func build() -> void:
	for k in ["scene", "player", "ending"]:
		if not state.has(k):
			state[k] = 0
	if not state.get("reviews") is Array:
		state.reviews = []
	if not state.get("staged") is Dictionary:
		state.staged = {}
	var red := mat(Color(0.55, 0.06, 0.08), 0.8)
	var gold := mat(Color(0.8, 0.62, 0.26), 0.35, 0.7)
	var dark := mat(Color(0.12, 0.08, 0.07), 0.9)
	# the proscenium: two pillars, a gilt header, the caption board over it
	box(root, Vector3(0.35, 3.2, 0.3), gold, Vector3(0.45, 2.2, 2.45))
	box(root, Vector3(0.35, 3.2, 0.3), gold, Vector3(5.55, 2.2, 2.45))
	box(root, Vector3(5.5, 0.4, 0.3), gold, Vector3(3.0, 3.6, 2.45))
	box(root, Vector3(3.0, 0.42, 0.06), dark, Vector3(3.0, 4.06, 2.5))
	caption = text(root, "TONIGHT\nA NEW PLAY", 0.0035, Color(0.95, 0.85, 0.55), Vector3(3.0, 4.06, 2.54), Vector3.ZERO, true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# the backdrop flat and the stage's own light
	backdrop = box(root, Vector3(5.2, 3.0, 0.05), mat(BACK[state.scene], 0.9), Vector3(3.0, 2.1, 0.25))
	stage_light = lamp(root, Vector3(3.0, 3.0, 1.6), Color(1.0, 0.85, 0.6), 0.0, 5.0)
	# the curtain, in two halves that part
	_dress()
	curtain_l = Node3D.new()
	curtain_r = Node3D.new()
	for c in [curtain_l, curtain_r]:
		root.add_child(c)
		var cloth := skin("velour_velvet", Color("a0222e"), 0.8, 0.85, 0.8)
		cloth.uv1_world_triplanar = false
		surf(c, cloth, 72, 1, func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * 2.64, (v - 0.5) * 2.95, 0.075 * sin(u * 62.0)))
		rod(c, Vector3(-1.32, -1.44, 0.09), Vector3(1.32, -1.44, 0.09), 0.02, gold)
	curtain_l.position = Vector3(1.75, 2.08, 2.3)
	curtain_r.position = Vector3(4.25, 2.08, 2.3)
	_scenes()
	_actors()
	# the floating candles over the house
	for k in 10:
		var p := Vector3(0.8 + (k % 5) * 1.1, 3.1 + (k % 3) * 0.25, 4.6 + (k / 5) * 2.0)
		cyl(root, 0.025, 0.028, 0.16, mat(Color(0.95, 0.92, 0.82), 0.5), p)
		flames.append(ball(root, 0.02, mat(Color(1.0, 0.75, 0.35), 0.5, 0.0, 4.0), p + Vector3(0, 0.11, 0), Vector3(1, 1.8, 1)))
		if k % 2 == 0:
			house.append(lamp(root, p + Vector3(0, 0.2, 0), Color(1.0, 0.78, 0.5), 0.55, 4.0))
	# the prompt corner: three painted wheels on the desk
	for k in 3:
		var w := Node3D.new()
		w.position = Vector3(5.2, 1.15, 3.0 + k * 0.4)
		w.rotation.y = -PI / 2
		root.add_child(w)
		cyl(w, 0.16, 0.16, 0.03, mat([Color(0.3, 0.45, 0.6), Color(0.6, 0.45, 0.25), Color(0.55, 0.25, 0.3)][k], 0.6), Vector3.ZERO, Vector3(PI / 2, 0, 0), 16)
		wheel_marks.append(text(w, "", 0.0018, Color(0.98, 0.95, 0.85), Vector3(0, 0, 0.02), Vector3.ZERO, true))
	# the playbill wall (west) and Wynn, in C4
	bill = text(root, "", 0.0026, Color(0.92, 0.9, 0.84), Vector3(0.03, 1.6, 6.3), Vector3(0, PI / 2, 0))
	bill.width = 520
	box(root, Vector3(0.01, 1.4, 1.9), dark, Vector3(0.015, 1.55, 6.3))
	wynn = Node3D.new()
	wynn.position = Vector3(4.5, 1.05, 7.25)
	root.add_child(wynn)
	wynn_light = lamp(wynn, Vector3.ZERO, Color(0.7, 0.8, 1.0), 0.35, 1.2)
	ball(wynn, 0.06, mat(Color(0.75, 0.85, 1.0), 0.5, 0.0, 1.5, 0.35), Vector3.ZERO, Vector3(1, 1.5, 1))
	fx = motes(root, Vector3(3.0, 2.5, 1.3), Color(1, 0.9, 0.6), 60, Vector3(2.0, 0.6, 0.6), -0.4, 0.02, 3.0)
	fx.emitting = false
	_show_choice()
	_show_bill()
	found("Found the Understairs Playhouse through the Green Room's mirror. Wynn has seat C4.")
	if hour() >= 23.0 or hour() < 4.0:
		if not state.has("request_day") or state.request_day != day():
			state.request_day = day()
			state.request = [randi() % 4, randi() % 4, randi() % 3]
			save()
		var r: Array = state.request
		later(2.0, func(): say("On the front-row seat, a programme in faint blue chalk: 'Tonight, if you would: %s at %s, %s. — W.'" % [PLAYERS[r[1]], SCENES[r[0]], ENDINGS[r[2]].to_lower()], 6.0))

func _scenes() -> void:
	# the Sea: three wave flats that rock
	var sea := Node3D.new()
	for k in 3:
		var w := box(sea, Vector3(5.0, 0.35, 0.04), mat(Color(0.2, 0.42 + k * 0.06, 0.62), 0.7), Vector3(3.0, 0.75 + k * 0.12, 0.7 + k * 0.4))
		w.set_meta("rock", k)
	# the Forest: two cut-out trees and a log
	var forest := Node3D.new()
	for x in [1.3, 4.6]:
		cyl(forest, 0.08, 0.12, 1.6, mat(Color(0.35, 0.22, 0.12), 0.9), Vector3(x, 1.4, 0.8))
		ball(forest, 0.55, mat(Color(0.2, 0.42, 0.18), 0.9), Vector3(x, 2.4, 0.8), Vector3(1, 1.2, 0.3))
	# the Kitchen: a painted hearth with a glow, and a table
	var kitchen := Node3D.new()
	box(kitchen, Vector3(1.4, 1.2, 0.1), mat(Color(0.4, 0.3, 0.25), 0.9), Vector3(1.2, 1.2, 0.4))
	box(kitchen, Vector3(0.8, 0.6, 0.06), mat(Color(1.0, 0.45, 0.15), 0.5, 0.0, 2.0), Vector3(1.2, 0.95, 0.46))
	box(kitchen, Vector3(1.4, 0.06, 0.7), mat(Color(0.45, 0.3, 0.18), 0.8), Vector3(4.3, 1.3, 1.2))
	# the Moon: a great paper moon that rises
	var moon := Node3D.new()
	var m := cyl(moon, 0.6, 0.6, 0.03, mat(Color(0.95, 0.93, 0.8), 0.6, 0.0, 1.2), Vector3(4.0, 2.6, 0.35), Vector3(PI / 2, 0, 0), 24)
	m.set_meta("moon", true)
	for s in [sea, forest, kitchen, moon]:
		root.add_child(s)
		s.visible = false
		scene_bits.append(s)

func _actors() -> void:
	var iron := mat(Color(0.55, 0.56, 0.6), 0.35, 0.8)
	var wood := mat(Color(0.42, 0.28, 0.16), 0.7)
	var knight := Node3D.new()
	cyl(knight, 0.03, 0.04, 1.3, wood, Vector3(0, 0.65, 0))
	cyl(knight, 0.25, 0.25, 0.04, wood, Vector3(0, 0.02, 0))
	ball(knight, 0.16, iron, Vector3(0, 1.38, 0), Vector3(1, 1.15, 1))
	box(knight, Vector3(0.9, 0.04, 0.04), wood, Vector3(0, 1.1, 0))
	box(knight, Vector3(0.06, 0.5, 0.02), iron, Vector3(0.45, 1.3, 0))      # the sword, which is a spoon
	var kettle := Node3D.new()
	ball(kettle, 0.3, mat(Color(0.85, 0.6, 0.3), 0.3, 0.8), Vector3(0, 0.35, 0), Vector3(1, 0.85, 1))
	rod(kettle, Vector3(0.22, 0.35, 0), Vector3(0.45, 0.6, 0), 0.04, mat(Color(0.85, 0.6, 0.3), 0.3, 0.8))
	ring(kettle, 0.18, 0.03, mat(Color(0.2, 0.15, 0.1), 0.6), Vector3(0, 0.68, 0), Vector3(PI / 2, 0, 0))
	var gull := Node3D.new()
	ball(gull, 0.22, mat(Color(0.95, 0.95, 0.95), 0.6), Vector3(0, 0, 0), Vector3(1.5, 0.7, 0.7))
	for sx in [-1, 1]:
		box(gull, Vector3(0.12, 0.02, 0.6), mat(Color(0.85, 0.86, 0.88), 0.6), Vector3(0, 0.05, sx * 0.35)).set_meta("wing", sx)
	box(gull, Vector3(0.14, 0.05, 0.05), mat(Color(0.95, 0.7, 0.2), 0.5), Vector3(0.36, 0, 0))
	var ghost := Node3D.new()
	var sheet := mat(Color(0.92, 0.95, 1.0), 0.6, 0.0, 0.6, 0.75)
	ball(ghost, 0.28, sheet, Vector3(0, 0.95, 0))
	cyl(ghost, 0.28, 0.4, 0.8, sheet, Vector3(0, 0.5, 0), Vector3.ZERO, 14)
	for sx in [-0.1, 0.1]:
		ball(ghost, 0.035, mat(Color(0.05, 0.05, 0.08)), Vector3(sx, 1.0, 0.25))
	for a in [knight, kettle, gull, ghost]:
		root.add_child(a)
		a.visible = false
		actors.append(a)

func _title() -> String:
	return "%s\nAT %s\n(%s)" % [PLAYERS[state.player].to_upper(), SCENES[state.scene].trim_prefix("the ").to_upper(), ENDINGS[state.ending].to_upper()]

func _show_choice() -> void:
	wheel_marks[0].text = SCENES[state.scene].trim_prefix("the ").to_upper()
	wheel_marks[1].text = PLAYERS[state.player].trim_prefix("the ").to_upper()
	wheel_marks[2].text = ENDINGS[state.ending].to_upper()
	(backdrop.material_override as StandardMaterial3D).albedo_color = BACK[state.scene]
	for k in 4:
		scene_bits[k].visible = k == state.scene

func _show_bill() -> void:
	var lines := ["PLAYBILL\n(reviews by W., seat C4)\n"]
	for r in state.reviews.slice(maxi(0, state.reviews.size() - 7)):
		lines.append(r)
	if state.reviews.is_empty():
		lines.append("Nothing yet. The last notice reads: 'The Founders' Revue. Long. — W.'")
	lines.append("\n%d of 48 plays staged" % state.staged.size())
	bill.text = "\n".join(lines)

func press(key: String, _i: int) -> void:
	if showing >= 0.0 and key != "bill":
		say("Shh. The play is on.", 1.5)
		return
	if key in ["scene", "player", "ending"]:
		var n := {"scene": 4, "player": 4, "ending": 3}[key] as int
		state[key] = (state[key] + 1) % n
		_show_choice()
		save()
		sfx("castle/clock_tick", -8.0, 1.4)
		var wheel: Node3D = wheel_marks[["scene", "player", "ending"].find(key)].get_parent()      # it spins and clunks home
		tw().tween_property(wheel, "rotation:z", wheel.rotation.z - TAU * (1.0 + 1.0 / n), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var now := {"scene": SCENES[state.scene], "player": PLAYERS[state.player], "ending": ENDINGS[state.ending]}[key] as String
		var what := {"scene": "The backdrop flat rumbles round in its grooves: %s." % now, "player": "In the wings, %s slides to the edge of its runner, ready." % now,
			"ending": "The ending wheel clicks to %s." % now.to_upper()}[key] as String
		say(what, 2.0)
	elif key == "go":
		_begin()
	elif key == "bill":
		var pages := ["[font_size=24]The Playbill Wall[/font_size]\n\n[i]Wynn's reviews, in chalk, in a small careful hand[/i]"]
		if state.reviews.is_empty():
			pages.append("Only one old notice: 'The Founders' Revue. Long. Ansel sang. — W.'")
		else:
			pages.append("\n".join(state.reviews))
		pages.append("%d of the 48 plays you can make have been staged.\n\nAt the bottom, smaller: 'Five of them are perfect. One of them I should like to see very much. — W.'" % state.staged.size())
		read(pages)
	labels()

func seated(_key: String) -> void:
	if showing < 0.0:
		later(1.5, _begin)

func labels() -> void:
	label("scene", "turn the SCENE wheel (%s)" % SCENES[state.scene])
	label("player", "turn the PLAYER wheel (%s)" % PLAYERS[state.player])
	label("ending", "turn the ENDING wheel (%s)" % ENDINGS[state.ending])
	label("go", "ring for curtain up" if showing < 0.0 else "the play is on")

func _begin() -> void:
	if showing >= 0.0:
		return
	showing = 0.0
	beat = -1
	caption.text = _title()
	sfx("candle/candle_blow_out", -10.0)
	var t := tw().set_parallel(true)
	for l in house:
		t.tween_property(l, "light_energy", 0.05, 2.0)
	t.tween_property(stage_light, "light_energy", 1.6, 2.5)
	t.tween_property(curtain_l, "position:x", 0.4, 2.5).set_delay(1.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(curtain_r, "position:x", 5.6, 2.5).set_delay(1.5).set_trans(Tween.TRANS_SINE)
	labels()

func _end() -> void:
	var t := tw().set_parallel(true)
	t.tween_property(curtain_l, "position:x", 1.75, 2.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(curtain_r, "position:x", 4.25, 2.0).set_trans(Tween.TRANS_SINE)
	for l in house:
		t.tween_property(l, "light_energy", 0.55, 2.5).set_delay(1.5)
	t.tween_property(stage_light, "light_energy", 0.0, 2.0).set_delay(1.0)
	fx.emitting = false
	later(2.2, _strike)
	later(3.0, _review)

func _strike() -> void:
	for a in actors:
		a.visible = false

func _review() -> void:
	var key := "%d-%d-%d" % [state.scene, state.player, state.ending]
	var stars: int = 1 + (state.scene * 7 + state.player * 5 + state.ending * 3 + 2) % 4      # one to four, always the same for a play
	if key in BEST:
		stars = 5
	var r: Array = state.get("request", [])
	var asked := r.size() == 3 and key == "%d-%d-%d" % r
	if asked and stars < 5:
		stars += 1
	var word: String = WORDS[stars][(state.scene + state.player + state.ending) % 3]
	var line := "%s at %s, %s: %s %s" % [PLAYERS[state.player], SCENES[state.scene].trim_prefix("the "), ENDINGS[state.ending].to_lower(), "*".repeat(stars), word]
	state.reviews.append(line)
	if state.reviews.size() > 30:
		state.reviews.pop_front()
	var first: bool = not state.staged.has(key)
	state.staged[key] = stars
	showing = -1.0
	_show_bill()
	save()
	labels()
	sfx("paper/paper_handle", -8.0)
	say("A scratch of chalk from row C. Wynn's review goes up on the playbill wall: %s %s" % ["*".repeat(stars), word], 5.0)
	if stars == 5 and first:
		room.keep("Staged %s at %s, %s, in the Understairs Playhouse. Wynn gave it five stars." % [PLAYERS[state.player], SCENES[state.scene], ENDINGS[state.ending].to_lower()])
	if key == BEST[5]:
		_bow()
	if state.staged.size() == 48:
		keepsake("playhouse_programme", "a programme signed W.", "Every one of the forty-eight plays, staged. Wynn signed your programme, in blue chalk.", [0.75, 0.82, 1.0])

## Wynn's glow drifts up on to the stage, takes a bow, and goes back to her seat
func _bow() -> void:
	if keepsake("playhouse_bow", "a blue chalk star", "The night Wynn came up on stage and took a bow. You have never heard a theatre so quiet.", [0.7, 0.8, 1.0]):
		room.keep("Wynn took a bow on the stage of the Understairs Playhouse.")
	var t := tw()
	t.tween_property(wynn, "position", Vector3(3.0, 1.4, 1.6), 3.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(wynn, "position:y", 1.1, 0.6)
	t.tween_property(wynn, "position:y", 1.4, 0.6)
	t.tween_property(wynn, "position", Vector3(4.5, 1.05, 7.25), 3.0).set_trans(Tween.TRANS_SINE).set_delay(1.0)
	later(3.0, _bowed)

func _bowed() -> void:
	note(12.0, -10.0)
	say("Wynn's glow drifts up on to the stage, and bows. Then, a little embarrassed, she goes back to C4.", 6.0)

func tick(dt: float) -> void:
	for k in flames.size():
		flames[k].scale.y = 1.6 + sin(t * 8.0 + k) * 0.3
	wynn_light.light_energy = 0.3 + sin(t * 0.7) * 0.08
	# the scene's idle life
	if state.scene == 0:
		for w in scene_bits[0].get_children():
			if w.has_meta("rock"):
				w.rotation.z = sin(t * 1.4 + w.get_meta("rock") * 1.2) * 0.06
	if showing < 0.0:
		return
	showing += dt
	var s := showing
	var b := 0 if s < 9.0 else (1 if s < 16.0 else (2 if s < 22.0 else 3))
	if b != beat:
		beat = b
		_beat(b)
	var a: Node3D = actors[state.player]
	if b == 1:
		var u := clampf((s - 9.0) / 2.5, 0.0, 1.0)
		a.position = Vector3(lerpf(6.2, 3.0, u), 0.62, 1.4)
		var v := s - 11.5
		if v > 0.0:
			match state.player:
				0: a.rotation.z = sin(v * 5.0) * 0.18
				1: a.position.y = 0.62 + absf(sin(v * 9.0)) * 0.03
				2: a.position = Vector3(3.0 + sin(v * 1.6) * 1.8, 2.0 + cos(v * 1.6) * 0.6, 1.3)
				3: _ghost(0.35 + absf(sin(v * 1.5)) * 0.6)
	elif b == 2:
		var v2 := s - 16.0
		match state.ending:
			0: a.position.y = (2.0 if state.player == 2 else 0.62) + absf(sin(v2 * 3.0)) * 0.15
			1:
				a.rotation.z = sin(v2 * 14.0) * 0.08
				for c in scene_bits[state.scene].get_children():
					c.rotation.x = sin(v2 * 11.0) * 0.04
			2:
				a.rotation.y = v2 * 2.6
				a.position.x = 3.0 + sin(v2 * 2.0) * 0.8
	if state.player == 2 and b >= 1:
		for c in a.get_children():
			if c.has_meta("wing"):
				c.rotation.x = sin(t * 12.0) * 0.5 * c.get_meta("wing")
	if state.scene == 3 and b >= 0 and b < 3:
		for c in scene_bits[3].get_children():
			if c.has_meta("moon"):
				c.position.y = 2.0 + minf(s / 9.0, 1.0) * 0.8

func _ghost(alpha: float) -> void:
	for c in actors[3].get_children():
		if c is MeshInstance3D:
			var m := (c as MeshInstance3D).material_override as StandardMaterial3D
			if m != null and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				m.albedo_color.a = alpha

func _beat(b: int) -> void:
	if b == 0:      # the scene wakes
		match state.scene:
			0:
				sfx("../sea_surf_distant", -8.0)
			1:
				fx.material_override = mat(Color(0.55, 0.42, 0.15), 0.8, 0.0, 0.6)
				fx.emitting = true
				sfx("foley/cloth_sheets_1", -10.0, 0.7)
			2:
				sfx("fire/fire_ignite_whoosh", -10.0)
			3:
				fx.material_override = mat(Color(0.8, 0.85, 1.0), 0.5, 0.0, 3.0)
				fx.emitting = true
				note(12.0, -14.0)
	elif b == 1:    # the player enters and does its one thing
		fx.emitting = false
		var a: Node3D = actors[state.player]
		a.visible = true
		a.rotation = Vector3.ZERO
		if state.player == 3:
			_ghost(0.0)
		if state.player == 1:
			later(3.0, func(): sfx("tea/kettle_boil_whistle", -8.0))
		elif state.player == 2:
			later(2.6, func(): sfx("../wind_storm", -18.0, 1.5))
		elif state.player == 0:
			later(2.6, func(): sfx("foley/rocking_chair_creak_2", -6.0))
	elif b == 2:    # the ending
		match state.ending:
			0:
				fx.material_override = mat(Color(1.0, 0.85, 0.45), 0.5, 0.0, 3.0)
				fx.emitting = true
				stage_light.light_color = Color(1.0, 0.82, 0.45)
				for k in 4:
					later(k * 0.4, func(): note([0.0, 4.0, 7.0, 12.0][k], -8.0))
			1:
				stage_light.light_color = Color(0.6, 0.7, 1.0)
				sfx("weather/thunder_near", -4.0)
				var flash := tw()
				flash.tween_property(stage_light, "light_energy", 6.0, 0.08)
				flash.tween_property(stage_light, "light_energy", 1.2, 0.5)
				if weather() == "storm":      # the real storm gets in
					fx.material_override = mat(Color(0.6, 0.7, 0.9), 0.3, 0.0, 1.0)
					fx.gravity = Vector3(0, -6.0, 0)
					fx.emitting = true
			2:
				for k in 6:
					later(k * 0.9, func(): note([0.0, 7.0, 7.0, 4.0, 9.0, 9.0][k], -9.0))
	elif b == 3:
		stage_light.light_color = Color(1.0, 0.85, 0.6)
		fx.gravity = Vector3(0, -0.4, 0)
		sfx("foley/cloth_blanket_1", -6.0, 0.7)
		_end()
