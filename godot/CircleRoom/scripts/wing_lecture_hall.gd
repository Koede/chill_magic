extends "res://scripts/hall_dress.gd"
## The Lecture Hall, built properly (12 Dec 2026). The generated hall was a painted box: a flat floor, three slabs for
## "tiered benches", a slab lectern, a green rectangle for a blackboard, windows that were glowing cards, and lamps of too
## little light for a hall 12 by 9 m and 4.4 m high, which came out nearly black. "Tiered benches rise round a worn lectern
## under a high window; chalk dust hangs in the light, and every bench has a name scratched into it."
##   walls      dark oak panelling to 2.2 m (raised panels below, linenfold above, a moulded cap) round the whole hall, limewash
##              plaster over it; seven tall windows (north, west, east, south), each a real opening through the wall with a splayed
##              stone reveal, mullion, transom, hood mould and oak casements with leaded bars, the room's own sky set back in it
##   floor      flagstones of uneven length, a wool rug under the lectern
##   tiers      three oak decks rising 20 cm each away from the lectern, each with a riser, a writing desk on carved end boards, and a
##              seat bench behind it; inkwells, a book or two, and names scratched into the desks (written, not painted on)
##   board      the blackboard on the north wall in an oak frame with a chalk tray, chalk in it, a duster, a chalked diagram of
##              the Rule of Three and a few lines of a lesson, a pointer leaning on the frame
##   lectern    an oak reading stand on a turned post with a sloped top and an open book, a water jug, a bell
##   roof       oak tie beams across the hall on wall posts with curved braces, king posts and struts, wall plates, and a boarded ceiling
##   lamps      three iron lanterns on chains (hall_dress.gd lantern); the room's own three lamps move into them with more light,
##              and daylight comes through the windows as spotlights that follow the castle's clock
## `--nolecturedress` shows the old hall. The floor under the tiers is blocked; the side aisles are free.

const WALL_TOP := 2.2
const DOOR_HALF := 0.96
const WIN_HALF := 0.75
const SILL := 1.5
const HEAD := 3.7
## [wall, along the wall in room coordinates]
const WINDOWS := [["n", 2.2], ["n", 9.8], ["w", 2.6], ["w", 6.4], ["e", 6.4], ["s", 2.2], ["s", 9.8]]
const DOORS := [["s", 6.0], ["e", 3.0]]
const TIERS := [[3.0, 0.2], [4.4, 0.4], [5.8, 0.6]]      # [z where the deck starts, its height]
const BANK_X0 := 1.8
const BANK_X1 := 10.2
const LANTERNS := [[3.2, 3.0], [8.8, 3.0], [6.0, 6.6]]

var chalk_mat: StandardMaterial3D
var board_mat: StandardMaterial3D
var panes: Array = []
var suns: Array = []
var flames: Array = []

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--nolecturedress"):
		return
	L = 12.0
	W = 9.0
	H = 4.4
	rng.seed = 4409
	root = Node3D.new()
	root.name = "LectureDress"
	room.add_child(root)
	hide_old(["skirt_", "cornice_", "prop_", "lampchain", "lampcup", "lampfoot", "glow_p", "n_floor", "n_ceiling", "n_wall_", "win", "winfr", "winsl"], [])
	hide_polish()
	base_materials()
	# a lecture hall is oak that has been waxed for two hundred years, not black: lift the shared dark oak
	for m in [oak_dark, upright[oak_dark]]:
		m.albedo_color = Color("7a6858")
	chalk_mat = Kit.flat(Color("e8e4dc"), 0.95)
	board_mat = Kit.pbr("slate_floor", Color("3a4a42"), 0.5, 0.6, 0.0, 0.85)
	_floor()
	_walls()
	_roof()
	_tiers()
	_board()
	_lectern()
	_chart()
	_lanterns()
	flush()
	_lights()
	print("lecture hall: dressed, %d cells blocked, %d windows, %d flames" % [blocked, panes.size(), flames.size()])

# ---------------------------------------------------------------- floor

