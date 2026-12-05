extends Node
## Elenwë's Room's own touches (web/elenwes-room/room.js). The web room points at plain invisible boxes for the window
## seat and the gift shelf (A.proxy); the export keeps them as white slabs, so they are hidden and kept only for aiming.

var room: Node3D

func setup(r: Node3D) -> void:
	room = r
	for ix in room.data.ix:
		var label := str(ix.label)
		if label == "look at the window seat":
			for n in ix.get("nodes", []):
				_aim_only(room.nodes.get(n))
		elif label == "look at the gift shelf":
			for n in ix.get("nodes", []):
				var m = room.nodes.get(n)
				if m is MeshInstance3D and m.mesh != null and _is_proxy(m.mesh.get_aabb().size):
					_aim_only(m)

## the gift shelf's box is 0.2 x 0.3 x 2.0 m
func _is_proxy(s: Vector3) -> bool:
	return absf(s.x - 0.2) < 0.01 and absf(s.y - 0.3) < 0.01 and absf(s.z - 2.0) < 0.01

func _aim_only(n) -> void:
	if n is MeshInstance3D:
		n.visible = false
		n.set_meta("aim_hidden", true)
