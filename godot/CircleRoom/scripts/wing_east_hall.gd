extends Node
## The East Hall, built again (11 Dec 2026). The generated hall was a painted box: the style's shader drew orange
## "panels" on flat walls, a cream checker floor, ribs and banners as flat cards, three cup lamps, a seat that was a
## slab and a sea view pasted on the wall. Its style is the floating-candle great hall (data/styles.json "candle-hall":
## dark oak panelling, flagstones, hammerbeams, floating candles), "panelled in the same dark oak" as the Entrance Hall.
## This script hides those pieces and builds the hall in the castle's own photographed CC0 PBR (model/polish/tex,
## scripts/fine_kit.gd for the shapes):
##   floor     flagstones of uneven length in five courses, chamfered and laid on a mortar bed, three tints of stone
##   walls     dark oak panelling to 2.4 m in two tiers: raised panels below, linenfold panels above, a moulded frieze
##             rail and a cap; limewash plaster above; every run stops at the doors' stone surrounds and the window
##   roof      five hammerbeam trusses (wall posts, curved braces, hammer beams with turned pendants, hammer posts,
##             arch braces meeting under a collar), wall plates, purlins, a ridge and a boarded ceiling
##   windows   two tall sea windows are real openings through the south wall: splayed stone reveals, mullions and transoms,
##             a hood mould, oak casements, the room's own sea shader set back in the wall, and an oak window seat
##   candles   fifty-four floating candles drift and bob along the hall; the ones near you gather overhead and follow,
##             lighting your way (one warm light that goes with them, tended by the castle's dusk and lights-out like
##             every other candle, and the flames go with it)
##   lamps     the three cup lamps become iron candle wheels on chains (the room's own lights and glow nodes stay, so
##             the castle's rhythm still drives them)
##   cloth     six banners in wool with real folds, a swallowtail hem and a gold fringe, on iron poles; they stir in the
##             draught; a worn red runner with woven bands and a fringe
##   furniture the long high-backed settle against the north wall (where "sit on the settle" now is), an iron-bound oak
##             chest, a hall table with two candlesticks
## Everything static is merged into one mesh per material. `--noeastdress` shows the old hall. The floor cells under
## the furniture are blocked, so you walk round it.

const Kit := preload("res://scripts/fine_kit.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")
const WindowSky := preload("res://scripts/window_sky.gd")
## (29 Dec 2026) Built to the size the hall has: the castle was made grand on 19 Dec (scripts/godot/grand_rooms.py) and this
## dressing had stayed 14.4 x 3 x 3.8, a passage standing in the corner of a dark box, with you coming in outside it.
const L := 18.72
const W := 6.6
const H := 7.0
const MID := W / 2.0          # the hall's middle line, where the runner lies and the wheels hang
const WAIN := 2.4             # top of the panelling's cap
## the doors' stone surrounds (castle.json: 1.6 wide, castle.gd door_at adds 0.16 a side), by wall: centre on the wall
const NORTH_DOORS := [5.85, 11.7]
const SOUTH_DOORS := [6.5]
const DOOR_HALF := 0.96
const WINS := [10.9, 14.95]   # the tall sea windows: 2.4 m of opening each, sill and head
const WIN_HALF := 1.2
const SILL := 0.92
const HEAD := 4.6
const TRUSSES := [1.2, 4.4, 8.5, 12.95, 17.3]
const HAMMER := 5.0           # the hammer beams' height, and how far they come out from the wall
const REACH := 1.55
const LAMPS := [3.9, 9.1, 16.25]
## [x, wall ("n"/"s"), colour]
const BANNERS := [[2.8, "n", "7a3030"], [6.45, "n", "2f5a4a"], [10.7, "n", "7a3030"], [15.1, "n", "2f5a4a"], [2.8, "s", "2f5a4a"], [6.45, "s", "7a3030"]]
const SETTLE := Vector2(8.8, 0.0)      # its middle against the north wall
const SETTLES := [8.8, 2.6]
const CHEST_X := 15.1
const TABLE_X := 8.5
const N_CANDLES := 54

var room: Node3D
var root: Node3D
var batches := {}
var upright := {}      # a material whose grain runs across -> the same with its grain running up
var no_shadow := {}
var _blocks := {}
var blocked := 0
var rng := RandomNumberGenerator.new()

# floating candles: [home, phase, speed, scale]; their offsets now
var candles := []
var drift := []
var mm_wax: MultiMesh
var mm_wick: MultiMesh
var mm_flame: MultiMesh
var cloud_light: OmniLight3D
var cloud_base := 1.5
var banners := []      # [node, phase, rest]
var t := 0.0
## the floating candles keep their own hours: lit all day and evening (they are the hall's light, and magic), and after
## the castle's lights-out they drift up among the beams and burn low until dawn (data/rhythm.json default out/dawn)
var glow := 1.0
var out_h := 23.5
var dawn_h := 6.5
var suns: Array[SpotLight3D] = []      # daylight through the sea windows, by the castle's hour
var bounce: OmniLight3D   # and what the sunlit flags throw back up into the hall (no GI here: a soft, shadowless fill)
var pane_mats: Array[ShaderMaterial] = []
const SUN_ENERGY := 7.0
const BOUNCE_ENERGY := 1.8
## the wheels' lights: the generated hall gave each 4.5 for a cream box; the oak drinks less, the plaster more
const LAMP_SCALE := 0.75

func light_scale(n: String) -> float:
	return LAMP_SCALE if n.begins_with("n_lamp") and not Slot.has(self, "--noeastdress") else 1.0

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--noeastdress"):
		return
	rng.seed = 7311
	root = Node3D.new()
	root.name = "EastDress"
	room.add_child(root)
	_hide_old()
	_materials()
	_floor()
	_walls()
	_roof()
	for x in WINS:
		_window(x)
	_chandeliers()
	_runner()
	_furniture()
	_flush()
	for n in room.lights:      # the wheels: see LAMP_SCALE (the castle's rhythm scales from what they are given here)
		if str(n).begins_with("n_lamp"):
			room.lights[n].light_energy *= LAMP_SCALE
			room.lights[n].light_color = Color(1.0, 0.8, 0.6)      # candlelight, a little less orange than the generator's
			room.lights[n].global_position = room.to_global(Vector3(LAMPS[int(str(n).trim_prefix("n_lamp"))], GLOW_Y, MID))
			room.lights[n].omni_range = 9.5      # pools of light under each wheel, dimmer between
			room.lights[n].omni_attenuation = 1.1
	_banners()
	_floating_candles()
	_daylight()
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rhythm.json"))
	out_h = float(plan.default.out)
	dawn_h = float(plan.default.dawn)
	glow = _glow_want(_hour())
	print("east hall: dressed, %d cells blocked" % blocked)

# ---------------------------------------------------------------- the old hall, put away

