extends "res://scripts/shell_props.gd"
## The Bell Tower, made as it is made (12 Dec 2026). The generated room was a stone box with the polish layer's pieces in it:
## a bell of five stacked cylinders, a clock of flat brass discs on a board, glowing cards with slats for the louvres and
## windows, black boxes for the weights, a box for the winding bench. Now:
##   shell     rubble stone walls with the openings through them: three louvred belfry lights (oak boards slanting out,
##             the sky in slices between them, the sun throwing their bars in), two little windows, a stone door surround;
##             a flagged floor and a boarded ceiling on oak joists with a trapdoor, a fixed ladder up to it
##   bell      a bronze bell turned to a real bell's section (lip, sound bow, waist, shoulder, crown), bolted under an oak
##             headstock whose gudgeons turn in iron bearings on two oak beams pocketed into the walls; its clapper on a
##             staple inside, a lever and its rope with a striped sally. It stirs on its bearings as it always did
##   clock     a turret clock that works: an iron birdcage frame on an oak bed, a great wheel on a cord barrel, the second
##             wheel and its pinion, a saw-toothed escape wheel stepped by the anchor, rocked by the pendulum (period as
##             a 78 cm pendulum swings); the trains mesh tooth for tooth and turn in the right ratios. A setting dial on the
##             front tells the castle's own time. The weight hangs on its cord over two pulleys by the wall
##   and       the winding bench, an iron-bound chest, a shelf of books, a coil of spare bell rope
## Moved: the hanging lantern hung where the bell frame's beam now runs, so it hangs a little further south, on its chain.
## `--nobelldress` shows the old room.

