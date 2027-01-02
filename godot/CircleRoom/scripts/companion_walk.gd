extends Node
## Elenwë walks the castle with you (FWI-320 part D). Added to every wing by wing.gd; she is shown here when walk_with.gd
## says she is with you (or was asked to wait in this room).
##
## She follows your own footsteps, a polite distance behind: where you have walked is a trail, and she stands on it, so she goes
## through doors, arches and up stairs exactly as you did and never cuts a corner into a wall. When you go through a door she
## comes in a moment after you, from the door; through an arch (you keep walking) she is already at your heel. She holds
## back when you stop, steps aside when you turn back to her, waits where you left her if you ask, and goes quiet in the
## quiet rooms. Now and then she says something about the room (data/companion_walk.json), once for each room.
##
## E when she is near and in front: a small choice, keys 1 to 3: wait here / come with me / go home.
## Check: --walkwithtest (walk_with_check.gd). Dev: -- --walkwith starts a room with her already beside you.

const WalkWith := preload("res://scripts/walk_with.gd")
const Residents := preload("res://scripts/residents.gd")
const MODEL := "res://model/Elenwe.glb"
const DATA := "res://data/companion_walk.json"
const POSES := "res://data/circle_poses.json"
const GAP := 1.9              # metres she keeps behind you along the trail
const HOLD := 1.45            # you stop and she is nearer than this to you: she stands
const STEP := 0.2             # a point of the trail every this far
const KEEP := 600             # points of trail kept
const DOOR_WAIT := 1.3        # seconds after a door before she comes in by it
const NEAR := 2.4             # E on her from this close
const WHO := "Elenwë"

var room
var me
var room_id := ""
var fig: Node3D
var idle: Node
var st := {}
var words := {}
var trail: Array = []         # Vector3: x, the floor, z of where you stood
var mode := "follow"          # "door": not in yet · "follow" · "stay"
var door_t := 0.0
var remark_t := 8.0
var menu_t := 0.0
var bye := {}
var told := 0                 # remarks made here

func setup(r, id: String) -> void:
	room = r
	me = r.get("player")
	room_id = id
	if me == null or not ResourceLoader.exists(MODEL) or not "pos" in me:
		return
	st = WalkWith.state(room)
	if "--walkwith" in Slot.args(self):
		WalkWith.begin(room)
	words = JSON.parse_string(FileAccess.get_file_as_string(DATA)) if FileAccess.file_exists(DATA) else {}
	if st.on:
		_spawn_behind()
	elif st.stay_room == id:
		_spawn_at(st.stay_at, st.stay_yaw)
		mode = "stay"

# ------------------------------------------------------------------ appearing

func _forward() -> Vector2:
	return Vector2(-sin(me.yaw), -cos(me.yaw))

## the floor under her, picked by where SHE is and not where you are: on a stair the same spot has a floor every turn up
func _ground_from(p: Vector2, y: float) -> float:
	var keep: float = me.floor_y
	me.floor_y = y
	var h: float = _ground(p)
	me.floor_y = keep
	return h

func _right() -> Vector2:
	return Vector2(cos(me.yaw), -sin(me.yaw))

func _ground(p: Vector2) -> float:
	return me.height(p) if me.has_method("height") else me.floor_y

func _walkable(p: Vector2) -> bool:
	return not me.has_method("cell") or me.cell(p.x, p.y, int(me.get("level") if me.get("level") != null else 0))

func _make() -> void:
	var inst: Node3D = load(MODEL).instantiate()
	_stand(inst)
	Residents.light_up(inst)
	room.add_child(inst)
	fig = inst
	fig.add_to_group("walk_companion")
	idle = Node.new()
	idle.set_script(preload("res://scripts/npc_idle.gd"))
	fig.add_child(idle)
	idle.host = self                 # npc_idle walks to whatever waypoint the queue holds; this script is its "host"
	idle.wander = 1.0
	idle.pick_up = 4.0
	if idle.body != null:            # on a stair each foot comes down on its own tread
		idle.body.ground = func(p: Vector3) -> float: return _ground_from(Vector2(p.x, p.z), fig.position.y if fig != null else p.y)
	idle.wait = 1.0e9                # it never picks a stroll of its own

