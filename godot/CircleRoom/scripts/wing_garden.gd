extends "res://scripts/court_sky.gd"
## The overgrown garden's weather and pond (web/courtyards/garden.js, court-kit.js): rain that falls round you in the
## rain moods, and a crumb for the moonkoi while you kneel. The sky itself is shaders/wing_sky.gdshader.

const Bough := preload("res://scripts/bough_mesh.gd")

var kneel := -1
var crumb := -1

func setup(r: Node3D) -> void:
	room = r
	dress(room)
	for i in room.data.ix.size():
		var label: String = room.data.ix[i].label
		if label == "Kneel by the pond":
			kneel = i
		elif label == "Scatter a crumb":
			crumb = i
	make_rain()

## E while kneeling: share the crumb the room has just offered
func seated_use() -> bool:
	if room.player.seat.get("i", -1) == kneel and crumb >= 0 and room.enabled[crumb] and not room.log_events.any(func(e): return e.get("text", "").begins_with("Rainbow")):
		room.use(crumb)
		return true
	return false

func check(t: Node) -> void:
	var me = room.player
	room.set_mood(2)
	t.ok("the pond can be knelt at", t.find_spot(kneel))
	await t.frames(2)
	await t.tap(KEY_E)
	await t.wait(2.0)
	t.ok("you kneel by the pond", not me.seat.is_empty() and me.position.y < 1.1, me.position)
	await t.shot("kneel")
	await t.tap(KEY_E)
	await t.wait(1.0)
	t.ok("E shares a crumb while kneeling", not me.seat.is_empty() and room.toast.text.contains("colour"), room.toast.text)
	await t.shot("crumb")
	await t.tap(KEY_E)
	await t.wait(1.0)
	t.ok("E again gets up", me.seat.is_empty() and me.cell(me.pos.x, me.pos.y, 0))
	var id := -1
	for i in room.data.moods.size():
		if room.data.moods[i].id == "rain_storm":
			id = i
	room.set_mood(id)
	await t.wait(1.5)
	t.ok("the storm brings rain", rain.emitting)
	var gold: float = room.env.ambient_light_color.get_luminance()
	room.set_mood(room.data.moods.find(recorded("time_night")))
	await t.frames(3)
	t.ok("choosing the night keeps the rain", rain.emitting and weather == "rain_storm" and hour == "time_night", [hour, weather])
	t.ok("and it is night in the storm", room.env.ambient_light_color.get_luminance() < gold * 0.6, [gold, room.env.ambient_light_color.get_luminance()])
	room.set_mood(room.data.moods.find(recorded("rain_drizzle")))
	await t.frames(3)
	t.ok("a lighter rain leaves the night be", rain.emitting and room.env.ambient_light_color.get_luminance() < gold * 0.6, [hour, weather])
	await t.shot("night_drizzle")
	room.set_mood(room.data.moods.find(recorded("rain_off")))
	await t.frames(3)
	t.ok("the rain stops and the night stays", not rain.emitting and hour == "time_night" and room.env.ambient_light_color.get_luminance() < gold * 0.6, [hour, weather])
	room.set_mood(2)
	await t.shot("storm")
	room.set_mood(2)

# ---------------------------------------------------------------- the planting
## The overgrown garden's planting, mended when the room loads. web/courtyards/garden.js draws it with bare primitives:
## nine-sided cones for trees, faceted balls for bushes and herbs, cones for foxgloves and balls for flowers and lilies.
## Each is rebuilt here as a clean medium-poly shape in the web room's own colours, every copy staying where the web room
## put it. The cedars' lowest skirts hung at eye height; they start a metre higher now. Called from setup.

