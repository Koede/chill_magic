extends "res://scripts/shell_props.gd"
## The Post Room's furniture, made as it is made (12 Dec 2026). Its walls, floor and the sorting machine are the clockwork
## style's (style_kit.gd); what stood in the room was the polish layer's boxes: rails and flat cards for the pigeonholes,
## a box counter, plain boxes for parcels, a plank bench, a flat cork card. Now: a wall of oak pigeonholes floor to head
## height with bundles of letters tied in string and brass numbers, a panelled counter with a brass rail, real parcels
## in brown paper and string with wax seals, a waiting bench, a noticeboard of pinned notices, a shelf on forged brackets,
## brass sconces under the two candles, a glazed stoneware umbrella stand. Surfaces keep the heights things are left on.
## `--nopostdress` shows the old room.

func setup(r: Node3D) -> void:
	if Slot.has(self, "--nopostdress"):
		return
	cfg = {"L": 4.5, "W": 4.0, "H": 3.0, "seed": 71, "lamp_scale": 1.3, "fill": 1.2,
		"kill": [[0.4, -0.01, -0.01, 4.1, 2.45, 0.56],      # the pigeonhole rails and the cards in them
			[0.85, 0.0, 1.9, 3.65, 1.01, 2.8],      # the counter (not the scale and things on it)
			[0.4, 0.0, 2.95, 1.7, 0.8, 3.8],      # the parcels
			[1.25, 0.0, 3.55, 2.25, 0.8, 4.0],      # the bench
			[0.0, 1.1, 1.0, 0.3, 2.3, 2.2],      # the wall shelf and its rail
			[0.0, 1.3, 2.45, 0.1, 2.25, 3.75],      # the cork card
			[4.1, -0.01, 3.55, 4.45, 0.96, 3.9]]}      # the umbrella stand and its umbrella
	build_props_only(r)
	prop_materials()
	hide_nodes(["prop_pigeonholes"])      # the export's flat slab of a pigeonhole case
	_pigeonholes()
	_counter()
	_parcels()
	bench(spot(2.2, 3.6), 0.9, 0.45, 0.36)      # clear of the parcels, under its sit point
	block_rect(2.2, 3.78, 0.95, 0.4)
	noticeboard("w", u_of("w", 3.65), u_of("w", 2.55), 1.38, 2.18, 3)
	wall_shelf("w", u_of("w", 2.12), u_of("w", 1.08), 1.14, 0.24)
	for u in [["w", u_of("w", 2.34)], ["e", 3.2]]:      # the west one between the shelf and the noticeboard
		wall_sconce(u[0], u[1], 1.64)
	_umbrella_stand(Vector3(4.28, 0.0, 3.75))
	var pol := room.get_node_or_null("Polish")      # the pigeons walk on the case's new cornice, 6 cm above its old top
	if pol != null and "_movers" in pol:
		for m in pol._movers:
			if m.kind == "bird" and absf(float(m.home.y) - 2.42) < 0.05:
				m.home.y += 0.06
				(m.node as Node3D).position.y += 0.06
	finish_props()

## is the way behind the pigeonholes here (passages.gd, unless the dev flag takes the hidden ways out)
static func hinged(n: Node) -> bool:
	return not Slot.has(n, "--nopassages")

## oak pigeonholes against the north wall: 12 across, 8 high, each 30 cm, 50 cm deep; letters in most of them
func _pigeonholes() -> void:
	var x0 := 0.42
	var x1 := 4.08
	var z1 := 0.5
	var y1 := 2.42
	var m := oak
	ospan(m, Transform3D.IDENTITY, Vector3(x0, 0.0, 0.0), Vector3(x1, y1, 0.02), 0.0)      # the back
	for x in [x0, x1]:
		ospan(m, Transform3D.IDENTITY, Vector3(x - 0.012, 0.0, 0.0), Vector3(x + 0.012, y1, z1), 0.004)
	var cols := 12
	var rows := 8
	var cw := (x1 - x0) / cols
	var rh := y1 / rows
	# the third and fourth columns are the ones that hinge out (data/passages.json, passage_faces.gd "pigeonholes"): the
	# case leaves their place empty
	var gap0 := x0 + 2.0 * cw if hinged(self) else x1
	var gap1 := gap0 + 2.0 * cw if gap0 < x1 else x1
	for j in rows + 1:
		var y := j * rh
		for e in [[x0, gap0], [gap1, x1]]:
			if e[1] - e[0] > 0.01:
				ospan(m, Transform3D.IDENTITY, Vector3(e[0], maxf(y - 0.01, 0.0), 0.02), Vector3(e[1], y + 0.01, z1), 0.003)
	for i in range(1, cols):
		var x := x0 + i * cw
		if x > gap0 + 0.01 and x < gap1 - 0.01:
			continue
		ospan(m, Transform3D.IDENTITY, Vector3(x - 0.007, 0.0, 0.02), Vector3(x + 0.007, y1, z1 - 0.01), 0.002)
	ospan(oak_dark, Transform3D.IDENTITY, Vector3(x0 - 0.04, y1, 0.0), Vector3(x1 + 0.04, y1 + 0.06, z1 + 0.04), 0.01)      # the cornice
	var rr := RandomNumberGenerator.new()
	rr.seed = 1717
	var string_m := cloth_of("linen", Color("d8ccb0"), 0.05)
	var tints := [Color("f3ead6"), Color("e8dcc0"), Color("efe0c8"), Color("d8d0c0"), Color("e0c8b0")]
	for j in rows:
		for i in cols:
			var cx := x0 + (i + 0.5) * cw
			var y := j * rh + 0.01
			if cx > gap0 and cx < gap1:
				continue
			if j == rows - 1 or i % 3 == 0:      # a brass number plate on the shelf edge
				obox(brass, Transform3D.IDENTITY, Vector3(cx, y + 0.0, z1 + 0.003), Vector3(0.05, 0.016, 0.003), 0.001)
			if rr.randf() < 0.3:
				continue
			var n := rr.randi_range(1, 3)
			var top := y
			for k in n:      # a bundle of letters lying flat, or standing on edge
				var lw := rr.randf_range(0.16, 0.22)
				var ld := rr.randf_range(0.1, 0.14)
				var th := rr.randf_range(0.015, 0.05)
				var c := Vector3(cx + rr.randf_range(-0.03, 0.03), top + th / 2.0, z1 - ld / 2.0 - rr.randf_range(0.02, 0.1))
				obox(Kit.pbr("paper002", tints[rr.randi() % tints.size()], 0.3, 0.3, 0.0, 0.9), Transform3D.IDENTITY, c, Vector3(lw, th, ld), 0.004, rr.randf_range(-0.15, 0.15))
				if th > 0.03:
					obox(string_m, Transform3D.IDENTITY, c, Vector3(0.004, th + 0.004, ld + 0.004), 0.0)
				top += th
				if top > y + rh - 0.06:
					break

