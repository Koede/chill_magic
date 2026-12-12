extends Node
## The walk-in closet (bearing 90), made properly (Forest, 11 Dec 2026: "overhaul the coatroom ... we want the clothes to
## look better, the hatch to lead somewhere and the mirror to render less").
##  - the clothes: the model's flat hanging boards give way to real garments on shaped wooden hangers: each a closed body
##    of cloth with shoulders, folds that deepen toward the hem, sleeves, collars, buttons, a hood on the cloak and a sash
##    on the robe, in wool and linen (Poly Haven CC0) with a little sheen at the edges, as cloth has
##  - the hat shelf: a felt hat with its band, a knitted cap, folded jumpers and a scarf hanging off the shelf's end
##  - the hatch in the back wall: E (standing on the bench) takes you up into the Attic Loft (castle.json attic/hatch), and
##    the Attic Loft's hatch brings you back down here (circle/hatch)
## The mirror's own picture (room_cozy.gd) is drawn less often: see _look_in_glass there.
## --nofine shows the closet as it was.

const Kit := preload("res://scripts/fine_kit.gd")
const B := preload("res://scripts/bubble_kitchen.gd")
const Castle := preload("res://scripts/castle.gd")
const RAIL_X := -0.6
const RAIL_Y := 1.56
const HATCH := Vector3(0.2, 1.275, 3.85)      # the hatch's middle, in the closet's frame (x across, z out to the back wall)

var hands
var room
var me
var k: Transform3D
var g: Node3D

## Everything that hangs swings: each garment (and the cloak on its peg) is a pendulum about its hook, pushed by you
## walking past (your speed, and how close you pass) and by the garment next to it, and it settles on its own. See _process.
var swing: Array = []        # {node, yaw, ax, az, vx, vz, len, hook: Vector2 (x, z in the closet's frame)}
var _was := Vector3.INF      # where you stood last frame, in the closet's frame
var _walk := Vector3.ZERO    # your velocity there, smoothed
const REACH := 0.7           # how far from a hanging garment your passing moves it
const GRAV := 9.8
const SWAY_MAX := 0.55       # rad: the most a garment swings out

func setup(h) -> void:
	hands = h
	room = h.room
	me = h.me
	k = B.frame(90, B.C)
	g = Node3D.new()
	g.name = "Closet"
	room.add_child(g)
	g.global_transform = k
	_hide_old()
	_cut_old()
	_furniture()
	_rail()
	_shelf()
	_hatch()
	_light_the_pegs()
	_arrive.call_deferred()

# ---------------------------------------------------------------- the model's own clothes, hidden
## everything of the model that hangs from the rail or lies on the hat shelf (the pole, brackets, mirror, bench, hatch and
## wash stand stay): found by where it is, since the exported names are only numbers
func _hide_old() -> void:
	var inv := k.affine_inverse()
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() == null or g.is_ancestor_of(mi):
			continue
		var bx: AABB = mi.global_transform * mi.get_aabb()
		var c: Vector3 = inv * bx.get_center()
		var s: Vector3 = (k.basis.inverse() * bx.size).abs()
		var on_rail := c.x > -0.82 and c.x < -0.38 and c.y > 0.35 and c.y < 1.6 and c.z > 2.28 and c.z < 3.62 and s.z < 0.5
		var on_shelf := c.x > 0.46 and c.x < 0.82 and c.y > 1.62 and c.y < 2.0 and c.z > 2.6 and c.z < 3.42
		if on_rail or on_shelf:
			mi.visible = false
	# the dark cloak and the scarf on the pegs by the closet's door (the pegs themselves stay)
	for n in ["n253", "n258"]:
		var node = room.nodes.get(n)
		if node != null:
			node.visible = false

# ---------------------------------------------------------------- the model's blocky furniture, cut away
## The export welded the closet's boxes into a few meshes by material, so they cannot simply be hidden: each mesh near
## the closet loses the triangles that lie in the places rebuilt below (the bench, the hatch, the hat shelf and its
## brackets, the mirror's frame, the rail and its brackets, the pegs, the wash stand). The walls, the mirror's glass,
## the towel and the pictures on the back wall stay as they are.
const CUT := [
	[Vector3(-0.08, -0.01, 3.47), Vector3(0.48, 0.53, 3.88)],      # the bench
	[Vector3(-0.11, 0.87, 3.74), Vector3(0.51, 1.69, 3.88)],       # the hatch, its frame
	[Vector3(-0.26, 1.13, 3.76), Vector3(-0.06, 1.37, 3.88)],      # the grab handle
	[Vector3(0.43, 1.41, 2.58), Vector3(0.83, 1.645, 3.44)],       # the hat shelf and its brackets
	[Vector3(0.755, 0.75, 2.7), Vector3(0.83, 1.55, 3.18)],        # the mirror's frame
	[Vector3(-0.83, 1.52, 2.18), Vector3(-0.55, 1.61, 3.72)],      # the rail and its brackets
	[Vector3(0.69, 1.48, 2.28), Vector3(0.83, 1.58, 2.57)],        # the pegs by the door and their board
	[Vector3(0.43, -0.01, 3.37), Vector3(0.83, 0.82, 3.88)],       # the wash stand
]
const KEEP := ["n242", "n243", "n244", "n2175", "n2179", "n1842", "n2211", "n2332", "n2334"]

func _cut_old() -> void:
	var keep := {}
	for n in KEEP:
		if room.nodes.has(n):
			keep[room.nodes[n]] = true
	var boxes := []
	for b in CUT:
		boxes.append(AABB(b[0], b[1] - b[0]))
	var near := AABB(Vector3(-0.9, -0.05, 2.1), Vector3(1.8, 2.1, 1.85))
	var inv := k.affine_inverse()
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		if keep.has(mi) or g.is_ancestor_of(mi) or not (mi.mesh is ArrayMesh) or mi.skeleton != NodePath("") and mi.skin != null:
			continue
		var box: AABB = inv * (mi.global_transform * mi.get_aabb())
		if not near.intersects(box):
			continue
		var to_local: Transform3D = inv * mi.global_transform
		var take := func(a: Vector3, b: Vector3, c: Vector3) -> bool:
			var m: Vector3 = to_local * ((a + b + c) / 3.0)
			for bx in boxes:
				if bx.has_point(m):
					return true
			return false
		var both: Array = B.divide(mi.mesh, take)
		if both[1].get_surface_count() == 0:
			continue
		mi.mesh = both[0]
		if both[0].get_surface_count() == 0:
			mi.visible = false

