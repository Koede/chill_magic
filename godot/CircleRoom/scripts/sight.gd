extends RefCounted
## What your eye can see, and how near it is to a surface: one triangle mesh of a room's still, solid pieces, gathered once
## the room is whole. Prompts offer only things on screen with nothing solid in between (FWI-77), and the walker keeps your
## eye out of walls, piers and bookcases (FWI-273).
##
## Left out: whatever moves (folding furniture, the ladder, doors, the people), small things (candles, cups, books), the
## glowing shader surfaces (windows, flames), and anything far outside the room.

const SMALL := 0.15        # metres: a piece no bigger than this hides nothing worth hiding a prompt for
const SCREEN := 0.78       # how far out from the middle of the view a thing may be (1.0 = the edge)
const CLEAR := 0.2         # metres: how near your eye may come to a wall or a piece of furniture

var tri: TriangleMesh
var faces := 0

## `skip`: nodes whose whole branch is left out. `keep`: only pieces whose middle is within `reach` of `centre`.
static func gather(roots: Array, skip: Array, centre: Vector3, reach: float):
	var s = load("res://scripts/sight.gd").new()
	var all := PackedVector3Array()
	var leave := {}
	for n in skip:
		if n != null:
			leave[n] = true
	var stack: Array = roots.filter(func(r): return r != null)
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if leave.has(n) or n.has_meta("sight_skip"):
			continue
		if n is Node3D and not (n as Node3D).visible:
			continue
		stack.append_array(n.get_children())
		if not n is MeshInstance3D:
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if _glows(mi) or (mi.transparency > 0.01):
			continue
		var box := mi.global_transform * mi.mesh.get_aabb()
		if box.size[box.get_longest_axis_index()] <= SMALL:
			continue
		if box.get_center().distance_to(centre) > reach:
			continue
		var f := mi.mesh.get_faces()
		var x := mi.global_transform
		for i in f.size():
			f[i] = x * f[i]
		all.append_array(f)
	s.faces = all.size() / 3
	if s.faces > 0:
		s.tri = TriangleMesh.new()
		s.tri.create_from_faces(all)
	return s

static func _glows(mi: MeshInstance3D) -> bool:
	for i in mi.mesh.get_surface_count():
		var m: Material = mi.get_surface_override_material(i)
		if m == null:
			m = mi.mesh.surface_get_material(i)
		if m is ShaderMaterial:
			return true
		if m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
	return false

## is `p` on screen, near enough the middle, with nothing solid between your eye and it? A thing's own body is allowed
## `own` metres in front of its point (the bed's quilt, a bookcase's shelves).
func sees(cam: Camera3D, p: Vector3, own := 0.3) -> bool:
	if not on_screen(cam, p):
		return false
	return clear_line(cam.global_position, p, own)

static func on_screen(cam: Camera3D, p: Vector3) -> bool:
	if cam.is_position_behind(p):
		return false
	var size := cam.get_viewport().get_visible_rect().size
	if size.x < 1.0 or size.y < 1.0:
		return true
	var s := cam.unproject_position(p) / size * 2.0 - Vector2.ONE
	return absf(s.x) <= SCREEN and absf(s.y) <= SCREEN

func clear_line(from: Vector3, p: Vector3, own := 0.3) -> bool:
	if tri == null:
		return true
	var d := from.distance_to(p)
	var stop := d - maxf(own, d * 0.12)
	if stop <= 0.05:
		return true
	var hit := tri.intersect_segment(from, from + (p - from) / d * stop)
	return hit.is_empty()

## the nearest surface round your eye, in 16 directions and five slopes (down 60 to up 60 degrees), so a rail, a mantel
## or a bookcase edge just above or below your eyes counts: [distance, the way to it, level]
const SLOPES := [-1.05, -0.52, 0.0, 0.52, 1.05]
func nearest(eye: Vector3, within := 1.0) -> Array:
	var best := [INF, Vector3.ZERO]
	if tri == null:
		return best
	for i in 16:
		var a := TAU * i / 16.0
		for sl in SLOPES:
			var dir := Vector3(cos(a) * cos(sl), sin(sl), sin(a) * cos(sl))
			var hit := tri.intersect_segment(eye, eye + dir * within)
			if hit.is_empty():
				continue
			var d := eye.distance_to(hit.position)
			if d < best[0]:
				best = [d, Vector3(dir.x, 0.0, dir.z).normalized(), dir]
	return best

## a step from `was` to `to` (eye points): does it go through a surface, or end nearer one than CLEAR?
## Returns where the eye may go: `to`, or `to` slid back out of the surface, or `was` if neither works.
func step(was: Vector3, to: Vector3) -> Vector3:
	if tri == null or was.distance_to(to) < 0.00001:
		return to
	var along := to - was
	if not tri.intersect_segment(was, to + along.normalized() * 0.05).is_empty():
		return was
	var before: float = nearest(was, CLEAR * 2.0)[0]
	var n := nearest(to, CLEAR * 2.0)
	if n[0] >= CLEAR or n[0] >= before:
		return to      # clear, or no nearer than you already were (so you can always walk back out)
	var slid: Vector3 = to - n[1] * (CLEAR - n[0])
	var m := nearest(slid, CLEAR * 2.0)
	if (m[0] >= CLEAR - 0.01 or m[0] >= before) and tri.intersect_segment(was, slid).is_empty():
		return slid
	return was
