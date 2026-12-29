extends "res://scripts/small_dress.gd"
## The Dungeon Archive (design bible 5.13), furnished, with its archivist in it (29 Dec 2026). It was one small table on an
## acre of green floor. Now: cold flagstones; four ranges of iron shelving with four hundred years of ledgers in them;
## cedar scroll racks along the south wall, either side of the Catacomb's door; Wynn's teacup and the ink that never
## dries on the desk; a box of things taken off students; candles in iron sconces; and Wynn herself, who by day is where
## the bible has always said she is (from dusk she is out among the stones in the forest, forest_ghosts.gd).
##
## Wynn's unfinished catalogue (the bible's discovery 14): its page wants three shelf marks. Find the brass tags, on the
## ledger press, the scroll rack and the box, and write the page out with her, and she takes the dust sheet off the plan
## on the west wall: the castle, with the one room in it that nobody else ever drew.

const Folk := preload("res://scripts/folk.gd")
const Residents := preload("res://scripts/residents.gd")
const Journal := preload("res://scripts/journal.gd")
const Disc := preload("res://scripts/discover.gd")

const Weather := preload("res://scripts/weather.gd")
const DESK := Vector3(6.0, 0.8, 4.68)
const RANGES := [2.3, 4.0, 8.0, 9.7]      # where the iron ranges stand, along x; each runs from Z0 to Z1
const Z0 := 1.62
const Z1 := 3.52
const HAUNT := Vector3(5.1, 0.0, 5.72)    # where she keeps herself: at the desk's west end, behind it
const PLAN := Vector2(2.2, 1.85)          # the plan's middle on the west wall: z, height
const DONE := "w:wynn_catalogue"
const LEDGERS := [Color("5a2c22"), Color("3a4438"), Color("6e5636"), Color("33384a"), Color("4c2a2e"), Color("7a6a4e"), Color("44332a")]
const LINES := [
	"Good morning. It is morning? I go by the drips. I'm Wynn; I look after what everybody has finished with.",
	"The staff ledger is on the desk. Everyone who ever came to stay is in it. Elenwë's line has a tea ring on it. She put it there on purpose, I think, so she would be easy to find.",
	"She reads to me, some evenings. I've read them all, of course. It isn't about the book.",
	"That's my cup. It hasn't been warm for two hundred years, and I still wait for it to cool. Habit is a sort of company.",
	"Don't mind the whispering. It's only paper. Old paper settles, like old houses, and like me.",
	"The third scroll from the end hums on a Tuesday. I have it down as 'hums'. One should be accurate.",
	"I was the archivist here, and then one winter I was still the archivist here. It was very gentle. I had just got a shelf straight.",
	"People apologise for coming down. I do wish they wouldn't. I tidy for days when I hear the stair.",
]
const MARKS := {"press": "N.4, the damp side", "scrolls": "S.2, humming", "box": "Under W., in disgrace"}

var spots := {}
var wynn: Node3D
var ghost_light: OmniLight3D
var cup_m: StandardMaterial3D
var room_mark: StandardMaterial3D      # the missing room, on the plan
var dust: Node3D
var talk_ix := -1
var page_ix := -1
var plan_ix := -1
var found := {}
var talks := 0
var done := false
var slip := -1.0
var rack_cedar: Material
var stone_floor: Material
var iron_m: Material

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noarchivedress"):
		return
	cfg = {"L": 12.0, "W": 9.1, "H": 4.0, "seed": 413}
	build_props_only(r)
	prop_materials()
	soften_lamps()
	iron_m = iron_dark()
	rack_cedar = Kit.pbr("oak", Color("8c7a62"), 0.8, 0.9, 0.0, 0.7).duplicate()
	stone_floor = Kit.pbr("flagstone_floor", Color("8d9298"), 1.5, 1.0, 0.0, 0.85).duplicate()
	stone_floor.uv1_world_triplanar = true
	no_shadow[stone_floor] = true
	done = Journal.has(self, DONE) or Slot.has(self, "--archivedone")
	span(stone_floor, Vector3(0.0, -0.02, 0.0), Vector3(12.0, 0.012, 9.1), 0.0)
	for i in RANGES.size():
		_range(RANGES[i], 60 + i)
		block_rect(RANGES[i], (Z0 + Z1) / 2.0, 0.42, Z1 - Z0 - 0.2)
	_rack(0.55, 4.55, 5)
	_rack(7.55, 11.45, 6)
	_desk_things()
	_box_of_pranks()
	_sconces()
	_chains()
	_plan()
	flush()
	lamp_tints = {"n_lamp0": [Color("ffcf98"), 0.42], "n_lamp1": [Color("ffcf98"), 0.45], "n_lamp2": [Color("ffd6a6"), 0.42]}      # few lamps and low, with her own light between them
	tint_lamps()
	_wynn()
	_things()
	for l in room.find_children("*", "OmniLight3D", true, false):      # the desk lamp stood so near the ledger that it burnt it white
		if l.position.distance_to(DESK + Vector3(0.7, 0.45, -0.25)) < 0.3:
			l.position.y += 0.95
			l.light_energy *= 0.55

