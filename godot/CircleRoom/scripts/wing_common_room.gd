extends "res://scripts/shell_props.gd"
## The Rainy Common Room, made as it is made (12 Dec 2026). Its eaves, cushions and light are the cloud-soft style's
## (style_kit.gd), and its armchairs, mirror, basket and pillows are real models already. What was boxes: the sofa (a box of
## linen with box arms), the hearth (a block of stone with a black card for its fire and three sticks for logs), the tea
## table, the chess table and its two chairs, the window seat, the noticeboard (a pale card). Now:
##   hearth    a chimney breast of dressed stone with a moulded surround, a keystone and an oak mantel; a real firebox
##             let into it (splayed brick cheeks, a herringbone back, an iron fireback), an iron fire basket of logs that
##             burns (the castle's flame shader, a light that breathes), a brass fender, the fire irons on their stand
##   and       a deep three-seat sofa, a low tea table with a shelf, a chess table on turned legs with two chairs to it
##             (the unfinished game where it was), a panelled window seat with its cushion, a cork noticeboard of notes
## `--nocommondress` shows the old room.

const FIRE := Vector3(5.0, 0.0, 7.58)      # the middle of the fire's bed, on the hearth
const FACE := 7.35                         # the chimney breast's face
const OPEN := 0.6                          # half the firebox opening's width
const OPEN_H := 0.95

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nocommondress"):
		return
	cfg = {"L": 10.0, "W": 8.0, "H": 3.6, "seed": 83,
		"kill": [[3.7, 0.0, 3.05, 6.3, 0.95, 4.1],      # the sofa, its bolster and its throw
			[4.25, -0.01, 4.75, 5.75, 0.455, 5.65],      # the tea table (not the tea set on it)
			[3.35, -0.01, 6.75, 6.65, 1.3, 7.5], [3.35, -0.01, 7.3, 6.65, 3.65, 7.9],      # the hearth: its block, card, logs, slab and shelf
			[0.15, 0.85, 2.4, 0.3, 2.15, 4.6],      # the noticeboard
			[1.05, -0.01, 1.05, 2.55, 0.735, 2.55],      # the chess table (not the game on it)
			[0.6, -0.01, 1.55, 1.1, 0.98, 2.05], [2.5, -0.01, 1.55, 2.99, 0.98, 2.05],      # its chairs
			[0.05, -0.01, 5.15, 0.65, 0.56, 6.85]]}      # the window seat and its cushion
	build_props_only(r)
	prop_materials()
	keep_polish(["ornate_mirror", "pillow"])      # the mirror over the mantel and the sofa's pillows stay (the kill boxes took them)
	move_prop(Vector3(5.0, 1.75, 7.38), Vector3(5.0, 1.75, 7.33))      # the mirror: on the chimney breast's face, not in it
	var cat := move_prop(Vector3(5.6, 0.0, 6.8), Vector3(5.05, 0.0, 6.55), 90)      # the cat: on the rug before the fender
	if cat != null:
		show_again(cat)
	_hearth()
	sofa(spot(5.0, 3.13), 2.44, 0.94, 0.52, Color("b89c78"), 3, 0.98, "linen")
	_tea_table(spot(5.0, 4.8))
	table(spot(1.8, 1.1), 1.4, 1.4, 0.75, oak)
	chair(spot(0.64, 1.8, PI / 2.0), oak, Color("8a3a3a"))
	chair(spot(2.96, 1.8, -PI / 2.0), oak, Color("8a3a3a"))
	_window_seat()
	noticeboard("w", u_of("w", 4.5), u_of("w", 2.5), 1.12, 2.15, 5)      # above the dado rail
	finish_props()

# ------------------------------------------------------------------ the hearth

