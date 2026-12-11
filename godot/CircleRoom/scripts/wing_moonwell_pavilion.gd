extends "res://scripts/hall_dress.gd"
## The Moonwell Pavilion, built properly (11 Dec 2026). The castle's highest roof was the generated "court" kit: flat
## lilac cylinders for columns, a black floor with painted lines, a solid dark slab of parapet round three sides with the
## doors standing in it, a dome of thin glowing tubes and no glass, a flat disc for the pool. Now, in real pieces and
## the castle's photographed PBR (model/polish/tex, model/roof/tex, CREDITS.md there):
##   floor       limestone flags in courses on a mortar bed; inside the colonnade a star chart let into the floor: black
##               marble, brass rings and rays, brass star studs joined by thin brass constellation lines
##   pool        a turned white-marble kerb (bowtell rim, step, plinth) round still water that is mostly reflection
##               (shaders/moonwell_water.gdshader: analytic ripples, and rain rings when it rains)
##   colonnade   twelve Doric columns in white marble: square plinth and moulded base, a fluted shaft with entasis,
##               necking, echinus and abacus
##   entablature a turned ring: architrave in two fasciae, a plain frieze, a cornice with its drip
##   dome        twelve bronze ribs to a crown ring, two hoops, glass panes between every pair (real transparent glass that
##               reflects the sky), small gilt stars on the ribs, a finial with the moon-orb
##   parapet     a limestone balustrade of turned balusters between plinth and coping, stopping at three gateways; each
##               gateway two piers with an arch over (the doors stand in them) and an iron lantern
## The castle's weather reaches the water (rain rings). `--nomoonwelldress` shows the generated pavilion.

const C := Vector2(8.0, 6.0)
const RING := 5.2
const COLS := 12
const POOL := 2.4
const PARAPET := 1.15
const SPRING := 4.95          # top of the entablature, where the dome's ribs stand
const CROWN := 8.1
## gateways: [wall, centre along it]
const GATES := [["w", 6.0], ["e", 6.0], ["s", 8.0]]
const GATE_HALF := 1.25

var marble: StandardMaterial3D
var black: StandardMaterial3D
var lime: StandardMaterial3D
var bronze: StandardMaterial3D
var gilt: StandardMaterial3D
var dome_glass: StandardMaterial3D
var water: ShaderMaterial
var rain_k := 0.0

func _roofpbr(folder: String, tint: Color, metres: float, rough := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://model/roof/tex/%s/" % folder
	m.albedo_texture = load(p + "albedo.jpg")
	m.normal_enabled = true
	m.normal_texture = load(p + "normal.jpg")
	m.roughness_texture = load(p + "rough.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = rough
	m.metallic = metal
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 6.0
	m.uv1_scale = Vector3.ONE / metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--nomoonwelldress"):
		return
	L = 16.0
	W = 12.0
	H = 9.0
	rng.seed = 7311
	root = Node3D.new()
	root.name = "MoonwellDress"
	room.add_child(root)
	hide_old(["base", "column", "capital", "rib", "hoop", "star", "skirt_", "n_wall_", "n_floor", "poolrim", "poolstep", "poolwater"],
		["beam", "crownring", "crown", "finial"])
	base_materials()
	# the flags here are pale limestone, as the colonnade's
	flags.clear()
	for c in ["c9c3b6", "bdb6a8", "d2ccbf", "b4ae a2".replace(" ", "")]:
		flags.append(world(Kit.pbr("dressed_stone", Color(c), 0.8, 1.2, 0.0, 0.8)))
	marble = _roofpbr("white_marble", Color("e6e2da"), 1.6, 0.7)
	marble.metallic_specular = 0.45      # honed, not mirror-polished
	black = _roofpbr("black_marble", Color("8a8a92"), 2.4, 0.3)
	lime = world(Kit.pbr("dressed_stone", Color("d4cec2"), 0.9, 1.0, 0.0, 0.85))
	bronze = Kit.pbr("copper_hammered", Color("6a5030"), 0.6, 0.7, 0.85, 0.45)
	gilt = Kit.pbr("brass_aged", Color("e0b860"), 0.4, 0.6, 1.0, 0.32)
	dome_glass = StandardMaterial3D.new()
	dome_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dome_glass.albedo_color = Color(0.82, 0.88, 0.98, 0.12)
	dome_glass.roughness = 0.04
	dome_glass.metallic_specular = 1.0
	dome_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	no_shadow[dome_glass] = true
	water = ShaderMaterial.new()
	water.shader = load("res://shaders/moonwell_water.gdshader")
	_floor()
	_chart()
	_pool()
	_colonnade()
	_entablature()
	_dome()
	_parapet()
	hide_old(["cushion", "teatop", "tealeg", "teapot", "teacup", "wishstone", "stem", "bloom", "leaf", "floatlamp_"], ["moon_in_well"])
	_props_materials()
	_wishstone(Vector2(3.2, 9.2))
	for c in [[4.0, 3.6, "4a2c5a", 0.3], [4.6, 4.6, "8a6a34", -0.5], [11.6, 8.0, "4a2c5a", 0.9], [11.0, 7.0, "2c3c5a", -0.2]]:
		_floor_cushion(Vector2(c[0], c[1]), Color(c[2]), c[3])
	_tea_table(Vector2(12.2, 4.4))
	_moonflowers(3.6, 12)
	for lp in [Vector2(5.0, 3.4), Vector2(11.0, 3.6), Vector2(8.0, 9.8), Vector2(3.4, 7.0)]:
		_paper_lantern(Vector3(lp.x, 1.7, lp.y))
	flush()
	_water_surface()
	_silver_kit()
	_probe()
	print("moonwell pavilion: dressed, %d flags materials, %d gates" % [flags.size(), GATES.size()])

func _process(dt: float) -> void:
	t += dt
	_retake(dt)
	if water != null and room != null:
		var Weather := preload("res://scripts/weather.gd")
		var k := Weather.kind(room)
		var want: float = {"drizzle": 0.35, "rain": 0.7, "storm": 1.0}.get(k, 0.0)
		rain_k = lerpf(rain_k, want, minf(1.0, dt))
		water.set_shader_parameter("rain", rain_k)
		water.set_shader_parameter("stir", 0.35 + 0.65 * (1.0 if k == "storm" else 0.0))

# ---------------------------------------------------------------- floor

func _floor() -> void:
	var courses := []
	for i in 20:
		courses.append(0.6)
	flag_floor(0.0, 0.0, L, W, courses, 0.5, 0.95)

## the star chart let into the floor inside the colonnade: a black marble annulus between the pool and the columns,
## brass rings at its edges, twelve brass rays to the columns, studs for stars and thin brass lines joining them
func _chart() -> void:
	var r0 := POOL + 0.9
	var r1 := RING - 0.55
	var prof := PackedVector2Array([Vector2(r0, 0.026), Vector2(r1, 0.026), Vector2(r1, 0.034), Vector2(r0, 0.034)])
	add(black, _open_lathe(prof, 96, true), Transform3D(Basis.IDENTITY, Vector3(C.x, 0.0, C.y)))
	for rr in [r0, r1, (r0 + r1) / 2.0]:
		ring(gilt, Vector3(C.x, 0.036, C.y), rr, 0.012 if rr != (r0 + r1) / 2.0 else 0.006, Basis.IDENTITY, 96)
	for i in COLS:
		var a := TAU * (i + 0.5) / COLS
		var d := Vector3(cos(a), 0, sin(a))
		beam(gilt, Vector3(C.x, 0.036, C.y) + d * r0, Vector3(C.x, 0.036, C.y) + d * r1, 0.016, 0.002, 0.006)
	# stars: small eight-pointed studs, in constellations joined by fine brass lines
	var groups := [
		[[0.3, 3.7], [0.42, 3.95], [0.55, 3.75], [0.68, 4.05], [0.8, 3.85]],
		[[2.1, 3.6], [2.25, 4.1], [2.45, 3.9], [2.6, 4.2]],
		[[3.5, 3.8], [3.62, 4.15], [3.78, 3.7], [3.9, 4.0], [4.05, 3.75]],
		[[5.2, 3.65], [5.35, 3.95], [5.55, 4.15], [5.7, 3.85]],
	]
	for g in groups:
		var prev := Vector3.INF
		for s in g:
			var p := Vector3(C.x + cos(s[0]) * s[1], 0.036, C.y + sin(s[0]) * s[1])
			_star(p, 0.05 + rng.randf_range(0.0, 0.03))
			if prev != Vector3.INF:
				beam(gilt, prev, p, 0.005, 0.001, 0.003)
			prev = p
	for k in 40:
		var a := rng.randf_range(0.0, TAU)
		var rr := rng.randf_range(r0 + 0.15, r1 - 0.15)
		_star(Vector3(C.x + cos(a) * rr, 0.036, C.y + sin(a) * rr), rng.randf_range(0.015, 0.03))

func _star(at: Vector3, size: float) -> void:
	var o := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		var rr := size if k % 2 == 0 else size * 0.38
		o.append(Vector2(cos(a) * rr, sin(a) * rr))
	# a convex-enough star: two crossed four-pointed prisms
	for turn in [0.0, PI / 8.0]:
		var q := PackedVector2Array()
		for k in 8:
			var a: float = TAU * k / 8.0 + turn
			var rr := size if k % 2 == 0 else size * 0.3
			q.append(Vector2(cos(a) * rr, sin(a) * rr))
		add(gilt, Kit.prism(_hull(q), -0.002, 0.004, 0.001), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), at))
	ring(gilt, at + Vector3(0, 0.003, 0), size * 0.3, size * 0.12, Basis.IDENTITY, 10)