# ---------------------------------------------------------------- shelves

## a double-sided range of iron shelving, its ledgers standing and lying in it
func _range(x: float, seed_: int) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = seed_
	var f := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 0.0, (Z0 + Z1) / 2.0))      # +x runs north, ±z are its two faces
	var hw := (Z1 - Z0) / 2.0
	var top := 2.25
	for u in [-hw, 0.0, hw]:
		for z in [-0.27, 0.27]:
			ospan(iron_m, f, Vector3(u - 0.018, 0.0, z - 0.018), Vector3(u + 0.018, top, z + 0.018), 0.0)
			oturn(iron_m, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.03, 0.025), Vector2(0.02, 0.05), Vector2(0.0, 0.065)]), Vector3(u, top, z), 10)
	for s in [-1.0, 1.0]:      # the ends are braced crosswise
		orod(iron_m, f, Vector3(s * hw, 0.12, -0.27), Vector3(s * hw, top - 0.05, 0.27), 0.008, 6)
		orod(iron_m, f, Vector3(s * hw, 0.12, 0.27), Vector3(s * hw, top - 0.05, -0.27), 0.008, 6)
	for k in 6:
		var y := 0.1 + 0.42 * k
		ospan(iron_m, f, Vector3(-hw, y - 0.02, -0.28), Vector3(hw, y, 0.28), 0.0)
		if k == 5:
			break
		for face in [-1.0, 1.0]:
			for bay in [[-hw + 0.03, -0.03], [0.03, hw - 0.03]]:
				_ledgers(f * Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), Vector3.ZERO), bay[0], bay[1], y, rr)
	ospan(rack_cedar, f, Vector3(hw + 0.02, 1.45, -0.09), Vector3(hw + 0.035, 1.6, 0.09), 0.004)      # the board that says what is in it

func _ledgers(f: Transform3D, x0: float, x1: float, y: float, rr: RandomNumberGenerator) -> void:
	var x := x0
	while x < x1 - 0.05:
		var pick := rr.randf()
		if pick < 0.08:      # a gap somebody took a volume from
			x += rr.randf_range(0.08, 0.2)
			continue
		if pick < 0.2 and x < x1 - 0.32:      # a few lying flat
			var yy := y
			for k in rr.randi_range(2, 4):
				var th := rr.randf_range(0.04, 0.065)
				_ledger(f * Transform3D(Basis(Vector3.UP, rr.randf_range(-0.12, 0.12)) * Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(x + 0.15, yy + th / 2.0, 0.14)), th, 0.29, 0.22, LEDGERS[rr.randi() % LEDGERS.size()], true)
				yy += th
			x += 0.32
			continue
		var w := rr.randf_range(0.045, 0.085)
		if x + w > x1:
			break
		var h := rr.randf_range(0.27, 0.36)
		_ledger(f * Transform3D(Basis.IDENTITY, Vector3(x + w / 2.0, y + h / 2.0, 0.265 - 0.11 - rr.randf_range(0.0, 0.03))), w, h, 0.22, LEDGERS[rr.randi() % LEDGERS.size()])
		x += w + 0.003