func _walk(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_walk(c, out)

const HIDE_PREFIX := ["tile", "wain", "banner", "rib", "gull", "sea", "win_sea", "lampchain", "lampcup", "lampfoot", "skirt_", "cornice_", "prop_runner", "cushion"]

func _hide_old() -> void:
	var all := []
	_walk(room, all)
	for m in all:
		var nm := str(m.name)
		var gone := nm in ["seat", "n_floor", "n_wall_s"]
		for p in HIDE_PREFIX:
			if nm.begins_with(p):
				gone = true
		if gone:
			m.visible = false
			m.set_meta("aim_hidden", true)

# ---------------------------------------------------------------- materials

var plaster: StandardMaterial3D
var plaster_open: StandardMaterial3D
var oak: StandardMaterial3D        # the panels' fields
var oak_dark: StandardMaterial3D   # the frame, rails, mouldings
var oak_beam: StandardMaterial3D   # the roof timbers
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
var wool: StandardMaterial3D
var wool_edge: StandardMaterial3D
var velvet: StandardMaterial3D
var gold_thread: StandardMaterial3D

func _world(m: StandardMaterial3D) -> StandardMaterial3D:
	var d := m.duplicate()
	d.uv1_world_triplanar = true
	return d

func _materials() -> void:
	plaster = Kit.pbr("plaster_limewash", Color("a49c8e"), 1.6, 0.6, 0.0, 1.0)
	plaster_open = plaster.duplicate()      # for the exported walls, whose inside faces wind the other way
	plaster_open.cull_mode = BaseMaterial3D.CULL_DISABLED
	# oak, its grain across (rails, plates) and, for the pieces that stand (stiles, folds, posts), up
	# (model/polish/tex/oak_upright, scripts/godot/rotate_grain.py): box() picks by the piece's shape
	# (the photograph is a pale yellow oak: grey-brown tints take it to old dark oak rather than orange)
	for e in [["oak", "76665c", 0.7, 0.6], ["oak_dark", "4c4038", 0.6, 0.55], ["oak_beam", "5c4e44", 1.2, 0.72]]:
		var across := Kit.pbr("oak", Color(e[1]), e[2], 1.0, 0.0, e[3])
		var up := Kit.pbr("oak_upright", Color(e[1]), e[2], 1.0, 0.0, e[3])
		upright[across] = up
		set(e[0], across)
	boards = _world(Kit.pbr("old_wood_floor", Color("b0a090"), 1.6, 0.9, 0.0, 0.85))
	boards.cull_mode = BaseMaterial3D.CULL_DISABLED
	for c in ["a8a296", "9a9284", "b0a690", "8e877c"]:      # four stones from the same quarry, each flag one of them
		flags.append(_world(Kit.pbr("dressed_stone", Color(c), 0.8, 1.2, 0.0, 0.82)))
	mortar = _world(Kit.pbr("rustic_stone_wall", Color("6a6258"), 1.0, 0.6, 0.0, 1.0))
	stone = Kit.pbr("dressed_stone", Color("ddd2bc"), 0.9, 0.9, 0.0, 0.9)
	iron = Kit.pbr("cast_iron", Color("d8d4ce"), 0.5, 0.9, 0.18, 0.6)      # low metal: no sky in here to reflect
	lamp_iron = iron.duplicate()
	brass = Kit.pbr("brass_aged", Color("c89a48"), 0.5, 0.6, 0.3, 0.45)
	wax = Kit.flat(Color("efe4cc"), 0.45)
	wax = wax.duplicate()
	wax.subsurf_scatter_enabled = true
	wax.subsurf_scatter_strength = 0.35
	wax.emission_enabled = true      # a little of its own flame comes through the wax at the top
	wax.emission = Color("4a2a10")
	wax.emission_energy_multiplier = 0.25
	wick = Kit.flat(Color("1a1410"), 0.9)
	flame = StandardMaterial3D.new()      # all light, no surface: bright enough to bloom (the room's glow)
	flame.albedo_color = Color(0.0, 0.0, 0.0)
	flame.roughness = 1.0
	flame.emission_enabled = true
	flame.emission = Color.WHITE
	flame.emission_texture = Soft.flame_ramp()
	flame.uv1_scale = Vector3(1.0, 5.9, 1.0)      # the lathe counts v in quarter metres up the profile
	flame.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	flame.emission_energy_multiplier = 7.0
	flame.disable_receive_shadows = true
	wool = Kit.pbr("poly_wool_herringbone", Color("8a2c30"), 0.5, 0.9, 0.0, 1.0)
	wool_edge = Kit.pbr("wool_rug", Color("c8a050"), 0.5, 0.9, 0.0, 1.0)
	velvet = Kit.pbr("velour_velvet", Color("5a1824"), 0.5, 0.5, 0.0, 0.9)
	gold_thread = Kit.pbr("brass_aged", Color("b89450"), 0.3, 0.4, 0.15, 0.6)
	# the walls the generator drew and kept (the doors sit on them, the arch is cut in the west one) take real plaster;
	# the ceiling, dark boards
	var all := []
	_walk(room, all)
	for m in all:
		var nm := str(m.name)
		if nm in ["n_wall_n", "n_wall_e", "n_wall_w"]:
			m.material_override = plaster_open
		elif nm == "n_ceiling":
			m.material_override = boards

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
	batches[mat].append_from(mesh, 0, xf)

func box(mat: Material, size: Vector3, at: Vector3, bevel := 0.006, yaw := 0.0) -> void:
	if upright.has(mat) and size.y > maxf(size.x, size.z):
		mat = upright[mat]
	add(mat, block_mesh(size, bevel), Transform3D(Basis(Vector3.UP, yaw), at))

## a box from corner to corner
func span(mat: Material, a: Vector3, b: Vector3, bevel := 0.006) -> void:
	box(mat, (b - a).abs(), (a + b) / 2.0, bevel)

func _flush() -> void:
	for mat in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[mat].commit()
		mi.material_override = mat
		if mat == lamp_iron or no_shadow.has(mat):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "dress_%d" % root.get_child_count()
		root.add_child(mi)
	batches.clear()

func _block_rect(x: float, z: float, w: float, d: float) -> void:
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

## a wall's own frame: u along it, v up, w out into the room. "n" z = 0, "s" z = W, "w" x = 0, "e" x = L
func frame(wall: String) -> Transform3D:
	match wall:
		"n": return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), Vector3(0, 0, 0))
		"s": return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(L, 0, W))
		"w": return Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(0, 0, W))
		_: return Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(L, 0, 0))

## a box between two corners given in a wall's frame (u, v, w)
func wspan(mat: Material, f: Transform3D, a: Vector3, b: Vector3, bevel := 0.006) -> void:
	var pa: Vector3 = f * a
	var pb: Vector3 = f * b
	span(mat, Vector3(minf(pa.x, pb.x), minf(pa.y, pb.y), minf(pa.z, pb.z)), Vector3(maxf(pa.x, pb.x), maxf(pa.y, pb.y), maxf(pa.z, pb.z)), bevel)

## where u along a wall is in room x (n, s) or z (w, e)
func u_of(wall: String, room_x: float) -> float:
	return room_x if wall == "n" else L - room_x

# ---------------------------------------------------------------- floor

func _floor() -> void:
	span(mortar, Vector3(-0.05, -0.05, -0.05), Vector3(L + 0.05, 0.004, W + 0.05), 0.0)      # the bed the flags are laid in
	var courses := [0.55, 0.62, 0.66, 0.62, 0.55, 0.6, 0.55, 0.62, 0.66, 0.62, 0.55]
	var z := 0.0
	for ci in courses.size():
		var cw: float = courses[ci]
		var x := -rng.randf_range(0.0, 0.3)
		while x < L:
			var len_ := rng.randf_range(0.48, 0.92)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + len_, L)
			if x1 - x0 > 0.06:
				var th := 0.028 + rng.randf_range(-0.003, 0.003)
				var tilt := rng.randf_range(-0.004, 0.004)      # flags settle a hair out of true
				var f: StandardMaterial3D = flags[rng.randi() % flags.size()]
				var size := Vector3(x1 - x0 - 0.012, th, cw - 0.012)
				var xf := Transform3D(Basis(Vector3(1, 0, 0), tilt) * Basis(Vector3(0, 0, 1), tilt * 0.7), Vector3((x0 + x1) / 2.0, th / 2.0 - 0.002, z + cw / 2.0))
				add(f, block_mesh(size, 0.009), xf)
			x += len_
		z += cw
	# worn stone thresholds at the arch and the east door
	span(stone, Vector3(0.0, 0.0, MID - 1.2), Vector3(0.22, 0.034, MID + 1.2), 0.008)
	span(stone, Vector3(L - 0.22, 0.0, MID - DOOR_HALF), Vector3(L, 0.034, MID + DOOR_HALF), 0.008)

# ---------------------------------------------------------------- walls

## the runs of panelling along a wall, as [u0, u1], round its doors and the window
func _runs(wall: String) -> Array:
	var holes := []
	var length := L if wall in ["n", "s"] else W
	if wall == "n":
		for d in NORTH_DOORS:
			holes.append([d - DOOR_HALF, d + DOOR_HALF])
	elif wall == "s":
		for d in SOUTH_DOORS:
			holes.append([u_of("s", d) - DOOR_HALF, u_of("s", d) + DOOR_HALF])
		for x in WINS:
			holes.append([u_of("s", x) - WIN_HALF - 0.2, u_of("s", x) + WIN_HALF + 0.2])
	elif wall == "w":
		holes.append([MID - 1.36, MID + 1.36])      # the arch to the Entrance Hall
	else:
		holes.append([MID - DOOR_HALF, MID + DOOR_HALF])
	holes.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	var from := 0.0
	for h in holes:
		if h[0] - from > 0.05:
			out.append([from + 0.01, h[0] - 0.01])
		from = h[1]
	if length - from > 0.05:
		out.append([from + 0.01, length - 0.01])
	return out