static func dress(room: Node3D) -> void:
	_cedars(room)
	_thicket(room)
	_lawn(room)
	_ferns(room)
	for e in room.data.instances:
		var mmi := _copies(room, e.n)
		if mmi == null:
			continue
		var size: Vector3 = mmi.multimesh.mesh.get_aabb().size
		var count: int = e.count
		var new_mesh: Mesh = null
		if count == 30 and size.z < 0.01 and size.x < 0.5:
			new_mesh = _pad()
		elif count == 11 and size.x < 0.2:
			new_mesh = _lily()
		elif count == 46 and size.y > 0.9:
			new_mesh = _foxglove(mmi)
		elif count == 520 and size.y < 0.1:
			new_mesh = _bloom()
		elif count == 18 and size.x > 0.3:
			new_mesh = _herb()
		elif count == 276 and size.y > 0.9:
			new_mesh = _far_fir()     # the far firs: one tree a unit high and a unit in radius, standing on its base
		if new_mesh == null:
			continue
		var old: Material = mmi.multimesh.mesh.surface_get_material(0)
		for s in new_mesh.get_surface_count():
			if new_mesh.surface_get_material(s) == null:
				new_mesh.surface_set_material(s, _vmat(old))
		if count == 276:      # the cones were painted dark green copy by copy; real boughs bring their own green
			mmi.multimesh.mesh = new_mesh
			if mmi.multimesh.use_colors:
				for i in mmi.multimesh.instance_count:
					var c: Color = mmi.multimesh.get_instance_color(i)
					mmi.multimesh.set_instance_color(i, Color(0.78, 0.84, 0.78) * (0.8 + 0.5 * fposmod(c.g * 37.0, 1.0)))
			continue
		mmi.multimesh.mesh = _right_way_round(new_mesh)
		if count != 276:      # flowers, herbs and lilies are too small to throw a shadow worth its cost; the firs keep theirs
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _copies(room: Node3D, n: String) -> MultiMeshInstance3D:
	var holder = room.nodes.get(n)
	if holder == null:
		return null
	for c in holder.get_children():
		if c is MultiMeshInstance3D:
			return c
	return null

## the lawn: scanned moss and woodland litter in place of one painted green
static func _lawn(room: Node3D) -> void:
	for n in room.find_children("*", "MeshInstance3D", true, false):
		var size: Vector3 = (n.global_transform * n.mesh.get_aabb()).size if n.mesh != null else Vector3.ZERO
		if absf(size.x - 120.0) < 1.0 and absf(size.z - 120.0) < 1.0 and size.y < 0.1:
			var m := StandardMaterial3D.new()
			m.albedo_texture = load("res://model/forest/litter.jpg")
			m.albedo_color = Color(0.52, 0.72, 0.5)
			m.normal_enabled = true
			m.normal_texture = load("res://model/forest/litter_nor.jpg")
			m.roughness = 0.95
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.4
			n.material_override = m

## the ferns: the web room fanned single fronds round one foot; each fan is one scanned fern now
static func _ferns(room: Node3D) -> void:
	for e in room.data.instances:
		var old := _copies(room, e.n)
		if int(e.count) != 261 or old == null:
			continue
		var feet := {}      # where a fan stands -> how long its fronds are
		for i in old.multimesh.instance_count:
			var x: Transform3D = old.multimesh.get_instance_transform(i)
			var key := Vector3i((x.origin * 5.0).round())
			if not feet.has(key):
				feet[key] = [x.origin, 0.0]
			feet[key][1] = maxf(feet[key][1], x.basis.z.length())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Bough.scan("fern_a")
		mm.instance_count = feet.size()
		var k := 0
		for f in feet.values():
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 2.4).scaled(Vector3.ONE * f[1] * 0.85), f[0]))
			k += 1
		old.multimesh = mm

## a whole small fir in the unit box the web room's cone filled: each copy stretches it to its own height
static func _far_fir() -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 276
	var b := Bough.new()
	const TALL := 4.2      # built at a fir's own proportions, then pressed into the unit box
	b.crown(rng, 0.25, TALL - 0.25, 0.42, 5, func(t: float) -> float: return lerpf(1.05, 0.2, t), func(y: float) -> Vector3: return Vector3(0, y, 0), {"steps": 1, "wide": 0.75, "tint": Color(0.85, 0.9, 0.85)})
	for k in b.v.size():
		b.v[k].y /= TALL
	return b.onto(ArrayMesh.new(), Bough.fir_material())