const BELL := Vector3(2.25, 3.9, 2.25)      # the gudgeons' axis (along z) over the bell
const LEVER := Vector3(3.1, 3.82, 2.25)      # the end of the bell's lever, where the rope hangs
const A := Vector3(1.85, 0.62, 0.0)      # the clock's arbors (x, y): the great wheel's
const B := Vector3(2.179, 0.74, 0.0)      # the second wheel's
const C := Vector3(2.384, 0.883, 0.0)      # the escape wheel's
const D := Vector3(2.384, 1.12, 0.0)      # the anchor's, and the pendulum's
const SWING := 0.055      # the pendulum's swing (radians), and its pace: 2 pi / sqrt(g / 0.78 m)
var pend_w := sqrt(9.81 / 0.78)
var bell_node: Node3D
var clap_node: Node3D
var rope_node: Node3D
var pend_node: Node3D
var gears := []      # [node, ratio to the escape wheel]
var hands := []      # [hour node, minute node]
var green: StandardMaterial3D
var bronze: StandardMaterial3D

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nobelldress"):
		return
	cfg = {"L": 4.5, "W": 4.33, "H": 4.4, "seed": 83, "dado": "", "skirting": false, "rails": false, "corners": false,
		"wall_tex": ["rustic_stone_wall", Color("b8ac98"), 1.4], "ceiling_tex": ["old_wood_floor", Color("a08868"), 1.2],
		"floor": "flags", "beams": [["x", 0.8], ["x", 3.65]], "trim": false, "day": 2.2, "lamp_scale": 1.5, "fill": 1.35,
		"lamp_colour": Color(1.0, 0.84, 0.64), "dark_oak": Color("6e5a46"), "sill_out": 0.06,
		"stone_tint": Color("a89c88"),      # the dressed stone (sills, corbels, the door's surround) weathered to the rubble's tone
		"holes": {"n": [[1.8, 2.7, 2.35, 3.45, true, "louvre"]],
			"e": [[0.67, 1.45, 1.05, 2.05, true], [1.7, 2.6, 2.35, 3.45, true, "louvre"]],
			"w": [[4.33 - 1.45, 4.33 - 0.67, 1.05, 2.05, true], [4.33 - 2.6, 4.33 - 1.7, 2.35, 3.45, true, "louvre"]],
			"s": [[0.6, 1.6, 0.0, 2.05, false]]},
		"kill": [[1.3, -0.01, 0.1, 3.2, 1.7, 0.9],      # the clock's board, discs, bars and pendulum
			[0.8, 1.0, 0.15, 1.1, 4.3, 0.45], [3.4, 1.6, 0.15, 3.7, 4.3, 0.45],      # the weights and their cords
			[1.2, 1.6, 0.4, 1.4, 3.75, 2.35],      # the rods from the clock to the bell
			[1.5, 2.55, 1.45, 3.0, 3.8, 3.0],      # the bell's cylinders and its clapper
			[2.45, 0.4, 2.0, 2.65, 2.85, 2.3],      # the bell rope
			[0.1, -0.01, 2.05, 0.4, 3.8, 2.45], [4.1, -0.01, 2.05, 4.4, 3.8, 2.45], [-0.01, 3.7, 2.0, 4.51, 4.05, 2.45],      # the posts and the beam
			[1.65, 2.3, -0.05, 2.8, 3.65, 0.15], [-0.1, 2.3, 1.7, 0.2, 3.65, 2.7], [4.3, 2.3, 1.7, 4.55, 3.65, 2.7],      # the louvre cards
			[-0.05, 0.95, 0.6, 0.3, 2.15, 1.6], [4.2, 0.95, 0.6, 4.55, 2.15, 1.6],      # the window cards
			[0.05, -0.01, 2.9, 0.2, 3.75, 3.4],      # the ladder
			[0.7, 1.35, 4.15, 1.45, 1.8, 4.5], [0.7, 1.5, 4.2, 2.3, 1.6, 4.5], [1.95, 1.35, 4.2, 2.1, 1.56, 4.5],      # the shelf, its books
			[3.45, 0.45, 3.4, 4.45, 1.1, 4.05],      # the cushion and the board on the bench
			[0.9, -0.01, 3.7, 1.7, 0.45, 4.4],      # the chest
			[0.35, -0.01, 3.75, 0.85, 0.2, 4.25],      # the folded linen for a coil of rope
			[1.27, 2.9, 2.16, 1.45, 3.08, 2.34],      # an iron block hung on nothing
			[1.6, 1.55, 4.28, 1.8, 1.8, 4.45]],      # a copper pot left in the old wall's place
		"kill_names": ["wheel3", "bellcrown"]}      # a brass disc spinning in the air by the clock; the old bell's crown
	build_shell(r)
	prop_materials()
	green = Kit.pbr("cast_iron", Color("7a947e"), 0.5, 0.6, 0.0, 0.5)      # an iron frame painted green, as turret clocks were
	bronze = Kit.pbr("brass_aged", Color("b09060"), 0.7, 0.7, 0.35, 0.38)
	hide_nodes(["prop_winding_bench"])
	_door()
	_ladder()
	_frame()
	_bell()
	_clock()
	_weight()
	_bench()
	_chest()
	wall_shelf("s", u_of("s", 2.25), u_of("s", 0.75), 1.59, 0.24)
	books(on_wall("s", 0.0), u_of("s", 1.4), u_of("s", 0.85), 1.59, 0.2, 37, 0.24, 0.17)
	_rope_coil(Vector3(0.6, 0.0, 4.0))
	move_prop(Vector3(3.15, 3.45, 3.0), Vector3(3.15, 3.45, 3.55))      # the hanging lantern, off the beam's line
	move_prop(Vector3(2.0, 1.59, 4.37), Vector3(2.0, 1.59, 4.2))      # the chamberstick, onto the shelf (the wall stands at 4.33 now)
	var pol := room.get_node_or_null("Polish")      # and its flame (the polish layer's flame and its light)
	if pol != null and "_flames" in pol:
		for f in pol._flames:
			var fm = f.get("mesh")
			if fm is Node3D and (fm as Node3D).position.distance_to(Vector3(2.0, 1.73, 4.37)) < 0.05:
				f.mesh.position.z = 4.2
				f.light.position.z = 4.2
	move_prop(Vector3(3.15, 3.3, 3.0), Vector3(3.15, 3.3, 3.55))      # and its light
	chain(iron, Vector3(3.15, H - 0.33, 3.55), Vector3(3.15, 3.84, 3.55))      # from the joist
	finish_shell()

## the door from the stair: a dressed stone surround, jambs and a lintel, round the old door
func _door() -> void:
	var f := frame("s")
	wspan(stone, f, Vector3(0.46, 0.0, 0.0), Vector3(0.6, 2.05, 0.05), 0.01)
	wspan(stone, f, Vector3(1.6, 0.0, 0.0), Vector3(1.74, 2.05, 0.05), 0.01)
	wspan(stone, f, Vector3(0.42, 2.05, 0.0), Vector3(1.78, 2.3, 0.06), 0.012)
	wspan(stone, f, Vector3(0.42, -0.0, 0.0), Vector3(1.78, 0.02, 0.1), 0.006)      # the worn step

