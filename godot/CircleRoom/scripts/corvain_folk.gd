extends Node
## Corvain's people and the alley's small things, put in the room (the glue between the village and the two threads' scripts):
##   * the crowd (crowd.gd): CROWD villagers rolled from seeds, standing at the sockets in data/corvain_sockets.json for the hour
##     ("crowd" spots to browse and carry, "seat" benches to sit, "overheard" pairs to chat, doors to go home to). Nobody stands in
##     the courtyard's view cone. The hour is the castle's (CastleTime), rain is the castle's weather.
##   * the twelve named speakers of the six overheard talks (corvain_life.gd) are crowd villagers too, named villager_<id>, standing
##     either side of their talk's socket (corvain_play.gd turns them to each other).
##   * the interactables and talks (corvain_play.gd) through corvain_hands.gd, which gives a wing the "things" they register with.
## Crowd walkers move flat, so a move that is long or changes level is a jump while you are not near enough to see it, never a walk through a house.
## `-- --nocrowd` leaves the people out, `--nolife` the interactables (to compare frame time).

const Crowd := preload("res://scripts/crowd.gd")
const Hands := preload("res://scripts/corvain_hands.gd")
const Play := preload("res://scripts/corvain_play.gd")
const Life := preload("res://scripts/corvain_life.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")
const SOCKETS := "res://data/corvain_sockets.json"
const CROWD := 18           # villagers out and about, for the frame rate (the named speakers are besides)
const SEED := 2207
const SEE := 14.0           # metres: nearer than this a short walk is walked, not jumped
const WALK := 5.0           # metres: the longest move that is ever walked
const CONE_REACH := 34.0

var room: Node3D
var root: Node3D
var crowd
var hands
var play
var speakers := {}          # talk speaker id -> figure
var sock := {}              # kind -> Array of {pos, face}
var cone := {}              # the courtyard view cone: {at: Vector2, toward: Vector2, half: radians}

func setup(r: Node3D, world: Node3D) -> void:
	room = r
	root = world
	name = "CorvainFolk"
	r.add_child(self)
	hands = Hands.new()
	hands.name = "Hands"
	add_child(hands)
	hands.setup(r)
	_read_sockets()
	if not Slot.has(r, "--nocrowd"):
		_crowd()
	if not Slot.has(r, "--nolife"):
		_play()
	CastleTime.hour_changed.connect(_hour)

func _read_sockets() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(SOCKETS))
	var map := {"crowd": ["browse", "carry"], "seat": ["sit"], "overheard": ["chat"], "door": ["home"]}
	for s in d.sockets:
		var kind := str(s.kind)
		var p := Vector3(s.pos[0], s.pos[1], s.pos[2])
		if kind == "nospawn":
			cone = {"at": Vector2(p.x, p.z), "toward": Vector2(s.toward[0], s.toward[1]).normalized(), "half": deg_to_rad(float(s.cone)) * 0.5}
			continue
		if not map.has(kind):
			continue
		var yaw := float(s.yaw)
		var e := {"pos": p, "face": p + Vector3(sin(yaw), 0, cos(yaw)) * 1.5}
		for act in map[kind]:
			if not sock.has(act):
				sock[act] = []
			sock[act].append(e)

func in_cone(p: Vector3) -> bool:
	if cone.is_empty():
		return false
	var v := Vector2(p.x, p.z) - (cone.at as Vector2)
	return v.length() < CONE_REACH and v.length() > 0.1 and absf(v.normalized().angle_to(cone.toward)) < float(cone.half)

# ---------------------------------------------------------------- the crowd

func _crowd() -> void:
	crowd = Crowd.new()
	crowd.name = "Crowd"
	crowd.hour = CastleTime.hour
	crowd.no_spawn = [Callable(self, "in_cone")]
	crowd.setup(root, sock)
	crowd.raining = RainyDay.raining()
	crowd.populate(CROWD, SEED)
	for v in crowd.villagers:
		_talkable(v)
	_speakers()
	_snap_far(true)

func _talkable(v: Node3D) -> void:
	var spec: Dictionary = v.get_meta("resident")
	var n := [0]
	hands.add("vil_" + str(spec.id), func(): return v.global_position + Vector3(0, 1.0, 0) if v.visible else Vector3.INF, 2.2,
		func(): return "listen to %s" % spec.name, func():
			var lines: Array = spec.lines
			room.speak_line(str(spec.name), str(lines[n[0] % lines.size()]))
			Crowd.IdleScript.speak_as(v, str(lines[n[0] % lines.size()]))
			n[0] += 1)

## the six talks' twelve voices: crowd villagers standing at their talk's socket, either side of it
func _speakers() -> void:
	var i := 0
	for t in Life.talks():
		var at := _marker(str(t.socket))
		var k := 0
		for w in t.who:
			var spec: Dictionary = Crowd.roll(SEED * 7 + i)
			spec["name"] = str(w[1])
			i += 1
			var v: Node3D = crowd.spawn(spec, at + Vector3(-0.55 + 1.1 * k, 0, 0))
			if v == null:
				continue
			crowd.villagers.erase(v)      # theirs is the talk, not the day's routine
			v.name = "villager_" + str(w[0])
			speakers[str(w[0])] = v
			k += 1

func _marker(id: String) -> Vector3:
	var m := root.find_child("socket_" + id, true, false) as Node3D
	return m.position if m != null else Vector3.ZERO

# ---------------------------------------------------------------- the interactables and talks

func _play() -> void:
	play = Play.new()
	play.name = "Play"
	add_child(play)
	play.setup(root, hands, Callable(room, "speak_line"), func(): return {"hour": CastleTime.hour, "wet": RainyDay.raining()},
		func(): return room.get_viewport().get_camera_3d().global_position)

# ---------------------------------------------------------------- the hour

func _hour(h: int) -> void:
	if crowd == null:
		return
	crowd.raining = RainyDay.raining()
	crowd.set_hour(h)
	_snap_far(false)

## after the crowd is sent somewhere: a long or level-changing walk that nobody is near is a jump
func _snap_far(first: bool) -> void:
	var cam := room.get_viewport().get_camera_3d()
	for v in crowd.villagers:
		var idle = crowd.idle_of(v)
		if idle == null or idle.queue.is_empty():
			continue
		var to: Vector3 = idle.queue[idle.queue.size() - 1]
		var far: float = v.position.distance_to(to)
		var level: bool = absf(v.position.y - to.y) > 0.3
		var seen: bool = cam != null and (cam.global_position.distance_to(v.global_position) < SEE or cam.global_position.distance_to(to) < SEE)
		if first or level or far > WALK or not seen:
			if seen and not first:
				v.visible = true
			v.position = to
			idle.queue.clear()
			idle.walking = false
			idle.home = to

func _process(_dt: float) -> void:
	# the speakers are not in the crowd, so the crowd's far-off pause does not reach them
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for id in speakers:
		var v: Node3D = speakers[id]
		var idle = crowd.idle_of(v)
		if idle != null:
			idle.set_process(cam.global_position.distance_to(v.global_position) < Crowd.FAR)
