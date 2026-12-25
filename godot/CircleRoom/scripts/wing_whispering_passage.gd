extends Node
## The Whispering Passage's candle niches and listening grille (25 Dec). The generated props were flat black boxes on the
## wall. Each niche is now a little stone arch with a lit candle that flickers; the grille is a brass lattice with the
## lamplight of the room behind it coming through, rising and falling with the voices. Doors, walls and lamps are untouched.

const Kit := preload("res://scripts/fine_kit.gd")
## [x, the wall's face z, +1 if the wall faces +z (north wall) else -1]
const NICHES := [[3.0, 0.0, 1.0], [7.0, 1.3, -1.0], [10.5, 0.0, 1.0]]
const GRILLE := [5.0, 0.0, 1.0]

var room: Node3D
var flames := []      # [light, flame mesh, phase]
var voices: OmniLight3D
var glow: StandardMaterial3D
var t := 0.0

func setup(r: Node3D) -> void:
	room = r
	for n in ["prop_candle_niche_a", "prop_candle_niche_b", "prop_candle_niche_c", "prop_grille"]:
		if room.nodes.has(n):
			room.nodes[n].visible = false
			room.nodes[n].set_meta("aim_hidden", true)
	var stone := Kit.pbr("dressed_stone", Color("b8a488"), 0.6, 0.9, 0.0, 0.9)
	var soot := Kit.flat(Color("24140c"), 0.95)
	var wax := Kit.flat(Color("e8d8b0"), 0.6)
	var brass := Kit.pbr("brass_aged", Color("c89a48"), 0.3, 0.6, 0.3, 0.4)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(2.2, 1.35, 0.55)
	for i in NICHES.size():
		var x: float = NICHES[i][0]
		var z: float = NICHES[i][1]
		var d: float = NICHES[i][2]
		# the back of the recess, its jambs, a sill that stands proud and an arch of seven voussoirs
		_box(soot, Vector3(0.36, 0.34, 0.01), Vector3(x, 1.45, z + d * 0.006))
		_disc(soot, 0.18, Vector3(x, 1.62, z + d * 0.006))
		for s in [-1.0, 1.0]:
			_box(stone, Vector3(0.07, 0.36, 0.09), Vector3(x + s * 0.215, 1.44, z + d * 0.045))
		_box(stone, Vector3(0.56, 0.06, 0.15), Vector3(x, 1.25, z + d * 0.07))
		for k in 7:
			var a := PI * (k + 0.5) / 7.0
			var v := _box(stone, Vector3(0.095, 0.075, 0.09), Vector3(x + cos(a) * 0.215, 1.62 + sin(a) * 0.215, z + d * 0.045))
			v.rotation.z = a - PI / 2.0
		var h := 0.16 - 0.03 * i
		_cyl(wax, 0.028, h, Vector3(x, 1.28 + h / 2.0, z + d * 0.08))
		_cyl(brass, 0.05, 0.012, Vector3(x, 1.286, z + d * 0.08))
		var f := _ball(fire, 0.017, Vector3(x, 1.28 + h + 0.028, z + d * 0.08))
		f.scale = Vector3(1.0, 1.9, 1.0)
		var l := _light(Color("ffaa55"), 0.55, 1.9, Vector3(x, 1.28 + h + 0.06, z + d * 0.16))
		flames.append([l, f, 2.1 * i])
	# the grille: warm light behind crossed brass bars in a riveted frame
	var x: float = GRILLE[0]
	var z: float = GRILLE[1]
	glow = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.62, 0.3, 0.09)
	_box(glow, Vector3(0.6, 0.4, 0.008), Vector3(x, 1.7, z + 0.006))
	for k in range(-5, 6):
		for s in [-1.0, 1.0]:
			# a diagonal bar clipped to the 0.6 x 0.4 opening: y = s * (dx - c)
			var c := k * 0.1
			var x0 := maxf(-0.3, c - 0.2)
			var x1 := minf(0.3, c + 0.2)
			if x1 - x0 < 0.02:
				continue
			var mid := (x0 + x1) / 2.0
			var bar := _box(brass, Vector3((x1 - x0) * sqrt(2.0), 0.012, 0.012), Vector3(x + mid, 1.7 + s * (mid - c), z + 0.02))
			bar.rotation.z = s * PI / 4.0
	for s in [-1.0, 1.0]:
		_box(brass, Vector3(0.68, 0.04, 0.035), Vector3(x, 1.7 + s * 0.22, z + 0.022))
		_box(brass, Vector3(0.04, 0.4, 0.035), Vector3(x + s * 0.32, 1.7, z + 0.022))
		for u in [-1.0, 1.0]:
			_ball(brass, 0.016, Vector3(x + s * 0.32, 1.7 + u * 0.22, z + 0.045))
	voices = _light(Color("ff9a40"), 0.6, 2.2, Vector3(x, 1.7, z + 0.22))

func _add(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(m)
	return m

func _box(mat: Material, size: Vector3, at: Vector3) -> MeshInstance3D:
	return _add(Kit.block(size, minf(0.006, minf(size.y, size.z) / 3.0)), mat, at)

func _cyl(mat: Material, radius: float, h: float, at: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = h
	return _add(c, mat, at)

func _disc(mat: Material, radius: float, at: Vector3) -> void:
	_cyl(mat, radius, 0.01, at).rotation.x = PI / 2.0

func _ball(mat: Material, radius: float, at: Vector3) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = radius
	b.height = radius * 2.0
	return _add(b, mat, at)

func _light(colour: Color, energy: float, reach: float, at: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	room.add_child(l)
	return l

func _process(dt: float) -> void:
	t += dt
	for f in flames:
		var k: float = 1.0 + 0.13 * sin(t * 9.0 + f[2]) + 0.08 * sin(t * 23.0 + f[2] * 3.0)
		f[0].light_energy = 0.55 * k
		f[1].scale = Vector3(1.0, 1.9 * k, 1.0)
	if voices != null:
		# somebody talking on the other side: slow swells with a quicker chatter on top
		var v := 0.75 + 0.2 * sin(t * 1.3) + 0.12 * sin(t * 5.7) * maxf(0.0, sin(t * 0.7))
		voices.light_energy = 0.6 * v
		glow.albedo_color = Color(0.62, 0.3, 0.09) * v
