extends Node3D
## Closes the see-through cracks the exported room has, in the web room's own plan coordinates (web/bedroom/playable.html):
## the two ends of the flat stretch of wall between the bed and the desk, which stands out from the round wall with
## nothing joining them; the hair-thin gaps under the dressed stones of the arches, where the curve of the recess and
## the curve of the stones are cut into different numbers of pieces; the corners of floor missed at those two ends; the
## edges of the den's hidden panel and the rim of its skylight; the slits in the roof either side of each rafter; and the
## hairlines where one piece of plaster meets another. It also hangs small pictures on the stretches of plaster that were
## bare (FWI-130): the hallway's own little paintings and brass frames (scripts/castle_run.gd).

# the plaster shell: the tower's wall, the arched recesses and their backs, and the den
const PLASTER := ["n2", "n5", "n6", "n64", "n65", "n185", "n186", "n242", "n243", "n268", "n336", "n337", "n1495", "n1496",
	"n1497", "n1499", "n1504", "n1505"]
const LIP := 0.0001      # how far each of its triangles is run on past its own edges
const RAD := 2.25
const WALLH := 4.3
const CONE_H := 1.8
const SKY_R := 0.5
const GY := 2.34
const FLAT_TH := -40.0
const FLAT_HALF := 0.7
# the arched openings: bearing, half width, where the arch springs, its crown
const ARCHES := [[-90.0, 1.1, 1.0, 1.98], [0.0, 0.75, 1.35, 1.98], [180.0, 0.65, 1.3, 1.9], [90.0, 0.8, 1.62, 1.98], [135.0, 0.8, 1.86, 1.98], [219.0, 0.72, 1.42, 1.98], [-40.0, 0.25, 1.45, 1.72], [135.0, 0.3, 3.26, 3.56]]

var centre := Vector3()

# a point of the plan, by bearing and distance from the middle of the tower
func at(a: float, r: float, y: float) -> Vector3:
	return Vector3(centre.x + r * sin(a), y, centre.z - r * cos(a))

func setup(room: Node3D) -> void:
	centre = room.v3(room.data.centre)
	_jambs(room)
	_under_floor()
	_flush_panel(room)
	_rafter_backs()
	_lips.call_deferred(room)      # once the kitchen has cut its arch out of the wall (bubble_kitchen.gd)
	_pictures()

# The shell's pieces meet edge to edge, but some are cut where their neighbour is not, and the import rounds each piece's
# corners on its own. Here and there one of a pixel's two samples fell between two triangles and showed what is behind
# everything (FWI-145). So each triangle is run on by a hair past its edges, sloping a quarter as far behind its own face,
# so it never lies level with the surface next to it.
func _lips(room: Node3D) -> void:
	for k in PLASTER:
		var mi := room.nodes.get(k) as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			push_warning("circle room: no plaster piece " + k)
			continue
		var out := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var uv = a[Mesh.ARRAY_TEX_UV]
			var tan = a[Mesh.ARRAY_TANGENT]
			var ix = a[Mesh.ARRAY_INDEX]
			if ix == null or ix.is_empty():
				ix = PackedInt32Array(range(v.size()))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for t in range(0, ix.size() - 2, 3):
				for e in 3:
					var i: int = ix[t + e]
					var j: int = ix[t + (e + 1) % 3]
					var along := (v[j] - v[i]).normalized()
					var away: Vector3 = v[i] - v[ix[t + (e + 2) % 3]]
					var face := away.cross(along).normalized()
					if face.dot(normals[i]) < 0.0:
						face = -face
					away = ((away - along * away.dot(along)).normalized() - face * 0.25) * LIP
					var from_i := [i, away - along * LIP]
					var from_j := [j, away + along * LIP]
					for c in [[j, Vector3.ZERO], [i, Vector3.ZERO], from_i, [j, Vector3.ZERO], from_i, from_j]:      # facing as the triangle does
						var p: int = c[0]
						st.set_normal(normals[p])
						if uv != null:
							st.set_uv(uv[p])
						if tan != null:
							st.set_tangent(Plane(tan[p * 4], tan[p * 4 + 1], tan[p * 4 + 2], tan[p * 4 + 3]))
						st.add_vertex(v[p] + c[1])
			st.commit(out)
			out.surface_set_material(s, mi.get_active_material(s))
		var lip := MeshInstance3D.new()
		lip.name = "Lip"
		lip.mesh = out
		lip.layers = mi.layers
		lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(lip)

