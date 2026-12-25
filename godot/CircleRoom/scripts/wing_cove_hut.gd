extends "res://scripts/shell_props.gd"
## The Cove Hut's furniture, made as it is made (12 Dec 2026). The crooked timber walls and ceiling are the style's
## (style_kit.gd); in the room stood the polish layer's boxes: four panelled cubes for the crab pots, a stack of iron
## cylinders for the stove, a box bunk, a slab table on posts, a pole and four flat discs for the net. Now: square creels
## of tarred laths and netting with their funnel necks, a little cast-iron cookstove (its fire shows through the grille and
## lights the floor) with the kettle on it, a plank bunk with a mattress and a wool blanket, a scrubbed table and two
## stools, a net hung in swags with cork floats that stirs in the draught as the old one did. Tops keep the heights things
## are left on. `--nocovedress` shows the old room.

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nocovedress"):
		return
	cfg = {"L": 4.5, "W": 4.0, "H": 2.8, "seed": 83, "lamp_scale": 1.2, "fill": 1.15,
		"kill": [[3.4, -0.01, 0.3, 4.2, 2.85, 1.1],      # the stove and its flue
			[1.45, -0.01, 2.35, 2.95, 0.81, 3.25],      # the table (not the things on it)
			[1.2, -0.01, 2.65, 1.6, 0.46, 3.05], [2.8, -0.01, 2.65, 3.2, 0.46, 3.05],      # the stools
			[3.25, -0.01, 2.45, 4.5, 0.96, 3.96],      # the bunk (not the cushion, the blanket's rug stays hidden)
			[0.0, -0.01, 0.0, 1.5, 0.92, 1.7],      # the crab pots
			[0.0, 1.9, 1.7, 0.2, 2.5, 3.9]],      # the net and its floats
		"kill_names": ["net_"]}
	build_props_only(r)
	prop_materials()
	_stone_walls()      # plain cream plaster was all the wall there was
	cookstove(Vector3(3.8, 0.0, 0.66), 0.62, 0.48, 0.91, 2.8)
	block_rect(3.8, 0.7, 0.75, 0.7)
	table(spot(2.2, 2.4), 1.4, 0.8, 0.8, pine_m, 1)
	stool(spot(1.3, 2.85), 0.45, 0.16, pine_m)
	stool(spot(3.1, 2.85), 0.45, 0.16, pine_m)
	bunk(Transform3D(Basis(Vector3.UP, PI), Vector3(3.9, 0.0, 3.92)), 1.1, 1.42, 0.62, Color("b0604c"))
	block_rect(3.9, 3.2, 1.2, 1.45)
	creel(Vector3(0.6, 0.0, 0.6), 0.55, 0.45, deg_to_rad(5))
	creel(Vector3(1.2, 0.0, 0.65), 0.55, 0.45, deg_to_rad(-8))
	creel(Vector3(0.65, 0.0, 1.3), 0.55, 0.45, deg_to_rad(12))
	creel(Vector3(0.9, 0.45, 0.9), 0.55, 0.45, deg_to_rad(30))
	for at in [Vector3(0.62, 0.45, 0.62), Vector3(1.18, 0.45, 0.66), Vector3(0.66, 0.9, 0.66), Vector3(0.64, 1.35, 0.64), Vector3(0.68, 1.8, 0.6)]:
		creel(at, 0.55, 0.45, deg_to_rad(int(at.y * 97.0 + at.x * 41.0) % 24 - 12))      # "stacked to the rafters"
	var net := own_node("cove_net", func(): hung_net("w", u_of("w", 3.8), u_of("w", 1.8), 2.45, 1.05, 0.06))
	join_mover(net, "net_")
	finish_props()

## rough harbour stone, limewashed long ago
func _stone_walls() -> void:
	var m := Kit.pbr("rustic_stone_wall", Color("d6d4c6"), 1.2, 1.5, 0.0, 0.95).duplicate() as StandardMaterial3D
	m.uv1_world_triplanar = true
	for n in room.find_children("n_wall*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = m