## one bound volume about its own middle: boards, the page block showing at the head, two iron bands on the spine
func _ledger(f: Transform3D, w: float, h: float, d: float, c: Color, plain := false) -> void:
	var cm := cover_of(c, true)
	obox(cm, f, Vector3.ZERO, Vector3(w, h - 0.012, d), 0.0)
	obox(paper_m, f, Vector3(0.0, 0.0, -0.004), Vector3(w - 0.012, h - 0.004, d - 0.02), 0.0)
	if not plain:
		for y in [-0.3, 0.3]:
			obox(iron_m, f, Vector3(0.0, y * h, d / 2.0), Vector3(w + 0.002, 0.012, 0.006), 0.0)
		obox(paper_m, f, Vector3(0.0, h * 0.06, d / 2.0 + 0.001), Vector3(w * 0.7, 0.05, 0.002), 0.0)

## a cedar rack of square pigeonholes along the south wall from x0 to x1, a scroll in most, a few of them two
func _rack(x0: float, x1: float, seed_: int) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = seed_
	var f := frame("s")
	var u0 := L - x1
	var u1 := L - x0
	var n := int((u1 - u0) / 0.2)
	var cell := (u1 - u0) / n
	var rows := 9
	var y0 := 0.22
	wspan(rack_cedar, f, Vector3(u0 - 0.03, 0.0, 0.0), Vector3(u1 + 0.03, y0 - 0.03, 0.36), 0.01)
	wspan(rack_cedar, f, Vector3(u0 - 0.03, y0, 0.0), Vector3(u1 + 0.03, y0 + rows * cell, 0.02), 0.0)
	for k in rows + 1:
		wspan(rack_cedar, f, Vector3(u0, y0 + k * cell - 0.008, 0.02), Vector3(u1, y0 + k * cell + 0.008, 0.33), 0.0)
	for i in n + 1:
		var w := 0.02 if i in [0, n] else 0.007
		wspan(rack_cedar, f, Vector3(u0 + i * cell - w, y0, 0.02), Vector3(u0 + i * cell + w, y0 + rows * cell, 0.33 if w < 0.01 else 0.35), 0.0)
	wspan(rack_cedar, f, Vector3(u0 - 0.06, y0 + rows * cell, 0.0), Vector3(u1 + 0.06, y0 + rows * cell + 0.06, 0.39), 0.012)
	var tie := Kit.pbr("book_cloth", Color("7a2a26"), 0.2, 0.5, 0.0, 0.9)
	var vellum := Kit.pbr("linen", Color("cdb88c"), 0.4, 0.5, 0.0, 0.95)
	for i in n:
		for k in rows:
			var many := 0 if rr.randf() < 0.22 else (2 if rr.randf() < 0.3 else 1)
			for q in many:
				var r := rr.randf_range(0.03, 0.05) if many == 1 else rr.randf_range(0.024, 0.034)
				var c := Vector3(u0 + (i + 0.5) * cell + (0.0 if many == 1 else (q - 0.5) * 0.085) + rr.randf_range(-0.01, 0.01), y0 + k * cell + 0.01 + r, 0.0)
				var out := rr.randf_range(0.24, 0.37)
				rod(vellum if rr.randf() < 0.6 else paper_m, f * (c + Vector3(0, 0, 0.03)), f * (c + Vector3(0, 0, out)), r, 9)
				if rr.randf() < 0.4 and out > 0.3:
					rod(tie, f * (c + Vector3(0, 0, out - 0.045)), f * (c + Vector3(0, 0, out - 0.033)), r + 0.002, 9)
	block_rect((x0 + x1) / 2.0, 9.1 - 0.18, x1 - x0, 0.2)

# ---------------------------------------------------------------- what is lying about, and where

