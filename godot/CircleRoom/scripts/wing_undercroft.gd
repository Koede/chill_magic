extends "res://scripts/hall_dress.gd"
## The Undercroft, built properly (11 Dec 2026). The generated hall was a box with a painted stone texture, six slabs for
## "ribs", a stack of cylinders for barrels and a lump for the trunk. It is the passage under the Entrance Hall, "a low
## vaulted passage under the hall, lit by hanging lanterns, with a stair down at one end and the cellars at the other",
## in the moss-grown wizard keep style (ashlar, round arches, moss in the joints).
##   walls      ashlar: every stone laid by hand in courses of different heights, lengths and depths, each chamfered, in
##              three tints of the same stone; the mortar behind them as its own darker surface; they stop at each
##              door's surround
##   moss       cushion moss (model/polish/tex/moss, grown by scripts/godot/make_moss.py) in drifts along the foot of the
##              walls, the floor's edge, the arches' crowns and joints: a few hundred flattened cushions
##   floor      worn flagstones in two courses with a drainage channel between them, a little black water in it
##   arches     three segmental stone arches across the passage on corbels, each of voussoirs with a keystone, their crowns
##              meeting the joists
##   ceiling    the underside of the Entrance Hall's floor: oak joists every 45 cm across, boards above, a wall plate
##   lanterns   three iron lanterns on chains from the joists (hall_dress.gd lantern), a candle in each, the cage's shadows
##   casks      a rack of seven coopered barrels against the south wall: staves, hoops, bungs, chalk tallies on the heads
##   trunk      the costume trunk, iron-bound, its lid thrown back: a paper crown, a wooden sword, a dragon's head in felt
## `--noundercroftdress` shows the old passage.

const DOORS := {"n": [[5.04, 6.96], [10.04, 11.96]], "s": [[10.54, 12.46], [2.04, 3.96]], "w": [[0.54, 2.46]], "e": [[0.54, 2.46]]}
const WALL_TOP := 2.88
const GAP := [5.43, 6.25, 0.86]      # behind the old trunk, by the way into the Green Room (secret_doors.gd): from, to, how high
const ARCHES := [4.2, 8.3, 13.3]
const SPRING := 2.3
const LAMPS := [3.0, 7.5, 12.0]

var moss: StandardMaterial3D
var ashlar: Array = []
var chalk: StandardMaterial3D
var water: StandardMaterial3D
var flames: Array = []
var _moss_mesh: ArrayMesh

func light_scale(n: String) -> float:
	return 0.5 if n.begins_with("n_lamp") and not Slot.has(self, "--noundercroftdress") else 1.0

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--noundercroftdress"):
		return
	L = 14.0
	W = 3.0
	H = 3.0
	rng.seed = 5531
	root = Node3D.new()
	root.name = "UndercroftDress"
	room.add_child(root)
	hide_old(["skirt_", "cornice_", "prop_", "lampchain", "lampcup", "lampfoot", "glow_p", "n_floor", "n_ceiling", "n_wall_", "rib"], [])
	base_materials()
	moss = Kit.pbr("moss", Color("e8f0d8"), 0.5, 1.0, 0.0, 0.95)
	no_shadow[moss] = true
	chalk = Kit.flat(Color("e8e4d6"), 0.9)
	water = Kit.flat(Color(0.07, 0.12, 0.12), 0.16)
	water.metallic_specular = 1.0
	for c in ["a39a8a", "958c7c", "ada392", "8a8272"]:
		ashlar.append(world(Kit.pbr("dressed_stone", Color(c), 0.8, 1.1, 0.0, 0.88)))
	mortar = world(Kit.pbr("rustic_stone_wall", Color("4a443c"), 1.0, 0.6, 0.0, 1.0))
	_floor()
	_walls()
	_ceiling()
	_arches()
	_lanterns()
	_casks()
	_trunk()
	flush()
	_lights()
	print("undercroft: dressed, %d cells blocked, %d flames" % [blocked, flames.size()])

