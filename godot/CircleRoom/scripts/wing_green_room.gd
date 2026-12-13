extends "res://scripts/hall_dress.gd"
## The Green Room, built properly (11 Dec 2026). The generated room was a pink box with a purple floor and ceiling, three
## brown slabs for "a rail of costumes, a dressing table and a mirror", and no costumes, no mirror and no candle stubs at
## all, though its own description promises "a rail of costumes, a mirror ringed with candle stubs, and a stage-door smell of
## greasepaint and dust". It is the cramped dressing room behind the Undercroft's trunk, tucked under a stair.
##   ceiling    the underside of the stair above: oak planks laid up the slope (2.05 m at the north wall, 2.8 at the door),
##              on three cross-beams and two cut stringers, so the room gets lower towards the costume rail
##   walls      limewash plaster over dark oak panelling to hip height, a lintel over the door
##   floor      stage boards, run along the room, butted and staggered, worn pale in a path from the door
##   rail       an iron rail on wall brackets with twelve hung costumes: a cloak of stars (stars sewn on), a frock coat, a
##              felt jerkin, a chemise, a ruff-collared doublet, a patchwork cape, a moth-eaten dragon's tail with its spine
##              plates, and the plain grey coat with a name pinned to the collar; a tailor's dummy in the corner
##   dressing   a table with greasepaint pots, a gilt-framed mirror of silvered glass, and its ring of candle stubs on little
##              brass ledges (all lit, flickering, and the room's warm light), a stool
##   west wall  a shelf of wig stands and hat boxes, hat boxes stacked below, two play bills with their words, a folding
##              screen in the corner with a chemise over it
##   lantern    the room's own lamp hangs from the stair's underside on a chain
## The glass is a real planar mirror (a second view of the room drawn for it, as the closet's is), without the visitor in it.
## `--nogreendress` shows the old room.

const DOOR_X := [1.4, 3.0]
const WALL_TOP := 2.8
const MIR := Vector2(3.8, 1.55)

var cloth: Array = []
var gilt: StandardMaterial3D
var paper: StandardMaterial3D
var flames: Array = []
var _cloth_open := {}

func light_scale(n: String) -> float:
	return 1.7 if n.begins_with("n_lamp") and not Slot.has(self, "--nogreendress") else 1.0

func ceil_y(z: float) -> float:
	return 2.05 + 0.75 * z / W

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--nogreendress"):
		return
	L = 4.48
	W = 3.04
	H = 2.8
	rng.seed = 7741
	root = Node3D.new()
	root.name = "GreenRoomDress"
	room.add_child(root)
	hide_old(["skirt_", "cornice_", "prop_", "lampchain", "lampcup", "lampfoot", "glow_p", "n_floor", "n_ceiling", "n_wall_"], [])
	hide_polish()
	base_materials()
	gilt = Kit.pbr("brass_aged", Color("e8c468"), 0.5, 0.6, 0.3, 0.42)
	paper = Kit.pbr("paper002", Color("e8dcc0"), 0.3, 0.4, 0.0, 0.9)
	for c in ["4a3a7a", "9a2a3c", "4a8a56", "e8e0cc", "6a80aa", "a8803e", "8a4a6a", "b8b0a0"]:
		var m := Kit.pbr("jersey_melange", Color(c), 0.7, 0.5, 0.0, 1.0).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.append(m)
	_floor()
	_walls()
	_ceiling()
	_rail()
	_dummy()
	_dressing_table()
	_west()
	_screen()
	_lamp()
	flush()
	_lights()
	print("green room: dressed, %d cells blocked, %d flames" % [blocked, flames.size()])

# ---------------------------------------------------------------- floor

func _floor() -> void:
	span(mortar, Vector3(0.0, -0.06, 0.0), Vector3(L, -0.02, W), 0.0)
	var z := 0.0
	var k := 0
	while z < W - 0.01:
		var w := minf(rng.randf_range(0.17, 0.21), W - z)
		var x := 0.0
		var joint := rng.randf_range(1.2, 3.0)
		for seg in [[0.0, joint], [joint, L]]:
			var y1 := rng.randf_range(0.0, 0.004)
			span(boards, Vector3(seg[0] + 0.003, -0.03, z + 0.002), Vector3(seg[1] - 0.003, y1, z + w - 0.002), 0.003)
		z += w
		k += 1
	# the wear: a pale path worn from the door to the rail
	span(Kit.flat(Color(0.8, 0.74, 0.62, 1.0), 0.8), Vector3(1.9, 0.0045, 1.0), Vector3(2.5, 0.0055, W - 0.1), 0.0)

# ---------------------------------------------------------------- walls