# ---------------------------------------------------------------- the furniture, made properly
func _furniture() -> void:
	var oak := Kit.pbr("oak", Color(0.86, 0.74, 0.6), 0.6, 0.7, 0.0, 0.62)
	var walnut := Kit.pbr("dark_wood", Color(0.9, 0.82, 0.76), 0.5, 0.7, 0.0, 0.5)
	var iron := Kit.pbr("cast_iron", Color(0.42, 0.41, 0.4), 0.3, 0.8, 0.1, 0.62)
	var brass := Kit.pbr("brass_aged", Color.WHITE, 0.2, 0.5, 0.9, 0.38)
	var leather := Kit.pbr("book_leather", Color(0.36, 0.22, 0.13), 0.25, 0.8, 0.0, 0.55)
	var glaze := Kit.flat(Color(0.93, 0.91, 0.86), 0.14)
	# ---- the bench under the hatch: a moulded oak top on turned front legs, shaped side aprons, a slatted shelf below
	# with a pair of boots on it, and a buttoned wool cushion
	var b0 := Vector3(-0.04, 0.0, 3.5)
	var b1 := Vector3(0.44, 0.44, 3.84)
	var bm := (b0 + b1) / 2.0
	Kit.put(g, Kit.block(Vector3(b1.x - b0.x + 0.02, 0.035, b1.z - b0.z + 0.015), 0.008), oak, Vector3(bm.x, b1.y - 0.0175, bm.z - 0.006), "bench top")
	for x in [b0.x + 0.03, b1.x - 0.03]:
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.024, 0.02), Vector2(0.016, 0.05), Vector2(0.018, 0.16), Vector2(0.026, 0.2),
			Vector2(0.018, 0.24), Vector2(0.02, 0.36), Vector2(0.024, 0.4), Vector2(0.022, 0.42)]), 14), oak, Vector3(x, 0.0, b0.z + 0.035), "bench leg")
		Kit.put(g, Kit.block(Vector3(0.038, 0.42, 0.038), 0.004), oak, Vector3(x, 0.21, b1.z - 0.025))      # the back legs, square against the wall
		# a side apron with a scooped lower edge (two convex halves)
		Kit.put(g, Kit.block(Vector3(0.02, 0.07, b1.z - b0.z - 0.07), 0.004), oak, Vector3(x, b1.y - 0.07, bm.z))
	Kit.put(g, Kit.block(Vector3(b1.x - b0.x - 0.06, 0.06, 0.02), 0.004), oak, Vector3(bm.x, b1.y - 0.065, b0.z + 0.04))      # front apron
	for i in 4:      # the shelf's slats
		Kit.put(g, Kit.block(Vector3(b1.x - b0.x - 0.05, 0.015, 0.055), 0.003), oak, Vector3(bm.x, 0.1, b0.z + 0.06 + i * 0.075))
	var pad := cloth("velour_velvet", Color(0.42, 0.6, 0.4), 0.3)
	Kit.put(g, Kit.block(Vector3(b1.x - b0.x - 0.02, 0.05, b1.z - b0.z - 0.03), 0.022), pad, Vector3(bm.x, b1.y + 0.025, bm.z), "bench cushion")
	for x in [-0.1, 0.06, 0.22, 0.38]:      # its buttons
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.006, 0.006), Vector2(0, 0.007)]), 8), Kit.flat(Color("2c3a2a"), 0.8), Vector3(x + 0.03, b1.y + 0.049, bm.z))
	for side in [-1.0, 1.0]:      # the boots on the shelf: a shaft, an ankle, a foot and a heel each
		var bt := Node3D.new()
		bt.position = Vector3(bm.x + side * 0.085, 0.108, bm.z + 0.03)
		bt.rotation.y = side * 0.12
		g.add_child(bt)
		Kit.put(bt, Kit.lathe(PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.043, 0.06), Vector2(0.045, 0.16), Vector2(0.048, 0.24), Vector2(0.05, 0.25)]), 16), leather, Vector3(0, 0.03, 0.03))
		Kit.put(bt, Kit.prism(PackedVector2Array([Vector2(-0.04, 0.0), Vector2(0.04, 0.0), Vector2(0.045, 0.03), Vector2(0.035, 0.06), Vector2(-0.04, 0.06)]), -0.12, 0.06, 0.012), leather, Vector3(0, 0.0, 0.0)).rotation.y = PI / 2
		Kit.put(bt, Kit.block(Vector3(0.07, 0.025, 0.06), 0.006), Kit.flat(Color(0.12, 0.08, 0.06), 0.7), Vector3(0, 0.012, 0.06))
	# ---- the hatch: a moulded oak frame round a dark opening, three V-jointed boards, strap hinges, a ring pull, a grab handle
	var x0 := -0.02
	var x1 := 0.42
	var y0 := 0.95
	var y1 := 1.6
	var zb := 3.85
	var hx := (x0 + x1) / 2.0
	var hy := (y0 + y1) / 2.0
	Kit.put(g, Kit.block(Vector3(x1 - x0 + 0.02, y1 - y0 + 0.02, 0.012), 0.001), Kit.flat(Color(0.03, 0.025, 0.02), 0.95), Vector3(hx, hy, zb - 0.006))
	for e in [[Vector3(x1 - x0 + 0.16, 0.07, 0.04), Vector3(hx, y1 + 0.035, zb - 0.02)], [Vector3(x1 - x0 + 0.16, 0.07, 0.04), Vector3(hx, y0 - 0.035, zb - 0.02)],
			[Vector3(0.07, y1 - y0, 0.04), Vector3(x0 - 0.035, hy, zb - 0.02)], [Vector3(0.07, y1 - y0, 0.04), Vector3(x1 + 0.035, hy, zb - 0.02)]]:
		Kit.put(g, Kit.block(e[0], 0.012), oak, e[1], "hatch frame")
	Kit.put(g, Kit.block(Vector3(x1 - x0 + 0.2, 0.03, 0.06), 0.01), oak, Vector3(hx, y1 + 0.085, zb - 0.03))      # a little cornice over it
	for i in 3:
		var a := x0 + 0.004 + i * (x1 - x0) / 3.0
		var w := (x1 - x0) / 3.0 - 0.006
		Kit.put(g, Kit.block(Vector3(w, y1 - y0 - 0.01, 0.026), 0.005), oak, Vector3(a + w / 2.0 + 0.002, hy, zb - 0.032), "hatch board")
	for y in [y0 + 0.11, y1 - 0.11]:      # strap hinges, tapering, with rivets
		Kit.put(g, Kit.prism(PackedVector2Array([Vector2(0, -0.02), Vector2(0.24, -0.011), Vector2(0.26, 0.0), Vector2(0.24, 0.011), Vector2(0, 0.02)]), 0.0, 0.006, 0.0015), iron, Vector3(x0 + 0.005, y, zb - 0.052)).rotation.y = PI
		for xr in [0.04, 0.12, 0.2]:
			Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.006, 0), Vector2(0.005, 0.004), Vector2(0, 0.006)]), 8), iron, Vector3(x0 + xr, y, zb - 0.058)).rotation.x = -PI / 2
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.011, -0.03), Vector2(0.011, 0.03)]), 10), iron, Vector3(x0 - 0.002, y, zb - 0.045))      # the knuckle
	var ring := TorusMesh.new()
	ring.inner_radius = 0.024
	ring.outer_radius = 0.031
	var rp := Kit.put(g, ring, iron, Vector3(x1 - 0.07, hy - 0.035, zb - 0.066))
	rp.rotation.x = PI / 2
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.02, 0.006), Vector2(0.008, 0.012), Vector2(0, 0.014)]), 14), iron, Vector3(x1 - 0.07, hy, zb - 0.045)).rotation.x = -PI / 2
	var arc := PackedVector3Array()      # the grab handle on the wall beside it, to pull yourself up by
	for i in 13:
		var t := PI * i / 12.0
		arc.append(Vector3(-0.16, 1.25 + 0.075 * cos(t), zb - 0.012 - 0.06 * sin(t)))
	Kit.put(g, Castle.tube(arc, 0.009, 8), iron, Vector3.ZERO)
	for yy in [1.175, 1.325]:
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.016, 0.008), Vector2(0, 0.01)]), 12), iron, Vector3(-0.16, yy, zb - 0.001)).rotation.x = -PI / 2
	# ---- the hat shelf: a moulded oak board on two shaped brackets
	var sy := 1.6
	Kit.put(g, Kit.block(Vector3(0.36, 0.028, 0.82), 0.008), oak, Vector3(0.63, sy + 0.011, 3.01), "hat shelf")
	Kit.put(g, Kit.block(Vector3(0.02, 0.02, 0.82), 0.006), oak, Vector3(0.455, sy - 0.006, 3.01))      # its front bead
	for z in [2.68, 3.34]:
		var o := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, -0.2), Vector2(0.03, -0.17), Vector2(0.09, -0.11), Vector2(0.15, -0.045), Vector2(0.19, 0.0)])
		var br := Kit.put(g, Kit.prism(o, -0.012, 0.012, 0.004), oak, Vector3(0.8, sy - 0.003, z))
		br.rotation.y = PI      # its back against the wall (x 0.8), reaching in toward the closet's middle
		Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0.0), Vector2(0.014, 0.004), Vector2(0, 0.006)]), 10), brass, Vector3(0.79, sy - 0.07, z)).rotation.z = PI / 2
	# ---- the mirror's frame: a walnut moulding round the glass, a gilt slip inside it and a small arched crest
	var mz := 2.94
	var my := 1.15
	var mw := 0.36
	var mh := 0.68
	for e in [[Vector3(0.03, 0.05, mw + 0.1), Vector3(0.786, my + mh / 2 + 0.025, mz)], [Vector3(0.03, 0.05, mw + 0.1), Vector3(0.786, my - mh / 2 - 0.025, mz)],
			[Vector3(0.03, mh, 0.05), Vector3(0.786, my, mz - mw / 2 - 0.025)], [Vector3(0.03, mh, 0.05), Vector3(0.786, my, mz + mw / 2 + 0.025)]]:
		Kit.put(g, Kit.block(e[0], 0.009), walnut, e[1], "mirror frame")
	for e in [[Vector3(0.012, 0.008, mw + 0.012), Vector3(0.776, my + mh / 2 + 0.002, mz)], [Vector3(0.012, 0.008, mw + 0.012), Vector3(0.776, my - mh / 2 - 0.002, mz)],
			[Vector3(0.012, mh, 0.008), Vector3(0.776, my, mz - mw / 2 - 0.002)], [Vector3(0.012, mh, 0.008), Vector3(0.776, my, mz + mw / 2 + 0.002)]]:
		Kit.put(g, Kit.block(e[0], 0.002), brass, e[1])
	var crest := PackedVector2Array()
	for i in 9:
		var t := PI * i / 8.0
		crest.append(Vector2(cos(t) * 0.12, sin(t) * 0.05))
	var cr := Kit.put(g, Kit.prism(crest, -0.012, 0.012, 0.004), walnut, Vector3(0.79, my + mh / 2 + 0.05, mz))
	cr.rotation.y = PI / 2
	# ---- the rail: a brass pole with ball ends on two turned oak brackets
	var pole := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.013, 0.0), Vector2(0.013, 1.42)]), 14), brass, Vector3(RAIL_X, RAIL_Y, 2.24))
	pole.rotation.x = PI / 2
	for z in [2.23, 3.67]:
		var ball := SphereMesh.new()
		ball.radius = 0.02
		ball.height = 0.04
		Kit.put(g, ball, brass, Vector3(RAIL_X, RAIL_Y, z + (-0.012 if z < 3.0 else 0.012)))
	for z in [2.28, 3.62]:
		var bo := PackedVector2Array([Vector2(-0.82, 0.04), Vector2(-0.82, -0.08), Vector2(-0.78, -0.07), Vector2(-0.66, -0.02), Vector2(-0.58, 0.0), Vector2(-0.58, 0.04)])
		Kit.put(g, Kit.prism(bo, z - 0.014, z + 0.014, 0.004), oak, Vector3(0, RAIL_Y - 0.0, 0))
	# ---- the pegs by the door: a moulded board and three turned pegs
	Kit.put(g, Kit.block(Vector3(0.022, 0.07, 0.3), 0.006), oak, Vector3(0.79, 1.53, 2.43))
	for z in [2.35, 2.43, 2.51]:
		var pg := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.014, 0.0), Vector2(0.01, 0.02), Vector2(0.008, 0.055), Vector2(0.014, 0.07), Vector2(0.012, 0.078), Vector2(0, 0.08)]), 12), oak, Vector3(0.78, 1.53, z))
		pg.rotation.z = PI / 2 + 0.2
	# ---- the wash stand: a panelled oak cupboard, a top with a splashback, a glazed basin and jug, a brass towel rail
	var w0 := Vector3(0.46, 0.0, 3.42)
	var w1 := Vector3(0.8, 0.76, 3.84)
	var wm := (w0 + w1) / 2.0
	Kit.put(g, Kit.block(Vector3(w1.x - w0.x, 0.7, w1.z - w0.z), 0.006), oak, Vector3(wm.x, 0.37, wm.z), "wash stand")
	Kit.put(g, Kit.block(Vector3(w1.x - w0.x + 0.03, 0.06, w1.z - w0.z + 0.02), 0.006), oak, Vector3(wm.x, 0.03, wm.z))      # plinth
	Kit.put(g, Kit.block(Vector3(w1.x - w0.x + 0.04, 0.03, w1.z - w0.z + 0.03), 0.01), oak, Vector3(wm.x, w1.y + 0.0, wm.z), "wash stand top")
	Kit.put(g, Kit.block(Vector3(0.025, 0.12, w1.z - w0.z + 0.03), 0.006), oak, Vector3(w1.x - 0.0125, w1.y + 0.075, wm.z))      # splashback
	Kit.put(g, Kit.block(Vector3(0.01, 0.5, w1.z - w0.z - 0.1), 0.006), walnut, Vector3(w0.x - 0.004, 0.4, wm.z))      # the door's sunk panel
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.012, 0.01), Vector2(0, 0.02)]), 10), brass, Vector3(w0.x - 0.012, 0.42, w1.z - 0.07)).rotation.z = PI / 2
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.1, 0.03), Vector2(0.135, 0.08), Vector2(0.14, 0.085), Vector2(0.132, 0.088), Vector2(0.095, 0.04), Vector2(0, 0.012)]), 32), glaze, Vector3(0.62, w1.y + 0.015, 3.63), "basin")
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.062, 0.05), Vector2(0.058, 0.1), Vector2(0.04, 0.17), Vector2(0.046, 0.2), Vector2(0.05, 0.215), Vector2(0, 0.215)]), 24), glaze, Vector3(0.72, w1.y + 0.015, 3.77), "jug")
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.008, 0.0), Vector2(0.008, 0.4)]), 10), brass, Vector3(0.435, 0.66, 3.43)).rotation.x = PI / 2
	for z in [3.43, 3.83]:
		Castle.rod(g, Vector3(0.435, 0.66, z), Vector3(0.46, 0.66, z), 0.008, brass, 8)