func _floor() -> void:
	flag_floor(0.0, 0.0, L, W, [0.62, 0.66, 0.6, 0.7, 0.64, 0.62, 0.68, 0.6, 0.66, 0.64, 0.7, 0.6, 0.66, 0.62], 0.5, 1.0)
	# the rug under the lectern: wool, with a woven border
	var rug := Kit.pbr("wool_rug", Color("a89888"), 0.9, 0.8, 0.0, 1.0)
	span(rug, Vector3(4.3, 0.0, 0.5), Vector3(7.7, 0.014, 2.7), 0.004)
	span(Kit.flat(Color("5a1f28"), 0.9), Vector3(4.3, 0.001, 0.5), Vector3(7.7, 0.016, 0.56), 0.0)
	span(Kit.flat(Color("5a1f28"), 0.9), Vector3(4.3, 0.001, 2.64), Vector3(7.7, 0.016, 2.7), 0.0)

# ---------------------------------------------------------------- walls and windows

## the openings of a wall as [u0, u1, sill, head, window?], sorted along it
func _holes(wall: String) -> Array:
	var out := []
	for d in DOORS:
		if d[0] == wall:
			var u := u_of(wall, d[1])
			out.append([u - DOOR_HALF, u + DOOR_HALF, 0.0, 2.7, false])
	for w in WINDOWS:
		if w[0] == wall:
			var u := u_of(wall, w[1])
			out.append([u - WIN_HALF, u + WIN_HALF, SILL, HEAD, true])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out

func _walls() -> void:
	for wall in ["n", "s", "w", "e"]:
		var f := frame(wall)
		var holes := _holes(wall)
		var length := wall_len(wall)
		var from := 0.0
		var rects := []      # [u0, u1, v0, v1] of plaster
		for h in holes:
			if h[0] - from > 0.02:
				rects.append([from, h[0], 0.0, H])
				panelled(wall, from + 0.01, h[0] - 0.01, WALL_TOP)
			if h[2] > 0.0:
				rects.append([h[0], h[1], 0.0, h[2]])
				panelled(wall, h[0] + 0.01, h[1] - 0.01, h[2] - 0.12)
			rects.append([h[0], h[1], h[3], H])
			from = h[1]
		if length - from > 0.02:
			rects.append([from, length, 0.0, H])
			panelled(wall, from + 0.01, length - 0.01, WALL_TOP)
		for q in rects:
			wspan(plaster, f, Vector3(q[0], q[2], -0.3), Vector3(q[1], q[3], 0.04), 0.0)
		for h in holes:
			if h[4]:
				_window(wall, (h[0] + h[1]) / 2.0)
			else:
				# the door's lintel: an oak header above the opening, as the Undercroft's
				wspan(oak_dark, f, Vector3(h[0] - 0.02, 2.72, 0.0), Vector3(h[1] + 0.02, 2.9, 0.1), 0.01)
	# the corner posts
	for cx in [0.0, L - 0.1]:
		for cz in [0.0, W - 0.1]:
			span(oak_dark, Vector3(cx, 0.0, cz), Vector3(cx + 0.1, WALL_TOP, cz + 0.1), 0.01)