func _walls() -> void:
	for wall in ["n", "s", "w", "e"]:
		var holes: Array = []
		if wall == "s":
			holes = [[u_of("s", DOOR_X[1]), u_of("s", DOOR_X[0])]]
		var f := frame(wall)
		var pieces: Array = runs(wall, holes)
		for rr in pieces:
			wspan(plaster, f, Vector3(rr[0], 0.0, 0.0), Vector3(rr[1], WALL_TOP, 0.04), 0.0)
			panelled(wall, rr[0], rr[1], 1.05)
		if wall == "s":
			# the header over the door, in oak, and plaster above it
			var u0: float = holes[0][0]
			var u1: float = holes[0][1]
			wspan(oak_dark, f, Vector3(u0 - 0.02, 2.66, 0.0), Vector3(u1 + 0.02, WALL_TOP, 0.12), 0.01)
	# corner posts
	for cx in [0.0, L - 0.08]:
		for cz in [0.0, W - 0.08]:
			span(oak_dark, Vector3(cx, 0.0, cz), Vector3(cx + 0.08, WALL_TOP, cz + 0.08), 0.008)
	# a picture rail along the north wall, under the stair's slope
	span(oak_dark, Vector3(0.0, 1.88, 0.04), Vector3(L, 1.92, 0.07), 0.004)

# ---------------------------------------------------------------- the stair's underside

func _ceiling() -> void:
	var x := 0.0
	while x < L - 0.01:
		var w := minf(0.17, L - x)
		var a := Vector3(x + w / 2.0, ceil_y(0.0) + 0.012, 0.0)
		var b := Vector3(x + w / 2.0, ceil_y(W) + 0.012, W)
		beam(oak_beam, a, b, w - 0.004, 0.003, 0.03)
		x += w
	for zz in [0.7, 1.55, 2.4]:      # cross beams
		var y := ceil_y(zz)
		span(oak_beam, Vector3(0.0, y - 0.15, zz - 0.06), Vector3(L, y - 0.01, zz + 0.06), 0.008)
	for sx in [1.1, 3.4]:      # the cut stringers, running up the slope
		beam(oak_dark, Vector3(sx, ceil_y(0.0) - 0.05, 0.0), Vector3(sx, ceil_y(W) - 0.05, W), 0.07, 0.006, 0.13)
	# the wall plate where the slope meets the north wall
	span(oak_dark, Vector3(0.0, ceil_y(0.0) - 0.1, 0.0), Vector3(L, ceil_y(0.0), 0.08), 0.006)

# ---------------------------------------------------------------- the rail

func _hang_material(i: int) -> StandardMaterial3D:
	return cloth[i % cloth.size()]

func _garment(x: float, top: float, tall: float, sh: float, hem: float, mat: Material, yaw := 0.0, z := 0.45) -> void:
	# a hanger: a wooden shoulder-bar and a brass hook over the rail
	var hang := Transform3D(Basis(Vector3.UP, yaw), Vector3(x, top, z))
	add(oak, block_mesh(Vector3(sh * 2.0 + 0.04, 0.012, 0.012), 0.003), hang * Transform3D(Basis(Vector3(0, 0, 1), 0.0), Vector3(0, -0.045, 0)))
	for s in [-1.0, 1.0]:
		add(oak, block_mesh(Vector3(sh * 0.62, 0.012, 0.012), 0.003), hang * Transform3D(Basis(Vector3(0, 0, 1), s * -0.32), Vector3(s * sh * 0.5, -0.02, 0)))
	rod(brass, Vector3(x, top - 0.06, z), Vector3(x, top + 0.04, z), 0.0035, 6)
	ring(brass, Vector3(x, top + 0.05, z), 0.026, 0.0035, Basis(Vector3(1, 0, 0), PI / 2.0) * Basis(Vector3(0, 0, 1), 0.0), 14)
	# the cloth: a flattened bell from the shoulders to the hem
	var prof := PackedVector2Array([Vector2(hem, 0.0), Vector2(hem * 0.93, tall * 0.18), Vector2(sh * 0.95, tall * 0.62), Vector2(sh, tall * 0.9), Vector2(sh * 0.5, tall * 0.97), Vector2(0.012, tall)])
	add(mat, Kit.lathe(prof, 20), Transform3D(Basis(Vector3.UP, yaw) * Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.3)), Vector3(x, top - 0.06 - tall, z)))
	# sleeves: two tubes hanging from the shoulders, a little outward
	for s in [-1.0, 1.0]:
		var sl := PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.045, tall * 0.2), Vector2(0.055, tall * 0.55), Vector2(0.045, tall * 0.62), Vector2(0.0, tall * 0.63)])
		add(mat, Kit.lathe(sl, 10), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), s * 0.09), Vector3(x, top - 0.08 - tall * 0.63, z) + Basis(Vector3.UP, yaw) * Vector3(s * (sh - 0.01), 0.0, 0.0)))

