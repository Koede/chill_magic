extends "res://scripts/shell_props.gd"
## The Bell Gallery, made as it is told (29 Dec 2026): "a long whitewashed gallery under the eaves, hung with bells of every
## size on painted ropes". The clockwork style's brick, grating, going train and iron frames stay, its brick limewashed; in
## it hung six smooth cones on flat strings, over a floating plank for a seat, lit by eggs hung on nothing. Now:
##   bells     six bronze bells turned to a real bell's section, each bolted under an oak headstock whose pins turn in
##             irons from the roof beams; a clapper, a rope from it with a woollen grip in the bell's own two colours, and a
##             painted tag with its name. They stir when the wind does; the Admiral rocks when you ring it and on the hour
##   ropes     you ring the Admiral and read Wren's name at their own ropes (both had been asked for a stride away, in the air)
##   small tom a little bell on a bracket by the nook's door, its rope clean and hanging a little crooked
##   seat      a panelled oak settle with a cushion, under the works
##   south     a board of gilt letters for a peal nobody will forget, and the bell hanger's bench: a bell half polished,
##             his spanners in order of size, a coil of new rope
##   lamps     iron lanterns on brackets, where the lights already were
## The windows and the floor are as they were. `--nobellgallerydress` shows the old room.

const BEAM_Y := 4.5      # the underside of the roof beams the bells hang from
## [name, x, z, the lip's radius, how far the irons drop, the grip's colours]
const BELLS := [
	["Muffin", 3.0, 1.4, 0.32, 0.2, Color("c8862e"), Color("f0e2c0")],
	["Wren", 5.5, 2.6, 0.24, 0.5, Color("3f7a5c"), Color("f0e2c0")],
	["The Admiral", 8.0, 1.4, 0.48, 0.1, Color("27477c"), Color("e6c04a")],
	["Pocket", 12.0, 2.6, 0.28, 0.42, Color("a8344a"), Color("e8dcd0")],
	["Gentle Anne", 14.5, 1.4, 0.4, 0.14, Color("7a5a9c"), Color("e8dcd0")],
	["Marmalade", 17.0, 2.6, 0.2, 0.62, Color("d06a28"), Color("3a3a48")]]
const ADMIRAL := 2
const WREN := 1

var bronze: StandardMaterial3D
var hemp: StandardMaterial3D
var hung := []      # {bell, rope, pivot, reach, amp, rate, ph, push}
var tom: Node3D
var wrapped := {}

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nobellgallerydress"):
		return
	cfg = {"L": 20.0, "W": 4.0, "H": 5.0, "seed": 1887, "lamp_scale": 0.55}
	build_props_only(r)
	prop_materials()
	hide_old(["bellchain", "bellyoke", "bellcrown", "bellrim", "bellclapper", "bellrope", "belltassel", "lampchain", "lampcup", "lampfoot", "glow_p"],
		["seat", "cushion", "bell", "bell2", "bell3", "bell4", "bell5", "bell6"])
	for n in room.nodes:      # (the glb's repeats are told apart by a number)
		if str(n).trim_prefix("bell").is_valid_int():
			room.nodes[n].visible = false
			room.nodes[n].set_meta("aim_hidden", true)
	bronze = Kit.pbr("brass_aged", Color("c4bc8c"), 0.7, 0.5, 0.35, 0.42)
	hemp = cloth_of("linen", Color("cdb88a"), 0.1)
	var kit = room.style.kit if room.style != null else null
	if kit != null:      # limewash over the brick, thin enough to see the courses
		kit.mat("wall").set_shader_parameter("tint", Color(0.66, 0.63, 0.57))
		kit.mat("wall").set_shader_parameter("tint2", Color(0.45, 0.41, 0.35))
	for k in BELLS.size():
		_bell(k)
	_at_the_rope("ring the great bell, softly", ADMIRAL)
	_at_the_rope("read the bell's name", WREN)
	_small_tom()
	_settle()
	_peal_board()
	_bench()
	_lamps_on_brackets()
	flush()

# ---------------------------------------------------------------- the bells

## a real bell's section (the Bell Tower's), lip at 0, its lip's radius 1
const SECTION := [[0.0, 1.303], [0.504, 1.259], [0.578, 1.156], [0.607, 0.889], [0.681, 0.593], [0.815, 0.296], [0.889, 0.074], [0.896, 0.0],
	[0.985, 0.0], [1.0, 0.089], [0.919, 0.252], [0.8, 0.444], [0.726, 0.622], [0.674, 0.889], [0.652, 1.126], [0.607, 1.274], [0.444, 1.363], [0.0, 1.385]]