func _jambs(room: Node3D) -> void:
	var ph := atan(FLAT_HALF / RAD)
	var th := deg_to_rad(FLAT_TH)
	var out := RAD / cos(ph)
	var wall := _wall_material(room, at(th + ph, RAD, 0), at(th + ph, out, 0))
	if wall == null:
		push_warning("circle room: the wall was not found, so the flat stretch is closed in plain plaster")
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(0.82, 0.74, 0.6)
		plain.roughness = 0.95
		wall = plain
	var m: BaseMaterial3D = wall.duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var a: float = th + side * ph
		# faces back into the flat stretch
		var n := (at(a - side * 0.1, RAD, 0) - at(a, RAD, 0)).normalized()
		var q := []
		for c in [[RAD - 0.004, -0.01], [out + 0.004, -0.01], [out + 0.004, GY + 0.01], [RAD - 0.004, GY + 0.01]]:
			q.append([at(a, c[0], c[1]), Vector2(a * RAD + c[0] - RAD, c[1])])
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(q[i][1])
			st.add_vertex(q[i][0])
	st.generate_tangents()
	_add(st.commit(), m, "FlatJambs")
	_collars(m)
	_den_rim(m)

# the den's ceiling and the shaft up to its skylight are cut into different numbers of pieces: a hair of daylight round the rim
func _den_rim(m: Material) -> void:
	# a hair over the ceiling: any higher and a low view slips out between the two and past the rim's outer edge
	var middle := Vector3(centre.x + 2.27, 2.1704, centre.z - 2.04)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 80:
		var q := []
		for k in [[i, 0.494], [i + 1, 0.494], [i + 1, 0.512], [i, 0.512]]:
			var a: float = TAU * k[0] / 80.0
			q.append(middle + Vector3(cos(a), 0, sin(a)) * float(k[1]))
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.DOWN)
			st.set_uv(Vector2(q[k].x, q[k].z))
			st.add_vertex(q[k])
	st.generate_tangents()
	_add(st.commit(), m, "DenRim")