# ---------------------------------------------------------------- garments
## A garment's body: a closed ring of cloth from the shoulders down, w(v) half wide and d(v) half deep at each step down v
## (0 at the shoulders, 1 at the hem), with folds that start at the waist and deepen to the hem.
static func body(len_: float, w: Callable, d: Callable, folds: int, deep: float, seed_: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ph := rng.randf() * TAU
	var N := 40
	var V := 26
	var pts := []
	for j in V + 1:
		var v := float(j) / V
		var row := []
		var ww: float = w.call(v)
		var dd: float = d.call(v)
		var amp := deep * pow(clampf((v - 0.18) / 0.82, 0.0, 1.0), 1.1)
		for i in N:
			var a := TAU * i / N
			var ca := cos(a)
			var sa := sin(a)
			var f := amp * sin(a * folds + ph + 0.8 * sin(a * 3.0 + ph)) * (0.6 + 0.4 * absf(sa))
			var x := ca * (ww + f * 0.35)
			var z := sa * (dd + f)
			var y := -v * len_
			y -= 0.055 * absf(ca) * (1.0 - smoothstep(0.0, 0.12, v))      # the shoulders slope down off the hanger
			if j == V:
				y += 0.012 * sin(a * 5.0 + ph)       # an uneven hem
			row.append(Vector3(x, y, z))
		pts.append(row)
	for j in V:
		for i in N:
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][(i + 1) % N]
			var c: Vector3 = pts[j + 1][(i + 1) % N]
			var e: Vector3 = pts[j + 1][i]
			var u0 := float(i) / N
			var u1 := float(i + 1) / N
			for t in [[a, b, c, u0, u1, u1, j, j, j + 1], [a, c, e, u0, u1, u0, j, j + 1, j + 1]]:
				for q in 3:
					st.set_uv(Vector2(t[3 + q], float(t[6 + q]) / V))
					st.add_vertex(t[q])
	# the shoulders' top, closed over the hanger
	var top: Array = pts[0]
	var mid := Vector3(0, -0.01, 0)
	for i in N:
		st.set_uv(Vector2(0.5, 0))
		st.add_vertex(mid)
		st.add_vertex(top[(i + 1) % N])
		st.add_vertex(top[i])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

