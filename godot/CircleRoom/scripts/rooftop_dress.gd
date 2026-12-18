extends "res://scripts/hall_dress.gd"
## The rooftop walk's near things, built for real (18 Dec 2026): what you stand next to on the leads had been boxes and
## cylinders from rooftop_build.gd (a glowing slab for a door, a yellow cone for a bell, a box bench, a brass beam for a
## spyglass). This builds them from the castle's photographed PBR with hall_dress's joinery (bevelled blocks, turned
## pieces, rods and rings), in world coordinates, batched per material under one node. rooftop_build.gd calls it once,
## after its own meshes; `--noroofdress` leaves the old pieces in place to compare.

var bronze: StandardMaterial3D
var glaze: StandardMaterial3D
var terracotta: StandardMaterial3D
var wool: StandardMaterial3D
var leaf: StandardMaterial3D
var rosemary_wood: StandardMaterial3D
var tea_dark: StandardMaterial3D

func build(r: Node3D, H: float, deck: float, tower: Vector2, door_z: float) -> void:
	room = r
	root = Node3D.new()
	root.name = "RoofDress"
	r.add_child(root)
	rng.seed = 18
	base_materials()
	glazing_materials()
	# laid in world space (these pieces are placed in world coordinates), on copies so no other room's shared ones change
	for n in ["oak", "oak_dark", "oak_beam"]:
		var across: StandardMaterial3D = get(n)
		var w := world(across)
		upright[w] = world(upright[across])
		set(n, w)
	stone = world(stone)
	dressed_stone = world(dressed_stone)
	# bell metal: dark bronze with a little patina, a real metal (the sky is there to reflect)
	bronze = Kit.pbr("brass_aged", Color("7a5a34"), 0.5, 0.8, 0.85, 0.42)
	brass = Kit.pbr("brass_aged", Color("c89a48"), 0.4, 0.6, 0.8, 0.35)
	iron = Kit.pbr("cast_iron", Color("8a8680"), 0.5, 0.9, 0.55, 0.65)
	glaze = Kit.flat(Color("e8dcc4"), 0.18)      # cream-glazed earthenware
	tea_dark = Kit.flat(Color("3a1c0c"), 0.08)    # tea in the cup
	terracotta = Kit.pbr("clay_plaster", Color("c0704a"), 0.4, 0.9, 0.0, 0.95)
	wool = undyed(Kit.pbr("poly_wool_herringbone", Color.WHITE, 0.25, 1.0, 0.0, 1.0), Color("7a2a26"))
	leaf = Kit.flat(Color("3f5a3a"), 0.7)
	rosemary_wood = Kit.flat(Color("5a4a36"), 0.8)
	bronze = world(bronze)
	brass = world(brass)
	iron = world(iron)
	terracotta = world(terracotta)
	wool.uv1_world_triplanar = true
	balcony_door(Vector3(2.9, H, door_z))
	bench(Vector3(2.35, H, -23.0))
	tea_table(Vector3(0.7, H, -23.1))
	herb_pot(Vector3(-2.2, H, -19.2))
	bell(Vector3(-12.8, H, -21.8))
	var sg := Vector3(tower.x - 1.7, deck, tower.y + 1.3)
	spyglass(sg, sg + Vector3(0.36, 1.24, -0.26), sg + Vector3(-0.62, 1.46, 0.44), 0.42)
	star_table(Vector3(tower.x, deck, tower.y))
	flush()
	for c in root.get_children():
		if c is MeshInstance3D and (c.material_override == pane_glass):
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- the door onto the balcony

