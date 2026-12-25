extends "res://scripts/hidden_room.gd"
## The Cove Lamp (up the rock stair behind the Cove Hut's crab pots): a lighthouse lens you stand inside. Strike the
## lamp, and a beam stands out over the water on one of five bearings. At dusk, at night or in fog a boat's lantern
## waits out in the murk: swing the lens until the beam rests on it, the foghorn answers, the boat comes a step closer
## and drifts to another bearing. Four catches bring it home, and its lantern stays lit in the cove for good. Nine
## boats in all, named by the kitchen. You cannot lose a boat; it just waits for you.

const BEARINGS := ["the Reef", "North", "the Channel", "South", "the Rocks"]
const ANGLES := [-1.0, -0.5, 0.0, 0.5, 1.0]      # radians either side of straight out to sea (north, -z)
const BOATS := ["The Marigold", "Second Helping", "Hesketh's Regret", "Pip's Idea", "The Good Spoon", "Slow But Sure", "Tobiah's Other Boat", "The Warm Sock", "Late For Supper"]
const C := Vector3(1.8, 0.0, 1.8)

var lens: Node3D
var beam: MeshInstance3D
var flame: MeshInstance3D
var glow: OmniLight3D
var boat: MeshInstance3D
var moored: Node3D
var sea: AudioStreamPlayer

func _init() -> void:
	KEYS = {"strike the lamp": "lamp", "swing the lens left": "left", "swing the lens right": "right", "read the harbour book": "book",
		"put the kettle": "kettle", "pull the buoy bell": "bell"}

func build() -> void:
	if not state.get("home") is Array:
		state.home = []
	state.lit = false
	state.at = int(state.get("at", 2))
	var glass := mat(Color(0.75, 0.88, 0.95), 0.05, 0.1, 0.25, 0.22)
	var brass := mat(Color(0.8, 0.62, 0.26), 0.3, 0.8)
	lens = Node3D.new()
	lens.position = C
	root.add_child(lens)
	for k in 7:      # the stacked rings of star-glass, spaced so your eye (1.6 m) looks out between two, not along one
		ring(lens, 1.62, 0.05, glass, Vector3(0, 0.66 + k * 0.38, 0))
	for k in 8:
		var a := k * TAU / 8.0
		rod(lens, Vector3(sin(a) * 1.6, 0.3, cos(a) * 1.6), Vector3(sin(a) * 1.6, 3.0, cos(a) * 1.6), 0.02, brass)
	# the lamp on its pedestal
	cyl(root, 0.22, 0.3, 0.9, brass, C + Vector3(0, 0.45, 0))
	cyl(root, 0.14, 0.14, 0.4, mat(Color(0.9, 0.95, 1.0), 0.05, 0.0, 0.0, 0.3), C + Vector3(0, 1.1, 0))
	flame = ball(root, 0.06, mat(Color(1.0, 0.9, 0.6), 0.5, 0.0, 6.0), C + Vector3(0, 1.1, 0), Vector3(1, 1.6, 1))
	flame.visible = false
	glow = lamp(root, C + Vector3(0, 1.3, 0), Color(1.0, 0.92, 0.7), 0.0, 6.0)
	beam = box(lens, Vector3(0.18, 0.18, 1.5), mat(Color(1.0, 0.95, 0.75), 0.5, 0.0, 2.0, 0.35), Vector3(0, 1.1, -0.85))
	beam.visible = false
	# the bearing ring in the floor
	ring(root, 1.2, 0.03, brass, C + Vector3(0, 0.01, 0))
	for k in 5:
		text(root, BEARINGS[k].to_upper(), 0.0022, Color(0.9, 0.8, 0.5), C + Vector3(sin(ANGLES[k]) * 1.0, 0.02, -cos(ANGLES[k]) * 1.0), Vector3(-PI / 2, -ANGLES[k], 0))
	# the boat out there: a speck of lantern seen through the glass, bigger as she comes in
	boat = ball(root, 0.03, mat(Color(1.0, 0.6, 0.25), 0.5, 0.0, 5.0), Vector3.ZERO)
	boat.visible = false
	moored = Node3D.new()
	root.add_child(moored)
	# the spirit stove and kettle, the bell-pull
	cyl(root, 0.09, 0.1, 0.12, mat(Color(0.6, 0.45, 0.25), 0.3, 0.8), Vector3(0.3, 0.88, 1.0))
	rod(root, Vector3(3.4, 1.2, 2.6), Vector3(3.4, 3.2, 2.6), 0.01, mat(Color(0.7, 0.6, 0.4), 0.9))
	lamp(root, Vector3(1.8, 2.8, 1.0), Color(0.6, 0.7, 0.85), 0.5, 4.0)
	sea = bed("../sea_surf_distant", -14.0)
	_moor()
	_aim(false)
	found("Found the Cove Lamp above the Cove Hut: a lighthouse lens, and boats out in the murk waiting for a light.")
	later(1.5, func(): say(_outlook(), 5.0))

func _moor() -> void:
	for c in moored.get_children():
		c.queue_free()
	for k in state.home.size():      # each boat home: a small warm lantern low in the glass, towards the channel
		var a: float = -0.35 + k * 0.09
		ball(moored, 0.022, mat(Color.from_hsv(0.06 + k * 0.03, 0.6, 1.0), 0.5, 0.0, 4.0), C + Vector3(sin(a) * 1.5, 0.55, -cos(a) * 1.5))

func _dark() -> bool:
	var h := hour()
	return h >= 17.5 or h < 6.5 or weather() == "fog"

