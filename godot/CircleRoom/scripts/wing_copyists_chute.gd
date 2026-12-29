extends "res://scripts/small_dress.gd"
## The Copyists' Chute, working (29 Dec 2026): the shortcut between the Bindery and the Scriptorium, whose panelled walls
## and green carpet are the rune-library style's. All that stood in it was a plain orange box for the hand-cart. Now a
## narrow iron track runs along the north wall from end to end between two padded buffers, and the cart on it is a cart:
## iron wheels, a raked oak tray with brass corners, a push bar, a load of mended books. Over the track at the Bindery end
## a shelf of books waits to go up; at the Scriptorium's a shelf of fresh copies and a crate of ink waits to come down; a
## brass bell wire runs between the two. Half way along is the patch of bare plaster with the chalk on it. On the south
## wall candle sconces take turns with the copyists' four sample capitals.
## Push the cart and it does what it says: away down the track, and back a little later with a biscuit. It waits for you if
## you stand in its way. `--nochutedress` shows the old room.

const TRACK := 0.31      # the middle of the track, from the north wall
const GAUGE := 0.24
const HOME := 8.0
const FAR := 19.5
const ENDS := [1.72, 20.28]
const AWAY := 12.0       # seconds down, and back

var cart: Node3D
var axles: Array = []
var biscuit: Node3D
var run := -1.0          # where the trip is, in seconds (-1: at home)
var held := 0.0
var cells_home := ""
var cells_away := ""
var _rumble := 0.0

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nochutedress"):
		return
	cfg = {"L": 22.0, "W": 1.6, "H": 2.4, "seed": 31}
	build_props_only(r)
	prop_materials()
	warm_oaks(Color("a88660"), Color("6e5240"))
	soften_lamps()
	paper_m = paper_m.duplicate()      # (the room's camera is opened wide for its dim lamps: white paper would burn out)
	paper_m.albedo_color = Color("b4a68a")
	picture("chute_letters").albedo_color = Color(0.62, 0.62, 0.62)
	picture("chute_chalk", 0.95).albedo_color = Color(0.8, 0.8, 0.8)
	hide_nodes(["prop_hand_cart"])
	open_rect(7.2, 0.32, 8.8, 0.8)      # (while the cart is away)
	_track()
	_shelves()
	_bell_wire()
	_chalk()
	_south_wall()
	flush()
	cells_away = room.data.grid.levels[0].cells
	block_rect(HOME - 0.07, TRACK, 1.24, 0.4)
	cells_home = room.data.grid.levels[0].cells
	cart = own_node("chute_cart", _cart_body)
	pivot_at(cart, Vector3(HOME, 0.0, TRACK))
	for x in [-0.3, 0.3]:
		var a := own_node("chute_axle", func(): _axle(HOME + x))
		pivot_at(a, Vector3(HOME + x, 0.115, TRACK))
		a.reparent(cart)
		axles.append(a)
	biscuit = own_node("chute_biscuit", _biscuit)
	pivot_at(biscuit, Vector3(HOME, 0.0, TRACK))
	biscuit.reparent(cart)
	biscuit.visible = false

# ------------------------------------------------------------------ the track and what is along it