## the outline points sorted round (the prism wants them in order); the star's spikes stay as spikes because each of
## the two crossed pieces is itself convex enough to fan
func _hull(q: PackedVector2Array) -> PackedVector2Array:
	return q

# ---------------------------------------------------------------- the pool

func _pool() -> void:
	# kerb: inner wall down into the water, a rounded bowtell rim, a fillet, the outer face, a step, a plinth into the flags
	var prof := PackedVector2Array([
		Vector2(POOL - 0.02, 0.05), Vector2(POOL - 0.02, 0.36), Vector2(POOL + 0.02, 0.43), Vector2(POOL + 0.12, 0.46),
		Vector2(POOL + 0.26, 0.46), Vector2(POOL + 0.33, 0.43), Vector2(POOL + 0.36, 0.38), Vector2(POOL + 0.33, 0.33),
		Vector2(POOL + 0.34, 0.3), Vector2(POOL + 0.36, 0.15), Vector2(POOL + 0.42, 0.14), Vector2(POOL + 0.74, 0.14),
		Vector2(POOL + 0.78, 0.11), Vector2(POOL + 0.8, 0.02), Vector2(POOL + 0.84, -0.02)])
	add(marble, _open_lathe(prof, 96), Transform3D(Basis.IDENTITY, Vector3(C.x, 0.0, C.y)))
	# the basin's floor under the water, dark stone
	turned(black, PackedVector2Array([Vector2(0.0, 0.04), Vector2(POOL, 0.04), Vector2(POOL, 0.06), Vector2(0.0, 0.06)]), Vector3(C.x, 0.0, C.y), 64)

