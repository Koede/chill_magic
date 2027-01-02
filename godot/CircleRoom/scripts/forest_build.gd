extends RefCounted
## Builds the forest (scripts/forest.gd runs it) to docs/art_direction_forest_corvain.md: section 1b's bold picks (the
## Throat, the lifted graveyard, the grown gate and Stump Chapel, Wynn's stone aloft in the maple, foxfire night, watching
## trees, the root plate, antler markers), section 4 (the walk, the five tree kinds, four layers) and section 8's
## randomizer (wide ranges drawn toward the middle, rare wildcards, the neighbour rule). Seed: forest = 1931.
## Everything is procedural (no new model files): trees, ferns and stones are vertex-coloured meshes from
## scripts/forest_mesh.gd, drawn as MultiMesh batches per 40 m chunk with a near and a far mesh.

const World := preload("res://scripts/forest_world.gd")
const Mesh_ := preload("res://scripts/forest_mesh.gd")

const SEED := 1931
const CHUNK := 40.0
const GROUND_CHUNK := 32.0
const GROUND_STEP := 1.6
const FOXFIRE := Color("4fe0b5")

var host: Node3D
var world: World
var foliage: ShaderMaterial
var ground: ShaderMaterial
var water: ShaderMaterial
var mist: ShaderMaterial
var shaft_mat: ShaderMaterial
var pane_mat: StandardMaterial3D        # lantern glass: its glow follows the hour
var flame_mat: ShaderMaterial
var ghost_mat: StandardMaterial3D
var knot_sky_mat: StandardMaterial3D
var beam_mat: StandardMaterial3D
var knot_drips := []
var foxfire_mat: StandardMaterial3D     # the Throat's and the chapel's fungus veins: forest.gd wakes them at night (F5)
var sun_spot_mat: StandardMaterial3D    # coin-sized daylight through the Throat's knot-holes

var rng := RandomNumberGenerator.new()
var zone := FastNoiseLite.new()
var moss_n := FastNoiseLite.new()
var litter_n := FastNoiseLite.new()
var batches := {}                       # "name|variant|cx|cz" -> [[transform, custom], ...]
var blocks := {}                        # Vector2i cell -> [Vector3(x, z, r)]
var spots := {}                         # name -> Vector3 on the ground
var lamps := []                         # [OmniLight3D, base energy]
var nook_lamp: OmniLight3D
var nook_pane: MeshInstance3D
var candles := []                       # {"at", "light", "flame", "lit"}
var shafts := []                        # [MeshInstance3D, ground point, material]
var mists := []
var ankle_mists := []                   # the graveyard's mist threads, dusk and night only
var sun_spots := []                     # the Throat's knot-hole light, by day only
var counts := {}
var giants := []
var trees := 0
var mushroom_rings := []                # [Vector3 centre, radius]
var wisp_homes := []
var trail_wisps := []                   # where the first wisps show at dusk, on the side trails
var lifted := []                        # the graveyard's lifted stones: [Vector3 where, height above the ground]
var antlers := []                       # the way-markers (F8): [Vector3, is a side trail]

func k(h: String) -> Color:
	var c := Color(h)
	c.a = 0.0
	return c

func setup(h: Node3D, seed_ := SEED) -> void:
	host = h
	world = World.new()
	rng.seed = seed_
	zone.seed = seed_ + 31
	zone.frequency = 0.016
	zone.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	moss_n.seed = seed_ + 5
	moss_n.frequency = 0.045
	litter_n.seed = seed_ + 17
	litter_n.frequency = 0.14
	_materials()
	_ground()
	_puddles()
	_landmark_trees()
	_throat()
	_approach()
	_grown_gate()
	_trees()
	_root_plate()
	_undergrowth()
	_gate()
	_graveyard()
	_corners()
	_view_bench()
	_moon_circle()
	_elder_cedar()
	_antler_glade()
	_nook()
	_corvain_end()
	_antler_markers()
	_watching_trees()
	_commit_batches()
	_mist_and_shafts()
	_horizon()

func _materials() -> void:
	foliage = ShaderMaterial.new()
	foliage.shader = load("res://shaders/forest_foliage.gdshader")
	foliage.set_shader_parameter("bark_pic", load("res://model/forest/bark.jpg"))
	foliage.set_shader_parameter("bark_nor", load("res://model/forest/bark_nor.jpg"))
	foliage.set_shader_parameter("stone_pic", load("res://model/forest/lichen.jpg"))
	foliage.set_shader_parameter("moss_pic", load("res://model/polish/tex/moss/albedo.jpg"))
	ground = ShaderMaterial.new()
	ground.shader = load("res://shaders/forest_ground.gdshader")
	for part in ["litter", "path"]:
		ground.set_shader_parameter(part, load("res://model/forest/%s.jpg" % part))
		ground.set_shader_parameter(part + "_nor", load("res://model/forest/%s_nor.jpg" % part))
	water = ShaderMaterial.new()
	water.shader = load("res://shaders/forest_water.gdshader")
	mist = ShaderMaterial.new()
	mist.shader = load("res://shaders/forest_mist.gdshader")
	shaft_mat = ShaderMaterial.new()
	shaft_mat.shader = load("res://shaders/forest_shaft.gdshader")
	pane_mat = StandardMaterial3D.new()
	pane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane_mat.albedo_color = Color("ffcf8a")
	pane_mat.emission_enabled = true
	pane_mat.emission = Color("ffb65c")
	pane_mat.emission_energy_multiplier = 2.0
	flame_mat = Soft.flame()
	ghost_mat = StandardMaterial3D.new()
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.albedo_color = Color(0.7, 0.9, 1.0, 0.8)
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.emission_enabled = true
	ghost_mat.emission = Color(0.55, 0.85, 1.0)
	ghost_mat.emission_energy_multiplier = 3.0
	foxfire_mat = StandardMaterial3D.new()
	foxfire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foxfire_mat.albedo_color = FOXFIRE.darkened(0.75)
	foxfire_mat.emission_enabled = true
	foxfire_mat.emission = FOXFIRE
	foxfire_mat.emission_energy_multiplier = 0.0
	knot_sky_mat = StandardMaterial3D.new()
	knot_sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	knot_sky_mat.vertex_color_use_as_albedo = true
	knot_sky_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat = knot_sky_mat.duplicate()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beam_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # you walk through a beam, not a pane
	beam_mat.distance_fade_min_distance = 0.8
	beam_mat.distance_fade_max_distance = 5.0
	sun_spot_mat = StandardMaterial3D.new()
	sun_spot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun_spot_mat.albedo_color = Color(1.0, 0.9, 0.65, 0.55)
	sun_spot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sun_spot_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

func _node(mesh: Mesh, mat: Material, at := Vector3.ZERO, yaw := 0.0, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation.y = yaw
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	return mi

func gy(x: float, z: float) -> float:
	return world.height(x, z)

func put(name: String, x: float, z: float) -> Vector3:
	var p := Vector3(x, gy(x, z), z)
	spots[name] = p
	return p

# ------------------------------------------------------------------ the ground
## the floor's paint: the packed earth path lighter than its edges (#8A7458), side trails darker and unedged, moss and
## needle litter between, the graveyard a moss lawn (no grass, art direction 4.6), red rot inside the Throat
func ground_color(x: float, z: float) -> Color:
	var md := world.main_dist(x, z)
	var pd := world.path_dist(x, z)
	var m := clampf(moss_n.get_noise_2d(x, z) * 0.9 + 0.5, 0.0, 1.0)
	var l := clampf(litter_n.get_noise_2d(x, z) + 0.5, 0.0, 1.0)
	var c := k("4a3a2c").lerp(k("4f6238"), m * 0.85).lerp(k("6b5338"), l * 0.35)
	if world.in_yard(x, z, -1.0):
		c = k("56683a").lerp(k("6c7a44"), m * 0.6).lerp(k("4a3a2c"), l * 0.15)
	if pd < 1.1 and md > 1.2:
		c = c.lerp(k("5e4c3a"), smoothstep(1.1, 0.5, pd))       # a side trail: darker, no edge
	if md < 1.6:
		var path := k("8a7458").lerp(k("7a6448"), l * 0.6)
		c = c.lerp(path, smoothstep(1.4, 0.8, md))
		if md > 0.95 and md < 1.35:
			c = c.lerp(k("3a3026"), 0.45)                       # the edge: a dark line of roots and stones
	if world.in_throat(x, z, 0.2):
		c = k("7a4b2e").lerp(k("5a3a24"), l * 0.5).lerp(k("4f6238"), m * 0.3)
	if world.hollow_d(x, z) < 0.5:
		c = c.lerp(k("2e2a22"), 0.7)
	return c

func _ground() -> void:
	var holder := Node3D.new()
	holder.name = "Ground"
	host.add_child(holder)
	var cx0 := int(floor(World.X_MIN / GROUND_CHUNK))
	var cx1 := int(ceil(World.X_MAX / GROUND_CHUNK))
	var cz0 := int(floor(World.Z_MIN / GROUND_CHUNK))
	var cz1 := int(ceil(World.Z_MAX / GROUND_CHUNK))
	var n := int(GROUND_CHUNK / GROUND_STEP)
	for cz in range(cz0, cz1):
		for cx in range(cx0, cx1):
			var verts := PackedVector3Array()
			var nrms := PackedVector3Array()
			var cols := PackedColorArray()
			var idx := PackedInt32Array()
			for j in n + 1:
				for i in n + 1:
					var x := cx * GROUND_CHUNK + i * GROUND_STEP
					var z := cz * GROUND_CHUNK + j * GROUND_STEP
					var y := world.height(x, z)
					var e := 0.8
					var nrm := Vector3(world.height(x - e, z) - world.height(x + e, z), 2.0 * e, world.height(x, z - e) - world.height(x, z + e)).normalized()
					verts.append(Vector3(x, y, z))
					nrms.append(nrm)
					cols.append(ground_color(x, z))
			for j in n:
				for i in n:
					var a := j * (n + 1) + i
					idx.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts
			arr[Mesh.ARRAY_NORMAL] = nrms
			arr[Mesh.ARRAY_COLOR] = cols
			arr[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = ground
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mi)

## the two wet hollows: a skin of black water and the forest's one yellow, skunk cabbage, round its rim
func _puddles() -> void:
	for h in World.HOLLOWS:
		var disc := CylinderMesh.new()
		disc.top_radius = h.z * 0.7
		disc.bottom_radius = h.z * 0.7
		disc.height = 0.02
		disc.radial_segments = 20
		var y := world.height(h.x, h.y) + 0.14
		_node(disc, water, Vector3(h.x, y, h.y), 0.0, false).name = "Hollow"
		for i in 7 + rng.randi() % 6:
			var a := rng.randf() * TAU
			var r: float = h.z * mid(0.55, 1.05)
			var x: float = h.x + cos(a) * r
			var z: float = h.y + sin(a) * r
			add_inst("cabbage", rng.randi() % 2, Vector3(x, world.height(x, z) - 0.02, z), Vector3.ONE * mid(0.6, 1.4), rng.randf() * TAU, Vector2.ZERO, custom())

# ------------------------------------------------------------------ instances and spacing
func add_inst(species: String, variant: int, at: Vector3, scale_: Vector3, yaw: float, tilt := Vector2.ZERO, custom_ := Color(0.5, 0.5, 0.0, 0.5)) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.FORWARD, tilt.y)
	b = b.scaled(scale_)
	var key := "%s|%d|%d|%d" % [species, variant, int(floor((at.x - World.X_MIN) / CHUNK)), int(floor((at.z - World.Z_MIN) / CHUNK))]
	if not batches.has(key):
		batches[key] = []
	batches[key].append([Transform3D(b, at), custom_])
	counts[species] = counts.get(species, 0) + 1

func block(x: float, z: float, r: float) -> void:
	var key := Vector2i(int(floor(x / 4.0)), int(floor(z / 4.0)))
	if not blocks.has(key):
		blocks[key] = []
	blocks[key].append(Vector3(x, z, r))

func near_block(x: float, z: float, r: float) -> bool:
	var cx := int(floor(x / 4.0))
	var cz := int(floor(z / 4.0))
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var list = blocks.get(Vector2i(cx + dx, cz + dz))
			if list == null:
				continue
			for b in list:
				if Vector2(b.x, b.y).distance_to(Vector2(x, z)) < b.z + r:
					return true
	return false

## per-instance paint: x value shift, y wind phase (and how mossy the bark is), z glow, w hue shift
func custom() -> Color:
	return Color(mid(0.0, 1.0), rng.randf(), 0.0, mid(0.0, 1.0))

## a draw biased toward the middle (the average of two uniform draws): most results sensible, the extremes still turn up
## (art direction 8, layer 1)
func mid(a: float, b: float) -> float:
	return lerpf(a, b, (rng.randf() + rng.randf()) * 0.5)

func _free(x: float, z: float, pad_path: float, pad_clear := 0.5) -> bool:
	if absf(x) > World.X_MAX - 3.0 or z < World.Z_MIN + 3.0 or z > World.Z_MAX - 3.0:
		return false
	if world.path_dist(x, z) < pad_path:
		return false
	if world.clearing_d(x, z) < pad_clear:
		return false
	if world.in_throat(x, z, 1.0):
		return false
	return true

# ------------------------------------------------------------------ trees
func tree_kind_radius(sp: String) -> float:
	return {"fir": 0.5, "cedar": 0.7, "hemlock": 0.36, "giant": 1.5, "maple": 0.6, "snag": 0.4, "whitesnag": 0.4, "pine": 0.3}.get(sp, 0.4)

## the trees already standing, for spacing and the neighbour rule: 8 m cell -> [{p, sp, dir, hc, variant, col, scale}]
var tree_cells := {}
var wild := {}        # wildcard name -> how many (the check reads it)
var hollow_bases := []
const FIR_FIRST := [6.4, 9.6, 13.0]       # first boughs of the three fir meshes (art direction 8.1: 6 to 14 m)
const CEDAR_FIRST := [2.0, 4.6, 7.4]      # 2 to 8 m
const HEMLOCK_FIRST := [0.3, 1.5, 2.8]    # 0 to 3 m

func _tree_near(x: float, z: float, r: float, only_cols := false) -> Array:
	var out := []
	var c := Vector2i(int(floor(x / 8.0)), int(floor(z / 8.0)))
	var n := int(ceil(r / 8.0))
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			for t in tree_cells.get(Vector2i(c.x + dx, c.y + dz), []):
				if only_cols and not t.col:
					continue
				var d: float = t.p.distance_to(Vector2(x, z))
				if d < r:
					out.append([d, t])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out

## the lean: 0 to 6 degrees, any direction, biased downhill on a slope (art direction 8.1)
func _draw_lean(x: float, z: float, max_deg := 6.0) -> Vector2:
	var g := Vector2(world.height(x + 1.0, z) - world.height(x - 1.0, z), world.height(x, z + 1.0) - world.height(x, z - 1.0)) * 0.5
	var a := rng.randf() * TAU
	var d := Vector2(cos(a), sin(a))
	if g.length() > 0.02:
		d = (d - g.normalized() * clampf(g.length() * 3.0, 0.0, 1.6)).normalized()
	return d * deg_to_rad(mid(0.0, max_deg))

func _height_class(sc: float) -> int:
	return 0 if sc < 1.0 else (1 if sc < 1.3 else 2)