func _panelled(wall: String, u0: float, u1: float) -> void:
	var f := frame(wall)
	var d := 0.04
	# the backing, the skirting with its bead, the rails between the tiers and the cap
	wspan(oak_dark, f, Vector3(u0, 0.0, 0.0), Vector3(u1, WAIN - 0.08, d), 0.0)
	wspan(oak_dark, f, Vector3(u0, 0.0, 0.0), Vector3(u1, 0.16, d + 0.028), 0.006)
	wspan(oak_dark, f, Vector3(u0, 0.165, 0.0), Vector3(u1, 0.178, d + 0.016), 0.003)
	wspan(oak_dark, f, Vector3(u0, 0.86, 0.0), Vector3(u1, 0.96, d + 0.02), 0.006)
	wspan(oak_dark, f, Vector3(u0, WAIN - 0.2, 0.0), Vector3(u1, WAIN - 0.08, d + 0.02), 0.006)      # the frieze rail
	wspan(oak_dark, f, Vector3(u0, WAIN - 0.08, 0.0), Vector3(u1, WAIN - 0.035, d + 0.05), 0.012)      # the cap: a shelf
	wspan(oak_dark, f, Vector3(u0, WAIN - 0.035, 0.0), Vector3(u1, WAIN, d + 0.035), 0.012)
	var bays := maxi(1, roundi((u1 - u0) / 0.6))
	var bw := (u1 - u0) / bays
	for k in bays + 1:      # stiles
		var u := u0 + k * bw
		wspan(oak_dark, f, Vector3(maxf(u - 0.04, u0), 0.16, 0.0), Vector3(minf(u + 0.04, u1), WAIN - 0.2, d + 0.016), 0.004)
	for k in bays:
		var cu := u0 + (k + 0.5) * bw
		var iw := bw - 0.08
		if iw < 0.12:
			continue
		# the lower tier: raised fields in a bevelled moulding
		wspan(oak, f, Vector3(cu - iw / 2.0 + 0.03, 0.22, 0.0), Vector3(cu + iw / 2.0 - 0.03, 0.82, d + 0.026), 0.014)
		_moulding(f, cu, iw, 0.2, 0.84, d)
		# the upper tier: linenfold, five folds of carved cloth, each turned over at its top and foot
		wspan(oak, f, Vector3(cu - iw / 2.0 + 0.01, 0.98, 0.0), Vector3(cu + iw / 2.0 - 0.01, WAIN - 0.22, d + 0.008), 0.0)
		_moulding(f, cu, iw, 0.97, WAIN - 0.21, d)
		var folds := 5
		var fw := (iw - 0.07) / folds
		for i in folds:
			var fu := cu - (iw - 0.07) / 2.0 + (i + 0.5) * fw
			var deep := 0.012 + 0.008 * float(i % 2)
			wspan(oak, f, Vector3(fu - fw * 0.42, 1.08, d), Vector3(fu + fw * 0.42, WAIN - 0.32, d + deep), 0.008)
			for e in [1.08, WAIN - 0.32]:      # the turned-over ends
				wspan(oak, f, Vector3(fu - fw * 0.46, e - 0.018, d), Vector3(fu + fw * 0.46, e + 0.018, d + deep + 0.006), 0.009)

func _moulding(f: Transform3D, cu: float, iw: float, v0: float, v1: float, d: float) -> void:
	for s in [-1.0, 1.0]:
		wspan(oak_dark, f, Vector3(cu + s * iw / 2.0 - 0.014, v0, 0.0), Vector3(cu + s * iw / 2.0 + 0.014, v1, d + 0.022), 0.005)
	wspan(oak_dark, f, Vector3(cu - iw / 2.0, v0, 0.0), Vector3(cu + iw / 2.0, v0 + 0.026, d + 0.022), 0.005)
	wspan(oak_dark, f, Vector3(cu - iw / 2.0, v1 - 0.026, 0.0), Vector3(cu + iw / 2.0, v1, d + 0.022), 0.005)

func _walls() -> void:
	# the south wall is built, not painted: plaster in pieces round the window's opening (the doors sit on it)
	var z0 := W
	var z1 := W + 0.3
	var from := -0.3
	for x in WINS:
		span(plaster, Vector3(from, 0.0, z0), Vector3(x - WIN_HALF, H, z1), 0.0)
		span(plaster, Vector3(x - WIN_HALF, 0.0, z0), Vector3(x + WIN_HALF, SILL, z1), 0.0)
		span(plaster, Vector3(x - WIN_HALF, HEAD, z0), Vector3(x + WIN_HALF, H, z1), 0.0)
		from = x + WIN_HALF
	span(plaster, Vector3(from, 0.0, z0), Vector3(L + 0.3, H, z1), 0.0)
	for wall in ["n", "s", "w", "e"]:
		for r in _runs(wall):
			_panelled(wall, r[0], r[1])

# ---------------------------------------------------------------- roof

## a band of timber round a quarter ellipse, in a wall's cross-section (z out from the wall, y up), `t` thick along x:
## centre (cz, cy), radii (a, b) outside and (a - th, b - th) inside, from angle `a0` to `a1`
func _curved(mat: Material, x: float, side: String, cz: float, cy: float, a: float, b: float, th: float, a0: float, a1: float, t: float) -> void:
	var n := 10
	# the prism is drawn in (X = z out from the wall, Y = y); its depth (Z) runs along x. A turn, not a mirror, for each side
	var basis := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)) if side == "n" else Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	var origin := Vector3(x, 0, 0) if side == "n" else Vector3(x, 0, W)
	for i in n:
		var p0 := lerpf(a0, a1, float(i) / n)
		var p1 := lerpf(a0, a1, float(i + 1) / n)
		var o := PackedVector2Array([
			Vector2(cz + a * cos(p0), cy + b * sin(p0)), Vector2(cz + a * cos(p1), cy + b * sin(p1)),
			Vector2(cz + (a - th) * cos(p1), cy + (b - th) * sin(p1)), Vector2(cz + (a - th) * cos(p0), cy + (b - th) * sin(p0))])
		add(mat, Kit.prism(o, -t / 2.0, t / 2.0, 0.006), Transform3D(basis, origin))

