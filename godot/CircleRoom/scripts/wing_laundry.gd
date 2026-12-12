extends "res://scripts/shell_props.gd"
## The Laundry: panelled to shoulder height, flagged floor, joists, two high windows, and its working furniture made as it
## is made (12 Dec 2026; the polish layer had boxes for all of it): a brick copper with its fire, a cast-iron mangle with
## oak rollers and a handwheel, a staved washtub, a ceiling airer on pulleys, a washing line, a tin bath on its hook, a
## plank bench with folded linen, a stool, a shelf on forged brackets, a peg rail. `--nolaundrydress` shows the old room.
func setup(r: Node3D) -> void:
	if Slot.has(self, "--nolaundrydress"):
		return
	cfg = {"L": 6.0, "W": 5.0, "H": 3.0, "plaster": Color("e0d6bc"), "ceiling": Color("e4dcc8"), "dado": "panel", "dado_top": 1.35, "dado_tint": Color("7f9a8a"),
		"floor": "flags", "beams": [["x", 1.5], ["x", 3.5]], "day": 3.0, "lamp_scale": 2.2, "seed": 31,
		"holes": {"s": [[0.6, 1.6, 0.0, 2.1, false]], "n": [[2.7, 3.7, 1.45, 2.45, true]], "w": [[2.0, 3.0, 1.2, 2.4, true]]},
		"kill": [[2.4, 1.8, 1.5, 3.9, 2.6, 2.3], [2.4, 0.9, 0.0, 4.0, 2.6, 0.3], [0.0, 1.0, 1.7, 0.4, 2.5, 3.3], [0.9, 2.3, 3.0, 5.1, 2.45, 3.4],
			[0.45, 0.0, 0.25, 1.95, 3.0, 1.8],      # the copper, its glow card and flue
			[2.55, 0.0, 0.35, 3.85, 0.75, 1.65],      # the tub
			[4.45, 0.0, 0.95, 5.75, 1.25, 1.65],      # the mangle
			[4.55, 0.0, 3.5, 5.85, 0.5, 4.1], [5.19, 0.44, 3.62, 5.61, 0.63, 3.97],      # the bench and the linen on it
			[4.15, 0.0, 2.05, 4.65, 0.52, 2.55],      # the stool
			[5.7, 1.35, 1.75, 6.0, 1.63, 3.45],      # the east shelf and its black brackets
			[2.2, 1.5, 1.4, 4.2, 3.0, 2.4],      # the airer and the linen on it
			[1.8, 0.75, 4.85, 2.2, 1.5, 5.0],      # the peg bag
			[5.35, 0.6, 3.75, 6.0, 1.96, 4.65],      # the tin bath and its hook
			[0.8, 0.1, 3.3, 1.6, 0.35, 3.9]],      # the laundry heaped in the basket
		"kill_names": ["sheet"]}
	build_shell(r)
	prop_materials()
	_line()
	_copper()
	_tub()
	_mangle()
	_airer()
	bench(spot(5.2, 3.58), 1.2, 0.45, 0.4, pine_m)
	for k in 3:      # folded sheets on the bench
		osoft(cloth_of("linen", [Color("f6f2e8"), Color("dce6ee"), Color("f0e4d8")][k], 0.4), spot(5.42, 3.8, 0.05 * (k - 1)), Vector3(0, 0.475 + k * 0.05, 0), Vector3(0.36, 0.05, 0.3), 0.02, 0.006)
	stool(spot(4.4, 2.3), 0.44, 0.17, pine_m, Color("c87a6a"))
	wall_shelf("e", 1.8, 3.4, 1.64, 0.24)
	_heap()
	_pegs()
	_tin_bath()
	finish_shell()

