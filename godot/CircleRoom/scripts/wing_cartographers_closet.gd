extends "res://scripts/small_dress.gd"
## The Cartographer's Closet, papered (29 Dec 2026): a closet behind a drawer, whose one purpose is a map he does not show to
## visitors. It had a small tan card with three brown lines on it, and a black cube to sit on. Now the map is the room: one
## great sheet round three walls (scripts/godot/make_dress_pictures.py draws it from the castle's own plan, data/castle.json,
## in the Cartographer's inks), the red thread pinned to it where the text says (a bindery to a scriptorium, a warm pillar,
## a trunk of costumes, a rope nobody rings), and one more pin by the pencilled line at the foot, its thread left hanging.
## Under the forest a plan chest with his work on it; by the sea a stool and a crock of rolled charts.
## The cracked, glowing stone of the floor and ceiling is the wild-magic style's. `--noclosetdress` shows the old room.

const FOOT := 0.4      # the map hangs from the cornice to the skirting: its foot, its height
const TALL := 1.82
## where things are on the north sheet, metres from its left edge and up from its foot (printed by make_dress_pictures.py)
const PINS := {
	"bindery": Vector2(1.799, 0.820),
	"scriptorium": Vector2(2.221, 0.544),
	"pillar": Vector2(1.694, 0.785),
	"costumes": Vector2(1.554, 0.675),
	"rope": Vector2(2.106, 0.704),
	"me": Vector2(1.120, 1.672),
}

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noclosetdress"):
		return
	cfg = {"L": 3.0, "W": 2.4, "H": 2.5, "seed": 17}
	build_props_only(r)
	prop_materials()
	warm_oaks()
	soften_lamps()
	hide_nodes(["mw_frame", "mw_sheet", "mw_coast", "mw_isle", "mw_isle2", "mw_isle3", "mw_route", "mw_x", "mw_compass", "mw_needle", "prop_stool"])
	open_rect(2.0, 0.32, 2.6, 1.4)
	lamp_tints = {"n_lamp0": [Color("ffc88c"), 0.5]}
	_boards()
	_map()
	_thread()
	_chest()
	_sea_side()
	flush()
	tint_lamps()

## oak boards below the paper and a plain cornice above it: the style's lilac skirting showed there in two bright bands,
## louder than the map
func _boards() -> void:
	hide_nodes(["skirt_n", "skirt_s", "skirt_w", "skirt_e", "cornice_n", "cornice_s", "cornice_w", "cornice_e"])
	for wall in ["w", "n", "e", "s"]:
		var w := wall_len(wall)
		var xf := frame(wall)
		var top := FOOT + TALL
		obox(oak_dark, xf, Vector3(w / 2.0, (top + 2.5) / 2.0, 0.012), Vector3(w, 2.5 - top, 0.024), 0.004)
		obox(oak_dark, xf, Vector3(w / 2.0, 2.45, 0.03), Vector3(w, 0.1, 0.06), 0.012)
		for span in ([Vector2(0.0, 0.66), Vector2(w - 0.66, w)] if wall == "s" else [Vector2(0.0, w)]):      # (the door is between)
			var long: float = span.y - span.x
			var mid: float = (span.x + span.y) / 2.0
			var n := int(round(long / 0.17))
			obox(oak_dark, xf, Vector3(mid, FOOT / 2.0, 0.006), Vector3(long, FOOT, 0.012), 0.0)      # behind the gaps
			for k in n:
				obox(oak, xf, Vector3(span.x + (k + 0.5) * long / n, FOOT / 2.0 - 0.012, 0.009), Vector3(long / n - 0.005, FOOT - 0.024, 0.018), 0.003)
			obox(oak_dark, xf, Vector3(mid, FOOT - 0.008, 0.016), Vector3(long, 0.03, 0.032), 0.005)
			obox(oak_dark, xf, Vector3(mid, 0.05, 0.014), Vector3(long, 0.1, 0.028), 0.005)

