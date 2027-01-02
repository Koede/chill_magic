extends Node
## Shared joinery for the hand-dressed hall rooms (11 Dec 2026): the Candle Alcove, the Lamp Alcove and the Undercroft
## (wing_candle_alcove.gd, wing_lamp_alcove.gd, wing_undercroft.gd) were the generated "halls" boxes the Portrait Hall
## and the East Hall had been: painted walls, flat cards for ribs and lamps. Each of them now `extends` this file, which
## holds what the East Hall's rebuild (wing_east_hall.gd) did by hand:
##   - the castle's photographed CC0 PBR (model/polish/tex, albedo + normal + roughness), triplanar so pieces can be cut
##     anywhere without seams, oak with its grain running up on standing pieces
##   - batching: every static piece goes into one SurfaceTool per material and is committed as one mesh (_flush)
##   - blocking floor cells under furniture, so you walk round it (_block_rect)
##   - putting the generated pieces away (by name prefix), including the room polish's and the style kit's
##   - candles with a lit flame that the castle's rhythm can dim (flame_mats)
## A room script sets L (x), W (z), H, then builds in room coordinates (x east, z south, y up from the floor).

const Kit := preload("res://scripts/fine_kit.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")

var L := 6.0
var W := 6.0
var H := 3.6
var room: Node3D
var root: Node3D
var batches := {}
var upright := {}
var no_shadow := {}
var _blocks := {}
var blocked := 0
var rng := RandomNumberGenerator.new()
var t := 0.0

# ---------------------------------------------------------------- materials every hall shares

var plaster: StandardMaterial3D
var plaster_open: StandardMaterial3D
var oak: StandardMaterial3D
var oak_dark: StandardMaterial3D
var oak_beam: StandardMaterial3D
var boards: StandardMaterial3D
var flags: Array = []
var mortar: StandardMaterial3D
var stone: StandardMaterial3D
var iron: StandardMaterial3D
var lamp_iron: StandardMaterial3D
var brass: StandardMaterial3D
var wax: StandardMaterial3D
var wick: StandardMaterial3D
var flame: StandardMaterial3D
var velvet: StandardMaterial3D
var linen: StandardMaterial3D

func world(m: StandardMaterial3D) -> StandardMaterial3D:
	var d := m.duplicate()
	d.uv1_world_triplanar = true
	return d

func base_materials() -> void:
	plaster = Kit.pbr("plaster_limewash", Color("a49c8e"), 1.6, 0.6, 0.0, 1.0)
	plaster_open = plaster.duplicate()
	plaster_open.cull_mode = BaseMaterial3D.CULL_DISABLED
	for e in [["oak", "76665c", 0.7, 0.6], ["oak_dark", "4c4038", 0.6, 0.55], ["oak_beam", "5c4e44", 1.2, 0.72]]:
		var across := Kit.pbr("oak", Color(e[1]), e[2], 1.0, 0.0, e[3])
		var up := Kit.pbr("oak_upright", Color(e[1]), e[2], 1.0, 0.0, e[3])
		upright[across] = up
		set(e[0], across)
	boards = world(Kit.pbr("old_wood_floor", Color("b0a090"), 1.6, 0.9, 0.0, 0.85))
	boards.cull_mode = BaseMaterial3D.CULL_DISABLED
	for c in ["a8a296", "9a9284", "b0a690", "8e877c"]:
		flags.append(world(Kit.pbr("dressed_stone", Color(c), 0.8, 1.2, 0.0, 0.82)))
	mortar = world(Kit.pbr("rustic_stone_wall", Color("6a6258"), 1.0, 0.6, 0.0, 1.0))
	stone = Kit.pbr("dressed_stone", Color("ddd2bc"), 0.9, 0.9, 0.0, 0.9)
	iron = Kit.pbr("cast_iron", Color("d8d4ce"), 0.5, 0.9, 0.18, 0.6)      # low metal: no sky in here to reflect
	lamp_iron = iron.duplicate()
	brass = Kit.pbr("brass_aged", Color("c89a48"), 0.5, 0.6, 0.3, 0.45)
	wax = Kit.flat(Color("efe4cc"), 0.45).duplicate()
	wax.subsurf_scatter_enabled = true
	wax.subsurf_scatter_strength = 0.35
	wax.emission_enabled = true
	wax.emission = Color("4a2a10")
	wax.emission_energy_multiplier = 0.25
	wick = Kit.flat(Color("1a1410"), 0.9)
	flame = StandardMaterial3D.new()      # all light, no surface: black albedo + emission blooms (east hall notes)
	flame.albedo_color = Color(0.0, 0.0, 0.0)
	flame.roughness = 1.0
	flame.emission_enabled = true
	flame.emission = Color.WHITE
	flame.emission_texture = Soft.flame_ramp()
	flame.uv1_scale = Vector3(1.0, 5.9, 1.0)      # the lathe counts v in quarter metres up the profile
	flame.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	flame.emission_energy_multiplier = 7.0
	flame.disable_receive_shadows = true
	velvet = Kit.pbr("velour_velvet", Color("5a1824"), 0.5, 0.5, 0.0, 0.9)
	linen = Kit.pbr("rough_linen", Color("d8ccb4"), 0.5, 0.6, 0.0, 1.0)

# ---------------------------------------------------------------- the generated room, put away