## the six cedars: a trunk and four cones each, as groups of five. The cones give their place, size and height to one crown
## of hanging limbs
static func _cedars(room: Node3D) -> void:
	for g in room.nodes.values():
		if not g is Node3D or g is MeshInstance3D or g.get_child_count() != 5:
			continue
		var parts: Array = g.get_children().filter(func(c): return c is MeshInstance3D)
		if parts.size() != 5:
			continue
		var trunk: MeshInstance3D = null
		for c in parts:
			var b: AABB = c.global_transform * c.mesh.get_aabb()
			if b.size.y > 6.0 and b.size.x < 2.0:
				trunk = c
		if trunk == null:
			continue
		var s: float = (trunk.global_transform * trunk.mesh.get_aabb()).size.y / 7.0
		trunk.mesh = _round(trunk.mesh, 28)
		var tall: AABB = trunk.mesh.get_aabb()
		var foot: Vector3 = trunk.transform * Vector3(tall.get_center().x, tall.position.y, tall.get_center().z)
		var tiers := []      # [height of its rim, radius], lowest first
		var top := 0.0
		for c in parts:
			if c == trunk:
				continue
			var box: AABB = c.transform * c.mesh.get_aabb()
			tiers.append([box.position.y + 1.0 / s, box.size.x / 2.0])      # the lowest hung at eye height: a metre higher
			top = maxf(top, box.end.y + 1.0 / s)
			c.visible = false
		tiers.sort_custom(func(a, b): return a[0] < b[0])
		var low: float = tiers[0][0]
		var wide: float = tiers[0][1]
		var end: float = tiers[-1][1]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(g.name)
		var b := Bough.new()
		b.crown(rng, low + 0.4 / s, top - 0.5 / s, 0.5 / s, 6, func(t: float) -> float: return lerpf(wide * 1.12, end * 0.45, pow(t, 0.9)), func(y: float) -> Vector3: return Vector3(foot.x, y, foot.z),
			{"rise": 0.1, "rise_top": 0.7, "droop": 0.55, "droop_top": 0.35, "fold": 0.6, "steps": 4, "tint": Color(1.0, 1.04, 0.8)})
		var crown := MeshInstance3D.new()
		crown.name = "Crown"
		crown.mesh = b.onto(ArrayMesh.new(), Bough.fir_material())
		g.add_child(crown)
		# the trunk carries on up into the crown and ends in it
		var spire := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.bottom_radius = tall.size.x * 0.34
		cone.top_radius = 0.02 / s
		cone.height = maxf(0.1, top - 0.6 / s - (foot.y + tall.size.y))
		cone.radial_segments = 12
		spire.mesh = cone
		spire.position = Vector3(foot.x, foot.y + tall.size.y + cone.height * 0.5, foot.z)
		spire.material_override = trunk.mesh.surface_get_material(0)
		g.add_child(spire)
	return

## a cylinder or cone made smooth and round: same size, more sides
static func _round(mesh: Mesh, sides: int) -> Mesh:
	var box := mesh.get_aabb()
	var c := CylinderMesh.new()
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := 0.0
	var bottom := 0.0
	for p in v:
		var r := Vector2(p.x - box.get_center().x, p.z - box.get_center().z).length()
		if p.y > box.get_center().y:
			top = maxf(top, r)
		else:
			bottom = maxf(bottom, r)
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = box.size.y
	c.radial_segments = sides
	c.rings = 1
	var out := ArrayMesh.new()
	var a := c.get_mesh_arrays()
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in pts.size():
		pts[i] += box.get_center()
	a[Mesh.ARRAY_VERTEX] = pts
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out

