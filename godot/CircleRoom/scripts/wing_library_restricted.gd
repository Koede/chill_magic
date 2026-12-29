extends "res://scripts/shell_props.gd"
## The Restricted Section's caged cases, filled (25 Dec 2026). The generated room had three solid dark boxes where the
## bookcases go, so the library's most talked-of books were not there to see. Now they are real cases of banded spines in
## deep jewel colours, a few volumes glowing faintly ("they were meant to wait until a reader was ready for them"), with a
## candle on the ledger desk. The room's shell and doors are left as they are. `--norestricteddress` shows the old room.
## (29 Dec 2026) And the rest of what the room's own words speak of, which were five plain orange boxes: the chained book on
## its lectern, the ledger desk, the library steps, the glass cabinet (against the east wall now: its box stood in front of
## a bookcase), a worn runner, and the iron cages before the south cases, whose bars you can run your fingers along.

## [back-centre x, back-centre z, turn about y, width]
const CASES := [[2.7, 0.06, 0.0, 4.0], [1.3, 3.74, PI, 1.2], [4.1, 3.74, PI, 1.2]]
const CageDoor := preload("res://scripts/castle.gd")
const HIGH := 2.55
const DEEP := 0.46
const SHELVES := 5
const CLOTHS := [Color("7a1f2a"), Color("1f4a44"), Color("2a2f6a"), Color("5a2a62"), Color("8a5a1a"), Color("24502e"), Color("6a2a1a"), Color("17405a")]

var waking: Array = []      # the books that glow, and their lights
var clock := 0.0

func setup(r: Node3D) -> void:
	if Slot.has(self, "--norestricteddress"):
		return
	room = r
	rng.seed = 911
	L = 5.4
	W = 3.8
	H = 2.9
	root = Node3D.new()
	root.name = "RestrictedDress"
	room.add_child(root)
	hide_old(["prop_"], [])
	base_materials()
	prop_materials()
	var n := 0
	for c in CASES:
		var xf := Transform3D(Basis(Vector3.UP, c[2]), Vector3(c[0], 0.0, c[1]))
		var w: float = c[3]
		var tops: Array = bookcase(xf, w, DEEP, HIGH, SHELVES, oak_dark)
		for i in tops.size():
			books(xf, -w / 2.0 + 0.04, w / 2.0 - 0.04, tops[i], DEEP - 0.03, 300 + n, (HIGH - 0.09) / SHELVES - 0.07, 0.3, CLOTHS)
			n += 1
	# three books that will not quite sleep: each stands a hair proud of its row and breathes its own colour
	var step := (HIGH - 0.09) / SHELVES
	_wake(Vector3(1.55, 0.09 + step * 2.0, 0.06 + DEEP), Color("6ad0c0"), 0.0)
	_wake(Vector3(3.85, 0.09 + step * 3.0, 0.06 + DEEP), Color("c890ff"), 2.1)
	_wake(Vector3(4.25, 0.09 + step * 1.0, 3.74 - DEEP), Color("ffb060"), 4.2)
	_desk()
	_lectern()
	_steps()
	_cabinet()
	_cages()
	_runner()
	var desk := Vector3(0.7, 0.8, 0.5)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.05, 0.01), Vector2(0.012, 0.018), Vector2(0.012, 0.05), Vector2(0.0, 0.05)]), desk, 14)
	var fl := candle(desk + Vector3(0.0, 0.048, 0.0), 0.11, 0.016)
	if fl != null:
		flames.append([fl, 0.4])
	_glow(desk + Vector3(0.0, 0.3, 0.12), Color("ffb86a"), 0.7, 2.6)
	_glow(Vector3(2.7, 2.3, 1.9), Color("e8c8a0"), 0.8, 3.8)      # enough to read the spines by
	flush()