## plant one trunk. lean is a world-space vector (direction times angle in radians). The neighbour rule (art direction 8,
## layer 3): if it would match either of its two nearest neighbours of the same kind in two of lean direction, height
## class and shape, redraw those values (up to three tries)
func plant_tree(sp: String, variant: int, x: float, z: float, scale_: float, width := 1.0, lean := Vector2.ZERO, col := false, rule := true, lift := 0.0) -> Dictionary:
	if rule:
		var near := []
		for e in _tree_near(x, z, 24.0):
			if e[1].sp == sp:
				near.append(e[1])
			if near.size() == 2:
				break
		for attempt in 3:
			var same := 0
			for nb in near:
				var hits := 0
				if lean.length() > 0.001 and absf(angle_difference(nb.dir, lean.angle())) < 0.6:
					hits += 1
				if nb.hc == _height_class(scale_):
					hits += 1
				if nb.variant == variant:
					hits += 1
				if hits >= 2:
					same += 1
			if same == 0:
				break
			counts["neighbour_redraws"] = counts.get("neighbour_redraws", 0) + 1
			if lean.length() > 0.001:
				lean = _draw_lean(x, z)
			scale_ *= mid(0.8, 1.25)
			if sp in ["fir", "cedar", "hemlock"]:
				variant = (variant + 1 + rng.randi() % 2) % 3
	var y := world.height(x, z)
	var yaw := rng.randf() * TAU
	# a world lean to the instance's own tilt: add_inst turns the tilt by the yaw, so undo it here
	var lx := lean.x * cos(yaw) - lean.y * sin(yaw)
	var lz := lean.x * sin(yaw) + lean.y * cos(yaw)
	# beyond the hemlock tunnel, a tree close enough to reach over the path wears the mesh with the highest first boughs,
	# so they pass above your head (only the look changes: the planting itself draws the same as ever)
	var look := variant
	if sp in ["cedar", "hemlock"] and z > World.THROAT_Z1 and world.path_dist(x, z) < 2.6 * scale_ * width + 0.6:
		look = 2
	add_inst(sp, look, Vector3(x, y - 0.15 + lift, z), Vector3(scale_ * width, scale_, scale_ * width), yaw, Vector2(lz, lx), custom())
	trees += 1
	block(x, z, tree_kind_radius(sp) * scale_ * width * 0.85 + 0.06)
	var rec := {"p": Vector2(x, z), "sp": sp, "dir": lean.angle(), "hc": _height_class(scale_), "variant": variant, "col": col, "scale": scale_, "lean": lean}
	var key := Vector2i(int(floor(x / 8.0)), int(floor(z / 8.0)))
	if not tree_cells.has(key):
		tree_cells[key] = []
	tree_cells[key].append(rec)
	return rec

func _wild(name: String) -> void:
	wild[name] = wild.get(name, 0) + 1

## the one maple (Wynn's, F4): broad, mossy, warm, its fork about 3 m up holding her stone
func _landmark_trees() -> void:
	var m := World.MAPLE
	add_inst("maple", 0, Vector3(m.x, gy(m.x, m.y) - 0.1, m.y), Vector3(1.75, 0.95, 1.75), 0.6, Vector2.ZERO, Color(0.55, 0.4, 0.0, 0.5))
	block(m.x, m.y, 1.0)
	spots["maple"] = Vector3(m.x, gy(m.x, m.y), m.y)

## the hemlock approach (beat 2): 17 m of dense young hemlock, branches to the ground, leaning in over the path, trunks
## 2.5 to 6 m apart, never in rows; it ends at the Throat's black mouth
func _approach() -> void:
	for sx in [-1.0, 1.0]:
		var z := -2.0 + rng.randf_range(0.0, 2.0)
		while z < World.THROAT_Z0 + 2.0:
			var x: float = sx * mid(2.5, 4.4)
			if not world.in_throat(x, z, 1.2):
				plant_tree("hemlock", 0 if rng.randf() < 0.7 else 1, x, z, mid(0.5, 0.95), mid(0.85, 1.2), Vector2(-sx, rng.randf_range(-0.3, 0.3)).normalized() * deg_to_rad(mid(3.0, 9.0)), false, false)
			for row in 2:
				if rng.randf() < 0.75:
					var xx: float = sx * (5.5 + row * 3.4 + rng.randf_range(-1.0, 1.6))
					var zz := z + rng.randf_range(-1.6, 1.6)
					if zz > -1.0 and not near_block(xx, zz, 1.0) and not world.in_throat(xx, zz, 1.2):
						plant_tree("hemlock", rng.randi() % 2, xx, zz, mid(0.6, 1.1), mid(0.9, 1.15), _draw_lean(xx, zz), false, false)
			z += mid(2.5, 6.0)
	# along the Throat's flanks the forest carries on, darker and older
	var z2 := World.THROAT_Z0 + 2.0
	while z2 < World.THROAT_Z1:
		for sx in [-1.0, 1.0]:
			var x: float = sx * mid(4.0, 7.5)
			if not near_block(x, z2, 1.2):
				plant_tree("hemlock" if rng.randf() < 0.6 else "cedar", rng.randi() % 3, x, z2, mid(0.6, 1.2), 1.0, _draw_lean(x, z2), false, false)
		z2 += mid(3.0, 6.5)

## the Throat (F1): a fallen giant cedar you walk through. Hollow, a 3 m bore, 28 m long, its floor soft red rot and
## moss, daylight coming through knot-holes in coin-sized spots, foxfire veins on its inner wall at night
func _throat() -> void:
	var b := Mesh_.B.new()
	var veins := Mesh_.B.new()
	var z0 := World.THROAT_Z0
	var z1 := World.THROAT_Z1
	var sides := 18
	var rows := 29
	var r_in := World.THROAT_R + 0.05
	var holes := {}            # [row, side] -> true: the knot-holes in the roof
	for i in 7:
		holes[Vector2i(3 + rng.randi() % (rows - 6), sides / 2 - 3 + rng.randi() % 7)] = true
	var outer := []
	var inner := []
	for j in rows:
		var t := float(j) / (rows - 1)
		var z := lerpf(z0, z1, t)
		var flare := 1.0 + 0.35 * pow(1.0 - t, 4.0)       # the root end swells
		var cy := world.height(0, z) + r_in * 0.82
		var ro := []
		var ri := []
		for i in sides + 1:
			var a := PI * 1.5 + TAU * i / sides         # start at the bottom
			var wob := 1.0 + 0.06 * sin(a * 3.0 + z * 0.7) + 0.04 * sin(z * 1.3 + i)
			var d := Vector3(cos(a), sin(a), 0)
			var bark := k("6e4430").lerp(k("4f6238"), clampf(-d.y * 0.6 + moss_n.get_noise_2d(z, i) * 0.6 + 0.3, 0.0, 0.9))
			var rot := k("8a5636").lerp(k("5a3a24"), rng.randf() * 0.5)
			ro.append(b.vert(Vector3(0, cy, z) + d * (r_in + 0.5) * wob * flare, d, bark))
			ri.append(b.vert(Vector3(0, cy, z) + d * r_in * wob * flare, -d, rot))
		outer.append(ro)
		inner.append(ri)
	for j in rows - 1:
		for i in sides:
			b.quad(outer[j][i], outer[j + 1][i], outer[j + 1][i + 1], outer[j][i + 1])
			b.quad(inner[j][i + 1], inner[j + 1][i + 1], inner[j + 1][i], inner[j][i])
	# the two rims, ragged
	for j in [0, rows - 1]:
		for i in sides:
			b.quad(outer[j][i], outer[j][i + 1], inner[j][i + 1], inner[j][i])
	# the knot-holes: a rim of darker wood round each, and a coin of daylight on the floor below
	for h in holes:
		var t: float = (h.x + 0.5) / float(rows - 1)
		var z := lerpf(z0, z1, t)
		var a: float = PI * 1.5 + TAU * (h.y + 0.5) / float(sides)
		var spot := CylinderMesh.new()
		var rr := mid(0.12, 0.3)
		spot.top_radius = rr
		spot.bottom_radius = rr
		spot.height = 0.01
		spot.radial_segments = 12
		var fx := cos(a) * 0.4
		var mi := _node(spot, sun_spot_mat, Vector3(fx, world.height(fx, z) + 0.03, z + rng.randf_range(-0.3, 0.3)), 0.0, false)
		mi.scale = Vector3(1.0, 1.0, mid(1.2, 2.2))
		sun_spots.append(mi)
		# the knot itself, seen from inside: a ragged coin of sky in a dark rim, and a thin beam down to its spot
		var out := Vector3(cos(a), sin(a), 0)
		var side := out.cross(Vector3.BACK).normalized()
		var hub := Vector3(0, world.height(0, z) + r_in * 0.82, z) + out * (r_in * 0.93)
		var sky_b := Mesh_.B.new()
		var rim_b := Mesh_.B.new()
		var beam := Mesh_.B.new()
		var mid_v := sky_b.vert(hub, -out, Color("cfe3ea"))
		var edge := []
		for n in 9:
			var q := TAU * n / 9.0
			var ragged := rr * (0.75 + 0.25 * sin(n * 2.6 + h.y))
			edge.append(hub + (side * cos(q) + Vector3.BACK * sin(q) * 1.3) * ragged)
		var floor_at := Vector3(fx, world.height(fx, z) + 0.05, mi.position.z)
		for n in 9:
			var p0: Vector3 = edge[n]
			var p1: Vector3 = edge[(n + 1) % 9]
			sky_b.tri(mid_v, sky_b.vert(p0, -out, Color("9fc0c4")), sky_b.vert(p1, -out, Color("9fc0c4")))
			rim_b.rod(p0 - out * 0.02, p1 - out * 0.02, 0.045, 0.045, k("2c1a10"), 5)
			var f0 := floor_at + (p0 - hub) * 1.2
			var f1 := floor_at + (p1 - hub) * 1.2
			var lit := Color(1.0, 0.92, 0.7, 0.045)
			var gone := Color(1.0, 0.92, 0.7, 0.012)
			beam.quad(beam.vert(p0, out, lit), beam.vert(p1, out, lit), beam.vert(f1, out, gone), beam.vert(f0, out, gone))
		_node(rim_b.mesh(), foliage, Vector3.ZERO, 0.0, false).name = "KnotRim"
		for part in [[sky_b, knot_sky_mat], [beam, beam_mat]]:
			var gi := _node(part[0].mesh(), part[1], Vector3.ZERO, 0.0, false)
			sun_spots.append(gi)
	_knot_water(holes, r_in, z0, z1, rows, sides)
	# foxfire veins: thin branching lines on the inner wall, low down
	for v in 26:
		var z := rng.randf_range(z0 + 1.0, z1 - 1.0)
		var a := PI * 1.5 + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.5, 1.5)
		var p := Vector3(cos(a) * r_in * 0.96, world.height(0, z) + r_in * 0.82 + sin(a) * r_in * 0.96, z)
		for seg in 3 + rng.randi() % 4:
			var q := p + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.05, 0.3), rng.randf_range(-0.4, 0.4))
			var qa := atan2(q.y - (world.height(0, z) + r_in * 0.82), q.x)
			q.x = cos(qa) * r_in * 0.96
			veins.rod(p, q, 0.016, 0.01, FOXFIRE, 3)
			p = q
	var tube := _node(b.mesh(), foliage)
	tube.name = "Throat"
	_node(veins.mesh(), foxfire_mat, Vector3.ZERO, 0.0, false).name = "ThroatFoxfire"
	# its walls: you walk the bore, not through the bark
	var z := z0
	while z <= z1:
		for sx in [-1.0, 1.0]:
			block(sx * (r_in + 0.25), z, 0.3)
		z += 0.8
	# the trail sign nailed beside its mouth, and the broken root end round it
	var sign_at := Vector3(2.4, gy(2.4, z0 - 0.6), z0 - 0.6)
	var sb := Mesh_.B.new()
	sb.box(Vector3(0, 1.55, 0), Vector3(1.1, 0.36, 0.05), k("6b5640"), 0.0)
	sb.rod(Vector3(0, 0, 0.03), Vector3(0, 1.8, 0.03), 0.05, 0.045, k("4e3f35"), 5)
	sb.blob(Vector3(0.5, 1.72, 0.0), Vector3(0.12, 0.05, 0.06), k("4f6238"), k("7d9040"), rng, 0.3, 0.0, 2, 5)
	_static(sb, sign_at, 0.0).name = "ThroatSign"
	block(sign_at.x, sign_at.z, 0.2)
	var label := Label3D.new()
	label.text = "THE FOREST PATH\nCorvain, downhill. Graveyard first."
	label.font_size = 26
	label.pixel_size = 0.0034
	label.modulate = Color(0.93, 0.88, 0.76)
	label.outline_size = 0
	label.position = sign_at + Vector3(0, 1.55, -0.04)
	label.rotation.y = PI
	host.add_child(label)
	spots["throat_sign"] = sign_at + Vector3(0, 1.55, 0)
	spots["throat"] = Vector3(0, gy(0, (z0 + z1) * 0.5), (z0 + z1) * 0.5)
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf() * 0.3
		var d := Vector3(cos(a), sin(a) * 0.8 + 0.3, 0).normalized()
		var base := Vector3(0, gy(0, z0) + r_in * 0.9, z0 - 0.3) + d * (r_in + 0.6)
		b = Mesh_.B.new()
		b.rod(base, base + d * mid(1.0, 2.4) + Vector3(0, 0, -mid(0.2, 1.0)), 0.22, 0.05, k("6e4430").lerp(k("4f6238"), 0.4), 5)
		_static(b).name = "ThroatRoot%d" % i

## the fallen giant in the rain: its back keeps the drops off you, and water runs in through the knot-holes in strings
func _knot_water(holes: Dictionary, r_in: float, z0: float, z1: float, rows: int, sides: int) -> void:
	var z := z0
	while z < z1:
		var roof := GPUParticlesCollisionBox3D.new()
		var span := minf(4.0, z1 - z)
		roof.size = Vector3((r_in + 0.6) * 2.0, 1.0, span)
		roof.position = Vector3(0, world.height(0, z + span * 0.5) + r_in * 1.82 + 0.5, z + span * 0.5)
		host.add_child(roof)
		z += span
	var drop := QuadMesh.new()
	drop.material = Soft.drip()
	for h in holes:
		var zz := lerpf(z0, z1, (h.x + 0.5) / float(rows - 1))
		var a: float = PI * 1.5 + TAU * (h.y + 0.5) / float(sides)
		var p := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.07
		pm.direction = Vector3.DOWN
		pm.spread = 2.0
		pm.initial_velocity_min = 1.0
		pm.initial_velocity_max = 2.0
		pm.gravity = Vector3(0, -9, 0)
		p.process_material = pm
		p.draw_pass_1 = drop
		p.amount = 36
		p.lifetime = 0.55
		p.position = Vector3(cos(a) * r_in * 0.9, world.height(0, zz) + r_in * 0.82 + sin(a) * r_in * 0.9, zz)
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(p)
		knot_drips.append(p)

## the columns by Poisson-disc darts: each candidate carries its own spacing, 4 m at the least, so the gaps run from about
## 4 to 16 m and thicken and thin with the land (art direction 8.1), then the mid layer of hemlock between them
func _trees() -> void:
	for i in 7000:
		var x := rng.randf_range(World.X_MIN + 3.0, World.X_MAX - 3.0)
		var z := rng.randf_range(World.Z_MIN + 3.0, World.CLIFF_Z - 4.0)
		var zn := zone.get_noise_2d(x * 0.7, z * 0.7)
		var rr := mid(4.0, 10.0) * lerpf(0.85, 1.6, clampf(zn + 0.5, 0.0, 1.0))
		if not _tree_near(x, z, rr, true).is_empty():
			continue
		_column(x, z)
	# the mid layer: hemlock between the columns at 2.5 m or more, carrying the green
	for i in 9000:
		var x := rng.randf_range(World.X_MIN + 3.0, World.X_MAX - 3.0)
		var z := rng.randf_range(World.Z_MIN + 3.0, World.CLIFF_Z - 4.0)
		if z < World.GATE_Z and absf(x) < 9.0:
			continue      # the tunnel has its own
		if not _free(x, z, 2.5, 1.0) or world.slot_d(x, z) < 0.0:
			continue
		if near_block(x, z, mid(1.6, 3.2)):
			continue
		if rng.randf() > 0.5:
			continue
		if z > World.EDGE_Z:
			if rng.randf() < 0.7:
				plant_tree("pine", rng.randi() % 2, x, z, mid(0.7, 1.4), mid(0.85, 1.25), _draw_lean(x, z, 9.0))
			continue
		var v := rng.randi() % 3
		plant_tree("hemlock", v, x, z, mid(0.45, 1.0), mid(0.85, 1.2), _draw_lean(x, z))
	_leaning_giants()