func _rail() -> void:
	var y := 1.72
	var z := 0.45
	rod(iron, Vector3(0.3, y, z), Vector3(L - 0.3, y, z), 0.014, 10)
	for bx in [0.3, 1.6, 2.9, L - 0.3]:      # brackets from the wall: an iron arm and a brace
		rod(iron, Vector3(bx, y, 0.06), Vector3(bx, y, z), 0.01, 8)
		rod(iron, Vector3(bx, y - 0.22, 0.06), Vector3(bx, y - 0.01, z - 0.04), 0.007, 6)
		box(iron, Vector3(0.06, 0.1, 0.012), Vector3(bx, y - 0.04, 0.066), 0.003)
	# twelve costumes, a cloak of stars first
	var xs := [0.52, 0.78, 1.06, 1.3, 1.56, 1.84, 2.12, 2.4, 2.7, 3.0, 3.32, 3.62, 3.9]
	var kinds := [
		["cloak", 1.3, 0.2, 0.26, 0], ["coat", 0.95, 0.16, 0.24, 1], ["jerkin", 0.7, 0.15, 0.2, 2], ["shirt", 0.85, 0.15, 0.2, 3],
		["coat", 1.05, 0.17, 0.25, 4], ["cape", 1.1, 0.18, 0.27, 5], ["tail", 1.2, 0.0, 0.0, 2], ["doublet", 0.8, 0.15, 0.2, 6],
		["coat", 1.2, 0.17, 0.26, 1], ["jerkin", 0.72, 0.15, 0.2, 5], ["shirt", 0.9, 0.15, 0.21, 3], ["name", 1.05, 0.17, 0.25, 7], ["cloak", 1.25, 0.2, 0.28, 4],
	]
	for i in xs.size():
		var k: Array = kinds[i]
		var x: float = xs[i] + rng.randf_range(-0.015, 0.015)
		var yaw := rng.randf_range(-0.22, 0.22)
		if k[0] == "tail":
			_dragon_tail(x, y, z)
			continue
		_garment(x, y - 0.02, k[1], k[2], k[3], cloth[k[4]], yaw, z)
		match k[0]:
			"cloak":
				_stars(x, y - 0.08, k[1], k[2], k[3], yaw, z)
			"doublet":
				ring(cloth[3], Vector3(x, y - 0.12, z + 0.005), k[2] * 0.7, 0.025, Basis.IDENTITY, 20)      # the ruff
			"name":
				# a paper tag pinned at the collar, with a hand on it
				add(paper, block_mesh(Vector3(0.055, 0.032, 0.002), 0.0), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), 0.12), Vector3(x + 0.025, y - 0.16, z + 0.052)))
				add(Kit.flat(Color(0.12, 0.1, 0.12), 0.9), block_mesh(Vector3(0.04, 0.004, 0.0022), 0.0), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), 0.12), Vector3(x + 0.025, y - 0.158, z + 0.0535)))
				rod(brass, Vector3(x + 0.045, y - 0.15, z + 0.053), Vector3(x + 0.045, y - 0.15, z + 0.062), 0.0022, 6)
	# the costume basket under the rail's end: a wicker hamper with a lid ajar
	var wick_m := Kit.pbr("rough_linen", Color("b89a64"), 0.3, 0.6, 0.0, 1.0)
	span(wick_m, Vector3(3.5, 0.0, 0.62), Vector3(4.25, 0.5, 1.12), 0.02)
	span(oak_dark, Vector3(3.48, 0.0, 0.6), Vector3(4.27, 0.04, 1.14), 0.006)
	for sh in 3:
		span(oak_dark, Vector3(3.48, 0.1 + sh * 0.16, 0.6), Vector3(4.27, 0.115 + sh * 0.16, 1.14), 0.004)
	add(wick_m, block_mesh(Vector3(0.76, 0.05, 0.5), 0.015), Transform3D(Basis(Vector3(1, 0, 0), -0.28), Vector3(3.88, 0.54, 0.87)))
	add(cloth[1], block_mesh(Vector3(0.5, 0.1, 0.1), 0.04), Transform3D(Basis(Vector3.UP, 0.4), Vector3(3.85, 0.5, 0.74)))      # a sleeve spilling out
	block_rect(2.3, 0.4, 4.0, 0.6)
	block_rect(3.88, 0.87, 0.8, 0.54)

## stars sewn on a cloak: small flat gilt stars on its front, where the flattened bell's face is
func _stars(x: float, ytop: float, tall: float, sh: float, hem: float, yaw: float, z: float) -> void:
	var star := Kit.flat(Color("e8c850"), 0.4, 0.8)
	for k in 46:
		var v := rng.randf_range(0.08, 0.92)
		var rr := lerpf(hem, sh, v)      # the bell's radius here, roughly
		var u := rng.randf_range(-0.7, 0.7) * rr
		var yy := ytop - tall + v * tall - 0.06
		var zz := sqrt(maxf(0.0, 1.0 - pow(u / rr, 2.0))) * rr * 0.3 + 0.004
		var p := Basis(Vector3.UP, yaw) * Vector3(u, 0.0, zz)
		var s := rng.randf_range(0.008, 0.016)
		var spin := rng.randf() * TAU
		for arm in 2:
			add(star, block_mesh(Vector3(s * 2.0, s * 0.45, 0.002), 0.0), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), spin + arm * PI / 4.0), Vector3(x, yy, z) + p))
		add(star, block_mesh(Vector3(s * 0.7, s * 2.0, 0.002), 0.0), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), spin), Vector3(x, yy, z) + p))