## a fixed oak ladder on the west wall up to the trapdoor, held off the wall on iron stays
func _ladder() -> void:
	for z in [3.18, 3.52]:
		span(oak_dark, Vector3(0.09, 0.0, z - 0.025), Vector3(0.16, H, z + 0.025), 0.008)
		for y in [0.6, 2.0, 3.6]:
			rod(iron, Vector3(0.0, y, z), Vector3(0.1, y, z), 0.008, 6)
	var y := 0.3
	while y < H - 0.3:
		rod(oak, Vector3(0.125, y, 3.15), Vector3(0.125, y, 3.55), 0.017, 8)
		y += 0.3
	# the trapdoor: ledged boards in a frame, strap hinges, a ring to push it by
	span(oak_dark, Vector3(0.02, H - 0.1, 3.02), Vector3(0.7, H - 0.04, 3.08), 0.006)
	span(oak_dark, Vector3(0.02, H - 0.1, 3.62), Vector3(0.7, H - 0.04, 3.68), 0.006)
	span(oak_dark, Vector3(0.64, H - 0.1, 3.02), Vector3(0.7, H - 0.04, 3.68), 0.006)
	for i in 5:
		var z0 := 3.09 + i * 0.106
		span(oak, Vector3(0.03, H - 0.07, z0), Vector3(0.63, H - 0.04, z0 + 0.1), 0.004)
	span(oak_dark, Vector3(0.1, H - 0.1, 3.1), Vector3(0.56, H - 0.07, 3.18), 0.004)
	span(oak_dark, Vector3(0.1, H - 0.1, 3.52), Vector3(0.56, H - 0.07, 3.6), 0.004)
	for z in [3.2, 3.5]:
		span(iron, Vector3(0.03, H - 0.075, z - 0.018), Vector3(0.42, H - 0.068, z + 0.018), 0.002)
	ring(iron, Vector3(0.5, H - 0.12, 3.35), 0.035, 0.006, Basis(Vector3(0, 0, 1), PI / 2.0))

## the bell frame: two heavy oak beams wall to wall, their ends on stone corbels, iron bearings on them for the gudgeons
func _frame() -> void:
	for z in [1.6, 2.9]:
		span(oak_beam, Vector3(0.0, 3.55, z - 0.125), Vector3(L, 3.85, z + 0.125), 0.016)
		for x in [0.0, L - 0.22]:
			span(stone, Vector3(x, 3.33, z - 0.09), Vector3(x + 0.22, 3.55, z + 0.09), 0.012)      # the corbel (narrower than the beam: clear of the louvres)
		span(iron, Vector3(BELL.x - 0.09, 3.85, z - 0.07), Vector3(BELL.x + 0.09, 3.9, z + 0.07), 0.006)      # the plummer block
		span(iron, Vector3(BELL.x - 0.06, 3.9, z - 0.07), Vector3(BELL.x - 0.035, 3.96, z + 0.07), 0.004)
		span(iron, Vector3(BELL.x + 0.035, 3.9, z - 0.07), Vector3(BELL.x + 0.06, 3.96, z + 0.07), 0.004)
		for s in [-1.0, 1.0]:
			rod(iron, Vector3(BELL.x + s * 0.075, 3.84, z), Vector3(BELL.x + s * 0.075, 3.93, z), 0.01, 6)      # the bolts

