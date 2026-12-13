extends "res://scripts/shell_props.gd"
## The Infirmary: white-tiled to shoulder height, scrubbed boards, beams, tall windows over the beds, and its furniture
## made as it is made (12 Dec 2026; the polish layer had boxes): six iron bedsteads with soft mattresses, wool blankets
## and turned-down sheets, the tonic dresser with its glass bottles, the nurse's desk and stool, a folding screen, a shelf
## of books on forged brackets, enamel pendant lamps. `--noinfirmarydress` shows the old room.
const BLANKETS := [Color("9fb4c8"), Color("c8a8a8"), Color("a8bc9c"), Color("d0c098"), Color("b0a8c8"), Color("a8c0c0")]

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noinfirmarydress"):
		return
	cfg = {"L": 8.0, "W": 5.5, "H": 3.2, "plaster": Color("e8dfc8"), "ceiling": Color("e8e0cc"), "dado": "glazed", "dado_top": 1.5, "dado_tint": Color("f4f4f0"),
		"floor": "boards", "floor_tint": Color("cfc0a2"), "beams": [["x", 1.8], ["x", 3.7]], "day": 3.2, "lamp_scale": 2.0, "seed": 47,
		"holes": {"s": [[0.6, 1.6, 0.0, 2.1, false]], "n": [[1.4, 2.2, 1.35, 2.55, true], [3.8, 4.6, 1.35, 2.55, true], [6.2, 7.0, 1.35, 2.55, true]]},
		"kill": [[1.2, 1.1, 0.0, 2.4, 2.7, 0.3], [3.6, 1.1, 0.0, 4.8, 2.7, 0.3], [6.0, 1.1, 0.0, 7.2, 2.7, 0.3],
			[0.65, -0.1, 0.0, 7.75, 0.69, 1.9], [0.65, -0.1, 0.0, 7.75, 1.15, 0.2], [0.65, -0.1, 1.7, 7.75, 0.85, 1.9],      # the six beds (not the cat on one)
			[0.78, 0.0, 4.3, 2.22, 0.8, 5.06],      # the desk (not the things on it)
			[1.25, 0.0, 3.75, 1.75, 0.52, 4.25],      # the stool
			[7.3, 0.0, 2.55, 8.0, 1.79, 4.25],      # the tonic cabinet and its bottles (not the vases on top)
			[3.65, 0.0, 3.0, 5.35, 1.65, 3.45],      # the screen
			[0.0, 1.35, 2.35, 0.3, 1.9, 3.65],      # the book shelf and its black brackets
			[2.3, 2.3, 2.5, 2.9, 3.2, 3.1], [5.1, 2.3, 2.5, 5.7, 3.2, 3.1]]}      # the pendant lamps
	build_shell(r)
	prop_materials()
	for i in 6:
		iron_bed(spot(1.2 + 1.2 * i, 0.06), 0.9, 1.74, BLANKETS[i], 0.6)
	table(spot(1.5, 5.06, PI), 1.4, 0.7, 0.8, oak, 2)
	stool(spot(1.5, 4.0), 0.46, 0.17, oak, Color("c8d0c0"))
	_dresser()
	screen(spot(3.73, 3.17), 3, 0.5, 1.62, Color("f0e6cc"), [0.12, -0.12, 0.12])
	wall_shelf("w", u_of("w", 3.62), u_of("w", 2.38), 1.62, 0.24)
	books(on_wall("w", 0.0), u_of("w", 3.55), u_of("w", 2.45), 1.62, 0.2, 7, 0.24, 0.17)
	for x in [2.6, 5.4]:
		_pendant(x, 2.8, 2.42)
	finish_shell()