func _track() -> void:
	for s in [-1.0, 1.0]:
		var z: float = TRACK + s * GAUGE / 2.0
		span(iron, Vector3(ENDS[0], 0.0, z - 0.02), Vector3(ENDS[1], 0.018, z + 0.02), 0.002)
		span(iron, Vector3(ENDS[0], 0.018, z - 0.008), Vector3(ENDS[1], 0.045, z + 0.008), 0.003)
	var x: float = ENDS[0] + 0.25
	while x < ENDS[1]:
		span(oak_dark, Vector3(x - 0.04, 0.0, TRACK - 0.18), Vector3(x + 0.04, 0.014, TRACK + 0.18), 0.003)
		x += 0.5
	var pad := cloth_of("book_leather", Color("7a4a2a"), 0.2)
	for k in 2:      # a buffer at each end: two stout posts, a beam, a stuffed leather pad
		var e: float = ENDS[k]
		var s := 1.0 if k == 0 else -1.0
		for q in [-1.0, 1.0]:
			span(oak_dark, Vector3(e - s * 0.1, 0.0, TRACK + q * 0.12 - 0.03), Vector3(e - s * 0.03, 0.36, TRACK + q * 0.12 + 0.03), 0.008)
			beam(oak_dark, Vector3(e - s * 0.28, 0.015, TRACK + q * 0.12), Vector3(e - s * 0.07, 0.26, TRACK + q * 0.12), 0.04, 0.005)
		span(oak, Vector3(e - s * 0.03, 0.2, TRACK - 0.17), Vector3(e + s * 0.02, 0.34, TRACK + 0.17), 0.01)
		osoft(pad, Transform3D.IDENTITY, Vector3(e + s * 0.045, 0.27, TRACK), Vector3(0.06, 0.12, 0.3), 0.028, 0.0)
		block_rect(e - s * 0.12, TRACK, 0.3, 0.3)

## the two landings: a shelf over the track where the cart is loaded, a painted word on its edge
func _shelves() -> void:
	var y := 0.98
	wall_shelf("n", 2.35, 3.95, y, 0.27, oak)
	wall_shelf("n", 18.05, 19.65, y, 0.27, oak)
	for x in [3.15, 18.85]:
		block_rect(x, 0.12, 1.62, 0.28)
	var f := frame("n")
	# at the Bindery: mended books, tied in bundles, and a row waiting between two ends
	for k in 2:
		_bundle(f * Transform3D(Basis(Vector3.UP, 0.12 - k * 0.2), Vector3(2.6 + k * 0.3, y, 0.135)), 5 + k)
	books(f, 3.12, 3.72, y, 0.23, 71, 0.25, 0.17)
	for u in [3.09, 3.76]:
		wspan(oak_dark, f, Vector3(u - 0.012, y, 0.05), Vector3(u + 0.012, y + 0.17, 0.22), 0.006)
	# at the Scriptorium: fresh copies in ribbon, and the crate of ink to go down
	for k in 3:
		_copies(f * Transform3D(Basis(Vector3.UP, -0.08 + k * 0.1), Vector3(18.3 + k * 0.25, y, 0.135)), 0.05 + 0.025 * ((k * 2) % 3), [Color("8a2036"), Color("35508a"), Color("3f6a48")][k])
	var c := f * Transform3D(Basis.IDENTITY, Vector3(19.26, y, 0.135))
	for s in [-1.0, 1.0]:
		ospan(oak_dark, c, Vector3(-0.2, 0.0, s * 0.092 - 0.006), Vector3(0.2, 0.085, s * 0.092 + 0.006), 0.003)
		ospan(oak_dark, c, Vector3(s * 0.2 - 0.006, 0.0, -0.09), Vector3(s * 0.2 + 0.006, 0.12, 0.09), 0.003)
	ospan(oak_dark, c, Vector3(-0.2, 0.0, -0.09), Vector3(0.2, 0.01, 0.09), 0.0)
	for i in 4:
		for j in 2:
			bottle(c, Vector3(-0.145 + i * 0.097, 0.01, -0.044 + j * 0.088), "square-shoulder", [Color(0.08, 0.1, 0.3, 0.9), Color(0.35, 0.06, 0.08, 0.9), Color(0.06, 0.2, 0.12, 0.9), Color(0.06, 0.05, 0.08, 0.92)][(i + j) % 4], 1.05)

## a bundle of books lying flat, tied both ways with string
func _bundle(xf: Transform3D, n: int) -> void:
	var y := 0.0
	var tints := [Color("6a2a24"), Color("2e4a3a"), Color("3a3a5a"), Color("7a5a2a"), Color("4a2a3a"), Color("2a3a4a")]
	for i in n:
		var th := rng.randf_range(0.024, 0.042)
		var t := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(0.115, y + th / 2.0, 0.0))
		book(xf * t, th, 0.23, 0.165, tints[(i + n) % 6], i % 2 == 0)
		y += th
	var string_m := cloth_of("linen", Color("d8ccb0"), 0.05)
	obox(string_m, xf, Vector3(0, y / 2.0, 0), Vector3(0.24, y + 0.006, 0.004), 0.0)
	obox(string_m, xf, Vector3(0, y / 2.0, 0), Vector3(0.004, y + 0.006, 0.176), 0.0)