func walk_all(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		walk_all(c, out)

## hide every mesh of the room (generated model, polish, style kit) whose name starts with one of `prefixes` or is in `exact`
func hide_old(prefixes: Array, exact: Array) -> void:
	var all := []
	walk_all(room, all)
	for m in all:
		if root != null and root.is_ancestor_of(m):
			continue
		var nm := str(m.name)
		var gone: bool = nm in exact
		for p in prefixes:
			if nm.begins_with(p):
				gone = true
		if gone:
			m.visible = false
			m.set_meta("aim_hidden", true)

## the room polish's own pieces (boxes, props) for this room, when the dress replaces all of them
func hide_polish() -> void:
	var p := room.get_node_or_null("Polish")
	if p == null:
		return
	var all := []
	walk_all(p, all)
	for m in all:
		m.visible = false
		m.set_meta("aim_hidden", true)

# ---------------------------------------------------------------- batching

func block_mesh(size: Vector3, bevel: float) -> ArrayMesh:
	var k := "%s|%.4f" % [size, bevel]
	if not _blocks.has(k):
		_blocks[k] = Kit.block(size, bevel)
	return _blocks[k]

func add(mat: Material, mesh: Mesh, xf: Transform3D) -> void:
	if not batches.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[mat] = st
	# a batch made of an indexed mesh (a TorusMesh, any primitive) first and unindexed ones after drops every unindexed
	# triangle (SurfaceTool keeps the first's indices only), so the primitives are flattened first
	batches[mat].append_from(_flat(mesh), 0, xf)

var _flats := {}

func _flat(mesh: Mesh) -> Mesh:
	if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] == null:
		return mesh      # already plain triangles
	var id := mesh.get_instance_id()
	if not _flats.has(id):
		var st := SurfaceTool.new()
		st.create_from(mesh, 0)
		st.deindex()
		_flats[id] = st.commit()
		_flats["keep_%d" % id] = mesh      # held so the id is not reused
	return _flats[id]

func box(mat: Material, size: Vector3, at: Vector3, bevel := 0.006, yaw := 0.0) -> void:
	if upright.has(mat) and size.y > maxf(size.x, size.z):
		mat = upright[mat]
	add(mat, block_mesh(size, bevel), Transform3D(Basis(Vector3.UP, yaw), at))

## a box from corner to corner (axis aligned, room coordinates)
func span(mat: Material, a: Vector3, b: Vector3, bevel := 0.006) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	box(mat, hi - lo, (lo + hi) / 2.0, bevel)

## a beam of section `th` x `th2` (th2 defaults to th) from a to b, in any direction. Its th2 side is the one more
## nearly vertical for a rib that rises
func beam(mat: Material, a: Vector3, b: Vector3, th: float, bevel := 0.006, th2 := -1.0) -> void:
	var d := b - a
	var len_ := d.length()
	if len_ < 0.001:
		return
	var y := d / len_
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	add(mat, block_mesh(Vector3(th, len_, th if th2 < 0.0 else th2), bevel), Transform3D(Basis(x, y, z), (a + b) / 2.0))

## a rib along a curve given as points: a chain of beams a hair longer than each step so the joints close
func rib(mat: Material, pts: Array, w: float, h: float, bevel := 0.01) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ext := (b - a).normalized() * 0.012
		beam(mat, a - ext, b + ext, w, bevel, h)

func torus_mesh(r: float, tube: float, rings := 24, sides := 8) -> ArrayMesh:
	var k := "torus|%.4f|%.4f|%d|%d" % [r, tube, rings, sides]
	if not _blocks.has(k):
		var tm := TorusMesh.new()
		tm.inner_radius = r - tube
		tm.outer_radius = r + tube
		tm.rings = rings
		tm.ring_segments = sides
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tm.get_mesh_arrays())
		_blocks[k] = am
	return _blocks[k]

## a ring lying flat (normal up) or turned by `basis`
func ring(mat: Material, at: Vector3, r: float, tube: float, basis := Basis.IDENTITY, rings := 28) -> void:
	add(mat, torus_mesh(r, tube, rings), Transform3D(basis, at))

## a chain hanging from `a` down to `b`: links alternate edge on and face on
func chain(mat: Material, a: Vector3, b: Vector3, link := 0.045, tube := 0.0045) -> void:
	var d := b - a
	var len_ := d.length()
	var n := maxi(1, int(len_ / (link * 0.78)))
	var y := d / len_
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
	var z := x.cross(y).normalized()
	for i in n:
		var c := a + d * ((i + 0.5) / n)
		var turn := Basis(y, PI / 2.0 * float(i % 2))
		# a torus lies flat (normal y): stand it so its plane contains the chain's line
		var stand := Basis(x, y, z) * turn * Basis(Vector3(1, 0, 0), PI / 2.0)
		var tm := Transform3D(stand.scaled_local(Vector3(0.62, 1.0, 1.0)), c)
		add(mat, torus_mesh(link * 0.5, tube, 10, 6), tm)

## a round rod of radius r from a to b (iron bars, chains' links, candle arms)
func rod(mat: Material, a: Vector3, b: Vector3, r: float, sides := 8) -> void:
	var d := b - a
	var len_ := d.length()
	if len_ < 0.001:
		return
	var k := "rod|%.4f|%.4f|%d" % [r, len_, sides]
	if not _blocks.has(k):
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = len_
		cm.radial_segments = sides
		cm.rings = 1
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cm.get_mesh_arrays())
		_blocks[k] = am
	var y := d / len_
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	add(mat, _blocks[k], Transform3D(Basis(x, y, z), (a + b) / 2.0))

## a turned piece at `at`, upright (or turned by `basis`)
func turned(mat: Material, profile: PackedVector2Array, at: Vector3, sides := 16, basis := Basis.IDENTITY) -> void:
	add(mat, Kit.lathe(profile, sides), Transform3D(basis, at))

## the batched pieces made since the last flush, as meshes under `pivot` (a Node3D at a room position), kept in room
## coordinates so the pivot can swing them about itself (a hanging lamp on its chain)
func flush_into(pivot: Node3D) -> void:
	for mat in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[mat].commit()
		mi.material_override = mat
		mi.position = -pivot.position
		if mat == lamp_iron or no_shadow.has(mat):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
	batches.clear()