func _map() -> void:
	for wall in ["w", "n", "e"]:
		var w := wall_len(wall)
		var m := picture("castle_map_" + wall, 0.92)
		m.albedo_color = Color(0.86, 0.86, 0.86)
		sheet(m, frame(wall) * Transform3D(Basis.IDENTITY, Vector3(w / 2.0, FOOT + TALL / 2.0, 0.014)), w, TALL)
	var tack := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.009, 0.0), Vector2(0.007, 0.004), Vector2(0.0, 0.0055)])
	for wall in ["w", "n", "e"]:      # brass tacks along its head and foot, where the sheets are pasted together
		var w := wall_len(wall)
		var n := int(round(w / 0.3))
		for k in n + 1:
			var u := clampf(k * w / n, 0.03, w - 0.03)
			for v in [FOOT + 0.025, FOOT + TALL - 0.025]:
				turned(brass, tack, frame(wall) * Vector3(u, v, 0.014), 10, frame(wall).basis * Basis(Vector3(1, 0, 0), PI / 2.0))

## a place on the north sheet, `off` out from the paper
func _on_map(p: Vector2, off := 0.0) -> Vector3:
	return Vector3(p.x, FOOT + p.y, 0.014 + off)

func _thread() -> void:
	var red := cloth_of("linen", Color("b8241c"), 0.05)
	var pairs := [["bindery", "scriptorium", 0.03], ["me", "pillar", 0.05], ["me", "costumes", 0.02], ["me", "rope", 0.08]]
	for e in pairs:
		_slack(red, _on_map(PINS[e[0]], 0.022), _on_map(PINS[e[1]], 0.022), float(e[2]))
	# the one he is not telling: pinned beside the pencil, what is left of the thread hanging to its reel
	var last := Vector2(0.13, 0.1)
	_slack(red, _on_map(PINS["me"], 0.022), _on_map(last, 0.022), 0.05)
	var at_ := _on_map(last, 0.022)
	var reel_y := 0.2
	cord(red, [at_, at_ + Vector3(0.004, -0.05, 0.03), Vector3(at_.x + 0.006, FOOT + 0.004, 0.134), Vector3(at_.x + 0.006, reel_y + 0.03, 0.14)], 0.0022, 5)
	reel(Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(at_.x + 0.041, reel_y, 0.158)), Vector3.ZERO, Color("b8241c"))
	var k := 0
	for n in PINS:
		_pin(_on_map(PINS[n]), [Color("d8a840"), Color("3a5aa8"), Color("c83a2c"), Color("3f7a50"), Color("7a4a98"), Color("e8e0cc")][k])
		k += 1
	_pin(_on_map(last), Color("2a2a30"))

func _slack(m: Material, a: Vector3, b: Vector3, sag: float) -> void:
	var pts := []
	for i in 11:
		var t_ := i / 10.0
		pts.append(a.lerp(b, t_) + Vector3(0, -sag * sin(PI * t_), 0.004 * sin(PI * t_)))
	cord(m, pts, 0.0022, 5)

func _pin(p: Vector3, c: Color) -> void:
	var turn := Basis(Vector3(1, 0, 0), PI / 2.0 - 0.18)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0012, 0.0), Vector2(0.0012, 0.026), Vector2(0.0, 0.026)]), p, 6, turn)
	turned(Kit.flat(c, 0.25), PackedVector2Array([Vector2(0.0, 0.022), Vector2(0.006, 0.025), Vector2(0.0095, 0.033), Vector2(0.006, 0.041), Vector2(0.0, 0.043)]), p, 14, turn)

