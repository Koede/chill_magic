extends "res://scripts/hall_dress.gd"
## Elenwë's Room's shell, built properly (12 Dec 2026). The web export gave her room flat sage cards for walls, a flat cream
## ceiling, a window that was a painted decal with two black bars, a cream-painted wardrobe with no grain and flat discs
## for rugs. Furniture was already textured, so it stays (and keeps every movement the room's script gives it); what changes
## is the room round it, in real geometry and the castle's PBR:
##   walls     limewashed plaster tinted sage with real normal and roughness, round every opening (the window, the library door,
##             the low door to the Great Stair, the servants' stair behind the wardrobe), oak wainscot to 1.05 m with a rail,
##             a picture rail and cornice, corner posts
##   ceiling   limewash between her oak beams
##   window    a deep reveal through the wall's 0.3 m, a thick oak sill, casements with leaded bars, the room's own sky behind,
##             and a daylight spot outside it that follows the castle clock and throws the mullions on the floor
##   wardrobe  oak painted a grey sage with the grain showing, a plinth and a cornice
##   rugs      the five concentric discs are wool rug (normal + roughness) in their own colours
## Left as they were: the lace curtains (two textured planes that the room draws back), the furniture's boxes.
const WIN_U0 := 1.55      # the window across the north wall
const WIN_U1 := 2.65
const SILL_V := 0.58
const HEAD_V := 2.33
const REMOVED := ["n1", "n3", "n4", "n5", "n7", "n8", "n9", "n11", "n13", "n14", "n15", "n27", "n28", "n29", "n30", "n283", "n284", "n285", "n286", "n287"]

var sage: StandardMaterial3D
var wainscot: StandardMaterial3D
var painted: StandardMaterial3D
var painted_trim: StandardMaterial3D
var panes: Array = []
var suns: Array = []

func setup(r: Node3D) -> void:
	room = r
	L = 4.2
	W = 4.4
	H = 2.7
	rng.seed = 2243
	root = Node3D.new()
	root.name = "ElenweDress"
	room.add_child(root)
	for k in REMOVED:
		var n = room.nodes.get(k)
		if n is MeshInstance3D:
			n.visible = false
			n.set_meta("aim_hidden", true)
	if Slot.has(self, "--nocurtains"):      # to look at the window itself
		for k in ["n87", "n89"]:
			room.nodes[k].visible = false
	hide_polish()      # the generic polish layer sized its boxes for a bigger room: beams at 3.2 m under a 2.7 m ceiling, a rail in the window
	base_materials()
	sage = Kit.pbr("plaster_limewash", Color("a9bc9e"), 1.5, 0.7, 0.0, 1.0)
	wainscot = Kit.pbr("oak", Color("7a6454"), 0.7, 1.0, 0.0, 0.62)
	painted = Kit.pbr("oak", Color("76866c"), 0.7, 1.0, 0.0, 0.58)
	painted_trim = Kit.pbr("oak", Color("9a9a80"), 0.7, 1.0, 0.0, 0.5)
	_walls()
	_ceiling()
	_wardrobe_trim()
	flush()
	_rugs()
	_wardrobe_paint()
	_daylight()

## [u0, u1, v0, v1, window?] in each wall's own frame
func _holes(wall: String) -> Array:
	match wall:
		"n": return [[WIN_U0, WIN_U1, SILL_V, HEAD_V, true]]
		"s": return [[L - 1.2, L - 0.35, 0.0, 2.08, false]]
		"e": return [[2.62, 3.78, 0.0, 2.2, false]]
		"w": return [[W - 3.6, W - 2.7, 0.0, 2.0, false]]
	return []

