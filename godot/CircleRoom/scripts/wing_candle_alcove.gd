extends "res://scripts/hall_dress.gd"
## The Candle Alcove, built properly (11 Dec 2026). It was the generated halls kit: painted box walls, a flat ceiling, a
## "stand" of cylinders and cards for lamps. Its style is the floating-candle hall (dark oak, flagstones), a vaulted
## alcove where four ways meet with "a tall iron stand of candles in the middle and a cushioned bench in the corner".
##   floor      flagstones in courses on a mortar bed, a brass ring let into them round the stand, a stone plinth
##   walls      dark oak panelling to 1.45 m, raised fields in bevelled mouldings, stopping at each door's surround;
##              limewash above (the exported walls keep their place under real plaster)
##   vault      a groin vault in clay plaster: two barrels crossing, so each wall carries an arch over its door; moulded
##              stone ribs along the groins and round each lunette, a carved boss at the crown, corner shafts with capitals
##   stand      wrought iron: three scrolled feet on a plinth, a turned baluster with knops, three tiers of rings with
##              18 candles of different burn on drip pans, each flame its own flicker; a crown above
##   lanterns   two iron lanterns on chains from the vault, glass panes, a candle in each, throwing the cage's shadows
##   furniture  a settle with a panelled front, a velvet cushion and bolsters; a candle coffer with a bundle of tapers
## The candles are tended by the castle's rhythm (their lights sit among them). `--nocandledress` shows the old alcove.

const SPRING := 3.05
const RISE := 0.5
const C := Vector2(3.0, 3.0)
const DOOR_HOLE := [2.04, 3.96]
## [y, ring radius, candles]
const TIERS := [[0.95, 0.36, 8], [1.38, 0.28, 6], [1.76, 0.19, 4]]

var flames: Array = []      # [mesh, phase]
var clay: StandardMaterial3D

func light_scale(n: String) -> float:
	return 0.5 if n.begins_with("n_lamp") and not Slot.has(self, "--nocandledress") else 1.0

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--nocandledress"):
		return
	L = 6.0
	W = 6.0
	H = 3.6
	rng.seed = 4417
	root = Node3D.new()
	root.name = "CandleDress"
	room.add_child(root)
	hide_old(["skirt_", "cornice_", "cs_", "candle", "flame", "prop_bench", "lampchain", "lampcup", "lampfoot", "glow_p", "n_floor", "n_ceiling"], [])
	base_materials()
	clay = Kit.pbr("clay_plaster", Color("c4b49a"), 1.4, 0.7, 0.0, 1.0)
	clay.cull_mode = BaseMaterial3D.CULL_DISABLED
	for m in room.find_children("n_wall_*", "MeshInstance3D", true, false):
		m.material_override = plaster_open
	_floor()
	_walls()
	_vault()
	_stand()
	_lanterns()
	_settle()
	_coffer()
	flush()
	_lights()
	print("candle alcove: dressed, %d cells blocked, %d flames" % [blocked, flames.size()])

# ---------------------------------------------------------------- floor and walls

func _floor() -> void:
	flag_floor(0.0, 0.0, L, W, [0.6, 0.55, 0.62, 0.58, 0.6, 0.55, 0.62, 0.58, 0.6, 0.6], 0.42, 0.85)
	# the thresholds: worn stone under each door
	for d in [[0.0, 3.0, true], [L, 3.0, true], [3.0, 0.0, false], [3.0, W, false]]:
		var vertical: bool = d[2]
		if vertical:
			span(stone, Vector3(d[0] - 0.2 if d[0] > 0.0 else 0.0, 0.0, 2.04), Vector3(d[0] if d[0] > 0.0 else 0.2, 0.034, 3.96), 0.008)
		else:
			span(stone, Vector3(2.04, 0.0, d[1] - 0.2 if d[1] > 0.0 else 0.0), Vector3(3.96, 0.034, d[1] if d[1] > 0.0 else 0.2), 0.008)
	# a stone plinth for the stand, and a brass ring let into the flags round it
	turned(stone, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.58, 0.0), Vector2(0.6, 0.012), Vector2(0.6, 0.04), Vector2(0.56, 0.062), Vector2(0.0, 0.062)]), Vector3(C.x, 0.0, C.y), 40)
	ring(brass, Vector3(C.x, 0.034, C.y), 1.45, 0.012, Basis.IDENTITY, 64)
	ring(brass, Vector3(C.x, 0.034, C.y), 1.38, 0.006, Basis.IDENTITY, 64)

