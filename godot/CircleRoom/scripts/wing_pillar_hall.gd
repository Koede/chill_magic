extends "res://scripts/hall_dress.gd"
## The Hall of Pillars, built as a stone forest (25 Dec 2026, Forest: fill out the thin places). The generated hall was
## twenty thin columns in a dim box, nothing to find your way by. Now:
##   pillars   squat drums on square plinths, their capitals opening into the vault like trees into a canopy, fan ribs
##             and all; a ring of them down each side so the forest runs to the walls
##   vault     one continuous fan vault, low (2.7 m at the capitals), rising only over the lamp into a tall dome: the one
##             place with air above it
##   lamp      the fire in the brazier is the hall's one strong light, so every pillar throws its shadow away from it
##   floor     flagstones, with a pale path worn from each way in to the lamp ("Found the lamp. Followed it. Fine.")
##   hum       a thin carved band on each pillar that lights in turn, outward from the lamp: the stones that still hum
## `--nopillardress` shows the old hall.

const LAMP := Vector2(12.0, 9.0)
const CAP := 2.74            # where the vault springs off the capitals
const RISE := 1.15
const FAN := 1.7             # how far out a capital's fan reaches
const DOME_R := 4.3
const DOME_TOP := 5.7
const STEP := 0.15
const TALLY := Vector2(19.5, 15.0)      # the pillar with the tally cut in it
## the generated hall's pillars, then the two new ranks by the side walls
const PILLARS := [Vector2(4.5, 3), Vector2(4.5, 6), Vector2(4.5, 12), Vector2(4.5, 15), Vector2(7.5, 3), Vector2(7.5, 6),
	Vector2(7.5, 12), Vector2(7.5, 15), Vector2(16.5, 3), Vector2(16.5, 6), Vector2(16.5, 12), Vector2(16.5, 15),
	Vector2(19.5, 3), Vector2(19.5, 6), Vector2(19.5, 12), Vector2(19.5, 15), Vector2(4.5, 9), Vector2(19.5, 9),
	Vector2(12, 3), Vector2(12, 15), Vector2(1.5, 3), Vector2(1.5, 6), Vector2(1.5, 12), Vector2(1.5, 15),
	Vector2(22.5, 3), Vector2(22.5, 6), Vector2(22.5, 12), Vector2(22.5, 15)]
## the worn ways in: west, east, the catacomb stair (south) and the warm pillar (north), each ending at the dais
const PATHS := [
	[Vector2(0.3, 9.0), Vector2(3.0, 9.3), Vector2(6.0, 8.2), Vector2(8.4, 9.2), Vector2(10.6, 9.0)],
	[Vector2(23.7, 9.0), Vector2(21.0, 8.6), Vector2(18.0, 9.8), Vector2(15.6, 8.8), Vector2(13.4, 9.0)],
	[Vector2(12.0, 17.7), Vector2(12.2, 16.3), Vector2(10.9, 14.6), Vector2(11.8, 12.4), Vector2(12.0, 10.4)],
	[Vector2(14.25, 0.3), Vector2(14.2, 2.2), Vector2(13.0, 4.2), Vector2(13.6, 6.0), Vector2(12.4, 7.6)]]

var fire_light: OmniLight3D
var hum: Array = []          # one material per ring of pillars out from the lamp
var fires: Array = []

func light_scale(n: String) -> float:
	if Slot.has(self, "--nopillardress"):
		return 1.0
	return 0.4 if n.begins_with("n_lamp") else 1.0

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--nopillardress"):
		return
	L = 24.0
	W = 18.0
	H = 6.4
	rng.seed = 1902
	root = Node3D.new()
	root.name = "PillarDress"
	room.add_child(root)
	hide_old(["pl_", "n_floor", "n_ceiling", "cornice_", "rib", "monolith", "lintel", "bz_fire"], [])
	base_materials()
	var vault := world(Kit.pbr("rustic_stone_wall", Color("8d8272"), 1.6, 0.8, 0.0, 1.0))
	vault.cull_mode = BaseMaterial3D.CULL_DISABLED
	var drum := world(Kit.pbr("dressed_stone", Color("a89a84"), 0.9, 1.1, 0.0, 0.85))
	var trim := world(Kit.pbr("dressed_stone", Color("c4b596"), 0.9, 0.9, 0.0, 0.8))
	var walls := world(Kit.pbr("rustic_stone_wall", Color("9a8a74"), 1.8, 1.0, 0.0, 1.0))
	for m in room.find_children("n_wall_*", "MeshInstance3D", true, false):
		m.material_override = walls
	for m in room.find_children("prop_screen*", "MeshInstance3D", true, false):
		m.material_override = drum
	flag_floor(0.0, 0.0, L, W, [0.7, 0.55, 0.85, 0.6], 0.55, 1.2)
	_paths()
	_vault(vault, trim)
	for p in PILLARS:
		_pillar(p, drum, trim)
	flush()
	_fire()
	print("pillar hall: dressed, %d pillars, %d cells blocked" % [PILLARS.size(), blocked])

