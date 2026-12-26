extends "res://scripts/court_kit.gd"
## The Cliff Garden, what the sea gave (26 Dec 2026). It was a paved ledge with two boxes and a rope. Now a whale's
## jawbones arch over the bench, a hawthorn bent double by the wind leans in from the west, thrift and sea-grass crowd
## every edge, green and blue glass floats hang along the rail and light up at night, and gulls ride below and above.

var gulls: Array = []      # [pivot, speed, wings]

func setup(r: Node3D) -> void:
	if not begin(r, 6174):
		return
	_jaws()
	_hawthorn()
	_thrift()
	_floats()
	_gulls()

func _jaws() -> void:
	var bone := mat("e4dcc4", 0.6)
	for side in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for k in 25:
			var u := k / 24.0
			pts.append(Vector3(8.0 + side * (1.75 * cos(u * PI * 0.5) + 0.22 * sin(u * PI)), 3.7 * sin(u * PI * 0.5), 7.55 + sin(u * PI) * 0.12))
		_limb(pts, 0.17, 0.05, bone, 9)
		ball(0.2, pts[0] + Vector3(0, 0.08, 0), bone, 0.8)
	ball(0.11, Vector3(8.0, 3.72, 7.55), bone, 1.0)
	rod(Vector3(8.0, 3.65, 7.55), Vector3(8.0, 3.05, 7.55), 0.008, mat("4a3a2a"), 3)
	cyl(0.11, 0.11, 0.2, Vector3(8.0, 2.95, 7.55), glow("ffb648", 0.3, 1.8), 8)
	cyl(0.14, 0.02, 0.1, Vector3(8.0, 3.1, 7.55), mat("2a2624"), 8)
	lamp(Vector3(8.0, 2.8, 7.4), 4.0)

func _hawthorn() -> void:
	var bark := mat("4c4038", 0.95)
	var foot := Vector3(0.9, 0.0, 6.6)
	var trunk := PackedVector3Array()
	for k in 14:
		var u := k / 13.0
		trunk.append(foot + Vector3(u * u * 1.3, sin(u * 1.9) * 2.5, -u * u * 1.6 + sin(u * 7.0) * 0.08))
	_limb(trunk, 0.24, 0.1, bark, 10)
	var leaves: Array[Transform3D] = []
	var may: Array[Transform3D] = []
	for s in 9:
		var from := trunk[6 + s % 8]
		var end := from + Vector3(rng.randf_range(0.4, 1.9), rng.randf_range(-0.1, 0.8), -rng.randf_range(0.6, 2.4))
		var pts := PackedVector3Array()
		for k in 9:
			var u := k / 8.0
			pts.append(from.lerp(end, u) + Vector3(sin(u * 8.0 + s) * 0.1, sin(u * PI) * 0.35, 0))
		_limb(pts, 0.07, 0.012, bark, 5)
		for k in range(3, 9):
			for j in 55:
				var p := pts[k] + Vector3(rng.randfn(0.0, 0.22), rng.randfn(0.0, 0.1), rng.randfn(0.0, 0.26))
				leaves.append(spin(p))
				if j % 4 == 0:
					may.append(Transform3D(Basis(), p + Vector3(0, 0.05, 0)))
	scatter(leaf_mesh(0.09, 0.05), leaves, shades("3c5c34", "7c9450"))
	scatter(ball_mesh(0.022, 6, 0.6), may, shades("f4e4e4", "e8a8b8"))

