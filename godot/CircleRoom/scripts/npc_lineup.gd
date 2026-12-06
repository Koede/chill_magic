extends Node
## The VRoid residents side by side, as residents.gd dresses them (arms down, the data's fixes applied), in a plain warm
## room light: godot --path . res://scenes/npc_lineup.tscn -- --out=<folder> [--ids=brandt,ross] [--mats]
## Saves lineup_front.png, lineup_side.png and one face picture per resident (face_<id>.png). --mats prints every
## material name per model (the names a "tint" fix in export_residents.py matches).

const Residents := preload("res://scripts/residents.gd")
var out := "res://shots/lineup"
var ids := []
var figs := {}
var frames := 0
var step := 0
var cam: Camera3D
var plan := []

func _ready() -> void:
	var mats := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--ids="):
			ids = Array(a.trim_prefix("--ids=").split(",", false))
		elif a == "--mats":
			mats = true
	DirAccess.make_dir_recursive_absolute(out)
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/residents.json"))
	var root := Node3D.new()
	add_child(root)
	var x := 0.0
	for rec in data.residents:
		if not ids.is_empty() and not ids.has(rec.id):
			continue
		if not ResourceLoader.exists(rec.model) or rec.get("look") == null:
			continue
		var inst: Node3D = load(rec.model).instantiate()
		Residents.lower_arms(inst)
		Residents.dress(inst, rec)
		root.add_child(inst)
		inst.position = Vector3(x, 0, 0)
		inst.rotation.y = PI                    # VRM faces -Z; turn them to the camera on +Z
		figs[rec.id] = inst
		if mats:
			for m in inst.find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				for s in mi.mesh.get_surface_count():
					var src = mi.mesh.surface_get_material(s)
					print("MAT %s %s/%d %s %s shade=%s cull=%s alpha=%s" % [rec.id, mi.name, s, src.resource_name if src != null else "-", src.get_class() if src != null else "", src.get("shading_mode"), src.get("cull_mode"), src.get("transparency")])
		x += 0.9
	var w := maxf(x - 0.9, 0.0)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w + 6, 8)
	floor_.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.36, 0.3)
	floor_.material_override = fm
	floor_.position = Vector3(w * 0.5, 0, 0)
	root.add_child(floor_)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	root.add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(w * 0.5, 2.2, 3.0)
	fill.omni_range = 12
	fill.light_color = Color(1.0, 0.85, 0.65)
	fill.light_energy = 0.6
	root.add_child(fill)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.18, 0.17)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.5, 0.48)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	cam = Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	cam.current = true
	var span := w + 1.2
	var dist := span * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) * 0.62 + 2.0
	plan.append(["lineup_front", Vector3(w * 0.5, 1.1, dist), Vector3(w * 0.5, 0.92, 0)])
	plan.append(["lineup_side", Vector3(w * 0.5 + dist * 0.55, 1.1, dist * 0.8), Vector3(w * 0.5, 0.92, 0)])
	for id in figs:
		var f: Node3D = figs[id]
		var head := _head(f)
		plan.append(["face_" + id, head + Vector3(0.12, 0.02, 0.62), head + Vector3(0, -0.06, 0)])
		plan.append(["body_" + id, f.position + Vector3(0.6, 1.0, 3.1), f.position + Vector3(0, 0.88, 0)])

func _head(f: Node3D) -> Vector3:
	for s in f.find_children("*", "Skeleton3D", true, false):
		var sk := s as Skeleton3D
		var i := sk.find_bone("J_Bip_C_Head")
		if i >= 0:
			return (sk.global_transform * sk.get_bone_global_pose(i)).origin + Vector3(0, 0.08, 0)
	return f.position + Vector3(0, 1.5, 0)

func _process(_d: float) -> void:
	frames += 1
	if frames == 3:
		if step >= plan.size():
			print("LINEUP done ", step)
			get_tree().quit()
			return
		var p = plan[step]
		cam.fov = 30 if str(p[0]).begins_with("lineup") else (22 if str(p[0]).begins_with("face") else 28)
		cam.position = p[1]
		cam.look_at(p[2], Vector3.UP)
	if frames >= 6:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [out, plan[step][0]])
		step += 1
		frames = 0
