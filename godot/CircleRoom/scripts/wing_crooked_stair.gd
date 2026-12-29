extends "res://scripts/shell_props.gd"
## The Crooked Stair, built as a stair (29 Dec 2026). The leaning posts, the sagging ceiling and the tea-brown walls are the
## crooked-timber style's; in them stood two plain brown slabs for the steps and the banister. Now:
##   stair      twelve oak steps along the south wall, no two the same height or quite level, their treads worn pale in the
##              middle; a planked side with a cupboard under the high end; two turned balusters to a tread and a handrail
##              rubbed to a shine, between a newel with a ball on it and a timber-framed partition
##   top        a round-headed door half the height of you, a lit pane in it, a mat before it
##   pictures   three little ink drawings of the stair itself going up the wall with it: eleven, twelve and thirteen steps
##   foot       a rope across it with a card on it (the steps are for counting; nobody walks on them)
##   landing    a bench with a cushion to get your breath on, in the corner between the two doors
## The floor you walk is as it was. `--nocrookeddress` shows the old room.

const FACE := 3.5            # the stair's open side (z); the wall is at W
const FOOT := 3.76           # the first riser (x); it climbs west
const GOING := 0.215
const TOP_X := 1.06          # the partition the stair ends at
const RISES := [0.15, 0.17, 0.13, 0.16, 0.14, 0.17, 0.15, 0.13, 0.16, 0.14, 0.15, 0.15]      # twelve, 1.8 m in all
const TILT := [0.012, -0.02, 0.016, -0.01, 0.022, -0.014, 0.01, -0.022, 0.014, -0.012, 0.02, 0.0]
const BENCH := Vector2(3.92, 0.13)

var tread_m: StandardMaterial3D
var rail_m: StandardMaterial3D
var plank_m: Array = []
var timber: Material
var steps := 0

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nocrookeddress"):
		return
	cfg = {"L": 4.6, "W": 4.6, "H": 3.2, "seed": 1213}
	build_props_only(r)
	prop_materials()
	hide_nodes(["prop_steps", "prop_banister"])
	for e in [["oak", Color("c8a882")], ["oak_dark", Color("947658")]]:      # this room's lamps are low and orange: the kit's oak read black
		var across: StandardMaterial3D = Kit.pbr("oak", e[1], 0.7, 1.0, 0.0, 0.65)
		upright[across] = Kit.pbr("oak_upright", e[1], 0.7, 1.0, 0.0, 0.65)
		set(e[0], across)
	tread_m = Kit.pbr("oak", Color("f0d4aa"), 0.8, 0.9, 0.0, 0.7)
	rail_m = Kit.pbr("oak", Color("cfa272"), 0.7, 0.5, 0.0, 0.34)
	upright[rail_m] = Kit.pbr("oak_upright", Color("cfa272"), 0.7, 0.5, 0.0, 0.34)
	for c in ["d2b088", "bc9a74", "e2c096"]:
		plank_m.append(Kit.pbr("oak_upright", Color(c), 0.7, 1.0, 0.0, 0.75))
	var kit = room.style.kit if room.style != null else null
	timber = kit.get("_oak_up") if kit != null and kit.get("_oak_up") != null else oak_dark
	_steps()
	_side()
	_balustrade()
	_partition(kit)
	_pictures()
	_rope()
	_bench()
	flush()

## the top of the tread under x (0 on the landing's floor)
func _tread_y(x: float) -> float:
	var y := 0.0
	for i in RISES.size():
		if x <= FOOT - i * GOING:
			y += RISES[i]
	return y

func _steps() -> void:
	var y := 0.0
	for i in RISES.size():
		var x := FOOT - i * GOING
		var x_end := TOP_X if i == RISES.size() - 1 else x - GOING
		var was := y
		y += RISES[i]
		steps += 1
		# the riser, let up into its tread and down behind the one below
		span(plank_m[0], Vector3(x - 0.022, was - 0.05, FACE + 0.03), Vector3(x, y - 0.02, W), 0.0)
		# the tread: a thick board, its nose rounded off and a little out of true, out over the side by a thumb
		var d := x - x_end + 0.045
		var c := Vector3(x + 0.03 - d / 2.0, y - 0.02, (FACE - 0.025 + W) / 2.0)
		var b := Basis(Vector3(1, 0, 0), TILT[i]) * Basis(Vector3.UP, TILT[(i + 5) % 12] * 0.9)
		add(tread_m, block_mesh(Vector3(W - FACE + 0.025, 0.04, d), 0.012), Transform3D(b * Basis(Vector3.UP, PI / 2.0), c))      # (turned, so its grain runs along it)
	block_rect((FOOT + TOP_X) / 2.0, (FACE + W) / 2.0, FOOT - TOP_X, W - FACE)
	# the string against the wall
	beam(oak_dark, Vector3(FOOT + 0.02, 0.2, W - 0.02), Vector3(TOP_X, 1.98, W - 0.02), 0.03, 0.004, 0.24)