## the hall's door onto the Top Balcony, in its west wall (the wall's face is x = at.x, looking -x): a round-headed
## doorway in dressed stone that stands out from the rubble wall, and in it a pair of oak plank leaves on long iron strap
## hinges, studded, with ring pulls, a step of worn stone before it, and a thread of lamplight under it
func balcony_door(at: Vector3) -> void:
	var f := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), at)      # u along the wall, v up, w out
	var hw := 0.55          # half the opening (it stands between two of the hall's tall windows)
	var spring := 2.3       # where the round head springs
	var rr := hw            # a full semicircle
	var reveal := 0.22      # how far the dressings stand out of the wall
	# the jambs, in four courses each, alternately long and short (block-and-start), and the voussoirs of the head
	var courses := [0.0, 0.62, 1.18, 1.76, spring]
	for s: float in [-1.0, 1.0]:
		for k in courses.size() - 1:
			var wide := 0.2 if k % 2 == 0 else 0.13
			var u0: float = s * hw
			var u1: float = s * (hw + wide)
			wspan(dressed_stone, f, Vector3(minf(u0, u1), courses[k] + 0.004, 0.0), Vector3(maxf(u0, u1), courses[k + 1] - 0.004, reveal), 0.012)
	var nv := 9
	for k in nv:
		var a0 := PI * k / nv
		var a1 := PI * (k + 1) / nv
		var am := (a0 + a1) / 2.0
		var key := k == nv / 2
		var depth := 0.24 + (0.04 if key else 0.0)
		var o := PackedVector2Array()
		for p in [Vector2(cos(a0) * rr, sin(a0) * rr), Vector2(cos(a0) * (rr + depth), sin(a0) * (rr + depth)),
				Vector2(cos(a1) * (rr + depth), sin(a1) * (rr + depth)), Vector2(cos(a1) * rr, sin(a1) * rr)]:
			o.append(p + Vector2(0.0, spring))
		# a hair of mortar between voussoirs
		var mid := Vector2(cos(am), sin(am)) * (rr + depth / 2.0) + Vector2(0, spring)
		var tight := PackedVector2Array()
		for p in o:
			tight.append(mid + (p - mid) * 0.985)
		add(dressed_stone, Kit.prism(tight, 0.0, reveal + (0.03 if key else 0.0), 0.014), f)
	# the step: one worn block, wider than the doorway
	wspan(stone, f, Vector3(-hw - 0.35, -0.0, 0.0), Vector3(hw + 0.35, 0.12, 0.55), 0.03)
	# the leaves: vertical oak boards in the plane w = 0.07 (inside the reveal), each cut to the round head
	var w0 := 0.04
	var w1 := 0.1
	var boards := 8
	var bw := hw * 2.0 / boards
	for i in boards:
		var u0 := -hw + i * bw + 0.004
		var u1 := -hw + (i + 1) * bw - 0.004
		var o := PackedVector2Array()
		o.append(Vector2(u0, 0.12))
		o.append(Vector2(u1, 0.12))
		# up the board's two edges to where they meet the arch, and across the arch between them
		var steps := 4
		for k in steps + 1:
			var u := lerpf(u1, u0, float(k) / steps)
			o.append(Vector2(u, spring + sqrt(maxf(rr * rr - u * u, 0.0)) - 0.01))
		add(oak_dark if i % 3 == 1 else oak, Kit.prism(o, w0, w1 + rng.randf_range(-0.004, 0.004), 0.0015), f)
	# the dark gap between the two leaves and behind the board joints, so the joints read as joints
	wspan(oak_dark, f, Vector3(-hw, 0.12, 0.02), Vector3(hw, spring, w0 + 0.002), 0.0)
	add(oak_dark, Kit.prism(_arch_outline(rr, spring, 16), 0.02, w0 + 0.002, 0.0), f)
	# the ledges behind the boards, seen as the iron straps' line: three long strap hinges a leaf, studded, with curled ends
	for s: float in [-1.0, 1.0]:
		for v: float in [0.45, 1.35, 2.15]:
			var a := Vector3(s * (hw - 0.02), v, w1 + 0.006)
			var b := Vector3(s * 0.08, v, w1 + 0.006)
			wspan(iron, f, a + Vector3(0, -0.032, 0), b + Vector3(0, 0.032, 0.008), 0.003)
			ring(iron, f * (b + Vector3(-s * 0.03, 0, 0.006)), 0.035, 0.008, f.basis * Basis(Vector3.RIGHT, PI / 2.0), 14)
			for k in 6:
				var p := a.lerp(b, (k + 0.5) / 6.0)
				turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.011, 0.008), Vector2(0.0, 0.012)]), f * (p + Vector3(0, 0, 0.008)), 8, f.basis * Basis(Vector3.RIGHT, PI / 2.0))
		# the pintles the hinges hang on, leaded into the jamb
		for v: float in [0.45, 1.35, 2.15]:
			wspan(iron, f, Vector3(s * hw - 0.02, v - 0.05, 0.02), Vector3(s * hw + 0.04, v + 0.05, w1 + 0.02), 0.004)
		# a ring pull on a round back-plate
		var ph := Vector3(s * 0.12, 1.05, w1 + 0.008)
		turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.05, 0.012), Vector2(0.0, 0.016)]), f * ph, 14, f.basis * Basis(Vector3.RIGHT, PI / 2.0))
		ring(iron, f * (ph + Vector3(0, -0.07, 0.03)), 0.07, 0.011, f.basis, 18)
	# the lamplight under the door: a thin bright line on the step, from the hall
	var sill := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(hw * 2.0 - 0.06, 0.012)
	sill.mesh = q
	sill.material_override = Kit.flat(Color(0, 0, 0), 1.0)
	sill.material_override = sill.material_override.duplicate()
	sill.material_override.emission_enabled = true
	sill.material_override.emission = Color(1.0, 0.62, 0.3)
	sill.material_override.emission_energy_multiplier = 3.0
	sill.transform = f * Transform3D(Basis.IDENTITY, Vector3(0, 0.126, w0 - 0.004))
	sill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sill)