func flush() -> void:
	for mat in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[mat].commit()
		mi.material_override = mat
		var b := mi.mesh.get_aabb()
		if mat == lamp_iron or no_shadow.has(mat) or (b.size.y < 0.06 and b.end.y < 0.08 and b.size.x * b.size.z > 4.0):      # (nothing lies under a floor for it to shade)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "dress_%d" % root.get_child_count()
		root.add_child(mi)
	batches.clear()

var glass: StandardMaterial3D

## an iron lantern hanging from the vault at (x, z), its hat at height y
func lantern(x: float, z: float, y: float, top: float, rose := true, link := 0.045) -> MeshInstance3D:
	if glass == null:
		glass = StandardMaterial3D.new()
		glass.albedo_color = Color(1.0, 0.82, 0.5, 0.22)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.05
		glass.emission_enabled = true
		glass.emission = Color(1.0, 0.66, 0.3)
		glass.emission_energy_multiplier = 0.6
		no_shadow[glass] = true
	# the rose where the chain meets the plaster, the chain, the ring and the hat
	if rose:
		turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.015), Vector2(0.02, 0.035), Vector2(0.0, 0.04)]), Vector3(x, top - 0.04, z), 12, Basis(Vector3(1, 0, 0), PI))
	chain(iron, Vector3(x, top - 0.04, z), Vector3(x, y + 0.17, z), link, link * 0.1)
	ring(iron, Vector3(x, y + 0.16, z), 0.03, 0.006, Basis(Vector3(1, 0, 0), PI / 2.0), 14)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.17, 0.012), Vector2(0.13, 0.03), Vector2(0.07, 0.085), Vector2(0.03, 0.12), Vector2(0.015, 0.16), Vector2(0.0, 0.16)]), Vector3(x, y, z), 20)
	var r := 0.085
	var y1 := y - 0.32
	for k in 4:      # the posts
		var a := PI / 4.0 + TAU * k / 4.0
		var c := Vector3(x + cos(a) * r * 1.2, 0, z + sin(a) * r * 1.2)
		rod(iron, Vector3(c.x, y1, c.z), Vector3(c.x, y, c.z), 0.0075, 8)
	for k in 4:      # glass between the posts, a little inside them
		var a := TAU * k / 4.0
		var c := Vector3(x + cos(a) * r * 0.86, (y + y1) / 2.0, z + sin(a) * r * 0.86)
		add(glass, block_mesh(Vector3(0.17, y - y1 - 0.02, 0.004), 0.0), Transform3D(Basis(Vector3.UP, -a + PI / 2.0), c))
	# the base: a dished plate with a spike for the candle, and a ring round it
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, -0.03), Vector2(0.14, -0.012), Vector2(0.15, 0.0), Vector2(0.0, 0.02)]), Vector3(x, y1, z), 18)
	ring(iron, Vector3(x, y1 + 0.012, z), 0.108, 0.005, Basis.IDENTITY, 24)
	return candle(Vector3(x, y1 + 0.02, z), 0.19, 0.0205)


# ---------------------------------------------------------------- the walkable floor

## mark the cells under a w x d footprint centred on (x, z) as not walkable
func block_rect(x: float, z: float, w: float, d: float) -> void:
	var g: Dictionary = room.data.grid
	var arr: PackedByteArray = str(g.levels[0].cells).to_utf8_buffer()
	var c: float = g.cell
	for j in range(maxi(0, int((z - d - g.z0) / c)), mini(int(g.nz), int((z + d - g.z0) / c) + 2)):
		for i in range(maxi(0, int((x - w - g.x0) / c)), mini(int(g.nx), int((x + w - g.x0) / c) + 2)):
			var px: float = g.x0 + i * c
			var pz: float = g.z0 + j * c
			if absf(px - x) <= w / 2.0 + 0.2 and absf(pz - z) <= d / 2.0 + 0.2 and arr[j * int(g.nx) + i] == 49:
				arr[j * int(g.nx) + i] = 48
				blocked += 1
	g.levels[0].cells = arr.get_string_from_utf8()

# ---------------------------------------------------------------- walls' own frames

## a wall's frame: u along it, v up, w out into the room. "n" z = 0, "s" z = W, "w" x = 0, "e" x = L
func frame(wall: String) -> Transform3D:
	match wall:
		"n": return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), Vector3(0, 0, 0))
		"s": return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(L, 0, W))
		"w": return Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(0, 0, W))
		_: return Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(L, 0, 0))

func wall_len(wall: String) -> float:
	return L if wall in ["n", "s"] else W

## where a point given in room coordinates along a wall is, as u in that wall's frame
func u_of(wall: String, room_xz: float) -> float:
	match wall:
		"n": return room_xz
		"s": return L - room_xz
		"w": return W - room_xz
		_: return room_xz

## a box between two corners given in a wall's frame (u, v, w)
func wspan(mat: Material, f: Transform3D, a: Vector3, b: Vector3, bevel := 0.006) -> void:
	span(mat, f * a, f * b, bevel)

## the runs of a wall between its openings: `holes` as [[u0, u1], ...] in the wall's u
func runs(wall: String, holes: Array) -> Array:
	var length := wall_len(wall)
	holes = holes.duplicate()
	holes.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	var from := 0.0
	for h in holes:
		if h[0] - from > 0.05:
			out.append([from + 0.01, h[0] - 0.01])
		from = maxf(from, h[1])
	if length - from > 0.05:
		out.append([from + 0.01, length - 0.01])
	return out

# ---------------------------------------------------------------- floors

