extends "res://scripts/shell_props.gd"
## What the Charms classroom, the Copyists' Chute and the Cartographer's Closet share (29 Dec 2026), on top of the furniture
## kit: a gathered curtain, drawn pictures (scripts/godot/make_dress_pictures.py) on paper of any size, the polish layer's
## real models baked into the room's batches, lamps of coloured glass, an iron candle tree, and floor given back where a
## generated box was taken away.

const PICTURES := "res://model/polish/pictures/%s.jpg"
var lamp_tints := {}      # lamp name -> [colour, how strong]: kept through every hour
var _pics := {}
var _dyed := {}
var casts := []      # the materials whose pieces throw shadows (the furniture); the small things on it do not

## the walkable floor again between x0..x1, z0..z1 (a box stood here and nothing does now); block_rect() what replaces it
func open_rect(x0: float, z0: float, x1: float, z1: float) -> void:
	var g: Dictionary = room.data.grid
	var arr: PackedByteArray = str(g.levels[0].cells).to_utf8_buffer()
	var c: float = g.cell
	for j in int(g.nz):
		for i in int(g.nx):
			var x: float = g.x0 + i * c
			var z: float = g.z0 + j * c
			if x >= x0 and x <= x1 and z >= z0 and z <= z1:
				arr[j * int(g.nx) + i] = 49
	g.levels[0].cells = arr.get_string_from_utf8()

## the lamps' own balance: each room lamp named in lamp_tints takes that colour and strength
func light_scale(n: String) -> float:
	return float(lamp_tints[n][1]) if lamp_tints.has(n) else 1.0

func tint_lamps() -> void:
	for n in lamp_tints:
		if room.lights.has(n):
			var l: Light3D = room.lights[n]
			var e: float = float(l.get_meta("energy", l.light_energy)) * float(lamp_tints[n][1])
			l.set_meta("energy", e)
			l.light_energy = e

func _process(delta: float) -> void:
	super(delta)
	if root == null:
		return
	for n in lamp_tints:      # (the room paints its own orange back on with each mood)
		if room.lights.has(n):
			room.lights[n].light_color = lamp_tints[n][0]

## a small light of ours, with no shadow
func glow(p: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = false
	l.light_specular = 0.3
	root.add_child(l)
	return l

## warm honey oak and a brown darker one, for rooms whose lamps leave the kit's oaks black (copies: Kit shares its materials)
func warm_oaks(light := Color("b9956c"), dark := Color("80604a")) -> void:
	for e in [["oak", light], ["oak_dark", dark]]:
		var was: StandardMaterial3D = get(e[0])
		var m: StandardMaterial3D = was.duplicate()
		var up: StandardMaterial3D = upright[was].duplicate()
		m.albedo_color = e[1]
		up.albedo_color = e[1]
		upright[m] = up
		set(e[0], m)
		casts += [m, up]
	brass = brass.duplicate()      # (the kit's aged brass went red under these lamps)
	brass.albedo_color = Color("f6d88c")

## velvet of a flat dye of its own
func velvet_of(c: Color, throws := false) -> StandardMaterial3D:
	var k := c.to_html()
	if not _dyed.has(k):
		_dyed[k] = undyed(cloth_of("velour_velvet", Color.WHITE, 0.5), c)
	if throws and not _dyed[k] in casts:
		casts.append(_dyed[k])
	return _dyed[k]

func flush() -> void:
	for m in batches:
		if not m in casts:
			no_shadow[m] = true
	super()

func flush_into(pivot: Node3D) -> void:
	for m in batches:
		if not m in casts:
			no_shadow[m] = true
	super(pivot)

## a material drawn by one of the game's shaders
func drawn(nm: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nm)
	return m

## the lamps the room came with throw no shadow of themselves (each cup and foot drew a black disc and a hard line)
func soften_lamps() -> void:
	for n in room.nodes:
		if str(n).begins_with("lamp") and room.nodes[n] is MeshInstance3D:
			room.nodes[n].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- pictures

func picture(nm: String, rough := 0.9, two := true) -> StandardMaterial3D:
	if not _pics.has(nm):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(PICTURES % nm)
		m.roughness = rough
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if two:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pics[nm] = m
	return _pics[nm]

## a sheet w x h lying in the frame's x/y plane, facing +z, its picture the part `uv` (x, y, w, h in 0..1) of the material's;
## `curl` lifts its corners
func sheet(mat: Material, xf: Transform3D, w: float, h: float, uv := Rect2(0, 0, 1, 1), curl := 0.0) -> void:
	var n := 6 if curl > 0.0 else 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(i: int, j: int) -> Vector3:
		var a := float(i) / n - 0.5
		var b := float(j) / n - 0.5
		return Vector3(a * w, -b * h, curl * pow(absf(a * b) * 4.0, 2.0))
	for j in n:
		for i in n:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv(uv.position + uv.size * Vector2(float(q[0]) / n, float(q[1]) / n))
				st.add_vertex(p.call(q[0], q[1]))
	st.generate_tangents()
	add(mat, st.commit(), xf)

## the turn that lays a sheet flat on a table, its foot towards the frame's +z
func flat(yaw := 0.0) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3(1, 0, 0), -PI / 2.0)

