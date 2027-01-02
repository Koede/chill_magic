extends Node
## The Grand Dining Hall's own moving parts (web/dining-hall/room.js): the oak stair up to the minstrel's gallery, the
## chairs you sit in, the floating candles that come when called, the lute that plays itself, the side hearth, and the
## Tree Court past the windows. What the web room drew as bare boxes and photographed things (chairs, curtain, teaware,
## lute) is made again here in the castle's own materials, and the still pieces are drawn together. Everything else
## plays back from the export.

const Castle := preload("res://scripts/castle.gd")
const Hall := preload("res://scripts/wing_entrance_hall.gd")      # the same hours and weathers outside its windows
const HEARTH := 8
const SIT := 3
const BREAD := 4
const CURTAIN := 9
const CANDLES := 12
const DINNER := 14
const STARS := 15
const LUTE := 16
const CHEST := 17
const GY := 3.3                       # the gallery floor
const STAIR := [9.9, 14.0, 6.8, 7.72]     # x from the foot to the head, z from and to
const HEAD := 7.3                     # by the head a roof rib comes low over the wall side: you keep to z below this
const ALCOVE := Vector2(1.7, -2.3)    # its table
const HATCH_X := 0.116
const HEARTH_AT := Vector3(8.2, 0.1, 7.8)      # the foot of its fire
## how much of each hall light is left when it has come into the little round room (the web's own sum washes it white)
const GATHERED := {"n1062": 0.12, "n1063": 0.04, "n1064": 0.04, "n1065": 0.04, "n1066": 0.04}
const ALCOVE_LIGHT := 0.36
const CLOTH := Color("86575f")        # the palette's dusty rose, deepened: warm light turns it lighter and pinker
const TABLE_CANDLES := ["n919", "n922"]      # the two flames' lights, a hand over the cloth
const TABLE_LIGHT := 0.45             # how much of the web's strength they keep
const HEART := 14                     # which chair has the carved heart (web: the eighth along the north side)
const PANES := ["n70", "n83", "n96", "n888"]
const WEB_GLASS := ["n71", "n72", "n84", "n85", "n97", "n98", "n889", "n890"]      # the web's gloss and painted rain
const LEAD := ["n73", "n86", "n99"]      # the web's leaded diamonds, a 256-pixel picture that drew as black chain-link up close (IC-5)
## the bare plaster above the panelling (IC-5): the roof's ribs come down the walls as posts, and feast banners hang in
## the bays across from the windows, in the palette's deep colours. [x, wall z, colour]
const POSTS := [[2.0, 8.0], [4.0, 8.0], [6.0, 8.0], [10.0, 8.0], [12.0, 8.0], [4.0, 0.0], [8.0, 0.0], [10.0, 0.0], [14.0, 0.0]]
const BANNERS := [[1.0, 8.0, Color("6e2f34")], [3.0, 8.0, Color("4f5d40")], [5.0, 8.0, Color("3f4f66")], [3.25, 0.0, Color("8a6a2c")]]
const LEGS := ["n111", "n112", "n113", "n114", "n115", "n116"]
const WEB_WARE := ["n724", "n725", "n728", "n729", "n730", "n731", "n732", "n733", "n734", "n735", "n736", "n737", "n741", "n742", "n743", "n744"]
const LUTE_AT := Vector3(15.62, GY, 2.5)      # against the east wall, facing the gallery (the web stands it mid-floor)
const CHEST_AT := Vector3(15.76, GY, 6.8)     # the chest of music, off the stair's head
## the lute's tune (web room.js TUNE): semitones above D4, beats
const SONG := [[0, .5], [3, .5], [7, .5], [3, .5], [5, .5], [7, .5], [10, 1], [7, .5], [5, .5], [3, .5], [0, 1], [-2, .5], [0, .5], [3, .5], [7, .5], [5, .5], [3, .5], [0, 1],
	[-2, .5], [-5, .5], [0, 1.5], [3, .5], [7, .5], [10, .5], [12, .5], [10, .5], [7, .5], [5, 1], [3, .5], [5, .5], [7, 1], [0, 2]]
const BEAT := 0.38
const WOKE := "The lute wakes and plays a folk tune by itself, unaided, with a faint buzz from the strings."

var room: Node3D
var me: Camera3D
var was_floor := 0.0
var views := []
var chairs := []          # {x, z, side}
var near_chair := -1
var heart_in := 0.0
var floaters := []        # {wax, flame, name, home, tall, a, ph}
var gather := 0.0
var gather_to := 0.0
var candles_on := false
var lit := false
var night := true
var drapes := []          # [the curtain half's cloth, which side]
var parted := 0.0
var lute := AudioStreamPlayer3D.new()
var strings := []         # [node, where it rests]
var playing := false
var song_t := 0.0
var song_i := 0
var song_next := 0.0
var plucked := 0
var fire := AudioStreamPlayer3D.new()
var tongues := []         # the hearth's flames
var blaze := 1.0
var drips := AudioStreamPlayer3D.new()      # the rain close on the alcove's one window
var before := 0           # meshes before they were drawn together
var after := 0

func setup(r: Node3D) -> void:
	room = r
	me = r.player
	process_priority = 1      # after you have moved
	Castle.paint(room)
	_floor()
	_words()
	_windows()
	_chairs()
	_table()
	_curtain()
	_walls()
	_mend()
	_gallery()
	_floaters()
	_flames()
	_hall_lights()
	_sounds()
	_rounder()
	_draw_together()

# --- the floor: the stair is part of it, a ramp between the hall and the gallery, as in the Entrance Hall

func _floor() -> void:
	var g: Dictionary = room.data.grid
	# nothing is walkable on the web while you sit or read, and those floors were saved that way
	for i in [SIT, BREAD, STARS, DINNER]:
		for s in room.data.ix[i].steps:
			s.erase("grid")
	# the stair's treads, with the passage narrowed at the head
	_open(0, true, [[STAIR[0] - 0.1, 13.6, STAIR[2], STAIR[3]], [13.6, 13.97, STAIR[2], HEAD]])
	# beside the rail, across the stair's end under the gallery, over the wall side of the head, and under the mantel,
	# which stands at the height of your eye
	_open(0, false, [[9.76, 14.26, 6.44, STAIR[2] - 0.01], [13.98, 14.26, 6.44, 8.0], [13.6, 13.98, HEAD + 0.01, 8.0], [6.65, 9.78, 7.18, 8.0]])
	# the web lets you into the north panelling and the sides of the alcove's arch, where the curtain also hangs
	_open(0, false, [[0.0, 0.99, -0.72, 0.33], [2.37, 2.96, -0.72, 0.33], [2.96, 16.0, 0.0, 0.29]])
	_drawn_floor()
	# the gallery: nothing short of its rail but the stair's head; the lute and the chest stand against the wall
	_open(1, false, [[0.0, 14.29, 0.0, STAIR[2] - 0.01], [0.0, 14.39, HEAD + 0.01, 8.0], [0.0, 13.95, 0.0, 8.0], [15.1, 16.0, 1.95, 3.05], [15.32, 16.0, 6.2, 7.4],
		[15.55, 16.0, 7.3, 8.0], [15.55, 16.0, 0.0, 0.7]])      # and the roof's ribs come down in the far corners
	# the two velvet chairs at the table for two
	_open(0, false, [[0.52, 1.34, -2.72, -1.88], [2.06, 2.88, -2.72, -1.88]])
	_open(1, true, [[13.96, 14.3, STAIR[2], HEAD]])
	var heights := []
	for j in int(ceil(g.nz / 2.0)):
		for i in int(ceil(g.nx / 2.0)):
			var x: float = g.x0 + i * g.cell * 2.0
			var z: float = g.z0 + j * g.cell * 2.0
			var h := 0.0
			if x > STAIR[0] and x < STAIR[1] and z > 6.4 and z < 8.0:
				# 17 steps, walked as a slope, kept to the treads this sample stands for
				var run: float = STAIR[1] - STAIR[0]
				h = GY * clampf(((x - STAIR[0]) / run * 17.0 + 0.32) / 17.0, 0.0, 1.0)
				for c in [-1, 0, 1]:
					var top := GY * clampf(floorf((x + c * g.cell - STAIR[0]) / run * 17.0) + 1.0, 0.0, 17.0) / 17.0
					h = clampf(h, top - 0.18, top + 0.1)
			heights.append(h)
	g.heights = heights

## while the curtain is drawn you stop short of it (the open floors keep their way through)
func _drawn_floor() -> void:
	var g: Dictionary = room.data.grid
	var floors := []      # [holder, key] of each floor with the curtain drawn
	floors.append([g.levels[0], "cells"])
	for i in [CURTAIN, CURTAIN + 1]:
		for st in room.data.ix[i].steps:
			if st.has("grid") and str(st.label).begins_with("draw the curtain"):
				floors.append([st.grid, 0])
	for j in int(g.nz):
		for i in int(g.nx):
			var q := Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell)
			if q.x > 0.98 and q.x < 2.38 and q.y > 0.1 and q.y < 0.33:
				for f in floors:
					f[0][f[1]][j * int(g.nx) + i] = "0"

## every cell inside any of these [x from, x to, z from, z to]
func _open(level: int, open: bool, areas: Array) -> void:
	Castle.set_floor(room, level, open, func(p: Vector2) -> bool:
		return areas.any(func(a): return p.x >= a[0] and p.x <= a[1] and p.y >= a[2] and p.y <= a[3]))