## a washing line across the room with sheets, towels and a shirt on it, each a real folded cloth pegged along its top edge
func _line() -> void:
	var y := 2.62
	var z := 3.18
	var rope := Kit.flat(Color("b8a888"), 0.9)
	var x0 := 0.7
	var x1 := 5.3
	rod(rope, Vector3(x0, y + 0.02, z), Vector3(x1, y + 0.02, z), 0.008, 6)
	span(oak_dark, Vector3(x0 - 0.06, y - 0.02, z - 0.03), Vector3(x0 + 0.02, y + 0.06, z + 0.03), 0.004)
	span(oak_dark, Vector3(x1 - 0.02, y - 0.02, z - 0.03), Vector3(x1 + 0.06, y + 0.06, z + 0.03), 0.004)
	var tints := [Color("f0ebe0"), Color("d6e0ea"), Color("efe6d2"), Color("e8d8d8"), Color("e0e6dc")]
	var xs := [0.95, 1.95, 2.95, 3.85, 4.6]
	var wd := [0.8, 0.85, 0.75, 0.6, 0.55]
	var dp := [0.68, 0.7, 0.6, 0.5, 0.66]      # hung high: the clear height under them is a head's
	for i in xs.size():
		var m := Kit.pbr("linen", tints[i], 0.8, 0.6, 0.0, 0.95).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth(m, Vector3(xs[i], y, z), Vector3(xs[i] + wd[i], y, z), dp[i], 2.0 + i % 2, 0.03)
		for px in [xs[i] + 0.06, xs[i] + wd[i] - 0.06]:
			span(oak, Vector3(px - 0.012, y - 0.03, z - 0.012), Vector3(px + 0.012, y + 0.03, z + 0.012), 0.002)      # pegs