## flagstones in courses along x, of uneven length, chamfered and bedded in mortar, from (x0, z0) to (x1, z1)
func flag_floor(x0: float, z0: float, x1: float, z1: float, courses: Array, len_lo := 0.48, len_hi := 0.92) -> void:
	span(mortar, Vector3(x0 - 0.05, -0.05, z0 - 0.05), Vector3(x1 + 0.05, 0.004, z1 + 0.05), 0.0)
	var z := z0
	var ci := 0
	while z < z1 - 0.01:
		var cw: float = minf(courses[ci % courses.size()], z1 - z)
		var x := x0 - rng.randf_range(0.0, 0.3)
		while x < x1:
			var len_ := rng.randf_range(len_lo, len_hi)
			var a := maxf(x, x0)
			var b := minf(x + len_, x1)
			if b - a > 0.06:
				var th := 0.028 + rng.randf_range(-0.003, 0.003)
				var tilt := rng.randf_range(-0.004, 0.004)
				var f: StandardMaterial3D = flags[rng.randi() % flags.size()]
				var xf := Transform3D(Basis(Vector3(1, 0, 0), tilt) * Basis(Vector3(0, 0, 1), tilt * 0.7), Vector3((a + b) / 2.0, th / 2.0 - 0.002, z + cw / 2.0))
				add(f, block_mesh(Vector3(b - a - 0.012, th, cw - 0.012), 0.009), xf)
			x += len_
		z += cw
		ci += 1

# ---------------------------------------------------------------- candles

func candle_mesh(tall: float, r := 0.016) -> ArrayMesh:
	var k := "candle|%.3f|%.3f" % [tall, r]
	if not _blocks.has(k):
		# a little taper and a cupped top where the wax has burned down round the wick, with a drip down one side
		_blocks[k] = Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r * 0.97, tall * 0.6), Vector2(r * 0.94, tall - 0.004),
			Vector2(r * 0.78, tall), Vector2(r * 0.4, tall - 0.006), Vector2(0.0, tall - 0.008)]), 12)
	return _blocks[k]

func flame_mesh() -> ArrayMesh:
	if not _blocks.has("flame"):
		_blocks["flame"] = Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.006, 0.004), Vector2(0.008, 0.012), Vector2(0.0055, 0.024), Vector2(0.0, 0.036)]), 10)
	return _blocks["flame"]

## a candle standing at `at` (its foot): wax, wick, a drip; and its flame as a node of its own (returned) so it can
## flicker and be put out
func candle(at: Vector3, tall: float, r := 0.016, lit := true) -> MeshInstance3D:
	add(wax, candle_mesh(tall, r), Transform3D(Basis.IDENTITY, at))
	var drip_a := rng.randf() * TAU
	box(wax, Vector3(0.006, rng.randf_range(0.02, tall * 0.4), 0.005), at + Vector3(cos(drip_a) * r * 0.95, tall - 0.03, sin(drip_a) * r * 0.95), 0.002, -drip_a)
	rod(wick, at + Vector3(0, tall - 0.008, 0), at + Vector3(0, tall + 0.008, 0), 0.0012, 4)
	if not lit:
		return null
	var fl := MeshInstance3D.new()
	fl.mesh = flame_mesh()
	fl.material_override = flame
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.position = at + Vector3(0, tall + 0.002, 0)
	fl.name = "dress_flame"
	root.add_child(fl)
	return fl

## a candle flame's flicker: the height and a little lean, by its own phase
func flicker(fl: Node3D, phase: float, k := 1.0) -> void:
	var s := 1.0 + 0.1 * sin(t * 11.0 + phase * 9.0) + 0.05 * sin(t * 23.0 + phase * 3.0)
	fl.scale = Vector3(k, k * s, k)
	fl.rotation.z = 0.06 * sin(t * 3.1 + phase * 5.0)

func hour() -> float:
	return float(CastleTime.at(room).get("hour", 12.0))


# ---------------------------------------------------------------- panelling

## dark oak panelling along a wall from u0 to u1 to `top`: skirting, raised fields in bevelled mouldings, a cap that is a
## shelf. Over 1.9 m it is two tiers, with linenfold above (as the East Hall's)
func panelled(wall: String, u0: float, u1: float, top: float) -> void:
	var f := frame(wall)
	var d := 0.04
	var tall := top > 1.9
	wspan(oak_dark, f, Vector3(u0, 0.0, 0.0), Vector3(u1, top - 0.08, d), 0.0)
	wspan(oak_dark, f, Vector3(u0, 0.0, 0.0), Vector3(u1, 0.16, d + 0.028), 0.006)
	wspan(oak_dark, f, Vector3(u0, 0.165, 0.0), Vector3(u1, 0.178, d + 0.016), 0.003)
	wspan(oak_dark, f, Vector3(u0, top - 0.2, 0.0), Vector3(u1, top - 0.08, d + 0.02), 0.006)
	wspan(oak_dark, f, Vector3(u0, top - 0.08, 0.0), Vector3(u1, top - 0.035, d + 0.05), 0.012)
	wspan(oak_dark, f, Vector3(u0, top - 0.035, 0.0), Vector3(u1, top, d + 0.035), 0.012)
	if tall:
		wspan(oak_dark, f, Vector3(u0, 0.86, 0.0), Vector3(u1, 0.96, d + 0.02), 0.006)
	var bays := maxi(1, roundi((u1 - u0) / 0.6))
	var bw := (u1 - u0) / bays
	var v_mid := 0.86 if tall else top - 0.2
	for k in bays + 1:
		var u := u0 + k * bw
		wspan(oak_dark, f, Vector3(maxf(u - 0.04, u0), 0.16, 0.0), Vector3(minf(u + 0.04, u1), top - 0.2, d + 0.016), 0.004)
	for k in bays:
		var cu := u0 + (k + 0.5) * bw
		var iw := bw - 0.08
		if iw < 0.12:
			continue
		wspan(oak, f, Vector3(cu - iw / 2.0 + 0.03, 0.22, 0.0), Vector3(cu + iw / 2.0 - 0.03, v_mid - 0.04, d + 0.026), 0.014)
		panel_moulding(f, cu, iw, 0.2, v_mid - 0.02, d)
		if tall:
			wspan(oak, f, Vector3(cu - iw / 2.0 + 0.01, 0.98, 0.0), Vector3(cu + iw / 2.0 - 0.01, top - 0.22, d + 0.008), 0.0)
			panel_moulding(f, cu, iw, 0.97, top - 0.21, d)
			var folds := 5
			var fw := (iw - 0.07) / folds
			for i in folds:
				var fu := cu - (iw - 0.07) / 2.0 + (i + 0.5) * fw
				var deep := 0.012 + 0.008 * float(i % 2)
				wspan(oak, f, Vector3(fu - fw * 0.42, 1.08, d), Vector3(fu + fw * 0.42, top - 0.32, d + deep), 0.008)
				for e in [1.08, top - 0.32]:
					wspan(oak, f, Vector3(fu - fw * 0.46, e - 0.018, d), Vector3(fu + fw * 0.46, e + 0.018, d + deep + 0.006), 0.009)