func _section(s: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for e in SECTION:
		p.append(Vector2(e[0], e[1]) * s)
	return p

func _bell(k: int) -> void:
	var b: Array = BELLS[k]
	var r: float = b[3]
	var p := Vector3(b[1], BEAM_Y - float(b[4]) - 0.05, b[2])      # the pins
	var half := r * 0.72 + 0.05      # half the headstock
	# the irons: a strap over the beam's face and down to an eye at either end of the headstock
	for s in [-1.0, 1.0]:
		var x: float = p.x + s * (half + 0.045)
		span(iron, Vector3(x - 0.022, p.y - 0.03, p.z - 0.012), Vector3(x + 0.022, BEAM_Y + 0.0, p.z + 0.012), 0.003)
		span(iron, Vector3(x - 0.05, BEAM_Y - 0.012, p.z - 0.08), Vector3(x + 0.05, BEAM_Y, p.z + 0.08), 0.003)
		turned(iron, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.036, -0.02), Vector2(0.036, 0.02), Vector2(0.0, 0.02)]), Vector3(x, p.y, p.z), 14, Basis(Vector3(0, 0, 1), PI / 2.0))
		for sz in [-1.0, 1.0]:
			turned(iron, PackedVector2Array([Vector2(0.0, -0.012), Vector2(0.011, -0.01), Vector2(0.011, 0.0), Vector2(0.0, 0.0)]), Vector3(x, BEAM_Y - 0.012, p.z + sz * 0.055), 6)
	var crown := p.y - 0.075      # the crown under the headstock
	var lip := crown - r * 1.385
	var bell := own_node("gallery_bell_%d" % k, func() -> void:
		var th := 0.07 + r * 0.1
		span(oak, Vector3(p.x - half, crown, p.z - th * 0.55), Vector3(p.x + half, crown + 0.1 + r * 0.1, p.z + th * 0.55), 0.01)
		for s in [-1.0, 1.0]:
			rod(iron, Vector3(p.x + s * (half - 0.03), p.y, p.z), Vector3(p.x + s * (half + 0.075), p.y, p.z), 0.014, 10)
			span(iron, Vector3(p.x + s * r * 0.34 - 0.013, crown - 0.02, p.z - th * 0.55 - 0.008), Vector3(p.x + s * r * 0.34 + 0.013, crown + 0.108 + r * 0.1, p.z + th * 0.55 + 0.008), 0.003)      # straps over it
		turned(bronze, _section(r), Vector3(p.x, lip, p.z), 36)
		for y in [0.17, 0.215, 1.03, 1.075]:      # the moulded wires cast round it
			add(bronze, torus_mesh(_girth(y) * r + 0.002, 0.011 * r, 32, 5), Transform3D(Basis.IDENTITY, Vector3(p.x, lip + y * r, p.z)))
		rod(iron, Vector3(p.x, crown - 0.05, p.z), Vector3(p.x, lip + 0.06 * r, p.z), 0.012 + 0.008 * r, 8)
		add(iron, soft_mesh(Vector3.ONE * 0.24 * r, 0.115 * r, 0.0, 5), Transform3D(Basis.IDENTITY, Vector3(p.x, lip + 0.06 * r, p.z)))
		rod(iron, Vector3(p.x, lip + 0.06 * r, p.z), Vector3(p.x, lip - 0.09 * r - 0.03, p.z), 0.01, 8)
	)
	bell.position = p
	for c in bell.find_children("*", "GeometryInstance3D", true, false):      # it never hangs quite still, and three lamps would draw their shadows again each frame
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in bell.get_children():
		c.position = -p
	var reach := p.y - (lip - 0.09 * r - 0.03)      # from the pins to the clapper's end, where the rope is tied
	var top := Vector3(p.x, p.y - reach, p.z)
	var rope := own_node("gallery_rope_%d" % k, func() -> void: _rope(top, 1.12, b[5], b[6], b[0], 0.0 if p.z < 2.0 else PI))
	rope.position = top
	for c in rope.get_children():
		c.position = -top
		if c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_letter_up(rope)
	hung.append({"bell": bell, "rope": rope, "pivot": p, "reach": reach, "amp": 0.012 + 0.02 * (0.5 - r), "rate": sqrt(9.81 / (reach + 0.35)), "ph": k * 1.9, "push": 0.0})