func _desk() -> void:
	var f := spot(1.0, 0.62)
	table(f, 0.84, 0.5, 0.8, oak_dark, 2)
	# the keyholders' ledger, open at the last names, a pen across the gutter
	for s in [-1.0, 1.0]:
		obox(cover_of(Color("4a2a1c"), true), f, Vector3(0.1 + s * 0.13, 0.806, 0.04), Vector3(0.26, 0.012, 0.36), 0.003)
		obox(paper_m, f, Vector3(0.1 + s * 0.122, 0.822, 0.04), Vector3(0.238, 0.02, 0.33), 0.006)
		for k in 9:
			obox(iron, f, Vector3(0.1 + s * 0.122, 0.8325, -0.08 + k * 0.03), Vector3(0.18 if k < 8 or s < 0 else 0.0001, 0.0008, 0.004), 0.0)
	orod(oak, f, Vector3(0.06, 0.838, 0.1), Vector3(0.2, 0.842, -0.02), 0.004, 6)
	oturn(brass, f, PackedVector2Array([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.03, 0.03), Vector2(0.018, 0.04), Vector2(0.0, 0.04)]), Vector3(0.34, 0.8, -0.12), 14)

## a walnut lectern in the middle of the room, the book on its slope and the chain that has worn a groove in the wood
func _lectern() -> void:
	var f := spot(2.7, 1.72)
	oturn(oak_dark, f, PackedVector2Array([Vector2(0, 0), Vector2(0.23, 0), Vector2(0.23, 0.05), Vector2(0.17, 0.09), Vector2(0.06, 0.13), Vector2(0.045, 0.3), Vector2(0.07, 0.42),
		Vector2(0.05, 0.55), Vector2(0.04, 0.85), Vector2(0.075, 0.95), Vector2(0.09, 1.0), Vector2(0, 1.0)]), Vector3.ZERO, 20)
	var tilt := Basis(Vector3(1, 0, 0), 0.5)
	var top := f * Transform3D(tilt, Vector3(0, 1.05, 0))
	obox(oak_dark, top, Vector3.ZERO, Vector3(0.62, 0.035, 0.46), 0.008)
	obox(oak_dark, top, Vector3(0, 0.035, 0.225), Vector3(0.62, 0.05, 0.022), 0.006)      # the ledge that keeps the book
	for s in [-1.0, 1.0]:
		obox(cover_of(Color("1f3a44"), true), top, Vector3(s * 0.135, 0.026, 0.0), Vector3(0.27, 0.014, 0.38), 0.004)
		obox(paper_m, top, Vector3(s * 0.128, 0.046, 0.0), Vector3(0.25, 0.03, 0.35), 0.01)
		for k in 11:
			obox(iron, top, Vector3(s * 0.128, 0.0615, -0.14 + k * 0.026), Vector3(0.19 - 0.05 * float((k * 7 + int(s)) % 3) / 2.0, 0.0008, 0.004), 0.0)
	var from := top * Vector3(-0.27, 0.03, -0.17)
	var to := f * Vector3(-0.05, 0.62, -0.06)
	var pts := []
	for i in 9:
		var u := i / 8.0
		pts.append(from.lerp(to, u) + Vector3(-0.09 * sin(u * PI), -0.1 * sin(u * PI), 0.0))
	for i in 8:
		for k in 2:      # iron links
			var a: Vector3 = pts[i].lerp(pts[i + 1], k * 0.5)
			var b: Vector3 = pts[i].lerp(pts[i + 1], k * 0.5 + 0.5)
			var way := (b - a).normalized()
			var side := way.cross(Vector3.FORWARD if (i * 2 + k) % 2 == 0 else Vector3.RIGHT).normalized()
			add(iron, _link(), Transform3D(Basis(side, way, side.cross(way)).scaled(Vector3.ONE), (a + b) * 0.5))
	block_rect(2.7, 1.72, 0.42, 0.36)

var _link_mesh: TorusMesh
func _link() -> TorusMesh:
	if _link_mesh == null:
		_link_mesh = TorusMesh.new()
		_link_mesh.inner_radius = 0.012
		_link_mesh.outer_radius = 0.02
		_link_mesh.rings = 10
		_link_mesh.ring_segments = 5
	return _link_mesh