func panel_moulding(f: Transform3D, cu: float, iw: float, v0: float, v1: float, d: float) -> void:
	for s in [-1.0, 1.0]:
		wspan(oak_dark, f, Vector3(cu + s * iw / 2.0 - 0.014, v0, 0.0), Vector3(cu + s * iw / 2.0 + 0.014, v1, d + 0.022), 0.005)
	wspan(oak_dark, f, Vector3(cu - iw / 2.0, v0, 0.0), Vector3(cu + iw / 2.0, v0 + 0.026, d + 0.022), 0.005)
	wspan(oak_dark, f, Vector3(cu - iw / 2.0, v1 - 0.026, 0.0), Vector3(cu + iw / 2.0, v1, d + 0.022), 0.005)

# ---------------------------------------------------------------- a groined vault over a rectangle

## the ceiling of a groin vault: two barrels crossing, the room's void their union, so the surface is the higher of the two
## arches. Height at (x, z). spring where the arches start, rise how far they climb, (x0..x1, z0..z1) the bay
func vault_y(x: float, z: float, x0: float, z0: float, x1: float, z1: float, spring: float, rise: float, cloister := false) -> float:
	var ax := clampf((x - (x0 + x1) / 2.0) / ((x1 - x0) / 2.0), -1.0, 1.0)
	var az := clampf((z - (z0 + z1) / 2.0) / ((z1 - z0) / 2.0), -1.0, 1.0)
	var a := sqrt(1.0 - ax * ax)
	var b := sqrt(1.0 - az * az)
	return spring + rise * (minf(a, b) if cloister else maxf(a, b))      # a cloister vault (a dome on a square) is the lower, a groin the higher