func _walls() -> void:
	for wall in ["n", "s", "w", "e"]:
		for r in runs(wall, [DOOR_HOLE]):
			panelled(wall, r[0], r[1], 1.45)

# ---------------------------------------------------------------- vault

func vy(x: float, z: float) -> float:
	return vault_y(x, z, 0.0, 0.0, L, W, SPRING, RISE)

func _vault() -> void:
	vault_mesh(clay, 0.0, 0.0, L, W, SPRING, RISE, 48)
	var n := 22
	# the groin ribs, corner to corner: the two diagonals
	for diag in [[Vector2(0, 0), Vector2(L, W)], [Vector2(L, 0), Vector2(0, W)]]:
		var pts := []
		for i in n + 1:
			var p: Vector2 = (diag[0] as Vector2).lerp(diag[1], float(i) / n)
			pts.append(Vector3(p.x, vy(p.x, p.y) - 0.045, p.y))
		rib(stone, pts, 0.14, 0.13, 0.012)
	# the lunette ribs: a moulded arch round each wall's opening, in the wall's plane
	for wall in ["n", "s", "w", "e"]:
		var f := frame(wall)
		var pts := []
		for i in n + 1:
			var u := float(i) / n * wall_len(wall)
			var h := SPRING + RISE * sqrt(maxf(0.0, 1.0 - pow((u - 3.0) / 3.0, 2.0)))
			pts.append(f * Vector3(u, h - 0.05, 0.07))
		rib(stone, pts, 0.13, 0.14, 0.012)
	# corner shafts: a stone shaft in each corner with a moulded base and a capital where the ribs spring
	for cx in [0.1, L - 0.1]:
		for cz in [0.1, W - 0.1]:
			var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.118, 0.0), Vector2(0.122, 0.02), Vector2(0.105, 0.05), Vector2(0.085, 0.07), Vector2(0.08, 0.1),
				Vector2(0.075, 2.2), Vector2(0.082, 2.3), Vector2(0.115, 2.35), Vector2(0.125, 2.42), Vector2(0.13, 2.5), Vector2(0.14, 2.56), Vector2(0.0, 2.56)])
			turned(stone, prof, Vector3(cx, 0.0, cz), 14)
			span(stone, Vector3(cx - 0.17, 2.56, cz - 0.17), Vector3(cx + 0.17, 2.72, cz + 0.17), 0.012)      # the abacus
	# the boss at the crown, carved, with a ring for the stand's crown to hang from
	var boss := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.02), Vector2(0.11, 0.05), Vector2(0.15, 0.1), Vector2(0.165, 0.15), Vector2(0.12, 0.2), Vector2(0.18, 0.2),
		Vector2(0.2, 0.17), Vector2(0.2, 0.0), Vector2(0.0, 0.0)])
	var by := vy(C.x, C.y) - 0.09
	turned(stone, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.22, 0.0), Vector2(0.24, 0.03), Vector2(0.2, 0.09), Vector2(0.12, 0.14), Vector2(0.06, 0.22), Vector2(0.0, 0.26)]), Vector3(C.x, by, C.y), 28, Basis(Vector3(1, 0, 0), PI))
	for k in 8:      # eight leaves round the boss
		var a := TAU * k / 8.0
		add(stone, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.02), Vector2(0.035, 0.08), Vector2(0.0, 0.14)]), 8),
			Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3(0, 0, 1), -1.15), Vector3(C.x + cos(a) * 0.13, by - 0.05, C.y + sin(a) * 0.13)))

# ---------------------------------------------------------------- the candle stand

