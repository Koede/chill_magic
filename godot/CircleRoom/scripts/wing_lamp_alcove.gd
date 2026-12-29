extends "res://scripts/hall_dress.gd"
## The Lamp Alcove, built properly (11 Dec 2026). The generated hall was a painted box: a checker "tile" floor, ribs and
## wainscot as flat cards, four cup-shaped lamps and a sea view pasted on the wall. Its intro: "a round-shouldered alcove
## where four ways part, hung with coloured glass lamps, a cushioned window bench under the sea window", one lamp for
## each way: red, green, amber, blue, and a ribbon tied to the blue one, which goes to the sea.
##   floor     encaustic tiles of 15 cm on a mortar bed, chamfered, glazed (interior_tiles, three-quarter gloss): a
##             compass rose whose four arms point to the four doors in their lamps' colours, a cream and terracotta
##             diamond field, a slate-blue border, a brass compass ring and star let in at the middle
##   walls     a glazed-tile dado of single tiles to 1.2 m (cream, with a blue band and a terracotta course and a stone
##             cap), warm limewash above, a stone cornice at the springing of the vault
##   vault     a cloister vault (a shallow dome on the square, so each wall stops at the springing with no arches
##             over the doors): night-blue plaster with a field of brass star studs, oak hip ribs, a brass rosette
##   window    the sea window through the south wall (hall_dress.gd south_window): stone reveal, mullion and transom,
##             oak casements, the room's sea shader following the castle's clock, the seat under it
##   lamps     four lamps on chains, one by each door, faceted coloured glass with brass caps, a wick flame inside and the
##             room's own coloured light; they swing a little in the draught, and the ribbon on the blue one streams
##   table     a round oak table with a turned pedestal and three feet, a brass tray with four glass oil bottles, scissors
##             and an oil lamp (the room's warm light)
## `--nolampdress` shows the old alcove.

const SPRING := 3.0
const RISE := 0.55
const CELL := 0.15
const DOOR_HOLE := [2.04, 3.96]
const WIN_X := 5.0
const WIN_HALF := 0.7
const SILL := 1.2
const HEAD := 2.7
## [light node, door, position of the lamp, glass colour]
const LAMPS := [["n_clamp2", "w", Vector2(1.05, 3.0), "e0a030"], ["n_clamp1", "n", Vector2(3.0, 1.05), "3fa05f"],
	["n_clamp0", "e", Vector2(4.95, 3.0), "d0402e"], ["n_clamp3", "s", Vector2(3.0, 4.95), "3a6ed8"]]
const LAMP_BOTTOM := 2.05

var glaze: Dictionary = {}
var plaster_warm: StandardMaterial3D
var night_plaster: StandardMaterial3D
var swingers: Array = []      # [pivot, light, phase, speed]
var ribbon: Array = []        # [node, phase]
var flames: Array = []
var glass_mats: Dictionary = {}

func light_scale(n: String) -> float:
	if Slot.has(self, "--nolampdress"):
		return 1.0
	return 0.55 if n == "n_lamp0" else 0.8

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--nolampdress"):
		return
	L = 6.0
	W = 6.0
	H = 3.6
	rng.seed = 9911
	root = Node3D.new()
	root.name = "LampDress"
	room.add_child(root)
	hide_old(["skirt_", "cornice_", "tile", "rib", "cc", "wain", "prop_", "seat", "cushion", "sea", "win_sea", "gull", "lg", "lampchain", "lampcup", "lampfoot", "glow_p", "n_floor", "n_ceiling", "n_wall_s"], [])
	base_materials()
	plaster_warm = Kit.pbr("plaster_limewash", Color("d2bf94"), 1.6, 0.6, 0.0, 1.0)
	plaster_warm.cull_mode = BaseMaterial3D.CULL_DISABLED
	night_plaster = Kit.pbr("clay_plaster", Color("7088b4"), 1.4, 0.5, 0.0, 0.9)
	night_plaster.cull_mode = BaseMaterial3D.CULL_DISABLED
	for m in room.find_children("n_wall_*", "MeshInstance3D", true, false):
		if str(m.name) != "n_wall_s":
			m.material_override = plaster_warm
	_materials()
	south_wall_with_window(WIN_X, WIN_HALF, SILL, HEAD)
	_floor()
	_dado()
	_vault()
	south_window(WIN_X, WIN_HALF, SILL, HEAD, true)
	_table()
	flush()
	for l in LAMPS:
		_lamp(l)
	_lights()
	print("lamp alcove: dressed, %d cells blocked, %d lamps" % [blocked, swingers.size()])