func _roof() -> void:
	# the wall plates (a moulded beam along the top of each long wall) and the end walls' plates
	for side in [[0.0, 1.0], [W, -1.0]]:
		var zw: float = side[0]
		var s: float = side[1]
		span(oak_beam, Vector3(0.0, H - 0.26, zw), Vector3(L, H, zw + s * 0.2), 0.012)
		span(oak_dark, Vector3(0.0, H - 0.3, zw), Vector3(L, H - 0.26, zw + s * 0.24), 0.008)
		span(oak_dark, Vector3(0.0, H - 0.33, zw), Vector3(L, H - 0.3, zw + s * 0.14), 0.006)
	for x in [0.0, L]:
		var s := 1.0 if x == 0.0 else -1.0
		span(oak_beam, Vector3(x, H - 0.26, 0.0), Vector3(x + s * 0.2, H, W), 0.012)
	# purlins and a ridge along the hall, and the ceiling's boards between them
	for z in [W * 0.2, W * 0.35, W * 0.65, W * 0.8]:
		span(oak_beam, Vector3(0.0, H - 0.16, z - 0.07), Vector3(L, H, z + 0.07), 0.01)
	span(oak_beam, Vector3(0.0, H - 0.2, MID - 0.1), Vector3(L, H, MID + 0.1), 0.012)
	var nb := 34
	for i in nb:
		var z0 := 0.2 + i * (W - 0.4) / nb
		span(boards, Vector3(0.0, H - 0.02, z0 + 0.003), Vector3(L, H - 0.002, z0 + (W - 0.4) / nb - 0.003), 0.003)
	# the trusses: wall post, curved brace, hammer beam with a pendant, hammer post, arch brace to the collar
	for x in TRUSSES:
		for side in ["n", "s"]:
			var f := frame(side)
			var u: float = u_of(side, x)
			wspan(oak_beam, f, Vector3(u - 0.11, WAIN, 0.0), Vector3(u + 0.11, HAMMER, 0.17), 0.014)      # wall post
			wspan(oak_dark, f, Vector3(u - 0.14, WAIN - 0.02, 0.0), Vector3(u + 0.14, WAIN + 0.08, 0.21), 0.012)      # its foot on the cap
			wspan(oak_beam, f, Vector3(u - 0.11, HAMMER, 0.0), Vector3(u + 0.11, HAMMER + 0.2, REACH), 0.016)      # hammer beam
			wspan(oak_dark, f, Vector3(u - 0.1, HAMMER + 0.2, REACH - 0.24), Vector3(u + 0.1, H - 0.26, REACH - 0.05), 0.014)      # hammer post
			# the curved brace under the hammer beam, from the post to near its end
			_curved(oak_beam, x, side, REACH - 0.15, HAMMER - 1.25, REACH - 0.32, 1.25, 0.15, PI / 2.0, PI, 0.16)
			# the arch brace from the hammer's end up to the middle, under the collar
			_curved(oak_beam, x, side, MID, HAMMER + 0.2, MID - REACH + 0.15, H - 0.62 - HAMMER - 0.2, 0.15, PI, PI / 2.0 + 0.02, 0.16)
			# a turned pendant hanging from the hammer's end, and a carved boss at the post's foot
			var pend := Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.005), Vector2(0.035, 0.04), Vector2(0.028, 0.08), Vector2(0.045, 0.12),
				Vector2(0.03, 0.17), Vector2(0.05, 0.2), Vector2(0.05, 0.22), Vector2(0.0, 0.22)]), 14)
			add(oak_dark, pend, Transform3D(Basis.from_scale(Vector3.ONE * 1.7), f * Vector3(u, HAMMER - 0.37, REACH - 0.15)))
		span(oak_beam, Vector3(x - 0.1, H - 0.62, REACH - 0.1), Vector3(x + 0.1, H - 0.42, W - REACH + 0.1), 0.014)      # the collar
		var boss := Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.01), Vector2(0.07, 0.04), Vector2(0.06, 0.07), Vector2(0.0, 0.08)]), 16)
		add(oak_dark, boss, Transform3D(Basis(Vector3(1, 0, 0), PI).scaled(Vector3.ONE * 1.8), Vector3(x, H - 0.62, MID)))

# ---------------------------------------------------------------- window

func _window(WIN_X: float) -> void:
	var x0 := WIN_X - WIN_HALF
	var x1 := WIN_X + WIN_HALF
	var z0 := W
	var z1 := W + 0.3
	var gz := W + 0.2      # the glass, set back in the wall
	# the reveal: splayed stone jambs, a deep sill, a head, and a hood mould over it all, proud of the plaster
	for s in [-1.0, 1.0]:
		var xs: float = WIN_X + s * WIN_HALF
		for k in 9:      # the splay, in courses of stone
			var y0 := SILL + k * (HEAD - SILL) / 9.0
			var y1 := SILL + (k + 1) * (HEAD - SILL) / 9.0
			span(stone, Vector3(minf(xs, xs - s * 0.07), y0 + 0.002, z0), Vector3(maxf(xs, xs - s * 0.07), y1 - 0.002, gz - 0.02), 0.006)
		span(stone, Vector3(xs - 0.09 if s < 0 else xs, SILL - 0.02, z0 - 0.03), Vector3(xs if s < 0 else xs + 0.09, HEAD + 0.02, z0 + 0.02), 0.01)      # the jamb's face
	span(stone, Vector3(x0 - 0.12, SILL - 0.08, z0 - 0.06), Vector3(x1 + 0.12, SILL - 0.02, gz), 0.01)      # the sill, proud
	span(stone, Vector3(x0, SILL - 0.02, z0), Vector3(x1, SILL + 0.02, gz), 0.006)
	span(stone, Vector3(x0, HEAD - 0.06, z0), Vector3(x1, HEAD, gz - 0.02), 0.006)      # the head
	span(stone, Vector3(x0 - 0.16, HEAD, z0 - 0.05), Vector3(x1 + 0.16, HEAD + 0.08, z0 + 0.04), 0.014)      # the hood mould
	for s in [-1.0, 1.0]:      # and its turned-down ends (labels)
		var lx: float = WIN_X + s * (WIN_HALF + 0.16)
		span(stone, Vector3(minf(lx, lx - s * 0.07), HEAD - 0.16, z0 - 0.05), Vector3(maxf(lx, lx - s * 0.07), HEAD + 0.08, z0 + 0.04), 0.012)
	# the stone mullions and transoms, three lights over three over three
	var mull := WIN_HALF / 3.0
	for s in [-1.0, 1.0]:
		span(stone, Vector3(WIN_X + s * mull - 0.045, SILL, gz - 0.06), Vector3(WIN_X + s * mull + 0.045, HEAD - 0.06, gz + 0.04), 0.012)
	var t0 := SILL + (HEAD - SILL) * 0.38
	var t1 := SILL + (HEAD - SILL) * 0.74
	for ty in [t0, t1]:
		span(stone, Vector3(x0, ty - 0.04, gz - 0.06), Vector3(x1, ty + 0.04, gz + 0.04), 0.012)
	# oak casements in each light: a frame and leaded bars (iron), with a catch
	for lx in [[x0 + 0.005, WIN_X - mull - 0.045], [WIN_X - mull + 0.045, WIN_X + mull - 0.045], [WIN_X + mull + 0.045, x1 - 0.005]]:
		for ly in [[SILL + 0.02, t0 - 0.04], [t0 + 0.04, t1 - 0.04], [t1 + 0.04, HEAD - 0.06]]:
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
	span(iron, Vector3(WIN_X - 0.09, SILL + 0.55, gz - 0.035), Vector3(WIN_X - 0.06, SILL + 0.62, gz - 0.015), 0.003)
	# the glass: the room's own sea shader, set back in the wall
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(WIN_HALF * 2.0, HEAD - SILL)
	pane.mesh = q
	pane.name = "win_east_sea%d" % pane_mats.size()
	pane.position = Vector3(WIN_X, (SILL + HEAD) / 2.0, gz + 0.01)
	pane.rotation.y = PI      # facing back into the room
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)
	var m: ShaderMaterial = room._window(pane)
	m.set_shader_parameter("uMirror", 1.0)
	m.set_shader_parameter("uSide", 0.0)
	m.set_shader_parameter("uSea", 1.0)
	m.set_shader_parameter("uForest", 0.0)
	m.set_shader_parameter("uRain", 0.35 if RainyDay.raining() else 0.12)
	m.set_shader_parameter("uT", Vector3(0.45, 0.0, 0.0))      # (wide sideways vectors draw the forest; this looks out to sea)
	pane.material_override = m
	pane_mats.append(m)
	# the window seat: an oak box in the bay with a panelled front, a velvet cushion and two bolsters
	var sz0 := W - 0.5
	span(oak_dark, Vector3(x0 - 0.05, 0.0, sz0), Vector3(x1 + 0.05, 0.08, W + 0.02), 0.006)
	span(oak, Vector3(x0 - 0.05, 0.08, sz0), Vector3(x1 + 0.05, 0.4, sz0 + 0.04), 0.006)
	for k in [-1, 0, 1]:
		span(oak_dark, Vector3(WIN_X + k * 0.8 - 0.36, 0.13, sz0 - 0.008), Vector3(WIN_X + k * 0.8 + 0.36, 0.36, sz0 + 0.02), 0.01)
	span(oak_dark, Vector3(x0 - 0.08, 0.4, sz0 - 0.03), Vector3(x1 + 0.08, 0.45, W + 0.02), 0.01)
	box(velvet, Vector3(WIN_HALF * 2.0 - 0.06, 0.09, 0.46), Vector3(WIN_X, 0.495, sz0 + 0.24), 0.04)
	for s in [-1.0, 1.0]:
		var bm := Kit.lathe(PackedVector2Array([Vector2(0, -0.16), Vector2(0.045, -0.15), Vector2(0.08, -0.1), Vector2(0.09, 0), Vector2(0.08, 0.1), Vector2(0.045, 0.15), Vector2(0, 0.16)]), 16)
		add(velvet, bm, Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(WIN_X + s * (WIN_HALF - 0.2), 0.63, sz0 + 0.28)))
	_block_rect(WIN_X, sz0 + 0.25, WIN_HALF * 2.0 + 0.1, 0.5)