func _walls() -> void:
	for wall in ["n", "s", "w", "e"]:
		var f := frame(wall)
		var length := wall_len(wall)
		var from := 0.0
		var rects := []
		for h in _holes(wall):
			if h[0] - from > 0.02:
				rects.append([from, h[0], 0.0, H])
				_wainscot(wall, from + 0.01, h[0] - 0.01)
			if h[2] > 0.0:
				rects.append([h[0], h[1], 0.0, h[2]])
				_wainscot(wall, h[0] + 0.01, h[1] - 0.01, h[2] - 0.04)
			rects.append([h[0], h[1], h[3], H])
			from = h[1]
		if length - from > 0.02:
			rects.append([from, length, 0.0, H])
			_wainscot(wall, from + 0.01, length - 0.01)
		for q in rects:
			wspan(sage, f, Vector3(q[0], q[2], -0.3), Vector3(q[1], q[3], 0.0), 0.0)
		for h in _holes(wall):
			if h[4]:
				_window(wall, (h[0] + h[1]) / 2.0)
			else:
				# a lintel board over the opening
				wspan(wainscot, f, Vector3(h[0] - 0.05, h[3], 0.0), Vector3(h[1] + 0.05, h[3] + 0.09, 0.05), 0.012)
		# picture rail and cornice
		wspan(wainscot, f, Vector3(0.0, 2.28, 0.0), Vector3(length, 2.32, 0.03), 0.004)
		wspan(wainscot, f, Vector3(0.0, H - 0.1, 0.0), Vector3(length, H, 0.07), 0.01)
	for cx in [0.0, L - 0.07]:
		for cz in [0.0, W - 0.07]:
			span(wainscot, Vector3(cx, 0.0, cz), Vector3(cx + 0.07, H, cz + 0.07), 0.008)

## a low wainscot: skirting, a run of tongue-and-groove boarding, a moulded rail, fitted round the openings
func _wainscot(wall: String, u0: float, u1: float, top := 1.05) -> void:
	var f := frame(wall)
	wspan(wainscot, f, Vector3(u0, 0.0, 0.0), Vector3(u1, top, 0.03), 0.0)
	wspan(wainscot, f, Vector3(u0, 0.0, 0.0), Vector3(u1, 0.13, 0.05), 0.006)
	wspan(wainscot, f, Vector3(u0, top - 0.03, 0.0), Vector3(u1, top + 0.015, 0.06), 0.008)
	var u := u0 + 0.11
	while u < u1 - 0.03:
		wspan(wainscot, f, Vector3(u - 0.004, 0.13, 0.0), Vector3(u + 0.004, top - 0.03, 0.036), 0.001)
		u += 0.11

func _ceiling() -> void:
	span(sage, Vector3(0.0, H - 0.04, 0.0), Vector3(L, H, W), 0.0)

## the wardrobe gets a plinth and a cornice so it stands in the room instead of being a box against the wall
func _wardrobe_trim() -> void:
	span(painted_trim, Vector3(0.0, 0.0, 2.45), Vector3(0.66, 0.1, 3.78), 0.008)
	span(painted_trim, Vector3(0.0, 2.1, 2.45), Vector3(0.7, 2.18, 3.78), 0.01)
	span(painted_trim, Vector3(0.0, 2.18, 2.48), Vector3(0.6, 2.24, 3.75), 0.012)

