extends Node
## The Portrait Hall, built again (11 Dec 2026). The generated hall was a box: one-colour cream blocks, a checker floor,
## portraits with spheres for heads, window panes pasted flat on the wall. This script hides those and builds the hall
## in the castle's own materials (photographed CC0 PBR from model/polish/tex, scripts/fine_kit.gd for the shapes):
##   walls     limewashed plaster above raised-panel oak wainscot with a moulded rail; a stepped plaster cornice; the south
##             wall is cut open into two real deep window bays (stone reveals, sill, lintel, muntins, a velvet window seat
##             with bolsters), the glass staying the room's own sky shader, set back into the wall
##   floor     cream marble and slate tiles on a stone bed, laid by the half metre, with a wool runner and a fringe
##   ceiling   plaster between cedar beams on oak corbels
##   portraits five oil paintings (scripts/godot/paint_portraits.py) in moulded gilt frames, canvas weave in the normal
##             map and a varnished surface; the cat opens one eye as you come near
##   lamps     the four hanging lamps get a ceiling rose, a chain of real links, a brass crown and a glass bell (the
##             room's own light and glow nodes stay: the castle's dusk and lights-out still drive them)
##   furniture two console tables with turned legs, and a longcase clock whose hands keep the castle's time and whose
##             pendulum swings
## Everything static is merged into one mesh per material. `--noportraitdress` shows the old hall. The floor cells under
## the furniture are blocked, so you walk round it.

const Kit := preload("res://scripts/fine_kit.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")
# the room's own size: scripts/godot/grand_rooms.py makes it 17 x 3 x 3.8 stretched to this
const L := 22.1
const W := 6.6
const H := 7.0
const WAIN := 1.12            # top of the wainscot
const NORTH_DOORS := [10.65, 15.35]      # the two arched doors on the north wall (and their stone jambs)
const WINDOWS := [6.5, 16.9]      # x of the two window bays, 1.4 m of glass each
const LAMPS := [3.25, 9.75, 14.3, 19.5]
const BEAMS := [1.2, 6.5, 12.0, 16.9, 20.9]
## [x, outer width, outer height, picture]
const PORTRAITS := [[2.4, 1.6, 2.0, "headmaster"], [4.9, 1.25, 1.6, "cook"], [8.0, 1.85, 2.25, "astronomer"], [17.4, 1.15, 1.4, "cat"], [20.0, 1.3, 1.7, "apprentice"]]
const PIC_Y := 2.45
## the salon hang: a second, higher tier that fills the tall wall, [x, y, outer width, outer height, picture]
const UPPER := [[3.6, 4.75, 1.0, 1.3, "apprentice"], [6.4, 5.0, 1.4, 1.1, "cat"], [9.4, 4.7, 1.0, 1.25, "cook"], [16.6, 4.9, 1.3, 1.6, "astronomer"], [19.3, 4.7, 0.95, 1.2, "headmaster"]]

var room: Node3D
var root: Node3D
var batches := {}
var _blocks := {}
var _mats := {}
var cat_canvas: MeshInstance3D
var cat_open := false
var life: Node
var cat_mats: Array = []
var hands: Array = []
var pendulum: Node3D
var clock_t := 0.0
var days: Array = []          # [light, its strength at noon]
var blocked := 0

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--noportraitdress"):
		return
	root = Node3D.new()
	root.name = "PortraitDress"
	room.add_child(root)
	_hide_old()
	_materials()
	_floor()
	_walls()
	_cornice_and_beams()
	_windows()
	_portraits()
	for i in room.labels.size():      # you look at them where the cat hangs, not at the bare panelling the export left it on
		if str(room.labels[i]) == "look at the portraits":
			room.data.ix[i].pos = [PORTRAITS[3][0], 1.9, 0.66]
	_life()
	_lamps()
	_runner()
	_furniture()
	_flush()
	_daylight()
	# the lamps hang in open air over the runner: their shadows only ever drew a black disc under each
	for name in room.nodes:
		if str(name).begins_with("n_lamp"):
			for l in room.nodes[name].get_children():
				if l is OmniLight3D:
					l.shadow_enabled = false
	print("portrait hall: dressed, %d cells blocked" % blocked)

# ---------------------------------------------------------------- the old hall, put away

