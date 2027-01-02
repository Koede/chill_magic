extends Node
## Corvain in play: puts the alley's optional touches (corvain_life.gd, data/corvain.json) into the world.
##   * every THING registers with the room's `hands` (press E, like everything else): a choice opens a small menu (keys 1-3,
##     Esc or just walking away to skip), a play thing reacts at once. A choice leaves a mark on its socket (corvain_marks.gd)
##     that is rebuilt every visit.
##   * every TALK is two villagers standing at a socket. Pass by and you catch two lines; stay close and you hear it all; step
##     in (E) and answer, or decide for one of them. They go back to their talk when you leave. No one waits for you.
## Sockets are Node3Ds called socket_<id> that the alley builds; any that are missing get a stand-in Marker3D at the position in
## the data, and any missing villager gets a capsule, so this runs in an empty scene. See docs/corvain_sockets.md.
##
## world: Node3D the alley lives in. hands: anything with add(id, pos: Callable, reach, label: Callable, act: Callable, extra).
## speak: Callable(who, text). ctx: Callable -> {"hour": int, "wet": bool}. listener: Callable -> Vector3 (the camera).

const NpcIdle := preload("res://scripts/npc_idle.gd")
const Life := preload("res://scripts/corvain_life.gd")
const Marks := preload("res://scripts/corvain_marks.gd")
const REACH := 2.4
const FIRST := 3.0
const QUIET_FOR := 14.0

var world: Node3D
var hands
var speak: Callable
var ctx: Callable
var listener: Callable
var sockets := {}                 # socket id -> Node3D
var figures := {}                 # "talk:who" -> Node3D
var menu := {}                    # the menu open now: {kind, id, options, at}
var playing := {}                 # {talk, i, t, wait}
var ended := {}                   # talk id -> seconds since it ended (the window you may still step in)
var queue: Array = []             # [who, text] still to say (an answer), spoken one by one
var quiet := FIRST
var _wait := 0.0
var _poll := 0.0
var _ui: CanvasLayer
var _label: Label
var test_at := Vector3.INF
var log_lines: Array = []

func setup(w: Node3D, h, speak_fn: Callable, ctx_fn: Callable, listener_fn := Callable()) -> void:
	world = w
	hands = h
	speak = speak_fn
	ctx = ctx_fn
	listener = listener_fn
	_sockets()
	for t in Life.things():
		_register(t)
	for t in Life.talks():
		_figures(t)
		hands.add("cv_join_" + str(t.id), func(): return _at(t.socket), REACH + 1.2, func(): return _join_label(t), func(): _open_join(t))
	print("CORVAIN: %d sockets, %d things, %d talks" % [sockets.size(), Life.things().size(), Life.talks().size()])

func _at(id: String) -> Vector3:
	return sockets[id].global_position if sockets.has(id) else Vector3.INF

func _sockets() -> void:
	var defs: Dictionary = Life.data().get("sockets", {})
	for id in defs:
		var n := world.find_child("socket_" + id, true, false) as Node3D
		if n == null:      # a stand-in until the alley places its own
			n = Marker3D.new()
			n.name = "socket_" + id
			world.add_child(n)
			var p: Array = defs[id].pos
			n.position = Vector3(p[0], p[1], p[2])
		sockets[id] = n
	for t in Life.things():
		_apply(t.id)

## (re)build the mark a choice left on its socket
func _apply(thing_id: String) -> void:
	var t := Life.thing(thing_id)
	if t.is_empty() or not sockets.has(t.socket):
		return
	Marks.build(sockets[t.socket], thing_id, Life.mark_of(world, thing_id))