# ---------------------------------------------------------------- the floor and its channel

func _floor() -> void:
	flag_floor(0.0, 0.0, L, 1.43, [0.7, 0.72], 0.7, 1.3)
	flag_floor(0.0, 1.57, L, W, [0.7, 0.72], 0.7, 1.3)
	# the drainage channel between the two courses: a stone-lined gutter with a little water lying in it
	span(mortar, Vector3(0.0, -0.06, 1.43), Vector3(L, -0.02, 1.57), 0.0)
	span(water, Vector3(0.0, -0.028, 1.45), Vector3(L, -0.022, 1.55), 0.0)
	# a shallow puddle where a flag has sunk by the stair end
	var puddle := Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.45, 0.004), Vector2(0.0, 0.004)]), 24)
	add(water, puddle, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.65)), Vector3(12.4, 0.026, 2.2)))
	for k in 5:      # the thresholds, worn hollow
		pass
	span(stone, Vector3(0.0, 0.0, 0.54), Vector3(0.24, 0.032, 2.46), 0.008)
	span(stone, Vector3(L - 0.24, 0.0, 0.54), Vector3(L, 0.032, 2.46), 0.008)
	for x in [6.0, 11.0]:
		span(stone, Vector3(x - 0.96 + 0.16, 0.0, 0.0), Vector3(x + 0.96 - 0.16, 0.032, 0.24), 0.008)
	for x in [11.0, 2.5]:
		span(stone, Vector3(x - 0.96 + 0.16, 0.0, W - 0.24), Vector3(x + 0.96 - 0.16, 0.032, W), 0.008)

# ---------------------------------------------------------------- ashlar walls

func _walls() -> void:
	for wall in ["n", "s", "w", "e"]:
		var holes: Array = (DOORS[wall] as Array).duplicate(true)
		if wall == "n" and not Slot.has(self, "--plaindoors"):
			holes.remove_at(0)      # no door behind the old trunk: the wall runs on, with a gap in its foot (GAP)
		for r in runs(wall, holes):
			_ashlar(wall, r[0], r[1])
	# the end walls and the corners are all one stone: close the gaps at the corners with quoins
	for cx in [0.0, L - 0.14]:
		for cz in [0.0, W - 0.14]:
			var y := 0.0
			var k := 0
			while y < WALL_TOP - 0.05:
				var h := 0.3 + 0.04 * (k % 2)
				var wide := 0.34 if k % 2 == 0 else 0.22
				var x0: float = cx if cx == 0.0 else cx + 0.14 - wide
				span(ashlar[k % ashlar.size()], Vector3(x0, y + 0.004, cz), Vector3(x0 + wide, minf(y + h, WALL_TOP) - 0.004, cz + 0.14), 0.008)
				y += h
				k += 1

