extends RefCounted
## The circle room's small fireplace (raised on the old bay's sill) and the kitchen's tall bookcase, made properly
## (Forest, 11 Dec 2026: "the fireplace is still so rudimentary, including the things on top of it. So is that
## bookshelf on the upper floor"). bubble_kitchen.gd calls hearth() from _downstairs and bookcase() from _dress, in
## place of its boxes and the borrowed display shelves; -- --nofine gives the old ones back, to compare.
##
## The hearth: a raised hearth of dressed sandstone with a limestone slab and a floor hearthstone, a chimneypiece of
## two panelled pilasters on bases with carved consoles, a frieze with a centre tablet and rosette, a limestone mantel
## shelf on a bed moulding; inside, a firebox of sooty herringbone brick with splayed cheeks, a cast iron fireback,
## iron firedogs with brass finials, split logs and a bed of embers; a brass fender, and a fire-iron stand. On the
## mantel: a bracket clock, a pair of brass candlesticks with lit candles, books between a bookend, a stack with an
## hourglass, and a little stoneware jar.
##
## The bookcase: a carcass of dark oak on a plinth with a toe-kick, fluted pilaster stiles, shelves with lipped fronts,
## a panelled back, a stepped cornice; books of real proportions (covers, page block, raised bands, gilt titles: one
## mesh, see book_mesh(), drawn many at once by bubble_kitchen._shelve), some leaning, some lying in stacks, bookends,
## and a few curios, lit by a brass picture lamp on its top.
## Everything is in the frame `t` the caller gives: x across, y up from the floor, z out from the room's middle.

const Kit := preload("res://scripts/fine_kit.gd")

# ---------------------------------------------------------------- the hearth
const SILL := 0.42                   # the old bay's sill the fire stands on
const FRONT := 2.34                  # the chimneypiece's face
const BACK := 2.7                    # the firebox's back
const OPEN_HALF := 0.36              # half the fire opening
const SHELF_Y := 1.21               # the mantel shelf's top: the old one's, where the room's baked spots expect it
const OPEN_TOP := SHELF_Y - 0.045 - 0.047 - 0.15      # the opening's head: under the shelf, its bed mouldings and the frieze