func _water_surface() -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = POOL
	cm.bottom_radius = POOL
	cm.height = 0.02
	cm.radial_segments = 96
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = water
	mi.position = Vector3(C.x, 0.31, C.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "moonwell_water"
	root.add_child(mi)

# ---------------------------------------------------------------- the colonnade

## a fluted column shaft from y 0 to h: radius r0 at the foot to r1 at the top with a little entasis, `flutes` shallow
## concave flutes meeting in sharp arrises, smooth normals worked out from the surface itself
func fluted_shaft(r0: float, r1: float, h: float, flutes := 20, per := 6, rings := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := flutes * per
	var pos := []
	for j in rings + 1:
		var v := float(j) / rings
		var rad := lerpf(r0, r1, v) + 0.012 * sin(v * PI) * (1.0 - v * 0.3)      # entasis
		var row := []
		for i in sides:
			var a := TAU * i / sides
			var f := float(i % per) / per      # 0 at an arris, through the flute's hollow
			var dip := sin(f * PI) * 0.055 * rad
			row.append(Vector3(cos(a) * (rad - dip), v * h, sin(a) * (rad - dip)))
		pos.append(row)
	for j in rings:
		for i in sides:
			var i2 := (i + 1) % sides
			var p00: Vector3 = pos[j][i]
			var p10: Vector3 = pos[j][i2]
			var p01: Vector3 = pos[j + 1][i]
			var p11: Vector3 = pos[j + 1][i2]
			var n00 := _shaft_n(pos, j, i, sides)
			var n10 := _shaft_n(pos, j, i2, sides)
			var n01 := _shaft_n(pos, j + 1, i, sides)
			var n11 := _shaft_n(pos, j + 1, i2, sides)
			for v in [[p00, n00], [p10, n10], [p11, n11], [p00, n00], [p11, n11], [p01, n01]]:      # clockwise from outside: Godot's front
				st.set_normal(v[1])
				st.set_uv(Vector2(float(i) / sides * 2.0, v[0].y))
				st.add_vertex(v[0])
	return st.commit()

func _shaft_n(pos: Array, j: int, i: int, sides: int) -> Vector3:
	var a: Vector3 = pos[j][(i + sides - 1) % sides]
	var b: Vector3 = pos[j][(i + 1) % sides]
	var up: Vector3 = pos[mini(j + 1, pos.size() - 1)][i] - pos[maxi(j - 1, 0)][i]
	var n := (b - a).cross(up).normalized()
	var p: Vector3 = pos[j][i]
	if n.dot(Vector3(p.x, 0, p.z)) < 0.0:
		n = -n
	return n

func _colonnade() -> void:
	var shaft := fluted_shaft(0.26, 0.215, 3.62)
	var base_prof := PackedVector2Array([Vector2(0.0, 0.18), Vector2(0.36, 0.18), Vector2(0.37, 0.2), Vector2(0.36, 0.25),
		Vector2(0.33, 0.27), Vector2(0.3, 0.27), Vector2(0.29, 0.3), Vector2(0.31, 0.33), Vector2(0.3, 0.36), Vector2(0.27, 0.38),
		Vector2(0.265, 0.4), Vector2(0.0, 0.4)])
	var cap_prof := PackedVector2Array([Vector2(0.0, 4.0), Vector2(0.222, 4.0), Vector2(0.232, 4.02), Vector2(0.232, 4.04),
		Vector2(0.222, 4.06), Vector2(0.222, 4.08), Vector2(0.24, 4.09), Vector2(0.3, 4.12), Vector2(0.35, 4.16), Vector2(0.37, 4.2),
		Vector2(0.37, 4.22), Vector2(0.0, 4.22)])
	for i in COLS:
		var a := TAU * (i + 0.5) / COLS
		var at := Vector3(C.x + cos(a) * RING, 0.0, C.y + sin(a) * RING)
		var yaw := -a
		box(marble, Vector3(0.8, 0.18, 0.8), at + Vector3(0, 0.09, 0), 0.012, yaw)      # the plinth
		turned(marble, base_prof, at, 40)
		add(marble, shaft, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, 0.3)), at + Vector3(0, 0.4, 0)))
		turned(marble, cap_prof, at, 40)
		box(marble, Vector3(0.8, 0.14, 0.8), at + Vector3(0, 4.29, 0), 0.01, yaw)      # the abacus

# ---------------------------------------------------------------- entablature

func _entablature() -> void:
	# the section, as (radius from the centre, height), turned right round: architrave with two fasciae, frieze, cornice
	var ri := RING - 0.42
	var ro := RING + 0.42
	var outer := PackedVector2Array([Vector2(ro - 0.02, 4.36), Vector2(ro - 0.02, 4.5), Vector2(ro + 0.01, 4.52), Vector2(ro + 0.01, 4.62),
		Vector2(ro + 0.04, 4.64), Vector2(ro + 0.04, 4.66), Vector2(ro, 4.68), Vector2(ro, 4.86), Vector2(ro + 0.05, 4.88),
		Vector2(ro + 0.2, 4.9), Vector2(ro + 0.22, 4.93), Vector2(ro + 0.22, 4.97), Vector2(ro + 0.14, 5.0)])
	var top := PackedVector2Array([Vector2(ro + 0.14, 5.0), Vector2(ri - 0.1, 5.0)])
	var inner := PackedVector2Array([Vector2(ri - 0.1, 5.0), Vector2(ri - 0.1, 4.94), Vector2(ri, 4.9), Vector2(ri, 4.68),
		Vector2(ri - 0.03, 4.66), Vector2(ri - 0.03, 4.62), Vector2(ri, 4.6), Vector2(ri, 4.36)])
	var soffit := PackedVector2Array([Vector2(ri, 4.36), Vector2(ro - 0.02, 4.36)])
	for prof in [outer, top, inner, soffit]:
		add(marble, _open_lathe(prof, 120), Transform3D(Basis.IDENTITY, Vector3(C.x, 0.0, C.y)))

