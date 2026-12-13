extends "res://scripts/hall_dress.gd"
## A real shell for the generated small rooms (12 Dec 2026): the Laundry, the Infirmary and the Bindery were a floor card, four
## wall cards and a ceiling card, with the style kit's flat colour on them and (in the Infirmary) glowing cards for windows.
## A room script sets `cfg` and calls build_shell(); this file builds, in the castle's PBR and real geometry:
##   walls      plaster with real relief round every opening, a dado (glazed tile, oak panelling or rubble stone) with a moulded
##              cap, skirting, a picture rail and a cornice, corner posts, architraves round the doors
##   windows    a deep reveal through the wall, a stone or oak sill, casements with leaded bars, the room's own sky behind and a
##              daylight spot outside that follows the castle clock and throws the mullions on the floor
##   ceiling    plaster between oak beams and joists
##   floor      flagstone or scrubbed boards (a floor slab in the castle's PBR, so the room's reflections read)
## The room's props (the polish layer's beds, bottles, baskets, the kit's boxes) stay; the room script adds its own signature pieces.
## cfg keys: L, W, H, plaster (Color), dado ("glazed"|"tiles"|"panel"|"stone"|""), dado_top, dado_tint, floor ("flags"|"boards"), floor_tint,
##           beams [["x"|"z", position], ...], holes {wall: [[u0, u1, v0, v1, is_window], ...]} (u along the wall in its frame),
##           trim (door architraves), lamp_scale, lamp_colour, fill (scales the bounced light), dark_oak (Color), day (daylight
##           spot strength), hide_exact, hide_prefix, dark_ceiling (bool), kill, kill_names, sill_out, sea,
##           wall_tex / ceiling_tex ([texture, Color, metres]: stone walls, a boarded ceiling in place of limewash),
##           skirting, rails, corners (false: none of them, for a stone room), stone_tint (Color). A hole whose sixth entry is "louvre" is an
##           open belfry light: oak louvre boards slanting down and out in the reveal, the sky behind them
var cfg := {}
var plaster_m: StandardMaterial3D
var dado_m: StandardMaterial3D
var cap_m: StandardMaterial3D
var floor_m: Material
var ceil_m: StandardMaterial3D
var panes: Array = []
var suns: Array = []
var flames: Array = []

## for a room whose shell a building style already made (style_kit.gd): no new walls, floor or windows, only the polish
## layer's furniture taken away (cfg.kill, cfg.kill_names) so the room's script can put real pieces in its place; the
## room's lamps and bounced light still follow cfg (lamp_scale, lamp_colour, fill). End with finish_props().
func build_props_only(r: Node3D) -> void:
	room = r
	L = cfg.L
	W = cfg.W
	H = cfg.H
	rng.seed = int(cfg.get("seed", 77))
	root = Node3D.new()
	root.name = "PropDress"
	room.add_child(root)
	_hide_polish_shell(false)
	base_materials()
	_own_tints()

## a room's own tints for shared materials (Kit.pbr caches them for every room, so they are copied, never changed):
## cfg.dark_oak for a room whose dark oak would read black under its lamps, cfg.stone_tint for its dressed stone
func _own_tints() -> void:
	if cfg.has("dark_oak"):
		var od: StandardMaterial3D = oak_dark.duplicate()
		var up: StandardMaterial3D = upright[oak_dark].duplicate()
		od.albedo_color = cfg.dark_oak
		up.albedo_color = cfg.dark_oak
		upright[od] = up
		oak_dark = od
	if cfg.has("stone_tint"):
		stone = stone.duplicate()
		stone.albedo_color = cfg.stone_tint

func finish_props() -> void:
	flush()
	_lamps()