## the bell under its headstock: a bronze bell's section turned round, the crown bolted up with iron straps, the gudgeons
## (pins) through the headstock's ends into the bearings, a lever for the rope, the clapper on its staple inside
func _bell() -> void:
	bell_node = own_node("tower_bell", func() -> void:
		var lip := 2.75
		var prof := PackedVector2Array([Vector2(0.0, 0.88), Vector2(0.34, 0.85), Vector2(0.39, 0.78), Vector2(0.41, 0.6),
			Vector2(0.46, 0.4), Vector2(0.55, 0.2), Vector2(0.6, 0.05), Vector2(0.605, 0.0), Vector2(0.665, 0.0),
			Vector2(0.675, 0.06), Vector2(0.62, 0.17), Vector2(0.54, 0.3), Vector2(0.49, 0.42), Vector2(0.455, 0.6),
			Vector2(0.44, 0.76), Vector2(0.41, 0.86), Vector2(0.3, 0.92), Vector2(0.0, 0.935)])
		turned(bronze, prof, Vector3(BELL.x, lip, BELL.z), 48)
		for y in [0.1, 0.13, 0.7]:      # the moulded wires cast round it
			ring(bronze, Vector3(BELL.x, lip + y, BELL.z), _bell_r(y) + 0.004, 0.007, Basis.IDENTITY, 48)
		var top := lip + 0.935
		span(oak_beam, Vector3(BELL.x - 0.12, top, 1.75), Vector3(BELL.x + 0.12, BELL.y + 0.03, 2.75), 0.012)      # the headstock
		for z in [1.75 - 0.2, 2.75]:
			rod(iron, Vector3(BELL.x, BELL.y, z), Vector3(BELL.x, BELL.y, z + 0.2), 0.03, 10)      # the gudgeons
		for z in [BELL.z - 0.22, BELL.z + 0.22]:      # straps from the crown up over the headstock
			span(iron, Vector3(BELL.x - 0.135, top - 0.06, z - 0.025), Vector3(BELL.x - 0.12, BELL.y + 0.045, z + 0.025), 0.002)
			span(iron, Vector3(BELL.x + 0.12, top - 0.06, z - 0.025), Vector3(BELL.x + 0.135, BELL.y + 0.045, z + 0.025), 0.002)
			span(iron, Vector3(BELL.x - 0.135, BELL.y + 0.03, z - 0.025), Vector3(BELL.x + 0.135, BELL.y + 0.045, z + 0.025), 0.002)
		turned(bronze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.05), Vector2(0.0, 0.06)]), Vector3(BELL.x, top - 0.005, BELL.z), 24)
		obeam(iron, Transform3D.IDENTITY, Vector3(BELL.x + 0.12, 3.78, BELL.z), LEVER, 0.04, 0.02)      # the lever
		ring(iron, LEVER + Vector3(0.0, -0.02, 0.0), 0.025, 0.006, Basis.IDENTITY)
	)
	bell_node.position = BELL
	for c in bell_node.get_children():
		c.position = -BELL
	clap_node = own_node("tower_clapper", func() -> void:
		var p := Vector3(BELL.x, 3.6, BELL.z)
		rod(iron, p, p + Vector3(0.0, -0.72, 0.0), 0.016, 8)
		turned(iron, PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.045, -0.045), Vector2(0.062, 0.0), Vector2(0.045, 0.05), Vector2(0.0, 0.065)]), p + Vector3(0.0, -0.68, 0.0), 16)
		rod(iron, p + Vector3(0.0, -0.74, 0.0), p + Vector3(0.0, -0.86, 0.0), 0.014, 8)      # the flight
		ring(iron, p, 0.03, 0.008, Basis(Vector3(1, 0, 0), PI / 2.0))      # its eye on the staple
	)
	_pivot_at(clap_node, Vector3(BELL.x, 3.6, BELL.z))
	clap_node.reparent(bell_node)
	rope_node = own_node("tower_rope", func() -> void:
		var e := LEVER + Vector3(0.0, -0.05, 0.0)
		var hemp := cloth_of("linen", Color("b8a47a"), 0.1)
		rod(hemp, e, Vector3(e.x, 1.62, e.z), 0.013, 8)
		var stripes := [Color("a83a2a"), Color("e8e0cc"), Color("2a3a6a")]
		var y := 1.62
		var k := 0
		while y > 1.06:      # the sally: wool woven round the rope in bands, for the hands
			var c: Color = stripes[k % 3]
			turned(cloth_of("wool_rug", c, 0.1), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.036, 0.04), Vector2(0.032, 0.08), Vector2(0.0, 0.08)]), Vector3(e.x, y - 0.08, e.z), 12)
			y -= 0.08
			k += 1
		rod(hemp, Vector3(e.x, 1.06, e.z), Vector3(e.x, 0.5, e.z), 0.013, 8)
		turned(hemp, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.01), Vector2(0.022, 0.05), Vector2(0.0, 0.06)]), Vector3(e.x, 0.46, e.z), 8)      # the whipped tail
	)
	_pivot_at(rope_node, LEVER)

func _bell_r(y: float) -> float:
	var pts := [[0.0, 0.665], [0.06, 0.675], [0.17, 0.62], [0.3, 0.54], [0.42, 0.49], [0.6, 0.455], [0.76, 0.44], [0.86, 0.41]]
	for i in pts.size() - 1:
		if y <= pts[i + 1][0]:
			return lerpf(pts[i][1], pts[i + 1][1], (y - pts[i][0]) / (pts[i + 1][0] - pts[i][0]))
	return 0.41

## a node made by own_node holds its meshes in room coordinates; move its origin to p (so it turns about p)
func _pivot_at(n: Node3D, p: Vector3) -> void:
	n.position = p
	for c in n.get_children():
		c.position = -p