func _materials() -> void:
	for e in [["cream", "dbcfb2", 0.35], ["terra", "a85c3c", 0.4], ["slate", "46607e", 0.3], ["amber", "d49a38", 0.3], ["green", "4a8a60", 0.3],
			["red", "b03a2c", 0.3], ["blue", "3a68a8", 0.3], ["brown", "50382c", 0.5], ["white", "e8e0cc", 0.3]]:
		glaze[e[0]] = Kit.pbr("interior_tiles", Color(e[1]), 0.6, 0.6, 0.0, e[2]).duplicate()
		(glaze[e[0]] as StandardMaterial3D).uv1_world_triplanar = true
		no_shadow[glaze[e[0]]] = true      # floor and dado: flat on the wall, nothing behind them to shade

# ---------------------------------------------------------------- floor

func _tile(mat: String, x: float, z: float, size := CELL) -> void:
	var th := 0.02 + rng.randf_range(-0.0015, 0.0015)
	add(glaze[mat], block_mesh(Vector3(size - 0.006, th, size - 0.006), 0.004), Transform3D(Basis.IDENTITY, Vector3(x, th / 2.0, z)))

## which glaze a floor tile at (x, z) is
func _floor_glaze(x: float, z: float) -> String:
	var dx := x - 3.0
	var dz := z - 3.0
	var edge := minf(minf(x, L - x), minf(z, W - z))
	if edge < CELL * 1.5:
		return "slate"
	if edge < CELL * 2.5:
		return "cream"
	# the compass arms: a tapering point toward each door, in the colour of its lamp
	var ax := absf(dx)
	var az := absf(dz)
	if ax > az:      # west and east arms
		var w := 0.4 * (1.0 - (ax - 0.3) / 2.6)
		if az < w and ax > 0.3:
			return "amber" if dx < 0.0 else "red"
	else:
		var w := 0.4 * (1.0 - (az - 0.3) / 2.6)
		if ax < w and az > 0.3:
			return "green" if dz < 0.0 else "blue"
	var r := Vector2(dx, dz).length()
	if r < 0.55:
		return "brown"
	return "terra" if (int(floor(x / CELL)) + int(floor(z / CELL))) % 2 == 0 else "cream"

func _floor() -> void:
	span(mortar, Vector3(-0.05, -0.05, -0.05), Vector3(L + 0.05, 0.004, W + 0.05), 0.0)
	var n := int(L / CELL)
	for j in n:
		for i in n:
			var x := (i + 0.5) * CELL
			var z := (j + 0.5) * CELL
			_tile(_floor_glaze(x, z), x, z)
	# a brass compass ring and eight-pointed star let into the middle, under the table
	ring(brass, Vector3(3.0, 0.022, 3.0), 0.52, 0.009, Basis.IDENTITY, 48)
	ring(brass, Vector3(3.0, 0.022, 3.0), 0.46, 0.005, Basis.IDENTITY, 48)
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		beam(brass, Vector3(3.0, 0.024, 3.0) + d * 0.1, Vector3(3.0, 0.024, 3.0) + d * (0.44 if k % 2 == 0 else 0.3), 0.012, 0.002, 0.004)
	for d in [[0.0, 3.0, true], [L, 3.0, true], [3.0, 0.0, false], [3.0, W, false]]:      # worn stone at each door
		if d[2]:
			span(stone, Vector3(d[0] - 0.2 if d[0] > 0.0 else 0.0, 0.0, 2.04), Vector3(d[0] if d[0] > 0.0 else 0.2, 0.03, 3.96), 0.008)
		else:
			span(stone, Vector3(2.04, 0.0, d[1] - 0.2 if d[1] > 0.0 else 0.0), Vector3(3.96, 0.03, d[1] if d[1] > 0.0 else 0.2), 0.008)