## the plaster webs of the vault as one mesh (viewed from below, so wound to face down), in `mat`
func vault_mesh(mat: Material, x0: float, z0: float, x1: float, z1: float, spring: float, rise: float, n := 40, cloister := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n:
		for i in n:
			var xa := lerpf(x0, x1, float(i) / n)
			var xb := lerpf(x0, x1, float(i + 1) / n)
			var za := lerpf(z0, z1, float(j) / n)
			var zb := lerpf(z0, z1, float(j + 1) / n)
			var p := [Vector3(xa, vault_y(xa, za, x0, z0, x1, z1, spring, rise, cloister), za), Vector3(xb, vault_y(xb, za, x0, z0, x1, z1, spring, rise, cloister), za),
				Vector3(xb, vault_y(xb, zb, x0, z0, x1, z1, spring, rise, cloister), zb), Vector3(xa, vault_y(xa, zb, x0, z0, x1, z1, spring, rise, cloister), zb)]
			for tri in [[0, 2, 1], [0, 3, 2]]:
				var a: Vector3 = p[tri[0]]
				var b: Vector3 = p[tri[1]]
				var c: Vector3 = p[tri[2]]
				# seen from below the plaster must be the front face (Godot's front is clockwise, whose cross product points away
				# from the viewer: up), with the normal pointing down at the room. Wound the other way round, a double-sided
				# material flips the normal of every fragment it sees from below and the whole vault is lit as if it faced up.
				var nrm := (b - a).cross(c - a).normalized()
				if nrm.y < 0.0:
					var tmp := b
					b = c
					c = tmp
					nrm = -nrm
				nrm = -nrm
				for v in [a, b, c]:
					st.set_normal(nrm)
					st.set_uv(Vector2(v.x, v.z))
					st.add_vertex(v)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.name = "dress_vault"
	root.add_child(mi)

# ---------------------------------------------------------------- a sea window in the south wall (z = W)

const WindowSky := preload("res://scripts/window_sky.gd")
var pane_mat: ShaderMaterial

## the south wall, built not painted: plaster in pieces round a window opening through its 0.3 m (doors sit on its face)
func south_wall_with_window(wx: float, half: float, sill: float, head: float) -> void:
	var z0 := W
	var z1 := W + 0.3
	span(plaster, Vector3(-0.3, 0.0, z0), Vector3(wx - half, H, z1), 0.0)
	span(plaster, Vector3(wx - half, 0.0, z0), Vector3(wx + half, sill, z1), 0.0)
	span(plaster, Vector3(wx - half, head, z0), Vector3(wx + half, H, z1), 0.0)
	span(plaster, Vector3(wx + half, 0.0, z0), Vector3(L + 0.3, H, z1), 0.0)

## a splayed stone reveal, mullion and transom, oak casements with leaded bars, a hood mould, and the room's own sea shader
## set back in the wall, following the castle's clock (window_sky.gd); an oak window seat under it when `seat`
func south_window(wx: float, half: float, sill: float, head: float, seat := true) -> void:
	var x0 := wx - half
	var x1 := wx + half
	var z0 := W
	var gz := W + 0.2
	for s in [-1.0, 1.0]:
		var xs: float = wx + s * half
		for k in 4:
			var y0 := sill + k * (head - sill) / 4.0
			var y1 := sill + (k + 1) * (head - sill) / 4.0
			span(stone, Vector3(minf(xs, xs - s * 0.07), y0 + 0.002, z0), Vector3(maxf(xs, xs - s * 0.07), y1 - 0.002, gz - 0.02), 0.006)
		span(stone, Vector3(xs - 0.09 if s < 0 else xs, sill - 0.02, z0 - 0.03), Vector3(xs if s < 0 else xs + 0.09, head + 0.02, z0 + 0.02), 0.01)
	span(stone, Vector3(x0 - 0.12, sill - 0.08, z0 - 0.06), Vector3(x1 + 0.12, sill - 0.02, gz), 0.01)
	span(stone, Vector3(x0, sill - 0.02, z0), Vector3(x1, sill + 0.02, gz), 0.006)
	span(stone, Vector3(x0, head - 0.06, z0), Vector3(x1, head, gz - 0.02), 0.006)
	span(stone, Vector3(x0 - 0.16, head, z0 - 0.05), Vector3(x1 + 0.16, head + 0.08, z0 + 0.04), 0.014)
	for s in [-1.0, 1.0]:
		var lx: float = wx + s * (half + 0.16)
		span(stone, Vector3(minf(lx, lx - s * 0.07), head - 0.16, z0 - 0.05), Vector3(maxf(lx, lx - s * 0.07), head + 0.08, z0 + 0.04), 0.012)
	span(stone, Vector3(wx - 0.045, sill, gz - 0.06), Vector3(wx + 0.045, head - 0.06, gz + 0.04), 0.012)
	var ty := sill + (head - sill) * 0.68
	span(stone, Vector3(x0, ty - 0.04, gz - 0.06), Vector3(x1, ty + 0.04, gz + 0.04), 0.012)
	for lx in [[x0 + 0.005, wx - 0.045], [wx + 0.045, x1 - 0.005]]:
		for ly in [[sill + 0.02, ty - 0.04], [ty + 0.04, head - 0.06]]:
			var a: float = lx[0]
			var b: float = lx[1]
			var c: float = ly[0]
			var e: float = ly[1]
			span(oak_dark, Vector3(a, c, gz - 0.015), Vector3(a + 0.04, e, gz + 0.015), 0.004)
			span(oak_dark, Vector3(b - 0.04, c, gz - 0.015), Vector3(b, e, gz + 0.015), 0.004)
			span(oak_dark, Vector3(a, c, gz - 0.015), Vector3(b, c + 0.04, gz + 0.015), 0.004)
			span(oak_dark, Vector3(a, e - 0.04, gz - 0.015), Vector3(b, e, gz + 0.015), 0.004)
			var rows := maxi(1, int((e - c) / 0.2))
			for i in range(1, rows):
				var y := c + i * (e - c) / rows
				span(iron, Vector3(a + 0.04, y - 0.004, gz - 0.006), Vector3(b - 0.04, y + 0.004, gz + 0.002), 0.001)
			span(iron, Vector3((a + b) / 2.0 - 0.004, c + 0.04, gz - 0.006), Vector3((a + b) / 2.0 + 0.004, e - 0.04, gz + 0.002), 0.001)
	span(iron, Vector3(wx - 0.09, sill + 0.55, gz - 0.035), Vector3(wx - 0.06, sill + 0.62, gz - 0.015), 0.003)
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(half * 2.0, head - sill)
	pane.mesh = q
	pane.name = "win_hall_sea"
	pane.position = Vector3(wx, (sill + head) / 2.0, gz + 0.01)
	pane.rotation.y = PI
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)
	var m: ShaderMaterial = room._window(pane)
	m.set_shader_parameter("uMirror", 1.0)
	m.set_shader_parameter("uSide", 0.0)
	m.set_shader_parameter("uSea", 1.0)
	m.set_shader_parameter("uForest", 0.0)
	m.set_shader_parameter("uRain", 0.35 if RainyDay.raining() else 0.12)
	m.set_shader_parameter("uT", Vector3(0.45, 0.0, 0.0))
	pane.material_override = m
	pane_mat = m
	WindowSky.apply(m, hour(), RainyDay.raining())
	if seat:
		var sz0 := W - 0.5
		span(oak_dark, Vector3(x0 - 0.05, 0.0, sz0), Vector3(x1 + 0.05, 0.08, W + 0.02), 0.006)
		span(oak, Vector3(x0 - 0.05, 0.08, sz0), Vector3(x1 + 0.05, 0.4, sz0 + 0.04), 0.006)
		span(oak_dark, Vector3(x0 - 0.08, 0.4, sz0 - 0.03), Vector3(x1 + 0.08, 0.45, W + 0.02), 0.01)
		box(velvet, Vector3(half * 2.0 - 0.06, 0.09, 0.46), Vector3(wx, 0.495, sz0 + 0.24), 0.04)
		block_rect(wx, sz0 + 0.25, half * 2.0 + 0.1, 0.5)

## a pane's sky is the castle's hour (the window shader's day, dusk and night)
func sky_tick() -> void:
	if pane_mat != null:
		WindowSky.apply(pane_mat, hour(), RainyDay.raining())

# ---------------------------------------------------------------- shapes from functions (Moonwell, Gull Turret)