func _walk(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_walk(c, out)

func _hide_old() -> void:
	var all := []
	_walk(room, all)
	for m in all:
		var nm := str(m.name)
		if nm.begins_with("pf_") or nm.begins_with("cat_") or nm in ["seat", "cushion", "winfr", "winsl", "lampchain", "lampcup", "lampfoot2"] \
				or nm.begins_with("skirt_") or nm.begins_with("cornice_") or nm == "n_floor" or nm == "n_wall_s" or nm == "n_wall_n":
			m.visible = false
			m.set_meta("aim_hidden", true)
	# the north wall, the ceiling and the end walls keep their meshes (the doors are cut from them) but take a real plaster
	for m in all:
		var nm := str(m.name)
		if nm == "n_ceiling":
			m.material_override = plaster_open
	# a window pane (win) moves back into the wall's thickness, behind its reveal
	for m in all:
		if str(m.name).begins_with("win") and not str(m.name).begins_with("winfr") and not str(m.name).begins_with("winsl"):
			m.position.z = W + 0.22
			# the pane's shader draws the forest wherever its sideways vector is large; these look out to sea (bible 5.1)
			if m.material_override is ShaderMaterial:
				m.material_override.set_shader_parameter("uT", Vector3(0.45, 0.0, 0.0))

# ---------------------------------------------------------------- materials

var _plaster: StandardMaterial3D
var plaster_open: StandardMaterial3D
var oak: StandardMaterial3D
var oak_dark: StandardMaterial3D
var marble: StandardMaterial3D
var slate: StandardMaterial3D
var stone: StandardMaterial3D
var gold: StandardMaterial3D
var gold_frame: StandardMaterial3D
var lamp_brass: StandardMaterial3D      # the lamp's own pieces cast no shadow: they hang right at its light and would throw a black wedge down the walls
var lamp_plaster: StandardMaterial3D
var brass: StandardMaterial3D
var velvet: StandardMaterial3D
var wool: StandardMaterial3D
var wool_edge: StandardMaterial3D
var cedar: StandardMaterial3D
var plaster_trim: StandardMaterial3D
var ceramic: StandardMaterial3D

func _world(m: StandardMaterial3D) -> StandardMaterial3D:
	m.uv1_world_triplanar = true
	return m

func _materials() -> void:
	_plaster = Kit.pbr("plaster_limewash", Color("aaa090"), 1.6, 0.6, 0.0, 1.0)
	plaster_open = _plaster.duplicate()      # for the exported walls, whose inside faces wind the other way
	plaster_open.cull_mode = BaseMaterial3D.CULL_DISABLED
	plaster_trim = Kit.pbr("plaster_limewash", Color("cfc4ac"), 1.2, 0.5, 0.0, 1.0)
	oak = Kit.pbr("dark_wood", Color("d8b496"), 0.7, 0.9, 0.0, 0.7)
	oak_dark = Kit.pbr("dark_wood", Color("5e4a3e"), 0.6, 0.9, 0.0, 0.65)
	marble = _world(Kit.pbr("dressed_stone", Color("d8ccb0"), 0.9, 0.5, 0.0, 0.4).duplicate())
	slate = _world(Kit.pbr("flagstone_floor", Color("a8a8b0"), 0.8, 0.8, 0.0, 0.45).duplicate())
	stone = Kit.pbr("dressed_stone", Color("e6dcc8"), 0.9, 0.9, 0.0, 0.9)
	gold = Kit.pbr("brass_aged", Color("c8a868"), 0.4, 0.6, 0.35, 0.4)
	gold_frame = gold.duplicate()
	gold_frame.cull_mode = BaseMaterial3D.CULL_DISABLED
	brass = Kit.pbr("brass_aged", Color("c89a48"), 0.5, 0.6, 0.3, 0.45)
	velvet = Kit.pbr("velour_velvet", Color("5a1824"), 0.5, 0.5, 0.0, 0.9)
	wool = Kit.pbr("poly_wool_herringbone", Color("8a2c30"), 0.5, 0.9, 0.0, 1.0)
	wool_edge = Kit.pbr("wool_rug", Color("c8a050"), 0.5, 0.9, 0.0, 1.0)
	cedar = Kit.pbr("cedar_rafter", Color("a07850"), 0.9, 0.9, 0.0, 0.8)
	ceramic = Kit.flat(Color("e8ecf0"), 0.25)
	lamp_brass = brass.duplicate()
	lamp_brass.metallic = 0.1
	lamp_brass.emission_enabled = true      # the chain and crown hang above their own light: a little of it is theirs, or they go black
	lamp_brass.emission = Color("6a4a22")
	lamp_brass.emission_energy_multiplier = 0.6
	lamp_plaster = plaster_trim.duplicate()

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
	add(mat, block_mesh(size, bevel), Transform3D(Basis(Vector3.UP, yaw), at))

## a box from corner to corner
func span(mat: Material, a: Vector3, b: Vector3, bevel := 0.006) -> void:
	box(mat, (b - a).abs(), (a + b) / 2.0, bevel)

func _flush() -> void:
	for mat in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[mat].commit()
		mi.material_override = mat
		if mat == lamp_brass or mat == lamp_plaster:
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

# ---------------------------------------------------------------- floor

func _floor() -> void:
	span(stone, Vector3(0, -0.04, 0), Vector3(L, 0.0, W), 0.0)      # the bed the tiles are laid in (grout shows between them)
	var n := 40
	var m := 12
	var tx := L / n
	var tz := W / m
	for i in n:
		for j in m:
			var dark := (i + j) % 2 == 1
			var t := 0.012 + 0.002 * ((i * 7 + j * 3) % 3)
			box(slate if dark else marble, Vector3(tx - 0.012, t, tz - 0.012), Vector3((i + 0.5) * tx, t / 2.0, (j + 0.5) * tz), 0.0035)
	span(stone, Vector3(L - 0.2, 0.0, W / 2.0 - 1.0), Vector3(L, 0.025, W / 2.0 + 1.0), 0.005)      # worn thresholds at the east and west doors
	span(stone, Vector3(0.0, 0.0, W / 2.0 - 1.0), Vector3(0.2, 0.025, W / 2.0 + 1.0), 0.005)

# ---------------------------------------------------------------- walls

func _panelled(z_face: float, dir: float, x0: float, x1: float) -> void:
	## wainscot against the wall face at z_face, standing out into the room (dir +1: north wall, -1: south wall) from x0 to x1
	var d := 0.045
	var zc: float = z_face + dir * d / 2.0
	var bays := maxi(1, roundi((x1 - x0) / 0.85))
	var bw := (x1 - x0) / bays
	span(oak, Vector3(x0, 0.0, z_face), Vector3(x1, WAIN - 0.07, z_face + dir * d), 0.0)      # the backing board
	span(oak_dark, Vector3(x0, 0.0, z_face), Vector3(x1, 0.14, z_face + dir * (d + 0.02)), 0.006)      # skirting
	span(oak_dark, Vector3(x0, 0.145, z_face), Vector3(x1, 0.155, z_face + dir * (d + 0.012)), 0.003)      # its bead
	for k in bays + 1:      # stiles
		var x := x0 + k * bw
		span(oak_dark, Vector3(x - 0.04, 0.14, z_face), Vector3(x + 0.04, WAIN - 0.07, z_face + dir * (d + 0.012)), 0.004)
	for k in bays:
		var cx := x0 + (k + 0.5) * bw
		var iw := bw - 0.16
		# the raised panel: a field, with a bevelled moulding frame round it
		span(oak, Vector3(cx - iw / 2.0 + 0.03, 0.22, z_face), Vector3(cx + iw / 2.0 - 0.03, WAIN - 0.16, z_face + dir * (d + 0.026)), 0.012)
		for s in [-1.0, 1.0]:
			span(oak_dark, Vector3(cx + s * iw / 2.0 - 0.014, 0.2, z_face), Vector3(cx + s * iw / 2.0 + 0.014, WAIN - 0.14, z_face + dir * (d + 0.02)), 0.004)
		span(oak_dark, Vector3(cx - iw / 2.0, 0.186, z_face), Vector3(cx + iw / 2.0, 0.214, z_face + dir * (d + 0.02)), 0.004)
		span(oak_dark, Vector3(cx - iw / 2.0, WAIN - 0.17, z_face), Vector3(cx + iw / 2.0, WAIN - 0.142, z_face + dir * (d + 0.02)), 0.004)
	# the moulded rail: a bevelled board and a cove under it
	span(oak_dark, Vector3(x0, WAIN - 0.075, z_face), Vector3(x1, WAIN - 0.035, z_face + dir * (d + 0.02)), 0.006)
	span(oak_dark, Vector3(x0, WAIN - 0.035, z_face), Vector3(x1, WAIN, z_face + dir * (d + 0.045)), 0.012)

func _walls() -> void:
	# the north wall (z 0), panelled between and round its two doors; the doors keep their own stone jambs
	# the walls the generator drew are put away and drawn again as plaster slabs, outside the room's own edges
	span(plaster_open, Vector3(-0.3, 0.0, -0.3), Vector3(L + 0.3, H, -0.012), 0.0)      # a hair back, or it fights the doors' stone
	span(plaster_open, Vector3(-0.3, 0.0, -0.012), Vector3(-0.012, H, W), 0.0)
	span(plaster_open, Vector3(L + 0.012, 0.0, -0.012), Vector3(L + 0.3, H, W), 0.0)
	_panelled(0.0, 1.0, 0.04, NORTH_DOORS[0] - 0.04)
	_panelled(0.0, 1.0, NORTH_DOORS[1] + 0.04, L - 0.04)
	# the south wall (z 3) is built, not painted: plaster in pieces round two real openings
	var z0 := W
	var z1 := W + 0.3
	var sill := 1.16
	var head := 2.64
	var prev := 0.0
	for wx in WINDOWS:
		span(_plaster, Vector3(prev, 0.0, z0), Vector3(wx - 0.78, H, z1), 0.0)
		span(_plaster, Vector3(wx - 0.78, 0.0, z0), Vector3(wx + 0.78, sill, z1), 0.0)
		span(_plaster, Vector3(wx - 0.78, head, z0), Vector3(wx + 0.78, H, z1), 0.0)
		prev = wx + 0.78
	span(_plaster, Vector3(prev, 0.0, z0), Vector3(L, H, z1), 0.0)
	_panelled(W, -1.0, 0.04, L - 0.04)
	# plaster pilasters-in-the-corner: the four corners get a squared oak post to hide the join
	for c in [[0.0, 0.0], [L, 0.0], [0.0, W], [L, W]]:
		var sx: float = 1.0 if c[0] == 0.0 else -1.0
		var sz: float = 1.0 if c[1] == 0.0 else -1.0
		span(oak_dark, Vector3(c[0], 0.0, c[1]), Vector3(c[0] + sx * 0.07, WAIN, c[1] + sz * 0.07), 0.005)
	# the short end walls: skirting and a rail round the doors' own stone, and the north wall above the doors
	for x in [0.0, L]:
		var dx: float = 1.0 if x == 0.0 else -1.0
		span(oak_dark, Vector3(x, 0.0, 0.1), Vector3(x + dx * 0.06, 0.14, W / 2.0 - 1.0), 0.005)
		span(oak_dark, Vector3(x, 0.0, W / 2.0 + 1.0), Vector3(x + dx * 0.06, 0.14, W - 0.1), 0.005)

func _cornice_and_beams() -> void:
	span(oak_dark, Vector3(0.0, 3.82, 0.0), Vector3(L, 3.9, 0.05), 0.012)      # a picture rail between the two tiers
	span(oak_dark, Vector3(0.0, 3.82, W - 0.05), Vector3(L, 3.9, W), 0.012)
	for step in [[0.0, 0.13, 0.07], [0.07, 0.085, 0.07], [0.14, 0.05, 0.06]]:
		var y: float = H - step[2] - step[0]
		var dp: float = step[1]
		span(plaster_trim, Vector3(0.0, y, 0.0), Vector3(L, y + step[2], dp), 0.004)
		span(plaster_trim, Vector3(0.0, y, W - dp), Vector3(L, y + step[2], W), 0.004)
		span(plaster_trim, Vector3(0.0, y, 0.0), Vector3(dp, y + step[2], W), 0.004)
		span(plaster_trim, Vector3(L - dp, y, 0.0), Vector3(L, y + step[2], W), 0.004)
	for x in BEAMS:
		span(cedar, Vector3(x - 0.09, H - 0.25, 0.0), Vector3(x + 0.09, H, W), 0.012)
		for z in [0.0, W - 0.2]:      # corbels where the beam meets the wall
			span(oak_dark, Vector3(x - 0.075, H - 0.5, z), Vector3(x + 0.075, H - 0.25, z + 0.2), 0.012)
			span(oak_dark, Vector3(x - 0.095, H - 0.52, z), Vector3(x + 0.095, H - 0.48, z + 0.22), 0.006)

# ---------------------------------------------------------------- windows

func _windows() -> void:
	var sill := 1.2
	var head := 2.6
	var z0 := W
	var z1 := W + 0.3
	for wx in WINDOWS:
		# the reveal: stone lining the cut (the opening is 1.4 m, the glass's own), a deep sill, an architrave proud of the
		# wall, a lintel with a keystone
		for s in [-1.0, 1.0]:
			span(stone, Vector3(wx + s * 0.7, 1.16, z0), Vector3(wx + s * 0.78, 2.64, z1 - 0.1), 0.006)      # lining
			span(stone, Vector3(wx + s * 0.78, 1.1, z0 - 0.03), Vector3(wx + s * 0.95, 2.64, z1 - 0.1), 0.012)      # architrave
		span(stone, Vector3(wx - 0.95, 1.1, z0 - 0.07), Vector3(wx + 0.95, 1.16, z1 - 0.1), 0.012)      # the sill's apron, proud of the wall
		span(stone, Vector3(wx - 0.78, 1.16, z0 - 0.07), Vector3(wx + 0.78, 1.2, z1 - 0.1), 0.008)      # the sill
		span(stone, Vector3(wx - 0.78, 2.6, z0), Vector3(wx + 0.78, 2.64, z1 - 0.1), 0.006)      # head lining
		span(stone, Vector3(wx - 0.95, 2.64, z0 - 0.03), Vector3(wx + 0.95, 2.84, z1 - 0.1), 0.012)      # lintel
		span(stone, Vector3(wx - 0.14, 2.64, z0 - 0.06), Vector3(wx + 0.14, 2.92, z1 - 0.1), 0.012)      # keystone
		# the casement: outer frame, two uprights and three bars of oak holding the glass, set back in the cut
		var gz := z0 + 0.19
		span(oak_dark, Vector3(wx - 0.7, sill, gz - 0.03), Vector3(wx - 0.65, head, gz + 0.03), 0.004)
		span(oak_dark, Vector3(wx + 0.65, sill, gz - 0.03), Vector3(wx + 0.7, head, gz + 0.03), 0.004)
		span(oak_dark, Vector3(wx - 0.7, sill, gz - 0.03), Vector3(wx + 0.7, sill + 0.05, gz + 0.03), 0.004)
		span(oak_dark, Vector3(wx - 0.7, head - 0.05, gz - 0.03), Vector3(wx + 0.7, head, gz + 0.03), 0.004)
		for k in [-1, 1]:
			span(oak_dark, Vector3(wx + k * 0.233 - 0.012, sill, gz - 0.02), Vector3(wx + k * 0.233 + 0.012, head, gz + 0.02), 0.003)
		for k in [-1, 0, 1]:
			span(oak_dark, Vector3(wx - 0.7, 1.9 + k * 0.35 - 0.012, gz - 0.02), Vector3(wx + 0.7, 1.9 + k * 0.35 + 0.012, gz + 0.02), 0.003)
		span(brass, Vector3(wx - 0.03, 1.86, gz - 0.045), Vector3(wx + 0.03, 1.94, gz - 0.03), 0.004)      # the casement catch
		# the window seat: a stone-topped oak box, a velvet cushion with piped edges and two bolsters
		span(oak_dark, Vector3(wx - 1.0, 0.0, W - 0.54), Vector3(wx + 1.0, 0.1, W), 0.006)
		span(oak, Vector3(wx - 1.0, 0.1, W - 0.54), Vector3(wx + 1.0, 0.4, W - 0.5), 0.006)
		for k in [-1, 1]:
			span(oak, Vector3(wx + k * 0.48 - 0.4, 0.14, W - 0.545), Vector3(wx + k * 0.48 + 0.4, 0.36, W - 0.515), 0.01)
		span(oak_dark, Vector3(wx - 1.04, 0.38, W - 0.56), Vector3(wx + 1.04, 0.43, W), 0.01)      # the seat board
		box(velvet, Vector3(1.9, 0.09, 0.5), Vector3(wx, 0.43 + 0.045, W - 0.26), 0.04)
		span(gold, Vector3(wx - 0.95, 0.43 + 0.09, W - 0.51), Vector3(wx + 0.95, 0.43 + 0.098, W - 0.5), 0.002)      # piping
		for s in [-1.0, 1.0]:
			var bm := Kit.lathe(PackedVector2Array([Vector2(0, -0.2), Vector2(0.05, -0.19), Vector2(0.09, -0.12), Vector2(0.1, 0), Vector2(0.09, 0.12), Vector2(0.05, 0.19), Vector2(0, 0.2)]), 16)
			var xf := Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0) * Basis(Vector3.UP, 0.0), Vector3(wx + s * 0.8, 0.43 + 0.09 + 0.1, W - 0.26))
			xf.basis = Basis(Vector3(0, 0, 1), PI / 2.0)
			add(velvet, bm, xf)
			add(gold, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.012, 0.03), Vector2(0, 0.034)]), 8),
				Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0 if s < 0 else -PI / 2.0), Vector3(wx + s * 0.8 + s * 0.2, 0.43 + 0.09 + 0.1, W - 0.26)))

