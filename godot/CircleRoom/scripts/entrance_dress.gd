extends RefCounted
## The Entrance Hall's dressing pass (3 December 2026, FWI-250 and the room sweep): what made the first room read as an
## empty box. The plaster gets a hand-trowelled mottle laid by the metre; the oak stair gets real treads with nosings,
## risers, a closed soffit, an oxblood runner and brass rods (the web's blocks smeared one picture over each step and
## showed their stepped undersides); the bare upper walls get two wren banners, three small paintings up the stair, an
## oxblood hanging on the south gable and a round window in the north one; the gallery gets its own two lanterns and
## its door a frame. Pictures: scripts/godot/paint_entrance.py. Everything sits above head height or inside the
## stair's own footprint, so no walkable cell changes.

const Castle := preload("res://scripts/castle.gd")
const TEX := "res://model/wings/tex/"
const GY := 3.4
## the stair's 18 blocks (n180 to n197): the first's middle, the step between them, a block's size
const STEP0 := Vector3(12.8, 0.09, 4.90)
const RISE := 0.1894
const RUN := 0.1941
const BLOCK := 0.19
const X0 := 11.89
const X1 := 13.71
const NOSE := 0.028     # how far a tread stands proud of its riser

static func dress(eh: Node) -> void:
	var room: Node3D = eh.room
	_plaster(room)
	_stair(room)
	_banners(room)
	_paintings(room)
	_hanging(room)
	_oculus(eh)
	_gallery(room)

# ---------------------------------------------------------------- plaster

static func plaster_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "hall_plaster_trowelled"
	m.albedo_texture = load(TEX + "hall_plaster.jpg")
	m.albedo_color = Color("efdfc0")
	m.roughness = 0.93
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.36      # one picture to about 2.8 m
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

static func _plaster(room: Node3D) -> void:
	var m := plaster_mat()
	for n: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		for s in n.mesh.get_surface_count():
			var was: Material = n.get_active_material(s)
			if was != null and was.resource_name.begins_with("hall_plaster"):
				if n.material_override != null:
					n.material_override = m
				else:
					n.set_surface_override_material(s, m)

# ---------------------------------------------------------------- the stair

