extends RefCounted
## The Entrance Hall's great doors, their ironwork forged again (11 Dec 2026). The web room gave each leaf three flat
## bars and a row of balls in a metal at 0.85 with nothing to reflect: they drew as flat black slabs across the oak.
## Each leaf now has, on both faces, three strap hinges cut as smiths cut them: broad at the hinge with a round knuckle
## over the pin, tapering across the leaf and ending in a forged spear-and-scroll terminal, every edge chamfered, held
## by dome-headed nails; in photographed cast iron (model/polish/tex/cast_iron, low metal: this hall has no sky to
## reflect). They hang on the leaves, so they swing with them. `--plaindoors` shows the old bars.

const Kit := preload("res://scripts/fine_kit.gd")

static func dress(room: Node3D) -> void:
	if Slot.has(room, "--plaindoors"):
		return
	var iron := Kit.pbr("cast_iron", Color("ece8e2"), 0.35, 1.0, 0.2, 0.55)
	var leaves := []
	for m in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.mesh.get_surface_count() == 0:
			continue
		var mat: Material = m.mesh.surface_get_material(0)
		if mat == null or not mat.resource_name.begins_with("hall_door"):
			continue
		var b: AABB = m.transform * m.get_aabb()      # in its group's space: the group is the leaf's hinge
		if b.size.y < 2.5:
			continue
		leaves.append([m, b])
	var done := 0
	for e in leaves:
		var slab: MeshInstance3D = e[0]
		var b: AABB = e[1]
		var group: Node3D = slab.get_parent()
		# the old bars and their studs, on this leaf only
		for c in group.get_children():
			if c is MeshInstance3D and c.mesh != null and c.mesh.get_surface_count() > 0:
				var cm: Material = c.mesh.surface_get_material(0)
				if cm != null and cm.resource_name.begins_with("hall_iron"):
					c.visible = false
					c.set_meta("aim_hidden", true)
		# the hinge edge is the one nearer the group's pivot
		var hinge_x := b.position.x if absf(b.position.x) < absf(b.end.x) else b.end.x
		var dir := 1.0 if hinge_x == b.position.x else -1.0
		var width := b.size.x
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in [b.position.z, b.end.z]:
			var out := -1.0 if face == b.position.z else 1.0
			for f in [0.17, 0.5, 0.83]:
				var y: float = b.position.y + b.size.y * f
				_strap(st, hinge_x, dir, width * 0.86, y, face, out)
		var mi := MeshInstance3D.new()
		mi.name = "forged_straps"
		mi.mesh = st.commit()
		mi.material_override = iron
		group.add_child(mi)
		done += 1
	if done > 0:
		print("great doors: %d leaves forged" % done)

## one strap hinge on a leaf's face at depth `face` (its outside is toward `out` in z): from the hinge edge `hx` across
## (`dir`) `reach`, centred on height `y`
static func _strap(st: SurfaceTool, hx: float, dir: float, reach: float, y: float, face: float, out: float) -> void:
	var t := 0.011      # the iron's thickness
	var z0 := face
	var z1 := face + out * t
	var segs := 8
	# the strap tapers from 95 mm at the hinge to 55 mm, in short straight pieces (a forged bar is never quite true)
	for i in segs:
		var a := float(i) / segs
		var c := float(i + 1) / segs
		var xa := hx + dir * a * (reach - 0.12)
		var xc := hx + dir * c * (reach - 0.12)
		var wa := lerpf(0.095, 0.055, a) / 2.0
		var wc := lerpf(0.095, 0.055, c) / 2.0
		var sag := 0.0015 * sin(a * 9.0)
		_piece(st, PackedVector2Array([Vector2(xa, y - wa + sag), Vector2(xc, y - wc + sag), Vector2(xc, y + wc + sag), Vector2(xa, y + wa + sag)]), z0, z1, dir)
	# the terminal: a spear point with two scrolls curling back from its root
	var xr := hx + dir * (reach - 0.12)
	# (a leaf-shaped blade, broadest a third of the way out: it stays convex once Kit.prism insets its chamfer)
	_piece(st, PackedVector2Array([Vector2(xr, y - 0.026), Vector2(xr + dir * 0.04, y - 0.04), Vector2(xr + dir * 0.12, y), Vector2(xr + dir * 0.04, y + 0.04), Vector2(xr, y + 0.026)]), z0, z1, dir)
	for s in [-1.0, 1.0]:      # the scrolls, curling back toward the hinge from the spear's root
		var cx := xr + dir * 0.004
		var cy: float = y + s * 0.05
		for k in 7:
			var a0 := -PI / 2.0 + float(k) / 7.0 * PI * 1.4
			var a1 := -PI / 2.0 + float(k + 1) / 7.0 * PI * 1.4
			var r0 := 0.03 - k * 0.0028
			var r1 := 0.03 - (k + 1) * 0.0028
			var p0 := Vector2(cx - dir * cos(a0) * r0, cy + s * sin(a0) * r0)
			var p1 := Vector2(cx - dir * cos(a1) * r1, cy + s * sin(a1) * r1)
			var n := (p1 - p0).orthogonal().normalized() * 0.0055
			_piece(st, PackedVector2Array([p0 - n, p1 - n, p1 + n, p0 + n]), z0, z1, dir)
	# the knuckle: the strap wrapped round the hinge pin, at the leaf's edge
	var knuckle := Kit.lathe(PackedVector2Array([Vector2(0, -0.06), Vector2(0.018, -0.06), Vector2(0.02, -0.055), Vector2(0.02, 0.055), Vector2(0.018, 0.06), Vector2(0, 0.06)]), 12)
	st.append_from(knuckle, 0, Transform3D(Basis.IDENTITY, Vector3(hx - dir * 0.004, y, face + out * 0.006)))
	# dome-headed nails down the strap
	var nail := Kit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.011, 0), Vector2(0.009, 0.004), Vector2(0.005, 0.007), Vector2(0, 0.008)]), 10)
	var basis := Basis(Vector3(1, 0, 0), PI / 2.0 * out)
	for k in 5:
		var a := (k + 0.6) / 5.6
		var x := hx + dir * a * (reach - 0.14)
		for s in ([0.0] if k > 1 else [-1.0, 1.0]):
			st.append_from(nail, 0, Transform3D(basis, Vector3(x, y + s * 0.024, z1)))

## a flat piece of the strap through z0..z1 over the outline o (x, y), chamfered on its outer face
static func _piece(st: SurfaceTool, o: PackedVector2Array, z0: float, z1: float, _dir: float) -> void:
	var lo := minf(z0, z1)
	var hi := maxf(z0, z1)
	if z1 > z0:      # the chamfer (Kit.prism's front, its high z) on the face away from the wood
		st.append_from(Kit.prism(o, lo, hi, 0.003), 0, Transform3D.IDENTITY)
		return
	# facing the other way: built turned half round (x and z negated), then turned back, so it is never a mirror
	var o2 := PackedVector2Array()
	for p in o:
		o2.append(Vector2(-p.x, p.y))
	st.append_from(Kit.prism(o2, -hi, -lo, 0.003), 0, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