## a turned surface from an open profile (no end caps), so a ring's section can be spun without closing its middle.
## `up` turns its faces to look up (a flat annulus seen from above)
func _open_lathe(profile: PackedVector2Array, sides := 48, up := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var p0 := profile[i]
		var p1 := profile[i + 1]
		var slope := Vector2(p1.y - p0.y, -(p1.x - p0.x)).normalized()
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var q := [[a0, p0], [a1, p0], [a1, p1], [a0, p1]]
			var vs := []
			for e in q:
				var dir := Vector3(cos(e[0]), 0, sin(e[0]))
				var n := (dir * slope.x + Vector3(0, slope.y, 0)).normalized()
				vs.append([dir * e[1].x + Vector3(0, e[1].y, 0), n])
			var order := [0, 1, 2, 0, 2, 3]
			# keep the faces' winding to their normals (front faces are clockwise in Godot)
			var f: Vector3 = (vs[1][0] - vs[0][0]).cross(vs[2][0] - vs[0][0])
			if f.dot(vs[0][1]) > 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for tt in order:
				st.set_normal(vs[tt][1])
				st.add_vertex(vs[tt][0])
	var m := st.commit()
	return m

# ---------------------------------------------------------------- the dome

func _rib_pt(a: float, k: float) -> Vector3:
	# a quarter of an ellipse from the entablature's inner edge up to the crown ring
	var rr := (RING - 0.3) * cos(k * PI / 2.0) + 0.34 * sin(k * PI / 2.0)
	return Vector3(C.x + cos(a) * rr, SPRING + (CROWN - SPRING) * sin(k * PI / 2.0), C.y + sin(a) * rr)

func _dome() -> void:
	var steps := 18
	var ribs := []
	for i in COLS:
		var a := TAU * (i + 0.5) / COLS
		var pts := []
		for k in steps + 1:
			pts.append(_rib_pt(a, float(k) / steps))
		ribs.append(pts)
		rib(bronze, pts, 0.07, 0.11, 0.008)
		# gilt stars along the rib, as a star chart's
		for k in [5 + i % 3, 10 + (i * 5) % 4, 15]:
			var p: Vector3 = pts[k]
			var out := (p - Vector3(C.x, p.y, C.y)).normalized()
			_gstar(p - out * 0.05 - Vector3(0, 0.03, 0))
	for hk in [6, 12]:
		var hoop := []
		for i in COLS:
			hoop.append(ribs[i][hk])
		hoop.append(ribs[0][hk])
		rib(bronze, hoop, 0.04, 0.05, 0.005)
	# glass panes between each pair of ribs, course by course
	for i in COLS:
		var a0: Array = ribs[i]
		var a1: Array = ribs[(i + 1) % COLS]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in steps:
			var q := [a0[k], a1[k], a1[k + 1], a0[k + 1]]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
			var mid: Vector3 = (q[0] + q[2]) / 2.0
			if n.dot(mid - Vector3(C.x, SPRING, C.y)) < 0.0:
				n = -n
			for tt in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.add_vertex(q[tt])
		add(dome_glass, st.commit(), Transform3D.IDENTITY)
	# the crown: a turned bronze ring, the gilt finial, and the moon-orb that glows a little at night
	turned(bronze, PackedVector2Array([Vector2(0.0, CROWN - 0.06), Vector2(0.46, CROWN - 0.06), Vector2(0.5, CROWN), Vector2(0.46, CROWN + 0.08),
		Vector2(0.3, CROWN + 0.12), Vector2(0.0, CROWN + 0.12)]), Vector3(C.x, 0.0, C.y), 40)
	turned(gilt, PackedVector2Array([Vector2(0.0, CROWN + 0.12), Vector2(0.09, CROWN + 0.14), Vector2(0.05, CROWN + 0.3), Vector2(0.08, CROWN + 0.36),
		Vector2(0.03, CROWN + 0.5), Vector2(0.012, CROWN + 0.9), Vector2(0.0, CROWN + 0.95)]), Vector3(C.x, 0.0, C.y), 24)
	var orb := StandardMaterial3D.new()
	orb.albedo_color = Color(0.9, 0.92, 1.0)
	orb.roughness = 0.2
	orb.emission_enabled = true
	orb.emission = Color(0.75, 0.8, 1.0)
	orb.emission_energy_multiplier = 1.2
	no_shadow[orb] = true
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	add(orb, sm, Transform3D(Basis.IDENTITY, Vector3(C.x, CROWN - 0.24, C.y)))

func _gstar(at: Vector3) -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.028
	sm.height = 0.056
	sm.radial_segments = 8
	sm.rings = 4
	add(gilt, sm, Transform3D(Basis.IDENTITY, at))

# ---------------------------------------------------------------- the balustrade and the gateways

func _baluster_prof() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.04), Vector2(0.05, 0.06), Vector2(0.045, 0.1),
		Vector2(0.065, 0.22), Vector2(0.075, 0.32), Vector2(0.06, 0.44), Vector2(0.035, 0.56), Vector2(0.03, 0.6), Vector2(0.05, 0.62),
		Vector2(0.05, 0.66), Vector2(0.0, 0.66)])

func _parapet() -> void:
	var bal := _baluster_prof()
	for wall in ["n", "s", "w", "e"]:
		var len_ := wall_len(wall)
		var holes := []
		for g in GATES:
			if g[0] == wall:
				var gu := u_of(wall, g[1])
				holes.append([gu - GATE_HALF, gu + GATE_HALF])
		for run in runs(wall, holes):
			_balustrade(wall, run[0], run[1], bal)
	for g in GATES:
		_gateway(g[0], u_of(g[0], g[1]))

## a balustrade along a wall from u0 to u1: plinth, balusters at 0.24 m, coping with a moulded edge
func _balustrade(wall: String, u0: float, u1: float, bal: PackedVector2Array) -> void:
	var f := frame(wall)
	var w0 := 0.0
	var w1 := 0.3
	wspan(lime, f, Vector3(u0, 0.0, -0.02), Vector3(u1, 0.28, 0.3), 0.012)
	wspan(lime, f, Vector3(u0, 0.28, 0.02), Vector3(u1, 0.33, 0.28), 0.008)
	var n := maxi(1, int((u1 - u0 - 0.3) / 0.24))
	for k in n:
		var u := u0 + 0.27 + (u1 - u0 - 0.54) * (float(k) / maxf(n - 1, 1))
		add(lime, Kit.lathe(bal, 14), Transform3D(f.basis, f * Vector3(u, 0.33, 0.15)))
	wspan(lime, f, Vector3(u0, 0.99, 0.0), Vector3(u1, 1.07, 0.3), 0.01)
	wspan(lime, f, Vector3(u0, 1.07, -0.03), Vector3(u1, PARAPET, 0.33), 0.016)
	# a pier at each end
	for u in [u0, u1]:
		var c := clampf(u, u0 + 0.2, u1 - 0.2)
		wspan(lime, f, Vector3(c - 0.2, 0.0, -0.04), Vector3(c + 0.2, PARAPET + 0.06, 0.34), 0.014)

## a gateway on a wall at u: two tall piers, an arch of voussoirs over, a keystone, the pier caps; an iron lantern
func _gateway(wall: String, u: float) -> void:
	var f := frame(wall)
	var half := GATE_HALF - 0.05
	for s in [-1.0, 1.0]:
		var c: float = u + s * (half + 0.0)
		wspan(lime, f, Vector3(c - 0.28, 0.0, -0.1), Vector3(c + 0.28, 3.6, 0.4), 0.016)
		wspan(lime, f, Vector3(c - 0.33, 3.6, -0.14), Vector3(c + 0.33, 3.72, 0.44), 0.014)
		wspan(lime, f, Vector3(c - 0.33, 0.0, -0.14), Vector3(c + 0.33, 0.3, 0.44), 0.014)
	# the arch: half-round, springing from the caps
	var rr := half - 0.28
	var count := 11
	for k in count:
		var a0 := PI * k / count
		var a1 := PI * (k + 1) / count
		var am := (a0 + a1) / 2.0
		var key := k == count / 2
		var len_ := 2.0 * (rr + 0.2) * sin((a1 - a0) / 2.0) * 1.02
		var mid := Vector3(u + cos(am) * (rr + 0.2), 3.72 + sin(am) * (rr + 0.2), 0.15)
		var bs := f.basis * Basis(Vector3.BACK, am - PI / 2.0)
		add(lime, block_mesh(Vector3(len_, 0.42 if not key else 0.52, 0.5 if not key else 0.56), 0.012), Transform3D(bs, f * mid))
	# an iron lantern on a bracket on the room side of one pier
	var tip := f * Vector3(u - half, 3.05, -0.55)
	rod(iron, f * Vector3(u - half, 3.05, -0.1), tip, 0.016)
	rod(iron, f * Vector3(u - half, 2.7, -0.1), tip - (tip - f * Vector3(u - half, 3.05, -0.1)) * 0.4, 0.01)
	lantern(tip.x, tip.z, tip.y - 0.2, tip.y)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 0.6
	l.omni_range = 5.0
	l.position = Vector3(tip.x, tip.y - 0.4, tip.z)
	root.add_child(l)