# ---------------------------------------------------------------- the glazed dado

func _dado() -> void:
	for wall in ["n", "s", "w", "e"]:
		var holes: Array = [DOOR_HOLE]
		if wall == "s":
			holes.append([u_of("s", WIN_X) - WIN_HALF - 0.28, u_of("s", WIN_X) + WIN_HALF + 0.28])
		for r in runs(wall, holes):
			_dado_run(wall, r[0], r[1])
	# the stone cornice at the springing of the vault, all round
	for wall in ["n", "s", "w", "e"]:
		var f := frame(wall)
		wspan(stone, f, Vector3(0.0, 2.9, 0.0), Vector3(wall_len(wall), 3.0, 0.1), 0.01)
		wspan(stone, f, Vector3(0.0, 2.86, 0.0), Vector3(wall_len(wall), 2.9, 0.06), 0.006)
	# pilasters at the corners, plain, to carry it
	for cx in [0.0, L - 0.13]:
		for cz in [0.0, W - 0.13]:
			span(stone, Vector3(cx, 1.28, cz), Vector3(cx + 0.13, 2.86, cz + 0.13), 0.008)
			span(stone, Vector3(cx - 0.01, 2.78, cz - 0.01), Vector3(cx + 0.14, 2.86, cz + 0.14), 0.008)

## six courses of 20 cm glazed tiles and a stone cap: terracotta at the foot, cream, a blue band, cream, a terracotta line
func _dado_run(wall: String, u0: float, u1: float) -> void:
	var f := frame(wall)
	var course := ["terra", "cream", "cream", "blue", "cream", "terra"]
	var ts := 0.2
	var n := maxi(1, int(round((u1 - u0) / ts)))
	var w := (u1 - u0) / n
	wspan(stone, f, Vector3(u0, 0.0, 0.0), Vector3(u1, 0.07, 0.07), 0.006)      # skirting
	wspan(mortar, f, Vector3(u0, 0.07, 0.0), Vector3(u1, 1.2, 0.02), 0.0)
	for c in course.size():
		for i in n:
			var u := u0 + (i + 0.5) * w
			var mat: String = course[c]
			if c == 3 and i % 2 == 1:
				mat = "white"      # the band alternates blue and white
			var th := 0.016 + rng.randf_range(-0.001, 0.001)
			var v := 0.07 + (c + 0.5) * 0.188
			add(glaze[mat], block_mesh(Vector3(w - 0.006, 0.186 - 0.004, th), 0.004), Transform3D(f.basis, f * Vector3(u, v, 0.02 + th / 2.0)))
	wspan(stone, f, Vector3(u0, 1.2, 0.0), Vector3(u1, 1.25, 0.07), 0.01)      # the cap
	wspan(stone, f, Vector3(u0, 1.25, 0.0), Vector3(u1, 1.27, 0.045), 0.004)

# ---------------------------------------------------------------- the vault

func vy(x: float, z: float) -> float:
	return vault_y(x, z, 0.0, 0.0, L, W, SPRING, RISE, true)