## a stack of written sheets, squared up and tied with a ribbon
func _copies(xf: Transform3D, h: float, c: Color) -> void:
	for i in 3:
		obox(paper_m, xf, Vector3(0, h * (i + 0.5) / 3.0, 0), Vector3(0.17, h / 3.0 - 0.0006, 0.215), 0.0008, rng.randf_range(-0.03, 0.03))
	var r := cloth_of("crepe_satin", c, 0.1)
	obox(r, xf, Vector3(0, h / 2.0, 0), Vector3(0.178, h + 0.003, 0.014), 0.001)
	obox(r, xf, Vector3(0, h / 2.0, 0), Vector3(0.014, h + 0.003, 0.224), 0.001)
	for s in [-1.0, 1.0]:
		add(r, torus_mesh(0.016, 0.0035, 14, 6), xf * Transform3D(Basis(Vector3.UP, s * 0.5).scaled_local(Vector3(1.4, 1.2, 0.7)), Vector3(s * 0.022, h + 0.006, 0)))

## the bell wire: a brass wire through eyes along the wall, a pull and a spring bell at either end
func _bell_wire() -> void:
	var y := 1.86
	rod(brass, Vector3(2.6, y, 0.05), Vector3(19.4, y, 0.05), 0.0035, 5)
	var x := 3.4
	while x < 19.0:
		if absf(x - 14.0) > 0.2:
			ring(brass, Vector3(x, y, 0.05), 0.011, 0.003, Basis(Vector3(0, 0, 1), PI / 2.0), 10)
			rod(brass, Vector3(x, y - 0.011, 0.0), Vector3(x, y - 0.011, 0.05), 0.0035, 5)
		x += 1.7
	for k in 2:
		var bx: float = [2.6, 19.4][k]
		var s: float = [-1.0, 1.0][k]
		rib(iron, [Vector3(bx, y, 0.05), Vector3(bx + s * 0.05, y + 0.05, 0.06), Vector3(bx + s * 0.12, y + 0.05, 0.075), Vector3(bx + s * 0.15, y + 0.0, 0.08)], 0.012, 0.003, 0.001)
		rod(iron, Vector3(bx, y + 0.01, 0.0), Vector3(bx, y + 0.01, 0.05), 0.006, 6)
		turned(brass, PackedVector2Array([Vector2(0.046, -0.075), Vector2(0.05, -0.07), Vector2(0.034, -0.045), Vector2(0.028, -0.018), Vector2(0.014, -0.004), Vector2(0.0, 0.0)]), Vector3(bx + s * 0.15, y, 0.08), 18)
		turned(brass, PackedVector2Array([Vector2(0.0, -0.088), Vector2(0.007, -0.082), Vector2(0.003, -0.07), Vector2(0.002, -0.02), Vector2(0.0, -0.02)]), Vector3(bx + s * 0.15, y, 0.08), 8)
		rod(cloth_of("linen", Color("a83a3a"), 0.05), Vector3(bx, y, 0.05), Vector3(bx, y - 0.34, 0.05), 0.006, 6)      # the pull
		turned(oak_dark, PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.014, -0.055), Vector2(0.018, -0.035), Vector2(0.01, -0.01), Vector2(0.0, 0.0)]), Vector3(bx, y - 0.34, 0.05), 12)

