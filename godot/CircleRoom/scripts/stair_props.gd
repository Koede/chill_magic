extends RefCounted
## The things on the Great Stair's lower landings (11 Dec 2026). great_stair.gd had made them of boxes, cones and
## spheres (a stove of a lathe and a glowing box, a cat of two balls, tins of flat colour, a lemon tree that was a green
## ball on a stick, cloaks that were cones). They are built here in hall_dress.gd's joinery and the castle's scanned PBR,
## with the photographed props where the castle has one (the copper kettle, the tea set, the clay pots, the mirror).
##
## Each thing builds into hd.root, a node on the landing's floor at the thing: x along the wall, y up, -z towards the
## wall. build() returns the parts that move: {"breathe": Node3D} for Pip.

const Kit := preload("res://scripts/fine_kit.gd")

static var _leaf: ArrayMesh = null

static func build(hd, id: String, g: Node3D) -> Dictionary:
	hd.root = g
	var out := {}
	match id:
		"kettle": stove(hd, g)
		"cat": out = cat(hd, g)
		"dresser": dresser(hd, g)
		"tea": tea_table(hd, g)
		"herbs": herbs(hd, g)
		"lemon": lemon_tree(hd, g)
		"cloaks": cloaks(hd)
		"mirror": mirror(g)
		"post": post(hd, g)
	hd.root = g
	hd.flush()
	return out

static func prop(g: Node3D, file: String, at: Vector3, yaw := 0.0, s := 1.0, tilt := Basis.IDENTITY) -> Node3D:
	var ps: PackedScene = load("res://model/polish/props/%s.glb" % file)
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	n.transform = Transform3D(Basis(Vector3.UP, yaw) * tilt * Basis.from_scale(Vector3.ONE * s), at)
	g.add_child(n)
	return n

static func painted(c: Color, rough := 0.5, metal := 0.25) -> StandardMaterial3D:
	return Kit.flat(c, rough, metal)

# ---------------------------------------------------------------- the Kettle Landing