# ---------------------------------------------------------------- portraits

func _frame_mesh(w: float, h: float) -> ArrayMesh:
	## a moulded frame: profile (inset from the outer edge, out from the wall), swept round the rectangle with mitred corners
	var prof := [Vector2(0.0, 0.0), Vector2(0.0, 0.05), Vector2(0.02, 0.058), Vector2(0.025, 0.05), Vector2(0.04, 0.05), Vector2(0.06, 0.036), Vector2(0.075, 0.056),
		Vector2(0.095, 0.06), Vector2(0.11, 0.044), Vector2(0.12, 0.03), Vector2(0.1325, 0.03), Vector2(0.1325, 0.0)]      # (inset, depth)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := []
	for p in prof:
		ring.append([Vector2(-w / 2.0 + p.x, -h / 2.0 + p.x), Vector2(w / 2.0 - p.x, -h / 2.0 + p.x), Vector2(w / 2.0 - p.x, h / 2.0 - p.x), Vector2(-w / 2.0 + p.x, h / 2.0 - p.x), p.y])
	for i in prof.size():
		var j := (i + 1) % prof.size()
		var a: Array = ring[i]
		var b: Array = ring[j]
		var seg: Vector2 = prof[j] - prof[i]
		if seg.length() < 0.0001:
			continue
		# outward normal in (inset, depth) space: the profile runs outer back, over the front, to the sight edge, so the
		# body is on its right: the outward normal is (seg.y, -seg.x) mirrored by orientation
		var out2 := Vector2(-seg.y, seg.x).normalized()
		for k in 4:
			var k2 := (k + 1) % 4
			var inward := Vector3.ZERO
			# the side from corner k to k2: its inward direction (towards the picture's centre)
			match k:
				0: inward = Vector3(0, 1, 0)
				1: inward = Vector3(-1, 0, 0)
				2: inward = Vector3(0, -1, 0)
				3: inward = Vector3(1, 0, 0)
			var n3 := (inward * out2.x) + Vector3(0, 0, out2.y)
			var q := [Vector3(a[k].x, a[k].y, a[4]), Vector3(a[k2].x, a[k2].y, a[4]), Vector3(b[k2].x, b[k2].y, b[4]), Vector3(b[k].x, b[k].y, b[4])]
			var cr: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
			var order := [0, 1, 2, 0, 2, 3]
			if cr.dot(n3) > 0.0:      # Godot's front faces wind clockwise
				order = [0, 2, 1, 0, 3, 2]
			for t in order:
				st.set_normal(n3.normalized())
				st.set_uv(Vector2(q[t].x * 3.0, q[t].y * 3.0))
				st.add_vertex(q[t])
	st.generate_tangents()
	return st.commit()