## a window through the wall's 0.3 m, as hall_dress south_window but on any wall: stone reveal splayed in, mullion, transom, hood mould,
## oak casements with leaded bars and the room's own sky set back in the wall
func _window(wall: String, uc: float) -> void:
	var f := frame(wall)
	var half := WIN_HALF
	var sill := SILL
	var head := HEAD
	var gw := -0.2
	var S := func(mat: Material, a: Vector3, b: Vector3, bevel: float) -> void:
		span(mat, f * a, f * b, bevel)
	for s in [-1.0, 1.0]:
		var us: float = uc + s * half
		for k in 4:
			var y0: float = sill + k * (head - sill) / 4.0
			var y1: float = sill + (k + 1) * (head - sill) / 4.0
			S.call(stone, Vector3(minf(us, us - s * 0.07), y0 + 0.002, 0.0), Vector3(maxf(us, us - s * 0.07), y1 - 0.002, gw + 0.02), 0.006)
		S.call(stone, Vector3(us - 0.09 if s < 0 else us, sill - 0.02, 0.03), Vector3(us if s < 0 else us + 0.09, head + 0.02, -0.02), 0.01)
	S.call(stone, Vector3(uc - half - 0.12, sill - 0.08, 0.06), Vector3(uc + half + 0.12, sill - 0.02, gw), 0.01)
	S.call(stone, Vector3(uc - half, sill - 0.02, 0.0), Vector3(uc + half, sill + 0.02, gw), 0.006)
	S.call(stone, Vector3(uc - half, head - 0.06, 0.0), Vector3(uc + half, head, gw + 0.02), 0.006)
	S.call(stone, Vector3(uc - half - 0.16, head, 0.05), Vector3(uc + half + 0.16, head + 0.08, -0.04), 0.014)
	S.call(stone, Vector3(uc - 0.045, sill, gw + 0.06), Vector3(uc + 0.045, head - 0.06, gw - 0.04), 0.012)
	var ty: float = sill + (head - sill) * 0.68
	S.call(stone, Vector3(uc - half, ty - 0.04, gw + 0.06), Vector3(uc + half, ty + 0.04, gw - 0.04), 0.012)
	for lx in [[uc - half + 0.005, uc - 0.045], [uc + 0.045, uc + half - 0.005]]:
		for ly in [[sill + 0.02, ty - 0.04], [ty + 0.04, head - 0.06]]:
			var a: float = lx[0]
			var b: float = lx[1]
			var c: float = ly[0]
			var e: float = ly[1]
			S.call(oak_dark, Vector3(a, c, gw + 0.015), Vector3(a + 0.04, e, gw - 0.015), 0.004)
			S.call(oak_dark, Vector3(b - 0.04, c, gw + 0.015), Vector3(b, e, gw - 0.015), 0.004)
			S.call(oak_dark, Vector3(a, c, gw + 0.015), Vector3(b, c + 0.04, gw - 0.015), 0.004)
			S.call(oak_dark, Vector3(a, e - 0.04, gw + 0.015), Vector3(b, e, gw - 0.015), 0.004)
			var rows := maxi(1, int((e - c) / 0.2))
			for i in range(1, rows):
				var y: float = c + i * (e - c) / rows
				S.call(iron, Vector3(a + 0.04, y - 0.004, gw + 0.006), Vector3(b - 0.04, y + 0.004, gw - 0.002), 0.001)
			S.call(iron, Vector3((a + b) / 2.0 - 0.004, c + 0.04, gw + 0.006), Vector3((a + b) / 2.0 + 0.004, e - 0.04, gw - 0.002), 0.001)
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(half * 2.0, head - sill)
	pane.mesh = q
	pane.name = "win_hall_%s" % wall
	root.add_child(pane)
	pane.transform = Transform3D(f.basis, f * Vector3(uc, (sill + head) / 2.0, gw - 0.01))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = room._window(pane)
	m.set_shader_parameter("uMirror", 1.0)
	m.set_shader_parameter("uSide", 0.0)
	m.set_shader_parameter("uSea", 0.0)
	m.set_shader_parameter("uForest", 1.0)
	m.set_shader_parameter("uRain", 0.35 if RainyDay.raining() else 0.12)
	m.set_shader_parameter("uT", Vector3(0.45, 0.0, 0.0))
	pane.material_override = m
	WindowSky.apply(m, hour(), RainyDay.raining())
	panes.append(m)

# ---------------------------------------------------------------- roof