func _desk_things() -> void:
	var f := Transform3D(Basis.IDENTITY, DESK)
	var faded := StandardMaterial3D.new()
	faded.albedo_color = Color("e4d6b4")
	faded.roughness = 0.95
	# the catalogue, open at the page she has not finished
	var c := f * Transform3D(Basis(Vector3.UP, 0.16), Vector3(-0.62, 0.0, -0.16))
	obox(cover_of(Color("33463e"), true), c, Vector3(0, 0.008, 0), Vector3(0.5, 0.016, 0.34), 0.004)
	for s in [-1.0, 1.0]:
		obox(faded, c, Vector3(s * 0.118, 0.024, 0), Vector3(0.23, 0.018, 0.31), 0.006)
	for k in 11:      # lines of a small upright hand, and three gaps in it
		var gap := k in [3, 6, 9]
		obox(oak_dark, c, Vector3(0.118 - (0.045 if gap else 0.0), 0.0335, -0.12 + k * 0.024), Vector3(0.09 if gap else 0.18, 0.0008, 0.004), 0.0)
	# her cup: there, and not
	cup_m = StandardMaterial3D.new()
	cup_m.albedo_color = Color(0.62, 0.82, 1.0, 0.5)
	cup_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cup_m.emission_enabled = true
	cup_m.emission = Color(0.4, 0.7, 1.0)
	cup_m.emission_energy_multiplier = 0.5
	cup_m.roughness = 0.2
	no_shadow[cup_m] = true
	var at_ := Vector3(-0.3, 0.0, 0.24)
	oturn(cup_m, f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.07, 0.012), Vector2(0.074, 0.016), Vector2(0.0, 0.008)]), at_, 20)
	oturn(cup_m, f, PackedVector2Array([Vector2(0.0, 0.01), Vector2(0.02, 0.01), Vector2(0.024, 0.018), Vector2(0.04, 0.04), Vector2(0.044, 0.068), Vector2(0.041, 0.068), Vector2(0.036, 0.042), Vector2(0.0, 0.022)]), at_, 20)
	ring(cup_m, f * (at_ + Vector3(0.05, 0.042, 0.0)), 0.014, 0.0035, Basis(Vector3(1, 0, 0), PI / 2.0), 12)
	bottle(f, Vector3(-0.42, 0.0, 0.02), "square-shoulder", Color("1c2238"), 0.75)      # the ink that has never dried

func _box_of_pranks() -> void:
	var f := spot(10.32, 7.0, 0.0, 0.94)      # on the filing chest
	for s in [[-0.2, 0.0, 0.012, 0.26], [0.2, 0.0, 0.012, 0.26], [0.0, -0.13, 0.4, 0.012], [0.0, 0.13, 0.4, 0.012]]:
		obox(oak, f, Vector3(s[0], 0.08, s[1]), Vector3(s[2], 0.16, s[3]), 0.003)
	obox(oak, f, Vector3(0, 0.01, 0), Vector3(0.4, 0.012, 0.26), 0.0)
	var bright := [Color("c84a3a"), Color("3a8a6a"), Color("e0b040"), Color("5a58a8")]
	var rr := RandomNumberGenerator.new()
	rr.seed = 7
	for k in 9:      # squeaking quills, a false nose, marbles that roll uphill
		var p := Vector3(rr.randf_range(-0.15, 0.15), 0.1 + 0.02 * (k % 3), rr.randf_range(-0.08, 0.08))
		if k % 3 == 0:
			orod(cover_of(bright[k % 4], false), f, p, p + Vector3(rr.randf_range(-0.1, 0.1), 0.16, rr.randf_range(-0.05, 0.05)), 0.007, 6)
		else:
			oturn(cover_of(bright[k % 4], false), f, PackedVector2Array([Vector2(0.0, -0.035), Vector2(0.025, -0.025), Vector2(0.035, 0.0), Vector2(0.025, 0.025), Vector2(0.0, 0.035)]), p, 12)
	var tag := f * Transform3D(Basis(Vector3(1, 0, 0), 0.0), Vector3(0.0, 0.08, 0.138))
	obox(paper_m, tag, Vector3.ZERO, Vector3(0.2, 0.07, 0.002), 0.0)
	for k in 3:
		obox(oak_dark, tag, Vector3(0.0, 0.018 - 0.018 * k, 0.0015), Vector3(0.15 - 0.03 * k, 0.004, 0.0006), 0.0)

