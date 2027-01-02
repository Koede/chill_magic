extends Node
## What am I looking at? A dev tool for any room (started by debug_film.gd): a camera anywhere, a picture, the pieces it
## sees by name, and what the view costs to draw.
##   godot --path . [scene] --resolution 800x450 -- "--whatis=x,y,z,tx,ty,tz[,fov];..." [--out=<folder>] [--tag=name]
##         [--wait=3] [--names=0] [--kind=night]    kind: day, night, rain or storm (a castle room's own mood that fits)
##         [--lights]                               list every light that is lit
##         [--boxes=mantel|table]                   list the pieces whose path matches, with their boxes
##         [--heavy]                                what the room is made of: pieces and triangles, by where they come from
##         [--tries="1,0.8,1;0.5,1.4,0.6"]    each view again with these "lamps", "falloff" and "bounce" (data/rhythm.json)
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
	var tries := []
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
		elif a.begins_with("--tries="):
			tries = Array(a.trim_prefix("--tries=").split(";", false))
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
	if "--lights" in OS.get_cmdline_user_args():      # every light that is lit, and the bounced light
		var world: Environment = get_viewport().find_world_3d().environment
		if world != null:
			print("WHATIS ambient %s x %.2f, exposure %.2f, white %.1f" % [world.ambient_light_color, world.ambient_light_energy, world.tonemap_exposure, world.tonemap_white])
		for l in room.find_children("*", "Light3D", true, false):
			if l.is_visible_in_tree() and l.light_energy > 0.001:
				print("  WHATIS light %s %s at %.1f,%.1f,%.1f energy %.2f %s range %s falloff %s shadow %s" % [l.get_class(), str(room.get_path_to(l)).right(50), l.global_position.x, l.global_position.y, l.global_position.z,
					l.light_energy, l.light_color.to_html(false), l.get("omni_range") if l is OmniLight3D else l.get("spot_range"), l.get("omni_attenuation") if l is OmniLight3D else l.get("spot_attenuation"), l.shadow_enabled])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--boxes="):
			var re := RegEx.create_from_string("(?i)" + a.trim_prefix("--boxes="))
			for g in room.find_children("*", "GeometryInstance3D", true, false):
				var path := str(room.get_path_to(g))
				if g.is_visible_in_tree() and re.search(path) != null:
					var b: AABB = g.global_transform * g.get_aabb()
					var skin: Material = g.get_active_material(0) if g is MeshInstance3D and g.mesh != null and g.mesh.get_surface_count() > 0 else null
					print("  WHATIS box %s  %.2f..%.2f, %.2f..%.2f, %.2f..%.2f  %s %s" % [path.right(60), b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z,
						g.mesh.get_class() if g is MeshInstance3D and g.mesh != null else g.get_class(), skin.resource_name if skin != null else ""])
	if "--heavy" in OS.get_cmdline_user_args():
		var by := {}
		var big := []
		var lamps := room.find_children("*", "OmniLight3D", true, false) + room.find_children("*", "SpotLight3D", true, false)
		print("  WHATIS lamps %s: %d of %d burn, %d windows, sky %s" % [room.name, lamps.filter(func(l): return l.light_energy > 0.02 and l.is_visible_in_tree()).size(), lamps.size(),
			room.windows.size() if room.get("windows") is Array else -1, room.get("court_sky") != null])
		for g in room.find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree() or g.has_meta("joined_up"):
				continue
			var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null)
			if mesh == null:
				continue
			var tris := 0
			for s in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			if g is MultiMeshInstance3D:
				tris *= g.multimesh.instance_count
			var made := " made" if mesh is PrimitiveMesh else (" file" if mesh.resource_path != "" else " built")
			var top := str(room.get_path_to(g)).get_slice("/", 0) + made + ("/shadow" if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "/none")
			if not by.has(top):
				by[top] = [0, 0]
			by[top][0] += mesh.get_surface_count()
			by[top][1] += tris
			big.append([tris, str(room.get_path_to(g)).right(70), mesh.get_class()])
		var tops := by.keys()
		tops.sort_custom(func(a, b): return by[a][0] > by[b][0])
		for k in tops.slice(0, 14):
			print("  WHATIS heavy %s: %d pieces, %dk triangles" % [k, by[k][0], by[k][1] / 1000])
		big.sort_custom(func(a, b): return a[0] > b[0])
		for b in big.slice(0, 10):
			print("  WHATIS big %dk %s %s" % [b[0] / 1000, b[1], b[2]])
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
		for t in tries.size():
			await _try(room, tries[t].split(","), "%s/%s_%d_try%d.png" % [out, tag, n, t])
		n += 1
	print("WHATIS done")
	get_tree().quit()

# the same view as data/rhythm.json would make it with other "lamps", "falloff" and "bounce" for this room
func _try(room: Node, t: PackedStringArray, file: String) -> void:
	var rhythm := room.get_node_or_null("Rhythm")
	if rhythm == null:
		print("WHATIS nothing to try: no lamps here follow the clock")
		return
	var was: Dictionary = rhythm.plan.duplicate()
	rhythm.plan.lamps = float(t[0])
	rhythm.plan.bounce = float(t[2])
	var fell := []
	for c in rhythm.candles:
		if c.l is OmniLight3D:
			fell.append([c.l, c.l.omni_attenuation])
			c.l.omni_attenuation = float(t[1])
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
	print("WHATIS try ", ",".join(t), " ", file)
	for f in fell:
		f[0].omni_attenuation = f[1]
	rhythm.plan = was
	for i in 3:
		await get_tree().process_frame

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