# a narrow band of plaster tucked behind each arch's stones
func _collars(m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for arch in ARCHES:
		var th := deg_to_rad(arch[0])
		var hw: float = arch[1]
		var ys: float = arch[2]
		var rise: float = arch[3] - ys
		var flat: bool = is_equal_approx(arch[0], FLAT_TH)
		var inward := -(at(th, 1.0, 0) - at(th, 0.0, 0))
		var ring := []
		for k in 65:
			var a := PI - k * PI / 64.0
			var pair := []
			for grow in [-0.007, 0.024]:
				var u: float = (hw + grow) * cos(a)
				var y: float = ys + (rise + grow) * sin(a)
				var z := (RAD if flat else sqrt(RAD * RAD - minf(u * u, hw * hw))) + 0.004
				# u runs across the opening, z out from the middle of the room
				var p := at(th, z, y) + (at(th + PI / 2.0, u, 0) - centre) * Vector3(1, 0, 1)
				pair.append([p, Vector2(u, y)])
			ring.append(pair)
		for k in 64:
			for v in [ring[k][0], ring[k + 1][0], ring[k + 1][1], ring[k][0], ring[k + 1][1], ring[k][1]]:
				st.set_normal(inward)
				st.set_uv(v[1])
				st.add_vertex(v[0])
	st.generate_tangents()
	_add(st.commit(), m, "ArchCollars")

# the wall is the one surface with corners at both depths of the flat stretch's edge
func _wall_material(room: Node3D, a: Vector3, b: Vector3) -> BaseMaterial3D:
	for n in room.nodes.values():
		if not (n is MeshInstance3D) or n.mesh == null:
			continue
		var box: AABB = (n.global_transform * n.get_aabb()).grow(0.01)
		if not box.has_point(a) or not box.has_point(b):
			continue
		for i in n.mesh.get_surface_count():
			var got := [false, false]
			for v in n.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var w: Vector3 = n.global_transform * v
				got[0] = got[0] or w.distance_squared_to(a) < 0.000004
				got[1] = got[1] or w.distance_squared_to(b) < 0.000004
			if got[0] and got[1]:
				return n.get_active_material(i) as BaseMaterial3D
	return null

# The hidden panel in the den was cut a hair inside the wall, and the dark behind it drew a line down either edge. Set flush,
# nothing marks it, which is what the web room means by it. (Plan: den middle 2.04, 2.27, radius 1.2; panel from 286 degrees.)
func _flush_panel(room: Node3D) -> void:
	var middle := Vector3(centre.x + 2.27, 0, centre.z - 2.04)
	var a := deg_to_rad(286.0)
	var low := middle + Vector3(sin(a), 0, -cos(a)) * 1.196 + Vector3(0, -0.4, 0)
	for n in room.nodes.values():
		if not (n is MeshInstance3D) or n.mesh == null or not (n.global_transform * n.get_aabb()).grow(0.01).has_point(low):
			continue
		for v in n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if (n.global_transform * v).distance_squared_to(low) < 0.000001:
				var grow := Basis.from_scale(Vector3(1.2 / 1.196, 1, 1.2 / 1.196))
				n.global_transform = Transform3D(grow, middle - grow * middle) * n.global_transform
				return
	push_warning("circle room: the den's panel was not found")

# dark boards just under the floor of the flat stretch, where the floor's edge cuts across its two corners
func _under_floor() -> void:
	var ph := atan(FLAT_HALF / RAD) + 0.02
	var th := deg_to_rad(FLAT_TH)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a0 := th - ph + i * ph / 4.0
		var a1 := a0 + ph / 4.0
		var q := [at(a0, RAD - 0.05, -0.004), at(a1, RAD - 0.05, -0.004), at(a1, (RAD + 0.04) / cos(a1 - th), -0.004), at(a0, (RAD + 0.04) / cos(a0 - th), -0.004)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q[k])
	_add(st.commit(), _wood(Color(0.2, 0.11, 0.06)), "FlatFloor")

func _wood(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# boards behind the rafters: they close the slits whether the roof is shut or its slices have lifted away
func _rafter_backs() -> void:
	var m := _wood(Color(0.17, 0.085, 0.05))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var th := i * PI / 6.0
		for s in 3:
			var a0 := th - 0.066 + s * 0.044
			var a1 := a0 + 0.044
			var low0 := at(a0, RAD + 0.012, WALLH - 0.02)
			var low1 := at(a1, RAD + 0.012, WALLH - 0.02)
			var high0 := at(a0, SKY_R + 0.012, WALLH + CONE_H)
			var high1 := at(a1, SKY_R + 0.012, WALLH + CONE_H)
			var n := (high0 - low0).cross(low1 - low0).normalized()
			if n.y > 0.0:
				n = -n
			for v in [low0, low1, high1, low0, high1, high0]:
				st.set_normal(n)
				st.add_vertex(v)
	_add(st.commit(), m, "RafterBacks")

# ---------------------------------------------------------------- pictures on the bare plaster
const Castle := preload("res://scripts/castle.gd")
const DEN_MIDDLE := Vector2(2.27, -2.04)      # from the tower's middle
const DEN_RAIL := 1.56                        # the den's picture rail, from the main floor
# in the den, by bearing round its middle: which painting, its width and height, and how high its middle hangs
const DEN_PICTURES := [[-24.0, 1, 0.21, 0.28, 1.14], [-2.0, 2, 0.27, 0.36, 1.1], [20.0, 0, 0.18, 0.24, 1.2], [84.0, 1, 0.15, 0.2, 1.31]]
const DEN_RAILS := [[-36.0, 28.0], [76.0, 92.0]]

var pictures: Array[Node3D] = []

func _pictures() -> void:
	var paintings: GDScript = load("res://scripts/castle_run.gd")
	var den := Vector3(centre.x + DEN_MIDDLE.x, 0, centre.z + DEN_MIDDLE.y)
	for r in DEN_RAILS:
		var run := PackedVector3Array()
		for i in 25:
			var a := deg_to_rad(lerpf(r[0], r[1], i / 24.0))
			run.append(den + Vector3(sin(a) * 1.184, DEN_RAIL, -cos(a) * 1.184))
		Castle.part(self, Castle.tube(run, 0.011, 8), Castle.mat("oak"))
	for p in DEN_PICTURES:
		var a := deg_to_rad(p[0])
		var g := _frame(paintings, den + Vector3(sin(a) * 1.18, p[4], -cos(a) * 1.18), -a, p[1], p[2], p[3])
		var top: float = p[3] * 0.5 + 0.04
		for x in [-0.3, 0.3]:      # two cords up to the rail
			Castle.rod(g, Vector3(x * p[2], top, 0.012), Vector3(0, DEN_RAIL - p[4], 0.008), 0.0022, Castle.mat("iron"), 6)
	# left of the little window's curtain, on the flat stretch
	var th := deg_to_rad(FLAT_TH)
	_frame(paintings, at(th, RAD - 0.002, 1.5) + Vector3(cos(th), 0, sin(th)) * -0.565, -th, 0, 0.14, 0.187)
	# high on the pier between the kitchen's arch and the bed's
	var a := deg_to_rad(245.4)
	_frame(paintings, at(a, RAD - 0.006, 1.8), -a, 2, 0.12, 0.16)

# a small painting in a brass frame, its back to the wall at `where`, facing `turn` round
func _frame(paintings: GDScript, where: Vector3, turn: float, which: int, w: float, h: float) -> Node3D:
	var g := Node3D.new()
	g.name = "Picture%d" % pictures.size()
	add_child(g)
	g.position = where
	g.rotation.y = turn
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = paintings._painting(which)
	paint.roughness = 0.8
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	Castle.part(g, q, paint, Vector3(0, 0, 0.014))
	var edge := 0.026
	Castle.part(g, Castle.surround(w, h, edge, 0.022, false), Castle.mat("brass"), Vector3(0, -h * 0.5, 0.0))
	Castle.box(g, Vector3(-w * 0.5 - edge, -h * 0.5 - edge, 0.0), Vector3(w * 0.5 + edge, -h * 0.5, 0.022), Castle.mat("brass"))
	pictures.append(g)
	return g

func _add(mesh: Mesh, m: Material, title: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
