extends "res://scripts/shell_props.gd"
## The Headmaster's Office, made as it is made (12 Dec 2026). The generated room was a box with a glowing card for each
## window and the polish layer's boxes for furniture: a slab desk, a box sofa, a cylinder for a tea table, a box bookcase,
## a pole for the owl's perch, a glowing cylinder for the jar of sea-glass. Now:
##   shell     warm limewash over oak panelling to a metre, scrubbed boards, three oak beams, real windows through the wall
##             (the sea in the east one), deep stone sills for what gets left on them
##   desk      a massive pedestal desk: eight drawers, a kneehole, a tooled green leather top (the letter, the ink, the
##             spectacles and the compass on it where they were); a chair to it
##   sofa      a deep velvet sofa with rolled arms and its cushions; the round tea table in front of it
##   and       a bookcase of books, a banjo barometer, the orrery on its own pillar table, a perch for the owl, a cabinet with a
##             real glass jar of sea-glass marbles, a lit brass lamp
## Moved: the rocking chair stood in the doorway from the Entrance Hall, so it sits by the sea window now; the mirror hung
## in front of the south window and the east picture across the east one, so both hang on clear wall. `--noheadmasterdress`
## shows the old room.

func setup(r: Node3D) -> void:
	if Slot.has(self, "--noheadmasterdress"):
		return
	cfg = {"L": 6.0, "W": 5.2, "H": 3.8, "plaster": Color("b6a488"), "ceiling": Color("bcae94"), "dado": "panel", "dado_top": 1.0, "dado_tint": Color("8a6c52"),
		"floor": "boards", "floor_tint": Color("b89c7c"), "beams": [["z", 1.8], ["z", 3.6], ["z", 5.4]], "day": 1.8, "lamp_scale": 0.85, "fill": 0.7,
		"lamp_colour": Color(1.0, 0.85, 0.68), "seed": 61, "trim": false, "sea": 1.0, "sill_out": 0.18,
		"holes": {"w": [[1.64, 3.56, 0.0, 2.86, false]], "s": [[4.16, 5.98, 0.0, 2.86, false], [2.2, 3.8, 1.2, 2.6, true]], "e": [[1.4, 3.8, 1.2, 2.6, true]]},
		"kill": [[2.35, 0.0, 0.9, 4.85, 0.8, 2.1],      # the desk (not the letter, ink, lamp and the rest on it)
			[3.3, 0.0, 0.3, 3.9, 1.0, 0.9],      # the chair
			[3.4, 0.0, 3.9, 5.35, 0.95, 4.85],      # the sofa and its bolster (not its cushions)
			[2.55, 0.0, 3.35, 3.45, 0.56, 4.25],      # the tea table
			[0.0, 0.0, 4.05, 0.5, 2.35, 5.05],      # the bookcase
			[0.15, 1.15, 3.2, 0.3, 2.05, 3.6],      # the barometer (over the door's stone)
			[0.68, 0.0, 0.88, 1.32, 0.76, 1.52],      # the orrery's table (not the orrery)
			[5.05, 0.0, 0.55, 5.6, 1.42, 1.05],      # the perch
			[5.1, 0.0, 4.15, 5.6, 0.97, 4.65],      # the cabinet and the glowing jar
			[2.1, 1.1, 5.0, 3.9, 2.7, 5.2], [5.8, 1.1, 1.3, 6.0, 2.7, 3.9],      # the bars on the old window cards
			[1.1, 2.05, 0.4, 1.3, 2.25, 0.6], [5.1, 2.05, 4.7, 5.3, 2.25, 4.9], [1.1, 2.05, 4.5, 1.3, 2.25, 4.7],      # sconce cups with no sconce
			[1.05, 2.0, -0.05, 1.3, 2.4, 0.1], [1.05, 2.0, 5.1, 1.3, 2.4, 5.25], [5.05, 2.0, 5.1, 5.3, 2.4, 5.25]]}      # and their black iron plates (the lamps hang on chains)
	build_shell(r)
	prop_materials()
	var yew := Kit.pbr("oak", Color("9a6a48"), 0.6, 1.0, 0.0, 0.5)      # yew: warm, figured, waxed
	upright[yew] = Kit.pbr("oak_upright", Color("9a6a48"), 0.6, 1.0, 0.0, 0.5)
	pedestal_desk(spot(3.6, 2.05, PI), 2.4, 1.1, 0.8, yew)
	chair(spot(3.6, 0.36, 0.0), yew, Color("3a5a40"))
	block_rect(3.6, 1.5, 2.5, 1.2)
	sofa(spot(4.25, 4.85, PI), 1.7, 0.82, 0.52, Color("5a3a52"), 2, 0.95)
	block_rect(4.25, 4.45, 1.75, 0.85)
	round_table(spot(3.0, 3.8), 0.42, 0.55, yew)
	block_rect(3.0, 3.8, 0.8, 0.8)
	round_table(spot(1.0, 1.2), 0.28, 0.75, oak_dark)
	_bookcase()
	_barometer(on_wall("n", 0.62, 0.0))
	perch(spot(5.3, 0.8), 1.385, yew)
	block_rect(5.3, 0.8, 0.45, 0.45)
	var cab := on_wall("e", 4.4, 0.0)
	drawers(cab, 0.5, 0.72, 0.8, 3, 1, yew)
	block_rect(5.62, 4.4, 0.75, 0.55)
	marble_jar(Vector3(5.42, 0.8, 4.4))
	table_lamp(Vector3(5.42, 0.8, 4.62), 0.5, 3.5)
	# the polish layer's models that stood in the way
	move_prop(Vector3(1.0, 0.0, 3.0), Vector3(4.95, 0.0, 2.9), 90)      # the rocking chair, out of the Entrance Hall door, to the sea window
	block_rect(4.95, 2.9, 0.75, 0.6)      # you walk round it, not through it
	move_prop(Vector3(3.0, 1.6, 5.16), Vector3(0.04, 1.62, 0.95), 90)      # the mirror, off the south window, over the orrery
	move_prop(Vector3(5.96, 1.8, 3.9), Vector3(5.96, 1.8, 4.6), -90)      # the picture, off the east window
	move_prop(Vector3(3.82, 0.52, 4.5), Vector3(3.86, 0.52, 4.45), 195)      # the cushions, into the sofa's corners
	move_prop(Vector3(4.98, 0.52, 4.5), Vector3(4.64, 0.52, 4.45), 165)
	for i in room.data.ix.size():      # the barometer's look, where it hangs now
		if str(room.data.ix[i].label) == "look at the barometer":
			room.data.ix[i].pos = [0.62, 1.55, 0.25]
	finish_shell()

