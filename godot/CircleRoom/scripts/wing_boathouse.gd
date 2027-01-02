extends "res://scripts/shell_props.gd"
## The Boathouse, made as it is made (12 Dec 2026). Its rock walls, pebble floor and light are the crystal-cave style's
## (style_kit.gd). What stood in it was the polish layer's: a teal plane on the floor for water with a boat of tilted
## boxes on it, a teal plane and a glowing card outside the doors for the sea and the sky, a box for lockers, a box for a
## coil of rope, a lattice of sticks for a net, discs for a lifebuoy. Now:
##   slip      a real slip let into the floor: the boards stop at oak copings, rock walls go down to the water (40 cm
##             below the floor, "the slap of water under the boards"), fender posts, mooring rings; the water lit, rippling
##             and clear enough to see the bed and the boat's bottom; it runs out under the sea doors to the open sea
##   boat      a clinker-built rowing boat, its strakes lapped, painted blue with a white sheer strake and red below the
##             waterline, oak inside: keel, stem, transom, ribs, risers, thwarts, bottom boards, gunwales and rowlocks.
##             It rides in the slip on the swell as the old one did, and lies to a stern line
##   outside   the sea to the horizon and the castle's own sky (the window sky, by the hour and the weather), two piles
##   and       lockers with louvred doors, a stack of slatted crates, a coil of hawser flaked down, oars on hooks, a sea
##             bench, a joiner's bench with its leg vice and tools on the wall, a lifebuoy with its grab line, a net that
##             stirs in the draught
## The slip lies east of where Iver Holm stands (he keeps his feet dry); the fish swim in it now, not over the boards.
## `--noboatdress` shows the old room.

const SX0 := 3.1      # the slip: x from SX0 to SX1, z from SZ0 out to the sea doors
const SX1 := 5.1
const SZ0 := 1.9
const SZ1 := 5.5
const WATER := -0.42
const BED := -1.15
const BX := 4.1      # the boat: its centreline, stern (transom) and length
const BZ := 2.25
const BL := 3.05
var floor_mat: Material
var rock_mat: Material
var boat_node: Node3D
var paint_blue: StandardMaterial3D
var paint_white: StandardMaterial3D
var paint_red: StandardMaterial3D
var hemp: StandardMaterial3D

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noboatdress"):
		return
	cfg = {"L": 7.0, "W": 5.5, "H": 3.0, "seed": 91, "lamp_scale": 1.25, "fill": 1.15,
		"kill": [[1.35, -0.05, 1.95, 5.25, 0.05, 5.55],      # the teal plane for the slip's water
			[-6.2, -0.05, 5.4, 14.2, 0.05, 19.6], [-16.2, -0.6, 19.85, 24.2, 8.6, 20.15],      # the sea plane and the sky card
			[1.05, -0.6, 6.05, 1.35, 1.0, 6.35], [5.25, -0.6, 6.05, 5.55, 1.0, 6.35],      # the piles
			[4.2, -0.01, 0.15, 6.2, 0.895, 0.85], [4.2, 0.8, 0.8, 4.5, 1.0, 1.0],      # the workbench and its vice (not the letter and compass on it)
			[4.35, 1.25, -0.01, 6.05, 1.95, 0.12], [3.2, 1.78, -0.01, 3.4, 1.9, 0.15],      # the tool board, the buoy's peg
			[3.0, 1.2, 0.05, 3.6, 1.95, 0.2],      # the lifebuoy's discs
			[5.55, 0.2, 0.35, 6.35, 0.42, 0.65],      # the pots under the bench
			[6.35, -0.01, 2.7, 7.0, 0.98, 4.35],      # the sea bench
			[0.6, -0.01, 2.85, 1.3, 1.3, 3.55],      # the crates
			[-0.05, 1.2, 1.1, 0.15, 2.3, 2.1],      # a glowing card for a window in the rock behind the lockers
			[0.6, 2.05, -0.01, 2.4, 2.25, 0.15]],      # the net's floats
		"kill_names": ["hull_", "net_"]}
	build_props_only(r)
	prop_materials()
	var nf: MeshInstance3D = room.nodes.get("n_floor")
	var nw: MeshInstance3D = room.nodes.get("n_wall_n")
	floor_mat = _mat_of(nf)
	rock_mat = _mat_of(nw)
	hide_nodes(["n_floor", "prop_lockers", "prop_rope_coil", "prop_oars"])
	hemp = cloth_of("linen", Color("b09868"), 0.1)
	paint_blue = Kit.pbr("oak", Color("4e7090"), 0.6, 0.5, 0.0, 0.5)
	paint_white = Kit.pbr("oak", Color("ece6d8"), 0.6, 0.4, 0.0, 0.45)
	paint_red = Kit.pbr("oak", Color("7a3428"), 0.6, 0.5, 0.0, 0.6)
	_floor_and_slip()
	_sea()
	_boat()
	_lockers()
	_crates()
	_hawser(Vector3(0.9, 0.0, 4.4))
	_oars()
	_sea_bench()
	_workbench()
	_lifebuoy(Vector3(3.3, 1.53, 0.075))
	var net := own_node("boathouse_net", func(): hung_net("n", 0.66, 2.24, 2.15, 1.45, 0.08))
	join_mover(net, "net_")
	_fish_and_birds()
	block_rect((SX0 + SX1) / 2.0, (SZ0 + SZ1) / 2.0, SX1 - SX0 + 0.1, SZ1 - SZ0 + 0.1)
	finish_props()