## a pot-bellied stove: three feet, a base plate, the cast belly with its bands, a firebox door with a mica window that
## shows the fire, the copper kettle on the top plate, and the stovepipe up and back into the wall
static func stove(hd, g: Node3D, back := 0.55) -> void:
	var iron = hd.iron
	for k in 3:
		var a := TAU * k / 3.0 + PI / 2.0
		hd.turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.028, 0.03), Vector2(0.022, 0.09), Vector2(0.03, 0.13), Vector2(0.0, 0.14)]),
			Vector3(cos(a) * 0.21, 0.0, sin(a) * 0.21), 10)
	hd.turned(iron, PackedVector2Array([Vector2(0.0, 0.14), Vector2(0.3, 0.14), Vector2(0.31, 0.16), Vector2(0.29, 0.18), Vector2(0.0, 0.18)]), Vector3.ZERO, 28)
	hd.turned(iron, PackedVector2Array([Vector2(0.0, 0.18), Vector2(0.24, 0.18), Vector2(0.26, 0.22), Vector2(0.295, 0.33), Vector2(0.325, 0.48),
		Vector2(0.322, 0.6), Vector2(0.29, 0.71), Vector2(0.24, 0.77), Vector2(0.215, 0.79), Vector2(0.235, 0.81), Vector2(0.24, 0.85),
		Vector2(0.225, 0.87), Vector2(0.0, 0.875)]), Vector3.ZERO, 32)
	for e in [[0.3, 0.34], [0.326, 0.54], [0.28, 0.73]]:
		hd.ring(iron, Vector3(0, e[1], 0), e[0] + 0.004, 0.009, Basis.IDENTITY, 32)
	# the firebox door on the front: a cast frame, the mica glowing with the fire behind it, bars, the latch
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.08, 0.04, 0.02)
	glow.roughness = 0.3
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.42, 0.12)
	glow.emission_energy_multiplier = 2.2
	hd.box(glow, Vector3(0.16, 0.12, 0.01), Vector3(0.0, 0.44, 0.318), 0.0)
	hd.box(iron, Vector3(0.22, 0.025, 0.03), Vector3(0.0, 0.515, 0.318), 0.004)
	hd.box(iron, Vector3(0.22, 0.025, 0.03), Vector3(0.0, 0.365, 0.318), 0.004)
	for sx: float in [-1.0, 1.0]:
		hd.box(iron, Vector3(0.025, 0.175, 0.03), Vector3(sx * 0.0975, 0.44, 0.318), 0.004)
		hd.turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.012, 0.03), Vector2(0.0, 0.03)]), Vector3(-0.11, 0.44 + sx * 0.05, 0.318), 8)
	for k in 4:
		hd.rod(iron, Vector3(-0.08 + k * 0.053, 0.38, 0.33), Vector3(-0.08 + k * 0.053, 0.5, 0.33), 0.005, 6)
	hd.rod(hd.brass, Vector3(0.085, 0.44, 0.335), Vector3(0.085, 0.44, 0.37), 0.006, 6)
	hd.turned(hd.brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.016, 0.012), Vector2(0.0, 0.022)]), Vector3(0.085, 0.44, 0.37), 10, Basis(Vector3(1, 0, 0), PI / 2.0))
	# the ash door under it
	hd.box(iron, Vector3(0.16, 0.06, 0.02), Vector3(0.0, 0.25, 0.27), 0.004)
	# the kettle on the top plate
	prop(g, "kettle_copper", Vector3(0.02, 0.875, 0.04), 0.4, 1.15)
	# the stovepipe: up from the back of the top plate, an elbow, into the wall through a thimble
	var pr := 0.062
	hd.turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.075, 0.04), Vector2(0.0, 0.04)]), Vector3(0.0, 0.875, -0.12), 18)
	hd.rod(iron, Vector3(0.0, 0.9, -0.12), Vector3(0.0, 1.98, -0.12), pr, 16)
	for y: float in [1.25, 1.62]:
		hd.ring(iron, Vector3(0.0, y, -0.12), pr + 0.002, 0.006, Basis.IDENTITY, 18)
	var last := Vector3(0.0, 1.98, -0.12)
	for k in range(1, 5):
		var a := PI / 2.0 * k / 4.0
		var p := Vector3(0.0, 1.98 + sin(a) * 0.14, -0.12 - (1.0 - cos(a)) * 0.14)
		hd.rod(iron, last, p, pr, 16)
		hd.turned(iron, PackedVector2Array([Vector2(0.0, -0.01), Vector2(pr + 0.004, -0.01), Vector2(pr + 0.004, 0.01), Vector2(0.0, 0.01)]), p, 16, Basis(Vector3(1, 0, 0), -a))
		last = p
	hd.rod(iron, last, Vector3(0.0, last.y, -back - 0.07), pr, 16)
	hd.turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.12, 0.012), Vector2(0.08, 0.02), Vector2(0.0, 0.02)]), Vector3(0.0, last.y, -back + 0.03), 20, Basis(Vector3(1, 0, 0), PI / 2.0))
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.5, 0.2)
	fire.light_energy = 0.9
	fire.omni_range = 3.0
	fire.position = Vector3(0, 0.44, 0.5)
	g.add_child(fire)