## her file is modelled seated; the circle room stands her up with the web room's bone rotations (data/circle_poses.json)
func _stand(inst: Node3D) -> void:
	var skel: Skeleton3D = null
	for n in inst.find_children("*", "Skeleton3D", true, false):
		skel = n
		break
	if skel == null or not FileAccess.file_exists(POSES):
		return
	var bones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POSES)).get("elenwe", {}).get("bones", {})
	for b in bones:
		var i := skel.find_bone(b)
		if i >= 0:
			var q: Array = bones[b]
			skel.set_bone_pose_rotation(i, Quaternion(q[0], q[1], q[2], q[3]).normalized())

## where you came in, a little behind you
func _spawn_behind() -> void:
	_make()
	var at: Vector2 = me.pos - _forward() * 1.1
	for k in [1.1, 0.8, 0.5, 0.0]:
		var p: Vector2 = me.pos - _forward() * k
		if _walkable(p):
			at = p
			break
	var arch := _by_arch()
	if arch:      # she was a step behind you in the room you left: the same step behind, to your side, in this one
		var rel: Vector2 = WalkWith.state(room).get("rel", Vector2(0.0, -1.1))
		var p: Vector2 = me.pos + _right() * rel.x + _forward() * rel.y
		if _walkable(p):
			at = p
	fig.position = Vector3(at.x, _ground(at), at.y)
	fig.rotation.y = me.yaw
	idle.base_yaw = me.yaw
	trail = [Vector3(at.x, fig.position.y, at.y)]
	_trail_add(true)
	if arch:
		mode = "follow"          # you keep walking: she is at your heel already
	else:
		mode = "door"            # she steps in by the door a moment after you
		door_t = DOOR_WAIT
		fig.visible = false

## was the way in an arch (or open space) and not a door? (castle.json "kind": the vistas thread)
func _by_arch() -> bool:
	if room.get_viewport().has_meta("arch_arrive"):      # the vistas thread's seamless swap (no loading card)
		return true
	var ref: String = str(room.get_viewport().get_meta("castle_arrived", ""))
	if ref == "":
		return false
	var d: Dictionary = load("res://scripts/castle.gd").door(ref)
	return str(d.get("kind", "door")) in ["arch", "open"]

func _spawn_at(at: Vector3, yaw: float) -> void:
	_make()
	fig.position = at
	fig.rotation.y = yaw
	idle.base_yaw = yaw
	trail = []

# ------------------------------------------------------------------ every frame

func _here() -> Vector3:
	return Vector3(me.pos.x, _ground(me.pos), me.pos.y)

func _trail_add(force := false) -> void:
	var p := _here()
	if force or trail.is_empty() or Vector2(p.x, p.z).distance_to(Vector2(trail[-1].x, trail[-1].z)) >= STEP:
		trail.append(p)
		if trail.size() > KEEP:
			trail.remove_at(0)

## the place on the trail `gap` metres behind you, by the way you came
func _spot_behind(gap: float) -> Vector3:
	var p := _here()
	var left := gap
	var from := p
	for i in range(trail.size() - 1, -1, -1):
		var seg := Vector2(from.x, from.z).distance_to(Vector2(trail[i].x, trail[i].z))
		if seg >= left:
			return from.lerp(trail[i], left / maxf(seg, 0.001))
		left -= seg
		from = trail[i]
	return from

func _process(dt: float) -> void:
	dt = minf(dt, 0.06)              # the room's first frames are long ones: her moment at the door is counted in frames you see
	if fig == null or me == null:
		return
	menu_t = maxf(0.0, menu_t - dt)
	if mode == "stay":
		_stay(dt)
		return
	_trail_add()
	if mode == "follow":      # where she is, in your frame, for a room that is entered by an arch (spawn: _spawn_behind)
		var d: Vector2 = Vector2(fig.position.x, fig.position.z) - me.pos
		WalkWith.state(room).rel = Vector2(d.dot(_right()), d.dot(_forward()))
	if mode == "door":
		door_t -= dt
		if door_t <= 0.0:
			fig.visible = true
			mode = "follow"
		return
	var you := Vector2(me.pos.x, me.pos.y)
	var her := Vector2(fig.position.x, fig.position.z)
	var d := her.distance_to(you)
	var goal := _spot_behind(GAP)
	var gap := her.distance_to(Vector2(goal.x, goal.z))
	var going: bool = idle.walking
	idle.queue.clear()
	idle.walking = false
	if d < 0.75:
		# you walked back into her: she steps back out of your way, and no further than she must
		var away := (her - you).normalized() if d > 0.01 else -_forward()
		var back := Vector2(away.x, away.y) * 2.0 * dt
		if _walkable(her + back * 3.0):
			fig.position += Vector3(back.x, 0.0, back.y)
		idle.base_yaw = lerp_angle(idle.base_yaw, atan2(-away.x, -away.y), 1.0 - exp(-4.0 * dt))
	elif gap > (0.15 if going else 0.55) and d > HOLD:      # once she sets off she comes all the way: no stopping and starting
		idle.queue = [Vector3(goal.x, fig.position.y, goal.z)]
		idle.walking = true
		idle.speed = clampf(0.85 + gap * 0.9, 0.85, 3.1)      # she hurries to catch up, and does not run
	if d > 9.0:      # left far behind (a fast stretch, a long door): she is at your heel again, out of sight if she can be
		fig.position = Vector3(goal.x, goal.y, goal.z)
	fig.position.y = lerpf(fig.position.y, goal.y if idle.walking else _ground_from(her, fig.position.y), 1.0 - exp(-10.0 * dt))
	_remarks(dt)