## the copper: a brick housing with a stone coping, the copper pan set in it with a lid half on, the firebox door open on
## its embers, the ash-pit below, an iron flue up the wall
func _copper() -> void:
	var x0 := 0.55
	var x1 := 1.85
	var z0 := 0.3
	var zf := 1.6      # the front face
	var top := 0.92      # the coping: the pan's lid then lies at 1.05, where things were put down on the old copper
	var cx := 1.2
	var cz := 0.95
	# the housing, in pieces round the firebox mouth (x 1.06..1.34, y 0.14..0.36)
	span(brick_m, Vector3(x0, 0.0, z0), Vector3(x1, top, zf - 0.12), 0.02)
	span(brick_m, Vector3(x0, 0.0, zf - 0.12), Vector3(1.06, top, zf), 0.02)
	span(brick_m, Vector3(1.34, 0.0, zf - 0.12), Vector3(x1, top, zf), 0.02)
	span(brick_m, Vector3(1.06, 0.36, zf - 0.12), Vector3(1.34, top, zf), 0.0)
	span(brick_m, Vector3(1.06, 0.0, zf - 0.12), Vector3(1.34, 0.06, zf), 0.0)
	# the firebox: embers on a grate at the back of the mouth, the ash-pit door below it shut
	span(ember_m, Vector3(1.08, 0.1, zf - 0.11), Vector3(1.32, 0.16, zf - 0.04), 0.01)
	for i in 6:
		var x := 1.08 + 0.24 * (i + 0.5) / 6.0
		rod(iron, Vector3(x, 0.095, zf - 0.11), Vector3(x, 0.095, zf - 0.02), 0.006, 6)
	span(oak_dark, Vector3(1.06, 0.16, zf - 0.12), Vector3(1.34, 0.36, zf - 0.11), 0.0)      # soot at the back
	# the iron door frame and the door, swung open on its hinges at the left
	for e in [[1.04, 0.12, 1.06, 0.38], [1.34, 0.12, 1.36, 0.38], [1.04, 0.36, 1.36, 0.38], [1.04, 0.12, 1.36, 0.14]]:
		span(iron, Vector3(e[0], e[1], zf - 0.005), Vector3(e[2], e[3], zf + 0.012), 0.002)
	var hinge := Vector3(1.04, 0.25, zf + 0.012)
	var open := deg_to_rad(110.0)
	var dir := Vector3(cos(open), 0.0, sin(open))
	var door_c := hinge + dir * 0.15
	add(iron, block_mesh(Vector3(0.3, 0.24, 0.012), 0.003), Transform3D(Basis(Vector3.UP, -open), door_c))
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.008, 0.02), Vector2(0.0, 0.022)]), hinge + dir * 0.27 + Vector3(-dir.z, 0, dir.x) * 0.01, 8, Basis(Vector3.UP, -open) * Basis(Vector3(1, 0, 0), PI / 2.0))
	span(iron, Vector3(1.08, 0.02, zf - 0.002), Vector3(1.32, 0.055, zf + 0.008), 0.002)      # the ash-pit door, shut
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.5, 0.2)
	glow.light_energy = 0.9
	glow.omni_range = 2.2
	glow.position = Vector3(1.2, 0.22, zf + 0.15)
	root.add_child(glow)
	glows.append(glow)
	# the stone coping, with the copper's round hole: four slabs round a square, the pan's lip covering the corners
	var R := 0.5
	span(stone, Vector3(x0 - 0.03, top, z0 - 0.03), Vector3(x1 + 0.03, top + 0.06, cz - R + 0.02), 0.012)
	span(stone, Vector3(x0 - 0.03, top, cz + R - 0.02), Vector3(x1 + 0.03, top + 0.06, zf + 0.03), 0.012)
	span(stone, Vector3(x0 - 0.03, top, cz - R + 0.02), Vector3(cx - R + 0.02, top + 0.06, cz + R - 0.02), 0.012)
	span(stone, Vector3(cx + R - 0.02, top, cz - R + 0.02), Vector3(x1 + 0.03, top + 0.06, cz + R - 0.02), 0.012)
	# the copper pan: hammered, a rolled lip over the coping, the bowl going down into the brick, water in it
	turned(copper_m, PackedVector2Array([Vector2(0.0, top - 0.3), Vector2(R - 0.12, top - 0.28), Vector2(R - 0.03, top - 0.1), Vector2(R, top + 0.04),
		Vector2(R + 0.04, top + 0.075), Vector2(R + 0.045, top + 0.09), Vector2(R + 0.02, top + 0.1), Vector2(R - 0.015, top + 0.085),
		Vector2(R - 0.04, top + 0.0), Vector2(R - 0.1, top - 0.15), Vector2(0.0, top - 0.2)]), Vector3(cx, 0.0, cz), 40)
	turned(water_m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(R - 0.035, 0.0), Vector2(0.0, 0.001)]), Vector3(cx, top + 0.03, cz), 36)
	# the lid: a round of boards with two battens and a turned handle, lying on the lip (things are put down on it)
	var disc := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		disc.append(Vector2(cos(a) * (R + 0.035), sin(a) * (R + 0.035)))
	add(oak, Kit.prism(disc, 0.0, 0.026, 0.006), Transform3D(Basis(Vector3(1, 0, 0), -PI / 2.0), Vector3(cx, top + 0.1, cz)))
	for k in range(-2, 3):
		var x := cx + k * 0.18
		var hz := sqrt(maxf(0.0, pow(R + 0.03, 2) - pow(x - cx, 2)))
		span(oak_dark, Vector3(x - 0.003, top + 0.125, cz - hz), Vector3(x + 0.003, top + 0.1265, cz + hz), 0.0)      # board joints
	for k in [-1.0, 1.0]:
		span(oak_dark, Vector3(cx - 0.4, top + 0.1, cz + k * 0.22 - 0.025), Vector3(cx + 0.4, top + 0.1 + 0.005, cz + k * 0.22 + 0.025), 0.003)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.022, 0.03), Vector2(0.035, 0.05), Vector2(0.0, 0.06)]), Vector3(cx, top + 0.126, cz), 12)
	# the flue: from the back of the housing up the wall to the ceiling, with a collar where it leaves the brick
	rod(iron, Vector3(cx, top + 0.06, 0.14), Vector3(cx, H, 0.14), 0.065, 16)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.09, 0.04), Vector2(0.0, 0.04)]), Vector3(cx, top + 0.06, 0.14), 16)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.075, 0.03), Vector2(0.0, 0.03)]), Vector3(cx, 1.9, 0.14), 16)
	for y in [1.4, 2.4]:      # wall straps
		span(iron, Vector3(cx - 0.08, y, 0.0), Vector3(cx + 0.08, y + 0.03, 0.06), 0.002)
	span(stone, Vector3(cx - 0.1, top + 0.06, 0.02), Vector3(cx + 0.1, top + 0.1, 0.3), 0.01)
	block_rect(cx, 0.95, 1.4, 1.4)