## Pip, a smoke-grey cat asleep in a curl on a cushion: one swept tube from the nape round the flank to the haunch,
## the tail wrapped round the outside to the nose, a head tucked on the front paws, ears; she breathes
static func cat(hd, g: Node3D, coat := Color("5e534b"), cushion := true) -> Dictionary:
	if cushion:
		var cush = hd.undyed(hd.velvet, Color("8a4a3a"))
		hd.add(cush, hd.cushion_mesh(0.62, 0.52, 0.12, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, 0.0)))
		hd.flush()
	var pip := Node3D.new()
	pip.name = "pip"
	pip.position = Vector3(0.02, 0.1 if cushion else 0.004, 0.0)
	g.add_child(pip)
	hd.root = pip
	var fur = hd.undyed(Kit.pbr("wool_rug", Color.WHITE, 0.08, 1.0, 0.0, 1.0), coat)
	var R := 0.105
	var a0 := 0.35
	var sweep := 1.92 * PI
	var spine := func(v: float) -> Vector3:
		var a := a0 + v * sweep
		var rr := R if v < 0.6 else lerpf(R, R + 0.07, smoothstep(0.6, 0.75, v))
		return Vector3(rr * cos(a), 0.0, rr * sin(a))
	var thick := func(v: float) -> float:
		if v < 0.1:
			return lerpf(0.05, 0.085, smoothstep(0.0, 0.1, v))
		if v < 0.5:
			return lerpf(0.085, 0.095, smoothstep(0.1, 0.5, v))
		if v < 0.62:
			return lerpf(0.095, 0.034, smoothstep(0.5, 0.62, v))
		return lerpf(0.034, 0.016, smoothstep(0.62, 1.0, v))
	var body: ArrayMesh = hd.surf(func(u: float, v: float) -> Vector3:
		var c: Vector3 = spine.call(v)
		var t: Vector3 = (spine.call(minf(v + 0.01, 1.0)) - spine.call(maxf(v - 0.01, 0.0))).normalized()
		var side := t.cross(Vector3.UP).normalized()
		var r: float = thick.call(v)
		var th := u * TAU
		var h := r * (0.78 if v < 0.6 else 0.85)
		return c + side * r * cos(th) + Vector3.UP * (h * sin(th) + h * 0.92), 18, 90, Vector3(0, 0.05, 0))
	hd.add(fur, body, Transform3D.IDENTITY)
	# the head on its paws at the start of the curl, nose towards the tail's tip
	var hp: Vector3 = spine.call(0.0) + Vector3(0.0, 0.055, 0.0)
	var face_dir := Vector3(cos(a0 - PI / 2.0), 0.0, sin(a0 - PI / 2.0))
	var hb := Basis.looking_at(face_dir, Vector3.UP) * Basis(Vector3(1, 0, 0), -0.25)
	hd.add(fur, hd.surf(func(u: float, v: float) -> Vector3:
		var th := u * TAU
		var ph := -PI / 2.0 + v * PI
		var p := Vector3(cos(ph) * cos(th) * 0.062, sin(ph) * 0.052, cos(ph) * sin(th) * 0.058)
		if p.z < 0.0:      # the muzzle, a little forward and narrower
			p.z *= 1.0 + 0.35 * clampf(-p.z / 0.058, 0.0, 1.0)
			p.x *= 1.0 - 0.25 * clampf(-p.z / 0.07, 0.0, 1.0)
		return p, 20, 12, Vector3.ZERO), Transform3D(hb, hp))
	for sx: float in [-1.0, 1.0]:      # the ears, set back and a little out
		var ear := hb * Basis(Vector3(0, 0, 1), -sx * 0.35)
		hd.turned(fur, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.0, 0.048)]), hp + hb * Vector3(sx * 0.032, 0.035, 0.012), 5, ear)
	var nose = painted(Color("5a3a3a"), 0.6, 0.0)
	hd.turned(nose, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.0, 0.006)]), hp + hb * Vector3(0.0, 0.006, -0.083), 6, hb * Basis(Vector3(1, 0, 0), -PI / 2.0))
	for sx: float in [-1.0, 1.0]:      # the front paws under the chin
		hd.add(fur, hd.cushion_mesh(0.045, 0.1, 0.035, 0.8), Transform3D(hb, hp + hb * Vector3(sx * 0.03, -0.045, -0.05)))
	hd.flush()
	hd.root = g
	return {"breathe": pip}