func _roof() -> void:
	# a boarded ceiling, planks run along the hall
	var z := 0.0
	while z < W - 0.01:
		var w := minf(0.2, W - z)
		span(oak_beam, Vector3(0.0, H - 0.04, z + 0.003), Vector3(L, H, z + w - 0.003), 0.003)
		z += w
	for pz in [0.0, W - 0.22]:      # wall plates along both long walls
		span(oak_dark, Vector3(0.0, 3.82, pz), Vector3(L, 4.08, pz + 0.22), 0.01)
	for tx in [1.5, 4.5, 7.5, 10.5]:
		# the tie beam across the hall, on two wall posts with curved braces up to it
		span(oak_beam, Vector3(tx - 0.11, 3.84, 0.0), Vector3(tx + 0.11, 4.14, W), 0.012)
		for s in [0.0, 1.0]:
			var pz: float = 0.0 if s == 0.0 else W - 0.22
			span(oak_dark, Vector3(tx - 0.1, 2.3, pz), Vector3(tx + 0.1, 3.84, pz + 0.22), 0.01)
			span(oak_dark, Vector3(tx - 0.13, 2.2, pz - (0.0 if s == 0.0 else 0.04)), Vector3(tx + 0.13, 2.4, pz + 0.26), 0.01)
			var sg: float = 1.0 if s == 0.0 else -1.0
			var pts := []
			for k in 9:
				var a := float(k) / 8.0
				pts.append(Vector3(tx, 2.55 + 1.3 * pow(a, 1.6), (0.22 if s == 0.0 else W - 0.22) + sg * 1.9 * sin(a * PI / 2.0) * a))
			rib(oak_dark, pts, 0.14, 0.2, 0.01)
		# a king post up to the ceiling and two struts, with a turned drop under the beam
		span(oak_dark, Vector3(tx - 0.09, 4.14, W / 2.0 - 0.09), Vector3(tx + 0.09, H - 0.04, W / 2.0 + 0.09), 0.01)
		for sg in [-1.0, 1.0]:
			beam(oak_dark, Vector3(tx, 4.14, W / 2.0 + sg * 0.08), Vector3(tx, 4.34, W / 2.0 + sg * 1.5), 0.1, 0.008, 0.14)
	# the purlin along the middle of the hall under the ceiling
	span(oak_dark, Vector3(0.0, 4.14, W / 2.0 - 0.1), Vector3(L, 4.3, W / 2.0 + 0.1), 0.008)

# ---------------------------------------------------------------- the tiers