func _hearth() -> void:
	var ash := world(Kit.pbr("dressed_stone", Color("b4aa98"), 1.2, 1.0, 0.0, 0.85))
	var x0 := 3.4
	var x1 := 6.6
	var top := H
	# the breast round the opening, from the face back to the wall
	span(ash, Vector3(x0, 0.0, FACE), Vector3(FIRE.x - OPEN, top, W), 0.01)
	span(ash, Vector3(FIRE.x + OPEN, 0.0, FACE), Vector3(x1, top, W), 0.01)
	# over the opening: the lintel's wall, then the smoke shelf and the breast above the throat
	span(ash, Vector3(FIRE.x - OPEN, OPEN_H, FACE), Vector3(FIRE.x + OPEN, top, FACE + 0.12), 0.0)
	span(ash, Vector3(FIRE.x - OPEN, OPEN_H + 0.3, FACE + 0.12), Vector3(FIRE.x + OPEN, top, W), 0.0)
	# the surround: moulded jambs standing proud, a lintel of three stones with a keystone, plinth blocks
	var sur := stone
	for sx in [-1.0, 1.0]:
		var xi: float = FIRE.x + sx * OPEN
		var xo: float = xi + sx * 0.2
		span(sur, Vector3(minf(xi, xo), 0.0, FACE - 0.07), Vector3(maxf(xi, xo), 0.22, FACE), 0.01)      # the plinth block
		span(sur, Vector3(minf(xi, xo) + 0.015, 0.22, FACE - 0.055), Vector3(maxf(xi, xo) - 0.015, OPEN_H, FACE), 0.012)
		span(sur, Vector3(minf(xi, xo) + (0.03 if sx < 0 else 0.15), 0.24, FACE - 0.065), Vector3(maxf(xi, xo) - (0.15 if sx < 0 else 0.03), OPEN_H - 0.02, FACE - 0.05), 0.006)      # a bead on its arris
	for k in 3:
		var a := FIRE.x - OPEN - 0.2 + k * (2.0 * OPEN + 0.4) / 3.0
		span(sur, Vector3(a + 0.004, OPEN_H, FACE - 0.06), Vector3(a + (2.0 * OPEN + 0.4) / 3.0 - 0.004, OPEN_H + 0.24, FACE), 0.01)
	span(sur, Vector3(FIRE.x - 0.1, OPEN_H - 0.03, FACE - 0.085), Vector3(FIRE.x + 0.1, OPEN_H + 0.27, FACE - 0.04), 0.012)      # the keystone
	# the mantel: an oak shelf on two carved brackets (things stand on it, the mirror over it)
	span(oak_dark, Vector3(FIRE.x - 1.62, 1.2, FACE - 0.28), Vector3(FIRE.x + 1.62, 1.28, FACE), 0.012)
	span(oak_dark, Vector3(FIRE.x - 1.55, 1.13, FACE - 0.05), Vector3(FIRE.x + 1.55, 1.2, FACE), 0.006)
	for sx in [-1.0, 1.0]:
		var bx: float = FIRE.x + sx * 1.3
		var prof := []
		for i in 9:      # an ogee bracket: from the shelf's front edge curving back to the wall
			var t := i / 8.0
			prof.append(Vector3(bx, 1.2 - 0.3 * t, FACE - 0.24 * (1.0 - t) * (1.0 - t * 0.4) - 0.01))
		rib(oak_dark, prof, 0.07, 0.06, 0.006)
	# the hearth: a stone slab out into the room, the inner hearth into the firebox
	span(sur, Vector3(FIRE.x - 1.25, 0.0, FACE - 0.5), Vector3(FIRE.x + 1.25, 0.05, FACE), 0.01)
	span(sur, Vector3(FIRE.x - OPEN, 0.0, FACE), Vector3(FIRE.x + OPEN, 0.05, FACE + 0.48), 0.0)
	_firebox()
	_basket()
	_fender()
	_irons(Vector3(FIRE.x + 1.12, 0.05, FACE - 0.22))      # beside the fender's end
	block_rect(FIRE.x, FACE - 0.25, 2.6, 0.55)