func _stay(dt: float) -> void:
	idle.queue.clear()
	idle.walking = false
	_remarks(dt, true)

## npc_idle asks its host for routes when it strolls; she never strolls, she follows
func route(_a: Vector3, _b: Vector3) -> Array:
	return []

# ------------------------------------------------------------------ what she says

func _hour() -> float:
	var clock = room.get_tree().root.get_node_or_null("CastleTime")
	return float(clock.at(room).hour) if clock != null else 20.0

func _say(text: String) -> void:
	if text != "" and room.has_method("speak_line"):
		room.speak_line(WHO, text)
		if idle != null and is_instance_valid(idle):
			idle.speak(text)

func _pick(list: Array) -> String:
	return str(list[randi() % list.size()]) if not list.is_empty() else ""

func _remarks(dt: float, waiting := false) -> void:
	if waiting or menu_t > 0.0:
		return
	remark_t -= dt
	if remark_t > 0.0:
		return
	if room.get("toast_t") != null and room.toast_t > 0.0:
		remark_t = 2.0       # the room is saying something: not on top of it
		return
	var quiet: bool = room_id in words.get("quiet_rooms", [])
	var key := "room:" + room_id
	var rooms: Dictionary = words.get("rooms", {})
	var h := _hour()
	var text := ""
	if (h >= 0.0 and h < 5.0) and not st.said.has("late"):
		st.said["late"] = true
		text = _pick(words.get("late", []))
	elif rooms.has(room_id) and not st.said.has(key):
		st.said[key] = true
		text = str(rooms[room_id][randi() % rooms[room_id].size()])
	elif quiet:
		text = _pick(words.get("quiet", [])) if randf() < 0.5 else ""
	else:
		text = _pick(words.get("general", []))
	if text != "":
		_say(text)
		told += 1
	remark_t = (90.0 + randf() * 70.0) * (2.0 if quiet else 1.0)

# ------------------------------------------------------------------ asking her

func _input(e: InputEvent) -> void:
	if fig == null or not fig.visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if menu_t > 0.0 and e.physical_keycode in [KEY_1, KEY_2, KEY_3]:
		_choose(e.physical_keycode - KEY_1 + 1)
		get_viewport().set_input_as_handled()
		return
	if e.physical_keycode == KEY_E and _facing_her() and int(me.get("target") if me.get("target") != null else -1) < 0:
		_menu()
		get_viewport().set_input_as_handled()

func _facing_her() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or me.get("seat") != null and not me.seat.is_empty():
		return false
	var to := fig.global_position + Vector3(0, 1.3, 0) - cam.global_position
	return to.length() < NEAR and (-cam.global_transform.basis.z).dot(to.normalized()) > 0.75

func _menu() -> void:
	menu_t = 7.0
	var text: String = words.get("menu_waiting" if mode == "stay" else "menu", "")
	if room.has_method("say"):
		room.say(text, 7.0)

func _choose(n: int) -> void:
	menu_t = 0.0
	if room.get("toast_t") != null:
		room.toast_t = 0.0
	match n:
		1:
			if mode != "stay":
				WalkWith.stay(room, room_id, fig.position, fig.rotation.y)
				mode = "stay"
			_say(_pick(words.get("stay", [])))
		2:
			if mode == "stay":
				WalkWith.begin(room)
				mode = "follow"
				trail = [_here()]
			_say(_pick(words.get("come", [])))
		3:
			WalkWith.end(room)
			_say(_pick(words.get("home", [])))
			fig.queue_free()
			fig = null
