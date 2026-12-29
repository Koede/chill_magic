extends "res://scripts/hidden_room.gd"
## The Adjourned Game (behind the oilskins in the Gull Turret): a sowing game worn into a stone ledge, six hollows a
## side and a bowl at each end. Who sits on the far stool depends on the castle's hour: by day the Headmaster (a puff
## of the pipe, plays safe), in the evening Elenwë (a clink of her cup, plays well, and once a game slides a marble she
## should not), late at night Wynn (the candle burns blue, she plays kindly). The game really adjourns: leave in the
## middle and come back at another hour, and someone else has taken the far stool and says so.
##
## The rules (on the slate): take every marble from one of your hollows and drop them one at a time into the hollows
## to your right, your bowl, then the far side (never their bowl). Last one in your bowl: go again. Last one in an
## empty hollow of yours: take it and everything opposite into your bowl. When a side runs empty, the rest go to
## whoever's side they are on, and the fuller bowl wins.

const START := 3
const MINE := 6        # my bowl
const THEIRS := 13     # theirs
const WHO := {"headmaster": "the Headmaster", "elenwe": "Elenwë", "wynn": "Wynn"}
const TINT := {"headmaster": Color(0.55, 0.36, 0.2), "elenwe": Color(0.6, 0.85, 0.7), "wynn": Color(0.75, 0.85, 1.0)}

var pits := []          # index -> Node3D holding that hollow's marbles
var busy := false
var cheat_left := 0.0   # seconds she has before you notice
var cheat_from := -1
var cheat_to := -1
var presence: Node3D
var wisp: OmniLight3D
var candle: OmniLight3D
var flame: MeshInstance3D
var tally_text: Label3D
var smoke: CPUParticles3D
var cup: Node3D

func _init() -> void:
	KEYS = {"set them up again": "reset", "raise an eyebrow": "eyebrow", "read the tally wall": "tally", "read the slate of rules": "rules"}
	for k in 6:
		KEYS["hollow %d:" % (k + 1)] = "pit%d" % k

var view: ShaderMaterial

## "a bay in the thickness of the oldest wall, ending in a slit window full of sea": rough stone, a low barrel vault,
## and the slit splayed deep into the wall with the real sea in it
func _dress() -> void:
	shell_light = 0.3
	var wall := skin("rustic_stone_wall", Color("8c8a7c"), 1.3, 0.95, 1.2)
	paint(["n_wall_"], wall)
	paint(["n_floor"], skin("monastery_stone_floor", Color("7c7a6c"), 1.6))
	put_away(["n_ceiling", "cornice_", "skirt_"])
	surf(root, wall, 24, 16, func(u: float, v: float) -> Vector3:
		return Vector3(u * 2.6, 1.95 + 0.62 * sin(u * PI) + 0.012 * sin(u * 37.0 + v * 53.0), v * 4.4))
	var cut := skin("dressed_stone", Color("c2b8a0"), 0.8)
	for k in 4:      # voussoir arches across the vault
		var z := 0.04 + k * 1.44
		var pts := []
		for i in 13:
			var u := i / 12.0
			pts.append(Vector3(0.03 + u * 2.54, 1.93 + 0.62 * sin(u * PI), z))
		for i in 12:
			var mid: Vector3 = (pts[i] + pts[i + 1]) / 2.0
			var d: Vector3 = pts[i + 1] - pts[i]
			box(root, Vector3(d.length() - 0.012, 0.11, 0.16), cut, mid, Vector3(0, 0, atan2(d.y, d.x)))
	view = sea_view(PI)
	for n in shell("win"):
		if not str(n.name).begins_with("winfr") and not str(n.name).begins_with("winsl"):
			n.material_override = view
		else:
			n.visible = false
	# the splay of the slit: two jambs angled in, a deep sill and a head
	for side in [-1.0, 1.0]:
		box(root, Vector3(0.09, 1.55, 0.5), cut, Vector3(1.3 + side * 0.4, 1.9, 0.2), Vector3(0, side * 0.55, 0))
	box(root, Vector3(1.05, 0.09, 0.5), cut, Vector3(1.3, 1.16, 0.22))
	box(root, Vector3(0.9, 0.13, 0.4), cut, Vector3(1.3, 2.62, 0.18))
	var lead := mat(Color(0.16, 0.16, 0.17), 0.6, 0.5)
	box(root, Vector3(0.015, 1.4, 0.02), lead, Vector3(1.3, 1.9, 0.1))
	for y in [1.55, 2.05]:
		box(root, Vector3(0.5, 0.015, 0.02), lead, Vector3(1.3, y, 0.1))

