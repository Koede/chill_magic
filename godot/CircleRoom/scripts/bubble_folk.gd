extends "res://scripts/circle_walk.gd"
## The girls' walking with the blockout kitchen room added (-- --bubble): a larger grid that takes in the stair and the
## new room. Juniper's home is wherever her kneeling figure is, which moved up with the tea table; her strolls keep to
## the new room most of the time, and Elenwë climbs up now and then.

const B := preload("res://scripts/bubble_kitchen.gd")
const WIDE := 72
const DEEP := 76

var told = null      # a check says where the next stroll goes

func _build_grid() -> void:
	origin = Vector2(-3.1, -2.7)
	grid.region = Rect2i(0, 0, WIDE, DEEP)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = origin
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var was: bool = room.player.up
	room.player.up = false
	for x in WIDE:
		for y in DEEP:
			var p := origin + Vector2(x, y) * CELL
			grid.set_point_solid(Vector2i(x, y), room.player.collide(p).distance_to(p) > 0.015)
	room.player.up = was

func _free_cell(p: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near := 1e9
	for x in WIDE:
		for y in DEEP:
			if grid.is_point_solid(Vector2i(x, y)):
				continue
			var d := p.distance_squared_to(origin + Vector2(x, y) * CELL)
			if d < near:
				near = d
				best = Vector2i(x, y)
	return best

func _route(from: Vector2, to: Vector2, keep_clear = null, berth := 0.7) -> Array:
	_build_grid()
	if keep_clear != null:
		for x in WIDE:
			for y in DEEP:
				if (origin + Vector2(x, y) * CELL).distance_to(keep_clear) < berth:
					grid.set_point_solid(Vector2i(x, y), true)
	return Array(grid.get_point_path(_free_cell(from), _free_cell(to), true))

func _set_off(f: Dictionary, from: Vector2, to: Vector2, mode: String) -> void:
	if mode == "strolling":
		if told != null:
			to = told
		elif randf() < (0.8 if f == figures.juniper else 0.35):
			to = B.flat2(B.mid() + B.dir(randf_range(90.0, 340.0)) * randf_range(1.0, 1.2))
	super._set_off(f, from, to, mode)