## the stair's side: upright planks up to each tread, a sole plate, and the cupboard's door under the high end
func _side() -> void:
	var y := 0.0
	for i in RISES.size():
		y += RISES[i]
		var x := FOOT - i * GOING
		var x_end := TOP_X if i == RISES.size() - 1 else x - GOING
		var n := 2 if i < RISES.size() - 1 else 3
		for k in n:
			var a := lerpf(x, x_end, float(k) / n)
			var b := lerpf(x, x_end, float(k + 1) / n)
			span(plank_m[(i * 2 + k * 5) % 3], Vector3(b + 0.0015, 0.0, FACE + 0.004 * ((i + k) % 2)), Vector3(a - 0.0015, y - 0.03, FACE + 0.03), 0.003)
	span(oak_dark, Vector3(TOP_X, 0.0, FACE - 0.018), Vector3(FOOT + 0.01, 0.09, FACE + 0.01), 0.005)
	# the cupboard under it: a ledged door in a frame that has sunk at one corner
	var cx := 1.52
	var w := 0.54
	var h := 1.06
	var f := Transform3D(Basis(Vector3(0, 0, 1), 0.012) * Basis(Vector3.UP, PI), Vector3(cx, 0.09, FACE))
	for s in [-1.0, 1.0]:
		ospan(oak_dark, f, Vector3(s * w / 2.0, 0.0, 0.0), Vector3(s * (w / 2.0 + 0.055), h + 0.05, 0.032), 0.005)
	ospan(oak_dark, f, Vector3(-w / 2.0 - 0.08, h, 0.0), Vector3(w / 2.0 + 0.08, h + 0.07, 0.038), 0.005)
	for k in 4:
		var a := -w / 2.0 + 0.004 + k * (w - 0.008) / 4.0
		ospan(plank_m[k % 2 + 1], f, Vector3(a + 0.002, 0.012, 0.0), Vector3(a + (w - 0.008) / 4.0 - 0.002, h - 0.006, 0.016), 0.004)
	for v in [0.2, 0.84]:      # strap hinges and their nails
		ospan(iron, f, Vector3(-w / 2.0 + 0.01, v - 0.016, 0.016), Vector3(w / 2.0 - 0.13, v + 0.016, 0.021), 0.002)
		for k in 3:
			oturn(iron, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.0, 0.006)]), Vector3(-w / 2.0 + 0.06 + k * 0.13, v, 0.02), 8, Basis(Vector3(1, 0, 0), PI / 2.0))
	oturn(brass, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.01, 0.012), Vector2(0.019, 0.026), Vector2(0.0, 0.036)]), Vector3(w / 2.0 - 0.07, 0.56, 0.014), 14, Basis(Vector3(1, 0, 0), PI / 2.0))

## where the handrail runs over x: the stair's pitch, with a hand's sag and a wander in it
func _rail_y(x: float) -> float:
	var t_ := clampf((FOOT - x) / (FOOT - TOP_X), 0.0, 1.0)
	return lerpf(0.98, 2.54, t_) - 0.05 * sin(PI * t_) + 0.018 * sin(t_ * 17.0)