func _figures(t: Dictionary) -> void:
	var k := 0
	for w in t.who:
		var n := world.find_child("villager_" + str(w[0]), true, false) as Node3D
		if n == null:
			n = Node3D.new()
			n.name = "Stand_%s_%s" % [t.id, w[0]]
			var body := MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = 0.25
			cap.height = 1.6
			body.mesh = cap
			body.position.y = 0.8
			n.add_child(body)
			var name3d := Label3D.new()
			name3d.text = str(w[1])
			name3d.position.y = 1.95
			name3d.pixel_size = 0.005
			name3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			n.add_child(name3d)
			sockets[t.socket].add_child(n)
			n.position = Vector3(-0.55 + 1.1 * k, 0, 0)
			n.rotation.y = PI if k == 0 else -PI
		figures["%s:%s" % [t.id, w[0]]] = n
		k += 1

# ------------------------------------------------------------------ things

func _register(t: Dictionary) -> void:
	hands.add("cv_" + str(t.id), func(): return _at(t.socket), REACH,
		func(): return "" if not menu.is_empty() else Life.prompt(world, t.id, ctx.call()),
		func(): _use(t))

func _use(t: Dictionary) -> void:
	if str(t.kind) == "choice":
		var k := int(Life.played.get(t.id, 0))
		if t.has("read"):
			speak.call("Noticeboard", str(t.read[k % t.read.size()]))
		_open("thing", str(t.id), Life.ask(t.id), Life.options(t.id).map(func(o): return str(o.label)))
	else:
		var r := Life.play(world, t.id, ctx.call())
		if not r.is_empty():
			speak.call("", str(r.line))
		log_lines.append("play " + str(t.id))

func _join_label(t: Dictionary) -> String:
	if not menu.is_empty() or Life.stepped.has(t.id) or not joinable(t):
		return ""
	return "Step into the talk"

func joinable(t: Dictionary) -> bool:
	var live: bool = not playing.is_empty() and playing.talk.id == t.id
	if not live and float(ended.get(t.id, 1e9)) > Life.WINDOW:
		return false
	return _dist(t.socket) <= Life.JOIN

func _dist(socket: String) -> float:
	return _at(socket).distance_to(_ear())

func _ear() -> Vector3:
	if test_at != Vector3.INF:
		return test_at
	if listener.is_valid():
		return listener.call()
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam.global_position if cam != null else Vector3(0, 1e6, 0)

# ------------------------------------------------------------------ the menu (keys 1-3; Esc or walking away skips)

func _open_join(t: Dictionary) -> void:
	if not joinable(t) or Life.stepped.has(t.id):
		return
	var so: Dictionary = t.step_in
	_hush()
	_open("talk", str(t.id), str(so.prompt), so.options.map(func(o): return str(o.label)))

func _open(kind: String, id: String, question: String, labels: Array) -> void:
	_close()
	menu = {"kind": kind, "id": id, "n": labels.size(), "at": _ear()}
	_ui = CanvasLayer.new()
	_ui.layer = 40
	var box := PanelContainer.new()
	_label = Label.new()
	var rows := []
	for i in labels.size():
		rows.append("[%d] %s" % [i + 1, labels[i]])
	_label.text = "%s\n%s\n[Esc] walk on" % [question, "\n".join(rows)]
	_label.add_theme_font_size_override("font_size", 18)
	box.add_child(_label)
	_ui.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.position.y = 80
	add_child(_ui)
	log_lines.append("menu %s %s" % [kind, id])

func _close() -> void:
	menu = {}
	if _ui != null and is_instance_valid(_ui):
		_ui.queue_free()
	_ui = null