## the firebox: brick cheeks splayed out to the opening, a herringbone brick back, a cast-iron fireback with an arched
## head, the throat dark above
func _firebox() -> void:
	var brick := world(Kit.pbr("red_brick", Color("8a5a48"), 0.9, 1.0, 0.0, 0.9))
	var back := world(Kit.pbr("herringbone_brick", Color("6a4638"), 0.9, 1.0, 0.0, 0.92))
	var bz := FACE + 0.48
	span(back, Vector3(FIRE.x - OPEN + 0.12, 0.05, bz), Vector3(FIRE.x + OPEN - 0.12, OPEN_H, bz + 0.1), 0.0)
	for sx in [-1.0, 1.0]:      # each cheek a slab turned to splay from the back's edge out to the opening's
		var a := Vector3(FIRE.x + sx * (OPEN - 0.12), 0.05, bz)
		var b := Vector3(FIRE.x + sx * OPEN, 0.05, FACE)
		var mid := (a + b) / 2.0
		var d := b - a
		var yaw := atan2(d.x, d.z)
		add(brick, block_mesh(Vector3(0.1, OPEN_H - 0.05, d.length() + 0.02), 0.0), Transform3D(Basis(Vector3.UP, yaw), mid + Vector3(sx * 0.05, (OPEN_H - 0.05) / 2.0, 0.0)))
	# the throat over the fire, soot-black: the lintel's back, the smoke shelf, the cheeks above the opening, the back wall
	var soot := Kit.flat(Color("141210"), 0.95)
	span(soot, Vector3(FIRE.x - OPEN, OPEN_H - 0.01, FACE + 0.12), Vector3(FIRE.x + OPEN, OPEN_H + 0.3, FACE + 0.125), 0.0)
	span(soot, Vector3(FIRE.x - OPEN, OPEN_H + 0.295, FACE + 0.12), Vector3(FIRE.x + OPEN, OPEN_H + 0.3, W), 0.0)
	for sx in [-1.0, 1.0]:
		span(soot, Vector3(FIRE.x + sx * OPEN - 0.005, OPEN_H - 0.01, FACE + 0.12), Vector3(FIRE.x + sx * OPEN + 0.005, OPEN_H + 0.3, W), 0.0)
	span(soot, Vector3(FIRE.x - OPEN, OPEN_H - 0.01, W - 0.01), Vector3(FIRE.x + OPEN, OPEN_H + 0.3, W), 0.0)
	# the fireback, cast with a raised border and an arched head
	var ib := iron_dark()
	var fb := Vector3(FIRE.x, 0.05, bz - 0.012)
	span(ib, fb + Vector3(-0.32, 0.0, -0.012), fb + Vector3(0.32, 0.5, 0.012), 0.004)
	oturn(ib, Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, -0.012), Vector2(0.32, -0.012), Vector2(0.32, 0.012), Vector2(0.0, 0.012)]), fb + Vector3(0.0, 0.5, 0.0), 24, Basis(Vector3(1, 0, 0), PI / 2.0))
	ring(ib, fb + Vector3(0.0, 0.5, -0.014), 0.27, 0.01, Basis(Vector3(1, 0, 0), PI / 2.0), 28)