## the pantry dresser: a base of two drawers over two panelled doors, a plinth; the open rack above with its shelves,
## plate rail and cornice; painted tins, a jug, cups and bowls on it, blue-rimmed plates stood along the rail
static func dresser(hd, g: Node3D) -> void:
	var oak = hd.oak
	var dark = hd.oak_dark
	var w := 1.2
	var back := -0.4
	var d := 0.45
	var zc := back + d / 2.0
	hd.box(dark, Vector3(w - 0.02, 0.08, d - 0.04), Vector3(0.0, 0.04, zc - 0.01), 0.004)
	for sx: float in [-1.0, 1.0]:
		hd.box(oak, Vector3(0.025, 0.78, d), Vector3(sx * (w / 2.0 - 0.0125), 0.47, zc), 0.004)
	hd.box(oak, Vector3(w + 0.06, 0.035, d + 0.04), Vector3(0.0, 0.877, zc + 0.01), 0.008)
	hd.box(dark, Vector3(w - 0.05, 0.78, 0.015), Vector3(0.0, 0.47, back + 0.008), 0.002)
	var front := back + d
	for sx: float in [-1.0, 1.0]:
		var cx := sx * (w / 4.0 - 0.006)
		var dw := w / 2.0 - 0.035
		# a drawer
		hd.box(oak, Vector3(dw, 0.13, 0.02), Vector3(cx, 0.79, front - 0.01), 0.004)
		hd.turned(hd.brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.008, 0.012), Vector2(0.016, 0.022), Vector2(0.0, 0.026)]), Vector3(cx, 0.79, front), 10, Basis(Vector3(1, 0, 0), PI / 2.0))
		# a door: stiles and rails round a raised panel, a knob
		hd.box(oak, Vector3(dw, 0.6, 0.022), Vector3(cx, 0.42, front - 0.011), 0.004)
		hd.box(oak, Vector3(dw - 0.12, 0.46, 0.012), Vector3(cx, 0.42, front + 0.004), 0.01)
		hd.turned(hd.brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.007, 0.01), Vector2(0.014, 0.02), Vector2(0.0, 0.024)]), Vector3(cx - sx * (dw / 2.0 - 0.05), 0.45, front), 10, Basis(Vector3(1, 0, 0), PI / 2.0))
	hd.box(dark, Vector3(w - 0.05, 0.012, 0.02), Vector3(0.0, 0.715, front - 0.01), 0.002)
	# the rack: sides, boarded back, three shelves, a rail in front of each for the plates, the cornice
	var rd := 0.22
	var rz := back + rd / 2.0
	for sx: float in [-1.0, 1.0]:
		hd.box(oak, Vector3(0.025, 1.06, rd), Vector3(sx * (w / 2.0 - 0.03), 1.425, rz), 0.004)
	for k in 8:
		hd.box(dark, Vector3((w - 0.09) / 8.0 - 0.004, 1.06, 0.014), Vector3(-w / 2.0 + 0.045 + (k + 0.5) * (w - 0.09) / 8.0, 1.425, back + 0.007), 0.002)
	var shelf_y := [1.17, 1.46, 1.74]
	for y: float in shelf_y:
		hd.box(oak, Vector3(w - 0.08, 0.022, rd - 0.01), Vector3(0.0, y, rz), 0.003)
		hd.box(oak, Vector3(w - 0.08, 0.018, 0.012), Vector3(0.0, y + 0.06, back + rd - 0.02), 0.002)
	hd.box(oak, Vector3(w + 0.02, 0.04, rd + 0.04), Vector3(0.0, 1.975, rz + 0.01), 0.006)
	hd.box(oak, Vector3(w + 0.08, 0.03, rd + 0.08), Vector3(0.0, 2.008, rz + 0.03), 0.008)
	hd.box(dark, Vector3(w + 0.03, 0.05, 0.02), Vector3(0.0, 1.93, back + rd + 0.005), 0.004)
	# on the shelves: tins with lids in old paint, plates stood on the rail, cups, a jug, a bowl
	var tin_paint := [Color("2f5d73"), Color("a8483a"), Color("c9a04a"), Color("4f6e45"), Color("6b3f5a")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 5:
		var r := rng.randf_range(0.038, 0.05)
		var tall := rng.randf_range(0.1, 0.15)
		var p := Vector3(-0.48 + k * 0.105, shelf_y[1] + 0.011, back + 0.09)
		hd.turned(painted(tin_paint[k], 0.45, 0.35), PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, tall), Vector2(0.0, tall)]), p, 18)
		hd.turned(painted(tin_paint[k].darkened(0.25), 0.35, 0.5), PackedVector2Array([Vector2(0.0, tall), Vector2(r + 0.002, tall), Vector2(r + 0.002, tall + 0.018), Vector2(r - 0.006, tall + 0.022), Vector2(0.0, tall + 0.022)]), p, 18)
	var china = painted(Color("efe9dc"), 0.18, 0.0)
	var rim = painted(Color("2d4f8a"), 0.2, 0.0)
	for k in 4:      # plates on the top shelf, leant on the rail
		var p := Vector3(-0.42 + k * 0.28, shelf_y[2] + 0.12, back + 0.06)
		var tb := Basis(Vector3(1, 0, 0), PI / 2.0 - 0.22)
		hd.turned(china, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.105, 0.012), Vector2(0.11, 0.016), Vector2(0.0, 0.012)]), p, 28, tb)
		hd.ring(rim, p + tb * Vector3(0, 0.014, 0), 0.1, 0.003, tb, 28)
	prop(g, "teacup_saucer", Vector3(0.36, shelf_y[0] + 0.011, back + 0.11), 0.3, 0.9)
	prop(g, "teacup_saucer", Vector3(0.5, shelf_y[0] + 0.011, back + 0.11), -0.5, 0.9)
	prop(g, "jug_01", Vector3(-0.3, shelf_y[0] + 0.011, back + 0.11), 0.6, 0.75)
	prop(g, "wooden_bowl_02", Vector3(0.38, shelf_y[1] + 0.011, back + 0.11), 0.0, 1.0)
	prop(g, "jar_of_violets", Vector3(-0.38, 0.895, back + 0.25), 0.2, 1.0)
	prop(g, "coffee_grinder", Vector3(0.36, 0.895, back + 0.2), 2.4, 1.0)