func build() -> void:
	_dress()
	if not state.get("board") is Array or state.board.size() != 14:
		_fresh()
	if not state.get("tally") is Dictionary:
		state.tally = {"headmaster": [0, 0], "elenwe": [0, 0], "wynn": [0, 0]}
	_ledge()
	# the hollows and bowls on the ledge (top at 0.78)
	for i in 14:
		var p := Node3D.new()
		p.position = _pos(i) - Vector3(0, 0.066 if i == MINE or i == THEIRS else 0.052, 0)      # down in the hollow
		root.add_child(p)
		pits.append(p)
	# two stools, a candle, the far stool's company
	cyl(root, 0.17, 0.15, 0.45, mat(Color(0.3, 0.38, 0.24), 0.9), Vector3(1.3, 0.22, 2.45))
	cyl(root, 0.17, 0.15, 0.45, mat(Color(0.3, 0.38, 0.24), 0.9), Vector3(1.3, 0.22, 0.85))
	cyl(root, 0.02, 0.025, 0.12, mat(Color(0.95, 0.92, 0.82), 0.5), Vector3(2.35, 0.84, 1.45))
	flame = ball(root, 0.018, mat(Color(1.0, 0.75, 0.35), 0.5, 0.0, 4.0), Vector3(2.35, 0.92, 1.45), Vector3(1, 1.8, 1))
	candle = lamp(root, Vector3(2.35, 1.0, 1.45), Color(1.0, 0.75, 0.45), 0.8, 3.0)
	presence = Node3D.new()
	presence.position = Vector3(1.3, 1.05, 0.85)
	root.add_child(presence)
	wisp = lamp(presence, Vector3(0, 0.2, 0), Color(1, 1, 1), 0.0, 1.6)
	smoke = motes(root, Vector3(1.0, 1.15, 0.85), Color(0.8, 0.78, 0.74), 10, Vector3(0.08, 0.05, 0.08), 0.15, 0.01, 2.5)
	smoke.emitting = false
	cup = Node3D.new()
	cup.position = Vector3(0.45, 0.78, 1.42)
	root.add_child(cup)
	cyl(cup, 0.04, 0.03, 0.06, mat(Color(0.9, 0.9, 0.88), 0.3), Vector3(0, 0.03, 0))
	cyl(cup, 0.06, 0.06, 0.01, mat(Color(0.9, 0.9, 0.88), 0.3), Vector3(0, 0.005, 0))
	# the tally wall (west) and the slate (east)
	tally_text = text(root, "", 0.0028, Color(0.92, 0.9, 0.84), Vector3(0.02, 1.55, 2.5), Vector3(0, PI / 2, 0))
	tally_text.width = 380
	box(root, Vector3(0.02, 0.45, 0.6), mat(Color(0.18, 0.2, 0.2), 0.8), Vector3(2.59, 1.4, 2.9))
	text(root, "THE RULES\n(as argued)", 0.0024, Color(0.85, 0.85, 0.8), Vector3(2.57, 1.5, 2.9), Vector3(0, -PI / 2, 0))
	lamp(root, Vector3(1.3, 1.7, 0.4), Color(0.7, 0.8, 0.95), 0.6, 3.0)    # sea-light from the slit
	_seat()
	_show()
	found("Found the Adjourned Game in the wall of the Gull Turret. It was your move.")

