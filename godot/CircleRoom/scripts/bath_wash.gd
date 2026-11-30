class_name BathWash
extends Node
## The wash ritual: four presses of E (warm + hair, back + rinse, towel, tea), ported from web/bathhouse/lb-scene.js STEPS on main.
## Timings and spots are the web's (LB.spots / LB.paths in lb-shell.js); lines come from data/bath_lines.json
## (scripts/godot/extract_bath_lines.js). Sitting (tub rim, poufs by the settee) and arm reaches come from scripts/bath_pose.gd; the attendants walk to their spots, sit or stand, reach, face you, and speak.
## Hooks for the water piece: bath.pour(on), bath.steam(amount), bath.splash(x, z). Missing methods are skipped.

const PRESSES := [
	{"label": "let her pour the warm water over you", "keys": ["warm", "hair"], "dur": 15.0},
	{"label": "lean forward: shoulders and back", "keys": ["back", "rinse"], "dur": 16.0},
	{"label": "climb out for a warm towel", "keys": ["towel"], "dur": 8.0},
	{"label": "settle on the settee for tea", "keys": ["tea"], "dur": 9.5},
]
const SPOTS := {
	"elenwe": {"idle": [4.90, 0, 1.40, 1.42], "rim": [3.92, 0.04, 1.62, PI - 0.25], "rimArms": [3.92, 0.04, 1.62, PI], "rimBack": [3.92, 0.04, 1.46, PI - 0.35], "towel": [1.05, 0, 3.40, -PI / 2], "pouf": [3.95, 0.42, 6.50, PI / 2 + 0.35]},
	"second": {"idle": [1.15, 0, 3.95, PI / 2], "rim": [2.48, 0.04, 1.62, -(PI - 0.25)], "rimArms": [2.48, 0.04, 1.62, PI], "rimBack": [2.56, 0.04, 1.46, -(PI - 0.35)], "feet": [3.05, -0.12, 2.70, 0.0], "towel": [1.45, 0, 2.80, -2.94], "pouf": [2.45, 0.42, 6.50, -(PI / 2 + 0.35)]},
}
const PLAYER_IN := [Vector2(1.60, 3.30), Vector2(2.15, 3.25), Vector2(2.45, 3.20), Vector2(2.75, 3.10), Vector2(3.10, 2.85), Vector2(3.20, 2.10)]
const PLAYER_OUT := [Vector2(3.20, 2.05), Vector2(3.10, 2.85), Vector2(2.75, 3.10), Vector2(2.45, 3.20), Vector2(2.15, 3.25), Vector2(1.55, 3.30)]
# where the attendants' hands go (bath coordinates): your crown, shoulders and back as you sit in the tub, the towel's hand-over, the cup
const HEAD := Vector3(3.20, 0.47, 1.56)
const SHOULDER_E := Vector3(3.40, 0.16, 1.54)
const SHOULDER_W := Vector3(3.00, 0.16, 1.54)
const BACK_E := Vector3(3.36, 0.14, 1.42)
const BACK_W := Vector3(3.04, 0.14, 1.42)
const FRONT := Vector3(3.20, 0.30, 1.70)
const JUG := Vector3(3.10, 0.62, 1.72)
const TOWEL_HAND := Vector3(1.30, 1.10, 3.40)
const CUP := Vector3(4.15, 0.78, 6.20)
const CUP_TO_YOU := Vector3(3.55, 0.85, 6.15)
const TUB := {"x": 3.20, "z": 1.54, "y": -0.46, "yaw": PI, "eye": 0.84}
const SETTEE := {"x": 3.20, "z": 5.95, "y": 0.0, "yaw": PI, "eye": 1.24}

var b: Node3D
var lines: Dictionary
var on := false
var busy := false
var step := -1
var washed := false
var gen := 0      # bumped on every stand-up so stale timers stop

func setup(bath: Node3D) -> void:
	b = bath
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_lines.json"))
	b.use.on_tub = enter
	b.use.prompt = _prompt
	# a plain towel prop (the baked model has none): it waits on the tub rim, is carried over for the towel step, then goes away
	towel = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.05, 0.22)
	towel.mesh = box
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.945, 0.91, 0.84)
	cloth.roughness = 1.0
	towel.material_override = cloth
	towel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	towel.visible = false
	b.add_child(towel)