## the washtub: coopered staves tapering in to the foot, three iron hoops, two staves left long and pierced for lugs
func _tub() -> void:
	var c := Vector3(3.2, 0.0, 1.0)
	var n := 26
	var rb := 0.5
	var rt := 0.57
	var h := 0.7
	for i in n:
		var a := TAU * i / n
		var rad := Vector3(cos(a), 0.0, sin(a))
		var tang := Vector3(-sin(a), 0.0, cos(a))
		var lug := i == 0 or i == n / 2
		var ht := h + (0.12 if lug else 0.0)
		var b := c + rad * (rb + 0.013)
		var t2 := c + rad * (rb + (rt - rb) * ht / h + 0.013) + Vector3(0, ht, 0)
		var y := (t2 - b).normalized()
		var z := tang.cross(y).normalized()
		var tw := TAU * (rb + rt) / 2.0 / n - 0.004
		add(pine_m if i % 3 else oak, block_mesh(Vector3(tw, (t2 - b).length(), 0.026), 0.003), Transform3D(Basis(tang, y, z), (b + t2) / 2.0))
		if lug:
			var hole := c + rad * (rt + 0.013 + 0.01) + Vector3(0, h + 0.06, 0)
			ring(oak_dark, hole, 0.022, 0.005, Basis(tang, rad, Vector3.UP), 12)
	for hy in [0.1, 0.36, 0.6]:
		var r: float = rb + (rt - rb) * hy / h + 0.027
		turned(iron, PackedVector2Array([Vector2(r, 0.0), Vector2(r + 0.004, 0.0), Vector2(r + 0.004 + (rt - rb) * 0.045 / h, 0.045), Vector2(r + (rt - rb) * 0.045 / h, 0.045)]), c + Vector3(0, hy, 0), 40)
	turned(water_m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(rt - 0.02, 0.0), Vector2(0.0, 0.001)]), c + Vector3(0, 0.6, 0), 36)
	turned(pine_m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(rb + 0.01, 0.0), Vector2(rb + 0.01, 0.04), Vector2(0.0, 0.04)]), c, 32)
	# the tub's board lid, two thirds over (things get put down on it), the hot water steaming out of the open third
	var lid := PackedVector2Array()
	for i in 25:
		var a := -PI * 0.62 + PI * 1.24 * i / 24.0
		lid.append(Vector2(cos(a) * (rt + 0.01), sin(a) * (rt + 0.01)))
	add(pine_m, Kit.prism(lid, 0.0, 0.024, 0.005), Transform3D(Basis(Vector3(1, 0, 0), -PI / 2.0) * Basis(Vector3(0, 0, 1), PI * 0.5), c + Vector3(0, h, 0)))
	for k in [-0.35, -0.1, 0.12]:
		span(oak, Vector3(c.x - 0.45, h + 0.024, c.z + k - 0.02), Vector3(c.x + 0.4, h + 0.03, c.z + k + 0.02), 0.002)
	# a washboard leaning against the tub, outside
	var wb := Transform3D(Basis(Vector3.UP, -0.5) * Basis(Vector3(1, 0, 0), 0.22), c + Vector3(0.38, 0.0, 0.52))
	obox(oak, wb, Vector3(0, 0.33, 0), Vector3(0.34, 0.66, 0.02), 0.004)
	for k in 14:
		orod(zinc_m, wb, Vector3(-0.13, 0.15 + k * 0.026, 0.013), Vector3(0.13, 0.15 + k * 0.026, 0.013), 0.008, 6)
	ospan(oak, wb, Vector3(-0.17, 0.66, -0.01), Vector3(0.17, 0.72, 0.02), 0.006)
	var br := spot(c.x - 0.3, c.z + 0.3, 0.6, h + 0.03)
	obox(oak, br, Vector3(0, 0.015, 0), Vector3(0.18, 0.03, 0.07), 0.01)
	for i in 8:
		for k in 3:
			orod(Kit.flat(Color("c8b48a"), 0.95), br, Vector3(-0.075 + i * 0.021, 0.0, -0.022 + k * 0.022), Vector3(-0.075 + i * 0.021, -0.025, -0.022 + k * 0.022), 0.004, 4)
	block_rect(c.x, c.z, 1.2, 1.2)

