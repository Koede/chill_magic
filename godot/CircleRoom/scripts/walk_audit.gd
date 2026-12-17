extends Node
## Dev check: does what you can walk match what you can see? For every cell of a wing room's walk grid (the floor you
## may stand on, wing_walk.gd cell()), a body 0.36 m across and 1.7 m tall is set there and tested against every visible
## mesh of the room (not the people, not you), the room seen beyond an opening included: what of it stands up
## into your floor is in your way as much as anything.
##   walkable and touching something  -> you walk through a thing you can see       (X on the map)
##   shut with nothing there, next to  -> an invisible wall: you stop at thin air     (o on the map): nothing within the
##                                        body's radius and 8 cm more of the first cell you may not step into
## A room whose own code lays its floor (a floor_hook, scripts/great_stair.gd, wing_library_balcony.gd) may reach past its
## grid: --auditbox=x0,z0,x1,z1 widens the map to it.
## Prints a map of the grid, the meshes walked through and how many cells of each, then `WALKAUDIT n` (the X count).
##   godot --headless --path . res://scenes/wings/<room>.tscn -- --walkaudit [--auditlevel=0] [--auditr=0.18]

var room: Node
const SKIP_NAMES := ["Residents", "WalkWith", "Extras", "Passages"]

func _ready() -> void:
	room = get_parent()
	for i in 240:      # the room's own scripts finish (a glimpse below clears its pieces when its model is in)
		await get_tree().process_frame
	var r := 0.18
	var lv := 0
	for a in Slot.args(self):
		if a.begins_with("--auditr="):
			r = float(a.trim_prefix("--auditr="))
		if a.begins_with("--auditlevel="):
			lv = int(a.trim_prefix("--auditlevel="))
	var space: PhysicsDirectSpaceState3D = room.get_world_3d().direct_space_state
	var bodies := {}
	var skip: Array = []
	for n in SKIP_NAMES:
		var s = room.get_node_or_null(n)
		if s != null:
			skip.append(s)
	if room.player != null:
		skip.append(room.player)
	var count := 0
	for m in room.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var under := false
		for s in skip:
			if s.is_ancestor_of(mi):
				under = true
				break
		if under:
			continue
		var faces := mi.mesh.get_faces()
		if faces.is_empty():
			continue
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		var xf := mi.global_transform
		var w := PackedVector3Array()
		w.resize(faces.size())
		for i in faces.size():
			w[i] = xf * faces[i]
		sh.set_faces(w)
		cs.shape = sh
		body.add_child(cs)
		body.collision_layer = 1 << 19
		add_child(body)
		bodies[body.get_rid()] = _path(mi)
		count += 1
	# the books on their shelves are one MultiMesh each: inside their cases, not tested
	await get_tree().physics_frame
	await get_tree().physics_frame
	var g: Dictionary = room.data.grid
	var cap := CapsuleShape3D.new()
	cap.radius = r
	cap.height = 1.55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1 << 19
	q.collide_with_areas = false
	var me = room.player
	var hits := {}
	var xs := 0
	var os := 0
	var rows: Array = []
	var box := Rect2(float(g.x0), float(g.z0), int(g.nx) * float(g.cell), int(g.nz) * float(g.cell))
	for a in Slot.args(self):
		if a.begins_with("--auditbox="):
			var v := a.trim_prefix("--auditbox=").split_floats(",")
			box = Rect2(v[0], v[1], v[2] - v[0], v[3] - v[1])
	var nx := int(box.size.x / g.cell) + 1
	var nz := int(box.size.y / g.cell) + 1
	var heights := {}
	for j in nz:
		var row := ""
		for i in nx:
			var x: float = box.position.x + i * g.cell
			var z: float = box.position.y + j * g.cell
			var open: bool = me.cell(x, z, lv)
			# a floor that passes over itself (a spiral stair) has several floors at one spot: every one is tested
			var ys: Array = [me.height(Vector2(x, z))]      # the room's floor there (a hook's stair, past where you may walk too)
			var hook = room.get_meta("floor_hook") if room.has_meta("floor_hook") else null
			if open and hook != null and hook.has_method("floors_at"):
				ys = hook.floors_at(Vector2(x, z))
			var res: Array = []
			var y: float = ys[0]
			for yy: float in ys:
				# on a stair the step above stands at your shins: there the body is tested from the knee up
				var foot := 0.12 if absf(yy - float(g.levels[lv].y)) < 0.01 else 0.45
				cap.height = 1.67 - foot
				q.transform = Transform3D(Basis.IDENTITY, Vector3(x, yy + foot + cap.height / 2.0, z))
				res = space.intersect_shape(q, 8)
				if not res.is_empty():
					y = yy
					break
			if open:
				if res.is_empty():
					row += "."
				else:
					row += "X"
					xs += 1
					for h in res:
						var nm: String = bodies.get(h.rid, "?")
						hits[nm] = hits.get(nm, 0) + 1
						if hits[nm] <= 3:
							print("WALKAUDIT at %.2f,%.2f floor %.2f: %s" % [x, z, y, nm])
			else:
				var edge := false
				for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					if me.cell(x + d.x * g.cell, z + d.y * g.cell, lv):
						edge = true
				if not edge:
					row += " " if res.is_empty() else "#"
				else:
					cap.radius = r + 0.08      # is there anything at all within reach of the cell where you stop
					var thin: Array = space.intersect_shape(q, 1)
					cap.radius = r
					if thin.is_empty():
						row += "o"
						os += 1
					else:
						row += "#"
		rows.append(row)
	print("WALKAUDIT map (x across, %.2f m a cell, z down; . walk  X walk-through  # wall  o invisible wall), %d meshes" % [g.cell, count])
	for j in rows.size():
		print("%5.2f %s" % [box.position.y + j * g.cell, rows[j]])
	var names := hits.keys()
	names.sort_custom(func(a, b): return hits[a] > hits[b])
	for nm in names:
		print("WALKAUDIT through %4d  %s" % [hits[nm], nm])
	print("WALKAUDIT invisible-wall cells %d" % os)
	print("WALKAUDIT %d" % xs)
	Slot.finish(self, 0 if xs == 0 else 1)

func _path(n: Node) -> String:
	var out := str(n.name)
	var p := n.get_parent()
	for k in 3:
		if p == null or p == room:
			break
		out = str(p.name) + "/" + out
		p = p.get_parent()
	return out