## a moth-eaten dragon's tail, green felt on a loop over the rail, its spine plates down the back
func _dragon_tail(x: float, y: float, z: float) -> void:
	var felt := Kit.pbr("jersey_melange", Color("45804e"), 0.3, 0.5, 0.0, 1.0).duplicate()
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tall := 1.25
	add(felt, Kit.lathe(PackedVector2Array([Vector2(0.01, 0.0), Vector2(0.03, tall * 0.2), Vector2(0.05, tall * 0.45), Vector2(0.07, tall * 0.75), Vector2(0.09, tall)]), 14), Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.8)), Vector3(x, y - tall - 0.05, z)))
	ring(brass, Vector3(x, y + 0.01, z), 0.035, 0.004, Basis(Vector3(1, 0, 0), PI / 2.0), 14)
	for k in 8:      # the spine plates: little flattened cones up the back
		var v := 0.08 + k * 0.11
		var rr := lerpf(0.01, 0.09, v / 1.0) * 0.8
		add(Kit.flat(Color("a8782c"), 0.5), Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03 + 0.012 * (1.0 - v), 0.0), Vector2(0.0, 0.07 + 0.04 * (1.0 - v))]), 6), Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0 + 0.4), Vector3(x, y - 0.05 - tall * (1.0 - v) , z - rr * 0.9)))
	# the moths' work: a few darker holes in the felt
	for k in 5:
		var v := rng.randf_range(0.15, 0.9)
		add(Kit.flat(Color(0.05, 0.08, 0.05), 0.9), block_mesh(Vector3(0.02, 0.016, 0.003), 0.0), Transform3D(Basis.IDENTITY, Vector3(x + rng.randf_range(-0.04, 0.04), y - 0.05 - tall * (1.0 - v), z + lerpf(0.01, 0.09, v) * 0.8 + 0.001)))

func _dummy() -> void:
	# a tailor's dummy in the north-east corner: a stuffed canvas torso on a turned stand, a half-pinned dress on it
	var x := 4.12
	var z := 0.42
	var canvas := Kit.pbr("rough_linen", Color("c8b894"), 0.4, 0.6, 0.0, 1.0)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.19, 0.03), Vector2(0.05, 0.07), Vector2(0.025, 0.3), Vector2(0.03, 0.9), Vector2(0.0, 0.92)]), Vector3(x, 0.0, z), 14)
	turned(canvas, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.15, 0.1), Vector2(0.125, 0.3), Vector2(0.15, 0.42), Vector2(0.17, 0.52), Vector2(0.1, 0.58), Vector2(0.06, 0.62), Vector2(0.0, 0.62)]), Vector3(x, 0.9, z), 16)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.012, 0.1), Vector2(0.03, 0.12), Vector2(0.0, 0.14)]), Vector3(x, 1.52, z), 10)
	# the half-pinned dress over it, in the play's green, and a tape measure round the waist, and pins
	add(cloth[2], Kit.lathe(PackedVector2Array([Vector2(0.115, 0.0), Vector2(0.13, 0.1), Vector2(0.12, 0.25), Vector2(0.155, 0.4), Vector2(0.17, 0.45)]), 16), Transform3D(Basis.IDENTITY, Vector3(x, 0.92, z)))
	ring(Kit.flat(Color("e8d890"), 0.6), Vector3(x, 1.22, z), 0.122, 0.006, Basis.IDENTITY, 20)
	for k in 6:
		var a := rng.randf() * TAU
		rod(brass, Vector3(x + cos(a) * 0.16, 1.2 + rng.randf() * 0.15, z + sin(a) * 0.16), Vector3(x + cos(a) * 0.19, 1.2 + rng.randf() * 0.15, z + sin(a) * 0.19), 0.0014, 4)
	block_rect(x, z, 0.45, 0.45)

# ---------------------------------------------------------------- the dressing table, mirror and candle stubs

