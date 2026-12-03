extends Node
## Castle residents in the circle room. Reads data/residents.json (made by scripts/godot/export_residents.py from
## data/npcs). Each resident whose room is this one, or whose fallback is this one while their room is not built,
## gets a figure at her spot if model/folk/<id>.glb exists. A missing model is skipped without an error, so the
## model worker's figures appear as they land.
## Poses are the model's own standing pose for now: "sit" and "stand" place the feet on the floor, "perch" lifts
## the bird to its perch height. Tone (affectionate, tsundere, reserved) is carried on the figure for the talk code.

const DATA := "res://data/residents.json"
const BUILT := ["circle", "observatory", "library", "potion-lab", "greenhouse", "garden", "entrance-hall", "dining-hall"]   # rooms built in Godot today
const PERCH_Y := 1.4

var room
var room_id := "circle"                 # which room this is: circle, or a wing's id (observatory, library, ...)
var people := {}                        # id -> Node3D (figure in this room)
var records := []                       # the residents this room places, for the residents check
var talk_wired := false                 # true once E-to-talk reaches a figure here; the check fails a model that cannot be spoken to
var own_key := false                    # no walker things here (the wings): this script takes E itself
const REACH := 2.4                      # metres; you can talk to someone this close and in front of you
var said := {}                          # id -> lines already said, so they do not repeat until all are used

# Place names a line can use. A line that names a place other than this room's is never said here
# (Pip's "kitchen range" line must not play by the bed). Room keys are the wing ids; the circle room is "circle".
const PLACES := {
	"kitchen": ["kitchen", "range"], "library": ["library", "bookcase", "shelves of books"], "observatory": ["observatory", "telescope", "dome"],
	"garden": ["garden"], "greenhouse": ["greenhouse"], "potion-lab": ["potion lab", "potion-lab", "cauldron"],
	"bath": ["bath"], "stair": ["stair"], "tower": ["tower"], "laundry": ["laundry"], "bell-tower": ["bell tower", "bells"],
	"study": ["study"], "office": ["office"], "dormitory": ["dormitor", "dorm"], "cellar": ["cellar"],
}

func setup(r, id := "circle") -> void:
	room = r
	room_id = id
	talk_wired = room.has_method("speak_line")
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if data == null:
		return
	for rec in data.residents:
		if not _belongs_here(rec):
			continue
		records.append(rec)
		if not rec.get("ready", true):
			print("HELD %s: not placed until its look check passes" % rec.id)
			continue
		var path: String = rec.model
		var inst: Node3D = null
		if ResourceLoader.exists(path):
			inst = load(path).instantiate()
			lower_arms(inst)                # the people's models are T-posed; they stand with their arms down
		elif rec.get("look") != null:
			inst = preload("res://scripts/npc_figure.gd").build(rec.look)     # the stand-in until a real model lands
		if inst == null:
			continue                        # the model worker has not made it yet
		if rec.spot == null:
			print("NOSPOT %s: no spot in this room yet" % rec.id)
			inst.free()
			continue
		room.add_child(inst)
		var spot := Vector3(rec.spot[0], rec.spot[1], rec.spot[2])
		if rec.pose == "perch":
			spot.y = PERCH_Y
		else:
			spot = _on_floor(spot)
		inst.position = spot
		inst.rotation.y = deg_to_rad(float(rec.yaw))
		if rec.get("face") != null:
			var d := Vector2(rec.face[0] - spot.x, rec.face[1] - spot.z)
			if d.length() > 0.01:
				inst.rotation.y = atan2(-d.x, -d.y)      # the figures face -Z (VRM)
		inst.set_meta("resident", rec)
		people[rec.id] = inst
		if rec.get("look") != null or ResourceLoader.exists(path):
			var idle := Node.new()
			idle.set_script(preload("res://scripts/npc_idle.gd"))
			inst.add_child(idle)
	_register_talk()

## The VRoid figures are made in a T pose (arms out along the shoulders). Lower each upper arm to hang at the side:
## the left arm turns +74 degrees about Z, the right -74 degrees, both about the bone's own rest pose.
const ARM_DROP := 74.0

static func lower_arms(inst: Node3D) -> bool:
	var skel: Skeleton3D = null
	for n in inst.find_children("*", "Skeleton3D", true, false):
		skel = n
		break
	if skel == null:
		return false
	var done := false
	for pair in [["J_Bip_L_UpperArm", ARM_DROP], ["J_Bip_R_UpperArm", -ARM_DROP]]:
		var i := skel.find_bone(pair[0])
		if i < 0:
			continue
		skel.set_bone_pose_rotation(i, Quaternion(Vector3(0, 0, 1), deg_to_rad(pair[1])))   # a delta on the rest pose
		done = true
	return done