## the bookcase on the west wall, beside the door to the Bell Gallery but clear of it
func _bookcase() -> void:
	var xf := on_wall("w", u_of("w", 4.27), 0.075)
	var tops: Array = bookcase(xf, 0.84, 0.36, 2.3, 6, oak_dark)
	for i in tops.size():
		books(xf, -0.39, 0.39, tops[i], 0.34, 70 + i, minf(0.3, 2.3 / 6.0 - 0.06), 0.24)
	block_rect(0.3, 4.27, 0.5, 0.9)

## a banjo barometer: a mahogany case, a silvered dial with its hand, a thermometer above, a hygrometer and a level below
func _barometer(xf: Transform3D) -> void:
	var case_m := Kit.pbr("oak", Color("6a3a28"), 0.3, 1.0, 0.0, 0.4)
	var y0 := 1.12
	oturn(case_m, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.155, 0.02), Vector2(0.15, 0.035), Vector2(0.0, 0.035)]), Vector3(0.0, y0 + 0.2, 0.0), 32, Basis(Vector3(1, 0, 0), PI / 2.0))
	ospan(case_m, xf, Vector3(-0.045, y0 + 0.33, 0.0), Vector3(0.045, y0 + 0.82, 0.03), 0.01)      # the neck
	oturn(case_m, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.062, 0.03), Vector2(0.0, 0.03)]), Vector3(0.0, y0 + 0.86, 0.0), 20, Basis(Vector3(1, 0, 0), PI / 2.0))
	ospan(case_m, xf, Vector3(-0.012, y0 + 0.92, 0.0), Vector3(0.012, y0 + 1.0, 0.03), 0.004)      # the finial
	var dial := Kit.flat(Color("e8e4d8"), 0.3, 0.4)
	oturn(dial, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.0, 0.002)]), Vector3(0.0, y0 + 0.2, 0.036), 32, Basis(Vector3(1, 0, 0), PI / 2.0))
	ring(brass, xf * Vector3(0.0, y0 + 0.2, 0.038), 0.123, 0.006, xf.basis * Basis(Vector3(1, 0, 0), PI / 2.0), 32)
	for k in 28:      # the scale's ticks round the top of the dial
		var a := lerpf(-2.3, 2.3, k / 27.0)
		var c := Vector3(sin(a) * 0.1, y0 + 0.2 + cos(a) * 0.1, 0.039)
		obox(iron, xf, c, Vector3(0.002, 0.012 if k % 3 == 0 else 0.007, 0.001), 0.0)
	obeam(iron, xf, Vector3(0.0, y0 + 0.2, 0.041), Vector3(sin(0.5) * 0.095, y0 + 0.2 + cos(0.5) * 0.095, 0.041), 0.004, 0.002, 0.0)      # the hand
	ospan(glass_of(Color(0.9, 0.95, 1.0, 0.2)), xf, Vector3(-0.008, y0 + 0.4, 0.03), Vector3(0.008, y0 + 0.74, 0.034), 0.0)      # the thermometer
	ospan(Kit.flat(Color("a02020"), 0.4), xf, Vector3(-0.002, y0 + 0.4, 0.031), Vector3(0.002, y0 + 0.6, 0.033), 0.0)
	oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.0, 0.004)]), Vector3(0.0, y0 + 0.86, 0.031), 20, Basis(Vector3(1, 0, 0), PI / 2.0))