## the material a style laid on an exported surface (its painted rock or pebble, drawn in world metres: it carries over)
func _mat_of(n: MeshInstance3D) -> Material:
	if n == null:
		return stone
	if n.get_surface_override_material(0) != null:
		return n.get_surface_override_material(0)
	if n.material_override != null:
		return n.material_override
	return n.mesh.surface_get_material(0)

## the floor round the slip (the style's own pebble), oak copings at its edges, rock walls down past the water to the
## bed, fender posts, iron rings to make fast to; the quay's face where the floor meets the sea doors
func _floor_and_slip() -> void:
	var c := 0.2      # the copings' width
	for q in [[0.0, 0.0, SX0 - c, L], [SX1 + c, 0.0, L, L], [SX0 - c, 0.0, SX1 + c, SZ0 - c]]:
		var zz: float = W if q[3] == L else q[3]
		_slab(floor_mat, Vector3(q[0], -0.14, q[1]), Vector3(q[2], 0.0, zz))
	# the copings: oak baulks round the slip, flush with the floor
	span(oak_beam, Vector3(SX0 - c, -0.14, SZ0 - c), Vector3(SX0, 0.0, SZ1), 0.012)
	span(oak_beam, Vector3(SX1, -0.14, SZ0 - c), Vector3(SX1 + c, 0.0, SZ1), 0.012)
	span(oak_beam, Vector3(SX0, -0.14, SZ0 - c), Vector3(SX1, 0.0, SZ0), 0.012)
	# the slip's walls, from under the copings to the bed, and the bed
	_slab(rock_mat, Vector3(SX0 - 0.3, BED, SZ0 - 0.3), Vector3(SX0, -0.14, SZ1))
	_slab(rock_mat, Vector3(SX1, BED, SZ0 - 0.3), Vector3(SX1 + 0.3, -0.14, SZ1))
	_slab(rock_mat, Vector3(SX0, BED, SZ0 - 0.3), Vector3(SX1, -0.14, SZ0))
	var bed_m := world(Kit.pbr("monastery_stone_floor", Color("3c4440"), 1.0, 1.0, 0.0, 0.9))
	_slab(bed_m, Vector3(SX0, BED - 0.1, SZ0), Vector3(SX1, BED, SZ1 + 0.4))
	# the quay's face under the doors where there is floor, not slip
	_slab(rock_mat, Vector3(1.3, BED, SZ1), Vector3(SX0 - c, -0.14, SZ1 + 0.3))
	_slab(rock_mat, Vector3(SX1 + c, BED, SZ1), Vector3(5.35, -0.14, SZ1 + 0.3))
	span(oak_beam, Vector3(1.3, -0.14, SZ1 - 0.02), Vector3(SX0 - c, 0.0, SZ1 + 0.12), 0.012)      # a fender along it
	# fender posts down the slip's sides, weed-dark below the water
	var weed := Kit.pbr("oak", Color("3a4a36"), 0.6, 1.0, 0.0, 0.9)
	var z := SZ0 + 0.35
	while z < SZ1 - 0.1:
		for x in [SX0 + 0.06, SX1 - 0.06]:
			span(oak_dark, Vector3(x - 0.06, WATER + 0.08, z - 0.07), Vector3(x + 0.06, -0.005, z + 0.07), 0.01)
			span(weed, Vector3(x - 0.058, BED, z - 0.068), Vector3(x + 0.058, WATER + 0.08, z + 0.068), 0.01)
		z += 0.95
	for p in [Vector3(SX0 - 0.1, 0.0, 2.6), Vector3(SX1 + 0.1, 0.0, 2.6), Vector3((SX0 + SX1) / 2.0, 0.0, SZ0 - 0.1), Vector3(SX1 + 0.1, 0.0, 4.6)]:
		turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.025, 0.012), Vector2(0.0, 0.016)]), p, 10)
		ring(iron, p + Vector3(0.0, 0.01, 0.0), 0.045, 0.007, Basis.IDENTITY, 16)      # a deck ring lying in its eye
	# the water: in the slip, and out under the doors to the sea
	_water(Vector3(SX0, WATER, SZ0), Vector3(SX1, WATER, SZ1))

