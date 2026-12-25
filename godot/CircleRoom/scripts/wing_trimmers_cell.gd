extends "res://scripts/hidden_room.gd"
## The Lamp-Trimmer's Cell, off the Hall of Pillars (25 Dec 2026). The shell was a panelled box with three brown blocks
## in it. Now it is a sooty stone cell under a brick vault: four shelves of lamp oil glowing amber, a cot with a wool
## blanket and the trimmer's book on it, the kettle on a plank table, and, chalked on the stone, a stroke for every night
## the lamp has been kept lit. Nothing here to work but the room's own things (wing.gd), so only the look is made.

func setup(r: Node3D) -> void:
	room = r
	id = str(r.id)
	root = Node3D.new()
	root.name = "Dress"
	room.add_child(root)
	build()

func build() -> void:
	shell_light = 0.5
	paint(["n_wall_"], skin("rustic_stone_wall", Color("8a7866"), 1.1, 0.95, 1.3))
	paint(["n_floor"], skin("monastery_stone_floor", Color("857868"), 1.3))
	put_away(["n_ceiling", "cornice_", "skirt_", "prop_cot", "prop_oil_shelf", "prop_kettle_table"])
	surf(root, skin("herringbone_brick", Color("a87458"), 0.9, 0.95, 1.1), 24, 2, func(u: float, v: float) -> Vector3:
		return Vector3(v * 3.4, 2.45 + 0.55 * sin(u * PI), u * 2.8))
	var stone := skin("rustic_stone_wall", Color("8a7866"), 1.1, 0.95, 1.3)
	for x in [0.0, 3.4]:      # the ends of the vault, above the walls
		surf(root, stone, 24, 1, func(u: float, v: float) -> Vector3:
			return Vector3(x, lerpf(2.45, 2.45 + 0.55 * sin(u * PI), v), u * 2.8))
	var oak := skin("oak", Color("8c6440"), 0.7, 0.75)
	_shelves(oak)
	_tally()
	_cot(oak)
	_table(oak)
	lamp(root, Vector3(0.75, 1.3, 1.4), Color(1.0, 0.66, 0.25), 0.7, 2.8)
	lamp(root, Vector3(2.2, 2.2, 1.7), Color(1.0, 0.76, 0.5), 0.9, 3.2)

## "a shelf of lamp oil": four planks of it, each bottle lit from somewhere inside
func _shelves(oak: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1183
	var bottle := Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.052, 0.0), Vector2(0.056, 0.02), Vector2(0.056, 0.15),
		Vector2(0.045, 0.18), Vector2(0.018, 0.21), Vector2(0.018, 0.25), Vector2(0.024, 0.26), Vector2(0.0, 0.26)]), 14)
	var oils := [mat(Color(0.95, 0.55, 0.1), 0.08, 0.1, 0.55, 0.85), mat(Color(0.85, 0.38, 0.06), 0.08, 0.1, 0.4, 0.85),
		mat(Color(1.0, 0.72, 0.22), 0.08, 0.1, 0.7, 0.85), mat(Color(0.3, 0.42, 0.2), 0.1, 0.1, 0.1, 0.8)]
	for k in 4:
		var y := 0.38 + k * 0.42
		box(root, Vector3(0.26, 0.035, 1.9), oak, Vector3(0.15, y, 1.4))
		var z := 0.54
		while z < 2.28:
			var tall := rng.randf_range(0.8, 1.25)
			var b := _put(root, bottle, oils[rng.randi() % oils.size()], Vector3(0.15 + rng.randf_range(-0.02, 0.03), y + 0.018, z))
			b.scale = Vector3(1.0, tall, 1.0)
			z += rng.randf_range(0.125, 0.16)
	for z in [0.47, 2.33]:
		box(root, Vector3(0.27, 1.85, 0.05), oak, Vector3(0.15, 0.925, z))

## one chalk stroke a night, in fives, years of them
func _tally() -> void:
	var chalk := mat(Color(0.86, 0.84, 0.76), 1.0, 0.0, 0.16)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for wall in 2:      # over the cot, and on round the corner
		var cols := 11 if wall == 0 else 9
		for row in 8:
			for g in cols:
				if wall == 1 and row == 7 and g > 3:
					continue      # (tonight's)
				var u := g * 0.16 + rng.randf_range(-0.012, 0.012)
				var y := 2.12 - row * 0.155 + rng.randf_range(-0.012, 0.012)
				for s in 5:
					var cross := s == 4
					var at := Vector3(1.55 + u + (0.04 if cross else s * 0.026), y, 0.006) if wall == 0 else Vector3(3.394, y, 0.3 + u + (0.04 if cross else s * 0.026))
					var tilt: float = 1.05 if cross else rng.randf_range(-0.12, 0.12)
					box(root, Vector3(0.007, 0.13 if cross else 0.1, 0.006) if wall == 0 else Vector3(0.006, 0.13 if cross else 0.1, 0.007),
						chalk, at, Vector3(0, 0, tilt) if wall == 0 else Vector3(tilt, 0, 0))