# ---------------------------------------------------------------- models

## one of the polish layer's real models (model/polish/props), baked into the batches: no draw of its own for each copy
func model(nm: String, xf: Transform3D, skip: Array = []) -> void:
	var scene: Node3D = load("res://model/polish/props/%s.glb" % nm).instantiate()
	var all := []
	walk_all(scene, all)
	for m in all:
		if m.mesh == null or str(m.name) in skip:
			continue
		var t: Transform3D = m.transform
		var p: Node = m.get_parent()
		while p != null and p != scene:
			if p is Node3D:
				t = p.transform * t
			p = p.get_parent()
		for i in m.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.create_from(m.mesh, i)
			st.deindex()
			add(m.get_active_material(i), st.commit(), xf * t)
	scene.free()

# ---------------------------------------------------------------- cloth and light

## a curtain gathered on rings along a rod from a to b (both at rod height), falling `drop`: drawn aside to `a`'s end by a
## cord at `tie` (0..1 down it; 0: hangs straight), the gathers deep at the top and bunched at the cord
func curtain(mat: Material, a: Vector3, b: Vector3, drop: float, tie := 0.0, folds := 9.0, amp := 0.06, bunch := 0.24, foot := 0.42) -> void:
	var run := b - a
	var w := run.length()
	var along := run / w
	var out := along.cross(Vector3.UP)
	var cols := int(folds * 9.0)
	var rows := 34
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid := []
	for j in rows + 1:
		var v := float(j) / rows
		var far := 1.0      # how much of the rod's length the cloth takes at this height
		if tie > 0.0:
			if v < tie:
				far = lerpf(1.0, bunch, pow(smoothstep(0.0, 1.0, v / tie), 0.8))
			else:
				far = lerpf(bunch, foot, 1.0 - pow(1.0 - (v - tie) / (1.0 - tie), 2.2))
		var row := []
		for i in cols + 1:
			var u := float(i) / cols
			var ph := u * folds * TAU
			var deep := amp * (0.55 + 0.45 * sqrt(far)) * (1.0 + 0.25 * sin(u * 17.0 + v * 2.0))
			var sag := 0.0
			if tie > 0.0 and v < tie:      # the far edge falls in a long curve, so its cloth hangs a little lower
				sag = 0.10 * u * sin(PI * v / tie)
			var p := a + along * (w * far * u + 0.012 * sin(ph * 2.0)) + out * (sin(ph) * deep + 0.02 * sin(v * 5.0 + u * 3.0))
			p.y = a.y - drop * v - sag
			row.append(p)
		grid.append(row)
	for j in rows:
		for i in cols:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_uv(Vector2(float(q[0]) / cols, float(q[1]) / rows))
				st.add_vertex(grid[q[1]][q[0]])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	add(mat, st.commit(), Transform3D.IDENTITY)

var glasses := []      # the lit glass of each, for a room to dim with its light

