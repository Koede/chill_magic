extends "res://scripts/shell_props.gd"
## The Ringers' Nook, made as it is told (29 Dec 2026): "a hammock slung between the beams, a crate with a kettle on it". The
## brick walls, the iron grating and the wheels under the ceiling are the clockwork style's; in them stood a red box for the
## hammock, two bare sticks and a brown cube. Now:
##   hammock   striped canvas gathered on its cords, slung from iron rings between two oak posts tied back to the walls with
##             arms and braces; a pillow at one end, a wool blanket over the other; it sways a little, as it says it does
##   crate     a slatted bell-founder's crate with its lid for a table: the kettle on a spirit burner, two mugs, a candle
##   roster    nine names in one hand, and "Small Tom" after each of them in nine others, pinned over the crate
##   walls     the practice handbells on their shelf in order of size; a spare bell rope coiled on a peg, its sally showing
##   floor     somebody's boots under the hammock, and the stool you sit on to wait for the kettle
## The crate stands a hand nearer the corner than the old cube, clear of the door; the floor it left is walkable again.
## `--nonookdress` shows the old room.

const Props := preload("res://scripts/stair_props.gd")
const RING_Y := 1.46
const POST_W := 0.5
const POST_E := 3.1
const HAM_Z := 1.0
const NAMES := ["Wat Pellow", "Nan Furlong", "Old Jory", "Bess Quill", "Hob Tansy", "Dilly Marsh", "Ned Copper", "Isolde Finch", "Tam Oakapple"]

var hammock: Node3D
var names_up := 0
var push := 0.0

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nonookdress"):
		return
	cfg = {"L": 3.6, "W": 3.0, "H": 2.6, "seed": 509, "lamp_scale": 0.62, "fill": 0.9}
	build_props_only(r)
	prop_materials()
	hide_nodes(["prop_hammock", "prop_hammock_post_w", "prop_hammock_post_e", "prop_kettle_crate"])
	_open(1.21, 1.9, 1.6, 2.7)      # where the old cube's edge was
	_posts()
	hammock = own_node("nook_hammock", _hammock)
	for c in hammock.find_children("*", "GeometryInstance3D", true, false):      # it is always stirring: no shadow to draw again each frame
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hammock.position = Vector3(0.0, RING_Y, HAM_Z)
	for c in hammock.get_children():
		c.position = -hammock.position
	_crate(Vector3(0.6, 0.0, 2.45))
	stool(spot(0.42, 1.74), 0.45, 0.16, oak)
	block_rect(0.42, 1.74, 0.32, 0.32)
	_roster()
	_handbells()
	_rope_coil()
	_boots()
	finish_props()

## floor given back to walk on where something that stood there has gone
func _open(x0: float, z0: float, x1: float, z1: float) -> void:
	var g: Dictionary = room.data.grid
	var arr: PackedByteArray = str(g.levels[0].cells).to_utf8_buffer()
	for j in int(g.nz):
		for i in int(g.nx):
			var p := Vector2(g.x0 + i * float(g.cell), g.z0 + j * float(g.cell))
			if p.x >= x0 and p.x <= x1 and p.y >= z0 and p.y <= z1:
				arr[j * int(g.nx) + i] = 49
	g.levels[0].cells = arr.get_string_from_utf8()

# ---------------------------------------------------------------- the hammock

