extends "res://scripts/court_kit.gd"
## The Herb Garth, overgrown on purpose (26 Dec 2026). The beds held five green balls each. Now each bed grows its own
## thing (lavender, sage, tall fennel, chamomile), bunches dry on cords overhead, the well has its little roof, windlass
## and bucket, and the kitchen's chimney really does lean in over the wall, smoking.

func setup(r: Node3D) -> void:
	if not begin(r, 8088):
		return
	drop("^herb\\d")
	_lavender(Vector3(2.5, 0.42, 3.0))
	_sage(Vector3(9.5, 0.42, 3.0))
	_fennel(Vector3(2.5, 0.42, 8.0))
	_chamomile(Vector3(9.5, 0.42, 8.0))
	_drying()
	_well()
	_chimney()
	var from: Array[Vector3] = []
	for i in 90:
		from.append(Vector3(rng.randf_range(1.0, 11.0), rng.randf_range(0.6, 2.0), rng.randf_range(1.0, 9.0)))
	motes(from, "float a = TIME * (0.2 + s * 0.4) + s * 40.0; p = vec3(sin(a) * 0.5, sin(a * 1.7) * 0.25, cos(a * 1.3) * 0.5); VERTEX *= 0.4 + 0.6 * max(0.0, sin(TIME * 2.0 + s * 60.0));", 0.018, "d8f060", 0.0, 2.0)

func _in_bed(at: Vector3) -> Vector3:
	return at + Vector3(rng.randf_range(-1.35, 1.35), 0.0, rng.randf_range(-0.62, 0.62))

func _lavender(at: Vector3) -> void:
	var stems: Array[Transform3D] = []
	var buds: Array[Transform3D] = []
	for i in 260:
		var p := _in_bed(at)
		var h := rng.randf_range(0.3, 0.6)
		var lean := Vector3(rng.randfn(0.0, 0.09), h, rng.randfn(0.0, 0.09))
		var b := Basis(Quaternion(Vector3.UP, lean.normalized()))
		stems.append(Transform3D(b.scaled_local(Vector3(1, lean.length(), 1)), p + lean * 0.5))
		for j in 7:
			buds.append(Transform3D(Basis(), p + lean * (0.8 + j * 0.045) + Vector3(rng.randfn(0.0, 0.012), 0, rng.randfn(0.0, 0.012))))
	var stem := BoxMesh.new()
	stem.size = Vector3(0.008, 1.0, 0.008)
	scatter(stem, stems, shades("6f8a5c", "8aa070"))
	scatter(ball_mesh(0.018, 6, 1.4), buds, shades("5a3c9c", "a084d8"))

func _sage(at: Vector3) -> void:
	var leaves: Array[Transform3D] = []
	for i in 34:
		var p := _in_bed(at)
		var rr := rng.randf_range(0.17, 0.32)
		for j in 80:
			var d := Vector3(rng.randfn(), absf(rng.randfn()), rng.randfn()).normalized() * rr * pow(rng.randf(), 0.3)
			leaves.append(spin(p + d, rng.randf_range(0.8, 1.2)))
	scatter(leaf_mesh(0.11, 0.055), leaves, shades("6e8c74", "b4c4a4"))

func _fennel(at: Vector3) -> void:
	var stalk := mat("7c9a48")
	var fronds: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	for i in 17:
		var p := _in_bed(at)
		var h := rng.randf_range(0.9, 1.55)
		var top := p + Vector3(rng.randfn(0.0, 0.12), h, rng.randfn(0.0, 0.12))
		rod(p, top, 0.014, stalk, 5)
		for j in 90:
			var u := rng.randf_range(0.05, 0.75)
			fronds.append(spin(p.lerp(top, u) + Vector3(rng.randfn(0.0, 0.08), rng.randfn(0.0, 0.05), rng.randfn(0.0, 0.08))))
		for k in 9:      # the umbel
			var a := TAU * k / 9.0
			var end := top + Vector3(cos(a) * 0.15, 0.1 + rng.randf() * 0.04, sin(a) * 0.15)
			rod(top, end, 0.005, stalk, 3)
			for j in 14:
				flowers.append(Transform3D(Basis(), end + Vector3(rng.randfn(0.0, 0.03), rng.randfn(0.0, 0.008), rng.randfn(0.0, 0.03))))
	scatter(leaf_mesh(0.14, 0.008), fronds, shades("6a9440", "a8c060"))
	scatter(ball_mesh(0.014, 6), flowers, shades("e8c828", "f4e060"))

func _chamomile(at: Vector3) -> void:
	var leaves: Array[Transform3D] = []
	var petals: Array[Transform3D] = []
	var eyes: Array[Transform3D] = []
	for i in 1500:
		leaves.append(spin(_in_bed(at) + Vector3(0, rng.randf() * 0.18, 0)))
	for i in 130:
		var c := _in_bed(at) + Vector3(0, rng.randf_range(0.18, 0.36), 0)
		eyes.append(Transform3D(Basis(), c + Vector3(0, 0.008, 0)))
		for p in 10:
			petals.append(Transform3D(Basis(Vector3.UP, TAU * p / 10.0), c))
	scatter(leaf_mesh(0.09, 0.014), leaves, shades("4c7a34", "80a44c"))
	scatter(leaf_mesh(0.05, 0.018), petals, [Color("f6f2e4").srgb_to_linear()])
	scatter(ball_mesh(0.016, 8, 0.7), eyes, [Color("eeb414").srgb_to_linear()])