func _outlook() -> String:
	if state.home.size() >= BOATS.size() and not state.has("out"):
		return "Nine lanterns in the cove below, all home. On a foggy night one of them may slip out again, and want fetching."
	if not _dark():
		return "Broad day through the glass, the cove in bands of grey and green. Boats want a light at dusk, at night, or in fog."
	return "Out in the murk, on the %s bearing, a boat's lantern is standing off. Waiting for a light." % BEARINGS[_boat().at]

## the boat that is out now (made when one is needed)
func _boat() -> Dictionary:
	if not state.get("out") is Dictionary:
		var names := BOATS.filter(func(n): return not n in state.home)
		var nm: String = names[0] if not names.is_empty() else BOATS[randi() % BOATS.size()]
		state.out = {"name": nm, "at": [0, 1, 3, 4][randi() % 4], "steps": 0}
	return state.out

func _aim(sound := true) -> void:
	var goal: float = -ANGLES[int(state.at)]
	if sound:
		tw().tween_property(lens, "rotation:y", goal, 0.7).set_trans(Tween.TRANS_SINE)
		sfx("castle/clock_tick", -6.0, 0.7)
	else:
		lens.rotation.y = goal
	beam.visible = state.lit
	flame.visible = state.lit
	glow.light_energy = 1.6 if state.lit else 0.0

func _catch() -> void:
	if not state.lit or not _dark():
		return
	var b := _boat()
	if int(b.at) != int(state.at):
		return
	b.steps = int(b.steps) + 1
	later(0.9, func(): sfx("../foghorn_distant", -6.0))
	if int(b.steps) >= 4:
		var nm: String = b.name
		if not nm in state.home:
			state.home.append(nm)
		state.erase("out")
		_moor()
		later(1.4, func(): note(7.0, -8.0))
		later(1.6, func(): say("%s comes up the channel on your beam, rings her bell twice, and moors. Her lantern stays lit in the cove." % nm, 6.0))
		room.keep("Brought %s home with the Cove Lamp. (%d of 9 boats home)" % [nm, state.home.size()])
		if state.home.size() == BOATS.size():
			keepsake("cove_lamp_glass", "a chip of star-glass", "Nine boats home. The cove is full of lanterns, and every one of them is there because of you.", [0.7, 0.9, 1.0])
	else:
		var drift := 2 if weather() == "storm" else 1
		b.at = clampi(int(b.at) + (drift if randf() < 0.5 else -drift), 0, 4)
		if int(b.at) == int(state.at):
			b.at = (int(b.at) + 1) % 5
		later(1.6, func(): say("The foghorn answers. %s comes a little closer, and the current carries her round towards %s. (%d of 4)" % [b.name, BEARINGS[int(b.at)], int(b.steps)], 5.0))
	save()

func press(key: String, _i: int) -> void:
	match key:
		"lamp":
			state.lit = not state.lit
			sfx("candle/match_strike" if state.lit else "candle/candle_blow_out", -6.0)
			_aim(false)
			if state.lit:
				say("The wick catches. Every ring of glass takes the light, and a long pale beam stands out over the water towards %s. %s" % [BEARINGS[int(state.at)], _outlook() if _dark() else ""], 6.0)
				_catch()
			else:
				say("You turn the wick down. The glass goes grey.", 2.0)
		"left", "right":
			state.at = clampi(int(state.at) + (-1 if key == "left" else 1), 0, 4)
			_aim()
			say("The whole glass wall turns with a ratchet tick. The beam lies on %s." % BEARINGS[int(state.at)] if state.lit else "The lens turns to %s. The lamp is not lit." % BEARINGS[int(state.at)], 2.5)
			_catch()
		"book":
			var lines := []
			for k in BOATS.size():
				lines.append("%s: %s" % [BOATS[k], "HOME" if BOATS[k] in state.home else "out"])
			read(["[font_size=24]The Harbour Book[/font_size]\n\n[i]Nine boats, named by the kitchen, against the keeper's better judgement[/i]", "\n".join(lines),
				"[b]Keeper's slate[/b]\n\nStrike the lamp. Swing the lens till the beam lies on her lantern. The horn answers and she comes a step in, then the current takes her round: follow her. Four times and she is home.\n\nBoats stand off at dusk, at night, and in fog. In a storm they drift further. You cannot lose one. They wait."])
		"kettle":
			sfx("tea/kettle_boil_whistle", -12.0)
			say("The spirit stove pops blue. By the time the kettle sings, the glass has steamed up in rings, and the cove looks like a place in a dream.", 5.0)
		"bell":
			note(-7.0, -6.0)
			later(1.2, func(): note(-7.0, -16.0))
			say("Far out, the buoy's bell answers the pull, a beat late, across the water.", 3.5)
	save()

func labels() -> void:
	label("lamp", "turn the lamp down" if state.lit else "strike the lamp")

func tick(_dt: float) -> void:
	flame.scale.y = 1.5 + sin(t * 10.0) * 0.2
	var show: bool = _dark() and (state.get("out") is Dictionary or state.home.size() < BOATS.size())
	boat.visible = show
	if show:
		var b := _boat()
		var a: float = ANGLES[int(b.at)]
		boat.position = C + Vector3(sin(a) * 1.55, 1.25 - int(b.steps) * 0.12 + sin(t * 1.1) * 0.02, -cos(a) * 1.55)
		var s := 1.0 + int(b.steps) * 0.5 + sin(t * 3.0) * 0.15
		boat.scale = Vector3(s, s, s)
