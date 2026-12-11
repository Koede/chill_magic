extends Node
## Dev tool: after the room is built, print every visible mesh (name, parent, world box) that is not under a node named
## by --skip=, so a piece seen in a picture can be found by where it is. --listmeshes --skip=MoonwellDress
func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var skip := ""
	for a in Slot.args(self):
		if a.begins_with("--skip="):
			skip = a.trim_prefix("--skip=")
	var room := get_parent()
	for m in room.find_children("*", "GeometryInstance3D", true, false):
		var g := m as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var p: Node = g
		var under := false
		while p != null and p != room:
			if skip != "" and str(p.name) == skip:
				under = true
			p = p.get_parent()
		if under:
			continue
		var bb: AABB = g.get_aabb() if g.has_method("get_aabb") else AABB()
		var xf := g.global_transform * bb
		print("MESH ", g.name, " | ", g.get_parent().name, " | ", xf.position.snapped(Vector3.ONE * 0.01), " size ", xf.size.snapped(Vector3.ONE * 0.01))
	get_tree().quit()