## a sleeve hanging from a shoulder: a tapering tube, a little forward, its cuff turned back
static func sleeve(len_: float, r0: float, r1: float, cuff: float) -> ArrayMesh:
	var p := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		p.append(Vector2(lerpf(r1, r0, t) * (1.0 + 0.06 * sin(t * 9.0)), t * len_))
	if cuff > 0.0:
		p.insert(0, Vector2(r1 * 1.12, cuff))
		p.insert(0, Vector2(r1 * 1.14, 0.0))
	return Kit.lathe(p, 14)

static func cloth(key: String, c: Color, metres: float) -> StandardMaterial3D:
	var m := Kit.pbr(key, c, metres, 0.8, 0.0, 1.0).duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.6
	return m

## one garment on its hanger, hung at `at` (its hook on the rail) and turned `yaw` about the rail
func garment(kind: String, col: Color, len_: float, at: Vector3, yaw: float, seed_: int, hanger := true) -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = yaw
	g.add_child(h)
	swing.append({"node": h, "yaw": yaw, "ax": 0.0, "az": 0.0, "vx": 0.0, "vz": 0.0, "len": len_, "hook": Vector2(at.x, at.z), "cloth": 1.0 if hanger else 0.7})
	var wood := Kit.pbr("oak", Color(0.72, 0.6, 0.48), 0.3, 0.6, 0.0, 0.6)
	var brass := Kit.pbr("brass_aged", Color.WHITE, 0.2, 0.5, 0.9, 0.4)
	if not hanger:      # hung by its loop from a peg
		Castle.rod(h, Vector3(0, 0.01, 0), Vector3(0, -0.05, 0.0), 0.004, Kit.flat(col.darkened(0.4), 0.9), 6)
	# the hanger: a hook over the rail and a shaped wooden bar, its ends lower than its middle
	var hook := TorusMesh.new()
	hook.inner_radius = 0.013
	hook.outer_radius = 0.018
	hook.rings = 10
	hook.ring_segments = 6
	if hanger:
		var hk := Kit.put(h, hook, brass, Vector3(0, 0.0, 0))
		hk.rotation = Vector3(PI / 2, 0, 0)      # round the rail, which runs along z
		Castle.rod(h, Vector3(0, -0.016, 0), Vector3(0, -0.045, 0), 0.0035, brass, 6)
		for s in [-1.0, 1.0]:
			var arm := Kit.put(h, Kit.block(Vector3(0.2, 0.014, 0.022), 0.004), wood, Vector3(s * 0.095, -0.06, 0))
			arm.rotation.z = s * -0.28
	var top := Vector3(0, -0.055, 0)
	var fabric: String = {"cloak": "caban", "coat": "caban", "jacket": "poly_wool_herringbone", "waistcoat": "poly_wool_herringbone",
		"shirt": "rough_linen", "robe": "rough_linen", "dress": "crepe_satin", "jumper": "jersey_melange"}[kind]
	var m := cloth(fabric, col, 0.45)
	var dark := Kit.flat(col.darkened(0.35), 0.9)
	var w: Callable
	var d: Callable
	var folds := 7
	var deep := 0.018
	match kind:
		"cloak":      # wide and long, falling straight from the shoulders, its hood down its back
			w = func(v): return lerpf(0.08, 0.2, smoothstep(0.0, 0.08, v)) + 0.07 * v
			d = func(v): return lerpf(0.03, 0.06, smoothstep(0.0, 0.15, v)) + 0.02 * v
			folds = 9
			deep = 0.026
		"coat":
			w = func(v): return lerpf(0.07, 0.19, smoothstep(0.0, 0.07, v)) - 0.02 * smoothstep(0.25, 0.4, v) + 0.05 * smoothstep(0.4, 1.0, v)
			d = func(v): return lerpf(0.03, 0.05, smoothstep(0.0, 0.12, v))
		"jacket", "waistcoat", "shirt", "jumper":
			w = func(v): return lerpf(0.065, 0.18, smoothstep(0.0, 0.1, v)) - 0.012 * smoothstep(0.5, 1.0, v)
			d = func(v): return lerpf(0.025, 0.045, smoothstep(0.0, 0.15, v))
			folds = 5
			deep = 0.009
		"dress":      # fitted to a waist, then a full skirt
			w = func(v): return lerpf(0.06, 0.15, smoothstep(0.0, 0.08, v)) - 0.04 * smoothstep(0.15, 0.32, v) + 0.12 * smoothstep(0.34, 1.0, v)
			d = func(v): return lerpf(0.025, 0.04, smoothstep(0.0, 0.15, v)) - 0.01 * smoothstep(0.2, 0.32, v) + 0.05 * smoothstep(0.34, 1.0, v)
			folds = 11
			deep = 0.022
		_:      # robe
			w = func(v): return lerpf(0.07, 0.19, smoothstep(0.0, 0.07, v)) + 0.03 * v
			d = func(v): return lerpf(0.03, 0.05, smoothstep(0.0, 0.12, v)) + 0.01 * v
			folds = 8
			deep = 0.02
	var bd := Kit.put(h, body(len_, w, d, folds, deep, seed_), m, top, "garment " + kind)
	bd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var sw: float = w.call(0.09)
	# sleeves: from the shoulder points, hanging a little forward of the body's side
	if kind in ["coat", "jacket", "shirt", "jumper", "robe"]:
		var sl: float = minf(len_ * 0.78, 0.6)
		var wide := 0.05 if kind != "robe" else 0.065
		for s in [-1.0, 1.0]:
			var sv := Kit.put(h, sleeve(sl, wide, wide * (0.8 if kind != "robe" else 1.25), 0.05 if kind in ["coat", "jacket"] else 0.0), m,
				top + Vector3(s * (sw - 0.01), -0.075 - sl, 0.012))
			sv.rotation.z = s * 0.06
			sv.rotation.x = -0.04
	# a collar: a turned band round the neck
	if kind in ["coat", "jacket", "shirt", "robe", "cloak"]:
		var col_ := Kit.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.068, 0.03), Vector2(0.085 if kind != "shirt" else 0.07, 0.05)]), 16)
		var cn := Kit.put(h, col_, m, top + Vector3(0, -0.06, 0))
		cn.scale = Vector3(1.0, 1.0, 0.7)
	# buttons down the front, and lapels on the coat and jacket
	if kind in ["coat", "jacket", "waistcoat", "shirt"]:
		var dd: float = d.call(0.3)
		var bmat := brass if kind in ["coat", "jacket"] else Kit.flat(Color(0.85, 0.8, 0.7), 0.35)
		var nb: int = {"coat": 5, "jacket": 4, "waistcoat": 5, "shirt": 6}[kind]
		var span := len_ * (0.55 if kind == "coat" else 0.8)
		for i in nb:
			var v: float = 0.16 + span / len_ * float(i) / nb
			var bt := Kit.put(h, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.009, 0.0), Vector2(0.01, 0.003), Vector2(0.0, 0.005)]), 10), bmat,
				top + Vector3(0.012, -v * len_ - 0.01, float(d.call(v)) + 0.002))
			bt.rotation.x = PI / 2
		if kind in ["coat", "jacket"]:
			for s in [-1.0, 1.0]:
				var lp := Kit.put(h, Kit.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.055 * s, -0.04), Vector2(0.02 * s, -0.2), Vector2(0.004 * s, -0.22)]), 0.0, 0.006, 0.002), m,
					top + Vector3(s * 0.01, -0.07, dd + 0.004))
				lp.rotation.x = -0.05
	if kind == "cloak":      # the hood, lying down the back
		var hood := SphereMesh.new()
		hood.radius = 0.13
		hood.height = 0.22
		hood.is_hemisphere = true
		var hd := Kit.put(h, hood, m, top + Vector3(0, -0.16, -0.06))
		hd.rotation.x = PI * 0.55
		hd.scale = Vector3(1.0, 1.0, 0.45)
		# and a clasp at the throat
		Kit.put(h, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.018, 0.004), Vector2(0, 0.007)]), 14), brass, top + Vector3(0, -0.07, 0.065)).rotation.x = PI / 2
	if kind == "robe":      # a sash tied at the waist, its ends hanging
		var wy := -len_ * 0.33
		var sash := Kit.lathe(PackedVector2Array([Vector2(float(w.call(0.33)) + 0.008, 0.0), Vector2(float(w.call(0.33)) + 0.01, 0.04)]), 24)
		var sh := Kit.put(h, sash, dark, top + Vector3(0, wy, 0))
		sh.scale = Vector3(1.0, 1.0, float(d.call(0.33)) / float(w.call(0.33)) + 0.05)
		for s in [-1.0, 1.0]:
			Kit.put(h, Kit.block(Vector3(0.035, 0.28, 0.006), 0.002), dark, top + Vector3(0.03 * s, wy - 0.13, float(d.call(0.33)) + 0.012)).rotation.z = 0.08 * s
	if kind == "jumper":      # ribbed hem and cuffs read as a darker band
		Kit.put(h, Kit.lathe(PackedVector2Array([Vector2(float(w.call(1.0)) + 0.004, 0.0), Vector2(float(w.call(1.0)) + 0.002, 0.05)]), 24), dark, top + Vector3(0, -len_, 0)).scale = Vector3(1, 1, float(d.call(1.0)) / float(w.call(1.0)))

