extends Node
## Pictures of the bath swimwear in the running bath scene, lit and in the water: godot --path . res://scenes/swim_bath_shoot.tscn -- [--out=<folder>] [--tag=name] [--only=elenwe|juniper|wynn] [--ring]
## It loads the Lantern Bath exactly as the game does and drives the bath's own camera (its first-person eye) to each view.
var out := "res://shots/swim"
var tag := "bath"
var only := ""
var ring := false      # one figure from eight sides, to find where a camera has a clear view
var bath: Node3D

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
		if a == "--ring": ring = true
	DirAccess.make_dir_recursive_absolute(out)
	bath = load("res://scenes/bath.tscn").instantiate()
	add_child(bath)
	await get_tree().create_timer(4.0).timeout
	bath.cam.fov = 40
	var who := [["elenwe", bath.folk["elenwe"], 1.25, 0.0], ["juniper", bath.juniper_fig, 0.22, 0.0], ["wynn", bath.folk["second"], 1.2, 0.0]]
	for w in who:
		var f: Node3D = w[1]
		if f == null or (only != "" and only != w[0]):
			continue
		for o in who:
			if o[1] != null:
				o[1].visible = o[1] == f      # the others stand aside for the picture
		var base := f.global_position
		var fwd := -f.global_basis.z.normalized()
		var views := [["front", 2.6, 0.0, 0.35], ["three", 2.6, 38.0, 0.35], ["side", 2.6, 85.0, 0.35], ["back", 2.6, 180.0, 0.35], ["close", 1.5, 20.0, 0.3]]
		if ring:
			views = []
			for k in 8:
				views.append(["r%d" % k, 1.9, 45.0 * k, 0.3])
		for v in views:
			var dir: Vector3 = fwd.rotated(Vector3.UP, deg_to_rad(float(v[2])))
			var eye_at: Vector3 = base + dir * float(v[1])
			var sk0 := Folk._find_skel(f)
			var neck: Vector3 = sk0.global_transform * sk0.get_bone_global_pose(sk0.find_bone("J_Bip_C_Neck")).origin
			var aim_y: float = neck.y - 0.17      # her chest, wherever she stands in the tub
			eye_at.y = aim_y + 0.1
			var look: Vector3 = Vector3(neck.x, aim_y, neck.z)
			if v[0] == "close":
				look.y += 0.1
			await _view(eye_at, look)
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [out, tag, w[0], v[0]])
	get_tree().quit()

func _view(eye_at: Vector3, look: Vector3) -> void:
	bath.set_process(false)      # the bath's own walking and looking would put the eye back where it was
	bath.set_physics_process(false)
	bath.cam.look_at_from_position(eye_at, look, Vector3.UP)
	for i in 3:
		await get_tree().process_frame
