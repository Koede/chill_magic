extends "res://scripts/small_dress.gd"
## The Scriptorium, with somebody working in it (29 Dec 2026). "Slanted desks under tall windows, inkwells in rows, and a
## hush so deep you can hear a nib scratch from the far end." It was a dark brown box, black at noon: three flat tables a
## long way from two small windows, a green carpet and most of the floor bare. The rune-carved boards and the coffered
## ceiling are the room's style and stay, in honey oak now. In it:
##   windows    two tall ones, stone-framed and leaded, from the seat up to the cornice, and the sun through them
##   desks      five writing slopes in two rows, a stool to each: a leaf on the slope at a different stage, a row of inkwells
##              along the top, a quill, a blotter, a reading candle that is lit from dusk
##   lines      two cords across the room with leaves pegged on them to dry, stirring a little
##   lectern    the great antiphoner open on its eagle-less stand, between the windows and the scrolls
##   nib        now and then a quill somewhere behind you writes two words by itself
## The leaves are drawn by scripts/godot/make_wall_pictures.py (leaves.jpg). `--noscriptdress` shows the old room.

const Weather := preload("res://scripts/weather.gd")
const CastleTime := preload("res://scripts/castle_time.gd")

const LONG := 11.7
const WIDE := 8.4
const HIGH := 4.6
const WINDOWS := [3.9, 8.45]
const DESKS := [[2.86, 3.08, 1], [5.85, 3.08, 0], [8.84, 3.08, 2], [2.5, 5.35, 6], [9.55, 5.35, 7]]      # x, z, which leaf lies on it
const INK_ROW := [Color("1e1a2a"), Color("8a2a22"), Color("24407e"), Color("2c6040"), Color("c89a38"), Color("3a2416")]
const LINE_Y := 2.86
const LAMPS := [3.0, 8.7]

var sunbeams: Array[SpotLight3D] = []
var fill: OmniLight3D
var clock := 0.0
var hung := []        # [the pegged leaf, phase]
var quills := []      # [node, its rest, its desk's frame]
var candles := []     # [flame, light or null]
var lamps: Array[OmniLight3D] = []
var busy := -1
var busy_t := 0.0
var next := 14.0
var scratch: AudioStreamPlayer3D

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noscriptdress"):
		return
	cfg = {"L": LONG, "W": WIDE, "H": HIGH, "seed": 1450, "dark_oak": Color("8a6a4c"), "lamp_scale": 0.8, "fill": 1.2, "lamp_colour": Color(1.0, 0.84, 0.64),
		"kill": [[1.9, 0.02, 2.3, 9.8, 1.3, 4.5], [5.0, -0.02, 4.0, 7.0, 0.1, 5.0],      # the three tables, their stools and what was on them, the runner and the papers
			[8.0, -0.02, 6.2, 9.2, 1.6, 7.2],      # the copy stand
			[1.9, -0.02, 7.75, 8.0, 0.8, 8.4],      # the window seats, half across the door that is not one
			[1.5, 0.85, 7.9, 9.9, 4.2, 8.5],      # curtains for windows that were somewhere else
			[1.0, 3.2, 3.5, 7.2, 4.6, 4.5],      # two lanterns off the middle
			[5.6, -0.02, 0.0, 8.4, 2.6, 0.5]]}      # a bookcase across half the door
	build_props_only(r)
	prop_materials()
	soften_lamps()
	open_rect(7.7, 6.0, 9.4, 7.5)      # where the copy stand stood
	var kit = room.style.kit if room.style != null else null
	if kit != null:      # honey oak, not black
		for part in ["wall", "ceil", "trim", "dado"]:
			var m = kit.mat(part)
			if m != null:
				m.set_shader_parameter("tint", Color(0.40, 0.275, 0.17) if part != "ceil" else Color(0.34, 0.235, 0.15))
	hide_old(["win", "curtain"], [])
	_boards()
	for i in WINDOWS.size():
		_tall_window(WINDOWS[i], i)
	for i in DESKS.size():
		_desk(i)
	_lines()
	_lectern()
	_cases()
	_hung_lamps()
	finish_props()
	_leaves_and_quills()
	_daylight_in()
	scratch = AudioStreamPlayer3D.new()
	scratch.stream = _nib_sound()
	scratch.bus = &"Effects"
	scratch.volume_db = -8.0
	scratch.unit_size = 2.5
	scratch.max_distance = 14.0
	root.add_child(scratch)
	_light_the_lamps.call_deferred()