# ---------------------------------------------------------------- the pavilion's things (pass 2, 11 Dec 2026)
# The generated props were primitives: a squashed lilac ball for the wishing stone, purple and ochre discs for cushions,
# a cylinder table with a ball teapot, white cones on sticks for moonflowers, a cylinder-and-ball paper lantern. The
# moon-silver style's moon "in the well" was a flat painted disc lying on the water. Now each is made properly, and the
# moon in the well is a real reflection: a reflection probe over the pavilion (re-taken every few seconds, so the moon's
# phase, the hour and the weather show in it) that the still water and the polished marble both read.

var velvet_mats := {}
var cord: StandardMaterial3D
var porcelain: StandardMaterial3D
var petal: StandardMaterial3D
var leafm: StandardMaterial3D
var rock: StandardMaterial3D
var paper: StandardMaterial3D
var lantern_wood: StandardMaterial3D
var probe: ReflectionProbe
var probe_t := 0.0

func _props_materials() -> void:
	cord = Kit.pbr("brass_aged", Color("d8b870"), 0.3, 0.6, 0.6, 0.45)
	porcelain = StandardMaterial3D.new()
	porcelain.albedo_color = Color("eeeae6")
	porcelain.roughness = 0.18
	porcelain.clearcoat_enabled = true
	porcelain.clearcoat = 0.8
	porcelain.clearcoat_roughness = 0.05
	porcelain.subsurf_scatter_enabled = true
	porcelain.subsurf_scatter_strength = 0.15
	petal = StandardMaterial3D.new()
	petal.albedo_color = Color(0.94, 0.94, 0.99)
	petal.roughness = 0.6
	petal.cull_mode = BaseMaterial3D.CULL_DISABLED
	petal.backlight_enabled = true
	petal.backlight = Color(0.55, 0.55, 0.6)
	petal.emission_enabled = true      # a moonflower: it gives back a little of the moon (the generator's own glow)
	petal.emission = Color(0.45, 0.47, 0.66)
	petal.emission_energy_multiplier = 0.35
	leafm = StandardMaterial3D.new()
	leafm.albedo_color = Color("3c5a30")
	leafm.roughness = 0.42
	leafm.cull_mode = BaseMaterial3D.CULL_DISABLED
	leafm.backlight_enabled = true
	leafm.backlight = Color(0.2, 0.32, 0.12)
	rock = _roofpbr("rock", Color("b8b2a8"), 0.9, 1.0)
	paper = world(Kit.pbr("paper002", Color("f2d6a8"), 0.35, 0.5, 0.0, 0.9))
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.backlight_enabled = true
	paper.backlight = Color(0.45, 0.3, 0.16)
	paper.emission_enabled = true      # lit from inside: the candle's light through the paper
	paper.emission = Color(1.0, 0.62, 0.3)
	paper.emission_energy_multiplier = 0.22
	no_shadow[paper] = true
	lantern_wood = world(Kit.pbr("dark_wood", Color("8a6a48"), 0.4, 0.8, 0.0, 0.6))

func _velvet(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not velvet_mats.has(k):
		velvet_mats[k] = world(Kit.pbr("velour_velvet", c, 0.35, 0.7, 0.0, 0.95))
	return velvet_mats[k]

## a surface from f(u, v) -> Vector3 on an nu x nv grid (u closes on itself when wrap), its normals worked out from the
## surface and turned away from `mid`, every triangle wound to face the same way as its normals
func surf(f: Callable, nu: int, nv: int, mid: Vector3, wrap := true) -> ArrayMesh:
	var cols := nu if wrap else nu + 1
	var P := []
	for j in nv + 1:
		for i in cols:
			P.append(f.call(float(i) / nu, float(j) / nv))
	var N := []
	for j in nv + 1:
		for i in cols:
			var il := (i + cols - 1) % cols if wrap else maxi(i - 1, 0)
			var ir := (i + 1) % cols if wrap else mini(i + 1, cols - 1)
			var du: Vector3 = P[j * cols + ir] - P[j * cols + il]
			var dv: Vector3 = P[mini(j + 1, nv) * cols + i] - P[maxi(j - 1, 0) * cols + i]
			var n := du.cross(dv)
			var p: Vector3 = P[j * cols + i]
			if n.length_squared() < 1e-12:
				n = p - mid
			if n.dot(p - mid) < 0.0:
				n = -n
			N.append(n.normalized())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv:
		for i in nu:
			var i2 := (i + 1) % cols if wrap else i + 1
			var a := j * cols + i
			var b := j * cols + i2
			var c := (j + 1) * cols + i
			var d := (j + 1) * cols + i2
			for tri in [[a, b, d], [a, d, c]]:
				var p0: Vector3 = P[tri[0]]
				var p1: Vector3 = P[tri[1]]
				var p2: Vector3 = P[tri[2]]
				var g := (p1 - p0).cross(p2 - p0)
				if g.length_squared() < 1e-14:
					continue
				var order: Array = tri
				if g.dot(N[tri[0]] + N[tri[1]] + N[tri[2]]) > 0.0:      # Godot's front faces wind clockwise: their cross product points in
					order = [tri[0], tri[2], tri[1]]
				for k in order:
					st.set_normal(N[k])
					st.set_uv(Vector2(float(k % cols) / nu, float(k / cols) / nv))
					st.add_vertex(P[k])
	return st.commit()

## the wishing stone: a rough-hewn standing stone (a little lean, worn shoulders, the weather's pits in it), a gilt
## crescent cut in the face that looks at the pool, a ring of field stones round its foot and the wishes left there
func _wishstone(at: Vector2) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 4417
	nz.frequency = 2.2
	nz.fractal_octaves = 4
	var tall := 1.42
	var f := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := v * tall
		var cap := 1.0
		if v > 0.72:
			cap = sqrt(maxf(0.0, 1.0 - pow((v - 0.72) / 0.28, 2.0)))
		var taper := lerpf(1.0, 0.66, v) * cap
		var d := Vector3(cos(a) * 0.36, 0.0, sin(a) * 0.25) * taper
		var n := nz.get_noise_3d(d.x * 1.6 + 3.0, y * 0.9, d.z * 1.6)
		d *= 1.0 + 0.16 * n
		if v >= 0.999:
			d = Vector3.ZERO
		return Vector3(d.x + 0.07 * v * v, y + (0.05 * n if v > 0.72 else 0.0) - (0.12 if v == 0.0 else 0.0), d.z)
	var face := (C - at).normalized()
	var yaw := atan2(face.x, face.y)      # +z of the stone's own frame turned to the pool
	var bs := Basis(Vector3.UP, yaw)
	add(rock, surf(f, 40, 22, Vector3(0, 0.7, 0)), Transform3D(bs, Vector3(at.x, 0.0, at.y)))
	# the crescent: an outer disc less an inner one, cut in and gilded, on the face to the pool
	var outline := PackedVector2Array()
	for k in 25:
		var a := lerpf(-PI * 0.78, PI * 0.78, k / 24.0)
		outline.append(Vector2(sin(a), cos(a)) * 0.13)
	for k in 25:
		var a := lerpf(PI * 0.62, -PI * 0.62, k / 24.0)
		outline.append(Vector2(sin(a) * 0.105 + 0.045, cos(a) * 0.105))
	var cres := _plate(outline, 0.012)
	var yc := 0.98
	var rz: float = f.call(0.25, yc / tall).z      # the face's own depth there (u 0.25 is +z)
	add(gilt, cres, Transform3D(bs * Basis(Vector3.BACK, PI * 0.1), Vector3(at.x, yc, at.y) + bs * Vector3(0.06, 0.0, rz - 0.004)))
	# field stones round the foot, and what people have left: coins, a candle stub, a shell
	for k in 11:
		var a := TAU * k / 11.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(0.5, 0.62)
		var sz := rng.randf_range(0.07, 0.12)
		var sm := SphereMesh.new()
		sm.radius = sz
		sm.height = sz * 1.1
		sm.radial_segments = 10
		sm.rings = 6
		add(rock, sm, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.3, 0.8, 1.0)), Vector3(at.x + cos(a) * r, sz * 0.25, at.y + sin(a) * r)))
	for k in 6:
		var a := rng.randf_range(-0.9, 0.9) + atan2(face.y, face.x)
		var r := rng.randf_range(0.33, 0.44)
		var cy := CylinderMesh.new()
		cy.top_radius = 0.011
		cy.bottom_radius = 0.011
		cy.height = 0.003
		cy.radial_segments = 14
		add(gilt, cy, Transform3D(Basis(Vector3(rng.randf() - 0.5, 0, rng.randf() - 0.5).normalized(), rng.randf_range(0.0, 0.25)), Vector3(at.x + cos(a) * r, 0.0035 + k * 0.0006, at.y + sin(a) * r)))
	var cs := Vector2(cos(atan2(face.y, face.x) + 0.6), sin(atan2(face.y, face.x) + 0.6)) * 0.4 + at
	candle(Vector3(cs.x, 0.0, cs.y), 0.07, 0.022)