func _balustrade() -> void:
	var z := FACE + 0.055
	# two turned balusters to a tread, let into the tread and the rail's underside
	for i in RISES.size():
		var x := FOOT - i * GOING
		var n := 2 if i < RISES.size() - 1 else 1
		for k in n:
			var bx := x - GOING * (0.27 + 0.5 * k)
			if bx > FOOT - 0.09:
				continue      # the newel stands there
			var y0 := _tread_y(bx) - 0.012
			var len_ := _rail_y(bx) - 0.015 - y0
			var lean := Basis(Vector3(0, 0, 1), 0.018 * sin(bx * 23.0)) * Basis(Vector3(1, 0, 0), 0.012 * sin(bx * 31.0))
			turned(upright[oak], PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.02, 0.1), Vector2(0.012, 0.115), Vector2(0.021, 0.135),
				Vector2(0.012, 0.155), Vector2(0.022, len_ * 0.42), Vector2(0.012, len_ * 0.72), Vector2(0.018, len_ * 0.76), Vector2(0.012, len_ * 0.8),
				Vector2(0.013, len_), Vector2(0.0, len_)]), Vector3(bx, y0, z), 10, lean)
	# the handrail: a moulded rail in short runs, so that it wanders
	var pts := []
	for k in 13:
		var x := lerpf(FOOT - 0.02, TOP_X + 0.02, k / 12.0)
		pts.append(Vector3(x, _rail_y(x), z + 0.008 * sin(k * 1.8)))
	rib(rail_m, pts, 0.062, 0.042, 0.01)
	var low := []
	for p in pts:
		low.append(p + Vector3(0.0, -0.03, 0.0))
	rib(oak, low, 0.036, 0.024, 0.004)
	# the newel at the foot: square, chamfered, a cap and a ball worn by every hand that swung round it
	var nx := FOOT + 0.01
	box(oak, Vector3(0.095, 1.04, 0.095), Vector3(nx, 0.52, z), 0.014)
	box(oak_dark, Vector3(0.125, 0.12, 0.125), Vector3(nx, 0.06, z), 0.01)
	box(oak_dark, Vector3(0.125, 0.03, 0.125), Vector3(nx, 1.05, z), 0.008)
	turned(rail_m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.026, 0.012), Vector2(0.044, 0.03), Vector2(0.056, 0.058), Vector2(0.05, 0.088),
		Vector2(0.03, 0.108), Vector2(0.0, 0.115)]), Vector3(nx, 1.065, z), 24)

## the partition at the top: a post at its corner, plaster between timbers, and the little door that faces down the stair
func _partition(kit) -> void:
	var wall_m: Material = kit.mat("wall") if kit != null else plaster
	var xw := TOP_X - 0.055
	var top: float = H - 0.1
	if kit != null and kit.has_method("_ceil"):
		top = maxf(kit._ceil(TOP_X, FACE), kit._ceil(TOP_X, W)) + 0.03
	span(wall_m, Vector3(xw, 0.0, FACE + 0.06), Vector3(TOP_X, top, W), 0.0)
	box(timber, Vector3(0.11, top, 0.11), Vector3(TOP_X - 0.03, top / 2.0, FACE + 0.055), 0.012)
	for z in [W - 0.05]:
		box(timber, Vector3(0.09, top, 0.1), Vector3(TOP_X - 0.04, top / 2.0, z), 0.01)
	for y in [0.06, 1.3]:      # the back's sill and rail, seen from the corner behind
		span(oak_dark, Vector3(xw - 0.02, y - 0.05, FACE + 0.1), Vector3(xw + 0.01, y + 0.05, W - 0.09), 0.006)
	beam(oak_dark, Vector3(xw - 0.004, 1.36, FACE + 0.14), Vector3(xw - 0.004, top - 0.05, W - 0.14), 0.03, 0.006, 0.09)
	# the door: planks under a round head in a timber frame, hung from two straps, a lit pane at an eye a yard off the floor
	var y0 := 1.8
	var c := Vector3(TOP_X, y0, 4.09)
	var hw := 0.24
	var hs := 0.5      # the springing of its head
	var f := Transform3D(Basis(Vector3(1, 0, 0), 0.02) * Basis(Vector3.UP, PI / 2.0), c)
	var o := PackedVector2Array([Vector2(-hw, 0.0), Vector2(hw, 0.0)])
	var arch := []
	for k in 13:
		var a := PI * k / 12.0
		o.append(Vector2(cos(a) * hw, hs + sin(a) * hw))
		arch.append(f * Vector3(cos(a) * (hw + 0.025), hs + sin(a) * (hw + 0.025), 0.02))
	add(plank_m[1], Kit.prism(o, 0.0, 0.03, 0.004), f)
	for k in [-1.0, 0.0, 1.0]:      # the joints between its planks
		ospan(iron_dark(), f, Vector3(k * 0.12 - 0.002, 0.01, 0.0295), Vector3(k * 0.12 + 0.002, hs + 0.19 - absf(k) * 0.02, 0.031), 0.0)
	rib(oak_dark, arch, 0.05, 0.05, 0.006)
	for s in [-1.0, 1.0]:
		ospan(oak_dark, f, Vector3(s * hw, 0.0, 0.0), Vector3(s * (hw + 0.05), hs + 0.01, 0.045), 0.005)
	for v in [0.12, 0.44]:
		ospan(iron, f, Vector3(-hw + 0.005, v - 0.012, 0.03), Vector3(hw - 0.09, v + 0.012, 0.035), 0.002)
	oturn(brass, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.007, 0.01), Vector2(0.014, 0.02), Vector2(0.0, 0.027)]), Vector3(hw - 0.045, 0.3, 0.03), 12, Basis(Vector3(1, 0, 0), PI / 2.0))
	var lit := Kit.flat(Color("ffcf86"), 0.4, 0.0, 1.5)
	no_shadow[lit] = true
	oturn(lit, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.0, 0.002)]), Vector3(0.0, 0.57, 0.031), 20, Basis(Vector3(1, 0, 0), PI / 2.0))
	add(oak_dark, torus_mesh(0.066, 0.009, 24), f * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(0.0, 0.57, 0.032)))
	ospan(iron_dark(), f, Vector3(-0.06, 0.567, 0.032), Vector3(0.06, 0.573, 0.036), 0.0)
	ospan(iron_dark(), f, Vector3(-0.003, 0.51, 0.032), Vector3(0.003, 0.63, 0.036), 0.0)
	# its mat, the size of a book
	add(cloth_of("wool_rug", Color("8a4a36"), 0.12), block_mesh(Vector3(0.17, 0.012, 0.34), 0.004), Transform3D(Basis(Vector3.UP, 0.06), Vector3(TOP_X + 0.16, y0 + 0.006, 4.09)))

