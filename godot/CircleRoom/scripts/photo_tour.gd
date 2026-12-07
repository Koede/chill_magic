extends SceneTree
## Every wing room on contact sheets, for a person (or Claude) to judge picture by picture: does each model, texture
## and thing look right? All the rooms in one launch:
##   godot --resolution 1280x720 --path . -s res://scripts/photo_tour.gd -- --tourphotostest [--rooms=attic,library] [--out=<folder>]
## From spots as far apart as the floor allows (three, and two more for each further floor) it looks eight ways round.
## One sheet is 24 pictures, four across: each row of eight directions is two lines of the sheet.

const W := 640
const H := 360

var out := "res://shots/tour"

func _init() -> void:
	_go()

func frames(k: int) -> void:
	for i in k:
		await process_frame

func _go() -> void:
	await process_frame
	var rooms: Array = []
	for f in DirAccess.get_files_at("res://scenes/wings"):
		if f.trim_suffix(".remap").ends_with(".tscn"):
			rooms.append(f.trim_suffix(".remap").trim_suffix(".tscn"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rooms="):
			rooms = Array(a.trim_prefix("--rooms=").split(",", false))
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	for r in rooms:
		await _room(r)
	quit()

func _room(r: String) -> void:
	var room: Node = load("res://scenes/wings/%s.tscn" % r).instantiate()
	root.add_child(room)
	await frames(90)
	var me = room.player
	var g: Dictionary = room.data.grid
	var spots := []
	for lv in g.levels.size():
		var pts: Array[Vector2] = []
		for j in int(g.nz):
			for i in int(g.nx):
				if g.levels[lv].cells[j * int(g.nx) + i] == "1":
					pts.append(Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell))
		if pts.is_empty():
			continue
		var mid := Vector2.ZERO
		for p in pts:
			mid += p / pts.size()
		var mine: Array[Vector2] = []
		for k in (3 if lv == 0 else 2):      # the one nearest the middle, then each the furthest from those taken
			var best := pts[0]
			var score := -INF
			for p in pts:
				var s: float = -p.distance_to(mid) if mine.is_empty() else mine.map(func(q): return p.distance_to(q)).min()
				if s > score:
					score = s
					best = p
			mine.append(best)
		for p in mine:
			spots.append([lv, p])
	var sheet: Image
	var n := 0
	var sheets := 0
	for s in spots:
		for k in 8:
			me.level = s[0]
			me.pos = s[1]
			me.floor_y = me.height(s[1])
			me.yaw = deg_to_rad(k * 45.0)
			me.pitch = deg_to_rad(-8.0)
			await frames(5)
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(W, H, Image.INTERPOLATE_BILINEAR)
			if n % 24 == 0:
				sheet = Image.create(W * 4, H * 6, false, Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, W, H), Vector2i((n % 4) * W, ((n % 24) / 4) * H))
			n += 1
			if n % 24 == 0 or n == spots.size() * 8:
				sheets += 1
				sheet.save_jpg("%s/%s_%d.jpg" % [out, r, sheets], 0.88)
	print("TOUR %s: %d spots, %d sheets %s" % [r, spots.size(), sheets, str(spots)])
	room.queue_free()
	await frames(5)