func _arch_outline(rr: float, spring: float, n: int) -> PackedVector2Array:
	var o := PackedVector2Array([Vector2(-rr, 0.12), Vector2(rr, 0.12)])
	for k in n + 1:
		var a := PI * k / n
		o.append(Vector2(cos(a) * rr, spring + sin(a) * rr))
	return o

# ---------------------------------------------------------------- the bench, the tea, the herbs

## an oak garden bench against the hall wall (its back to +x): two end frames with arms, five seat slats, a slatted back
## and a folded red wool blanket on it
func bench(at: Vector3) -> void:
	var L := 1.4
	var d := 0.5
	for s: float in [-1.0, 1.0]:
		var z := at.z + s * (L / 2.0 - 0.04)
		# front leg, back leg (raked, running up into the back), the seat rail, the arm and its stump
		box(oak, Vector3(0.06, 0.62, 0.06), Vector3(at.x - d / 2.0 + 0.05, at.y + 0.31, z), 0.008)
		beam(oak, Vector3(at.x + d / 2.0 - 0.02, at.y, z), Vector3(at.x + d / 2.0 + 0.06, at.y + 0.92, z), 0.06, 0.008)
		box(oak, Vector3(d, 0.07, 0.05), Vector3(at.x, at.y + 0.41, z), 0.006)
		box(oak, Vector3(d + 0.08, 0.035, 0.09), Vector3(at.x - 0.02, at.y + 0.64, z), 0.01)
		box(oak, Vector3(0.05, 0.08, 0.05), Vector3(at.x, at.y + 0.1, z), 0.006)
		box(oak, Vector3(d - 0.08, 0.04, 0.04), Vector3(at.x, at.y + 0.1, z), 0.005)      # the low stretcher
	for k in 5:
		var x := at.x - d / 2.0 + 0.05 + k * (d - 0.06) / 5.0 + 0.03
		box(oak, Vector3(0.075, 0.028, L), Vector3(x, at.y + 0.46, at.z), 0.006)
	for k in 3:
		var y := at.y + 0.56 + k * 0.12
		var lean := (y - at.y) / 0.92 * 0.08
		box(oak, Vector3(0.025, 0.07, L - 0.08), Vector3(at.x + d / 2.0 + lean - 0.005, y, at.z), 0.006)
	# the blanket, folded and left at one end
	add(wool, cushion_mesh(0.42, 0.55, 0.07, 0.75), Transform3D(Basis(Vector3.UP, 0.12), Vector3(at.x - 0.02, at.y + 0.51, at.z + 0.32)))
	add(wool, cushion_mesh(0.4, 0.5, 0.045, 0.75), Transform3D(Basis(Vector3.UP, -0.08), Vector3(at.x + 0.01, at.y + 0.565, at.z + 0.3)))      # the next fold up