## the window, through the wall's 0.3 m: plaster splay, an oak sill, a frame with leaded bars, the room's sky behind
func _window(wall: String, uc: float) -> void:
	var f := frame(wall)
	var half := (WIN_U1 - WIN_U0) / 2.0
	var sill := SILL_V
	var head := HEAD_V
	var gw := -0.16
	var S := func(mat: Material, a: Vector3, b: Vector3, bevel: float) -> void:
		span(mat, f * a, f * b, bevel)
	for s in [-1.0, 1.0]:
		var us: float = uc + s * half
		S.call(sage, Vector3(us, sill, -0.3), Vector3(us + 0.001, head, gw), 0.0)
	S.call(sage, Vector3(uc - half, head - 0.001, -0.3), Vector3(uc + half, head + 0.001, gw), 0.0)
	# the sill: a thick oak board that stands out into the room
	S.call(wainscot, Vector3(uc - half - 0.1, sill - 0.05, 0.1), Vector3(uc + half + 0.1, sill, -0.3), 0.01)
	S.call(wainscot, Vector3(uc - half - 0.1, sill - 0.08, 0.1), Vector3(uc + half + 0.1, sill - 0.05, 0.02), 0.008)
	# the frame in the opening, a mullion and a transom
	S.call(painted_trim, Vector3(uc - half, sill, gw + 0.05), Vector3(uc - half + 0.05, head, gw - 0.05), 0.006)
	S.call(painted_trim, Vector3(uc + half - 0.05, sill, gw + 0.05), Vector3(uc + half, head, gw - 0.05), 0.006)
	S.call(painted_trim, Vector3(uc - half, head - 0.05, gw + 0.05), Vector3(uc + half, head, gw - 0.05), 0.006)
	S.call(painted_trim, Vector3(uc - half, sill, gw + 0.05), Vector3(uc + half, sill + 0.05, gw - 0.05), 0.006)
	S.call(painted_trim, Vector3(uc - 0.025, sill, gw + 0.04), Vector3(uc + 0.025, head, gw - 0.04), 0.006)
	var ty: float = sill + (head - sill) * 0.66
	S.call(painted_trim, Vector3(uc - half, ty - 0.025, gw + 0.04), Vector3(uc + half, ty + 0.025, gw - 0.04), 0.006)
	for lx in [[uc - half + 0.05, uc - 0.025], [uc + 0.025, uc + half - 0.05]]:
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
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(half * 2.0, head - sill)
	pane.mesh = q
	pane.name = "win_elenwe"
	root.add_child(pane)
	pane.transform = Transform3D(f.basis, f * Vector3(uc, (sill + head) / 2.0, gw - 0.01))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = room._window(pane)
	m.set_shader_parameter("uMirror", 1.0)
	m.set_shader_parameter("uSide", 0.0)
	m.set_shader_parameter("uSea", 0.0)
	m.set_shader_parameter("uForest", 1.0)
	m.set_shader_parameter("uRain", 0.35 if RainyDay.raining() else 0.12)
	m.set_shader_parameter("uT", Vector3(0.45, 0.0, 0.0))
	pane.material_override = m
	WindowSky.apply(m, hour(), RainyDay.raining())
	panes.append(m)      # the room's own mood and the castle clock drive its sky (wing.gd _mood_sky / _clock_sky): room._window listed it

## real wool in place of the flat discs
func _rugs() -> void:
	for k in ["n36", "n37", "n38", "n39", "n40"]:
		var n = room.nodes.get(k)
		if not n is MeshInstance3D:
			continue
		var old: Material = n.get_active_material(0)
		var tint := Color(0.7, 0.62, 0.52)
		if old is StandardMaterial3D:
			tint = (old as StandardMaterial3D).albedo_color
		n.material_override = Kit.pbr("wool_rug", tint, 1.4, 0.8, 0.0, 1.0)

## the wardrobe's wood: oak with its grain showing, painted a grey sage
func _wardrobe_paint() -> void:
	for k in ["n162", "n163", "n166", "n167"]:
		var n = room.nodes.get(k)
		if n is MeshInstance3D:
			n.material_override = painted if k in ["n162", "n166"] else painted_trim

## daylight through the window: a spotlight outside it that follows the castle clock and throws the mullions on the floor
func _daylight() -> void:
	var f := frame("n")
	var s := SpotLight3D.new()
	s.name = "window_day"
	root.add_child(s)
	s.position = f * Vector3((WIN_U0 + WIN_U1) / 2.0, 1.9, -1.2)
	s.look_at(room.to_global(f * Vector3((WIN_U0 + WIN_U1) / 2.0, 0.0, 2.6)), Vector3.UP)
	s.spot_range = 8.0
	s.spot_angle = 34.0
	s.spot_attenuation = 0.6
	s.shadow_enabled = true
	s.shadow_blur = 1.2
	s.light_energy = 0.0
	suns.append(s)

func _process(_delta: float) -> void:
	if root == null or panes.is_empty():
		return
	# the daylight spot follows whatever the window's sky shows (a mood such as morning names its own hour, otherwise the castle's clock)
	var day := float(panes[0].get_shader_parameter("uDay"))
	var gold := float(panes[0].get_shader_parameter("uGold"))
	for s in suns:
		s.light_energy = 3.2 * clampf(day + gold * 0.6, 0.0, 1.0) * (0.45 if RainyDay.raining() else 1.0)
		s.light_color = Color(1.0, 0.86, 0.68).lerp(Color(0.92, 0.95, 1.0), clampf(day * 1.4 - 0.2, 0.0, 1.0))
		s.visible = s.light_energy > 0.01