func _tiers() -> void:
	var names := ["J. WREN", "ANSEL", "M. WEBB", "ELLIS+PIP", "ROWAN", "TOBY WAS HERE", "I. CORIN", "H. MARSH", "BRAM", "N.P.", "LINNET", "A. ROOKE", "K. VANCE", "WILLOW", "2nd year", "DON'T"]
	var name_i := 0
	var ink := Kit.flat(Color("14121a"), 0.25)
	var paper_m := Kit.pbr("paper002", Color("e0d4b8"), 0.3, 0.4, 0.0, 0.9)
	var book_mats := [Kit.pbr("book_leather", Color("6a3a2a"), 0.3, 0.6, 0.0, 0.9), Kit.pbr("book_cloth", Color("3a4a6a"), 0.3, 0.6, 0.0, 0.9), Kit.pbr("book_cloth", Color("5a6a3a"), 0.3, 0.6, 0.0, 0.9)]
	# desk tops are worn matt, not varnished: a smooth top turned each lantern into a white blob
	var worn := oak.duplicate() as StandardMaterial3D
	worn.roughness = 0.92
	worn.metallic_specular = 0.2
	for ti in TIERS.size():
		var z0: float = TIERS[ti][0]
		var top: float = TIERS[ti][1]
		var depth := 1.4
		# the deck: boards laid along the tier, its riser facing the lectern, a nosing
		span(oak_dark, Vector3(BANK_X0, 0.0, z0), Vector3(BANK_X1, top - 0.04, z0 + depth), 0.0)
		var x := BANK_X0
		while x < BANK_X1 - 0.01:
			var w := minf(rng.randf_range(0.7, 1.5), BANK_X1 - x)
			span(oak, Vector3(x + 0.004, top - 0.04, z0 + 0.04), Vector3(x + w - 0.004, top, z0 + depth), 0.004)
			x += w
		span(oak, Vector3(BANK_X0, top - 0.04, z0), Vector3(BANK_X1, top, z0 + 0.05), 0.012)      # the nosing
		span(oak_dark, Vector3(BANK_X0 - 0.03, 0.0, z0 - 0.01), Vector3(BANK_X0, top, z0 + depth), 0.006)      # the end boards of the deck
		span(oak_dark, Vector3(BANK_X1, 0.0, z0 - 0.01), Vector3(BANK_X1 + 0.03, top, z0 + depth), 0.006)
		# the writing desk: a sloped-feeling top (a flat board, thick, with a pen groove), a kick board, carved end boards
		var dy := top + 0.74
		var dz0 := z0      # the desk sits in front of the seat; the seat lands under the room's sit points (z0 + 0.75)
		span(worn, Vector3(BANK_X0, dy - 0.04, dz0), Vector3(BANK_X1, dy, dz0 + 0.5), 0.008)
		span(oak_dark, Vector3(BANK_X0, dy - 0.06, dz0 + 0.5), Vector3(BANK_X1, dy, dz0 + 0.53), 0.004)      # the lip at the back of the desk
		span(oak_dark, Vector3(BANK_X0, top + 0.3, dz0 + 0.005), Vector3(BANK_X1, dy - 0.04, dz0 + 0.02), 0.004)      # the front panel
		span(Kit.flat(Color("14100e"), 0.9), Vector3(BANK_X0, dy + 0.0005, dz0 + 0.12), Vector3(BANK_X1, dy + 0.0009, dz0 + 0.135), 0.0)      # a groove for pens
		var ex := BANK_X0
		while ex <= BANK_X1 + 0.01:
			span(oak_dark, Vector3(ex - 0.03, top, dz0 - 0.02), Vector3(ex + 0.03, dy, dz0 + 0.98), 0.006)
			span(oak, Vector3(ex - 0.04, dy - 0.02, dz0 - 0.03), Vector3(ex + 0.04, dy + 0.02, dz0 + 0.55), 0.008)      # the cap
			# a scroll on the end board's top: a turned knob and a roll
			turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.02), Vector2(0.02, 0.05), Vector2(0.0, 0.055)]), Vector3(ex, dy + 0.02, dz0 + 0.45), 10)
			ex += 2.1
		# the seat bench behind it
		var sy := top + 0.45
		span(oak, Vector3(BANK_X0, sy - 0.04, dz0 + 0.55), Vector3(BANK_X1, sy, dz0 + 0.95), 0.008)
		span(oak_dark, Vector3(BANK_X0, top, dz0 + 0.93), Vector3(BANK_X1, sy - 0.04, dz0 + 0.96), 0.004)
		# inkwells in the desk, a book or two, scratched names
		var ix := BANK_X0 + 0.45
		while ix < BANK_X1 - 0.3:
			turned(Kit.flat(Color("c8c4b4"), 0.3), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.012), Vector2(0.02, 0.026), Vector2(0.0, 0.026)]), Vector3(ix, dy, dz0 + 0.18), 10)
			turned(ink, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0145, 0.0), Vector2(0.0145, 0.001)]), Vector3(ix, dy + 0.0255, dz0 + 0.18), 10)
			if rng.randf() < 0.45:
				var bm: StandardMaterial3D = book_mats[rng.randi() % book_mats.size()]
				for k in rng.randi_range(1, 2):
					add(bm, block_mesh(Vector3(0.2, 0.03, 0.15), 0.004), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(ix + 0.3, dy + 0.015 + (k - 1) * 0.03, dz0 + 0.3)))
				add(paper_m, block_mesh(Vector3(0.18, 0.004, 0.13), 0.0), Transform3D(Basis(Vector3.UP, 0.2), Vector3(ix + 0.3, dy + 0.034, dz0 + 0.3)))
			if rng.randf() < 0.5 and name_i < names.size():
				var lab := Label3D.new()
				lab.text = names[name_i]
				name_i += 1
				lab.font_size = 28
				lab.pixel_size = 0.0007
				lab.modulate = Color(0.12, 0.08, 0.05, 0.85)
				lab.outline_size = 0
				lab.shaded = true
				lab.double_sided = false
				lab.rotation = Vector3(-PI / 2.0, 0.0, rng.randf_range(-0.2, 0.2))
				lab.position = Vector3(ix + 0.5, dy + 0.002, dz0 + 0.36)
				lab.name = "scratch_%d" % name_i
				root.add_child(lab)
			ix += rng.randf_range(0.9, 1.7)
		# the lecturer's candle at the end of each desk: a stub in a brass dish, lit
		var cx := BANK_X1 - 0.5
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.046, 0.008), Vector2(0.0, 0.012)]), Vector3(cx, dy, dz0 + 0.25), 14)
		var fl := candle(Vector3(cx, dy + 0.011, dz0 + 0.25), rng.randf_range(0.05, 0.12), 0.0175)
		if fl != null:
			flames.append([fl, rng.randf()])
	block_rect((BANK_X0 + BANK_X1) / 2.0, 5.1, BANK_X1 - BANK_X0 + 0.2, 4.4)