## a thing you do with a bell is done at its rope
func _at_the_rope(what: String, k: int) -> void:
	for t_ in room.data.ix:
		if t_ is Dictionary and str(t_.get("label", "")) == what and t_.get("pos") is Array:
			t_.pos[0] = BELLS[k][1]
			t_.pos[2] = BELLS[k][2]

func _girth(y: float) -> float:
	var pts := [[0.0, 0.985], [0.089, 1.0], [0.252, 0.919], [0.444, 0.8], [0.622, 0.726], [0.889, 0.674], [1.126, 0.652]]
	for i in pts.size() - 1:
		if y <= pts[i + 1][0]:
			return lerpf(pts[i][1], pts[i + 1][1], (y - pts[i][0]) / (pts[i + 1][0] - pts[i][0]))
	return 0.65

## a bell rope from `top` straight down to `end`: a knot at the clapper's eye, a woollen grip in two colours to hold, a
## whipped tail, and the name on a painted tag that faces `face`
func _rope(top: Vector3, end: float, a: Color, b: Color, nm: String, face: float) -> void:
	add(hemp, soft_mesh(Vector3(0.036, 0.05, 0.036), 0.014, 0.0, 4), Transform3D(Basis.IDENTITY, top + Vector3(0, -0.01, 0)))
	rod(hemp, top, Vector3(top.x, end + 0.02, top.z), 0.0105, 8)
	for i in 7:
		turned(_wool(a if i % 2 == 0 else b), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.021, 0.0), Vector2(0.027, 0.018), Vector2(0.027, 0.05), Vector2(0.021, 0.068), Vector2(0.0, 0.068)]), Vector3(top.x, 1.24 + i * 0.066, top.z), 12)
	turned(_wool(a), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.004), Vector2(0.017, 0.05), Vector2(0.0, 0.055)]), Vector3(top.x, end, top.z), 10)
	_tag(Transform3D(Basis(Vector3.UP, face), Vector3(top.x, 1.86, top.z)), nm, a, b)

func _wool(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not wrapped.has(k):
		wrapped[k] = cloth_of("poly_wool_herringbone", c.lightened(0.12), 0.1)
	return wrapped[k]

## an oak tag threaded on the rope, its face painted, the name lettered on it (own_node flushes it with the rope, and
## the letters go to the rope's node after)
func _tag(f: Transform3D, nm: String, a: Color, b: Color) -> void:
	var w := 0.05 + 0.0165 * nm.length()
	ospan(oak, f, Vector3(-w / 2.0, -0.035, 0.012), Vector3(w / 2.0, 0.035, 0.022), 0.004)
	ospan(Kit.flat(a.darkened(0.25), 0.55), f, Vector3(-w / 2.0 + 0.004, -0.031, 0.02), Vector3(w / 2.0 - 0.004, 0.031, 0.0235), 0.001)
	for y in [-0.02, 0.02]:
		add(hemp, torus_mesh(0.0135, 0.0035, 12), f * Transform3D(Basis(Vector3(0, 0, 1), 0.0), Vector3(0, y, 0.0)))
	_letters.append([nm, f * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.025)), b.lightened(0.3)])

var _letters := []

func _letter_up(parent: Node3D) -> void:
	for e in _letters:
		var l := _words(e[0], e[1], 46, 0.00088, e[2])
		l.reparent(parent, false)
		l.position -= parent.position
	_letters.clear()

func _words(text: String, xf: Transform3D, size: int, px: float, c: Color, font := "IMFellEnglish-Regular") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://art/fonts/%s.ttf" % font)
	l.font_size = size
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.transform = xf
	l.name = "gallery_words"
	root.add_child(l)
	return l