## the salmonberry thicket: six faceted balls a bush, each made a soft, lumpy, smooth-shaded mound of leaves
static func _thicket(room: Node3D) -> void:
	var spots := [Vector2(8.0, 12.4), Vector2(8.0, 16.2), Vector2(8.1, 14.3), Vector2(7.1, 11.4), Vector2(7.2, 17.2)]
	var k := 0
	for g in room.nodes.values():
		if not g is Node3D or g is MeshInstance3D or g.get_child_count() < 10:
			continue
		var at := Vector2(g.global_position.x, g.global_position.z)
		if not spots.any(func(p): return at.distance_to(p) < 0.05):
			continue
		for c in g.get_children():
			if c is MeshInstance3D and c.mesh.get_aabb().size.x > 0.3:
				var r: float = c.mesh.get_aabb().size.x / 2.0
				var rng := RandomNumberGenerator.new()
				rng.seed = k
				var b := Bough.new()
				b.ball(rng, Vector3.ZERO, Vector3.ONE * r * 0.85, 46, r * 0.95, 0, 2, Color(0.82, 0.88, 0.8))
				c.mesh = b.onto(ArrayMesh.new(), Bough.spray_material())
				k += 1

static func _vmat(base: Material) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	if base is StandardMaterial3D:
		m.albedo_color = base.albedo_color
	return m

## A piece wound against its own normals is lit from its far side (these are drawn both ways round), and comes out dark.
## Turn every such triangle; what was right stays as it was.
static func _right_way_round(mesh: Mesh) -> Mesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn = a[Mesh.ARRAY_NORMAL]
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
			idx = a[Mesh.ARRAY_INDEX]
		else:
			idx = PackedInt32Array(range(v.size()))
		for i in range(0, idx.size() - 2, 3):
			var f := (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]])
			if nn != null and f.dot(nn[idx[i]] + nn[idx[i + 1]] + nn[idx[i + 2]]) > 0.0:
				var k := idx[i + 1]
				idx[i + 1] = idx[i + 2]
				idx[i + 2] = k
		a[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out

static func _fill(a: Array, c: Color) -> Array:
	var cols := PackedColorArray()
	cols.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(c)
	a[Mesh.ARRAY_COLOR] = cols
	return a

## lily pad: a notched disc (the copy is turned flat by its own transform, so it is drawn in x, y)
static func _pad() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var notch := 0.35
	for i in n:
		var a0 := notch + (TAU - notch) * i / n
		var a1 := notch + (TAU - notch) * (i + 1) / n
		# clockwise from above: the other way round, the light fell on the underside and the pads came out black
		for p in [Vector3.ZERO, Vector3(cos(a1) * 0.2, sin(a1) * 0.2, -0.006), Vector3(cos(a0) * 0.2, sin(a0) * 0.2, -0.006)]:
			st.set_color(Color(1, 1, 1) if p == Vector3.ZERO else Color(0.8, 0.88, 0.76))
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(p)
	return st.commit()

## water lily: two rings of pointed petals round a gold heart (the web's is a ball)
static func _lily() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 2:
		var n := 8
		var lift := 0.35 + ring * 0.5
		var len_ := 0.08 - ring * 0.018
		for i in n:
			var a := (i + ring * 0.5) * TAU / n
			var d := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-d.z, 0, d.x) * 0.024
			var tip := d * len_ * cos(lift) + Vector3(0, len_ * sin(lift), 0)
			var mid := tip * 0.5 + Vector3(0, 0.004, 0)
			for p in [Vector3.ZERO, mid + side, tip, Vector3.ZERO, tip, mid - side]:
				st.set_color(Color(1, 1, 1) if p != Vector3.ZERO else Color(1, 0.88, 0.86))
				st.set_normal((Vector3.UP + d * 0.4).normalized())
				st.add_vertex(p + Vector3(0, -0.03, 0))
	var heart := SphereMesh.new()
	heart.radius = 0.015
	heart.height = 0.018
	heart.radial_segments = 8
	heart.rings = 3
	var m := st.commit()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _fill(heart.get_mesh_arrays(), Color(1.0, 0.78, 0.3)))
	return m