func _vault() -> void:
	vault_mesh(night_plaster, 0.0, 0.0, L, W, SPRING, RISE, 48, true)
	var n := 24
	for diag in [[Vector2(0, 0), Vector2(L, W)], [Vector2(L, 0), Vector2(0, W)]]:      # the hips
		var pts := []
		for i in n + 1:
			var p: Vector2 = (diag[0] as Vector2).lerp(diag[1], float(i) / n)
			pts.append(Vector3(p.x, vy(p.x, p.y) - 0.035, p.y))
		rib(oak_dark, pts, 0.11, 0.1, 0.01)
	# the brass stars: studs scattered over the sky, a few larger, where no rib crosses
	for k in 90:
		var x := rng.randf_range(0.25, L - 0.25)
		var z := rng.randf_range(0.25, W - 0.25)
		if absf((x - 3.0) - (z - 3.0)) < 0.18 or absf((x - 3.0) + (z - 3.0)) < 0.18:
			continue
		var big := k % 9 == 0
		var rr := 0.022 if big else 0.011
		var nrm := Vector3(0, -1, 0)
		add(brass, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(rr, 0.0), Vector2(rr * 0.8, 0.006), Vector2(0.0, 0.011)]), 8),
			Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(x, vy(x, z) - 0.0, z)))
	# the rosette at the crown
	var cy := vy(3.0, 3.0)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.21, 0.015), Vector2(0.17, 0.045), Vector2(0.1, 0.075), Vector2(0.05, 0.1), Vector2(0.0, 0.11)]), Vector3(3.0, cy, 3.0), 28, Basis(Vector3(1, 0, 0), PI))
	for k in 12:
		var a := TAU * k / 12.0
		add(brass, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.01), Vector2(0.02, 0.05), Vector2(0.0, 0.1)]), 8),
			Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3(0, 0, 1), -1.5), Vector3(3.0 + cos(a) * 0.19, cy - 0.01, 3.0 + sin(a) * 0.19)))

# ---------------------------------------------------------------- the table

func _table() -> void:
	var c := Vector3(3.0, 0.0, 3.0)
	# a round top on a turned pedestal and three feet
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.1), Vector2(0.038, 0.16), Vector2(0.034, 0.42), Vector2(0.06, 0.46), Vector2(0.066, 0.52),
		Vector2(0.04, 0.58), Vector2(0.034, 0.62), Vector2(0.07, 0.66), Vector2(0.07, 0.69), Vector2(0.0, 0.69)]), c + Vector3(0, 0.0, 0), 18)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		beam(oak_dark, c + d * 0.04 + Vector3(0, 0.12, 0), c + d * 0.3 + Vector3(0, 0.025, 0), 0.05, 0.008)
		box(oak_dark, Vector3(0.1, 0.03, 0.06), c + d * 0.31 + Vector3(0, 0.015, 0), 0.008, -a)
	turned(oak, PackedVector2Array([Vector2(0.0, 0.69), Vector2(0.42, 0.69), Vector2(0.44, 0.7), Vector2(0.44, 0.73), Vector2(0.41, 0.745), Vector2(0.0, 0.745)]), c, 40)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.745), Vector2(0.3, 0.745), Vector2(0.32, 0.752), Vector2(0.32, 0.762), Vector2(0.3, 0.756), Vector2(0.0, 0.756)]), c, 40)      # the tray
	# four oil bottles in the lamps' colours, a pair of scissors, an oil lamp
	var cols := [Color("e0a030"), Color("3fa05f"), Color("d0402e"), Color("3a6ed8")]
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var p := c + Vector3(cos(a) * 0.2, 0.756, sin(a) * 0.2)
		var gm := _glass(cols[k], 0.5, 0.15)
		var body := Kit.put(root, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.04, 0.02), Vector2(0.042, 0.07), Vector2(0.03, 0.1), Vector2(0.014, 0.12), Vector2(0.015, 0.15),
			Vector2(0.02, 0.155), Vector2(0.0, 0.155)]), 14), gm, p)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add(brass, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.014, 0.03), Vector2(0.0, 0.03)]), 8), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.15, 0)))      # a cork
	box(iron, Vector3(0.012, 0.004, 0.11), c + Vector3(-0.03, 0.766, 0.02), 0.001, 0.3)
	box(iron, Vector3(0.012, 0.004, 0.11), c + Vector3(-0.03, 0.766, 0.02), 0.001, -0.3)
	# the oil lamp in the middle: brass foot and stem, a glass font, a chimney, a flame
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.012), Vector2(0.025, 0.03), Vector2(0.015, 0.08), Vector2(0.03, 0.1), Vector2(0.0, 0.1)]), c + Vector3(0, 0.756, 0), 18)
	var font := Kit.put(root, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.015), Vector2(0.055, 0.05), Vector2(0.03, 0.085), Vector2(0.0, 0.09)]), 16), _glass(Color("f0d890"), 0.4, 0.1), c + Vector3(0, 0.856, 0))
	font.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.012), Vector2(0.0, 0.012)]), c + Vector3(0, 0.945, 0), 14)
	var chim := Kit.put(root, Kit.lathe(PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.028, 0.06), Vector2(0.02, 0.13), Vector2(0.019, 0.2)]), 14), _glass(Color("fff4d8"), 0.12, 0.05), c + Vector3(0, 0.955, 0))
	chim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fl := MeshInstance3D.new()
	fl.mesh = flame_mesh()
	fl.material_override = flame
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.position = c + Vector3(0, 0.963, 0)
	fl.scale = Vector3(1.5, 1.5, 1.5)
	fl.name = "dress_flame"
	root.add_child(fl)
	flames.append([fl, 1.7, 1.5])
	block_rect(3.0, 3.0, 0.9, 0.9)