## a flat shape `outline` (a closed loop in the x/y plane) made solid `depth` deep, standing on z 0..depth
func _plate(outline: PackedVector2Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(outline)
	for side in [0.0, depth]:
		for i in range(0, tris.size(), 3):
			var ids := [tris[i], tris[i + 1], tris[i + 2]]
			var p0 := outline[ids[0]]
			var p1 := outline[ids[1]]
			var p2 := outline[ids[2]]
			var up := (p1 - p0).cross(p2 - p0) > 0.0
			var front: bool = side > 0.0
			var order := [0, 1, 2] if up != front else [0, 2, 1]
			for o in order:
				var q := outline[ids[o]]
				st.set_normal(Vector3(0, 0, 1) if front else Vector3(0, 0, -1))
				st.add_vertex(Vector3(q.x, q.y, side))
	var n := outline.size()
	var ccw := 0.0
	for i in n:
		ccw += outline[i].cross(outline[(i + 1) % n])
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var out := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized() * (1.0 if ccw > 0.0 else -1.0)
		var quad := [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, depth), Vector3(a.x, a.y, depth)]
		for tri in [[0, 1, 2], [0, 2, 3]]:
			var p0: Vector3 = quad[tri[0]]
			var g: Vector3 = (quad[tri[1]] - p0).cross(quad[tri[2]] - p0)
			var order: Array = tri if g.dot(out) < 0.0 else [tri[0], tri[2], tri[1]]
			for k in order:
				st.set_normal(out)
				st.add_vertex(quad[k])
	return st.commit()

## a plump square floor cushion: velvet over a superellipsoid, sunk at its middle where the button pulls it in, gilt
## cord piping along the seam, a tassel at each corner, and a smaller one tossed on top
func _floor_cushion(at: Vector2, c: Color, yaw: float, size := 0.8, tall := 0.22, top := true) -> void:
	var m := _velvet(c)
	var a2 := size * 0.5
	var h2 := tall * 0.5
	var spow := func(x: float, e: float) -> float:
		return signf(x) * pow(absf(x), e)
	var body := func(u: float, v: float) -> Vector3:
		var ph := u * TAU
		var th := lerpf(-PI / 2.0, PI / 2.0, v)
		var x: float = a2 * spow.call(cos(th), 0.55) * spow.call(cos(ph), 0.3)
		var z: float = a2 * spow.call(cos(th), 0.55) * spow.call(sin(ph), 0.3)
		var rr := sqrt(x * x + z * z) / a2
		var y: float = h2 * spow.call(sin(th), 0.8) * (1.0 - 0.45 * pow(minf(rr, 1.0), 3.0))
		y -= signf(y) * 0.045 * exp(-rr * rr / 0.03)      # the button's pull
		return Vector3(x, y, z)
	var bs := Basis(Vector3.UP, yaw)
	var base := Vector3(at.x, h2 * 0.92, at.y)
	add(m, surf(body, 48, 20, Vector3.ZERO), Transform3D(bs, base))
	# the seam's piping
	var seam := []
	for k in 65:
		seam.append(body.call(k / 64.0, 0.5))
	for k in 64:
		rod(cord, base + bs * seam[k], base + bs * seam[k + 1], 0.0065, 6)
	for s in [1.0, -1.0]:
		var bt := SphereMesh.new()
		bt.radius = 0.016
		bt.height = 0.018
		add(cord, bt, Transform3D(bs, base + Vector3(0, s * (h2 - 0.045), 0)))
	for k in 4:      # a tassel at each corner
		var cp: Vector3 = base + bs * body.call(0.125 + k * 0.25, 0.5)
		var out := (cp - base) * Vector3(1, 0, 1)
		var tp := cp + out.normalized() * 0.03
		turned(cord, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.016, -0.02), Vector2(0.022, -0.075), Vector2(0.0, -0.08)]), tp, 10)
	if top:
		var tc := Vector2(at.x, at.y) + Vector2(cos(yaw + 0.8), sin(yaw + 0.8)) * 0.08
		var col := Color("b08a4a") if c.r < 0.4 else Color("4a2c5a")
		var m2 := _velvet(col)
		var t2 := 0.13
		var s2 := 0.48
		var body2 := func(u: float, v: float) -> Vector3:
			var p: Vector3 = body.call(u, v)
			return Vector3(p.x * s2 / size, p.y * t2 / tall, p.z * s2 / size)
		var tilt := Basis(Vector3.UP, yaw + 0.7) * Basis(Vector3.RIGHT, 0.12)
		add(m2, surf(body2, 40, 16, Vector3.ZERO), Transform3D(tilt, Vector3(tc.x, tall * 0.92 + t2 * 0.42, tc.y)))