func _input(e: InputEvent) -> void:
	if menu.is_empty() or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	if k == KEY_ESCAPE or k == KEY_0:
		_close()
	elif k >= KEY_1 and k <= KEY_3 and k - KEY_1 < int(menu.n):
		pick(k - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()

## choose option i of the open menu
func pick(i: int) -> void:
	if menu.is_empty():
		return
	var m := menu
	_close()
	if m.kind == "thing":
		var r := Life.choose(world, m.id, i)
		if r.is_empty():
			return
		_apply(m.id)
		speak.call("", str(r.line))
		log_lines.append("chose %s %d" % [m.id, i])
	else:
		var t := Life.talk(m.id)
		var r := Life.step_in(world, m.id, i)
		if r.is_empty():
			return
		speak.call("You", str(r.say))
		queue = r.answer.map(func(l): return [Life.name_of(t, str(l[0])), str(l[1])])
		_wait = 2.2
		log_lines.append("stepped %s %d%s" % [m.id, i, (" for " + str(r.decides_for)) if r.decides_for != "" else ""])

# ------------------------------------------------------------------ the talk

func _hush() -> void:
	if not playing.is_empty():
		ended[playing.talk.id] = 0.0
		playing = {}
		quiet = QUIET_FOR

func _process(dt: float) -> void:
	for id in ended:
		ended[id] = float(ended[id]) + dt
	# you walked off from a menu
	if not menu.is_empty() and _ear().distance_to(menu.at) > 4.0:
		_close()
	if not queue.is_empty():
		_wait -= dt
		if _wait <= 0.0:
			var l: Array = queue.pop_front()
			speak.call(str(l[0]), str(l[1]))
			_wait = 2.6 + 0.052 * str(l[1]).length()
		return
	if not playing.is_empty():
		_step(dt)
		return
	quiet = maxf(0.0, quiet - dt)
	_poll += dt
	if _poll < 0.5 or quiet > 0.0 or not menu.is_empty():
		return
	_poll = 0.0
	var dist := {}
	for t in Life.talks():
		dist[t.socket] = _dist(t.socket)
	var c := Life.candidates(world, ctx.call(), dist).filter(func(t): return float(ended.get(t.id, 1e9)) > Life.AGAIN)
	if not c.is_empty():
		_start(c[0])

func _start(t: Dictionary) -> void:
	playing = {"talk": t, "i": -1, "t": 0.0, "wait": 0.0, "heard": 0}
	log_lines.append("start " + str(t.id))
	_face(t)
	_next()

func _next() -> void:
	var t: Dictionary = playing.talk
	playing.i += 1
	if playing.i >= t.lines.size():
		_finish()
		return
	var line: Array = t.lines[playing.i]
	var d := _dist(t.socket)
	if playing.i < Life.lines_heard(t, d):      # you hear what is within your reach, and no more
		speak.call(Life.name_of(t, str(line[0])), str(line[1]))
		NpcIdle.speak_as(figures.get("%s:%s" % [t.id, line[0]]), str(line[1]))
		playing.heard += 1
		log_lines.append("%s: %s" % [line[0], line[1]])
	playing.wait = 2.6 + 0.052 * str(line[1]).length()
	playing.t = 0.0

func _step(dt: float) -> void:
	playing.t += dt
	if _dist(playing.talk.socket) > Life.EARSHOT * 1.8:      # you walked off; they carry on without you
		log_lines.append("end %s (walked off)" % playing.talk.id)
		_hush()
		return
	if playing.t >= playing.wait:
		_next()

func _finish() -> void:
	var t: Dictionary = playing.talk
	if int(playing.heard) >= 2:
		Life.heard_out(world, t.id)
	log_lines.append("end %s (heard %d)" % [t.id, playing.heard])
	ended[t.id] = 0.0
	playing = {}
	quiet = QUIET_FOR

## the two turn to one another for the talk
func _face(t: Dictionary) -> void:
	var a: Node3D = figures.get("%s:%s" % [t.id, t.who[0][0]])
	var b: Node3D = figures.get("%s:%s" % [t.id, t.who[1][0]])
	if a == null or b == null:
		return
	for pair in [[a, b], [b, a]]:
		var d: Vector3 = pair[1].global_position - pair[0].global_position
		if Vector2(d.x, d.z).length() < 0.05:
			continue
		var life := NpcIdle.of(pair[0])
		if life != null:      # on its own feet, and eye to eye
			life.base_yaw = wrapf(atan2(-d.x, -d.z) - (pair[0].get_parent() as Node3D).global_rotation.y, -PI, PI)
			life.regard(pair[1], 30.0)
			continue
		var tw := create_tween()
		tw.tween_property(pair[0], "global_rotation:y", atan2(-d.x, -d.z), 0.6).set_trans(Tween.TRANS_SINE)