## the ledge: one long slab from wall to wall, its front edge rounded by three centuries of forearms, twelve hollows and
## two bowls worn into it (they are dished, and the marbles lie in them), on three rough piers with room for your knees
func _ledge() -> void:
	put_away(["prop_"])
	var slab := skin("dressed_stone", Color("b4ab96"), 0.9, 0.7, 0.8)
	var dips := []
	for i in 14:
		var q := _pos(i)
		var big := i == MINE or i == THEIRS
		dips.append([Vector2(q.x, q.z), 0.13 if big else 0.105, 0.062 if big else 0.048])
	var z0 := 1.27
	var z1 := 2.03
	surf(root, slab, 208, 66, func(u: float, v: float) -> Vector3:
		var x := u * 2.6
		var z := lerpf(z1, z0, v)
		var y := 0.785 + 0.004 * sin(x * 5.0 + 1.0) * sin(z * 7.0)
		for d in dips:
			var k: float = Vector2(x, z).distance_to(d[0]) / d[1]
			if k < 1.25:
				y -= d[2] * (1.0 - smoothstep(0.35, 1.0, k)) - 0.003 * smoothstep(0.9, 1.05, k) * (1.0 - smoothstep(1.05, 1.25, k))      # a soft worn rim
		var edge := minf(z1 - z, z - z0)
		if edge < 0.06:
			y -= 0.06 - sqrt(maxf(0.0, 0.0036 - pow(0.06 - edge, 2.0)))
		return Vector3(x, y, z))
	var rough := skin("rustic_stone_wall", Color("8c8a7c"), 0.9, 0.95, 1.2)
	box(root, Vector3(2.6, 0.13, z1 - z0 - 0.012), slab, Vector3(1.3, 0.652, (z0 + z1) / 2.0))
	for x in [0.2, 1.3, 2.4]:
		for k in 3:
			var w: float = [0.46, 0.38, 0.42][k]
			box(root, Vector3(w, 0.19, [0.6, 0.5, 0.56][k]), rough, Vector3(x + 0.015 * (k - 1), 0.1 + k * 0.198, 1.65), Vector3(0, 0.03 * (k - 1) * (1.0 if x < 1.4 else -1.0), 0))

func _fresh() -> void:
	state.board = [START, START, START, START, START, START, 0, START, START, START, START, START, START, 0]
	state.turn = "you"
	state.cheated = false

func _pos(i: int) -> Vector3:
	if i < 6:
		return Vector3(0.47 + i * 0.33, 0.79, 1.8)
	if i == MINE:
		return Vector3(2.33, 0.79, 1.65)
	if i < 13:
		return Vector3(0.47 + (12 - i) * 0.33, 0.79, 1.5)
	return Vector3(0.27, 0.79, 1.65)

## who sits opposite now, by the castle's hour
func _opponent() -> String:
	var h := hour()
	if h >= 7.0 and h < 18.0:
		return "headmaster"
	if h >= 18.0 and h < 23.0:
		return "elenwe"
	return "wynn"