## a lamp of coloured glass, lit: a brass cap and foot, a ribbed bowl, hung on a chain from `top` (its bowl's middle at p)
func glass_lamp(p: Vector3, c: Color, top := 0.0, k := 1.0) -> void:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(c.r, c.g, c.b, 0.72)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.15
	g.emission_enabled = true
	g.emission = c
	g.emission_energy_multiplier = 1.5
	glasses.append(g)
	no_shadow[g] = true
	var s := Basis.from_scale(Vector3(k, k, k))
	turned(g, PackedVector2Array([Vector2(0.022, -0.13), Vector2(0.06, -0.11), Vector2(0.098, -0.05), Vector2(0.105, 0.0), Vector2(0.085, 0.06), Vector2(0.05, 0.1),
		Vector2(0.056, 0.14), Vector2(0.07, 0.165)]), p, 14, s)
	turned(brass, PackedVector2Array([Vector2(0.0, -0.185), Vector2(0.008, -0.175), Vector2(0.014, -0.155), Vector2(0.03, -0.14), Vector2(0.03, -0.125), Vector2(0.0, -0.12)]), p, 14, s)
	ring(brass, p + Vector3(0, 0.1, 0) * k, 0.052 * k, 0.005 * k, Basis.IDENTITY, 20)
	ring(brass, p, 0.106 * k, 0.004 * k, Basis.IDENTITY, 24)
	ring(brass, p + Vector3(0, 0.165, 0) * k, 0.07 * k, 0.005 * k, Basis.IDENTITY, 20)
	if top > p.y:
		for i in 3:      # three thin chains to a ring, one to the top
			var a := TAU * i / 3.0
			rod(brass, p + Vector3(cos(a) * 0.07, 0.165, sin(a) * 0.07) * k, p + Vector3(0, 0.36, 0) * k, 0.0025, 5)
		ring(brass, p + Vector3(0, 0.37, 0) * k, 0.016 * k, 0.003, Basis(Vector3(1, 0, 0), PI / 2.0), 12)
		rod(brass, p + Vector3(0, 0.38, 0) * k, Vector3(p.x, top, p.z), 0.004, 6)

## an iron candle tree standing at p: a tripod foot, a twisted stem, a ring of arms with their pans, one candle above; lit
func candle_tree(p: Vector3, h := 1.35, arms := 4) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		rib(iron, [p + Vector3(0, 0.22, 0), p + d * 0.1 + Vector3(0, 0.12, 0), p + d * 0.2 + Vector3(0, 0.03, 0), p + d * 0.24 + Vector3(0, 0.012, 0)], 0.018, 0.018, 0.004)
	turned(iron, PackedVector2Array([Vector2(0.0, 0.16), Vector2(0.02, 0.18), Vector2(0.03, 0.22), Vector2(0.013, 0.27), Vector2(0.011, h * 0.5 - 0.04), Vector2(0.026, h * 0.5), Vector2(0.011, h * 0.5 + 0.04),
		Vector2(0.011, h - 0.16), Vector2(0.024, h - 0.13), Vector2(0.012, h - 0.1), Vector2(0.01, h), Vector2(0.0, h)]), p, 12)
	var pan := PackedVector2Array([Vector2(0.0, -0.012), Vector2(0.03, -0.01), Vector2(0.042, 0.006), Vector2(0.038, 0.006), Vector2(0.016, 0.0), Vector2(0.0, 0.0)])
	turned(iron, pan, p + Vector3(0, h + 0.01, 0), 14)
	flames.append([candle(p + Vector3(0, h + 0.01, 0), 0.13), rng.randf()])
	for k in arms:
		var a := TAU * k / arms + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var y := h - 0.13
		rib(iron, [p + Vector3(0, y, 0), p + d * 0.07 + Vector3(0, y - 0.05, 0), p + d * 0.13 + Vector3(0, y - 0.035, 0), p + d * 0.16 + Vector3(0, y + 0.02, 0)], 0.011, 0.011, 0.003)
		turned(iron, pan, p + d * 0.16 + Vector3(0, y + 0.03, 0), 14)
		flames.append([candle(p + d * 0.16 + Vector3(0, y + 0.03, 0), rng.randf_range(0.05, 0.13)), rng.randf()])

## a batch-made node (own_node) moved so that it turns about p
func pivot_at(n: Node3D, p: Vector3) -> void:
	n.position = p
	for c in n.get_children():
		c.position -= p
