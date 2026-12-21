extends RefCounted
## What a choice in Corvain looks like once you have made it (data/corvain.json "mark": {shape, color, text}). Plain meshes
## on the thing's socket, so a stand-in alley shows them and the real one can replace a shape with a model of its own: the
## builder only has to find the Node3D called "Mark_<thing id>" and swap it. build() returns that node and removes any earlier one.

static func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func _label(parent: Node3D, text: String, at: Vector3, size := 0.06) -> void:
	var l := Label3D.new()
	l.text = text
	l.pixel_size = 0.004
	l.font_size = int(size * 400.0)
	l.modulate = Color(0.2, 0.14, 0.1)
	l.width = 480
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.position = at
	parent.add_child(l)

## true when a mark draws nothing (a choice to leave things as they were)
static func empty(m: Dictionary) -> bool:
	return m.is_empty() or str(m.get("text", "")) == "none" or Color.html(str(m.get("color", "#00000000"))).a < 0.01

static func build(socket: Node3D, thing_id: String, m: Dictionary) -> Node3D:
	var old := socket.get_node_or_null("Mark_" + thing_id)
	if old != null:
		socket.remove_child(old)
		old.queue_free()
	if empty(m):
		return null
	var root := Node3D.new()
	root.name = "Mark_" + thing_id
	socket.add_child(root)
	var col := Color.html(str(m.color))
	# no regular defaults (art direction 8): each mark is a little different, the same every load (seed 2207 + its id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("2207:" + thing_id)
	col = col.lightened(rng.randf_range(-0.08, 0.1))
	root.scale = Vector3.ONE * (rng.randf_range(0.88, 1.18) + rng.randf_range(0.0, 0.12))
	root.rotation_degrees.z = rng.randf_range(-3.5, 3.5)
	var wood := _mat(Color(0.45, 0.31, 0.19))
	match str(m.shape):
		"rail":
			_mesh(root, BoxMesh.new(), wood, Vector3.ZERO).scale = Vector3(1.6, 0.08, 0.08)
		"curl":
			var turns := 2 if str(m.get("text", "")) == "double" else 1
			for k in turns:
				var tor := TorusMesh.new()
				tor.inner_radius = 0.05
				tor.outer_radius = 0.12 + 0.05 * k
				_mesh(root, tor, wood, Vector3(0.8 + 0.2 * k, -0.1, 0.0), Vector3(PI / 2.0, 0, 0))
		"scales":
			for r in 3:
				for c in 5:
					var cyl := CylinderMesh.new()
					cyl.top_radius = 0.16
					cyl.bottom_radius = 0.16
					cyl.height = 0.03
					_mesh(root, cyl, _mat(col), Vector3(-0.64 + 0.32 * c + (0.16 if r % 2 == 1 else 0.0), 0.0 - 0.1 * r, 0.0), Vector3(PI / 2.0, 0, 0))
		"sign":
			_mesh(root, BoxMesh.new(), _mat(col), Vector3.ZERO).scale = Vector3(0.9, 0.35, 0.04)
			_label(root, str(m.get("text", "")), Vector3(0, 0, 0.03))
		"windowbox":
			_mesh(root, BoxMesh.new(), wood, Vector3.ZERO).scale = Vector3(0.9, 0.18, 0.2)
			for k in 5:
				var s := SphereMesh.new()
				s.radius = 0.07
				s.height = 0.14
				_mesh(root, s, _mat(col), Vector3(-0.35 + 0.175 * k, 0.16, 0.0))
		"lantern":
			# a jelly lantern: a glass bell with a jellyfish of light drifting in it
			var bell := SphereMesh.new()
			bell.radius = 0.2
			bell.height = 0.4
			var glass := _mat(Color(0.8, 0.9, 1.0, 0.18))
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_mesh(root, bell, glass, Vector3.ZERO)
			var s := SphereMesh.new()
			s.radius = 0.09
			s.height = 0.12
			_mesh(root, s, _mat(col, 3.0), Vector3(0, rng.randf_range(-0.05, 0.06), 0))
			for k in 4 + (2 if col.g > col.r else 0):
				var tail := CylinderMesh.new()
				tail.top_radius = 0.004
				tail.bottom_radius = 0.002
				tail.height = rng.randf_range(0.1, 0.2)
				_mesh(root, tail, _mat(col, 2.0), Vector3(-0.045 + 0.03 * k, -0.12, 0.0), Vector3(0, 0, rng.randf_range(-0.2, 0.2)))
			var light := OmniLight3D.new()
			light.light_color = col
			light.light_energy = 1.4
			light.omni_range = 7.0
			root.add_child(light)
		"awning":
			var stripes := 6
			for k in stripes:
				_mesh(root, BoxMesh.new(), _mat(col if k % 2 == 0 else Color(0.95, 0.93, 0.88)), Vector3(-0.5 + 0.2 * k, 0.0, 0.0)).scale = Vector3(0.2, 0.04, 0.7)
		"charm":
			if str(m.get("text", "")) == "ribbon":
				_mesh(root, BoxMesh.new(), _mat(col), Vector3(0, -0.15, 0)).scale = Vector3(0.05, 0.4, 0.01)
			else:
				for k in 4:
					var s := SphereMesh.new()
					s.radius = 0.035
					s.height = 0.07
					_mesh(root, s, _mat(col), Vector3(0, -0.07 - 0.1 * k, 0))
		"smoke":
			for k in 7:
				var puff := SphereMesh.new()
				puff.radius = 0.1 + 0.035 * k
				puff.height = puff.radius * 1.6
				var pm := _mat(Color(col.r, col.g, col.b, 0.3 - 0.03 * k), 0.8)
				pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				_mesh(root, puff, pm, Vector3(0.05 * k * rng.randf_range(0.5, 1.5), 0.2 * k, 0.0))
			if str(m.get("text", "")) == "sparks":
				for k in 6:
					var sp := SphereMesh.new()
					sp.radius = 0.012
					sp.height = 0.024
					_mesh(root, sp, _mat(Color(1, 0.9, 0.5), 4.0), Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.2, 1.4), rng.randf_range(-0.1, 0.1)))
		"note":
			_mesh(root, BoxMesh.new(), _mat(col), Vector3.ZERO).scale = Vector3(0.28, 0.2, 0.01)
			_label(root, str(m.get("text", "")), Vector3(0, 0, 0.008), 0.03)
	return root