func _canvas_mesh(cw: float, ch: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for t in [0, 2, 1, 0, 3, 2]:      # clockwise seen from the room (+z)... the picture faces +z
		var c: Vector2 = corners[t]
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2((c.x + 1.0) / 2.0, 1.0 - (c.y + 1.0) / 2.0))
		st.set_uv2(Vector2((c.x + 1.0) / 2.0 * cw * 6.0, (1.0 - (c.y + 1.0) / 2.0) * ch * 6.0))
		st.add_vertex(Vector3(c.x * cw / 2.0, c.y * ch / 2.0, 0))
	st.generate_tangents()
	return st.commit()

func _portraits() -> void:
	var weave: Texture2D = load("res://model/wings/tex/canvas_weave.png")
	var hung := []
	for p in PORTRAITS:
		hung.append([p[0], PIC_Y, p[1], p[2], p[3]])
	for i in hung.size() + UPPER.size():
		var p: Array = hung[i] if i < hung.size() else UPPER[i - hung.size()]
		var x: float = p[0]
		var y: float = p[1]
		var w: float = p[2]
		var h: float = p[3]
		var low := i < hung.size()
		var fr := _frame_mesh(w, h)
		var f := MeshInstance3D.new()
		f.mesh = fr
		f.material_override = gold_frame
		f.position = Vector3(x, y, 0.0)
		f.name = ("frame_" if low else "upper_frame_") + str(p[4])
		root.add_child(f)
		# the canvas, just inside the sight edge
		var cw := w - 0.265
		var ch := h - 0.265
		var q := _canvas_mesh(cw, ch)
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://model/wings/tex/portrait_%s.jpg" % p[4])
		m.roughness = 0.5
		m.metallic_specular = 0.6
		m.detail_enabled = true      # the canvas weave, three threads-of-the-picture to the centimetre, on the second UV set
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_normal = weave
		m.clearcoat_enabled = true
		m.clearcoat = 0.3
		m.clearcoat_roughness = 0.35
		var c := MeshInstance3D.new()
		c.mesh = q
		c.material_override = m
		c.position = Vector3(x, y, 0.018)
		c.name = ("canvas_" if low else "upper_canvas_") + str(p[4])
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(c)
		# a dark back panel behind it, so no wall shows through the weave's seams, and a small brass nameplate
		span(oak_dark, Vector3(x - w / 2.0 + 0.1, y - h / 2.0 + 0.1, 0.0), Vector3(x + w / 2.0 - 0.1, y + h / 2.0 - 0.1, 0.012), 0.0)
		span(brass, Vector3(x - 0.09, y - h / 2.0 - 0.07, 0.0), Vector3(x + 0.09, y - h / 2.0 - 0.04, 0.022), 0.004)
		if low and p[4] == "cat":
			cat_canvas = c
	# the cat's two states
	var asleep: Texture2D = load("res://model/wings/tex/portrait_cat.jpg")
	var awake: Texture2D = load("res://model/wings/tex/portrait_cat_awake.jpg")
	cat_mats = [asleep, awake]