## at the stair's head the hall's floor hands you to the gallery's, and back
func _floors() -> void:
	if me.ride.is_empty() and me.seat.is_empty():
		var to: int = me.level
		if me.level == 0 and me.pos.x >= 13.88 and me.pos.x < 14.0 and me.pos.y > 6.6 and me.floor_y > 2.4:
			to = 1
			me.pos.x = 14.04
		elif me.level == 1 and me.pos.x < 13.995:
			to = 0
			me.pos.x = 13.86
		if to != me.level:
			me.level = to
			me.floor_y = was_floor
			me._place(0.016)
	was_floor = me.floor_y

## the alcove's rug is soft and the hearthstone is stone; the boards, the stair and the gallery are the hall's STEPS
func step_sound(at: Vector2, level: int) -> Array:
	if level == 0 and at.distance_to(Vector2(1.7, -2.4)) < 1.0:
		return ["../footstep_rug_%d", 4]
	if level == 0 and Rect2(6.7, 7.0, 3.0, 1.0).has_point(at):
		return ["foley/footstep_stone_%d", 5]
	return []

## where the stair sets you on the gallery (for the room checks, which walk every floor)
func landings(level: int) -> Array:
	return [Vector2(14.5, 7.05)] if level == 1 else []

## the alcove is behind its curtain: draw it back
func open_ways(c: Node) -> void:
	if str(room.labels[CURTAIN]).begins_with("draw back"):
		room.use(CURTAIN)
		await c.settle()

# --- words

func _words() -> void:
	Castle.one_note(room)
	for s in room.data.ix[LUTE].steps:      # the web page had its sound off when it was written down
		s.events = []

## a discovery is only one the first time; after that the thing says its plain words again
func secret(text: String) -> void:
	Castle.told(room, text)

# --- what is outside

func _windows() -> void:
	var sh: Shader = load("res://shaders/hall_outside.gdshader")
	for n in WEB_GLASS:
		room.nodes[n].visible = false
	for n in PANES:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("court", 1.0)
		m.set_shader_parameter("glass", 1.0)
		views.append(m)
		room.nodes[n].material_override = m
		room.nodes[n].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var came: Shader = load("res://shaders/lead_came.gdshader")
	for n in LEAD:
		var m := ShaderMaterial.new()
		m.shader = came
		var box: AABB = room.nodes[n].mesh.get_aabb()
		m.set_shader_parameter("size", Vector2(box.size.x, box.size.y))
		room.nodes[n].material_override = m
		room.nodes[n].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func mood(id: String) -> void:
	var o: Dictionary = Hall.OUTSIDE.get(id, Hall.OUTSIDE.rain)
	for m in views:
		for k in o:
			if k != "fill":
				m.set_shader_parameter(k, o[k])
	night = o.lamp > 0.55      # the candles wake after sunset and at dawn (the hall's lamps: 1 by night, .6 at dawn, .5 at gold, 0 by day)
	room.env.ambient_light_energy = o.fill
	if o.fill > 1.5:      # at night the firelight comes back off the plaster and the boards
		room.env.ambient_light_color = room.env.ambient_light_color.lerp(Color(0.42, 0.33, 0.27), 0.45)
	lit = not (night or candles_on)      # so that the candles are set afresh
	room.lights.n937.light_energy *= ALCOVE_LIGHT
	room.lights.n937.set_meta("energy", room.lights.n937.light_energy)
	for n in TABLE_CANDLES:
		var l: Light3D = room.lights[n]
		l.light_energy *= TABLE_LIGHT
		l.set_meta("energy", l.light_energy)
	drips.volume_db = {"drizzle": -17.0, "rain": -13.0, "storm": -10.0}.get(id, -22.0)

# --- the chairs: ladder-backs in the hall's own oak, in place of the web's twelve sticks each

func _chairs() -> void:
	var dark := Castle.mat("dark")
	var seat := Castle.mat("oak")
	var parts := _chair(dark, seat)
	for name_ in room.data.named.chairs:
		var g: Node3D = room.nodes[name_]
		var heart: MeshInstance3D = null
		for c in g.get_children():
			if c is MeshInstance3D and c.mesh.get_aabb().size.z < 0.001:      # the one flat piece
				heart = c
			elif c is MeshInstance3D:
				c.visible = false
		for p in parts:
			var i := Castle.part(g, p[0], p[1])
			i.transform = p[2]
		var at := g.global_position
		chairs.append({"x": at.x, "z": at.z, "side": 0 if at.z < 4.0 else 1})
		if heart != null:      # carved in the top rail, seen from behind and from your seat
			heart.position = Vector3(0, 0.9, -0.226)
	for i in chairs.size():
		chairs[i]["heart"] = i == HEART

## [mesh, material, where] for one chair, its back at -z
func _chair(frame: Material, seat: Material) -> Array:
	var out := []
	var at := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis(), Vector3(x, y, z))
	# no faces where none can be seen: the legs' feet are on the floor and the front pair's heads are in the seat
	var leg := Castle.lathe([Vector2(0.016, 0), Vector2(0.022, 0.05), Vector2(0.018, 0.09), Vector2(0.023, 0.2), Vector2(0.017, 0.38), Vector2(0.022, 0.41), Vector2(0.022, 0.446)], 12)
	var post := Castle.lathe([Vector2(0.017, 0), Vector2(0.023, 0.06), Vector2(0.021, 0.45), Vector2(0.019, 0.98), Vector2(0.013, 1.0), Vector2(0.024, 1.022), Vector2(0.016, 1.045), Vector2(0, 1.052)], 12)
	for x in [-0.19, 0.19]:
		out.append([leg, frame, at.call(x, 0.0, 0.19)])
		out.append([post, frame, at.call(x, 0.0, -0.2)])
	var rush: ArrayMesh = load("res://scripts/wing_mend.gd").rounded_box(AABB(Vector3(-0.23, 0.442, -0.205), Vector3(0.46, 0.05, 0.43)), 0.02)
	out.append([rush, seat, Transform3D()])
	# three rails bowed to the back, standing tall and thin
	for r in [[0.625, 2.0], [0.755, 2.2], [0.9, 2.8]]:
		var bow := PackedVector3Array()
		for k in 8:
			var u := k / 3.5 - 1.0
			bow.append(Vector3(u * 0.18, 0, -0.2 - 0.018 * (1.0 - u * u)))
		out.append([_open_tube(bow, 0.012, 10), frame, Transform3D(Basis.from_scale(Vector3(1, r[1], 1)), Vector3(0, r[0], 0))])
	for s in [[Vector3(-0.19, 0.16, 0.19), Vector3(0.19, 0.16, 0.19)], [Vector3(-0.19, 0.2, -0.2), Vector3(0.19, 0.2, -0.2)],
			[Vector3(-0.19, 0.13, -0.2), Vector3(-0.19, 0.13, 0.19)], [Vector3(0.19, 0.13, -0.2), Vector3(0.19, 0.13, 0.19)]]:
		out.append([_open_tube(PackedVector3Array([s[0], s[1]]), 0.011, 8), frame, Transform3D()])
	return out

## Castle.tube without its two end caps, for rods whose ends are buried in what they join
func _open_tube(points: PackedVector3Array, r: float, sides: int) -> ArrayMesh:
	var a: Array = Castle.tube(points, r, sides).surface_get_arrays(0)
	a[Mesh.ARRAY_INDEX] = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(0, (points.size() - 1) * sides * 6)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

# --- the web's rough small things made round (design bible row 69): cups, candlesticks, candles, pumpkins, balusters

## what each is, told by the web mesh's size and triangle count -> [how many there are, its new outline as
## [radius, height] about its middle]. The outlines leave out faces that rest on something.
const ROUND := {
	"cup": [Vector3(0.058, 0.07, 0.06), 56, 24, [[0.024, -0.035], [0.0305, 0.035], [0.021, -0.028], [0.0, -0.028]]],
	"plate": [Vector3(0.25, 0.018, 0.25), 96, 24, [[0.1, -0.009], [0.125, 0.009], [0.0, 0.009]]],
	"plate well": [Vector3(0.14, 0.006, 0.14), 80, 24, [[0.07, -0.003], [0.07, 0.003], [0.0, 0.003]]],
	"plate for two": [Vector3(0.218, 0.015, 0.22), 88, 2, [[0.09, -0.0075], [0.11, 0.0075], [0.0, 0.0075]]],
	"stick foot": [Vector3(0.097, 0.02, 0.1), 56, 6, [[0.05, -0.01], [0.04, 0.008], [0.0, 0.012]]],
	"stick stem": [Vector3(0.032, 0.26, 0.032), 32, 6, [[0.016, -0.13], [0.0105, -0.05], [0.012, 0.13]]],
	"stick socket": [Vector3(0.064, 0.03, 0.064), 48, 6, [[0.018, -0.015], [0.032, 0.015], [0.0, 0.012]]],
	"stick candle": [Vector3(0.023, 0.09, 0.024), 40, 6, [[0.012, -0.045], [0.0118, 0.043], [0.0, 0.045]]],
	"sill candle": [Vector3(0.026, 0.1, 0.026), 48, 3, [[0.013, -0.05], [0.0128, 0.048], [0.0, 0.05]]],
	"foot for two": [Vector3(0.175, 0.03, 0.18), 56, 1, [[0.09, -0.015], [0.07, 0.012], [0.0, 0.016]]],
	"stem for two": [Vector3(0.04, 0.26, 0.04), 32, 1, [[0.02, -0.13], [0.013, -0.04], [0.014, 0.13]]],
	"candle for two": [Vector3(0.023, 0.1, 0.024), 40, 3, [[0.012, -0.05], [0.0118, 0.048], [0.0, 0.05]]],
	"glass": [Vector3(0.05, 0.09, 0.05), 48, 2, [[0.02, -0.045], [0.0255, 0.045], [0.0225, 0.045], [0.017, -0.039], [0.0, -0.039]]],
	"gallery baluster": [Vector3(0.048, 0.84, 0.048), 32, 47, [[0.022, -0.42], [0.029, -0.14], [0.019, 0.42]]],
	"stair baluster": [Vector3(0.048, 0.9, 0.048), 32, 13, [[0.022, -0.45], [0.029, -0.15], [0.019, 0.45]]],
	"pumpkin stalk": [Vector3(0.026, 0.04, 0.03), 24, 3, [[0.015, -0.02], [0.0105, 0.013], [0.0, 0.02]]],
}
const SIDES := 24
var rounded := {}      # what -> how many were made again

