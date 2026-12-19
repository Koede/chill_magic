extends Node
## the keys of Quests.prompt: 1 takes the errand up, 2 leaves it for another day; the prompt also goes by itself after a while

const Q := preload("res://scripts/quests.gd")

var quest_id := ""
var room: Node
var life := 20.0

func _process(dt: float) -> void:
	life -= dt
	if life <= 0.0:
		Q.close_prompt()

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_1, KEY_2]:
		if e.physical_keycode == KEY_1:
			Q.start(room, quest_id)
			var q: Dictionary = Q.quest(quest_id)
			if room.has_method("speak_line"):
				room.speak_line(q.giver_name, q.accepted)
		Q.close_prompt()
		get_viewport().set_input_as_handled()