## the paintings wake a little: portrait_life.gd (they breathe, shift, murmur, and now and then go visiting)
func _life() -> void:
	if Slot.has(self, "--noportraitlife"):
		return
	life = load("res://scripts/portrait_life.gd").new()
	root.add_child(life)
	life.setup(room, root, PORTRAITS, PIC_Y)
	if Slot.has(self, "--portraitlifetest"):
		add_child(load("res://scripts/portrait_check.gd").new())

# ---------------------------------------------------------------- lamps

func _torus(r: float, tube: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - tube
	t.outer_radius = r + tube
	t.rings = 10
	t.ring_segments = 6
	return t

func _lamps() -> void:
	var all := []
	_walk(room, all)
	var bell := Kit.lathe(PackedVector2Array([Vector2(0, -0.1), Vector2(0.05, -0.095), Vector2(0.075, -0.05), Vector2(0.078, 0.0), Vector2(0.065, 0.055), Vector2(0.04, 0.095), Vector2(0, 0.1)]), 16)
	for k in LAMPS.size():
		var x: float = LAMPS[k]
		var cy := W / 2.0
		# the ceiling rose
		add(lamp_plaster, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.15, 0.03), Vector2(0.09, 0.05), Vector2(0.05, 0.08), Vector2(0, 0.08)]), 20),
			Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(x, H, cy)))
		# the chain: real links, alternating
		var top := H - 0.07
		var bottom := 2.5
		var n := int((top - bottom) / 0.045)
		for i in n:
			var link := _torus(0.016, 0.0035)
			var b := Basis(Vector3.UP, PI / 2.0 * (i % 2)) * Basis(Vector3(1, 0, 0), PI / 2.0)
			var lk := Transform3D(b.scaled(Vector3(0.7, 1.0, 1.35)), Vector3(x, top - i * 0.045, cy))
			add(lamp_brass, link, lk)
		# the crown: a brass cap with a finial and four hooks, then the glass bell, a brass cup and a drop
		add(lamp_brass, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.07, 0.03), Vector2(0.085, 0.07), Vector2(0.06, 0.085), Vector2(0.02, 0.1), Vector2(0.01, 0.14), Vector2(0, 0.15)]), 16),
			Transform3D(Basis.IDENTITY, Vector3(x, 2.4, cy)))
		add(lamp_brass, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0.0), Vector2(0.085, 0.015), Vector2(0.06, 0.04), Vector2(0.03, 0.06), Vector2(0.012, 0.12), Vector2(0.015, 0.15), Vector2(0, 0.17)]), 16),
			Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(x, 2.19, cy)))
		for a in 4:      # the ribs that hold the bell
			var ang := TAU * a / 4.0 + PI / 4.0
			add(lamp_brass, block_mesh(Vector3(0.006, 0.19, 0.006), 0.001), Transform3D(Basis(Vector3.UP, ang), Vector3(x + cos(ang) * 0.072, 2.285, cy + sin(ang) * 0.072)))
	# the glow nodes keep their emissive glass material (the castle's dusk drives it): give them the bell's shape
	for m in all:
		if str(m.name).begins_with("glow_p"):
			m.mesh = bell
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # it hangs right under its own light