## the tonic dresser on the east wall: panelled cupboard, open shelves of bottles, big jars on the counter
func _dresser() -> void:
	var xf := on_wall("e", 3.4, 0.075)      # stands proud of the dado cap, as a real one would
	var tops: Array = dresser(xf, 1.6, 0.5, 0.9, 1.73, 2, oak, 0.42)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var tints := [Color(0.55, 0.3, 0.08, 0.6), Color(0.14, 0.24, 0.62, 0.55), Color(0.24, 0.46, 0.26, 0.5), Color(0.92, 0.95, 0.95, 0.28), Color(0.5, 0.14, 0.12, 0.55)]
	var kinds := ["round", "square-shoulder", "flask", "round"]
	for si in [1, 2]:
		var y: float = tops[si]
		var x := -0.7
		while x < 0.68:
			var k: String = kinds[r.randi() % kinds.size()]
			var s := r.randf_range(0.85, 1.25)
			bottle(xf, Vector3(x, y, 0.2 + r.randf_range(-0.04, 0.04)), k, tints[r.randi() % tints.size()], s)
			x += 0.075 * s + r.randf_range(0.01, 0.03)
	for i in 4:      # the big jars on the counter, and a brass scale
		bottle(xf, Vector3(-0.62 + i * 0.16, tops[0], 0.45), "jar", [Color(0.9, 0.95, 0.95, 0.3), Color(0.55, 0.3, 0.08, 0.5)][i % 2], 1.3)
	var sc := xf * Transform3D(Basis.IDENTITY, Vector3(0.45, tops[0], 0.42))
	obox(oak_dark, sc, Vector3(0, 0.02, 0), Vector3(0.26, 0.04, 0.12), 0.006)
	orod(brass, sc, Vector3(0, 0.04, 0), Vector3(0, 0.3, 0), 0.006, 8)
	orod(brass, sc, Vector3(-0.11, 0.3, 0), Vector3(0.11, 0.3, 0), 0.004, 6)
	for s in [-1.0, 1.0]:
		oturn(brass, sc, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.012), Vector2(0.055, 0.02), Vector2(0.0, 0.008)]), Vector3(s * 0.11, 0.16, 0), 18)
		for k in 3:
			var a := TAU * k / 3.0
			orod(brass, sc, Vector3(s * 0.11, 0.3, 0), Vector3(s * 0.11 + cos(a) * 0.05, 0.172, sin(a) * 0.05), 0.0012, 4)
	block_rect(7.7, 3.4, 0.6, 1.6)

## an enamel pendant lamp: a rod from the ceiling, a white enamelled shade, a glass globe with a warm light in it
func _pendant(x: float, z: float, y: float) -> void:
	rod(iron, Vector3(x, H, z), Vector3(x, y + 0.13, z), 0.007, 6)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.02), Vector2(0.0, 0.03)]), Vector3(x, H - 0.03, z), 12)
	turned(enamel_m, PackedVector2Array([Vector2(0.03, 0.13), Vector2(0.06, 0.12), Vector2(0.16, 0.05), Vector2(0.22, 0.0), Vector2(0.215, -0.006),
		Vector2(0.155, 0.04), Vector2(0.055, 0.105), Vector2(0.026, 0.115)]), Vector3(x, y, z), 32)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.12), Vector2(0.032, 0.12), Vector2(0.032, 0.15), Vector2(0.0, 0.155)]), Vector3(x, y, z), 14)
	var globe := StandardMaterial3D.new()
	globe.albedo_color = Color(1.0, 0.95, 0.85, 0.6)
	globe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	globe.emission_enabled = true
	globe.emission = Color(1.0, 0.82, 0.55)
	globe.emission_energy_multiplier = 1.6
	globe.roughness = 0.2
	no_shadow[globe] = true
	turned(globe, PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.04, -0.05), Vector2(0.055, -0.02), Vector2(0.05, 0.02), Vector2(0.028, 0.06), Vector2(0.026, 0.12), Vector2(0.0, 0.12)]), Vector3(x, y, z), 20)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.86, 0.62)
	l.light_energy = 0.7
	l.omni_range = 4.5
	l.shadow_enabled = false
	l.position = Vector3(x, y - 0.05, z)
	root.add_child(l)
