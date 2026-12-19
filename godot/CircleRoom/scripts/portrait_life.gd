extends Node
## The Portrait Hall's paintings, awake in their own quiet way (wing_portrait_hall.gd adds this). The design bible's
## sleepy portraits: they doze and breathe, shift in their frames, yawn, murmur a line when you stop in front of one, and
## now and then one slips out of its frame to go visiting (the frame stands empty, the neighbours say where it went, and it
## is back before long). Nothing here is needed for anything and nothing can fail; it is only company.
##
## Some murmurs are gentle hints towards the castle's hidden ways (the servants' panelling, the dumbwaiter, the gardener's
## hoist). Those are nudges, so they are left out in cozy mode (Settings.cozy()), as the other secret nudges are.
## Checks: --portraitlifetest (scripts/portrait_check.gd).

const COOLDOWN := 45.0            # seconds before the same portrait speaks to you again
const NEAR := 1.4                 # metres along the wall
const VISIT_EVERY := [70.0, 130.0]
const VISIT_FOR := [22.0, 40.0]

## id -> {name, murmurs (always fine), hints (nudges), back (said as it returns), yawn}
const TALK := {
	"headmaster": {
		"name": "the headmaster",
		"murmurs": ["“Mm? Oh. Quite. Carry on.”", "“Did somebody mention the budget? No? Good.”", "“I was very firm about the sea, in my day. It listened. Mostly.”"],
		"hints": [],
		"back": "“Ahem. Merely stretching my legs. Don't tell the Board.”",
	},
	"cook": {
		"name": "the cook",
		"murmurs": ["“You're thin. Or I'm painted wide. Either way, sit.”", "“Proving's done. Mind the draught on the stairs.”", "“I've buttered nothing. Nobody has proof.”"],
		"hints": ["“If supper ever needs to reach the Library, there's a rosette in the Dining Hall panelling that isn't quite like the others. Press it kindly.”",
			"“A hairline round a panel is only a crack. Unless it's a door. Ask me nothing.”"],
		"back": "“Just checked the larder. Nothing was touched. Mostly.”",
	},
	"astronomer": {
		"name": "the astronomer",
		"murmurs": ["“Third star from the left is a lamp. I have checked.”", "“Hush. The sky is thinking.”", "“Rain tonight, I'd say. Rain tomorrow too. Reliable stuff, rain.”"],
		"hints": ["“A gardener once sent me tomatoes up a wall by a rope. I have never been more grateful, or more confused. Look for the hoist.”",
			"“Everything in this castle is joined to something else. Pull on a rope and see.”"],
		"back": "“Gone to look at a comet. It was a moth. Lovely, though.”",
	},
	"cat": {
		"name": "the cat",
		"murmurs": ["“Mrrp.”", "(a long, slow purr, painted)", "(the cat looks at you, then at the cushion, then at you)"],
		"hints": [],
		"back": "(the cat is back, and very pleased about it)",
	},
	"apprentice": {
		"name": "the apprentice",
		"murmurs": ["“Psst. The headmaster can't see me from there.”", "“I'm meant to be polishing the frame. I am polishing it with my elbow.”", "“Is it raining? I can hear it but I'm not allowed to look.”"],
		"hints": ["“In the Library there's a book that isn't a book. Tip it towards you. Don't tell Hesketh I said so.”",
			"“Not every cupboard is a cupboard. Some are lifts. I won't say which, it spoils the fun.”"],
		"back": "“I wasn't anywhere. I was in the frame the whole time.”",
	},
}

var room: Node3D
var root: Node3D
var frames: Array = []        # [{id, x, canvas, home: Vector3, say_t, away, t}]
var clock := 0.0
var _rng := RandomNumberGenerator.new()
var _next_visit := 60.0
var _bag := {}

signal spoke(id: String, text: String)
signal visit_began(id: String)
signal visit_ended(id: String)

func setup(r: Node3D, parent: Node3D, list: Array, pic_y: float) -> void:
	room = r
	root = parent
	_rng.randomize()
	for p in list:
		var c: MeshInstance3D = parent.get_node_or_null("canvas_" + str(p[3]))
		if c == null:
			continue
		frames.append({"id": str(p[3]), "x": float(p[0]), "canvas": c, "home": c.position, "rot": c.rotation, "say_t": _rng.randf_range(0.5, 4.0), "away": 0.0, "shift": _rng.randf_range(4.0, 14.0), "shift_t": 0.0, "yawn": 0.0})
	_next_visit = _rng.randf_range(VISIT_EVERY[0], VISIT_EVERY[1]) * 0.5
	name = "PortraitLife"