## Small Tom: a bell no bigger than a hat on a scrolled bracket by the nook's door, its rope new and a little crooked
func _small_tom() -> void:
	var door := _door_x("ringers-nook", 18.5)
	var x := door      # (nothing else is there any more: its rope is the way in, secret_doors.gd)
	var f := on_wall("n", x)
	ospan(iron, f, Vector3(-0.025, 3.0, 0.0), Vector3(0.025, 3.42, 0.014), 0.003)
	orod(iron, f, Vector3(0, 3.36, 0.01), Vector3(0, 3.36, 0.34), 0.012, 8)
	var curl := []
	for i in 9:
		var a := PI / 2.0 * i / 8.0
		curl.append(f * Vector3(0, 3.06 + 0.28 * sin(a), 0.014 + 0.24 * (1.0 - cos(a))))
	rib(iron, curl, 0.02, 0.012, 0.002)
	ring(iron, f * Vector3(0, 3.33, 0.24), 0.018, 0.005, Basis(Vector3(1, 0, 0), PI / 2.0))
	var top := f * Vector3(0, 3.31, 0.24)
	tom = own_node("small_tom", func() -> void:
		turned(bronze, _section(0.13), top + Vector3(0, -0.2, 0), 28)
		ring(bronze, top + Vector3(0, -0.012, 0), 0.016, 0.005, Basis(Vector3(0, 0, 1), PI / 2.0), 14)
		rod(iron, top + Vector3(0, -0.05, 0), top + Vector3(0, -0.24, 0), 0.007, 8)
		add(iron, soft_mesh(Vector3.ONE * 0.034, 0.016, 0.0, 4), Transform3D(Basis.IDENTITY, top + Vector3(0, -0.195, 0)))
		_rope(top + Vector3(0, -0.24, 0), 1.12, Color("b8402e"), Color("f0e2c0"), "Small Tom", 0.0)
	)
	tom.position = top
	for c in tom.get_children():
		c.position = -top
	_letter_up(tom)

## where a way out stands along its wall (the room's data says; `other` if it does not)
func _door_x(to: String, other: float) -> float:
	for t_ in room.data.ix:
		if t_ is Dictionary and t_.get("steps") is Array and not t_.steps.is_empty():
			for e in t_.steps[0].get("events", []):
				if e.get("type", "") == "go" and str(e.get("to", "")) == to and t_.get("pos") is Array:
					return float(t_.pos[0])
	return other

# ---------------------------------------------------------------- the furniture

## a settle: a boxed oak seat with panels under it, a panelled back as high as your shoulders, arms, a long cushion
func _settle() -> void:
	var f := spot(10.0, 0.16)
	var hw := 1.2
	var d := 0.5
	ospan(oak, f, Vector3(-hw + 0.03, 0.0, 0.05), Vector3(hw - 0.03, 0.4, d - 0.04), 0.004)
	ospan(oak_dark, f, Vector3(-hw + 0.02, 0.0, 0.05), Vector3(hw - 0.02, 0.07, d - 0.025), 0.006)
	ospan(oak, f, Vector3(-hw, 0.4, 0.0), Vector3(hw, 0.435, d), 0.01)
	ospan(oak, f, Vector3(-hw + 0.02, 0.43, 0.0), Vector3(hw - 0.02, 1.0, 0.035), 0.004)
	for k in 4:
		var c := -hw + 0.09 + (k + 0.5) * (2.0 * hw - 0.18) / 4.0
		var w := (2.0 * hw - 0.18) / 4.0 - 0.02
		panel_door(oak, f, Vector3(c, 0.235, d - 0.04), w, 0.28, false)
		panel_door(oak, f, Vector3(c, 0.75, 0.035), w, 0.42, false)
	ospan(oak_dark, f, Vector3(-hw - 0.015, 0.99, -0.005), Vector3(hw + 0.015, 1.03, 0.06), 0.01)
	for s in [-1.0, 1.0]:
		ospan(oak, f, Vector3(s * hw - 0.028, 0.0, 0.0), Vector3(s * hw + 0.028, 1.0, 0.055), 0.006)
		oturn(oak, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.0), Vector2(0.02, 0.02), Vector2(0.027, 0.09), Vector2(0.019, 0.17), Vector2(0.026, 0.2), Vector2(0.0, 0.2)]), Vector3(s * hw, 0.43, d - 0.05), 14)
		ospan(oak, f, Vector3(s * hw - 0.032, 0.63, 0.03), Vector3(s * hw + 0.032, 0.665, d + 0.005), 0.012)
		ospan(oak, f, Vector3(s * hw - 0.028, 0.0, d - 0.075), Vector3(s * hw + 0.028, 0.41, d - 0.022), 0.006)
	osoft(cloth_of("velour_velvet", Color("7e4c48"), 0.4), f, Vector3(0, 0.468, 0.27), Vector3(2.0 * hw - 0.1, 0.075, d - 0.07), 0.032, 0.008)
	block_rect(10.0, 0.4, 2.44, 0.52)

