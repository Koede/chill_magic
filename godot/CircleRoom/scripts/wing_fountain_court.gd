extends "res://scripts/court_kit.gd"
## The Fountain Court, where the water goes up (26 Dec 2026). The fountain was a grey post on a drum in a bare stone box.
## Now it falls in eight arcs from the bowl, and from its tip a double thread of drops climbs out of the court instead.
## Gold fish circle among coins, paper boats ride round, a blue-and-gold ring is set in the flags, and wisteria pours
## down the walls.

const POOL := Vector3(6.0, 0.0, 5.5)
var swimmers: Array = []      # [pivot, speed]

func setup(r: Node3D) -> void:
	if not begin(r, 3313):
		return
	_water()
	_pool()
	_ring()
	_wisteria()

func _water() -> void:
	var from: Array[Vector3] = []
	for i in 640:
		from.append(Vector3(POOL.x, 0.0, POOL.z))
	# arcs: out of the bowl's lip and down into the basin
	motes(from, "float a = floor(s * 8.0) / 8.0 * 6.2832 + 0.39; float u = fract(float(INSTANCE_ID) * 0.0137 + TIME * 0.75); float rr = 0.86 + u * 0.55; p = vec3(cos(a) * rr, 1.58 + u * 0.55 - u * u * 1.65, sin(a) * rr); p += vec3(sin(s * 90.0), sin(s * 70.0), cos(s * 90.0)) * 0.018;", 0.024, "a8d8f0", 0.5, 0.75)
	var up: Array[Vector3] = []
	for i in 260:
		up.append(Vector3(POOL.x, 1.95, POOL.z))
	motes(up, "float u = fract(float(INSTANCE_ID) / 260.0 + TIME * 0.045); float a = u * 17.0 + float(INSTANCE_ID % 2) * 3.1416 - TIME * 0.5; float rr = 0.08 + u * u * 1.5; p = vec3(cos(a) * rr, u * 7.0 + sin(s * 60.0) * 0.06, sin(a) * rr); VERTEX *= (1.3 - u) * (0.6 + s);", 0.042, "8cc8ff", 0.65, 1.3)
	lamp(POOL + Vector3(0, 2.7, 0), 5.0, "70b0ff")

func _pool() -> void:
	var coins: Array[Transform3D] = []
	for i in 130:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.4, 1.4)
		coins.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))), POOL + Vector3(cos(a) * rr, 0.532, sin(a) * rr)))
	var coin := CylinderMesh.new()
	coin.top_radius = 0.028
	coin.bottom_radius = 0.028
	coin.height = 0.006
	coin.radial_segments = 9
	_multi(coin, mat("d8ac40", 0.25, 0.9), coins, [])
	for i in 7:
		var pivot := Node3D.new()
		pivot.position = POOL + Vector3(0, 0.55, 0)
		pivot.rotation.y = TAU * i / 7.0
		add_child(pivot)
		var rr := rng.randf_range(0.5, 1.3)
		var orange: String = ["e8701c", "f2a024", "d84418", "f0e4d0"][i % 4]
		var body := ball(0.07, Vector3(rr, 0, 0), mat(orange, 0.35), 1.0, 10)
		body.reparent(pivot, false)
		body.scale = Vector3(0.6, 0.25, 1.9)
		var tail := box(Vector3(0.09, 0.008, 0.09), Vector3(rr, 0, 0.15), mat(orange, 0.35), Vector3(0, PI / 4.0, 0))
		tail.reparent(pivot, false)
		swimmers.append([pivot, rng.randf_range(0.18, 0.5)])
	for i in 2:
		var pivot := Node3D.new()
		pivot.position = POOL + Vector3(0, 0.57, 0)
		pivot.rotation.y = i * PI + 0.4
		add_child(pivot)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bow := Vector3(0, 0.09, -0.22)
		var stern := Vector3(0, 0.09, 0.22)
		var keel := Vector3(0, 0, 0)
		for side in [-0.09, 0.09]:
			for v in [bow, Vector3(side, 0.08, 0), keel, keel, Vector3(side, 0.08, 0), stern, Vector3(0, 0.02, -0.09), Vector3(0, 0.25, 0), Vector3(0, 0.02, 0.09)]:
				st.add_vertex(v)
		st.generate_normals()
		var boat := _mesh(st.commit(), mat("f4f0e4" if i == 0 else "e8c8c0"), Vector3(1.2, 0, 0))
		boat.reparent(pivot, false)
		swimmers.append([pivot, 0.12])