## the turret clock against the north wall
func _clock() -> void:
	var I := Transform3D.IDENTITY
	# the oak bed: two sleepers and boards across them
	for z in [0.18, 0.68]:
		span(oak_beam, Vector3(1.4, 0.0, z), Vector3(3.1, 0.14, z + 0.14), 0.012)
	span(oak_dark, Vector3(1.42, 0.14, 0.16), Vector3(3.08, 0.2, 0.84), 0.008)
	# the birdcage: four posts with finials, bars round the top and the foot, straps that carry the bearings
	for x in [1.48, 3.02]:
		for z in [0.24, 0.76]:
			span(green, Vector3(x - 0.018, 0.2, z - 0.018), Vector3(x + 0.018, 1.6, z + 0.018), 0.004)
			turned(green, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.02), Vector2(0.018, 0.04), Vector2(0.0, 0.045)]), Vector3(x, 0.2, z), 12)
			turned(green, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.012, 0.03), Vector2(0.024, 0.06), Vector2(0.0, 0.09)]), Vector3(x, 1.6, z), 12)
	for y in [0.21, 1.58]:
		for z in [0.24, 0.76]:
			span(green, Vector3(1.47, y - 0.02, z - 0.012), Vector3(3.03, y + 0.02, z + 0.012), 0.003)
		for x in [1.48, 3.02]:
			span(green, Vector3(x - 0.012, y - 0.02, 0.24), Vector3(x + 0.012, y + 0.02, 0.76), 0.003)
	for x in [A.x, B.x, C.x]:
		for z in [0.24, 0.76]:
			span(green, Vector3(x - 0.02, 0.21, z - 0.008), Vector3(x + 0.02, 1.58, z + 0.008), 0.002)
	for p in [A, B, C, D]:      # brass bushes where the arbors run in the straps
		for z in [0.24, 0.76]:
			oturn(brass, I, PackedVector2Array([Vector2(0.0, -0.012), Vector2(0.022, -0.012), Vector2(0.022, 0.012), Vector2(0.0, 0.012)]), Vector3(p.x, p.y, z), 12, Basis(Vector3(1, 0, 0), PI / 2.0))
	# the barrel on the great arbor, its cord wound round it (still: the barrel only turns one way, a tooth an hour)
	var drum := Vector3(A.x, A.y, 0.0)
	oturn(oak, I, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.085, 0.26), Vector2(0.0, 0.26)]), Vector3(A.x, A.y, 0.3), 24, Basis(Vector3(1, 0, 0), PI / 2.0))
	for z in [0.3, 0.56]:
		oturn(green, I, PackedVector2Array([Vector2(0.0, -0.006), Vector2(0.12, -0.006), Vector2(0.12, 0.006), Vector2(0.0, 0.006)]), Vector3(A.x, A.y, z), 32, Basis(Vector3(1, 0, 0), PI / 2.0))
	var hemp := cloth_of("linen", Color("b8a47a"), 0.1)
	for k in 9:
		ring(hemp, Vector3(A.x, A.y, 0.33 + k * 0.016), 0.091, 0.007, Basis(Vector3(1, 0, 0), PI / 2.0), 32)
	# the trains: each wheel and the pinion it drives, phased so tooth meets gap where they touch
	var p_ab := atan2(B.y - A.y, B.x - A.x)
	var p_bc := atan2(C.y - B.y, C.x - B.x)
	var ga := own_node("clock_great", func() -> void:
		spoked_wheel(brass, I, Vector3(A.x, A.y, 0.62), 0.3, 48, 0.012, 4, p_ab - 0.5 * TAU / 48.0)
		rod(iron, Vector3(A.x, A.y, 0.2), Vector3(A.x, A.y, 0.86), 0.012, 10)
		_square(Vector3(A.x, A.y, 0.86))      # the winding square on the arbor's end
	)
	_pivot_at(ga, drum)
	gears.append([ga, 1.0 / 24.0])
	var gb := own_node("clock_second", func() -> void:
		pinion(iron, I, Vector3(B.x, B.y, 0.62), 0.05, 8, 0.03, p_ab + PI)
		spoked_wheel(brass, I, Vector3(B.x, B.y, 0.45), 0.2, 32, 0.01, 4, p_bc - 0.5 * TAU / 32.0)
		rod(iron, Vector3(B.x, B.y, 0.22), Vector3(B.x, B.y, 0.78), 0.009, 8)
	)
	_pivot_at(gb, Vector3(B.x, B.y, 0.0))
	gears.append([gb, -1.0 / 4.0])
	var gc := own_node("clock_escape", func() -> void:
		pinion(iron, I, Vector3(C.x, C.y, 0.45), 0.05, 8, 0.03, p_bc + PI)
		spoked_wheel(brass, I, Vector3(C.x, C.y, 0.3), 0.11, 24, 0.008, 4, 0.0, [[0.0, 0.0], [0.15, 0.0], [0.25, 1.0], [0.95, 0.0]])      # saw teeth, the steep face leading as it turns
		rod(iron, Vector3(C.x, C.y, 0.22), Vector3(C.x, C.y, 0.78), 0.008, 8)
	)
	_pivot_at(gc, Vector3(C.x, C.y, 0.0))
	gears.append([gc, 1.0])
	# the anchor and the pendulum on one arbor: they rock as one
	pend_node = own_node("clock_pend", func() -> void:
		rod(iron, Vector3(D.x, D.y, 0.22), Vector3(D.x, D.y, 0.88), 0.009, 8)
		# the anchor: two arms from the arbor straddling the top of the escape wheel, its pallets on the wheel's tips 45
		# degrees either side of the top (0.175 from the arbor, 28.8 degrees off the vertical); a short bow ties the arms
		# together by the arbor, clear of the teeth
		var reach := 0.175
		var spread := deg_to_rad(28.8)
		var bow := []
		for k in 7:
			var a := -spread + 2.0 * spread * k / 6.0
			bow.append(Vector3(D.x + sin(a) * 0.07, D.y - cos(a) * 0.07, 0.3))
		rib(iron, bow, 0.014, 0.012, 0.002)
		for s in [-1.0, 1.0]:
			var a: float = spread * s
			rib(iron, [Vector3(D.x, D.y, 0.3), Vector3(D.x + sin(a) * (reach - 0.016), D.y - cos(a) * (reach - 0.016), 0.3)], 0.014, 0.012, 0.002)
			obox(brass, Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(D.x + sin(a) * reach, D.y - cos(a) * reach, 0.3)), Vector3.ZERO, Vector3(0.012, 0.028, 0.014), 0.002)      # the pallets, on the teeth
		oturn(brass, I, PackedVector2Array([Vector2(0.0, -0.01), Vector2(0.03, -0.01), Vector2(0.03, 0.01), Vector2(0.0, 0.01)]), Vector3(D.x, D.y, 0.3), 16, Basis(Vector3(1, 0, 0), PI / 2.0))
		span(brass, Vector3(D.x - 0.025, D.y - 0.04, 0.85), Vector3(D.x + 0.025, D.y + 0.03, 0.875), 0.003)      # the suspension cock
		span(iron, Vector3(D.x - 0.006, 0.36, 0.858), Vector3(D.x + 0.006, D.y - 0.03, 0.87), 0.002)      # the rod
		turned(brass, PackedVector2Array([Vector2(0.0, -0.022), Vector2(0.08, -0.016), Vector2(0.095, 0.0), Vector2(0.08, 0.016), Vector2(0.0, 0.022)]), Vector3(D.x, 0.34, 0.866), 32, Basis(Vector3(1, 0, 0), PI / 2.0))      # the bob, a lens
		rod(brass, Vector3(D.x, 0.25, 0.866), Vector3(D.x, 0.3, 0.866), 0.006, 8)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.012, 0.012), Vector2(0.0, 0.014)]), Vector3(D.x, 0.244, 0.866), 12)      # the rating nut
	)
	_pivot_at(pend_node, Vector3(D.x, D.y, 0.0))
	# the setting dial on the front, its hands on the castle's own time
	var dc := Vector3(2.8, 1.3, 0.8)
	span(green, Vector3(dc.x - 0.012, dc.y, 0.765), Vector3(dc.x + 0.012, 1.58, 0.78), 0.002)
	oturn(Kit.flat(Color("ece4d2"), 0.35), I, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.09, 0.006), Vector2(0.0, 0.008)]), dc + Vector3(0, 0, -0.012), 40, Basis(Vector3(1, 0, 0), PI / 2.0))
	ring(brass, dc + Vector3(0, 0, -0.004), 0.093, 0.006, Basis(Vector3(1, 0, 0), PI / 2.0), 40)
	for k in 12:
		var a := TAU * k / 12.0
		obox(iron_dark(), Transform3D(Basis(Vector3(0, 0, 1), -a), dc + Vector3(sin(a), cos(a), 0.0) * 0.075), Vector3.ZERO, Vector3(0.004, 0.016 if k % 3 else 0.022, 0.002), 0.0)
	for k in 2:
		var len_ := 0.05 if k == 0 else 0.075
		var hn := own_node("clock_hand%d" % k, func() -> void:
			obox(iron_dark(), Transform3D.IDENTITY, dc + Vector3(0.0, len_ / 2.0 - 0.012, 0.004 + k * 0.004), Vector3(0.006 - k * 0.002, len_, 0.002), 0.0)
		)
		_pivot_at(hn, dc)
		hands.append(hn)
	oturn(brass, I, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.0, 0.006)]), dc + Vector3(0, 0, 0.012), 10, Basis(Vector3(1, 0, 0), PI / 2.0))
	block_rect(2.25, 0.5, 1.75, 0.8)

