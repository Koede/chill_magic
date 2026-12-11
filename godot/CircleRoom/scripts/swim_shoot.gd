extends Node3D
## Model shoot of the bath swimwear: godot --path . res://scenes/swim_shoot.tscn -- [--out=<folder>] [--tag=name] [--wet]
## Each figure stands in a plain studio, a lit backdrop and three lights, and is shot from the front, three-quarters, side
## and back, close enough to see the weave and the seams. No water, no room: only the cloth on the body.
const WHO := [["elenwe", 1.83, 0], ["juniper", 0.0, 1], ["wynn", 1.72, 2]]
var out := "res://shots/swim"
var tag := "swim"
var wet := false
var only := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
		if a == "--wet": wet = true
	DirAccess.make_dir_recursive_absolute(out)
	_studio()
	await get_tree().process_frame
	for w in WHO:
		if only != "" and only != w[0]:
			continue
		var fig := _dress(w[0], w[1])
		if fig == null:
			continue
		add_child(fig)
		await get_tree().create_timer(0.6).timeout
		for v in [["front", 180.0], ["three", 142.0], ["side", 90.0], ["back", 0.0]]:
			await _shot(fig, "%s/%s_%s_%s.png" % [out, tag, w[0], v[0]], v[1], 1.0)
		for v in [["top_front", 180.0], ["top_back", 0.0], ["bottom_front", 180.0], ["bottom_back", 0.0]]:
			await _shot(fig, "%s/%s_%s_%s_close.png" % [out, tag, w[0], v[0]], v[1], 0.42 if v[0].begins_with("top") else 0.30, 1.22 if v[0].begins_with("top") else 0.92)
		fig.queue_free()
		await get_tree().process_frame
	get_tree().quit()

func _dress(who: String, height: float) -> Node3D:
	var f: Node3D
	if who == "juniper":
		f = load("res://model/Juniper.glb").instantiate()
		if not Folk.wear_juniper_suit(f):
			return null
		var skel := Folk._find_skel(f)
		var anim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_anim.json"))
		var fig: Dictionary = anim.figures.elenwe
		for i in skel.get_bone_count():
			var at: int = fig.bones.find(skel.get_bone_name(i))
			if at >= 0:
				var q: Array = fig.poses.stand[at]
				skel.set_bone_pose_rotation(i, Quaternion(q[0], q[1], q[2], q[3]).normalized())
		var lowest := 9.0
		for nm in ["J_Bip_L_Foot", "J_Bip_R_Foot", "J_Bip_L_ToeBase", "J_Bip_R_ToeBase"]:
			var fi := skel.find_bone(nm)
			if fi >= 0:
				lowest = minf(lowest, skel.get_bone_global_pose(fi).origin.y)
		f.position = Vector3(0, -lowest + 0.03, 0)
	else:
		f = Folk.load_folk(who, height)
		if f == null:
			return null
		if who == "elenwe":
			Folk.wear_swimsuit(f, false, Folk.HALTER, false, Folk.STYLE_HALTER_SET)
		else:
			Folk.wear_towel(f)
	if wet:
		for m in f.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var mats: Array = [mi.material_override]
			if mi.mesh != null:
				for k in mi.mesh.get_surface_count():
					mats.append(mi.mesh.surface_get_material(k))
			for mat in mats:
				if mat is ShaderMaterial:
					mat.set_shader_parameter("damp", 1.0)
	return f

var cam: Camera3D
func _shot(fig: Node3D, path: String, yaw_deg: float, span: float, centre_y := 0.93) -> void:
	fig.rotation.y = deg_to_rad(yaw_deg)
	var dist := 1.0 + span * 2.2
	cam.fov = 34
	cam.position = Vector3(0, centre_y, dist)
	cam.look_at(Vector3(0, centre_y, 0), Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)

func _studio() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.17, 0.18, 0.2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.62, 0.66)
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.3
	key.light_color = Color(1.0, 0.94, 0.86)
	key.rotation_degrees = Vector3(-30, 28, 0)
	key.shadow_enabled = true
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.45
	fill.light_color = Color(0.8, 0.88, 1.0)
	fill.rotation_degrees = Vector3(-10, -60, 0)
	add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.light_energy = 1.0
	rim.rotation_degrees = Vector3(-20, 160, 0)
	add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor_mesh.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.3, 0.3, 0.32)
	fm.roughness = 0.9
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	cam = Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	cam.current = true