func _column(x: float, z: float) -> void:
	if z < World.GATE_Z and absf(x) < 9.0:
		return
	if not _free(x, z, 3.0, 2.0) or world.slot_d(x, z) < 0.6 or world.hollow_d(x, z) < 1.0:
		return
	if world.slope(x, z) > 1.0 or near_block(x, z, 1.6):
		return
	if z > World.EDGE_Z:
		plant_tree("pine", rng.randi() % 2, x, z, mid(0.8, 1.5), mid(0.85, 1.25), _draw_lean(x, z, 10.0), true)
		return
	var grave_d := Vector2(x - World.GRAVE.x, z - World.GRAVE.y).length() - World.GRAVE_R
	var lesh := world.clearing("leshen")
	var lesh_d: float = Vector2(x - lesh[2], z - lesh[3]).length() - lesh[4]
	var zn := zone.get_noise_2d(x, z)
	var r := rng.randf()
	var tall := 1.0 + (0.3 if grave_d < 10.0 else 0.0)      # the clearing is ringed by the tallest trees
	if lesh_d < 12.0 and r < 0.55:
		plant_tree("snag", rng.randi() % 2, x, z, mid(0.9, 1.5), 1.0, _draw_lean(x, z, 9.0), true)
		return
	if rng.randf() < 0.014 and _giant_ok(x, z):
		plant_tree("giant", rng.randi() % 2, x, z, mid(1.7, 2.4), 1.0, _draw_lean(x, z, 3.0), true)
		giants.append(Vector2(x, z))
		return
	# wildcard: the white snag, the one bright vertical in a dark view (1 in 35)
	if rng.randf() < 1.0 / 35.0 and world.main_dist(x, z) < 40.0:
		plant_tree("whitesnag", rng.randi() % 2, x, z, mid(0.9, 1.4), 1.0, _draw_lean(x, z, 7.0), true)
		_wild("white_snag")
		return
	var sp := "fir"
	if zn > 0.25:
		sp = "cedar" if r < 0.6 else "fir"
	elif zn < -0.3:
		sp = "fir" if r < 0.92 else "snag"
	else:
		sp = "fir" if r < 0.68 else ("cedar" if r < 0.96 else "snag")
	# trunk scale 0.7 to 1.6 of the mesh, cedars to 2.0 (art direction 8.1)
	var sc := mid(0.7, 1.6) * 1.15 * tall if sp == "fir" else (mid(0.7, 2.0) * tall if sp == "cedar" else mid(0.8, 1.5))
	var v := rng.randi() % (3 if sp != "snag" else 2)
	var lean := _draw_lean(x, z)
	var lift := 0.0
	# wildcard: root arch (1 in 30): the tree grew on a stone, its roots arching over it to the ground
	if rng.randf() < 1.0 / 30.0 and sp != "snag":
		lift = 0.7 * minf(sc, 1.4)
		add_inst("rock0", rng.randi() % 2, Vector3(x, world.height(x, z) - 0.2, z), Vector3.ONE * 1.1 * minf(sc, 1.4), rng.randf() * TAU, Vector2.ZERO, custom())
		add_inst("roots", 0, Vector3(x, world.height(x, z) - 0.4 + lift - 1.1 * minf(sc, 1.4) * 0.6, z), Vector3.ONE * minf(sc, 1.4), rng.randf() * TAU, Vector2.ZERO, custom())
		_wild("root_arch")
	var rec := plant_tree(sp, v, x, z, sc, mid(0.88, 1.18), lean, true, true, lift)
	sc = rec.scale
	v = rec.variant
	# wildcard: twin trunk (1 in 15): two from one base, splitting apart
	if rng.randf() < 1.0 / 15.0 and sp != "snag":
		var a := rng.randf() * TAU
		var o := Vector2(cos(a), sin(a)) * 0.55 * sc
		plant_tree(sp, (v + 1) % 3, x + o.x, z + o.y, sc * mid(0.7, 0.9), 0.85, o.normalized() * deg_to_rad(mid(5.0, 9.0)), false, false, lift)
		_wild("twin_trunk")
	# wildcard: witch's broom high on a fir (1 in 20)
	if sp == "fir" and rng.randf() < 1.0 / 20.0:
		var first: float = FIR_FIRST[v] * sc
		var a := rng.randf() * TAU
		add_inst("broom", 0, Vector3(x + cos(a) * 0.5, world.height(x, z) + first * mid(0.6, 0.9), z + sin(a) * 0.5), Vector3.ONE * mid(0.8, 1.4), rng.randf() * TAU, Vector2.ZERO, custom())
		_wild("witch_broom")
	# wildcard: a hollow at the foot of a cedar (1 in 20), a natural nook socket, facing the nearest path
	if sp == "cedar" and rng.randf() < 1.0 / 20.0:
		var gx := world.path_dist(x + 0.5, z) - world.path_dist(x - 0.5, z)
		var gz := world.path_dist(x, z + 0.5) - world.path_dist(x, z - 0.5)
		var face := -Vector2(gx, gz).normalized() if Vector2(gx, gz).length() > 0.01 else Vector2(0, -1)
		var r0 := 0.62 * sc * 0.92
		add_inst("hollow", 0, Vector3(x + face.x * r0, world.height(x, z) - 0.05, z + face.y * r0), Vector3.ONE * clampf(sc * 0.8, 0.7, 1.5), atan2(face.x, face.y), Vector2.ZERO, custom())
		hollow_bases.append(Vector3(x + face.x * (r0 + 0.6), world.height(x, z), z + face.y * (r0 + 0.6)))
		_wild("hollow_base")


## wildcard: the leaning giant (1 in 25 trees): a cedar leaning 12 to 20 degrees, caught by its neighbour
func _leaning_giants() -> void:
	var cands := []
	for key in tree_cells:
		for t in tree_cells[key]:
			if t.sp == "cedar" and t.col:
				cands.append(t)
	var want := int(trees / 25.0 * 0.25)       # 1 in 25 of the trees, but only cedars can: about a quarter of that count
	cands.shuffle()
	var n := 0
	for t in cands:
		if n >= want:
			break
		var near := _tree_near(t.p.x, t.p.y, 9.0, true)
		if near.size() < 2:
			continue
		var other: Dictionary = near[1][1]
		var d: Vector2 = (other.p - t.p).normalized()
		if world.main_dist(t.p.x + d.x * 6.0, t.p.y + d.y * 6.0) < 3.0:
			continue      # never over the path
		var x: float = t.p.x - d.y * 0.9
		var z: float = t.p.y + d.x * 0.9
		if near_block(x, z, 0.4) or not _free(x, z, 3.0, 1.0):
			continue
		plant_tree("cedar", rng.randi() % 3, x, z, mid(1.1, 1.6), 1.0, d * deg_to_rad(mid(12.0, 20.0)), false, false)
		_wild("leaning_giant")
		n += 1

func _giant_ok(x: float, z: float) -> bool:
	if world.path_dist(x, z) < 6.0 or world.clearing_d(x, z) < 5.0:
		return false
	for g in giants:
		if Vector2(x, z).distance_to(g) < 26.0:
			return false
	return true

func _undergrowth() -> void:
	# sword fern and salal: the path's frame, knee to hip high on both edges, leaning toward it, never across it
	var step := 1.7
	var gx := int(World.X_MIN / step)
	while gx * step < World.X_MAX - 3.0:
		var gz := int(World.Z_MIN / step)
		while gz * step < World.CLIFF_Z:
			var x := gx * step + rng.randf_range(-0.8, 0.8)
			var z := gz * step + rng.randf_range(-0.8, 0.8)
			gz += 1
			var pd := world.path_dist(x, z)
			var md := world.main_dist(x, z)
			if md < 1.55 or pd < 0.75 or not _free(x, z, 0.0, -3.0):
				continue
			var p := 0.16 + 0.24 * clampf(zone.get_noise_2d(x * 1.4, z * 1.4) + 0.5, 0.0, 1.0)
			if md < 4.0:
				p = 0.85        # the frame
			if world.in_yard(x, z, -2.0):
				p = 0.0         # the graveyard's lawn: the far side dissolves into ferns, the middle is clear
			elif world.in_yard(x, z, 2.0):
				p = 0.6
			if world.clearing_d(x, z) < -1.0:
				p *= 0.15
			if rng.randf() > p or near_block(x, z, 0.0):
				continue
			var y := world.height(x, z)
			var tilt := Vector2.ZERO
			if md < 4.0:      # lean toward the path (fronds reach over its edge but not across)
				var gxd := world.main_dist(x + 0.5, z) - world.main_dist(x - 0.5, z)
				var gzd := world.main_dist(x, z + 0.5) - world.main_dist(x, z - 0.5)
				tilt = Vector2(-gxd, -gzd) * 0.18      # a world lean, toward the path
			if md >= 4.0:      # away from the path, lean toward the nearest light: a clearing or a sea view
				var cl := world.clearing_d(x, z)
				var sl := world.slot_d(x, z)
				if minf(cl, sl) < 14.0:
					var fx := 0.0
					var fz := 0.0
					if cl < sl:
						fx = world.clearing_d(x + 0.5, z) - world.clearing_d(x - 0.5, z)
						fz = world.clearing_d(x, z + 0.5) - world.clearing_d(x, z - 0.5)
					else:
						fx = world.slot_d(x + 0.5, z) - world.slot_d(x - 0.5, z)
						fz = world.slot_d(x, z + 0.5) - world.slot_d(x, z - 0.5)
					tilt = Vector2(-fz, fx) * 0.16
			# section 8.1: clumps of 3 to 14 fronds, 0.5 to 1.4 times the mesh
			var s := mid(0.5, 1.4) * (1.15 if md < 4.0 else 1.25)
			if rng.randf() < 0.22:
				add_inst("bush", rng.randi() % 2, Vector3(x, y - 0.05, z), Vector3(s, s * 0.8, s), rng.randf() * TAU, Vector2.ZERO, custom())
			else:
				var fy := rng.randf() * TAU
				var lt := Vector2(tilt.x * sin(fy) + tilt.y * cos(fy), tilt.x * cos(fy) - tilt.y * sin(fy))
				add_inst("fern", rng.randi() % FERN_FRONDS.size(), Vector3(x, y - 0.03, z), Vector3(s, s * mid(0.8, 1.2), s), fy, lt, custom())
		gx += 1
	# mushrooms (section 8.1): clusters of 1 to 9, caps cream, rust, mustard or dusty rose; 1 in 12 glows faintly at night
	for i in 300:
		var x := rng.randf_range(World.X_MIN + 5.0, World.X_MAX - 5.0)
		var z := rng.randf_range(World.Z_MIN + 5.0, World.CLIFF_Z - 8.0)
		if not _free(x, z, 1.4, -2.0):
			continue
		add_shrooms(Vector3(x, world.height(x, z) - 0.02, z), mid(0.8, 1.5))
	# rocks, mossy
	for i in 420:
		var x := rng.randf_range(World.X_MIN + 5.0, World.X_MAX - 5.0)
		var z := rng.randf_range(World.Z_MIN + 5.0, World.CLIFF_Z - 4.0)
		if not _free(x, z, 2.2, -1.0) or world.in_yard(x, z, 1.0):
			continue
		var kind := rng.randi() % 3
		var s := rng.randf_range(0.5, 2.0) * (1.8 if rng.randf() < 0.06 else 1.0)
		if near_block(x, z, s * 0.6):
			continue
		add_inst("rock%d" % kind, rng.randi() % 2, Vector3(x, world.height(x, z) - 0.1 * s, z), Vector3(s, s * rng.randf_range(0.7, 1.2), s), rng.randf() * TAU, Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12)), custom())
		block(x, z, 0.8 * s * (0.8 if kind == 1 else 0.6))
	# fallen logs and stumps
	for i in 160:
		var x := rng.randf_range(World.X_MIN + 5.0, World.X_MAX - 5.0)
		var z := rng.randf_range(World.Z_MIN + 5.0, World.CLIFF_Z - 6.0)
		if not _free(x, z, 2.6, 0.0) or world.in_yard(x, z, 2.0):
			continue
		var yaw := rng.randf() * TAU
		var len := rng.randf_range(3.5, 9.0)
		var wide := rng.randf_range(0.8, 1.8)
		var d := Vector2(cos(yaw), -sin(yaw))
		if world.path_dist(x + d.x * len, z + d.y * len) < 2.6 or world.path_dist(x + d.x * len * 0.5, z + d.y * len * 0.5) < 2.6:
			continue
		var lc := custom()
		lc.b = 0.45 if rng.randf() < 0.35 else 0.0       # foxfire in the rot (F5)
		add_inst("log", rng.randi() % 2, Vector3(x, world.height(x, z) - 0.15, z), Vector3(len, wide, wide), yaw, Vector2(0.0, rng.randf_range(-0.05, 0.05)), lc)
		for t in range(0, int(len) + 1, 2):
			block(x + d.x * t, z + d.y * t, 0.36 * wide + 0.1)
		if rng.randf() < 0.6:
			var m := Vector3(x + d.x * len * 0.4, 0, z + d.y * len * 0.4)
			add_shrooms(Vector3(m.x + 0.3, world.height(x, z) + 0.5 * wide, m.z), mid(0.7, 1.2))
	for i in 70:
		var x := rng.randf_range(World.X_MIN + 5.0, World.X_MAX - 5.0)
		var z := rng.randf_range(World.Z_MIN + 5.0, World.CLIFF_Z - 6.0)
		if not _free(x, z, 2.2, 0.0) or near_block(x, z, 0.8):
			continue
		var s := rng.randf_range(0.8, 1.8)
		var sc_ := custom()
		sc_.b = 0.45 if rng.randf() < 0.35 else 0.0
		add_inst("stump", 0, Vector3(x, world.height(x, z) - 0.05, z), Vector3(s, s * mid(0.7, 1.4), s), rng.randf() * TAU, Vector2.ZERO, sc_)
		block(x, z, 0.55 * s)
	# banana slugs, at the path's edge (the forest's only animals)
	for i in 14:
		var p := world.path_at(rng.randf_range(12.0, world.main_len - 12.0))
		var sx := rng.randf_range(1.0, 1.8) * (1.0 if rng.randf() < 0.5 else -1.0)
		add_inst("slug", 0, Vector3(p.x + sx, world.height(p.x + sx, p.z) + 0.01, p.z), Vector3.ONE * rng.randf_range(0.9, 1.3), rng.randf() * TAU)