func _seat() -> void:
	var who := _opponent()
	var was: String = state.get("who", "")
	state.who = who
	wisp.light_color = TINT[who]
	wisp.light_energy = 0.7
	cup.visible = who == "elenwe"
	smoke.emitting = who == "headmaster"
	if who == "wynn":
		candle.light_color = Color(0.55, 0.7, 1.0)
		flame.material_override = mat(Color(0.55, 0.7, 1.0), 0.5, 0.0, 4.0)
	var mid: bool = state.board[MINE] + state.board[THEIRS] > 0
	if was != "" and was != who and mid:
		var over := {"headmaster": "The Headmaster has taken the far stool, pipe first. 'Hm. Someone has left this in a very forward position. Well, well.'",
			"elenwe": "Elenwë has taken the far stool and is studying the board over her cup. 'The Headmaster left this in a shocking state. I shall do my best with it.'",
			"wynn": "The candle burns blue. Wynn is on the far stool, very still, considering. 'Elenwë was winning, I think. I shall try not to.'"}
		later(1.2, func(): say(over[who], 6.0))
	elif mid:
		later(1.2, func(): say("The game is where you left it. %s is on the far stool. It is your move." % WHO[who], 4.0))
	else:
		var hello := {"headmaster": "A puff of pipe smoke over the far stool. The Headmaster, unseen and quite comfortable. 'Your move, I believe.'",
			"elenwe": "A clink of a cup on the ledge. Elenwë, or the warm shape of her, smiling. 'Shall we?'",
			"wynn": "The candle burns blue, and the far stool is very slightly colder. Wynn. She nods you to go first."}
		later(1.2, func(): say(hello[who], 5.0))
	save()

func _show() -> void:
	for i in 14:
		var p: Node3D = pits[i]
		for c in p.get_children():
			c.queue_free()
		var n: int = state.board[i]
		var big := i == MINE or i == THEIRS
		for k in mini(n, 24):
			var a := k * 2.4
			var r := (0.02 + 0.012 * sqrt(k)) * (1.4 if big else 1.0)
			var tint := Color.from_hsv(fposmod(0.45 + k * 0.13 + i * 0.07, 1.0), 0.35, 0.85)
			ball(p, 0.022, mat(tint, 0.15, 0.0, 0.0, 0.85), Vector3(cos(a) * r, 0.02 + (k / 7) * 0.02, sin(a) * r))
	var t: Dictionary = state.tally
	tally_text.text = "Ansel 412, Ingrid 413 (disputed)\n\nYou v. the Headmaster  %d : %d\nYou v. Elenwë  %d : %d\nYou v. Wynn  %d : %d" % [
		t.headmaster[0], t.headmaster[1], t.elenwe[0], t.elenwe[1], t.wynn[0], t.wynn[1]]

func press(key: String, _i: int) -> void:
	if key.begins_with("pit"):
		if busy:
			return
		if state.turn != "you":
			say("Wait your turn. %s is thinking." % WHO[state.who], 2.0)
			return
		var k := int(key.trim_prefix("pit"))
		if state.board[k] == 0:
			say("That hollow is empty. Even you cannot sow nothing.", 2.0)
			return
		_play(k)
	elif key == "reset":
		if busy:
			return
		_fresh()
		_show()
		sfx("tea/spoon_stir", -6.0, 1.6)
		say("You scoop the marbles out of the bowls and set three in every hollow. %s settles in again." % WHO[state.who], 3.0)
		save()
	elif key == "eyebrow":
		if cheat_left > 0.0:
			cheat_left = 0.0
			state.board[cheat_to] -= 1
			state.board[cheat_from] += 1
			_show()
			save()
			sfx("tea/cup_clink_2", -8.0)
			say("You raise an eyebrow. Elenwë, with enormous dignity, puts the marble back. 'I was testing you.' She was not.", 5.0)
		else:
			say("Nothing to raise an eyebrow at. Yet.", 2.0)
	elif key == "tally":
		read(["[font_size=24]The Tally Wall[/font_size]\n\n[i]Chalk strokes, centuries of them, in a great many hands[/i]",
			"Older hands, going back and back: 'Ansel 412, Ingrid 413 (disputed).' Then 'R. Wynn: undefeated, but nobody will play her after dark.' Then a long column of strokes headed 'HESKETH: rematch WHEN?'\n\nAnd under them, newest: your own column, against the Headmaster, Elenwë and Wynn.",
			"Scratched small at the bottom: 'Three marbles borrowed from the Headmaster's jar. To be returned when the game is finished. — A.F.' The game has never been finished."])
	elif key == "rules":
		read(["[font_size=24]The Rules (as argued)[/font_size]",
			"Take every marble from one of your hollows (the near row) and drop them one at a time into the hollows to your right, then into your bowl (the right end), then along the far row. Never into their bowl.\n\nIf the last one lands in your bowl: go again.\n\nIf the last one lands in an empty hollow on your side: take it, and everything in the hollow opposite, into your bowl.",
			"When one side has no marbles left, everything else goes to whoever's side it is on, and the fuller bowl wins.\n\n[i]Underneath, in a different chalk: 'It is NOT cheating to count them first. — I.' And under that: 'It is if you do it with your eyebrows. — A.'[/i]"])
	labels()

