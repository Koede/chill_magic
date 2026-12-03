class_name BathWash
extends Node
const Cloth := preload("res://scripts/bath_cloth.gd")   # by path: a new class name is unknown until the project is imported again
## The wash ritual: four presses of E (warm + hair, back + rinse, towel, tea), ported from web/bathhouse/lb-scene.js STEPS on main.
## Timings and spots are the web's (LB.spots / LB.paths in lb-shell.js); lines come from data/bath_lines.json
## (scripts/godot/extract_bath_lines.js). The attendants' poses and walking are in bath_folk.gd; their arm reaches (hair, shoulders, back, rinse jug, towel,
## cup) in bath_reach.gd (from PR #175). Only this plain version reaches: the recorded wash (bath_take.gd) has its own.
## Hooks for the water piece: bath.pour(on), bath.steam(amount), bath.splash(x, z). Missing methods are skipped.

const PRESSES := [
	{"label": "let her pour the warm water over you", "keys": ["warm", "hair"], "dur": 15.0},
	{"label": "lean forward: shoulders and back", "keys": ["back", "rinse"], "dur": 16.0},
	{"label": "climb out for a warm towel", "keys": ["towel"], "dur": 8.0},
	{"label": "settle on the settee for tea", "keys": ["tea"], "dur": 9.5},
]
const PLAYER_IN := [Vector2(1.60, 3.30), Vector2(2.15, 3.25), Vector2(2.45, 3.20), Vector2(2.75, 3.10), Vector2(3.10, 2.85), Vector2(3.20, 2.10)]
const PLAYER_OUT := [Vector2(3.20, 2.05), Vector2(3.10, 2.85), Vector2(2.75, 3.10), Vector2(2.45, 3.20), Vector2(2.15, 3.25), Vector2(1.55, 3.30)]
const TUB := {"x": 3.20, "z": 1.70, "y": -0.46, "yaw": PI, "eye": 0.84}      # far enough from the wall that your back is not in it
# where the attendants' hands go (bath coordinates): your crown, shoulders and back as you sit in the tub, the rinse jug,
# the cup. From PR #175, moved with the tub seat (z 1.54 -> 1.70). No reach goes out over the water in front of you (rows 42, 69).
const HEAD := Vector3(3.20, 0.47, 1.72)
const SHOULDER_W := Vector3(3.00, 0.16, 1.70)
const BACK_E := Vector3(3.36, 0.14, 1.58)
const BACK_W := Vector3(3.04, 0.14, 1.58)
const JUG := Vector3(2.80, 0.62, 1.80)
const CUP := Vector3(4.15, 0.78, 6.20)
const CUP_TO_YOU := Vector3(3.55, 0.85, 6.15)
const SETTEE := {"x": 3.20, "z": 5.95, "y": 0.0, "yaw": PI, "eye": 1.24}
const POUR_AT := 3.4      # seconds into the hair wash that the jug is tipped over your hair, as in the recorded wash,
const POUR_FOR := 2.0     # and how long it pours
const RINSE_AT := 0.3     # seconds after her rinsing words that the rinse is poured over you,
const RINSE_FOR := 2.6    # for as long as the recorded wash's two jugs pour

var b: Node3D
var lines: Dictionary
var on := false
var busy := false
var step := -1
var washed := false
var gen := 0      # bumped on every stand-up so stale timers stop
var legs_wash := false      # your heels are up on the rail for it (design bible row 73)

func setup(bath: Node3D) -> void:
	b = bath
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_lines.json"))
	b.use.on_tub = enter
	b.use.prompt = _prompt
	# a plain towel prop (the baked model has none): it waits on the tub rim, is carried over for the towel step, then goes away
	towel = MeshInstance3D.new()
	towel.mesh = Cloth.folded(Vector3(0.5, 0.05, 0.22))
	towel.material_override = Cloth.terry(Cloth.CREAM, Cloth.SAGE)
	towel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	towel.visible = false
	b.add_child(towel)

var towel: MeshInstance3D
const TOWEL_RIM := Vector3(4.62, 0.04, 2.15)
const TOWEL_HELD := Vector3(1.05, 1.15, 3.40)

func _towel_reset() -> void:
	towel.position = TOWEL_RIM
	towel.visible = true