# ---------------------------------------------------------------- candle wheels

func _torus(r: float, tube: float, rings := 24) -> TorusMesh:
	var tm := TorusMesh.new()
	tm.inner_radius = r - tube
	tm.outer_radius = r + tube
	tm.rings = rings
	tm.ring_segments = 6
	return tm

const RING_Y := 3.35
const RING_R := 0.72
const GLOW_Y := RING_Y + 0.18      # the wheel's flames, and its light

func _candle_mesh(tall: float) -> ArrayMesh:
	return Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.012, tall - 0.012), Vector2(0.0125, tall - 0.004),
		Vector2(0.0105, tall), Vector2(0.006, tall - 0.004), Vector2(0.0, tall - 0.003)]), 12)

func _flame_mesh() -> ArrayMesh:
	return Kit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.004, 0.002), Vector2(0.0065, 0.009), Vector2(0.006, 0.018), Vector2(0.0035, 0.028), Vector2(0.0, 0.038)]), 10)

func _chandeliers() -> void:
	no_shadow[lamp_iron] = true
	var all := []
	_walk(room, all)
	var flames := {}      # the glow nodes become the flames of their own wheel: the castle's dusk still lights them
	var fl := _flame_mesh()
	for k in LAMPS.size():
		var x: float = LAMPS[k]
		var c := Vector3(x, RING_Y, MID)
		add(lamp_iron, _torus(RING_R, 0.02, 36), Transform3D(Basis.IDENTITY, c))      # the wheel
		add(lamp_iron, _torus(RING_R - 0.04, 0.01, 36), Transform3D(Basis.IDENTITY, c + Vector3(0, -0.03, 0)))
		add(lamp_iron, Kit.lathe(PackedVector2Array([Vector2(0, -0.08), Vector2(0.02, -0.07), Vector2(0.035, -0.03), Vector2(0.03, 0.0), Vector2(0.015, 0.04), Vector2(0.0, 0.05)]), 12),
			Transform3D(Basis.IDENTITY, c))      # the hub with a drop under it
		for a in 6:      # spokes
			var ang := TAU * a / 6.0
			add(lamp_iron, block_mesh(Vector3(RING_R - 0.03, 0.014, 0.022), 0.003), Transform3D(Basis(Vector3.UP, -ang), c + Vector3(cos(ang), 0, sin(ang)) * (RING_R / 2.0)))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tall := 0.15
		for a in 12:      # twelve cups with drip pans, a candle in each
			var ang := TAU * (a + 0.5) / 12.0
			var p := c + Vector3(cos(ang), 0, sin(ang)) * RING_R
			add(lamp_iron, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.0), Vector2(0.032, 0.006), Vector2(0.016, 0.012), Vector2(0.016, 0.04), Vector2(0.0, 0.04)]), 12),
				Transform3D(Basis.IDENTITY, p + Vector3(0, 0.008, 0)))
			add(wax, _candle_mesh(tall), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.046, 0)))
			add(wick, block_mesh(Vector3(0.002, 0.012, 0.002), 0.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.046 + tall + 0.002, 0)))
			st.append_from(fl, 0, Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 1.9, 1.6)), p + Vector3(0, 0.046 + tall + 0.004, 0) - Vector3(x, GLOW_Y, MID)))
		flames[k] = st.commit()
		# three chains up to a crown, one chain to the ceiling
		var crown := Vector3(x, RING_Y + 1.1, MID)
		for a in 3:
			var ang := TAU * a / 3.0
			var foot := c + Vector3(cos(ang), 0, sin(ang)) * RING_R
			_chain(foot, crown, 0.011)
		add(lamp_iron, _torus(0.03, 0.007, 12), Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), crown))
		_chain(crown + Vector3(0, 0.03, 0), Vector3(x, H - 0.23, MID), 0.018)
		add(lamp_iron, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.07, 0.02), Vector2(0.03, 0.04), Vector2(0, 0.04)]), 16),
			Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(x, H - 0.205, MID)))      # the ceiling plate
	for m in all:
		var nm := str(m.name)
		if nm.begins_with("glow_p"):
			var k := int(nm.trim_prefix("glow_p"))
			if flames.has(k):
				var glass: Material = m.get_active_material(0)      # the glow's own lit material, which the castle's dusk drives
				m.mesh = flames[k]
				if m.material_override == null:
					m.material_override = glass
				m.position = Vector3(LAMPS[k], GLOW_Y, MID)
				m.set_meta("flames", true)      # (a wheel of them: bigger than one candle, and still put out with its light)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## real links, alternating, from a to b
func _chain(a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	var n := int(d.length() / (r * 2.6))
	var up := d.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up)
	for i in n:
		var p := a + d * (float(i) + 0.5) / n
		var bs := Basis(side, up, fwd) * Basis(Vector3.UP, PI / 2.0 * (i % 2)) * Basis(Vector3(1, 0, 0), PI / 2.0)
		add(lamp_iron, _torus(r, r * 0.25, 10), Transform3D(bs * Basis.from_scale(Vector3(0.7, 1.0, 1.4)), p))

# ---------------------------------------------------------------- runner

func _runner() -> void:
	var x0 := 0.7
	var x1 := L - 0.7
	var z0 := MID - 0.75
	var z1 := MID + 0.75
	span(wool, Vector3(x0, 0.026, z0), Vector3(x1, 0.042, z1), 0.006)
	for s in [0.07, 0.12]:      # two woven bands along each edge
		span(wool_edge, Vector3(x0 + 0.1, 0.04, z0 + s - 0.012), Vector3(x1 - 0.1, 0.0455, z0 + s + 0.012), 0.002)
		span(wool_edge, Vector3(x0 + 0.1, 0.04, z1 - s - 0.012), Vector3(x1 - 0.1, 0.0455, z1 - s + 0.012), 0.002)
		span(wool_edge, Vector3(x0 + s - 0.012, 0.04, z0 + 0.07), Vector3(x0 + s + 0.012, 0.0455, z1 - 0.07), 0.002)
		span(wool_edge, Vector3(x1 - s - 0.012, 0.04, z0 + 0.07), Vector3(x1 - s + 0.012, 0.0455, z1 - 0.07), 0.002)
	for k in 9:      # lozenges down the middle
		var cx := x0 + 1.2 + k * (x1 - x0 - 2.4) / 8.0
		for a in [PI / 4.0, -PI / 4.0]:
			for o in [-0.1, 0.1]:
				box(wool_edge, Vector3(0.28, 0.005, 0.02), Vector3(cx + o, 0.044, MID), 0.001, a)
	for s in [-1.0, 1.0]:      # the fringe: sixty strands at each end
		for i in 62:
			var z := z0 + 0.03 + i * (z1 - z0 - 0.06) / 61.0
			var xs: float = x0 if s < 0 else x1
			span(wool_edge, Vector3(minf(xs, xs + s * 0.11), 0.028, z - 0.004), Vector3(maxf(xs, xs + s * 0.11), 0.034, z + 0.004), 0.001)

# ---------------------------------------------------------------- furniture