## a surface from f(u, v) -> Vector3 on an nu x nv grid (u closes on itself when wrap), its normals worked out from the
## surface and turned away from `mid`, every triangle wound to face the same way as its normals
func surf(f: Callable, nu: int, nv: int, mid: Vector3, wrap := true) -> ArrayMesh:
	var cols := nu if wrap else nu + 1
	var P := []
	for j in nv + 1:
		for i in cols:
			P.append(f.call(float(i) / nu, float(j) / nv))
	var N := []
	for j in nv + 1:
		for i in cols:
			var il := (i + cols - 1) % cols if wrap else maxi(i - 1, 0)
			var ir := (i + 1) % cols if wrap else mini(i + 1, cols - 1)
			var du: Vector3 = P[j * cols + ir] - P[j * cols + il]
			var dv: Vector3 = P[mini(j + 1, nv) * cols + i] - P[maxi(j - 1, 0) * cols + i]
			var n := du.cross(dv)
			var p: Vector3 = P[j * cols + i]
			if n.length_squared() < 1e-12:
				n = p - mid
			if n.dot(p - mid) < 0.0:
				n = -n
			N.append(n.normalized())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv:
		for i in nu:
			var i2 := (i + 1) % cols if wrap else i + 1
			var a := j * cols + i
			var b := j * cols + i2
			var c := (j + 1) * cols + i
			var d := (j + 1) * cols + i2
			for tri in [[a, b, d], [a, d, c]]:
				var p0: Vector3 = P[tri[0]]
				var p1: Vector3 = P[tri[1]]
				var p2: Vector3 = P[tri[2]]
				var g := (p1 - p0).cross(p2 - p0)
				if g.length_squared() < 1e-14:
					continue
				var order: Array = tri
				if g.dot(N[tri[0]] + N[tri[1]] + N[tri[2]]) > 0.0:      # Godot's front faces wind clockwise: their cross product points in
					order = [tri[0], tri[2], tri[1]]
				for k in order:
					st.set_normal(N[k])
					st.set_uv(Vector2(float(k % cols) / nu, float(k / cols) / nv))
					st.add_vertex(P[k])
	return st.commit()

## a flat shape `outline` (a closed loop in the x/y plane) made solid `depth` deep, standing on z 0..depth
func _plate(outline: PackedVector2Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(outline)
	for side in [0.0, depth]:
		for i in range(0, tris.size(), 3):
			var ids := [tris[i], tris[i + 1], tris[i + 2]]
			var p0 := outline[ids[0]]
			var p1 := outline[ids[1]]
			var p2 := outline[ids[2]]
			var up := (p1 - p0).cross(p2 - p0) > 0.0
			var front: bool = side > 0.0
			var order := [0, 1, 2] if up != front else [0, 2, 1]
			for o in order:
				var q := outline[ids[o]]
				st.set_normal(Vector3(0, 0, 1) if front else Vector3(0, 0, -1))
				st.add_vertex(Vector3(q.x, q.y, side))
	var n := outline.size()
	var ccw := 0.0
	for i in n:
		ccw += outline[i].cross(outline[(i + 1) % n])
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var out := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized() * (1.0 if ccw > 0.0 else -1.0)
		var quad := [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, depth), Vector3(a.x, a.y, depth)]
		for tri in [[0, 1, 2], [0, 2, 3]]:
			var p0: Vector3 = quad[tri[0]]
			var g: Vector3 = (quad[tri[1]] - p0).cross(quad[tri[2]] - p0)
			var order: Array = tri if g.dot(out) < 0.0 else [tri[0], tri[2], tri[1]]
			for k in order:
				st.set_normal(out)
				st.add_vertex(quad[k])
	return st.commit()


# ---- leaded stone windows (the Gull Turret, the Attic Loft)

var dressed_stone: StandardMaterial3D
var lead_came: StandardMaterial3D
var pane_glass: StandardMaterial3D

## the glazing's materials: dressed stone for the reveals and mullions (tinted), lead for the cames, and clear glass
## with no diffuse at all (only its reflection shows: a lit diffuse made a grey veil over the night)
func glazing_materials(stone_tint := Color("f2efe8")) -> void:
	dressed_stone = world(Kit.pbr("dressed_stone", stone_tint, 0.9, 0.9, 0.0, 0.85))
	lead_came = Kit.pbr("cast_iron", Color("6a6e72"), 0.3, 0.5, 0.6, 0.5)
	pane_glass = StandardMaterial3D.new()
	pane_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane_glass.albedo_color = Color(0.0, 0.0, 0.0, 0.08)
	pane_glass.roughness = 0.04
	pane_glass.metallic_specular = 0.6
	pane_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	no_shadow[pane_glass] = true

## a stone-mullioned window through a wall's hole u0..u1, sill..head: dressed-stone jambs, head and outer sill, an oak
## inner sill board, mullions into lights about 0.7 wide and a transom, each light leaded (glazing_materials() first)
func leaded_window(wall: String, u0: float, u1: float, sill: float, head: float, depth := 0.32, transom := -1.0) -> void:
	var f := frame(wall)
	# the reveal: dressed-stone jambs, a stone head and an outer sill that sheds the rain
	for s in [0, 1]:
		var u: float = u0 if s == 0 else u1
		var du := 0.14 if s == 0 else -0.14
		wspan(dressed_stone, f, Vector3(minf(u, u + du), sill, -depth), Vector3(maxf(u, u + du), head, 0.02), 0.01)
	wspan(dressed_stone, f, Vector3(u0, head - 0.16, -depth), Vector3(u1, head, 0.02), 0.01)
	wspan(dressed_stone, f, Vector3(u0 - 0.04, sill - 0.08, -depth - 0.08), Vector3(u1 + 0.04, sill, -0.12), 0.012)
	wspan(oak, f, Vector3(u0 - 0.06, sill - 0.04, -0.14), Vector3(u1 + 0.06, sill, 0.05), 0.008)      # the inner sill board
	var a := u0 + 0.14
	var b := u1 - 0.14
	# stone mullions into lights about 0.7 wide, and a transom
	var lights := maxi(1, roundi((b - a) / 0.72))
	var lw := (b - a) / lights
	var glass_w := -0.2
	for k in range(1, lights):
		var u := a + k * lw
		wspan(dressed_stone, f, Vector3(u - 0.05, sill, -0.27), Vector3(u + 0.05, head - 0.16, -0.1), 0.008)
	var tr := transom if transom > 0.0 else sill + (head - sill) * 0.68
	wspan(dressed_stone, f, Vector3(a, tr - 0.05, -0.27), Vector3(b, tr + 0.05, -0.1), 0.008)
	for k in lights:
		var l0 := a + k * lw + (0.05 if k > 0 else 0.0)
		var l1 := a + (k + 1) * lw - (0.05 if k < lights - 1 else 0.0)
		for band in [[sill, tr - 0.05], [tr + 0.05, head - 0.16]]:
			leaded_light(f, l0, l1, band[0], band[1], glass_w)