## three oak treads and a pole to hold on to
func _steps() -> void:
	var f := spot(2.0, 0.9)
	for k in 3:
		var y := 0.17 * (k + 1)
		var z := 0.24 - k * 0.22
		obox(oak, f, Vector3(0, y - 0.015, z), Vector3(0.52, 0.03, 0.25), 0.006)
		obox(wool_of(), f, Vector3(0, y + 0.004, z), Vector3(0.3, 0.008, 0.25), 0.002)
		for s in [-1.0, 1.0]:
			obox(oak_dark, f, Vector3(s * 0.245, (y - 0.03) / 2.0, z), Vector3(0.03, y - 0.03, 0.22), 0.005)
	orod(oak_dark, f, Vector3(0.26, 0.0, -0.29), Vector3(0.26, 1.35, -0.29), 0.02, 12)
	oturn(brass, f, PackedVector2Array([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.034, 0.03), Vector2(0.02, 0.06), Vector2(0, 0.065)]), Vector3(0.26, 1.34, -0.29), 14)

func wool_of() -> StandardMaterial3D:
	return cloth_of("wool_rug", Color("6a2430"), 0.5)

## a narrow cabinet of old glass: the Wren's Index on its velvet stand, writing itself, and four small rare books below
func _cabinet() -> void:
	var f := spot(5.13, 3.12, -PI / 2.0)
	var w := 0.84
	var d := 0.44
	ospan(oak_dark, f, Vector3(-w / 2.0, 0.0, -d / 2.0), Vector3(w / 2.0, 0.1, d / 2.0), 0.008)
	ospan(oak_dark, f, Vector3(-w / 2.0, 0.1, -d / 2.0), Vector3(w / 2.0, 1.8, -d / 2.0 + 0.02), 0.0)
	for y in [0.75, 1.76]:
		ospan(oak_dark, f, Vector3(-w / 2.0, y, -d / 2.0), Vector3(w / 2.0, y + 0.035, d / 2.0), 0.006)
	ospan(oak_dark, f, Vector3(-w / 2.0 - 0.03, 1.795, -d / 2.0), Vector3(w / 2.0 + 0.03, 1.85, d / 2.0 + 0.03), 0.014)
	for sx in [-1.0, 0.0, 1.0]:
		ospan(oak_dark, f, Vector3(sx * (w / 2.0 - 0.02) - 0.02, 0.1, d / 2.0 - 0.035), Vector3(sx * (w / 2.0 - 0.02) + 0.02, 1.76, d / 2.0), 0.005)
	for y in [0.12, 0.7, 0.8, 1.72]:
		ospan(oak_dark, f, Vector3(-w / 2.0, y, d / 2.0 - 0.035), Vector3(w / 2.0, y + 0.04, d / 2.0), 0.005)
	var pane := glass_of(Color(0.7, 0.85, 0.8, 0.12))
	obox(pane, f, Vector3(0, 0.95, d / 2.0 - 0.018), Vector3(w - 0.06, 1.6, 0.004), 0.0)
	for s in [-1.0, 1.0]:
		obox(pane, f, Vector3(s * (w / 2.0 - 0.004), 0.95, 0.0), Vector3(0.004, 1.6, d - 0.06), 0.0)
	oturn(brass, f, PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.016, 0.014), Vector2(0, 0.024)]), Vector3(-0.05, 1.2, d / 2.0), 12, Basis(Vector3(1, 0, 0), PI / 2.0))
	osoft(velvet_of(), f, Vector3(0, 0.86, -0.02), Vector3(0.46, 0.15, 0.3), 0.04, 0.02)
	var open := f * Transform3D(Basis(Vector3(1, 0, 0), 0.45), Vector3(0, 1.0, 0.0))
	for s in [-1.0, 1.0]:
		obox(cover_of(Color("5a2a1a"), true), open, Vector3(s * 0.12, 0.0, 0.0), Vector3(0.24, 0.014, 0.3), 0.004)
		obox(paper_m, open, Vector3(s * 0.115, 0.018, 0.0), Vector3(0.22, 0.024, 0.275), 0.008)
	orod(brass, open, Vector3(0.1, 0.035, 0.02), Vector3(0.18, 0.15, -0.05), 0.004, 6)      # its quill, standing by itself
	books(f, -w / 2.0 + 0.1, w / 2.0 - 0.1, 0.1, d / 2.0 - 0.1, 977, 0.34, 0.24, CLOTHS)
	_glow(f * Vector3(0, 1.45, 0.05), Color("ffdca0"), 0.35, 1.2)
	CageDoor.set_floor(room, 0, true, func(at_: Vector2) -> bool: return at_.x > 3.6 and at_.x < 4.85 and at_.y > 2.6 and at_.y < 3.02)      # its box's old place
	block_rect(5.13, 3.12, d, w)
	for t in room.data.ix:
		if str(t.label) == "open the glass cabinet":
			t.pos = [4.9, 1.15, 3.12]