## a ring of small tiles let into the flags round the basin
func _ring() -> void:
	for band in [[2.05, 0.17, 64], [2.27, 0.19, 72], [2.5, 0.17, 80]]:
		var at: Array[Transform3D] = []
		var cols: Array = []
		for i in int(band[2]):
			var a := TAU * i / float(band[2])
			at.append(Transform3D(Basis(Vector3.UP, -a), POOL + Vector3(cos(a) * band[0], 0.008, sin(a) * band[0])))
			var gold: bool = (i % 8 == 0) if band[0] == 2.27 else false
			cols.append(Color("d8a838" if gold else ("1c4a7c" if band[0] == 2.27 else "d8d0b8")).srgb_to_linear())
		var tile := BoxMesh.new()
		tile.size = Vector3(band[1], 0.012, 0.17)
		scatter(tile, at, cols, 0.35)

func _wisteria() -> void:
	var trunk := mat("4a3424")
	var blooms: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	# [start x, z, dx, dz along the wall]: each wall gets one long swag, the corners a twisted stem
	for w in [[0.12, 0.3, 0.0, 3.4], [0.12, 6.0, 0.0, 4.6], [11.88, 0.3, 0.0, 4.2], [11.88, 6.2, 0.0, 4.4], [0.3, 0.12, 5.6, 0.0], [8.2, 0.12, 3.5, 0.0], [0.3, 10.88, 5.8, 0.0], [8.4, 10.88, 3.3, 0.0]]:
		var start := Vector3(w[0], 0.0, w[1])
		var run := Vector3(w[2], 0.0, w[3])
		var inward := Vector3(signf(6.0 - w[0]), 0, 0) if w[2] == 0.0 else Vector3(0, 0, signf(5.5 - w[1]))
		var high := rng.randf_range(5.0, 5.7)
		var climb := PackedVector3Array()
		for k in 14:
			var u := k / 13.0
			climb.append(start + Vector3(0, u * high, 0) + run.normalized() * sin(u * 8.0) * 0.14 + inward * 0.04)
		_limb(climb, 0.11, 0.05, trunk)
		var line := sag(start + Vector3(0, high, 0) + inward * 0.1, start + run + Vector3(0, high - 0.1, 0) + inward * 0.1, 0.35, 21)
		_limb(line, 0.05, 0.015, trunk, 6)
		for p in line:
			for j in 18:
				leaves.append(spin(p + Vector3(rng.randfn(0.0, 0.16), rng.randfn(0.1, 0.14), rng.randfn(0.0, 0.16)), rng.randf_range(0.9, 1.5)))
			for h in 2:
				var head := p + inward * rng.randf_range(0.02, 0.28) + run.normalized() * rng.randf_range(-0.12, 0.12)
				var long := rng.randf_range(0.35, 1.25)
				for j in 46:
					var u := j / 46.0
					var thick := 0.09 * (1.0 - u * 0.85)
					blooms.append(Transform3D(Basis().scaled(Vector3.ONE * (1.25 - u * 0.7)), head + Vector3(rng.randfn(0.0, thick * 0.6), -u * long, rng.randfn(0.0, thick * 0.6))))
	scatter(leaf_mesh(0.17, 0.07), leaves, shades("3c6a30", "7c9a44"))
	scatter(ball_mesh(0.033, 6, 1.2), blooms, shades("6a4ca8", "c8b0f0"), 0.6)

func tick(dt: float) -> void:
	for s in swimmers:
		s[0].rotation.y += dt * s[1]