## the fire basket: an iron grate of bars on four legs, finials at the front, logs laid in it, the embers glowing under them,
## flames rising (fire.gdshader, three tongues at angles), a warm light that breathes on the room
func _basket() -> void:
	var ib := iron_dark()
	var c := FIRE + Vector3(0.0, 0.05, 0.0)
	var hw := 0.34
	var hd := 0.15
	var gy := 0.16      # the grate's bed
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			rod(ib, c + Vector3(sx * hw, 0.0, sz * hd), c + Vector3(sx * hw, gy + (0.22 if sz < 0 else 0.1), sz * hd), 0.014, 8)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.03, 0.03), Vector2(0.02, 0.06), Vector2(0.026, 0.08), Vector2(0.0, 0.1)]), c + Vector3(sx * hw, gy + 0.22, -hd), 12)
	for k in 7:      # the bed's bars, front to back
		var x := -hw + 0.04 + k * (2.0 * hw - 0.08) / 6.0
		rod(ib, c + Vector3(x, gy, -hd), c + Vector3(x, gy, hd), 0.009, 6)
	for y in [gy + 0.07, gy + 0.14, gy + 0.21]:      # the front bars
		rod(ib, c + Vector3(-hw, y, -hd), c + Vector3(hw, y, -hd), 0.008, 6)
	rod(ib, c + Vector3(-hw, gy, -hd), c + Vector3(hw, gy, -hd), 0.012, 6)
	rod(ib, c + Vector3(-hw, gy, hd), c + Vector3(hw, gy, hd), 0.012, 6)
	rod(ib, c + Vector3(-hw, gy + 0.1, hd), c + Vector3(hw, gy + 0.1, hd), 0.008, 6)
	# the embers: a glowing bed of coals on the grate, a little ash below
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color("2a1208")
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.36, 0.08)
	ember.emission_energy_multiplier = 2.2
	ember.roughness = 0.9
	var rr := RandomNumberGenerator.new()
	rr.seed = 17
	for i in 26:
		var p := c + Vector3(rr.randf_range(-hw + 0.04, hw - 0.04), gy + 0.02 + rr.randf_range(0.0, 0.03), rr.randf_range(-hd + 0.03, hd - 0.03))
		add(ember, block_mesh(Vector3(rr.randf_range(0.03, 0.06), rr.randf_range(0.02, 0.035), rr.randf_range(0.03, 0.05)), 0.008), Transform3D(Basis(Vector3.UP, rr.randf() * TAU), p))
	span(Kit.flat(Color("8a8680"), 0.95), c + Vector3(-hw, 0.0, -hd), c + Vector3(hw, 0.012, hd), 0.0)      # ash under the grate
	# three logs: bark round them, the cut ends pale, charred where they lie in the fire
	var bark := Kit.pbr("oak", Color("4a3a2c"), 0.25, 1.0, 0.0, 0.95)
	var cut := Kit.pbr("oak", Color("b89a70"), 0.15, 0.6, 0.0, 0.8)
	var char_ := Kit.flat(Color("1a1410"), 0.95)
	for lg in [[Vector3(-0.26, gy + 0.07, -0.02), Vector3(0.24, gy + 0.08, 0.05), 0.055], [Vector3(-0.2, gy + 0.08, 0.09), Vector3(0.28, gy + 0.07, 0.02), 0.05], [Vector3(-0.1, gy + 0.17, -0.04), Vector3(0.18, gy + 0.15, 0.08), 0.045]]:
		var a: Vector3 = c + lg[0]
		var b: Vector3 = c + lg[1]
		var r: float = lg[2]
		var mid := a.lerp(b, 0.5)
		rod(bark, a, mid.lerp(a, 0.15), r, 12)
		rod(char_, mid.lerp(a, 0.15), mid.lerp(b, 0.15), r * 0.97, 12)
		rod(bark, mid.lerp(b, 0.15), b, r, 12)
		for e in [[a, (a - b).normalized()], [b, (b - a).normalized()]]:
			var bs := Basis.looking_at(e[1], Vector3.UP if absf((e[1] as Vector3).y) < 0.9 else Vector3.FORWARD) * Basis(Vector3(1, 0, 0), PI / 2.0)
			turned(cut, PackedVector2Array([Vector2(0.0, -0.002), Vector2(r * 0.96, -0.002), Vector2(r * 0.96, 0.002), Vector2(0.0, 0.004)]), e[0], 12, bs)
	# the flames: tongues of the castle's fire shader standing on the logs, facing out of the firebox (as the dining hall's)
	var shader: Shader = load("res://shaders/fire.gdshader")
	for f in [[Vector2(0.62, 0.62), Vector3(0.0, 0.0, -0.02), 0.0, 2.4], [Vector2(0.44, 0.48), Vector3(-0.14, 0.12, 0.06), 0.15, 1.9], [Vector2(0.44, 0.5), Vector3(0.15, 0.12, 0.04), -0.15, 2.0]]:      # the side tongues rise off the top log, above the grate's front bars
		var q := QuadMesh.new()
		q.size = f[0]
		q.center_offset = Vector3(0, -f[0].y / 2.0, 0)      # turned over below: the shader's flames rise from v 0
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("heat", f[3])
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("soft", "fire")
		root.add_child(mi)
		mi.transform = Transform3D(Basis(Vector3.UP, f[2]) * Basis(Vector3(0, 0, 1), PI), c + Vector3(0.0, gy + 0.06, 0.0) + f[1])
	var l := OmniLight3D.new()
	l.name = "hearth_fire"
	root.add_child(l)
	l.position = c + Vector3(0.0, gy + 0.3, -0.35)
	l.light_color = Color(1.0, 0.56, 0.26)
	l.light_energy = 1.4
	l.omni_range = 5.5
	l.shadow_enabled = true
	glows.append(l)

