extends Node
## Castle residents in the circle room. Reads data/residents.json (made by scripts/godot/export_residents.py from
## data/npcs). Each resident whose room is this one, or whose fallback is this one while their room is not built,
## gets a figure at her spot if model/folk/<id>.glb exists. A missing model is skipped without an error, so the
## model worker's figures appear as they land.
## Poses are the model's own standing pose for now: "sit" and "stand" place the feet on the floor, "perch" lifts
## the bird to its perch height. Tone (affectionate, tsundere, reserved) is carried on the figure for the talk code.

const DATA := "res://data/residents.json"
const BUILT := ["circle", "observatory", "library", "potion-lab", "greenhouse", "garden"]   # rooms built in Godot today
const PERCH_Y := 1.4

var room
var room_id := "circle"                 # which room this is: circle, or a wing's id (observatory, library, ...)
var people := {}                        # id -> Node3D (figure in this room)
var records := []                       # the residents this room places, for the residents check
var talk_wired := false                 # true once E-to-talk reaches a figure here; the check fails a model that cannot be spoken to
const REACH := 2.4                      # metres; you can talk to someone this close and in front of you
var prompt: Label
var near := ""                          # the resident in reach and in view right now
var said := {}                          # id -> lines already said, so they do not repeat until all are used

func setup(r, id := "circle") -> void:
	room = r
	room_id = id
	prompt = Label.new()
	prompt.add_theme_font_size_override("font_size", 18)
	prompt.visible = false
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(prompt)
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
		if not ResourceLoader.exists(path):
			continue                    # the model worker has not made it yet
		if rec.spot == null:
			print("NOSPOT %s: no spot in this room yet" % rec.id)
			continue
		var inst: Node3D = load(path).instantiate()
		lower_arms(inst)                # the people's models are T-posed; they stand with their arms down
		room.add_child(inst)
		var spot := Vector3(rec.spot[0], rec.spot[1], rec.spot[2])
		if rec.pose == "perch":
			spot.y = PERCH_Y
		inst.position = spot
		inst.rotation.y = deg_to_rad(float(rec.yaw))
		inst.set_meta("resident", rec)
		people[rec.id] = inst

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

## Talk: the nearest placed resident within REACH and in front of you gets a prompt; E picks one of their lines
## (greetings first, then any line) and shows it through the room's own subtitle (room.speak_line).
func _process(_dt: float) -> void:
	near = ""
	var cam := get_viewport().get_camera_3d()
	if cam == null or people.is_empty():
		prompt.visible = false
		return
	var best := REACH
	var fwd := -cam.global_transform.basis.z
	for id in people:
		var p: Node3D = people[id]
		var to: Vector3 = p.global_position + Vector3(0, 1.0, 0) - cam.global_position
		var d := to.length()
		if d < best and fwd.dot(to.normalized()) > 0.6:
			best = d
			near = id
	prompt.visible = near != ""
	if near != "":
		var rec: Dictionary = people[near].get_meta("resident")
		prompt.text = "E  talk to %s" % rec.name
		var head: Vector3 = people[near].global_position + Vector3(0, 1.0, 0)
		prompt.position = get_viewport().get_visible_rect().size * 0.5 + Vector2(-80, -120)
		prompt.position = cam.unproject_position(head) + Vector2(-60, -28)

func _unhandled_input(ev: InputEvent) -> void:
	if near != "" and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_E:
		talk(near)
		get_viewport().set_input_as_handled()

func talk(id: String) -> String:
	var rec: Dictionary = people[id].get_meta("resident") if people.has(id) else {}
	if rec.is_empty():
		return ""
	var greet := []
	var any := []
	for l in rec.lines:
		any.append(l)
		if str(l.situation).begins_with("greeting_"):
			greet.append(l)
	var pool: Array = greet if not greet.is_empty() else any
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