# ------------------------------------------------------------------ the floor and the light

func _boards() -> void:
	var b := world(Kit.pbr("old_wood_floor", Color("e8cfa8"), 1.4, 0.9, 0.0, 0.7))
	ospan(b, Transform3D.IDENTITY, Vector3(0.0, -0.02, 0.0), Vector3(LONG, 0.004, WIDE), 0.0)
	var red := cloth_of("poly_wool_herringbone", Color("9a4638"), 0.5)
	var gold := cloth_of("linen", Color("d8b070"), 0.3)
	for q in [[Vector3(5.1, 0.0, 0.55), Vector3(6.6, 0.016, 1.75)]]:      # inside the door
		ospan(red, Transform3D.IDENTITY, q[0], q[1], 0.004)
		for s in [0, 1]:
			var z: float = q[0].z + 0.05 if s == 0 else q[1].z - 0.08
			ospan(gold, Transform3D.IDENTITY, Vector3(q[0].x + 0.05, 0.012, z), Vector3(q[1].x - 0.05, 0.0185, z + 0.03), 0.001)

func _tall_window(x: float, i: int) -> void:
	var f := on_wall("s", LONG - x)
	var half := 0.98
	var sill := 0.92
	var head := 3.98
	var d := 0.27
	var up: Material = upright.get(oak, oak)
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(half * 2.0, head - sill)
	glass.mesh = q
	glass.name = "win_script_%d" % i
	glass.transform = f * Transform3D(Basis.IDENTITY, Vector3(0.0, (sill + head) / 2.0, 0.1))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)
	var pane: ShaderMaterial = room._window(glass)
	for p in [["uMirror", 1.0], ["uSide", 0.0], ["uSea", 0.0], ["uForest", 1.0], ["uT", Vector3(0.45, 0.0, 0.0)]]:
		pane.set_shader_parameter(p[0], p[1])
	glass.material_override = pane
	WindowSky.apply(pane, hour(), RainyDay.raining())
	for s in [-1.0, 1.0]:      # the stone round it, in courses
		for k in 8:
			var y0 := sill + (head - sill) * k / 8.0
			ospan(stone, f, Vector3(s * half, y0 + 0.003, 0.0), Vector3(s * (half + (0.2 if k % 2 else 0.27)), y0 + (head - sill) / 8.0 - 0.003, d), 0.012)
	ospan(stone, f, Vector3(-half - 0.27, head, 0.0), Vector3(half + 0.27, head + 0.24, d + 0.02), 0.016)
	ospan(stone, f, Vector3(-0.17, head - 0.02, 0.0), Vector3(0.17, head + 0.28, d + 0.05), 0.016)
	for u in [-half / 3.0, half / 3.0]:      # two mullions, two transoms, leaded lights between
		ospan(stone, f, Vector3(u - 0.045, sill, 0.1), Vector3(u + 0.045, head, 0.19), 0.014)
	for y in [sill + 1.25, sill + 2.3]:
		ospan(stone, f, Vector3(-half, y - 0.045, 0.1), Vector3(half, y + 0.045, 0.185), 0.014)
	var lead := Kit.flat(Color("4a4c50"), 0.6, 0.2)
	for k in range(1, 12):
		var u := -half + k * half / 6.0
		if k % 4 != 0:
			ospan(lead, f, Vector3(u - 0.006, sill, 0.105), Vector3(u + 0.006, head, 0.118), 0.0)
	for k in range(1, 11):
		var y := sill + k * (head - sill) / 11.0
		ospan(lead, f, Vector3(-half, y - 0.006, 0.105), Vector3(half, y + 0.006, 0.118), 0.0)
	# a seat under it, its cushion and one pillow
	ospan(oak, f, Vector3(-half - 0.24, 0.0, 0.0), Vector3(half + 0.24, 0.42, 0.52), 0.01)
	for k in 4:
		var u := -half - 0.12 + (k + 0.5) * (2.0 * half + 0.24) / 4.0
		ospan(up, f, Vector3(u - 0.22, 0.08, 0.515), Vector3(u + 0.22, 0.35, 0.53), 0.006)
	ospan(oak_dark, f, Vector3(-half - 0.27, 0.42, 0.0), Vector3(half + 0.27, 0.46, 0.56), 0.012)
	ospan(stone, f, Vector3(-half - 0.27, sill - 0.1, 0.0), Vector3(half + 0.27, sill, d + 0.06), 0.014)
	osoft(velvet_of(Color("3f6a5c")), f, Vector3(0.0, 0.52, 0.29), Vector3(half * 2.0 + 0.3, 0.13, 0.48), 0.05, 0.02)
	var tilt := Transform3D(f.basis * Basis(Vector3(1, 0, 0), -0.3) * Basis(Vector3(0, 0, 1), 0.08), f * Vector3(half - 0.12, 0.74, 0.16))
	osoft(velvet_of(Color("b8783a") if i == 0 else Color("8a4a44")), tilt, Vector3.ZERO, Vector3(0.42, 0.36, 0.14), 0.06, 0.03)
	block_rect(x, WIDE - 0.26, half * 2.0 + 0.5, 0.4)