# ---------------------------------------------------------------- runner

func _runner() -> void:
	var x0 := 0.9
	var x1 := L - 0.9
	var z0 := W / 2.0 - 0.75
	var z1 := W / 2.0 + 0.75
	span(wool, Vector3(x0, 0.014, z0), Vector3(x1, 0.032, z1), 0.006)
	for s in [0.07, 0.12]:      # two woven bands along each edge
		span(wool_edge, Vector3(x0 + 0.1, 0.03, z0 + s - 0.012), Vector3(x1 - 0.1, 0.036, z0 + s + 0.012), 0.002)
		span(wool_edge, Vector3(x0 + 0.1, 0.03, z1 - s - 0.012), Vector3(x1 - 0.1, 0.036, z1 - s + 0.012), 0.002)
	for s in [0.07, 0.12]:
		span(wool_edge, Vector3(x0 + s - 0.012, 0.03, z0 + 0.07), Vector3(x0 + s + 0.012, 0.036, z1 - 0.07), 0.002)
		span(wool_edge, Vector3(x1 - s - 0.012, 0.03, z0 + 0.07), Vector3(x1 - s + 0.012, 0.036, z1 - 0.07), 0.002)
	for k in 7:      # a row of diamonds down the middle
		var cx := x0 + 1.6 + k * (x1 - x0 - 3.2) / 6.0
		span(wool_edge, Vector3(cx - 0.18, 0.03, W / 2.0 - 0.012), Vector3(cx + 0.18, 0.036, W / 2.0 + 0.012), 0.002)
		for a in [PI / 4.0, -PI / 4.0]:
			box(wool_edge, Vector3(0.3, 0.006, 0.02), Vector3(cx, 0.035, W / 2.0), 0.001, a)
	for s in [-1.0, 1.0]:      # the fringe: fifty strands at each end
		for i in 50:
			var z := z0 + 0.03 + i * (z1 - z0 - 0.06) / 49.0
			var xs: float = x0 if s < 0 else x1
			span(wool_edge, Vector3(xs + s * 0.0, 0.012, z - 0.004), Vector3(xs + s * 0.12, 0.02, z + 0.004), 0.001)

