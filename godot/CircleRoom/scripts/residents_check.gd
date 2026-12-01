extends Node
## Residents check: godot --path . -- --residentstest [--resident=<id>]
## One section per resident so each can hold one grid cell: --resident=pip, --resident=bartleby, ...
## Checks: the resident's data is complete (name, model file, pose, tone, lines), a figure is placed at the spot
## when the model file exists (a missing model is reported, not a failure), the spot sits inside the circle room's
## radius, and each situation has at least one line. Scripts ask Slot for the result.

@onready var room = get_parent()
var bad := 0

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func _drawn_meshes(n: Node) -> int:
	var count := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree() and m.mesh != null and m.mesh.get_surface_count() > 0:
			count += 1
	return count

func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--resident="):
			only = a.substr("--resident=".length())
	await get_tree().create_timer(1.0).timeout
	var res = room.get_node_or_null("Residents")
	if res == null:
		ok("residents loaded", false, "no Residents node in the room")
		Slot.finish(self, bad)
		return
	for line in res.report():
		print(line)
	for rec in res.records:
		if only != "" and rec.id != only:
			continue
		var id: String = rec.id
		ok("%s: data complete" % id, rec.name != "" and rec.model != "" and rec.pose in ["sit", "stand", "perch"] \
			and rec.tone in ["affectionate", "tsundere", "reserved"], rec.pose + " " + rec.tone)
		ok("%s: has lines" % id, rec.lines.size() > 0, str(rec.lines.size()))
		if rec.spot != null:
			var from_centre := Vector2(rec.spot[0] - 1.36, rec.spot[2] - 1.2).length()
			ok("%s: spot inside the room" % id, from_centre <= 2.25, "%.2f m from centre" % from_centre)
		else:
			print("SKIP %s: no spot in the circle room yet" % id)
		var has_model := ResourceLoader.exists(rec.model)
		if res.people.has(id):
			ok("%s: figure placed" % id, true, res.people[id].position)
			var drawn := _drawn_meshes(res.people[id])
			ok("%s: mesh drawn" % id, drawn > 0, "%d visible meshes" % drawn)
			ok("%s: can be spoken to" % id, res.talk_wired, "E-talk is not wired to residents yet")
		elif has_model and not rec.get("ready", true):
			ok("%s: figure placed" % id, false, "held back: talk and the room clip check have not passed")
		elif has_model:
			ok("%s: figure placed" % id, false, "model exists but nothing placed it in this room")
		else:
			print("SKIP %s: no model yet (%s)" % [id, rec.model])
	Slot.finish(self, bad)