# ---------------------------------------------------------------- blackboard

func _board() -> void:
	var cx := 6.0
	var bz := 0.05
	block_rect(cx, 0.25, 3.8, 0.5)      # the tray and the frame stand out from the wall
	# the frame: oak, with a chalk tray along the foot and a moulded top rail
	span(board_mat, Vector3(cx - 1.65, 1.0, bz - 0.01), Vector3(cx + 1.65, 2.5, bz + 0.012), 0.003)
	for s in [-1.0, 1.0]:
		span(oak_dark, Vector3(cx + s * 1.71 - 0.06, 0.95, 0.0), Vector3(cx + s * 1.71 + 0.06, 2.6, bz + 0.05), 0.01)
	span(oak_dark, Vector3(cx - 1.77, 2.5, 0.0), Vector3(cx + 1.77, 2.62, bz + 0.05), 0.01)
	span(oak_dark, Vector3(cx - 1.77, 0.95, 0.0), Vector3(cx + 1.77, 1.02, bz + 0.05), 0.01)
	span(oak, Vector3(cx - 1.8, 0.88, 0.0), Vector3(cx + 1.8, 0.93, bz + 0.15), 0.008)      # the tray
	span(oak_dark, Vector3(cx - 1.8, 0.93, bz + 0.13), Vector3(cx + 1.8, 0.97, bz + 0.15), 0.004)
	for k in 5:      # chalks in the tray, one broken, and a felt duster
		var cxx: float = cx - 1.1 + k * 0.17 + rng.randf_range(-0.03, 0.03)
		add(chalk_mat, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.008, 0.07 if k != 2 else 0.03), Vector2(0.0, 0.07 if k != 2 else 0.03)]), 8), Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0) * Basis(Vector3.UP, 0.0), Vector3(cxx, 0.945, bz + 0.07)))
	add(Kit.flat(Color("2a2420"), 0.95), block_mesh(Vector3(0.16, 0.05, 0.06), 0.012), Transform3D(Basis(Vector3.UP, 0.1), Vector3(cx + 1.3, 0.96, bz + 0.08)))
	add(Kit.flat(Color("e8e0d0"), 0.95), block_mesh(Vector3(0.16, 0.01, 0.06), 0.003), Transform3D(Basis(Vector3.UP, 0.1), Vector3(cx + 1.3, 0.99, bz + 0.08)))
	# the pointer, a long rod leaning on the frame at its right
	rod(oak, Vector3(cx + 1.88, 0.0, 0.3), Vector3(cx + 1.8, 2.3, 0.08), 0.009, 8)
	# chalk: the Rule of Three drawn as three rings meeting, and a lesson in the corner, smudged
	var rb := Basis(Vector3(1, 0, 0), PI / 2.0)
	for k in 3:
		var a := TAU * k / 3.0 + PI / 2.0
		ring(chalk_mat, Vector3(cx - 0.9 + cos(a) * 0.28, 1.75 + sin(a) * 0.28, bz + 0.016), 0.42, 0.0035, rb, 36)
	box(chalk_mat, Vector3(0.9, 0.006, 0.002), Vector3(cx - 0.9, 1.32, bz + 0.015), 0.0)
	for k in 5:
		box(chalk_mat, Vector3(rng.randf_range(0.5, 1.1), 0.005, 0.002), Vector3(cx + 0.75, 2.25 - k * 0.14, bz + 0.015), 0.0, 0.0)
	var t1 := Label3D.new()
	t1.text = "THE RULE OF THREE"
	t1.font_size = 64
	t1.pixel_size = 0.0016
	t1.modulate = Color(0.94, 0.92, 0.88, 0.92)
	t1.outline_size = 0
	t1.shaded = false
	t1.position = Vector3(cx - 0.9, 2.3, bz + 0.016)
	t1.name = "chalk_title"
	root.add_child(t1)
	var t2 := Label3D.new()
	t2.text = "what is asked, what is given,\nand what is owed.\nNo working without all three.\n\nFor Monday: the Hollow Bell."
	t2.font_size = 36
	t2.pixel_size = 0.0014
	t2.modulate = Color(0.92, 0.9, 0.86, 0.85)
	t2.outline_size = 0
	t2.shaded = false
	t2.position = Vector3(cx + 0.8, 1.7, bz + 0.016)
	t2.name = "chalk_lesson"
	root.add_child(t2)

