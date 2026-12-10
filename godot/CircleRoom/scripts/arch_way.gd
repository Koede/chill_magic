extends Node
## The open arches of the room you are in (castle.json doors of kind "arch" or "open"), walked through with no loading
## card (milestone 2). One per live room, added by wing.gd right after Castle.enter.
##
## From the moment you come in, the room beyond each arch is loading on another thread and, once there, stands beyond
## the arch as scenery (glimpse.gd), lined up by the two doorways (never by the plan's `at`, which is a map). Walk into
## the arch and the rooms change places: the last frame is held for the moment the next room takes to put itself
## together (Loading.slip), and you stand in it where your step would have taken you, on the same line across the arch,
## facing the same way relative to it, head tilted as it was. E on the arch goes the same way (Castle.travel), to its
## arrival spot.

const Castle := preload("res://scripts/castle.gd")
const Glimpse := preload("res://scripts/glimpse.gd")
const NEAR := 0.45          # metres from the arch's plane where stepping out of the room takes you through it
const IN := 0.6             # metres past the next room's plane where you stand after
const JAMB := 0.2           # metres kept clear of each side of the arch
const LEAD := 0.06          # each door's build stands 0.03 in from its wall plane (make_maze_rooms door_place)
## the self-checks that walk a room or bake by walking it: under them the arches are plain doors (no glimpses, no
## crossing), so a walk through an arch never swaps the room under a check. --archtest is the check of the arches.
const WALKING_CHECKS := ["--wingtest", "--wingcliptest", "--wingsighttest", "--wingsweeptest", "--discoverbake", "--discovertest", "--castletest"]

var room: Node3D
var arches := []            # {name, d, to, scene, frame, angle, wide, near, level, glimpse, armed}
var crossed := {}           # the last crossing, for the self-check: {from, to, lateral, yaw, pitch, at}
var _last := Vector2.INF
var _bob := 0.0             # the walker's bob only grows as you walk (wing_walk._process)
var _gone := false

static func add_to(r: Node3D) -> Node:
	var a: Node = load("res://scripts/arch_way.gd").new()
	a.name = "ArchWay"
	r.add_child(a)
	if not Slot.has(r, "--noarches") and not stands_down(r):      # (--noarches: every arch a plain door again, to tell a check's failure that is theirs)
		a.setup(r)
	else:
		a.set_process(false)
	return a

## a walking self-check is running here (and not the arches' own)
static func stands_down(r: Node) -> bool:
	if Slot.has(r, "--archtest"):
		return false
	for f in WALKING_CHECKS:
		if Slot.has(r, f):
			return true
	return false

## a door's own frame in its room's metres: at its build, +z looking into the room
static func frame(d: Dictionary) -> Transform3D:
	var b: Array = d.build
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[3]))), Vector3(b[0], b[1], b[2]))

## where the room beyond door `d` stands, in this room's metres: its door's frame turned to face ours across the gap
static func beyond(d: Dictionary, other: Dictionary) -> Transform3D:
	var across := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -(float(d.get("gap", 0.6)) + LEAD)))
	return frame(d) * across * frame(other).affine_inverse()

## the nearest its floor comes to door `d`'s plane, straight in from the middle of it (a web room's floor can stop short)
static func reach(me: Node, d: Dictionary) -> float:
	var f := frame(d)
	var lv := int(d.get("arrive", [0, 0, 0, 0])[3])
	for k in 40:
		var p := f * Vector3(0, 0, k * 0.04)
		if me.cell(p.x, p.z, lv):
			return k * 0.04
	return 1.6

## how close to its plane you go through: NEAR, or a little inside where its floor ends
static func near_of(me: Node, d: Dictionary) -> float:
	return maxf(NEAR, reach(me, d) + 0.1)