## two oak posts on the floor's boards, each held to its own wall by an arm and a brace, an iron ring through the head
func _posts() -> void:
	for s in [-1.0, 1.0]:
		var x: float = POST_W if s < 0.0 else POST_E
		var wall_x: float = 0.0 if s < 0.0 else L
		box(oak, Vector3(0.11, 1.98, 0.11), Vector3(x, 0.99, HAM_Z), 0.014)
		box(oak_dark, Vector3(0.17, 0.09, 0.17), Vector3(x, 0.045, HAM_Z), 0.01)
		turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.07, 0.02), Vector2(0.03, 0.05), Vector2(0.0, 0.055)]), Vector3(x, 1.98, HAM_Z), 16)
		beam(oak, Vector3(wall_x, 1.86, HAM_Z), Vector3(x, 1.86, HAM_Z), 0.075, 0.01, 0.1)
		beam(oak, Vector3(wall_x + s * -0.02, 1.44, HAM_Z), Vector3(x - s * -0.02, 1.8, HAM_Z), 0.05, 0.008, 0.065)
		box(iron, Vector3(0.016, 0.62, 0.13), Vector3(wall_x - s * 0.008, 1.66, HAM_Z), 0.003)      # the plate the arm is bolted to
		for y in [1.4, 1.95]:
			turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.012, 0.01), Vector2(0.0, 0.014)]), Vector3(wall_x - s * 0.014, y, HAM_Z), 8, Basis(Vector3(0, 0, 1), s * PI / 2.0))
		rod(iron, Vector3(x + s * 0.075, RING_Y, HAM_Z), Vector3(x - s * 0.085, RING_Y, HAM_Z), 0.009, 8)      # the bolt through, its nut, its eye
		box(iron, Vector3(0.014, 0.04, 0.04), Vector3(x + s * 0.062, RING_Y, HAM_Z), 0.003)
		ring(iron, Vector3(x - s * 0.1, RING_Y, HAM_Z), 0.026, 0.006, Basis(Vector3(1, 0, 0), PI / 2.0), 18)

const CLOTH_W := 0.94      # the canvas's ends (x)
const CLOTH_E := 2.66

## the canvas: u along it (0 west .. 1 east), v across it (-1 .. 1, past 1 for what hangs over its edge)
func _cloth_at(u: float, v: float, lift := 0.0) -> Vector3:
	var e := 2.0 * u - 1.0
	var half := 0.17 + 0.21 * pow(maxf(sin(PI * u), 0.0), 0.6)
	var y := 0.6 + 0.5 * e * e
	var a := clampf(v, -1.0, 1.0)
	y += 0.15 * a * a * (0.45 + 0.55 * sin(PI * u))
	y += 0.016 * cos(a * 5.0 * PI) * e * e * e * e      # gathered at the ends
	var over := absf(v) - 1.0
	var z := a * half
	if over > 0.0:
		y -= over * half * 0.96
		z += signf(v) * 0.012 * minf(over * 8.0, 1.0)
	if lift > 0.0:      # what lies on the canvas goes round the bolt rope on its edge
		z += signf(v) * 0.018 * smoothstep(0.75, 1.0, absf(v))
	return Vector3(lerpf(CLOTH_W, CLOTH_E, u), y + lift, HAM_Z + z)

func _hammock() -> void:
	var cream := cloth_of("linen", Color("eadfc4"), 0.4)
	var blue := cloth_of("linen", Color("4f6f8c"), 0.4)
	var n := 11
	for s in n:      # the stripes run its length
		var grid := []
		for j in 25:
			var row := []
			for i in 3:
				row.append(_cloth_at(j / 24.0, lerpf(-1.0, 1.0, (s + i / 2.0) / n)))
			grid.append(row)
		_grid_mesh(blue if s % 2 == 1 else cream, grid, 2, 24)
	var hemp := cloth_of("linen", Color("c8b488"), 0.1)
	for sv in [-1.0, 1.0]:      # the bolt ropes sewn down its edges
		var pts := []
		for j in 17:
			pts.append(_cloth_at(j / 16.0, sv))
		cord(hemp, pts, 0.009, 6)
	for end in 2:      # the clews: nine cords from each hem drawn to the ring
		var eye := Vector3(POST_W + 0.12 if end == 0 else POST_E - 0.12, RING_Y - 0.01, HAM_Z)
		var hem := []
		for k in 9:
			var p := _cloth_at(float(end), lerpf(-1.0, 1.0, k / 8.0))
			hem.append(p)
			rod(hemp, p, eye, 0.0042, 5)
		cord(hemp, hem, 0.011, 6)
		add(hemp, soft_mesh(Vector3(0.035, 0.05, 0.035), 0.012), Transform3D(Basis.IDENTITY, eye + Vector3(0.01 if end == 0 else -0.01, -0.01, 0.0)))
	# the blanket over the east end, thrown, its edge turned back; and the pillow
	var wool := cloth_of("wool_rug", Color("a8483a"), 0.35)
	var edge := cloth_of("wool_rug", Color("e2cfa4"), 0.35)
	for part in [[0.52, 0.9, wool], [0.485, 0.52, edge]]:
		var grid := []
		for j in 13:
			var u := lerpf(part[0], part[1], j / 12.0)
			var row := []
			for i in 23:
				var v := lerpf(-1.62, 1.86, i / 22.0)
				row.append(_cloth_at(u + 0.03 * sin(v * 2.1), v, 0.014 + 0.012 * smoothstep(0.75, 1.0, absf(v)) + 0.007 * sin(u * 40.0 + v * 3.0)) + Vector3(0.0, 0.0, 0.012 * sin(u * 34.0) * maxf(absf(v) - 1.0, 0.0) * 2.0))
			grid.append(row)
		_grid_mesh(part[2], grid, 22, 12)
	var at_ := _cloth_at(0.17, 0.0, 0.085)
	add(cloth_of("linen", Color("f2ead8"), 0.4), cushion_mesh(0.34, 0.46, 0.13), Transform3D(Basis(Vector3(0, 0, 1), -0.42), at_))