## the little round tea table by the rail: a dished top on a turned column and three splayed feet, the tea set on it
static func tea_table(hd, g: Node3D) -> void:
	var oak = hd.oak
	hd.turned(oak, PackedVector2Array([Vector2(0.0, 0.6), Vector2(0.37, 0.6), Vector2(0.385, 0.615), Vector2(0.38, 0.632), Vector2(0.392, 0.645),
		Vector2(0.386, 0.656), Vector2(0.36, 0.652), Vector2(0.355, 0.638), Vector2(0.0, 0.636)]), Vector3.ZERO, 48)
	hd.turned(oak, PackedVector2Array([Vector2(0.0, 0.14), Vector2(0.05, 0.14), Vector2(0.058, 0.18), Vector2(0.04, 0.22), Vector2(0.034, 0.3),
		Vector2(0.05, 0.36), Vector2(0.062, 0.42), Vector2(0.045, 0.5), Vector2(0.03, 0.54), Vector2(0.042, 0.57), Vector2(0.06, 0.6), Vector2(0.0, 0.6)]), Vector3.ZERO, 16)
	for k in 3:      # cabriole feet: three segments curving down and out to a pad
		var a := TAU * k / 3.0 + 0.4
		var o := Vector3(cos(a), 0.0, sin(a))
		var pts := [Vector3(0.0, 0.2, 0.0) + o * 0.04, Vector3(0.0, 0.13, 0.0) + o * 0.13, Vector3(0.0, 0.06, 0.0) + o * 0.22, Vector3(0.0, 0.02, 0.0) + o * 0.29]
		for i in 3:
			hd.beam(oak, pts[i], pts[i + 1], 0.04 - i * 0.006, 0.006, 0.03 - i * 0.004)
		hd.turned(oak, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.026, 0.025), Vector2(0.0, 0.03)]), pts[3] - Vector3(0, 0.02, 0), 10)
	prop(g, "tea_set_01", Vector3(0.0, 0.636, 0.02), 0.3, 0.62)

# ---------------------------------------------------------------- the Greenhouse Landing

## one leaf: a lens 1 long, its widest a third of the way up, folded a little along the midrib, curling at the tip
static func leaf_mesh() -> ArrayMesh:
	if _leaf != null:
		return _leaf
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	var rows := []
	for i in n + 1:
		var t := float(i) / n
		var half := 0.36 * sin(PI * pow(t, 0.8)) * (1.0 - 0.15 * t)
		var lift := 0.06 * t * t
		rows.append([Vector3(-half, lift + 0.08 * half, t), Vector3(0.0, lift, t), Vector3(half, lift + 0.08 * half, t)])
	for i in n:
		for s in [[0, 1], [1, 2]]:
			var a: Vector3 = rows[i][s[0]]
			var b: Vector3 = rows[i][s[1]]
			var c: Vector3 = rows[i + 1][s[0]]
			var d: Vector3 = rows[i + 1][s[1]]
			for tri in [[a, d, b], [a, c, d]]:
				# Godot's front faces wind clockwise: the cross product of a front face points away from its normal (up)
				var nn: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				var order: Array = tri
				if nn.y > 0.0:
					order = [tri[0], tri[2], tri[1]]
				else:
					nn = -nn
				for p in order:
					st.set_normal(nn)
					st.set_uv(Vector2(p.x + 0.5, p.z))
					st.add_vertex(p)
	_leaf = st.commit()
	return _leaf

static func leaf_mats(base: Color) -> Array:
	var out := []
	for k in 3:
		var m := StandardMaterial3D.new()
		m.albedo_color = base.lerp(Color(0.55, 0.62, 0.22), 0.12 * k)
		m.roughness = 0.42
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.2, 0.32, 0.06)
		out.append(m)
	return out

## a leaf `size` long at `at` on a stem going `dir`, turned out from it
static func leaf(hd, mats: Array, at: Vector3, out_dir: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	var f := out_dir.normalized()
	var up := Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT
	var x := up.cross(f).normalized()
	var y := f.cross(x).normalized()
	var b := Basis(x, y, f) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.6, 0.6))
	hd.add(mats[rng.randi() % mats.size()], leaf_mesh(), Transform3D(b.scaled_local(Vector3.ONE * size), at))