## the root plate (F7): leg 2 climbs over the torn-up roots of a wind-thrown fir. The sea wind threw it inland, so its
## root plate stands on the sea side, a 5 m disc of roots, soil and stones, and the trunk runs uphill under the path's
## worn steps. The hole it tore in the canopy (the first slot) shows the sea from the crest
func _root_plate() -> void:
	var c := World.ROOT_PLATE
	var s0 := 0.0
	var best := 99.0
	var s := 0.0
	while s < world.main_len:
		var p := world.path_at(s)
		var d := Vector2(p.x, p.z).distance_to(c)
		if d < best:
			best = d
			s0 = s
		s += 1.0
	var dir := world.path_dir(s0)
	var perp := Vector2(-dir.y, dir.x)
	if perp.y < 0.0:
		perp = -perp           # toward the sea (+z)
	var v := -perp             # the trunk lies inland
	var disc_at := c + perp * 2.6 + dir * 5.5
	var dy := world.height(disc_at.x, disc_at.y)
	var b := Mesh_.B.new()
	var soil := k("4a3a2c")
	b.blob(Vector3(0, 2.5, 0), Vector3(2.6, 2.5, 0.45), soil, k("5e4c3a"), rng, 0.3, 0.0, 6, 12)
	for i in 14:      # the great roots, thick as a leg, bark-red, splaying out from the stump end past the rim
		var a := TAU * i / 14.0 + rng.randf_range(-0.15, 0.15)
		var mid_p := Vector3(cos(a) * 1.6, 2.5 + sin(a) * 1.6, 0.5)
		var tip := Vector3(cos(a) * mid(2.8, 3.6), maxf(2.5 + sin(a) * mid(2.6, 3.4), -0.2), rng.randf_range(0.0, 0.9))
		var rc := k("7a4b2e").lerp(soil, rng.randf_range(0.1, 0.4))
		b.rod(Vector3(0, 2.5, 0.6), mid_p, mid(0.22, 0.34), 0.16, rc, 6)
		b.rod(mid_p, tip, 0.16, 0.03, rc, 5)
	b.rod(Vector3(0, 2.5, 0.2), Vector3(0, 2.5, 1.6), 0.75, 0.6, k("6e4430"), 10)      # the stump of the trunk on the plate's face
	for i in 22:
		var a := rng.randf() * TAU
		var r0 := rng.randf_range(0.2, 1.0)
		var from := Vector3(cos(a) * r0, 2.5 + sin(a) * r0, 0.35)
		var to := Vector3(cos(a) * mid(2.4, 3.6), 2.5 + sin(a) * mid(2.2, 3.2), rng.randf_range(-0.6, 0.4))
		to.y = maxf(to.y, 0.0)
		b.rod(from, to, mid(0.06, 0.16), 0.02, k("6e4430").lerp(soil, 0.4), 4)
	for i in 14:      # stones the roots tore up with them
		var a := rng.randf() * TAU
		var r0 := sqrt(rng.randf()) * 2.2
		var st := _stone(rng.randf() * 0.5)
		b.blob(Vector3(cos(a) * r0, 2.5 + sin(a) * r0, rng.randf_range(-0.5, 0.5)), Vector3.ONE * mid(0.12, 0.35), st, st.lightened(0.1), rng, 0.2, 0.0, 2, 5)
	for i in 10:      # hanging tendrils from its underside
		var x := rng.randf_range(-2.0, 2.0)
		b.rod(Vector3(x, 1.0 + rng.randf_range(0.0, 0.6), -0.3), Vector3(x + rng.randf_range(-0.2, 0.2), rng.randf_range(0.1, 0.6), -0.5), 0.03, 0.01, k("6e4430"), 3)
	b.blob(Vector3(0, 4.6, 0.1), Vector3(1.6, 0.3, 0.4), k("4f6238"), k("7d9040"), rng, 0.3, 0.0, 2, 8)      # moss on its top edge
	var plate := _static(b, Vector3(disc_at.x, dy - 0.5, disc_at.y), atan2(v.x, v.y))
	plate.rotation.x = -0.12
	plate.name = "RootPlate"
	for t in range(-2, 3):
		block(disc_at.x + dir.x * t, disc_at.y + dir.y * t, 0.7)
	# the trunk: from the plate inland, under the path's crest
	var base := disc_at + v * 0.4
	var len := 26.0
	var yaw := atan2(-v.y, v.x)
	add_inst("log", 0, Vector3(base.x, world.height(base.x, base.y) - 0.25, base.y), Vector3(len / 6.0, 1.7, 1.7), yaw, Vector2(0.0, -0.04), custom())
	for t in range(0, int(len), 2):
		var q := base + v * t
		if world.main_dist(q.x, q.y) > 1.6:
			block(q.x, q.y, 0.85)
	# the worn steps: half-sunk timbers across the path on both slopes of the crest
	var steps := Mesh_.B.new()
	for i in 8:
		var ss := s0 - 7.0 + i * 2.0
		if absf(ss - s0) < 1.5:
			continue
		var p := world.path_at(ss)
		var d := world.path_dir(ss)
		steps.box(Vector3(p.x, p.y + 0.04, p.z), Vector3(1.6, 0.12, 0.22), k("5a4030").lerp(k("4f6238"), rng.randf() * 0.4), atan2(d.x, d.y))
	_static(steps, Vector3.ZERO, 0.0, false).name = "RootPlateSteps"
	var crest := world.path_at(s0)
	spots["root_plate"] = Vector3(disc_at.x, dy, disc_at.y)
	spots["root_crest"] = crest
	spots["root_crest_s"] = Vector3(s0, 0, 0)

## the way-markers (F8): old antlers nailed high on trunks by the main path, chalk-pale against the bark, one every 22 to
## 34 m; the two side trails' mouths get crossed antlers
func _antler_markers() -> void:
	var s := mid(14.0, 22.0)
	while s < world.main_len - 10.0:
		if s > World.THROAT_Z0 - 4.0 and s < World.GATE_Z + 26.0:
			s += 6.0        # not in the Throat or the graveyard: those are their own marks
			continue
		var p := world.path_at(s)
		var best := {}
		for e in _tree_near(p.x, p.z, 8.0):
			var t: Dictionary = e[1]
			if t.sp in ["fir", "cedar", "giant", "hemlock"] and world.main_dist(t.p.x, t.p.y) > 1.8:
				best = t
				break
		if not best.is_empty():
			_antler_on(best, Vector2(p.x, p.z), false)
		s += mid(22.0, 34.0)
	for id in ["leshen", "circle"]:
		var tr: Dictionary = world.trail(id)
		var m: Vector2 = tr.pts[2]
		var best := {}
		for e in _tree_near(m.x, m.y, 9.0, true):
			best = e[1]
			break
		if best.is_empty():
			var post := Mesh_.B.new()
			post.rod(Vector3.ZERO, Vector3(0, 2.6, 0), 0.1, 0.08, k("4e3f35"), 5)
			var td: Vector2 = (tr.pts[3] - tr.pts[1]).normalized()
			var side := Vector2(-td.y, td.x) * 1.3
			var pp := Vector3(m.x + side.x, world.height(m.x + side.x, m.y + side.y), m.y + side.y)
			_static(post, pp).name = "AntlerPost"
			block(pp.x, pp.z, 0.15)
			best = {"p": Vector2(pp.x, pp.z), "sp": "post", "scale": 0.25}
		_antler_on(best, m, true)

func _antler_on(t: Dictionary, look: Vector2, crossed: bool) -> void:
	var d: Vector2 = (look - t.p).normalized()
	var r: float = tree_kind_radius(t.sp) * float(t.scale) * 0.8
	var y := world.height(t.p.x, t.p.y) + (mid(3.2, 4.4) if not crossed else 2.3)
	var at := Vector3(t.p.x + d.x * r, y, t.p.y + d.y * r)
	add_inst("antlers_x" if crossed else "antler", 0 if crossed else rng.randi() % 2, at, Vector3.ONE * mid(0.85, 1.2), atan2(d.x, d.y), Vector2.ZERO, custom())
	antlers.append([at, crossed])

func _antler_mesh(seed_: int, crossed: bool) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var b := Mesh_.B.new()
	var bone := k("e6e0d0")
	for side in (2 if crossed else 1):
		var flip := 1.0 if side == 0 else -1.0
		var base := Vector3(0, 0, 0.05)
		var pts := [base]
		for i in 4:
			var t := float(i + 1) / 4.0
			pts.append(base + Vector3(flip * (0.18 + 0.35 * t) * (1.0 if crossed else 0.6), 0.55 * t + 0.1 * sin(t * PI), 0.08 * sin(t * PI)))
		for i in 4:
			b.rod(pts[i], pts[i + 1], lerpf(0.045, 0.02, i / 4.0), lerpf(0.04, 0.015, i / 4.0), bone.darkened(0.05 * i), 5)
			if i > 0:
				var tine: Vector3 = pts[i] + Vector3(-flip * 0.06, r.randf_range(0.14, 0.24), 0.05)
				b.rod(pts[i], tine, 0.022, 0.006, bone, 4)
		if not crossed:
			var p2 := []
			for p in pts:
				p2.append(Vector3(-p.x, p.y, p.z))
			for i in 4:
				b.rod(p2[i], p2[i + 1], lerpf(0.045, 0.02, i / 4.0), lerpf(0.04, 0.015, i / 4.0), bone.darkened(0.05 * i), 5)
				if i > 0:
					b.rod(p2[i], p2[i] + Vector3(0.06, r.randf_range(0.14, 0.24), 0.05), 0.022, 0.006, bone, 4)
	b.blob(Vector3(0, 0, 0.02), Vector3(0.09, 0.07, 0.05), bone.darkened(0.15), bone, r, 0.2, 0.0, 2, 5)
	b.rod(Vector3(0, 0, -0.05), Vector3(0, 0, 0.08), 0.012, 0.01, k("3a3026"), 3)       # the nail
	return b.mesh()

## watching trees (F6): about 1 in 12 old trunks has a face half-formed in the bark (brow, eye hollows, a mouth knot),
## turned toward the nearest path, readable only in raking light. They never move
func _watching_trees() -> void:
	var n := 0
	var pts: PackedVector2Array = world.trail("main").pts
	for key in tree_cells:
		for t in tree_cells[key]:
			if not (t.sp in ["fir", "cedar", "giant"]) or float(t.scale) < 0.9:
				continue
			if rng.randf() > 1.0 / 12.0:
				continue
			var p: Vector2 = t.p
			var near := pts[0]
			for q in pts:
				if q.distance_squared_to(p) < near.distance_squared_to(p):
					near = q
			if near.distance_to(p) > 45.0:
				continue      # nobody would ever see it
			var d := (near - p).normalized()
			var r: float = tree_kind_radius(t.sp) * float(t.scale) * 0.95
			var y := world.height(p.x, p.y) + mid(1.6, 2.6)
			add_inst("face", rng.randi() % 3, Vector3(p.x + d.x * r, y, p.y + d.y * r), Vector3.ONE * clampf(float(t.scale) * 0.8, 0.8, 1.8), atan2(d.x, d.y), Vector2.ZERO, custom())
			n += 1
	counts["watching_trees"] = n

func _face_mesh(seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var b := Mesh_.B.new()
	var bark := k("4e3f35")
	var hollow_c := k("17130f")
	var w := r.randf_range(0.16, 0.24)
	for sx in [-1.0, 1.0]:
		b.blob(Vector3(sx * w, 0.0, 0.0), Vector3(0.08, r.randf_range(0.05, 0.09), 0.04), hollow_c, hollow_c, r, 0.2, 0.0, 2, 6)
		b.rod(Vector3(sx * (w + 0.12), 0.06, 0.02), Vector3(sx * 0.03, 0.12 + r.randf_range(-0.03, 0.03), 0.06), 0.045, 0.03, bark.darkened(0.15), 4)
	b.rod(Vector3(0, 0.1, 0.05), Vector3(0, -0.22, 0.09), 0.04, 0.06, bark.darkened(0.1), 4)
	b.blob(Vector3(r.randf_range(-0.05, 0.05), -0.42, 0.0), Vector3(r.randf_range(0.09, 0.16), 0.045, 0.04), hollow_c, hollow_c, r, 0.3, 0.0, 2, 6)
	return b.mesh()

const FERN_FRONDS := [3, 5, 7, 8, 9, 11, 14]
const SHROOM_N := [1, 2, 3, 5, 7, 9]

## one mushroom cluster: colour from four, 1 to 9 stems, the faint glow on 1 in 12
func add_shrooms(at: Vector3, sc: float, glow := -1.0) -> void:
	var c := custom()
	c.b = glow if glow >= 0.0 else (0.4 if rng.randf() < 1.0 / 12.0 else 0.0)
	var n := int(round(mid(0.0, 5.0)))
	add_inst("shroom%d" % (rng.randi() % 4), n, at, Vector3.ONE * sc, rng.randf() * TAU, Vector2.ZERO, c)

func _meshes() -> Dictionary:
	var M := Mesh_
	var d := {}
	d["fir"] = [[M.fir(1, false, FIR_FIRST[0]), M.fir(2, false, FIR_FIRST[1]), M.fir(3, false, FIR_FIRST[2])], [M.fir(1, true), M.fir(2, true)]]
	d["cedar"] = [[M.cedar(4, false, CEDAR_FIRST[0]), M.cedar(5, false, CEDAR_FIRST[1]), M.cedar(6, false, CEDAR_FIRST[2])], [M.cedar(3, true), M.cedar(4, true)]]
	d["hemlock"] = [[M.hemlock(7, false, HEMLOCK_FIRST[0]), M.hemlock(8, false, HEMLOCK_FIRST[1]), M.hemlock(9, false, HEMLOCK_FIRST[2])], [M.hemlock(5, true), M.hemlock(6, true)]]
	d["giant"] = [[M.giant(7), M.giant(8)], [M.giant(7, true), M.giant(8, true)]]
	d["maple"] = [[M.maple(9)], [M.maple(9, true)]]
	d["snag"] = [[M.snag(13), M.snag(14)], [M.snag(13, true), M.snag(14, true)]]
	d["whitesnag"] = [[M.snag(17, false, true), M.snag(18, false, true)], [M.snag(17, true, true)]]
	d["pine"] = [[M.shore_pine(15), M.shore_pine(16)], [M.shore_pine(15, true), M.shore_pine(16, true)]]
	var ferns := []
	for i in FERN_FRONDS.size():
		ferns.append(M.fern(21 + i))
	d["fern"] = [ferns, []]
	d["bush"] = [[M.bush(31), M.bush(32)], []]
	d["cabbage"] = [[M.skunk_cabbage(35), M.skunk_cabbage(36)], []]
	for kind in 5:
		var set_ := []
		for n in SHROOM_N:
			set_.append(M.shroom(40 + kind * 10 + n, kind, n))
		d["shroom%d" % kind] = [set_, []]
	for kind in 3:
		d["rock%d" % kind] = [[M.rock(0, kind), M.rock(1, kind)], []]
	d["log"] = [[M.log_(80), M.log_(81)], []]
	d["nurse"] = [[M.nurse_log(85)], []]
	d["stump"] = [[M.stump(90)], []]
	d["slug"] = [[M.slug(110)], []]
	d["broom"] = [[M.broom(120)], []]
	d["roots"] = [[M.root_arch(121), M.root_arch(122)], []]
	d["hollow"] = [[M.hollow(123)], []]
	d["face"] = [[_face_mesh(124), _face_mesh(125), _face_mesh(126)], []]
	d["antler"] = [[_antler_mesh(127, false), _antler_mesh(128, false)], []]
	d["antlers_x"] = [[_antler_mesh(129, true)], []]
	return d

## [near end, far begin, far end, casts shadows]: the near trees to about 45 m, simple columns past that, nothing past the fog
const RANGES := {
	"fir": [48.0, 40.0, 120.0, true], "cedar": [48.0, 40.0, 120.0, true], "hemlock": [42.0, 34.0, 100.0, true],
	"giant": [80.0, 66.0, 160.0, true], "maple": [70.0, 60.0, 140.0, true], "snag": [48.0, 40.0, 110.0, true], "pine": [60.0, 50.0, 140.0, true],
	"fern": [32.0, 0.0, 0.0, false], "bush": [40.0, 0.0, 0.0, false], "cabbage": [30.0, 0.0, 0.0, false],
	"rock0": [60.0, 0.0, 0.0, false], "rock1": [60.0, 0.0, 0.0, false], "rock2": [60.0, 0.0, 0.0, false],
	"log": [60.0, 0.0, 0.0, false], "nurse": [80.0, 0.0, 0.0, true], "stump": [50.0, 0.0, 0.0, false], "slug": [24.0, 0.0, 0.0, false],
	"whitesnag": [70.0, 60.0, 140.0, true], "broom": [70.0, 0.0, 0.0, false], "roots": [50.0, 0.0, 0.0, true], "hollow": [50.0, 0.0, 0.0, false],
	"face": [30.0, 0.0, 0.0, false], "antler": [45.0, 0.0, 0.0, false], "antlers_x": [45.0, 0.0, 0.0, false],
}

var _mesh_cache := {}

## bark and the small things wear the forest's shared paint; boughs, leaves, ferns and stones came with their own picture
func _dress_mesh(m: Mesh) -> void:
	for i in m.get_surface_count():
		if m.surface_get_material(i) == null:
			m.surface_set_material(i, foliage)

func _commit_batches() -> void:
	if _mesh_cache.is_empty():
		_mesh_cache = _meshes()
	var meshes := _mesh_cache
	var holder := host.get_node_or_null("Instances")
	if holder == null:
		holder = Node3D.new()
		holder.name = "Instances"
		host.add_child(holder)
	for key in batches:
		var parts: PackedStringArray = key.split("|")
		var sp: String = parts[0]
		var variant := int(parts[1])
		var list: Array = batches[key]
		var set_: Array = meshes[sp]
		var near_list: Array = set_[0]
		var far_list: Array = set_[1]
		var info: Array = RANGES.get(sp, [40.0, 0.0, 0.0, false])
		var vi := variant % near_list.size()
		for lod in 2:
			if lod == 1 and far_list.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = near_list[vi] if lod == 0 else far_list[vi % far_list.size()]
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i][0])
				mm.set_instance_custom_data(i, list[i][1])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%s_%d" % [sp, key.replace("|", "_"), lod]
			mmi.multimesh = mm
			_dress_mesh(mm.mesh)
			if lod == 0:
				mmi.visibility_range_end = info[0]
				if not far_list.is_empty():
					mmi.visibility_range_end_margin = 8.0
					mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			else:
				mmi.visibility_range_begin = info[1]
				mmi.visibility_range_begin_margin = 8.0
				mmi.visibility_range_end = info[2]
			if not info[3] or lod == 1:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mmi)
	batches.clear()