## a winding square on an arbor's end (the crank goes on it)
func _square(p: Vector3) -> void:
	span(iron, p + Vector3(-0.012, -0.012, -0.01), p + Vector3(0.012, 0.012, 0.03), 0.002)

## the going weight: its cord from the barrel up to a pulley under the joist, along to a second, down to the weight
func _weight() -> void:
	var hemp := cloth_of("linen", Color("b8a47a"), 0.1)
	var z := 0.43
	var p1 := Vector3(A.x - 0.091 - 0.062, 4.18, z)      # the cord comes up on its east side
	var p2 := Vector3(0.95, 4.18, z)
	for p in [p1, p2]:      # cast pulleys in forked hangers from the joist
		turned(iron, PackedVector2Array([Vector2(0.0, -0.014), Vector2(0.07, -0.014), Vector2(0.06, 0.0), Vector2(0.07, 0.014), Vector2(0.0, 0.014)]), p, 24, Basis(Vector3(1, 0, 0), PI / 2.0))
		for s in [-1.0, 1.0]:
			span(iron, p + Vector3(-0.012, 0.0, s * 0.022 - 0.004), p + Vector3(0.012, H - p.y - 0.04, s * 0.022 + 0.004), 0.001)
		span(iron, p + Vector3(-0.05, H - p.y - 0.06, -0.035), p + Vector3(0.05, H - p.y - 0.04, 0.035), 0.002)
		rod(iron, p + Vector3(0.0, 0.0, -0.03), p + Vector3(0.0, 0.0, 0.03), 0.008, 6)
	var lo := 1.62      # the weight's top
	cord(hemp, [Vector3(A.x - 0.091, A.y, z), Vector3(A.x - 0.091, p1.y, z)], 0.006)
	cord(hemp, [Vector3(p1.x + 0.0, p1.y + 0.062, z), Vector3(p2.x, p2.y + 0.062, z)], 0.006)
	cord(hemp, [Vector3(p2.x - 0.062, p2.y, z), Vector3(p2.x - 0.062, lo + 0.08, z)], 0.006)
	var wc := Vector3(p2.x - 0.062, lo, z)
	ring(iron, wc + Vector3(0.0, 0.07, 0.0), 0.02, 0.005, Basis(Vector3(0, 1, 0), PI / 2.0) * Basis(Vector3(1, 0, 0), PI / 2.0))
	turned(iron, PackedVector2Array([Vector2(0.0, -0.4), Vector2(0.075, -0.4), Vector2(0.085, -0.38), Vector2(0.085, -0.04), Vector2(0.06, 0.02), Vector2(0.012, 0.05), Vector2(0.0, 0.05)]), wc, 24)
	for y in [-0.3, -0.2, -0.1]:      # the weight is a stack of cast cakes
		ring(iron, wc + Vector3(0.0, y, 0.0), 0.086, 0.004, Basis.IDENTITY, 24)