# ---------------------------------------------------------------- furniture

func _console(x: float) -> void:
	var z := W - 0.2
	var top_y := 0.82
	span(oak_dark, Vector3(x - 0.5, top_y - 0.045, z - 0.2), Vector3(x + 0.5, top_y, z + 0.18), 0.01)
	span(oak, Vector3(x - 0.46, top_y - 0.14, z - 0.17), Vector3(x + 0.46, top_y - 0.045, z + 0.14), 0.006)      # the apron
	span(oak_dark, Vector3(x - 0.14, top_y - 0.125, z - 0.18), Vector3(x + 0.14, top_y - 0.06, z - 0.165), 0.004)      # a drawer front
	span(brass, Vector3(x - 0.02, top_y - 0.1, z - 0.192), Vector3(x + 0.02, top_y - 0.09, z - 0.18), 0.003)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var leg := Kit.lathe(PackedVector2Array([Vector2(0.0, 0), Vector2(0.026, 0), Vector2(0.02, 0.05), Vector2(0.03, 0.14), Vector2(0.036, 0.22), Vector2(0.024, 0.3),
				Vector2(0.021, 0.5), Vector2(0.03, 0.58), Vector2(0.036, top_y - 0.14), Vector2(0.0, top_y - 0.14)]), 14)
			add(oak_dark, leg, Transform3D(Basis.IDENTITY, Vector3(x + sx * 0.43, 0.0, z + sz * 0.13 - 0.015)))
	span(oak_dark, Vector3(x - 0.43, 0.14, z - 0.14), Vector3(x + 0.43, 0.17, z + 0.1), 0.005)      # the shelf between the legs
	# a vase of dried grasses and a small stack of books
	var vase := Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.075, 0.07), Vector2(0.06, 0.15), Vector2(0.035, 0.2), Vector2(0.04, 0.23), Vector2(0.03, 0.235), Vector2(0.0, 0.235)]), 18)
	add(ceramic, vase, Transform3D(Basis.IDENTITY, Vector3(x - 0.28, top_y, z - 0.02)))
	for i in 9:
		var a := TAU * i / 9.0
		var lean := Vector3(cos(a) * 0.12, 1.0, sin(a) * 0.12).normalized()
		var stem := Transform3D(Basis(Vector3.UP.cross(lean).normalized(), acos(lean.y)) if Vector3.UP.cross(lean).length() > 0.001 else Basis.IDENTITY, Vector3(x - 0.28, top_y + 0.2, z - 0.02))
		add(wool_edge, block_mesh(Vector3(0.004, 0.46 + 0.05 * (i % 3), 0.004), 0.0005), Transform3D(stem.basis, stem.origin + lean * 0.23))
	var cols := [wool, velvet, cedar, oak_dark]
	for i in 3:
		box(cols[i], Vector3(0.22 - i * 0.02, 0.04, 0.15), Vector3(x + 0.22, top_y + 0.02 + i * 0.04, z - 0.02), 0.004, 0.2 * i - 0.1)
	_block_rect(x, z - 0.02, 1.0, 0.4)