func _drying() -> void:
	var twine := mat("8a7450")
	for run in [[Vector3(0.1, 3.4, 2.6), Vector3(11.9, 3.2, 2.0)], [Vector3(0.1, 3.2, 7.0), Vector3(11.9, 3.5, 7.8)]]:
		var line := sag(run[0], run[1], 0.3, 29)
		_limb(line, 0.009, 0.009, twine, 4)
		for k in range(2, 27, 2):
			var kind := rng.randi() % 4
			var c: Array = [["6a4c9c", "8c70bc"], ["7c9468", "a8b890"], ["b8862c", "d8a840"], ["8c3428", "b8503c"]][kind]
			var top := line[k]
			rod(top, top + Vector3(0, -0.1, 0), 0.006, twine, 3)
			var bits: Array[Transform3D] = []
			var long := rng.randf_range(0.3, 0.55)
			for j in 90:
				var u := rng.randf()
				var out := Vector3(rng.randfn(), 0, rng.randfn()) * 0.055 * u
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, -PI / 2.0 + rng.randf_range(-0.35, 0.35))
				bits.append(Transform3D(b, top + out + Vector3(0, -0.08 - u * long, 0)))
			scatter(leaf_mesh(0.11, 0.026), bits, shades(c[0], c[1], 7))

func _well() -> void:
	var wood := mat("5c3e24")
	var at := Vector3(6.0, 0.0, 5.5)
	for x in [-0.95, 0.95]:
		box(Vector3(0.12, 2.3, 0.12), at + Vector3(x, 1.15, 0), wood)
	rod(at + Vector3(-0.95, 1.75, 0), at + Vector3(0.95, 1.75, 0), 0.07, wood, 8)
	rod(at + Vector3(0.95, 1.75, 0), at + Vector3(1.18, 1.55, 0), 0.02, mat("2a2624", 0.4, 0.8))
	rod(at + Vector3(0.1, 1.7, 0), at + Vector3(0.1, 1.25, 0), 0.01, mat("a08a60"))
	cyl(0.11, 0.15, 0.22, at + Vector3(0.1, 1.15, 0), mat("7a5430"), 12)
	for side in [-1.0, 1.0]:
		for row in 4:
			for i in 9:
				var u := row / 3.0
				box(Vector3(0.23, 0.025, 0.27), at + Vector3(-0.92 + i * 0.23 + (row % 2) * 0.05, 2.72 - u * 0.45, side * (0.1 + u * 0.62)),
					mat(["7c3c28", "8c4830", "6c3424"][(i + row * 2) % 3]), Vector3(side * 0.62, 0, 0))
	rod(at + Vector3(-1.1, 2.76, 0), at + Vector3(1.1, 2.76, 0), 0.04, wood)
	rod(at + Vector3(-0.5, 2.7, 0), at + Vector3(-0.5, 2.3, 0), 0.005, mat("2a2624"), 3)
	cyl(0.1, 0.1, 0.18, at + Vector3(-0.5, 2.2, 0), glow("ffb648", 0.2, 2.0), 8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp(at + Vector3(-0.5, 2.15, 0), 5.0)
	for bed in [Vector2(2.5, 3.0), Vector2(9.5, 3.0), Vector2(2.5, 8.0), Vector2(9.5, 8.0)]:
		lamp(Vector3(bed.x, 1.1, bed.y), 2.4, "a8e890")

func _chimney() -> void:
	var brick := ["8c4a34", "9a5840", "7c3e2c", "a06248"]
	var at: Array[Transform3D] = []
	var cols: Array = []
	for row in 46:      # up from the ground; it starts to lean above head height
		var y := 0.08 + row * 0.16
		var lean := pow(maxf(0.0, row - 14) / 31.0, 1.6) * 1.1      # in from the east wall, over the court
		for i in 4:
			for k in 2:
				var along := -0.39 + i * 0.26 + (row % 2) * 0.06
				at.append(Transform3D(Basis(Vector3.BACK, lean * 0.3), Vector3(11.75 - lean + (k - 0.5) * 0.42, y, 7.4 + along)))
				cols.append(Color(brick[rng.randi() % 4]).srgb_to_linear())
	var b := BoxMesh.new()
	b.size = Vector3(0.4, 0.145, 0.245)
	scatter(b, at, cols, 0.95)
	var top := Vector3(10.65, 7.45, 7.4)
	box(Vector3(1.0, 0.14, 1.2), top, mat("6a6258"), Vector3(0, 0, 0.33))
	for z in [-0.25, 0.25]:
		cyl(0.17, 0.13, 0.5, top + Vector3(-0.1, 0.3, z), mat("b8603c"), 12).rotation.z = 0.33
	var from: Array[Vector3] = []
	for i in 80:
		from.append(top + Vector3(-0.2, 0.6, -0.25 if i % 2 == 0 else 0.25))
	motes(from, "float u = fract(float(INSTANCE_ID) * 0.0125 + TIME * 0.07); p = vec3(-u * u * 2.6 + sin(u * 9.0 + s * 6.0) * 0.2, u * 2.8, sin(s * 40.0) * u * 0.6); VERTEX *= (0.4 + u * 2.6) * (1.0 - u);", 0.11, "c8c4bc", 0.1, 0.07)