## a herb in its pot: stems up from the soil in a loose fan, leaves in pairs along each
static func herb(hd, stem_mat, mats: Array, base: Vector3, tall: float, stems: int, leaf_size: float, rng: RandomNumberGenerator) -> void:
	for s in stems:
		var a := TAU * s / stems + rng.randf_range(-0.3, 0.3)
		var lean := rng.randf_range(0.15, 0.45)
		var top := base + Vector3(cos(a) * lean * tall, tall * rng.randf_range(0.75, 1.0), sin(a) * lean * tall)
		var mid := base.lerp(top, 0.5) + Vector3(0, 0.02, 0)
		hd.rod(stem_mat, base, mid, 0.003, 4)
		hd.rod(stem_mat, mid, top, 0.0025, 4)
		var pairs := int(tall / (leaf_size * 0.7))
		for i in pairs:
			var t := 0.25 + 0.75 * float(i) / maxf(1.0, pairs - 1.0)
			var p := base.lerp(top, t)
			var along := (top - base).normalized()
			var side := along.cross(Vector3.UP).normalized().rotated(along, i * 1.57)
			for sd in [-1.0, 1.0]:
				leaf(hd, mats, p, (side * sd + along * 0.6).normalized(), leaf_size * (1.1 - 0.4 * t), rng)
		leaf(hd, mats, top, (top - base).normalized(), leaf_size * 0.6, rng)

## the potting bench of herbs by the rail: a slatted oak bench, five clay pots, basil, mint, sage, thyme, parsley
static func herbs(hd, g: Node3D) -> void:
	var oak = hd.oak
	var w := 1.4
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			hd.box(oak, Vector3(0.05, 0.78, 0.05), Vector3(sx * (w / 2.0 - 0.05), 0.39, sz * 0.15), 0.004)
		hd.box(oak, Vector3(0.04, 0.06, 0.34), Vector3(sx * (w / 2.0 - 0.05), 0.75, 0.0), 0.004)
		hd.box(oak, Vector3(0.04, 0.05, 0.34), Vector3(sx * (w / 2.0 - 0.05), 0.15, 0.0), 0.004)
	for k in 5:
		hd.box(oak, Vector3(w, 0.025, 0.066), Vector3(0.0, 0.79, -0.16 + k * 0.08), 0.004)
	for k in 3:
		hd.box(hd.oak_dark, Vector3(w - 0.12, 0.02, 0.1), Vector3(0.0, 0.18, -0.12 + k * 0.12), 0.003)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stem = painted(Color("4a5a2a"), 0.7, 0.0)
	var greens := [Color("3f6a2c"), Color("4c7a34"), Color("6c7f5a"), Color("566e34"), Color("3a6b30")]
	var kinds := [[0.24, 7, 0.06], [0.2, 9, 0.04], [0.26, 6, 0.07], [0.14, 14, 0.022], [0.22, 10, 0.045]]
	for k in 5:
		var p := Vector3(-0.56 + k * 0.28, 0.8025, 0.0)
		prop(g, "planter_pot_clay", p, rng.randf() * TAU, 0.85)
		var soil := Vector3(p.x, p.y + 0.17, p.z)
		hd.turned(painted(Color("3a2c22"), 1.0, 0.0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.0, 0.008)]), soil, 16)
		herb(hd, stem, leaf_mats(greens[k]), soil, kinds[k][0], kinds[k][1], kinds[k][2], rng)
	# a watering can of zinc-grey iron at the end
	var can = painted(Color("8d9394"), 0.45, 0.6)
	hd.turned(can, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.088, 0.18), Vector2(0.07, 0.2), Vector2(0.0, 0.2)]), Vector3(0.52, 0.19, 0.04), 20)
	hd.rod(can, Vector3(0.6, 0.2, 0.04), Vector3(0.78, 0.36, 0.04), 0.012, 8)
	hd.ring(can, Vector3(0.45, 0.3, 0.04), 0.06, 0.006, Basis(Vector3(1, 0, 0), PI / 2.0), 16)