func _foot_curve(a: float) -> void:
	var dir := Vector3(cos(a), 0, sin(a))
	var base := Vector3(C.x, 0.062, C.y)
	var pts := [base + dir * 0.46 + Vector3(0, 0.03, 0), base + dir * 0.4 + Vector3(0, 0.075, 0), base + dir * 0.31 + Vector3(0, 0.13, 0),
		base + dir * 0.2 + Vector3(0, 0.2, 0), base + dir * 0.1 + Vector3(0, 0.3, 0), base + dir * 0.04 + Vector3(0, 0.42, 0)]
	for i in pts.size() - 1:
		beam(iron, pts[i], pts[i + 1], 0.036 - 0.004 * i, 0.004)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.04, 0.02), Vector2(0.035, 0.05), Vector2(0.0, 0.06)]), pts[0] - Vector3(0, 0.03, 0), 10)
	# the scroll at the foot's end: a little ring
	ring(iron, pts[0] + dir * 0.0 + Vector3(0, 0.02, 0), 0.03, 0.006, Basis(Vector3(dir.z, 0, -dir.x), PI / 2.0), 14)

func _stand() -> void:
	for k in 3:
		_foot_curve(TAU * k / 3.0 + 0.35)
	# the baluster stem
	var y0 := 0.062
	var stem := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.05, 0.05), Vector2(0.03, 0.09), Vector2(0.028, 0.3), Vector2(0.05, 0.34), Vector2(0.055, 0.4), Vector2(0.03, 0.44),
		Vector2(0.026, 0.8), Vector2(0.046, 0.84), Vector2(0.05, 0.92), Vector2(0.046, 1.0), Vector2(0.026, 1.04), Vector2(0.024, 1.3), Vector2(0.044, 1.34), Vector2(0.048, 1.4), Vector2(0.044, 1.46),
		Vector2(0.024, 1.5), Vector2(0.022, 1.78), Vector2(0.04, 1.82), Vector2(0.044, 1.88), Vector2(0.03, 1.94), Vector2(0.02, 2.0), Vector2(0.02, 2.06), Vector2(0.0, 2.06)])
	turned(iron, stem, Vector3(C.x, y0 + 0.2, C.y), 14)
	var top := y0 + 0.2 + 2.06
	# the crown: four curled spikes round a ball, a ring hung from the vault's boss by a short chain
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var dir := Vector3(cos(a), 0, sin(a))
		var p0 := Vector3(C.x, top - 0.02, C.y)
		beam(iron, p0, p0 + dir * 0.09 + Vector3(0, 0.1, 0), 0.012, 0.002)
		beam(iron, p0 + dir * 0.09 + Vector3(0, 0.1, 0), p0 + dir * 0.06 + Vector3(0, 0.2, 0), 0.01, 0.002)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.04, 0.03), Vector2(0.04, 0.06), Vector2(0.02, 0.095), Vector2(0.0, 0.1)]), Vector3(C.x, top + 0.12, C.y), 12)
	chain(iron, Vector3(C.x, top + 0.22, C.y), Vector3(C.x, vy(C.x, C.y) - 0.3, C.y), 0.05, 0.005)
	# the tiers
	var tier_i := 0
	for t_ in TIERS:
		var ty: float = t_[0]
		var tr: float = t_[1]
		var tn: int = t_[2]
		ring(iron, Vector3(C.x, ty, C.y), tr, 0.011, Basis.IDENTITY, 48)
		ring(iron, Vector3(C.x, ty - 0.012, C.y), tr * 0.94, 0.006, Basis.IDENTITY, 48)
		for k in tn:
			var a := TAU * (k + 0.5 * (tier_i % 2)) / tn
			var dir := Vector3(cos(a), 0, sin(a))
			# the arm: a scroll out from the stem, sagging a little, to the ring
			var p := [Vector3(C.x, ty - 0.14, C.y) + dir * 0.03, Vector3(C.x, ty - 0.17, C.y) + dir * tr * 0.3, Vector3(C.x, ty - 0.12, C.y) + dir * tr * 0.62,
				Vector3(C.x, ty - 0.04, C.y) + dir * tr * 0.9, Vector3(C.x, ty, C.y) + dir * tr]
			for i in p.size() - 1:
				beam(iron, p[i], p[i + 1], 0.012, 0.002)
			# the drip pan and the candle
			var at := Vector3(C.x, ty + 0.011, C.y) + dir * tr
			turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.04, 0.012), Vector2(0.042, 0.02), Vector2(0.03, 0.014), Vector2(0.02, 0.018), Vector2(0.0, 0.03)]), at, 14)
			var tall := rng.randf_range(0.1, 0.2)
			var fl := candle(at + Vector3(0, 0.014, 0), tall, 0.0155)
			if fl != null:
				flames.append([fl, rng.randf() * 6.0])
		tier_i += 1
	block_rect(C.x, C.y, 1.0, 1.0)

