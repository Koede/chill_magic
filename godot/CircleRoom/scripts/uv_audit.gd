extends Node
## Measures how the pictures lie on every surface of a room as the game draws it (after the room's own scripts have run),
## so a stretched wall or a blurred floor shows as a number and not as a matter of taste. Run without a window:
##   godot --headless --path . res://scenes/uv_audit.tscn -- --rooms=library,study [--out=/tmp/uv.json] [--min=0.3]
##   godot --headless --path . res://scenes/uv_audit.tscn -- --models      (PASS or FAIL: the generated rooms' own UVs)
## For each surface that wears a picture by its own UVs, over its area in square metres:
##   stretch   how much longer the picture is one way than the other (1 is true; over 1.6 shows)
##   density   texels to the metre (about 340 is a 1024 picture across 3 m; under 128 is a blur up close)
##   collapsed the share of the area with no picture width at all (streaks)
## and, whatever it wears, whether it has UVs and whether a normal map has the tangents it needs.

const SETTLE := 20        # frames a room is given to build itself
const Lay := preload("res://scripts/uv_lay.gd")

func _arg(k: String, otherwise := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.get_slice("=", 1)
	return otherwise

func _ready() -> void:
	_run.call_deferred()

# --models: every generated room's model as imported, each piece against the rule of one UV unit to the metre
func _models() -> void:
	var bad := 0
	var all := 0
	for f in DirAccess.get_files_at("res://model/wings"):
		if not f.ends_with(".glb.import"):
			continue
		var scene: Node3D = load("res://model/wings/" + f.trim_suffix(".import")).instantiate()
		add_child(scene)
		var parts := scene.find_children("*", "MeshInstance3D", true, false)
		if parts.any(func(mi): return mi.get_active_material(0) is BaseMaterial3D and mi.get_active_material(0).albedo_texture != null):
			scene.free()      # a room exported from the web game: its pictures are measured as the game draws them
			continue
		for mi: MeshInstance3D in parts:
			for s in mi.mesh.get_surface_count():
				all += 1
				var a := mi.mesh.surface_get_arrays(s)
				var r: Dictionary = Lay.measure(a, mi.global_transform, Vector2(1000, 1000))
				var ok: bool = r.has("stretch") and r.collapsed < 0.02 and r.stretch < 1.5 and r.density > 700.0 and r.density < 1300.0 \
					and a[Mesh.ARRAY_TANGENT] != null
				if not ok:
					bad += 1
					print("  FAIL %s/%s %s" % [f.get_slice(".", 0), mi.name, r])
		scene.free()
	print("%s uv models: %d of %d pieces are laid one unit to the metre" % ["PASS" if bad == 0 else "FAIL", all - bad, all])

func _run() -> void:
	get_tree().current_scene = null      # the circle room changes scenes as it loads, and would take this with it
	if "--models" in OS.get_cmdline_user_args():
		_models()
		get_tree().quit()
		return
	var out := {}
	var least := float(_arg("min", "0.3"))
	for id in _arg("rooms").split(",", false):
		var path := "res://scenes/%s.tscn" % id if ResourceLoader.exists("res://scenes/%s.tscn" % id) else "res://scenes/wings/%s.tscn" % id
		if id == "main":
			path = "res://main.tscn"
		var packed := load(path) as PackedScene
		if packed == null:
			print("uv %s: NO SCENE" % id)
			continue
		var room := packed.instantiate()
		get_tree().root.add_child(room)
		for i in SETTLE:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		while id == "main" and Time.get_ticks_msec() - t0 < 60000:      # the circle room loads behind its card
			room = get_tree().current_scene if get_tree().current_scene != null else room
			if room.find_children("*", "MeshInstance3D", true, false).size() > 500:
				break
			await get_tree().process_frame
		var rows := []
		for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null and mi.is_visible_in_tree():
				for s in mi.mesh.get_surface_count():
					var r := measure(mi, s)
					if not r.is_empty() and r.area >= least and r.area < 1e5:      # (not the sky)
						r.node = str(room.get_path_to(mi))
						rows.append(r)
		out[id] = rows
		_say(id, rows)
		room.queue_free()
		await get_tree().process_frame
	var to := _arg("out")
	if to != "":
		FileAccess.open(to, FileAccess.WRITE).store_string(JSON.stringify(out))
	get_tree().quit()

func _say(id: String, rows: Array) -> void:
	var t := {"area": 0.0, "bare": 0.0, "pictured": 0.0, "stretched": 0.0, "blurred": 0.0, "collapsed": 0.0, "no_tangents": 0}
	for r in rows:
		t.area += r.area
		if not r.uv:
			t.bare += r.area
		if r.normal_map and not r.tangents:
			t.no_tangents += 1
		if r.has("stretch"):
			t.pictured += r.area
			t.collapsed += r.area * r.collapsed
			if r.stretch > 1.6:
				t.stretched += r.area
			if r.density < 128.0:
				t.blurred += r.area
	print("uv %-22s %6.0f m2, no UVs %6.0f, by-UV pictures %6.0f: stretched %5.0f, blurred %5.0f, collapsed %5.1f; %d normal maps without tangents" %
		[id, t.area, t.bare, t.pictured, t.stretched, t.blurred, t.collapsed, t.no_tangents])

static func measure(mi: MeshInstance3D, s: int) -> Dictionary:
	if mi.mesh is ArrayMesh and mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
		return {}
	var a: Array = mi.mesh.surface_get_arrays(s)
	if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_VERTEX].is_empty():
		return {}
	var m := mi.get_active_material(s)
	var b := m as BaseMaterial3D
	var has_uv: bool = a[Mesh.ARRAY_TEX_UV] != null and not a[Mesh.ARRAY_TEX_UV].is_empty()
	var bumped: bool = b != null and b.normal_enabled and b.normal_texture != null and not b.uv1_triplanar
	var laid: bool = has_uv and b != null and not b.uv1_triplanar and (b.albedo_texture != null or bumped)
	var tex: Texture2D = (b.albedo_texture if b.albedo_texture != null else b.normal_texture) if laid else null
	var r := Lay.measure(a, mi.global_transform, Vector2(tex.get_width() * b.uv1_scale.x, tex.get_height() * b.uv1_scale.y) if laid else Vector2.ZERO)
	r.uv = has_uv
	r.tangents = a[Mesh.ARRAY_TANGENT] != null and not a[Mesh.ARRAY_TANGENT].is_empty()
	r.normal_map = bumped
	r.material = m.resource_name if m != null else ""
	r.kind = "none"
	if m is ShaderMaterial and m.shader != null:
		r.kind = "shader " + m.shader.resource_path.get_file()
	elif b != null:
		r.kind = "triplanar" if b.uv1_triplanar else ("picture" if b.albedo_texture != null else "flat")
	if laid:
		r.picture = tex.resource_path.get_file() if tex.resource_path != "" else tex.resource_name
		r.size = [tex.get_width(), tex.get_height()]
		r.scale = [b.uv1_scale.x, b.uv1_scale.y]
	return r