## a small round tea table on a turned oak pillar and three feet, with a cream-glazed pot, two cups on saucers, a
## little milk jug
func tea_table(at: Vector3) -> void:
	turned(oak, PackedVector2Array([Vector2(0.0, 0.04), Vector2(0.05, 0.04), Vector2(0.055, 0.1), Vector2(0.035, 0.16), Vector2(0.04, 0.3),
		Vector2(0.05, 0.34), Vector2(0.032, 0.4), Vector2(0.03, 0.6), Vector2(0.045, 0.64), Vector2(0.06, 0.69), Vector2(0.0, 0.69)]), at, 14)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		var toe := at + Vector3(cos(a) * 0.26, 0.015, sin(a) * 0.26)
		beam(oak, at + Vector3(cos(a) * 0.03, 0.12, sin(a) * 0.03), toe, 0.04, 0.006, 0.05)
		turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.025, 0.02), Vector2(0.0, 0.025)]), toe + Vector3(0, -0.015, 0), 10)
	# the top: a disc with a moulded edge
	turned(oak, PackedVector2Array([Vector2(0.0, 0.69), Vector2(0.3, 0.69), Vector2(0.33, 0.7), Vector2(0.34, 0.715), Vector2(0.33, 0.725), Vector2(0.0, 0.725)]), at, 32)
	var top := at + Vector3(0, 0.725, 0)
	# the pot: a round body, a lid with a knob, a curved spout and a looped handle
	var pot := top + Vector3(0.0, 0.0, 0.04)
	turned(glaze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.075, 0.025), Vector2(0.088, 0.06), Vector2(0.082, 0.1),
		Vector2(0.06, 0.125), Vector2(0.052, 0.13), Vector2(0.05, 0.135), Vector2(0.03, 0.145), Vector2(0.015, 0.15), Vector2(0.012, 0.165), Vector2(0.018, 0.172), Vector2(0.0, 0.176)]), pot, 22)
	var sp := [pot + Vector3(0.07, 0.05, 0), pot + Vector3(0.11, 0.08, 0), pot + Vector3(0.135, 0.12, 0), pot + Vector3(0.15, 0.14, 0)]
	for i in sp.size() - 1:
		rod(glaze, sp[i], sp[i + 1], 0.016 - i * 0.003, 10)
	var hp := []
	for k in 9:
		var a := PI * 0.25 + PI * 1.3 * k / 8.0
		hp.append(pot + Vector3(-0.085 - sin(a) * 0.045, 0.075 + cos(a) * 0.04, 0))
	for i in hp.size() - 1:
		rod(glaze, hp[i], hp[i + 1], 0.009, 8)
	# cups on saucers, tea in them
	for c in [[Vector3(-0.17, 0, -0.1), 0.3], [Vector3(0.18, 0, -0.12), -0.6]]:
		var p: Vector3 = top + c[0]
		turned(glaze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.07, 0.008), Vector2(0.072, 0.012), Vector2(0.0, 0.008)]), p, 20)
		turned(glaze, PackedVector2Array([Vector2(0.0, 0.008), Vector2(0.025, 0.008), Vector2(0.04, 0.03), Vector2(0.045, 0.06), Vector2(0.041, 0.06), Vector2(0.036, 0.03), Vector2(0.0, 0.02)]), p, 20)
		turned(tea_dark, PackedVector2Array([Vector2(0.0, 0.048), Vector2(0.04, 0.048), Vector2(0.0, 0.0485)]), p, 16)
		var a: float = c[1]
		ring(glaze, p + Vector3(cos(a) * 0.052, 0.038, sin(a) * 0.052), 0.016, 0.004, Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0), 12)
	turned(glaze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.03), Vector2(0.026, 0.06), Vector2(0.03, 0.07), Vector2(0.026, 0.07), Vector2(0.0, 0.05)]), top + Vector3(0.02, 0, -0.22), 16)