func build_shell(r: Node3D) -> void:
	room = r
	L = cfg.L
	W = cfg.W
	H = cfg.H
	rng.seed = int(cfg.get("seed", 77))
	root = Node3D.new()
	root.name = "ShellDress"
	room.add_child(root)
	hide_old(cfg.get("hide_prefix", ["skirt_", "cornice_", "win", "winfr", "winsl", "lampchain", "lampcup", "lampfoot", "glow_p"]), cfg.get("hide_exact", ["n_floor", "n_ceiling", "n_wall_n", "n_wall_s", "n_wall_w", "n_wall_e"]))
	_hide_polish_shell()
	base_materials()
	_own_tints()
	plaster_m = Kit.pbr("plaster_limewash", cfg.get("plaster", Color("c8c0aa")), 1.5, 0.7, 0.0, 1.0)
	ceil_m = Kit.pbr("plaster_limewash", cfg.get("ceiling", Color("d4ccb8")), 1.5, 0.7, 0.0, 1.0)
	if cfg.has("wall_tex"):
		var wt: Array = cfg.wall_tex
		plaster_m = world(Kit.pbr(wt[0], wt[1], wt[2], 1.0, 0.0, 0.95))
	if cfg.has("ceiling_tex"):
		var ct: Array = cfg.ceiling_tex
		ceil_m = Kit.pbr(ct[0], ct[1], ct[2], 0.9, 0.0, 0.8)
	var dk: String = cfg.get("dado", "")
	if dk == "glazed":      # white glazed tiles (scripts/godot/make_shell_textures.py), 15 cm, a bullnose cap of the same glaze
		dado_m = Kit.pbr("glazed_tiles", cfg.get("dado_tint", Color.WHITE), 0.6, 0.6, 0.0, 1.0)
		cap_m = Kit.flat(Color("ecebe4"), 0.12)
	elif dk == "tiles":
		dado_m = Kit.pbr("interior_tiles", cfg.get("dado_tint", Color("dfe6e0")), 0.9, 0.6, 0.0, 0.35)
		cap_m = Kit.pbr("marble_01", Color("d8d4cc"), 0.8, 0.5, 0.0, 0.4)
	elif dk == "stone":
		dado_m = Kit.pbr("stone_wall", cfg.get("dado_tint", Color("9a9284")), 0.9, 1.0, 0.0, 0.9)
		cap_m = stone
	else:
		dado_m = Kit.pbr("oak", cfg.get("dado_tint", Color("7a6454")), 0.7, 1.0, 0.0, 0.6)
		cap_m = dado_m
	if cfg.get("floor", "boards") == "flags":
		floor_m = null
	else:
		floor_m = world(Kit.pbr("old_wood_floor", cfg.get("floor_tint", Color("b8a48a")), 1.4, 0.9, 0.0, 0.8))
		floor_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_floor()
	_walls()
	_ceiling()

func finish_shell() -> void:
	flush()
	_daylight()
	_lamps()

func _hide_polish_shell(generic := true) -> void:
	# the polish layer's own shell pieces: ceiling beams, skirting and rails that run a wall's length, the window frames and
	# glowing cards (cfg.kill: boxes [x0, y0, z0, x1, y1, z1] in room coordinates), and anything named in cfg.kill_names
	var p := room.get_node_or_null("Polish")
	if p == null:
		return
	var all := []
	walk_all(p, all)
	for m in all:
		if m.mesh == null:
			continue
		var bb: AABB = m.global_transform * m.mesh.get_aabb()
		var lo := room.to_local(bb.position)
		var hi := lo + bb.size
		var gone := false
		if generic and hi.y > H - 0.45 and bb.size.y < 0.5 and lo.y > H - 0.7:
			gone = true
		if generic and maxf(bb.size.x, bb.size.z) >= 4.0 and minf(bb.size.x, bb.size.z) <= 0.3 and bb.size.y <= 0.3:
			gone = true      # skirting and rails that run along a wall
		for k in cfg.get("kill", []):
			if lo.x >= k[0] - 0.02 and lo.y >= k[1] - 0.02 and lo.z >= k[2] - 0.02 and hi.x <= k[3] + 0.02 and hi.y <= k[4] + 0.02 and hi.z <= k[5] + 0.02:
				gone = true
		for n in cfg.get("kill_names", []):
			if str(m.name).begins_with(n):
				gone = true
		if gone:
			m.visible = false
			m.set_meta("aim_hidden", true)
		elif cfg.get("floor", "boards") == "flags" and bb.size.y < 0.03 and lo.y < 0.03 and minf(bb.size.x, bb.size.z) > 0.3:
			m.global_position += room.global_basis * Vector3(0.0, 0.03, 0.0)      # a rug lies on the flags' faces, not under them

