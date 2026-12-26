extends "res://scripts/court_kit.gd"
## The Apiary Court, the wild comb (26 Dec 2026). By night it was four white boxes in a black yard. The bees have gone
## past their hives: two great falls of wild comb hang down the north wall, lit from inside like amber windows, honey
## drawing out of them in threads. Jars of honey hang as lanterns, moonflowers open on the south wall, straw skeps sit
## on shelves, and the night is full of slow gold bees.

func setup(r: Node3D) -> void:
	if not begin(r, 2041):
		return
	_comb(Vector2(2.6, 4.9), 1.5, 2.9)
	_comb(Vector2(9.2, 5.3), 1.7, 3.5)
	_comb(Vector2(7.7, 3.9), 0.6, 1.3)
	_jars()
	_moonflowers()
	_skeps()
	_table()
	var hearth := glow("ffa020", 0.2, 2.5)
	for x in [3.0, 5.0, 7.0, 9.5]:      # warm light at every hive door
		box(Vector3(0.28, 0.04, 0.01), Vector3(x, 0.5, 2.347), hearth)
		lamp(Vector3(x, 0.5, 2.7), 1.8, "ffa828")
	lamp(Vector3(6.0, 2.6, 6.0), 6.5, "a8b8ff")      # moonlight pooled in the yard
	var from: Array[Vector3] = []
	for i in 190:
		var home: Vector3 = [Vector3(2.6, 3.5, 0.6), Vector3(9.2, 3.6, 0.6), Vector3(5.0, 1.2, 2.4), Vector3(8.0, 1.0, 6.0), Vector3(4.0, 1.0, 7.0)][i % 5]
		from.append(home + Vector3(rng.randfn(0.0, 0.8), rng.randfn(0.0, 0.5), absf(rng.randfn(0.0, 0.6))))
	motes(from, "float a = TIME * (0.3 + s) + s * 40.0; p = vec3(sin(a) * 0.35 + sin(a * 2.7) * 0.12, sin(a * 1.9 + s * 9.0) * 0.22, cos(a * 1.3) * 0.3);", 0.017, "ffc040", 0.5, 2.2)

## one fall of comb: hexagon cells packed in a rounded tongue hanging from a timber
func _comb(top: Vector2, half: float, drop_: float) -> void:
	var wax := mat("b9781c", 0.5)
	var full := glow("e08a10", 0.25, 1.5)
	var deep := glow("9a4a06", 0.15, 0.7)
	var cells: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var R := 0.11
	var rows := int(drop_ / (R * 1.5))
	var face := Basis(Vector3.RIGHT, PI / 2.0)
	var tips: Array[Vector3] = []
	for row in rows:
		var v := float(row) / rows
		var wide := half * sqrt(maxf(0.05, 1.0 - pow(v, 2.2))) * (1.0 + 0.12 * sin(row * 1.7))
		var n := int(wide / (R * 0.866))
		for col in range(-n, n + 1):
			var x := top.x + col * R * 1.732 + (row % 2) * R * 0.866
			var bulge := 0.34 * (1.0 - pow((x - top.x) / (half + 0.2), 2.0)) * (1.0 - v * 0.5)
			var deepness := maxf(0.06, bulge + rng.randf_range(-0.04, 0.05))
			var at := Vector3(x, top.y - row * R * 1.5, deepness / 2.0 + 0.03)
			var k := 0 if rng.randf() < 0.45 else (1 if rng.randf() < 0.5 else 2)
			cells[k].append(Transform3D(face.scaled(Vector3(1, 1, 1)) * Basis.from_scale(Vector3(1, deepness, 1)), at))
			if row > rows - 4 and rng.randf() < 0.3:
				tips.append(at + Vector3(0, -R, deepness / 2.0))
	var hexm := CylinderMesh.new()
	hexm.top_radius = R * 0.9
	hexm.bottom_radius = R
	hexm.height = 1.0
	hexm.radial_segments = 6
	hexm.rings = 1
	_multi(hexm, full, cells[0], [])
	_multi(hexm, deep, cells[1], [])
	_multi(hexm, wax, cells[2], [])
	rod(Vector3(top.x - half - 0.2, top.y + 0.12, 0.1), Vector3(top.x + half + 0.2, top.y + 0.12, 0.1), 0.09, mat("4a3018"))
	var honey := glow("f0a018", 0.3, 1.2)
	for p in tips:
		var l := rng.randf_range(0.12, 0.6)
		rod(p, p + Vector3(0, -l, 0), 0.008, honey, 4)
		ball(0.022, p + Vector3(0, -l, 0), honey, 1.4, 8)
	lamp(Vector3(top.x, top.y - drop_ * 0.55, 1.0), 4.5, "ffa828")