func _cot(oak: Material) -> void:
	for x in [1.6, 3.2]:
		for z in [0.65, 1.35]:
			box(root, Vector3(0.08, 0.5 if x < 2.0 else 0.72, 0.08), oak, Vector3(x, 0.25 if x < 2.0 else 0.36, z))
	for z in [0.65, 1.35]:
		box(root, Vector3(1.6, 0.09, 0.05), oak, Vector3(2.4, 0.27, z))
	box(root, Vector3(0.05, 0.22, 0.7), oak, Vector3(3.2, 0.56, 1.0))
	var tick_cloth := skin("rough_linen", Color("cfc0a0"), 0.5, 1.0, 1.2)
	box(root, Vector3(1.6, 0.13, 0.68), tick_cloth, Vector3(2.4, 0.37, 1.0))
	surf(root, tick_cloth, 12, 10, func(u: float, v: float) -> Vector3:      # the pillow, dented
		var puff := pow(sin(u * PI) * sin(v * PI), 0.45)
		return Vector3(2.78 + u * 0.36, 0.435 + 0.13 * puff - 0.035 * exp(-pow((u - 0.5) * 6.0, 2.0) - pow((v - 0.5) * 4.0, 2.0)), 0.72 + v * 0.56))
	var wool := skin("poly_wool_herringbone", Color("8a3c2c"), 0.45, 1.0, 1.2)
	surf(root, wool, 24, 16, func(u: float, v: float) -> Vector3:      # the blanket, over the front edge
		var z := 0.66 + v * 0.95
		var over := maxf(0.0, z - 1.36)
		var y := 0.45 + 0.018 * sin(u * 17.0 + v * 5.0) * sin(v * 11.0) - over * 1.3
		return Vector3(1.57 + u * 1.13, y, minf(z, 1.36 + over * 0.2) + 0.012 * sin(u * 23.0) * over * 4.0))
	box(root, Vector3(0.3, 0.06, 0.22), skin("book_leather", Color("6b3a22"), 0.3), Vector3(2.4, 0.5, 1.02), Vector3(0, 0.3, 0))
	box(root, Vector3(0.27, 0.04, 0.2), mat(Color(0.88, 0.83, 0.68), 0.9), Vector3(2.415, 0.5, 1.02), Vector3(0, 0.3, 0))

func _table(oak: Material) -> void:
	box(root, Vector3(0.82, 0.05, 0.52), oak, Vector3(1.0, 0.585, 0.4))
	for x in [0.65, 1.35]:
		for z in [0.2, 0.6]:
			box(root, Vector3(0.06, 0.56, 0.06), oak, Vector3(x, 0.28, z))
	var copper := skin("copper_hammered", Color("d08a5a"), 0.3, 0.35)
	_put(root, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.13, 0.05), Vector2(0.12, 0.14),
		Vector2(0.06, 0.19), Vector2(0.025, 0.2), Vector2(0.03, 0.23), Vector2(0.0, 0.235)]), 20), copper, Vector3(0.78, 0.61, 0.36))
	rod(root, Vector3(0.88, 0.69, 0.36), Vector3(1.01, 0.82, 0.36), 0.018, copper)
	ring(root, 0.1, 0.012, mat(Color(0.14, 0.1, 0.08), 0.7), Vector3(0.78, 0.83, 0.36), Vector3(PI / 2, 0, 0))
	cyl(root, 0.045, 0.035, 0.07, mat(Color(0.82, 0.8, 0.74), 0.3), Vector3(1.14, 0.645, 0.42))
	cyl(root, 0.037, 0.037, 0.004, mat(Color(0.45, 0.22, 0.08), 0.2), Vector3(1.14, 0.679, 0.42))
	motes(root, Vector3(1.14, 0.76, 0.42), Color(0.8, 0.78, 0.72, 0.5), 5, Vector3(0.015, 0.03, 0.015), 0.05, 0.004, 2.5)
