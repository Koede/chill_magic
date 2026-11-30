extends Node3D
## The overgrown garden's weather and pond (web/courtyards/garden.js, court-kit.js): rain that falls round you in the
## rain moods, and a crumb for the moonkoi while you kneel. The sky itself is shaders/wing_sky.gdshader.

const WingMend := preload("res://scripts/wing_mend.gd")
const HEAVY := {"rain_drizzle": 0.34, "rain_steady": 0.7, "rain_storm": 1.0}

var room: Node3D
var kneel := -1
var crumb := -1
var rain := CPUParticles3D.new()

func setup(r: Node3D) -> void:
	room = r
	dress(room)
	for i in room.data.ix.size():
		var label: String = room.data.ix[i].label
		if label == "Kneel by the pond":
			kneel = i
		elif label == "Scatter a crumb":
			crumb = i
	rain.emitting = false
	rain.amount = 1800
	rain.lifetime = 0.8
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(11, 0.2, 11)
	rain.direction = Vector3(-0.08, -1, 0)
	rain.spread = 1.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 11.0
	rain.initial_velocity_max = 14.0
	rain.particle_flag_align_y = true
	var streak := QuadMesh.new()
	streak.size = Vector2(0.008, 0.38)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.74, 0.8, 0.9, 0.32)
	streak.material = m
	rain.mesh = streak
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func mood(id: String) -> void:
	var heavy: float = HEAVY.get(id, 0.0)
	rain.emitting = heavy > 0.0
	rain.visible = heavy > 0.0
	if heavy > 0.0:
		rain.amount = int(2600 * heavy)

## E while kneeling: share the crumb the room has just offered
func seated_use() -> bool:
	if room.player.seat.get("i", -1) == kneel and crumb >= 0 and room.enabled[crumb] and not room.log_events.any(func(e): return e.get("text", "").begins_with("Rainbow")):
		room.use(crumb)
		return true
	return false

func _process(_dt: float) -> void:
	rain.global_position = room.player.global_position + Vector3(0, 5.5, 0)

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
	await t.shot("storm")
	room.set_mood(2)

# ---------------------------------------------------------------- the planting
## The overgrown garden's planting, mended when the room loads (web/courtyards/garden.js draws it all with primitives:
## cone trees, ball bushes, cone foxgloves, ball flowers and ball herbs). The trees and the salmonberry thicket become the
## repository's own Poly Haven fir and shrub (model/wings/props); the small planting is rebuilt here from code in the
## web room's own colours, every copy staying where the web room put it. Called from setup.

static func dress(room: Node3D) -> void:
	var trees := WingMend.prop("redwood.glb")
	if trees != null:
		_cedars(room, trees)
		_firs(room, trees)
		trees.free()
	_thicket(room)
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
		if new_mesh == null:
			continue
		var old: Material = mmi.multimesh.mesh.surface_get_material(0)
		for s in new_mesh.get_surface_count():
			if new_mesh.surface_get_material(s) == null:
				new_mesh.surface_set_material(s, _vmat(old))
		mmi.multimesh.mesh = new_mesh

static func _copies(room: Node3D, n: String) -> MultiMeshInstance3D:
	var holder = room.nodes.get(n)
	if holder == null:
		return null
	for c in holder.get_children():
		if c is MultiMeshInstance3D:
			return c
	return null

## the six cedars: a trunk and four open cones each, as groups of five
static func _cedars(room: Node3D, trees: Node3D) -> void:
	var k := 0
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
		var box: AABB = trunk.global_transform * trunk.mesh.get_aabb()
		var s := box.size.y / 7.0
		var lod0: MeshInstance3D = trees.find_child("redwood_%s_LOD0" % "abc"[k % 3], true, false)
		if lod0 == null:
			continue
		for c in parts:
			c.visible = false
		var t := MeshInstance3D.new()
		t.mesh = lod0.mesh
		t.name = "fir"
		g.add_child(t)
		var sc := 12.5 * s / lod0.mesh.get_aabb().end.y
		t.global_transform = Transform3D(Basis(Vector3.UP, k * 2.1) * Basis.from_scale(Vector3(sc * 1.1, sc, sc * 1.1)), Vector3(box.get_center().x, -0.1, box.get_center().z))
		k += 1