func _jars() -> void:
	var lid := mat("3a2a1a")
	var honey := glow("ffaa22", 0.35, 2.0)
	for run in [[Vector3(0.1, 3.8, 3.0), Vector3(11.9, 4.2, 3.6)], [Vector3(0.1, 4.1, 7.6), Vector3(11.9, 3.7, 7.0)]]:
		var line := sag(run[0], run[1], 0.6, 31)
		_limb(line, 0.008, 0.008, lid, 4)
		for k in range(3, 29, 4):
			var drop_ := rng.randf_range(0.2, 0.55)
			var at := line[k] + Vector3(0, -drop_, 0)
			rod(line[k], at, 0.004, lid, 3)
			cyl(0.085, 0.085, 0.16, at + Vector3(0, -0.1, 0), honey, 10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cyl(0.06, 0.06, 0.05, at + Vector3(0, 0.01, 0), lid, 10)
			if k % 8 == 3:
				lamp(at + Vector3(0, -0.2, 0), 3.0)

func _moonflowers() -> void:
	var vine := mat("2f4a26")
	var petals: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	for s in 7:
		var x := 0.6 + s * 1.2 + rng.randf_range(-0.3, 0.3)
		if x > 8.8:
			continue
		var pts := PackedVector3Array()
		for k in 24:
			var u := k / 23.0
			pts.append(Vector3(x + sin(u * 9.0 + s) * 0.32, u * rng.randf_range(3.0, 3.2), 9.72))
		_limb(pts, 0.03, 0.008, vine, 5)
		for k in range(3, 24):
			for j in 5:
				leaves.append(spin(pts[k] + Vector3(rng.randfn(0.0, 0.16), rng.randfn(0.0, 0.1), -rng.randf() * 0.14), 1.1))
			if rng.randf() < 0.45:
				var c := pts[k] + Vector3(rng.randfn(0.0, 0.2), rng.randfn(0.0, 0.1), -0.2)
				var face := Basis(Vector3.RIGHT, -PI / 2.0 + rng.randf_range(-0.4, 0.4))
				for p in 6:
					petals.append(Transform3D(face * Basis(Vector3.UP, TAU * p / 6.0) * Basis(Vector3.BACK, 0.3), c))
	scatter(leaf_mesh(0.14, 0.09), leaves, shades("2c5226", "5a7c34"))
	_multi(leaf_mesh(0.12, 0.085), glow("dfe4ff", 0.06, 0.45), petals, [])

func _skeps() -> void:
	var straw := mat("c8a04c", 0.95)
	var dark := mat("6e5224", 0.95)
	var wood := mat("5a3c22")
	for y in [1.25, 2.25]:
		box(Vector3(0.45, 0.06, 2.4), Vector3(11.78, y, 8.0), wood)
		for z in [7.0, 9.0]:
			rod(Vector3(11.98, y - 0.4, z), Vector3(11.65, y - 0.04, z), 0.03, wood)
		for z in [7.3, 8.05, 8.75]:
			if y > 2.0 and z > 8.5:
				continue
			for i in 7:
				var rr := 0.21 * sqrt(1.0 - pow(i / 7.4, 2.0))
				var ring := TorusMesh.new()
				ring.inner_radius = maxf(0.005, rr - 0.06)
				ring.outer_radius = rr
				_mesh(ring, straw if i % 2 == 0 else dark, Vector3(11.75, y + 0.07 + i * 0.052, z))
			ball(0.04, Vector3(11.56, y + 0.11, z), mat("140c06"), 1.0, 8)

func _table() -> void:
	var wood := mat("6e4a28")
	var at := Vector3(2.0, 0.0, 9.4)
	box(Vector3(1.7, 0.07, 0.6), at + Vector3(0, 0.82, 0), wood)
	for x in [-0.75, 0.75]:
		box(Vector3(0.09, 0.8, 0.5), at + Vector3(x, 0.4, 0), wood)
	var honey := glow("e89018", 0.2, 0.9)
	for i in 11:
		var p := at + Vector3(-0.7 + (i % 6) * 0.17, 0.93 + (0.16 if i > 8 else 0.0), -0.08 + (i / 6) * 0.17)
		cyl(0.065, 0.065, 0.14, p, honey, 10)
		cyl(0.07, 0.07, 0.025, p + Vector3(0, 0.08, 0), mat("e8dcc0"), 10)
	cyl(0.09, 0.09, 0.22, at + Vector3(0.45, 0.97, 0), mat("8a8c90", 0.35, 0.8), 12)      # the smoker
	cyl(0.09, 0.02, 0.1, at + Vector3(0.45, 1.13, 0), mat("8a8c90", 0.35, 0.8), 12)
	cyl(0.27, 0.27, 0.02, at + Vector3(0.72, 0.87, 0), mat("d8c890"), 20)      # the bee hat
	ball(0.13, at + Vector3(0.72, 0.91, 0), mat("d8c890"), 0.8)
	lamp(at + Vector3(0, 1.3, -0.3), 2.5)