## the winding bench by the south wall: a heavy oak bench, seat 50 cm up, splayed legs, a stretcher
func _bench() -> void:
	var x0 := 3.35
	var x1 := 4.4
	var z0 := 3.28
	var z1 := 3.92
	span(oak, Vector3(x0, 0.45, z0), Vector3(x1, 0.5, z1), 0.01)
	for x in [x0 + 0.1, x1 - 0.1]:
		for z in [z0 + 0.1, z1 - 0.1]:
			var sx := -1.0 if x < (x0 + x1) / 2.0 else 1.0
			var sz := -1.0 if z < (z0 + z1) / 2.0 else 1.0
			beam(oak, Vector3(x, 0.45, z), Vector3(x + sx * 0.05, 0.0, z + sz * 0.04), 0.05, 0.006)
	beam(oak_dark, Vector3(x0 + 0.13, 0.16, (z0 + z1) / 2.0), Vector3(x1 - 0.13, 0.16, (z0 + z1) / 2.0), 0.04, 0.005)
	for x in [x0 + 0.1, x1 - 0.1]:
		beam(oak_dark, Vector3(x, 0.2, z0 + 0.12), Vector3(x, 0.2, z1 - 0.12), 0.035, 0.005)
	block_rect((x0 + x1) / 2.0, (z0 + z1) / 2.0, x1 - x0, z1 - z0)