func _rounder() -> void:
	for n in room.nodes.values():
		if not n is MeshInstance3D or n.mesh == null or n.mesh.get_surface_count() != 1:
			continue
		var tris: int = n.mesh.surface_get_array_index_len(0) / 3
		var size: Vector3 = n.mesh.get_aabb().size
		var made: ArrayMesh = null
		var what := ""
		for k in ROUND:
			var r: Array = ROUND[k]
			if tris == r[1] and (size - r[0]).abs()[(size - r[0]).abs().max_axis_index()] < 0.0025:
				what = k
				made = Castle.lathe(r[3].map(func(p): return Vector2(p[0], p[1])), SIDES)
		if tris == 252 and is_equal_approx(size.x, size.y):      # the web's pumpkins: plain balls, flattened
			what = "pumpkin"
			made = _pumpkin(size.x / 2.0)
		if made == null:
			continue
		made.surface_set_material(0, n.get_active_material(0))
		n.mesh = made
		rounded[what] = rounded.get(what, 0) + 1
	# the floating candles: one piece with a lip of run wax, in place of a stick and a ball
	for name_ in room.data.named.floaters:
		for c in room.nodes[name_].find_children("*", "MeshInstance3D", true, false):
			var tris: int = c.mesh.surface_get_array_index_len(0) / 3
			if tris == 80:
				c.visible = false
			elif tris == 40:
				var h: float = c.mesh.get_aabb().size.y / 2.0
				var wax := Castle.lathe([Vector2(0, -h), Vector2(0.019, -h), Vector2(0.018, h - 0.014), Vector2(0.0225, h - 0.002), Vector2(0, h - 0.004)], SIDES)
				wax.surface_set_material(0, c.get_active_material(0))
				c.mesh = wax
				rounded["floating candle"] = rounded.get("floating candle", 0) + 1

## a ribbed pumpkin r in radius, dimpled where its stalk sits (the web's own flattening stays on its node)
func _pumpkin(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 32      # eight ribs, four faces to each
	var rows := 8
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % sides) / sides
		var b := PI * j / rows      # 0 underneath
		var rib: float = [0.9, 0.975, 1.0, 0.975][i % 4]
		var wide: float = 0.0 if j == 0 or j == rows else r * sin(b) * rib
		return Vector3(cos(a) * wide, -r * cos(b) * (1.0 - 0.1 * pow(absf(cos(b)), 6.0)), sin(a) * wide)
	for j in rows:
		for i in sides:
			var q := [point.call(i, j), point.call(i + 1, j), point.call(i + 1, j + 1), point.call(i, j + 1)]
			for t in [[0, 1, 2], [0, 2, 3]]:
				if (j == 0 and t == [0, 1, 2]) or (j == rows - 1 and t == [0, 2, 3]):
					continue      # no width at the poles
				for k in t:
					st.set_uv(Vector2(float(i) / sides, float(j) / rows))
					st.add_vertex(q[k])
	st.index()
	st.generate_normals()
	return st.commit()

## the seat you are offered is the one nearest you, at the long table and at the table for two
func _offer_seat() -> void:
	if not me.seat.is_empty() or not me.ride.is_empty() or room.busy(SIT) or room.busy(DINNER):
		return
	var best := 0
	for i in chairs.size():
		if Vector2(chairs[i].x, chairs[i].z).distance_squared_to(me.pos) < Vector2(chairs[best].x, chairs[best].z).distance_squared_to(me.pos):
			best = i
	near_chair = best
	var c: Dictionary = chairs[best]
	var south: float = 1.0 if c.side == 1 else -1.0
	var t: Dictionary = room.data.ix[SIT]
	t.pos = [c.x, 0.8, c.z]
	t.box = [Vector3(c.x, 0.7, c.z + south * 0.06), Vector3(0.25, 0.36, 0.25)]
	_seat_view(SIT, Vector2(c.x, c.z - south * 0.05), 0.0 if c.side == 1 else PI, Vector2(c.x, c.z + south * 1.1))
	if room.labels[SIT] != null:
		room.labels[SIT] = "sit in the chair with the carved heart" if c.heart else "sit at the table"
	var left: bool = me.pos.x < ALCOVE.x
	var d: Dictionary = room.data.ix[DINNER]
	var x := ALCOVE.x + (-0.78 if left else 0.78)
	d.pos = [x, 0.8, ALCOVE.y]
	d.box = [Vector3(x, 0.7, ALCOVE.y), Vector3(0.25, 0.4, 0.25)]
	_seat_view(DINNER, Vector2(ALCOVE.x + (-0.68 if left else 0.68), ALCOVE.y), -PI / 2.0 if left else PI / 2.0, Vector2(ALCOVE.x + (-0.4 if left else 0.4), ALCOVE.y + 0.95))

## the recorded way of sitting down, moved to this seat
func _seat_view(i: int, eye: Vector2, yaw: float, from: Vector2) -> void:
	var s: Dictionary = room.data.ix[i].steps[0]
	s.view.x = eye.x
	s.view.z = eye.y
	s.view.yaw = yaw
	for k in s.cam.size():
		var key: Array = s.cam[k]
		key[1] = from.x if k == 0 else eye.x
		key[3] = from.y if k == 0 else eye.y
		key[4] = yaw

func used(i: int, step: Dictionary) -> void:
	if i == SIT and near_chair >= 0 and chairs[near_chair].heart:
		heart_in = 0.9      # once you are down, and the sitting has had its word
	elif i == CANDLES:
		gather_to = 1.0 if str(step.label).begins_with("invite") else 0.0
		candles_on = true

## found once; after that the plain words
func _discover(text: String, journal: String) -> void:
	var full := text + "\n[font_size=15][i]noted in your journal[/i][/font_size]"
	if room.secrets.has(full):
		room.say(text, 4.0)
	else:
		room._event({"type": "secret", "text": full, "journal": journal})

# --- the table: turned legs, and teaware, flowers and a carafe of its own in place of the web's photographed ones