## a box of `m` from a to b, its faces carrying the style's world-space drawing
func _slab(m: Material, a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = b - a
	mi.mesh = bm
	mi.material_override = m
	mi.position = (a + b) / 2.0
	root.add_child(mi)

## lit, rippling water over [a, b] (the bath water's surface in the sea's colours, clear enough to see the bed; it is not
## drawn inside the boat, whose waterline marks the stencil: corvain_sea.gdshader)
var _water_m: ShaderMaterial
func _water(a: Vector3, b: Vector3) -> void:
	if _water_m == null:
		_water_m = ShaderMaterial.new()
		_water_m.shader = load("res://shaders/corvain_sea.gdshader")      # the long swell, so it is not a flat teal sheet
		_water_m.set_shader_parameter("shallow", Color(0.17, 0.36, 0.37))
		_water_m.set_shader_parameter("deep", Color(0.03, 0.11, 0.13))
		_water_m.set_shader_parameter("scale", 2.2)      # the slip is sheltered: a small, quick sea
		_water_m.set_shader_parameter("strength", 0.9)
		_water_m.set_shader_parameter("foam", 0.12)
		var ws := WindowSky.at(hour(), RainyDay.raining())      # the same sky lies on the water as stands over it
		_water_m.set_shader_parameter("haze", Color(0.09, 0.14, 0.24).lerp(Color(0.6, 0.67, 0.73), ws.day).lerp(Color(0.9, 0.62, 0.45), ws.gold * 0.8).lerp(Color(0.42, 0.45, 0.48), 0.6 * ws.day if RainyDay.raining() else 0.0))
		_water_m.set_shader_parameter("haze_from", 14.0)      # it pales toward the far sky instead of ending on a ruled line
		_water_m.set_shader_parameter("haze_to", 90.0)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(b.x - a.x, b.z - a.z)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	mi.mesh = pm
	mi.material_override = _water_m
	mi.position = Vector3((a.x + b.x) / 2.0, a.y, (a.z + b.z) / 2.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "boathouse_water"
	root.add_child(mi)

## out of the sea doors: the sea to the horizon over a dark bed, two oak piles, and the castle's sky (the window sky)
func _sea() -> void:
	_water(Vector3(-40.0, WATER, SZ1), Vector3(47.0, WATER, 70.0))
	var deep := world(Kit.pbr("monastery_stone_floor", Color("1a2628"), 2.0, 0.6, 0.0, 1.0))
	_slab(deep, Vector3(-40.0, -2.2, SZ1 + 0.3), Vector3(47.0, -2.0, 70.0))
	for p in [Vector3(1.2, 0.0, 6.2), Vector3(5.4, 0.0, 6.2)]:
		var weed := Kit.pbr("oak", Color("3a4a36"), 0.6, 1.0, 0.0, 0.9)
		turned(oak_beam, PackedVector2Array([Vector2(0.0, WATER), Vector2(0.11, WATER), Vector2(0.1, 0.9), Vector2(0.06, 0.96), Vector2(0.0, 0.97)]), Vector3(p.x, 0.0, p.z), 14)
		turned(weed, PackedVector2Array([Vector2(0.0, -2.0), Vector2(0.115, -2.0), Vector2(0.112, WATER + 0.06), Vector2(0.0, WATER + 0.06)]), Vector3(p.x, 0.0, p.z), 14)
		ring(iron, Vector3(p.x, 0.75, p.z), 0.105, 0.012, Basis.IDENTITY, 20)
	# the sky: the castle's window sky (by the hour and the weather) on three far walls round the sea, so it is there however
	# slant you look out of the doors
	_sky("s", Vector2(160.0, 60.0), Vector3(3.5, 8.0, 69.0))
	_sky("e", Vector2(70.0, 60.0), Vector3(47.0, 8.0, 36.0))
	_sky("w", Vector2(70.0, 60.0), Vector3(-40.0, 8.0, 36.0))

func _sky(wall: String, size: Vector2, at: Vector3) -> void:
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	pane.mesh = q
	pane.name = "win_boathouse_sea_" + wall
	root.add_child(pane)
	pane.transform = Transform3D(frame(wall).basis, at)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = room._window(pane)
	m.set_shader_parameter("uMirror", 1.0)
	m.set_shader_parameter("uSide", 0.0)
	m.set_shader_parameter("uSea", 1.0)
	m.set_shader_parameter("uForest", 0.0)
	m.set_shader_parameter("uNoForest", 1.0)      # open sea to the horizon, no forest beyond it
	m.set_shader_parameter("uRain", 0.35 if RainyDay.raining() else 0.12)
	pane.material_override = m
	WindowSky.apply(m, hour(), RainyDay.raining())

# ------------------------------------------------------------------ the boat

func _hb(s: float) -> float:      # half the beam at s (0 the transom, 1 the stem)
	return 0.6 * pow(maxf(0.0, sin(PI * (0.18 + 0.82 * s))), 0.7)      # closing to nothing at the stem

func _keel(s: float) -> float:
	return WATER - 0.2 + 0.17 * pow(maxf(0.0, (s - 0.6) / 0.4), 2.0) + 0.05 * pow(maxf(0.0, (0.15 - s) / 0.15), 2.0)

func _sheer(s: float) -> float:
	return WATER + 0.42 + 0.12 * pow(s - 0.45, 2.0) / 0.3

## a point on the hull at s along, v up the side (0 the keel, 1 the sheer), out by `off` from the planking's line
func _hull_pt(s: float, v: float, side: float, off := 0.0) -> Vector3:
	var k := _keel(s)
	var y := k + (_sheer(s) - k) * v
	var x := maxf(0.0, _hb(s) * pow(v, 0.32 + 0.55 * s * s) + off)
	return Vector3(BX + side * x, y, BZ + s * BL)

func _boat() -> void:
	boat_node = own_node("boathouse_boat", func() -> void:
		var lap := 0.014
		var st := SurfaceTool.new()
		var stations := 30
		var rows := []      # [v, lap offset, strake]
		for k in 5:
			for t in [0.0, 0.34, 0.67, 1.0]:
				rows.append([(k + t) / 5.0, lap * (1.0 - t), k])
		var mats := [paint_red, paint_blue, paint_blue, paint_blue, paint_white]
		for k in 5:      # the outside, a strake at a time (each its own paint), lands stepped where one laps the next
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for side in [-1.0, 1.0]:
				for i in stations:
					var s0 := float(i) / stations
					var s1 := float(i + 1) / stations
					for j in rows.size() - 1:
						if rows[j][2] != k or rows[j + 1][2] != k:
							continue
						var a := _hull_pt(s0, rows[j][0], side, rows[j][1])
						var b := _hull_pt(s1, rows[j][0], side, rows[j][1])
						var c := _hull_pt(s1, rows[j + 1][0], side, rows[j + 1][1])
						var d := _hull_pt(s0, rows[j + 1][0], side, rows[j + 1][1])
						var hint := a - Vector3(BX, _sheer(s0), a.z)
						_quad(st, a, b, c, d, _facing(a, b, c, hint), [Vector2(a.z, a.y), Vector2(b.z, b.y), Vector2(c.z, c.y), Vector2(d.z, d.y)])
					if k > 0:      # the land: the lower edge of this strake standing proud of the one below
						var j0 := k * 4
						var e0 := _hull_pt(s0, rows[j0][0], side, 0.0)
						var e1 := _hull_pt(s1, rows[j0][0], side, 0.0)
						var f1 := _hull_pt(s1, rows[j0][0], side, lap)
						var f0 := _hull_pt(s0, rows[j0][0], side, lap)
						_quad(st, e0, e1, f1, f0, Vector3(0, -1, 0), [Vector2(e0.z, 0), Vector2(e1.z, 0), Vector2(f1.z, 0.02), Vector2(f0.z, 0.02)])
			st.generate_tangents()
			add(mats[k], st.commit(), Transform3D.IDENTITY)
		# the inside: smooth, oak, 18 mm in from the planking
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-1.0, 1.0]:
			for i in stations:
				var s0 := float(i) / stations
				var s1 := float(i + 1) / stations
				for j in 14:
					var v0 := j / 14.0
					var v1 := (j + 1) / 14.0
					var a := _hull_pt(s0, v0, side, -0.018)
					var b := _hull_pt(s1, v0, side, -0.018)
					var c := _hull_pt(s1, v1, side, -0.018)
					var d := _hull_pt(s0, v1, side, -0.018)
					var hint := Vector3(BX, _sheer(s0), a.z) - a
					_quad(st, a, b, c, d, _facing(a, b, c, hint), [Vector2(a.z, a.y), Vector2(b.z, b.y), Vector2(c.z, c.y), Vector2(d.z, d.y)])
		st.generate_tangents()
		add(oak, st.commit(), Transform3D.IDENTITY)
		_transom()
		# the keel and the stem: one oak backbone, the stem curving up to its head
		var spine := []
		for i in 21:
			var s := 0.96 * i / 20.0
			spine.append(Vector3(BX, _keel(s) - 0.03, BZ + s * BL))
		for i in 8:
			var a := PI / 2.0 * (i + 1) / 8.0
			var s := 0.96 + 0.04 * sin(a)
			spine.append(Vector3(BX, lerpf(_keel(0.96) - 0.03, _sheer(1.0) + 0.06, 1.0 - cos(a)), BZ + s * BL + 0.03 * sin(a)))
		rib(oak_dark, spine, 0.06, 0.06, 0.01)
		# gunwales, risers, ribs, thwarts, bottom boards, rowlocks
		for side in [-1.0, 1.0]:
			var g := []
			var rs := []
			for i in 25:
				var s := 0.99 * i / 24.0
				g.append(_hull_pt(s, 1.0, side, 0.006) + Vector3(0, 0.012, 0))
				rs.append(_hull_pt(s, 0.62, side, -0.03))
			rib(oak_dark, g, 0.045, 0.035, 0.008)
			rib(oak, rs, 0.04, 0.022, 0.004)
		var s := 0.06
		while s < 0.9:
			var fr := []
			for j in 13:
				var v := float(j) / 12.0
				fr.append(_hull_pt(s, 1.0 - v, -1.0, -0.028))
			for j in range(1, 13):
				var v := float(j) / 12.0
				fr.append(_hull_pt(s, v, 1.0, -0.028))
			rib(oak, fr, 0.028, 0.02, 0.004)
			s += 0.075
		for ts in [0.24, 0.5, 0.74]:
			var y := _sheer(ts) - 0.2
			var vv := (y - _keel(ts)) / (_sheer(ts) - _keel(ts))
			var hw := absf(_hull_pt(ts, vv, 1.0, -0.03).x - BX)
			span(oak, Vector3(BX - hw, y - 0.03, BZ + ts * BL - 0.1), Vector3(BX + hw, y, BZ + ts * BL + 0.1), 0.006)
		for i in 3:      # the bottom boards: the outer two stop where she narrows towards the bow
			var x := BX + (i - 1) * 0.12
			var reach := 0.8 if i == 1 else 0.58
			var bb := []
			for k in 9:
				var bs := 0.12 + (reach - 0.12) * k / 8.0
				bb.append(Vector3(x, _keel(bs) + 0.07, BZ + bs * BL))
			rib(oak_dark, bb, 0.1, 0.018, 0.003)
		for side in [-1.0, 1.0]:      # rowlocks on the gunwale by the middle thwart
			var p := _hull_pt(0.56, 1.0, side, 0.0) + Vector3(0, 0.03, 0)
			for dz in [-0.035, 0.035]:
				rod(iron, p + Vector3(0, 0, dz), p + Vector3(0, 0.06, dz), 0.006, 6)
			rod(iron, p + Vector3(0, 0.06, -0.035), p + Vector3(0, 0.06, 0.035), 0.006, 6)
		# her oars shipped along the thwarts, and a bailer in the bottom
		for side in [-1.0, 1.0]:
			_oar(Vector3(BX + side * 0.22, _sheer(0.5) - 0.17, BZ + 0.3), Vector3(BX + side * 0.18, _sheer(0.5) - 0.17, BZ + 2.5))
		turned(Kit.flat(Color("6a7a7c"), 0.5), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.09, 0.09), Vector2(0.084, 0.09), Vector2(0.064, 0.008), Vector2(0.0, 0.008)]), Vector3(BX + 0.2, _keel(0.3) + 0.09, BZ + 0.3 * BL), 16)
	)
	var mid := Vector3(BX, WATER, BZ + BL / 2.0)
	boat_node.position = mid
	for c in boat_node.get_children():
		c.position = -mid
	boat_node.add_child(_waterline(mid))
	join_mover(boat_node, "hull")
	# her stern line to the ring at the slip's head, slack
	var a := Vector3(BX, _sheer(0.0) - 0.02, BZ - 0.03)
	var b := Vector3((SX0 + SX1) / 2.0, 0.02, SZ0 - 0.1)
	var pts := []
	for i in 13:
		var t := i / 12.0
		pts.append(a.lerp(b, t) + Vector3(0, -0.18 * sin(PI * t), 0))
	cord(hemp, pts, 0.01, 8)