## the lemon tree in an oak tub with iron hoops: a trunk forking into boughs, twigs at their ends in leaves, lemons
static func lemon_tree(hd, g: Node3D) -> void:
	var up_oak = hd.upright.get(hd.oak, hd.oak)
	hd.turned(up_oak, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.3, 0.05), Vector2(0.34, 0.25), Vector2(0.36, 0.45),
		Vector2(0.33, 0.45), Vector2(0.31, 0.4), Vector2(0.0, 0.4)]), Vector3.ZERO, 32)
	for e in [[0.305, 0.08], [0.352, 0.38]]:
		hd.ring(hd.iron, Vector3(0, e[1], 0), e[0], 0.008, Basis.IDENTITY, 36)
	for k in 16:      # the staves' joints
		var a := TAU * k / 16.0
		hd.box(hd.oak_dark, Vector3(0.004, 0.4, 0.01), Vector3(cos(a) * 0.32, 0.225, sin(a) * 0.32), 0.0, -a)
	hd.turned(painted(Color("3a2c22"), 1.0, 0.0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.32, 0.0), Vector2(0.0, 0.01)]), Vector3(0, 0.4, 0), 24)
	var bark = hd.undyed(Kit.pbr("dark_wood", Color.WHITE, 0.2, 1.0, 0.0, 0.9), Color("5a4a3a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var fork := Vector3(0.02, 1.12, 0.0)
	hd.rod(bark, Vector3(0.0, 0.4, 0.0), fork, 0.03, 8)
	var mats := leaf_mats(Color("2f5a24"))
	var ends := []
	for b in 5:
		var a := TAU * b / 5.0 + rng.randf_range(-0.3, 0.3)
		var mid := fork + Vector3(cos(a) * 0.16, rng.randf_range(0.2, 0.28), sin(a) * 0.16)
		var end := mid + Vector3(cos(a) * 0.14, rng.randf_range(0.14, 0.22), sin(a) * 0.14)
		hd.rod(bark, fork, mid, 0.018, 6)
		hd.rod(bark, mid, end, 0.011, 6)
		ends.append(mid)
		ends.append(end)
	# the crown: twigs from the boughs out to points on a rounded crown, each in leaves, the leaves thickest at the outside
	var centre := Vector3(0.0, 1.68, 0.0)
	var tips := []
	for tw in 44:
		var d := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.55, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var to := centre + Vector3(d.x * 0.46, d.y * 0.36, d.z * 0.46) * rng.randf_range(0.85, 1.05)
		var from: Vector3 = ends[0]
		for e in ends:
			if (e as Vector3).distance_to(to) < from.distance_to(to):
				from = e
		hd.rod(bark, from, to, 0.0045, 4)
		tips.append(to)
		for i in 16:
			var t := 0.3 + 0.7 * pow(float(i) / 15.0, 0.7)
			var p: Vector3 = from.lerp(to, t) + Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))
			var out := (p - centre).normalized() + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.3, 0.7), rng.randf_range(-0.7, 0.7))
			leaf(hd, mats, p, out, rng.randf_range(0.055, 0.08), rng)
	# lemons: a turned fruit with its nipple and stalk end, the peel's pitted relief from the limewash scan, a waxy sheen
	var peel = hd.undyed(Kit.pbr("plaster_limewash", Color.WHITE, 0.05, 1.0, 0.0, 0.42), Color("e8c23a"))
	for k in 9:      # lemons hanging in the crown's lower half
		var t: Vector3 = tips[(k * 7) % tips.size()]
		if t.y > centre.y + 0.1:
			t.y = centre.y - 0.12 + 0.05 * (k % 3)
		var at := t * Vector3(0.9, 1.0, 0.9) + Vector3(0.0, -0.06, 0.0)
		hd.rod(bark, at + Vector3(0, 0.05, 0), at + Vector3(0, 0.1, 0), 0.0025, 4)
		hd.turned(peel, PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.006, -0.046), Vector2(0.012, -0.044), Vector2(0.026, -0.034), Vector2(0.032, -0.015),
			Vector2(0.033, 0.005), Vector2(0.029, 0.026), Vector2(0.02, 0.04), Vector2(0.009, 0.046), Vector2(0.0, 0.05)]), at, 14, Basis(Vector3(0, 0, 1), rng.randf_range(-0.3, 0.3)))

# ---------------------------------------------------------------- the Coat Landing

