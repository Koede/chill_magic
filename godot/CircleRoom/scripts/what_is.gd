extends Node
## What am I looking at? A dev tool for any room (started by debug_film.gd): a camera anywhere, a picture, the pieces it
## sees by name, and what the view costs to draw.
##   godot --path . [scene] --resolution 800x450 -- "--whatis=x,y,z,tx,ty,tz[,fov];..." [--out=<folder>] [--tag=name]
##         [--wait=3] [--names=0] [--kind=night]    kind: day, night, rain or storm (a castle room's own mood that fits)
## Each view looks from x,y,z at tx,ty,tz. A grid of rays then names the nearest piece under it: how many rays met it,
## its path, where, its size and its material. The last line is draws, triangles and lights.
const COLS := 16
const ROWS := 9

func _ready() -> void:
	var out := "res://shots/whatis"
	var tag := "view"
	var views := ""
	var wait := 3.0
	var names := true
	var kind := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--whatis="):
			views = a.trim_prefix("--whatis=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
		elif a.begins_with("--wait="):
			wait = float(a.trim_prefix("--wait="))
		elif a.begins_with("--kind="):
			kind = a.trim_prefix("--kind=")
		elif a == "--names=0":
			names = false
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(wait).timeout
	var room: Node = get_tree().current_scene
	if kind != "" and room.has_method("set_mood"):
		var shots = load("res://scripts/visual_shots.gd").new()
		shots.room = room
		print("WHATIS mood ", shots._mood(kind))
		shots.free()
	for c in room.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.far = 400.0
	add_child(cam)
	var n := 0
	for v in views.split(";", false):
		var f := v.split(",")
		var at := Vector3(float(f[0]), float(f[1]), float(f[2]))
		var to := Vector3(float(f[3]), float(f[4]), float(f[5]))
		cam.fov = float(f[6]) if f.size() > 6 else 68.0
		cam.global_position = at
		cam.look_at(to, Vector3.UP if absf((to - at).normalized().y) < 0.95 else Vector3(0, 0, -1))
		cam.make_current()
		for i in 6:
			await get_tree().process_frame
		var file := "%s/%s_%d.png" % [out, tag, n]
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(file)
		print("WHATIS %d %s  draws %d, triangles %dk, lights %d" % [n, file, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			room.find_children("*", "Light3D", true, false).filter(func(l): return l.is_visible_in_tree() and l.light_energy > 0.001).size()])
		if names:
			_name(room, cam)
		n += 1
	print("WHATIS done")
	get_tree().quit()

func _name(room: Node, cam: Camera3D) -> void:
	var size := get_viewport().get_visible_rect().size
	var rays := []
	for y in ROWS:
		for x in COLS:
			var s := Vector2((x + 0.5) / COLS * size.x, (y + 0.5) / ROWS * size.y)
			rays.append([cam.project_ray_normal(s), 1e9, null, Vector3(), Vector2i(x, y)])
	var from := cam.global_position
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var inv: Transform3D = mi.global_transform.affine_inverse()
		var box: AABB = mi.get_aabb().grow(0.001)
		var tm: TriangleMesh = null
		for r in rays:
			var a: Vector3 = inv * from
			var d: Vector3 = inv.basis * r[0]
			if not box.has_point(a) and box.intersects_ray(a, d) == null:
				continue
			if tm == null:
				tm = mi.mesh.generate_triangle_mesh()
				if tm == null:
					break
			var h := tm.intersect_ray(a, d.normalized())
			if h.is_empty():
				continue
			var p: Vector3 = mi.global_transform * h.position
			var far := from.distance_to(p)
			if far < r[1]:
				r[1] = far
				r[2] = mi
				r[3] = p
	var seen := {}
	for r in rays:
		if r[2] == null:
			continue
		if not seen.has(r[2]):
			seen[r[2]] = {"n": 0, "at": r[3], "cell": r[4], "far": r[1]}
		seen[r[2]].n += 1
	var order := seen.keys()
	order.sort_custom(func(a, b): return seen[a].n > seen[b].n)
	for mi in order.slice(0, 16):
		var s: Dictionary = seen[mi]
		var m: Material = mi.get_active_material(0)
		var how := ""
		if m is BaseMaterial3D:
			how = "%s%s rough %.2f metal %.2f" % [m.albedo_color.to_html(false), " +tex" if m.albedo_texture != null else "", m.roughness, m.metallic]
		elif m is ShaderMaterial and m.shader != null:
			how = m.shader.resource_path.get_file()
		var b: AABB = mi.global_transform * mi.get_aabb()
		print("  %3d  cell %d,%d  %s  hit %.2f,%.2f,%.2f  box %.2f,%.2f,%.2f size %.2f,%.2f,%.2f  %s" % [s.n, s.cell.x, s.cell.y, str(room.get_path_to(mi)).right(60),
			s.at.x, s.at.y, s.at.z, b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z, how])