func _table() -> void:
	var leg := Castle.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.072, 0.05), Vector2(0.045, 0.1), Vector2(0.062, 0.2), Vector2(0.04, 0.3), Vector2(0.066, 0.42), Vector2(0.045, 0.54), Vector2(0.052, 0.64), Vector2(0.072, 0.66), Vector2(0.07, 0.7), Vector2(0, 0.7)], 24)
	for n in LEGS:
		var m: MeshInstance3D = room.nodes[n]
		var own: ArrayMesh = leg.duplicate()
		own.surface_set_material(0, m.get_active_material(0))
		m.mesh = own
	for n in WEB_WARE:
		room.nodes[n].visible = false
	var ware := Node3D.new()
	ware.name = "ware"
	room.add_child(ware)
	var china := Castle.plain(Color("f2efe8"), 0.45)
	var band := Castle.plain(Color("2f6470"), 0.45)
	var saucer := Castle.lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.088, 0.012), Vector2(0.094, 0.018), Vector2(0.084, 0.017), Vector2(0.05, 0.008), Vector2(0, 0.007)])
	var cup := Castle.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.036, 0.012), Vector2(0.042, 0.062), Vector2(0.0405, 0.066), Vector2(0.037, 0.062), Vector2(0.033, 0.018), Vector2(0, 0.014)], 24)
	var rim := Castle.lathe([Vector2(0.0418, 0.05), Vector2(0.0435, 0.052), Vector2(0.0438, 0.058), Vector2(0.0422, 0.06)], 24)
	var ear := PackedVector3Array()
	for k in 9:
		var t := PI * k / 8.0
		ear.append(Vector3(0.038 + 0.026 * sin(t), 0.036 + 0.02 * cos(t), 0))
	var handle := Castle.tube(ear, 0.005, 8)
	for c in [[Vector3(10.08, 0.78, 3.58), 0.4], [Vector3(10.36, 0.78, 3.74), -0.9], [Vector3(10.6, 0.78, 3.56), 2.3]]:
		Castle.part(ware, saucer, china, c[0])
		for p in [[cup, china], [rim, band], [handle, china]]:
			Castle.part(ware, p[0], p[1], c[0] + Vector3(0, 0.008, 0)).rotation.y = c[1]
	var pot := Vector3(9.83, 0.78, 3.8)
	Castle.part(ware, Castle.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.012), Vector2(0.074, 0.028), Vector2(0.081, 0.052), Vector2(0.072, 0.08), Vector2(0.052, 0.1), Vector2(0.038, 0.108), Vector2(0.042, 0.116), Vector2(0, 0.116)]), china, pot)
	Castle.part(ware, Castle.lathe([Vector2(0.038, 0.114), Vector2(0.034, 0.126), Vector2(0.018, 0.134), Vector2(0.007, 0.136), Vector2(0.013, 0.146), Vector2(0.008, 0.154), Vector2(0, 0.156)]), china, pot)
	Castle.part(ware, Castle.lathe([Vector2(0.0805, 0.046), Vector2(0.0835, 0.05), Vector2(0.0825, 0.058), Vector2(0.079, 0.062)]), band, pot)
	var spout := PackedVector3Array()
	var grip := PackedVector3Array()
	for k in 9:
		var t := k / 8.0
		spout.append(Vector3(-0.065, 0.045, 0).bezier_interpolate(Vector3(-0.115, 0.045, 0), Vector3(-0.092, 0.095, 0), Vector3(-0.128, 0.112, 0), t))
		grip.append(Vector3(0.068, 0.09, 0).bezier_interpolate(Vector3(0.14, 0.11, 0), Vector3(0.14, 0.025, 0), Vector3(0.07, 0.032, 0), t))
	Castle.part(ware, Castle.tube(spout, 0.011, 10), china, pot)
	Castle.part(ware, Castle.tube(grip, 0.008, 10), china, pot)
	var sugar := Vector3(10.12, 0.78, 3.86)
	Castle.part(ware, Castle.lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.046, 0.024), Vector2(0.042, 0.05), Vector2(0.046, 0.054), Vector2(0.03, 0.068), Vector2(0.008, 0.073), Vector2(0.011, 0.082), Vector2(0, 0.086)], 24), china, sugar)
	# two bud vases of autumn sprigs
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 1.0
	leaf.radial_segments = 10
	leaf.rings = 5
	var leaves := [Castle.plain(Color("a8431f"), 0.8), Castle.plain(Color("d08a2c"), 0.8), Castle.plain(Color("8c3b3b"), 0.8)]
	var stem := Castle.plain(Color("4a3a22"), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for v in [[Vector3(5.52, 0.78, 4.1), Color("b86a6e"), 1.0], [Vector3(5.68, 0.78, 4.1), Color("4f6238"), 0.82]]:
		var tall: float = v[2]
		Castle.part(ware, Castle.lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.048, 0.03), Vector2(0.044, 0.07), Vector2(0.018, 0.11), Vector2(0.017, 0.13), Vector2(0.024, 0.142), Vector2(0.019, 0.142), Vector2(0, 0.12)]), Castle.plain(v[1], 0.45), v[0]).scale = Vector3(1, tall, 1)
		for k in 5:
			var lean := Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.19, 0.29) * tall, rng.randf_range(-0.06, 0.06))
			Castle.part(ware, Castle.tube(PackedVector3Array([v[0] + Vector3(0, 0.1 * tall, 0), v[0] + lean * Vector3(0.5, 0.8, 0.5), v[0] + lean]), 0.0025, 6), stem)
			for j in 3:
				var l := Castle.part(ware, leaf, leaves[(k + j) % 3], v[0] + lean * Vector3(1.0 - j * 0.16, 1.0 - j * 0.1, 1.0 - j * 0.16) + Vector3(rng.randf_range(-0.018, 0.018), 0, rng.randf_range(-0.018, 0.018)))
				l.scale = Vector3(0.042, 0.012, 0.03)
				l.rotation = Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0, TAU), rng.randf_range(-0.7, 0.7))
	# the carafe of water, stoppered
	var jar := Vector3(6.8, 0.78, 3.75)
	var glass := Castle.plain(Color(0.82, 0.9, 0.92, 0.3), 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var water := Castle.plain(Color(0.6, 0.75, 0.82, 0.42), 0.05)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for p in [[[Vector2(0, 0.012), Vector2(0.062, 0.014), Vector2(0.07, 0.05), Vector2(0.063, 0.1), Vector2(0, 0.1)], water],
			[[Vector2(0, 0), Vector2(0.05, 0), Vector2(0.072, 0.025), Vector2(0.074, 0.07), Vector2(0.05, 0.14), Vector2(0.022, 0.175), Vector2(0.022, 0.215), Vector2(0.032, 0.232)], glass],
			[[Vector2(0, 0.2), Vector2(0.018, 0.205), Vector2(0.02, 0.235), Vector2(0.027, 0.245), Vector2(0.026, 0.268), Vector2(0.012, 0.28), Vector2(0, 0.282)], glass]]:
		Castle.part(ware, Castle.lathe(p[0]), p[1], jar).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --- what the web room leaves wrong

func _mend() -> void:
	# no floor under the alcove's arch, through the thickness of the wall
	Castle.box(room, Vector3(0.85, -0.05, -0.75), Vector3(2.55, -0.0015, 0.005), room.nodes.n1.get_active_material(0)).name = "threshold"
	# silver with nothing to mirror is drawn black: let it keep some of its own colour
	for m in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null:
			for k in m.mesh.get_surface_count():
				var look: Material = m.get_active_material(k)
				if look is BaseMaterial3D and look.metallic > 0.9 and look.albedo_color.v > 0.6:
					look.metallic = 0.5
					look.roughness = 0.36
	# the alcove's window stands in a gap of the round wall, with nothing round it: plaster makes its reveal
	var plaster: Material = room.nodes.n882.get_active_material(0)
	for b in [[Vector3(0.86, 0.0, -4.3), Vector3(1.19, 2.47, -3.93)], [Vector3(2.21, 0.0, -4.3), Vector3(2.54, 2.47, -3.93)], [Vector3(1.19, 0.0, -4.3), Vector3(2.21, 0.84, -3.97)]]:
		Castle.box(room, b[0], b[1], plaster).name = "reveal"
	# and between that round wall and the hall's own, the arch has no sides: from inside you saw into the dark
	for b in [[Vector3(0.74, 0.0, -0.99), Vector3(0.9, 2.47, -0.575)], [Vector3(2.5, 0.0, -0.99), Vector3(2.66, 2.47, -0.575)]]:
		Castle.box(room, b[0], b[1], plaster).name = "reveal"
	# the alcove's panel is a bare board: give it a moulding
	var board: MeshInstance3D = room.nodes.n936
	var half: Vector3 = board.mesh.get_aabb().size / 2.0
	var middle: Vector3 = board.mesh.get_aabb().get_center() + Vector3(0, 0, 0.04)      # clear of the round wall at its ends
	var across := Vector3(0, 0, 1) if half.z > half.x else Vector3(1, 0, 0)
	var wide: float = maxf(half.x, half.z)
	var brass := Castle.mat("brass")
	for y in [-half.y, half.y]:
		Castle.part(board, Castle.tube(PackedVector3Array([middle + Vector3(0, y, 0) - across * wide, middle + Vector3(0, y, 0) + across * wide]), 0.018, 10), brass)
	for side in [-1.0, 1.0]:
		Castle.part(board, Castle.tube(PackedVector3Array([middle + across * wide * side - Vector3(0, half.y, 0), middle + across * wide * side + Vector3(0, half.y, 0)]), 0.018, 10), brass)
	# the table for two's cloth glared white under its own candles: a dusty rose one, of its own (row 69)
	var cloth: MeshInstance3D = room.nodes.n896
	var weave: StandardMaterial3D = cloth.get_active_material(0).duplicate()
	weave.albedo_color = CLOTH
	weave.roughness = 0.95
	cloth.set_surface_override_material(0, weave)
	# above the mantel the hearth's opening stood as a black square: stone closes it
	Castle.box(room, Vector3(7.5, 1.575, 7.47), Vector3(8.9, 2.12, 7.96), room.nodes.n750.get_active_material(0)).name = "overmantel"
	# the panelling stopped short on either side of the serving hatch and left bare plaster below it down to the boards
	Castle.box(room, Vector3(0.0, 0.0, 4.6), Vector3(0.03, 1.0, 5.8), Castle.mat("panel")).name = "under_hatch"
	Castle.box(room, Vector3(0.0, 0.0, 4.6), Vector3(0.045, 0.12, 5.8), Castle.mat("dark")).name = "under_hatch_foot"
	# the serving hatch slid up through the head of its own frame: it runs in front of it
	room.nodes.n872.position.x = HATCH_X
	for st in room.data.ix[2].steps:
		for tr in st.tracks:
			if tr.n == "n872":
				for key in tr.k:
					key[1] = HATCH_X

# --- the alcove's curtain: two halves of folded velvet in place of two slabs

func _curtain() -> void:
	for k in 2:
		var half: MeshInstance3D = room.nodes[["n938", "n939"][k]]
		var velvet: StandardMaterial3D = half.get_active_material(0).duplicate()
		velvet.cull_mode = BaseMaterial3D.CULL_BACK
		velvet.rim_enabled = true      # velvet's pile catches the light where it turns away: without it the fold faces drew as one dark slab
		velvet.rim = 0.55
		velvet.rim_tint = 0.6
		velvet.roughness = 0.9
		half.mesh = null
		var cloth := Castle.part(half, _folds(0.85, 2.8, 5 + k, 1.9), velvet)
		cloth.position.z = 0.065      # clear of the arch's stone and the panelling (the web hangs it through them)
		drapes.append([cloth, -1.0 if k == 0 else 1.0])

## a hanging cloth w wide and h high about its middle: folds that deepen to the hem, with two faces and its edges
## (deep_k: how much deeper the folds run; tip: how far the hem drops to a point in its middle, for a banner)
func _folds(w: float, h: float, count: int, deep_k := 1.0, tip := 0.0, per := 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := count * per
	var rows := 8
	var point := func(i: int, j: int, face: float) -> Vector3:
		var u := float(i) / cols
		var v := float(j) / rows      # 0 at the rod
		var deep := (0.022 + 0.016 * v) * deep_k
		var drop := tip * v * (1.0 - absf(2.0 * u - 1.0))
		return Vector3((u - 0.5) * w, h * (0.5 - v) - drop + (0.012 * sin(u * TAU * count * 0.5) if j == rows else 0.0), sin(u * TAU * count) * deep + 0.004 * sin(u * TAU * 2.3 + v * 3.0) + face * 0.007)
	# the weave follows the cloth in and out of its folds: across it goes by the length of the cloth, not its width
	var run := PackedFloat32Array([0.0])
	for i in cols:
		var a: Vector3 = point.call(i, rows / 2, 0.0)
		var b: Vector3 = point.call(i + 1, rows / 2, 0.0)
		run.append(run[i] + Vector2(b.x - a.x, b.z - a.z).length())
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Vector2) -> void:
		for p in [a, b, c, a, c, d]:
			st.set_uv(uv + Vector2(run[clampi(roundi((p.x / w + 0.5) * cols), 0, cols)], p.y))
			st.add_vertex(p)
	for i in cols:
		for j in rows:
			quad.call(point.call(i, j, 1.0), point.call(i + 1, j, 1.0), point.call(i + 1, j + 1, 1.0), point.call(i, j + 1, 1.0), Vector2.ZERO)
			quad.call(point.call(i + 1, j, -1.0), point.call(i, j, -1.0), point.call(i, j + 1, -1.0), point.call(i + 1, j + 1, -1.0), Vector2.ZERO)
		quad.call(point.call(i, 0, -1.0), point.call(i + 1, 0, -1.0), point.call(i + 1, 0, 1.0), point.call(i, 0, 1.0), Vector2.ZERO)
		quad.call(point.call(i, rows, 1.0), point.call(i + 1, rows, 1.0), point.call(i + 1, rows, -1.0), point.call(i, rows, -1.0), Vector2.ZERO)
	for j in rows:
		quad.call(point.call(0, j, -1.0), point.call(0, j, 1.0), point.call(0, j + 1, 1.0), point.call(0, j + 1, -1.0), Vector2.ZERO)
		quad.call(point.call(cols, j, 1.0), point.call(cols, j, -1.0), point.call(cols, j + 1, -1.0), point.call(cols, j + 1, 1.0), Vector2.ZERO)
	st.index()
	st.generate_normals()
	return st.commit()

# --- the walls above the panelling: posts under the ribs, and the feast banners

func _walls() -> void:
	var holder := Node3D.new()
	holder.name = "HallWalls"
	room.add_child(holder)
	var dark := Castle.mat("dark")
	for p in POSTS:
		var into := -1.0 if p[1] > 4.0 else 1.0
		Castle.box(holder, Vector3(p[0] - 0.11, 1.26, p[1]), Vector3(p[0] + 0.11, 4.1, p[1] + into * 0.08), dark)
	var gold := Castle.plain(Color("b8954e"), 0.5)
	gold.metallic = 0.3
	var iron := Castle.plain(Color("4a4744"), 0.55)
	for b in BANNERS:
		var into := -1.0 if b[1] > 4.0 else 1.0      # from the wall into the hall
		var turn := PI if into < 0.0 else 0.0
		var face := Node3D.new()
		face.position = Vector3(b[0], 0.0, b[1] + into * 0.07)
		face.rotation.y = turn
		holder.add_child(face)
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = b[2]
		cloth.roughness = 0.88
		cloth.rim_enabled = true
		cloth.rim = 0.35
		cloth.rim_tint = 0.5
		Castle.part(face, _folds(0.86, 2.0, 3, 0.8, 0.32, 6), cloth, Vector3(0, 2.95, 0))
		Castle.box(face, Vector3(-0.53, 3.95, -0.02), Vector3(0.53, 3.99, 0.02), iron)      # the rod, and its brackets into the wall
		for x in [-0.5, 0.5]:
			Castle.box(face, Vector3(x - 0.015, 3.94, -0.07), Vector3(x + 0.015, 3.97, 0.0), iron)
		Castle.box(face, Vector3(-0.43, 3.72, 0.03), Vector3(0.43, 3.77, 0.045), gold)      # a gold band under the rod
		var disc := CylinderMesh.new()      # the roundel: the castle's moon on each house colour
		disc.top_radius = 0.17
		disc.bottom_radius = 0.17
		disc.height = 0.012
		disc.radial_segments = 20
		disc.rings = 0
		var r := Castle.part(face, disc, gold, Vector3(0, 2.95, 0.05))
		r.rotation.x = PI / 2
		var moon := CylinderMesh.new()
		moon.top_radius = 0.13
		moon.bottom_radius = 0.13
		moon.height = 0.014
		moon.radial_segments = 20
		moon.rings = 0
		var m := Castle.part(face, moon, cloth, Vector3(0.06, 2.98, 0.052))      # a crescent, cut by the cloth's own colour
		m.rotation.x = PI / 2

# --- the minstrel's gallery: the lute on its stool, and the chest of music

func _gallery() -> void:
	var group: Node3D = room.nodes.n857
	for c in group.get_children():
		if c is MeshInstance3D and not str(c.name) in room.data.named.strings:
			c.visible = false
	group.position = LUTE_AT
	group.rotation = Vector3(0, PI / 2.0, 0)      # its face (-z) to the gallery's walk
	var dark := Castle.mat("dark")
	# a three-legged stool
	Castle.part(group, Castle.lathe([Vector2(0, 0.43), Vector2(0.19, 0.43), Vector2(0.205, 0.45), Vector2(0.19, 0.472), Vector2(0, 0.478)]), dark)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		Castle.part(group, Castle.tube(PackedVector3Array([Vector3(cos(a) * 0.16, 0.01, sin(a) * 0.16), Vector3(cos(a) * 0.1, 0.44, sin(a) * 0.1)]), 0.019, 12), dark)
	var held := Node3D.new()      # the lute leans back a little, as it sits
	held.transform = Transform3D(Basis.from_euler(Vector3(0.14, 0, 0.1)), Vector3(0.0, 0.72, 0.02))
	group.add_child(held)
	var spruce := Castle.plain(Color("c89456"), 0.5)
	var maple := Castle.plain(Color("7a4422"), 0.45)
	var ebony := Castle.plain(Color("2a1a10"), 0.5)
	# the pear-shaped bowl, its flat soundboard, the rose, the bridge, the neck and its bent-back peg box
	var back := _pear(0.17, 0.5, 0.15)
	Castle.part(held, back[0], maple)
	Castle.part(held, back[1], spruce, Vector3(0, 0, -0.001))
	var rose := Castle.part(held, Castle.lathe([Vector2(0, 0), Vector2(0.043, 0), Vector2(0.043, 0.003), Vector2(0, 0.004)]), ebony, Vector3(0, 0.02, -0.002))
	rose.rotation.x = -PI / 2.0
	Castle.soft_box(held, Vector3(-0.06, -0.13, -0.014), Vector3(0.06, -0.11, 0.0), 0.006, ebony)
	Castle.soft_box(held, Vector3(-0.025, 0.2, -0.008), Vector3(0.025, 0.55, 0.026), 0.009, ebony)
	var head := Node3D.new()
	head.position = Vector3(0, 0.545, 0.01)
	head.rotation.x = 1.0
	held.add_child(head)
	Castle.soft_box(head, Vector3(-0.028, -0.005, -0.016), Vector3(0.028, 0.15, 0.014), 0.009, maple)
	for k in 6:
		var y := 0.025 + (k / 2) * 0.045
		var s := -1.0 if k % 2 == 0 else 1.0
		Castle.part(head, Castle.tube(PackedVector3Array([Vector3(s * 0.025, y, 0), Vector3(s * 0.07, y, 0)]), 0.006, 8), ebony)
		Castle.soft_box(head, Vector3(s * 0.062 - 0.008, y - 0.013, -0.006), Vector3(s * 0.062 + 0.008, y + 0.013, 0.006), 0.005, ebony)
	for k in room.data.named.strings.size():
		var s: Node3D = room.nodes[room.data.named.strings[k]]
		s.transform = held.transform * Transform3D(Basis.from_scale(Vector3(1.0, 0.9, 1.0)), Vector3(-0.015 + k * 0.01, 0.215, -0.018))
		strings.append([s, s.position, held.transform.basis.x])
	room.nodes.n870.position = Vector3(0, 1.0, -0.45)
	room.data.ix[LUTE].pos = [LUTE_AT.x - 0.1, LUTE_AT.y + 0.85, LUTE_AT.z]
	room.data.ix[LUTE].box = [LUTE_AT + Vector3(-0.05, 0.8, 0), Vector3(0.22, 0.55, 0.26)]
	# the chest, as a travelling trunk against the wall
	room.nodes.n871.visible = false
	var chest := Node3D.new()
	chest.name = "chest of music"
	room.add_child(chest)
	Castle.trunk(chest, CHEST_AT, -PI / 2.0, Vector3(0.62, 0.36, 0.4), Castle.hide(Color("6a332a")), Castle.hide(Color("3a2418")), Castle.plain(Color("e9dcbc"), 0.95))
	room.data.ix[CHEST].pos = [CHEST_AT.x - 0.15, CHEST_AT.y + 0.35, CHEST_AT.z]
	room.data.ix[CHEST].box = [CHEST_AT + Vector3(0, 0.22, 0), Vector3(0.22, 0.24, 0.33)]

## [the bowl, the soundboard] of a lute: a pear w half-wide and h high, bulging `deep` toward +z, its face flat at z 0
func _pear(w: float, h: float, deep: float) -> Array:
	var rows := 16
	var sides := 16
	var outline := func(j: int) -> Vector2:      # [half width, height]
		var v := float(j) / rows
		var wide := w * pow(sin(PI * clampf(v, 0.0, 1.0)), 0.55) * (1.0 - 0.62 * v * v)
		return Vector2(maxf(wide, 0.024 if j == rows else 0.0), -h * 0.42 + h * 0.84 * v)
	var meshes := []
	for face in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var point := func(i: int, j: int) -> Vector3:
			var o: Vector2 = outline.call(j)
			var a := PI * i / sides
			return Vector3(cos(a) * o.x, o.y, sin(a) * o.x * deep / w if face == 0 else 0.0)
		for j in rows:
			for i in sides:
				var a: Vector3 = point.call(i, j)
				var b: Vector3 = point.call(i + 1, j)
				var c: Vector3 = point.call(i + 1, j + 1)
				var d: Vector3 = point.call(i, j + 1)
				for p in ([a, b, c, a, c, d] if face == 0 else [a, d, c, a, c, b]):
					st.set_uv(Vector2(p.x, p.y))
					st.add_vertex(p)
		st.index()
		st.generate_normals()
		meshes.append(st.commit())
	return meshes

func owns(i: int) -> bool:
	return i == LUTE

func take(_i: int) -> void:
	if playing:
		_hush()
		room.say("The lute settles with a last soft string.", 3.2)
		return
	playing = true
	song_t = 0.0
	song_i = 0
	song_next = 0.1
	lute.play()
	room.labels[LUTE] = "quiet the lute"
	_discover(WOKE, "The self-playing lute in the minstrel’s gallery: it plays folk tunes at supper. (Songs heard: Wren’s Reel.)")

func _hush() -> void:
	playing = false
	lute.stop()
	room.labels[LUTE] = "wake the lute"

## the room's soft music makes way while the lute plays (music.gd)
func tune_playing() -> bool:
	return playing

func _play(dt: float) -> void:
	if not playing:
		return
	song_t += dt
	var out := lute.get_stream_playback() as AudioStreamPlaybackPolyphonic
	while song_i < SONG.size() and song_t >= song_next:
		var note: Array = SONG[song_i]
		if out != null:
			var harp: AudioStreamWAV = load("res://scripts/music.gd").sample("harp", 5)      # middle C, plucked
			var rate := 293.66 / 261.63 * pow(2.0, note[0] / 12.0)
			out.play_stream(harp, 0.0, -3.0, rate)
			if song_i % 4 == 0:
				out.play_stream(harp, 0.0, -6.0, rate / 2.0)
		plucked += 1
		song_next += note[1] * BEAT
		song_i += 1
	if song_i >= SONG.size() and song_t > song_next + 1.2:
		_hush()

# --- the flames: each candle's recorded glow gets a bright heart, and the hearth its tongues of fire

func _flames() -> void:
	for g in room.data.glows:
		var n: Node3D = room.nodes.get(g.n)
		var warm: bool = g.color[0] > 0.98 and g.color[2] > 0.98      # not the blue candle's
		if n != null and warm and not g.n in room.data.named.hearthFlames:
			Castle.glow(n, Vector2(0.34, 0.4), Vector3(1.0, 0.8, 0.42), 4.0, 0.9, Vector3.ZERO, "heart")
	var shader: Shader = load("res://shaders/fire.gdshader")
	for f in [[Vector2(1.2, 1.15), Vector3(-0.03, 0.0, 0.04), 2.4], [Vector2(0.8, 0.8), Vector3(0.12, 0.0, -0.14), 1.8]]:
		var q := QuadMesh.new()
		q.size = f[0]
		q.center_offset = Vector3(0, -f[0].y / 2.0, 0)      # turned over below: the shader's flames rise from v 0
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("heat", f[2])
		var i := Castle.part(room, q, m, HEARTH_AT + f[1])
		i.rotation.z = PI
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.set_meta("soft", "fire")
		tongues.append(i)

# --- the floating candles: they hang under the roof after sunset, drift, and come when called, by way of the arch

func _floaters() -> void:
	var names: Array = room.data.named.floaters
	var flames: Array = room.data.named.flames
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	for i in names.size():
		var wax: Node3D = room.nodes[names[i]]
		var flame: Node3D = room.nodes[flames[i]]
		room.sways.erase(names[i])
		room.sways.erase(flames[i])
		# small things that never stop moving cast no shadow, or every lamp draws its shadow again in every frame (FWI-134)
		for m in wax.find_children("*", "GeometryInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# how big its flame was drawn (the recording's own sway, which the drifting here replaces)
		var size := Vector3(0.09, 0.18, 1.0)
		for s in room.data.sways:
			if s.n == flames[i]:
				size = Vector3(s.k[0][7], s.k[0][8], 1.0)
		floaters.append({"wax": wax, "flame": flame, "name": flames[i], "home": wax.position, "tall": flame.position.y - wax.position.y, "size": size, "a": i, "ph": rng.randf() * 6.0})

## where candle `f` is when the call has reached it `s` of the way (0 under the roof, 1 over the table for two): down to
## the arch, under it and under the alcove's lintel, then up to its own place
func candle_at(f: Dictionary, s: float, t: float) -> Vector3:
	var a: int = f.a
	var drift := Vector3(sin(t * 0.35 + f.ph) * 0.22, sin(t * 0.5 + f.ph * 2.0) * 0.1, cos(t * 0.3 + f.ph) * 0.2)
	var home: Vector3 = f.home + drift
	var side := ((a % 5) - 2) * 0.11
	var near_ := Vector3(ALCOVE.x + side, 1.86 + (a % 3) * 0.04, 0.85)
	var through := Vector3(ALCOVE.x + side, 1.8 + (a % 3) * 0.03, -1.1)
	var r := 0.25 + (a % 5) * 0.09
	var over := Vector3(ALCOVE.x + cos(a * 2.4) * r, 2.12 + (a % 4) * 0.2, ALCOVE.y + sin(a * 2.4) * r) + drift * 0.12
	if s < 0.66:
		var k := s / 0.66
		return home.lerp(near_, k) + Vector3(0, sin(k * PI) * 0.3, 0)
	if s < 0.83:
		return near_.lerp(through, (s - 0.66) / 0.17)
	return through.lerp(over, smoothstep(0.0, 1.0, (s - 0.83) / 0.17))

func _float(dt: float) -> void:
	gather += (gather_to - gather) * minf(1.0, dt * 0.55)
	var on := night or candles_on
	if on != lit:
		lit = on
		for f in floaters:
			f.flame.visible = on
			room._look(f.name, 1.0 if on else 0.0, 0.0)
	var passing := false
	var t: float = room.clock
	for f in floaters:
		# one after another
		var s := smoothstep(0.0, 1.0, clampf(gather * 1.45 - (f.a % 8) * 0.062, 0.0, 1.0))
		var at := candle_at(f, s, t)
		f.wax.position = at
		f.flame.position = at + Vector3(0, f.tall, 0)
		f.flame.visible = lit
		var k := 1.0 + 0.1 * sin(t * 9.0 + f.ph * 3.0) + 0.06 * sin(t * 17.0 + f.ph)
		f.flame.scale = f.size * Vector3(2.0 - k, k, 1.0)
		passing = passing or (s > 0.4 and s < 0.95)
	# a drawn curtain stirs aside to let them by
	var shut: bool = str(room.labels[CURTAIN]).begins_with("draw back") and not room.busy(CURTAIN)
	parted += ((1.0 if passing and shut else 0.0) - parted) * minf(1.0, dt * 3.0)
	for d in drapes:
		d[0].position.x = d[1] * 0.5 * parted
		d[0].scale.x = 1.0 - 0.55 * parted

## the five hall lights are the floating candles' own: as bright as a night's, wherever the candles are, and out with them
func _hall_lights() -> void:
	for st in room.data.ix[CANDLES].steps:
		st.lights = []      # worked out below instead, so that an hour chosen meanwhile cannot undo it

func _light_hall() -> void:
	var rain: Dictionary = room.data.moods[1].lights
	var g := smoothstep(0.0, 1.0, gather)
	var i := 0
	for n in GATHERED:
		var l: Light3D = room.lights[n]
		var e: float = rain[n].intensity * room.tune.light / PI if lit else 0.0
		l.light_energy = e * lerpf(1.0, GATHERED[n], g) * (0.94 + 0.06 * sin(room.clock * 7.0 + i))
		l.visible = l.light_energy > 0.001
		i += 1

# --- what you hear close by: the side hearth, and the rain on the alcove's window

func _sounds() -> void:
	var poly := AudioStreamPolyphonic.new()
	poly.polyphony = 24
	lute.stream = poly
	lute.bus = &"Effects"
	lute.unit_size = 5.0
	lute.max_distance = 30.0
	lute.position = LUTE_AT + Vector3(0, 0.9, 0)
	room.add_child(lute)
	for p in [[fire, "res://audio/wings/fire/fire_hearth.ogg", Vector3(8.2, 0.5, 7.5), -7.0, 2.5, 16.0], [drips, "res://audio/wings/rain/rain_window_drizzle.ogg", Vector3(1.7, 1.6, -3.9), -13.0, 1.2, 5.0]]:
		var player: AudioStreamPlayer3D = p[0]
		var s: AudioStreamOggVorbis = load(p[1])
		s.loop = true
		player.stream = s
		player.bus = &"Ambience"
		player.position = p[2]
		player.volume_db = p[3]
		player.unit_size = p[4]
		player.max_distance = p[5]
		room.add_child(player)
		player.play(fmod(Settings.clock_at(s), s.get_length()))

# --- the still pieces drawn together, by look and by where they stand

func _draw_together() -> void:
	var moving := {}
	var d: Dictionary = room.data
	for t in d.ix:
		for s in t.steps:
			for tr in s.tracks:
				moving[tr.n] = true
	for k in ["sways", "spins", "lights", "glows", "sprites", "points", "lines", "instances"]:
		for e in d[k]:
			moving[e.n] = true
	for m in d.moods:
		for n in m.looks:
			moving[n] = true
	for k in d.named:
		if k != "chairs":
			for n in d.named[k]:
				moving[n] = true
	for n in d.hidden:
		moving[n] = true
	for n in PANES:
		moving[n] = true
	var still := []
	for m in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or m.has_meta("soft"):
			continue
		var at: Node = m
		var stays := true
		while at != room:
			stays = stays and not moving.has(str(at.name)) and str(at.name) != "Polish"      # (the polish layer's things are the castle's, counted with what it lays in the hall)
			at = at.get_parent()
		for s in m.mesh.get_surface_count():
			var look: Material = m.get_active_material(s)
			stays = stays and look is BaseMaterial3D and look.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		if stays and m.get_child_count() == 0:
			still.append(m)
	before = still.size()
	# the exporter gave every piece its own copy of a look: one of each is enough
	var looks := {}
	for m in still:
		for s in m.mesh.get_surface_count():
			var look: BaseMaterial3D = m.get_active_material(s)
			var key := [look.albedo_color, look.albedo_texture, look.roughness, look.metallic, look.emission_enabled, look.emission, look.emission_energy_multiplier,
				look.emission_texture, look.cull_mode, look.shading_mode, look.uv1_scale, look.uv1_offset, look.uv1_triplanar, look.vertex_color_use_as_albedo]
			if not looks.has(key):
				looks[key] = look
			if m.material_override == null:
				m.set_surface_override_material(s, looks[key])
			else:
				m.material_override = looks[key]
		if m.mesh.get_aabb().size.length() < 0.12:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	after = Castle.merge(room, still, 4.0).size()

# --- every frame

func _process(dt: float) -> void:
	_floors()
	_offer_seat()
	if heart_in > 0.0:
		heart_in -= dt
		if heart_in <= 0.0:
			_discover("Someone carved a small heart into the back of this chair, long ago.", "The ladder-back chair with a carved heart.")
	_float(dt)
	_light_hall()
	_play(dt)
	for k in strings.size():
		var s: Array = strings[k]
		s[0].position = s[1] + s[2] * (sin(room.clock * 90.0 + k * 2.0) * 0.0016 if playing else 0.0)
	room.lights.n870.visible = playing
	room.lights.n870.light_energy = (1.4 + sin(room.clock * 14.0) * 0.4) / PI * room.tune.light if playing else 0.0
	var burning: bool = str(room.labels[HEARTH]).begins_with("bank")
	fire.volume_db = move_toward(fire.volume_db, -7.0 if burning else -30.0, dt * 20.0)
	blaze = move_toward(blaze, 1.0 if burning else 0.0, dt * 1.2)
	for f in tongues:
		f.visible = blaze > 0.02
		f.material_override.set_shader_parameter("u_level", 0.95 * blaze)

# --- the room's own check, run by wing_check.gd

func check(c: Node) -> void:
	CastleTime.set_hour(room, 21.0, false)      # evening, held: the castle clock (rhythm.gd) dims and lights the candles by the hour
	await c.wait(3.0)
	c.ok("the still pieces are drawn together", before > 600 and after > 0 and after < before / 4, "%d pieces into %d" % [before, after])
	# the hall's own build, and what the castle lays in it since (found things, little collectibles, the polish layer's floor things, doors, the hidden ways, the season's decorations), each to its budget
	var ours := [0, 0]
	var laid := [0, 0]
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or m.has_meta("soft") or m.has_meta("joined_up") or m.skin != null:      # (drawn as part of a joined mesh, fewer_draws.gd; and who is at table when is the hour's affair)
			continue
		var top: Node = m
		while top.get_parent() != room and top.get_parent() != null:
			top = top.get_parent()
		var which: Array = laid if str(top.name) in ["DiscoverThings", "Polish", "TrinketThings", "FewerDraws", "Season"] or str(top.name).begins_with("door") or str(top.name).begins_with("Way ") else ours
		which[0] += 1
		which[1] += m.mesh.get_faces().size() / 3
	c.ok("the room is within what a frame can draw", ours[0] < 340 and ours[1] < 100000, "%d meshes, %d triangles" % ours)
	c.ok("and so is what the castle lays in it", laid[0] < 300 and laid[1] < 40000, "%d meshes, %d triangles" % laid)
	c.ok("the hearth burns with flames while it is lit", tongues.size() == 2 and (not str(room.labels[HEARTH]).begins_with("bank") or tongues[0].visible and blaze > 0.9), [blaze, room.labels[HEARTH]])
	c.ok("a floating candle's flame is a candle flame's size", floaters.all(func(f): return f.size.y > 0.1 and f.size.y < 0.3), floaters[0].size)
	c.ok("24 chairs, one with the carved heart", chairs.size() == 24 and chairs.filter(func(x): return x.heart).size() == 1)
	c.ok("the Tree Court is past all four windows", views.size() == 4 and views.all(func(m): return m.get_shader_parameter("court") == 1.0))
	var short := ROUND.keys().filter(func(k): return rounded.get(k, 0) != ROUND[k][2])
	c.ok("every rough cup, plate, candlestick, candle and baluster was made again", short.is_empty() and rounded.get("pumpkin", 0) == 3 and rounded.get("floating candle", 0) == 30, [short, rounded])
	var dear := ROUND.keys().filter(func(k): return Castle.lathe(ROUND[k][3].map(func(p): return Vector2(p[0], p[1])), SIDES).get_faces().size() / 3 > 300)
	var gourd := _pumpkin(0.15).get_faces().size() / 3
	c.ok("each has 24 to 32 sides and stays within the budget for its size", SIDES >= 24 and SIDES <= 32 and dear.is_empty() and gourd >= 300 and gourd <= 600, [dear, gourd])
	var cloth: StandardMaterial3D = room.nodes.n896.get_active_material(0)
	CastleTime.set_hour(room, 20.0)      # the evening, when the castle has its candles lit (rhythm.gd): the moods above left it at dawn
	await c.wait(1.0)
	c.ok("the table for two has a calm cloth, softly lit", cloth.albedo_color == CLOTH and cloth.albedo_color.v < 0.65 and TABLE_CANDLES.all(func(n): return room.lights[n].light_energy > 0.05 and room.lights[n].light_energy < 0.5),
		[cloth.albedo_color, TABLE_CANDLES.map(func(n): return room.lights[n].light_energy)])
	await _check_stair(c)
	await _check_seats(c)
	await _check_candles(c)
	await _check_lute(c)
	await _prompts(c)

func _stand(at: Vector2, level: int, yaw: float, pitch: float) -> void:
	me.level = level
	me.pos = at
	me.yaw = yaw
	me.pitch = pitch
	me._stand_height()
	me._place()

## is there a way on foot across one floor
func _joined(level: int, from: Vector2, to: Vector2) -> bool:
	var g: Dictionary = room.data.grid
	var start := Vector2i(roundi((from.x - g.x0) / g.cell), roundi((from.y - g.z0) / g.cell))
	var seen := {start: true}
	var todo := [start]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = at + d
			var q := Vector2(g.x0 + n.x * g.cell, g.z0 + n.y * g.cell)
			if not seen.has(n) and me.cell(q.x, q.y, level):
				if q.distance_to(to) < 0.12:
					return true
				seen[n] = true
				todo.append(n)
	return false

func _check_stair(c: Node) -> void:
	_stand(Vector2(9.85, 7.0), 0, -PI / 2.0, 0.1)
	await c.frames(3)
	var last: float = me.position.y
	var last_x: float = me.pos.x
	var jump := 0.0      # the steepest the eye rises for a metre walked: the stair's own slope is about 0.7; a step would be far more
	var worst := []
	var t := 0.0
	c.press(KEY_W, true)
	while t < 5.0 and me.pos.x < 14.7:
		await c.frames(1)
		t += c.get_process_delta_time()
		var dx: float = absf(me.pos.x - last_x)      # judged by the ground covered, not by the frame's delta, which jitters under load
		if dx > 0.25:
			var rate: float = absf(me.position.y - last) / dx
			if rate > jump:
				jump = rate
				worst = [me.pos, me.level, me.floor_y]
			last = me.position.y
			last_x = me.pos.x
	c.press(KEY_W, false)
	await c.frames(4)
	c.ok("W walks up the oak stair to the gallery", me.level == 1 and absf(me.floor_y - GY) < 0.05 and me.pos.x > 14.3, [me.pos, me.level, me.floor_y])
	c.ok("the climb is smooth (the eye never rises more than 1.2 m for a metre walked)", jump < 1.2, [jump, worst])
	await c.shot("gallery_head")
	c.ok("the gallery can be walked to the lute", _joined(1, Vector2(14.6, 7.0), Vector2(14.75, 2.5)))
	c.ok("and to the chest of music", _joined(1, Vector2(14.6, 7.0), Vector2(14.8, 6.5)))
	c.ok("the hall can be walked from the door to the kitchen, the alcove's curtain and the stair", _joined(0, Vector2(14.9, 4.0), Vector2(1.0, 3.0)) and _joined(0, Vector2(14.9, 4.0), Vector2(1.7, 0.8)) and _joined(0, Vector2(14.9, 4.0), Vector2(11.0, 7.2)))
	_stand(Vector2(14.5, 7.05), 1, PI / 2.0, -0.2)
	c.press(KEY_W, true)
	t = 0.0
	while t < 5.0 and me.pos.x > 9.5:
		await c.frames(1)
		t += c.get_process_delta_time()
	c.press(KEY_W, false)
	await c.frames(4)
	c.ok("and down again", me.level == 0 and absf(me.floor_y) < 0.06 and me.pos.x < 9.95, [me.pos, me.level, me.floor_y])
	_stand(Vector2(14.8, 7.0), 0, PI / 2.0, 0.0)
	c.press(KEY_W, true)
	await c.wait(1.5)
	c.press(KEY_W, false)
	await c.frames(2)
	c.ok("under the gallery the stair's end is solid", me.level == 0 and me.pos.x > 14.2 and me.floor_y < 0.05, [me.pos, me.level, me.floor_y])
	c.ok("wool underfoot in the alcove, stone at the hearth, boards elsewhere", step_sound(Vector2(1.7, -2.0), 0) == ["../footstep_rug_%d", 4] and step_sound(Vector2(8.2, 7.1), 0) == ["foley/footstep_stone_%d", 5] and step_sound(Vector2(8.0, 1.5), 0).is_empty())

## each chair that is offered is the one you are by, and sitting puts your eye over it
func _check_seats(c: Node) -> void:
	var wrong := []
	for i in [0, 1, HEART, 11, 22, 23]:
		var chair: Dictionary = chairs[i]
		var away: float = -1.0 if chair.side == 0 else 1.0
		_stand(Vector2(chair.x, chair.z + away * 0.95), 0, 0.0 if chair.side == 1 else PI, -0.7)
		await c.frames(5)
		var label: String = str(room.labels[SIT])
		if me.target != SIT or near_chair != i or label.contains("heart") != bool(chair.heart):
			wrong.append([i, "offered", me.target, near_chair, label, me.pos])
			continue
		await c.tap(KEY_E)
		await c.wait(1.2)
		if me.seat.is_empty() or Vector2(me.position.x, me.position.z).distance_to(Vector2(chair.x, chair.z)) > 0.12 or str(room.hint.text) != "E   get up":
			wrong.append([i, "sat", me.position, room.hint.text])
		if i == HEART:
			await c.shot("sat_heart")
		await c.tap(KEY_E)
		await c.wait(0.8)
		if not me.seat.is_empty() or not me.cell(me.pos.x, me.pos.y, 0):
			wrong.append([i, "got up", me.pos])
	c.ok("you sit in the chair you are by, the heart's one saying so, and get up again", wrong.is_empty(), wrong)
	c.ok("the heart is a discovery", room.secrets.keys().any(func(k): return "heart" in k))

func _check_candles(c: Node) -> void:
	_stand(Vector2(1.7, -1.15), 0, 0.0, 0.0)
	room.set_mood(1, true)
	# start from the candles up and the curtain drawn, whatever the walk round the room left
	if not str(room.labels[CURTAIN]).begins_with("draw back"):
		room.use(CURTAIN)
		await c.settle()
		_stand(Vector2(1.7, -1.15), 0, 0.0, 0.0)
	if str(room.labels[CANDLES]).begins_with("send"):
		room.use(CANDLES)
		await c.settle()
	gather_to = 0.0
	gather = 0.0
	await c.frames(5)
	c.ok("the candles hang under the roof at night", lit and floaters.size() == 30 and floaters.all(func(f): return f.wax.position.y > 4.4 and f.flame.visible))
	var low := []
	for f in floaters:      # the whole way, at every step of it
		for k in 201:
			var p: Vector3 = candle_at(f, k / 200.0, room.clock)
			var top: float = p.y + f.tall + 0.1
			var lintel := p.z > -1.05 and p.z < -0.62 and (top > 2.45 or absf(p.x - ALCOVE.x) > 0.8)
			var arch := p.z >= -0.1 and p.z < 0.22 and (top > 2.8 or absf(p.x - ALCOVE.x) > 0.62)
			if lintel or arch:
				low.append([f.a, snappedf(k / 200.0, 0.01), p])
	c.ok("their way goes through the arch and under the alcove's lintel", low.is_empty(), low.slice(0, 4))
	var at_first: float = room.lights.n1062.global_position.z
	room.use(CANDLES)
	var stirred := 0.0
	var t := 0.0
	while t < 11.0:
		await c.wait(0.25)
		t += 0.25
		stirred = maxf(stirred, parted)
	await c.settle()
	var there := floaters.filter(func(f): return Vector2(f.wax.position.x, f.wax.position.z).distance_to(ALCOVE) < 0.8 and f.wax.position.y < 2.9).size()
	c.ok("called, the candles gather over the table for two", there == floaters.size(), "%d of %d" % [there, floaters.size()])
	c.ok("their light goes with them", room.lights.n1062.global_position.z < at_first - 3.0, [at_first, room.lights.n1062.global_position])
	c.ok("a drawn curtain stirs aside for them, and falls back", stirred > 0.4 and parted < 0.1, [stirred, parted])
	c.ok("and what you may do next says so", str(room.labels[CANDLES]).begins_with("send"), room.labels[CANDLES])
	await c.shot("candles_alcove")
	room.use(CANDLES)
	await c.wait(12.0)
	await c.settle()
	c.ok("sent back, they rise to their places", floaters.all(func(f): return f.wax.position.y > 4.4), floaters.filter(func(f): return f.wax.position.y <= 4.4).size())
	var day: int = room.data.moods.map(func(m): return m.id).find("time_day")
	candles_on = false
	CastleTime.set_hour(room, 12.0, false)
	room.set_mood(day, true)
	await c.wait(3.0)
	c.ok("by day the uncalled candles are out", not lit and floaters.all(func(f): return not f.flame.visible))
	CastleTime.set_hour(room, 21.0, false)
	room.set_mood(1, true)
	await c.wait(3.0)
	c.ok("and wake at night", lit and floaters.all(func(f): return f.flame.visible))

func _check_lute(c: Node) -> void:
	_stand(Vector2(14.55, 2.5), 1, -PI / 2.0, -0.45)
	await c.frames(5)
	c.ok("the lute is offered from the gallery", me.target == LUTE and room.hint.text == "E   wake the lute", [me.target, room.hint.text])
	await c.shot("lute")
	plucked = 0
	await c.tap(KEY_E)
	await c.wait(4.0)
	var music: Node = null
	for n in room.get_children():
		if n.get_script() != null and n.get_script().resource_path.ends_with("music.gd"):
			music = n
	c.ok("E wakes it and it plays by itself", playing and plucked > 5 and lute.playing and room.lights.n870.visible, plucked)
	c.ok("the room's music makes way", music != null and music.tune_of_the_room())
	c.ok("what E does is said", room.hint.text == "E   quiet the lute", room.hint.text)
	await c.tap(KEY_E)
	await c.wait(0.5)
	c.ok("E quiets it", not playing and not lute.playing and str(room.labels[LUTE]) == "wake the lute" and not music.tune_of_the_room())
	take(LUTE)
	var long := 0.0
	for n in SONG:
		long += n[1] * BEAT
	await c.wait(long + 3.0)
	c.ok("left alone it plays the tune through and settles", not playing and song_i == SONG.size(), [song_i, playing])
	me.level = 0

## what you face is what E does
func _prompts(c: Node) -> void:
	for p in [["the kitchen door", 0, Vector2(1.3, 3.0), Vector3(0.1, 1.2, 3.0)], ["the serving hatch beside it", 2, Vector2(1.3, 5.2), Vector3(0.1, 1.45, 5.2)],
			["the door to the Entrance Hall", 1, Vector2(14.4, 4.0), Vector3(15.95, 1.3, 4.0)], ["the hearth", HEARTH, Vector2(8.2, 6.4), Vector3(8.2, 0.5, 7.7)],
			["the seating chart", 6, Vector2(12.15, 3.0), Vector3(11.2, 0.79, 3.7)], ["the menu card beside it", 7, Vector2(12.15, 5.0), Vector3(11.0, 0.79, 4.3)],
			["the alcove curtain", CURTAIN, Vector2(1.7, 1.3), Vector3(1.7, 1.3, 0.15)], ["the blue candle", 13, Vector2(1.2, -1.45), Vector3(1.6, 1.15, -2.35)]]:
		_stand(p[2], 0, 0.0, 0.0)
		var d: Vector3 = p[3] - me.position
		me.yaw = atan2(-d.x, -d.z)
		me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await c.frames(4)
		c.ok("E is offered for " + p[0], me.cell(me.pos.x, me.pos.y, 0) and me.target == p[1], [room.labels[me.target] if me.target >= 0 else "nothing", me.cell(me.pos.x, me.pos.y, 0)])