## an oak peg rail on the wall, four turned pegs, and on each a wool cloak hung by its hood: the cloth gathered at the peg
## and falling in folds, wider at the hem
static func cloaks(hd) -> void:
	var wall := -0.43
	hd.box(hd.oak, Vector3(1.8, 0.1, 0.025), Vector3(0.0, 1.7, wall + 0.0125), 0.005)
	hd.box(hd.oak, Vector3(1.82, 0.02, 0.04), Vector3(0.0, 1.76, wall + 0.02), 0.004)
	var wool := Kit.pbr("poly_wool_herringbone", Color.WHITE, 0.18, 1.0, 0.0, 1.0)
	var dyes := [Color("3d5a3a"), Color("3a3a48"), Color("7a4b2a"), Color("6a2f35")]
	for k in 4:
		var px := -0.66 + k * 0.44
		var peg := Vector3(px, 1.69, wall + 0.025)
		hd.turned(hd.oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.014, 0.05), Vector2(0.016, 0.085), Vector2(0.024, 0.1), Vector2(0.0, 0.11)]),
			peg, 12, Basis(Vector3(1, 0, 0), PI / 2.0 - 0.3))
		var m: StandardMaterial3D = hd.undyed(wool, dyes[k])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var len_ := 1.02 + 0.06 * (k % 2)
		var ph := k * 1.7
		var top := Vector3(px, 1.66, wall + 0.06)
		var front := func(u: float, v: float) -> Vector3:
			var wd := lerpf(0.1, 0.56, pow(v, 0.6))
			var x := (u - 0.5) * wd
			var bulge := sin(PI * u)
			var z := 0.02 + bulge * (0.05 + 0.1 * pow(v, 0.7)) + bulge * v * 0.022 * sin(u * PI * 6.0 + ph)
			return top + Vector3(x, -v * len_, z)
		var back_ := func(u: float, v: float) -> Vector3:
			var wd := lerpf(0.1, 0.56, pow(v, 0.6))
			return top + Vector3((u - 0.5) * wd, -v * len_, 0.02 - 0.03 * sin(PI * u) * minf(1.0, v * 3.0))
		hd.add(m, hd.surf(front, 16, 14, top + Vector3(0, -len_ * 0.5, -0.2), false), Transform3D.IDENTITY)
		hd.add(m, hd.surf(back_, 16, 14, top + Vector3(0, -len_ * 0.5, 0.3), false), Transform3D.IDENTITY)
		# the hood, bunched over the peg
		hd.add(m, hd.cushion_mesh(0.24, 0.12, 0.1, 0.6), Transform3D(Basis(Vector3(1, 0, 0), 0.5), top + Vector3(0, 0.03, 0.05)))
		# the hem's turned-up edge
		hd.add(m, hd.surf(func(u: float, v: float) -> Vector3:
			var p: Vector3 = front.call(u, 1.0).lerp(back_.call(u, 1.0), v)
			return p + Vector3(0, -0.006 * sin(PI * v), 0), 16, 3, top + Vector3(0, -len_ + 0.2, 0.05), false), Transform3D.IDENTITY)

## the gilt mirror on the wall beside the pegs
static func mirror(g: Node3D) -> void:
	prop(g, "ornate_mirror_01", Vector3(0.0, 1.5, -0.28), 0.0, 1.3)
	# what it shows: the landing, the stair and the well, taken once from in front of the glass
	var probe := ReflectionProbe.new()
	probe.position = Vector3(0.0, 1.5, 0.6)
	probe.size = Vector3(7.0, 5.0, 7.0)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.interior = true
	probe.max_distance = 14.0
	g.add_child(probe)

# ---------------------------------------------------------------- the Round Door

## the coir mat inside the round door and the post on it: envelopes sealed in wax, postcards fanned out
static func post(hd, g: Node3D) -> void:
	var coir = hd.undyed(Kit.pbr("wool_rug", Color.WHITE, 0.15, 1.0, 0.0, 1.0), Color("8a6d45"))
	hd.box(coir, Vector3(1.0, 0.018, 0.6), Vector3(0.0, 0.009, 0.0), 0.006)
	var paper := Kit.pbr("paper002", Color("f1e6cf"), 0.3, 0.6, 0.0, 0.9)
	var wax = painted(Color("8c1f1f"), 0.35, 0.0)
	for k in 3:
		var at := Vector3(-0.2 + k * 0.18, 0.019 + 0.0015 * k, 0.05 * (k % 2))
		var yaw := 0.3 * k - 0.2
		hd.box(paper, Vector3(0.22, 0.003, 0.12), at, 0.0008, yaw)
		var flap := Basis(Vector3.UP, yaw)
		hd.turned(wax, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.011, 0.003), Vector2(0.0, 0.0035)]), at + flap * Vector3(0.0, 0.0015, 0.02), 10)
	prop(g, "postcard_set_01", Vector3(0.12, 0.024, 0.16), 0.5, 0.4, Basis(Vector3(1, 0, 0), -PI / 2.0))