func _floor() -> void:
	if cfg.get("floor", "boards") == "flags":
		flag_floor(0.0, 0.0, L, W, [0.52, 0.6, 0.48, 0.64, 0.56, 0.5, 0.62, 0.54, 0.58, 0.5, 0.66], 0.45, 0.95)      # course widths, not positions
	else:
		span(floor_m, Vector3(0.0, -0.06, 0.0), Vector3(L, 0.0, W), 0.0)

func _walls() -> void:
	for wall in ["n", "s", "w", "e"]:
		var f := frame(wall)
		var length := wall_len(wall)
		var holes: Array = cfg.get("holes", {}).get(wall, [])
		var sorted := holes.duplicate()
		sorted.sort_custom(func(a, b): return a[0] < b[0])
		var from := 0.0
		var rects := []
		for h in sorted:
			if h[0] - from > 0.02:
				rects.append([from, h[0], 0.0, H])
				_dado(wall, from + 0.01, h[0] - 0.01)
			if h[2] > 0.0:
				rects.append([h[0], h[1], 0.0, h[2]])
				_dado(wall, h[0] + 0.01, h[1] - 0.01, minf(cfg.get("dado_top", 1.0), h[2] - 0.04))
			rects.append([h[0], h[1], h[3], H])
			from = h[1]
		if length - from > 0.02:
			rects.append([from, length, 0.0, H])
			_dado(wall, from + 0.01, length - 0.01)
		for q in rects:
			wspan(plaster_m, f, Vector3(q[0], q[2], -0.3), Vector3(q[1], q[3], 0.0), 0.0)
		for h in sorted:
			if h[4]:
				_window(wall, h)
			elif cfg.get("trim", true):
				wspan(oak, f, Vector3(h[0] - 0.08, h[3], 0.0), Vector3(h[1] + 0.08, h[3] + 0.1, 0.06), 0.012)
				wspan(oak, f, Vector3(h[0] - 0.08, 0.0, 0.0), Vector3(h[0], h[3], 0.05), 0.008)
				wspan(oak, f, Vector3(h[1], 0.0, 0.0), Vector3(h[1] + 0.08, h[3], 0.05), 0.008)
		if cfg.get("rails", true):
			wspan(oak_dark, f, Vector3(0.0, H - 0.12, 0.0), Vector3(length, H, 0.08), 0.01)      # the cornice
			wspan(oak_dark, f, Vector3(0.0, H - 0.5, 0.0), Vector3(length, H - 0.47, 0.03), 0.004)      # the picture rail
	if not cfg.get("corners", true):
		return
	for cx in [0.0, L - 0.08]:
		for cz in [0.0, W - 0.08]:
			span(oak_dark, Vector3(cx, 0.0, cz), Vector3(cx + 0.08, H, cz + 0.08), 0.008)

func _dado(wall: String, u0: float, u1: float, top := -1.0) -> void:
	var t: float = cfg.get("dado_top", 1.0) if top < 0.0 else top
	if t < 0.2 or cfg.get("dado", "") == "":
		if not cfg.get("skirting", true):
			return
		wspan(oak_dark, frame(wall), Vector3(u0, 0.0, 0.0), Vector3(u1, 0.14, 0.04), 0.006)      # just a skirting
		return
	var f := frame(wall)
	wspan(dado_m, f, Vector3(u0, 0.0, 0.0), Vector3(u1, t, 0.035), 0.0)
	wspan(oak_dark, f, Vector3(u0, 0.0, 0.0), Vector3(u1, 0.12, 0.05), 0.006)      # skirting
	wspan(cap_m, f, Vector3(u0, t, 0.0), Vector3(u1, t + 0.04, 0.07), 0.01)      # the cap

