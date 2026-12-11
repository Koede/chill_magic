extends Node
## Runs before everything else each frame and puts back the bone poses scripts/pair_kiss.gd changed on the last one,
## so what it adds never piles up on a pose nobody rewrote.

var pair

func _init() -> void:
	process_priority = -100

func _process(_dt: float) -> void:
	if pair != null:
		pair.restore()
