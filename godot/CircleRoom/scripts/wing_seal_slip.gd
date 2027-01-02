extends "res://scripts/hidden_room.gd"
## The Seal Slip (down the hatch in the Boathouse): a sea cave, and a seal called Bannock. Strike one of the three
## hanging stones to tell her where to dive (the long stone: the kelp bed; the middle: the wreck; the short: the deep).
## At high tide throw her a herring: she dives, and comes back with something laid on the ledge. Shelve it in a niche;
## a thing you already have she takes back, offended. One fetch a tide. At low tide she is asleep on the rock, and will
## have her chin scratched. Thirty gifts, ten a diving ground; some only in storms, some only at night.

const GROUNDS := ["the kelp bed", "the wreck", "the deep"]
const GIFTS := [
	["a left boot", "a mermaid's purse", "a crab claw, very clean", "a green glass float", "a razor shell", "a ribbon of kelp tied in a bow", "a sea-urchin's shell", "a cork with a face drawn on", "storm wrack: a tangle with a starfish in it", "a glowing sea-gooseberry in a shell of water"],
	["a brass button", "a spoon with the castle crest", "a bottle with a note that just says 'hello'", "a ship's biscuit, intact", "a pewter mug", "a key to nothing", "a porthole ring", "a clay pipe", "storm wrack: a length of gilded rail", "a lantern glass that still holds a little light"],
	["a perfectly round stone", "a white pebble with a hole", "a tooth the size of your thumb", "a blue marble", "a pearl, small and lopsided", "an anchor the length of a finger", "a black shell that hums", "a stone shaped like a seal", "storm wrack: a lump of sea-coal", "a jar of cold light from the bottom"]]

var water: MeshInstance3D
var seal: Node3D
var pup: Node3D
var gift: MeshInstance3D
var shelf: Node3D
var stones := []
var dive := -1.0
var sea: AudioStreamPlayer

func _init() -> void:
	KEYS = {"strike the long stone": "s0", "strike the middle stone": "s1", "strike the short stone": "s2", "throw her a herring": "fish",
		"shelve what she brought": "shelve", "scratch her chin": "chin", "look at the row of left boots": "boots"}

func build() -> void:
	if not state.get("have") is Array:
		state.have = []
	state.ground = int(state.get("ground", 0))
	state.fish = int(state.get("fish", 0))
	var rock := _shade("cave_rock")
	_cave(rock)
	water = box(root, Vector3(7.0, 0.05, 2.9), _shade("cave_water"), Vector3(3.5, -0.3, 4.6))
	box(root, Vector3(7.0, 1.0, 2.9), mat(Color(0.02, 0.07, 0.07), 0.9), Vector3(3.5, -1.4, 4.6))
	lamp(root, Vector3(3.5, 0.2, 4.8), Color(0.3, 0.9, 0.7), 1.2, 5.0)      # green light coming up through the water
	mouth_light = lamp(root, Vector3(3.5, 1.6, 5.5), Color(0.7, 0.85, 0.9), 1.0, 6.0)      # the cave mouth
	for k in 7:      # an irregular edge (kept low: the sitter's boots hang over it)
		_boulder(rock, Vector3(0.4 + k * 1.05, -0.22, 3.2 + (k % 2) * 0.1), Vector3(0.62, 0.22 + (k % 3) * 0.04, 0.36), k)
	_boulder(rock, Vector3(6.3, -0.15, 3.75), Vector3(0.82, 0.34, 0.6), 11)      # the hauling-out rock
	# three slates on ropes
	for k in 3:
		var len := 0.75 - k * 0.2
		var x := 2.3 + k * 0.7
		rod(root, Vector3(x, 3.0, 2.7), Vector3(x, 1.5 + len * 0.5 + k * 0.1, 2.7), 0.008, mat(Color(0.6, 0.5, 0.35), 0.9))
		stones.append(box(root, Vector3(0.16, len, 0.04), mat(Color(0.32, 0.38, 0.44), 0.5), Vector3(x, 1.5 + k * 0.1, 2.7)))
	# eleven left boots, each chalked with a year
	for k in 11:
		box(root, Vector3(0.1, 0.22, 0.24), mat(Color.from_hsv(0.08, 0.3, 0.2 + (k % 3) * 0.06), 0.8), Vector3(0.22, 0.11, 0.8 + k * 0.2))
	# the niches
	shelf = Node3D.new()
	root.add_child(shelf)
	for k in 30:
		box(root, Vector3(0.2, 0.2, 0.02), mat(Color(0.3, 0.31, 0.29), 0.9), _niche(k) + Vector3(0, 0, -0.06))
	gift = ball(root, 0.07, mat(Color(0.9, 0.8, 0.5), 0.4, 0.0, 0.8), Vector3(4.6, 0.08, 2.9))
	gift.visible = state.has("held")
	seal = _seal(1.0)
	pup = _seal(0.5)
	pup.visible = false
	sea = bed("../sea_surf_distant", -10.0)
	_shelves()
	found("Found the Seal Slip under the Boathouse. Something sleek in the water is watching you.")
	later(1.5, func(): say("High tide. A grey whiskered head comes up out in the green and looks at you, then at the herring bucket, then at you." if _high() else "Low tide. On the flat rock, a seal is asleep, upside down, with every sign of satisfaction.", 5.0))