# ---------------------------------------------------------------- lectern

func _lectern() -> void:
	var x := 6.0
	var z := 1.6
	# a turned post on a cross foot, a sloped reading top with a ledge, an open book, a candle, a jug and a bell
	box(oak_dark, Vector3(0.5, 0.06, 0.16), Vector3(x, 0.03, z), 0.008)
	box(oak_dark, Vector3(0.16, 0.06, 0.5), Vector3(x, 0.03, z), 0.008)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.06), Vector2(0.07, 0.06), Vector2(0.06, 0.14), Vector2(0.04, 0.2), Vector2(0.055, 0.3), Vector2(0.035, 0.45), Vector2(0.04, 0.9), Vector2(0.075, 0.97), Vector2(0.05, 1.04), Vector2(0.0, 1.05)]), Vector3(x, 0.0, z), 14)
	var slope := Basis(Vector3(1, 0, 0), -0.38)
	add(oak, block_mesh(Vector3(0.66, 0.045, 0.46), 0.008), Transform3D(slope, Vector3(x, 1.14, z)))
	add(oak_dark, block_mesh(Vector3(0.66, 0.05, 0.05), 0.008), Transform3D(Basis.IDENTITY, Vector3(x, 1.065, z + 0.21)))      # the ledge
	# the open book on it: two leaves of pages, a spine, a ribbon
	var pages := Kit.pbr("paper002", Color("e8dcc0"), 0.3, 0.4, 0.0, 0.9)
	var cover := Kit.pbr("book_leather", Color("5a2c20"), 0.3, 0.6, 0.0, 0.9)
	var bk := Transform3D(slope, Vector3(x, 1.166, z - 0.01))
	add(cover, block_mesh(Vector3(0.5, 0.012, 0.34), 0.004), bk)
	for s in [-1.0, 1.0]:
		add(pages, block_mesh(Vector3(0.22, 0.022, 0.31), 0.004), bk * Transform3D(Basis(Vector3(0, 0, 1), s * 0.05), Vector3(s * 0.12, 0.016, 0.0)))
	add(Kit.flat(Color("7a1a2a"), 0.7), block_mesh(Vector3(0.006, 0.003, 0.22), 0.0), bk * Transform3D(Basis.IDENTITY, Vector3(0.03, 0.03, 0.2)))
	# a candle and a jug on the little table beside it, a brass bell
	var tz := z + 0.8
	span(oak, Vector3(x + 0.5, 0.72, tz - 0.25), Vector3(x + 1.1, 0.76, tz + 0.25), 0.008)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.028, 0.3), Vector2(0.034, 0.72), Vector2(0.0, 0.72)]), Vector3(x + 0.8 + sx * 0.27, 0.0, tz + sz * 0.2), 10)
	var jug := Kit.flat(Color("b8c0c0"), 0.2, 0.0)
	turned(jug, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.065, 0.06), Vector2(0.06, 0.14), Vector2(0.04, 0.2), Vector2(0.046, 0.22), Vector2(0.0, 0.22)]), Vector3(x + 0.65, 0.76, tz), 16)
	turned(Kit.flat(Color("a8b8c0"), 0.08), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.09), Vector2(0.0, 0.09)]), Vector3(x + 0.85, 0.76, tz - 0.1), 12)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.01, 0.0), Vector2(0.012, 0.05), Vector2(0.03, 0.06), Vector2(0.05, 0.0), Vector2(0.0, 0.0)]), Vector3(x + 1.0, 0.76, tz + 0.08), 16)
	var fl := candle(Vector3(x + 0.95, 0.76, tz - 0.15), 0.1, 0.018)
	if fl != null:
		flames.append([fl, 0.3])
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.046, 0.008), Vector2(0.0, 0.012)]), Vector3(x + 0.95, 0.76, tz - 0.15), 14)
	block_rect(x, z, 0.8, 0.8)
	block_rect(x + 0.8, tz, 0.7, 0.6)

# ---------------------------------------------------------------- a star chart on the west wall