## the mangle: two cast-iron side frames with scrolled arches, two oak rollers on iron axles, the pressure screw with its
## cross-handle on top, a handwheel with a crank on the right, cogs on the left, and a board to feed the linen in
func _mangle() -> void:
	var zc := 1.3
	var xs := [4.58, 5.42]
	var cast := iron
	for x in xs:
		var p := func(z: float, y: float) -> Vector3:
			return Vector3(x, y, z)
		# legs, splayed, meeting at the bearing; the arch above the bearings; feet
		rib(cast, [p.call(zc - 0.27, 0.0), p.call(zc - 0.12, 0.66), p.call(zc - 0.08, 0.98)], 0.04, 0.05, 0.006)
		rib(cast, [p.call(zc + 0.27, 0.0), p.call(zc + 0.12, 0.66), p.call(zc + 0.08, 0.98)], 0.04, 0.05, 0.006)
		var arch := []
		for i in 13:
			var th := PI * i / 12.0
			arch.append(p.call(zc + cos(th) * 0.09, 0.98 + sin(th) * 0.2))
		rib(cast, arch, 0.04, 0.05, 0.006)
		rib(cast, [p.call(zc - 0.2, 0.3), p.call(zc + 0.2, 0.3)], 0.035, 0.04, 0.005)
		for s in [-1.0, 1.0]:      # scrolls in the spandrels
			var sc := []
			for i in 18:
				var th := TAU * 1.2 * i / 17.0
				var rr := 0.07 * (1.0 - 0.7 * float(i) / 17.0)
				sc.append(p.call(zc + s * (0.1 + rr * cos(th) * 0.8), 0.45 + rr * sin(th)))
			rib(cast, sc, 0.028, 0.02, 0.004)
		span(cast, Vector3(x - 0.04, 0.0, zc - 0.33), Vector3(x + 0.04, 0.04, zc + 0.33), 0.008)
		for y in [0.72, 0.9]:      # bearing blocks
			span(cast, Vector3(x - 0.035, y - 0.05, zc - 0.07), Vector3(x + 0.035, y + 0.05, zc + 0.07), 0.01)
	var roller := Kit.pbr("oak", Color("e4d6bc"), 0.5, 0.6, 0.0, 0.75)
	for y in [0.72, 0.9]:
		rod(roller, Vector3(4.62, y, zc), Vector3(5.38, y, zc), 0.085, 24)
		rod(cast, Vector3(4.5, y, zc), Vector3(5.5, y, zc), 0.018, 10)
	rod(cast, Vector3(4.58, 0.24, zc), Vector3(5.42, 0.24, zc), 0.02, 10)      # the stretcher
	# the cross-head and pressure screw with its wheel
	span(cast, Vector3(4.56, 1.16, zc - 0.035), Vector3(5.44, 1.21, zc + 0.035), 0.008)
	rod(cast, Vector3(5.0, 0.95, zc), Vector3(5.0, 1.36, zc), 0.016, 10)
	ring(cast, Vector3(5.0, 1.36, zc), 0.1, 0.01, Basis.IDENTITY, 24)
	for k in 4:
		var a := TAU * k / 4.0
		rod(cast, Vector3(5.0, 1.36, zc), Vector3(5.0 + cos(a) * 0.1, 1.36, zc + sin(a) * 0.1), 0.007, 6)
	# the handwheel on the right axle, six curved spokes, and the crank handle
	var wc := Vector3(5.52, 0.9, zc)
	ring(cast, wc, 0.27, 0.016, Basis(Vector3(0, 0, 1), PI / 2.0), 40)
	turned(cast, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.04, 0.06), Vector2(0.0, 0.06)]), wc - Vector3(0.03, 0, 0), 14, Basis(Vector3(0, 0, 1), -PI / 2.0))
	for k in 6:
		var a := TAU * k / 6.0 + 0.2
		var pts := []
		for i in 6:
			var f := float(i) / 5.0
			var aa := a + 0.35 * sin(f * PI)
			pts.append(wc + Vector3(0.0, sin(aa) * (0.04 + 0.23 * f), cos(aa) * (0.04 + 0.23 * f)))
		rib(cast, pts, 0.02, 0.014, 0.003)
	var crank := wc + Vector3(0.0, sin(1.1) * 0.24, cos(1.1) * 0.24)
	rod(cast, crank, crank + Vector3(0.05, 0, 0), 0.01, 8)
	turned(oak, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.02, 0.05), Vector2(0.016, 0.1), Vector2(0.0, 0.1)]), crank + Vector3(0.05, 0, 0), 10, Basis(Vector3(0, 0, 1), -PI / 2.0))
	# cogs on the left
	ring(cast, Vector3(4.5, 0.72, zc), 0.085, 0.012, Basis(Vector3(0, 0, 1), PI / 2.0), 28)
	ring(cast, Vector3(4.5, 0.9, zc), 0.085, 0.012, Basis(Vector3(0, 0, 1), PI / 2.0), 28)
	for y in [0.72, 0.9]:
		for k in 16:
			var a := TAU * k / 16.0
			span(cast, Vector3(4.49, y + sin(a) * 0.097 - 0.008, zc + cos(a) * 0.097 - 0.008), Vector3(4.51, y + sin(a) * 0.097 + 0.008, zc + cos(a) * 0.097 + 0.008), 0.0)
	# the feed board, sloping up to the rollers' bite, and the tray under them
	beam(oak, Vector3(5.0, 0.74, zc + 0.36), Vector3(5.0, 0.8, zc + 0.12), 0.7, 0.004, 0.02)
	span(oak, Vector3(4.62, 0.5, zc - 0.32), Vector3(5.38, 0.52, zc - 0.08), 0.004)
	block_rect(5.0, zc, 1.1, 0.7)