var towel: MeshInstance3D
const TOWEL_RIM := Vector3(3.92, 0.95, 1.62)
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
	if b.pipe != null and not b.pipe.on and b.use.seat != null:
		return ["ask for your pipe", b.pipe.start]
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
	var t: String = list[randi() % list.size()]
	t = t.replace("[soft laugh]", "").replace("[sigh]", "").replace("[laugh]", "").strip_edges()
	var nm: String = "Elenwë" if who == "elenwe" else b.second_name.capitalize()
	b.use._note("%s: %s" % [nm, t], 6.0)

func place(who: String, spot: String, secs := 1.6) -> void:
	if not b.folk.has(who):
		return
	var s: Array = SPOTS["elenwe" if who == "elenwe" else "second"][spot]
	var f: Node3D = b.folk[who]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(f, "position", Vector3(s[0], s[1], s[2]), secs)
	tw.tween_property(f, "rotation:y", float(s[3]) + b.FACE_FLIP, secs)
	if b.pose != null:
		b.pose.for_spot(who, spot, secs)   # sit on the rim or a pouf once she is there, stand and drop her hands otherwise

# a hand to a point (null lets go); the nearer hand takes it
func _reach(who: String, to, hand := "near", secs := 0.7, wob := 0.0) -> void:
	if b.pose != null:
		b.pose.reach(who, to, hand, secs, wob)

func _move_player(path: Array, secs: float, to: Dictionary) -> void:
	var tw := create_tween()
	var per := secs / maxf(1.0, path.size())
	for p in path:
		tw.tween_property(b, "pos", p, per)
	tw.tween_property(b, "pos", Vector2(to.x, to.z), 0.6)
	tw.parallel().tween_property(b, "floor_y", float(to.y), 0.6)
	tw.parallel().tween_property(b, "eye", float(to.eye), 0.6)
	tw.parallel().tween_property(b, "yaw", fposmod(float(to.yaw) + PI, TAU) - PI, 0.6)
	tw.parallel().tween_property(b, "pitch", 0.0, 0.6)

func _fx(method: String, args := []) -> void:
	if b.has_method(method):
		b.callv(method, args)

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
	var g := gen
	if not await _wait(1.2): return
	_fx("splash", [3.2, 1.6])
	if not await _wait(1.0): return       # the lion starts on his own as you go down
	_fx("pour", [true])
	_fx("steam", [1.5])
	place("elenwe", "rim", 2.0)
	if not await _wait(0.6): return
	say("elenwe", "sit")
	place("second", "rim", 2.0)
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
			if not await _wait(3.8): return
			say("second", "warm")
			if not await _wait(3.5): return
			_fx("foam", [0.7])
			_reach("elenwe", HEAD)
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
			_reach("elenwe", BACK_E, "near", 0.8, 0.05)
			say("elenwe", "back")
			if not await _wait(4.0): return
			_reach("second", BACK_W, "near", 0.8, 0.05)
			say("second", "back")
			if not await _wait(3.5): return
			_reach("elenwe", null)
			_reach("second", null)
			place("elenwe", "rim", 0.8)
			place("second", "feet", 0.8)
			say("elenwe", "rinse")
			_reach("elenwe", FRONT, "near", 0.7, 0.04)
			if not await _wait(3.0): return
			_reach("elenwe", null)
			_reach("second", JUG, "near", 0.8)
			say("second", "rinse")
			if not await _wait(1.5): return
			_reach("second", null)
			_fx("foam", [0.0])
		2:
			say("elenwe", "towel")
			_carry_towel(TOWEL_HELD, 2.5)
			place("elenwe", "towel", 2.5)
			place("second", "towel", 2.5)
			_reach("elenwe", TOWEL_HAND, "both", 2.4)      # after place(): standing drops her hands
			if not await _wait(2.0): return
			_move_player(PLAYER_OUT, 3.4, {"x": 1.55, "z": 3.30, "y": 0.0, "eye": 1.62, "yaw": PI / 2})
			if not await _wait(3.5): return
			_reach("elenwe", null)
			say("second", "towel")
			if not await _wait(2.5): return
		3:
			towel.visible = false
			_fx("pour", [false])
			_move_player([Vector2(1.30, 4.95), Vector2(2.45, 5.95)], 3.4, SETTEE)
			place("elenwe", "pouf", 4.0)
			place("second", "pouf", 4.0)
			if not await _wait(5.0): return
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
		say("elenwe", "early")
		_move_player(PLAYER_OUT, 3.4, {"x": 1.55, "z": 3.30, "y": 0.0, "eye": 1.62, "yaw": PI / 2})
		await get_tree().create_timer(3.8).timeout
		b.use.locked = false
	for who in ["elenwe", "second"]:
		place(who, "idle", 2.5)