func labels() -> void:
	var mine: Array = state.board
	for k in 6:
		label("pit%d" % k, "hollow %d: sow its %d marble%s" % [k + 1, mine[k], "" if mine[k] == 1 else "s"] if state.turn == "you" and not busy else "hollow %d (%d)" % [k + 1, mine[k]])
	label("eyebrow", "raise an eyebrow" if cheat_left > 0.0 else "the far side of the board")
	label("reset", "set them up again (you %d, %s %d)" % [mine[MINE], WHO[state.who], mine[THEIRS]])

## sow from pit `k`, one marble at a time, with a clink each
func _play(k: int) -> void:
	busy = true
	labels()
	var me := k < 6
	var n: int = state.board[k]
	state.board[k] = 0
	_show()
	var i := k
	var skip := THEIRS if me else MINE
	while n > 0:
		i = (i + 1) % 14
		if i == skip:
			continue
		state.board[i] += 1
		n -= 1
		_show()
		sfx("tea/cup_clink_1", -16.0, 1.6 + randf() * 0.5)
		await get_tree().create_timer(0.2).timeout
	var again := (me and i == MINE) or (not me and i == THEIRS)
	var own := (me and i < 6) or (not me and i > 6 and i < 13)
	if own and state.board[i] == 1 and state.board[12 - i] > 0:
		var gain: int = state.board[12 - i] + 1
		var kind: bool = not me and state.who == "wynn" and _side(true) - state.board[12 - i] <= 0
		if not kind:
			state.board[MINE if me else THEIRS] += gain
			state.board[i] = 0
			state.board[12 - i] = 0
			await get_tree().create_timer(0.3).timeout
			_show()
			sfx("tea/cup_clink_2", -8.0)
			if me:
				say("A capture: %d marbles into your bowl." % gain, 2.0)
	if _side(true) == 0 or _side(false) == 0:
		await _finish()
		busy = false
		labels()
		return
	state.turn = ("you" if again else "them") if me else ("them" if again else "you")
	save()
	busy = false
	labels()
	if me and again:
		say("Into your bowl: go again.", 1.6)
	if state.turn == "them":
		await get_tree().create_timer(1.2).timeout
		_their_move()

func _side(mine_: bool) -> int:
	var s := 0
	for k in 6:
		s += state.board[k if mine_ else 7 + k]
	return s

func _their_move() -> void:
	if state.turn != "them" or not is_inside_tree():
		return
	var who: String = state.who
	if who == "headmaster":
		sfx("pipe/pipe_puff", -6.0)
	elif who == "elenwe":
		sfx("tea/cup_clink_1", -6.0)
	else:
		sfx("../wind_storm", -24.0, 1.4)
	var moves := []
	for k in range(7, 13):
		if state.board[k] > 0:
			moves.append(k)
	var pick: int = moves[0]
	if who == "wynn":
		pick = moves[randi() % moves.size()]
	else:
		var best := -999.0
		for m in moves:
			var v := _value(state.board, m, 2 if who == "elenwe" else 1)
			if who == "headmaster":
				v -= state.board[m] * 0.05      # safe: small sowings
			if v > best:
				best = v
				pick = m
	await _play(pick)
	if who == "elenwe" and not state.cheated and state.turn == "you" and _side(true) > 2 and randf() < 0.5:
		var from := -1
		for k in 6:
			if state.board[k] > 1:
				from = k
		var to := 7 + randi() % 6
		if from >= 0:
			state.cheated = true
			state.board[from] -= 1
			state.board[to] += 1
			cheat_from = from
			cheat_to = to
			cheat_left = 3.5
			_show()
			save()
			say("Did a marble just... move? Elenwë is looking very interested in the window.", 3.0)
			labels()