# ------------------------------------------------------------------ structures
func _stone(shade := 0.0) -> Color:
	return k("7e7a70").lerp(k("2f3134"), shade)

func _static(b, at := Vector3.ZERO, yaw := 0.0, shadow := true) -> MeshInstance3D:
	return _node(b.mesh(), foliage, at, yaw, shadow)

func _lamp_light(at: Vector3, energy: float, range_: float, tint := Color("ffb65c")) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.light_energy = 0.0
	l.omni_range = range_
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	host.add_child(l)
	lamps.append([l, energy])
	return l

## the Forest Gate seen from the forest side: stone piers, the iron gate left ajar, the WRENHAVEN board, the gate lantern
func _gate() -> void:
	var b = Mesh_.B.new()
	var z := -1.0
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 2.4, 1.7, z), Vector3(1.1, 3.4, 1.1), _stone(0.2))
		b.box(Vector3(sx * 2.4, 3.5, z), Vector3(1.4, 0.25, 1.4), _stone(0.4))
		b.blob(Vector3(sx * 2.4, 3.9, z), Vector3(0.42, 0.42, 0.42), k("6a6a60"), k("8a8a7e"), rng, 0.05, 0.0, 3, 6)
		b.blob(Vector3(sx * 2.4, 3.65, z), Vector3(0.7, 0.12, 0.7), k("4f6238"), k("7d9040"), rng, 0.2, 0.0, 2, 6)
	b.box(Vector3(0, 3.0, z), Vector3(5.0, 0.18, 0.4), k("2e241d"))
	for i in 6:      # the left leaf, shut
		b.rod(Vector3(-2.0 + i * 0.36, 0.0, z), Vector3(-2.0 + i * 0.36, 2.9, z), 0.03, 0.025, k("26241f"), 4)
	for i in 6:      # the right leaf, swung open toward you
		var hinge := Vector3(1.9, 0.0, z)
		var off := Vector3(-0.36 * i, 0, 0).rotated(Vector3.UP, -1.1)
		b.rod(hinge + off, hinge + off + Vector3(0, 2.9, 0), 0.03, 0.025, k("26241f"), 4)
	# the board over the gate
	b.box(Vector3(0, 3.55, z + 0.25), Vector3(3.0, 0.5, 0.08), k("a98857"))
	b.box(Vector3(0, 3.55, z + 0.3), Vector3(2.6, 0.08, 0.02), k("2e241d"))
	b.box(Vector3(-11.0, 2.2, z), Vector3(17.0, 4.4, 1.0), _stone(0.3))
	b.box(Vector3(11.0, 2.2, z), Vector3(17.0, 4.4, 1.0), _stone(0.3))
	b.box(Vector3(0, 9.0, z - 3.0), Vector3(60.0, 18.0, 2.0), _stone(0.5))
	_static(b, Vector3(0, gy(0, 0), 0)).name = "ForestGate"
	var label := Label3D.new()
	label.text = "WRENHAVEN"
	label.font_size = 64
	label.pixel_size = 0.0055
	label.modulate = Color("2e241d")
	label.outline_size = 0
	label.position = Vector3(0, gy(0, 0) + 3.56, z + 0.35)
	label.double_sided = false
	label.rotation.y = 0.0
	host.add_child(label)
	spots["gate"] = Vector3(0, gy(0, 0), -1.0)
	for x in [-2.4, 2.4]:
		block(x, -1.0, 0.8)
	for sx in [-1.0, 1.0]:
		for t in range(0, 9):
			block(sx * (4.0 + t * 2.0), -1.0, 1.0)
	var lamp := Mesh_.lantern_post()
	var lp := Vector3(2.4, gy(2.4, 0.6), 0.6)
	_node(lamp[0], foliage, lp)
	_node(lamp[1], pane_mat, lp, 0.0, false)
	_lamp_light(lp + Vector3(0.38, 2.2, 0), 1.6, 12.0)
	block(lp.x, lp.z, 0.15)

## the grown gate (F3): two cedars that grew together into an arch 4 m tall, an old iron gate fused into the bark of both,
## one leaf swallowed shut, the other stuck half open. You step out of the Throat to face it
func _grown_gate() -> void:
	var z := World.GATE_Z
	var bark := k("7a4b2e")
	var b := Mesh_.B.new()
	for sx in [-1.0, 1.0]:
		var foot := Vector3(sx * 2.05, gy(sx * 2.05, z) - 0.2, z)
		plant_tree("cedar", 2, foot.x + sx * 0.9, foot.z + 0.6, mid(1.25, 1.45), 1.0, Vector2(sx, 0) * deg_to_rad(3.0), false, false)
		# the trunk rises nearly straight, then bows in over the path and meets its twin: a round-shouldered arch
		var pts := []
		for i in 9:
			var t := float(i) / 8.0
			pts.append(foot + Vector3(-sx * 2.05 * pow(t, 2.6), 4.6 * sin(t * PI * 0.5), 0.15 * sin(t * PI)))
		for i in 8:
			var t := float(i) / 7.0
			var col := bark.lerp(k("4f6238"), 0.5 * (1.0 - t) * (0.6 + 0.4 * float(sx > 0)))
			b.rod(pts[i], pts[i + 1], lerpf(0.5, 0.34, t), lerpf(0.48, 0.32, t), col, 10)
		# flared roots, gripping the path's edge stones
		for r in 4:
			var a := TAU * r / 4.0 + rng.randf()
			var d := Vector3(cos(a), 0, sin(a))
			b.rod(foot + Vector3(0, 0.9, 0), foot + d * mid(1.0, 1.8) + Vector3(0, -0.15, 0), 0.24, 0.07, bark.lerp(k("4f6238"), 0.4), 5)
		block(foot.x, foot.z, 0.6)
	# where they fused: a burl, and a single trunk carrying on up between their crowns
	var top := Vector3(0, gy(0, z) + 4.55, z + 0.1)
	b.blob(top, Vector3(0.8, 0.55, 0.6), bark.darkened(0.1), bark, rng, 0.25, 0.0, 4, 8)
	b.rod(top, top + Vector3(0.3, 5.5, 0.2), 0.6, 0.3, bark, 10)
	_static(b).name = "GrownGate"
	# the iron gate, its hinges and its outer bars sunk in the bark
	var iron := k("26241f")
	var f := Mesh_.B.new()
	for leaf in 2:
		var sx := -1.0 if leaf == 0 else 1.0
		var hinge := Vector3(sx * 1.5, gy(sx * 1.5, z), z + 0.05)
		var swing := 0.0 if leaf == 0 else 1.05        # the right leaf stuck half open
		var dirv := Vector3(-sx, 0, 0).rotated(Vector3.UP, -sx * swing)
		for bar in 7:
			var p := hinge + dirv * (bar * 0.17)
			var h := 1.55 + 0.18 * sin(bar / 6.0 * PI)
			f.rod(p, p + Vector3(0, h, 0), 0.016, 0.014, iron, 4)
			f.rod(p + Vector3(0, h, 0), p + Vector3(0, h + 0.1, 0), 0.022, 0.0, iron, 4)
		for hh in [0.25, 1.0, 1.45]:
			f.rod(hinge + Vector3(0, hh, 0), hinge + dirv * 1.02 + Vector3(0, hh, 0), 0.018, 0.018, iron, 4)
		if leaf == 0:
			block(-1.0, z + 0.05, 0.45)
	# bark grown over the hinges: lips of cedar round the iron
	for sx in [-1.0, 1.0]:
		for hh in [0.25, 1.0, 1.45]:
			f.blob(Vector3(sx * 1.55, gy(sx * 1.55, z) + hh, z + 0.05), Vector3(0.16, 0.12, 0.16), bark, bark.lightened(0.1), rng, 0.3, 0.0, 2, 6)
	_static(f).name = "GateIron"
	spots["grown_gate"] = Vector3(0, gy(0, z), z)

## the graveyard (F2): the trees have taken the graves. Half the stones stand in the ground, leaning in at most three
## directions; the rest are held up in roots and trunks at knee, chest, head height and up to 4 m. One split stone has
## its halves 2 m apart. The stones are drawn from section 8.1's ranges, 1 in 8 an odd one
func _graveyard() -> void:
	var g := World.GRAVE
	_stump_chapel(Vector3(World.CHAPEL.x, 0, World.CHAPEL.y))
	var leans := []
	for i in 3:
		leans.append(Vector2(cos(i * 2.1 + 0.4), sin(i * 2.1 + 0.4)))
	var placed := [World.WYNN, World.MAPLE, Vector2(6.5, 66.0), World.CHAPEL]
	var recent := []          # the stones placed so far: the neighbour rule compares against the two nearest
	var count := 0
	var lifted_n := 0
	var tries := 0
	var want := 18 + rng.randi() % 7          # 18 to 24
	while count < want and tries < 2000:
		tries += 1
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * (World.GRAVE_R - 2.5)
		var x := g.x + cos(a) * rr
		var z := g.y + sin(a) * rr
		if world.main_dist(x, z) < 2.4 or z < World.GATE_Z + 3.5:
			continue
		var ok := true
		for p in placed:
			if Vector2(x, z).distance_to(p) < (6.0 if p == World.CHAPEL else 2.3):
				ok = false
		if not ok:
			continue
		placed.append(Vector2(x, z))
		var st := _draw_stone(x, z, recent)
		recent.append(st)
		var lift := count % 2 == 1 and world.main_dist(x, z) > 3.2       # every other one, the trees have it
		var y: float = gy(x, z) - st.sunk
		var yaw: float = atan2(-x, World.GATE_Z - z) * 0.5 + rng.randf_range(-0.25, 0.25)       # facing the gate, roughly
		if lift:
			var h: float = [0.55, 1.3, 1.85, mid(2.6, 4.0)][lifted_n % 4]      # knee, chest, head, overhead
			lifted_n += 1
			_lift_stone(st, Vector3(x, gy(x, z), z), h, yaw)
		else:
			var inst := _node(st.mesh, foliage, Vector3(x, y, z), yaw)
			inst.rotation.x = st.lean.x
			inst.rotation.z = st.lean.y
			inst.name = "Stone%d" % count
			block(x, z, 0.35 + st.w * 0.3)
			ankle_mists.append(_thread(Vector3(x, gy(x, z), z)))
			if count % 3 == 0:
				_candle(Vector3(x + 0.45, y, z - 0.35), false)
		count += 1
	# the split stone: one half in the ground, the other carried 2 m away up a trunk
	var sp := Vector2(g.x + 9.5, g.y + 6.0)
	var half := Mesh_.B.new()
	var sc := _stone(0.2)
	half.box(Vector3(0, 0.3, 0), Vector3(0.62, 0.6, 0.15), sc)
	half.box(Vector3(0.18, 0.66, 0), Vector3(0.26, 0.14, 0.15), sc.darkened(0.08))
	half.blob(Vector3(0, 0.04, 0), Vector3(0.4, 0.1, 0.2), k("4f6238"), k("7d9040"), rng, 0.25, 0.0, 2, 6)
	_static(half, Vector3(sp.x, gy(sp.x, sp.y) - 0.08, sp.y), 0.4).name = "SplitStoneLow"
	block(sp.x, sp.y, 0.45)
	var top_half := Mesh_.B.new()
	top_half.box(Vector3(0, 0.22, 0), Vector3(0.62, 0.44, 0.15), sc)
	top_half.box(Vector3(-0.14, -0.04, 0), Vector3(0.3, 0.1, 0.15), sc.darkened(0.08))
	var tp := Vector2(sp.x + 1.4, sp.y + 1.45)
	plant_tree("hemlock", 1, tp.x + 0.45, tp.y + 0.2, 0.9, 1.0, Vector2.ZERO, false, false)
	_static(top_half, Vector3(tp.x, gy(tp.x, tp.y) + 2.1, tp.y), 0.5).name = "SplitStoneHigh"
	_bark_lip(Vector3(tp.x + 0.12, gy(tp.x, tp.y) + 2.25, tp.y + 0.05), 0.5)
	lifted.append([Vector3(tp.x, gy(tp.x, tp.y), tp.y), 2.1])
	count += 1
	spots["stone_count"] = Vector3(count, lifted.size(), 0)
	# old iron grave rails, swallowed by the bark of the trees round the yard's rim
	var iron := k("26241f")
	var rails := Mesh_.B.new()
	for i in 5:
		var a := rng.randf_range(0.4, PI - 0.4) + (PI if i % 2 == 0 else 0.0)
		var p := g + Vector2(cos(a), sin(a)) * (World.GRAVE_R - 1.0)
		var d := Vector2(-sin(a), cos(a)) * mid(1.6, 3.2)
		var y0 := gy(p.x, p.y)
		for j in 5:
			var q := p + d * (j / 4.0)
			rails.rod(Vector3(q.x, y0, q.y), Vector3(q.x, y0 + 0.75, q.y), 0.014, 0.012, iron, 4)
		rails.rod(Vector3(p.x, y0 + 0.7, p.y), Vector3(p.x + d.x, y0 + 0.62, p.y + d.y), 0.016, 0.016, iron, 4)
		var e := p + d
		if not near_block(e.x, e.y, 0.3):
			plant_tree("cedar", rng.randi() % 3, e.x + d.normalized().x * 0.6, e.y + d.normalized().y * 0.6, mid(1.0, 1.5), 1.0, _draw_lean(e.x, e.y), false, false)
		_bark_lip(Vector3(e.x, y0 + 0.66, e.y), 0.3)
	_static(rails).name = "GraveRails"
	_wynn_aloft()
	# a small weeping angel to one side, where Tilly plays; the trees have not taken her yet, but a root is trying
	var an := Mesh_.B.new()
	an.box(Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 1.0), _stone(0.25))
	an.rod(Vector3(0, 0.8, 0), Vector3(0, 2.0, 0), 0.38, 0.16, k("a8aaa4"), 8)
	an.blob(Vector3(0, 2.14, 0.05), Vector3(0.18, 0.21, 0.18), k("b0b2ac"), k("c0c2bc"), rng, 0.0, 0.0, 4, 8)
	for sx in [-1.0, 1.0]:
		an.rod(Vector3(sx * 0.22, 1.65, -0.16), Vector3(sx * 0.7, 2.6, -0.45), 0.08, 0.02, k("a0a29c"), 5)
		an.rod(Vector3(sx * 0.18, 1.85, 0.08), Vector3(sx * 0.02, 2.15, 0.18), 0.055, 0.04, k("a8aaa4"), 5)
	an.rod(Vector3(-0.9, -0.1, 0.6), Vector3(-0.45, 0.85, 0.3), 0.14, 0.06, k("7a4b2e").lerp(k("4f6238"), 0.4), 5)
	an.rod(Vector3(-0.45, 0.85, 0.3), Vector3(0.1, 1.2, 0.36), 0.06, 0.02, k("7a4b2e").lerp(k("4f6238"), 0.4), 4)
	var ap := put("angel", 6.5, 66.0)
	_static(an, ap, -0.5).name = "WeepingAngel"
	block(ap.x, ap.z, 0.75)
	# the caught wisp: a little lantern hung from an iron crook by the gate (a choice, forest.gd)
	var jb := Mesh_.B.new()
	jb.rod(Vector3.ZERO, Vector3(0, 1.45, 0), 0.035, 0.03, iron, 4)
	jb.rod(Vector3(0, 1.45, 0), Vector3(-0.32, 1.45, 0), 0.025, 0.025, iron, 4)
	jb.rod(Vector3(-0.32, 1.45, 0), Vector3(-0.32, 1.34, 0), 0.01, 0.01, iron, 3)
	jb.box(Vector3(-0.32, 1.17, 0), Vector3(0.18, 0.035, 0.18), iron)
	jb.box(Vector3(-0.32, 0.98, 0), Vector3(0.16, 0.035, 0.16), iron)
	for dx in [-1.0, 1.0]:
		for dz in [-1.0, 1.0]:
			jb.rod(Vector3(-0.32 + dx * 0.075, 0.98, dz * 0.075), Vector3(-0.32 + dx * 0.075, 1.17, dz * 0.075), 0.008, 0.008, iron, 3)
	var jp := put("wisp_post", 3.4, World.GATE_Z + 2.2)
	spots["wisp_jar"] = jp + Vector3(-0.32, 1.08, 0)
	_static(jb, jp).name = "WispJar"
	block(jp.x, jp.z, 0.15)
	# where the ghost lights drift, over the stones and up among the lifted ones
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf() * 0.5
		var rr := rng.randf_range(4.0, World.GRAVE_R - 4.0)
		var x := g.x + cos(a) * rr
		var z := g.y + sin(a) * rr
		wisp_homes.append(Vector3(x, gy(x, z) + mid(0.7, 3.6), z))
	spots["grave_centre"] = Vector3(g.x, gy(g.x, g.y), g.y)
	# a bench near the maple, facing her stone: sit with Wynn
	var bp := put("grave_bench", World.MAPLE.x - 3.0, World.MAPLE.y + 4.8)
	_bench("grave", bp, atan2(World.MAPLE.x - bp.x, World.MAPLE.y - bp.z) + PI)

