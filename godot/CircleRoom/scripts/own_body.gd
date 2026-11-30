extends Node3D
## Your own body, sitting cross-legged on your cushion for spin the bottle, so that looking down you are there too.
## It is the bath's player body (model/folk/player-body.glb), posed with scripts/bath_body.gd's own bone helpers,
## and dressed: a long-sleeved jumper, trousers and socks, solid and opaque, painted onto the mesh from each point's
## place on the standing figure. Only your hands are bare; the head is folded away, as in the bath.

const JUMPER := Color(0.24, 0.34, 0.42)
const TROUSERS := Color(0.29, 0.22, 0.19)
const SOCKS := Color(0.55, 0.42, 0.3)
const THICK := 0.007             # how far the cloth stands off the body
const HIP_HEIGHT := 0.27         # your hips above the floor, on the cushion
const BEHIND := 0.1              # and behind your eyes

var body: BathBody

func setup(room: Node3D) -> void:
	body = BathBody.new()
	add_child(body)
	body.setup(room)
	body.set_process(false)       # nothing of the bath's drives it here
	if not body.ready_ok:
		return
	body.wrap.free()             # the bath's linen: here you are dressed
	for m: MeshInstance3D in body.root.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is ArrayMesh:
			_dress(m)
	visible = false

func _dress(m: MeshInstance3D) -> void:
	var skel := body.skel
	var wrist := absf(skel.get_bone_global_rest(body._bone("L_Hand")).origin.x)
	var waist := skel.get_bone_global_rest(body._bone("C_Spine")).origin.y + 0.03
	var ankle := skel.get_bone_global_rest(body._bone("L_Foot")).origin.y + 0.03
	var mesh := ArrayMesh.new()
	var texture: Texture2D = null
	for s in m.mesh.get_surface_count():
		var arrays: Array = m.mesh.surface_get_arrays(s)
		var old: Material = m.get_active_material(s)
		if old is BaseMaterial3D:
			texture = old.albedo_texture
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours := PackedColorArray()
		colours.resize(points.size())
		for i in points.size():
			var p := points[i]
			var c := Color(0, 0, 0, 0)      # bare: the skin shows
			if absf(p.x) < wrist - 0.01 or p.y < waist:
				c = SOCKS if p.y < ankle else (TROUSERS if p.y < waist else JUMPER)
				points[i] = p + normals[i] * THICK
			colours[i] = c
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = colours
		var flags: int = m.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		var dressed := ShaderMaterial.new()
		dressed.shader = load("res://shaders/dressed.gdshader")
		dressed.set_shader_parameter("skin", texture)
		mesh.surface_set_material(s, dressed)
	m.mesh = mesh
	for s in mesh.get_surface_count():
		m.set_surface_override_material(s, null)

# sit at `at` on the floor, facing `yaw` (as the camera's yaw)
func sit(at: Vector2, yaw: float, floor_y: float) -> void:
	if not body.ready_ok:
		return
	var back := Vector2(sin(yaw), cos(yaw))
	var p := at + back * BEHIND
	body.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, floor_y + HIP_HEIGHT - body._hip_y, p.y))
	body._reset()
	body._rot_rest("C_Spine", Vector3.RIGHT, -0.06)
	for sd in ["L", "R"]:
		var x := signf(body.skel.get_bone_global_rest(body._bone(sd + "_UpperLeg")).origin.x)
		body._aim(sd + "_UpperLeg", sd + "_LowerLeg", Vector3(x * 0.62, -0.1, -0.78))
		body._aim(sd + "_LowerLeg", sd + "_Foot", Vector3(-x * 0.9, -0.12, 0.28 + x * 0.12))
		var ax := signf(body.skel.get_bone_global_rest(body._bone(sd + "_UpperArm")).origin.x)
		body._aim(sd + "_UpperArm", sd + "_LowerArm", Vector3(ax * 0.3, -1.0, -0.15))
		body._aim(sd + "_LowerArm", sd + "_Hand", Vector3(-ax * 0.25, -0.5, -0.85))
	body.visible = true
	visible = true

func leave() -> void:
	visible = false
	if body != null:
		body.visible = false