## stones laid in courses on a mortar bed: heights 22-38 cm, lengths 38-95 cm, depths 4-10 cm, each chamfered
func _ashlar(wall: String, u0: float, u1: float) -> void:
	var f := frame(wall)
	var gap := wall == "n" and u0 < GAP[0] and u1 > GAP[1]
	if gap:
		wspan(mortar, f, Vector3(u0, 0.0, 0.0), Vector3(GAP[0], WALL_TOP, 0.03), 0.0)
		wspan(mortar, f, Vector3(GAP[0], GAP[2], 0.0), Vector3(GAP[1], WALL_TOP, 0.03), 0.0)
		wspan(mortar, f, Vector3(GAP[1], 0.0, 0.0), Vector3(u1, WALL_TOP, 0.03), 0.0)
	else:
		wspan(mortar, f, Vector3(u0, 0.0, 0.0), Vector3(u1, WALL_TOP, 0.03), 0.0)
	var y := 0.0
	var course := 0
	while y < WALL_TOP - 0.02:
		var ch := rng.randf_range(0.24, 0.36)
		if y + ch > WALL_TOP - 0.1:
			ch = WALL_TOP - y
		var u := u0 + (0.0 if course % 2 == 0 else rng.randf_range(0.12, 0.3))
		while u < u1 - 0.01:
			var len_ := rng.randf_range(0.4, 0.95)
			var a := maxf(u, u0)
			var b := minf(u + len_, u1)
			if u1 - b < 0.22:
				b = u1
			if gap and y < GAP[2] - 0.1 and b > GAP[0] and a < GAP[1]:      # stones stop at the gap, and go on after it
				if a < GAP[0] - 0.05:
					b = GAP[0]
				else:
					a = GAP[1]
					b = maxf(b, GAP[1] + 0.3)
					u = b - len_
			if b - a > 0.05:
				var depth := rng.randf_range(0.05, 0.1)
				var mat: StandardMaterial3D = ashlar[rng.randi() % ashlar.size()]
				var y0 := y + 0.006
				var y1 := y + ch - 0.006
				wspan(mat, f, Vector3(a + 0.006, y0, 0.0), Vector3(b - 0.006, y1, depth), 0.011)
				# a few stones carry a mason's mark, scratched
				if rng.randf() < 0.025 and y1 - y0 > 0.2:
					wspan(Kit.flat(Color(0.12, 0.1, 0.08), 0.9), f, Vector3((a + b) / 2.0 - 0.003, y0 + 0.06, depth - 0.001), Vector3((a + b) / 2.0 + 0.003, y1 - 0.06, depth + 0.002), 0.0)
					wspan(Kit.flat(Color(0.12, 0.1, 0.08), 0.9), f, Vector3((a + b) / 2.0 - 0.05, y0 + 0.06, depth - 0.001), Vector3((a + b) / 2.0 + 0.003, y0 + 0.066, depth + 0.002), 0.0)
				# moss: along the foot, thinning upward, and on a few stones' tops
				var low := 1.0 - clampf((y + ch / 2.0) / 1.1, 0.0, 1.0)
				if rng.randf() < 0.55 * low * low + 0.012:
					_moss_on_wall(f, rng.randf_range(a, b), y + rng.randf_range(0.0, ch), depth, rng.randf_range(0.04, 0.1 + 0.08 * low))
			u += len_
		y += ch
		course += 1

func moss_mesh() -> ArrayMesh:
	if _moss_mesh == null:
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 10
		sm.rings = 6
		_moss_mesh = ArrayMesh.new()
		_moss_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sm.get_mesh_arrays())
	return _moss_mesh

## a flattened cushion of moss on a wall's face (flat along the wall's w), a few overlapping lumps
func _moss_on_wall(f: Transform3D, u: float, v: float, w: float, r: float) -> void:
	for i in rng.randi_range(2, 4):
		var du := rng.randf_range(-r, r) * 0.8
		var dv := rng.randf_range(-r, r) * 0.6
		var rr := r * rng.randf_range(0.5, 1.0)
		var sc := Basis.IDENTITY.scaled(Vector3(rr, rr * 0.8, rr * 0.38))
		add(moss, moss_mesh(), Transform3D(f.basis * sc, f * Vector3(u + du, v + dv, w - 0.005)))

func _moss_on_floor(x: float, z: float, r: float) -> void:
	for i in rng.randi_range(2, 4):
		var rr := r * rng.randf_range(0.5, 1.0)
		var sc := Basis.IDENTITY.scaled(Vector3(rr, rr * 0.3, rr * 0.9))
		add(moss, moss_mesh(), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * sc, Vector3(x + rng.randf_range(-r, r) * 0.7, 0.012, z + rng.randf_range(-r, r) * 0.5)))

# ---------------------------------------------------------------- joists and boards: the Entrance Hall's floor above