## the airer: four rods between two shaped end-boards, hauled up on ropes over ceiling pulleys, the haul line belayed on
## a cleat on the west wall; linen folded over the rods
func _airer() -> void:
	var y := 2.28
	var xa := 2.3
	var xb := 4.1
	var zs := [1.62, 1.81, 2.0, 2.19]
	var rope := Kit.flat(Color("c8b48a"), 0.95)
	for x in [xa, xb]:
		rib(oak, [Vector3(x, y - 0.02, 1.48), Vector3(x, y + 0.04, 1.6), Vector3(x, y + 0.06, 1.9), Vector3(x, y + 0.04, 2.2), Vector3(x, y - 0.02, 2.33)], 0.03, 0.07, 0.006)
		rod(rope, Vector3(x, y + 0.08, 1.6), Vector3(x, H - 0.1, 1.9), 0.005, 5)
		rod(rope, Vector3(x, y + 0.08, 2.2), Vector3(x, H - 0.1, 1.9), 0.005, 5)
		turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.045, 0.03), Vector2(0.0, 0.03)]), Vector3(x - 0.015, H - 0.12, 1.9), 14, Basis(Vector3(0, 0, 1), PI / 2.0))
		rod(iron, Vector3(x, H - 0.1, 1.9), Vector3(x, H, 1.9), 0.006, 6)
	for z in zs:
		rod(pine_m, Vector3(xa - 0.04, y, z), Vector3(xb + 0.04, y, z), 0.016, 10)
	rod(rope, Vector3(xa, H - 0.1, 1.9), Vector3(0.12, H - 0.1, 1.6), 0.005, 5)      # the haul line, to the wall
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.04, 0.03), Vector2(0.0, 0.03)]), Vector3(0.12, H - 0.12, 1.585), 12, Basis(Vector3(1, 0, 0), PI / 2.0))
	rod(rope, Vector3(0.06, H - 0.12, 1.6), Vector3(0.06, 1.52, 1.6), 0.005, 5)
	span(iron, Vector3(0.0, 1.45, 1.52), Vector3(0.05, 1.5, 1.68), 0.004)      # the cleat
	rod(rope, Vector3(0.06, 1.47, 1.6), Vector3(0.07, 1.2, 1.62), 0.005, 5)
	# linen folded over the rods: each piece hangs down both sides of its rod
	var pieces := [[1.62, 2.45, 3.25, Color("f4f0e8"), 0.34, 0.26], [1.81, 3.35, 3.95, Color("dce6ee"), 0.3, 0.24], [2.0, 2.4, 3.0, Color("e8d8c8"), 0.36, 0.3], [2.19, 3.15, 4.0, Color("f2eee6"), 0.28, 0.32]]
	for pc in pieces:
		var m := cloth_of("linen", pc[3], 0.6)
		var z: float = pc[0]
		cloth(m, Vector3(pc[1], y + 0.017, z - 0.017), Vector3(pc[2], y + 0.017, z - 0.017), pc[4], 3.0, 0.012, 18, 8)
		cloth(m, Vector3(pc[1], y + 0.017, z + 0.017), Vector3(pc[2], y + 0.017, z + 0.017), pc[5], 3.0, 0.012, 18, 8)
		rod(m, Vector3(pc[1], y + 0.012, z), Vector3(pc[2], y + 0.012, z), 0.021, 10)      # the fold over the rod

