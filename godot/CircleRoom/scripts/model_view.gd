extends SceneTree
## Looks at one figure from four sides: godot --path . -s res://scripts/model_view.gd -- --model=res://model/folk/pip.glb --out=<folder>
## Saves front, right, back and left pictures as <out>/<name>_0.png .. _3.png, and prints the mesh count the
## engine sees (a model that did not import draws nothing, and the count shows it).

var frames := 0
var shots := 0
var out := ""
var name_ := ""

func _initialize() -> void:
	var model := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			model = a.substr(8)
		elif a.begins_with("--out="):
			out = a.substr(6)
	name_ = model.get_file().get_basename()
	var root := Node3D.new()
	root.name = "Root"
	get_root().add_child(root)
	var inst: Node3D = load(model).instantiate()
	if OS.get_cmdline_user_args().has("--lower"):
		print("VIEW lower arms: ", load("res://scripts/residents.gd").lower_arms(inst))
	root.add_child(inst)
	var meshes := inst.find_children("*", "MeshInstance3D", true, false)
	for m in meshes:   # the vertex paint is the colour: an unlit-free albedo from COLOR_0
		var mi0 := m as MeshInstance3D
		for s in mi0.mesh.get_surface_count():
			var src = mi0.mesh.surface_get_material(s)
			var mat := StandardMaterial3D.new()
			if src is StandardMaterial3D:
				mat = (src as StandardMaterial3D).duplicate()
			mat.vertex_color_use_as_albedo = true
			mi0.set_surface_override_material(s, mat)
	var tris := 0
	var verts := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var idx = arrays[Mesh.ARRAY_INDEX]
			var v = arrays[Mesh.ARRAY_VERTEX]
			verts += v.size()
			tris += (idx.size() / 3) if idx != null else (v.size() / 3)
	print("VIEW %s: %d mesh instances, %d triangles, %d vertices" % [model, meshes.size(), tris, verts])
	var aabb := AABB()
	for m in meshes:
		var mi := m as MeshInstance3D
		aabb = aabb.merge(mi.transform * mi.get_aabb())
	print("VIEW %s: bounds %s" % [name_, str(aabb)])
	var cam := Camera3D.new()
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.9, 0.88, 0.84)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	root.add_child(env)
	cam.set_meta("aabb", aabb)
	set_meta("cam", cam)
	set_meta("aabb", aabb)

func _process(_delta: float) -> bool:
	frames += 1
	if frames < 4:
		return false
	var aabb: AABB = get_meta("aabb")
	var cam: Camera3D = get_meta("cam")
	var c := aabb.get_center()
	var r := maxf(aabb.get_longest_axis_size(), 0.1) * 1.1   # tight framing: the figure fills the picture
	var yaw := float(shots) * PI / 2.0
	cam.position = c + Vector3(sin(yaw), 0.25, cos(yaw)) * r
	cam.look_at(c, Vector3.UP)
	cam.current = true
	if frames < 6:
		return false
	if out != "":
		var img := get_root().get_texture().get_image()
		img.save_png("%s/%s_%d.png" % [out, name_, shots])
	shots += 1
	frames = 0
	if shots >= 4:
		quit()
	return false