static func hearth(parent: Node3D, t: Transform3D) -> Node3D:
	var g := Node3D.new()
	g.name = "Hearth"
	parent.add_child(g)
	g.global_transform = t
	var stone := Kit.pbr("dressed_stone", Color(0.97, 0.94, 0.88), 0.35, 0.3, 0.0, 0.85)
	var stone_lo := Kit.pbr("dressed_stone", Color(0.86, 0.82, 0.76), 0.35, 0.4, 0.0, 0.9)
	var slab := Kit.pbr("marble_01", Color(0.92, 0.9, 0.86), 1.6, 0.6, 0.0, 0.55)
	var brick := Kit.pbr("herringbone_brick", Color(0.78, 0.66, 0.6), 0.55, 1.0, 0.0, 1.0)
	var soot := Kit.pbr("herringbone_brick", Color(0.32, 0.27, 0.25), 0.55, 1.0, 0.0, 1.0)
	var iron := Kit.pbr("cast_iron", Color(0.55, 0.55, 0.55), 0.4, 1.0, 0.1, 0.7)
	var brass := Kit.pbr("brass_aged", Color(1, 0.92, 0.75), 0.3, 0.5, 0.55, 0.38)
	var floor_y := SILL + 0.02
	# the raised hearth: two courses of ashlar across the sill's front, a limestone slab over it, a hearthstone below
	for course in 2:
		var y0 := course * 0.195
		var n := 4 if course == 0 else 5
		var w := 1.72 / (4.0 if course == 0 else 4.5)
		var x := -0.86
		for i in n:
			var bw := w if (course == 0 or (i > 0 and i < n - 1)) else w * 0.5
			Kit.put(g, Kit.block(Vector3(bw - 0.008, 0.187, 0.13), 0.012), stone_lo, Vector3(x + bw / 2.0, y0 + 0.0975, 2.205))
			x += bw
	Kit.put(g, Kit.block(Vector3(1.8, 0.05, 0.66), 0.012), slab, Vector3(0, SILL - 0.005, 2.39), "hearth slab")
	Kit.put(g, Kit.block(Vector3(1.66, 0.035, 0.62), 0.01), slab, Vector3(0, 0.0175, 1.95), "hearthstone")
	# the firebox: a sooty brick floor, splayed cheeks and a back of herringbone brick, a soot-black throat over them
	Kit.put(g, Kit.block(Vector3(OPEN_HALF * 2.0, 0.012, BACK - FRONT), 0.002), soot, Vector3(0, floor_y + 0.006, (FRONT + BACK) / 2.0))
	var back_half := 0.25
	Kit.put(g, Kit.block(Vector3(back_half * 2.0, OPEN_TOP - floor_y, 0.03), 0.003), soot, Vector3(0, (OPEN_TOP + floor_y) / 2.0, BACK + 0.012), "fire back")
	for s in [-1.0, 1.0]:
		var a := Vector3(s * OPEN_HALF, 0, FRONT + 0.03)
		var b := Vector3(s * back_half, 0, BACK)
		var mid := (a + b) / 2.0
		var cheek := Kit.put(g, Kit.block(Vector3(0.03, OPEN_TOP - floor_y, a.distance_to(b)), 0.003), brick, Vector3(mid.x + s * 0.015, (OPEN_TOP + floor_y) / 2.0, mid.z), "fire cheek")
		cheek.rotation.y = atan2(b.x - a.x, b.z - a.z)
	Kit.put(g, Kit.block(Vector3(OPEN_HALF * 2.0, 0.02, BACK - FRONT - 0.06), 0.0), Kit.flat(Color(0.03, 0.025, 0.02), 1.0), Vector3(0, OPEN_TOP + 0.012, (FRONT + 0.06 + BACK) / 2.0), "throat")
	# the cast iron fireback: an arched plate with a raised border and a sun in the middle
	var plate := PackedVector2Array([Vector2(-0.2, floor_y + 0.01), Vector2(0.2, floor_y + 0.01)])
	for k in 13:
		var an := PI * k / 12.0
		plate.append(Vector2(cos(an) * 0.2, floor_y + 0.3 + sin(an) * 0.2))
	Kit.put(g, Kit.prism(plate, BACK - 0.012, BACK - 0.035, 0.008), iron, Vector3.ZERO, "fireback")
	var sun := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0.0), Vector2(0.06, 0.012), Vector2(0.03, 0.02), Vector2(0, 0.022)]), 12), iron, Vector3(0, floor_y + 0.32, BACK - 0.035))
	sun.rotation.x = -PI / 2.0
	# firedogs: a bar on two feet, an upright at the front with a brass ball on top
	for s in [-1.0, 1.0]:
		var x = s * 0.17
		Kit.put(g, Kit.block(Vector3(0.025, 0.025, 0.3), 0.004), iron, Vector3(x, floor_y + 0.07, 2.52))
		for z in [2.4, 2.64]:
			Kit.put(g, Kit.block(Vector3(0.05, 0.07, 0.02), 0.004), iron, Vector3(x, floor_y + 0.035, z))
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.03, 0.01), Vector2(0.012, 0.03), Vector2(0.012, 0.15), Vector2(0.02, 0.17), Vector2(0.012, 0.19), Vector2(0.0, 0.19)]), 12), iron, Vector3(x, floor_y, 2.39))
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.006), Vector2(0.024, 0.022), Vector2(0.018, 0.036), Vector2(0.0, 0.042)]), 14), brass, Vector3(x, floor_y + 0.19, 2.39))
	# the logs: split oak across the firedogs, their cut ends charred, and the embers glowing under them
	var bark := Kit.pbr("rough_pine_door", Color(0.24, 0.17, 0.13), 0.25, 1.0, 0.0, 1.0)
	var char_ := Kit.flat(Color(0.05, 0.035, 0.03), 0.95)
	var logs := [[Vector3(0.0, floor_y + 0.12, 2.47), 0.052, 0.56, 0.08], [Vector3(0.02, floor_y + 0.125, 2.6), 0.058, 0.6, -0.06], [Vector3(-0.03, floor_y + 0.215, 2.64), 0.045, 0.5, 0.15]]      # the top log rides on the back one, behind the flames
	for l in logs:
		var r: float = l[1]
		var half: float = l[2] / 2.0
		var prof := PackedVector2Array()
		for k in 7:
			var y = -half + l[2] * k / 6.0
			prof.append(Vector2(r * (1.0 + 0.06 * sin(k * 2.1)), y))
		var lg := Kit.put(g, Kit.lathe(prof, 10), bark, l[0])
		lg.rotation = Vector3(0, l[3], PI / 2.0)
		for s in [-1.0, 1.0]:
			var cap := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(r * 0.98, 0), Vector2(r * 0.6, 0.004), Vector2(0, 0.005)]), 10), char_, Vector3.ZERO)
			cap.reparent(lg, false)
			cap.position = Vector3(0, s * (half + 0.001), 0)
			cap.rotation.x = 0.0 if s > 0 else PI
	var ember := Kit.flat(Color(0.75, 0.2, 0.04), 0.9, 0.0, 1.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 135
	for i in 18:
		var e := Kit.put(g, Kit.block(Vector3(rng.randf_range(0.02, 0.045), rng.randf_range(0.012, 0.022), rng.randf_range(0.02, 0.04)), 0.005),
			ember if i % 2 == 0 else char_, Vector3(rng.randf_range(-0.2, 0.2), floor_y + 0.016, rng.randf_range(2.42, 2.64)), "ember")
		e.rotation.y = rng.randf() * TAU
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the chimneypiece: on each side a base, a pilaster with a sunk panel, and a carved console under the shelf
	var base_h := 0.12
	var shaft_top := OPEN_TOP
	var pil_w := 0.17
	for s in [-1.0, 1.0]:
		var x = s * (OPEN_HALF + pil_w / 2.0)
		Kit.put(g, Kit.block(Vector3(pil_w + 0.04, base_h, 0.2), 0.012), stone, Vector3(x, SILL + base_h / 2.0, FRONT + 0.08), "jamb base")
		Kit.put(g, Kit.block(Vector3(pil_w + 0.02, 0.025, 0.185), 0.008), stone, Vector3(x, SILL + base_h + 0.0125, FRONT + 0.085))
		var y0 := SILL + base_h + 0.025
		var h := shaft_top - y0
		Kit.put(g, Kit.block(Vector3(pil_w - 0.06, h - 0.07, 0.15), 0.004), stone_lo, Vector3(x, y0 + h / 2.0, FRONT + 0.088), "jamb panel")
		for sx in [-1.0, 1.0]:      # the stiles
			Kit.put(g, Kit.block(Vector3(0.032, h, 0.17), 0.007), stone, Vector3(x + sx * (pil_w / 2.0 - 0.016), y0 + h / 2.0, FRONT + 0.085))
		for y in [y0 + 0.018, shaft_top - 0.018]:      # the rails
			Kit.put(g, Kit.block(Vector3(pil_w, 0.036, 0.17), 0.007), stone, Vector3(x, y, FRONT + 0.085))
		# the console: a scroll-ish block, narrow at its foot, broad under the shelf, with a rosette on its face
		Kit.put(g, Kit.block(Vector3(pil_w - 0.03, 0.06, 0.19), 0.012), stone, Vector3(x, shaft_top + 0.03, FRONT + 0.075))
		Kit.put(g, Kit.block(Vector3(pil_w + 0.01, 0.09, 0.22), 0.016), stone, Vector3(x, shaft_top + 0.105, FRONT + 0.06), "console")
		var ros := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.008), Vector2(0.028, 0.016), Vector2(0.012, 0.021), Vector2(0, 0.022)]), 12), stone, Vector3(x, shaft_top + 0.105, FRONT - 0.05))
		ros.rotation.x = -PI / 2.0
	# the frieze between the consoles, a raised tablet in its middle with a rosette, and the shelf on its bed moulding
	Kit.put(g, Kit.block(Vector3(OPEN_HALF * 2.0, 0.15, 0.16), 0.01), stone, Vector3(0, shaft_top + 0.075, FRONT + 0.085), "frieze")
	Kit.put(g, Kit.block(Vector3(0.24, 0.1, 0.03), 0.008), stone, Vector3(0, shaft_top + 0.08, FRONT - 0.005), "tablet")
	var tab := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.007), Vector2(0.024, 0.014), Vector2(0, 0.017)]), 12), stone, Vector3(0, shaft_top + 0.08, FRONT - 0.02))
	tab.rotation.x = -PI / 2.0
	var top := shaft_top + 0.15
	var span := (OPEN_HALF + pil_w) * 2.0
	Kit.put(g, Kit.block(Vector3(span + 0.04, 0.025, 0.24), 0.008), stone, Vector3(0, top + 0.0125, FRONT + 0.06), "bed mould")
	Kit.put(g, Kit.block(Vector3(span + 0.1, 0.022, 0.27), 0.008), stone, Vector3(0, top + 0.036, FRONT + 0.055))
	Kit.put(g, Kit.block(Vector3(span + 0.16, SHELF_Y - top - 0.047, 0.32), 0.014), slab, Vector3(0, (SHELF_Y + top + 0.047) / 2.0, FRONT + 0.05), "mantel shelf")
	# a brass fender along the raised hearth's front, turning back at its ends
	for z in [2.14]:
		_rail(g, Vector3(-0.7, SILL + 0.075, z), Vector3(0.7, SILL + 0.075, z), 0.012, brass)
		_rail(g, Vector3(-0.7, SILL + 0.03, z), Vector3(0.7, SILL + 0.03, z), 0.008, brass)
	for s in [-1.0, 1.0]:
		_rail(g, Vector3(s * 0.7, SILL + 0.075, 2.14), Vector3(s * 0.7, SILL + 0.075, FRONT - 0.01), 0.012, brass)
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.0), Vector2(0.02, 0.015), Vector2(0.01, 0.03), Vector2(0.012, 0.07), Vector2(0.022, 0.085), Vector2(0, 0.1)]), 12), brass, Vector3(s * 0.7, SILL, 2.14))
	# the fire irons on their stand, on the floor to the left of the raised hearth
	var stand := Vector3(-0.66, 0.035, 1.9)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.085, 0.012), Vector2(0.05, 0.03), Vector2(0.012, 0.04), Vector2(0.012, 0.62), Vector2(0.03, 0.64), Vector2(0.012, 0.66), Vector2(0.02, 0.7), Vector2(0, 0.72)]), 14), iron, stand)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.066, 0.006), Vector2(0.06, 0.012), Vector2(0.054, 0.006)]), 16), iron, stand + Vector3(0, 0.6, 0))
	for k in 3:
		var an := TAU * k / 3.0 + 0.4
		var hang := stand + Vector3(cos(an) * 0.06, 0.6, sin(an) * 0.06)
		_rail(g, hang + Vector3(0, -0.52, 0), hang + Vector3(0, 0.04, 0), 0.006, iron)
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0.0), Vector2(0.014, 0.03), Vector2(0.01, 0.06), Vector2(0, 0.065)]), 8), brass, hang + Vector3(0, 0.04, 0))
		match k:
			0: Kit.put(g, Kit.block(Vector3(0.07, 0.09, 0.012), 0.004), iron, hang + Vector3(0, -0.56, 0))       # the shovel
			1: Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.025, 0.01), Vector2(0.03, 0.07), Vector2(0.012, 0.1), Vector2(0, 0.1)]), 10), Kit.flat(Color(0.12, 0.09, 0.07), 1.0), hang + Vector3(0, -0.6, 0))      # the brush
			2: _rail(g, hang + Vector3(0, -0.56, 0), hang + Vector3(0.03, -0.6, 0), 0.006, iron)      # the poker's hook
	mantel(g, brass)
	return g