func _ceiling() -> void:
	# boards laid over the joists, and the joists across the passage every 45 cm, on a wall plate along each wall
	span(boards, Vector3(0.0, 2.985, 0.0), Vector3(L, 3.0, W), 0.0)
	for side in [[0.0, 1.0], [W, -1.0]]:
		span(oak_beam, Vector3(0.0, WALL_TOP, side[0]), Vector3(L, 2.99, side[0] + side[1] * 0.16), 0.01)
	var n := int(L / 0.45)
	for i in n:
		var x := (i + 0.5) * L / n
		var thick := 0.1 + rng.randf_range(-0.012, 0.012)
		span(oak_beam, Vector3(x - thick / 2.0, 2.88, 0.12), Vector3(x + thick / 2.0, 2.99, W - 0.12), 0.01)
	# between the joists, the boards' underside shows dark and old
	for fl in room.find_children("n_ceiling", "MeshInstance3D", true, false):
		fl.visible = false

# ---------------------------------------------------------------- the three stone arches

func _arches() -> void:
	for ax in ARCHES:
		var n := 14
		var pts := []
		for i in n + 1:
			var a := PI * float(i) / n
			# a segmental arch: the intrados from the springing (2.3) at the walls to 2.85 at the crown
			var z := W / 2.0 - cos(a) * W / 2.0 * 0.995
			var y := SPRING + (2.86 - SPRING) * sin(a)
			pts.append(Vector3(ax, y, z))
		for i in n:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var mat: StandardMaterial3D = ashlar[i % ashlar.size()]
			# a voussoir: a block wedged along the curve, deeper than the line it follows
			var d := b - a
			var ext := d.normalized() * 0.01
			beam(mat, a - ext - Vector3(0, 0.1, 0), b + ext - Vector3(0, 0.1, 0), 0.5, 0.012, 0.3)
		# the keystone, a hand longer, and corbels where the arch lands
		span(ashlar[1], Vector3(ax - 0.27, 2.72, W / 2.0 - 0.13), Vector3(ax + 0.27, 2.97, W / 2.0 + 0.13), 0.012)
		for side in [0.0, W - 0.28]:
			span(stone, Vector3(ax - 0.3, 2.14, side), Vector3(ax + 0.3, 2.3, side + 0.28), 0.012)
			span(stone, Vector3(ax - 0.27, 2.0, side + (0.04 if side == 0.0 else 0.0)), Vector3(ax + 0.27, 2.14, side + 0.24), 0.01)
		for k in 7:      # moss on the arch's crown and where it springs
			_moss_on_floor_like(Vector3(ax + rng.randf_range(-0.22, 0.22), 2.62 + rng.randf_range(0.0, 0.22), W / 2.0 + rng.randf_range(-0.8, 0.8)), 0.07)

func _moss_on_floor_like(p: Vector3, r: float) -> void:
	var sc := Basis.IDENTITY.scaled(Vector3(r, r * 0.5, r))
	add(moss, moss_mesh(), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * sc, p))

# ---------------------------------------------------------------- lanterns

func _lanterns() -> void:
	for x in LAMPS:
		var fl := lantern(x, 1.5, 2.18, 2.88)
		if fl != null:
			flames.append([fl, rng.randf() * 6.0])
	# moss drifts at the foot of the walls and along the floor's edge
	for i in 60:
		var x := rng.randf_range(0.2, L - 0.2)
		var north := rng.randf() < 0.5
		_moss_on_floor(x, 0.08 if north else W - 0.08, rng.randf_range(0.07, 0.16))

# ---------------------------------------------------------------- casks