## one gravestone from section 8.1's ranges: height 0.45 to 1.4 m, width 0.3 to 0.9 m, lean 0 to 18 degrees (in one of
## the yard's three directions), sunk 0 to 25 cm, top from five shapes; 1 in 8 an odd one (an obelisk, a pet's tiny stone,
## a bench-grave, or one half swallowed by a root). The neighbour rule redraws a shape or height class that matches
func _draw_stone(x: float, z: float, recent: Array) -> Dictionary:
	var near := []
	for r in recent:
		near.append([Vector2(x, z).distance_to(r.at), r])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var st := {}
	for attempt in 4:
		st = {"at": Vector2(x, z), "h": mid(0.45, 1.4), "w": mid(0.3, 0.9), "top": rng.randi() % 5, "odd": -1,
			"lean_i": rng.randi() % 3, "lean_a": deg_to_rad(mid(0.0, 18.0)), "sunk": mid(0.0, 0.25), "seed": rng.randi()}
		if rng.randf() < 1.0 / 8.0:
			st.odd = rng.randi() % 4
		st.hc = 0 if st.h < 0.75 else (1 if st.h < 1.1 else 2)
		var clash := false
		for i in mini(2, near.size()):
			var nb: Dictionary = near[i][1]
			var hits := int(nb.top == st.top) + int(nb.hc == st.hc) + int(nb.lean_i == st.lean_i)
			if hits >= 2:
				clash = true
		if not clash:
			break
		counts["stone_redraws"] = counts.get("stone_redraws", 0) + 1
	var d: Vector2 = [Vector2(cos(0.4), sin(0.4)), Vector2(cos(2.5), sin(2.5)), Vector2(cos(4.6), sin(4.6))][st.lean_i]
	st.lean = Vector2(d.y, -d.x) * st.lean_a
	st.mesh = _stone_mesh(st)
	if st.odd >= 0:
		counts["odd_graves"] = counts.get("odd_graves", 0) + 1
	return st

func _stone_mesh(st: Dictionary) -> Mesh:
	var r := RandomNumberGenerator.new()
	r.seed = st.seed
	var b := Mesh_.B.new()
	var stone := k("7e7a70").lerp(k("5a5a52"), r.randf() * 0.6).lerp(k("8a8e96"), r.randf() * 0.3)
	var th := r.randf_range(0.12, 0.18)
	var h: float = st.h
	var w: float = st.w
	match st.odd:
		0:      # an obelisk
			b.box(Vector3(0, 0.12, 0), Vector3(0.5, 0.24, 0.5), stone.darkened(0.1))
			b.rod(Vector3(0, 0.24, 0), Vector3(0, 0.24 + h * 1.5, 0), 0.17, 0.08, stone, 4)
			b.rod(Vector3(0, 0.24 + h * 1.5, 0), Vector3(0, 0.36 + h * 1.5, 0), 0.08, 0.0, stone, 4)
		1:      # a pet's: tiny, a paw carved on it
			b.box(Vector3(0, 0.12, 0), Vector3(0.26, 0.24, 0.1), stone)
			b.blob(Vector3(0, 0.15, 0.055), Vector3(0.04, 0.035, 0.01), stone.darkened(0.3), stone.darkened(0.3), r, 0.0, 0.0, 2, 5)
		2:      # a bench-grave: a stone seat with a name along its back
			b.box(Vector3(0, 0.22, 0), Vector3(1.2, 0.08, 0.4), stone)
			b.box(Vector3(0, 0.55, -0.17), Vector3(1.2, 0.6, 0.08), stone)
			for sx in [-0.5, 0.5]:
				b.box(Vector3(sx, 0.1, 0), Vector3(0.12, 0.2, 0.36), stone.darkened(0.1))
		3:      # half swallowed by a root
			b.box(Vector3(0, h * 0.5, 0), Vector3(w, h, th), stone)
			b.rod(Vector3(-w, -0.1, 0.3), Vector3(0.05, h * 0.8, 0.1), 0.16, 0.08, k("7a4b2e").lerp(k("4f6238"), 0.35), 6)
			b.rod(Vector3(0.05, h * 0.8, 0.1), Vector3(w * 0.9, -0.1, -0.25), 0.1, 0.06, k("7a4b2e").lerp(k("4f6238"), 0.35), 6)
		_:
			var body := h - (w * 0.5 if st.top in [0, 1] else 0.0)
			b.box(Vector3(0, body * 0.5, 0), Vector3(w, body, th), stone)
			match st.top:
				0:      # round
					var rr: Array = b.ring(body, w * 0.5, stone, 10, 1.0)
					for i in rr.size():
						b.v[rr[i]].z *= th / w
					b.cap(rr, body, stone.lightened(0.05), true)
				1:      # pointed
					b.rod(Vector3(0, body, 0), Vector3(0, h, 0), w * 0.5, 0.01, stone, 4)
				2:      # broken: a jagged corner gone
					b.box(Vector3(-w * 0.2, body + 0.06, 0), Vector3(w * 0.6, 0.12, th), stone.darkened(0.05))
				3:      # a cross on a short shaft
					b.box(Vector3(0, body + 0.25, 0), Vector3(0.12, 0.5, th), stone)
					b.box(Vector3(0, body + 0.32, 0), Vector3(0.44, 0.1, th), stone)
				_:      # a plain slab, the top bevelled
					b.box(Vector3(0, body + 0.03, 0), Vector3(w * 0.92, 0.06, th * 0.8), stone.lightened(0.04))
	# moss in the joints and at the foot (section 8.1: stones 0.3 to 1.0 of moss)
	var moss := r.randf_range(0.3, 1.0)
	b.blob(Vector3(0, 0.04, 0), Vector3(0.3 + w * 0.3 * moss, 0.06 + 0.06 * moss, 0.2), k("4f6238"), k("7d9040"), r, 0.25, 0.0, 2, 6)
	if moss > 0.55:
		b.blob(Vector3(r.randf_range(-w * 0.3, w * 0.3), h * 0.8, 0), Vector3(0.12 * moss, 0.05, th * 0.6), k("4f6238"), k("7d9040"), r, 0.3, 0.0, 2, 5)
	return b.mesh()

## a stone the trees took: low ones ride on an arch of roots, high ones are held in a trunk's side by a lip of bark
func _lift_stone(st: Dictionary, foot: Vector3, h: float, yaw: float) -> void:
	var at := foot + Vector3(0, h, 0)
	if h < 1.0:
		add_inst("roots", 0, foot + Vector3(0, h - 1.15, 0), Vector3.ONE * mid(0.7, 1.0), rng.randf() * TAU, Vector2.ZERO, custom())
		block(foot.x, foot.z, 0.7)
	else:
		# the trunk behind it: the stone sits in its face, half swallowed
		var back := Vector3(0, 0, -0.55).rotated(Vector3.UP, yaw)
		var sp := "cedar" if h > 2.2 else "hemlock"
		plant_tree(sp, rng.randi() % 3, foot.x + back.x, foot.z + back.z, mid(0.95, 1.3), 1.0, Vector2.ZERO, false, false)
		_bark_lip(at + Vector3(0, st.h * 0.4, 0) + back * 0.3, st.w * 0.6)
	var inst := _node(st.mesh, foliage, at, yaw)
	inst.rotation.x = st.lean.x * 0.5
	inst.rotation.z = st.lean.y * 0.5
	lifted.append([foot, h])

## bark grown round something: a ragged lip of cedar
func _bark_lip(at: Vector3, r: float) -> void:
	var b := Mesh_.B.new()
	var bark := k("7a4b2e").lerp(k("4f6238"), 0.3)
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf() * 0.5
		b.blob(Vector3(cos(a) * r * 0.8, sin(a) * r * 0.6, 0), Vector3(0.18, 0.14, 0.16), bark, bark.lightened(0.08), rng, 0.3, 0.0, 2, 5)
	_static(b, at).name = "BarkLip"

## a slow thread of mist rising from a grave (dusk and night only, F2)
func _thread(at: Vector3) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 2.6)
	var m := _mist(q, at + Vector3(0, 1.3, 0), 0.4, 40.0)
	m.set_meta("thread", true)
	return m

## Wynn's stone, aloft (F4): the highest lifted stone, cradled 3 m up in the maple's fork, its open book facing the path. A
## ladder of root-steps climbs the trunk to it; the fresh roses lie on the top step; her sleeping glow rests in the fork
func _wynn_aloft() -> void:
	var m := World.MAPLE
	var base := Vector3(m.x, gy(m.x, m.y), m.y)
	var face := atan2(0.0 - m.x, 60.0 - m.y)       # toward the path
	var fork := base + Vector3(0, 3.05, 0)
	var w := Mesh_.B.new()
	var slate := k("7e7a70").lerp(k("8a8e96"), 0.5)
	w.box(Vector3(0, 0.55, 0), Vector3(0.74, 1.1, 0.17), slate)
	var top: Array = w.ring(1.1, 0.37, slate, 10, 1.0)
	for i in top.size():
		w.v[top[i]].z *= 0.23
	w.cap(top, 1.1, slate.lightened(0.05), true)
	w.box(Vector3(-0.1, 0.72, 0.09), Vector3(0.2, 0.26, 0.02), k("5a5e66"), 0.0)      # the open book, two pages
	w.box(Vector3(0.1, 0.72, 0.09), Vector3(0.2, 0.26, 0.02), k("5a5e66"), 0.0)
	w.box(Vector3(0, 0.72, 0.1), Vector3(0.02, 0.27, 0.02), k("3a3e46"))
	var st := _static(w, fork + Vector3(0, -0.15, 0), face)
	st.rotation.z = 0.08
	st.name = "WynnStone"
	_bark_lip(fork + Vector3(0, 0.05, 0), 0.55)
	# the root-steps, spiralling up the path side of the trunk
	var steps := Mesh_.B.new()
	var wood := k("6a5040").lerp(k("4f6238"), 0.3)
	var last := Vector3.ZERO
	for i in 5:
		var a := face - 0.9 + i * 0.42
		var y := 0.5 + i * 0.52
		var out := Vector3(sin(a), 0, cos(a))
		var p := base + out * 0.95 + Vector3(0, y, 0)
		steps.rod(base + out * 0.45 + Vector3(0, y - 0.25, 0), p, 0.11, 0.09, wood, 5)
		steps.box(p + Vector3(0, 0.03, 0), Vector3(0.42, 0.07, 0.3), wood.lightened(0.06), a)
		last = p
	_static(steps).name = "RootSteps"
	# the roses on the top step (the clearing's only flowers, #B86A6E)
	var fl := Mesh_.B.new()
	for i in 9:
		var fc := k("b86a6e").lerp(k("d89a9c"), rng.randf() * 0.5)
		var o := Vector3(rng.randf_range(-0.14, 0.14), 0.07, rng.randf_range(-0.1, 0.1))
		fl.rod(o, o + Vector3(rng.randf_range(-0.12, 0.12), 0.03, rng.randf_range(-0.1, 0.1)), 0.006, 0.005, k("4f6238"), 3)
		fl.blob(o + Vector3(0, 0.03, 0), Vector3(0.05, 0.035, 0.05), fc, fc.lightened(0.15), rng, 0.0, 0.0, 2, 5)
	_static(fl, last, face, false).name = "WynnRoses"
	spots["wynn_grave"] = base
	spots["wynn_fork"] = fork + Vector3(0, 0.5, 0)
	spots["wynn_grave_stone"] = fork + Vector3(0, 0.55, 0) + Vector3(sin(face), 0, cos(face)) * 0.15
	spots["wynn_flowers"] = last + Vector3(0, 0.1, 0)
	_candle(base + Vector3(sin(face) * 1.3 + 0.4, 0, cos(face) * 1.3), true)
	_candle(base + Vector3(sin(face) * 1.3 - 0.4, 0, cos(face) * 1.3 + 0.2), true)
	lifted.append([base, 3.05])

