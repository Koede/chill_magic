extends Node
## --passagetest: every hidden way in this room can be found, opened and gone through; the floor before each end and
## where it lets out is open; both ends of a way lead to the room that has the other. With --out=<folder> (needs a
## window, not --headless) it photographs each end shut and open. --look=x,z,yawdeg,pitchdeg;... takes pictures
## from where you say instead (to place an end).

var p     # passages.gd

func _ready() -> void:
	p = get_parent()
	await get_tree().create_timer(1.5).timeout
	var out := ""
	var look := ""
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--look="):
			look = a.trim_prefix("--look=")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	if look != "":
		var i := 0
		for v in look.split(";"):
			var f := v.split(",")
			await _view(float(f[0]), float(f[1]), float(f[2]), float(f[3]), int(f[4]) if f.size() > 4 else 0, "%s/%s-look-%02d.png" % [out, p.room_id, i])
			i += 1
		get_tree().quit(0)
		return
	if Slot.has(self, "--passagewalk"):
		await _walk(out)
		return
	var bad := 0
	for id in p.ends:
		var was := bad
		var s: Dictionary = p.ends[id]
		var e: Dictionary = s.end
		var w = p.room.player
		var arr: Array = p.arrival(e)
		var lv := int(arr[3])
		if not w.cell(arr[0], arr[1], lv):
			var free := Vector2.INF
			for i in range(-12, 13):
				for j in range(-12, 13):
					var q := Vector2(arr[0] + i * 0.1, arr[1] + j * 0.1)
					if w.cell(q.x, q.y, lv) and q.distance_to(Vector2(arr[0], arr[1])) < free.distance_to(Vector2(arr[0], arr[1])):
						free = q
			print("FAIL %s: nowhere to stand where it lets out, at %s (the nearest floor is at %s)" % [id, Vector2(arr[0], arr[1]), free])
			bad += 1
		# the other room has the other end, and it is a room that can be loaded
		var l: Dictionary = s.link
		var others: Array = l.ends.keys().filter(func(r): return r != p.room_id)
		if others.size() != 1 or not ResourceLoader.exists(p.Castle.room(others[0]).get("scene", "")):
			print("FAIL %s: leads to %s, which is not a room that can be entered" % [id, others])
			bad += 1
		if p._label(id) == "":
			print("FAIL %s: no prompt when shut" % id)
			bad += 1
		if out != "":
			await _view_at(e, out, "%s-%s-shut" % [p.room_id, id])
		p._use(id)
		await get_tree().create_timer(1.6).timeout
		if not s.open:
			print("FAIL %s: did not open" % id)
			bad += 1
		if p._label(id) == "":
			print("FAIL %s: no prompt when open" % id)
			bad += 1
		if out != "":
			await _view_at(e, out, "%s-%s-open" % [p.room_id, id])
		p._use(id)       # in a check, going through stops short of leaving the room
		if not s.moving:
			print("FAIL %s: going through did nothing" % id)
			bad += 1
		if bad == was:
			print("PASS %s: found, opened, and lets out on open floor" % id)
		s.moving = false
	print("PASSAGETEST %s: %d ways, %d failures" % [p.room_id, p.ends.size(), bad])
	get_tree().quit(1 if bad > 0 else 0)

func _view_at(e: Dictionary, out: String, name: String) -> void:
	var f := deg_to_rad(float(e.face))
	var stand := Vector2(e.at[0], e.at[1]) + Vector2(sin(f), cos(f)) * 2.4
	await _view(stand.x, stand.y, rad_to_deg(atan2(-(-sin(f)), -(-cos(f)))) + 0.0, -4.0, int(e.get("level", 0)), "%s/%s.png" % [out, name])

func _view(x: float, z: float, yaw_deg: float, pitch_deg: float, lv: int, path: String) -> void:
	var w = p.room.player
	w.pos = Vector2(x, z)
	w.level = lv
	w.yaw = deg_to_rad(yaw_deg)
	w.pitch = deg_to_rad(pitch_deg)
	w._step_clear()
	w._stand_height()
	w._place()
	for k in 24:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)

## --passagewalk: open the first end here, go through it, and in the room beyond see that you stand at its other end,
## which stands open (add --out=<folder> for a picture of where you come out)
func _walk(out: String) -> void:
	if "arrived" in " ".join(p.log_lines):
		var id: String = p.log_lines.back().get_slice(" ", 1)
		var s: Dictionary = p.ends[id]
		var w = p.room.player
		var arr: Array = p.arrival(s.end)
		var good: bool = s.open and w.pos.distance_to(Vector2(arr[0], arr[1])) < 0.3 and p.is_open(id)
		if out != "":
			for k in 30:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s-came-out-of-%s.png" % [out, p.room_id, id])
		print("PASSAGEWALK %s: came out of %s at %s, standing open: %s" % [p.room_id, id, w.pos, good])
		get_tree().quit(0 if good else 1)
		return
	var which: String = ""
	for a in Slot.args(self):
		if a.begins_with("--way="):
			which = a.trim_prefix("--way=")
	var id: String = which if which != "" else p.ends.keys()[0]
	p._use(id)
	await get_tree().create_timer(1.8).timeout
	p._use(id)
	await get_tree().create_timer(15.0).timeout
	print("PASSAGEWALK %s: never left (%s)" % [p.room_id, p.log_lines])
	get_tree().quit(1)