## one light of leaded glass between u0..u1, v0..v1, in the plane w: the pane, its lead frame, and diamond quarries
func leaded_light(f: Transform3D, u0: float, u1: float, v0: float, v1: float, w: float) -> void:
	wspan(pane_glass, f, Vector3(u0, v0, w - 0.003), Vector3(u1, v1, w + 0.003), 0.0)
	for e in [[Vector3(u0, v0, w), Vector3(u1, v0, w)], [Vector3(u0, v1, w), Vector3(u1, v1, w)], [Vector3(u0, v0, w), Vector3(u0, v1, w)], [Vector3(u1, v0, w), Vector3(u1, v1, w)]]:
		rod(lead_came, f * e[0], f * e[1], 0.008, 6)
	# the diamond lattice: two families of lines at about 60 degrees, clipped to the light
	var step := 0.15
	var k := 1.7      # rise over run of the lattice lines
	for dir in [1.0, -1.0]:
		var c := -10.0
		while c < 10.0:
			# line v = v0 + dir * k * (u - (u0 + c)), clipped
			var pts := []
			for u in [u0, u1]:
				var v: float = v0 + dir * k * (u - (u0 + c))
				if v >= v0 - 0.0001 and v <= v1 + 0.0001:
					pts.append(Vector2(u, v))
			for v in [v0, v1]:
				var u: float = u0 + c + (v - v0) / (dir * k)
				if u >= u0 - 0.0001 and u <= u1 + 0.0001:
					pts.append(Vector2(u, v))
			if pts.size() >= 2:
				var p0: Vector2 = pts[0]
				var p1: Vector2 = pts[0]
				for p in pts:
					if p.distance_to(p0) > p1.distance_to(p0):
						p1 = p
				if p0.distance_to(p1) > 0.02:
					rod(lead_came, f * Vector3(p0.x, p0.y, w), f * Vector3(p1.x, p1.y, w), 0.0035, 4)
			c += step

# ---------------------------------------------------------------- soft things and instruments (Great Stair, Gull Turret)

## a photographed cloth's relief and sheen with a flat dye of its own (the photographs' own colours, the linen's blue and
## the satin's orange, would show through any tint)
func undyed(m: StandardMaterial3D, c: Color) -> StandardMaterial3D:
	var d: StandardMaterial3D = m.duplicate()
	d.albedo_texture = null
	d.albedo_color = c
	return d

## a stuffed cushion w x d, h thick at its middle: square-ish in plan, its faces domed, thin at the seam and pinched in at
## the corners where the cover is sewn (a superellipse in plan, a full curve in section)
func cushion_mesh(w: float, d: float, h: float, square := 0.35) -> ArrayMesh:
	var k := "cushion|%.3f|%.3f|%.3f|%.2f" % [w, d, h, square]
	if not _blocks.has(k):
		var sp := func(a: float, e: float) -> float: return signf(a) * pow(absf(a), e)
		_blocks[k] = surf(func(u: float, v: float) -> Vector3:
			var th := u * TAU
			var ph := -PI / 2.0 + v * PI
			var cx: float = sp.call(cos(th), square)
			var sz: float = sp.call(sin(th), square)
			var r := pow(maxf(cos(ph), 0.0), 0.55)
			var corner := absf(cx * sz)
			var y := sin(ph) * h * 0.5 * (1.0 - 0.5 * corner * corner) * (1.0 - 0.18 * r)
			return Vector3(w * 0.5 * cx * r, y, d * 0.5 * sz * r), 40, 14, Vector3.ZERO)
	return _blocks[k]

## a brass spyglass on an oak tripod: three legs from round `foot` (on the floor) to a turned head 1.04 m up, the draw
## tubes stepping down from the objective to the eyepiece `eye`, wooden grips, a brace from the head
func spyglass(foot: Vector3, eye: Vector3, objective: Vector3, spread := 0.3) -> void:
	var head := foot + Vector3(0, 1.04, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var toe := foot + Vector3(cos(a) * spread, 0.0, sin(a) * spread)
		beam(oak, head + Vector3(0, -0.02, 0), toe, 0.032, 0.006, 0.026)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.014, 0.03), Vector2(0.0, 0.035)]), toe, 10)
	turned(brass, PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.05, -0.05), Vector2(0.055, -0.02), Vector2(0.03, 0.0), Vector2(0.03, 0.06), Vector2(0.0, 0.08)]), head, 18)
	var axis := (objective - eye).normalized()
	var bs := Basis(Vector3.UP.cross(axis).normalized(), Vector3.UP.angle_to(axis))
	var span_ := eye.distance_to(objective)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.016, 0.03), Vector2(0.018, 0.08), Vector2(0.024, 0.09),
		Vector2(0.024, 0.26), Vector2(0.031, 0.27), Vector2(0.031, 0.48), Vector2(0.038, 0.49), Vector2(0.038, span_ - 0.1), Vector2(0.044, span_ - 0.09),
		Vector2(0.044, span_), Vector2(0.04, span_), Vector2(0.0, span_ - 0.01)]), eye, 24, bs)
	for v in [0.09, 0.27, 0.49, span_ - 0.25]:
		turned(oak_dark, PackedVector2Array([Vector2(0.0, v), Vector2(0.043, v), Vector2(0.043, v + 0.05), Vector2(0.0, v + 0.05)]), eye, 20, bs)
	rod(brass, head + Vector3(0, 0.06, 0), eye + axis * 0.55, 0.012, 8)