## a brass fender: a low iron plinth with a brass rail on turned posts, round the front of the hearth
func _fender() -> void:
	var z := FACE - 0.44
	var x0 := FIRE.x - 0.95
	var x1 := FIRE.x + 0.95
	span(iron_dark(), Vector3(x0, 0.05, z - 0.015), Vector3(x1, 0.1, z + 0.015), 0.004)
	for sx in [-1.0, 1.0]:
		var xe: float = x0 if sx < 0 else x1
		span(iron_dark(), Vector3(xe - 0.015, 0.05, z), Vector3(xe + 0.015, 0.1, FACE - 0.02), 0.004)
		rod(brass, Vector3(xe, 0.2, z), Vector3(xe, 0.2, FACE - 0.03), 0.012, 10)
	for k in 6:
		var x := lerpf(x0, x1, k / 5.0)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.1), Vector2(0.012, 0.1), Vector2(0.016, 0.13), Vector2(0.009, 0.16), Vector2(0.012, 0.2), Vector2(0.0, 0.2)]), Vector3(x, 0.0, z), 10)
	rod(brass, Vector3(x0, 0.2, z), Vector3(x1, 0.2, z), 0.014, 12)

## the fire irons on their stand: a poker, tongs, a shovel and a brush hung from a brass-knobbed upright on a round foot
func _irons(p: Vector3) -> void:
	var ib := iron_dark()
	turned(ib, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.1, 0.015), Vector2(0.03, 0.04), Vector2(0.0, 0.045)]), p, 18)
	rod(ib, p, p + Vector3(0, 0.66, 0), 0.01, 8)
	ring(ib, p + Vector3(0, 0.62, 0), 0.06, 0.005, Basis.IDENTITY, 16)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.005), Vector2(0.02, 0.025), Vector2(0.0, 0.04)]), p + Vector3(0, 0.66, 0), 10)
	for k in 4:      # each tool hangs by its ring from the ring, its foot down by the stand's foot
		var a := k * TAU / 4.0 + 0.4
		var h := p + Vector3(cos(a) * 0.06, 0.6, sin(a) * 0.06)
		var f := p + Vector3(cos(a) * 0.09, 0.06, sin(a) * 0.09)
		rod(ib, h, f + Vector3(0, 0.1, 0), 0.006, 6)
		turned(brass, PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.012, -0.03), Vector2(0.015, 0.0), Vector2(0.0, 0.02)]), h + Vector3(0, -0.01, 0), 8)
		match k:
			0:      # the poker's point
				rod(ib, f + Vector3(0, 0.1, 0), f + Vector3(0, 0.02, 0), 0.004, 6)
			1:      # the tongs' two legs
				rod(ib, f + Vector3(0, 0.1, 0), f + Vector3(0.012, 0.02, 0), 0.004, 6)
				rod(ib, f + Vector3(0, 0.1, 0), f + Vector3(-0.012, 0.02, 0), 0.004, 6)
			2:      # the shovel's pan
				add(ib, block_mesh(Vector3(0.08, 0.1, 0.006), 0.002), Transform3D(Basis(Vector3.UP, -a), f + Vector3(0, 0.06, 0)))
			3:      # the brush
				rod(Kit.flat(Color("3a2c20"), 0.95), f + Vector3(0, 0.1, 0), f + Vector3(0, 0.02, 0), 0.022, 10)