func _rail() -> void:
	# [kind, colour, length]: what hangs along the rail, back to front
	var list := [
		["cloak", Color("5e2f30"), 1.12], ["shirt", Color("ddd2bb"), 0.7], ["coat", Color("3f5a3a"), 1.05], ["jacket", Color("2c3850"), 0.66],
		["dress", Color("7d5a82"), 1.0], ["waistcoat", Color("4d3a28"), 0.56], ["robe", Color("b07a4a"), 0.95], ["jumper", Color("a2442f"), 0.62],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1211
	for i in list.size():
		var e: Array = list[i]
		var z := 2.38 + i * 0.16 + rng.randf_range(-0.015, 0.015)
		# the hanger's bar runs across the closet (along x), as in any wardrobe: the garments hang edge on along the rail
		garment(e[0], e[1], e[2], Vector3(RAIL_X, RAIL_Y, z), rng.randf_range(-0.14, 0.14), 40 + i)
	# on the pegs by the door: a travelling cloak, charcoal with its hood down, and a long scarf over the next peg
	garment("cloak", Color("4a5566"), 0.98, Vector3(0.7, 1.53, 2.35), -PI / 2, 77, false)
	var over := PackedVector3Array()      # a scarf folded over the next peg: down the front from the peg, and down behind it
	for i in 15:
		var t := float(i) / 14.0
		over.append(Vector3(0.735 - 0.03 * t + 0.01 * sin(t * 6.0), 1.52 - t * 0.55, 2.51 + 0.006 * sin(t * 9.0)))
	scarf(over, 0.075, Vector3(0, 0, 1), [Color("2f5d4a"), Color("d9b45a")], 7)
	var back := PackedVector3Array()
	for i in 15:
		var t := float(i) / 14.0
		back.append(Vector3(0.765 + 0.012 * t, 1.53 - t * 0.7, 2.51 - 0.008 * sin(t * 7.0)))
	scarf(back, 0.075, Vector3(0, 0, 1), [Color("d9b45a"), Color("2f5d4a")], 9)

## a knitted scarf along `path`: a soft strip `width` wide across `across`, in stripes of `cols`, its end fringed
func scarf(path: PackedVector3Array, width: float, across: Vector3, cols: Array, stripes: int) -> void:
	var sts := []
	for c in cols:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	var n := path.size()
	for i in n - 1:
		var t := float(i) / (n - 1)
		var st: SurfaceTool = sts[int(t * stripes) % cols.size()]
		var a := path[i]
		var b := path[i + 1]
		var curl_a := across * width * 0.5
		var curl_b := across * width * 0.5
		var dip := (b - a).cross(across).normalized() * 0.006      # its edges roll a little
		var q := [a - curl_a + dip, a + curl_a + dip, b + curl_b + dip, b - curl_b + dip]
		var mid := [a, b]
		for tri in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
			for v in tri:
				st.set_uv(Vector2((v - path[0]).dot(across) * 4.0, float(i) / (n - 1) * 3.0))
				st.add_vertex(v)
		for e in [[q[0], q[3]], [q[1], q[2]]]:      # the rolled edges: a narrow face down each side
			var m0: Vector3 = (mid[0] + e[0]) * 0.5 - dip * 2.0
			var m1: Vector3 = (mid[1] + e[1]) * 0.5 - dip * 2.0
			for v in [e[0], m0, m1, e[0], m1, e[1]]:
				st.set_uv(Vector2(0, float(i) / (n - 1) * 3.0))
				st.add_vertex(v)
	for i in sts.size():
		var st: SurfaceTool = sts[i]
		st.generate_normals()
		st.generate_tangents()
		Kit.put(g, st.commit(), cloth("jersey_melange", cols[i], 0.12), Vector3.ZERO, "scarf")
	var end := path[n - 1]
	var down := (path[n - 1] - path[n - 2]).normalized()
	for f in 8:      # the fringe
		var at := end + across * width * (float(f) / 7.0 - 0.5)
		Castle.rod(g, at, at + down * 0.05, 0.0022, Kit.flat(Color(cols[0]).lightened(0.1), 0.9), 4)

# ---------------------------------------------------------------- the hat shelf
func _shelf() -> void:
	var y := 1.625
	var felt := cloth("velour_velvet", Color(0.32, 0.26, 0.34), 0.3)
	var hat := Node3D.new()
	hat.position = Vector3(0.63, y, 2.82)
	hat.rotation = Vector3(0.04, 0.4, 0)
	g.add_child(hat)
	# a wide-brimmed felt hat, its crown pinched and a little bent, a leather band with a brass buckle
	var crown := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.175, 0.0), Vector2(0.18, 0.008), Vector2(0.17, 0.014), Vector2(0.095, 0.02),
		Vector2(0.088, 0.06), Vector2(0.075, 0.14), Vector2(0.05, 0.22), Vector2(0.03, 0.27), Vector2(0.012, 0.3), Vector2(0.0, 0.305)])
	var hc := Kit.put(hat, Kit.lathe(crown, 32), felt, Vector3.ZERO)
	hc.scale = Vector3(1.0, 1.0, 0.92)
	var band := Kit.put(hat, Kit.lathe(PackedVector2Array([Vector2(0.093, 0.0), Vector2(0.091, 0.03)]), 28), Kit.pbr("book_leather", Color(0.42, 0.28, 0.14), 0.2, 0.6, 0.0, 0.6), Vector3(0, 0.022, 0))
	band.scale = Vector3(1.0, 1.0, 0.92)
	Kit.put(hat, Kit.block(Vector3(0.02, 0.026, 0.008), 0.002), Kit.pbr("brass_aged", Color.WHITE, 0.2, 0.5, 0.9, 0.4), Vector3(0.0, 0.037, 0.087))
	# a knitted cap with a bobble
	var wool := cloth("jersey_melange", Color(0.75, 0.48, 0.32), 0.2)
	var cap := Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.095, 0.0), Vector2(0.1, 0.03), Vector2(0.092, 0.07), Vector2(0.07, 0.11), Vector2(0.035, 0.135), Vector2(0.0, 0.14)]), 24), wool, Vector3(0.62, y, 3.22))
	cap.rotation.z = 0.08
	var bob := SphereMesh.new()
	bob.radius = 0.03
	bob.height = 0.06
	Kit.put(g, bob, cloth("jersey_melange", Color("e6ddc8"), 0.1), Vector3(0.632, y + 0.165, 3.22))
	# folded jumpers, each with a fold line and a soft edge
	var yy := y
	for e in [[Color("5a6f8a"), 0.3], [Color("b5653a"), 0.28], [Color("d9cfb8"), 0.26]]:
		var c: Color = e[0]
		var wd: float = e[1]
		var jm := cloth("jersey_melange", c, 0.25)
		Kit.put(g, Kit.block(Vector3(wd * 0.9, 0.044, 0.24), 0.016), jm, Vector3(0.5 + wd * 0.45, yy + 0.022, 3.04))
		Kit.put(g, Kit.block(Vector3(wd * 0.9, 0.006, 0.02), 0.002), Kit.flat(c.darkened(0.3), 0.95), Vector3(0.5 + wd * 0.45, yy + 0.045, 2.96))
		yy += 0.046
	# a long striped scarf, laid along the shelf and hanging down over its front end
	var sp := PackedVector3Array()
	for i in 6:
		sp.append(Vector3(0.6 - 0.025 * i, y + 0.03 + 0.002 * sin(i), 3.3))
	for i in 12:      # down to just above the wash stand's splashback, clear of the basin
		var t := float(i + 1) / 12.0
		sp.append(Vector3(0.465 - 0.012 * sin(t * 2.0), y + 0.02 - t * 0.42, 3.3 + 0.008 * sin(t * 6.0)))
	scarf(sp, 0.08, Vector3(0, 0, 1), [Color("7a2e2a"), Color("e3d6b8")], 8)