# ---------------------------------------------------------------- the crate and what is on it

## a slatted packing crate, its lid the table top: battens at the corners, slats with the dark between them
func _crate(c: Vector3) -> void:
	var w := 0.78
	var d := 0.56
	var h := 0.55
	var f := Transform3D(Basis.IDENTITY, c)
	obox(iron_dark(), f, Vector3(0, h / 2.0 - 0.02, 0), Vector3(w - 0.06, h - 0.08, d - 0.06), 0.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			obox(pine_m, f, Vector3(sx * (w / 2.0 - 0.03), h / 2.0 - 0.012, sz * (d / 2.0 - 0.03)), Vector3(0.05, h - 0.026, 0.05), 0.004)
	for k in 4:
		var y := 0.075 + k * 0.125
		for s in [-1.0, 1.0]:
			obox(pine_m, f, Vector3(0, y, s * (d / 2.0 + 0.001)), Vector3(w, 0.098, 0.016), 0.004)
			obox(pine_m, f, Vector3(s * (w / 2.0 + 0.001), y, 0), Vector3(0.016, 0.098, d - 0.02), 0.004)
	for k in 5:
		obox(pine_m, f, Vector3(0, h - 0.011, -d / 2.0 + (k + 0.5) * d / 5.0), Vector3(w + 0.03, 0.022, d / 5.0 - 0.004), 0.004)
	_label("AMBROSE & CO.  BELL FOUNDERS", f * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(w / 2.0 + 0.011, 0.325, 0.0)), 42, 0.0007, Color(0.2, 0.12, 0.08, 0.85), "IMFellEnglish-Regular")
	block_rect(c.x, c.z, w, d)
	# the spirit burner: a brass well with its flame, a trivet of three legs, the copper kettle on it
	var b := c + Vector3(-0.17, h, -0.05)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.052, 0.008), Vector2(0.038, 0.018), Vector2(0.04, 0.034), Vector2(0.018, 0.042), Vector2(0.014, 0.05), Vector2(0.0, 0.05)]), b, 20)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var out := Vector3(cos(a), 0.0, sin(a))
		rod(iron, b + out * 0.098, b + out * 0.082 + Vector3(0, 0.1, 0), 0.005, 6)
		rod(iron, b + out * 0.085 + Vector3(0, 0.1, 0), b + Vector3(0, 0.1, 0), 0.004, 6)
	ring(iron, b + Vector3(0, 0.1, 0), 0.084, 0.005, Basis.IDENTITY, 24)
	var fl := MeshInstance3D.new()
	fl.name = "burner_flame"
	fl.mesh = flame_mesh()
	var blue := flame.duplicate() as StandardMaterial3D
	blue.emission = Color(0.42, 0.6, 1.0)
	blue.emission_energy_multiplier = 3.0
	fl.material_override = blue
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.position = b + Vector3(0, 0.05, 0)
	root.add_child(fl)
	flames.append([fl, 0.7])
	for e in [["kettle_copper", b + Vector3(0, 0.106, 0), 0.7], ["cocoa_mug", c + Vector3(0.1, h, 0.12), 2.4], ["cocoa_mug", c + Vector3(0.235, h, 0.02), 0.5]]:
		var p := Props.prop(root, e[0], e[1], e[2])
		if p != null:
			var parts := []
			walk_all(p, parts)
			for m in parts:      # (too small for the lamp's shadow to tell)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a candle in a brass dish, and the light of it
	var d_ := c + Vector3(0.27, h, -0.17)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.058, 0.014), Vector2(0.054, 0.014), Vector2(0.042, 0.005), Vector2(0.018, 0.005), Vector2(0.018, 0.022), Vector2(0.0, 0.022)]), d_, 20)
	add(brass, torus_mesh(0.016, 0.0035, 14), Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), d_ + Vector3(0.068, 0.014, 0.0)))
	flames.append([candle(d_ + Vector3(0, 0.02, 0), 0.085, 0.014), 0.2])
	var l := OmniLight3D.new()
	l.name = "nook_candle"
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 0.45
	l.omni_range = 2.2
	l.shadow_enabled = false
	l.position = d_ + Vector3(0.02, 0.2, 0.02)
	root.add_child(l)