# ------------------------------------------------------------------ the cave itself (25 Dec 2026)
# The generated shell was a cream plaster box. Now: craggy wet rock with the water's green light crawling over it, a
# rock roof over the ledge, the boathouse's own floorboards over the water (lamplight in the cracks) on weedy piles,
# and the cave mouth open to the cove, with Gull Rock Light out in it.

var view: ShaderMaterial
var mouth_light: OmniLight3D
var noise := FastNoiseLite.new()

func _shade(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	return m

func light_scale(n: String) -> float:
	return 0.5 if n == "n_hemi" else 1.0

func _cave(rock: ShaderMaterial) -> void:
	noise.seed = 77
	noise.frequency = 1.0
	for m in room.find_children("*", "MeshInstance3D", true, false):
		var nm := str(m.name)
		if nm.begins_with("n_wall_") or nm.begins_with("n_floor") or nm.begins_with("n_ceiling") or nm.begins_with("skirt_") or nm.begins_with("cornice_"):
			m.visible = false
			m.set_meta("aim_hidden", true)
		elif nm.begins_with("prop_niche_wall"):
			m.material_override = rock
	# north: clear of the hatch you came by and of the niches
	_sheet(rock, Vector3(0, -0.1, 0), Vector3(7, 0, 0), Vector3(0, 3.1, 0), Vector3(0, 0, 1), 44, 22, func(p: Vector3) -> float:
		if (p.x < 1.65 and p.x > 0.35 and p.y < 1.3) or (p.x > 3.05 and p.x < 5.75 and p.y > 0.25 and p.y < 1.85):
			return -0.02
		return _bump(p, 0.3))
	# west (the boots stand along it) and east
	_sheet(rock, Vector3(0, -1.6, 0), Vector3(0, 0, 6), Vector3(0, 4.6, 0), Vector3(1, 0, 0), 38, 32, func(p: Vector3) -> float:
		return _bump(p, 0.06 if p.y < 0.45 and p.z < 3.1 else 0.36))
	_sheet(rock, Vector3(7, -1.6, 0), Vector3(0, 0, 6), Vector3(0, 4.6, 0), Vector3(-1, 0, 0), 38, 32, func(p: Vector3) -> float:
		return _bump(p, 0.45))
	# south: the mouth, a ragged arch onto the cove
	_sheet(rock, Vector3(0, -1.6, 6), Vector3(7, 0, 0), Vector3(0, 4.6, 0), Vector3(0, 0, -1), 56, 40, func(p: Vector3) -> float:
		return _bump(p, 0.5), func(p: Vector3) -> bool:
		var x := (p.x - 3.45) / 2.35
		return absf(x) < 1.0 and p.y < 2.45 * sqrt(1.0 - x * x * x * x) - 0.15 + noise.get_noise_2d(p.x * 1.9, p.y * 1.9) * 0.45)
	view = _shade("cave_view")
	box(root, Vector3(7.4, 4.4, 0.02), view, Vector3(3.5, 0.4, 6.06)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the ledge and its face down into the water
	_sheet(rock, Vector3(0, 0, 0), Vector3(7, 0, 0), Vector3(0, 0, 3.15), Vector3(0, 1, 0), 48, 22, func(p: Vector3) -> float:
		return noise.get_noise_2d(p.x * 2.6, p.z * 2.6) * 0.022 - 0.006)
	_sheet(rock, Vector3(0, -1.2, 3.12), Vector3(7, 0, 0), Vector3(0, 1.2, 0), Vector3(0, 0, 1), 44, 8, func(p: Vector3) -> float:
		return _bump(p, 0.2) if p.y < -0.05 else 0.0)
	# the rock roof over the ledge, hanging low at the corners, smooth where the slates' ropes are made fast
	_sheet(rock, Vector3(0, 3.0, 0), Vector3(7, 0, 0), Vector3(0, 0, 3.4), Vector3(0, -1, 0), 40, 22, func(p: Vector3) -> float:
		if p.x > 2.0 and p.x < 4.1 and p.z > 2.3:
			return 0.0
		var edge: float = clampf(absf(p.x - 3.5) / 3.5, 0.0, 1.0)
		return _bump(p, 0.25 + 0.4 * edge * edge))
	_boathouse_above()

## how far the rock stands proud at p: broad shoulders and small facets
func _bump(p: Vector3, depth: float) -> float:
	var n := noise.get_noise_3d(p.x * 1.1, p.y * 1.6, p.z * 1.1) * 0.9 + noise.get_noise_3d(p.x * 3.7 + 9.0, p.y * 3.7, p.z * 3.7) * 0.45
	return clampf(0.5 + n, 0.04, 1.0) * depth

## a faceted sheet of rock from `o`, spanning `u` and `v`, pushed along `out` by depth(p); `hole(p)` leaves cells out
func _sheet(m: Material, o: Vector3, u: Vector3, v: Vector3, out: Vector3, nu: int, nv: int, depth: Callable, hole := Callable()) -> void:
	var pts := []
	for j in nv + 1:
		for i in nu + 1:
			var p: Vector3 = o + u * (float(i) / nu) + v * (float(j) / nv)
			pts.append(p + out * float(depth.call(p)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)      # flat facets: broken stone, not dough
	var flip := u.cross(v).dot(out) > 0.0      # Godot's front faces wind clockwise
	for j in nv:
		for i in nu:
			if hole.is_valid() and hole.call(o + u * ((i + 0.5) / nu) + v * ((j + 0.5) / nv)):
				continue
			var a := j * (nu + 1) + i
			var b := a + nu + 1
			var tris := [a, b, a + 1, a + 1, b, b + 1] if flip else [a, a + 1, b, a + 1, b + 1, b]
			for k in tris:
				st.add_vertex(pts[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	root.add_child(mi)

func _boulder(m: Material, at: Vector3, r: Vector3, seed_: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings := 6
	var sides := 10
	var pt := func(i: int, j: int) -> Vector3:
		var th := PI * j / rings
		var ph := TAU * (i % sides) / sides
		var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
		var k := 1.0 if j == 0 or j == rings else 1.0 + noise.get_noise_3d(d.x * 2.0 + seed_, d.y * 2.0, d.z * 2.0) * 0.55
		return at + d * r * k
	for j in rings:
		for i in sides:
			for c in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				st.add_vertex(pt.call(c[0], c[1]))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	root.add_child(mi)

## the boathouse from underneath: boards with lamplight in the cracks, joists, and the piles going down into the green
func _boathouse_above() -> void:
	var wood := mat(Color(0.14, 0.1, 0.07), 0.85)
	var board := mat(Color(0.2, 0.14, 0.09), 0.9)
	var crack := mat(Color(1.0, 0.68, 0.34), 1.0, 0.0, 1.6)
	box(root, Vector3(7.0, 0.01, 2.7), crack, Vector3(3.5, 3.06, 4.65)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var z := 3.3
	var k := 0
	while z < 6.0:
		var w := 0.24 + 0.05 * (k % 3)
		box(root, Vector3(7.0, 0.06, w), board, Vector3(3.5, 3.0 + 0.008 * (k % 2), z + w / 2.0))
		z += w + 0.022
		k += 1
	for x in [0.85, 2.45, 4.45, 6.15]:
		box(root, Vector3(0.14, 0.2, 2.8), wood, Vector3(x, 2.87, 4.6))
	box(root, Vector3(7.0, 0.22, 0.18), wood, Vector3(3.5, 2.86, 3.32))
	var barnacle := mat(Color(0.55, 0.55, 0.5), 0.8)
	var kelp := mat(Color(0.09, 0.2, 0.1), 0.35)
	var i := 0
	for p in [Vector2(0.85, 4.1), Vector2(6.15, 4.4), Vector2(1.45, 5.45), Vector2(5.6, 5.4)]:
		var top := Vector3(p.x, 2.85, p.y)
		var lean := Vector3(0.06 if i % 2 == 0 else -0.05, 0.0, 0.03)
		rod(root, Vector3(p.x, -1.6, p.y) + lean, top, 0.12, wood)
		for b in 16:
			var a := b * 2.4
			var y := -0.42 + (b % 5) * 0.09
			ball(root, 0.018 + (b % 3) * 0.008, barnacle, Vector3(p.x + lean.x * (2.85 - y) / 4.45 + cos(a) * 0.12, y, p.y + lean.z + sin(a) * 0.12))
		for b in 5:
			var a := b * 1.37 + i
			box(root, Vector3(0.035, 0.3 + (b % 3) * 0.12, 0.008), kelp, Vector3(p.x + lean.x + cos(a) * 0.135, -0.14, p.y + lean.z + sin(a) * 0.135)).rotation.y = -a + PI / 2.0
		i += 1
	lamp(root, Vector3(3.5, 2.55, 4.3), Color(1.0, 0.72, 0.42), 0.9, 4.5)
	# a boat lantern hung over the ledge, so the niches and the bucket can be seen by
	var iron := mat(Color(0.08, 0.07, 0.06), 0.5, 0.4)
	var at := Vector3(4.5, 2.15, 1.25)
	rod(root, Vector3(at.x, 2.95, at.z), at + Vector3(0, 0.16, 0), 0.006, iron)
	for y in [-0.13, 0.13]:
		box(root, Vector3(0.2, 0.035, 0.2), iron, at + Vector3(0, y, 0))
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		rod(root, at + Vector3(c.x * 0.08, -0.13, c.y * 0.08), at + Vector3(c.x * 0.08, 0.13, c.y * 0.08), 0.008, iron)
	ball(root, 0.055, mat(Color(1.0, 0.72, 0.36), 1.0, 0.0, 3.0), at, Vector3(0.8, 1.3, 0.8)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp(root, at + Vector3(0, -0.22, 0), Color(1.0, 0.68, 0.36), 1.3, 4.5)

func _seal(s: float) -> Node3D:
	var n := Node3D.new()
	n.scale = Vector3(s, s, s)
	root.add_child(n)
	var grey := mat(Color(0.42, 0.44, 0.47), 0.35)
	ball(n, 0.3, grey, Vector3(0, 0, 0), Vector3(1.0, 0.85, 1.9))
	var head := Node3D.new()      # on its neck, so she can look at you
	head.name = "head"
	head.position = Vector3(0, 0.08, 0.38)
	n.add_child(head)
	ball(head, 0.2, grey, Vector3(0, 0.04, 0.12))
	for sx in [-0.08, 0.08]:
		ball(head, 0.03, mat(Color(0.03, 0.03, 0.04), 0.1), Vector3(sx, 0.12, 0.28))
	ball(head, 0.025, mat(Color(0.1, 0.08, 0.08), 0.3), Vector3(0, 0.04, 0.32))
	return n

func _niche(k: int) -> Vector3:
	return Vector3(3.35 + (k % 10) * 0.23, 0.55 + (k / 10) * 0.4, 0.42)

func _shelves() -> void:
	for c in shelf.get_children():
		c.queue_free()
	for h in state.have:
		var k := int(h)
		ball(shelf, 0.06, mat(Color.from_hsv(fposmod(k * 0.137, 1.0), 0.5, 0.85), 0.4, 0.0, 1.5 if k % 10 == 9 else 0.0), _niche(k))

## two high tides a castle day
func _high() -> bool:
	return fposmod(hour() - 3.0, 12.0) < 6.0

func _tide_no() -> int:
	return day() * 4 + int(fposmod(hour() - 3.0, 24.0) / 6.0)

func _bold() -> float:      # how near she comes: far out at first, at the ledge after five fish
	return clampf(int(state.fish) / 5.0, 0.0, 1.0)

func press(key: String, _i: int) -> void:
	match key:
		"s0", "s1", "s2":
			var k := int(key.right(1))
			state.ground = k
			note([-12.0, -7.0, -3.0][k], -4.0)
			var st: MeshInstance3D = stones[k]
			var sw := tw()
			sw.tween_property(st, "rotation:z", 0.25, 0.15)
			sw.tween_property(st, "rotation:z", -0.15, 0.3)
			sw.tween_property(st, "rotation:z", 0.0, 0.4)
			say("The slate rings, and the cave holds the note. %s" % ("Out in the water, Bannock turns her head: " + GROUNDS[k] + ", then." if _high() else "Bannock opens one eye, notes it for later (" + GROUNDS[k] + "), and shuts it again."), 4.0)
		"fish":
			if not _high():
				say("She is asleep on the rock. You do not throw herrings at a sleeping seal. Come back at high tide.", 4.0)
				return
			if dive >= 0.0:
				return
			if state.has("held"):
				say("She is waiting for you to shelve what she brought first. She has standards.", 3.5)
				return
			if int(state.get("tide", -1)) == _tide_no():
				say("She has had her herring this tide, and lies on her back in the swell, digesting. Next tide.", 4.0)
				return
			state.tide = _tide_no()
			state.fish = int(state.fish) + 1
			dive = 0.0
			sfx("tea/tea_pour", -4.0, 0.6)
			say("The herring turns over in the air. She has it before it lands, and goes down for %s without a ripple." % GROUNDS[int(state.ground)], 4.0)
		"shelve":
			if not state.has("held"):
				say("Thirty little niches cut in the rock. %d of them have something in. %s" % [state.have.size(), "Nothing on the ledge to shelve just now."], 3.5)
				return
			var g := int(state.held)
			state.erase("held")
			gift.visible = false
			if g in state.have:
				say("You have one of those. Bannock takes it back off the ledge, pointedly, and sinks with it. You have offended a seal.", 5.0)
			else:
				state.have.append(g)
				_shelves()
				sfx("tea/cup_clink_2", -10.0)
				say("Into a niche: %s. (%d of 30)" % [GIFTS[g / 10][g % 10], state.have.size()], 3.5)
				if state.have.size() == 30:
					if keepsake("seal_whisker", "a seal's whisker", "Thirty gifts in thirty niches. Bannock left the whisker on the ledge herself.", [0.8, 0.8, 0.82]):
						room.keep("Filled every niche in the Seal Slip. Bannock approves, as far as anyone can tell.")
		"chin":
			if _high():
				say("She is out in the water and keeps exactly one arm's length further than your arm. At low tide she sleeps on the rock.", 4.0)
				return
			sfx("creatures/cat_purr", -10.0, 0.6)
			say("You scratch her under the chin. She sighs like a bellows, rolls over, and presents the other side.", 4.5)
			tw().tween_property(seal, "rotation:z", seal.rotation.z + PI, 1.5)
		"boots":
			read(["Eleven left boots in a row along the ledge, each chalked with a year: 1702, 1760, 1811... the newest says 'MINE, and I want the other one. — T.R.'\n\nHer first gift to every keeper is always a single left boot. Nobody has ever been brought a right one."])
	save()

func labels() -> void:
	label("fish", "throw her a herring (for %s)" % GROUNDS[int(state.ground)] if _high() else "the herring bucket (she is asleep)")
	label("shelve", "shelve what she brought" if state.has("held") else "look at the niches (%d of 30)" % state.have.size())
	label("chin", "scratch her chin" if not _high() else "watch Bannock")

func _bring() -> void:
	var g := int(state.ground) * 10
	if int(state.fish) <= 1:
		g = 0      # always a left boot first
	else:
		var pick := randi() % 8
		if weather() == "storm":
			pick = 8 if randf() < 0.6 else pick
		elif (hour() >= 20.0 or hour() < 5.0) and randf() < 0.5:
			pick = 9
		g += pick
		for k in 4:      # she tries a little not to repeat herself
			if g in state.have and randf() < 0.7:
				g = int(state.ground) * 10 + randi() % 8
	state.held = g
	gift.visible = true
	sfx("tea/tea_pour", -6.0, 0.5)
	say("She surfaces at the ledge, blowing, and lays it at your boots with great care: %s." % GIFTS[g / 10][g % 10], 5.0)
	save()
	labels()

func _sky() -> void:
	if view == null:
		return
	var sky := sea_tick(view)
	mouth_light.light_color = Color(0.35, 0.45, 0.75).lerp(Color(0.75, 0.88, 0.92), sky[0]).lerp(Color(1.0, 0.6, 0.4), sky[1] * 0.7)
	mouth_light.light_energy = 0.5 + float(sky[0]) * 0.9

func tick(dt: float) -> void:
	_sky()
	var high := _high()
	dt = minf(dt, 0.1)
	water.position.y = lerpf(water.position.y, -0.12 if high else -0.5, 1.0 - exp(-0.6 * dt))
	if dive >= 0.0:
		dive += dt
		# she rolls forward, her back comes over after her head, and she is gone
		var go := smoothstep(0.0, 1.3, dive)
		seal.rotation.x = lerpf(seal.rotation.x, 1.1, 1.0 - exp(-4.0 * dt))
		seal.position += seal.basis.orthonormalized().z * Vector3(1, 0, 1) * 0.55 * dt * (1.0 - go)
		seal.position.y = lerpf(seal.position.y, water.position.y + 0.1, 1.0 - exp(-5.0 * dt)) if dive < 0.3 else lerpf(seal.position.y, -1.4, 1.0 - exp(-2.6 * dt))
		_look(seal, dt, false)
		if dive > 6.0:
			dive = -1.0
			seal.position = Vector3(4.2, -0.6, 3.6)
			_bring()
		return
	if high:
		var far := lerpf(5.4, 3.7, _bold())
		var to := Vector3(3.5 + sin(t * 0.3) * 1.5, water.position.y - 0.05 + sin(t * 1.2) * 0.04 + sin(t * 0.71) * 0.03, far + cos(t * 0.23) * 0.2)
		seal.position = seal.position.lerp(to, 1.0 - exp(-1.8 * dt))
		# upright in the swell, which tips her a little each way, and facing the way she drifts
		var tip := Vector3(-0.5 + 0.07 * sin(t * 1.2 + 0.8), PI + sin(t * 0.3) * 0.4, 0.06 * sin(t * 0.83))
		seal.rotation = seal.rotation.lerp(tip, 1.0 - exp(-2.5 * dt))
	else:
		seal.position = seal.position.lerp(Vector3(6.3, 0.32, 3.75), 1.0 - exp(-1.8 * dt))
		seal.rotation.x = lerpf(seal.rotation.x, 0.0, 1.0 - exp(-2.5 * dt))
		seal.rotation.y = lerp_angle(seal.rotation.y, PI / 2, 1.0 - exp(-1.8 * dt))
		# asleep: a long breath in, a longer one out, and then nothing for a while, as seals do
		var u := fposmod(t, 7.5) / 7.5
		var full := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.26, 0.62, u))
		seal.scale.y = 1.0 + full * 0.05
		seal.scale.x = 1.0 + full * 0.03
	if high:
		seal.scale = Vector3.ONE
	_look(seal, dt, high)
	pup.visible = high and int(state.fish) >= 15 and season() == "spring"
	if pup.visible:
		pup.position = seal.position + Vector3(0.6, sin(t * 2.3) * 0.08, 0.3)      # copies her, badly
		pup.rotation = Vector3(-0.5, PI + sin(t * 0.9) * 0.9, 0)
		_look(pup, dt, true)

# her head comes round to you while she is awake; asleep it lies where it fell
func _look(s: Node3D, dt: float, awake: bool) -> void:
	var head := s.get_node_or_null("head") as Node3D
	var cam := get_viewport().get_camera_3d()
	if head == null:
		return
	var yaw := 0.0
	var pitch := 0.12
	if awake and cam != null:
		var d: Vector3 = s.global_transform.affine_inverse() * cam.global_position - head.position
		yaw = clampf(atan2(d.x, d.z), -0.9, 0.9)
		pitch = clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.5)
		if fposmod(t * 0.11, 1.0) > 0.72:      # and now and then out to sea
			yaw = -0.7
			pitch = 0.0
	head.rotation = head.rotation.lerp(Vector3(pitch, yaw, 0.0), 1.0 - exp(-3.5 * dt))
