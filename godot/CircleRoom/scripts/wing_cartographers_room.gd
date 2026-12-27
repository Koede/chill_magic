extends Node
## The Cartographer's own moving things (26 Dec 2026): the globe spins when you set your hand to it, and a map drawer
## slides out of the plan chest with its rolled maps, and shuts the next time. The globe is room_polish's; the drawer is
## built here against the chest's front.

var room: Node3D
var drawer: Node3D
var _open := false
var _shut_x := 0.0
var globe: Node3D

func setup(r: Node3D) -> void:
	room = r
	_globe(Vector3(6.8, 0.0, 1.0))
	_chest()

func used(_i: int, step: Dictionary) -> void:
	match str(step.label):
		"spin the globe":
			var to := globe.rotation.y + TAU * 7.0 + randf() * TAU      # never the same sea twice
			room.create_tween().tween_property(globe, "rotation:y", to, 5.0).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			room.sfx("paper/page_riffle", 0, -12.0, 0.6)
		"open a map drawer":
			_drawer()

func _drawer() -> void:
	if drawer == null:
		_build()
	_open = not _open
	room.sfx("foley/drawer_open", 0, -6.0, 0.8)
	room.create_tween().tween_property(drawer, "position:x", _shut_x + (0.55 if _open else 0.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _build() -> void:
	drawer = Node3D.new()
	_shut_x = 0.56      # its front just proud of the chest's (which stands 0.1 to 0.9)
	drawer.position = Vector3(_shut_x, 0.72, 2.5)
	room.add_child(drawer)
	var oak := Color("6a4a30")
	_box(Vector3(0.04, 0.2, 1.5), Vector3(0.36, 0, 0), oak)
	_box(Vector3(0.03, 0.03, 0.2), Vector3(0.39, 0, 0), Color("c8a050"))
	_box(Vector3(0.68, 0.02, 1.46), Vector3(0.01, -0.08, 0), oak.darkened(0.3))
	for s in [-1.0, 1.0]:
		_box(Vector3(0.7, 0.14, 0.03), Vector3(0.0, -0.02, s * 0.72), oak)
	for k in 7:      # charts rolled and tied, and one spread flat
		var roll := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.032
		cyl.bottom_radius = 0.032
		cyl.height = 0.5 + 0.03 * (k % 3)
		roll.mesh = cyl
		roll.material_override = _mat([Color("e8d9ae"), Color("d8c490"), Color("cbb88a")][k % 3])
		roll.rotation = Vector3(0, 0.08 * (k % 3 - 1), PI / 2)
		roll.position = Vector3(0.0, -0.035, -0.58 + k * 0.12)
		_quiet(roll, drawer)
		_box(Vector3(0.03, 0.068, 0.068), roll.position, Color("8a2e2a"))
	_box(Vector3(0.46, 0.006, 0.36), Vector3(0.02, -0.062, 0.45), Color("efe2bc"))
	for k in 5:      # a coast nobody agrees about
		_box(Vector3(0.05, 0.004, 0.02), Vector3(-0.12 + k * 0.06, -0.057, 0.4 + 0.05 * sin(k * 2.0)), Color("4e7488"))

## a real globe on its stand, in place of the export's box
func _globe(at: Vector3) -> void:
	for n in room.nodes:
		if str(n).begins_with("prop_globe"):
			room.nodes[n].visible = false
	var oak := Color("5a3a24")
	var brass := Color("c8a050")
	_cyl(room, 0.3, 0.34, 0.06, at + Vector3(0, 0.03, 0), oak)
	_cyl(room, 0.05, 0.08, 0.62, at + Vector3(0, 0.37, 0), oak)
	var centre := at + Vector3(0, 1.08, 0)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.385
	torus.outer_radius = 0.41
	ring.mesh = torus
	ring.material_override = _mat(brass)
	ring.position = centre
	ring.rotation = Vector3(PI / 2, 0.5, 0)
	_quiet(ring, room)
	var tilt := Node3D.new()
	tilt.position = centre
	tilt.rotation.z = 0.4
	room.add_child(tilt)
	_cyl(tilt, 0.012, 0.012, 0.82, Vector3.ZERO, brass)
	globe = Node3D.new()
	tilt.add_child(globe)
	_ball(globe, 0.34, Vector3.ZERO, Color("3f6e80"))
	for k in 22:      # lands: low domes, proud of the sea
		var a := k * 2.4
		var el := deg_to_rad([-50, -20, 5, 25, 45, 60, -35, 12][k % 8])
		var r := 0.05 + (k % 4) * 0.022
		_ball(globe, r, Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el)) * (0.352 - r), [Color("c8b078"), Color("8f9a5c"), Color("b89a60")][k % 3])

## drawer fronts and brass pulls down the plan chest, which the export left a bare block
func _chest() -> void:
	for y in [0.2, 0.45]:
		var front := _box(Vector3(0.02, 0.2, 2.45), Vector3(0.91, y, 2.5), Color("7a5232"), room)
		front.name = "chest_front"
		for s in [-0.6, 0.6]:
			_box(Vector3(0.025, 0.025, 0.18), Vector3(0.93, y, 2.5 + s), Color("c8a050"), room)

func _cyl(parent: Node3D, top: float, bottom: float, h: float, at: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = h
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = at
	_quiet(mi, parent)

func _ball(parent: Node3D, r: float, at: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = at
	_quiet(mi, parent)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m

func _box(size: Vector3, at: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(c)
	mi.position = at
	_quiet(mi, parent if parent != null else drawer)
	return mi

func _quiet(mi: MeshInstance3D, parent: Node3D) -> void:
	mi.set_meta("aim_hidden", true)
	mi.set_meta("sight_skip", true)
	parent.add_child(mi)