func _sconces() -> void:
	for s in [["w", 9.1 - 7.2], ["e", 2.4], ["e", 6.9], ["w", 9.1 - 0.9]]:
		var f := frame(s[0])
		var c := Vector3(s[1], 1.86, 0.0)
		wspan(iron_m, f, c + Vector3(-0.035, -0.2, 0.0), c + Vector3(0.035, 0.08, 0.012), 0.004)
		rod(iron_m, f * (c + Vector3(0, -0.12, 0.01)), f * (c + Vector3(0, -0.02, 0.13)), 0.009, 6)
		turned(iron_m, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.03, -0.018), Vector2(0.06, 0.0), Vector2(0.055, 0.004), Vector2(0.0, -0.006)]), f * (c + Vector3(0, 0, 0.13)), 14)
		var fl := candle(f * (c + Vector3(0, -0.006, 0.13)), 0.09, 0.02)
		if fl != null:
			flames.append([fl, 0.4])
		glow(f * (c + Vector3(0, 0.14, 0.24)), Color("ffb468"), 0.55, 3.4)

## the old storage hooks: chains down the wall with nothing on them but a lantern and a hoop of keys
func _chains() -> void:
	var f := frame("e")
	for c in [[1.1, 1.0], [1.45, 1.55], [7.9, 1.2], [8.3, 0.7]]:
		wspan(iron_m, f, Vector3(c[0] - 0.03, 2.94, 0.0), Vector3(c[0] + 0.03, 3.02, 0.05), 0.004)
		chain(iron_m, f * Vector3(c[0], 2.96, 0.05), f * Vector3(c[0], 2.96 - c[1], 0.05), 0.05, 0.006)
	ring(brass, f * Vector3(1.45, 1.33, 0.05), 0.07, 0.006, f.basis * Basis(Vector3(1, 0, 0), PI / 2.0), 22)
	for k in 5:
		var a := -PI / 2.0 + (k - 2) * 0.34
		var p := f * Vector3(1.45 + cos(a) * 0.07, 1.33 + sin(a) * 0.07, 0.05)
		rod(brass, p, p + Vector3(0, -0.09 - 0.01 * (k % 3), 0), 0.005, 6)

# ---------------------------------------------------------------- the plan with a room too many