func _glass(c: Color, alpha: float, glow: float) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [c.to_html(), alpha, glow]
	if not glass_mats.has(key):
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(c.r, c.g, c.b, alpha)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.04
		g.metallic_specular = 0.9
		g.emission_enabled = true
		g.emission = c
		g.emission_energy_multiplier = glow
		g.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass_mats[key] = g
	return glass_mats[key]

# ---------------------------------------------------------------- the lamps

func _lamp(spec: Array) -> void:
	var p: Vector2 = spec[2]
	var col := Color(spec[3])
	var top := vy(p.x, p.y)
	var pivot := Node3D.new()
	pivot.name = "lamp_" + str(spec[1])
	pivot.position = Vector3(p.x, top - 0.02, p.y)
	root.add_child(pivot)
	# the rose, the chain, brass cap, ring, a faceted glass body, brass base and a small tassel
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.018), Vector2(0.025, 0.04), Vector2(0.0, 0.045)]), Vector3(p.x, top - 0.045, p.y), 14, Basis(Vector3(1, 0, 0), PI))
	var body_top := LAMP_BOTTOM + 0.33
	chain(brass, Vector3(p.x, top - 0.045, p.y), Vector3(p.x, body_top + 0.12, p.y), 0.05, 0.005)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.04, 0.02), Vector2(0.11, 0.05), Vector2(0.115, 0.075), Vector2(0.0, 0.075)]), Vector3(p.x, body_top - 0.01, p.y), 22)
	ring(brass, Vector3(p.x, body_top + 0.105, p.y), 0.026, 0.005, Basis(Vector3(1, 0, 0), PI / 2.0), 14)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, -0.035), Vector2(0.06, -0.02), Vector2(0.1, 0.0), Vector2(0.1, 0.02), Vector2(0.0, 0.035)]), Vector3(p.x, LAMP_BOTTOM, p.y), 22)
	# the tassel: a brass bead and silk threads of the glass colour
	add(brass, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.013, 0.012), Vector2(0.015, 0.025), Vector2(0.0, 0.04)]), 10), Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(p.x, LAMP_BOTTOM - 0.02, p.y)))
	for k in 6:
		var a := TAU * k / 6.0
		rod(Kit.flat(col.lightened(0.15), 0.8), Vector3(p.x + cos(a) * 0.006, LAMP_BOTTOM - 0.06, p.y + sin(a) * 0.006), Vector3(p.x + cos(a) * 0.014, LAMP_BOTTOM - 0.17, p.y + sin(a) * 0.014), 0.0025, 4)
	flush_into(pivot)
	# the lamp's own light is inside this cage, and so would be shadowed by its cap and dish from everything above it: the
	# vault. A lamp gives its light through its glass and out of its open ends, so none of its pieces throw a shadow of their own
	for ch in pivot.get_children():
		if ch is MeshInstance3D:
			(ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the glass: a faceted body, eight flat faces bellied at the middle, translucent and a little lit from within
	var prof := PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.075, 0.03), Vector2(0.1, 0.09), Vector2(0.112, 0.16), Vector2(0.1, 0.24), Vector2(0.07, 0.295), Vector2(0.0, 0.3)])
	var gm := Kit.put(pivot, Kit.lathe(prof, 8), _glass(col, 0.58, 0.9), Vector3(0, LAMP_BOTTOM - top + 0.02, 0))
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the wick's flame inside
	var fl := MeshInstance3D.new()
	fl.mesh = flame_mesh()
	fl.material_override = flame
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.position = Vector3(0, LAMP_BOTTOM - top + 0.1, 0)
	fl.scale = Vector3(2.2, 2.2, 2.2)
	fl.name = "dress_flame"
	pivot.add_child(fl)
	flames.append([fl, rng.randf() * 6.0, 2.2])
	var l: Light3D = room.lights.get(spec[0])
	swingers.append([pivot, l, rng.randf() * TAU, rng.randf_range(0.5, 0.7)])
	if spec[1] == "s":      # the ribbon, tied to the blue lamp's ring and streaming in the draught: five little pieces on a chain
		_ribbon(pivot, Vector3(0.04, body_top + 0.1 - top, 0.0))