func _daylight_in() -> void:
	for x in WINDOWS:
		var s := SpotLight3D.new()
		s.name = "window_day"
		s.position = Vector3(x + 0.35, 3.7, WIDE - 0.3)
		root.add_child(s)
		s.look_at(room.to_global(Vector3(x - 0.9, 0.0, 3.4)), Vector3.UP)
		s.spot_range = 10.0
		s.spot_angle = 46.0
		s.spot_attenuation = 0.7
		s.shadow_enabled = true
		sunbeams.append(s)
	fill = OmniLight3D.new()
	fill.name = "window_fill"
	fill.position = Vector3(LONG / 2.0, 2.7, 6.3)
	fill.omni_range = 11.0
	fill.omni_attenuation = 0.7
	fill.shadow_enabled = false
	root.add_child(fill)
	_by_the_hour()

func _by_the_hour() -> void:
	var h := hour()
	var day := 0.0 if h < 6.0 or h > 19.0 else clampf(sin((h - 6.0) / 13.0 * PI) * 1.25, 0.0, 1.0)
	var wet := 0.45 if RainyDay.raining() else 1.0
	for s in sunbeams:
		s.light_energy = 6.0 * day * wet
		s.light_color = Color(1.0, 0.84, 0.64).lerp(Color(0.95, 0.96, 1.0), clampf(day * 1.4 - 0.2, 0.0, 1.0))
		s.visible = day > 0.01
	fill.light_energy = 1.0 * day * (0.8 if wet < 1.0 else 1.0)
	fill.light_color = Color(1.0, 0.93, 0.84)
	fill.visible = day > 0.01

func _hung_lamps() -> void:      # the room's two lamps, over the aisle, on chains
	for x in LAMPS:
		glass_lamp(Vector3(x, 2.95, 4.3), Color("ffd9a0"), HIGH - 0.35)

# ------------------------------------------------------------------ the desks

## a desk's frame: its foot in the middle, +z towards the one who sits at it (north, so that the light falls on the page)
func _at(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3(DESKS[i][0], 0.0, DESKS[i][1]))

## the writing slope: a frame lying in it, +y up the page, +z out of it
func _slope(i: int) -> Transform3D:
	return _at(i) * Transform3D(Basis(Vector3(1, 0, 0), -PI / 2.0 + 0.36), Vector3(0.0, 0.96, 0.06))