func _plan() -> void:
	var f := frame("w") * Transform3D(Basis.IDENTITY, Vector3(9.1 - PLAN.x, PLAN.y, 0.03))
	var w := 1.5
	var h := 1.1
	obox(oak_dark, f, Vector3.ZERO, Vector3(w + 0.1, h + 0.1, 0.03), 0.004)
	sheet(picture("charts", 0.92), f * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.017)), w, h, Rect2(0.0, 800.0 / 1460.0, 900.0 / 2048.0, 660.0 / 1460.0))
	for s in [-1.0, 1.0]:
		obox(oak, f, Vector3(0, s * (h / 2.0 + 0.03), 0.015), Vector3(w + 0.14, 0.07, 0.04), 0.012)
		obox(oak, f, Vector3(s * (w / 2.0 + 0.03), 0, 0.015), Vector3(0.07, h, 0.04), 0.012)
	room_mark = StandardMaterial3D.new()
	room_mark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	room_mark.albedo_color = Color(0.01, 0.07, 0.2)
	no_shadow[room_mark] = true
	var g := f * Transform3D(Basis.IDENTITY, Vector3(0.41, 0.2, 0.0195))
	for e in [[-0.08, 0, 0.007, 0.13], [0.08, 0, 0.007, 0.13], [0, -0.065, 0.167, 0.007], [0, 0.065, 0.167, 0.007]]:
		obox(room_mark, g, Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.0008), 0.0)
	for k in 5:      # it is raining in it
		obox(room_mark, g, Vector3(-0.05 + 0.025 * k, 0.018 - 0.03 * (k % 2), 0.0), Vector3(0.004, 0.034, 0.0008), 0.0)
	dust = own_node("dust_sheet", func() -> void:
		var linen := cloth_of("linen", Color("9b968a"), 0.6)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 30
		var ny := 14
		var p := func(i: int, j: int) -> Vector3:
			var a := float(i) / nx
			var b := float(j) / ny
			var fold := 0.018 * sin(a * 31.0 + b * 1.6) * smoothstep(0.0, 0.5, b) + 0.012 * sin(a * 13.0 + 1.0) * b
			return Vector3((a - 0.5) * (w + 0.26 - 0.06 * b), h / 2.0 + 0.09 - b * (h + 0.3 + 0.05 * sin(a * 9.0)), 0.06 + fold + 0.015 * b)
		for j in ny:
			for i in nx:
				for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					st.set_uv(Vector2(float(q[0]) / nx * 3.0, float(q[1]) / ny * 2.4))
					st.add_vertex(p.call(q[0], q[1]))
		st.generate_normals()
		st.generate_tangents()
		add(linen, st.commit(), f)
		obox(paper_m, f, Vector3(0.3, 0.1, 0.1), Vector3(0.16, 0.1, 0.002), 0.0)      # a note pinned to it
		obox(cover_of(Color("8a2a24"), false), f, Vector3(0.3, 0.14, 0.104), Vector3(0.012, 0.012, 0.01), 0.0))
	if done:
		dust.visible = false

# ---------------------------------------------------------------- Wynn

func here() -> bool:
	var h := hour()
	return h >= 5.5 and h < 19.0

func _wynn() -> void:
	if DisplayServer.get_name() != "headless":
		wynn = Folk.load_folk("wynn", 1.6, 1.0)
		if wynn != null:
			Residents.lower_arms(wynn)
	if wynn == null:
		wynn = Node3D.new()
	wynn.name = "Ghost_wynn"
	room.add_child(wynn)
	wynn.position = HAUNT
	wynn.set_meta("sight_skip", true)
	if wynn.get_child_count() > 0:
		var idle := Node.new()
		idle.set_script(preload("res://scripts/npc_idle.gd"))
		wynn.add_child(idle)
	ghost_light = OmniLight3D.new()
	ghost_light.light_color = Color(0.55, 0.8, 1.0)
	ghost_light.omni_range = 4.5
	ghost_light.position = Vector3(0, 1.2, 0.3)
	ghost_light.shadow_enabled = false
	wynn.add_child(ghost_light)

func add_thing(label: String, p: Vector3, act: Callable, reach := 2.4, cone := 0.4) -> int:
	var i: int = room.data.ix.size()
	room.data.ix.append({"label": label, "enabled": true, "kind": "point", "range": reach, "loop": 0, "cone": cone, "wide": false, "level": 0, "pos": [p.x, p.y, p.z],
		"steps": [{"dur": 0.1, "tracks": [], "lights": [], "events": [], "labels": {}, "enabled": {}, "mode": "walk", "level": 0, "label": label}]})
	room.labels.append(label)
	room.enabled.append(true)
	room.cursor.append(0)
	spots[i] = act
	return i

func owns(i: int) -> bool:
	return spots.has(i)

func take(i: int) -> void:
	spots[i].call()

func _things() -> void:
	talk_ix = add_thing("talk to Wynn", HAUNT + Vector3(0, 1.35, 0), _talk, 2.8)
	page_ix = add_thing("read the unfinished catalogue", DESK + Vector3(-0.62, 0.03, -0.16), _page, 2.2, 0.3)
	add_thing("look at the pale teacup", DESK + Vector3(-0.3, 0.05, 0.24), func(): room.say("You can see the desk through it. It is full, and it is very slightly steaming, and it has been since before the desk was made.", 5.5), 1.9, 0.2)
	add_thing("read the brass tag on the press", Vector3(8.0, 1.5, 0.64), _mark.bind("press"), 2.2, 0.3)
	add_thing("read the brass tag on the scroll rack", Vector3(8.0, 1.2, 8.72), _mark.bind("scrolls"), 2.2, 0.3)
	add_thing("look in the box of confiscated things", Vector3(10.32, 1.05, 7.0), _mark.bind("box"), 2.2, 0.35)
	plan_ix = add_thing("lift the corner of the dust sheet", Vector3(0.1, PLAN.y, PLAN.x), _look_plan, 2.6, 0.45)
	_labels()
	_recall.call_deferred()