# ---------------------------------------------------------------- the hatch: up into the Attic Loft
func _hatch() -> void:
	var at: Vector3 = k * Vector3(HATCH.x, HATCH.y, HATCH.z - 0.08)
	hands.add("attic_hatch", func(): return at, 1.9,
		func(): return "climb up through the hatch to the attic" if not me.occupied() and hands.seat.is_empty() else "",
		func(): _go_up(), {"pri": 0.1})
	# a lantern hung beside it, so the way up is seen from the closet's door
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 0.35
	lamp.omni_range = 1.4
	lamp.shadow_enabled = false
	lamp.position = Vector3(HATCH.x, HATCH.y + 0.45, HATCH.z - 0.35)
	g.add_child(lamp)

func _go_up() -> void:
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_callback(func(): Castle.travel(room, "attic/hatch"))

## coming down from the Attic Loft: you land on the closet's floor in front of the bench, facing back into the room
func _arrive() -> void:
	var vp: Viewport = room.get_viewport()
	if vp == null or vp.get_meta("castle_arrive", "") != "circle/hatch":
		return
	vp.remove_meta("castle_arrive")
	var p: Vector3 = k * Vector3(0.2, 0.0, 3.05)
	var ahead: Vector3 = k.basis * Vector3(0, 0, -1)
	me.up = false
	me.floor_y = 0.0
	me.pos = Vector2(p.x, p.z)
	me.yaw = atan2(-ahead.x, -ahead.z)
	me.pitch = -0.03
	me._process(0.0)