func _carry_towel(to: Vector3, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(towel, "position", to, secs)

func _prompt():
	if not on or busy:
		return null
	if step < PRESSES.size() - 1:
		return [PRESSES[step + 1].label, press]
	if b.pipe_ritual != null and not b.pipe_ritual.active and b.use.seat != null:
		return ["ask for your pipe", func():
			leave()
			b.use.seat = null
			b.pipe_ritual.start()]
	return ["stand up, clean and warm", leave]

func _process(_dt: float) -> void:
	# after tea you sit on the settee; a walk key stands you up, and that ends the wash
	if on and not busy and step >= PRESSES.size() - 1 and not b.use.locked and b.use.seat == null:
		leave()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_Q:
		leave()      # stand up early, mid-wash

func _wait(t: float) -> bool:
	var g := gen
	await get_tree().create_timer(t).timeout
	return g == gen

func say(who: String, key: String) -> void:
	var tab: Dictionary = lines["elenwe"] if who == "elenwe" else lines.get(b.second_name, {})
	var list: Array = tab.get(key, [])
	if list.is_empty() or not b.folk.has(who):
		return
	var t := draw(who, key, list)
	var nm: String = "Elenwë" if who == "elenwe" else b.second_name.capitalize()
	b.use._note("%s: %s" % [nm, t], 6.0)
	if b.actors != null:
		b.actors.talk(who)

# one of a list at random, none again until the list is used up, and not the same one twice running (FWI-177)
var said := {}
func draw(who: String, key: String, list: Array) -> String:
	var k := who + "/" + key
	var used: Array = said.get(k, [])
	if used.size() >= list.size():
		used = [used[-1]] if list.size() > 1 else []
	var left := range(list.size()).filter(func(i): return not used.has(i))
	var i: int = left[randi() % left.size()]
	said[k] = used + [i]
	return list[i]

func place(who: String, spot: String, _secs := 1.6) -> void:
	_reach(who, null, "near", 0.4)      # never walk off with an arm still out
	if b.actors != null:
		b.actors.go(who, spot)

# a hand to a point (null lets go); the nearer hand takes it
func _reach(who: String, to, hand := "near", secs := 0.7, wob := 0.0) -> void:
	if b.get("reach") != null:
		b.reach.reach(who, to, hand, secs, wob)

# At the towel and at the tea Elenwë stands and sits a step from you, and her face and shoulders would fill your picture.
# Your view is turned off her, to the side given for the step (left at the towel, so you look into the room; right at the
# tea, away from the pouf she sits on), as far as keeps her out of a 16:9 picture: her middle round far enough that her
# whole width, taken as that far (a seated one has her knees toward you), is out of it. You can still look her way with
# the mouse (design bible rows 42 and 69).  [side, half her width in metres]
const TURN_FROM_HER := {"step2": [1.0, 0.45], "step3": [-1.0, 0.9]}
func turn_off(yaw: float, from: Vector2, her: Vector2, how: Array) -> float:
	var d := her - from
	if d.length() < 0.2:
		return 0.0
	var off := angle_difference(yaw, atan2(-d.x, -d.y))
	var need := atan(tan(deg_to_rad(b.cam.fov / 2.0)) * 16.0 / 9.0) + atan2(float(how[1]), d.length()) + deg_to_rad(3.0)
	return how[0] * (need + how[0] * off) if absf(off) < need else 0.0

func _move_player(path: Array, secs: float, to: Dictionary, her := "") -> void:
	if her != "":      # she stands or sits at this spot of hers, for this step
		var at: Dictionary = b.actors.anim.spots.elenwe[her]
		to = to.duplicate()
		to.yaw = float(to.yaw) + turn_off(float(to.yaw), Vector2(to.x, to.z), Vector2(at.x, at.z), TURN_FROM_HER["step%d" % step])
	var tw := create_tween()
	var per := secs / maxf(1.0, path.size())
	if float(to.y) + float(to.eye) > b.floor_y + b.eye:      # climbing out: you are up as you leave the water, not
		var up := create_tween()                              # crouched along the deck until the far end, under them
		up.tween_property(b, "floor_y", float(to.y), secs * 0.5)
		up.parallel().tween_property(b, "eye", float(to.eye), secs * 0.5)
	for p in path:
		tw.tween_property(b, "pos", p, per)
	tw.tween_property(b, "pos", Vector2(to.x, to.z), 0.6)
	tw.parallel().tween_property(b, "floor_y", float(to.y), 0.6)
	tw.parallel().tween_property(b, "eye", float(to.eye), 0.6)
	# the short way round: the long way swept your eyes past whoever stands behind you (rows 42, 69)
	tw.parallel().tween_property(b, "yaw", b.yaw + angle_difference(b.yaw, float(to.yaw)), 0.6)
	tw.parallel().tween_property(b, "pitch", 0.0, 0.6)

func _fx(method: String, args := []) -> void:
	if b.has_method(method):
		b.callv(method, args)

# a jug over you (the hair wash, the rinse): the water you see, and its own sound by your head, since the lion is
# already running
func _hair_pour(on_: bool) -> void:
	_fx("hair_pour", [on_])
	b.sound.pour_over(on_)

# --- sitting down in the tub (the web's sit())
func enter() -> void:
	if on or busy:
		return
	on = true
	busy = true
	step = -1
	washed = false
	_towel_reset()
	b.use.locked = true
	_move_player(PLAYER_IN, 3.4, TUB)
	place("second", "rim", 2.0)       # at once: she is round the back of the bath before you are down in it (rows 42, 69)
	var g := gen
	if not await _wait(1.2): return
	_fx("splash", [3.2, 1.6])
	if not await _wait(1.0): return       # the lion starts on his own as you go down
	_fx("pour", [true])
	_fx("steam", [1.5])
	place("elenwe", "rim", 2.0)
	if not await _wait(0.6): return
	say("elenwe", "sit")
	if not await _wait(2.0): return
	say("second", "sit")
	if not await _wait(1.0): return
	busy = false
	b.use._note("You settle onto the warm ledge. Press E to begin.", 5.0)

func press() -> void:
	if not on or busy or step >= PRESSES.size() - 1:
		return
	step += 1
	busy = true
	var p: Dictionary = PRESSES[step]
	var g := gen
	match step:
		0:
			say("elenwe", "warm")
			if not await _wait(POUR_AT): return
			_hair_pour(true)
			if not await _wait(3.8 - POUR_AT): return
			say("second", "warm")
			if not await _wait(POUR_AT + POUR_FOR - 3.8): return
			_hair_pour(false)
			if not await _wait(3.8 + 3.5 - POUR_AT - POUR_FOR): return
			_fx("foam", [0.7])
			_reach("elenwe", HEAD, "near", 0.7, 0.03)
			say("elenwe", "hair")
			if not await _wait(5.5): return
			_reach("elenwe", null)
			_reach("second", SHOULDER_W, "near", 0.7, 0.03)
			say("second", "hair")
			if not await _wait(2.2): return
			_reach("second", null)
		1:
			place("elenwe", "rimBack", 0.8)
			place("second", "rimBack", 0.8)
			if not await _wait(0.9): return      # sat down at her new place before the hand goes out
			_reach("elenwe", BACK_E, "near", 0.8, 0.05)
			say("elenwe", "back")
			if not await _wait(3.1): return
			_reach("second", BACK_W, "near", 0.8, 0.05)
			say("second", "back")
			if not await _wait(3.5): return
			place("elenwe", "rim", 0.8)
			place("second", "rim", 0.8)      # beside you for the rinse: sent to your feet she walked and knelt on the air, over you
			legs_wash = true
			say("elenwe", "rinse")
			if not await _wait(RINSE_AT): return
			_hair_pour(true)
			if not await _wait(RINSE_FOR): return
			_hair_pour(false)
			if not await _wait(3.0 - RINSE_AT - RINSE_FOR): return
			_reach("second", JUG, "near", 0.8)
			say("second", "rinse")
			if not await _wait(1.5): return
			_reach("second", null)
			_fx("foam", [0.0])
		2:
			legs_wash = false
			say("elenwe", "towel")
			_carry_towel(TOWEL_HELD, 2.5)
			place("elenwe", "towel", 2.5)
			place("second", "towel", 2.5)
			if not await _wait(2.0): return      # at her spot with the towel: both hands hold it out to you
			_reach("elenwe", TOWEL_HELD, "both", 1.2)
			_move_player(PLAYER_OUT, 3.4, {"x": 1.55, "z": 3.30, "y": 0.0, "eye": 1.62, "yaw": PI / 2}, "towel")
			if not await _wait(3.5): return
			_reach("elenwe", null)
			say("second", "towel")
			if not await _wait(2.5): return
		3:
			towel.visible = false
			_fx("pour", [false])
			_move_player([Vector2(1.30, 4.95), Vector2(2.45, 5.95)], 3.4, SETTEE, "pouf")
			place("second", "pouf", 4.0)
			if not await _wait(0.8): return      # her way crosses yours: she lets you by first (FWI-105)
			place("elenwe", "pouf", 4.0)
			if not await _wait(4.2): return
			_fx("tea_pour")
			_reach("elenwe", CUP, "near", 0.8)
			say("elenwe", "tea")
			if not await _wait(2.0): return
			_reach("elenwe", CUP_TO_YOU, "near", 0.8)
			if not await _wait(1.5): return
			_reach("elenwe", null, "near", 0.8)
			say("second", "tea")
			if not await _wait(1.0): return
			b.use.locked = false
			b.use.seat = b.use.RSEATS[0]      # you sit on the settee: any walk key stands you up
			b.use.seat_ret = Vector2(SETTEE.x, SETTEE.z)
	busy = false

func leave() -> void:
	if not on or busy:
		return
	var tea_done := step >= PRESSES.size() - 1
	gen += 1
	if b.get("reach") != null:
		b.reach.let_go_all()
	on = false
	busy = false
	if tea_done:
		washed = true
		b.use.locked = false
		if b.use.seat != null:
			b.use.stand()
		b.use._note("Scrubbed, rinsed, towelled and full of tea. You have never been this clean.", 6.0)
		await get_tree().create_timer(2.0).timeout
		say("elenwe", "finish")
		await get_tree().create_timer(3.0).timeout
		say("second", "finish")
	else:
		_fx("pour", [false])
		_hair_pour(false)
		say("elenwe", "early")
		_move_player(PLAYER_OUT, 3.4, {"x": 1.55, "z": 3.30, "y": 0.0, "eye": 1.62, "yaw": PI / 2})
		await get_tree().create_timer(3.8).timeout
		b.use.locked = false
	for who in ["elenwe", "second"]:
		place(who, "idle", 2.5)