func _labels() -> void:
	if done:
		room.labels[page_ix] = "read the finished page"
		room.labels[plan_ix] = "look at the plan with the extra room"
	elif found.size() >= 3:
		room.labels[page_ix] = "finish the page with Wynn" if here() else "finish the page"

func _mark(which: String) -> void:
	var t: String = {"press": "A little brass tag, green at the edges: '%s'. The ledgers behind it are the oldest in the room, and someone has knitted them a draught excluder.",
		"scrolls": "A brass tag hangs from the corner of the rack: '%s'. You put your ear to it. It is.",
		"box": "Squeaking quills. A false nose. Marbles that roll uphill. The label says, in a small upright hand: '%s. To be given back on the last day, if they ask nicely.'"}[which]
	t = t % MARKS[which]
	var fresh := not found.has(which)
	found[which] = true
	if fresh and not done:
		_remember()
		_labels()
		if found.size() == 3:
			t += "\nThat is three shelf marks. The catalogue on the desk had three gaps in it."
	room.say(t, 9.0 if fresh and found.size() == 3 else 6.0)

## the marks you have read are kept with the rest of what you have discovered (scripts/discover.gd), so a page half done waits for you
func _recall() -> void:
	var disc := room.get_node_or_null("Discoveries")
	if disc == null or Slot.testing(self):
		return
	disc._recall()
	var kept = Disc.memory.get("archive_marks")
	if kept is Dictionary:
		for k in kept:
			if MARKS.has(k):
				found[k] = true
		_labels()

func _remember() -> void:
	var disc := room.get_node_or_null("Discoveries")
	if disc == null or Slot.testing(self):
		return
	disc._recall()
	Disc.memory["archive_marks"] = found.duplicate()
	disc._remember()

func _page() -> void:
	var m := func(k: String) -> String: return "[i]%s[/i]" % MARKS[k] if done or found.has(k) else "[color=#a08868]. . . . . . . .[/color]"
	var body := "[font_size=24]A Catalogue of the Archive, continued[/font_size]\n\n[b]4,012.[/b] The oldest ledgers. Iron-bound. Arrivals, departures, and one page about a goose. Shelf: %s\n\n[b]4,013.[/b] Scrolls, cedar rack. The third from the end. Shelf: %s\n\n[b]4,014.[/b] Things taken off students, and why. Shelf: %s\n\n" % [m.call("press"), m.call("scrolls"), m.call("box")]
	if done:
		room.read([body + "[b]4,015.[/b] A plan of the castle, with every room in it. [i]West wall, uncovered.[/i]\n\nThe last line is in two hands, and one of them is yours."])
		return
	if found.size() < 3:
		room.read([body + "[b]4,015.[/b] A plan of the castle. Every room but one.\n\nThe ink has faded to the colour of tea. In the margin, very small: [i]I know perfectly well where they all are. I only never got round to writing it down. The shelves have brass tags. W.[/i]"])
		return
	done = true
	slip = 0.0
	Journal.add(self, "dungeon-archive", DONE, "Finished a page of the Archive's catalogue with Wynn. She took the dust sheet off a plan of the castle with one more room in it than anybody else ever drew: small, beside the Study, and raining." if here()
		else "Finished a page of Wynn's catalogue while she was out. The dust sheet slid off the plan on the wall by itself. There is one more room in it than there should be: small, beside the Study, and raining.", "secret")
	room.say("Wynn   There. Two hundred years, and it only wanted somebody to read me the labels. Now, you had better see 4,015. I've never shown anyone." if here()
		else "You write in the three marks. The ink dries blue. Behind you, a dust sheet slides off the wall all by itself.", 8.0)
	_labels()