func _process(dt: float) -> void:
	if room == null or frames.is_empty():
		return
	clock += dt
	var me = room.get("player")
	var px := -99.0
	if me != null:
		px = me.pos.x
	for f in frames:
		_animate(f, dt)
		f.say_t = maxf(f.say_t - dt, 0.0)
		if f.away > 0.0:
			f.away -= dt
			if f.away <= 0.0:
				_return(f)
			continue
		if me != null and absf(px - f.x) < NEAR and f.say_t <= 0.0:
			_speak(f)
	_next_visit -= dt
	if _next_visit <= 0.0:
		_next_visit = _rng.randf_range(VISIT_EVERY[0], VISIT_EVERY[1])
		_go_visiting()

## breathing, an occasional shift in the frame, an occasional yawn (the canvas leans back and settles)
func _animate(f: Dictionary, dt: float) -> void:
	var c: MeshInstance3D = f.canvas
	if not c.visible:
		return
	var s: float = 1.0 + sin(clock * 0.9 + f.x) * 0.003
	f.shift -= dt
	if f.shift <= 0.0:
		f.shift = _rng.randf_range(6.0, 18.0)
		f.shift_t = 1.0
		if _rng.randf() < 0.3:
			f.yawn = 1.0
	f.shift_t = maxf(f.shift_t - dt * 0.7, 0.0)
	f.yawn = maxf(f.yawn - dt * 0.35, 0.0)
	var k: float = sin(f.shift_t * PI)          # 0 -> 1 -> 0
	var y: float = sin(f.yawn * PI)
	c.scale = Vector3(s, s + y * 0.012, 1.0)
	c.rotation = f.rot + Vector3(0.0, 0.0, k * 0.012 * (1.0 if int(f.x * 10.0) % 2 == 0 else -1.0))
	c.position = f.home + Vector3(k * 0.006, y * 0.01, 0.0)

func _line(f: Dictionary) -> String:
	var t: Dictionary = TALK[f.id]
	var pool: Array = t.murmurs.duplicate()
	if not Settings.cozy() and not t.hints.is_empty() and _rng.randf() < 0.4:
		pool = t.hints.duplicate()
	var key: String = f.id
	if not _bag.has(key) or _bag[key].is_empty():
		_bag[key] = []
	var seen: Array = _bag[key]
	pool = pool.filter(func(l): return not seen.has(l))
	if pool.is_empty():
		seen.clear()
		pool = t.murmurs.duplicate()
	var l: String = pool[_rng.randi() % pool.size()]
	seen.append(l)
	return l

func _speak(f: Dictionary) -> void:
	f.say_t = COOLDOWN
	f.shift_t = 1.0
	var t := _line(f)
	if room.has_method("say"):
		room.say(t, 5.2)
	spoke.emit(f.id, t)

## one painting (never the cat: she is asleep, and so is the joke) slips out of its frame
func _go_visiting() -> void:
	if frames.any(func(f): return f.away > 0.0):
		return
	var pick: Array = frames.filter(func(f): return f.id != "cat")
	if pick.is_empty():
		return
	var f: Dictionary = pick[_rng.randi() % pick.size()]
	f.away = _rng.randf_range(VISIT_FOR[0], VISIT_FOR[1])
	f.canvas.visible = false
	visit_began.emit(f.id)
	# a neighbour, if you are close, says where it went
	var me = room.get("player")
	if me != null and absf(me.pos.x - f.x) < 3.0 and room.has_method("say"):
		room.say("The frame is empty. “Gone visiting,” the next portrait murmurs, not looking up.", 5.0)

func _return(f: Dictionary) -> void:
	f.away = 0.0
	f.canvas.visible = true
	f.say_t = 0.0
	visit_ended.emit(f.id)
	var me = room.get("player")
	if me != null and absf(me.pos.x - f.x) < 3.0 and room.has_method("say"):
		room.say(TALK[f.id].back, 5.0)