func _dressing_table() -> void:
	var tx := MIR.x
	var tz := W - 0.3
	var topy := 0.78
	# the table: a top with a front rail, turned legs, a drawer with a brass pull
	span(oak, Vector3(tx - 0.62, topy - 0.04, tz - 0.27), Vector3(tx + 0.62, topy, tz + 0.27), 0.008)
	span(oak_dark, Vector3(tx - 0.6, topy - 0.18, tz - 0.25), Vector3(tx + 0.6, topy - 0.04, tz - 0.2), 0.004)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.026, 0.15), Vector2(0.034, 0.18), Vector2(0.024, 0.3), Vector2(0.03, 0.6), Vector2(0.036, 0.74), Vector2(0.0, 0.74)]), Vector3(tx + sx * 0.56, 0.0, tz + sz * 0.22), 10)
	span(oak, Vector3(tx - 0.3, topy - 0.2, tz - 0.255), Vector3(tx + 0.3, topy - 0.06, tz - 0.25), 0.004)
	rod(brass, Vector3(tx - 0.04, topy - 0.13, tz - 0.255), Vector3(tx + 0.04, topy - 0.13, tz - 0.255), 0.009, 8)
	block_rect(tx, tz, 1.3, 0.6)
	# greasepaint pots, a powder puff in a dish, brushes in a jar, a hare's foot
	var pots := [Color("c84a5a"), Color("e8d8c0"), Color("3a5aa8"), Color("c8a030"), Color("a83a3a")]
	for k in pots.size():
		var px := tx - 0.5 + k * 0.075
		turned(Kit.flat(Color("d8d4c4"), 0.4, 0.0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.0), Vector2(0.03, 0.03), Vector2(0.026, 0.035), Vector2(0.0, 0.035)]), Vector3(px, topy, tz - 0.12), 12)
		add(Kit.flat(pots[k], 0.45), Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.024, 0.004), Vector2(0.0, 0.004)]), 12), Transform3D(Basis.IDENTITY, Vector3(px, topy + 0.033, tz - 0.12)))
	turned(Kit.flat(Color("c8c0a8"), 0.3), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.045, 0.1), Vector2(0.04, 0.11), Vector2(0.0, 0.11)]), Vector3(tx + 0.45, topy, tz - 0.12), 14)      # the brush jar
	for k in 5:
		rod(Kit.flat(Color("2a2018"), 0.7), Vector3(tx + 0.45 + (k - 2) * 0.012, topy + 0.05, tz - 0.12), Vector3(tx + 0.45 + (k - 2) * 0.02, topy + 0.2, tz - 0.12 + (k % 2) * 0.01), 0.004, 5)
	turned(Kit.flat(Color("e8e0d0"), 0.9), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.06, 0.012), Vector2(0.03, 0.04), Vector2(0.0, 0.045)]), Vector3(tx + 0.3, topy, tz - 0.14), 12)      # the powder puff
	# the mirror: a gilt frame carved in two mouldings, the silvered glass set back, a stand-off on the wall
	var mx := MIR.x
	var my := MIR.y
	var gw := 0.62
	var gh := 0.84
	var zf := W - 0.05
	span(gilt, Vector3(mx - gw / 2.0 - 0.07, my - gh / 2.0 - 0.07, zf - 0.02), Vector3(mx + gw / 2.0 + 0.07, my - gh / 2.0 + 0.0, zf + 0.04), 0.008)
	span(gilt, Vector3(mx - gw / 2.0 - 0.07, my + gh / 2.0, zf - 0.02), Vector3(mx + gw / 2.0 + 0.07, my + gh / 2.0 + 0.07, zf + 0.04), 0.008)
	for s in [-1.0, 1.0]:
		span(gilt, Vector3(mx + s * (gw / 2.0 + 0.035) - 0.035, my - gh / 2.0, zf - 0.02), Vector3(mx + s * (gw / 2.0 + 0.035) + 0.035, my + gh / 2.0, zf + 0.04), 0.008)
		span(oak_dark, Vector3(mx + s * (gw / 2.0 + 0.007) - 0.008, my - gh / 2.0, zf + 0.02), Vector3(mx + s * (gw / 2.0 + 0.007) + 0.008, my + gh / 2.0, zf + 0.045), 0.003)
	span(oak_dark, Vector3(mx - gw / 2.0, my + gh / 2.0 - 0.016, zf + 0.02), Vector3(mx + gw / 2.0, my + gh / 2.0, zf + 0.045), 0.003)
	span(oak_dark, Vector3(mx - gw / 2.0, my - gh / 2.0, zf + 0.02), Vector3(mx + gw / 2.0, my - gh / 2.0 + 0.016, zf + 0.045), 0.003)
	# a carved crest on the top of the frame: a scallop of nine gilt petals
	for k in 9:
		var a := lerpf(-1.1, 1.1, k / 8.0)
		var pr := Transform3D(Basis(Vector3(0, 0, 1), -a) * Basis(Vector3(1, 0, 0), 0.0), Vector3(mx + sin(a) * 0.12, my + gh / 2.0 + 0.07 + cos(a) * 0.05, zf + 0.04))
		add(gilt, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.02, 0.05), Vector2(0.0, 0.07)]), 8), pr * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3.ZERO))
	_mirror(Vector3(mx, my, zf + 0.0085), gw, gh)
	# the ring of candle stubs: brass ledges up both sides and across the top, a candle on each, and four on the table
	var ledge := func(p: Vector3) -> void:
		span(gilt, p + Vector3(-0.045, -0.012, -0.05), p + Vector3(0.045, 0.0, 0.03), 0.004)
		span(gilt, p + Vector3(-0.045, 0.0, -0.05), p + Vector3(0.045, 0.012, -0.04), 0.004)
		var stub := rng.randf_range(0.04, 0.12)
		var fl := candle(p + Vector3(rng.randf_range(-0.01, 0.01), 0.0, -0.012), stub, 0.017)
		if fl != null:
			flames.append([fl, rng.randf()])
	for s in [-1.0, 1.0]:
		for k in 4:
			ledge.call(Vector3(mx + s * (gw / 2.0 + 0.135), my - 0.3 + k * 0.2, zf - 0.04))
	for k in 5:
		ledge.call(Vector3(mx + (k - 2) * 0.2, my + gh / 2.0 + 0.19, zf - 0.04))
	for k in 3:
		var cx := tx - 0.15 + k * 0.17
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.046, 0.008), Vector2(0.0, 0.012)]), Vector3(cx, topy, tz + 0.02), 14)
		var fl := candle(Vector3(cx, topy + 0.011, tz + 0.02), rng.randf_range(0.05, 0.14), 0.0175)
		if fl != null:
			flames.append([fl, rng.randf()])
	# the stool
	var sx := tx - 0.1
	var sz := W - 0.95
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.43), Vector2(0.15, 0.43), Vector2(0.16, 0.46), Vector2(0.15, 0.49), Vector2(0.0, 0.49)]), Vector3(sx, 0.0, sz), 16)
	turned(Kit.pbr("velour_velvet", Color("6a2a3a"), 0.4, 0.5, 0.0, 0.9), PackedVector2Array([Vector2(0.0, 0.49), Vector2(0.14, 0.49), Vector2(0.145, 0.505), Vector2(0.1, 0.525), Vector2(0.0, 0.53)]), Vector3(sx, 0.0, sz), 16)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		rod(oak_dark, Vector3(sx + cos(a) * 0.12, 0.0, sz + sin(a) * 0.12), Vector3(sx + cos(a) * 0.1, 0.44, sz + sin(a) * 0.1), 0.018, 8)
	block_rect(sx, sz, 0.34, 0.34)

