extends Node
## Many small still pieces drawn as a few big ones (29 Dec 2026). The lived-in pass (room_polish.gd) makes a room's joinery
## a box at a time: the Deep Stacks are 1,300 boxes, 3,700 draws for a picture of 107 thousand triangles, and a graphics
## card minds the draws far more than the triangles. Once the room has settled, the pieces that share a material are joined
## into one mesh for each few metres of room, and drawn as that.
##
## The pieces themselves stay where they are, visible to every script (what you aim at, what the checks measure), but
## the renderer is told not to draw them (and not by putting them on no layer: a lamp near a mesh whose layers change keeps
## a dead link to it, and the game falls over when the two go). A piece that is hidden, moved, repainted or put on another layer afterwards leaves its big
## mesh, whose copy of it shrinks to nothing (the mesh is not made again: that would be felt). Only the game's own renderer joins pieces: the web one lights a big mesh with too
## few lamps. `--separate` leaves everything apart, to compare.

const CELL := 7.0          # metres: small enough that what is behind you is still left out
const LEAST := 3           # fewer than this are not worth joining
const PER_FRAME := 60      # pieces looked at again each frame
const BIG := 4000          # triangles: a piece this heavy is worth its own draw

var room: Node3D
var joined := 0            # pieces drawn as part of a bigger one
var made := 0              # the big ones
var _pieces := []          # [node, group key, its transform, material, overlay, layers, [first point, how many]]
var _groups := {}          # key -> {mesh, members (while joining), spans (each member's [first point, how many])}
var _look := 0
var _holders := {}         # what the pieces hang on: node -> [where it was, its pieces]; one that moves takes them all with it at once

func setup(r: Node3D) -> void:
	room = r
	name = "FewerDraws"
	if Slot.has(self, "--separate") or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		set_process(false)
		return
	set_process(false)
	await get_tree().create_timer(0.4).timeout      # the room's scripts have put things in their places
	if not is_inside_tree():
		return
	var first := {}
	for n in _candidates():
		first[n] = [n.global_transform, n.mesh]
	await get_tree().create_timer(0.25).timeout      # what moved in between is alive, and stays apart
	if not is_inside_tree():
		return
	_join(first)
	set_process(not _pieces.is_empty())

func _candidates() -> Array:
	var out := []
	var alive := {}
	for m in room.get("moving_nodes") if room.get("moving_nodes") is Array else []:
		alive[m] = true
	for n: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if n.mesh is PrimitiveMesh and n.get_script() == null and n.get_child_count() == 0 and n.is_visible_in_tree() and not alive.has(n) \
				and n.transparency == 0.0 and n.visibility_range_end == 0.0 and n.global_basis.determinant() > 0.0 and _plain(_paint(n)):
			out.append(n)
	return out

func _paint(n: MeshInstance3D) -> Material:
	if n.material_override != null:
		return n.material_override
	var m := n.get_surface_override_material(0) if n.get_surface_override_material_count() > 0 else null
	return m if m != null else (n.mesh as PrimitiveMesh).material

## a painted surface that looks the same whichever mesh it is on
func _plain(m: Material) -> bool:
	if not m is StandardMaterial3D:
		return false
	var s := m as StandardMaterial3D
	var textured := s.albedo_texture != null or s.normal_enabled or s.roughness_texture != null
	return s.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and s.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and s.next_pass == null \
		and (not textured or (s.uv1_triplanar and s.uv1_world_triplanar))

func _key(n: MeshInstance3D) -> String:
	var c := n.global_transform * n.get_aabb().get_center()
	return "%d|%d|%d|%d|%d|%d|%d" % [_paint(n).get_instance_id(), n.cast_shadow, n.layers, n.gi_mode,
		n.material_overlay.get_instance_id() if n.material_overlay != null else 0, floori(c.x / CELL), floori(c.z / CELL)] + "|%d" % floori(c.y / CELL)

func _join(first: Dictionary) -> void:
	for n in first:
		if not is_instance_valid(n) or not n.is_visible_in_tree() or n.global_transform != first[n][0] or n.mesh != first[n][1]:
			continue
		var k := _key(n)
		if not _groups.has(k):
			_groups[k] = {"mesh": null, "members": [], "spans": []}
		_groups[k].members.append(n)
	for k in _groups.keys():
		if _groups[k].members.size() < LEAST:
			_groups.erase(k)
			continue
		var on := []
		for n: MeshInstance3D in _groups[k].members:
			on.append(n.layers)
		_make(k)
		for i in on.size():
			var n: MeshInstance3D = _groups[k].members[i]
			var p := [n, k, n.global_transform, _paint(n), n.material_overlay, on[i], _groups[k].spans[i]]
			_pieces.append(p)
			n.visibility_changed.connect(_shown_or_hidden.bind(p))
			var holder := n.get_parent() as Node3D
			if holder != null and holder != room and holder.get_parent() != room:
				if not _holders.has(holder):
					_holders[holder] = [holder.global_transform, []]
				_holders[holder][1].append(p)
		_groups[k].members.clear()
	joined = _pieces.size()
	made = _groups.size()
	print("fewer draws: %d pieces drawn as %d" % [joined, made])