## the long settle: a high panelled back, shaped ends with arms, a lidded box seat, a long cushion
func _settle(x: float) -> void:
	var half := 1.0
	var z0 := 0.06
	var z1 := 0.58
	span(oak_dark, Vector3(x - half, 0.0, z0), Vector3(x + half, 0.08, z1), 0.008)      # plinth
	span(oak, Vector3(x - half + 0.02, 0.08, z1 - 0.04), Vector3(x + half - 0.02, 0.42, z1), 0.006)      # the box's front
	for k in 3:      # its three panels
		var cx := x - half + (k + 0.5) * (2.0 * half) / 3.0
		span(oak_dark, Vector3(cx - 0.26, 0.13, z1 - 0.01), Vector3(cx + 0.26, 0.37, z1 + 0.014), 0.01)
	span(oak_dark, Vector3(x - half, 0.42, z0), Vector3(x + half, 0.46, z1 + 0.03), 0.01)      # the seat's lid
	span(oak, Vector3(x - half, 0.46, z0), Vector3(x + half, 1.42, z0 + 0.06), 0.008)      # the back
	for k in 4:      # four linenfold panels in the back
		var cx := x - half + 0.06 + (k + 0.5) * (2.0 * half - 0.12) / 4.0
		span(oak_dark, Vector3(cx - 0.2, 0.62, z0 + 0.06), Vector3(cx + 0.2, 1.3, z0 + 0.075), 0.006)
		for i in 4:
			var fu := cx - 0.15 + i * 0.1
			span(oak, Vector3(fu - 0.035, 0.68, z0 + 0.07), Vector3(fu + 0.035, 1.24, z0 + 0.09), 0.008)
	span(oak_dark, Vector3(x - half - 0.02, 1.4, z0 - 0.01), Vector3(x + half + 0.02, 1.46, z0 + 0.1), 0.012)      # the cresting rail
	for s in [-1.0, 1.0]:      # the ends: shaped boards with arms and turned knobs
		var ex: float = x + s * half
		span(oak_dark, Vector3(ex - 0.03, 0.0, z0), Vector3(ex + 0.03, 1.1, z0 + 0.16), 0.008)
		span(oak_dark, Vector3(ex - 0.03, 0.0, z0), Vector3(ex + 0.03, 0.68, z1 + 0.02), 0.008)
		for k in 6:      # the end board steps down from back to arm in a curve
			var zz := z0 + 0.16 + k * (z1 - z0 - 0.16) / 6.0
			var yy := 1.1 - (1.0 - cos(float(k + 1) / 6.0 * PI / 2.0)) * 0.42
			span(oak_dark, Vector3(ex - 0.03, 0.6, zz), Vector3(ex + 0.03, yy, zz + (z1 - z0 - 0.16) / 6.0 + 0.002), 0.004)
		span(oak, Vector3(ex - 0.045, 0.68, z0 + 0.1), Vector3(ex + 0.045, 0.72, z1 + 0.05), 0.012)      # the arm
		add(oak_dark, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.035, 0.02), Vector2(0.022, 0.04), Vector2(0.03, 0.06), Vector2(0.0, 0.075)]), 12),
			Transform3D(Basis.IDENTITY, Vector3(ex, 0.72, z1 + 0.02)))
	box(velvet, Vector3(2.0 * half - 0.08, 0.08, 0.44), Vector3(x, 0.5, (z0 + z1) / 2.0 + 0.04), 0.035)      # the long cushion
	for s in [-1.0, 1.0]:
		var bm := Kit.lathe(PackedVector2Array([Vector2(0, -0.16), Vector2(0.045, -0.15), Vector2(0.075, -0.1), Vector2(0.085, 0), Vector2(0.075, 0.1), Vector2(0.045, 0.15), Vector2(0, 0.16)]), 16)
		add(velvet, bm, Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(x + s * (half - 0.2), 0.62, z0 + 0.18)))
	_block_rect(x, (z0 + z1) / 2.0, 2.0 * half + 0.1, z1 - z0)

func _chest() -> void:
	var x := CHEST_X
	var z := 0.36
	var w := 1.1
	var d := 0.5
	var h := 0.52
	span(oak_dark, Vector3(x - w / 2.0, 0.0, z - d / 2.0), Vector3(x + w / 2.0, 0.06, z + d / 2.0), 0.008)
	span(oak, Vector3(x - w / 2.0 + 0.01, 0.06, z - d / 2.0 + 0.01), Vector3(x + w / 2.0 - 0.01, h, z + d / 2.0 - 0.01), 0.01)
	span(oak_dark, Vector3(x - w / 2.0 - 0.015, h, z - d / 2.0 - 0.015), Vector3(x + w / 2.0 + 0.015, h + 0.05, z + d / 2.0 + 0.015), 0.012)      # the lid
	for k in 3:      # carved panels in its front
		var cx := x - w / 2.0 + (k + 0.5) * w / 3.0
		span(oak_dark, Vector3(cx - 0.14, 0.12, z + d / 2.0 - 0.012), Vector3(cx + 0.14, h - 0.07, z + d / 2.0 + 0.004), 0.008)
		span(oak, Vector3(cx - 0.1, 0.16, z + d / 2.0), Vector3(cx + 0.1, h - 0.11, z + d / 2.0 + 0.012), 0.01)
	for sx in [-1.0, 1.0]:      # iron straps over the lid and down the front, with nail heads, and a hasp
		var sxp: float = x + sx * (w / 2.0 - 0.12)
		span(iron, Vector3(sxp - 0.025, 0.06, z + d / 2.0 - 0.008), Vector3(sxp + 0.025, h + 0.055, z + d / 2.0 + 0.012), 0.004)
		span(iron, Vector3(sxp - 0.025, h + 0.045, z - d / 2.0 - 0.018), Vector3(sxp + 0.025, h + 0.058, z + d / 2.0 + 0.018), 0.004)
		for k in 5:
			var nail := Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.006, 0.005), Vector2(0, 0.007)]), 8)
			add(iron, nail, Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(sxp, 0.12 + k * 0.08, z + d / 2.0 + 0.012)))
	span(iron, Vector3(x - 0.035, h - 0.1, z + d / 2.0 + 0.004), Vector3(x + 0.035, h + 0.05, z + d / 2.0 + 0.02), 0.004)
	add(iron, _torus(0.022, 0.005, 12), Transform3D(Basis.IDENTITY, Vector3(x, h - 0.12, z + d / 2.0 + 0.024)))
	for sx in [-1.0, 1.0]:      # drop handles at the ends
		add(iron, _torus(0.05, 0.007, 14), Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(x + sx * (w / 2.0 + 0.012), h - 0.14, z)))
	_block_rect(x, z, w, d)

func _hall_table() -> void:
	var x := TABLE_X
	var z := W - 0.24
	var top_y := 0.84
	span(oak_dark, Vector3(x - 0.6, top_y - 0.05, z - 0.21), Vector3(x + 0.6, top_y, z + 0.2), 0.01)
	span(oak, Vector3(x - 0.55, top_y - 0.16, z - 0.18), Vector3(x + 0.55, top_y - 0.05, z + 0.16), 0.006)      # apron
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var leg := Kit.lathe(PackedVector2Array([Vector2(0.0, 0), Vector2(0.03, 0), Vector2(0.024, 0.06), Vector2(0.036, 0.16), Vector2(0.042, 0.26), Vector2(0.026, 0.34),
				Vector2(0.024, 0.5), Vector2(0.036, 0.58), Vector2(0.034, top_y - 0.16), Vector2(0.0, top_y - 0.16)]), 14)
			add(oak_dark, leg, Transform3D(Basis.IDENTITY, Vector3(x + sx * 0.52, 0.0, z + sz * 0.15 - 0.01)))
	span(oak_dark, Vector3(x - 0.52, 0.08, z - 0.02), Vector3(x + 0.52, 0.12, z + 0.02), 0.005)      # the stretcher
	for sx in [-1.0, 1.0]:      # two brass candlesticks, lit
		var stick := Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.058, 0.012), Vector2(0.03, 0.03), Vector2(0.016, 0.06), Vector2(0.024, 0.09),
			Vector2(0.012, 0.12), Vector2(0.014, 0.2), Vector2(0.022, 0.22), Vector2(0.032, 0.235), Vector2(0.016, 0.245), Vector2(0.0, 0.245)]), 18)
		var p := Vector3(x + sx * 0.38, top_y, z - 0.02)
		add(brass, stick, Transform3D(Basis.IDENTITY, p))
		add(wax, _candle_mesh(0.2), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.235, 0)))
		add(wick, block_mesh(Vector3(0.002, 0.012, 0.002), 0.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.44, 0)))
		var fm := MeshInstance3D.new()
		fm.mesh = _flame_mesh()
		fm.material_override = flame
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fm.position = p + Vector3(0, 0.443, 0)
		fm.scale = Vector3(1.3, 1.5, 1.3)
		fm.name = "table_flame"
		root.add_child(fm)
	# a shallow pewter bowl of sealed letters waiting for the Post Room, between them
	var bowl := Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.13, 0.03), Vector2(0.15, 0.05), Vector2(0.14, 0.052), Vector2(0.12, 0.034), Vector2(0.0, 0.01)]), 24)
	add(iron, bowl, Transform3D(Basis.IDENTITY, Vector3(x, top_y, z - 0.02)))
	var paper := Kit.pbr("paper002", Color("efe6d2"), 0.4, 0.4, 0.0, 0.9)
	var seal := Kit.flat(Color("7a1418"), 0.35)
	for i in 5:
		var yaw := 0.4 * i - 0.8
		var at := Vector3(x + 0.02 * (i - 2), top_y + 0.02 + i * 0.006, z - 0.02 + 0.01 * (i % 2))
		box(paper, Vector3(0.16, 0.004, 0.1), at, 0.001, yaw)
		box(seal, Vector3(0.022, 0.004, 0.022), at + Vector3(0, 0.003, 0), 0.003, yaw)
	_block_rect(x, z, 1.2, 0.42)
	var lt := OmniLight3D.new()      # the table's two candles light their bit of wall (the castle tends it at night)
	lt.name = "table_candles"
	lt.light_color = Color(1.0, 0.9, 0.76)      # (the style warms it: style.gd start)
	lt.light_energy = 0.55
	lt.omni_range = 2.4
	lt.shadow_enabled = false
	lt.position = Vector3(x, top_y + 0.55, z - 0.15)
	lt.set_meta("lantern", true)
	root.add_child(lt)