# ------------------------------------------------------------------ the rest

## the tea table before the sofa: a top with a rounded edge at 45 cm, an apron, four turned legs, a shelf low down
func _tea_table(xf: Transform3D) -> void:
	var m := oak_dark
	var w := 1.4
	var d := 0.8
	var h := 0.45
	ospan(m, xf, Vector3(-w / 2.0, h - 0.03, 0.0), Vector3(w / 2.0, h, d), 0.012)
	ospan(m, xf, Vector3(-w / 2.0 + 0.07, h - 0.1, 0.07), Vector3(w / 2.0 - 0.07, h - 0.03, d - 0.07), 0.004)
	for sx in [-1.0, 1.0]:
		for z in [0.08, d - 0.08]:
			oturn(m, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.022, 0.03), Vector2(0.017, 0.06), Vector2(0.026, 0.16), Vector2(0.018, 0.26), Vector2(0.024, 0.3), Vector2(0.024, h - 0.03), Vector2(0.0, h - 0.03)]), Vector3(sx * (w / 2.0 - 0.08), 0.0, z), 12)
	ospan(m, xf, Vector3(-w / 2.0 + 0.06, 0.1, 0.06), Vector3(w / 2.0 - 0.06, 0.12, d - 0.06), 0.004)
	var rr := RandomNumberGenerator.new()      # a few books and the evening's paper on the shelf
	rr.seed = 9
	var x := -0.5
	for i in 3:
		var bw := rr.randf_range(0.17, 0.22)
		var lie := Basis(Vector3.UP, rr.randf_range(-0.2, 0.2)) * Basis(Vector3(0, 0, 1), PI / 2.0)      # a book on its side
		book(xf * Transform3D(lie, Vector3(x + bw / 2.0, 0.12 + 0.016 + i * 0.032, 0.27)), 0.03, bw, 0.24, [Color("6a2a2a"), Color("2a4a3a"), Color("3a3a5a")][i], i == 0)
	obox(Kit.pbr("paper002", Color("e8e0cc"), 0.3, 0.3, 0.0, 0.9), xf, Vector3(0.3, 0.125, 0.42), Vector3(0.36, 0.01, 0.28), 0.002, 0.15)
	block_rect(xf.origin.x, xf.origin.z + d / 2.0, w + 0.1, d + 0.1)

## the window seat under the west window: a panelled base with a lid, a cushion of linen on it (the pillows lean there)
func _window_seat() -> void:
	var xf := on_wall("w", u_of("w", 6.0), 0.0)
	var w := 1.6
	var d := 0.5
	ospan(oak, xf, Vector3(-w / 2.0, 0.06, 0.0), Vector3(w / 2.0, 0.42, d - 0.02), 0.004)
	ospan(oak_dark, xf, Vector3(-w / 2.0 + 0.02, 0.0, 0.0), Vector3(w / 2.0 - 0.02, 0.06, d - 0.04), 0.004)
	ospan(oak, xf, Vector3(-w / 2.0 - 0.01, 0.42, 0.0), Vector3(w / 2.0 + 0.01, 0.45, d + 0.01), 0.008)
	for i in 3:
		var pw := (w - 0.06) / 3.0
		panel_door(oak, xf, Vector3(-w / 2.0 + 0.03 + pw * (i + 0.5), 0.24, d - 0.02), pw - 0.03, 0.32, false)
	osoft(cloth_of("linen", Color("8aa0b4"), 0.3), xf, Vector3(0.0, 0.49, d / 2.0), Vector3(w - 0.04, 0.08, d - 0.04), 0.03, 0.012)
