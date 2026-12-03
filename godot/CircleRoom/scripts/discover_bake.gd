extends Node
## Finds the places in a room where small things can sit: flat tops at table and shelf height beside the floor you walk
## on, flat walls at eye height, and the floor's own edge. Run once per room after a new export:
##   godot --headless --path . res://scenes/wings/<room>.tscn -- --discoverbake        (or main.tscn for the circle room)
## It writes data/discover_spots/<room>.json; scripts/discover.gd places the room's discoveries on those places.

var room
var id := ""
var walk: Callable        # (x, z, level) -> true where you can stand
var levels := []          # floor heights, one per level
var x0 := 0.0
var z0 := 0.0
var x1 := 0.0
var z1 := 0.0
var step := 0.2
var space: PhysicsDirectSpaceState3D
var glass := {}           # collider rid -> true where the mesh is see-through (windows): nothing sits on glass

func setup(r, room_id: String) -> void:
	room = r
	id = room_id
	await get_tree().process_frame
	await get_tree().process_frame
	_colliders(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = room.get_world_3d().direct_space_state
	_floor()
	var out := {"surface": [], "wall": [], "floor": []}
	for lv in levels.size():
		_scan(lv, out)
	var avoid: Array = _avoid()
	out.surface = _thin(out.surface, 0.26, avoid)
	out.wall = _thin(out.wall, 0.6, avoid)
	out.floor = _thin(out.floor, 0.8, avoid)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/discover_spots"))
	var f := FileAccess.open("res://data/discover_spots/%s.json" % id, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("DISCOVERBAKE %s: %d surfaces, %d walls, %d floor" % [id, out.surface.size(), out.wall.size(), out.floor.size()])
	get_tree().quit()

func _colliders(n: Node) -> void:
	if n is MeshInstance3D and n.visible and n.mesh != null and n.is_visible_in_tree():
		var see_through := false
		for i in n.mesh.get_surface_count():
			var m = n.get_active_material(i)
			if m is BaseMaterial3D and (m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
				see_through = true
			elif m is ShaderMaterial:
				see_through = true
		if true:      # curtains and glass too: nothing should hide behind a curtain or sit inside a window
			var shape = n.mesh.create_trimesh_shape()
			if shape != null:
				var body := StaticBody3D.new()
				body.set_meta("glass", see_through)
				var cs := CollisionShape3D.new()
				cs.shape = shape
				body.add_child(cs)
				n.add_child(body)
	for c in n.get_children():
		if c is MeshInstance3D or c is Node3D:
			_colliders(c)

## the floor: a wing's saved grid, or the circle room's walker
func _floor() -> void:
	if room.get("data") != null and room.data.has("grid"):
		var g: Dictionary = room.data.grid
		x0 = g.x0
		z0 = g.z0
		x1 = g.x0 + g.cell * g.nx
		z1 = g.z0 + g.cell * g.nz
		step = maxf(0.1, float(g.cell))
		for l in g.levels:
			levels.append(float(l.y))
		walk = func(x: float, z: float, lv: int) -> bool: return room.player.cell(x, z, lv)
	else:
		var c: Array = room.data.centre
		var r: float = room.data.radius
		x0 = c[0] - r
		x1 = c[0] + r
		z0 = c[2] - r
		z1 = c[2] + r
		step = 0.1
		levels = [0.0]
		walk = func(x: float, z: float, _lv: int) -> bool: return room.player.clear_at(Vector2(x, z)) and absf(room.player.floor_at(Vector2(x, z))) < 0.05

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	return space.intersect_ray(q)

func _near_walk(x: float, z: float, lv: int, reach: float) -> Vector2:
	var best := Vector2.INF
	var bd := reach
	var n := int(ceil(reach / step))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := Vector2(x + i * step, z + j * step)
			var d := p.distance_to(Vector2(x, z))
			if d <= bd and walk.call(p.x, p.y, lv):
				bd = d
				best = p
	return best

func _scan(lv: int, out: Dictionary) -> void:
	var y: float = levels[lv]
	var x := x0
	while x < x1:
		var z := z0
		while z < z1:
			if walk.call(x, z, lv):
				_wall_from(Vector3(x, y, z), lv, out)
				# the floor's edge: a basket or a stack of books against whatever stops you, where the floor runs on at least
				# 1.2 m the other way (on a strip as narrow as a gallery's walk it would stand in your way)
				var edge := false
				for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					edge = edge or (not walk.call(x + d.x * step * 2, z + d.y * step * 2, lv) and walk.call(x - d.x * 1.2, z - d.y * 1.2, lv) and walk.call(x - d.x * 0.6, z - d.y * 0.6, lv))
				if edge:
					var h := _ray(Vector3(x, y + 0.5, z), Vector3(x, y - 0.3, z))
					if not h.is_empty() and absf(h.position.y - y) < 0.12 and _ray(Vector3(x, y + 0.03, z), Vector3(x, y + 0.6, z)).is_empty():
						out.floor.append([x, h.position.y, z, 0.0, lv])
			else:
				var w := _near_walk(x, z, lv, 0.85)
				if w != Vector2.INF:
					_top(Vector3(x, y, z), w, lv, out)
			z += step
		x += step

## a flat top at table or shelf height that you can reach from the floor at w
func _top(p: Vector3, w: Vector2, lv: int, out: Dictionary) -> void:
	var h := _ray(Vector3(p.x, p.y + 1.7, p.z), Vector3(p.x, p.y + 0.35, p.z))
	if h.is_empty() or h.normal.y < 0.92 or h.collider.get_meta("glass", false):
		return
	var top: float = h.position.y
	if top < p.y + 0.38 or top > p.y + 1.6:
		return
	# flat for a hand's width round about, and nothing just above
	for o in [Vector2(0.07, 0), Vector2(-0.07, 0), Vector2(0, 0.07), Vector2(0, -0.07)]:
		var k := _ray(Vector3(p.x + o.x, top + 0.3, p.z + o.y), Vector3(p.x + o.x, top - 0.05, p.z + o.y))
		if k.is_empty() or absf(k.position.y - top) > 0.012:
			return
	if not _ray(Vector3(p.x, top + 0.01, p.z), Vector3(p.x, top + 0.24, p.z)).is_empty():
		return
	var face := Vector2(w.x - p.x, w.y - p.z)
	out.surface.append([p.x, top, p.z, atan2(face.x, face.y), lv])

## a flat wall in front of the floor at p, at eye height
func _wall_from(p: Vector3, lv: int, out: Dictionary) -> void:
	for k in 8:
		var a := k * TAU / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		var eye := p + Vector3(0, 1.45, 0)
		var h := _ray(eye, eye + d * 0.8)
		if h.is_empty() or absf(h.normal.y) > 0.15 or h.collider.get_meta("glass", false):
			continue
		var n: Vector3 = h.normal
		var side := n.cross(Vector3.UP).normalized()
		var ok := true
		var dist: float = (h.position - eye).dot(-n)
		for o in [side * 0.17, -side * 0.17, Vector3(0, 0.13, 0), Vector3(0, -0.13, 0)]:
			var e2: Vector3 = eye + o
			var k2 := _ray(e2, e2 - n * 1.2)
			if k2.is_empty() or absf((k2.position - e2).dot(-n) - dist) > 0.025:
				ok = false
				break
		if ok:
			var at: Vector3 = h.position + n * 0.012
			out.wall.append([at.x, at.y, at.z, atan2(n.x, n.z), lv])

## the room's own things and doors: keep a little away from them so two prompts never fight
func _avoid() -> Array:
	var out := []
	if room.get("data") != null and room.data.has("ix"):
		for t in room.data.ix:
			if t.has("pos"):
				out.append(Vector3(t.pos[0], t.pos[1], t.pos[2]))
	# the circle room: everything on the walker's list (candles, seats, the stove, the shelf ...) and the folding furniture
	var hands = room.player.get("hands") if room.get("player") != null else null
	if hands != null:
		for t in hands.list:
			var p = t.pos.call()
			if p is Vector3 and p.y > -50.0 and not str(t.id).begins_with("disc_"):
				out.append(p)
	if room.get("data") != null and room.data.has("prompts"):
		for t in room.data.prompts:
			out.append(Vector3(t.pos[0], t.pos[1], t.pos[2]))
	return out

func _thin(list: Array, gap: float, avoid: Array) -> Array:
	var keep := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var order := range(list.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	for i in order:
		var s: Array = list[i]
		var p := Vector3(s[0], s[1], s[2])
		var ok := true
		for a in avoid:
			if p.distance_to(a) < (0.75 if id == "circle" else 0.45):
				ok = false
				break
		if ok:
			for k in keep:
				if p.distance_to(Vector3(k[0], k[1], k[2])) < gap:
					ok = false
					break
		if ok:
			keep.append([snappedf(s[0], 0.001), snappedf(s[1], 0.001), snappedf(s[2], 0.001), snappedf(s[3], 0.001), s[4]])
	return keep