func velvet_of() -> StandardMaterial3D:
	return cloth_of("velour_velvet", Color("4a1a38"), 0.4)

## iron cages before the south cases: round bars between two rails, a little door in the first with a lock
func _cages() -> void:
	for c in [CASES[1], CASES[2]]:
		var f := Transform3D(Basis(Vector3.UP, c[2]), Vector3(c[0], 0.0, c[1]))
		var w: float = c[3]
		var z := DEEP + 0.06
		for y in [0.1, 1.28, 2.45]:
			ospan(iron, f, Vector3(-w / 2.0, y, z - 0.012), Vector3(w / 2.0, y + 0.03, z + 0.012), 0.003)
		var n := 13
		for i in n:
			var x := lerpf(-w / 2.0 + 0.015, w / 2.0 - 0.015, i / float(n - 1))
			orod(iron, f, Vector3(x, 0.02, z), Vector3(x, 2.52, z), 0.009 if i % 3 else 0.013, 8)
		for s in [-1.0, 1.0]:      # the stays back to the case
			for y in [0.11, 2.46]:
				ospan(iron, f, Vector3(s * (w / 2.0 - 0.02) - 0.01, y, DEEP - 0.02), Vector3(s * (w / 2.0 - 0.02) + 0.01, y + 0.02, z), 0.002)
		obox(brass, f, Vector3(0.1, 1.2, z + 0.014), Vector3(0.1, 0.13, 0.02), 0.005)
		obox(iron, f, Vector3(0.1, 1.185, z + 0.026), Vector3(0.012, 0.035, 0.003), 0.001)

func _runner() -> void:
	var red := wool_of()
	var gold := cloth_of("wool_rug", Color("a8843c"), 0.4)
	ospan(red, Transform3D.IDENTITY, Vector3(0.5, 0.0, 1.45), Vector3(5.0, 0.012, 2.35), 0.003)
	for z in [1.52, 2.26]:
		ospan(gold, Transform3D.IDENTITY, Vector3(0.56, 0.008, z), Vector3(4.94, 0.014, z + 0.02), 0.001)
	for x in [0.56, 4.92]:
		ospan(gold, Transform3D.IDENTITY, Vector3(x, 0.008, 1.52), Vector3(x + 0.02, 0.014, 2.28), 0.001)

func _glow(at: Vector3, colour: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = colour
	o.light_energy = energy
	o.omni_range = reach
	root.add_child(o)
	return o

func _wake(at: Vector3, colour: Color, phase: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour.darkened(0.55)
	m.emission_enabled = true
	m.emission = colour
	var mi := MeshInstance3D.new()
	mi.mesh = Kit.block(Vector3(0.05, 0.3, 0.02), 0.004)
	mi.material_override = m
	mi.position = at + Vector3(0.0, 0.15, -0.004 if at.z > W / 2.0 else 0.004)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var out := -0.14 if at.z > W / 2.0 else 0.14
	waking.append([m, _glow(at + Vector3(0.0, 0.18, out), colour, 0.35, 1.3), phase])

func _process(delta: float) -> void:
	if root == null:
		return
	clock += delta
	for w in waking:
		var breath := 0.5 + 0.5 * sin(clock * 1.3 + w[2])
		w[0].emission_energy_multiplier = 0.35 + 1.1 * breath
		w[1].light_energy = 0.12 + 0.42 * breath
	for f in flames:
		var mi: MeshInstance3D = f[0]
		if mi.visible:
			flicker(mi, f[1])