## the plaster left bare where the panelling stops for a moment, and what is chalked on it
func _chalk() -> void:
	var f := frame("n")
	var u0 := 13.28
	var u1 := 14.72
	var v0 := 0.8
	var v1 := 1.61
	var m := picture("chute_chalk", 0.95)
	sheet(m, f * Transform3D(Basis.IDENTITY, Vector3((u0 + u1) / 2.0, (v0 + v1) / 2.0, 0.024)), u1 - u0, v1 - v0)
	for e in [[u0 - 0.06, v0 - 0.06, u1 + 0.06, v0], [u0 - 0.06, v1, u1 + 0.06, v1 + 0.06], [u0 - 0.06, v0, u0, v1], [u1, v0, u1 + 0.06, v1]]:
		wspan(oak, f, Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.045), 0.012)
	wspan(oak, f, Vector3(u0 - 0.02, v0 - 0.075, 0.0), Vector3(u1 + 0.02, v0 - 0.05, 0.08), 0.005)      # a ledge for the chalk
	for k in 3:
		rod(Kit.flat([Color("f4f2ea"), Color("b04838"), Color("f4f2ea")][k], 0.95), f * Vector3(13.9 + k * 0.08, v0 - 0.043, 0.055), f * Vector3(13.95 + k * 0.08, v0 - 0.043, 0.062), 0.006, 8)

## sconces and the sample capitals, turn about, every metre and a half
func _south_wall() -> void:
	for x in [2.0, 8.0, 11.0, 14.0, 20.0]:
		var u := u_of("s", x)
		wall_sconce("s", u, 1.62, 0.11)
		var p := frame("s") * Vector3(u, 1.62, 0.11)
		flames.append([candle(p, 0.13, 0.013), x])
		glow(p + Vector3(0, 0.16, -0.16), Color(1.0, 0.74, 0.46), 0.8, 3.6)
	var m := picture("chute_letters", 0.9)
	var k := 0
	for x in [15.5, 12.5, 9.5, 6.5]:      # read as you go down to the Bindery, west: W, R, E, N
		var f := frame("s") * Transform3D(Basis.IDENTITY, Vector3(u_of("s", x), 1.4, 0.0))
		sheet(m, f * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.021)), 0.3, 0.4, Rect2(0.25 * k, 0.0, 0.25, 1.0))
		ospan(oak_dark, f, Vector3(-0.16, -0.21, 0.0), Vector3(0.16, 0.21, 0.02), 0.002)
		for e in [[-0.185, -0.235, 0.185, -0.2], [-0.185, 0.2, 0.185, 0.235], [-0.185, -0.2, -0.15, 0.2], [0.15, -0.2, 0.185, 0.2]]:
			ospan(oak, f, Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.032), 0.007)
		k += 1

# ------------------------------------------------------------------ the cart