## the boat's waterline: the hull's section at the water, filled, invisible; it marks the stencil so the water is not
## drawn inside her (she rides on the swell with it, as its child)
func _waterline(mid: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		var p := []
		for s in [float(i) / n, float(i + 1) / n]:
			var v := (WATER - _keel(s)) / (_sheer(s) - _keel(s))
			for side in [-1.0, 1.0]:
				p.append(_hull_pt(s, v, side) + Vector3(0, 0.004, 0) - mid)
		for q in [p[0], p[3], p[1], p[0], p[2], p[3]]:      # (two-sided: cull is off)
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hull_mask.gdshader")
	m.render_priority = -10      # before the water
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "boat_waterline"
	return mi

## the normal of a-b-c turned to face the way `hint` points
func _facing(a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9:
		return hint.normalized()
	n = n.normalized()
	return n if n.dot(hint) >= 0.0 else -n

## the transom: a board filling the stern's section, painted outside, oak in
func _transom() -> void:
	for face in [[paint_blue, -1.0, 0.0], [oak, 1.0, 0.02]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring_ := []
		for j in 16:
			ring_.append(_hull_pt(0.0, float(j) / 15.0, -1.0, 0.0))
		for j in range(15, -1, -1):
			ring_.append(_hull_pt(0.0, float(j) / 15.0, 1.0, 0.0))
		var cpt := Vector3(BX, (_keel(0.0) + _sheer(0.0)) / 2.0, BZ)
		var want := Vector3(0, 0, face[1])
		for j in ring_.size() - 1:
			var p0: Vector3 = ring_[j] + Vector3(0, 0, face[2])
			var p1: Vector3 = ring_[j + 1] + Vector3(0, 0, face[2])
			var cc := cpt + Vector3(0, 0, face[2])
			_quad(st, cc, p0, p1, cc, want, [Vector2(cc.x, cc.y), Vector2(p0.x, p0.y), Vector2(p1.x, p1.y), Vector2(cc.x, cc.y)])
		st.generate_tangents()
		add(face[0], st.commit(), Transform3D.IDENTITY)

## an oar from its grip (a) to the tip of its blade (b): a round loom, a leather where it bears in the rowlock, a flat blade
func _oar(a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	var len_ := (b - a).length()
	rod(oak, a, a + d * 0.14, 0.017, 10)      # the grip
	rod(oak, a + d * 0.14, a + d * (len_ - 0.62), 0.025, 10)      # the loom
	rod(cloth_of("book_leather", Color("6a4a30"), 0.2), a + d * 0.6, a + d * 0.78, 0.028, 10)
	rod(oak, a + d * (len_ - 0.62), a + d * (len_ - 0.5), 0.022, 10)
	var bc := a + d * (len_ - 0.25)
	var basis := Basis.looking_at(d, Vector3.UP)
	add(oak, block_mesh(Vector3(0.14, 0.016, 0.5), 0.006), Transform3D(basis, bc))

# ------------------------------------------------------------------ the rest

## lockers along the west wall: a painted carcass, four doors with louvred vents at the head, a plinth; the top 1.6 m up
func _lockers() -> void:
	var xf := on_wall("w", u_of("w", 2.2), 0.15)      # the middle of the run, its back 15 cm off the rock
	var m := Kit.pbr("oak", Color("5c7a70"), 0.6, 0.6, 0.0, 0.55)      # painted the boat-green of the doors outside
	ospan(m, xf, Vector3(-1.1, 0.08, 0.0), Vector3(1.1, 1.58, 0.5), 0.006)
	ospan(oak_dark, xf, Vector3(-1.1, 0.0, 0.03), Vector3(1.1, 0.08, 0.48), 0.004)
	ospan(m, xf, Vector3(-1.12, 1.58, -0.01), Vector3(1.12, 1.6, 0.52), 0.006)
	for i in 4:
		var cx := -1.1 + 0.275 + i * 0.55
		panel_door(m, xf, Vector3(cx, 0.82, 0.5), 0.52, 1.44, true)
		for k in 5:      # the vents: slats set at a slant in the door's head
			obox(oak_dark, xf * Transform3D(Basis(Vector3(1, 0, 0), 0.6), Vector3(cx, 1.36 + k * 0.035, 0.528)), Vector3.ZERO, Vector3(0.3, 0.004, 0.03), 0.001)
		obox(brass, xf, Vector3(cx, 1.47, 0.525), Vector3(0.07, 0.025, 0.003), 0.001)      # a number plate

## three slatted crates, stacked and turned a little each (the puzzle box stands on the top one)
func _crates() -> void:
	for k in 3:
		var y := k * 0.42
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(6.0 * k)), Vector3(1.0, y, 3.2))      # clear of the lockers
		_crate(xf, Vector3(0.55, 0.4, 0.5))
	block_rect(1.0, 3.2, 0.6, 0.55)

func _crate(xf: Transform3D, s: Vector3) -> void:
	var m := pine_m
	var hx := s.x / 2.0
	var hz := s.z / 2.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			ospan(oak, xf, Vector3(sx * hx - (0.04 if sx > 0 else 0.0), 0.0, sz * hz - (0.04 if sz > 0 else 0.0)), Vector3(sx * hx + (0.0 if sx > 0 else 0.04), s.y, sz * hz + (0.0 if sz > 0 else 0.04)), 0.004)
	for k in 3:      # slats round the sides with gaps
		var y0 := 0.02 + k * (s.y - 0.04) / 3.0
		var y1 := y0 + (s.y - 0.04) / 3.0 - 0.025
		for sz in [-1.0, 1.0]:
			ospan(m, xf, Vector3(-hx, y0, sz * hz - 0.008), Vector3(hx, y1, sz * hz + 0.008), 0.002)
		for sx in [-1.0, 1.0]:
			ospan(m, xf, Vector3(sx * hx - 0.008, y0, -hz), Vector3(sx * hx + 0.008, y1, hz), 0.002)
	for k in 4:      # the lid's boards
		var z0 := -hz + k * s.z / 4.0
		ospan(m, xf, Vector3(-hx, s.y - 0.018, z0 + 0.004), Vector3(hx, s.y, z0 + s.z / 4.0 - 0.004), 0.002)
	ospan(m, xf, Vector3(-hx, 0.0, -hz), Vector3(hx, 0.018, hz), 0.002)

## a coil of hawser flaked down in layers to 40 cm (things are left on its top)
func _hawser(c: Vector3) -> void:
	var r := 0.022
	for layer in 9:
		var pts := []
		var turns := 5.0
		var n := int(turns * 20)
		for i in n + 1:
			var a := TAU * i / 20.0 + layer * 0.7
			var rr := 0.13 + 0.24 * float(i) / n if layer % 2 == 0 else 0.37 - 0.24 * float(i) / n
			pts.append(c + Vector3(cos(a) * rr, r + layer * 2.0 * r * 0.95, sin(a) * rr))
		cord(hemp, pts, r, 8)
	block_rect(c.x, c.z, 0.78, 0.78)

## the spare oars on iron hooks on the east wall
func _oars() -> void:
	for k in 2:
		var y := 1.42 + k * 0.17
		_oar(Vector3(6.88, y, 1.35), Vector3(6.88, y, 3.75))
		for z in [1.7, 3.2]:
			rod(iron, Vector3(7.0, y - 0.03, z), Vector3(6.84, y - 0.03, z), 0.008, 6)
			rod(iron, Vector3(6.84, y - 0.03, z), Vector3(6.84, y + 0.02, z), 0.007, 6)

## the sea bench against the east wall: a seat 46 cm up, a back of two rails, a cushion
func _sea_bench() -> void:
	var xf := on_wall("e", 3.5, 0.0)      # local x along the wall (z), local z out into the room
	var m := oak
	ospan(m, xf, Vector3(-0.8, 0.41, 0.12), Vector3(0.8, 0.46, 0.62), 0.008)
	for u in [-0.68, 0.68]:
		ospan(oak_dark, xf, Vector3(u - 0.03, 0.0, 0.5), Vector3(u + 0.03, 0.41, 0.56), 0.004)
		ospan(oak_dark, xf, Vector3(u - 0.03, 0.0, 0.04), Vector3(u + 0.03, 0.98, 0.1), 0.004)
		ospan(oak_dark, xf, Vector3(u - 0.025, 0.3, 0.1), Vector3(u + 0.025, 0.34, 0.5), 0.003)
	for y in [0.66, 0.9]:
		ospan(m, xf, Vector3(-0.8, y - 0.04, 0.03), Vector3(0.8, y + 0.04, 0.1), 0.006)
	osoft(cloth_of("wool_rug", Color("8a4a40"), 0.3), xf, Vector3(0.0, 0.485, 0.38), Vector3(1.4, 0.05, 0.44), 0.02, 0.01)
	block_rect(6.62, 3.5, 0.65, 1.65)

## the joiner's bench along the north wall: a thick top on four legs, a shelf low down with three little kegs on it, a
## leg vice at its west end, and the tools on a rack on the wall over it
func _workbench() -> void:
	var m := oak
	span(m, Vector3(4.2, 0.83, 0.15), Vector3(6.2, 0.9, 0.85), 0.01)
	for x in [4.29, 6.11]:
		for z in [0.24, 0.76]:
			span(oak_dark, Vector3(x - 0.045, 0.0, z - 0.045), Vector3(x + 0.045, 0.83, z + 0.045), 0.006)
		span(oak_dark, Vector3(x - 0.035, 0.12, 0.24), Vector3(x + 0.035, 0.18, 0.76), 0.004)
	span(m, Vector3(4.3, 0.18, 0.22), Vector3(6.1, 0.22, 0.78), 0.004)
	span(oak_dark, Vector3(4.3, 0.74, 0.8), Vector3(6.1, 0.83, 0.84), 0.004)      # the front apron
	# the leg vice: a chop on the front leg, its wooden screw and tommy bar, a guide at the foot
	span(oak, Vector3(4.24, 0.0, 0.86), Vector3(4.42, 0.9, 0.92), 0.008)
	rod(oak_dark, Vector3(4.33, 0.72, 0.8), Vector3(4.33, 0.72, 1.02), 0.028, 12)
	rod(oak_dark, Vector3(4.18, 0.72, 1.0), Vector3(4.48, 0.72, 1.0), 0.012, 8)
	span(oak_dark, Vector3(4.31, 0.1, 0.84), Vector3(4.35, 0.14, 0.95), 0.003)
	for x in [5.55, 5.78, 6.0]:      # kegs of tar, nails, oakum, all on the shelf (it ends at 6.1)
		turned(oak, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.088, 0.09), Vector2(0.075, 0.18), Vector2(0.0, 0.18)]), Vector3(x - 0.02, 0.22, 0.5), 16)
		for y in [0.03, 0.15]:
			ring(iron_dark(), Vector3(x - 0.02, 0.22 + y, 0.5), 0.08 + (0.0 if y < 0.1 else -0.002), 0.004, Basis.IDENTITY, 18)
	block_rect(5.2, 0.5, 2.05, 0.75)
	# the rack: a batten on the wall with pegs; a saw, a mallet, chisels, a coil of marline
	span(oak_dark, Vector3(4.4, 1.62, 0.0), Vector3(6.0, 1.7, 0.04), 0.006)
	for x in [4.6, 4.9, 5.2, 5.5, 5.8]:
		rod(oak, Vector3(x, 1.66, 0.04), Vector3(x, 1.66, 0.11), 0.01, 6)
	var steel := Kit.pbr("cast_iron", Color("c8ccd0"), 0.4, 0.4, 0.25, 0.4)
	var saw := Transform3D(Basis(Vector3(0, 0, 1), 0.06), Vector3(4.6, 1.34, 0.06))
	add(steel, block_mesh(Vector3(0.12, 0.6, 0.002), 0.0), saw)
	add(oak, block_mesh(Vector3(0.11, 0.13, 0.022), 0.01), saw * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.34, 0.0)))
	rod(oak, Vector3(4.9, 1.64, 0.08), Vector3(4.9, 1.36, 0.08), 0.014, 8)      # the mallet
	add(oak_dark, block_mesh(Vector3(0.14, 0.08, 0.08), 0.01), Transform3D(Basis.IDENTITY, Vector3(4.9, 1.32, 0.08)))
	for k in 3:
		var x := 5.15 + k * 0.05
		rod(oak, Vector3(x, 1.6, 0.06), Vector3(x, 1.48, 0.06), 0.011, 8)
		add(steel, block_mesh(Vector3(0.012 + k * 0.006, 0.14, 0.004), 0.0), Transform3D(Basis.IDENTITY, Vector3(x, 1.41, 0.06)))
	for i in 6:
		ring(hemp, Vector3(5.8, 1.52 - i * 0.004, 0.08), 0.06 - i * 0.002, 0.004, Basis(Vector3(1, 0, 0), PI / 2.0 + 0.1), 16)