# ---------------------------------------------------------------- lanterns

func _lanterns() -> void:
	for sp in [Vector2(1.0, 1.0), Vector2(5.0, 5.0)]:
		var fl := lantern(sp.x, sp.y, 2.12, vy(sp.x, sp.y))
		if fl != null:
			flames.append([fl, rng.randf() * 6.0])

# ---------------------------------------------------------------- the settle, the coffer

func _settle() -> void:
	var x0 := 0.3
	var x1 := 1.95
	var z1 := W - 0.075
	var z0 := z1 - 0.52
	# the box: front, ends, a lid-seat; a back of panels to the arms' height
	span(oak_dark, Vector3(x0, 0.0, z0), Vector3(x1, 0.07, z1), 0.004)      # plinth
	span(oak_dark, Vector3(x0, 0.07, z0), Vector3(x1, 0.42, z0 + 0.04), 0.004)      # front
	var fields := 3
	var fw := (x1 - x0 - 0.12) / fields
	for i in fields:
		var fx := x0 + 0.06 + fw * (i + 0.5)
		span(oak, Vector3(fx - fw / 2.0 + 0.03, 0.12, z0 - 0.012), Vector3(fx + fw / 2.0 - 0.03, 0.38, z0 + 0.04), 0.012)
		for s in [-1.0, 1.0]:
			span(oak_dark, Vector3(fx + s * (fw / 2.0 - 0.02) - 0.012, 0.1, z0 - 0.02), Vector3(fx + s * (fw / 2.0 - 0.02) + 0.012, 0.4, z0 + 0.04), 0.004)
	for ex in [x0, x1 - 0.05]:      # ends rise to arms
		span(oak_dark, Vector3(ex, 0.07, z0), Vector3(ex + 0.05, 0.72, z1), 0.006)
		span(oak_dark, Vector3(ex - 0.012, 0.7, z0 - 0.02), Vector3(ex + 0.062, 0.74, z1), 0.008)
	span(oak, Vector3(x0 + 0.05, 0.42, z0 - 0.012), Vector3(x1 - 0.05, 0.45, z1), 0.006)      # the seat board, overhanging
	span(oak_dark, Vector3(x0 + 0.05, 0.45, z1 - 0.045), Vector3(x1 - 0.05, 0.9, z1), 0.004)      # back panel
	span(oak_dark, Vector3(x0 + 0.03, 0.88, z1 - 0.06), Vector3(x1 - 0.03, 0.93, z1), 0.01)      # its cap
	for i in 3:
		var bx := x0 + 0.05 + (x1 - x0 - 0.1) * (i + 0.5) / 3.0
		span(oak, Vector3(bx - 0.23, 0.52, z1 - 0.058), Vector3(bx + 0.23, 0.84, z1 - 0.044), 0.012)
	box(velvet, Vector3(x1 - x0 - 0.2, 0.075, 0.46), Vector3((x0 + x1) / 2.0, 0.4875, (z0 + z1) / 2.0 + 0.01), 0.035)
	for sx in [x0 + 0.13, x1 - 0.13]:      # bolsters, as the East Hall's
		add(velvet, Kit.lathe(PackedVector2Array([Vector2(0, -0.14), Vector2(0.04, -0.13), Vector2(0.07, -0.09), Vector2(0.078, 0), Vector2(0.07, 0.09), Vector2(0.04, 0.13), Vector2(0, 0.14)]), 14),
			Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(sx, 0.6, z1 - 0.09)))
	block_rect((x0 + x1) / 2.0, (z0 + z1) / 2.0, x1 - x0, 0.55)