## the Stump Chapel (F3): a giant cedar stump 9 m across and 7 m tall, hollowed into a room: a carved door facing the
## gate, one round window, a bell hanging from a living branch that grows out of its rim. A raven sits on the rim
func _stump_chapel(at: Vector3) -> void:
	at.y = gy(at.x, at.z)
	var b := Mesh_.B.new()
	var veins := Mesh_.B.new()
	var R := World.CHAPEL_R
	var sides := 28
	var bark := k("7a4b2e")
	var inner := k("8a5636")
	var door_a := atan2(0.0 - at.x, World.GATE_Z - at.z)      # toward the gate
	var win_a := door_a + PI * 0.62
	var rows := [0.0, 0.8, 1.6, 2.4, 3.2, 4.0, 4.8, 5.6, 6.3, 7.0]
	var outer_v := []
	var inner_v := []
	for j in rows.size():
		var y: float = rows[j]
		var ro := []
		var ri := []
		for i in sides + 1:
			var a := TAU * i / sides
			var flare := 1.0 + 0.28 * pow(1.0 - y / 7.0, 4.0) + 0.05 * sin(a * 7.0)       # buttresses, fluting
			var rim := 0.0
			if j == rows.size() - 1:
				rim = -1.2 * absf(sin(a * 2.5 + 0.7)) * float(i % 3 != 0)      # the broken, jagged top
			var d := Vector3(sin(a), 0, cos(a))
			var col := bark.lerp(k("4f6238"), clampf(0.6 - y / 4.0 + 0.4 * float(d.z > 0.3), 0.0, 0.8))
			if j >= rows.size() - 2:
				col = col.lerp(k("4f6238"), 0.6)      # moss on the rim
			ro.append(b.vert(at + d * R * flare + Vector3(0, y + rim, 0), d, col))
			ri.append(b.vert(at + d * (R - 0.65) * (flare - 0.05) + Vector3(0, y + rim, 0), -d, inner.lerp(k("5a3a24"), y / 9.0)))
		outer_v.append(ro)
		inner_v.append(ri)
	for j in rows.size() - 1:
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var y: float = (rows[j] + rows[j + 1]) * 0.5
			if absf(angle_difference(a, door_a)) < 0.2 and y < 2.3:
				continue      # the door
			if absf(angle_difference(a, win_a)) < 0.12 and y > 3.0 and y < 4.4:
				continue      # the round window (its frame below)
			b.quad(outer_v[j][i], outer_v[j + 1][i], outer_v[j + 1][i + 1], outer_v[j][i + 1])
			b.quad(inner_v[j][i + 1], inner_v[j + 1][i + 1], inner_v[j + 1][i], inner_v[j][i])
	var jt := rows.size() - 1
	for i in sides:
		b.quad(outer_v[jt][i], outer_v[jt][i + 1], inner_v[jt][i + 1], inner_v[jt][i])
	# the door: carved planks under an arch of bark, ajar
	var dd := Vector3(sin(door_a), 0, cos(door_a))
	var ds := Vector3(dd.z, 0, -dd.x)
	var dp := at + dd * (R + 0.05)
	b.box(dp + ds * 0.45 + Vector3(0, 1.0, 0) + dd * 0.25, Vector3(0.9, 2.0, 0.08), k("5a4030"), door_a + 0.5)
	for t in 7:
		var a0 := float(t) / 6.0 * PI
		b.blob(dp + ds * cos(a0) * 0.95 + Vector3(0, 2.0 + sin(a0) * 0.45, 0), Vector3(0.12, 0.12, 0.12), bark.darkened(0.15), bark, rng, 0.3, 0.0, 2, 5)
	# carving round the door: a wreath of leaves, picked out pale
	for t in 9:
		var a0 := float(t) / 8.0 * PI
		b.blob(dp + ds * cos(a0) * 1.12 + Vector3(0, 2.05 + sin(a0) * 0.6, 0) + dd * 0.06, Vector3(0.07, 0.04, 0.02), k("a98857"), k("c9a86a"), rng, 0.0, 0.0, 2, 4)
	# the round window's frame
	var wd := Vector3(sin(win_a), 0, cos(win_a))
	var wsd := Vector3(wd.z, 0, -wd.x)
	var wc := at + wd * (R + 0.02) + Vector3(0, 3.7, 0)
	for t in 12:
		var a0 := TAU * t / 12.0
		var a1 := TAU * (t + 1) / 12.0
		b.rod(wc + wsd * cos(a0) * 0.62 + Vector3(0, sin(a0) * 0.62, 0), wc + wsd * cos(a1) * 0.62 + Vector3(0, sin(a1) * 0.62, 0), 0.07, 0.07, k("4e3f35"), 4)
	# the living branch from the rim, and the bell on it
	var bp := at + Vector3(sin(door_a + 0.5), 0, cos(door_a + 0.5)) * (R - 0.3) + Vector3(0, 6.4, 0)
	var tip := bp + Vector3(sin(door_a + 0.5), 0, cos(door_a + 0.5)) * 2.6 + Vector3(0, 1.6, 0)
	b.rod(bp, tip, 0.22, 0.08, bark.lerp(k("4f6238"), 0.3), 6)
	for i in 3:
		b.blob(tip + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.0, 0.9), rng.randf_range(-0.8, 0.8)), Vector3(1.1, 0.6, 1.0), Mesh_._c("2a4a2a", 0.8), Mesh_._c("4a6e38", 0.9), rng, 0.3, 0.8, 3, 6)
	var hang := bp.lerp(tip, 0.6)
	b.rod(hang, hang + Vector3(0, -0.9, 0), 0.012, 0.012, k("3a3026"), 3)
	b.rod(hang + Vector3(0, -0.9, 0), hang + Vector3(0, -1.35, 0), 0.06, 0.2, k("7a6a3a"), 10)
	b.blob(hang + Vector3(0, -1.38, 0), Vector3(0.04, 0.05, 0.04), k("3a3026"), k("3a3026"), rng, 0.0, 0.0, 2, 4)
	spots["bell"] = hang + Vector3(0, -1.1, 0)
	# inside: a stone slab of an altar, a jam jar of moss, ferns where the floor has gone
	b.box(at - dd * 2.4 + Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.6), _stone(0.3), door_a)
	b.rod(at - dd * 2.4 + Vector3(0.1, 0.9, 0), at - dd * 2.4 + Vector3(0.1, 1.05, 0), 0.05, 0.05, k("9ab0a0"), 6)
	b.blob(at - dd * 2.4 + Vector3(0.1, 1.07, 0), Vector3(0.05, 0.03, 0.05), k("4f6238"), k("7d9040"), rng, 0.2, 0.0, 2, 5)
	# the raven: one silhouette on the rim
	var rv := at + Vector3(sin(door_a - 0.6), 0, cos(door_a - 0.6)) * (R - 0.3) + Vector3(0, 7.0, 0)
	b.blob(rv + Vector3(0, 0.16, 0), Vector3(0.13, 0.14, 0.22), k("101012"), k("1c1c22"), rng, 0.0, 0.0, 3, 6)
	b.blob(rv + Vector3(0, 0.34, 0.12), Vector3(0.07, 0.07, 0.08), k("101012"), k("1c1c22"), rng, 0.0, 0.0, 2, 5)
	b.rod(rv + Vector3(0, 0.34, 0.18), rv + Vector3(0, 0.32, 0.28), 0.025, 0.0, k("202024"), 4)
	b.rod(rv + Vector3(0, 0.12, -0.18), rv + Vector3(0, 0.05, -0.38), 0.07, 0.02, k("101012"), 4)
	spots["raven"] = rv + Vector3(0, 0.25, 0)
	_static(b).name = "StumpChapel"
	# foxfire veins up its outer wall and round the door (F5)
	for v in 18:
		var a := door_a + rng.randf_range(-1.6, 1.6)
		var p := at + Vector3(sin(a), 0, cos(a)) * (R * 1.05 + 0.04) + Vector3(0, rng.randf_range(0.1, 1.2), 0)
		for seg in 3 + rng.randi() % 4:
			var a2 := a + rng.randf_range(-0.06, 0.06)
			var q := at + Vector3(sin(a2), 0, cos(a2)) * (R * 1.03 + 0.04) + Vector3(0, p.y - at.y + rng.randf_range(0.1, 0.45), 0)
			veins.rod(p, q, 0.016, 0.01, FOXFIRE, 3)
			p = q
			a = a2
	_node(veins.mesh(), foxfire_mat, Vector3.ZERO, 0.0, false).name = "ChapelFoxfire"
	# the wall is solid all round but the door
	for i in 36:
		var a := TAU * i / 36.0
		if absf(angle_difference(a, door_a)) < 0.2:
			continue
		var d := Vector3(sin(a), 0, cos(a))
		block(at.x + d.x * (R - 0.3), at.z + d.z * (R - 0.3), 0.45)
	spots["chapel"] = at
	spots["chapel_door"] = dp + Vector3(0, 1.0, 0)
	spots["chapel_window"] = wc

func _bench(name: String, at: Vector3, yaw: float) -> void:
	var b = Mesh_.B.new()
	b.box(Vector3(0, 0.45, 0), Vector3(1.8, 0.1, 0.5), k("a98857").darkened(0.25))
	b.box(Vector3(0, 0.85, -0.22), Vector3(1.8, 0.4, 0.07), k("a98857").darkened(0.25))
	for sx in [-0.8, 0.8]:
		b.box(Vector3(sx, 0.22, 0), Vector3(0.1, 0.44, 0.5), k("2e241d"))
		b.blob(Vector3(sx, 0.04, 0), Vector3(0.16, 0.08, 0.3), k("4f6238"), k("7d9040"), rng, 0.2, 0.0, 2, 5)      # moss at its feet
	b.blob(Vector3(-0.85, 1.05, -0.22), Vector3(0.14, 0.05, 0.06), k("4f6238"), k("7d9040"), rng, 0.2, 0.0, 2, 5)      # and its top corners
	b.blob(Vector3(0.85, 1.05, -0.22), Vector3(0.14, 0.05, 0.06), k("4f6238"), k("7d9040"), rng, 0.2, 0.0, 2, 5)
	b.box(Vector3(0, 0.85, -0.18), Vector3(0.3, 0.1, 0.02), k("c9a86a"))       # the one plaque
	_static(b, at, yaw).name = "Bench_" + name
	spots["bench_" + name] = at
	spots["bench_" + name + "_yaw"] = Vector3(yaw, 0, 0)
	block(at.x, at.z, 0.55)

func _candle(at: Vector3, big: bool, snap := true) -> void:
	if snap:
		at.y = gy(at.x, at.z)
	var b = Mesh_.B.new()
	var h := 0.22 if big else 0.14
	b.rod(Vector3.ZERO, Vector3(0, h, 0), 0.03 if big else 0.025, 0.028 if big else 0.022, k("e8e0c8"), 6)
	b.blob(Vector3(0, 0.02, 0), Vector3(0.07, 0.02, 0.07), k("c8c0a8"), k("c8c0a8"), rng, 0.0, 0.0, 2, 6)
	_static(b, at, 0.0, false)
	var flame := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(0.05, 0.1)
	flame.mesh = card
	flame.material_override = flame_mat
	flame.position = at + Vector3(0, h + 0.035, 0)
	flame.visible = false
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(flame)
	var l := OmniLight3D.new()
	l.position = flame.position + Vector3(0, 0.05, 0)
	l.light_color = Color("ffb65c")
	l.omni_range = 3.5 if big else 2.5
	l.light_energy = 0.0
	l.omni_attenuation = 1.4
	host.add_child(l)
	candles.append({"at": at, "light": l, "flame": flame, "lit": false, "big": big, "id": "candle%d" % candles.size()})

## the switchback corners: one feature each (a nurse log, a split boulder in the wet hollow, the view bench)
func _corners() -> void:
	var l1 := Vector2(-38.5, 104.5)
	add_inst("nurse", 0, Vector3(l1.x, world.height(l1.x, l1.y) - 0.2, l1.y), Vector3.ONE, 2.2)
	var d := Vector2(cos(2.2), -sin(2.2))
	for t in range(0, 12, 2):
		block(l1.x + d.x * t, l1.y + d.y * t, 0.85)
	spots["nurse_log"] = Vector3(l1.x, world.height(l1.x, l1.y), l1.y)
	# the split boulder by the wet hollow at corner 2: two halves leaning apart
	var h: Vector3 = World.HOLLOWS[0]
	for sx in [-1.0, 1.0]:
		add_inst("rock0", 0, Vector3(h.x + 5.0 + sx * 0.7, world.height(h.x + 5.0, h.y + 1.0) - 0.3, h.y + 1.0), Vector3(1.4, 2.2, 1.8), 0.3, Vector2(0, sx * 0.18))
	block(h.x + 5.0, h.y + 1.0, 1.9)
	spots["boulder"] = Vector3(h.x + 5.0, world.height(h.x + 5.0, h.y + 1.0), h.y + 1.0)
	# the side trails start behind something: the leshen trail behind a pale snag and a fallen log, the moon trail at a mushroom ring
	var lt: Dictionary = world.trail("leshen")
	var m0: Vector2 = lt.pts[1]
	add_inst("whitesnag", 0, Vector3(m0.x + 1.6, world.height(m0.x + 1.6, m0.y + 1.2), m0.y + 1.2), Vector3(1.1, 1.0, 1.1), 0.4, Vector2.ZERO, custom())
	block(m0.x + 1.6, m0.y + 1.2, 0.45)
	var ct: Dictionary = world.trail("circle")
	var c0: Vector2 = ct.pts[2]
	mushroom_rings.append([Vector3(c0.x, 0, c0.y), 1.6])
	for i in 10:
		var a := TAU * i / 10.0
		var cc := custom()
		cc.b = 1.0 if i % 2 == 0 else 0.0
		var x := c0.x + cos(a) * 1.6
		var z := c0.y + sin(a) * 1.6
		add_inst("shroom%d" % (4 if i % 2 == 0 else 1), 1 + i % 3, Vector3(x, world.height(x, z), z), Vector3.ONE * mid(0.8, 1.3), a, Vector2.ZERO, cc)
	spots["ring_path"] = Vector3(c0.x, world.height(c0.x, c0.y), c0.y)
	trail_wisps.append(Vector3(m0.x - 6.0, world.height(m0.x - 6.0, m0.y) + 1.2, m0.y))
	trail_wisps.append(Vector3(c0.x - 6.0, world.height(c0.x - 6.0, c0.y + 2.0) + 1.2, c0.y + 2.0))

func _view_bench() -> void:
	var c := world.clearing("bench")
	var s: Array = World.SLOTS[2]
	var dir: Vector2 = (s[1] - s[0]).normalized()
	var yaw := atan2(dir.x, dir.y)       # facing down the slot
	var p := put("view_bench", c[2] - dir.x * 1.0, c[3] - dir.y * 1.0)
	_bench("view", p, yaw)
	# the slot is cut between a cedar and a boulder
	var side := Vector2(-dir.y, dir.x)
	var cp: Vector2 = Vector2(c[2], c[3]) + dir * 8.0 + side * 5.2
	plant_tree("cedar", 1, cp.x, cp.y, 1.3, 1.0)
	var bp: Vector2 = Vector2(c[2], c[3]) + dir * 5.0 - side * 3.4
	add_inst("rock0", 1, Vector3(bp.x, world.height(bp.x, bp.y) - 0.3, bp.y), Vector3(1.8, 1.9, 1.6), 1.0)
	block(bp.x, bp.y, 1.5)
	# a brass spyglass on a stand beside the bench
	var g = Mesh_.B.new()
	for a in [0.0, 2.1, 4.2]:
		g.rod(Vector3(cos(a) * 0.32, 0, sin(a) * 0.32), Vector3(0, 1.12, 0), 0.025, 0.02, k("2e241d"), 4)
	g.rod(Vector3(0, 1.18, 0), Vector3(0, 1.28, 0.62), 0.06, 0.045, k("b98a3c"), 8)
	g.rod(Vector3(0, 1.28, 0.62), Vector3(0, 1.31, 0.9), 0.045, 0.06, k("c9a86a"), 8)
	var gp := put("spyglass", p.x + side.x * 1.6, p.z + side.y * 1.6)
	_static(g, gp, yaw).name = "Spyglass"
	block(gp.x, gp.z, 0.35)
	spots["spyglass_yaw"] = Vector3(yaw, 0, 0)