func setup(r: Node3D) -> void:
	room = r
	var keep := []
	for name_ in Castle.room(r.id).get("doors", {}):
		var d: Dictionary = Castle.room(r.id).doors[name_]
		if d.get("kind", "door") == "door" or not d.has("build") or d.get("to", "") == "" or not Castle.live(r.id, d):
			continue
		var other := Castle.door(d.to)
		if not d.get("kind") in ["arch", "open"] or other.get("kind", "door") != d.get("kind"):
			continue      # only a pair that is open on both sides walks through (the stair's arches end in a passage and a door)
		var there: String = d.to.get_slice("/", 0)
		var scene: String = Castle.room(there).get("scene", "")
		if not other.has("build") or not ResourceLoader.exists(scene):
			continue
		var g: Node3D = Glimpse.new()
		r.add_child(g)
		g.room = r
		g.opening = Vector2(float(d.get("wide", 1.4)), float(d.get("high", 2.6)))
		g.gap = float(d.get("gap", 0.6))
		g.hide_nodes(other.get("glimpse_hide", []))      # what of that room stands in its side of the way through (castle.json)
		g.setup(there, beyond(d, other), frame(other))
		Loading.ask(scene)      # the arch is in view from afar: by the time you reach it the room is here
		keep.append_array(Loading.wanted(scene))
		arches.append({"name": name_, "d": d, "to": d.to, "scene": scene, "frame": frame(d), "angle": deg_to_rad(float(d.build[3])),
			"wide": float(d.get("wide", 1.4)), "near": near_of(r.player, d), "level": int(d.get("arrive", [0, 0, 0, 0])[3]), "glimpse": g, "armed": false})
	Loading.forget(keep)      # what an arch of the last room had asked for, and you did not go through
	_arrive()
	var vp := r.get_viewport()
	if Slot.has(r, "--archtest") and not vp.has_meta("arch_check"):
		vp.set_meta("arch_check", true)
		vp.get_tree().root.add_child.call_deferred(load("res://scripts/arch_check.gd").new())
	set_process(not arches.is_empty())

# you came through an arch (cross, in the room you left): stand where your step took you. Called from wing.gd _ready
# straight after Castle.enter, so everything the room sets up after it finds you already there. "arch_arrive" stays on
# the viewport until that _ready is over (whatever else comes in with you reads it there: companion_walk.gd), then goes.
func _arrive() -> void:
	var vp := room.get_viewport()
	if not vp.has_meta("arch_arrive"):
		return
	var m: Dictionary = vp.get_meta("arch_arrive")
	vp.remove_meta.call_deferred("arch_arrive")
	if str(m.get("to", "")).get_slice("/", 0) != room.id:
		return
	var d := Castle.door(m.to)
	if not d.has("build"):
		return
	var me = room.player
	var f := frame(d)
	var p := f * Vector3(-float(m.lateral), 0, maxf(IN, near_of(me, d) + 0.15))      # across the arch, left is right
	me.level = int(d.get("arrive", [0, 0, 0, 0])[3])
	me.pos = Vector2(p.x, p.z)
	me.yaw = wrapf(deg_to_rad(float(d.build[3])) + float(m.yaw_rel) - PI, -PI, PI)
	me.pitch = float(m.pitch)
	me.set_meta("arch_arrived", true)      # wing_walk: no moving you somewhere roomier, you walked in
	me._step_clear()
	me._stand_height()
	me._place()

func _process(_dt: float) -> void:
	var me = room.player
	if me == null or _gone or Loading.showing or Loading.slipping:
		return
	var was := _last
	var bob := _bob
	_last = me.pos
	_bob = me.bob
	# only a step you walked: not a seat, a ride, the telescope, or being put somewhere (a check, a stair's film)
	if was == Vector2.INF or me.bob == bob or not me.seat.is_empty() or not me.ride.is_empty() or me.held:
		return
	var moved: Vector2 = me.pos - was
	for a in arches:
		if me.level != a.level:
			continue
		var f: Transform3D = a.frame
		var rel := Vector3(me.pos.x, f.origin.y, me.pos.y) - f.origin
		var depth := rel.dot(f.basis.z)
		var side := rel.dot(f.basis.x)
		if depth > a.near + 0.1:
			a.armed = true      # only once you have been in the room: never straight back out the way you came
		var out := moved.dot(Vector2(f.basis.z.x, f.basis.z.z)) < -0.0005
		if a.armed and out and depth < a.near and depth > -0.5 and absf(side) <= a.wide / 2.0 - JAMB:
			cross(a, side)
			return

## through arch `a`, `side` metres across it from its middle
func cross(a: Dictionary, side: float) -> void:
	var me = room.player
	_gone = true
	var vp := room.get_viewport()
	var yaw_rel := wrapf(me.yaw - a.angle, -PI, PI)
	vp.remove_meta("castle_arrive")
	vp.set_meta("arch_arrive", {"to": a.to, "lateral": side, "yaw_rel": yaw_rel, "pitch": me.pitch})
	crossed = {"from": "%s/%s" % [room.id, a.name], "to": a.to, "lateral": side, "yaw": me.yaw, "pitch": me.pitch, "at": me.pos}
	vp.set_meta("arch_crossed", crossed)      # for the self-check, which outlives this room
	if Slot.grid(room):
		Slot.change_scene(room, a.scene)      # the debug grid swaps its own rooms
	else:
		Loading.slip(a.scene)
