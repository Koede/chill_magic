extends Node
## --discovertest: every discovery in this room can be used without an error, and every secret opens and gives its
## keepsake when its steps (and dials) are done in order. With --out=<folder> it also photographs the room's things
## from where you would stand (needs a window, not --headless): --shots=<n> how many (default 8).

var d     # discover.gd

func _ready() -> void:
	d = get_parent()
	await get_tree().create_timer(1.0).timeout
	var out := ""
	var shots := 8
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--shots="):
			shots = int(a.trim_prefix("--shots="))
	var only := []
	for a in Slot.args(self):
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	if out != "" and Slot.has(self, "--trail"):
		# the wrens and the shelf after every secret has been opened and taken
		DirAccess.make_dir_recursive_absolute(out)
		await _open_all()
		for sid in d.secrets:
			d._take(sid)
			if d.reading:
				d._close()
		await get_tree().create_timer(3.0).timeout
		await _photos(out, shots, ["wren_", "shelf_ledger", "shelf_" if d.circle else "wren_"])
		get_tree().quit(0)
		return
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		if Slot.has(self, "--opened"):
			await _open_all()
		await _photos(out, shots, only)
		if Slot.has(self, "--opened"):
			get_tree().quit(0)
			return
	var bad := 0
	# every plain thing
	for en in d.entries.duplicate():
		var id: String = en.id
		if id.begins_with("step_") or id.begins_with("dial_") or id.begins_with("take_") or id.begins_with("shelf") or id.begins_with("pass_"):
			continue
		var label := str(en.label.call())
		if label == "":
			print("FAIL %s: no label" % id)
			bad += 1
			continue
		en.act.call()
		if d.reading:
			d._close()
		if d.room.get("panel") != null and d.room.panel.visible:
			d.room.close_page()
	# every secret, in order
	var opened := 0
	for sid in d.secrets:
		var s: Dictionary = d.secrets[sid]
		var it: Dictionary = s.item
		var ok := true
		for k in it.steps.size():
			if d._step_label(sid, k) == "":
				print("FAIL %s: step %d has no prompt when its turn comes" % [sid, k])
				ok = false
				break
			if it.has("needs"):
				d.memory.steps[sid] = k if k < it.steps.size() - 1 else d.memory.steps.get(sid, 0)
			d._step(sid, k)
			if d.reading:
				d._close()
			if d.room.get("panel") != null and d.room.panel.visible:
				d.room.close_page()
		if it.has("needs"):
			d.memory.steps[sid] = it.steps.size()
		if it.has("dials"):
			var code: Array = it.code
			for k in code.size():
				var guard := 0
				while d._dial_now(sid, k) != int(code[k]) and guard < 10:
					d._turn_dial(sid, k)
					guard += 1
		if it.has("needs") and d._dials_ok(sid):
			d._open(sid, true)
		await get_tree().create_timer(1.4).timeout
		if not s.get("open", false):
			print("FAIL %s: did not open" % sid)
			ok = false
		elif d._take_label(sid) == "":
			print("FAIL %s: nothing to take" % sid)
			ok = false
		else:
			d._take(sid)
			if d.reading:
				d._close()
			if d.room.get("panel") != null and d.room.panel.visible:
				d.room.close_page()
			opened += 1
		if not ok:
			bad += 1
	# the trail: a wren beside every place you have been, each with something to say; and the shelf holds what you took
	for sid in d.secrets:
		if not d.wrens.has(sid):
			print("FAIL %s: no wren after its keepsake was taken" % sid)
			bad += 1
		elif d._wren_line(d.wrens[sid]) == "":
			print("FAIL %s: its wren says nothing" % sid)
			bad += 1
	if d.circle and d.shelf_node != null and d.shelf_count != d.memory.keepsakes.size():
		print("FAIL shelf holds %d of %d keepsakes" % [d.shelf_count, d.memory.keepsakes.size()])
		bad += 1
	if d.circle:
		d._ledger()
		if d.reading:
			d._close()
	print("DISCOVERTEST %s: %d things, %d of %d secrets opened, %d failures" % [d.room_id, d.entries.size(), opened, d.secrets.size(), bad])
	get_tree().quit(1 if bad > 0 else 0)

## stand a step back from a thing and look at it
func _open_all() -> void:
	for sid in d.secrets:
		var it: Dictionary = d.secrets[sid].item
		d.memory.steps[sid] = it.steps.size()
		if it.has("dials"):
			var dl := []
			for c in it.code:
				dl.append(int(c))
			d.memory.dials[sid] = dl
			d._dial_faces(sid, d.secrets[sid].mech)
		d._open(sid, false)
	await get_tree().create_timer(2.5).timeout

func _photos(out: String, n: int, only := []) -> void:
	var w = d.room.player
	var list: Array = d.entries.filter(func(e): return not str(e.id).begins_with("dial_") and (only.is_empty() or str(e.id).begins_with("take_")) == (not only.is_empty() and "take_" in only) or only.any(func(o): return str(e.id).begins_with(o)))
	if not only.is_empty():
		list = d.entries.filter(func(e): return only.any(func(o): return str(e.id).begins_with(o)))
	var step: int = maxi(1, list.size() / n)
	var taken := 0
	var i := 0
	while i < list.size() and taken < n:
		var en: Dictionary = list[i]
		i += step
		var at: Vector3 = en.node.to_global(en.off)
		var stand := _stand(w, at)
		if stand == Vector3.INF:
			continue
		w.pos = Vector2(stand.x, stand.z)
		var eye: Vector3 = Vector3(stand.x, stand.y, stand.z)
		var to := at - eye
		w.yaw = atan2(-to.x, -to.z)
		w.pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 1.2)
		if Slot.has(self, "--use") and str(en.id).begins_with("magic_"):
			for f in 6:
				await get_tree().process_frame
			en.act.call()
			for f in 30:
				await get_tree().process_frame
		for f in 20:
			await get_tree().process_frame
		if d.room.get("toast_box") != null:
			d.room.toast_box.visible = d.room.toast_t > 0.0
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s-%02d-%s.png" % [out, d.room_id, taken, str(en.id).left(28)])
		taken += 1

func _stand(w, at: Vector3) -> Vector3:
	for r in [0.75, 0.95, 1.2, 1.5]:
		for k in 16:
			var a := k * TAU / 16.0
			var p := Vector2(at.x + sin(a) * r, at.z + cos(a) * r)
			if d.circle:
				if w.clear_at(p):
					return Vector3(p.x, 1.62, p.y)
			else:
				for lv in d.room.data.grid.levels.size():
					var y: float = d.room.data.grid.levels[lv].y
					if absf(y - at.y) < 2.2 and w.cell(p.x, p.y, lv):
						w.level = lv
						return Vector3(p.x, y + d.room.data.eye, p.y)
	return Vector3.INF