# ---------------------------------------------------------------- swaying
## A garment hangs from its hook as a pendulum (its weight is about 0.6 of its length down), so it swings with a period of a
## second and a half and the longer ones slowly. You set it going by passing: your speed through the closet, weighted by how
## close you go (within REACH of the hook, squared), plus a shove away if you actually brush it. The next garment on the rail
## is dragged along by a little, so a push runs down the rail. Damping is a cloth's, a swing dies in about six seconds.
## ax is the angle it hangs toward +x of the closet's frame, az toward +z (about the rail, and along it).
func _process(dt: float) -> void:
	if swing.is_empty() or dt <= 0.0 or room == null or me == null:
		return
	dt = minf(dt, 0.05)
	if sconce != null:      # the candle breathes
		_t += dt
		sconce.light_energy = 0.28 * (0.93 + 0.05 * sin(_t * 7.3) + 0.03 * sin(_t * 12.9 + 1.0))
		sconce_flame.scale = Vector3(1.0, 1.0 + 0.12 * sin(_t * 9.1), 1.0)
	var here: Vector3 = g.to_local(me.global_position)
	here.y = 0.0
	if _was == Vector3.INF:
		_was = here
	var vel := (here - _was) / dt
	if vel.length() > 6.0:      # a jump of place (a door, the hatch, a test putting you down): no push
		vel = Vector3.ZERO
	_was = here
	_walk = _walk.lerp(vel, minf(1.0, dt * 12.0))
	if me.has_method("occupied") and me.occupied():
		_walk = Vector3.ZERO
	var n := swing.size()
	for i in n:
		var s: Dictionary = swing[i]
		var hook: Vector2 = s.hook
		var off := Vector2(here.x, here.z) - hook
		var d := off.length()
		if d < REACH:
			var near := pow(1.0 - d / REACH, 2.0)
			# moved by the air and the sleeve of whoever walks by: along their way, a bit more across a close pass
			s.vx += _walk.x * near * 1.5 * s.cloth / maxf(0.5, s.len)
			s.vz += _walk.z * near * 1.5 * s.cloth / maxf(0.5, s.len)
			if d < 0.32:      # brushed: shoved away from you
				var away := -off.normalized() if d > 0.01 else Vector2.RIGHT
				s.vx += away.x * (0.32 - d) * 14.0 * dt
				s.vz += away.y * (0.32 - d) * 14.0 * dt
	for i in n:
		var s: Dictionary = swing[i]
		var wn := sqrt(GRAV / (0.6 * maxf(0.3, float(s.len))))      # the pendulum's own rate
		var zeta := 0.11
		var ax_f := -wn * wn * float(s.ax) - 2.0 * zeta * wn * float(s.vx)
		var az_f := -wn * wn * float(s.az) - 2.0 * zeta * wn * float(s.vz)
		# the neighbours on the rail drag a garment along (and are dragged back)
		for j in [i - 1, i + 1]:
			if j >= 0 and j < n and absf(float(swing[j].hook.x) - float(s.hook.x)) < 0.05 and absf(float(swing[j].hook.y) - float(s.hook.y)) < 0.3:
				ax_f += 6.0 * (float(swing[j].ax) - float(s.ax))
				az_f += 6.0 * (float(swing[j].az) - float(s.az))
		s.vx += ax_f * dt
		s.vz += az_f * dt
		s.ax = clampf(float(s.ax) + float(s.vx) * dt, -SWAY_MAX, SWAY_MAX)
		s.az = clampf(float(s.az) + float(s.vz) * dt, -SWAY_MAX, SWAY_MAX)
		if absf(float(s.ax)) + absf(float(s.az)) + absf(float(s.vx)) + absf(float(s.vz)) < 0.0004:
			s.ax = 0.0
			s.az = 0.0
			s.vx = 0.0
			s.vz = 0.0
		var node: Node3D = s.node
		# toward +x is a turn about +z, toward +z a turn about -x (in the closet's frame, after the garment's own yaw)
		node.basis = Basis(Vector3(0, 0, 1), float(s.ax)) * Basis(Vector3(1, 0, 0), -float(s.az)) * Basis(Vector3.UP, float(s.yaw))