func _cart_body() -> void:
	var xf := Transform3D(Basis.IDENTITY, Vector3(HOME, 0.0, TRACK))
	for z in [-0.075, 0.075]:      # the frame, the axle boxes on it
		ospan(oak_dark, xf, Vector3(-0.47, 0.15, z - 0.022), Vector3(0.47, 0.2, z + 0.022), 0.006)
		for x in [-0.3, 0.3]:
			ospan(iron, xf, Vector3(x - 0.035, 0.09, z - 0.016), Vector3(x + 0.035, 0.155, z + 0.016), 0.006)
	for x in [-0.47, 0.47]:
		ospan(oak_dark, xf, Vector3(x - 0.025, 0.15, -0.11), Vector3(x + 0.025, 0.2, 0.11), 0.006)
	for i in 4:      # the tray's floor boards
		ospan(oak, xf, Vector3(-0.46 + i * 0.23 + 0.002, 0.2, -0.16), Vector3(-0.23 + i * 0.23 - 0.002, 0.218, 0.16), 0.003)
	for s in [-1.0, 1.0]:      # its raked sides and ends
		add(oak, block_mesh(Vector3(1.0, 0.2, 0.018), 0.004), xf * Transform3D(Basis(Vector3(1, 0, 0), s * 0.16), Vector3(0, 0.312, s * 0.175)))
		add(oak_dark, block_mesh(Vector3(1.05, 0.024, 0.034), 0.006), xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.415, s * 0.192)))
		add(oak, block_mesh(Vector3(0.018, 0.2, 0.34), 0.004), xf * Transform3D(Basis(Vector3(0, 0, 1), -s * 0.16), Vector3(s * 0.485, 0.312, 0)))
		add(oak_dark, block_mesh(Vector3(0.034, 0.024, 0.39), 0.006), xf * Transform3D(Basis.IDENTITY, Vector3(s * 0.503, 0.415, 0)))
		for q in [-1.0, 1.0]:      # brass at the corners
			add(brass, block_mesh(Vector3(0.05, 0.17, 0.005), 0.001), xf * Transform3D(Basis(Vector3(1, 0, 0), s * 0.16), Vector3(q * 0.47, 0.31, s * 0.187)))
	for s in [-1.0, 1.0]:      # the push bar at the Bindery end
		rib(iron, [xf * Vector3(-0.5, 0.3, s * 0.13), xf * Vector3(-0.56, 0.5, s * 0.13), xf * Vector3(-0.63, 0.78, s * 0.13), xf * Vector3(-0.64, 0.84, s * 0.12)], 0.016, 0.016, 0.004)
	orod(oak, xf, Vector3(-0.64, 0.84, -0.15), Vector3(-0.64, 0.84, 0.15), 0.016, 12)
	# the load: a row of mended books on their tails, a tied bundle, a parcel
	books(xf, -0.44, 0.02, 0.218, 0.1, 23, 0.27, 0.19, [Color("6a2a24"), Color("2e4a3a"), Color("7a5a2a")])
	_bundle(xf * Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.17, 0.218, 0.0)), 4)
	parcel(xf, Vector3(0.385, 0.288, 0.0), Vector3(0.15, 0.14, 0.24), 0.0, 3)

## one axle with its two wheels: flanged iron, six spokes
func _axle(x: float) -> void:
	var c := Vector3(x, 0.115, TRACK)
	rod(iron, c + Vector3(0, 0, -0.15), c + Vector3(0, 0, 0.15), 0.01, 8)
	for s in [-1.0, 1.0]:
		var w := c + Vector3(0, 0, s * GAUGE / 2.0)
		var turn := Basis(Vector3(1, 0, 0), PI / 2.0)
		add(iron, torus_mesh(0.062, 0.0085, 26, 8), Transform3D(turn.scaled_local(Vector3(1, 1.6, 1)), w))
		add(iron, torus_mesh(0.07, 0.005, 26, 6), Transform3D(turn, w - Vector3(0, 0, s * 0.013)))
		turned(iron, PackedVector2Array([Vector2(0.0, -0.018), Vector2(0.02, -0.018), Vector2(0.02, 0.018), Vector2(0.0, 0.018)]), w, 12, turn)
		for k in 6:
			var a := TAU * k / 6.0
			rod(iron, w, w + Vector3(cos(a), sin(a), 0) * 0.058, 0.0055, 6)

## the lavender biscuit nobody ordered, on a saucer on top of the parcel
func _biscuit() -> void:
	var c := Vector3(HOME + 0.385, 0.366, TRACK)
	turned(enamel_m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.06, 0.012), Vector2(0.058, 0.014), Vector2(0.034, 0.004), Vector2(0.0, 0.004)]), c, 24)
	turned(cloth_of("rough_linen", Color("d8a860"), 0.05), PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.034, 0.004), Vector2(0.037, 0.009), Vector2(0.033, 0.015), Vector2(0.0, 0.017)]), c, 20)
	for k in 9:
		var a := k * 2.4
		var r := 0.0085 * sqrt(float(k))
		add(Kit.flat(Color("7a5aa8"), 0.8), block_mesh(Vector3(0.006, 0.002, 0.0025), 0.0005), Transform3D(Basis(Vector3.UP, a), c + Vector3(cos(a) * r, 0.0172, sin(a) * r)))

# ------------------------------------------------------------------ its run

var pushed := -1      # the thing you pushed it with