## the ring of dark firs beyond the walls (court-props.js P.firs): six stacked cones a tree, as one set of copies
static func _firs(room: Node3D, trees: Node3D) -> void:
	for e in room.data.instances:
		if e.count != 276:
			continue
		var mmi := _copies(room, e.n)
		if mmi == null:
			return
		var spots := {}
		for i in mmi.multimesh.instance_count:
			var x: Transform3D = mmi.multimesh.get_instance_transform(i)
			var key := Vector2i(roundi(x.origin.x * 10), roundi(x.origin.z * 10))
			spots[key] = maxf(spots.get(key, 0.0), x.basis.get_scale().y / 0.3)
		var groups := [[], [], []]
		var k := 0
		for key in spots:
			groups[k % 3].append([Vector3(key.x / 10.0, -0.2, key.y / 10.0), spots[key], k])
			k += 1
		var any := false
		for v in 3:
			var lod: MeshInstance3D = trees.find_child("redwood_%s_LOD1" % "abc"[v], true, false)
			if lod == null:
				continue
			var h: float = lod.mesh.get_aabb().end.y
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = lod.mesh
			mm.instance_count = groups[v].size()
			for i in groups[v].size():
				var g: Array = groups[v][i]
				var sc: float = g[1] / h
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, g[2] * 1.7) * Basis.from_scale(Vector3(sc * 1.15, sc, sc * 1.15)), g[0]))
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = mm
			inst.name = "firs"
			mmi.add_sibling(inst)
			any = true
		mmi.visible = not any

## the salmonberry thicket: six faceted balls and nine berries a bush; the third one opens as a way through
static func _thicket(room: Node3D) -> void:
	var spots := [Vector2(8.0, 12.4), Vector2(8.0, 16.2), Vector2(8.1, 14.3), Vector2(7.1, 11.4), Vector2(7.2, 17.2)]
	var radius := [1.1, 1.1, 1.0, 1.0, 1.0]
	for g in room.nodes.values():
		if not g is Node3D or g is MeshInstance3D or g.get_child_count() < 10:
			continue
		var at := Vector2(g.global_position.x, g.global_position.z)
		var which := -1
		for i in spots.size():
			if at.distance_to(spots[i]) < 0.05:
				which = i
		if which < 0:
			continue
		var b := WingMend.prop("bush.glb")
		if b == null:
			return
		for c in g.get_children():
			if c is MeshInstance3D and c.mesh.get_aabb().size.x > 0.3:
				c.visible = false
		g.add_child(b)
		var size := WingMend.box_of(b).size
		var wide := maxf(size.x, size.z)
		var r: float = radius[which]
		var sc := 2.1 * r / wide
		b.transform = Transform3D(Basis(Vector3.UP, which * 1.3) * Basis.from_scale(Vector3(sc, 1.5 * r / maxf(size.y, 0.1), sc)), Vector3.ZERO)

# --- small planting, coloured by each copy's own colour (a vertex colour shades the parts)

static func _vmat(base: Material) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.85
	if base is StandardMaterial3D:
		m.albedo_color = base.albedo_color
	return m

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
		for p in [Vector3.ZERO, Vector3(cos(a0) * 0.2, sin(a0) * 0.2, -0.006), Vector3(cos(a1) * 0.2, sin(a1) * 0.2, -0.006)]:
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
	plain.mesh = leaf_mesh
	plain.instance_count = mmi.multimesh.instance_count
	for i in plain.instance_count:
		plain.set_instance_transform(i, mmi.multimesh.get_instance_transform(i))
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = plain
	leaves.name = "foxglove_leaves"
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
