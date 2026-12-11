extends SceneTree
## The landmarks over the courts (scripts/landmarks.gd), checked and pictured.
##
## Placement, headless:  godot --headless --path . -s res://scripts/landmarks_check.gd
##   every open-sky room gets the tower and something else, every landmark stands clear of the room's walls, nothing
##   casts a shadow or is seen by sight.gd, and one court loads with them and follows its sky to night.
## Pictures, in a window: godot --path . -s res://scripts/landmarks_check.gd -- --shots --room=<id> --out=<dir>
##   --looks="x,z,yaw,pitch;..." [--moods=time_day,time_moon]   (yaw radians, 0 looks to -z, -pi/2 to +x)

var Castle: GDScript      # loaded once the autoloads are up (castle.gd needs them)
var Landmarks: GDScript

var bad := 0

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	if not good:
		bad += 1

func _initialize() -> void:
	Castle = load("res://scripts/castle.gd")
	Landmarks = load("res://scripts/landmarks.gd")
	var a := OS.get_cmdline_user_args()
	if "--shots" in a:
		_shots.call_deferred(a)
	else:
		_placement.call_deferred()

func _open_sky(id: String) -> bool:
	var f := "res://model/wings/%s.json" % id
	if not FileAccess.file_exists(f):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(f))
	return d is Dictionary and d.get("start", {}).has("sky")

func _placement() -> void:
	var rooms: Dictionary = Castle.layout().rooms
	var n := 0
	for id in rooms:
		if not _open_sky(id):
			continue
		n += 1
		var l: Node3D = Landmarks.new()
		root.add_child(l)
		l.build(id)
		var names: Array = l.built.map(func(b): return b[0])
		print("%s: %s  (not here: %s)" % [id, ", ".join(names), l.skipped])
		ok("%s sees the tower" % id, "great-stair" in names)
		ok("%s sees something else too" % id, names.size() >= 2, names)
		var r: Dictionary = rooms[id]
		var mine := [r.at[0] - Landmarks.MARGIN + 0.01, r.at[2] - Landmarks.MARGIN + 0.01, r.at[0] + r.size[0] + Landmarks.MARGIN - 0.01, r.at[2] + r.size[2] + Landmarks.MARGIN - 0.01]
		for b in l.built:
			var q: Array = b[1]
			var clear: bool = q[2] <= mine[0] or q[0] >= mine[2] or q[3] <= mine[1] or q[1] >= mine[3]
			ok("%s: %s clear of its walls" % [id, b[0]], clear, q)
		# every mesh: none in the room's own space, none with a shadow, all hidden from sight.gd
		var inside := 0
		var shadows := 0
		var seen := 0
		for mi: GeometryInstance3D in l.find_children("*", "GeometryInstance3D", true, false):
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadows += 1
			if not mi.has_meta("sight_skip"):
				seen += 1
			var room_box := AABB(Vector3(-0.3, -1.0, -0.3), Vector3(r.size[0] + 0.6, r.size[1] + 2.0, r.size[2] + 0.6))
			if mi is MeshInstance3D and mi.mesh is QuadMesh:      # a glow or a puff facing you: where it hangs
				inside += 1 if room_box.grow(1.0).has_point(mi.position) else 0
			elif mi is MeshInstance3D:      # a merged mesh's box can span the room; test its faces instead
				inside += _faces_in(mi, room_box).size()
		ok("%s: no landmark face inside the room or its walls" % id, inside == 0, inside)
		ok("%s: nothing casts a shadow" % id, shadows == 0, shadows)
		ok("%s: all hidden from sight.gd" % id, seen == 0, seen)
		l.queue_free()
	ok("open-sky rooms found", n >= 11, n)
	_merging()
	await _live("fountain-court")
	print("LANDMARKS CHECK DONE, failures: %d" % bad)
	quit(1 if bad > 0 else 0)