func used(i: int, step: Dictionary) -> void:
	if str(step.label).begins_with("push the hand-cart") and cart != null and run < 0.0:
		run = 0.0
		room.enabled[i] = false      # nothing to push till it is home again
		pushed = i
		biscuit.visible = false
		room.data.grid.levels[0].cells = cells_away      # nothing stands there now
		room.sfx("../door_stone", 0, -16.0, 1.5)

func _process(delta: float) -> void:
	super(delta)
	if cart == null or run < 0.0:
		return
	var here := _place(run)
	var there := _place(run + delta)
	if _in_its_way(here, there):
		held += delta      # it stops and waits, politely
		return
	held = 0.0
	run += delta
	if run > AWAY + 2.0:
		biscuit.visible = true
	cart.position.x = there
	for a in axles:
		a.rotation.z -= (there - here) / 0.07
	cart.position.y = 0.0015 * sin(there * 25.0) if absf(there - here) > 0.0001 else 0.0
	_rumble -= delta
	if _rumble <= 0.0 and absf(there - here) > delta * 0.3:      # the wheels over the sleepers, fainter as it goes
		_rumble = 0.42
		var d: float = absf(room.player.position.x - there) if room.player != null else 6.0
		room.sfx("../door_stone", 0, -21.0 - d * 0.9, randf_range(2.2, 2.5))
	if run >= 2.0 * AWAY + 4.0:
		run = -1.0
		if pushed >= 0:
			room.enabled[pushed] = true
		cart.position = Vector3(HOME, 0.0, TRACK)
		room.data.grid.levels[0].cells = cells_home
		if room.player != null and room.player.seat.is_empty():      # whoever followed it in is put clear of it
			room.player._step_clear()
		room.sfx("tea/cup_clink_1", 0, -14.0, 1.2)

## (wing_check.gd) the cart goes, waits for you if you stand on its track, comes home with the biscuit, and its floor is
## open while it is away
func check(c: Node) -> void:
	if cart == null:
		return
	run = -1.0
	cart.position.x = HOME
	used(0, {"label": "push the hand-cart"})
	var cell_ := func() -> bool: return room.player.cell(HOME, 0.4, 0)
	c.ok("the cart: pushed, it leaves its place walkable", run == 0.0 and cell_.call())
	var was: Vector3 = room.player.position
	room.player.position = Vector3(HOME + 1.0, was.y, TRACK + 0.2)
	_process(0.1)
	var waited := cart.position.x
	c.ok("the cart: it waits for you on the track", waited < HOME + 0.01, waited)
	room.player.position = Vector3(2.0, was.y, 1.0)
	var most := HOME
	for i in 600:
		_process(0.05)
		most = maxf(most, cart.position.x)
		if run < 0.0:
			break
	room.player.position = was
	c.ok("the cart: to the far buffer and home with a biscuit", most > FAR - 0.05 and run < 0.0 and absf(cart.position.x - HOME) < 0.001 and biscuit.visible and not cell_.call(), [most, cart.position.x])

## where it is on the track, `s` seconds after the push: away, a pause at the far buffer, home again
func _place(s: float) -> float:
	var k := 0.0
	if s < AWAY:
		k = _ease(s / AWAY)
	elif s < AWAY + 4.0:
		k = 1.0
	else:
		k = 1.0 - _ease(minf((s - AWAY - 4.0) / AWAY, 1.0))
	return lerpf(HOME, FAR, k)

func _ease(x: float) -> float:      # off with a push, rolling, slowing to a stop
	return x * x * (3.0 - 2.0 * x) * 0.6 + x * 0.4 if x < 1.0 else 1.0

func _in_its_way(here: float, there: float) -> bool:
	if room.player == null or absf(there - here) < 0.00001:
		return false
	var p: Vector3 = room.player.position
	if p.z > TRACK + 0.48:
		return false
	var ahead := (p.x - here) * signf(there - here)
	return ahead > 0.0 and ahead < 1.15 or (absf(p.x - here) < 0.75 and p.z < TRACK + 0.38)      # (nor does it roll on through you from the side)
