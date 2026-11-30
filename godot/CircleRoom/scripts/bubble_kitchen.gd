extends Node3D
## BLOCKOUT, only with -- --bubble: a second bubble room off the circle room, half a level up, built at load. The stove,
## the tavern nook, the Sea Bay, the wash stand and the rising tea table are the exported model's own nodes, moved here
## under holders (names and local transforms kept, so the moving parts still move). Walls, floor, stair and lights are
## made here. bubble_walker.gd and bubble_folk.gd are the walking; bubble_check.gd (--bubbletest) the pictures and walks.
## Bearings are the web plan's: 0 the desk, 90 the closet, 180 the old stove, 270 the bed.

const C := Vector3(1.36, 0, 1.2)          # the middle of the tower
const RAD := 2.25
const TH := 219.0                         # the new room's bearing from the tower, through the old nook's arch
const D := 3.85                           # middle to middle
const R2 := 1.8
const FLOOR := 1.6 / 3.0                  # four risers of 0.133
const RISER := FLOOR / 4.0
const TREAD := 0.28
const R_TOP := 1.45                       # the top riser, from the new room's middle; the first is at 2.29
const HEAD := 2.28                        # under the gallery, at the opening
const CEIL := 2.9
const TOP := 3.35
const PHI := 20.2                         # half the opening, seen from the new room
const HALF := 16.2                        # the same, seen from the tower
const ARCH := {                           # bearing in the new room: half width, sill, spring, crown (above its floor), depth
	"win": [135.0, 0.8, 0.42, 1.86, 1.98, 0.5], "wash": [179.5, 0.42, 0.0, 1.5, 1.8, 0.36],
	"stove": [219.0, 0.65, 0.0, 1.3, 1.9, 0.95], "nook": [283.0, 0.72, 0.0, 1.42, 1.98, 1.4]}
const FIREPLACE_Z := 2.58                 # the back of the small fireplace's alcove downstairs
const LEFT_ALONE := ["n1835", "n1614", "n1630", "n1646"]
const INKS := ["8c3b3b", "3f5f8a", "c79a3e", "4f7a4f", "7a4a7a", "b5653a", "2f4a5a", "d8c39a"]

var room
var model: Node3D
var zones := {}                           # name -> {"g": the move, "inv": into the old alcove's own frame, "box": its box there}
var holders := {}
var moved := 0
var split := 0
var mats := {}

static func dir(th: float) -> Vector3:
	return Vector3(sin(deg_to_rad(th)), 0, -cos(deg_to_rad(th)))

static func across(th: float) -> Vector3:
	return Vector3(-cos(deg_to_rad(th)), 0, -sin(deg_to_rad(th)))

static func mid() -> Vector3:
	return C + dir(TH) * D

static func frame(th: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis(across(th), Vector3.UP, dir(th)), at)

# how far the Sea Bay has moved (sky.gd measures the sea view's parallax from the bay)
static func bay_shift() -> Vector3:
	return mid() + dir(135) * (R2 - RAD) + Vector3(0, FLOOR, 0) - C

func _zone(title: String, old: Transform3D, new: Transform3D, box: AABB) -> void:
	zones[title] = {"g": new * old.affine_inverse(), "inv": old.affine_inverse(), "box": box}