## three drawings of this stair by three people who counted it, going up the wall over the steps
func _pictures() -> void:
	var at_ := [[2.94, 1.34, 13], [2.36, 1.56, 12], [1.78, 1.8, 11]]
	for k in at_.size():
		var p := Vector3(at_[k][0], at_[k][1], W)
		var tilt: float = [0.05, -0.035, 0.028][k]
		var f := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3(0, 0, 1), tilt), p)
		var w := 0.2
		var h := 0.25
		ospan(oak_dark, f, Vector3(-w / 2.0 - 0.01, -h / 2.0 - 0.01, 0.0), Vector3(w / 2.0 + 0.01, h / 2.0 + 0.01, 0.01), 0.001)
		for s in [-1.0, 1.0]:
			ospan(rail_m, f, Vector3(-w / 2.0 - 0.026, s * (h / 2.0 + 0.013) - 0.014, 0.0), Vector3(w / 2.0 + 0.026, s * (h / 2.0 + 0.013) + 0.014, 0.022), 0.004)
			ospan(rail_m, f, Vector3(s * (w / 2.0 + 0.013) - 0.014, -h / 2.0, 0.0), Vector3(s * (w / 2.0 + 0.013) + 0.014, h / 2.0, 0.021), 0.004)
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		var m := StandardMaterial3D.new()
		m.albedo_texture = _drawing(int(at_[k][2]))
		m.roughness = 0.9
		var mi := MeshInstance3D.new()
		mi.name = "stair_drawing_%d" % int(at_[k][2])
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = f * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.012))
		root.add_child(mi)

