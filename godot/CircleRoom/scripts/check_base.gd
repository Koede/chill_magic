extends Node
## What every in-game self-check shares (FWI-74): PASS and FAIL lines, key presses, waiting, and the known gaps.
## A check extends this (extends "res://scripts/check_base.gd"), asserts with ok() or known() and ends with done().

var bad := 0
## Gaps that are tracked in Linear: name -> "FWI-nn why". A listed gap that is still there prints SKIP. One that has been
## mended but is still listed prints FAIL, so the list cannot go stale. A gap that is not listed prints FAIL.
var known_missing := {}

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

# `present` is whether the thing is there and works; known_missing says which absences are already tracked
func known(what: String, present: bool, note = "") -> void:
	if not known_missing.has(what):
		ok(what, present, note)
	elif present:
		ok(what, false, "works now but is still listed as missing (%s): take it off the list" % known_missing[what])
	else:
		skip(what, known_missing[what])

# something this check cannot judge here, or a gap on purpose: said, never counted as passed
func skip(what: String, why: String) -> void:
	print("SKIP " + what + "  " + why)

func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func tap(k: Key) -> void:
	press(k, true)
	await frames(3)
	press(k, false)
	await frames(3)

# the last line a check prints; the exit code is 1 if anything failed
func done(area: String) -> void:
	print("%s CHECK DONE, failures: %d" % [area, bad])
	Slot.finish(self, bad)

# ---------------------------------------------------------------- the room's real triangles
var cut := {}      # mesh -> its TriangleMesh

# every mesh in sight under a node, nobody's skin or hair: [mesh, its box in the world]
func solids(under_: Node) -> Array:
	var out := []
	for mi: MeshInstance3D in under_.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and not mi.mesh is QuadMesh and mi.skin == null and mi.is_visible_in_tree() and mi.get_world_3d() == under_.get_world_3d():      # not the view outside
			out.append([mi, mi.global_transform * mi.get_aabb()])
	return out

# where the line from a to b first meets one of them: {} for nowhere, else {at, name}
func crossed(list: Array, a: Vector3, b: Vector3) -> Dictionary:
	var best := {}
	for p in list:
		var mi: MeshInstance3D = p[0]
		if not is_instance_valid(mi) or not mi.is_visible_in_tree() or not (p[1] as AABB).grow(0.005).intersects_segment(a, b):
			continue
		var xf := mi.global_transform
		if absf(xf.basis.determinant()) < 1e-12:
			continue
		if not cut.has(mi.mesh):
			cut[mi.mesh] = mi.mesh.generate_triangle_mesh()
		var tri: TriangleMesh = cut[mi.mesh]
		if tri == null:
			continue
		var inv := xf.affine_inverse()
		var got := tri.intersect_segment(inv * a, inv * b)
		if not got.is_empty():
			var at: Vector3 = xf * (got.position as Vector3)
			if best.is_empty() or a.distance_to(at) < a.distance_to(best.at):
				best = {"at": at, "name": str(mi.name)}
	return best