## the most any garment is swung out now (for the check)
func swing_now() -> float:
	var m := 0.0
	for s in swing:
		m = maxf(m, maxf(absf(float(s.ax)), absf(float(s.az))))
	return m

## put the garment nearest `at` (the closet's frame) swinging, as a push of `speed` m/s along `dir` would (for the check)
func push(at: Vector3, dir: Vector3, speed: float) -> void:
	var best := -1
	var bd := 1e9
	for i in swing.size():
		var d := Vector2(at.x, at.z).distance_to(swing[i].hook)
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		swing[best].vx += dir.x * speed
		swing[best].vz += dir.z * speed

# ---------------------------------------------------------------- the light by the door
## The cloak on its peg hung in the dark: the closet's one lamp is by the hatch at the far end, and the shelf over the pegs
## shades the cloak from the room's lights. A brass wall candle-sconce above the pegs, flame and all, lights it (the little
## warm light has no shadows: the shelf, wall and cloak all stand in its way, and it only has to reach the cloak and the
## door's end of the closet).
func _light_the_pegs() -> void:
	var brass := Kit.pbr("brass_aged", Color.WHITE, 0.2, 0.5, 0.9, 0.4)
	var wax := Kit.flat(Color(0.93, 0.88, 0.74), 0.7)
	var at := Vector3(0.79, 1.93, 2.3)      # the sconce's back plate, on the wall above the pegs' end nearest the door
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.05, 0.006), Vector2(0.03, 0.014), Vector2(0.0, 0.016)]), 16), brass, at).rotation.z = PI / 2
	var arm := PackedVector3Array()      # a scrolled arm out from the plate, curling up to a cup
	for i in 11:
		var t := float(i) / 10.0
		arm.append(at + Vector3(-0.02 - 0.12 * t, -0.015 * sin(t * PI) + 0.01 * t * t, 0.0))
	Kit.put(g, Castle.tube(arm, 0.006, 8), brass, Vector3.ZERO)
	var cup := at + Vector3(-0.14, 0.012, 0.0)
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.012), Vector2(0.02, 0.016), Vector2(0.0, 0.016)]), 16), brass, cup, "sconce cup")
	Kit.put(g, Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.011, 0.0), Vector2(0.011, 0.085), Vector2(0.0, 0.085)]), 12), wax, cup + Vector3(0, 0.016, 0), "sconce candle")
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.0075
	fm.height = 0.03
	flame.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color.BLACK
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.66, 0.28)
	fmat.emission_energy_multiplier = 7.0
	flame.material_override = fmat
	flame.position = cup + Vector3(0, 0.016 + 0.085 + 0.015, 0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(flame)
	var lamp := OmniLight3D.new()
	lamp.name = "SconceLight"
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 0.28
	lamp.omni_range = 2.2
	lamp.omni_attenuation = 1.4
	lamp.shadow_enabled = false
	lamp.position = flame.position
	g.add_child(lamp)
	sconce = lamp
	sconce_flame = flame

var sconce: OmniLight3D
var sconce_flame: MeshInstance3D
var _t := 0.0