## the peal board: black japanned oak in a moulded frame, lettered in gilt, as ringers put up for a thing worth telling
func _peal_board() -> void:
	var f := Transform3D(Basis(Vector3.UP, PI), Vector3(6.75, 1.95, W))
	var w := 1.5
	var h := 1.06
	ospan(Kit.flat(Color("1c2420"), 0.4), f, Vector3(-w / 2.0, -h / 2.0, 0.0), Vector3(w / 2.0, h / 2.0, 0.02), 0.0)
	for s in [-1.0, 1.0]:
		ospan(oak, f, Vector3(-w / 2.0 - 0.07, s * (h / 2.0 + 0.02) - 0.04, 0.0), Vector3(w / 2.0 + 0.07, s * (h / 2.0 + 0.02) + 0.04, 0.045), 0.012)
		ospan(oak, f, Vector3(s * (w / 2.0 + 0.02) - 0.04, -h / 2.0 - 0.02, 0.0), Vector3(s * (w / 2.0 + 0.02) + 0.04, h / 2.0 + 0.02, 0.043), 0.012)
		ospan(brass, f, Vector3(-w / 2.0 + 0.03, s * (h / 2.0 - 0.034) - 0.002, 0.02), Vector3(w / 2.0 - 0.03, s * (h / 2.0 - 0.034) + 0.002, 0.0215), 0.0)
		ospan(brass, f, Vector3(s * (w / 2.0 - 0.032) - 0.002, -h / 2.0 + 0.034, 0.02), Vector3(s * (w / 2.0 - 0.032) + 0.002, h / 2.0 - 0.034, 0.0215), 0.0)
	var gilt := Color("f2cf78")
	_words("ON A WET THURSDAY", f * Transform3D(Basis.IDENTITY, Vector3(0, 0.385, 0.0225)), 64, 0.00125, gilt)
	_words("was rung in this Gallery, in 3 hours and 6 minutes,", f * Transform3D(Basis.IDENTITY, Vector3(0, 0.275, 0.0225)), 48, 0.00115, gilt)
	_words("SMALL TOM'S SURPRISE", f * Transform3D(Basis.IDENTITY, Vector3(0, 0.155, 0.0225)), 84, 0.00125, gilt)
	_words("being 5,040 changes, the last one by accident.", f * Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0.0225)), 48, 0.00115, gilt)
	var l := _words("Wat Pellow   .   Nan Furlong   .   Old Jory\nBess Quill   .   Hob Tansy   .   Dilly Marsh\nNed Copper   .   Isolde Finch   .   Tam Oakapple", f * Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0.0225)), 46, 0.0011, gilt)
	l.line_spacing = 8.0
	_words("Nobody would say who was Tom.", f * Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0.0225)), 46, 0.0011, gilt, "EBGaramond-Italic-Variable")