## the tea table: a turned oak pedestal table on three feet, a porcelain pot with spout, handle, lid and knob, two
## cups on saucers and a little sugar bowl
func _tea_table(at: Vector2) -> void:
	var ox := Vector3(at.x, 0.0, at.y)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.42), Vector2(0.5, 0.42), Vector2(0.52, 0.43), Vector2(0.52, 0.455), Vector2(0.5, 0.47), Vector2(0.0, 0.47)]), ox, 48)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.08), Vector2(0.07, 0.08), Vector2(0.075, 0.1), Vector2(0.05, 0.14), Vector2(0.045, 0.24), Vector2(0.065, 0.28), Vector2(0.045, 0.32), Vector2(0.04, 0.38), Vector2(0.075, 0.405), Vector2(0.08, 0.42), Vector2(0.0, 0.42)]), ox, 20)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var pts := [ox + d * 0.05 + Vector3(0, 0.13, 0), ox + d * 0.18 + Vector3(0, 0.07, 0), ox + d * 0.3 + Vector3(0, 0.02, 0)]
		rib(oak_dark, pts, 0.04, 0.05, 0.008)
		turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.022, 0.025), Vector2(0.0, 0.03)]), ox + d * 0.3, 10)
	var ty := 0.47
	var pot := ox + Vector3(-0.08, ty, 0.06)
	turned(porcelain, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.06, 0.008), Vector2(0.095, 0.04), Vector2(0.11, 0.08), Vector2(0.1, 0.12), Vector2(0.07, 0.15), Vector2(0.05, 0.155), Vector2(0.05, 0.16), Vector2(0.0, 0.16)]), pot, 32)
	turned(porcelain, PackedVector2Array([Vector2(0.0, 0.16), Vector2(0.052, 0.16), Vector2(0.045, 0.175), Vector2(0.015, 0.185), Vector2(0.016, 0.2), Vector2(0.0, 0.205)]), pot, 24)
	var sp := [pot + Vector3(0.085, 0.05, 0), pot + Vector3(0.14, 0.09, 0), pot + Vector3(0.17, 0.14, 0)]
	rod(porcelain, sp[0], sp[1], 0.017, 10)
	rod(porcelain, sp[1], sp[2], 0.011, 10)
	for k in 10:      # the handle: a loop on the far side
		var a0 := lerpf(-PI * 0.55, PI * 0.55, k / 10.0)
		var a1 := lerpf(-PI * 0.55, PI * 0.55, (k + 1) / 10.0)
		var c0 := pot + Vector3(-0.1 - 0.05 * cos(a0), 0.085 + 0.045 * sin(a0), 0)
		var c1 := pot + Vector3(-0.1 - 0.05 * cos(a1), 0.085 + 0.045 * sin(a1), 0)
		rod(porcelain, c0, c1, 0.01, 8)
	for e in [[0.26, 0.11], [-0.2, -0.2]]:
		var cp := ox + Vector3(e[0], ty, e[1])
		turned(porcelain, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.075, 0.008), Vector2(0.078, 0.012), Vector2(0.0, 0.01)]), cp, 28)
		turned(porcelain, PackedVector2Array([Vector2(0.0, 0.01), Vector2(0.022, 0.01), Vector2(0.03, 0.02), Vector2(0.042, 0.05), Vector2(0.046, 0.072), Vector2(0.04, 0.072), Vector2(0.036, 0.05), Vector2(0.0, 0.03)]), cp, 28)
		ring(porcelain, cp + Vector3(0.05, 0.045, 0), 0.016, 0.004, Basis.IDENTITY.rotated(Vector3.RIGHT, PI / 2.0), 12)
		var tea := CylinderMesh.new()
		tea.top_radius = 0.039
		tea.bottom_radius = 0.039
		tea.height = 0.002
		var teamat := StandardMaterial3D.new()
		teamat.albedo_color = Color("6a3a14")
		teamat.roughness = 0.05
		add(teamat, tea, Transform3D(Basis.IDENTITY, cp + Vector3(0, 0.06, 0)))
	turned(porcelain, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.045, 0.03), Vector2(0.04, 0.05), Vector2(0.044, 0.055), Vector2(0.0, 0.062)]), ox + Vector3(0.12, ty, -0.22), 24)