# ---------------------------------------------------------------- the west wall: wigs, hats, bills, screen

func _west() -> void:
	var sy := 1.28
	# a shelf on iron brackets, along the wall
	span(oak, Vector3(0.04, sy, 0.75), Vector3(0.3, sy + 0.03, 2.55), 0.005)
	for bz in [0.85, 1.65, 2.45]:
		rod(iron, Vector3(0.04, sy - 0.14, bz), Vector3(0.26, sy - 0.01, bz), 0.007, 6)
		box(iron, Vector3(0.012, 0.16, 0.05), Vector3(0.044, sy - 0.08, bz), 0.003)
	# four wig stands: a turned stem, a bald head, a wig on each
	var wigs := [Color("d8d0c0"), Color("2a1c14"), Color("8a4a24"), Color("a8a8b0")]
	for k in 4:
		var z := 0.92 + k * 0.4
		var wg := Kit.pbr("rough_linen", wigs[k], 0.2, 0.3, 0.0, 1.0)
		turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.065, 0.012), Vector2(0.012, 0.03), Vector2(0.01, 0.16), Vector2(0.0, 0.17)]), Vector3(0.17, sy + 0.03, z), 12)
		turned(Kit.flat(Color("d8c4a8"), 0.5), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.01), Vector2(0.055, 0.06), Vector2(0.05, 0.12), Vector2(0.03, 0.17), Vector2(0.0, 0.18)]), Vector3(0.17, sy + 0.19, z), 14)
		var wig := PackedVector2Array([Vector2(0.065, 0.0), Vector2(0.072, 0.05), Vector2(0.064, 0.12), Vector2(0.04, 0.18), Vector2(0.0, 0.2)])
		add(wg, Kit.lathe(wig, 16), Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 1.05)), Vector3(0.17, sy + 0.2, z)))
		if k % 2 == 0:      # curls over the ears
			for s in [-1.0, 1.0]:
				add(wg, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.036, 0.035), Vector2(0.0, 0.06)]), 10), Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(0.17, sy + 0.34, z + s * 0.06)))
	# hat boxes stacked on the floor at the shelf's end, round, with lids, tied with ribbon
	_hatbox_stack()
	# two play bills pinned on the wall above the shelf, with their printed words
	_bill(Vector3(0.0, 1.85, 1.25), "THE DRAGON\nOF NINE HILLS", "a new play in three acts\nthe Academy Company\nboxes in the stair", -0.0)
	_bill(Vector3(0.0, 1.78, 2.15), "TWELFTH\nNIGHT", "one performance only\nthe Winter Revels", 0.05)
	block_rect(0.4, 1.65, 0.6, 1.9)