func _coffer() -> void:
	var cx := 5.35
	var cz := 5.5
	span(oak_dark, Vector3(cx - 0.3, 0.0, cz - 0.17), Vector3(cx + 0.3, 0.05, cz + 0.17), 0.004)
	span(oak, Vector3(cx - 0.28, 0.05, cz - 0.15), Vector3(cx + 0.28, 0.3, cz + 0.15), 0.006)
	span(oak_dark, Vector3(cx - 0.31, 0.3, cz - 0.18), Vector3(cx + 0.31, 0.345, cz + 0.18), 0.012)      # the lid
	for bx in [-0.2, 0.2]:      # iron bands and a hasp
		span(iron, Vector3(cx + bx - 0.022, 0.05, cz - 0.157), Vector3(cx + bx + 0.022, 0.347, cz + 0.157), 0.002)
	span(iron, Vector3(cx - 0.02, 0.22, cz - 0.17), Vector3(cx + 0.02, 0.33, cz - 0.15), 0.003)
	for k in 6:      # a bundle of tapers on the lid, tied with a cord
		var a := rng.randf_range(-0.12, 0.12)
		var o := Vector3(cx - 0.08 + k * 0.03, 0.36 + (0.012 if k % 2 == 0 else 0.0), cz + rng.randf_range(-0.03, 0.03))
		rod(wax, o - Vector3(0.0, 0.0, 0.16 + a), o + Vector3(0.0, 0.0, 0.16 - a), 0.0095, 8)
	rod(linen, Vector3(cx - 0.085, 0.37, cz - 0.04), Vector3(cx + 0.1, 0.37, cz - 0.04), 0.0045, 6)
	block_rect(cx, cz, 0.62, 0.36)

# ---------------------------------------------------------------- lights and the flames' life

func _lights() -> void:
	# the room's three lamps: one in the stand, one in each lantern; the lanterns' light throws the cage's shadows
	var spots := {"n_lamp0": Vector3(C.x, 1.9, C.y), "n_lamp1": Vector3(1.0, 1.82, 1.0), "n_lamp2": Vector3(5.0, 1.82, 5.0)}
	for n in spots:
		if room.lights.has(n):
			var l: Light3D = room.lights[n]
			l.global_position = room.to_global(spots[n])
			l.omni_range = 7.0
			l.omni_attenuation = 1.3
			l.shadow_enabled = n != "n_lamp0"
			if n != "n_lamp0":
				l.shadow_blur = 1.4

	# what the stand's twenty-odd flames and the lanterns throw up on the vault and back down off its plaster: one soft warm
	# fill under the crown (no shadows: the vault is what it lights)
	var fill := OmniLight3D.new()
	fill.name = "VaultBounce"
	fill.light_color = Color(1.0, 0.78, 0.52)
	fill.light_energy = 0.3
	fill.omni_range = 4.6
	fill.omni_attenuation = 1.0
	fill.shadow_enabled = false
	fill.position = Vector3(C.x, 3.05, C.y)
	root.add_child(fill)
	bounce = fill
	if room.lights.has("n_lamp0"):
		bounce_from = room.lights["n_lamp0"]

var bounce: OmniLight3D
var bounce_from: Light3D
var bounce_base := -1.0      # the stand light's energy when the room has settled (first frame), full lit

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	if bounce_base < 0.0 and bounce_from != null and t > 2.0:
		bounce_base = maxf(0.01, bounce_from.light_energy)
	if bounce != null and bounce_from != null and bounce_base > 0.0:      # the fill is the stand's light, thrown back: it dims and goes out with the candles
		bounce.light_energy = 0.3 * clampf(bounce_from.light_energy / bounce_base, 0.0, 1.4)
		bounce.visible = bounce_from.visible
	for f in flames:
		var m: MeshInstance3D = f[0]
		if m.visible:
			flicker(m, f[1])
