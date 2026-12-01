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

func setup(r, id := "circle") -> void:
	room = r
	room_id = id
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
		room.add_child(inst)
		var spot := Vector3(rec.spot[0], rec.spot[1], rec.spot[2])
		if rec.pose == "perch":
			spot.y = PERCH_Y
		inst.position = spot
		inst.rotation.y = deg_to_rad(float(rec.yaw))
		inst.set_meta("resident", rec)
		people[rec.id] = inst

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

## For --residentstest: one report line per resident placed in this room.
func report() -> Array:
	var out := []
	for rec in records:
		var status := "missing model"
		if people.has(rec.id):
			status = "placed"
		out.append("%s (%s, %s, %s): %s at %s" % [rec.name, rec.id, rec.pose, rec.tone, status, str(rec.spot)])
	return out