func _label(text: String, xf: Transform3D, size: int, px: float, c: Color, font := "Caveat-Variable") -> void:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://art/fonts/%s.ttf" % font)
	l.font_size = size
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.line_spacing = 0.0
	l.shaded = true
	l.double_sided = false
	l.transform = xf
	l.name = "nook_words"
	root.add_child(l)

# ---------------------------------------------------------------- the walls

## the roster over the crate
func _roster() -> void:
	var f := Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3(0, 0, 1), 0.02), Vector3(0.012, 1.4, 2.42))
	ospan(oak_dark, f, Vector3(-0.27, -0.31, -0.012), Vector3(0.27, 0.31, 0.004), 0.004)
	ospan(paper_m, f, Vector3(-0.23, -0.27, 0.004), Vector3(0.23, 0.27, 0.007), 0.001)
	for s in [-1.0, 1.0]:
		for v in [-0.25, 0.25]:
			oturn(brass, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.007, 0.0), Vector2(0.005, 0.005), Vector2(0.0, 0.007)]), Vector3(s * 0.205, v, 0.006), 8, Basis(Vector3(1, 0, 0), PI / 2.0))
	var ink := Color(0.16, 0.11, 0.1)
	_label("Ringers", f * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.215, 0.009)), 60, 0.00085, ink, "IMFellEnglish-Regular")
	var hands := [Color(0.16, 0.11, 0.1), Color(0.18, 0.2, 0.42), Color(0.4, 0.14, 0.1), Color(0.14, 0.26, 0.18)]
	_label("\n".join(NAMES), f * Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.15 - 4.0 * 0.046, 0.009)), 46, 0.0008, ink)
	for k in NAMES.size():
		var y := 0.15 - k * 0.046
		var r := f * Transform3D(Basis(Vector3(0, 0, 1), rng.randf_range(-0.09, 0.09)), Vector3(0.115 + rng.randf_range(-0.012, 0.012), y, 0.009))
		_label("Small Tom", r, rng.randi_range(36, 52), 0.0008, hands[(k * 3) % 4], ["Caveat-Variable", "IMFellEnglish-Regular", "EBGaramond-Italic-Variable"][k % 3])
		names_up += 1

## six handbells on a shelf, a leather loop to each, the biggest nearest the pillow
func _handbells() -> void:
	wall_shelf("n", 1.66, 2.9, 1.5, 0.17)
	var leather := Kit.pbr("book_leather", Color("7a4a30"), 0.25, 0.7, 0.0, 0.6)
	var x := 1.78
	for k in 6:
		var s := lerpf(1.0, 0.56, k / 5.0)
		var c := Vector3(x, 1.5, 0.09)
		turned(brass, PackedVector2Array([Vector2(0.066, 0.0), Vector2(0.072, 0.002), Vector2(0.066, 0.02), Vector2(0.05, 0.05), Vector2(0.043, 0.085), Vector2(0.034, 0.105), Vector2(0.012, 0.115), Vector2(0.01, 0.13), Vector2(0.0, 0.13)].map(func(q): return q * s)), c, 24)
		ring(brass, c + Vector3(0, 0.024 * s, 0), 0.0655 * s, 0.0025, Basis.IDENTITY, 24)
		var loop := []
		for i in 11:
			var a := PI * i / 10.0
			loop.append(c + Vector3(cos(a) * 0.026 * s * (1.0 + 0.35 * sin(a)), (0.125 + 0.1 * sin(a)) * s, 0.0))
		rib(leather, loop, 0.022 * s, 0.005, 0.001)
		x += 0.2 * lerpf(1.0, 0.8, k / 5.0)

