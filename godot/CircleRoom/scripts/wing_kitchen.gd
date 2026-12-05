extends Node
## The Kitchen's own moving parts (web/kitchen/kitchen.js). Everything plays back from the export except the enchanted
## spoons: they wander the table on their own (recorded once, as sways), and when you tell them to rest they lie still
## where they are until you charm them again. A spoon is two centimetres wide and never still, so each carries a larger
## unseen shape to aim at.

var room: Node3D
var resting := {}      # node id -> its sway, kept aside while the spoons rest

func setup(r: Node3D) -> void:
	room = r
	hide_aim_boxes()
	var i := spoons_thing()
	if i < 0:
		return
	for n in room.data.named.get("spoons", []):
		if not room.nodes.has(n):
			continue
		var aim := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, 0.08, 0.32)
		aim.mesh = box
		aim.visible = false
		aim.set_meta("aim_hidden", true)
		aim.set_meta("sight_skip", true)
		room.nodes[n].add_child(aim)
		room.player.meshes[i].append(aim)

## The web game aims at plain invisible boxes: one across the arch to the dining hall and one on each bench seat. The
## export keeps them as white slabs, so they are hidden and kept only for aiming.
func hide_aim_boxes() -> void:
	for ix in room.data.ix:
		var label := str(ix.label)
		if label != "sit on the bench" and not label.contains("walk through to the dining hall"):
			continue
		var root := str(ix.get("root", ""))
		if not room.nodes.has(root):
			continue
		var n: Node = room.nodes[root]
		var stack: Array = [n]
		while not stack.is_empty():
			var c: Node = stack.pop_back()
			if c is MeshInstance3D:
				c.visible = false
				c.set_meta("aim_hidden", true)
			stack.append_array(c.get_children())

func spoons_thing() -> int:
	for i in room.data.ix.size():
		if str(room.data.ix[i].label).contains("spoons"):
			return i
	return -1

func used(i: int, step: Dictionary) -> void:
	var label := str(room.data.ix[i].label)
	if not label.contains("spoons"):
		return
	var rest := str(step.label).begins_with("tell the spoons to rest")
	for n in room.data.named.get("spoons", []):
		if rest and room.sways.has(n):
			resting[n] = room.sways[n]
			room.sways.erase(n)
		elif not rest and resting.has(n):
			room.sways[n] = resting[n]
			resting.erase(n)
