extends RefCounted
## Whether Elenwë is walking the castle with you, kept for the copy of the game you are in (the viewport's meta, as the
## castle's arrival spot is, so the debug grid's copies keep their own). companion_walk.gd is what shows her in each room.
##   {"on": she is with you, "stay_room": room id or "", "stay_at": Vector3, "stay_yaw": float, "said": {line key: true}}
## She comes from the tower: asked over there (F), she walks the hallway with you (castle_run.gd) and from the stair head on
## she is in every room you take. In the tower she is at home again, as the room itself places her.
## preload it; no class name, so a fresh checkout needs no re-import.

const KEY := "walk_with"

static func state(n: Node) -> Dictionary:
	var vp := n.get_viewport()
	if not vp.has_meta(KEY):
		vp.set_meta(KEY, {"on": false, "stay_room": "", "stay_at": Vector3.ZERO, "stay_yaw": 0.0, "said": {}})
	return vp.get_meta(KEY)

static func on(n: Node) -> bool:
	return bool(state(n).on)

## she comes along from here
static func begin(n: Node) -> void:
	var s := state(n)
	s.on = true
	s.stay_room = ""

## she goes home (the tower puts her where she lives)
static func end(n: Node) -> void:
	var s := state(n)
	s.on = false
	s.stay_room = ""

## asked to wait: she stays where she is, in this room, until you ask her along or go home
static func stay(n: Node, room_id: String, at: Vector3, yaw: float) -> void:
	var s := state(n)
	s.on = false
	s.stay_room = room_id
	s.stay_at = at
	s.stay_yaw = yaw
