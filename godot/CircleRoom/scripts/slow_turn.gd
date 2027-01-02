extends Node3D
## Turns round its own upright by `rate` radians a second: a globe left to itself.

var rate := 0.25

func _process(dt: float) -> void:
	rotate_object_local(Vector3.UP, rate * dt)