## an oak chest bound with iron in the south-west corner (the jug stands on its lid)
func _chest() -> void:
	var x0 := 0.97
	var x1 := 1.63
	var z0 := 3.78
	var z1 := 4.3
	span(oak, Vector3(x0, 0.03, z0), Vector3(x1, 0.34, z1), 0.01)
	span(oak_dark, Vector3(x0 - 0.01, 0.34, z0 - 0.01), Vector3(x1 + 0.01, 0.405, z1 + 0.01), 0.012)      # the lid
	for x in [x0 + 0.02, x1 - 0.06]:
		span(oak_dark, Vector3(x, 0.0, z0 - 0.005), Vector3(x + 0.04, 0.06, z1 + 0.005), 0.004)      # the feet
	for x in [x0 + 0.1, x1 - 0.12]:      # iron straps over the lid and down the front
		span(iron_dark(), Vector3(x, 0.03, z0 - 0.016), Vector3(x + 0.03, 0.39, z0 - 0.008), 0.002)
		span(iron_dark(), Vector3(x, 0.405, z0 - 0.016), Vector3(x + 0.03, 0.41, z1 + 0.016), 0.002)
	span(iron_dark(), Vector3((x0 + x1) / 2.0 - 0.03, 0.26, z0 - 0.02), Vector3((x0 + x1) / 2.0 + 0.03, 0.33, z0 - 0.008), 0.003)      # the lock
	for x in [x0 - 0.012, x1 + 0.012]:
		ring(iron, Vector3(x, 0.24, (z0 + z1) / 2.0), 0.035, 0.006, Basis(Vector3(0, 0, 1), PI / 2.0))      # the handles
	block_rect((x0 + x1) / 2.0, (z0 + z1) / 2.0, x1 - x0, z1 - z0)

## a coil of spare bell rope on the floor: a flat spiral of turns and a second, smaller, on top
func _rope_coil(c: Vector3) -> void:
	var hemp := cloth_of("linen", Color("b8a47a"), 0.1)
	for layer in 3:
		var pts := []
		var turns := 4.0 - layer
		var n := int(turns * 24)
		for i in n + 1:
			var a: float = TAU * i / 24.0 + layer * 1.3
			var r := 0.08 + 0.12 * float(i) / n - layer * 0.02
			pts.append(c + Vector3(cos(a) * r, 0.015 + layer * 0.026 + 0.004 * sin(a * 3.0), sin(a) * r))
		cord(hemp, pts, 0.014, 8)

func _process(delta: float) -> void:
	super._process(delta)
	if bell_node == null:
		return
	# the bell stirs on its gudgeons; its clapper lags it; the rope rises and falls with the lever's end
	var th := sin(t * 0.7 + 1.3) * 0.05
	bell_node.transform = Transform3D(Basis(Vector3(0, 0, 1), th), BELL)
	var lag := sin(t * 0.7 + 0.6) * 0.05
	clap_node.transform = Transform3D(Basis(Vector3(0, 0, 1), (lag - th) * 1.4), Vector3(BELL.x, 3.6, BELL.z) - BELL)
	rope_node.position = BELL + Basis(Vector3(0, 0, 1), th) * (LEVER - BELL)
	# the pendulum, and the escape wheel let on half a tooth at the end of each swing; the trains follow it
	var ph := t * pend_w
	pend_node.transform = Transform3D(Basis(Vector3(0, 0, 1), sin(ph) * SWING), Vector3(D.x, D.y, 0.0))
	var u := ph / PI + 0.5
	var k: float = floor(u)
	var e: float = -(k + smoothstep(0.0, 0.12, u - k)) * PI / 24.0
	for g in gears:
		var n: Node3D = g[0]
		n.rotation.z = e * float(g[1])
	var h := hour()
	hands[0].rotation.z = -TAU * fmod(h, 12.0) / 12.0
	hands[1].rotation.z = -TAU * fmod(h, 1.0)