## a little ink and wash drawing on cream paper: a flight of `n` steps, its rail, and a tally of it underneath
func _drawing(n: int) -> ImageTexture:
	var iw := 160
	var ih := 200
	var img := Image.create(iw, ih, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = n
	for y in ih:
		for x in iw:
			img.set_pixel(x, y, Color(0.87, 0.8, 0.66) * (0.96 + 0.05 * r.randf()))
	var ink := Color(0.17, 0.11, 0.08)
	var wash := Color(0.72, 0.56, 0.38)
	var dx := 116.0 / n
	var dy := 96.0 / n
	var dot := func(p: Vector2, c: Color) -> void:
		for ox in 2:
			for oy in 2:
				var q := Vector2i(p) + Vector2i(ox, oy)
				if q.x >= 0 and q.y >= 0 and q.x < iw and q.y < ih:
					img.set_pixelv(q, c)
	var line := func(a: Vector2, b: Vector2) -> void:
		var steps_ := int(a.distance_to(b) * 1.5) + 1
		for k in steps_ + 1:
			dot.call(a.lerp(b, float(k) / steps_) + Vector2(r.randf() * 0.7, r.randf() * 0.7), ink)
	var p := Vector2(20, 142)
	for i in n:
		var up := p + Vector2(0, -dy * r.randf_range(0.8, 1.2))
		var on := Vector2(20 + dx * (i + 1), up.y)
		for x in range(int(up.x), int(on.x) + 1):      # the wash under the step
			for y in range(int(up.y), 143):
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(wash, 0.5))
		line.call(p, up)
		line.call(up, on)
		if i % 2 == 0:
			line.call(on - Vector2(dx * 0.5, 0), on - Vector2(dx * 0.5, 26))
		p = on
	line.call(p, Vector2(p.x, 142))
	line.call(Vector2(20, 142), Vector2(p.x, 142))
	line.call(Vector2(20 + dx * 0.5, 142 - dy - 26), Vector2(p.x - dx * 0.5, p.y - 26))
	var tx := 24.0
	for i in n:      # the tally, in fives
		if i % 5 == 4:
			line.call(Vector2(tx - 25, 176), Vector2(tx - 2, 162))
			tx += 8.0
		else:
			line.call(Vector2(tx, 160), Vector2(tx - 1, 178))
			tx += 6.0
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## the rope across the foot, from the newel to a ring in the wall, and the card tied to it
func _rope() -> void:
	var a := Vector3(FOOT + 0.01, 0.86, FACE + 0.105)
	var b := Vector3(FOOT + 0.01, 0.9, W - 0.05)
	var red := cloth_of("velour_velvet", Color("8a2c2c"), 0.2)
	var pts := []
	for k in 15:
		var u := k / 14.0
		pts.append(a.lerp(b, u) + Vector3(0.0, -0.16 * 4.0 * u * (1.0 - u), 0.0))
	for k in 14:
		rod(red, pts[k], pts[k + 1], 0.014, 10)
	for p in [a, b]:
		add(brass, torus_mesh(0.022, 0.005, 16), Transform3D(Basis.IDENTITY, p))
	rod(brass, b, Vector3(b.x, b.y, W), 0.007, 8)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.018, 0.01), Vector2(0.0, 0.012)]), Vector3(b.x, b.y, W), 16, Basis(Vector3(1, 0, 0), -PI / 2.0))
	var mid: Vector3 = pts[7]
	var f := Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3(0, 0, 1), -0.04), mid + Vector3(0.018, -0.1, 0.0))
	for s in [-1.0, 1.0]:
		orod(iron, f, Vector3(s * 0.07, 0.045, 0.0), Vector3(s * 0.07, 0.1, -0.018), 0.0012, 5)
	ospan(paper_m, f, Vector3(-0.11, -0.05, -0.002), Vector3(0.11, 0.05, 0.002), 0.001)
	var l := Label3D.new()
	l.name = "stair_card"
	l.text = "being counted,\nplease wait"
	l.font_size = 48
	l.pixel_size = 0.0006
	l.modulate = Color(0.2, 0.12, 0.08)
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.transform = f * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.004))
	root.add_child(l)

## the breathing-space bench between the roof's door and the tapestry's
func _bench() -> void:
	var xf := spot(BENCH.x, BENCH.y)
	bench(xf, 0.92, 0.45, 0.32, oak)
	osoft(cloth_of("poly_wool_herringbone", Color("b86a4c"), 0.3), xf, Vector3(0.0, 0.468, 0.16), Vector3(0.84, 0.045, 0.28), 0.018, 0.008)
	block_rect(BENCH.x, BENCH.y + 0.16, 0.92, 0.32)

## (wing_check.gd) twelve steps, whatever it says; the old slabs gone; the steps are where they are counted
func check(c: Node) -> void:
	c.ok("the crooked stair has twelve steps", steps == 12 and RISES.size() == 12)
	c.ok("the old slabs are put away", not room.nodes.prop_steps.visible and not room.nodes.prop_banister.visible)
	c.ok("the stair climbs where you count it", _tread_y(2.3) > 0.8 and _tread_y(2.3) < 1.3)