func _furniture() -> void:
	for x in SETTLES:
		_settle(x)
	_chest()
	_hall_table()
	# "sit on the settle" is at the settle now, against the north wall
	for i in room.data.ix.size():
		if str(room.data.ix[i].label) == "sit on the settle":
			room.data.ix[i].pos = [SETTLE.x, 1.0, 0.7]

# ---------------------------------------------------------------- banners

func _cloth(w: float, h: float, notch: float) -> ArrayMesh:
	## a hanging of wool: folds that deepen toward the hem, a swallowtail cut into the hem, both sides drawn
	var nu := 16
	var nv := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for j in nv + 1:
		var row := []
		for i in nu + 1:
			var u := float(i) / nu
			var hh := h - notch * (1.0 - absf(2.0 * u - 1.0))
			var v := float(j) / nv
			var depth := 0.012 + 0.03 * v
			var zz := depth * sin(u * TAU * 2.5 + 0.6) + 0.006 * sin(u * TAU * 7.0)
			row.append([Vector3((u - 0.5) * w, -v * hh, zz), Vector2(u, v)])
		pts.append(row)
	for j in nv:
		for i in nu:
			var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(q[k][1].x * w * 2.0, q[k][1].y * h * 2.0))
				st.add_vertex(q[k][0])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _banners() -> void:
	for b in BANNERS:
		var bx: float = b[0]
		var wall: String = b[1]
		var bw := 1.25
		var bh := 2.3
		var f := frame(wall)
		var u: float = u_of(wall, bx)
		var top := 6.15
		var hang := Node3D.new()      # it hangs from its pole, and stirs about it
		hang.name = "banner_%s_%d" % [wall, int(bx * 10)]
		hang.transform = Transform3D(f.basis, f * Vector3(u, top, 0.12))
		root.add_child(hang)
		var cm := Kit.pbr("poly_wool_herringbone", Color(b[2]), 0.35, 0.7, 0.0, 1.0).duplicate()
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		cm.uv1_triplanar = false
		cm.uv1_scale = Vector3.ONE
		var cl := MeshInstance3D.new()
		cl.mesh = _cloth(bw, bh, 0.35)
		cl.material_override = cm
		cl.position = Vector3(0, -0.03, 0)
		hang.add_child(cl)
		# a gold border down each edge and over the top, and a fringe along the swallowtail
		var gst := SurfaceTool.new()
		gst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nf := 60
		var bar := Kit.block(Vector3(bw / nf + 0.003, 0.012, 0.006), 0.002)
		var strand := Kit.block(Vector3(0.0035, 0.05, 0.0035), 0.0008)
		for i in nf:
			var uu := (float(i) + 0.5) / nf
			var hh := bh - 0.35 * (1.0 - absf(2.0 * uu - 1.0))
			var zz := (0.012 + 0.03) * sin(uu * TAU * 2.5 + 0.6) + 0.006 * sin(uu * TAU * 7.0)
			var base := Vector3((uu - 0.5) * bw, -0.03 - hh, zz)
			var slope := 0.35 * 2.0 / bw * (1.0 if uu < 0.5 else -1.0)      # the band follows the swallowtail's cut
			gst.append_from(strand, 0, Transform3D(Basis.IDENTITY, base + Vector3(0, -0.024, 0)))
			gst.append_from(bar, 0, Transform3D(Basis(Vector3(0, 0, 1), atan(slope)), base + Vector3(0, 0.004, 0)))
		var gm := MeshInstance3D.new()
		gm.mesh = gst.commit()
		gm.material_override = gold_thread
		hang.add_child(gm)
		# the wren of the castle, worked in gold thread into the wool (scripts/godot/paint_banner_wren.py): a decal, so
		# the thread lies in the folds as the cloth does
		var wren := Decal.new()
		wren.name = "wren"
		wren.texture_albedo = load("res://model/wings/tex/banner_wren.png")
		wren.texture_normal = load("res://model/wings/tex/banner_wren_n.png")
		wren.size = Vector3(0.75, 0.3, 0.75)
		wren.position = Vector3(0.0, -0.95, 0.1)
		wren.rotation.x = PI / 2.0      # projecting back toward the wall
		wren.normal_fade = 0.3
		wren.modulate = Color(1.0, 0.95, 0.85)
		hang.add_child(wren)
		# the pole: iron, with a ball finial at each end, on two brackets from the wall
		var pole := MeshInstance3D.new()
		var pst := SurfaceTool.new()
		pst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rod := CylinderMesh.new()
		rod.top_radius = 0.011
		rod.bottom_radius = 0.011
		rod.height = bw + 0.16
		rod.radial_segments = 10
		pst.append_from(rod, 0, Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3.ZERO))
		for s in [-1.0, 1.0]:
			var ball := SphereMesh.new()
			ball.radius = 0.024
			ball.height = 0.048
			ball.radial_segments = 12
			ball.rings = 6
			pst.append_from(ball, 0, Transform3D(Basis.IDENTITY, Vector3(s * (bw / 2.0 + 0.1), 0, 0)))
		pole.mesh = pst.commit()
		pole.material_override = iron
		hang.add_child(pole)
		for s in [-1.0, 1.0]:      # the brackets stay on the wall
			wspan(iron, f, Vector3(u + s * (bw / 2.0 + 0.02) - 0.008, top - 0.008, 0.0), Vector3(u + s * (bw / 2.0 + 0.02) + 0.008, top + 0.008, 0.13), 0.002)
			wspan(iron, f, Vector3(u + s * (bw / 2.0 + 0.02) - 0.02, top - 0.05, 0.0), Vector3(u + s * (bw / 2.0 + 0.02) + 0.02, top + 0.05, 0.008), 0.003)
		banners.append([hang, rng.randf() * TAU, hang.transform])
	_flush()

# ---------------------------------------------------------------- floating candles