## a moonflower ring round the pool: clumps of three stems with white trumpet blooms turned up to the moon, five lobes
## to the mouth, and heart-shaped leaves bending out from their feet
func _moonflowers(rad: float, n: int) -> void:
	var bloom := func(u: float, v: float) -> Vector3:
		var ph := u * TAU
		var r := 0.007 + 0.085 * pow(v, 2.4)
		r *= 1.0 + 0.16 * pow(v, 5.0) * cos(5.0 * ph)
		return Vector3(cos(ph) * r, 0.12 * v - 0.025 * pow(v, 7.0), sin(ph) * r)
	var bm := surf(bloom, 40, 12, Vector3(0, -0.4, 0))
	var leaf := func(u: float, v: float) -> Vector3:
		var s := u * 2.0 - 1.0
		var w := 0.085 * pow(sin(PI * minf(1.0, v * 1.05)), 0.9) * (1.0 + 0.5 * (1.0 - v)) * (1.0 - 0.25 * v)
		var y := 0.018 * absf(s) - 0.07 * v * v
		return Vector3(s * w, y, v * 0.22)
	var lm := surf(leaf, 10, 10, Vector3(0, -1.0, 0.1), false)
	for i in n:
		var a := TAU * i / n + 0.15
		var fx := C.x + rad * cos(a)
		var fz := C.y + rad * sin(a)
		for j in 3:
			var e: Array = [[0.0, 0.0, 0.62], [0.12, 0.08, 0.48], [-0.1, 0.1, 0.4]][j]
			var b := Vector3(fx + e[0], 0.0, fz + e[1])
			var lean := Vector3(0.06 * (1.0 if j % 2 else -1.0), 0.0, 0.03)
			var hh: float = e[2]
			var p1 := b + Vector3(lean.x * 0.3, hh * 0.5, 0.0)
			var p2 := b + Vector3(lean.x, hh, lean.z)
			rod(leafm, b, p1, 0.007, 6)
			rod(leafm, p1, p2, 0.006, 6)
			# the calyx, and the bloom on it facing along the stem, tipped a little more toward the open sky
			var dir := (p2 - p1).normalized().lerp(Vector3.UP, 0.3).normalized()
			var bb := Basis(Vector3.UP.cross(dir).normalized() if absf(dir.y) < 0.999 else Vector3.RIGHT, Vector3.UP.angle_to(dir))
			turned(leafm, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.008, -0.015), Vector2(0.012, 0.0), Vector2(0.0, 0.01)]), p2, 8, bb)
			add(petal, bm, Transform3D(bb * Basis(Vector3.UP, rng.randf() * TAU), p2))
		for k in 3:
			var la := a + rng.randf_range(-1.2, 1.2) + PI * (k % 2)
			add(leafm, lm, Transform3D(Basis(Vector3.UP, -la + PI / 2.0) * Basis(Vector3.RIGHT, -0.35), Vector3(fx, 0.025, fz)))

## a round paper lantern drifting at face height (a candle inside, the room's own light already hangs there): ribbed
## paper on bamboo hoops, a dark wooden collar and foot, a short cord and a silk tassel
func _paper_lantern(at: Vector3) -> void:
	var body := func(u: float, v: float) -> Vector3:
		var ph := u * TAU
		var th := lerpf(-PI / 2.0, PI / 2.0, v)
		var sg := (th + PI / 2.0) / PI * 8.0      # the hoops sit at whole numbers of this
		var r := 0.16 * cos(th) * (1.0 - 0.03 * pow(absf(sin(PI * sg)), 1.5))      # the paper sags between the hoops
		r = maxf(r, 0.05)
		return Vector3(cos(ph) * r, 0.15 * sin(th), sin(ph) * r)
	add(paper, surf(body, 32, 28, Vector3.ZERO), Transform3D(Basis.IDENTITY, at))
	for k in 7:      # the hoops the paper is stretched on
		var th := lerpf(-PI / 2.0, PI / 2.0, (k + 1) / 8.0)
		var r := 0.16 * cos(th)
		if r > 0.06:
			ring(lantern_wood, at + Vector3(0, 0.15 * sin(th), 0), r + 0.002, 0.0028, Basis.IDENTITY, 28)
	turned(lantern_wood, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.066, 0.012), Vector2(0.05, 0.03), Vector2(0.03, 0.036), Vector2(0.0, 0.036)]), at + Vector3(0, 0.142, 0), 18)
	turned(lantern_wood, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.066, -0.012), Vector2(0.04, -0.03), Vector2(0.0, -0.03)]), at + Vector3(0, -0.142, 0), 18)
	rod(cord, at + Vector3(0, 0.175, 0), at + Vector3(0, 0.26, 0), 0.003, 6)
	ring(cord, at + Vector3(0, 0.27, 0), 0.012, 0.0025, Basis(Vector3.RIGHT, PI / 2.0), 12)
	rod(velvet, at + Vector3(0, -0.17, 0), at + Vector3(0, -0.23, 0), 0.004, 6)
	turned(velvet, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.01, 0.0), Vector2(0.014, -0.015), Vector2(0.02, -0.09), Vector2(0.0, -0.095)]), at + Vector3(0, -0.23, 0), 12)

## the moon-silver style's own silver (its gates, the dial, the ring of the hung moon) given a real metal surface here:
## the castle's photographed lead sheet (model/roof/tex/lead) lightened to silver, metallic, with its own scratches
func _silver_kit() -> void:
	var st: Variant = room.get("style")
	if st is Object and st.get("kit") is Object:
		st = st.get("kit")      # the room's style holds its kit (scripts/styles/moon_silver.gd), which holds the materials
	if st == null or not (st is Object) or not (st.get("m_silver") is StandardMaterial3D):
		return
	# the style's moon writing lies on the floor it found (y 0): lift it onto the new flags and chart (top 0.034)
	var plaques = st.get("_plaques")
	if plaques is Array:
		for n in plaques:
			if n is Node3D:
				n.position.y += 0.036
				if Slot.has(room, "--styledebug"):
					print("moon writing at ", n.global_position, " shown ", n.is_visible_in_tree())
	var src := _roofpbr("lead", Color("e4e8ef"), 0.6, 0.42, 0.95)
	for key in ["m_silver", "m_stone"]:
		var m: StandardMaterial3D = st.get(key)
		var from := src if key == "m_silver" else marble
		# the moonlight it holds (the style's emission) shines through its own grain, not as a flat lilac wash
		m.emission_texture = from.albedo_texture
		m.emission = Color(0.42, 0.48, 0.66)
		m.albedo_texture = from.albedo_texture
		m.normal_enabled = true
		m.normal_texture = from.normal_texture
		m.roughness_texture = from.roughness_texture
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 6.0
		m.uv1_scale = from.uv1_scale
		m.albedo_color = Color(0.86, 0.88, 0.92) if key == "m_silver" else Color("e6e2da")
		m.roughness = 0.42 if key == "m_silver" else 0.55
		m.metallic = 0.92 if key == "m_silver" else 0.0

## a reflection probe over the whole pavilion, re-taken every few seconds: the water and the marble reflect the real
## dome, columns, sky and the hung moon (its phase included), not a painted moon
func _probe() -> void:
	probe = ReflectionProbe.new()
	probe.name = "moonwell_probe"
	probe.position = Vector3(C.x, 1.4, C.y)
	probe.size = Vector3(L + 2.0, 12.0, W + 2.0)
	probe.origin_offset = Vector3(0, -1.0, 0)
	probe.box_projection = true
	probe.max_distance = 60.0
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 1.0
	room.add_child(probe)

func _retake(dt: float) -> void:
	if probe == null:
		return
	probe_t += dt
	if probe_t > 6.0:      # moving it a hair asks the renderer to take it again
		probe_t = 0.0
		probe.origin_offset.y = -1.0 + (0.001 if probe.origin_offset.y < -1.0 else -0.001)