## a terracotta pot of rosemary: a turned pot with a rolled rim, earth in it, and woody sprigs with their needles
func herb_pot(at: Vector3) -> void:
	turned(terracotta, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.23, 0.02), Vector2(0.28, 0.38), Vector2(0.31, 0.39),
		Vector2(0.32, 0.43), Vector2(0.31, 0.47), Vector2(0.27, 0.47), Vector2(0.26, 0.43), Vector2(0.0, 0.43)]), at, 24)
	turned(Kit.pbr("old_wood_floor", Color("3a2a1e"), 0.3, 1.0, 0.0, 1.0), PackedVector2Array([Vector2(0.0, 0.43), Vector2(0.255, 0.43), Vector2(0.0, 0.44)]), at, 20)
	for k in 14:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.02, 0.19)
		var foot := at + Vector3(cos(a) * d, 0.44, sin(a) * d)
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.05, 0.3)
		var tip := foot + (Vector3.UP * rng.randf_range(0.3, 0.55) + lean)
		rod(rosemary_wood, foot, tip, 0.006, 5)
		var dir := (tip - foot).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		for j in 16:
			var t := 0.2 + 0.8 * j / 16.0
			var p := foot.lerp(tip, t)
			var turn := j * 2.4
			var out := (side.rotated(dir, turn) * 0.7 + dir * 0.5).normalized()
			beam(leaf, p, p + out * 0.032, 0.006, 0.0, 0.003)

# ---------------------------------------------------------------- the bell