func _ceiling() -> void:
	span(ceil_m, Vector3(0.0, H - 0.04, 0.0), Vector3(L, H, W), 0.0)
	for b in cfg.get("beams", []):
		if b[0] == "x":
			span(oak_beam, Vector3(0.0, H - 0.3, b[1] - 0.11), Vector3(L, H - 0.04, b[1] + 0.11), 0.012)
			span(oak_dark, Vector3(0.0, H - 0.33, b[1] - 0.14), Vector3(L, H - 0.3, b[1] + 0.14), 0.006)
		else:
			span(oak_beam, Vector3(b[1] - 0.11, H - 0.3, 0.0), Vector3(b[1] + 0.11, H - 0.04, W), 0.012)
			span(oak_dark, Vector3(b[1] - 0.14, H - 0.33, 0.0), Vector3(b[1] + 0.14, H - 0.3, W), 0.006)

## a window through the wall's thickness: reveal, sill, casements with leaded bars, the room's sky behind
func _window(wall: String, h: Array) -> void:
	var f := frame(wall)
	var uc: float = (h[0] + h[1]) / 2.0
	var half: float = (h[1] - h[0]) / 2.0
	var sill: float = h[2]
	var head: float = h[3]
	var gw := -0.16
	var S := func(mat: Material, a: Vector3, b: Vector3, bevel: float) -> void:
		span(mat, f * a, f * b, bevel)
	var frame_m: Material = oak
	var louvre: bool = h.size() > 5 and h[5] == "louvre"
	for s in [-1.0, 1.0]:
		var us: float = uc + s * half
		S.call(plaster_m, Vector3(us, sill, -0.3), Vector3(us + 0.001, head, gw), 0.0)
	S.call(plaster_m, Vector3(uc - half, head - 0.001, -0.3), Vector3(uc + half, head + 0.001, gw), 0.0)
	var out: float = cfg.get("sill_out", 0.08)      # how far the stone sill stands into the room (deep enough for what is left on it)
	S.call(stone, Vector3(uc - half - 0.1, sill - 0.05, out), Vector3(uc + half + 0.1, sill, -0.3), 0.01)
	S.call(stone, Vector3(uc - half - 0.1, sill - 0.08, out), Vector3(uc + half + 0.1, sill - 0.05, out - 0.06), 0.008)
	if louvre:
		_louvres(f, uc, half, sill, head)
	else:
		_casement(f, uc, half, sill, head, gw, frame_m)
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(half * 2.0, head - sill)
	pane.mesh = q
	pane.name = "win_shell_%s_%d" % [wall, panes.size()]
	root.add_child(pane)
	pane.transform = Transform3D(f.basis, f * Vector3(uc, (sill + head) / 2.0, -0.285 if louvre else gw - 0.01))      # louvres stand in the reveal
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = room._window(pane)
	m.set_shader_parameter("uMirror", 1.0)
	m.set_shader_parameter("uSide", 0.0)
	m.set_shader_parameter("uSea", cfg.get("sea", 0.0))
	m.set_shader_parameter("uForest", 1.0 - cfg.get("sea", 0.0))
	m.set_shader_parameter("uRain", 0.35 if RainyDay.raining() else 0.12)
	m.set_shader_parameter("uT", Vector3(0.45, 0.0, 0.0))
	pane.material_override = m
	WindowSky.apply(m, hour(), RainyDay.raining())
	panes.append(m)
	if cfg.get("day", 0.0) > 0.0 and half > 0.25:
		var s := SpotLight3D.new()
		s.name = "window_day"
		root.add_child(s)
		s.position = f * Vector3(uc, head - 0.2, -1.3)
		s.look_at(room.to_global(f * Vector3(uc, 0.0, 2.6)), Vector3.UP)
		s.spot_range = 9.0
		s.spot_angle = 30.0
		s.spot_attenuation = 0.6
		s.shadow_enabled = true
		s.shadow_blur = 1.2
		s.light_energy = 0.0
		suns.append(s)