func _moon_circle() -> void:
	var c := world.clearing("circle")
	var m = Mesh_.B.new()
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var hgt := rng.randf_range(2.2, 3.0)
		var p := d * 5.2
		var wdt := rng.randf_range(0.5, 0.75)
		m.box(p + Vector3(0, hgt * 0.5, 0), Vector3(wdt, hgt, wdt * 0.6), k("7e7a70").lerp(k("2f3134"), rng.randf() * 0.3), a)
		m.box(p + Vector3(0, hgt + 0.05, 0), Vector3(wdt, 0.16, wdt * 0.7), k("8a867c"), a + 0.2)
		m.blob(p + Vector3(0, 0.22, 0), Vector3(0.55, 0.28, 0.45), k("4f6238"), k("7d9040"), rng, 0.3, 0.0, 3, 6)
		block(c[2] + p.x, c[3] + p.z, wdt * 0.5 + 0.1)
	var alt := m.ring(0.0, 1.3, k("7e7a70"), 12, 0.0)
	var alt2 := m.ring(0.55, 1.1, k("8a867c"), 12, 0.0)
	m.band(alt, alt2)
	var alt3 := m.ring(0.58, 1.05, k("9a968c"), 12, 1.0)
	m.band(alt2, alt3)
	m.cap(alt3, 0.58, k("a8a498"), true)
	_static(m, Vector3(c[2], gy(c[2], c[3]), c[3])).name = "MoonCircle"
	block(c[2], c[3], 1.4)
	put("moon_altar", c[2], c[3])
	mushroom_rings.append([Vector3(c[2], 0, c[3]), 3.4])
	for i in 14:
		var a := TAU * i / 14.0
		var x: float = c[2] + cos(a) * 3.4
		var z: float = c[3] + sin(a) * 3.4
		var cc := custom()
		cc.b = 1.0
		add_inst("shroom4", 1 + i % 4, Vector3(x, world.height(x, z), z), Vector3.ONE * mid(0.9, 1.4), a, Vector2.ZERO, cc)

func _elder_cedar() -> void:
	var c := world.clearing("cedar")
	var p := Vector3(c[2], gy(c[2], c[3]), c[3])
	add_inst("giant", 0, p + Vector3(0, -0.1, 0), Vector3(2.5, 2.2, 2.5), 0.0, Vector2.ZERO, Color(0.5, 0.5, 0, 0))
	trees += 1
	block(c[2], c[3], 3.7)
	# a door in the trunk's side, facing the trail, with a little step and a knocker: somebody small lives here
	var to: Vector2 = world.trail("cedar").pts[0]
	var facing := (to - Vector2(c[2], c[3])).normalized()
	var yaw := atan2(facing.x, facing.y)
	var h = Mesh_.B.new()
	h.box(Vector3(0, 0.55, 3.35), Vector3(0.75, 1.1, 0.4), k("0a0806"))
	h.box(Vector3(0, 0.62, 3.52), Vector3(0.62, 1.0, 0.06), k("5a2f2a"))       # the door, oxblood
	h.box(Vector3(0.2, 0.6, 3.57), Vector3(0.05, 0.05, 0.04), k("b98a3c"))
	h.rod(Vector3(-0.42, 0.0, 3.45), Vector3(-0.42, 1.2, 3.45), 0.07, 0.05, k("4e3f35"), 5)
	h.rod(Vector3(0.42, 0.0, 3.45), Vector3(0.42, 1.2, 3.45), 0.07, 0.05, k("4e3f35"), 5)
	h.box(Vector3(0, 1.25, 3.45), Vector3(1.0, 0.1, 0.2), k("4e3f35"))
	h.box(Vector3(0, 0.05, 3.85), Vector3(0.8, 0.1, 0.4), k("7e7a70"))
	_static(h, p, yaw).name = "CedarDoor"
	spots["cedar_hollow"] = p + Vector3(0, 0.6, 3.6).rotated(Vector3.UP, yaw)
	spots["cedar_foot"] = p + Vector3(0, 0, 4.6).rotated(Vector3.UP, yaw)

func _antler_glade() -> void:
	var c := world.clearing("leshen")
	var t = Mesh_.B.new()
	# antlered silhouettes worked into dead branches round the glade (art direction 4.3): half seen before anything moves
	for i in 9:
		var a := TAU * i / 9.0
		var p := Vector3(cos(a), 0, sin(a)) * 9.0
		var hgt := rng.randf_range(2.2, 3.0)
		t.rod(p, p + Vector3(0, hgt, 0), 0.16, 0.1, k("8a8478"), 6)
		for side in [-1.0, 1.0]:
			var tip := p + Vector3(0, hgt, 0)
			t.rod(tip, tip + Vector3(side * 0.5, 0.7, 0.1), 0.06, 0.02, k("b8b2a0"), 4)
			t.rod(tip + Vector3(side * 0.25, 0.35, 0.05), tip + Vector3(side * 0.7, 0.75, 0.35), 0.04, 0.012, k("b8b2a0"), 4)
			t.rod(tip + Vector3(side * 0.4, 0.55, 0.1), tip + Vector3(side * 0.5, 1.1, -0.1), 0.035, 0.01, k("b8b2a0"), 4)
		block(c[2] + p.x, c[3] + p.z, 0.25)
	var mid := t.ring(0.0, 1.2, k("4e3f35"), 9, 0.0)
	var mid2 := t.ring(0.7, 0.95, k("4f6238"), 9, 0.0)
	t.band(mid, mid2)
	var mid3 := t.ring(0.72, 0.9, k("8a7a5a"), 9, 1.0)
	t.band(mid2, mid3)
	t.cap(mid3, 0.72, k("9a8a68"), true)
	t.blob(Vector3(0.3, 0.8, 0.2), Vector3(0.5, 0.15, 0.4), k("4f6238"), k("7d9040"), rng, 0.3, 0.0, 3, 6)
	_static(t, Vector3(c[2], gy(c[2], c[3]), c[3])).name = "AntlerGlade"
	block(c[2], c[3], 1.2)
	put("antler_altar", c[2], c[3])

func _nook() -> void:
	var c := world.clearing("nook")
	var b = Mesh_.B.new()
	# a great fallen log, hollowed, its mouth to the clearing; inside, a cushion, books, a lantern and a tea tin
	var len := 9.0
	var rings := []
	var sides := 12
	for i in 7:
		var t := float(i) / 6.0
		var row := []
		for s in sides:
			var a := TAU * s / sides
			var r := 1.55 * (1.0 - 0.15 * t)
			var col := k("7a4b2e").darkened(0.2).lerp(k("4f6238"), clampf(sin(a) * 1.2, 0.0, 1.0) * 0.85)
			row.append(b.vert(Vector3(t * len, 1.5 + sin(a) * r, cos(a) * r), Vector3(0, sin(a), cos(a)), col))
		rings.append(row)
	for i in 6:
		b.band(rings[i], rings[i + 1])
	b.box(Vector3(1.6, 0.18, 0), Vector3(3.2, 0.12, 1.9), k("4a3826"))
	b.blob(Vector3(1.2, 0.34, -0.2), Vector3(0.7, 0.2, 0.55), k("5a2f2a").lightened(0.2), k("5a2f2a").lightened(0.35), rng, 0.08, 0.0, 3, 8)
	for i in 5:
		b.box(Vector3(2.2, 0.28 + i * 0.07, 0.5), Vector3(0.5 - i * 0.02, 0.07, 0.36), [k("5a2f2a"), k("2f6470"), k("4f6238"), k("b98a3c"), k("3b4046")][i], 0.15 * i)
	b.box(Vector3(2.5, 0.4, -0.5), Vector3(0.2, 0.18, 0.2), k("b98a3c"))
	for i in 5:
		b.blob(Vector3(rng.randf_range(0.6, 3.0), 2.9 + rng.randf_range(-0.2, 0.3), rng.randf_range(-0.9, 0.9)), Vector3(0.8, 0.25, 0.6), k("4f6238"), k("7d9040"), rng, 0.3, 0.3, 3, 6)
	var pane := Mesh_.B.new()
	pane.box(Vector3(2.2, 1.0, -0.5), Vector3(0.22, 0.3, 0.22), k("ffd890"))
	var base := Vector3(c[2] - 1.0, gy(c[2], c[3]), c[3])
	var yaw := -0.35
	_static(b, base, yaw).name = "NookLog"
	nook_pane = _node(pane.mesh(), pane_mat.duplicate(), base, yaw, false)
	nook_pane.material_override.emission_energy_multiplier = 0.0
	nook_lamp = OmniLight3D.new()
	nook_lamp.position = base + Vector3(2.2, 1.2, -0.5).rotated(Vector3.UP, yaw)
	nook_lamp.light_color = Color("ffb65c")
	nook_lamp.omni_range = 6.0
	nook_lamp.light_energy = 0.0
	host.add_child(nook_lamp)
	spots["nook_lamp"] = base + Vector3(2.2, 1.0, -0.5).rotated(Vector3.UP, yaw)
	spots["nook_cushion"] = base + Vector3(1.2, 0.5, -0.2).rotated(Vector3.UP, yaw)
	spots["nook_books"] = base + Vector3(2.2, 0.5, 0.5).rotated(Vector3.UP, yaw)
	spots["nook_tea"] = base + Vector3(2.5, 0.5, -0.5).rotated(Vector3.UP, yaw)
	spots["nook_yaw"] = Vector3(yaw, 0, 0)
	# its shell blocks you except at the open mouth
	for i in 5:
		var along := Vector3(1.0 + i * 2.0, 0, 0).rotated(Vector3.UP, yaw)
		for sd in [-1.7, 1.7]:
			var o := along + Vector3(0, 0, sd).rotated(Vector3.UP, yaw)
			block(base.x + o.x, base.z + o.z, 0.35)
	var back := Vector3(9.0, 0, 0).rotated(Vector3.UP, yaw)
	block(base.x + back.x, base.z + back.z, 1.6)
	# a rope swing from the big hemlock by the nook
	var sw = Mesh_.B.new()
	sw.rod(Vector3(-0.35, 3.0, 0), Vector3(-0.35, 0.5, 0), 0.015, 0.015, k("8a7048"), 3)
	sw.rod(Vector3(0.35, 3.0, 0), Vector3(0.35, 0.5, 0), 0.015, 0.015, k("8a7048"), 3)
	sw.rod(Vector3(-0.35, 3.0, 0), Vector3(0.35, 3.0, 0), 0.06, 0.06, k("4e3f35"), 5)
	sw.box(Vector3(0, 0.46, 0), Vector3(0.8, 0.06, 0.28), k("a98857").darkened(0.2))
	var sp := put("swing", c[2] + 3.5, c[3] - 3.0)
	_static(sw, sp, 0.8).name = "Swing"
	spots["swing_node"] = sp

## the road's arch at the forest's edge: the first amber of Corvain ahead
func _corvain_end() -> void:
	var e: Vector3 = world.path_at(world.main_len - 2.5)
	var d := world.path_dir(world.main_len - 4.0)
	var yaw := atan2(d.x, d.y)
	var b = Mesh_.B.new()
	for sx in [-1.0, 1.0]:
		b.rod(Vector3(sx * 2.2, 0, 0), Vector3(sx * 2.2, 3.6, 0), 0.16, 0.13, k("2e241d"), 7)
	b.box(Vector3(0, 3.55, 0), Vector3(5.0, 0.3, 0.3), k("2e241d"))
	b.box(Vector3(0, 3.15, 0.0), Vector3(2.0, 0.46, 0.08), k("a98857"))
	var pane := Mesh_.B.new()
	pane.box(Vector3(-2.2, 2.85, 0.3), Vector3(0.2, 0.3, 0.2), k("ffd890"))
	pane.box(Vector3(2.2, 2.85, 0.3), Vector3(0.2, 0.3, 0.2), k("ffd890"))
	_static(b, e, yaw).name = "CorvainArch"
	_node(pane.mesh(), pane_mat, e, yaw, false)
	var label := Label3D.new()
	label.text = "CORVAIN"
	label.font_size = 48
	label.pixel_size = 0.006
	label.modulate = Color("2e241d")
	label.position = e + Vector3(0, 3.15, 0.06).rotated(Vector3.UP, yaw)
	label.rotation.y = yaw + PI
	host.add_child(label)
	spots["corvain"] = e + Vector3(0, 1.4, 0)
	# coming back up from Corvain you stand just short of the arch, looking up the path the way you came down it
	var back: Vector3 = world.path_at(world.main_len - 6.0)
	spots["corvain_in"] = back
	spots["corvain_in_yaw"] = Vector3(atan2(d.x, d.y), 0, 0)
	for sx in [-1.0, 1.0]:
		var q := e + Vector3(sx * 2.2, 0, 0).rotated(Vector3.UP, yaw)
		block(q.x, q.z, 0.3)
		_lamp_light(e + Vector3(sx * 2.2, 2.85, 0.3).rotated(Vector3.UP, yaw), 1.3, 9.0)

# ------------------------------------------------------------------ mist, light shafts, the horizon
func _mist_and_shafts() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(22.0, 22.0)
	var placed := 0
	var tries := 0
	while placed < 90 and tries < 2000:
		tries += 1
		var x := rng.randf_range(World.X_MIN + 10.0, World.X_MAX - 10.0)
		var z := rng.randf_range(0.0, World.CLIFF_Z - 6.0)
		var low := world.height(x, z) < world.land(x, z) - 0.5 or world.hollow_d(x, z) < 6.0 or tries % 6 == 0
		if not low or world.in_yard(x, z, 4.0):
			continue
		mists.append(_mist(quad, Vector3(x, world.height(x, z) + rng.randf_range(0.5, 1.2), z), rng.randf_range(0.3, 0.6), 100.0))
		placed += 1
	# shafts: on the switchbacks and in the clearings (the morning's signature light)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.8, 30.0)
	sheet.center_offset = Vector3(0, 15.0, 0)
	for i in 34:
		var x := 0.0
		var z := 0.0
		if i % 3 == 0:
			var cl: Array = World.CLEARINGS[(i / 3) % World.CLEARINGS.size()]
			var a := rng.randf() * TAU
			var rr: float = rng.randf() * cl[4] * 0.9
			x = cl[2] + cos(a) * rr
			z = cl[3] + sin(a) * rr
		else:
			var p := world.path_at(rng.randf_range(55.0, world.main_len - 20.0))
			x = p.x + rng.randf_range(-5.0, 5.0)
			z = p.z + rng.randf_range(-5.0, 5.0)
		var m: ShaderMaterial = shaft_mat.duplicate()
		m.set_shader_parameter("seed", rng.randf())
		for cross in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = sheet
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 90.0
			mi.set_meta("cross", cross)
			host.add_child(mi)
			shafts.append([mi, Vector3(x, world.height(x, z), z), m])

func _mist(mesh: Mesh, at: Vector3, density: float, reach: float) -> MeshInstance3D:
	var m: ShaderMaterial = mist.duplicate()
	m.set_shader_parameter("seed", rng.randf())
	m.set_shader_parameter("density", density)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.rotation.y = rng.randf() * TAU
	mi.scale = Vector3.ONE * rng.randf_range(0.8, 1.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = reach
	host.add_child(mi)
	return mi

func _horizon() -> void:
	var rm: ShaderMaterial = ShaderMaterial.new()
	rm.shader = load("res://shaders/forest_ridge.gdshader")
	host.set_meta("ridge_mat", rm)
	for i in 2:
		var mi := _node(Mesh_.ridge(420.0 + i * 140.0, 20.0, 150.0 - i * 20.0, 5 + i), rm, Vector3(0, -30.0, 60.0), 0.0, false)
		mi.name = "Ridge%d" % i
		mi.set_meta("follow", true)
