extends Node
## Dev: godot --path . res://scenes/wings/<room>.tscn -- --npcwalklog [--secs=60] : prints where each resident is every 5 s, and quits.
@onready var room = get_parent()
func _ready() -> void:
	var secs := 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="):
			secs = int(a.trim_prefix("--secs="))
	var res = room.get_node_or_null("Residents")
	if Slot.has(self, "--talklog"):
		for id in res.people:
			for k in 5:
				print("TALKLOG %s #%d: %s" % [id, k + 1, res.talk(id)])
		get_tree().quit()
		return
	for i in range(secs / 5):
		await get_tree().create_timer(5.0).timeout
		var line := ""
		for id in res.people:
			var p: Vector3 = res.people[id].position
			line += "%s(%.1f,%.1f) " % [id, p.x, p.z]
		print("WALKLOG t=%d %s" % [(i + 1) * 5, line])
	get_tree().quit()