## the underside of the vault at (x, z)
func height(x: float, z: float) -> float:
	var at := Vector2(x, z)
	var d := 99.0
	for p in PILLARS:
		d = minf(d, at.distance_to(p) - 0.6)
	var y := CAP + RISE * sin(clampf(d / FAN, 0.0, 1.0) * PI / 2.0)
	var r := at.distance_to(LAMP) / DOME_R
	if r < 1.0:
		y = maxf(y, CAP + (DOME_TOP - CAP) * sqrt(1.0 - r * r))
	return y

func _vault(stone_: Material, trim: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := int(round(L / STEP))
	var nz := int(round(W / STEP))
	for j in nz + 1:
		for i in nx + 1:
			st.add_vertex(Vector3(i * STEP, height(i * STEP, j * STEP), j * STEP))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var b := a + nx + 1
			for v in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = stone_
	mi.name = "dress_vault"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# eight ribs fanning off each capital, as far as the vault is still climbing
	for p in PILLARS:
		for k in 8:
			var dir := Vector2.from_angle(k * PI / 4.0)
			var pts := []
			var last := -1.0
			for s in 10:
				var q: Vector2 = p + dir * (0.55 + s * FAN / 9.0)
				if q.x < 0.05 or q.y < 0.05 or q.x > L - 0.05 or q.y > W - 0.05:
					break
				var y := height(q.x, q.y)
				if y < last - 0.02:
					break
				last = y
				pts.append(Vector3(q.x, y - 0.03, q.y))
			rib(trim, pts, 0.07, 0.08)
	# the dome: sixteen ribs to a boss at the crown, and a ring where it springs
	for k in 16:
		var dir := Vector2.from_angle(k * PI / 8.0 + PI / 16.0)
		var pts := []
		for s in 17:
			var q := LAMP + dir * (DOME_R * (0.06 + 0.94 * s / 16.0))
			pts.append(Vector3(q.x, height(q.x, q.y) - 0.05, q.y))
		rib(trim, pts, 0.1, 0.12)
	ring(trim, Vector3(LAMP.x, DOME_TOP - 0.1, LAMP.y), 0.3, 0.09)

func _pillar(p: Vector2, drum: Material, trim: Material) -> void:
	var at := Vector3(p.x, 0.0, p.y)
	var tallied := p.is_equal_approx(TALLY)
	var k := 0.66 if tallied else 1.0      # the old one with the writing on it is a slimmer stone
	var thin := Basis.IDENTITY.scaled(Vector3(k, 1.0, k))
	var turn_ := rng.randf_range(-0.04, 0.04)      # hand laid: none quite square to its neighbour
	box(trim, Vector3(1.08, 0.16, 1.08), at + Vector3(0, 0.08, 0), 0.02, turn_)
	turned(trim, PackedVector2Array([Vector2(0.0, 0.15), Vector2(0.53, 0.15), Vector2(0.55, 0.22), Vector2(0.5, 0.28), Vector2(0.44, 0.32), Vector2(0.0, 0.32)]), at, 20, thin)
	turned(drum, PackedVector2Array([Vector2(0.0, 0.31), Vector2(0.44, 0.31), Vector2(0.475, 0.9), Vector2(0.48, 1.35), Vector2(0.455, 1.9), Vector2(0.39, 2.3), Vector2(0.0, 2.3)]), at, 20, thin)
	turned(trim, PackedVector2Array([Vector2(0.0, 2.29), Vector2(0.41, 2.29), Vector2(0.43, 2.34), Vector2(0.38, 2.37), Vector2(0.45, 2.42), Vector2(0.58, 2.53), Vector2(0.62, 2.62), Vector2(0.0, 2.62)]), at, 20, thin)
	box(trim, Vector3(1.22, 0.16, 1.22), at + Vector3(0, 2.69, 0), 0.02, turn_)
	block_rect(p.x, p.y, 1.0, 1.0)
	var band := int(p.distance_to(LAMP) / 2.2)
	while hum.size() <= band:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("3a4238")
		m.roughness = 0.7
		m.emission_enabled = true
		m.emission = Color("5fc8a4")
		no_shadow[m] = true
		hum.append(m)
	if tallied:
		_tally(p)
		return
	ring(hum[band], at + Vector3(0, 1.45, 0), 0.476, 0.008)
	# the carver's mark on the face turned from the lamp: an arrow that points back to it
	var away := (p - LAMP).normalized()
	var face := at + Vector3(away.x, 0, away.y) * 0.49
	var side := Vector3(-away.y, 0, away.x)
	for s in [-1.0, 1.0]:
		beam(hum[band], face + Vector3(0, 1.2, 0), face + side * s * 0.065 + Vector3(0, 1.11, 0), 0.012, 0.002)

## "A tally of marks": four strokes and a bar through, scratched pale, on the faces you come up to
func _tally(p: Vector2) -> void:
	var chalk := Kit.flat(Color("e6dcc4"), 0.9)
	for turn_ in [0.0, PI * 0.5, PI, PI * 1.5]:
		var out := (LAMP - p).normalized().rotated(turn_)
		var face := Vector3(p.x, 0, p.y) + Vector3(out.x, 0, out.y) * 0.325
		var side := Vector3(-out.y, 0, out.x)
		for g in 5:
			var y := 1.62 - 0.13 * g
			var x := rng.randf_range(-0.12, -0.04) + (0.1 if g % 2 else 0.0)
			for n in 4:
				var a := face + side * (x + n * 0.022) + Vector3(0, y, 0)
				beam(chalk, a, a + side * rng.randf_range(-0.006, 0.01) + Vector3(0, 0.08, 0), 0.006, 0.001)
			beam(chalk, face + side * (x - 0.02) + Vector3(0, y + 0.02, 0), face + side * (x + 0.085) + Vector3(0, y + 0.065, 0), 0.006, 0.001)

## the ways people have walked: paler, smoother stones laid a hair proud of the floor
func _paths() -> void:
	var worn: Array = []
	for c in ["d8ccae", "cbbd9e", "e2d6ba"]:
		worn.append(world(Kit.pbr("dressed_stone", Color(c), 0.8, 0.5, 0.0, 0.55)))
	for path in PATHS:
		for i in path.size() - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var d := b - a
			var n := int(d.length() / 0.3) + 1
			var side := Vector2(-d.y, d.x).normalized()
			for s in n:
				for k in [-1.0, 0.0, 1.0]:
					if k != 0.0 and rng.randf() < 0.45:
						continue
					var q: Vector2 = a + d * (float(s) / n) + side * (k * 0.3 + rng.randf_range(-0.07, 0.07))
					box(worn[rng.randi() % 3], Vector3(rng.randf_range(0.22, 0.34), 0.02, rng.randf_range(0.22, 0.34)),
						Vector3(q.x, 0.026 + rng.randf() * 0.004, q.y), 0.006, rng.randf() * PI)

func _fire() -> void:
	# tongues of fire: orange and red outside, a small yellow heart
	var mats_ := []
	for e in [["ff6a14", 2.6], ["ff9a2a", 3.0], ["ffd070", 3.4]]:
		var m := flame.duplicate() as StandardMaterial3D
		m.emission = Color(e[0])
		m.emission_energy_multiplier = e[1]
		mats_.append(m)
	var tongue := Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.03), Vector2(0.09, 0.1), Vector2(0.06, 0.2), Vector2(0.028, 0.31), Vector2(0.0, 0.44)]), 7)
	for f in [[0.0, 0.0, 1.35, 0], [0.19, 0.05, 1.0, 0], [-0.17, -0.1, 1.1, 0], [0.02, 0.2, 0.85, 0], [-0.19, 0.13, 0.75, 1], [0.12, -0.17, 0.9, 1], [0.03, 0.02, 0.8, 2], [-0.07, -0.02, 0.6, 2]]:
		var fl := MeshInstance3D.new()
		fl.mesh = tongue
		fl.material_override = mats_[f[3]]
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.position = Vector3(LAMP.x + f[0], 1.62, LAMP.y + f[1])
		fl.scale = Vector3.ONE * f[2]
		fl.name = "dress_flame"
		root.add_child(fl)
		fires.append([fl, rng.randf() * 6.0, f[2]])
	fire_light = OmniLight3D.new()
	fire_light.position = Vector3(LAMP.x, 2.35, LAMP.y)
	fire_light.light_color = Color(1.0, 0.66, 0.34)
	fire_light.light_energy = 5.0
	fire_light.omni_range = 15.0
	fire_light.omni_attenuation = 1.1
	fire_light.shadow_enabled = true
	root.add_child(fire_light)

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	for f in fires:
		(f[0] as Node3D).scale = Vector3(1.0, 1.0 + 0.18 * sin(t * 9.0 + f[1] * 5.0) + 0.1 * sin(t * 17.0 + f[1]), 1.0) * f[2]
	if fire_light != null:
		fire_light.light_energy = 5.0 + 0.35 * sin(t * 9.0) + 0.2 * sin(t * 17.0 + 2.0)
	for i in hum.size():      # one slow note, passed outward from the lamp, ring by ring
		(hum[i] as StandardMaterial3D).emission_energy_multiplier = 0.06 + 0.8 * pow(maxf(0.0, sin(t * 1.1 - i * 0.8)), 6.0)