func _make(k: String) -> void:
	var g: Dictionary = _groups[k]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var index := PackedInt32Array()
	var like: MeshInstance3D = g.members[0]
	var overlay := like.material_overlay
	var layers := like.layers
	var home := room.global_transform.affine_inverse()
	for n: MeshInstance3D in g.members:
		var a := _arrays(n.mesh)
		var x := home * n.global_transform
		var at := verts.size()
		g.spans.append([at, a[Mesh.ARRAY_VERTEX].size()])
		verts.append_array(x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		var turn := Transform3D(x.basis.inverse().transposed(), Vector3.ZERO)
		norms.append_array(turn * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		for i in a[Mesh.ARRAY_INDEX]:
			index.append(at + i)
		_draw(n, false)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "joined"
	mi.mesh = mesh
	mi.transform = room.global_transform
	mi.material_override = _paint(like)
	mi.material_overlay = overlay
	mi.cast_shadow = like.cast_shadow
	mi.gi_mode = like.gi_mode
	mi.layers = layers
	mi.set_meta("joined", true)
	add_child(mi)
	g.mesh = mesh

## a round piece's own points; a ball or a rod no finer than its size can show (Godot's own default is 4,000 triangles for a
## doorknob), since a joined mesh is drawn whole
var _round := {}
func _arrays(m: PrimitiveMesh) -> Array:
	if not (m is SphereMesh or m is CylinderMesh):
		return m.get_mesh_arrays()
	var k := [m.radius, m.height, m.radial_segments, m.rings, m.is_hemisphere] if m is SphereMesh else [m.top_radius, m.bottom_radius, m.height, m.radial_segments, m.cap_top, m.cap_bottom]
	if _round.has(k):
		return _round[k]
	var c := m.duplicate() as PrimitiveMesh
	if c is SphereMesh:
		c.radial_segments = mini(c.radial_segments, clampi(int(c.radius * 170.0), 10, 48))
		c.rings = mini(c.rings, clampi(int(c.radius * 90.0), 6, 24))
	else:
		c.radial_segments = mini(c.radial_segments, clampi(int(maxf(c.top_radius, c.bottom_radius) * 200.0), 8, 48))
		c.rings = 0
	_round[k] = c.get_mesh_arrays()
	return _round[k]

func _process(_dt: float) -> void:
	for h in _holders.keys():
		if not is_instance_valid(h) or h.global_transform != _holders[h][0]:
			for p in _holders[h][1]:
				_leave(p)
			_holders.erase(h)
	for i in mini(PER_FRAME, _pieces.size()):
		_look = (_look + 1) % _pieces.size()
		var p: Array = _pieces[_look]
		var n = p[0]
		if is_instance_valid(n) and n.layers == p[5] and n.global_transform == p[2] and _paint(n) == p[3] and n.material_overlay == p[4]:
			continue
		_leave(p)
		if _pieces.is_empty():
			break

## (at once: what you pick up is gone from the shelf the moment it is in your hand)
func _shown_or_hidden(p: Array) -> void:
	if not room.is_visible_in_tree() or p[1] == "":
		return
	if p[0].is_visible_in_tree():
		_draw(p[0], false)      # (the whole room was put away and is back)
	else:
		_leave(p)

## a piece that has changed is drawn by itself again
func _leave(p: Array) -> void:
	if p[1] == "":
		return
	var span: Array = p[6]
	var nowhere := PackedByteArray()
	nowhere.resize(span[1] * 12)      # (its points all at the room's middle: three floats each, and nothing to draw)
	_groups[p[1]].mesh.surface_update_vertex_region(0, span[0] * 12, nowhere)
	p[1] = ""
	_pieces.erase(p)
	if is_instance_valid(p[0]):
		_draw(p[0], p[0].is_visible_in_tree())

## whether the renderer draws this piece; the piece itself still says it is visible
func _draw(n: MeshInstance3D, on: bool) -> void:
	RenderingServer.instance_set_visible(n.get_instance(), on)
	if on or not n.is_visible_in_tree():
		n.remove_meta("joined_up")
	else:
		n.set_meta("joined_up", true)