## the bell hanger's bench against the south wall, his tools over it
func _bench() -> void:
	var x := 13.0
	var f := on_wall("s", u_of("s", x), 0.16)
	var h := 0.86
	table(f, 1.4, 0.56, h, oak, 2)
	block_rect(x, W - 0.44, 1.4, 0.56)
	# a bell taken down to be polished, mouth down on a folded cloth: one side bright already
	var cloth_ := cloth_of("linen", Color("d8c8a4"), 0.3)
	osoft(cloth_, f, Vector3(-0.32, h + 0.008, 0.3), Vector3(0.42, 0.018, 0.36), 0.008, 0.0, 0.1)
	oturn(bronze, f, _section(0.13), Vector3(-0.32, h + 0.017, 0.3), 32)
	for y in [0.17, 1.03]:
		add(bronze, torus_mesh(_girth(y) * 0.13 + 0.001, 0.0016, 32), f * Transform3D(Basis.IDENTITY, Vector3(-0.32, h + 0.017 + y * 0.13, 0.3)))
	add(bronze, torus_mesh(0.022, 0.006, 16), f * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), Vector3(-0.32, h + 0.215, 0.3)))
	osoft(cloth_of("linen", Color("b86a4c"), 0.2), f, Vector3(-0.1, h + 0.014, 0.4), Vector3(0.13, 0.03, 0.1), 0.014, 0.004, 0.5)      # the rag
	# the polish in its pot, and the grease in the other, with a stick in it
	oturn(copper_m, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.052, 0.02), Vector2(0.05, 0.08), Vector2(0.054, 0.085), Vector2(0.046, 0.085), Vector2(0.044, 0.05), Vector2(0.0, 0.05)]), Vector3(0.1, h, 0.2), 20)
	oturn(iron, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.1), Vector2(0.053, 0.1), Vector2(0.05, 0.075), Vector2(0.0, 0.08)]), Vector3(0.28, h, 0.17), 20)
	orod(pine_m, f, Vector3(0.27, h + 0.06, 0.18), Vector3(0.35, h + 0.25, 0.13), 0.007, 8)
	# a clapper waiting for its new leather
	orod(iron, f, Vector3(0.18, h + 0.03, 0.42), Vector3(0.52, h + 0.012, 0.35), 0.012, 8)
	osoft(iron, f, Vector3(0.18, h + 0.034, 0.42), Vector3(0.075, 0.07, 0.075), 0.034)
	# the tools on their rail, in order of size
	ospan(oak_dark, f, Vector3(-0.62, 1.5, -0.16), Vector3(0.62, 1.58, -0.135), 0.006)
	for k in 5:
		var s := lerpf(1.0, 0.55, k / 4.0)
		var u := -0.5 + k * 0.17
		orod(iron, f, Vector3(u, 1.55, -0.14), Vector3(u, 1.555, -0.1), 0.005, 6)
		var c := Vector3(u, 1.555 - 0.03 * s, -0.115)
		add(iron, torus_mesh(0.03 * s, 0.009 * s, 18), f * Transform3D(Basis(Vector3(1, 0, 0), PI / 2.0), c))      # a ring spanner's eye
		ospan(iron, f, c + Vector3(-0.011 * s, -0.33 * s, -0.004), c + Vector3(0.011 * s, -0.03 * s, 0.004), 0.002)
		for q in [-1.0, 1.0]:      # its open jaw
			obox(iron, f * Transform3D(Basis(Vector3(0, 0, 1), q * 0.5), c + Vector3(q * 0.02 * s, -0.355 * s, 0)), Vector3.ZERO, Vector3(0.016 * s, 0.055 * s, 0.009), 0.002)
	orod(iron, f, Vector3(0.45, 1.55, -0.14), Vector3(0.45, 1.555, -0.09), 0.005, 6)      # the mallet, hung by its loop
	orod(oak, f, Vector3(0.45, 1.5, -0.1), Vector3(0.45, 1.22, -0.1), 0.012, 10)
	obox(oak, f, Vector3(0.45, 1.19, -0.09), Vector3(0.16, 0.085, 0.08), 0.012)
	orod(hemp, f, Vector3(0.45, 1.5, -0.1), Vector3(0.45, 1.56, -0.1), 0.003, 5)
	# a coil of new rope under the bench
	var at_ := f * Vector3(0.28, 0.0, 0.3)
	for layer in 4:
		var pts := []
		for i in 61:
			var a := TAU * i / 24.0 + layer * 1.3
			var rr := 0.12 + 0.05 * i / 60.0
			pts.append(at_ + Vector3(cos(a) * rr, 0.015 + layer * 0.025, sin(a) * rr))
		cord(hemp, pts, 0.0135, 6)