## the counter: a panelled front to the room, a moulded top 1 m high that over-sails on the postmaster's side, a brass rail
func _counter() -> void:
	var xf := spot(2.25, 2.06, 0.0)      # its back (the postmaster's side) at z 2.06, the front to the room at +z
	var hw := 1.22
	ospan(oak_dark, xf, Vector3(-hw, 0.0, 0.03), Vector3(hw, 0.08, 0.56), 0.004)      # the plinth
	ospan(oak, xf, Vector3(-hw, 0.08, 0.0), Vector3(hw, 0.9, 0.58), 0.004)
	var n := 5
	var pw := (2.0 * hw - 0.06) / n
	for i in n:
		panel_door(oak, xf, Vector3(-hw + 0.03 + pw * (i + 0.5), 0.49, 0.58), pw - 0.03, 0.72, false)
	ospan(oak, xf, Vector3(-hw + 0.04, 0.4, -0.02), Vector3(hw - 0.04, 0.43, 0.02), 0.003)      # a shelf lip on the postmaster's side
	ospan(oak_dark, Transform3D.IDENTITY, Vector3(0.9, 0.9, 1.74), Vector3(3.6, 0.96, 2.76), 0.012)
	ospan(oak, Transform3D.IDENTITY, Vector3(0.92, 0.96, 1.75), Vector3(3.58, 1.0, 2.75), 0.008)      # the top, where things are left
	for x in [1.0, 2.25, 3.5]:      # the brass rail's posts and the rail along the front edge
		orod(brass, Transform3D.IDENTITY, Vector3(x, 1.0, 2.71), Vector3(x, 1.08, 2.71), 0.008, 10)
	orod(brass, Transform3D.IDENTITY, Vector3(0.98, 1.08, 2.71), Vector3(3.52, 1.08, 2.71), 0.009, 10)
	block_rect(2.25, 2.35, 2.75, 1.05)

## the stack of parcels by the bench, their tops where the polish boxes' were (things are left on them)
func _parcels() -> void:
	var I := Transform3D.IDENTITY
	parcel(I, Vector3(0.8, 0.175, 3.3), Vector3(0.74, 0.35, 0.56), 0.0, 1)
	parcel(I, Vector3(0.85, 0.475, 3.3), Vector3(0.56, 0.25, 0.48), 0.04, 2)
	parcel(I, Vector3(0.745, 0.69, 3.3), Vector3(0.43, 0.18, 0.4), -0.05, 3)
	parcel(I, Vector3(1.4, 0.15, 3.5), Vector3(0.52, 0.3, 0.5), 0.1, 4)
	parcel(I, Vector3(1.4, 0.455, 3.49), Vector3(0.36, 0.31, 0.21), -0.08, 5)
	block_rect(1.0, 3.35, 1.3, 0.7)

func _umbrella_stand(p: Vector3) -> void:
	var glaze := Kit.flat(Color("355246"), 0.22)      # a stoneware stand in a deep green glaze
	turned(glaze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.11, 0.02), Vector2(0.1, 0.06), Vector2(0.115, 0.4), Vector2(0.125, 0.44), Vector2(0.12, 0.45), Vector2(0.11, 0.45), Vector2(0.1, 0.06)]), p, 24)
	for k in 3:
		ring(brass, p + Vector3(0.0, 0.1 + k * 0.14, 0.0), 0.108 + k * 0.003, 0.004, Basis.IDENTITY, 28)
	# a furled umbrella: its folded cloth, a ferrule at the foot, a crook handle at the top
	var cloth := cloth_of("velour_velvet", Color("2e3a4a"), 0.2)
	var b := Basis(Vector3(0, 0, 1), 0.14)
	turned(cloth, PackedVector2Array([Vector2(0.0, 0.04), Vector2(0.012, 0.06), Vector2(0.03, 0.35), Vector2(0.034, 0.55), Vector2(0.012, 0.7), Vector2(0.008, 0.82), Vector2(0.0, 0.82)]), p + Vector3(-0.02, 0.0, 0.0), 10, b)
	var top := p + Vector3(-0.02, 0.0, 0.0) + b * Vector3(0.0, 0.82, 0.0)
	var crook := []
	for k in 9:
		var a := PI * k / 8.0
		crook.append(top + b * Vector3(0.04 - cos(a) * 0.04, 0.05 + sin(a) * 0.04, 0.0))
	rib(oak_dark, [top] + crook, 0.016, 0.016, 0.006)