static func _rail(g: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 10
	c.rings = 1
	var i := Kit.put(g, c, m, (a + b) / 2.0)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD) if absf(y.dot(Vector3.FORWARD)) < 0.99 else y.cross(Vector3.RIGHT)
	x = x.normalized()
	i.basis = Basis(x, y, x.cross(y))

# ---------------------------------------------------------------- on the mantel
static func mantel(g: Node3D, brass: Material) -> void:
	var y := SHELF_Y
	var z := FRONT + 0.06
	var wax := Kit.flat(Color(0.95, 0.91, 0.8), 0.5)
	var flame := Kit.flat(Color(1.0, 0.72, 0.32), 0.5, 0.0, 6.0)
	var mahogany := Kit.pbr("dark_wood", Color(0.75, 0.55, 0.45), 0.3, 0.7, 0.0, 0.42)
	# the candlesticks: turned brass on a square-ish foot, a candle burnt a little down, its flame
	for s in [-1.0, 1.0]:
		var at := Vector3(s * 0.5, y, z)
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.008), Vector2(0.04, 0.02), Vector2(0.016, 0.035), Vector2(0.012, 0.06),
			Vector2(0.022, 0.075), Vector2(0.012, 0.09), Vector2(0.01, 0.16), Vector2(0.02, 0.175), Vector2(0.014, 0.185), Vector2(0.03, 0.195), Vector2(0.03, 0.2), Vector2(0.012, 0.2), Vector2(0, 0.2)]), 18), brass, at, "candlestick")
		var tall := 0.1 if s < 0 else 0.13
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.011, 0), Vector2(0.011, tall - 0.004), Vector2(0.008, tall), Vector2(0, tall)]), 12), wax, at + Vector3(0, 0.2, 0))
		var f := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.005, 0.006), Vector2(0.006, 0.014), Vector2(0.003, 0.026), Vector2(0, 0.034)]), 8), flame, at + Vector3(0, 0.2 + tall + 0.004, 0), "candle flame")
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the bracket clock in the middle: plinth, case, a domed top with a brass finial, a white dial in a brass bezel
	var cz := z + 0.02
	Kit.put(g, Kit.block(Vector3(0.2, 0.025, 0.11), 0.006), mahogany, Vector3(0, y + 0.0125, cz), "clock")
	Kit.put(g, Kit.block(Vector3(0.17, 0.12, 0.09), 0.008), mahogany, Vector3(0, y + 0.085, cz))
	var dome := CylinderMesh.new()
	dome.top_radius = 0.075
	dome.bottom_radius = 0.075
	dome.height = 0.09
	dome.radial_segments = 20
	var dm := Kit.put(g, dome, mahogany, Vector3(0, y + 0.145, cz))
	dm.rotation.x = PI / 2.0
	dm.scale = Vector3(1, 1, 0.6)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.006, 0.015), Vector2(0.01, 0.025), Vector2(0, 0.04)]), 10), brass, Vector3(0, y + 0.188, cz))
	var bezel := TorusMesh.new()
	bezel.inner_radius = 0.046
	bezel.outer_radius = 0.054
	bezel.rings = 20
	var bz := Kit.put(g, bezel, brass, Vector3(0, y + 0.1, cz - 0.046))
	bz.rotation.x = PI / 2.0
	var face := CylinderMesh.new()
	face.top_radius = 0.047
	face.bottom_radius = 0.047
	face.height = 0.004
	face.radial_segments = 20
	var fc := Kit.put(g, face, Kit.flat(Color(0.94, 0.91, 0.84), 0.35), Vector3(0, y + 0.1, cz - 0.046))
	fc.rotation.x = PI / 2.0
	var ink := Kit.flat(Color(0.06, 0.05, 0.05), 0.5)
	for k in 12:      # the hour marks
		var an := TAU * k / 12.0
		var mark := Kit.put(g, Kit.block(Vector3(0.003, 0.008 if k % 3 == 0 else 0.005, 0.002), 0.0), ink, Vector3(sin(an) * 0.039, y + 0.1 + cos(an) * 0.039, cz - 0.049))
		mark.rotation.z = -an
	for h in [[0.026, 0.0035, -2.1], [0.037, 0.0025, 0.9]]:      # ten to four, or so
		var hand := Kit.put(g, Kit.block(Vector3(h[1], h[0], 0.0015), 0.0), ink, Vector3(0, y + 0.1, cz - 0.05))
		hand.rotation.z = h[2]
		hand.position += Vector3(-sin(h[2]) * h[0] / 2.0, cos(h[2]) * h[0] / 2.0, 0)
	for s in [-1.0, 1.0]:      # brass feet
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.008, 0.012), Vector2(0, 0.012)]), 8), brass, Vector3(s * 0.08, y - 0.0, cz - 0.04))
	# books on the left, upright against a brass bookend, the last leaning
	var bm := book_mesh()
	var inks := [Color("7a2e2a"), Color("2e4a3a"), Color("6b4a2a"), Color("3a3f5a"), Color("8a6a3a")]
	var x := -0.38
	for i in 5:
		var w = [0.032, 0.026, 0.04, 0.03, 0.028][i]
		var h = [0.21, 0.19, 0.23, 0.2, 0.18][i]
		var b := _book(g, bm, Vector3(w, h, 0.15), inks[i], Vector3(x + w / 2.0, y + h / 2.0, z + 0.01))
		if i == 4:
			b.rotation.z = -0.32
			b.position += Vector3(0.028, -0.006, 0)
		x += w + 0.002
	Kit.put(g, Kit.block(Vector3(0.006, 0.13, 0.09), 0.002), brass, Vector3(-0.385, y + 0.065, z + 0.01))
	Kit.put(g, Kit.block(Vector3(0.05, 0.004, 0.09), 0.001), brass, Vector3(-0.36, y + 0.002, z + 0.01))
	# on the right: three books lying flat, an hourglass on them
	var stack_y := y
	for i in 3:
		var sz = [Vector3(0.2, 0.034, 0.15), Vector3(0.18, 0.028, 0.13), Vector3(0.165, 0.03, 0.12)][i]
		var b := _book(g, bm, Vector3(sz.y, sz.x, sz.z), [Color("4a2a22"), Color("5a6a4a"), Color("7a2e2a")][i], Vector3(0.28 + i * 0.006, stack_y + sz.y / 2.0, z + 0.015))
		b.rotation = Vector3(0, 0.08 * (i - 1), PI / 2.0)
		stack_y += sz.y
	var glass := Kit.flat(Color(0.85, 0.9, 0.92, 0.35), 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var hg := stack_y
	for k in 2:
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.008), Vector2(0, 0.008)]), 12), mahogany, Vector3(0.28, hg + k * 0.098, z + 0.015))
	for k in 3:
		var an := TAU * k / 3.0
		_rail(g, Vector3(0.28 + cos(an) * 0.024, hg + 0.008, z + 0.015 + sin(an) * 0.024), Vector3(0.28 + cos(an) * 0.024, hg + 0.098, z + 0.015 + sin(an) * 0.024), 0.003, mahogany)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0.004), Vector2(0.02, 0.02), Vector2(0.004, 0.045), Vector2(0.02, 0.07), Vector2(0.018, 0.086), Vector2(0, 0.09)]), 14), glass, Vector3(0.28, hg + 0.008, z + 0.015))
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.016, 0.002), Vector2(0.012, 0.014), Vector2(0, 0.02)]), 10), Kit.flat(Color(0.86, 0.74, 0.52), 0.9), Vector3(0.28, hg + 0.01, z + 0.015))
	# a little stoneware jar with a cork, by the clock
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.032, 0.03), Vector2(0.03, 0.06), Vector2(0.016, 0.072), Vector2(0.016, 0.08), Vector2(0, 0.08)]), 14),
		Kit.flat(Color(0.36, 0.42, 0.36), 0.35), Vector3(0.17, y, z + 0.02))
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.015, 0.018), Vector2(0, 0.018)]), 10), Kit.flat(Color(0.55, 0.4, 0.26), 1.0), Vector3(0.17, y + 0.076, z + 0.02))

