extends Node
## Residents check: godot --path . -- --residentstest [--resident=<id>] [--photo=<file.png>]
## One section per resident so each can hold one grid cell: --resident=pip, --resident=bartleby, ...
## Checks: the resident's data is complete (name, model file, pose, tone, lines); a figure with a model is placed at
## its spot, its mesh is drawn, it can be spoken to (a line, shown in the subtitle), and its footprint is clear of the
## room's solids (model/CircleRoom.json). A model that is held back or not placed FAILS; a missing model is only
## reported. --photo saves one picture of the placed figure from a little way off, to be judged by eye.
## Scripts ask Slot for the result.

@onready var room = get_parent()
var bad := 0


func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1


func _footprint_clear(at: Vector3, r: float) -> bool:
	var data = room.data
	if Vector2(at.x - 1.36, at.z - 1.2).length() > 2.25 - r:
		return false
	for s in data.solids:
		if at.x > s.x0 - r and at.x < s.x1 + r and at.z > s.z0 - r and at.z < s.z1 + r:
			return false
	return true


func _drawn_meshes(n: Node) -> int:
	var count := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree() and m.mesh != null and m.mesh.get_surface_count() > 0:
			count += 1
	return count


func _ready() -> void:
	var only := ""
	var photo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--resident="):
			only = a.substr("--resident=".length())
		if a.begins_with("--photo="):
			photo = a.substr("--photo=".length())
	await get_tree().create_timer(1.0).timeout
	var res = room.get_node_or_null("Residents")
	if res == null:
		ok("residents loaded", false, "no Residents node in the room")
		Slot.finish(self, bad)
		return
	for line in res.report():
		print(line)
	var shown := ""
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
			var figure: Node3D = res.people[id]
			ok("%s: figure placed" % id, true, figure.position)
			var drawn := _drawn_meshes(figure)
			ok("%s: mesh drawn" % id, drawn > 0, "%d visible meshes" % drawn)
			ok("%s: can be spoken to" % id, res.talk_wired, "room has speak_line")
			var line: String = res.talk(id)
			ok("%s: talk gives a line" % id, line != "", line.substr(0, 60))
			ok("%s: subtitle shows it" % id, line != "" and room.speech.text.contains(rec.name), room.speech.text.substr(0, 60))
			var placed_lines := 0
			var bad_place := 0
			for _k in 24:
				var l2: String = res.talk(id)
				if l2 != "":
					placed_lines += 1
					if not res._fits_here(l2):
						bad_place += 1
			ok("%s: lines name only this room" % id, placed_lines > 0 and bad_place == 0, "%d talked, %d naming another place" % [placed_lines, bad_place])
			await _press_e_facing(res, id, figure, rec)
			var fp := _footprint_clear(Vector3(rec.spot[0], 0, rec.spot[2]), 0.14)
			ok("%s: footprint clear of room solids" % id, fp, "0.14 m radius, from model/CircleRoom.json")
			if photo != "" and (only == "" or only == id) and shown == "":
				shown = id
				await _photograph(figure, photo)
		elif has_model and not rec.get("ready", true):
			ok("%s: figure placed" % id, false, "held back: talk and the room clip check have not passed")
		elif has_model:
			ok("%s: figure placed" % id, false, "model exists but nothing placed it in this room")
		else:
			print("SKIP %s: no model yet (%s)" % [id, rec.model])
	Slot.finish(self, bad)


## Walks the player one metre in front of the figure, facing it, asks the walker's things which one is picked, then
## sends a real E key event through the input system and checks the figure spoke.
func _press_e_facing(res, id: String, figure: Node3D, rec: Dictionary) -> void:
	var walker = room.get("player")
	var hands = walker.get("hands") if walker != null else null
	if hands == null:
		ok("%s: E key talks (walker things)" % id, res.own_key, "wing: the script takes E itself")
		return
	walker.pos = Vector2(figure.global_position.x, figure.global_position.z + 1.0)   # the walker's own ground position (x, z)
	walker.yaw = 0.0
	for _f in 3:
		await get_tree().process_frame
	var picked: String = hands.pick("")
	var names := []
	for t in hands.list:
		if not str(t.id).begins_with("talk_"):
			continue
		names.append("%s=%s" % [t.id, str(hands.score(t.pos.call(), t.range, t.wide, t.pri, t.flat))])
	ok("%s: nearest faced thing is talk" % id, picked == "talk_" + id, "picked '%s' of %d things; %s; walker at %s yaw %.2f" % [picked, hands.list.size(), ", ".join(names.slice(0, 6)), str(walker.global_position), walker.yaw])
	room.speech.text = ""
	var ev := InputEventKey.new()
	ev.keycode = KEY_E
	ev.physical_keycode = KEY_E
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	ok("%s: a real E press talks" % id, room.speech.text.contains(rec.name), room.speech.text.substr(0, 60))


## One picture of a placed figure from a little way off, at her height: judged by eye, not by the check.
func _photograph(figure: Node3D, path: String) -> void:
	var cam := Camera3D.new()
	room.add_child(cam)
	var at := figure.global_position
	cam.global_position = at + Vector3(0.0, 0.45, 1.1).rotated(Vector3.UP, figure.rotation.y)
	cam.look_at(at + Vector3(0, 0.2, 0), Vector3.UP)
	cam.make_current()
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(path)
	print("PHOTO saved ", path)
