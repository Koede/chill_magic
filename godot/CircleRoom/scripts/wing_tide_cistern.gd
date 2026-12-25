extends "res://scripts/hidden_room.gd"
## The Tide Cistern's stone (25 Dec 2026). It is "a vaulted stone cistern", and it was a flat-roofed dark box. Now: one
## long stone vault from wall to wall on five great ribs that spring from corbels above the doors, rough wet stone under
## it, and a band of green weed round the foot of every wall where the tide has stood. The room's own things are wing.gd's.

const RIBS := [0.17, 2.4, 5.4, 8.8, 11.83]

func setup(r: Node3D) -> void:
	room = r
	id = str(r.id)
	root = Node3D.new()
	root.name = "Dress"
	room.add_child(root)
	build()

static func _roof(z: float) -> float:
	return 3.18 + 1.2 * sin(clampf(z / 7.8, 0.0, 1.0) * PI)

func build() -> void:
	paint(["n_wall_"], skin("rustic_stone_wall", Color("768482"), 1.6, 0.7, 1.4))
	put_away(["n_ceiling", "cornice_", "skirt_"])
	for n in room.find_children("MeshInstance3D*", "MeshInstance3D", true, false):      # the flat roof's joists
		var mi := n as MeshInstance3D
		if mi.mesh != null and str(mi.get_parent().name) == "Polish" and (mi.global_transform * mi.get_aabb()).position.y > 4.0:
			mi.visible = false
			mi.set_meta("aim_hidden", true)
	for p in ["lampcup", "lampfoot", "lampchain", "glow_p"]:      # each lamp threw its own cups as a great ring and disc
		for n in shell(p):
			(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surf(root, skin("stone_wall", Color("6c7672"), 1.8, 0.9, 1.4), 32, 2, func(u: float, v: float) -> Vector3:
		return Vector3(v * 12.0, _roof(u * 7.8), u * 7.8))
	var cut := skin("dressed_stone", Color("a9aa9a"), 0.8, 0.85)
	for x in RIBS:
		for i in 24:      # the rib, stone by stone
			var z0 := i * 7.8 / 24.0
			var z1 := (i + 1) * 7.8 / 24.0
			var a := Vector3(x, _roof(z0) - 0.1, z0)
			var b := Vector3(x, _roof(z1) - 0.1, z1)
			var d := b - a
			box(root, Vector3(0.3, 0.24, d.length() - 0.015), cut, (a + b) / 2.0, Vector3(-atan2(d.y, d.z), 0, 0))
		for side in [[0.0, 1.0], [7.8, -1.0]]:
			var z: float = side[0]
			var into: float = side[1]
			box(root, Vector3(0.42, 0.16, 0.3), cut, Vector3(x, 3.02, z + into * 0.15))
			box(root, Vector3(0.34, 0.14, 0.18), cut, Vector3(x, 2.88, z + into * 0.09))
	var weed := skin("moss", Color("8fbc6a"), 0.9, 0.55, 1.4)
	# the tide mark, broken for the doors: [from, to] along each wall
	for run in [[0.0, 2.62], [4.58, 12.0]]:
		_mark(weed, Vector3(run[0], 0, 0.012), Vector3(run[1], 0, 0.012))
	for run in [[0.0, 6.46], [8.42, 12.0]]:
		_mark(weed, Vector3(run[0], 0, 7.788), Vector3(run[1], 0, 7.788))
	_mark(weed, Vector3(0.012, 0, 0.0), Vector3(0.012, 0, 7.8))
	for run in [[0.0, 2.92], [4.88, 7.8]]:
		_mark(weed, Vector3(11.988, 0, run[0]), Vector3(11.988, 0, run[1]))

## weed up the foot of a wall, its top edge ragged
func _mark(m: Material, a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.12) + 1
	surf(root, m, n, 1, func(u: float, v: float) -> Vector3:
		var p := a.lerp(b, u)
		var s := p.x * 5.3 + p.z * 7.1
		return p + Vector3(0, v * (0.42 + 0.09 * sin(s) + 0.06 * sin(s * 3.7)), 0))