## A wing's walkable cells (model/wings/<room>.json "grid"): a spot that is not one is moved to the nearest that is.
func _on_floor(spot: Vector3) -> Vector3:
	var data = room.get("data")
	if data == null or not (data is Dictionary) or not data.has("grid") or data.grid.levels.is_empty():
		return spot
	var g = data.grid
	var cells: String = g.levels[0].cells
	var best := spot
	var best_d := 1e9
	var c: float = g.cell
	var r := 0.0
	for ring in range(0, 40):               # out to about 3 m
		r = ring * c
		for dx in range(-ring, ring + 1):
			for dz in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var ix := int((spot.x - g.x0) / c) + dx
				var iz := int((spot.z - g.z0) / c) + dz
				if ix < 6 or iz < 6 or ix >= g.nx - 6 or iz >= g.nz - 6:
					continue
				# the whole 0.4 m round must be walkable, so nobody stands in a shelf
				var ok := true
				for ax in [-5, 0, 5]:
					for az in [-5, 0, 5]:
						if cells[(iz + az) * g.nx + ix + ax] != "1":
							ok = false
				if ok:
					var d := Vector2(dx, dz).length()
					if d < best_d:
						best_d = d
						best = Vector3(g.x0 + ix * c, spot.y, g.z0 + iz * c)
		if best_d < 1e8:
			break
	if best_d < 1e8 and best.distance_to(spot) > 0.05:
		print("MOVED %s spot %s -> %s (not walkable)" % [room_id, str(spot), str(best)])
	return best

func _belongs_here(rec: Dictionary) -> bool:
	if rec.room in BUILT:
		return rec.room == room_id
	return rec.fallback == room_id

func tone(id: String) -> String:
	return people[id].get_meta("resident").tone if people.has(id) else ""

func lines_for(id: String, situation: String) -> Array:
	for rec in records:
		if rec.id == id:
			var out := []
			for l in rec.lines:
				if l.situation == situation:
					out.append(l.text)
			return out
	return []

## Talk. Each placed resident is one of the walker's things (room_things.gd), so the nearest one you are facing
## takes the E prompt and the E key, the same rule as the lanterns, the desk and the rest. Wings have no walker
## things, so there this script takes E itself while a resident is in reach and in front.
func _register_talk() -> void:
	var walker = room.get("player")
	var hands = walker.get("hands") if walker != null else null
	if hands != null:
		for id in people:
			# Pip sits by the reading bench: furniture you are facing (priority 0) comes before talking to him (FWI-178)
			hands.add("talk_" + id, Callable(self, "_talk_pos").bind(id), REACH,
				Callable(self, "_talk_label").bind(id), Callable(self, "talk").bind(id), {"pri": -0.15 if id == "pip" else 0.3})
		talk_wired = true
	else:
		own_key = true

func _talk_pos(id: String) -> Vector3:
	return people[id].global_position + Vector3(0, 0.55, 0) if people.has(id) else Vector3.ZERO

func _talk_label(id: String) -> String:
	var walker = room.get("player")
	if id == "pip" and walker != null and walker.get("hands") != null and not walker.hands.seat.is_empty():
		return ""      # from a seat (the bench is beside him) E gets you up
	return "talk to %s" % people[id].get_meta("resident").name if people.has(id) else ""

func _input(ev: InputEvent) -> void:
	if not own_key or not (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_E):
		return
	var near := _near_in_front()
	if near != "":
		talk(near)
		get_viewport().set_input_as_handled()

func _near_in_front() -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return ""
	var best := REACH
	var out := ""
	var fwd := -cam.global_transform.basis.z
	for id in people:
		var to: Vector3 = people[id].global_position + Vector3(0, 1.0, 0) - cam.global_position
		if to.length() < best and fwd.dot(to.normalized()) > 0.6:
			best = to.length()
			out = id
	return out

## True when a line names no place other than this room's.
func _fits_here(text: String) -> bool:
	var low := text.to_lower()
	for key in PLACES:
		if key == room_id:
			continue
		for word in PLACES[key]:
			if low.contains(word):
				return false
	return true

func talk(id: String) -> String:
	var rec: Dictionary = people[id].get_meta("resident") if people.has(id) else {}
	if rec.is_empty():
		return ""
	var fit := []
	var any := []
	for l in rec.lines:
		if _fits_here(l.text):
			fit.append(l)
		any.append(l)
	var greet := []
	for l in fit:
		if str(l.situation).begins_with("greeting_"):
			greet.append(l)
	var pool: Array = greet if not greet.is_empty() else fit
	if pool.is_empty():
		print("TALK %s: no line fits this room" % id)
		return ""
	var used: Array = said.get(id, [])
	if used.size() >= pool.size():
		used = []
	var i := randi() % pool.size()
	while used.has(i) and used.size() < pool.size():
		i = randi() % pool.size()
	used.append(i)
	said[id] = used
	var text: String = pool[i].text
	if room.has_method("speak_line"):
		room.speak_line(rec.name, text)
	return text

## For --residentstest: one report line per resident placed in this room.
func report() -> Array:
	var out := []
	for rec in records:
		var status := "missing model"
		if people.has(rec.id):
			status = "placed"
		out.append("%s (%s, %s, %s): %s at %s" % [rec.name, rec.id, rec.pose, rec.tone, status, str(rec.spot)])
	return out
