extends "res://scripts/style_kit.gd"
func shape() -> void:
	var back := room.global_transform.affine_inverse()
	print("SS ", room.id, " W=", W, " D=", D, " H=", H, " o=", o, " court=", court)
	for k in room.nodes:
		var n = room.nodes[k]
		if n is MeshInstance3D and n.mesh != null:
			var b: AABB = (back * n.global_transform) * n.get_aabb()
			print("SSN ", k, " ", b.position.snapped(Vector3.ONE*0.01), " ", b.size.snapped(Vector3.ONE*0.01))
	for d in doors():
		print("SSD ", d)
	for w in ["n","s","w","e"]:
		print("SSR ", w, " ", wall_runs(w))