## a peg by the stool with a spare bell rope coiled on it, its striped sally hanging
func _rope_coil() -> void:
	var f := on_wall("w", u_of("w", 1.72))
	ospan(oak_dark, f, Vector3(-0.2, 1.6, 0.0), Vector3(0.2, 1.7, 0.022), 0.006)
	for s in [-1.0, 1.0]:
		oturn(oak, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.011, 0.06), Vector2(0.018, 0.075), Vector2(0.012, 0.09), Vector2(0.0, 0.092)]), Vector3(s * 0.12, 1.65, 0.02), 12, Basis(Vector3(1, 0, 0), PI / 2.0 - 0.15))
	var hemp := cloth_of("linen", Color("c8b488"), 0.1)
	for k in 5:
		var pts := []
		var tall := 0.17 + 0.008 * k
		for i in 25:
			var a := TAU * i / 24.0
			pts.append(f * Vector3(-0.12 + sin(a) * (0.1 + 0.004 * k), 1.665 - tall + cos(a) * tall, 0.036 + 0.009 * k + 0.004 * sin(a * 2.0 + k)))
		cord(hemp, pts, 0.0085, 6)
	var stripes := [Color("b8432f"), Color("efe6d0"), Color("35528a")]
	for k in 6:      # the sally, looped over the other peg
		oturn(cloth_of("poly_wool_herringbone", stripes[k % 3], 0.1), f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.03), Vector2(0.02, 0.06), Vector2(0.0, 0.06)]), Vector3(0.12, 1.2 + k * 0.06, 0.06), 12)
	cord(hemp, [f * Vector3(0.12, 1.55, 0.06), f * Vector3(0.12, 1.675, 0.062)], 0.0085, 6)
	cord(hemp, [f * Vector3(0.12, 1.21, 0.06), f * Vector3(0.118, 1.08, 0.058)], 0.0085, 6)

## a pair of boots under the hammock, toes to the wall
func _boots() -> void:
	var leather := Kit.pbr("book_leather", Color("6a4632"), 0.25, 0.7, 0.0, 0.5)
	for s in [-1.0, 1.0]:
		var f := spot(2.3 + s * 0.068, 1.06, PI + s * 0.08)
		osoft(iron_dark(), f, Vector3(0, 0.012, 0), Vector3(0.096, 0.024, 0.27), 0.011)
		osoft(leather, f, Vector3(0, 0.062, 0.03), Vector3(0.09, 0.085, 0.2), 0.036)
		osoft(leather, f, Vector3(0, 0.13, -0.075), Vector3(0.086, 0.22, 0.105), 0.03)
		oturn(iron_dark(), f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.033, 0.0), Vector2(0.0, 0.001)]), Vector3(0, 0.2405, -0.075), 14)

## you lay back in it, and it goes on swinging a while after
func used(i: int, _step) -> void:
	if str(room.data.ix[i].get("label", "")).begins_with("lie back"):
		push = 1.0

func _process(delta: float) -> void:
	super._process(delta)
	if hammock != null:      # asleep on its rings, stirring when the wind does
		push = maxf(0.0, push * (1.0 - 0.25 * delta))
		hammock.rotation.x = (0.03 * (0.6 + 0.4 * sin(t * 0.21)) + 0.11 * push) * sin(t * 1.6)

## (wing_check.gd) the hammock hangs where you lie down in it; nine ringers; the cube's floor given back
func check(c: Node) -> void:
	c.ok("the old boxes are put away", not room.nodes.prop_hammock.visible and not room.nodes.prop_kettle_crate.visible)
	var p := _cloth_at(0.5, 0.0)
	c.ok("the hammock hangs where you lie back in it", p.distance_to(Vector3(1.8, 0.7, 1.0)) < 0.2, p)
	c.ok("nine names on the roster", names_up == 9)
	var g: Dictionary = room.data.grid
	c.ok("the floor by the crate is walkable", str(g.levels[0].cells)[roundi(2.4 / float(g.cell)) * int(g.nx) + roundi(1.44 / float(g.cell))] == "1")