static func _book(g: Node3D, bm: ArrayMesh, size: Vector3, ink: Color, at: Vector3) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = bm
	i.position = at
	i.scale = size
	var m: StandardMaterial3D = bm.surface_get_material(0).duplicate()
	m.vertex_color_use_as_albedo = false
	m.albedo_color = ink
	i.set_surface_override_material(0, m)
	g.add_child(i)
	return i

# ---------------------------------------------------------------- a book of real proportions, in a unit box
## covers and spine (surface 0, its colour the instance's), the page block (1), gilt bands and title (2). The spine is
## at -z, so on a shelf whose frame has z going into the wall it faces the room. World triplanar, so a scaled copy keeps
## its grain the right size.
static var _book_cache := {}
static func book_mesh() -> ArrayMesh:
	if _book_cache.has("mesh"):
		return _book_cache.mesh
	var cover := SurfaceTool.new()
	cover.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pages := SurfaceTool.new()
	pages.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gilt := SurfaceTool.new()
	gilt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := 0.1      # a board's share of the book's thickness
	_cuboid(cover, Vector3(-0.5, -0.5, -0.47), Vector3(-0.5 + c, 0.5, 0.5))
	_cuboid(cover, Vector3(0.5 - c, -0.5, -0.47), Vector3(0.5, 0.5, 0.5))
	_cuboid(cover, Vector3(-0.5, -0.5, -0.5), Vector3(0.5, 0.5, -0.43))      # the spine
	for yb in [-0.36, -0.12, 0.3]:      # raised bands across the spine
		_cuboid(cover, Vector3(-0.52, yb - 0.014, -0.53), Vector3(0.52, yb + 0.014, -0.45))
	_cuboid(pages, Vector3(-0.5 + c, -0.485, -0.43), Vector3(0.5 - c, 0.485, 0.49))
	for yb in [-0.44, 0.44]:      # gilt fillets near head and foot
		_cuboid(gilt, Vector3(-0.505, yb - 0.006, -0.505), Vector3(0.505, yb + 0.006, -0.49))
	_cuboid(gilt, Vector3(-0.3, 0.1, -0.508), Vector3(0.3, 0.22, -0.495))      # the title label
	_cuboid(gilt, Vector3(-0.22, -0.26, -0.508), Vector3(0.22, -0.22, -0.495))
	var mesh := ArrayMesh.new()
	var mc := Kit.pbr("book_leather", Color.WHITE, 0.25, 0.8, 0.0, 0.7).duplicate()
	mc.uv1_world_triplanar = true
	mc.vertex_color_use_as_albedo = true
	var mp := Kit.pbr("paper002", Color(0.96, 0.92, 0.82), 0.2, 0.3, 0.0, 0.95).duplicate()
	mp.uv1_world_triplanar = true
	var mg := Kit.flat(Color(0.86, 0.68, 0.36), 0.32, 0.75)
	for e in [[cover, mc], [pages, mp], [gilt, mg]]:
		e[0].generate_tangents()
		e[0].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, e[1])
	_book_cache.mesh = mesh
	return mesh

