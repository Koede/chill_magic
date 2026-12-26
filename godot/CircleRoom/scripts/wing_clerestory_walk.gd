extends "res://scripts/court_kit.gd"
## The Clerestory Walk, under the rafters (26 Dec 2026). It was a long blank stone slot. It is the castle's roof space,
## so now trusses march down it, two children's lost things sit on narrow ledges, paper stars and bunches hang from the
## ties, bats sleep in the dark corners and dust turns in the light from the little windows.

const DEEP := 1.6

func setup(r: Node3D) -> void:
	indoors = true
	if not begin(r, 1905):
		return
	var oak := mat("4a2e1a", 0.9)
	var x := 1.2
	var n := 0
	while x < 25.4:
		if absf(x - 13.0) > 0.9:      # the ladder to the Owl Loft
			box(Vector3(0.16, 0.14, DEEP), Vector3(x, 2.46, DEEP / 2.0), oak)
			for side in [0.0, 1.0]:
				var z: float = side * DEEP
				var inward := 0.06 if side == 0.0 else -0.06
				box(Vector3(0.14, 2.4, 0.09), Vector3(x, 1.2, z + inward * 0.7), oak)
				rod(Vector3(x, 1.8, z + inward * 1.5), Vector3(x, 2.42, z + inward * 8.0), 0.05, oak, 6)
		if n % 2 == 0:
			_bats(Vector3(x + 0.2, 2.36, 0.22 if n % 4 == 0 else DEEP - 0.22))
		else:
			_star(Vector3(x, 2.1 + rng.randf_range(-0.05, 0.1), 0.35 + rng.randf() * 0.9))
		x += 1.6
		n += 1
	# ledges between the posts, clear of the windows and lamps
	for spot in [[2.0, 0], [6.0, 1], [7.6, 0], [11.4, 1], [12.0, 0], [14.6, 1], [15.0, 0], [18.8, 1], [19.2, 0], [24.4, 0], [24.6, 1]]:
		_ledge(spot[0], spot[1])
	var from: Array[Vector3] = []
	for i in 420:
		from.append(Vector3(rng.randf_range(0.5, 25.5), rng.randf_range(0.5, 2.3), rng.randf_range(0.2, 1.4)))
	motes(from, "float a = TIME * 0.15 + s * 40.0; p = vec3(sin(a) * 0.2, sin(a * 1.6 + s * 9.0) * 0.15, cos(a * 1.3) * 0.12);", 0.006, "ffe0a8", 0.7, 0.7)

func _bats(at: Vector3) -> void:
	var fur := mat("1c1418")
	for i in rng.randi_range(2, 4):
		var p := at + Vector3(i * 0.09, 0, rng.randf_range(-0.05, 0.05))
		ball(0.035, p + Vector3(0, -0.04, 0), fur, 1.6, 8)
		for side in [-1.0, 1.0]:
			box(Vector3(0.022, 0.1, 0.006), p + Vector3(side * 0.035, -0.045, 0), fur, Vector3(0, 0, side * 0.16))
			box(Vector3(0.012, 0.028, 0.008), p + Vector3(side * 0.018, -0.105, 0), fur)

func _star(at: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.RIGHT)
	for i in 10:
		for v in [[0, 0.0], [i, 0.15 if i % 2 == 0 else 0.065], [i + 1, 0.15 if (i + 1) % 2 == 0 else 0.065]]:
			var a: float = TAU * v[0] / 10.0
			st.add_vertex(Vector3(0, cos(a) * v[1], sin(a) * v[1]))
	var tint: String = ["f0c050", "e87858", "88b8d8", "d8d0b0"][rng.randi() % 4]
	_mesh(st.commit(), glow(tint, 0.55, 0.55), at).rotation.y = rng.randf_range(-0.5, 0.5)
	rod(at + Vector3(0, 0.14, 0), Vector3(at.x, 2.42, at.z), 0.003, mat("8a7450"), 3)

func _ledge(x: float, side: int) -> void:
	var z := 0.09 if side == 0 else DEEP - 0.09
	var y := 1.05 + rng.randf() * 0.25
	box(Vector3(0.95, 0.04, 0.17), Vector3(x, y, z), mat("5a3820"))
	for dx in [-0.38, 0.38]:
		box(Vector3(0.03, 0.14, 0.12), Vector3(x + dx, y - 0.09, z), mat("2a2018"))
	var at := x - 0.42
	while at < x + 0.36:
		var w := 0.1
		match rng.randi() % 5:
			0:      # a few books
				for i in rng.randi_range(3, 6):
					var h := rng.randf_range(0.13, 0.22)
					box(Vector3(0.028, h, 0.12), Vector3(at + i * 0.032, y + h / 2.0 + 0.02, z), mat(["7a2c24", "24486c", "3c5c34", "a87c2c", "4c2c5c"][rng.randi() % 5]))
					w = (i + 1) * 0.032
			1:      # a bottle
				var c: String = ["2c7c6c", "4c6cac", "8c4c2c"][rng.randi() % 3]
				cyl(0.045, 0.045, 0.14, Vector3(at + 0.05, y + 0.09, z), mat(c, 0.15), 10)
				cyl(0.016, 0.016, 0.07, Vector3(at + 0.05, y + 0.195, z), mat(c, 0.15), 8)
			2:      # a candle stub, lit
				cyl(0.022, 0.022, 0.09, Vector3(at + 0.05, y + 0.065, z), mat("e8dcc0"), 8)
				ball(0.013, Vector3(at + 0.05, y + 0.135, z), glow("ffb040", 2.5, 2.5), 2.0, 8)
				lamp(Vector3(at + 0.05, y + 0.25, z + (0.1 if side == 0 else -0.1)), 1.6)
			3:      # a toy boat
				box(Vector3(0.16, 0.045, 0.06), Vector3(at + 0.09, y + 0.045, z), mat("8c3428"))
				box(Vector3(0.006, 0.13, 0.006), Vector3(at + 0.09, y + 0.13, z), mat("5a3820"))
				box(Vector3(0.07, 0.08, 0.004), Vector3(at + 0.125, y + 0.145, z), mat("e8e0cc"))
				w = 0.18
			4:      # a ball of yarn and a crown of paper
				ball(0.055, Vector3(at + 0.06, y + 0.075, z), mat(["b83c5c", "d89c30"][rng.randi() % 2], 1.0), 1.0, 10)
		at += w + 0.07