func setup(r) -> void:
	room = r
	name = "BubbleKitchen"
	model = room.nodes["n0"]
	var up := Vector3(0, FLOOR, 0)
	_zone("stove", frame(180, C), frame(219, mid() + dir(219) * (R2 - RAD) + up), AABB(Vector3(-0.76, -0.1, 1.95), Vector3(1.52, 2.16, 1.4)))
	_zone("nook", frame(219, C), frame(283, mid() + dir(283) * (R2 - RAD) + up), AABB(Vector3(-0.92, -0.1, 1.95), Vector3(1.84, 2.16, 1.8)))
	_zone("win", frame(135, C), frame(135, mid() + dir(135) * (R2 - RAD) + up), AABB(Vector3(-1.08, -0.1, 1.9), Vector3(2.16, 2.2, 1.4)))
	# the wash stand stands sideways in the closet, its back to the right-hand wall
	var old := Transform3D(Basis(-dir(90), Vector3.UP, across(90)), C + dir(90) * 3.625)
	_zone("wash", old, frame(179.5, mid() + dir(179.5) * (R2 - 0.5) + up), AABB(Vector3(-0.33, -0.05, 0.425), Vector3(0.6, 1.13, 0.49)))
	_zone("tea", frame(180, C + dir(180) * 0.9), frame(219, mid() + up), AABB(Vector3(-1.1, -0.1, -1.1), Vector3(2.2, 0.8, 2.2)))
	_zone("bench", frame(320, C), frame(149, C - dir(149) * 0.05), AABB(Vector3(-0.6, -0.1, 1.6), Vector3(1.2, 1.2, 0.64)))
	_materials()
	_move()
	_move_lights()
	_prompts()
	_solids()
	_close_tower()
	_shell()
	_stair()
	_downstairs()
	_lights()
	print("bubble: moved %d pieces, split %d, middle %s" % [moved, split, mid()])

# ---------------------------------------------------------------- moving what exists
func _holder(zone: String, parent: Node3D) -> Node3D:
	var key := zone + str(parent.get_instance_id())
	if not holders.has(key):
		var h := Node3D.new()
		h.name = "Bubble_" + zone
		parent.add_child(h)
		h.transform = parent.global_transform.affine_inverse() * (zones[zone].g as Transform3D) * parent.global_transform
		holders[key] = h
	return holders[key]

func _carry(n: Node3D, zone: String) -> void:
	n.reparent(_holder(zone, n.get_parent()), false)      # its own transform stays as exported
	moved += 1

func _move() -> void:
	for part in ["n1558", "n1607", "n1608", "n1609", "n1610", "n1611", "n1612", "n1613", "n2967"]:
		if room.nodes.has(part):
			_carry(room.nodes[part], "tea")
	for part in {"n184": "stove", "n355": "stove", "n267": "win", "n335": "nook", "n1718": "bench"}:
		if room.nodes.has(part):
			_carry(room.nodes[part], {"n184": "stove", "n355": "stove", "n267": "win", "n335": "nook", "n1718": "bench"}[part])
	_visit(model)
	# the two ferns stood where the stair and the bench are now: they go up too
	for p in [["n1614", 159.0, 1.96, 78.0], ["n1630", 241.0, 1.96, 322.0]]:
		if room.nodes.has(p[0]):
			_zone(p[0], frame(p[1], C + dir(p[1]) * p[2]), frame(p[3], mid() + dir(p[3]) * 1.5 + Vector3(0, FLOOR, 0)), AABB())
			_carry(room.nodes[p[0]], p[0])