func _ribbon(pivot: Node3D, at: Vector3) -> void:
	var satin := Kit.pbr("crepe_satin", Color("2f4f9c"), 0.3, 0.5, 0.0, 0.5).duplicate()
	satin.cull_mode = BaseMaterial3D.CULL_DISABLED
	satin.rim_enabled = true
	satin.rim = 0.4
	# a knot, then five lengths hung one from the end of the last, each a thin strip with a little twist
	add(satin, Kit.lathe(PackedVector2Array([Vector2(0.0, -0.012), Vector2(0.014, -0.006), Vector2(0.014, 0.008), Vector2(0.0, 0.014)]), 8), Transform3D(Basis.IDENTITY, pivot.position + at))
	flush_into(pivot)
	var parent: Node3D = pivot
	var pos := at
	for i in 6:
		var seg := Node3D.new()
		seg.position = pos if i == 0 else Vector3(0, -0.07, 0)
		parent.add_child(seg)
		var q := QuadMesh.new()
		q.size = Vector2(0.032 - 0.0012 * i, 0.075)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = satin
		mi.position = Vector3(0, -0.035, 0)
		mi.rotation.y = 0.4
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.add_child(mi)
		ribbon.append([seg, i * 0.55 + 0.3])
		parent = seg

# ---------------------------------------------------------------- lights and life

func _lights() -> void:
	if room.lights.has("n_lamp0"):
		var l: Light3D = room.lights["n_lamp0"]
		l.global_position = room.to_global(Vector3(3.0, 1.15, 3.0))
		l.omni_range = 6.5
	for sp in LAMPS:
		if room.lights.has(sp[0]):
			var l: Light3D = room.lights[sp[0]]
			l.global_position = room.to_global(Vector3(sp[2].x, LAMP_BOTTOM + 0.17, sp[2].y))
			l.omni_range = 5.2
			l.omni_attenuation = 1.4

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	for s in swingers:
		var piv: Node3D = s[0]
		var a: float = 0.03 * sin(t * s[3] + s[2]) + 0.012 * sin(t * 1.9 + s[2] * 2.0)
		piv.rotation = Vector3(a, 0.0, 0.7 * 0.03 * sin(t * s[3] * 0.8 + s[2] + 1.3))
		if s[1] != null:      # the lamp's own light goes with it
			var lt: Light3D = s[1]
			lt.global_position = piv.global_transform * Vector3(0, LAMP_BOTTOM + 0.17 - (piv.position.y), 0)
	for f in flames:
		var m: MeshInstance3D = f[0]
		if m.visible:
			flicker(m, f[1], f[2])
	for r in ribbon:      # streams a little more toward the end
		var n: Node3D = r[0]
		n.rotation = Vector3(0.22 * sin(t * 1.3 + r[1]) + 0.1, 0.0, 0.28 * sin(t * 1.0 + r[1] * 1.4))