## the laundry waiting in the basket: shirts and sheets heaped, soft, at odd angles (the cat sleeps on the pillow on top)
func _heap() -> void:
	var tints := [Color("f2eee6"), Color("dce6ee"), Color("e8d8c8"), Color("f6f2ea"), Color("e6ecdc")]
	var bits := [[1.18, 0.16, 3.58, 0.6, 0.12, 0.42, 0.3], [1.0, 0.24, 3.66, 0.36, 0.1, 0.3, -0.5], [1.34, 0.23, 3.5, 0.34, 0.09, 0.32, 0.9], [1.2, 0.27, 3.72, 0.3, 0.08, 0.26, 1.6], [1.4, 0.27, 3.7, 0.24, 0.07, 0.22, 0.2]]
	for i in bits.size():
		var b: Array = bits[i]
		osoft(cloth_of("linen", tints[i], 0.4), spot(b[0], b[2], b[6]), Vector3(0, b[1], 0), Vector3(b[3], b[4], b[5]), 0.04, 0.02)

## a peg rail on the south wall with an apron and a peg bag hanging from it
func _pegs() -> void:
	var f := frame("s")
	var u0 := u_of("s", 2.35)
	var u1 := u_of("s", 1.65)
	wspan(oak, f, Vector3(u0, 1.4, 0.0), Vector3(u1, 1.5, 0.022), 0.006)
	var pegs := []
	for k in 4:
		var u := u0 + (u1 - u0) * (k + 0.5) / 4.0
		var base := f * Vector3(u, 1.45, 0.022)
		turned(oak, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.01, 0.04), Vector2(0.012, 0.07), Vector2(0.016, 0.08), Vector2(0.0, 0.085)]), base, 10, f.basis * Basis(Vector3(1, 0, 0), PI / 2.0))
		pegs.append(base + f.basis * Vector3(0, 0, 0.06))
	var apron := cloth_of("rough_linen", Color("c8d4dc"), 0.5)
	cloth(apron, pegs[0] + Vector3(0.12, 0.0, 0.0) + f.basis * Vector3(0, 0, -0.03), pegs[0] - Vector3(0.12, 0.0, 0.0) + f.basis * Vector3(0, 0, -0.03), 0.72, 4.0, 0.02, 14, 12)
	osoft(cloth_of("linen", Color("c87a6a"), 0.4), Transform3D(f.basis, pegs[2] - Vector3(0, 0.22, 0) + f.basis * Vector3(0, 0, -0.02)), Vector3.ZERO, Vector3(0.3, 0.36, 0.09), 0.04, 0.0)
	rod(oak, pegs[2] + Vector3(-0.14, -0.03, 0), pegs[2] + Vector3(0.14, -0.03, 0), 0.008, 6)      # the bag's wire hanger

## the tin bath hanging on the east wall on its handle: a zinc tub turned on its side, the bottom out to the room, two
## swaged ribs round it and a handle at each end
func _tin_bath() -> void:
	var c := Vector3(5.62, 1.12, 4.2)
	var bas := Basis(Vector3(0, 0, 1), -PI / 2.0)      # the lathe's up runs out from the bottom to the rim, +x, into the wall
	turned(zinc_m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.33, 0.02), Vector2(0.38, 0.2), Vector2(0.4, 0.3), Vector2(0.415, 0.315),
		Vector2(0.4, 0.32), Vector2(0.385, 0.3), Vector2(0.365, 0.2), Vector2(0.315, 0.03), Vector2(0.0, 0.028)]), c, 36, bas)
	for k in [0.08, 0.16]:
		turned(zinc_m, PackedVector2Array([Vector2(0.335 + k * 0.25, 0.0), Vector2(0.345 + k * 0.25, 0.008), Vector2(0.335 + k * 0.25, 0.016)]), c + Vector3(k, 0, 0), 36, bas)
	for s in [-1.0, 1.0]:
		ring(zinc_m, c + Vector3(0.22, s * 0.38, 0.0), 0.05, 0.007, Basis(Vector3(1, 0, 0), PI / 2.0), 14)
	rod(iron, Vector3(L, c.y + 0.44, c.z), Vector3(c.x + 0.22, c.y + 0.44, c.z), 0.01, 6)      # the hook
	rod(iron, Vector3(c.x + 0.22, c.y + 0.44, c.z), Vector3(c.x + 0.22, c.y + 0.4, c.z), 0.01, 6)