## a meadow flower: five round petals and a darker eye, on the web's own stem
static func _bloom() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i * TAU / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var pts := [Vector3.ZERO, d * 0.02 + s * 0.016, d * 0.042 + s * 0.012, d * 0.05, d * 0.042 - s * 0.012, d * 0.02 - s * 0.016]
		for j in range(1, pts.size() - 1):
			for p in [pts[0], pts[j], pts[j + 1]]:
				st.set_color(Color(1, 1, 1))
				st.set_normal(Vector3.UP)
				st.add_vertex(p + Vector3(0, p.length() * 0.3, 0))
	var m := st.commit()
	var eye := SphereMesh.new()
	eye.radius = 0.011
	eye.height = 0.012
	eye.radial_segments = 8
	eye.rings = 3
	var a := _fill(eye.get_mesh_arrays(), Color(0.45, 0.34, 0.1))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i].y += 0.006
	a[Mesh.ARRAY_VERTEX] = v
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## foxglove: a spire of drooping bells, with its stem and a rosette of leaves as a second, plain green set of copies
static func _foxglove(mmi: MultiMeshInstance3D) -> Mesh:
	var bells := SurfaceTool.new()
	bells.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 15
	for i in count:
		var t := float(i) / count
		var a := i * 2.4
		var r := 0.04 * (1.0 - t * 0.6)
		var size := 0.034 * (1.0 - t * 0.55)
		var d := Vector3(cos(a), -1.4, sin(a)).normalized()
		var bell := CylinderMesh.new()
		bell.top_radius = size * 0.3
		bell.bottom_radius = size * 0.62
		bell.height = size * 1.7
		bell.radial_segments = 6
		bell.rings = 1
		bell.cap_top = false
		bell.cap_bottom = false
		var o := Vector3(cos(a) * r, -0.08 + t * 0.52, sin(a) * r)
		bells.append_from(bell, 0, Transform3D(Basis(Quaternion(Vector3.DOWN, d)), o + d * size * 0.8))
	var green := SurfaceTool.new()
	green.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.005
	stem.bottom_radius = 0.01
	stem.height = 0.95
	stem.radial_segments = 5
	stem.rings = 1
	green.append_from(stem, 0, Transform3D())
	for i in 7:
		var a := i * TAU / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x) * 0.035
		var base := Vector3(0, -0.47, 0)
		var tip := base + d * 0.24 + Vector3(0, 0.08, 0)
		for p in [base, base + d * 0.11 + s + Vector3(0, 0.07, 0), tip, base, tip, base + d * 0.11 - s + Vector3(0, 0.07, 0)]:
			green.set_normal(Vector3.UP)
			green.add_vertex(p)
	var leaf_mesh := green.commit()
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.2, 0.34, 0.15)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.roughness = 0.9
	leaf_mesh.surface_set_material(0, lm)
	var plain := MultiMesh.new()
	plain.transform_format = MultiMesh.TRANSFORM_3D
	plain.mesh = _right_way_round(leaf_mesh)
	plain.instance_count = mmi.multimesh.instance_count
	for i in plain.instance_count:
		plain.set_instance_transform(i, mmi.multimesh.get_instance_transform(i))
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = plain
	leaves.name = "foxglove_leaves"
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.add_sibling(leaves)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _fill(bells.commit_to_arrays(), Color(1, 1, 1)))
	return out

## a herb clump: narrow leaves bending out of the soil, in the bed's colour (the web's are faceted balls)
static func _herb() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 24:
		var a := rng.randf() * TAU
		var tilt := rng.randf_range(0.15, 0.95)
		var len_ := rng.randf_range(0.14, 0.25)
		var d := Vector3(cos(a) * sin(tilt), cos(tilt), sin(a) * sin(tilt))
		var side := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(0.012, 0.024)
		var base := Vector3(cos(a), 0, sin(a)) * 0.03 + Vector3(0, -0.1, 0)
		var mid := base + d * len_ * 0.5
		var tip := base + d * len_ + Vector3(cos(a), -0.4, sin(a)) * len_ * 0.15
		var shade := rng.randf_range(0.75, 1.1)
		for p in [base, mid + side, tip, base, tip, mid - side]:
			st.set_color(Color(shade, shade, shade) * (0.75 if p == base else 1.0))
			st.set_normal((d + Vector3.UP).normalized())
			st.add_vertex(p)
	return st.commit()