func _desk(i: int) -> void:
	var f := _at(i)
	var up: Material = upright.get(oak, oak)
	for s in [-1.0, 1.0]:      # two shaped ends, a stretcher, a foot rail polished by feet
		ospan(up, f, Vector3(s * 0.6, 0.06, -0.26), Vector3(s * 0.65, 0.86, 0.26), 0.01)
		ospan(oak_dark, f, Vector3(s * 0.585, 0.0, -0.34), Vector3(s * 0.665, 0.07, 0.36), 0.014)
		for k in 2:      # its slanting cheek
			obeam(oak_dark, f, Vector3(s * 0.625, 0.84, 0.36), Vector3(s * 0.625, 1.1, -0.3), 0.055, 0.05)
	ospan(oak_dark, f, Vector3(-0.6, 0.5, -0.2), Vector3(0.6, 0.6, -0.17), 0.008)
	orod(oak, f, Vector3(-0.6, 0.17, 0.24), Vector3(0.6, 0.17, 0.24), 0.02, 10)
	var sl := _slope(i)
	ospan(oak, sl, Vector3(-0.72, -0.36, -0.035), Vector3(0.72, 0.32, 0.0), 0.008)
	ospan(oak_dark, sl, Vector3(-0.72, -0.385, -0.035), Vector3(0.72, -0.355, 0.028), 0.006)      # the ledge that stops the page
	ospan(oak, f, Vector3(-0.74, 1.075, -0.47), Vector3(0.74, 1.105, -0.26), 0.008)      # the shelf along the top
	ospan(oak_dark, f, Vector3(-0.74, 1.105, -0.485), Vector3(0.74, 1.15, -0.465), 0.004)
	for k in 6:      # inkwells in a row
		var c := Vector3(-0.52 + k * 0.115, 1.105, -0.37)
		oturn(glass_of(Color("cfe0dc")), f, PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.034), Vector2(0.018, 0.046), Vector2(0.02, 0.056), Vector2(0, 0.056)]), c, 14)
		oturn(Kit.flat(INK_ROW[k], 0.2), f, PackedVector2Array([Vector2(0, 0.003), Vector2(0.028, 0.003), Vector2(0.03, 0.028 - 0.003 * (k % 3)), Vector2(0, 0.028 - 0.003 * (k % 3))]), c, 12)
	var st := _candle_at(i)      # the candle in its pan
	turned(brass, PackedVector2Array([Vector2(0, 0), Vector2(0.058, 0), Vector2(0.066, 0.012), Vector2(0.02, 0.014), Vector2(0.018, 0.034), Vector2(0, 0.034)]), st, 18)
	var fl := candle(st + Vector3(0, 0.03, 0), 0.09 + 0.02 * (i % 3), 0.013)
	var li: OmniLight3D = glow(st + Vector3(0, 0.24, 0.05), Color(1.0, 0.72, 0.4), 0.45, 2.4) if i == 1 else null      # (the others: _light_the_lamps)
	candles.append([fl, li])
	osoft(cloth_of("linen", Color("e6d8c0"), 0.2), sl, Vector3(0.56, -0.2, 0.012), Vector3(0.16, 0.2, 0.02), 0.008, 0.004)      # a pen wiper
	for k in 2:      # loose sheets pushed to the top of the slope
		ospan(paper_m, sl * Transform3D(Basis(Vector3(0, 0, 1), 0.12 - 0.3 * k), Vector3(-0.46 + 0.03 * k, 0.1, 0.0)), Vector3(-0.1, -0.14, 0.001 + 0.002 * k), Vector3(0.1, 0.14, 0.0025 + 0.002 * k), 0.0)
	var cushions := [Color("8a4a44"), Color("3f6a5c"), Color("b8783a"), Color("4a5a8a"), Color("7a5a7a")]
	stool(f * Transform3D(Basis(Vector3.UP, 0.3 * (i - 2)), Vector3(0.05 * (i % 3 - 1), 0.0, 0.72)), 0.6, 0.18, oak, cushions[i])
	block_rect(DESKS[i][0], DESKS[i][1], 1.36, 0.66)
	block_rect(DESKS[i][0] - 0.05 * (i % 3 - 1), DESKS[i][1] - 0.72, 0.16, 0.12)      # and its stool

func _leaf_paper() -> StandardMaterial3D:      # (parchment, not bright paper: the sun falls full on it)
	var m := picture("leaves")
	m.albedo_color = Color(0.72, 0.69, 0.64)
	return m

func _uv(k: int) -> Rect2:
	return Rect2((k % 4) / 4.0, (k / 4) / 2.0, 0.25, 0.5)

func _leaves_and_quills() -> void:
	for i in DESKS.size():
		var n := own_node("desk_leaf_%d" % i, func() -> void:
			sheet(_leaf_paper(), _slope(i) * Transform3D(Basis(Vector3(0, 0, 1), 0.03 * (i - 2)), Vector3(0.02, -0.03, 0.005)), 0.42, 0.588, _uv(DESKS[i][2]), 0.012))
		n.name = "desk_leaf_%d" % i
		var qn := Node3D.new()
		qn.name = "quill_%d" % i
		root.add_child(qn)
		var was := root
		root = qn
		_quill()
		flush()
		root = was
		var rest: Transform3D = _slope(i) * Transform3D(Basis(Vector3(0, 0, 1), -1.1) * Basis(Vector3(1, 0, 0), PI / 2.0 - 0.06), Vector3(0.36, -0.12, 0.012))
		qn.transform = rest
		quills.append([qn, rest, _slope(i)])