## how good sowing from m is for them (their bowl minus yours after it), looking `depth` moves on
func _value(b: Array, m: int, depth: int) -> float:
	var c := b.duplicate()
	var n: int = c[m]
	c[m] = 0
	var i := m
	while n > 0:
		i = (i + 1) % 14
		if i == MINE:
			continue
		c[i] += 1
		n -= 1
	var v := 0.0
	if i == THEIRS:
		v += 1.5
	if i > 6 and i < 13 and c[i] == 1 and c[12 - i] > 0:
		c[THEIRS] += c[12 - i] + 1
		c[i] = 0
		c[12 - i] = 0
	v += c[THEIRS] - c[MINE]
	if depth > 1:
		var worst := 0.0      # your best answer
		for k in 6:
			if c[k] > 0:
				var d := c.duplicate()
				var nn: int = d[k]
				d[k] = 0
				var j := k
				while nn > 0:
					j = (j + 1) % 14
					if j == THEIRS:
						continue
					d[j] += 1
					nn -= 1
				if j < 6 and d[j] == 1 and d[12 - j] > 0:
					d[MINE] += d[12 - j] + 1
				worst = maxf(worst, d[MINE] - c[MINE])
		v -= worst
	return v

func _finish() -> void:
	for k in 6:
		state.board[MINE] += state.board[k]
		state.board[k] = 0
		state.board[THEIRS] += state.board[7 + k]
		state.board[7 + k] = 0
	_show()
	await get_tree().create_timer(0.8).timeout
	var who: String = state.who
	var me: int = state.board[MINE]
	var them: int = state.board[THEIRS]
	if me > them:
		state.tally[who][0] += 1
		note(7.0, -8.0)
		var lines := {"headmaster": "The Headmaster knocks his pipe out, a little ruefully. 'Well played. Hm. Very well played.' A chalk stroke goes up under your name.",
			"elenwe": "Elenwë laughs, properly, and tips her cup to you. 'Again. Tomorrow. I want my revenge with my tea hot.'",
			"wynn": "The blue candle flares gold for a moment. Wynn is very pleased for you, in her quiet way."}
		say("%d to %d. %s" % [me, them, lines[who]], 6.0)
		var marble := {"headmaster": ["a pipe-brown marble", [0.5, 0.33, 0.2]], "elenwe": ["a sea-pink marble", [0.9, 0.6, 0.65]], "wynn": ["a frost-white marble", [0.85, 0.9, 1.0]]}
		if keepsake("adjourned_" + who, marble[who][0], "From the Adjourned Game: your first win against %s." % WHO[who], marble[who][1]):
			room.keep("Beat %s at the Adjourned Game, and took %s for the curio shelf." % [WHO[who], marble[who][0]])
	elif them > me:
		state.tally[who][1] += 1
		say("%d to %d to %s. A chalk stroke goes up under theirs. 'Set them up again?'" % [me, them, WHO[who]], 5.0)
	else:
		say("%d all. Nobody chalks anything. Honour is satisfied, more or less." % me, 4.0)
	_fresh()
	state.board = [0, 0, 0, 0, 0, 0, me, 0, 0, 0, 0, 0, 0, them]      # the bowls stay full until you set them up again
	state.turn = "you"
	save()
	_show()

func tick(dt: float) -> void:
	sea_tick(view)
	presence.position.y = 1.05 + sin(t * 1.3) * 0.03
	flame.scale.y = 1.6 + sin(t * 9.0) * 0.25
	if cheat_left > 0.0:
		cheat_left -= dt
		if cheat_left <= 0.0:
			labels()