## the casement in a window's reveal: an oak frame, a transom, leaded bars
func _casement(f: Transform3D, uc: float, half: float, sill: float, head: float, gw: float, frame_m: Material) -> void:
	var S := func(mat: Material, a: Vector3, b: Vector3, bevel: float) -> void:
		span(mat, f * a, f * b, bevel)
	S.call(frame_m, Vector3(uc - half, sill, gw + 0.05), Vector3(uc - half + 0.05, head, gw - 0.05), 0.006)
	S.call(frame_m, Vector3(uc + half - 0.05, sill, gw + 0.05), Vector3(uc + half, head, gw - 0.05), 0.006)

	S.call(frame_m, Vector3(uc - half, head - 0.05, gw + 0.05), Vector3(uc + half, head, gw - 0.05), 0.006)
	S.call(frame_m, Vector3(uc - half, sill, gw + 0.05), Vector3(uc + half, sill + 0.05, gw - 0.05), 0.006)
	var wide := half > 0.3
	if wide:
		S.call(frame_m, Vector3(uc - 0.025, sill, gw + 0.04), Vector3(uc + 0.025, head, gw - 0.04), 0.006)
	var ty: float = sill + (head - sill) * 0.68
	S.call(frame_m, Vector3(uc - half, ty - 0.025, gw + 0.04), Vector3(uc + half, ty + 0.025, gw - 0.04), 0.006)
	var xs: Array = [[uc - half + 0.05, uc - 0.025], [uc + 0.025, uc + half - 0.05]] if wide else [[uc - half + 0.05, uc + half - 0.05]]
	for lx in xs:
		for ly in [[sill + 0.05, ty - 0.025], [ty + 0.025, head - 0.05]]:
			var a: float = lx[0]
			var b: float = lx[1]
			var c: float = ly[0]
			var e: float = ly[1]
			var cols := maxi(1, int((b - a) / 0.15))
			var rows := maxi(1, int((e - c) / 0.15))
			for i in range(1, rows):
				var y: float = c + i * (e - c) / rows
				S.call(iron, Vector3(a, y - 0.003, gw + 0.006), Vector3(b, y + 0.003, gw - 0.002), 0.001)
			for i in range(1, cols):
				var x: float = a + i * (b - a) / cols
				S.call(iron, Vector3(x - 0.003, c, gw + 0.006), Vector3(x + 0.003, e, gw - 0.002), 0.001)

## a belfry light's louvres: oak boards 12 cm apart slanting down and out at 40 degrees, housed in oak side posts in the
## reveal, so the sky shows in slices between them and the rain runs off outward
func _louvres(f: Transform3D, uc: float, half: float, sill: float, head: float) -> void:
	var S := func(mat: Material, a: Vector3, b: Vector3, bevel: float) -> void:
		span(mat, f * a, f * b, bevel)
	for s in [-1.0, 1.0]:      # the posts the boards are housed in
		var u: float = uc + s * (half - 0.03)
		S.call(oak_dark, Vector3(u - 0.03, sill, -0.04), Vector3(u + 0.03, head, -0.26), 0.008)
	var pitch := 0.12
	var n := int((head - sill - 0.04) / pitch)
	var ang := deg_to_rad(40.0)
	var bw := 0.17      # the board's width across its slant
	for i in n:
		var y: float = sill + 0.06 + (i + 0.5) * pitch
		var c: Vector3 = f * Vector3(uc, y, -0.15)
		var b := f.basis * Basis(Vector3(1, 0, 0), -ang)      # the board's inner edge high, its outer edge low
		add(oak_dark, block_mesh(Vector3(half * 2.0 - 0.1, 0.018, bw), 0.004), Transform3D(b, c))