func _look_plan() -> void:
	if not done:
		room.say("A plan of the castle, cut through like a cake. The note pinned to the sheet says: 'Not until the page is finished. W.'", 5.5)
		return
	room.say("Every room, from the cellars to the roofs. And beside the Study, in blue ink that is still wet, a small one with rain in it. 'Only when it rains,' says the margin. 'Knock.'", 7.0)

func _talk() -> void:
	if not done and found.size() >= 3:
		_page()
		return
	var line: String = LINES[talks % LINES.size()]
	if talks == 1 and not done:
		line = "You might help me, if you like. There's a page of the catalogue on the desk that I never finished. Three shelf marks. The shelves have brass tags; I can't seem to pick up the pen."
	elif done and talks % LINES.size() == 0:
		line = "Oh, hello! Have you been to it yet? The little room. I used to sit in there with the window open. It doesn't have a window. You'll see."
	talks += 1
	room.say("Wynn   " + line, 8.0)
	Journal.add(self, "dungeon-archive", "archive:met_wynn", "Met Wynn in the Dungeon Archive, keeping two hundred years of other people's paper in order.", "talk")

func _process(delta: float) -> void:
	super(delta)
	if wynn == null:
		return
	var on := here()
	wynn.visible = on
	if talk_ix >= 0 and room.enabled[talk_ix] != on:
		room.enabled[talk_ix] = on
		_labels()
	if on:      # she floats, she turns to you when you are near, and to her page when you are not
		var bob := 0.05 + 0.035 * sin(t * 0.9)
		wynn.position = HAUNT + Vector3(0.1 * sin(t * 0.23), bob, 0.06 * sin(t * 0.31))
		var cam := room.get_viewport().get_camera_3d()
		var to := DESK - wynn.position
		if cam != null and cam.global_position.distance_to(wynn.global_position) < 3.6:
			to = room.to_local(cam.global_position) - wynn.position
		wynn.rotation.y = lerp_angle(wynn.rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 1.8))
		ghost_light.light_energy = 0.9 + 0.15 * sin(t * 0.9)
	cup_m.emission_energy_multiplier = 0.45 + 0.15 * sin(t * 0.9)
	if slip >= 0.0 and dust.visible:
		slip += delta
		var k := clampf(slip / 1.6, 0.0, 1.0)
		dust.position.y = -1.7 * k * k
		dust.position.x = 0.12 * k
		if k >= 1.0:
			dust.visible = false
	room_mark.albedo_color = Color(0.01, 0.07, 0.2).lerp(Color(0.03, 0.2, 0.36), 0.5 + 0.5 * sin(t * 1.4))      # wet ink

func check(c) -> void:
	if done:      # (a saved game that has done it already)
		return
	var h := hour()
	Weather.set_hour(room, 11.0)
	await c.wait(0.4)
	c.ok("Wynn is in her Archive by day", wynn.visible and room.enabled[talk_ix])
	room.use(page_ix)
	await c.wait(0.3)
	c.ok("the page has gaps, and says where to look", room.panel.visible and not done)
	room.close_page()
	for i in spots:
		if str(room.labels[i]).begins_with("read the brass tag") or str(room.labels[i]).begins_with("look in the box"):
			room.use(i)
			await c.wait(0.3)
	c.ok("three marks found, and the page can be finished", found.size() == 3 and room.labels[page_ix] == "finish the page with Wynn", room.labels[page_ix])
	room.use(page_ix)
	await c.wait(2.4)
	c.ok("it is finished, and the plan is uncovered", done and not dust.visible and room.labels[plan_ix].begins_with("look at the plan"))
	Weather.set_hour(room, 22.0)
	await c.wait(0.4)
	c.ok("and after dusk she is out", not wynn.visible and not room.enabled[talk_ix])
	Weather.set_hour(room, h)