## iron lanterns on scrolled brackets where the lights are: the middle one had hung before the East Hall's door, so it (and
## its light) stand beside it now
func _lamps_on_brackets() -> void:
	var beside := _door_x("east-hall", 10.0) + 1.28
	var plain := iron
	var k := 0
	for e in [["n", 4.0, "n_lamp0"], ["s", beside, "n_lamp1"], ["n", 16.0, "n_lamp2"]]:
		var f := on_wall(e[0], u_of(e[0], e[1]))
		var c := f * Vector3(0, 0, 0.3)
		ospan(iron, f, Vector3(-0.03, 2.55, 0.0), Vector3(0.03, 3.05, 0.014), 0.004)
		orod(iron, f, Vector3(0, 2.94, 0.01), Vector3(0, 2.94, 0.34), 0.012, 8)
		var curl := []
		for i in 9:
			var a := PI / 2.0 * i / 8.0
			curl.append(f * Vector3(0, 2.62 + 0.3 * sin(a), 0.014 + 0.22 * (1.0 - cos(a))))
		rib(iron, curl, 0.022, 0.012, 0.002)
		iron = lamp_iron
		no_shadow[wax] = true
		flames.append([lantern(c.x, c.z, 2.56, 2.955, false, 0.05), 0.3 + k * 0.4])
		iron = plain
		if room.lights.has(e[2]):
			var l: Light3D = room.lights[e[2]]
			l.global_position = room.to_global(Vector3(c.x, 2.12, c.z + (0.3 if e[0] == "n" else -0.3)))      # a little out from the glass, so the iron is not lit from inside itself
			var full: float = float(l.get_meta("energy", l.light_energy)) * float(cfg.lamp_scale)      # (limewash gives back twice what the bare brick did)
			l.set_meta("energy", full)
			l.light_energy = full
		k += 1

# ---------------------------------------------------------------- the wind

## you rang the Admiral, or lifted Wren's rope to read it
func used(i: int, _step) -> void:
	var said := str(room.data.ix[i].get("label", ""))
	if said.begins_with("ring the great bell") and hung.size() > ADMIRAL:
		hung[ADMIRAL].push = 1.0
		var kit = room.style.kit if room.style != null else null
		if kit != null and kit.has_method("_ring") and not kit.get("_kick").is_empty():
			kit._ring(kit._kick.size() - 1, 146.8, -13.0)
	elif said.begins_with("read the bell") and hung.size() > WREN:
		hung[WREN].push = 0.35

func _process(delta: float) -> void:
	super._process(delta)
	if hung.is_empty():
		return
	var kit = room.style.kit if room.style != null else null
	var gust := 0.5 + 0.35 * sin(t * 0.31) + 0.15 * sin(t * 0.83 + 1.0)      # the wind comes and goes down the gallery
	for k in hung.size():
		var h: Dictionary = hung[k]
		h.push = maxf(0.0, float(h.push) * (1.0 - 0.45 * delta))
		var th: float = float(h.amp) * gust * sin(t * float(h.rate) * 0.55 + float(h.ph)) + 0.09 * float(h.push) * sin(t * float(h.rate))
		if k == ADMIRAL and kit != null and kit.get("_kick") != null and not kit._kick.is_empty():      # the hour is counted on it too (styles/clockwork.gd)
			th += 0.06 * float(kit._kick[kit._kick.size() - 1]) * sin(t * float(h.rate))
		var b := Basis(Vector3(1, 0, 0), th)
		h.bell.transform = Transform3D(b, h.pivot)
		h.rope.transform = Transform3D(Basis(Vector3(1, 0, 0), -th * 0.25), Vector3(h.pivot) + b * Vector3(0, -float(h.reach), 0))
	if tom != null:      # it hangs a little crooked: somebody has just let go of it
		tom.rotation = Vector3(0.008 * sin(t * 1.7) + 0.02, 0.0, -0.028 + 0.006 * sin(t * 1.1))

## (wing_check.gd) six bells, their ropes where you use them, the cones put away
func check(c: Node) -> void:
	c.ok("six bells hang in the gallery", hung.size() == 6)
	var at_ := {}
	for t_ in room.data.ix:
		at_[str(t_.get("label", ""))] = t_.get("pos", [0, 0, 0])
	var ring_: Array = at_["ring the great bell, softly"]
	var read_: Array = at_["read the bell's name"]
	c.ok("the Admiral's rope is where you ring it", Vector2(ring_[0], ring_[2]).distance_to(Vector2(BELLS[ADMIRAL][1], BELLS[ADMIRAL][2])) < 0.3)
	c.ok("Wren's rope is where you read it", Vector2(read_[0], read_[2]).distance_to(Vector2(BELLS[WREN][1], BELLS[WREN][2])) < 0.3)
	var left := 0
	for n in room.nodes:
		if str(n).begins_with("bell") and str(n) != str(room.id) and room.nodes[n].visible:
			left += 1
	c.ok("the cones are put away", left == 0, left)
	hung[ADMIRAL].push = 1.0
	var most := 0.0
	for i in 80:
		_process(0.05)
		most = maxf(most, absf(hung[ADMIRAL].bell.rotation.x))
	c.ok("it rocks when you ring it", most > 0.04, most)