func _floating_candles() -> void:
	var tall_mesh := _candle_mesh(0.18)
	mm_wax = MultiMesh.new()
	mm_wick = MultiMesh.new()
	mm_flame = MultiMesh.new()
	for mm in [mm_wax, mm_wick, mm_flame]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = N_CANDLES
	mm_wax.mesh = tall_mesh
	mm_wick.mesh = block_mesh(Vector3(0.002, 0.012, 0.002), 0.0)
	mm_flame.mesh = _flame_mesh()
	for e in [[mm_wax, wax, "float_wax"], [mm_wick, wick, "float_wick"], [mm_flame, flame, "float_flame"]]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = e[0]
		mi.material_override = e[1]
		mi.name = e[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 2.0      # they move: never cull a candle that has drifted past its box
		root.add_child(mi)
	var placed := 0
	var tries := 0
	while placed < N_CANDLES and tries < 2000:
		tries += 1
		var p := Vector3(rng.randf_range(0.8, L - 0.8), rng.randf_range(2.9, 4.5), rng.randf_range(1.2, W - 1.2))
		var ok := true
		for lx in LAMPS:      # clear of the wheels' chains
			if absf(p.x - lx) < 1.0 and absf(p.z - MID) < 1.0:
				ok = false
		for tx in TRUSSES:      # and of the trusses' braces
			if absf(p.x - tx) < 0.25 and minf(p.z, W - p.z) < REACH + 0.2:
				ok = false
		for c in candles:
			if c[0].distance_to(p) < 0.55:
				ok = false
		if ok:
			candles.append([p, rng.randf() * TAU, rng.randf_range(0.6, 1.1), rng.randf_range(0.75, 1.2)])
			drift.append(Vector3.ZERO)
			placed += 1
	mm_wax.visible_instance_count = candles.size()
	mm_wick.visible_instance_count = candles.size()
	mm_flame.visible_instance_count = candles.size()
	# one warm light goes with the candles that gather round you; the castle tends it as a lantern (rhythm.gd)
	cloud_light = OmniLight3D.new()
	cloud_light.name = "floating_candles"
	cloud_light.light_color = Color(1.0, 0.9, 0.76)
	cloud_light.light_energy = cloud_base
	cloud_light.omni_range = 7.0
	cloud_light.shadow_enabled = false
	cloud_light.position = Vector3(1.3, 3.3, MID)
	root.add_child(cloud_light)
	_place_candles(0.0)

func _place_candles(dt: float) -> void:
	var me = room.get("player")
	var at := Vector3(-100, 0, 0)
	if me != null and me.get("pos") != null:
		at = Vector3(me.pos.x, 3.0, me.pos.y)
	var lit := glow
	var rise := (1.0 - glow) / 0.75 * 0.32      # asleep, they float up under the boards
	var sum := Vector3.ZERO
	var near := 0.0
	for i in candles.size():
		var c: Array = candles[i]
		var home: Vector3 = c[0]
		# the ones near you lean in toward a point over your head (no closer than 0.5 m to it), the rest drift home
		var to: Vector3 = at - home
		var want := Vector3.ZERO
		var dd := Vector2(to.x, to.z).length()
		if dd < 3.6:
			var pull := (1.0 - dd / 3.6) * 0.8
			want = Vector3(to.x, 0.0, to.z) * pull
			if Vector2(home.x + want.x - at.x, home.z + want.z - at.z).length() < 0.5:
				want = Vector3(to.x, 0.0, to.z) - Vector3(to.x, 0.0, to.z).normalized() * 0.5
			want.y = -0.4 * (1.0 - dd / 3.6)
		drift[i] = drift[i].lerp(want, 1.0 - exp(-dt * 0.9)) if dt > 0.0 else want
		var bob := Vector3(0.03 * sin(t * 0.37 * c[2] + c[1]), 0.05 * sin(t * c[2] + c[1] * 1.7), 0.03 * cos(t * 0.29 * c[2] + c[1]))
		var p: Vector3 = home + drift[i] * glow + bob + Vector3(0, rise, 0)
		var lean := Basis(Vector3(0, 0, 1), 0.04 * sin(t * 0.8 * c[2] + c[1])) * Basis(Vector3(1, 0, 0), 0.04 * cos(t * 0.7 * c[2] + c[1]))
		var sc: float = c[3]
		mm_wax.set_instance_transform(i, Transform3D(lean * Basis.from_scale(Vector3(1.0, sc, 1.0)), p))
		var tip: Vector3 = p + lean * Vector3(0, 0.18 * sc, 0)
		mm_wick.set_instance_transform(i, Transform3D(lean, tip + lean * Vector3(0, 0.003, 0)))
		var fl := (1.0 + 0.12 * sin(t * 13.0 + c[1] * 5.0) + 0.08 * sin(t * 23.0 + c[1] * 3.0)) * lit
		mm_flame.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.7, 2.1 * fl, 1.7) * maxf(lit, 0.001)), tip + Vector3(0, 0.004, 0)))
		if dd < 2.2:
			sum += p
			near += 1.0
	if cloud_light != null:
		var goal: Vector3 = sum / near if near > 0.0 else Vector3(clampf(at.x, 0.5, L - 0.5), 3.3, MID)
		cloud_light.position = cloud_light.position.lerp(goal, 1.0 - exp(-dt * 1.5)) if dt > 0.0 else goal

# ---------------------------------------------------------------- life

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	var h := _hour()
	glow = move_toward(glow, _glow_want(h), delta * 0.15)
	if cloud_light != null:
		cloud_light.light_energy = cloud_base * glow
	if not candles.is_empty():
		_place_candles(delta)
	for sun in suns:
		sun.light_energy = SUN_ENERGY * _day(h) * (0.45 if RainyDay.raining() else 1.0)
		sun.light_color = Color(1.0, 0.86, 0.68).lerp(Color(0.92, 0.95, 1.0), clampf(_day(h) * 1.4 - 0.2, 0.0, 1.0))
		sun.visible = sun.light_energy > 0.01
	if bounce != null:
		bounce.light_energy = BOUNCE_ENERGY * _day(h) * (0.6 if RainyDay.raining() else 1.0)
		bounce.visible = _day(h) > 0.0
		# the sky follows the castle's hour: night, a golden dawn, a blue day, the golden hour into dusk (window_sky.gd)
		for m in pane_mats:
			WindowSky.apply(m, h, RainyDay.raining())
	for b in banners:      # the draught along the hall stirs them, a little more toward the open arch
		var hang: Node3D = b[0]
		var xf: Transform3D = b[2]
		var s := 0.025 + 0.02 * (1.0 - clampf(xf.origin.x / L, 0.0, 1.0))
		var a := s * sin(t * 0.6 + b[1]) + 0.4 * s * sin(t * 1.7 + b[1] * 2.0)
		hang.transform = Transform3D(xf.basis * Basis(Vector3(1, 0, 0), -absf(a) * 0.6 - 0.01) * Basis(Vector3(0, 0, 1), a * 0.3), xf.origin)
	for n in root.get_children():
		if n.name.begins_with("table_flame"):
			(n as Node3D).scale = Vector3(1.3, 1.5 * (1.0 + 0.1 * sin(t * 11.0 + n.position.x * 9.0)), 1.3)

func _hour() -> float:
	return float(CastleTime.at(room).get("hour", 12.0))

func _glow_want(h: float) -> float:
	return 0.25 if CastleTime.within(h, out_h, dawn_h) else 1.0

## how much daylight comes in at the hour: none before dawn or after dusk, most at midday
func _day(h: float) -> float:
	if h < 6.0 or h > 19.0:
		return 0.0
	return clampf(sin((h - 6.0) / 13.0 * PI) * 1.25, 0.0, 1.0)

## the sea window's daylight: a light outside the glass, so the mullions and the reveal throw their shadows on the
## flags and the opposite panelling
func _daylight() -> void:
	for x in WINS:
		var sun := SpotLight3D.new()
		sun.name = "window_day%d" % suns.size()
		sun.position = Vector3(x + 0.5, HEAD + 1.2, W + 2.2)
		root.add_child(sun)
		sun.look_at(room.to_global(Vector3(x - 0.8, 0.0, 2.6)), Vector3.UP)
		sun.spot_range = 12.0
		sun.spot_angle = 42.0
		sun.spot_attenuation = 0.5
		sun.shadow_enabled = true
		sun.shadow_blur = 1.5
		sun.light_energy = 0.0
		suns.append(sun)
	bounce = OmniLight3D.new()
	bounce.name = "window_bounce"
	bounce.position = Vector3(12.0, 1.6, 3.0)
	bounce.light_color = Color(1.0, 0.93, 0.82)
	bounce.omni_range = 14.0
	bounce.omni_attenuation = 0.8
	bounce.shadow_enabled = false
	bounce.light_energy = 0.0
	root.add_child(bounce)