## a cork lifebuoy in red and white quarters with a grab line in four bights, on its peg
func _lifebuoy(c: Vector3) -> void:
	var b := Basis(Vector3(1, 0, 0), PI / 2.0)
	for q in 4:      # each quarter its own colour: a torus arc of 90 degrees
		var mat := Kit.pbr("rough_linen", Color("c84a30") if q % 2 == 0 else Color("ece6da"), 0.2, 0.5, 0.0, 0.7)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var R := 0.19
		var r := 0.055
		for i in 12:
			for j in 12:
				var a0 := (q + i / 12.0) * PI / 2.0
				var a1 := (q + (i + 1) / 12.0) * PI / 2.0
				var b0 := TAU * j / 12.0
				var b1 := TAU * (j + 1) / 12.0
				var P := func(a: float, bb: float) -> Vector3:
					return Vector3(cos(a) * (R + r * cos(bb)), sin(a) * (R + r * cos(bb)), r * sin(bb))
				var p00: Vector3 = P.call(a0, b0)
				var p10: Vector3 = P.call(a1, b0)
				var p11: Vector3 = P.call(a1, b1)
				var p01: Vector3 = P.call(a0, b1)
				var mid := (a0 + a1) / 2.0
				var hint: Vector3 = (p00 + p11) / 2.0 - Vector3(cos(mid), sin(mid), 0.0) * R
				_quad(st, p00, p10, p11, p01, _facing(p00, p10, p11, hint), [Vector2(a0, b0), Vector2(a1, b0), Vector2(a1, b1), Vector2(a0, b1)])
		st.generate_tangents()
		add(mat, st.commit(), Transform3D(Basis.IDENTITY, c + Vector3(0, 0, 0.0)))
	var line := []      # the grab line, seized at four points and hanging in bights between
	for i in 49:
		var a := TAU * i / 48.0 + PI / 4.0
		var bight := absf(sin(2.0 * (a - PI / 4.0)))
		line.append(c + Vector3(cos(a) * (0.25 + 0.03 * bight), sin(a) * (0.25 + 0.03 * bight), 0.0))
	cord(hemp, line, 0.006, 6)
	rod(oak_dark, Vector3(c.x, c.y + 0.2, 0.0), Vector3(c.x, c.y + 0.2, 0.1), 0.014, 8)      # its peg

## the fish swim in the slip now, under the water; the birds hop on the boards beside it, not over it
func _fish_and_birds() -> void:
	var p := room.get_node_or_null("Polish")
	if p == null or not ("_movers" in p):
		return
	for m in p._movers:
		if m.kind == "fish":
			m.home = Vector3(4.1, WATER - 0.4, SZ0 + 0.32)      # below her keel (-0.65), above the bed
			m.r = minf(float(m.r), 0.22)
		elif m.kind == "bird":
			var home := Vector3(5.75, 0.0, 1.35)
			m.home = home
			m.goal = home
			m.node.position = home