## a goose quill standing on its nib at the origin, leaning nowhere
func _quill() -> void:
	var barrel := Kit.flat(Color("eadfc2"), 0.4)
	var vane: Material = drawn_feather()
	rod(barrel, Vector3.ZERO, Vector3(0.0, 0.1, 0.0), 0.0028, 6)
	rod(barrel, Vector3(0.0, 0.1, 0.0), Vector3(0.012, 0.27, 0.0), 0.0018, 5)
	rod(Kit.flat(Color("241a14"), 0.4), Vector3.ZERO, Vector3(0.0, 0.012, 0.0), 0.0022, 6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for s in [-1.0, 1.0]:
		for i in n:
			var a := i / float(n)
			var b := (i + 1.0) / n
			var spine := func(u: float) -> Vector3: return Vector3(0.012 * u * u, 0.09 + 0.18 * u, 0.0)
			var wide := func(u: float) -> float: return (0.021 if s > 0 else 0.012) * sin(PI * clampf(pow(u, 0.7) * 0.96 + 0.03, 0.0, 1.0))
			var p := [spine.call(a), spine.call(b), spine.call(b) + Vector3(s * wide.call(b), 0.014, 0.004), spine.call(a) + Vector3(s * wide.call(a), 0.014, 0.004)]
			for q in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(p[q])
	add(vane, st.commit(), Transform3D.IDENTITY)

var _feather: StandardMaterial3D
func drawn_feather() -> StandardMaterial3D:
	if _feather == null:
		_feather = Kit.flat(Color("f4efe2"), 0.9).duplicate()
		_feather.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _feather

# ------------------------------------------------------------------ what hangs, and what stands

func _lines() -> void:
	var hemp := Kit.flat(Color("a08a64"), 0.95)
	var pegs := [Color("c9a878"), Color("b89060")]
	for l in 2:      # wall to wall, east and west of the door that is not one, over the desks and not over the aisle
		var z: float = [2.35, 5.85][l]
		var x0 := 0.1
		var x1 := LONG - 0.1
		var pts := []
		for i in 25:
			var u := i / 24.0
			pts.append(Vector3(lerpf(x0, x1, u), LINE_Y - 0.16 * sin(PI * u), z))
		cord(hemp, pts, 0.004, 5)
		for e in [x0, x1]:      # a brass hook at each end of it
			var w := signf(e - 1.0)
			rod(brass, Vector3(e + w * 0.1, LINE_Y + 0.02, z), Vector3(e, LINE_Y + 0.02, z), 0.007, 8)
			ring(brass, Vector3(e, LINE_Y, z), 0.02, 0.005, Basis(Vector3(1, 0, 0), PI / 2.0), 14)
		var x := x0 + (1.3 if l == 0 else 0.7)
		var k := l * 3
		while x < x1 - 0.6:
			if absf(x - LONG / 2.0) > 0.75 and rng.randf() < 0.82:      # (a clear way in from the door, and to the plaster)
				var y := LINE_Y - 0.16 * sin(PI * (x - x0) / (x1 - x0))
				var at_ := Vector3(x, y, z)
				var leaf := (k * 5 + l) % 8
				var n := own_node("drying_%d_%d" % [l, k], func() -> void:
					sheet(_leaf_paper(), Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.03, 0.03)), Vector3(0.0, -0.235, 0.0)), 0.34, 0.476, _uv(leaf), 0.02)
					for s in [-1.0, 1.0]:
						box(Kit.flat(pegs[k % 2], 0.8), Vector3(0.013, 0.07, 0.016), Vector3(s * 0.12, -0.012, 0.0), 0.003))
				n.position = at_
				n.rotation.y = PI if (k + l) % 2 else 0.0
				hung.append([n, rng.randf() * TAU])
			k += 1
			x += rng.randf_range(0.5, 0.74)