func _bounds(n: Node3D, inv: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D and mi.mesh != null:
			var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
			out = b if first else out.merge(b)
			first = false
	return AABB(Vector3(0, -99, 0), Vector3.ZERO) if first else out

func _visit(n: Node3D) -> void:
	for c in n.get_children():
		if not (c is Node3D) or str(c.name).begins_with("Bubble_") or str(c.name) in LEFT_ALONE:
			continue
		var found := ""
		var straddles := false
		for z in ["stove", "nook", "win", "wash", "bench"]:
			var b := _bounds(c, zones[z].inv)
			if zones[z].box.encloses(b):
				found = z
				break
			straddles = straddles or zones[z].box.intersects(b)
		if found != "":
			_carry(c, found)
		elif straddles:
			if c is MeshInstance3D and str(n.name) == "n1827":
				_split(c)      # leftovers the export merged by material across the whole room
			_visit(c)

func _split(mi: MeshInstance3D) -> void:
	for z in ["stove", "nook", "win", "wash", "bench"]:
		var inv: Transform3D = zones[z].inv * mi.global_transform
		var inside: AABB = zones[z].box
		if z in ["stove", "win"]:      # the wall frame between the two stays on its wall
			var m := 0.09 if z == "stove" else 0.2
			inside = AABB(inside.position + Vector3(m, 0, 0), inside.size - Vector3(2.0 * m, 0, 0))
		var take := func(a: Vector3, b: Vector3, c: Vector3) -> bool: return inside.has_point(inv * ((a + b + c) / 3.0))
		var both := divide(mi.mesh, take)
		if both[1].get_surface_count() == 0:
			continue
		var bit := MeshInstance3D.new()
		bit.mesh = both[1]
		bit.transform = mi.transform
		bit.cast_shadow = mi.cast_shadow
		mi.get_parent().add_child(bit)
		_carry(bit, z)
		mi.mesh = both[0]
		split += 1
		if both[0].get_surface_count() == 0:
			mi.visible = false
			return

# one mesh in two: [what stays, what take() takes]
static func divide(mesh: Mesh, take: Callable) -> Array:
	var out := [ArrayMesh.new(), ArrayMesh.new()]
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx = a[Mesh.ARRAY_INDEX]
		if idx == null or idx.is_empty():
			idx = PackedInt32Array(range(v.size()))
		var lists := [PackedInt32Array(), PackedInt32Array()]
		for i in range(0, idx.size() - 2, 3):
			var k := 1 if take.call(v[idx[i]], v[idx[i + 1]], v[idx[i + 2]]) else 0
			lists[k].append_array(PackedInt32Array([idx[i], idx[i + 1], idx[i + 2]]))
		for k in 2:
			if lists[k].is_empty():
				continue
			var b := a.duplicate()
			b[Mesh.ARRAY_INDEX] = lists[k]
			out[k].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			out[k].surface_set_material(out[k].get_surface_count() - 1, mesh.surface_get_material(s))
	return out

func zone_of(p: Vector3) -> String:
	for z in ["stove", "nook", "win", "wash", "tea"]:
		if zones[z].box.grow(0.06).has_point(zones[z].inv * p):
			return z
	return ""

func _under_holder(n: Node) -> bool:
	while n != null and n != room:
		if str(n.name).begins_with("Bubble_"):
			return true
		n = n.get_parent()
	return false

# lamps, flames, sounds and steam that the export left in the room's own frame
func _move_lights() -> void:
	var list: Array = room.find_children("*", "OmniLight3D", true, false)
	list += room.find_children("*", "AudioStreamPlayer3D", true, false)
	list += room.find_children("*", "GPUParticles3D", true, false)
	for m in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is QuadMesh and m.get_parent() in [room, model]:
			list.append(m)
	for n in list:
		if _under_holder(n) or not (n.get_parent() is Node3D) or n.get_viewport() != get_viewport():
			continue
		var z := zone_of(n.global_position)
		if z != "":
			_carry(n, z)
	for l in room.find_children("*", "SpotLight3D", true, false):      # the daylight through the bay, the first spot
		if not _under_holder(l):
			_carry(l, "win")
			break

# E-prompts follow what moved. Places you sit or play at are fixed in other scripts, so those are put away for now.
func _prompts() -> void:
	for k in ["tea", "shut"]:
		var p: Dictionary = room.parts[k]
		p.pos = zones["tea" if k == "tea" else "win"].g * p.pos
	for t in room.player.hands.list:
		var p: Vector3 = t.pos.call()
		var z := zone_of(p)
		if t.id.begins_with("tea") or t.id == "bay":
			t.label = func(): return ""
		elif z != "" and not t.id.begins_with("bench") and t.id != "seat_part":
			var to: Vector3 = zones[z].g * p
			t.pos = func(): return to
	for c in room.player.hands.fire.candles:
		var z := zone_of(c.pos)
		if z != "":
			c.pos = zones[z].g * c.pos

func _solids() -> void:
	# the hearth front, the tea table and Juniper's cushion are gone from the main floor; the fireplace and shelf are new
	var keep := []
	for b in room.data.solids:
		var at := Vector2(b.x0 + b.x1, b.z0 + b.z1) * 0.5
		if not (at.distance_to(Vector2(1.36, 2.1)) < 0.3 or at.distance_to(Vector2(1.46, 2.875)) < 0.2 or at.distance_to(Vector2(1.04, 2.79)) < 0.2):
			keep.append(b)
	keep.append({"x0": 0.86, "x1": 1.86, "z0": 3.25, "z1": 3.5})
	for k in 3:      # the bookshelf, across the old bay
		var p := frame(125, C) * Vector3(lerpf(-0.32, 0.32, k / 2.0), 0, 2.0)
		keep.append({"x0": p.x - 0.16, "x1": p.x + 0.16, "z0": p.z - 0.16, "z1": p.z + 0.16})
	room.data.solids = keep

# ---------------------------------------------------------------- building
func _materials() -> void:
	var plain := {"plaster": "d9c49e", "wall": "d9c49e", "planks": "664024", "oak": "664024", "stone": "736b61", "slate": "4a4d52"}
	for p in [["plaster", "n336"], ["planks", "n354"], ["stone", "n338"], ["slate", "n355"], ["oak", "n1724"], ["wall", "n2"]]:
		var m: Material = null
		if room.nodes.has(p[1]) and room.nodes[p[1]] is MeshInstance3D:
			m = room.nodes[p[1]].get_active_material(0)
		if m is BaseMaterial3D:
			m = m.duplicate()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		else:
			print("bubble: no material from " + p[1])
			m = flat(Color(plain[p[0]]))
		mats[p[0]] = m
	for c in INKS:
		mats[c] = flat(Color(c).darkened(0.25))
	mats.dark = flat(Color(0.24, 0.13, 0.07))

func flat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

# quads gathered into one mesh: each corner is [place, uv]; the normal faces `to`
class Quads:
	var st := SurfaceTool.new()
	var used := false
	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	func quad(p: Array, to: Vector3) -> void:
		for tri in [[0, 1, 2], [0, 2, 3]]:
			var n: Vector3 = (p[tri[2]][0] - p[tri[0]][0]).cross(p[tri[1]][0] - p[tri[0]][0])
			if n.length() < 0.0000001:
				continue
			if n.dot(to) < 0.0:
				n = -n
				tri = [tri[0], tri[2], tri[1]]
			for i in tri:
				st.set_normal(n.normalized())
				st.set_uv(p[i][1])
				st.add_vertex(p[i][0])
			used = true
	func done(parent: Node3D, m: Material, title: String) -> void:
		if not used:
			return
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = title
		mi.mesh = st.commit()
		mi.material_override = m
		parent.add_child(mi)

func box(size: Vector3, m: Material, t: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
	mi.global_transform = t
	return mi

# a curved strip of wall round `at`: from lo at either edge up to hi
func _strip(q: Quads, at: Vector3, r: float, a0: float, a1: float, lo0: float, lo1: float, hi: float, outward := false) -> void:
	if minf(lo0, lo1) >= hi - 0.0005:
		return
	var p := func(a: float, y: float): return [at + dir(a) * r + Vector3(0, y, 0), Vector2(deg_to_rad(a) * RAD, y)]
	q.quad([p.call(a0, lo0), p.call(a1, lo1), p.call(a1, hi), p.call(a0, hi)], dir((a0 + a1) * 0.5) * (1.0 if outward else -1.0))

static func arch_top(u: float, hw: float, ys: float, yt: float) -> float:
	return ys + (yt - ys) * sqrt(maxf(0.0, 1.0 - u * u / (hw * hw)))

static func bearing(v: Vector3) -> float:
	return rad_to_deg(atan2(v.x, -v.z))

# the tower: the wall over the stair is cut back to the opening, and the hole the Sea Bay left is plastered over
func _close_tower() -> void:
	var wall: MeshInstance3D = room.nodes["n2"]
	var half := rad_to_deg(asin(0.72 / RAD))
	var gt := wall.global_transform
	var over := func(a: Vector3, b: Vector3, c: Vector3) -> bool: return absf(wrapf(bearing(gt * ((a + b + c) / 3.0) - C) - TH, -180.0, 180.0)) < half
	wall.mesh = divide(wall.mesh, over)[0]
	var q := Quads.new()
	for i in 24:
		var a0 := -half + 2.0 * half * i / 24
		var a1 := -half + 2.0 * half * (i + 1) / 24
		for piece in [[a0, minf(a1, -HALF), 0.0], [maxf(a0, -HALF), minf(a1, HALF), HEAD], [maxf(a0, HALF), a1, 0.0]]:
			if piece[1] - piece[0] > 0.001:
				_strip(q, C, RAD, TH + piece[0], TH + piece[1], piece[2], piece[2], 4.3)
	var bay := rad_to_deg(asin(0.8 / RAD))
	for i in 32:
		var a0 := -bay + 2.0 * bay * i / 32
		var a1 := -bay + 2.0 * bay * (i + 1) / 32
		var h0 := arch_top(RAD * sin(deg_to_rad(a0)), 0.8, 1.86, 1.98)
		var h1 := arch_top(RAD * sin(deg_to_rad(a1)), 0.8, 1.86, 1.98)
		var p := func(a: float, y: float): return [C + dir(135 + a) * RAD + Vector3(0, y, 0), Vector2(deg_to_rad(135 + a) * RAD, y)]
		q.quad([p.call(a0, 0.4), p.call(a1, 0.4), p.call(a1, h1), p.call(a0, h0)], -dir(135))
	# the back of the tower wall, seen from inside the new room, and the soffit of the opening
	for i in 24:
		var a0 := TH - HALF - 1.0 + 2.0 * (HALF + 1.0) * i / 24
		var a1 := a0 + 2.0 * (HALF + 1.0) / 24
		_strip(q, C, RAD + 0.08, a0, a1, HEAD, HEAD, TOP, true)
		var s := func(a: float, r: float): return [C + dir(a) * r + Vector3(0, HEAD, 0), Vector2(deg_to_rad(a) * RAD, r)]
		q.quad([s.call(a0, RAD), s.call(a1, RAD), s.call(a1, RAD + 0.08), s.call(a0, RAD + 0.08)], Vector3.DOWN)
	q.done(self, mats.wall, "TowerPatch")
	# collars that closed hairline cracks round the arches that are gone (room_fix.gd)
	for mi in room.find_children("ArchCollars", "MeshInstance3D", true, false):
		var at: Transform3D = mi.global_transform
		var gone := func(a: Vector3, b: Vector3, c: Vector3) -> bool:
			var v := at * ((a + b + c) / 3.0) - C
			return v.y < 2.2 and (absf(wrapf(bearing(v) - 135.0, -180, 180)) < 22.0 or absf(wrapf(bearing(v) - 219.0, -180, 180)) < 20.0)
		mi.mesh = divide(mi.mesh, gone)[0]

# the new room: round wall with its arches, alcove floors, floor and a low cone of ceiling
func _shell() -> void:
	var o := mid()
	var up := Vector3(0, FLOOR, 0)
	var q := Quads.new()
	var edges := []
	var first := TH + 180.0 + PHI
	for i in 181:
		edges.append(first + (360.0 - 2.0 * PHI) * i / 180.0)
	for k in ARCH:
		var w: Array = ARCH[k]
		var h := rad_to_deg(asin(w[1] / R2))
		for s in [-1.0, 1.0]:
			edges.append(first + fposmod(w[0] + s * h - first, 360.0))
	edges.sort()
	for i in edges.size() - 1:
		var a0: float = edges[i]
		var a1: float = edges[i + 1]
		if a1 - a0 < 0.0005:
			continue
		var lo0 := FLOOR
		var lo1 := FLOOR
		for k in ARCH:
			var w: Array = ARCH[k]
			if absf(wrapf((a0 + a1) * 0.5 - w[0], -180.0, 180.0)) < rad_to_deg(asin(w[1] / R2)):
				if w[2] > 0.0:
					_strip(q, o, R2, a0, a1, FLOOR, FLOOR, FLOOR + w[2])
				lo0 = FLOOR + arch_top(R2 * sin(deg_to_rad(wrapf(a0 - w[0], -180, 180))), w[1], w[3], w[4])
				lo1 = FLOOR + arch_top(R2 * sin(deg_to_rad(wrapf(a1 - w[0], -180, 180))), w[1], w[3], w[4])
		_strip(q, o, R2, a0, a1, lo0, lo1, CEIL)
	q.done(self, mats.wall, "BubbleWall")
	# the ceiling, clipped where the tower stands
	var c := Quads.new()
	for i in 90:
		var pts := []
		for a in [i * 4.0, (i + 1) * 4.0]:
			var r := R2
			var b := dir(a).dot(-dir(TH))       # along the ray toward the tower
			var disc := b * b * D * D - (D * D - pow(RAD + 0.08, 2))
			if b > 0.0 and disc > 0.0:
				r = minf(r, b * D - sqrt(disc))
			for k in [0.0, 0.5, 1.0]:
				var rr: float = lerpf(0.0, r, k)
				pts.append([o + dir(a) * rr + Vector3(0, lerpf(TOP, CEIL, rr / R2), 0), Vector2(dir(a).x, dir(a).z) * rr])
		c.quad([pts[0], pts[1], pts[4], pts[0]], Vector3.DOWN)
		c.quad([pts[1], pts[2], pts[5], pts[4]], Vector3.DOWN)
	c.done(self, mats.plaster, "BubbleCeiling")
	var f := Quads.new()
	var uv := func(p: Vector3): return [p, Vector2(p.x, p.z) * 0.5]
	for i in 240:
		var a0 := TH + i * 1.5
		var a1 := a0 + 1.5
		var r := R_TOP if absf(wrapf((a0 + a1) * 0.5 - TH - 180.0, -180, 180)) < PHI else R2 + 0.01
		f.quad([uv.call(o + up), uv.call(o + up + dir(a0) * r), uv.call(o + up + dir(a1) * r), uv.call(o + up)], Vector3.UP)
	f.done(self, mats.planks, "BubbleFloor")
	for k in ["wash", "stove", "nook"]:
		var w: Array = ARCH[k]
		var t := frame(w[0], o)
		var n := Quads.new()
		var y := FLOOR - 0.001
		var pt := func(u: float, z: float): return [t * Vector3(u, y, z), Vector2(u, z) * 0.5]
		n.quad([pt.call(-w[1], 1.55), pt.call(w[1], 1.55), pt.call(w[1], R2 + w[5]), pt.call(-w[1], R2 + w[5])], Vector3.UP)
		n.done(self, mats.slate if k == "stove" else mats.planks, "AlcoveFloor_" + k)
	_niche(frame(179.5, o), ARCH.wash, R2, FLOOR, R2 + 0.36)

# a plain vaulted recess (for the wash stand and the small fireplace)
func _niche(t: Transform3D, w: Array, r: float, base: float, back: float) -> void:
	var q := Quads.new()
	var prof := [[-w[1], base]]
	for k in 23:
		var a := PI - k * PI / 22.0
		prof.append([w[1] * cos(a), base + w[3] + (w[4] - w[3]) * sin(a)])
	prof.append([w[1], base])
	var heart := t * Vector3(0, base + w[3] * 0.6, back)
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		var za := sqrt(r * r - a[0] * a[0]) - 0.004
		var zb := sqrt(r * r - b[0] * b[0]) - 0.004
		q.quad([[t * Vector3(a[0], a[1], za), Vector2(a[1], za)], [t * Vector3(b[0], b[1], zb), Vector2(b[1], zb)], [t * Vector3(b[0], b[1], back), Vector2(b[1], back)], [t * Vector3(a[0], a[1], back), Vector2(a[1], back)]], heart - t * Vector3(a[0], a[1], back))
		q.quad([[t * Vector3(a[0], a[1], back), Vector2(a[0], a[1])], [t * Vector3(b[0], b[1], back), Vector2(b[0], b[1])], [t * Vector3(b[0], base, back), Vector2(b[0], base)], [t * Vector3(a[0], base, back), Vector2(a[0], base)]], -t.basis.z)
	q.done(self, mats.plaster, "Niche")

func _stair() -> void:
	var o := mid()
	var back := TH + 180.0
	var tops := Quads.new()
	var sides := Quads.new()
	for k in 4:      # 0 is the edge of the new room's own floor
		var y := FLOOR - RISER * k
		var r0 := R_TOP + TREAD * (k - 1)
		for i in 16:
			var a0 := back - PHI + 2.0 * PHI * i / 16
			var a1 := a0 + 2.0 * PHI / 16
			var p := func(a: float, r: float, yy: float): return [o + dir(a) * r + Vector3(0, yy, 0), Vector2(deg_to_rad(a) * 2.0, r) * 0.6]
			if k > 0:
				tops.quad([p.call(a0, r0 - 0.02, y), p.call(a1, r0 - 0.02, y), p.call(a1, r0 + TREAD + 0.02, y), p.call(a0, r0 + TREAD + 0.02, y)], Vector3.UP)
			tops.quad([p.call(a0, r0 + TREAD - 0.04, y + 0.001), p.call(a1, r0 + TREAD - 0.04, y + 0.001), p.call(a1, r0 + TREAD + 0.02, y + 0.001), p.call(a0, r0 + TREAD + 0.02, y + 0.001)], Vector3.UP)
			tops.quad([p.call(a0, r0 + TREAD + 0.02, y), p.call(a1, r0 + TREAD + 0.02, y), p.call(a1, r0 + TREAD + 0.02, y - 0.03), p.call(a0, r0 + TREAD + 0.02, y - 0.03)], dir(back))
			sides.quad([p.call(a0, r0 + TREAD, y), p.call(a1, r0 + TREAD, y), p.call(a1, r0 + TREAD, y - RISER - 0.002), p.call(a0, r0 + TREAD, y - RISER - 0.002)], dir(back))
	# a curb and a handrail either side, where the steps stand out into the room
	for s in [-1.0, 1.0]:
		var a: float = back + s * PHI
		for piece in [[R_TOP, 1.8, FLOOR], [1.73, 2.01, FLOOR - RISER], [2.01, 2.31, FLOOR - 2 * RISER]]:
			var p := func(r: float, y: float): return [o + dir(a) * r + Vector3(0, y, 0), Vector2(r, y)]
			sides.quad([p.call(piece[0], piece[2]), p.call(piece[1], piece[2]), p.call(piece[1], -0.01), p.call(piece[0], -0.01)], across(a) * s)
		var high: Vector3 = o + dir(a) * 1.84 + Vector3(0, 1.28, 0)
		var low: Vector3 = o + dir(a) * 2.29 + Vector3(0, 0.95, 0)
		for post in [[2.29, 1.0], [2.05, 1.12]]:
			box(Vector3(0.05, post[1], 0.05), mats.dark, Transform3D(Basis(), o + dir(a) * post[0] + Vector3(0, post[1] * 0.5, 0)))
		var along := high - low
		box(Vector3(0.05, 0.05, along.length()), mats.dark, Transform3D(Basis.looking_at(along.normalized(), Vector3.UP), (high + low) * 0.5))
	tops.done(self, mats.oak, "StairTreads")
	sides.done(self, mats.dark, "StairRisers")

# ---------------------------------------------------------------- what the main floor gets instead
func _model(path: String, at: Transform3D, size := Vector3.ONE) -> void:
	var file := ProjectSettings.globalize_path("res://").path_join(path).simplify_path()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if not FileAccess.file_exists(file) or doc.append_from_file(file, state) != OK:
		print("bubble: no model " + path)
		return
	var n: Node3D = doc.generate_scene(state)
	add_child(n)
	n.global_transform = at * Transform3D(Basis.from_scale(size), Vector3.ZERO)

func _books(t: Transform3D, width: float, y: float, z: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var x := -width * 0.5
	while x < width * 0.5 - 0.05:
		var w := rng.randf_range(0.025, 0.05)
		var h := rng.randf_range(0.17, 0.25)
		box(Vector3(w, h, 0.16), mats[INKS[rng.randi() % INKS.size()]], t * Transform3D(Basis(), Vector3(x + w * 0.5, y + h * 0.5, z)))
		x += w + 0.003

func _downstairs() -> void:
	# the small fireplace, in the stove's old arch: plain stone boxes round Poly Haven's stone_fire_pit (CC0, see web/assets/architecture)
	var t := frame(180, C)
	_niche(t, [180.0, 0.65, 0.0, 1.3, 1.9], RAD, 0.0, FIREPLACE_Z)
	var s := flat(Color(0.42, 0.39, 0.35))
	var sooty := flat(Color(0.05, 0.04, 0.035))
	for b in [[Vector3(1.28, 0.03, 0.62), Vector3(0, 0.015, 2.28), mats.slate], [Vector3(0.28, 0.82, 0.3), Vector3(-0.46, 0.41, 2.4), s],
			[Vector3(0.28, 0.82, 0.3), Vector3(0.46, 0.41, 2.4), s], [Vector3(1.2, 0.18, 0.32), Vector3(0, 0.91, 2.4), s],
			[Vector3(1.28, 0.05, 0.4), Vector3(0, 1.025, 2.36), mats.oak], [Vector3(0.64, 0.82, 0.02), Vector3(0, 0.41, 2.56), sooty],
			[Vector3(1.24, 0.03, 0.2), Vector3(0, 1.385, 2.47), mats.oak]]:
		box(b[0], b[2], t * Transform3D(Basis(), b[1]))
	_model("../../web/assets/architecture/stone_fire_pit.glb", t * Transform3D(Basis(), Vector3(0, 0.1, 2.4)), Vector3(0.36, 0.45, 0.22))
	var flame := box(Vector3.ONE, null, t * Transform3D(Basis(), Vector3(0, 0.34, 2.42)))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	flame.mesh = quad
	flame.material_override = room._shader("fire")
	_books(t, 0.5, 1.05, 2.42, 4)
	_books(t, 1.0, 1.4, 2.47, 9)
	_lamp(t * Vector3(0, 0.45, 2.15), Color(1.0, 0.54, 0.23), 1.3, 5.0).shadow_enabled = true
	# stand-in: the bookshelf against the wall that closes the Sea Bay (Poly Haven wooden_bookshelf_worn, Ulan Cabanilla, CC0)
	var b := frame(125, C)
	_model("../../web/assets/furniture/bookcase/wooden_bookshelf_worn.glb", b * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 2.0)), Vector3(0.62, 0.9, 0.62))
	for y in [0.105, 0.385, 0.665, 0.945, 1.26, 1.645]:      # the model's own shelf tops
		_books(b, 0.74, y * 0.9 + 0.01, 2.02, int(y * 100))

# ---------------------------------------------------------------- light to judge it by
func _lamp(at: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 2.0
	l.light_specular = 0.3
	add_child(l)
	l.global_position = at
	return l

func _lights() -> void:
	var o := mid()
	for p in [[o + Vector3(0, 2.55, 0), 0.95], [o + dir(283) * 2.2 + Vector3(0, 1.95, 0), 0.45], [o + dir(60) * 1.35 + Vector3(0, 2.2, 0), 0.4], [o + dir(179.5) * 1.5 + Vector3(0, 2.1, 0), 0.35]]:
		var l := _lamp(p[0], Color(1.0, 0.75, 0.48), p[1], 4.5)
		if p[1] < 0.9:
			continue
		var bulb := SphereMesh.new()
		bulb.radius = 0.05
		bulb.height = 0.1
		var mi := MeshInstance3D.new()
		mi.mesh = bulb
		mi.material_override = flat(Color(1.0, 0.75, 0.45), 1.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.add_child(mi)

# ---------------------------------------------------------------- walking (used by bubble_walker.gd and bubble_folk.gd)
static func flat2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

static func rel(p: Vector2) -> Vector2:
	return p - flat2(mid())

# the bearing from the new room's middle, measured from straight back toward the tower
static func off_axis(v: Vector2) -> float:
	return wrapf(rad_to_deg(atan2(v.x, -v.y)) - TH - 180.0, -180.0, 180.0)

# NAN where the new room has no say
static func floor_at(p: Vector2) -> float:
	var v := rel(p)
	var r := v.length()
	if absf(off_axis(v)) < PHI + 1.0:
		if r < R_TOP:
			return FLOOR
		var k := floori((r - R_TOP) / TREAD) + 1
		return FLOOR - RISER * k if k < 4 else NAN
	return FLOOR if r < R2 + 0.02 else NAN