func _hatbox_stack() -> void:
	var tints := ["8a3a4a", "3a5a7a", "7a6a3a"]
	var x := 0.4
	var z := 2.72
	var y := 0.0
	for k in 3:
		var r := 0.22 - k * 0.025
		var bm := Kit.pbr("book_cloth", Color(tints[k]), 0.3, 0.5, 0.0, 0.9)
		turned(bm, PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.15), Vector2(0.0, 0.15)]), Vector3(x + (k - 1) * 0.015, y, z), 24)
		turned(bm, PackedVector2Array([Vector2(0.0, 0.15), Vector2(r + 0.008, 0.15), Vector2(r + 0.008, 0.175), Vector2(0.0, 0.175)]), Vector3(x + (k - 1) * 0.015, y, z), 24)
		ring(Kit.flat(Color("e8d8b0"), 0.5), Vector3(x + (k - 1) * 0.015, y + 0.08, z), r + 0.002, 0.004, Basis.IDENTITY, 24)
		y += 0.175
	# a top hat on the stack, its brim and a band
	var hat := Kit.pbr("caban", Color("2a2622"), 0.2, 0.5, 0.0, 0.8)
	turned(hat, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.135, 0.008), Vector2(0.09, 0.02), Vector2(0.088, 0.18), Vector2(0.0, 0.185)]), Vector3(0.4, y, z), 22)
	ring(Kit.flat(Color("7a1a2a"), 0.5), Vector3(0.4, y + 0.03, z), 0.0905, 0.006, Basis.IDENTITY, 22)
	block_rect(x, z, 0.5, 0.5)

func _bill(at: Vector3, title: String, small: String, tilt: float) -> void:
	var w := 0.4
	var h := 0.56
	var xf := Transform3D(Basis(Vector3(0, 0, 1), tilt), at + Vector3(0.035, 0.0, 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = Kit.block(Vector3(0.004, h, w), 0.0)
	mi.material_override = paper
	mi.transform = xf
	mi.name = "dress_bill"
	root.add_child(mi)
	var t1 := Label3D.new()
	t1.text = title
	t1.font_size = 56
	t1.pixel_size = 0.0011
	t1.modulate = Color(0.16, 0.08, 0.06)
	t1.outline_size = 0
	t1.shaded = true
	t1.double_sided = false
	t1.position = at + Vector3(0.039, 0.1, 0.0)
	t1.rotation = Vector3(0, PI / 2.0, tilt)
	t1.name = "bill_title"
	root.add_child(t1)
	var t2 := Label3D.new()
	t2.text = small
	t2.font_size = 32
	t2.pixel_size = 0.0009
	t2.modulate = Color(0.22, 0.14, 0.1)
	t2.outline_size = 0
	t2.shaded = true
	t2.double_sided = false
	t2.position = at + Vector3(0.039, -0.12, 0.0)
	t2.rotation = Vector3(0, PI / 2.0, tilt)
	t2.name = "bill_small"
	root.add_child(t2)
	for s in [-1.0, 1.0]:      # pins
		rod(brass, at + Vector3(0.036, h / 2.0 - 0.02, s * (w / 2.0 - 0.025)), at + Vector3(0.046, h / 2.0 - 0.02, s * (w / 2.0 - 0.025)), 0.004, 6)

func _screen() -> void:
	# a three-leaf folding screen across the south-west corner, linen in oak frames, a chemise over the top
	var lin := Kit.pbr("rough_linen", Color("d8ccb0"), 0.5, 0.6, 0.0, 1.0).duplicate()
	lin.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (a zigzag of three leaves, each about 0.5 wide, set at an angle)
	var zig := [[Vector2(0.55, 2.62), Vector2(0.95, 2.34)], [Vector2(0.95, 2.34), Vector2(1.35, 2.62)], [Vector2(1.35, 2.62), Vector2(1.75, 2.34)]]
	for lf in zig:
		var a: Vector2 = lf[0]
		var b: Vector2 = lf[1]
		var d := (b - a)
		var yaw := atan2(-d.y, d.x)
		var mid := (a + b) / 2.0
		var len_ := d.length()
		add(oak_dark, block_mesh(Vector3(len_, 0.05, 0.03), 0.004), Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, 0.02, mid.y)))
		add(oak_dark, block_mesh(Vector3(len_, 0.05, 0.03), 0.004), Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, 1.62, mid.y)))
		for s in [-1.0, 1.0]:
			add(oak_dark, block_mesh(Vector3(0.04, 1.64, 0.03), 0.004), Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x + cos(yaw) * s * (len_ / 2.0 - 0.02), 0.82, mid.y - sin(yaw) * s * (len_ / 2.0 - 0.02))))
		add(lin, block_mesh(Vector3(len_ - 0.07, 1.5, 0.006), 0.0), Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, 0.82, mid.y)))
	# the chemise over the middle leaf's top, one arm hanging each side
	add(cloth[3], Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.17, 0.2), Vector2(0.12, 0.34)]), 12), Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.4)), Vector3(1.35, 1.32, 2.62)))
	block_rect(1.15, 2.5, 1.5, 0.6)

# ---------------------------------------------------------------- lamp, candles' light, the mirror's probe

func _lamp() -> void:
	var top := ceil_y(1.8)
	lantern(1.2, 1.8, top - 0.3, top)