func _longcase(x: float) -> void:
	var z := W - 0.2
	var cw := 0.46
	var cd := 0.3
	# plinth, waist (a long door with a brass keyhole), hood with a bonnet and three finials
	span(oak_dark, Vector3(x - cw / 2.0 - 0.03, 0.0, z - cd / 2.0 - 0.03), Vector3(x + cw / 2.0 + 0.03, 0.22, z + cd / 2.0), 0.01)
	span(oak, Vector3(x - cw / 2.0, 0.22, z - cd / 2.0), Vector3(x + cw / 2.0, 1.55, z + cd / 2.0), 0.012)
	span(oak_dark, Vector3(x - cw / 2.0 + 0.05, 0.35, z - cd / 2.0 - 0.012), Vector3(x + cw / 2.0 - 0.05, 1.25, z - cd / 2.0), 0.01)
	span(brass, Vector3(x + 0.07, 0.82, z - cd / 2.0 - 0.02), Vector3(x + 0.09, 0.86, z - cd / 2.0 - 0.01), 0.003)
	span(oak_dark, Vector3(x - cw / 2.0 - 0.025, 1.55, z - cd / 2.0 - 0.025), Vector3(x + cw / 2.0 + 0.025, 1.6, z + cd / 2.0), 0.008)
	span(oak, Vector3(x - cw / 2.0 + 0.0, 1.6, z - cd / 2.0), Vector3(x + cw / 2.0, 2.04, z + cd / 2.0), 0.01)
	for s in [-1.0, 1.0]:      # fluted columns at the hood's corners
		add(brass, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.015, 0.03), Vector2(0.014, 0.38), Vector2(0.02, 0.42), Vector2(0, 0.42)]), 12),
			Transform3D(Basis.IDENTITY, Vector3(x + s * (cw / 2.0 - 0.02), 1.6, z - cd / 2.0 - 0.0)))
	span(oak_dark, Vector3(x - cw / 2.0 - 0.03, 2.04, z - cd / 2.0 - 0.03), Vector3(x + cw / 2.0 + 0.03, 2.09, z + cd / 2.0), 0.008)
	span(oak, Vector3(x - cw / 2.0 + 0.03, 2.09, z - cd / 2.0 + 0.02), Vector3(x + cw / 2.0 - 0.03, 2.15, z + cd / 2.0 - 0.02), 0.012)      # the stepped bonnet
	span(oak_dark, Vector3(x - cw / 2.0 + 0.09, 2.15, z - cd / 2.0 + 0.06), Vector3(x + cw / 2.0 - 0.09, 2.2, z + cd / 2.0 - 0.06), 0.012)
	for s in [-1.0, 0.0, 1.0]:
		add(brass, Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.012, 0.03), Vector2(0.02, 0.06), Vector2(0.0, 0.1)]), 10),
			Transform3D(Basis.IDENTITY, Vector3(x + s * 0.17, 2.2 if s == 0.0 else 2.09, z)))
	# the dial: a brass bezel, a cream face, hour marks, two hands that keep the castle's time, and a pendulum behind a glass
	var fy := 1.83
	var fz := z - cd / 2.0 - 0.012
	var bez := _torus(0.115, 0.012)
	add(brass, bez, Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(x, fy, fz)))
	var face := CylinderMesh.new()
	face.top_radius = 0.112
	face.bottom_radius = 0.112
	face.height = 0.006
	face.radial_segments = 28
	add(Kit.flat(Color(0.93, 0.89, 0.8), 0.35), face, Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(x, fy, fz + 0.002)))
	var ink := Kit.flat(Color(0.07, 0.05, 0.05), 0.5)
	for k in 12:
		var an := TAU * k / 12.0
		var ln := 0.02 if k % 3 == 0 else 0.012
		add(ink, block_mesh(Vector3(0.006 if k % 3 == 0 else 0.004, ln, 0.003), 0.0), Transform3D(Basis(Vector3(0, 0, 1), an), Vector3(x - sin(an) * 0.088, fy + cos(an) * 0.088, fz - 0.003)))
	for hd in [["hour", 0.065, 0.007], ["min", 0.095, 0.005]]:
		var pv := Node3D.new()
		pv.position = Vector3(x, fy, fz - 0.007 - (0.002 if hd[0] == "min" else 0.0))
		var hb := MeshInstance3D.new()
		hb.mesh = block_mesh(Vector3(hd[2], hd[1], 0.002), 0.0)
		hb.material_override = ink
		hb.position = Vector3(0, hd[1] / 2.0 - 0.01, 0)
		pv.add_child(hb)
		root.add_child(pv)
		hands.append([hd[0], pv])
	# the long glass over the pendulum, and the swinging pendulum
	pendulum = Node3D.new()
	pendulum.position = Vector3(x, 1.2, z - cd / 2.0 + 0.04)
	root.add_child(pendulum)
	var rod := MeshInstance3D.new()
	rod.mesh = block_mesh(Vector3(0.008, 0.62, 0.004), 0.0005)
	rod.material_override = brass
	rod.position = Vector3(0, -0.31, 0)
	pendulum.add_child(rod)
	var bob := MeshInstance3D.new()
	bob.mesh = Kit.lathe(PackedVector2Array([Vector2(0, -0.012), Vector2(0.06, -0.01), Vector2(0.075, 0.0), Vector2(0.06, 0.01), Vector2(0, 0.012)]), 20)
	bob.material_override = brass
	bob.rotation.x = PI / 2.0
	bob.position = Vector3(0, -0.65, 0)
	pendulum.add_child(bob)
	_block_rect(x, z, 0.6, 0.4)

func _furniture() -> void:
	_console(2.5)
	_console(20.0)
	_longcase(11.7)

# ---------------------------------------------------------------- life

## what comes in at the two windows by day, and what the pale walls make of it: with its lamps out the hall was darker at
## eleven in the morning than at nine in the evening
func _daylight() -> void:
	for wx in WINDOWS:
		_day_lamp(Vector3(wx, 2.3, W - 0.7), 0.3, 8.5)
		_day_lamp(Vector3(wx, 4.6, W * 0.5), 0.35, 9.0)
	_day_lamp(Vector3((WINDOWS[0] + WINDOWS[1]) / 2.0, 3.6, W * 0.5), 0.3, 9.0)
	_by_day()

func _day_lamp(at: Vector3, strength: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.name = "window_day"
	l.position = at
	l.light_color = Color(1.0, 0.95, 0.86)
	l.omni_range = reach
	l.omni_attenuation = 0.8
	l.light_specular = 0.0
	l.shadow_enabled = false
	l.light_energy = 0.0
	root.add_child(l)
	days.append([l, strength])

func _by_day() -> void:
	var h: float = float(CastleTime.at(room).get("hour", 12.0))
	var day := smoothstep(6.0, 9.0, h) * (1.0 - smoothstep(16.5, 19.5, h)) * (0.7 if RainyDay.raining() else 1.0)
	for e in days:
		e[0].light_energy = e[1] * day
		e[0].visible = day > 0.01

func _process(delta: float) -> void:
	_by_day()
	clock_t += delta
	if pendulum != null:
		pendulum.rotation.z = sin(clock_t * PI) * 0.12      # one swing a second
	if not hands.is_empty():
		var h: float = float(CastleTime.at(room).get("hour", 12.0))
		for p in hands:
			var f: float = fposmod(h, 12.0) / 12.0 if p[0] == "hour" else fposmod(h, 1.0)
			p[1].rotation.z = TAU * f
	if cat_canvas != null and room.get("player") != null:
		var me = room.player
		var near: bool = absf(me.pos.x - PORTRAITS[3][0]) < 2.4
		if near != cat_open:
			cat_open = near
			(cat_canvas.material_override as StandardMaterial3D).albedo_texture = cat_mats[1 if near else 0]