## castle.json may say where a landmark is in more than one way (B1's "landmarks", the stair team's "stair")
func _merging() -> void:
	var l: Node3D = Landmarks.new()
	var t: Dictionary = Landmarks.FALLBACK["great-stair"].duplicate(true)
	l._merge(t, {"centre": [-6.0, 0.0, 3.0], "outer_radius": 5.0, "top": 40})
	ok("a stair given by its centre", t.c == [-6.0, 3.0] and t.r == 5.0 and t.top == 40.0, t)
	t = Landmarks.FALLBACK["great-stair"].duplicate(true)
	l._merge(t, {"at": [-11.0, 0.0, -2.0], "size": [10.0, 36.0, 10.0]})
	ok("a stair given by its corner and size", t.c == [-6.0, 3.0] and t.r == 5.0 and not t.has("box"), t)
	t = Landmarks.FALLBACK["gull-turret"].duplicate(true)
	l._merge(t, {"at": [36.0, 7.6, 2.0], "size": [4.0, 3.4, 4.0]})
	ok("a turret given by its corner and size", t.box == [36.0, 2.0, 40.0, 6.0] and t.c == [38.0, 4.0] and t.floor == 7.6, t)
	l.free()

## the faces of a mesh that come into a box (a landmark's must never reach the room)
func _faces_in(mi: MeshInstance3D, box: AABB) -> Array:
	var out := []
	var f := mi.mesh.get_faces()
	for i in range(0, f.size(), 3):
		var t := AABB(f[i], Vector3.ZERO).expand(f[i + 1]).expand(f[i + 2])
		if t.intersects(box):
			out.append(i)
	return out

## a court loaded as you would find it: the landmarks there, and following its sky from day to night
func _live(id: String) -> void:
	change_scene_to_file("res://scenes/wings/%s.tscn" % id)
	for i in 30:
		await process_frame
	var r = current_scene
	while r == null or not r.is_node_ready() or r.get("player") == null:
		await process_frame
		r = current_scene
	var l = r.get_node_or_null("Landmarks")
	ok("%s loads with its landmarks" % id, l != null and l.built.size() >= 2, l.built.map(func(b): return b[0]) if l != null else "none")
	if l == null:
		return
	var day := _mood(r, "time_day")
	var dark := _mood(r, "time_moon")
	r.set_mood(day, true)
	for i in 40:
		await process_frame
	var n_day: float = l.night
	r.set_mood(dark, true)
	await create_timer(3.0).timeout
	var n_dark: float = l.night
	ok("%s: day reads as day" % id, n_day < 0.2, n_day)
	ok("%s: the moon's hour reads as night" % id, n_dark > 0.8, n_dark)

func _mood(r, want: String) -> int:
	for i in r.data.moods.size():
		if str(r.data.moods[i].id) == want:
			return i
	return 0

func _shots(args: PackedStringArray) -> void:
	var room := "fountain-court"
	var out := "/tmp/landmark_shots"
	var looks := "6,5,0,0"
	var moods := "time_day"
	for a in args:
		if a.begins_with("--room="):
			room = a.trim_prefix("--room=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--looks="):
			looks = a.trim_prefix("--looks=")
		elif a.begins_with("--moods="):
			moods = a.trim_prefix("--moods=")
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file("res://scenes/wings/%s.tscn" % room)
	for i in 60:
		await process_frame
	var r = current_scene
	while r == null or not r.is_node_ready() or r.get("player") == null:
		await process_frame
		r = current_scene
	await create_timer(2.0).timeout
	for mood in moods.split(",", false):
		r.set_mood(_mood(r, mood), true)
		await create_timer(2.5).timeout      # the landmarks ease to the new sky
		var n := 0
		for l in looks.split(";", false):
			var p := l.split(",")
			var me = r.player
			me.pos = Vector2(float(p[0]), float(p[1]))
			me.yaw = float(p[2])
			me.pitch = float(p[3])
			me._stand_height()
			me._place()
			for i in 12:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, room, mood, n])
			n += 1
	print("shots done")
	quit()