## the great book, open, on a stand of its own by the scrolls
func _lectern() -> void:
	var f := spot(10.35, 2.2, -PI / 2.0 - 0.35)
	oturn(oak, f, PackedVector2Array([Vector2(0, 0), Vector2(0.3, 0), Vector2(0.3, 0.05), Vector2(0.2, 0.09), Vector2(0.075, 0.16), Vector2(0.05, 0.3), Vector2(0.085, 0.42), Vector2(0.05, 0.55), Vector2(0.045, 0.85), Vector2(0.09, 0.98), Vector2(0.0, 1.0)]), Vector3.ZERO, 24)
	var top := f * Transform3D(Basis(Vector3(1, 0, 0), -PI / 2.0 + 0.62), Vector3(0.0, 1.12, 0.0))
	ospan(oak_dark, top, Vector3(-0.5, -0.36, -0.04), Vector3(0.5, 0.34, 0.0), 0.012)
	ospan(oak_dark, top, Vector3(-0.5, -0.38, 0.0), Vector3(0.5, -0.345, 0.05), 0.008)
	ospan(cover_of(Color("6a2a24"), true), top, Vector3(-0.47, -0.335, 0.002), Vector3(0.47, 0.32, 0.016), 0.004)
	for s in [-1.0, 1.0]:
		ospan(paper_m, top, Vector3(s * 0.012, -0.32, 0.016), Vector3(s * 0.45, 0.305, 0.05), 0.008)
		sheet(_leaf_paper(), top * Transform3D(Basis.IDENTITY, Vector3(s * 0.231, -0.0075, 0.0515)), 0.42, 0.588, _uv(4 if s < 0 else 5))
	ospan(cloth_of("linen", Color("a83a30"), 0.2), top, Vector3(-0.008, -0.44, 0.05), Vector3(0.008, 0.3, 0.053), 0.0)      # the ribbon
	block_rect(10.35, 2.2, 0.6, 0.6)

func _cases() -> void:
	var f := on_wall("n", 8.1)
	var tops: Array = bookcase(f, 2.3, 0.34, 2.5, 6, oak)
	for i in tops.size():
		books(f, -1.1, 1.1, tops[i], 0.33, 70 + i, 0.33, 0.26, [Color("7a2c26"), Color("2f5a48"), Color("34507a"), Color("8a6434"), Color("5a3f66"), Color("a0743a")])
	block_rect(8.1, 0.17, 2.3, 0.34)

# ------------------------------------------------------------------ life

func _process(delta: float) -> void:
	if root == null:
		return
	super(delta)
	clock += delta
	_by_the_hour()
	var h := hour()
	var lit := h > 16.5 or h < 8.0
	var late := CastleTime.within(h, 23.5, 6.5)
	for i in candles.size():
		var c: Array = candles[i]
		c[0].visible = lit and (not late or i == 1)
		if c[1] != null:
			c[1].visible = c[0].visible
	var burn := 0.0
	for l in lamps:
		burn = maxf(burn, clampf(l.light_energy / 0.6, 0.0, 1.0) if l.visible else 0.0)
	for g in glasses:      # the glass is dark when its lamp is out
		g.emission_energy_multiplier = 0.05 + 1.45 * burn
	for e in hung:
		e[0].rotation.x = 0.045 * sin(clock * 0.8 + e[1]) + 0.02 * sin(clock * 2.1 + e[1] * 2.0)
	_write(delta)

## now and then a quill gets up, writes two words where its copyist left off, and lies down again. Not while you look at it
## from close by: it is shy
func _write(delta: float) -> void:
	next -= delta
	var cam := room.get_viewport().get_camera_3d()
	if busy < 0:
		if next <= 0.0 and cam != null:
			next = randf_range(18.0, 40.0)
			var i := randi() % quills.size()
			if quills[i][0].global_position.distance_to(cam.global_position) > 1.7:
				busy = i
				busy_t = 0.0
				_nib(i)
		return
	busy_t += delta
	var q: Array = quills[busy]
	var up := smoothstep(0.0, 0.7, busy_t) * (1.0 - smoothstep(5.2, 6.0, busy_t))
	var u := clampf((busy_t - 0.7) / 4.4, 0.0, 1.0)
	var pen: Transform3D = q[2] * Transform3D(Basis(Vector3(0, 0, 1), -0.35) * Basis(Vector3(1, 0, 0), PI / 2.0 - 0.5), Vector3(-0.13 + 0.26 * u, -0.05 + 0.006 * sin(busy_t * 19.0) * up, 0.014 + 0.004 * maxf(0.0, sin(busy_t * 9.0))))
	q[0].transform = q[1].interpolate_with(pen, up)
	if busy_t >= 6.0:
		q[0].transform = q[1]
		busy = -1

