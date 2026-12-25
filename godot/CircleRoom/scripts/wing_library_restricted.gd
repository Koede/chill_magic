extends "res://scripts/shell_props.gd"
## The Restricted Section's caged cases, filled (25 Dec 2026). The generated room had three solid dark boxes where the
## bookcases go, so the library's most talked-of books were not there to see. Now they are real cases of banded spines in
## deep jewel colours, a few volumes glowing faintly ("they were meant to wait until a reader was ready for them"), with a
## candle on the ledger desk. The room's shell, doors and things are left as they are. `--norestricteddress` shows the old room.

## [back-centre x, back-centre z, turn about y, width]
const CASES := [[2.7, 0.06, 0.0, 4.0], [1.3, 3.74, PI, 1.2], [4.1, 3.74, PI, 1.2]]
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
	hide_old(["prop_north_case", "prop_south_case"], [])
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
	var desk := Vector3(0.74, 0.8, 0.55)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.05, 0.01), Vector2(0.012, 0.018), Vector2(0.012, 0.05), Vector2(0.0, 0.05)]), desk, 14)
	var fl := candle(desk + Vector3(0.0, 0.048, 0.0), 0.11, 0.016)
	if fl != null:
		flames.append([fl, 0.4])
	_glow(desk + Vector3(0.0, 0.3, 0.12), Color("ffb86a"), 0.7, 2.6)
	_glow(Vector3(2.7, 2.3, 1.9), Color("e8c8a0"), 0.8, 3.8)      # enough to read the spines by
	flush()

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