## A planar mirror, drawn for real (as the closet's is, room_cozy.gd): a small picture of the room taken from an eye as far behind
## the glass as yours is before it, the glass itself the frame of the view, drawn a dozen times a second while you stand near
## it and look at it, once a second from across the room, never from behind. The room's light is the picture's: an HDR view
## with no tonemap of its own, the room tonemaps the glass like everything else. You do not appear in it: the wing rooms have
## no body for the visitor (only the circle room does).
var mirror_mesh: MeshInstance3D
var glass_view: SubViewport
var glass_eye: Camera3D
var glass_size := Vector2.ZERO
var glass_wait := 0.0
var glass_drawn := 0

func _mirror(at: Vector3, w: float, h: float) -> void:
	glass_size = Vector2(w, h)
	glass_view = SubViewport.new()
	glass_view.size = Vector2i(320, int(320.0 * h / w))
	glass_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	glass_view.use_hdr_2d = true
	glass_view.world_3d = room.get_viewport().find_world_3d()
	root.add_child(glass_view)
	glass_eye = Camera3D.new()
	var env: Environment = glass_view.world_3d.environment
	if env != null:
		env = env.duplicate()
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.glow_enabled = false
		env.ssao_enabled = false
		glass_eye.environment = env
	glass_view.add_child(glass_eye)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D tex : filter_linear, repeat_disable;
uniform float tint = 0.93;
void fragment() {
	// the room as it is, in plain linear light, through the glass's own slight tint (silvering is not perfect)
	ALBEDO = texture(tex, vec2(1.0 - UV.x, UV.y)).rgb * vec3(tint, tint, tint * 0.98);
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("tex", glass_view.get_texture())
	var q := QuadMesh.new()
	q.size = glass_size
	mirror_mesh = MeshInstance3D.new()
	mirror_mesh.name = "dress_glass"
	mirror_mesh.mesh = q
	mirror_mesh.material_override = m
	mirror_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mirror_mesh.visible = false
	root.add_child(mirror_mesh)
	mirror_mesh.position = at
	mirror_mesh.rotation = Vector3(0, PI, 0)      # facing north, into the room

func _look_in_glass(dt: float) -> void:
	if mirror_mesh == null or room.player == null:
		return
	if glass_drawn == 3:      # until its picture has been drawn, what shows is whatever was left in the card's memory
		mirror_mesh.visible = true
	var me = room.player
	var eye: Vector3 = me.global_position
	var face := mirror_mesh.global_position
	var far := eye.distance_to(face)
	var before: bool = eye.z < face.z - 0.05 and far < 5.5
	glass_wait += dt
	var seen: bool = (face - eye).normalized().dot(-me.global_basis.z) > 0.25
	if glass_drawn >= 3 and (not before or not seen or glass_wait < (0.08 if far <= 2.6 else 1.0)):
		return
	glass_wait = 0.0
	glass_drawn += 1
	if not before:
		eye = face + Vector3(0, 0.1, -1.2)
	var behind := Vector3(eye.x, eye.y, 2.0 * face.z - eye.z)
	var deep := behind.z - face.z
	var near := deep + 0.01
	var grow := near / deep
	glass_eye.global_transform = Transform3D(Basis.IDENTITY, behind)
	glass_eye.cull_mask = 0xFFFFF
	glass_eye.set_frustum(glass_size.y * grow, Vector2(face.x - eye.x, face.y - eye.y) * grow, near, 30.0)
	var env: Environment = glass_view.world_3d.environment
	if env != null and glass_eye.environment != null:
		glass_eye.environment.ambient_light_color = env.ambient_light_color
		glass_eye.environment.ambient_light_energy = env.ambient_light_energy
	glass_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _lights() -> void:
	if room.lights.has("n_lamp0"):
		var l: Light3D = room.lights["n_lamp0"]
		l.global_position = room.to_global(Vector3(1.2, ceil_y(1.8) - 0.72, 1.8))
		l.omni_range = 5.0
		l.shadow_enabled = true
		l.shadow_blur = 1.4
	# the candle ring's warmth, one light for the lot, at the mirror
	var c := OmniLight3D.new()
	c.name = "MirrorCandles"
	c.light_color = Color(1.0, 0.7, 0.42)
	c.light_energy = 2.2
	c.omni_range = 3.2
	c.shadow_enabled = true
	root.add_child(c)
	c.position = Vector3(MIR.x, MIR.y + 0.15, W - 0.45)
	# and what a lamp left on over the rail's end would do: a little warm light on the costumes
	var rl := OmniLight3D.new()
	rl.name = "RailLight"
	rl.light_color = Color(1.0, 0.78, 0.5)
	rl.light_energy = 1.1
	rl.omni_range = 3.0
	rl.shadow_enabled = false
	root.add_child(rl)
	rl.position = Vector3(2.3, 2.0, 1.05)

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	_look_in_glass(delta)
	for f in flames:
		var m: MeshInstance3D = f[0]
		if m.visible:
			flicker(m, f[1])