func _chart() -> void:
	var f := frame("w")
	var u := u_of("w", 4.5)
	var paper_m := Kit.pbr("paper002", Color("e0d2b0"), 0.4, 0.5, 0.0, 0.9)
	var parchment := paper_m.duplicate()
	parchment.cull_mode = BaseMaterial3D.CULL_DISABLED
	wspan(oak_dark, f, Vector3(u - 0.7, 2.18, 0.045), Vector3(u + 0.7, 2.23, 0.075), 0.006)      # the top rod
	wspan(oak_dark, f, Vector3(u - 0.7, 0.72, 0.045), Vector3(u + 0.7, 0.77, 0.075), 0.006)      # the weight rod
	wspan(parchment, f, Vector3(u - 0.66, 0.77, 0.05), Vector3(u + 0.66, 2.18, 0.056), 0.0)
	for k in 14:      # stars
		var su := u + rng.randf_range(-0.55, 0.55)
		var sv := rng.randf_range(0.95, 2.0)
		wspan(Kit.flat(Color("2a2030"), 0.9), f, Vector3(su - 0.006, sv - 0.006, 0.056), Vector3(su + 0.006, sv + 0.006, 0.058), 0.0)
	var lab := Label3D.new()
	lab.text = "THE FIXED STARS\nand their wardens"
	lab.font_size = 40
	lab.pixel_size = 0.0014
	lab.modulate = Color(0.2, 0.12, 0.08, 0.9)
	lab.outline_size = 0
	lab.shaded = true
	lab.position = f * Vector3(u, 2.0, 0.06)
	lab.rotation = Vector3(0.0, PI / 2.0, 0.0)
	lab.name = "chart_title"
	root.add_child(lab)

# ---------------------------------------------------------------- lanterns and lights

func _lanterns() -> void:
	for p in LANTERNS:
		var fl := lantern(p[0], p[1], 3.3, H - 0.02)
		if fl != null:
			flames.append([fl, rng.randf()])

func _lights() -> void:
	var names := ["n_lamp0", "n_lamp1", "n_lamp2"]
	for i in 3:
		if room.lights.has(names[i]):
			var l: Light3D = room.lights[names[i]]
			l.global_position = room.to_global(Vector3(LANTERNS[i][0], 3.05, LANTERNS[i][1]))
			l.omni_range = 11.0
			l.omni_attenuation = 1.0
			l.shadow_enabled = true
			l.shadow_blur = 1.5
			var e: float = float(l.get_meta("energy", l.light_energy)) * 4.6      # a hall 12 m long and 4.4 high: the generated three lamps lit a cupboard
			l.set_meta("energy", e)
			l.light_energy = e
	# daylight through the windows: a spotlight outside each of three, from the sky's side, throwing the mullions on the floor
	for w in [["n", 2.2], ["n", 9.8], ["w", 6.4]]:
		var f := frame(w[0])
		var u := u_of(w[0], w[1])
		var s := SpotLight3D.new()
		s.name = "window_day"
		root.add_child(s)
		s.position = f * Vector3(u, 3.9, -1.5)
		s.look_at(room.to_global(f * Vector3(u, 0.0, 4.5)), Vector3.UP)
		s.spot_range = 12.0
		s.spot_angle = 38.0
		s.spot_attenuation = 0.6
		s.shadow_enabled = true
		s.shadow_blur = 1.4
		s.light_energy = 0.0
		suns.append(s)

func _day(h: float) -> float:
	if h < 6.0 or h > 19.0:
		return 0.0
	return clampf(sin((h - 6.0) / 13.0 * PI) * 1.25, 0.0, 1.0)

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	var h := hour()
	for s in suns:
		s.light_energy = 5.0 * _day(h) * (0.45 if RainyDay.raining() else 1.0)
		s.light_color = Color(1.0, 0.86, 0.68).lerp(Color(0.92, 0.95, 1.0), clampf(_day(h) * 1.4 - 0.2, 0.0, 1.0))
		s.visible = s.light_energy > 0.01
	for m in panes:
		WindowSky.apply(m, h, RainyDay.raining())
	for f in flames:
		var m: MeshInstance3D = f[0]
		if m.visible:
			flicker(m, f[1])