func _nib(i: int) -> void:
	scratch.position = Vector3(DESKS[i][0], 1.0, DESKS[i][1])
	scratch.play()

## a nib on parchment: 4.4 seconds of short dry strokes, two words with a breath between them. Drawn, not recorded
func _nib_sound() -> AudioStreamWAV:
	const RATE := 22050
	var r := RandomNumberGenerator.new()
	r.seed = 1450
	var n := int(5.2 * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var low := 0.0
	var lower := 0.0
	var t0 := 0.72      # (it is up by then)
	var long := 0.1
	var hard := 0.6
	for i in n:
		var t := float(i) / RATE
		if t > t0 + long:      # the next stroke
			t0 = t + r.randf_range(0.02, 0.07)
			if t > 2.7 and t < 2.8:
				t0 += 0.5      # and dips its nib
			long = r.randf_range(0.05, 0.16)
			hard = r.randf_range(0.35, 1.0)
		var u := (t - t0) / long
		var level := hard * sin(PI * clampf(u, 0.0, 1.0)) if t < 5.0 else 0.0
		var hiss := r.randf_range(-1.0, 1.0)
		low = lerpf(low, hiss, 0.62)      # between about 1 and 5 kHz
		lower = lerpf(lower, low, 0.22)
		data.encode_s16(i * 2, int(clampf((low - lower) * level * (0.75 + 0.25 * sin(t * 1900.0)), -1.0, 1.0) * 22000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

## the lights of the lanterns and candles that went belong to the new ones now: two to the glass lamps, four to the desks
func _light_the_lamps() -> void:
	var to := {Vector2(2.2, 4.0): [0, -1], Vector2(6.8, 3.9): [1, -1], Vector2(2.31, 2.66): [-1, 0], Vector2(8.29, 2.66): [-1, 2],
		Vector2(5.3, 2.66): [-1, 4], Vector2(2.45, 8.1): [-1, 3]}
	for l: OmniLight3D in room.find_children("*", "OmniLight3D", true, false):
		var p: Vector3 = room.to_local(l.global_position)
		for was in to:
			if was.distance_to(Vector2(p.x, p.z)) > 0.12 or root.is_ancestor_of(l):
				continue
			var lamp: int = to[was][0]
			var desk: int = to[was][1]
			if lamp >= 0:
				l.global_position = room.to_global(Vector3(LAMPS[lamp], 2.72, 4.3))
				lamps.append(l)
			else:
				l.global_position = room.to_global(_candle_at(desk) + Vector3(0, 0.24, 0.05))
				candles[desk][1] = l
			break

func _candle_at(i: int) -> Vector3:
	return _at(i) * Vector3(0.45, 1.105, -0.37)

func check(c) -> void:
	c.ok("five desks, a leaf and a quill on each", quills.size() == 5)
	c.ok("leaves hang on the lines to dry", hung.size() >= 12, hung.size())
	var h := hour()
	Weather.set_hour(room, 13.0)
	await c.wait(0.3)
	c.ok("by day the sun comes in at the tall windows", sunbeams[0].visible and sunbeams[0].light_energy > 3.0 and not candles[0][0].visible)
	next = 0.0
	busy = -1
	busy = 3
	busy_t = 1.5
	await c.wait(0.3)
	c.ok("a quill gets up and writes", quills[3][0].transform.origin.distance_to(quills[3][1].origin) > 0.03)
	busy_t = 6.0
	await c.wait(0.2)
	c.ok("and lies down again", quills[3][0].transform.is_equal_approx(quills[3][1]))
	Weather.set_hour(room, 21.0)
	await c.wait(0.3)
	c.ok("a nib can be heard", scratch.stream != null and scratch.stream.get_length() > 4.0)
	c.ok("the lights hang where the lamps do", lamps.size() == 2 and candles.all(func(e): return e[1] != null), [lamps.size(), candles.map(func(e): return e[1] != null)])
	c.ok("and by night the candles", candles[0][0].visible and not sunbeams[0].visible)
	Weather.set_hour(room, h)