static func _cuboid(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var c := (a + b) / 2.0
	var p := func(x, y, z): return Vector3(a.x if x == 0 else b.x, a.y if y == 0 else b.y, a.z if z == 0 else b.z)
	for f in [[[0, 0, 0], [0, 1, 0], [0, 1, 1], [0, 0, 1]], [[1, 0, 0], [1, 1, 0], [1, 1, 1], [1, 0, 1]], [[0, 0, 0], [1, 0, 0], [1, 0, 1], [0, 0, 1]],
			[[0, 1, 0], [1, 1, 0], [1, 1, 1], [0, 1, 1]], [[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]], [[0, 0, 1], [1, 0, 1], [1, 1, 1], [0, 1, 1]]]:
		var pts := []
		for q in f:
			pts.append(p.call(q[0], q[1], q[2]))
		Kit._face(st, pts, c)

# ---------------------------------------------------------------- the bookcase
const CASE_W := 1.06
const CASE_H := 2.06
const CASE_D := 0.34

## a tall bookcase whose back stands at z `back` in frame `t`; returns {node, shelves: [[y, x0, x1, z, room_up]]} so
## the caller can fill them (books go in bubble_kitchen's one MultiMesh of book_mesh())
static func bookcase(parent: Node3D, t: Transform3D, back: float) -> Dictionary:
	var g := Node3D.new()
	g.name = "Bookcase"
	parent.add_child(g)
	g.global_transform = t
	var oak := Kit.pbr("dark_wood", Color(0.95, 0.82, 0.72), 0.7, 0.8, 0.0, 0.55)
	var oak_end := Kit.pbr("dark_wood", Color(0.75, 0.62, 0.54), 0.7, 0.8, 0.0, 0.6)
	var back_m := Kit.pbr("wooden_panels", Color(0.55, 0.45, 0.4), 0.9, 0.8, 0.0, 0.7)
	var brass := Kit.pbr("brass_aged", Color(1, 0.92, 0.75), 0.3, 0.5, 0.55, 0.38)
	var hw := CASE_W / 2.0
	var front := back - CASE_D
	var zc := back - CASE_D / 2.0
	var side_t := 0.035
	var plinth := 0.11
	# the plinth: a toe-kick set back, a moulded base board in front
	Kit.put(g, Kit.block(Vector3(CASE_W - 0.04, plinth, CASE_D - 0.06), 0.004), oak_end, Vector3(0, plinth / 2.0, zc + 0.03))
	Kit.put(g, Kit.block(Vector3(CASE_W + 0.04, 0.085, 0.03), 0.008), oak, Vector3(0, 0.0425 + 0.02, front - 0.005))
	Kit.put(g, Kit.block(Vector3(CASE_W + 0.06, 0.02, 0.045), 0.006), oak, Vector3(0, plinth - 0.01, front + 0.002))
	# the sides and the back
	for s in [-1.0, 1.0]:
		Kit.put(g, Kit.block(Vector3(side_t, CASE_H - plinth, CASE_D), 0.004), oak_end, Vector3(s * (hw - side_t / 2.0), plinth + (CASE_H - plinth) / 2.0, zc))
	Kit.put(g, Kit.block(Vector3(CASE_W - 2.0 * side_t, CASE_H - plinth, 0.012), 0.0), back_m, Vector3(0, plinth + (CASE_H - plinth) / 2.0, back - 0.006), "bookcase back")
	# fluted pilaster stiles on the front of each side, with a block capital and base
	var stile := 0.07
	for s in [-1.0, 1.0]:
		var x = s * (hw - stile / 2.0)
		Kit.put(g, Kit.block(Vector3(stile, CASE_H - plinth - 0.14, 0.02), 0.004), oak, Vector3(x, plinth + (CASE_H - plinth - 0.14) / 2.0 + 0.03, front - 0.01))
		for k in 3:      # the flutes: three round grooves, made as raised reeds between them
			var fx = x + (k - 1) * 0.02
			var reed := CylinderMesh.new()
			reed.top_radius = 0.006
			reed.bottom_radius = 0.006
			reed.height = CASE_H - plinth - 0.36
			reed.radial_segments = 8
			Kit.put(g, reed, oak, Vector3(fx, plinth + 0.14 + reed.height / 2.0, front - 0.02))
		Kit.put(g, Kit.block(Vector3(stile + 0.016, 0.06, 0.034), 0.006), oak, Vector3(x, plinth + 0.06, front - 0.015))
		Kit.put(g, Kit.block(Vector3(stile + 0.016, 0.07, 0.034), 0.006), oak, Vector3(x, CASE_H - 0.18, front - 0.015))
	# the shelves: a board with a thicker lipped front, five spaces, the lowest the tallest
	var inner0 := -hw + side_t
	var inner1 := hw - side_t
	var ys := [plinth, 0.52, 0.88, 1.21, 1.52, 1.82]
	var out := []
	for i in ys.size():
		var y: float = ys[i]
		Kit.put(g, Kit.block(Vector3(inner1 - inner0, 0.022, CASE_D - 0.02), 0.002), oak_end, Vector3(0, y + 0.011, zc + 0.004))
		Kit.put(g, Kit.block(Vector3(inner1 - inner0 - 2.0 * (stile - side_t), 0.036, 0.024), 0.005), oak, Vector3(0, y + 0.004, front + 0.002))
		if i < ys.size() - 1:
			out.append([y + 0.022, inner0 + 0.008, inner1 - 0.008, back - 0.02, float(ys[i + 1]) - y - 0.03])
	# the head: a frieze board and a cornice stepping out in three mouldings, and a cove under it
	var top := CASE_H - 0.15
	Kit.put(g, Kit.block(Vector3(CASE_W, 0.11, 0.025), 0.005), oak, Vector3(0, top + 0.055, front - 0.008), "bookcase frieze")
	Kit.put(g, Kit.block(Vector3(CASE_W + 0.03, 0.025, CASE_D + 0.02), 0.006), oak, Vector3(0, top + 0.12, zc - 0.01))
	var cove := CylinderMesh.new()
	cove.top_radius = 0.022
	cove.bottom_radius = 0.022
	cove.height = CASE_W + 0.06
	cove.radial_segments = 12
	var cv := Kit.put(g, cove, oak, Vector3(0, top + 0.145, front - 0.02))
	cv.rotation.z = PI / 2.0
	Kit.put(g, Kit.block(Vector3(CASE_W + 0.1, 0.03, CASE_D + 0.06), 0.008), oak, Vector3(0, CASE_H - 0.003, zc - 0.03), "bookcase cornice")
	# a brass picture lamp on its top, bent out over the books, and its warm light
	var lamp_at := Vector3(0, CASE_H + 0.03, front - 0.14)
	Kit.put(g, Kit.block(Vector3(0.08, 0.03, 0.05), 0.006), brass, Vector3(0, CASE_H + 0.012, front + 0.05))
	_rail(g, Vector3(0, CASE_H + 0.02, front + 0.04), Vector3(0, CASE_H + 0.09, front - 0.06), 0.007, brass)
	_rail(g, Vector3(0, CASE_H + 0.09, front - 0.06), lamp_at, 0.007, brass)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.03
	shade.bottom_radius = 0.04
	shade.height = 0.36
	shade.radial_segments = 16
	var sh := Kit.put(g, shade, brass, lamp_at + Vector3(0, -0.015, 0))
	sh.rotation.z = PI / 2.0
	sh.scale = Vector3(1, 1, 0.75)
	var bulb := Kit.put(g, Kit.block(Vector3(0.32, 0.012, 0.03), 0.004), Kit.flat(Color(1.0, 0.86, 0.6), 0.5, 0.0, 3.0), lamp_at + Vector3(0, -0.045, 0))
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := SpotLight3D.new()
	light.name = "BookcaseLamp"
	light.light_color = Color(1.0, 0.78, 0.5)
	light.light_energy = 1.6
	light.spot_range = 2.6
	light.spot_angle = 48.0
	light.spot_attenuation = 1.1
	light.shadow_enabled = true
	light.light_specular = 0.25
	g.add_child(light)
	light.position = lamp_at + Vector3(0, -0.05, -0.04)
	light.look_at(t * Vector3(0, 0.7, back - 0.05), Vector3.UP)
	return {"node": g, "shelves": out}

## Fill the shelves with books (as transforms and colours for book_mesh()), leaning ones, stacks, bookends and curios
static func fill(g: Node3D, t: Transform3D, shelves: Array, inks: Array, xf: Array, ink: Array, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var brass := Kit.pbr("brass_aged", Color(1, 0.92, 0.75), 0.3, 0.5, 0.55, 0.38)
	var pot := Kit.flat(Color(0.62, 0.36, 0.24), 0.8)
	var leaf := Kit.flat(Color(0.25, 0.4, 0.2), 0.7)
	for si in shelves.size():
		var s: Array = shelves[si]
		var y: float = s[0]
		var x: float = s[1]
		var x1: float = s[2]
		var zb: float = s[3]
		var up: float = s[4]
		var curio_at := rng.randi_range(0, 2)      # where along the shelf a curio or a stack breaks the run (0 left, 1 middle, 2 right)
		var run := 0
		while x < x1 - 0.02:
			var third := int((x - s[1]) / ((x1 - s[1]) / 3.0))
			if third == curio_at and run > 3:
				run = -100
				x += _curio(g, t, si, Vector3(x, y, zb), up, x1 - x, brass, pot, leaf, xf, ink, inks, rng)
				continue
			var tall := minf(rng.randf_range(0.17, 0.29) if si != 0 else rng.randf_range(0.26, 0.34), up - 0.012)
			var w := rng.randf_range(0.022, 0.05) if tall < 0.27 else rng.randf_range(0.035, 0.065)
			var deep := minf(rng.randf_range(0.14, 0.22) if tall < 0.27 else rng.randf_range(0.2, 0.26), 0.28)
			if x + w > x1:
				# the last book of a row leans against the one before it
				var lw := minf(0.03, x1 - x - 0.002)
				if lw > 0.012 and run > 2:
					var lean := asin(clampf((x1 - x) / tall, 0.0, 0.4))
					var b := Transform3D(Basis(Vector3.BACK, -lean), Vector3(x + sin(lean) * tall * 0.5, y + cos(lean) * tall * 0.5, zb - deep / 2.0))
					xf.append(t * b * Transform3D(Basis.from_scale(Vector3(lw, tall, deep)), Vector3.ZERO))
					ink.append(Color(inks[rng.randi() % inks.size()]))
				break
			xf.append(t * Transform3D(Basis.from_scale(Vector3(w, tall, deep)), Vector3(x + w / 2.0, y + tall / 2.0, zb - deep / 2.0)))
			var c := Color(inks[rng.randi() % inks.size()])
			ink.append(c.lerp(Color(0.5, 0.45, 0.4), rng.randf_range(0.0, 0.25)).darkened(rng.randf_range(0.0, 0.3)))
			x += w + rng.randf_range(0.0, 0.004)
			run += 1

## something other than a row of books: a stack lying flat with a curio on it, a bookend, a little plant
static func _curio(g: Node3D, t: Transform3D, si: int, at: Vector3, up: float, room_: float, brass: Material, pot: Material, leaf: Material, xf: Array, ink: Array, inks: Array, rng: RandomNumberGenerator) -> float:
	var w := minf(0.24, room_ - 0.02)
	if w < 0.12:
		return room_
	var kind := si % 3
	var local := Node3D.new()
	g.add_child(local)
	if kind != 2:
		# a stack of books lying flat
		var yy := at.y
		var n := rng.randi_range(2, 4)
		for k in n:
			var th := rng.randf_range(0.025, 0.045)
			var long := rng.randf_range(0.17, minf(0.24, w))
			var dp := rng.randf_range(0.13, 0.19)
			if yy + th > at.y + up - 0.08:
				break
			var b := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.BACK, PI / 2.0), Vector3(at.x + w / 2.0, yy + th / 2.0, at.z - dp / 2.0 - 0.02))
			xf.append(t * b * Transform3D(Basis.from_scale(Vector3(th, long, dp)), Vector3.ZERO))
			ink.append(Color(inks[rng.randi() % inks.size()]).darkened(0.1))
			yy += th
		var top := Vector3(at.x + w / 2.0, yy, at.z - 0.11)
		if kind == 0:      # a small brass globe on its stand
			Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.006), Vector2(0.008, 0.012), Vector2(0.006, 0.04), Vector2(0, 0.04)]), 12), brass, top)
			var ball := SphereMesh.new()
			ball.radius = 0.042
			ball.height = 0.084
			Kit.put(g, ball, Kit.pbr("paper002", Color(0.72, 0.62, 0.42), 0.1, 0.4, 0.0, 0.6), top + Vector3(0, 0.08, 0))
			var ring := TorusMesh.new()
			ring.inner_radius = 0.045
			ring.outer_radius = 0.05
			var rg := Kit.put(g, ring, brass, top + Vector3(0, 0.08, 0))
			rg.rotation = Vector3(PI / 2.0, 0.4, 0)
		else:      # a candle in a brass chamberstick
			Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.047, 0.01), Vector2(0.016, 0.014), Vector2(0.014, 0.04), Vector2(0.02, 0.045), Vector2(0, 0.045)]), 14), brass, top)
			Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.01, 0.07), Vector2(0, 0.072)]), 10), Kit.flat(Color(0.95, 0.91, 0.8), 0.5), top + Vector3(0, 0.045, 0))
	else:
		# a little fern in a terracotta pot, and a brass bookend holding the next row up
		var c := Vector3(at.x + 0.07, at.y, at.z - 0.12)
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.058, 0.08), Vector2(0.064, 0.085), Vector2(0.064, 0.1), Vector2(0.055, 0.1), Vector2(0, 0.09)]), 16), pot, c)
		for k in 9:
			var an := TAU * k / 9.0 + rng.randf() * 0.4
			var fr := Kit.put(g, Kit.block(Vector3(0.022, 0.004, 0.13), 0.0), leaf, c + Vector3(cos(an) * 0.04, 0.12, sin(an) * 0.04))
			fr.rotation = Vector3(-0.6, -an + PI / 2.0, 0)
			fr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Kit.put(g, Kit.block(Vector3(0.006, 0.14, 0.1), 0.002), brass, Vector3(at.x + w - 0.004, at.y + 0.07, at.z - 0.1))
		Kit.put(g, Kit.block(Vector3(0.06, 0.004, 0.1), 0.001), brass, Vector3(at.x + w - 0.03, at.y + 0.002, at.z - 0.1))
	local.queue_free()
	return w