## a cask lying on its side, its axis along z, standing (head to head) at (x, y, z): lathe of a belly, staves cut in, hoops
func cask(x: float, y: float, z: float, r: float, len_: float, wood: StandardMaterial3D) -> void:
	var half := len_ / 2.0
	var prof := PackedVector2Array([Vector2(0.0, -half), Vector2(r * 0.86, -half), Vector2(r * 0.9, -half + 0.02), Vector2(r * 0.97, -half * 0.55), Vector2(r, 0.0), Vector2(r * 0.97, half * 0.55), Vector2(r * 0.9, half - 0.02),
		Vector2(r * 0.86, half), Vector2(0.0, half)])
	# the lathe stands on y: lay it on its side along z
	var basis := Basis(Vector3(1, 0, 0), PI / 2.0)
	add(wood, Kit.lathe(prof, 24), Transform3D(basis, Vector3(x, y + r, z)))
	for hz in [-half * 0.86, -half * 0.5, half * 0.5, half * 0.86]:      # four iron hoops, each a slim torus following the belly
		var rr := r * (0.88 + 0.12 * (1.0 - pow(absf(hz) / half, 2.0) * 1.1))
		ring(iron, Vector3(x, y + r, z + hz), rr + 0.003, 0.0085, Basis(Vector3(1, 0, 0), PI / 2.0), 28)
	# the bung on the belly, and chalk tallies on the front head
	box(Kit.flat(Color(0.2, 0.14, 0.09), 0.8), Vector3(0.04, 0.012, 0.04), Vector3(x, y + 2.0 * r + 0.003, z), 0.003)
	var front := z + half + 0.0
	for k in rng.randi_range(2, 5):
		var cx := x - 0.07 + k * 0.035
		box(chalk, Vector3(0.006, 0.12, 0.003), Vector3(cx, y + r + 0.0, front + 0.001), 0.001, 0.0)
	if rng.randf() < 0.7:
		box(chalk, Vector3(0.17, 0.006, 0.003), Vector3(x, y + r, front + 0.0012), 0.001, 0.0)

func _casks() -> void:
	var wood := Kit.pbr("oak", Color("5e4634"), 0.5, 0.9, 0.0, 0.75)
	var zc := W - 0.5
	var r := 0.31
	var ln := 0.86
	# oak cradles: two rails along x under the bottom row
	for rz in [zc - 0.2, zc + 0.2]:
		span(oak_dark, Vector3(4.55, 0.0, rz - 0.04), Vector3(7.5, 0.07, rz + 0.04), 0.006)
	for k in 4:
		cask(4.95 + k * 0.66, 0.07, zc, r, ln, wood)
	for k in 3:
		cask(5.28 + k * 0.66, 0.07 + 0.52, zc, r, ln, wood)
	# wedges between them, and a stave leaning against the rack
	for k in 5:
		box(oak_dark, Vector3(0.05, 0.05, 0.12), Vector3(4.95 + k * 0.66 - 0.33, 0.07 + 0.02, zc + 0.3), 0.004, 0.0)
	_moss_on_floor(7.7, W - 0.4, 0.2)
	block_rect(6.0, zc, 3.1, 1.0)

# ---------------------------------------------------------------- the costume trunk