## the corner turret's bell, hung from an oak headstock between its two posts: a real bell's section (crown, waist,
## sound-bow, lip) in dark bronze, open below with its clapper hanging inside, the headstock bolted through with iron
## straps over the crown, braces from the posts to the cross-beam
func bell(c: Vector3) -> void:
	var crown := 0.84      # the bell's height to the crown
	var top := c + Vector3(0, 1.58, 0)      # the bell's lip
	var prof := PackedVector2Array()
	# the inside, from the middle of the crown down to the lip, then the outside back up
	for p in [[0.0, 0.66], [0.15, 0.64], [0.2, 0.58], [0.21, 0.45], [0.24, 0.3], [0.29, 0.17], [0.33, 0.07], [0.35, 0.02], [0.355, 0.0],
			[0.385, 0.0], [0.39, 0.02], [0.375, 0.07], [0.335, 0.15], [0.29, 0.27], [0.26, 0.4], [0.245, 0.55], [0.235, 0.64], [0.215, 0.69], [0.16, 0.71], [0.0, 0.72]]:
		prof.append(Vector2(p[0], p[1]))
	turned(bronze, prof, top, 40)
	# two cast lines round the waist and sound-bow
	for y: float in [0.18, 0.62]:
		var rr := 0.31 if y < 0.3 else 0.24
		ring(bronze, top + Vector3(0, y, 0), rr, 0.006, Basis.IDENTITY, 36)
	# the canons on the crown and the headstock above them
	turned(bronze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.07, 0.08), Vector2(0.0, 0.1)]), top + Vector3(0, 0.72, 0), 14)
	var hs := top + Vector3(0, crown + 0.03, 0)
	box(oak_beam, Vector3(1.2, 0.2, 0.24), hs + Vector3(0, 0.1, 0), 0.02)
	for sx: float in [-1.0, 1.0]:
		beam(iron, hs + Vector3(sx * 0.09, -0.1, 0.0), hs + Vector3(sx * 0.09, 0.22, 0.0), 0.04, 0.003, 0.26)
		turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.02, 0.02), Vector2(0.0, 0.02)]), hs + Vector3(sx * 0.09, 0.22, 0.0), 8)
		# gudgeons into the posts, and a brace from each post down to the cross-beam
		rod(iron, hs + Vector3(sx * 0.6, 0.1, 0), hs + Vector3(sx * 0.7, 0.1, 0), 0.03, 10)
		beam(oak, c + Vector3(sx * 0.62, 2.1, 0), c + Vector3(sx * 0.2, 2.5, 0), 0.1, 0.008, 0.1)
	# the clapper: an iron shank from the crown staple to a round ball a little above the sound-bow, and a flight below
	rod(iron, top + Vector3(0, 0.66, 0), top + Vector3(0, 0.12, 0), 0.014, 8)
	turned(iron, PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.035, -0.04), Vector2(0.05, 0.0), Vector2(0.035, 0.04), Vector2(0.0, 0.05)]), top + Vector3(0, 0.12, 0), 14)
	rod(iron, top + Vector3(0, 0.07, 0), top + Vector3(0, -0.06, 0), 0.01, 6)
	# the rope from the wheel arm, down to a sally you can reach
	beam(oak, hs + Vector3(0, 0.1, 0.12), hs + Vector3(0, 0.1, 0.5), 0.06, 0.006)
	rod(Kit.pbr("rough_linen", Color("b8a888"), 0.2, 0.8, 0.0, 1.0), hs + Vector3(0, 0.08, 0.48), c + Vector3(0, 0.95, 0.48), 0.012, 6)
	turned(Kit.pbr("velour_velvet", Color("6a2a2a"), 0.2, 0.6, 0.0, 0.95), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.02), Vector2(0.03, 0.15), Vector2(0.025, 0.28), Vector2(0.0, 0.3)]), c + Vector3(0, 0.95, 0.48), 10)

# ---------------------------------------------------------------- the lookout's star table

## the star table on the lookout deck: a turned stone pillar and a brass dial with an hour ring and a gnomon
func star_table(at: Vector3) -> void:
	turned(dressed_stone, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.52, 0.0), Vector2(0.52, 0.08), Vector2(0.44, 0.12), Vector2(0.36, 0.2),
		Vector2(0.3, 0.3), Vector2(0.28, 0.68), Vector2(0.34, 0.74), Vector2(0.48, 0.8), Vector2(0.52, 0.86), Vector2(0.52, 0.9), Vector2(0.0, 0.9)]), at, 32)
	var d := at + Vector3(0, 0.9, 0)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.47, 0.0), Vector2(0.48, 0.012), Vector2(0.46, 0.022), Vector2(0.0, 0.022)]), d, 48)
	ring(brass, d + Vector3(0, 0.024, 0), 0.4, 0.006, Basis.IDENTITY, 48)
	ring(brass, d + Vector3(0, 0.024, 0), 0.22, 0.005, Basis.IDENTITY, 36)
	for k in 24:
		var a := TAU * k / 24.0
		var long_ := k % 6 == 0
		beam(iron if long_ else brass, d + Vector3(cos(a) * (0.32 if long_ else 0.36), 0.025, sin(a) * (0.32 if long_ else 0.36)), d + Vector3(cos(a) * 0.44, 0.025, sin(a) * 0.44), 0.01, 0.0, 0.006)
	add(brass, Kit.prism(PackedVector2Array([Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(-0.3, 0.22)]), -0.006, 0.006, 0.002), Transform3D(Basis(Vector3.UP, 0.6), d + Vector3(0, 0.022, 0)))