static func grain(tint: Color, along: Vector3, rough := 0.6, metres := 1.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grain.gdshader")
	m.set_shader_parameter("grain", load(TEX + "paint_timber.jpg"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("along", along)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metres", metres)
	return m

static func _top(i: int) -> float:
	return STEP0.y + RISE * i + BLOCK / 2.0

static func _front(i: int) -> float:
	return STEP0.z - RUN * i + BLOCK / 2.0

static func _stair(room: Node3D) -> void:
	for k in range(233, 251):      # the web's stair blocks
		room.nodes["n%d" % k].visible = false
	var tread := grain(Color("a98857"), Vector3.RIGHT, 0.55)
	var riser := grain(Color("7a4b2e"), Vector3.RIGHT, 0.7)
	var parts := Node3D.new()
	parts.name = "stair dressing"
	room.add_child(parts)
	var list := []
	for i in 18:
		var top := _top(i)
		var front := _front(i)
		var back := front - BLOCK
		# the tread, its nosing standing proud of the riser (set back under it, so nothing reaches past the web's block)
		list.append(Castle.box(parts, Vector3(X0, top - 0.04, back - 0.006), Vector3(X1, top, front), tread))
		# the riser, from the tread below up under this one
		var low := 0.0 if i == 0 else _top(i - 1)
		list.append(Castle.box(parts, Vector3(X0, low, front - NOSE - 0.022), Vector3(X1, top - 0.04, front - NOSE), riser))
		# the riser's back fill, so no gap shows between this tread and the next riser
		list.append(Castle.box(parts, Vector3(X0, low, back - 0.006), Vector3(X1, top - 0.04, front - NOSE - 0.022), riser))
	for m in Castle.merge(parts, list):
		m.name = "stair boards"
	# the soffit: plastered, as a hall stair's underside is
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(X0, -0.02, _front(0) - BLOCK - 0.02)
	var b := Vector3(X0, _top(16) - 0.03, _front(17) - BLOCK - 0.02)
	var n := (b - a).cross(Vector3.RIGHT).normalized()
	if n.y > 0.0:
		n = -n
	for v in [a, b, b + Vector3(X1 - X0, 0, 0), a, b + Vector3(X1 - X0, 0, 0), a + Vector3(X1 - X0, 0, 0)]:
		st.set_normal(n)
		st.add_vertex(v)
	var soffit := MeshInstance3D.new()
	soffit.name = "stair soffit"
	soffit.mesh = st.commit()
	var pm := plaster_mat()
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.albedo_color = Color("e4d3b2")
	soffit.material_override = pm
	soffit.set_meta("soft", "dressing")      # under the treads, out of reach: not floor, not a body (the clip check)
	parts.add_child(soffit)
	_runner(parts)

## an oxblood runner up the middle, over each nosing and down each riser, held by a brass rod at every step
static func _runner(parts: Node3D) -> void:
	var w0 := 12.33
	var w1 := 13.27
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := 0.0      # (the picture is half as wide as it is long, and the runner 0.94 m across)
	var path := []      # [from, to, normal]
	for i in 18:
		var top := _top(i) + 0.005
		var front := _front(i)
		var low := 0.004 if i == 0 else _top(i - 1) + 0.005
		path.append([Vector3(0, low, front - NOSE + 0.004), Vector3(0, top - 0.035, front - NOSE + 0.004), Vector3.BACK])
		path.append([Vector3(0, top - 0.035, front + 0.005), Vector3(0, top, front + 0.005), Vector3.BACK])
		path.append([Vector3(0, top, front + 0.005), Vector3(0, top, front - BLOCK + 0.01), Vector3.UP])
	for p in path:
		var len_: float = p[0].distance_to(p[1])
		var c := [Vector3(w0, p[0].y, p[0].z), Vector3(w1, p[0].y, p[0].z), Vector3(w1, p[1].y, p[1].z), Vector3(w0, p[1].y, p[1].z)]
		var uv := [Vector2(0, v), Vector2(1, v), Vector2(1, v + len_ / 1.88), Vector2(0, v + len_ / 1.88)]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(p[2])
			st.set_uv(uv[k])
			st.add_vertex(c[k])
		v += len_ / 1.88
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + "hall_runner.jpg")
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var runner := Castle.part(parts, st.commit(), m)
	runner.name = "stair runner"
	runner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	runner.set_meta("soft", "dressing")      # a skin of wool on the treads: the treads are the floor
	var rods := []
	var brass := Castle.mat("brass")
	for i in range(1, 18):
		var y := _top(i - 1) + 0.016
		var z := _front(i) - NOSE + 0.012
		rods.append(Castle.rod(parts, Vector3(w0 - 0.04, y, z), Vector3(w1 + 0.04, y, z), 0.008, brass, 8))
	for r in Castle.merge(parts, rods):
		r.name = "stair rods"
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- cloth

## a hanging cloth with soft vertical folds, w by h metres, its top edge at `top`, facing `facing` (radians about y)
static func cloth(parent: Node3D, tex: Texture2D, w: float, h: float, top: Vector3, facing: float, folds := 4, depth := 0.025) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 24
	var ny := 6
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var t := float(j) / ny
			var bulge := depth * (0.5 + 0.5 * sin(u * TAU * folds - PI / 2.0)) * (0.5 + 0.5 * t)
			st.set_uv(Vector2(u, t))
			st.add_vertex(Vector3((u - 0.5) * w, -t * h, bulge))
	for j in ny:
		for i in nx:
			var k := j * (nx + 1) + i
			for q in [k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]:
				st.add_index(q)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	var c := Castle.part(parent, st.commit(), m, top)
	c.rotation.y = facing
	# the pole it hangs from, with a turned knob at each end, on two iron hooks into the wall
	var g := Node3D.new()
	g.position = top
	g.rotation.y = facing
	parent.add_child(g)
	var oak := grain(Color("7a4b2e"), Vector3.RIGHT, 0.6)
	Castle.rod(g, Vector3(-w / 2.0 - 0.08, 0.02, 0.03), Vector3(w / 2.0 + 0.08, 0.02, 0.03), 0.022, oak, 16)
	for s in [-1.0, 1.0]:
		var knob := SphereMesh.new()
		knob.radius = 0.04
		knob.height = 0.08
		knob.radial_segments = 16
		knob.rings = 8
		Castle.part(g, knob, Castle.mat("brass"), Vector3(s * (w / 2.0 + 0.1), 0.02, 0.03))
		Castle.rod(g, Vector3(s * (w / 2.0 - 0.06), 0.02, -0.02), Vector3(s * (w / 2.0 - 0.06), 0.02, 0.03), 0.01, Castle.mat("iron"), 8)
	return c

static func _banners(room: Node3D) -> void:
	var tex: Texture2D = load(TEX + "hall_banner.png")
	for z in [2.9, 8.1]:
		cloth(room, tex, 0.9, 2.25, Vector3(0.07, 5.95, z), PI / 2.0, 3, 0.02).name = "wren banner"

static func _hanging(room: Node3D) -> void:
	cloth(room, load(TEX + "hall_hanging.jpg"), 1.8, 2.4, Vector3(7.0, 6.95, 10.93), PI, 5, 0.03).name = "academy hanging"

# ---------------------------------------------------------------- three small paintings up the stair wall

static func _paintings(room: Node3D) -> void:
	var gilt := Castle.plain(Color("c9a455"), 0.45)
	gilt.metallic = 0.75
	var dark := Castle.plain(Color("3a2a1c"), 0.8)
	for k in 3:
		var z: float = [4.25, 3.15, 2.05][k]
		var y := GY * (5.0 - z) / 3.5 + 1.75
		var g := Node3D.new()
		g.name = "painting %d" % k
		g.position = Vector3(13.97, y, z)
		g.rotation.y = -PI / 2.0
		room.add_child(g)
		var w := 0.64
		var h := 0.48
		var canvas := StandardMaterial3D.new()
		canvas.albedo_texture = load(TEX + "hall_art_%d.jpg" % k)
		canvas.roughness = 0.75
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		Castle.part(g, q, canvas, Vector3(0, 0, 0.035))
		Castle.box(g, Vector3(-w / 2.0, -h / 2.0, 0.0), Vector3(w / 2.0, h / 2.0, 0.03), dark)
		var f := 0.06
		for side in [[Vector3(-w / 2.0 - f, -h / 2.0 - f, 0), Vector3(w / 2.0 + f, -h / 2.0, 0.055)],
				[Vector3(-w / 2.0 - f, h / 2.0, 0), Vector3(w / 2.0 + f, h / 2.0 + f, 0.055)],
				[Vector3(-w / 2.0 - f, -h / 2.0, 0), Vector3(-w / 2.0, h / 2.0, 0.055)],
				[Vector3(w / 2.0, -h / 2.0, 0), Vector3(w / 2.0 + f, h / 2.0, 0.055)]]:
			Castle.soft_box(g, side[0], side[1], 0.012, gilt)
		# a brass picture rail above each
		Castle.rod(g, Vector3(-0.12, h / 2.0 + f + 0.02, 0.06), Vector3(0.12, h / 2.0 + f + 0.02, 0.06), 0.014, Castle.mat("brass"), 10)

# ---------------------------------------------------------------- a round window high in the north gable

static func _oculus(eh: Node) -> void:
	var room: Node3D = eh.room
	var at := Vector3(7.0, 8.3, 0.02)
	var r := 0.5
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hall_outside.gdshader")
	m.set_shader_parameter("glass", 1.0)
	eh.views.append(m)
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.01
	disc.radial_segments = 40
	var pane := Castle.part(room, disc, m, at + Vector3(0, 0, 0.0))
	pane.rotation.x = PI / 2.0
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.name = "north oculus"
	var ring := TorusMesh.new()
	ring.inner_radius = r - 0.02
	ring.outer_radius = r + 0.14
	ring.rings = 40
	ring.ring_segments = 10
	var stone := Castle.part(room, ring, Castle.mat("stone"), at + Vector3(0, 0, 0.03))
	stone.rotation.x = PI / 2.0
	stone.scale = Vector3(1, 0.5, 1)
	var iron := Castle.mat("iron")
	Castle.box(room, at + Vector3(-r, -0.015, 0.0), at + Vector3(r, 0.015, 0.03), iron)
	Castle.box(room, at + Vector3(-0.015, -r, 0.0), at + Vector3(0.015, r, 0.03), iron)
	var inner := TorusMesh.new()
	inner.inner_radius = r * 0.42
	inner.outer_radius = r * 0.42 + 0.03
	inner.rings = 32
	inner.ring_segments = 6
	var ir := Castle.part(room, inner, iron, at + Vector3(0, 0, 0.015))
	ir.rotation.x = PI / 2.0

# ---------------------------------------------------------------- the gallery: its own light, and a frame for its door

static func _gallery(room: Node3D) -> void:
	for x in [2.8, 7.0, 11.0]:
		var l := Castle.lantern(room, Vector3(x, GY + 1.95, 0.0), 0.0)
		l.light_energy = 0.5
		l.omni_range = 4.0
		l.shadow_enabled = false
		l.get_parent().name = "gallery lantern"
	# the hall is 14 m long now: a lantern on each long wall, under the west banner and south of the cloister arch
	for w in [[Vector3(0.0, 2.45, 8.1), 90.0], [Vector3(14.0, 2.45, 10.9), -90.0]]:
		var l := Castle.lantern(room, w[0], w[1])
		l.light_energy = 0.55
		l.omni_range = 4.5
		l.shadow_enabled = false
		l.get_parent().name = "wall lantern"
	# the little door at the gallery's west end (n496): an oak architrave
	var oak := grain(Color("5c3f2b"), Vector3.UP, 0.65)
	var z0 := 0.8 - 0.45
	var z1 := 0.8 + 0.45
	var top := GY + 2.1
	var f := 0.09
	var frame := []
	frame.append(Castle.soft_box(room, Vector3(0.0, GY, z0 - f), Vector3(0.09, top + f, z0), 0.012, oak))
	frame.append(Castle.soft_box(room, Vector3(0.0, GY, z1), Vector3(0.09, top + f, z1 + f), 0.012, oak))
	var head := grain(Color("5c3f2b"), Vector3.BACK, 0.65)
	frame.append(Castle.soft_box(room, Vector3(0.0, top, z0 - f - 0.03), Vector3(0.11, top + f + 0.04, z1 + f + 0.03), 0.012, head))
	for m in frame:
		m.name = "gallery door frame"