func _thrift() -> void:
	var grass: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var cushions: Array[Transform3D] = []
	var clumps: Array[Vector2] = []
	for i in 46:
		clumps.append(Vector2(rng.randf_range(0.4, 15.6), rng.randf_range(8.2, 8.75)))
	for i in 34:
		clumps.append(Vector2(0.35 if i % 2 == 0 else 15.65, rng.randf_range(0.6, 8.2)))
	for i in 14:
		clumps.append(Vector2(rng.randf_range(0.5, 7.5) if i % 2 == 0 else rng.randf_range(10.8, 15.5), rng.randf_range(0.25, 0.7)))
	for c in clumps:
		var at := Vector3(c.x, 0.0, c.y)
		var rr := rng.randf_range(0.14, 0.3)
		cushions.append(Transform3D(Basis().scaled(Vector3(rr, rr * 0.55, rr)), at))
		for j in 40:
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(0.5, 1.45))
			grass.append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.7, 1.6)), at + Vector3(rng.randfn(0.0, rr * 0.6), 0.02, rng.randfn(0.0, rr * 0.6))))
		for j in rng.randi_range(5, 14):
			var p := at + Vector3(rng.randfn(0.0, rr * 0.55), rng.randf_range(0.18, 0.38), rng.randfn(0.0, rr * 0.55))
			rod(Vector3(p.x, 0.05, p.z), p, 0.004, mat("6a7c48"), 3)
			heads.append(Transform3D(Basis(), p))
	scatter(ball_mesh(1.0, 10), cushions, shades("3c5438", "5c7448"))
	scatter(leaf_mesh(0.22, 0.014), grass, shades("5c7c48", "a0aa68"))
	scatter(ball_mesh(0.038, 8, 0.7), heads, shades("d0709c", "f0b4cc"))

func _floats() -> void:
	var twine := mat("7c6844")
	for i in 8:
		var a := Vector3(i * 2.0 + 0.05, 1.02, 8.68)
		var line := sag(a, a + Vector3(1.9, 0, 0), 0.32, 13)
		_limb(line, 0.008, 0.008, twine, 4)
		for k in [3, 6, 9]:
			var rr := rng.randf_range(0.085, 0.15)
			var at := line[k] + Vector3(0, -rr - 0.03, 0)
			ball(rr, at, glow(["2c9c8c", "2c6cb4", "5cac54", "c8a030"][(i + k / 3) % 4], 0.15, 1.1), 1.0, 14)
			var net := TorusMesh.new()
			net.inner_radius = rr - 0.004
			net.outer_radius = rr + 0.008
			for turn in [0.0, PI / 2.0]:
				_mesh(net, twine, at).rotation = Vector3(PI / 2.0, turn, 0)
		if i % 2 == 1:
			lamp(a + Vector3(1.0, -0.2, -0.4), 2.4, "60d0c0")

func _gulls() -> void:
	var white := mat("f0eee8", 0.7)
	var tip := mat("40444c")
	for i in 6:
		var pivot := Node3D.new()
		pivot.position = Vector3(8.0 + rng.randf_range(-5.0, 5.0), rng.randf_range(1.2, 6.0), 14.0 + rng.randf_range(-1.0, 5.0))
		pivot.rotation.y = rng.randf() * TAU
		add_child(pivot)
		var rad := rng.randf_range(2.0, 4.5)
		var body := ball(0.11, Vector3(rad, 0, 0), white, 1.0, 10)
		body.reparent(pivot, false)
		body.scale = Vector3(0.7, 0.6, 2.0)
		var wings := []
		for side in [-1.0, 1.0]:
			var hinge := Node3D.new()
			hinge.position = Vector3(rad, 0.02, 0)
			pivot.add_child(hinge)
			var w := box(Vector3(0.46, 0.012, 0.15), Vector3(side * 0.27, 0, 0), white)
			w.reparent(hinge, false)
			var e := box(Vector3(0.2, 0.011, 0.09), Vector3(side * 0.59, 0, 0.04), tip)
			e.reparent(hinge, false)
			wings.append([hinge, side])
		gulls.append([pivot, rng.randf_range(0.25, 0.5), wings])

func tick(dt: float) -> void:
	for i in gulls.size():
		gulls[i][0].rotation.y += dt * gulls[i][1]
		for w in gulls[i][2]:
			w[0].rotation.z = w[1] * (0.12 + 0.3 * sin(t * 2.4 + i * 2.0) * maxf(0.0, sin(t * 0.4 + i)))