## the plan chest under the forest: six shallow drawers with brass label frames, his lamp, the plan he is at, his tools
func _chest() -> void:
	var xf := on_wall("w", u_of("w", 1.42), 0.125)
	var w := 1.04
	var d := 0.5
	var h := 0.78
	ospan(oak_dark, xf, Vector3(-w / 2.0 + 0.02, 0.0, 0.02), Vector3(w / 2.0 - 0.02, 0.09, d - 0.03), 0.006)
	ospan(oak, xf, Vector3(-w / 2.0, 0.09, 0.0), Vector3(w / 2.0, h - 0.03, d - 0.018), 0.006)
	ospan(oak_dark, xf, Vector3(-w / 2.0 - 0.02, h - 0.03, -0.0), Vector3(w / 2.0 + 0.02, h, d + 0.015), 0.01)
	var dh := (h - 0.14) / 6.0
	for k in 6:
		var y := 0.1 + dh * (k + 0.5)
		var out := 0.05 if k == 4 else 0.0      # one not quite shut, a corner of a chart caught in it
		ospan(oak, xf, Vector3(-w / 2.0 + 0.03, y - dh / 2.0 + 0.004, d - 0.1), Vector3(w / 2.0 - 0.03, y + dh / 2.0 - 0.004, d + out), 0.005)
		for s in [-1.0, 1.0]:
			orod(brass, xf, Vector3(s * 0.3 - 0.045, y - 0.006, d + out + 0.014), Vector3(s * 0.3 + 0.045, y - 0.006, d + out + 0.014), 0.0045, 6)
			for q in [-0.045, 0.045]:
				orod(brass, xf, Vector3(s * 0.3 + q, y - 0.006, d + out - 0.002), Vector3(s * 0.3 + q, y - 0.006, d + out + 0.014), 0.004, 6)
		ospan(brass, xf, Vector3(-0.055, y - 0.02, d + out - 0.001), Vector3(0.055, y + 0.02, d + out + 0.003), 0.001)
		ospan(paper_m, xf, Vector3(-0.047, y - 0.013, d + out), Vector3(0.047, y + 0.013, d + out + 0.004), 0.0)
	ospan(paper_m, xf, Vector3(0.08, 0.1 + dh * 5.0 - 0.006, d - 0.02), Vector3(0.24, 0.1 + dh * 5.0 - 0.0045, d + 0.075), 0.0)
	# the plan he is working at: the north sheet again, small, held flat by the ink and a stone
	var t0 := xf * Transform3D(Basis.IDENTITY, Vector3(0.12, h, 0.27))
	sheet(picture("castle_map_n", 0.92), t0 * Transform3D(flat(0.08), Vector3(0, 0.002, 0)), 0.56, 0.36, Rect2(0.1, 0.0, 0.85, 0.9), 0.01)
	oturn(Kit.flat(Color("20284a"), 0.12), t0, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.028, 0.026), Vector2(0.015, 0.036), Vector2(0.018, 0.045), Vector2(0.0, 0.04)]), Vector3(0.235, 0.003, -0.13), 16)
	oturn(Kit.flat(Color("7a7a78"), 0.6), t0, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.002), Vector2(0.03, 0.012), Vector2(0.018, 0.022), Vector2(0.0, 0.025)]), Vector3(-0.235, 0.003, 0.135), 14)
	for s in [-1.0, 1.0]:      # his dividers, walking across it
		orod(brass, t0, Vector3(0.03, 0.012, 0.0), Vector3(0.03 + s * 0.028, 0.007, 0.115), 0.0035, 6)
	oturn(brass, t0, PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.01, 0.004), Vector2(0.01, 0.018), Vector2(0.0, 0.02)]), Vector3(0.03, 0.0, 0.0), 12)
	reel(t0, Vector3(0.335, 0.0, 0.06), Color("b8241c"))
	# the pincushion, with the pins he has not used yet
	oturn(velvet_of(Color("6a2434")), t0, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.042, 0.014), Vector2(0.03, 0.034), Vector2(0.0, 0.04)]), Vector3(0.335, 0.0, -0.05), 18)
	for k in 5:
		var a := TAU * k / 5.0
		var b := t0 * Vector3(0.335 + cos(a) * 0.017, 0.03, -0.05 + sin(a) * 0.017)
		var tip := b + Vector3(cos(a) * 0.008, 0.024, sin(a) * 0.008)
		rod(iron, b, tip, 0.001, 5)
		add(Kit.flat([Color("d8a840"), Color("3a5aa8"), Color("c83a2c"), Color("3f7a50"), Color("e8e0cc")][k], 0.25), soft_mesh(Vector3.ONE * 0.011, 0.0055, 0.0, 6), Transform3D(Basis.IDENTITY, tip))
	model("cocoa_mug", t0 * Transform3D(Basis(Vector3.UP, 2.2), Vector3(-0.3, 0.0, -0.13)))
	table_lamp(xf * Vector3(-0.41, h, 0.15), 0.6, 3.0)      # the closet's one lamp with a shadow
	block_rect(0.36, 1.42, 0.52, 1.08)