func _trunk() -> void:
	var x := 8.5
	var z := 0.36
	var wood := Kit.pbr("oak", Color("6a5040"), 0.5, 0.9, 0.0, 0.7)
	span(wood, Vector3(x - 0.45, 0.04, z - 0.25), Vector3(x + 0.45, 0.5, z + 0.25), 0.008)      # the box
	span(oak_dark, Vector3(x - 0.47, 0.0, z - 0.27), Vector3(x + 0.47, 0.05, z + 0.27), 0.008)      # its foot
	for bx in [-0.34, 0.34]:      # iron straps up the front, round the lid, with studs
		span(iron, Vector3(x + bx - 0.03, 0.04, z + 0.248), Vector3(x + bx + 0.03, 0.5, z + 0.262), 0.003)
		for k in 5:
			rod(iron, Vector3(x + bx, 0.09 + k * 0.09, z + 0.263), Vector3(x + bx, 0.09 + k * 0.09, z + 0.272), 0.011, 8)
	span(iron, Vector3(x - 0.47, 0.46, z - 0.27), Vector3(x + 0.47, 0.5, z - 0.25), 0.003)
	# its lid thrown back against the wall, leaning at 100 degrees, and the lining showing
	var lid := Transform3D(Basis(Vector3(1, 0, 0), -1.75), Vector3(x, 0.5, z - 0.25))
	add(wood, block_mesh(Vector3(0.94, 0.05, 0.5), 0.008), lid * Transform3D(Basis.IDENTITY, Vector3(0, 0.0, -0.25)))
	for bx in [-0.34, 0.34]:
		add(iron, block_mesh(Vector3(0.06, 0.007, 0.5), 0.002), lid * Transform3D(Basis.IDENTITY, Vector3(bx, 0.027, -0.25)))
	span(Kit.pbr("velour_velvet", Color("7a2a3a"), 0.4, 0.5, 0.0, 0.9), Vector3(x - 0.42, 0.44, z - 0.22), Vector3(x + 0.42, 0.47, z + 0.22), 0.02)      # the lining, a tumble of old costume
	# the costumes: a green felt dragon's head with ears and a row of felt teeth, a paper crown, a wooden sword
	var felt := Kit.pbr("jersey_melange", Color("3f7a4a"), 0.3, 0.5, 0.0, 1.0)
	var head := Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3(1, 0, 0), -0.15), Vector3(x - 0.18, 0.5, z + 0.02))
	add(felt, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.14, 0.08), Vector2(0.1, 0.17), Vector2(0.04, 0.22), Vector2(0.0, 0.23)]), 14), head * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 1.3)), Vector3.ZERO))
	for s in [-1.0, 1.0]:
		add(felt, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.0, 0.11)]), 8), head * Transform3D(Basis(Vector3(0, 0, 1), s * 0.5), Vector3(s * 0.09, 0.2, -0.03)))
		add(wax, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.05)]), 8), head * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0 + 0.2), Vector3(s * 0.045, 0.1, 0.21)))     
	for s in [-1.0, 1.0]:
		add(Kit.flat(Color("e8c040"), 0.5, 0.0, 1.0), Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.018, 0.012), Vector2(0.0, 0.012)]), 8), head * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(s * 0.065, 0.14, 0.092)))
	var paper := Kit.pbr("paper002", Color("e8c860"), 0.3, 0.4, 0.0, 0.9).duplicate()
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var crown := Transform3D(Basis(Vector3.UP, 0.8), Vector3(x + 0.18, 0.47, z + 0.04))
	add(paper, Kit.lathe(PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.09, 0.05), Vector2(0.08, 0.1)]), 12), crown)
	for k in 5:      # the points
		var a := TAU * k / 5.0
		add(paper, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.0, 0.07)]), 6), crown * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.08, 0.095, sin(a) * 0.08)))
	# the wooden sword leaning on the wall beside the trunk, with a painted blade and a crossguard
	var sw := Transform3D(Basis(Vector3(0, 0, 1), -0.12) * Basis(Vector3(1, 0, 0), -0.1), Vector3(x + 0.62, 0.0, 0.1))
	add(wood, block_mesh(Vector3(0.05, 0.78, 0.014), 0.004), sw * Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)))
	add(Kit.flat(Color("c8c4b8"), 0.4, 0.2), block_mesh(Vector3(0.036, 0.62, 0.004), 0.001), sw * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0.009)))
	add(oak_dark, block_mesh(Vector3(0.22, 0.03, 0.03), 0.006), sw * Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)))
	add(oak_dark, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.02, 0.07), Vector2(0.0, 0.08)]), 8), sw * Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)))
	block_rect(x, z, 1.0, 0.6)

# ---------------------------------------------------------------- lights and life

func _lights() -> void:
	var names := ["n_lamp0", "n_lamp1", "n_lamp2"]
	for i in 3:
		if room.lights.has(names[i]):
			var l: Light3D = room.lights[names[i]]
			l.global_position = room.to_global(Vector3(LAMPS[i], 1.95, 1.5))
			l.omni_range = 6.0
			l.omni_attenuation = 1.3
			l.shadow_enabled = true
			l.shadow_blur = 1.4

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	for f in flames:
		var m: MeshInstance3D = f[0]
		if m.visible:
			flicker(m, f[1])