## a hanging cloth: a sheet pegged along its top edge from a to b (same height), dropping `drop`, with soft folds
func cloth(mat: Material, a: Vector3, b: Vector3, drop: float, folds := 3.0, amp := 0.035, cols := 18, rows := 10) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := b - a
	var side := Vector3(-run.z, 0.0, run.x).normalized()
	var grid := []
	for j in rows + 1:
		var row := []
		var v := float(j) / rows
		for i in cols + 1:
			var u := float(i) / cols
			var fold := sin(u * folds * TAU + v * 0.8) * amp * (0.15 + v)
			var sag := sin(u * PI) * 0.03 * (1.0 - v)      # the line's own sag pulls the top edge down a little
			row.append(a + run * u + side * fold + Vector3(0.0, -v * drop - sag, 0.0))
		grid.append(row)
	for j in rows:
		for i in cols:
			var p00: Vector3 = grid[j][i]
			var p10: Vector3 = grid[j][i + 1]
			var p01: Vector3 = grid[j + 1][i]
			var p11: Vector3 = grid[j + 1][i + 1]
			var uv0 := Vector2(float(i) / cols, float(j) / rows)
			var uv1 := Vector2(float(i + 1) / cols, float(j + 1) / rows)
			for tri in [[p00, p10, p11, Vector2(uv0.x, uv0.y), Vector2(uv1.x, uv0.y), Vector2(uv1.x, uv1.y)], [p00, p11, p01, Vector2(uv0.x, uv0.y), Vector2(uv1.x, uv1.y), Vector2(uv0.x, uv1.y)]]:
				for k in 3:
					st.set_uv(tri[3 + k])
					st.add_vertex(tri[k])
	st.generate_normals()
	st.generate_tangents()
	add(mat, st.commit(), Transform3D.IDENTITY)

## the room's lamps as cfg.lamp_scale has them, kept through every hour and weather (wing.gd set_light asks this; scaling
## only once at setup was lost the first time the room's mood changed)
func light_scale(n: String) -> float:
	if cfg.is_empty() or root == null:
		return 1.0
	return float(cfg.get("lamp_scale", 1.0)) if n.begins_with("n_lamp") else 1.0

func _lamps() -> void:
	if cfg.has("fill"):      # the light the walls and floor throw back (the room's hemisphere/ambient), scaled, kept through moods
		for n in room.ambient_lights:
			var a: Dictionary = room.ambient_lights[n]
			a.intensity = float(a.intensity) * float(cfg.fill)
		room._ambient()
	for n in ["n_lamp0", "n_lamp1", "n_lamp2"]:
		if room.lights.has(n):
			var l: Light3D = room.lights[n]
			var e: float = float(l.get_meta("energy", l.light_energy)) * float(cfg.get("lamp_scale", 1.0))
			l.set_meta("energy", e)
			l.light_energy = e
			if l is OmniLight3D:
				l.omni_range = maxf(l.omni_range, float(cfg.get("lamp_range", 7.0)))
				l.shadow_enabled = true

func _daylight() -> void:
	if Slot.has(self, "--shelldump"):
		_dump.call_deferred()

func _dump() -> void:
	await room.get_tree().process_frame
	var all := []
	walk_all(room, all)
	for m in all:
		if root.is_ancestor_of(m) or m.mesh == null:
			continue
		var bb: AABB = m.global_transform * m.mesh.get_aabb()
		var mat: Material = m.get_active_material(0)
		print("SH %s | %s | pos(%.2f %.2f %.2f) size(%.2f %.2f %.2f) %s vis=%s" % [m.get_parent().name, m.name, bb.position.x, bb.position.y, bb.position.z, bb.size.x, bb.size.y, bb.size.z, (mat.resource_name if mat != null else ""), str(m.visible)])

func _process(delta: float) -> void:
	if root == null:
		return
	t += delta
	if not suns.is_empty() and not panes.is_empty():
		var day := float(panes[0].get_shader_parameter("uDay"))
		var gold := float(panes[0].get_shader_parameter("uGold"))
		for s in suns:
			s.light_energy = float(cfg.get("day", 3.0)) * clampf(day + gold * 0.6, 0.0, 1.0) * (0.45 if RainyDay.raining() else 1.0)
			s.light_color = Color(1.0, 0.86, 0.68).lerp(Color(0.92, 0.95, 1.0), clampf(day * 1.4 - 0.2, 0.0, 1.0))
			s.visible = s.light_energy > 0.01
	if cfg.has("lamp_colour"):      # set_light paints the generator's orange back on with each mood
		for n in ["n_lamp0", "n_lamp1", "n_lamp2"]:
			if room.lights.has(n):
				room.lights[n].light_color = cfg.lamp_colour
	for f in flames:
		var m: MeshInstance3D = f[0]
		if m.visible:
			flicker(m, f[1])