## the sea side: the stool to sit and think on, a crock of rolled charts in the corner, a rug on the cold floor
func _sea_side() -> void:
	stool(spot(2.55, 0.9), 0.44, 0.18, oak)
	turned(velvet_of(Color("35588a")), PackedVector2Array([Vector2(0.0, 0.44), Vector2(0.16, 0.44), Vector2(0.178, 0.455), Vector2(0.172, 0.478), Vector2(0.1, 0.49), Vector2(0.012, 0.486), Vector2(0.0, 0.482)]), Vector3(2.55, 0.0, 0.9), 28)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.011, 0.0), Vector2(0.008, 0.006), Vector2(0.0, 0.008)]), Vector3(2.55, 0.482, 0.9), 12)
	block_rect(2.55, 0.9, 0.36, 0.36)
	var c := Vector3(2.7, 0.0, 0.31)
	turned(Kit.flat(Color("4a6a72"), 0.25), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.135, 0.03), Vector2(0.15, 0.2), Vector2(0.14, 0.36), Vector2(0.15, 0.4), Vector2(0.145, 0.415), Vector2(0.13, 0.4), Vector2(0.125, 0.3), Vector2(0.0, 0.29)]), c, 28)
	ring(Kit.flat(Color("d8ccb0"), 0.4), c + Vector3(0, 0.33, 0), 0.143, 0.004, Basis.IDENTITY, 32)
	var ribbon := [Color("8a2036"), Color("35508a"), Color("3f6a48"), Color("a07428")]
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		var r := 0.082 if k < 6 else 0.0
		var foot := c + Vector3(cos(a) * r * 0.5, 0.3, sin(a) * r * 0.5)
		var len_ := rng.randf_range(0.42, 0.68)
		var d := Vector3(cos(a) * r * 1.1, 1.0, sin(a) * r * 1.1).normalized()
		var rr := rng.randf_range(0.018, 0.027)
		rod(paper_m, foot, foot + d * len_, rr, 14)
		var bs := Basis(Vector3.UP.cross(d).normalized() if r > 0.0 else Vector3.RIGHT, Vector3.UP.angle_to(d))
		ring(Kit.flat(Color("a08a60"), 0.9), foot + d * (len_ + 0.0005), rr * 0.55, 0.0018, bs, 14)      # the roll's own spiral
		add(cloth_of("crepe_satin", ribbon[k % 4], 0.1), torus_mesh(rr + 0.001, 0.0035, 16, 6), Transform3D(bs, foot + d * len_ * 0.62))
	block_rect(c.x, c.z, 0.26, 0.26)
	var rug := cloth_of("wool_rug", Color("b87a5a"), 0.6)
	span(rug, Vector3(0.98, 0.001, 0.62), Vector3(2.12, 0.012, 1.78), 0.004)
	for x in 30:      # its fringe
		for z in [0.62, 1.78]:
			var px := 1.0 + x * 1.1 / 29.0
			rod(cloth_of("linen", Color("d8c8a8"), 0.05), Vector3(px, 0.006, z), Vector3(px + rng.randf_range(-0.006, 0.006), 0.004, z + (0.045 if z > 1.0 else -0.045)), 0.003, 4)
