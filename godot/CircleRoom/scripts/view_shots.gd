extends Node
## Pictures taken from your own eyes (the real camera, so the field of view setting and the screen's shape count), at the
## size of the window. A dev tool for checking the camera and the way in; it writes jpegs:
##   godot --path . res://scenes/wings/<room>.tscn --resolution 5120x1440 -- --viewshots [--arrive=room/door]
##         [--views="x,z,yaw,pitch[,level];..."] [--tag=name] [--out=<folder>] [--fov=68] [--nolimitsides] [--noui]
##         [--open=settings|journal]      with a screen up (the settings, or the wing's journal) to see that it fits
## With no --views the picture is of where you stand when the room opens (after --arrive=room/door, if given: the way in
## by that door). Each name carries the room, the tag, the window size and the vertical and across-the-screen angles.
## Yaw is in degrees here (0 looks toward -z, 90 toward -x), pitch in degrees (up is plus).

var room
var me

func _ready() -> void:
	room = get_parent()
	var out := "res://shots/views"
	var tag := ""
	var views := ""
	var ui := true
	var open := ""
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
		elif a.begins_with("--views="):
			views = a.trim_prefix("--views=")
		elif a.begins_with("--open="):
			open = a.trim_prefix("--open=")
		elif a == "--noui":
			ui = false
	DirAccess.make_dir_recursive_absolute(out)
	for i in 12:
		await get_tree().process_frame
	me = room.get("player")
	if me == null:
		me = get_viewport().get_camera_3d()
	if not ui:
		for c in room.get_children():
			if c is CanvasLayer:
				c.visible = false
	if "--seedjournal" in Slot.args(self):      # a few finds in the journal, to see it filled (it is not saved)
		var J := preload("res://scripts/journal.gd")
		var all = JSON.parse_string(FileAccess.get_file_as_string("res://data/discoveries.json")).rooms
		for r in ["circle", "entrance-hall", "library", "dining-hall"]:
			var k := 0
			for it in all.get(r, []):
				if it.kind in ["magic", "curio", "tale", "secret", "charm"] and k < (5 if r == "library" else 2):
					J.add(room, r, it.id, J.voice(it, r), it.kind)
					k += 1
			J.place(room, r, J.title_of(r))
	if open == "journal" and room.has_method("open_journal"):
		room.open_journal()
	elif open == "desk" and room.get("player") != null and room.player.get("hands") != null:
		room.player.hands.read("journal")
		for a in Slot.args(self):      # --page=N: that page of the book
			if a.begins_with("--page="):
				var d = room.get_node_or_null("Discoveries")
				d.page_i = clampi(a.trim_prefix("--page=").to_int(), 0, d.pages.size() - 1)
				d._show_page()
	elif open == "settings":
		var menu = null
		for n in room.find_children("*", "", true, false):
			if n.has_method("show_menu"):
				menu = n
		if menu != null:
			menu.show_menu()
		print("VIEWSHOT settings menu ", menu)
	for a in Slot.args(self):      # --find=n12,n40: where these nodes are, in the room's own coordinates (to aim --lookat)
		if a.begins_with("--find="):
			for nm in a.trim_prefix("--find=").split(","):
				var f = room.find_child(nm, true, false)
				if f is MeshInstance3D:
					var bb: AABB = f.global_transform * f.get_aabb()
					print("VIEWFIND ", nm, " centre ", snapped(bb.get_center(), Vector3(0.01, 0.01, 0.01)), " size ", snapped(bb.size, Vector3(0.01, 0.01, 0.01)))
				elif f is Node3D:
					print("VIEWFIND ", nm, " at ", f.global_position)
	var list: Array = [[]]
	var lookat := ""
	for a in Slot.args(self):
		if a.begins_with("--lookat="):
			lookat = a.trim_prefix("--lookat=")
	if lookat != "":      # --lookat="ex,ey,ez,tx,ty,tz[,fov];...": free camera from one point at another, for close pictures of one thing
		var free := Camera3D.new()
		room.add_child(free)
		var k := 0
		for p in lookat.split(";", false):
			var f := p.split(",")
			free.global_position = Vector3(float(f[0]), float(f[1]), float(f[2]))
			free.look_at(Vector3(float(f[3]), float(f[4]), float(f[5])), Vector3.UP)
			free.fov = float(f[6]) if f.size() > 6 else 50.0
			free.near = 0.03
			free.current = true
			for i in 12:
				await get_tree().process_frame
			var im := get_viewport().get_texture().get_image()
			var fn := "%s/%s_%s%d_look.jpg" % [out, str(room.get("id")), (tag + "_") if tag != "" else "", k]
			im.save_jpg(fn, 0.9)
			print("VIEWSHOT ", fn)
			k += 1
		get_tree().quit()
		return
	if views != "":
		list = []
		for p in views.split(";", false):
			list.append(Array(p.split(",")))
	var n := 0
	for v in list:
		if v.size() >= 4:
			me.pos = Vector2(float(v[0]), float(v[1]))
			me.yaw = deg_to_rad(float(v[2]))
			me.pitch = deg_to_rad(float(v[3]))
			if v.size() > 4 and "level" in me:
				me.level = int(v[4])
			if me.has_method("_step_clear"):
				me._step_clear()
			if me.has_method("_stand_height"):
				me._stand_height()
		if me.has_method("_place"):
			me._place()
		for i in 10:
			await get_tree().process_frame
		var cam := get_viewport().get_camera_3d()
		var size := get_viewport().get_visible_rect().size
		var across := rad_to_deg(2.0 * atan(tan(deg_to_rad(cam.fov * 0.5)) * size.x / size.y))
		var img := get_viewport().get_texture().get_image()
		var rid := str(room.get("id")) if room.get("id") != null else "room"
		var file := "%s/%s_%s%d_%dx%d_v%d_h%d.jpg" % [out, rid, (tag + "_") if tag != "" else "", n, img.get_width(), img.get_height(), roundi(cam.fov), roundi(across)]
		img.save_jpg(file, 0.9)
		print("VIEWSHOT ", file, "  fov ", snappedf(cam.fov, 0.1), "  across ", snappedf(across, 0.1), "  at ", cam.global_position, " yaw ", snappedf(rad_to_deg(cam.global_rotation.y), 0.1))
		n += 1
	get_tree().quit()
