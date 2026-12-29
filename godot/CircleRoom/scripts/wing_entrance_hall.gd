extends Node
## The Entrance Hall (14 x 11 m since 3 Dec 2026) and its own moving parts (web/entrance-hall/room.js): the oak stair you walk up, the founders' portrait
## that wants their names and swings aside, the winched lantern, the compass needle, the guest book you sign, the rain
## at the great doors, and the rug, trunks and candelabra that furnish its middle (design bible row 68). Everything else
## plays back from the export.

const Castle := preload("res://scripts/castle.gd")
const Dress := preload("res://scripts/entrance_dress.gd")
const GreatStair := preload("res://scripts/great_stair.gd")
const DOORS := 0
const FOUNDERS := 1
const PASSAGE := 2
const FLAME := 8
const ROSE := 9
const TUBE := 12
const BOOK := 13
const GLASS := 14
const RIDES := [16, 17]      # the exporter's filmed stair: here you walk it
const BOOTS := Vector2(8.6, 10.5)     # the muddy boots stand by the wall, out of your way (the web leaves them underfoot)
const SWING := 1.45          # the portrait stops short of the console table (the web swings it through)
## the middle of the floor (row 68): a rug from the great doors' side up to the compass rose, travellers' trunks either
## side of it, and a candelabrum each side of the way to the stair's foot
const RUG := Rect2(6.0, 7.14, 2.0, 2.86)       # x, z, wide, deep; its fringes reach 6 cm past each end
const CANDELABRA := [Vector2(10.6, 4.3), Vector2(10.6, 6.22)]
## [middle, yaw, size, leather, off the floor, its label's two lines, where the label is: 1 or -1 hung at that end, 0 on the lid]
## The places are ones already in the castle's words (the library's globe knows the Salt Isles).
const TRUNKS := [[Vector2(5.1, 8.3), -0.22, Vector3(0.94, 0.44, 0.52), "oxblood", 0.0, ["WREN’S POINT", "keep dry"], 1],
	[Vector2(5.05, 8.28), 0.1, Vector3(0.62, 0.28, 0.38), "cedar", 0.44, ["THE SALT ISLES", "carry level"], 0],
	[Vector2(8.9, 8.6), 0.34, Vector3(0.78, 0.4, 0.46), "moss", 0.0, ["THE LIBRARY", "books, heavy"], -1]]
const TAG := Vector2(0.33, 0.165)     # a luggage label, big enough to read from a step away
const HATBOX := [Vector2(8.82, 8.57), 0.17, 0.2, 0.4]        # middle, radius, height, off the floor
const GY := 3.4              # the gallery floor
const STAIR := [12.15, 13.45, 5.0, 1.5]     # x from and to, foot z, head z
const ROWS := [[0, 1.52, 5.04], [1, 1.1, 1.44]]   # the stair's part of each floor: level, z from, z to
## what is outside, and how much of the room's own bounced light to keep, by mood (the web's numbers are for another renderer)
const OUTSIDE := {
	"drizzle": {"zen": Color(0.05, 0.07, 0.15), "hor": Color(0.17, 0.21, 0.32), "sea": Color(0.05, 0.08, 0.13), "shine": Color(0.62, 0.68, 0.85), "moon": 1.0, "sun": 0.0, "lamp": 1.0, "cloud": 0.5, "rain": 0.25, "fill": 1.3},
	"rain": {"zen": Color(0.06, 0.08, 0.14), "hor": Color(0.17, 0.20, 0.28), "sea": Color(0.05, 0.08, 0.12), "shine": Color(0.5, 0.55, 0.68), "moon": 0.5, "sun": 0.0, "lamp": 1.0, "cloud": 0.85, "rain": 0.6, "fill": 1.25},
	"storm": {"zen": Color(0.05, 0.06, 0.09), "hor": Color(0.14, 0.16, 0.20), "sea": Color(0.04, 0.06, 0.08), "shine": Color(0.4, 0.44, 0.5), "moon": 0.0, "sun": 0.0, "lamp": 1.0, "cloud": 1.0, "rain": 1.0, "fill": 1.15},
	"time_dawn": {"zen": Color(0.36, 0.42, 0.58), "hor": Color(0.88, 0.70, 0.64), "sea": Color(0.28, 0.36, 0.46), "shine": Color(1.0, 0.82, 0.7), "moon": 0.0, "sun": 0.5, "lamp": 0.6, "cloud": 0.5, "rain": 0.15, "fill": 1.0},
	"time_day": {"zen": Color(0.42, 0.58, 0.76), "hor": Color(0.76, 0.83, 0.88), "sea": Color(0.24, 0.40, 0.50), "shine": Color(1.0, 0.98, 0.9), "moon": 0.0, "sun": 0.0, "lamp": 0.0, "cloud": 0.7, "rain": 0.15, "fill": 1.05},
	"time_gold": {"zen": Color(0.42, 0.38, 0.58), "hor": Color(1.0, 0.70, 0.42), "sea": Color(0.36, 0.32, 0.42), "shine": Color(1.0, 0.75, 0.45), "moon": 0.0, "sun": 1.0, "lamp": 0.5, "cloud": 0.45, "rain": 0.1, "fill": 1.0},
}
const PANES := ["n276", "n293", "n393"]                      # the two tall windows and the fanlight
const PAINTED := ["n277", "n278", "n294", "n295", "n394", "n395", "n396", "n549"]   # the web's flat boards; n494: a second runner in the first one's place
const SAVE := "user://entrance_hall.cfg"
const MUMBLE := "One of the founders shifts in the frame and mumbles something about tea."

var room: Node3D
var me: Camera3D
var was_floor := 0.0
var open := 0.0              # how far the portrait has swung
var opening := false
var faces := []              # the portrait asleep, eyes open, yawning
var canvas: MeshInstance3D
var face_t := 0.0
var idle := 6.0
var asked := false
var needle := 0.4
var needle_to := 0.4
var stair: Node3D = null
var glass := 0
var lantern_lit := true      # the hanging lantern, until you snuff it
var signing := false
var signed := []
var storm := 0.0
var ask_box := PanelContainer.new()
var line := LineEdit.new()

func setup(r: Node3D) -> void:
	room = r
	me = r.player
	process_priority = 1      # after you have moved
	_stair()
	_furnish()
	_words()
	_faces()
	_rain()
	_outside()
	_room()
	preload("res://scripts/hall_vistas.gd").hall(self)      # the arches to the Library and the East Hall stand open
	_sconces()
	Dress.dress(self)
	preload("res://scripts/great_doors_dress.gd").dress(room)      # the great doors' ironwork, forged (not flat black bars)
	room.data.ix[DOORS].box = [Vector3(7, 1.55, 10.9), Vector3(1.15, 1.55, 0.06)]
	room.data.ix[FOUNDERS].box = [Vector3(4.0, 1.65, 0.06), Vector3(1.0, 1.35, 0.06)]
	room.data.ix[PASSAGE].box = [Vector3(4.0, 1.3, -0.2), Vector3(0.85, 1.2, 0.2)]
	room.data.ix[3].box = [Vector3(0.05, GY + 1.05, 0.8), Vector3(0.05, 1.05, 0.45)]
	# the web's cones are wide (0.5 to 0.65, up to 60 degrees off): prompts showed for the great doors while you faced the
	# coat rack, the oilskin on the windows. Every thing here is aimed at by its nearest point, so a narrower cone is fair
	for t in room.data.ix:
		if float(t.get("cone", 0.62)) > 0.0:
			t.cone = maxf(float(t.get("cone", 0.62)), 0.86)
	_ask()
	# what moves with the lantern or sways in the web room was saved as swaying: it is worked out here instead
	for n in ["n407", "n417", "n418", "n419", "n420"]:
		room.sways.erase(n)
	room.spins = room.spins.filter(func(s): return s.id != "n3")
	var f := ConfigFile.new()
	if not Slot.testing(self) and f.load(SAVE) == OK:
		signed = f.get_value("book", "signed", [])
	_book()
	# the Great Stair (FWI-319), through the arch in the west wall: built here, so the climb has no loading card
	stair = GreatStair.new()
	stair.setup(room)

# --- the oak stair: part of the floor, its height a ramp between the hall and the gallery

func _stair() -> void:
	var g: Dictionary = room.data.grid
	for r in ROWS:
		g.levels[r[0]].cells = _patched(g.levels[r[0]].cells, g, r)
	for t in room.data.ix:      # the floors the great doors bring have the stair as well
		for s in t.steps:
			if s.has("grid"):
				for r in ROWS:
					s.grid[r[0]] = _patched(s.grid[r[0]], g, r)
	# the web lets you brush closer than a body can: a hand's breadth more off the furniture, the rail and the door posts
	Castle.set_floor(room, 0, false, func(p: Vector2) -> bool:
		for r in [[0.2, 1.05, 0.6, 2.75], [0.2, 8.39, 0.66, 10.31], [11.76, 1.4, 11.92, 5.1]]:
			if p.distance_to(Vector2(clampf(p.x, r[0], r[2]), clampf(p.y, r[1], r[3]))) < 0.19:
				return not (p.x >= STAIR[0] - 0.01 and p.y < 5.05)
		return p.distance_to(Vector2(11.87, 5.06)) < 0.34 or p.distance_to(Vector2(2.2, 10.4)) < 0.62 or p.distance_to(BOOTS) < 0.3 or (p.y > 10.7 and p.y < 11.75 and absf(p.x - 7.0) > 0.85))
	var heights := []
	for j in int(ceil(g.nz / 2.0)):
		for i in int(ceil(g.nx / 2.0)):
			var x: float = i * g.cell * 2.0
			var z: float = j * g.cell * 2.0
			var on: bool = x > 11.9 and x < 13.8 and z > 1.5 and z < 5.2
			# 18 steps, walked as a slope, kept to the treads this sample stands for
			var h := 0.0
			if on:
				h = GY * clampf(((STAIR[2] - z) / (STAIR[2] - STAIR[3]) * 18.0 + 0.32) / 18.0, 0.0, 1.0)
				for r in [j * 2 - 1, j * 2, j * 2 + 1]:
					var zc: float = r * g.cell
					var top := GY * clampf(floorf((STAIR[2] - zc) / (STAIR[2] - STAIR[3]) * 18.0) + 1.0, 0.0, 18.0) / 18.0
					h = clampf(h, top - 0.18, top + 0.1)
			heights.append(h)
	g.heights = heights
	for i in RIDES:
		room.enabled[i] = false
		room.data.enabled[i] = false

func _patched(cells: String, g: Dictionary, r: Array) -> String:
	for j in range(roundi(r[1] / g.cell), roundi(r[2] / g.cell) + 1):
		for i in range(roundi(STAIR[0] / g.cell), roundi(STAIR[1] / g.cell) + 1):
			cells[j * int(g.nx) + i] = "1"
	return cells

## at the stair's head the hall's floor hands you to the gallery's, and back
func _floors() -> void:
	if me.pos.x > STAIR[0] - 0.1 and me.ride.is_empty():
		var to: int = me.level
		if me.level == 0 and me.pos.y < 1.535 and me.pos.y > 1.3:
			to = 1
			me.pos.y = 1.43
		elif me.level == 1 and me.pos.y > 1.44:
			to = 0
			me.pos.y = 1.55
		if to != me.level:
			me.level = to
			me.floor_y = was_floor
			me._place(0.016)
	was_floor = me.floor_y

# --- words and sounds the export could not keep

func _words() -> void:
	for t in room.data.ix:
		for s in t.steps:
			s.events = s.events.filter(func(e): return e.get("text", "") != MUMBLE)
			for e in s.events:
				if "boots" in e.get("text", ""):
					e.t = s.dur
	Castle.one_note(room)
	for i in [ROSE, TUBE, GLASS]:
		for s in room.data.ix[i].steps:
			s.events.push_front({"t": 0.0, "type": "sfx", "name": "../cup_clink_1", "db": -8.0, "rate": 1.8 if i == GLASS else 0.65})
	for s in room.data.ix[FLAME].steps:
		if str(s.label).begins_with("snuff"):
			s.events.push_front({"t": 0.0, "type": "sfx", "name": "candle/candle_blow_out", "db": -6.0, "rate": 1.0})

func secret(text: String) -> void:
	Castle.told(room, text)

func used(i: int, step: Dictionary) -> void:
	if stair != null and stair.used(i):
		return
	for c in candelabra:
		if c.thing == i:
			c.lit = str(step.label).begins_with("light")
	if i == FLAME:
		lantern_lit = str(step.label).begins_with("light")
	if i == ROSE:
		needle_to = -1.15 if needle_to > 0.0 else 0.4
	elif i == BOOK:
		signing = signed.is_empty()
	elif i == GLASS:
		glass += 1
		if glass == 2:      # from the third piece on
			for s in room.data.ix[GLASS].steps:
				s.events = [s.events[0], {"t": 0.0, "type": "toast", "text": "The bowl is still exactly as full. It never empties."}]

func _book() -> void:
	for s in room.data.ix[BOOK].steps:
		for e in s.events:
			if e.type == "read":
				if not e.has("plain"):
					e.plain = e.pages[0]
				var text: String = e.plain
				for d in signed:
					text += "\n• [i]You, %s[/i]\nHere, and glad of it.\n" % d
				e.pages = [text if not signed.is_empty() else text + "\n\n[i]E signs it and closes it.[/i]"]

# --- the middle of the floor: a rug, travellers' trunks and two candelabra

var flames_ := []        # the candelabra's flames, six to each
var candle_light := []
var candelabra := []     # {thing, lit, level} for each: you can snuff them and light them again
var tags := []           # the luggage labels' lettering, two lines to each
var paper := Castle.plain(Color("e9dcbc"), 0.95)      # the luggage labels
var wax := Castle.plain(Color("efe4c8"), 0.7)

func _furnish() -> void:
	var made := Node3D.new()
	made.name = "furnishings"
	room.add_child(made)
	_rug(made)
	var pieces := Node3D.new()
	made.add_child(pieces)
	var strap := Castle.hide(Color("3a2418"))
	var hides := {"oxblood": Castle.hide(Color("6a332a")), "cedar": Castle.hide(Color("86552f")), "moss": Castle.hide(Color("52663a"))}
	for t in TRUNKS:
		var g := Castle.trunk(pieces, Vector3(t[0].x, t[4], t[0].y), t[1], t[2], hides[t[3]], strap, paper)
		for c in g.get_children():      # the trunk's own little blank label makes way for one you can read
			if c.get_class() == "Node3D":
				c.free()
		_tag(made, pieces, g, t[2], t[5], t[6], strap)
	_hatbox(pieces, Vector3(HATBOX[0].x, HATBOX[3], HATBOX[0].y), HATBOX[1], HATBOX[2], Castle.hide(Color("b86a6e")), strap)
	for at in CANDELABRA:
		_candelabrum(made, pieces, at)
		_candle_thing(at)
	Castle.merge(made, pieces.find_children("*", "MeshInstance3D", true, false))
	pieces.free()
	# you walk round them; the rug you walk on
	Castle.set_floor(room, 0, false, func(p: Vector2) -> bool:
		for t in TRUNKS:
			var half := Vector2(t[2].x, t[2].z) / 2.0
			var u: Vector2 = (p - t[0]).rotated(t[1])
			if t[4] == 0.0 and u.distance_to(u.clamp(-half, half)) < 0.2:
				return true
		return CANDELABRA.any(func(at): return p.distance_to(at) < 0.37))

## wool: its picture on top, a bound edge that slopes to the flags, and a fringe at each end
func _rug(parent: Node3D) -> void:
	var wool := StandardMaterial3D.new()
	wool.albedo_texture = load("res://model/wings/tex/paint_rug.jpg")
	wool.albedo_color = Color(0.92, 0.9, 0.88)
	wool.roughness = 0.95
	var top := 0.009       # under the great doors as they swing
	var edge := [Vector3(RUG.position.x, top, RUG.position.y), Vector3(RUG.end.x, top, RUG.position.y), Vector3(RUG.end.x, top, RUG.end.y), Vector3(RUG.position.x, top, RUG.end.y)]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var points := []      # [point, uv], three to a triangle, wound clockwise from above
	for i in [0, 1, 2, 0, 2, 3]:
		points.append([edge[i], uvs[i]])
	var middle := Vector3(RUG.get_center().x, top, RUG.get_center().y)
	for i in 4:
		var j := (i + 1) % 4
		var a: Vector3 = edge[i]
		var b: Vector3 = edge[j]
		var oa := a + Vector3(signf(a.x - middle.x) * 0.012, 0.001 - top, signf(a.z - middle.z) * 0.012)
		var ob := b + Vector3(signf(b.x - middle.x) * 0.012, 0.001 - top, signf(b.z - middle.z) * 0.012)
		points.append_array([[a, uvs[i]], [oa, uvs[i]], [ob, uvs[j]], [a, uvs[i]], [ob, uvs[j]], [b, uvs[j]]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in points:
		st.set_normal(Vector3.UP)
		st.set_uv(p[1])
		st.add_vertex(p[0])
	var rug := Castle.part(parent, st.commit(), wool)
	rug.name = "rug"
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tassels := Node3D.new()
	parent.add_child(tassels)
	var thread := Castle.plain(Color("d9ccae"), 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 68
	for side in [-1.0, 1.0]:
		for k in 36:
			var long := rng.randf_range(0.04, 0.052)
			var b := Castle.box(tassels, Vector3(-0.008, 0.0, -long / 2.0), Vector3(0.008, 0.006, long / 2.0), thread)
			b.position = Vector3(RUG.position.x + 0.03 + k * (RUG.size.x - 0.06) / 35.0, 0.004, (RUG.position.y if side < 0.0 else RUG.end.y) + side * (0.008 + long / 2.0))
			b.rotation.y = rng.randf_range(-0.16, 0.16)
	for m in Castle.merge(parent, tassels.get_children()):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tassels.free()

## a trunk's luggage label, lettered, on its cord: hung from the handle at one end, or lying on the lid
func _tag(made: Node3D, pieces: Node3D, trunk: Node3D, size: Vector3, lines: Array, end: int, cord_: Material) -> void:
	var seam := size.y * 0.68
	var card: Transform3D      # in the trunk's own frame: x along the lines, y up them, z out of the card's face
	var cord := PackedVector3Array()
	if end == 0:      # on the lid, read from the middle of the hall (+x)
		var at := Vector3(0.06, size.y + 0.018, 0.0)
		card = Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), at)
		cord = PackedVector3Array([at + Vector3(0, -0.005, -TAG.x / 2.0 + 0.012), Vector3(0.1, size.y + 0.016, -0.18), Vector3(size.x / 2.0 + 0.006, size.y + 0.004, -0.13),
			Vector3(size.x / 2.0 + 0.036, seam - 0.08, -0.06)])
	else:
		# from the handle, its foot kicked out so that it faces up at you
		var lean := 0.55
		var up := Vector3(-end * sin(lean), cos(lean), 0.0)
		var out := Vector3(end * cos(lean), sin(lean), 0.0)
		var top := Vector3(end * (size.x / 2.0 + 0.052), seam - 0.088, 0.0)
		card = Transform3D(Basis(up.cross(out), up, out), top - up * TAG.y / 2.0)
		cord = PackedVector3Array([Vector3(end * (size.x / 2.0 + 0.036), seam - 0.08, 0.0), top - up * 0.012])
	var run := PackedVector3Array()
	for p in cord:
		run.append(trunk.transform * p)
	Castle.part(pieces, Castle.tube(run, 0.0045), cord_)
	var g := Node3D.new()
	g.transform = trunk.transform * card
	pieces.add_child(g)
	Castle.soft_box(g, Vector3(-TAG.x / 2.0, -TAG.y / 2.0, -0.008), Vector3(TAG.x / 2.0, TAG.y / 2.0, 0.0), 0.004, paper)
	var ink := FontVariation.new()      # the old face's strokes thickened, to read across a step
	ink.base_font = load(Castle.FONT)
	ink.variation_embolden = 0.7
	for k in lines.size():
		var l := Label3D.new()
		l.text = lines[k]
		l.font = ink
		l.font_size = 64
		# as large as the card allows, the place larger than the note under it
		var wide: float = l.font.get_string_size(lines[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		l.pixel_size = minf((TAG.x - 0.03) / wide, [0.001, 0.00072][k])
		l.modulate = Color(0.16, 0.08, 0.035)
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		made.add_child(l)
		l.transform = g.transform * Transform3D(Basis(), Vector3(0, [0.027, -0.04][k], 0.0012))
		tags.append(l)

## a candelabrum is a thing you use, as the hall's lantern is: each use plays the next of its two steps
func _candle_thing(at: Vector2) -> void:
	var i: int = room.data.ix.size()
	var steps := []
	for s in [["snuff the candelabrum", "light the candelabrum", "candle/candle_blow_out"], ["light the candelabrum", "snuff the candelabrum", "candle/wick_catch"]]:
		steps.append({"label": s[0], "dur": 0.4, "events": [{"t": 0.0, "type": "sfx", "name": s[2], "db": -6.0, "rate": 1.0}], "labels": {str(i): s[1]},
			"enabled": {}, "lights": [], "tracks": [], "mode": "walk", "level": 0})
	room.data.ix.append({"label": steps[0].label, "range": 2.1, "cone": 0.8, "level": 0, "loop": 0, "steps": steps,
		"pos": [at.x, 1.58, at.y], "box": [Vector3(at.x, 1.52, at.y), Vector3(0.06, 0.16, 0.24)]})
	for list in [room.labels, room.data.labels]:
		list.append(steps[0].label)
	for list in [room.enabled, room.data.enabled]:
		list.append(true)
	room.cursor.append(0)
	candelabra.append({"thing": i, "lit": true, "level": 1.0})

## a round hat box with its lid, ribbons and bow
func _hatbox(parent: Node3D, at: Vector3, r: float, h: float, paper: Material, ribbon: Material) -> void:
	var g := Node3D.new()
	g.position = at
	parent.add_child(g)
	var lid := h * 0.76
	Castle.part(g, Castle.lathe([Vector2(0, 0), Vector2(r - 0.012, 0), Vector2(r, 0.012), Vector2(r, lid)]), paper)
	Castle.part(g, Castle.lathe([Vector2(r, lid - 0.004), Vector2(r + 0.012, lid), Vector2(r + 0.012, h - 0.012), Vector2(r, h), Vector2(r * 0.6, h + 0.008), Vector2(0, h + 0.012)]), paper)
	for y in [lid - 0.006, 0.03]:
		Castle.part(g, Castle.lathe([Vector2(r, y), Vector2(r + 0.015, y + 0.004), Vector2(r + 0.015, y + 0.022), Vector2(r, y + 0.026)]), ribbon)
	var bow := PackedVector3Array()
	for k in 25:
		var t := TAU * k / 24.0
		bow.append(Vector3(0.07 * sin(t), h + 0.02 + 0.006 * absf(sin(t)), 0.035 * sin(t * 2.0)))
	Castle.part(g, Castle.tube(bow, 0.008), ribbon)

## a standing brass candelabrum, 1.6 m to its middle wick, its two arms spread along the stair's side of the hall
func _candelabrum(made: Node3D, parent: Node3D, at: Vector2) -> void:
	var g := Node3D.new()
	g.position = Vector3(at.x, 0, at.y)
	parent.add_child(g)
	var brass := Castle.mat("brass")
	Castle.part(g, Castle.lathe([Vector2(0, 0), Vector2(0.165, 0), Vector2(0.17, 0.022), Vector2(0.13, 0.034), Vector2(0.125, 0.056), Vector2(0.065, 0.072), Vector2(0.034, 0.115),
		Vector2(0.044, 0.14), Vector2(0.022, 0.17), Vector2(0.017, 0.58), Vector2(0.036, 0.615), Vector2(0.042, 0.65), Vector2(0.024, 0.69), Vector2(0.016, 0.72), Vector2(0.015, 1.16),
		Vector2(0.034, 1.19), Vector2(0.036, 1.235), Vector2(0.018, 1.27), Vector2(0.013, 1.4), Vector2(0, 1.4)]), brass)
	var cups := [[Vector3(0, 1.4, 0), 0.17]]
	for s in [-1.0, 1.0]:
		var arm := PackedVector3Array()
		for k in 11:
			arm.append(Vector3(0, 1.21, 0).bezier_interpolate(Vector3(0, 1.13, s * 0.09), Vector3(0, 1.17, s * 0.21), Vector3(0, 1.34, s * 0.2), k / 10.0))
		Castle.part(g, Castle.tube(arm, 0.011, 10), brass)
		var curl := PackedVector3Array()
		for k in 13:
			var t := TAU * 0.85 * k / 12.0
			var out := 0.032 * (1.0 - k / 20.0)
			curl.append(Vector3(0, 1.185 - out * cos(t), s * (0.062 + out * sin(t))))
		Castle.part(g, Castle.tube(curl, 0.006), brass)
		cups.append([Vector3(0, 1.33, s * 0.2), 0.14 if s < 0.0 else 0.122])
	for c in cups:
		var foot: Vector3 = c[0]
		var tall: float = c[1]
		var cup := Castle.part(g, Castle.lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.046, 0.016), Vector2(0.05, 0.026), Vector2(0.021, 0.024), Vector2(0.023, 0.048), Vector2(0.015, 0.05)], 24), brass)
		cup.position = foot
		var candle := Castle.part(g, Castle.lathe([Vector2(0.016, 0.03), Vector2(0.0155, tall + 0.03), Vector2(0.019, tall + 0.036), Vector2(0.012, tall + 0.043), Vector2(0, tall + 0.04)], 24), wax)
		candle.position = foot
		Castle.box(g, foot + Vector3(-0.0015, tall + 0.038, -0.0015), foot + Vector3(0.0015, tall + 0.052, 0.0015), Castle.mat("iron"))
		_flame(made, g.position + foot + Vector3(0, tall + 0.048, 0))
	var light := OmniLight3D.new()
	light.position = g.position + Vector3(0, 1.8, 0)
	light.light_color = Color(1.0, 0.68, 0.38)
	light.omni_range = 4.0
	light.omni_attenuation = 1.6
	light.light_specular = 0.4
	made.add_child(light)
	candle_light.append(light)

## a candle flame as the room's others are drawn: a soft glow standing on its wick, and a brighter heart
func _flame(parent: Node3D, wick: Vector3) -> void:
	flames_.append(Castle.glow(parent, Vector2(0.11, 0.17), Vector3(1.0, 0.42, 0.1), 1.5, 2.2, wick))
	flames_.append(Castle.glow(parent, Vector2(0.032, 0.068), Vector3(1.0, 0.82, 0.45), 5.0, 0.8, wick))

# they flicker, and are as strong as the hour makes the hall's other candles; a snuffed one dies at once, a lit one
# takes a moment to catch
func _candlelight(dt: float) -> void:
	var t: float = room.clock
	for c in candelabra:
		c.level = move_toward(c.level, 1.0 if c.lit else 0.0, dt * (2.5 if c.lit else 6.0))
	for i in flames_.size():
		var wick := i / 2
		var level: float = candelabra[i / 6].level
		var k := 1.0 + 0.09 * sin(t * 9.0 + wick * 1.7) + 0.06 * sin(t * 17.3 + wick * 4.1)
		flames_[i].scale = Vector3(2.0 - k, k, 1.0) * maxf(level, 0.001)
		flames_[i].visible = level > 0.01
	var like: Light3D = room.lights.n514      # the sconce by the library arch, as the hour sets it: the candelabrum is yours to light and snuff, not the castle's (rhythm.gd)
	for i in candle_light.size():
		var level: float = candelabra[i].level
		candle_light[i].light_energy = float(like.get_meta("energy", like.light_energy)) * level * (0.85 + 0.05 * sin(t * 7.0 + i * 2.3) + 0.03 * sin(t * 13.1 + i))
		candle_light[i].visible = like.visible and level > 0.01

# --- the founders

func owns(i: int) -> bool:
	return i == FOUNDERS

## the Great Stair's own things (its landings, seats, wren doors: everything west of the hall's wall, up and down the well) are
## walked, looked at and used by great_stair_check.gd (--stairwalk), which knows the spiral's floors; the hall's flood of its own
## floor cannot stand anywhere to look at them (wing_check.gd skips them)
func checked_elsewhere(i: int) -> bool:
	if stair == null or i < 0 or i >= room.data.ix.size():
		return false
	var t: Dictionary = room.data.ix[i]
	return t.has("pos") and float(t.pos[0]) < 0.0

func take(_i: int) -> void:
	if opening:
		room.say("“Mind the steps,” murmurs Ingrid, without opening her eyes.", 3.8)
		return
	if not asked:
		asked = true
		_face(1, 2.4)
		room.say("One eye opens. “Names,” the portrait mumbles. “If you’re asking politely… all of them.”", 5.2)
	ask_box.visible = true
	line.text = ""
	Slot.hold(self, true)
	line.grab_focus.call_deferred()

func _ask() -> void:
	ask_box.add_theme_stylebox_override("panel", room._card(Color(0.85, 0.72, 0.47)))
	var rows := VBoxContainer.new()
	var title := Label.new()
	title.text = "Say the three founders’ names"
	room._label(title, 20)
	rows.add_child(title)
	line.custom_minimum_size = Vector2(420, 0)
	line.add_theme_font_size_override("font_size", 20)
	rows.add_child(line)
	var foot := Label.new()
	foot.text = "Enter to say them, Esc to leave them dozing"
	room._label(foot, 16)
	rows.add_child(foot)
	ask_box.add_child(rows)
	room.ui.add_child(ask_box)
	ask_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ask_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ask_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	ask_box.visible = false
	line.text_submitted.connect(speak)

func _shut_ask() -> void:
	ask_box.visible = false
	line.release_focus()
	Slot.hold(self, false)

func _input(e: InputEvent) -> void:
	if ask_box.visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_shut_ask()

func speak(text: String) -> void:
	_shut_ask()
	var t := text.to_lower()
	var right := false
	for names in [["ansel", "ingrid", "corin"], ["wren", "marrow", "sallow"]]:
		right = right or names.all(func(n): return n in t)
	if right and not opening:
		opening = true
		_block()
		# the portrait stands out from the wall now: that is where it is looked at
		var tip := Vector3(cos(SWING), 0, sin(SWING))
		room.data.ix[FOUNDERS].pos = [0.9 + tip.x, 1.6, 0.06 + tip.z]
		room.data.ix[FOUNDERS].box = [Vector3(3.0, 1.65, 0.06) + tip, Vector3(0.14, 1.35, 1.0)]
		_face(1, 0.0)
		room.labels[FOUNDERS] = "look at the founders"
		room.sfx("foley/rocking_chair_creak_1", 0, -4.0, 1.0)
		room.sfx("foley/door_creak_open", 0, -8.0, 1.0)
		room._event({"type": "secret", "text": "The founders open their eyes and, with a sigh, swing aside on a hidden hinge. Behind them, a stair goes down.\n[font_size=15][i]noted in your journal[/i][/font_size]",
			"journal": "Portrait passage: say the founders' names (carved on the library hearth). A stair down to the courtyard."})
	elif t.strip_edges() != "":
		_face(2, 2.6)
		room.say("“Mmm?” The portrait yawns. “Not quite. Try… all three. Gently.”", 4.8)

# the swung portrait is in your way
func _block() -> void:
	var a := Vector2(3.0, 0.06)
	var b := a + Vector2(cos(SWING), sin(SWING)) * 2.1
	Castle.set_floor(room, 0, false, func(p: Vector2) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < 0.24)
	if me.level == 0:
		me._step_clear()

# the portrait asleep, with its eyes open and yawning (scripts/godot/paint_textures.py), in place of the web's plain figures
func _faces() -> void:
	canvas = room.nodes.get("n534")
	if canvas == null:
		return
	var m: BaseMaterial3D = canvas.mesh.surface_get_material(0).duplicate()
	canvas.set_surface_override_material(0, m)
	m.albedo_color = Color(1.2, 1.18, 1.15)      # old varnish, but the faces read across the hall
	room.nodes.n539.visible = false             # the web's pane of gloss over it
	m.roughness = 0.6
	m.metallic = 0.0
	for state in 3:
		faces.append(load("res://model/wings/tex/paint_founders_%d.jpg" % state))
	_face(0, 0.0)

func _face(state: int, seconds: float) -> void:
	if not faces.is_empty():
		canvas.get_surface_override_material(0).albedo_texture = faces[state]
	face_t = seconds

## the stair, the gallery and the newel's foot are oak and the rug is wool; the hall's own STEPS are its flags
func step_sound(at: Vector2, level: int) -> Array:
	if level == 0 and stair != null and stair.inside(at):
		return stair.step_sound(at)
	if level == 0 and RUG.has_point(at):
		return ["../footstep_rug_%d", 4]
	return ["foley/footstep_fir_%d", 4] if level == 1 or (at.x > STAIR[0] - 0.1 and at.y < 5.0) else []

# --- what is outside, and what the web room gets wrong

var views := []

func _outside() -> void:
	for n in PAINTED:
		room.nodes[n].visible = false
	var sh: Shader = load("res://shaders/hall_outside.gdshader")
	for n in PANES + ["sky"]:
		var m := ShaderMaterial.new()
		m.shader = sh
		views.append(m)
		if n == "sky":
			var ball := SphereMesh.new()
			ball.radius = 60.0
			ball.height = 120.0
			ball.radial_segments = 32
			ball.rings = 16
			var i := MeshInstance3D.new()
			i.mesh = ball
			i.material_override = m
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.position = Vector3(7, 0, 5.5)
			room.add_child(i)
		else:
			m.set_shader_parameter("glass", 1.0)
			room.nodes[n].material_override = m
			room.nodes[n].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _room() -> void:
	# the lantern's own cage does not black out the floor under it
	for m in room.nodes.n407.find_children("*", "MeshInstance3D", true, false) + [room.nodes.n415, room.nodes.n416]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_passage()
	for m in room.nodes.values():
		if m is MeshInstance3D and m.mesh != null:
			var size: Vector3 = m.mesh.get_aabb().size
			# the sea-glass bowl was turned over its own glass; the dent in the door hid the note pinned under it
			if absf(size.x - 0.32) < 0.01 and absf(size.y - 0.16) < 0.01 and absf(size.z - 0.32) < 0.02:
				m.rotation = Vector3.ZERO
				m.position.y = 0.165
			elif m.get_parent() == room.nodes.n371 and absf(size.x - 0.6) < 0.02 and size.y > 0.5:
				_dent(m)
	# the web leaves a gap between the stair's head and the gallery
	Castle.box(room, Vector3(11.9, 3.1, 1.38), Vector3(13.7, 3.4, 1.51), room.nodes.n249.mesh.surface_get_material(0))
	_hinges()
	for n in ["n443", "n444", "n445"]:
		_coat(room.nodes[n])
	room.lights.n418.light_size = 0.12
	room.lights.n418.shadow_blur = 1.6

# the dent a log left in the door: a hollow in the boards (the web's is a black disc)
func _dent(m: MeshInstance3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.4, 0.25)
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://model/wings/tex/paint_dent.png")
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 0.9
	m.mesh = quad
	m.material_override = look
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(m.position.x, 2.1, -0.053)
	m.rotation = Vector3(0, PI, 0.2)
	m.scale = Vector3.ONE

## the great doors turn clear of their posts and the terrace step, and the lantern rides its chain, in what is played back
func _hinges() -> void:
	for d in [["n310", 1.0], ["n371", -1.0]]:
		var at := Vector3(7.0 - 1.14 * d[1], 0.012, 10.9)
		var leaf: Node3D = room.nodes[d[0]]
		leaf.position = at
		leaf.scale = Vector3(0.95, 1, 1)
		var out: float = 7.0 - 1.29 * d[1]      # its post, so no daylight shows past the hinge
		Castle.box(room, Vector3(minf(at.x + 0.01 * d[1], out), 0, 10.955), Vector3(maxf(at.x + 0.01 * d[1], out), 3.14, 11.12), Castle.mat("dark"))
		for s in room.data.ix[DOORS].steps:
			for tr in s.tracks:
				if tr.n == d[0]:
					for k in tr.k:
						var a: float = 2.0 * atan2(k[5], k[7]) * 1.5 / 1.75
						k[1] = at.x
						k[2] = at.y
						k[3] = at.z
						k[5] = sin(a / 2.0)
						k[7] = cos(a / 2.0)
						k[8] = 0.95
	room.nodes.n464.position = Vector3(BOOTS.x, 0, BOOTS.y)
	for s in room.data.ix[DOORS].steps:
		for tr in s.tracks:
			if tr.n == "n464":
				for k in tr.k:
					k[1] = BOOTS.x
					k[3] = BOOTS.y
	for s in room.data.ix[7].steps:
		for tr in s.tracks.duplicate():
			if tr.n == "n415":
				var keys := []
				for k in tr.k:
					keys.append([k[0], 7.0, k[2] * 2.0 - 9.2, 5.5, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0])
				s.tracks.append({"n": "n407", "k": keys})

## behind the portrait the web room has only a black board: here the north wall is opened and a stone stair goes down
func _passage() -> void:
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null:
			var b: AABB = n.transform * n.mesh.get_aabb()
			var c := b.get_center()
			if absf(c.x - 4.0) < 0.02 and absf(c.z + 0.28) < 0.04 and b.size.y > 2.0:
				n.visible = false
	room.nodes.n8.visible = false
	var stone: Material = Castle.mat("stone")
	var wall := Castle.part(room, Castle.wall(15.2, 7.2, [{"x": 4.6, "w": 1.7, "sill": 0.2, "top": 2.75, "arch": false}, {"x": 7.6, "w": 2.2, "sill": 0.0, "top": 3.0, "arch": true}], 0.6), Castle.mat("plaster"), Vector3(-0.6, 0, 0))
	wall.name = "north wall"
	Castle.box(room, Vector3(2.9, 0, 0), Vector3(5.1, 0.2, 0.05), Castle.mat("dark"))
	var before := room.get_children()      # what follows stands beyond the wall, where the Library's glimpse is
	for k in 9:
		Castle.box(room, Vector3(3.1, -2.4, -0.55 - 0.3 * k), Vector3(4.9, 0.2 - 0.18 * k, -0.85 - 0.3 * k), stone)
	for x in [[2.85, 3.15], [4.85, 5.15]]:
		Castle.box(room, Vector3(x[0], -2.4, -3.7), Vector3(x[1], 2.9, -0.5), stone)
	var roof := Castle.box(room, Vector3(2.85, 2.6, -3.9), Vector3(5.15, 2.9, -0.4), stone)
	roof.rotation.x = -0.42
	roof.position.y = 2.1
	Castle.box(room, Vector3(2.85, -2.4, -3.8), Vector3(5.15, 2.9, -3.5), stone)
	Castle.box(room, Vector3(3.1, -2.4, -3.5), Vector3(4.9, -1.4, -3.2), stone)
	Castle.door_at(room, Vector3(4.0, -1.4, -3.48), 0.0, 1.1, 1.9)
	# seen only through its own way in (x 3.15 to 4.85, sill 0.2 to 2.75 on the wall's face, z 0) or from inside it: never
	# through the Library's arch, where it would stand as a stone block in the Library; and what of the Library's glimpse
	# stands in it is seen everywhere but there (hall_vistas.portal_clip, glimpse.gd)
	var hole := Vector4(3.1, 4.9, 0.15, 2.8)
	var beyond := room.get_children().filter(func(n): return not n in before)
	load("res://scripts/hall_vistas.gd").portal_clip(room, beyond, hole, 0.0)
	room.set_meta("glimpse_clip", {"box": AABB(Vector3(2.8, -2.5, -3.95), Vector3(2.4, 5.5, 3.5)), "hole": hole, "face": 0.0})
	room.lights.n548.omni_range = 5.0
	room.nodes.n548.position = Vector3(4.0, 0.9, -2.2)

## an oilskin hanging from its hook, in place of the web's plain cone: shoulders, folds that deepen to the hem, two sleeves
func _coat(at: MeshInstance3D) -> void:
	var m: Material = at.mesh.surface_get_material(0)
	var mesh := ArrayMesh.new()
	mesh = _hang(mesh, 40, [[0.575, 0.015], [0.56, 0.055], [0.53, 0.10], [0.49, 0.165], [0.42, 0.195], [0.25, 0.20], [0.0, 0.215], [-0.25, 0.235], [-0.45, 0.255], [-0.56, 0.265], [-0.575, 0.255]], 9, 0.10, Vector3.ZERO, 0.0)
	for s in [-1.0, 1.0]:
		mesh = _hang(mesh, 20, [[0.45, 0.02], [0.44, 0.055], [0.38, 0.075], [0.1, 0.068], [-0.14, 0.062], [-0.17, 0.066], [-0.18, 0.05], [-0.16, 0.02]], 3, 0.06, Vector3(0.20 * s, 0, 0.02), 0.05 * s)
	var own: StandardMaterial3D = m.duplicate()
	own.cull_mode = BaseMaterial3D.CULL_DISABLED
	own.roughness = 0.62
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, own)
	at.mesh = mesh

func _hang(mesh: ArrayMesh, sides: int, profile: Array, folds: int, depth: float, off: Vector3, lean: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size():
		var low := clampf((0.45 - float(profile[j][0])) / 1.0, 0.0, 1.0)
		for i in sides + 1:
			var a := TAU * i / sides
			var r: float = profile[j][1] * (1.0 + depth * low * (sin(a * folds) + 0.4 * sin(a * (folds * 2 + 1) + 1.3)))
			st.set_uv(Vector2(float(i) / sides, float(j) / profile.size()))
			st.add_vertex(Vector3(cos(a) * r, profile[j][0], sin(a) * r * 0.8) + off + Vector3(lean * (0.45 - profile[j][0]), 0, 0))
	for j in profile.size() - 1:
		for i in sides:
			var k := j * (sides + 1) + i
			for v in [k, k + 1, k + sides + 1, k + 1, k + sides + 2, k + sides + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit(mesh)

## lamp light by hour, and the sun's colour (the web keeps every lamp at full strength all day and lights the golden hour
## with the moon's blue): lamps dim in daylight, the big lantern no longer floods the hall white at night
const LAMPS := {"time_day": 0.7, "time_dawn": 0.75, "time_gold": 0.7}
const LANTERN_AT_NIGHT := 0.8      # the hanging lantern pools its light on the compass rose (IC-6: the floor read black at 0.45)
const SUN := {"time_day": Color(1.0, 0.95, 0.86), "time_dawn": Color(1.0, 0.78, 0.68), "time_gold": Color(1.0, 0.66, 0.36)}
const MOON := Color(0.45, 0.56, 0.85)

func light_scale(n: String) -> float:
	var id: String = "" if room.mood < 0 else room.data.moods[room.mood].id
	if n in ["n406", "n418", "n514", "n523", "n532"]:
		return LAMPS.get(id, LANTERN_AT_NIGHT if n == "n418" else 1.0) * (SCONCE if n in SCONCES else 1.0)
	return 1.0

## the three wall sconces: their flames sat a hand from the plaster, which burned white round each (IC-6). The light
## stands a little out in the room, as a glass chimney's glow does, and a touch softer
var night_from := Color.TRANSPARENT
const FLOOR_LIFT := 1.5      # the slate floor and the corners read as black holes (IC-6): a little more of the room's bounced light
const SCONCES := ["n514", "n523", "n532"]
const SCONCE := 0.8
const SCONCE_OUT := 0.32      # metres out from its wall

func _sconces() -> void:
	var g: Dictionary = room.data.grid
	var lo := Vector2(float(g.x0), float(g.z0))
	var hi: Vector2 = lo + Vector2(float(g.nx), float(g.nz)) * float(g.cell)
	for n in SCONCES:
		var l: Light3D = room.lights.get(n)
		if l == null:
			continue
		var p := l.global_position
		var gaps: Array = [p.x - lo.x, hi.x - p.x, p.z - lo.y, hi.y - p.z]
		var k: int = gaps.find(gaps.min())
		var out: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][k]
		l.global_position = p + out * SCONCE_OUT

func mood(id: String) -> void:
	var o: Dictionary = OUTSIDE.get(id, OUTSIDE.rain)
	room.lights.n552.light_color = SUN.get(id, MOON)
	for n in PAINTED:      # each hour's looks show the web's painted rain boards again: the panes paint their own rain
		room.nodes[n].visible = false
	room.env.ssil_enabled = true
	room.env.ssil_intensity = 1.2
	room.env.ssao_intensity = 2.4
	for m in views:
		for k in o:
			if k != "fill":
				m.set_shader_parameter(k, o[k])
	if night_from == Color.TRANSPARENT:
		night_from = room.env.ambient_light_color      # the hall's own, so that each hour starts from it and nothing creeps
	var c: Color = night_from
	room.env.ambient_light_color = c
	room.env.ambient_light_energy = o.fill * FLOOR_LIFT
	if o.lamp >= 1.0:      # at night the firelight comes back off the plaster and the boards (was fill > 1.5, which no hour reaches since the fills were set by hour)
		room.env.ambient_light_color = c.lerp(Color(0.42, 0.33, 0.27), 0.45)
		room.lights.n418.light_color = Color(1.0, 0.72, 0.44)
	else:
		room.lights.n418.light_color = Color(1.0, 0.46, 0.11)      # the web room's own
		# daylight fills the hall: the great doors' and the windows' light bounces warm cream off the plaster and boards
		# (visual_findings: the day mood read near black, the walls took nothing from the sun)
		var sun: Color = SUN.get(id, Color(1.0, 0.95, 0.86))
		room.env.ambient_light_color = c.lerp(Color(sun.r * 0.78, sun.g * 0.72, sun.b * 0.64), 0.85)
		room.env.ambient_light_energy = maxf(o.fill, 1.0) * 2.2
	# every hour's own lights include the lantern's: snuffed, it stays out
	if not lantern_lit:
		for s in room.data.ix[FLAME].steps:
			if str(s.label).begins_with("snuff"):
				for l in s.lights:
					room.set_light(l.n, {"intensity": l.intensity})

# --- the rain past the great doors

func _rain() -> void:
	var node = room.nodes.get("n401")
	if node == null or room.data.lines.is_empty():
		return
	for c in node.get_children():
		c.queue_free()
	var p: PackedFloat32Array = room.floats(room.data.lines[0].pos)
	var pts := PackedVector3Array()
	var colours := PackedColorArray()
	for i in p.size() / 6:
		var speed := randf()
		for e in 2:
			pts.append(Vector3(p[i * 6 + e * 3], p[i * 6 + e * 3 + 1], p[i * 6 + e * 3 + 2]))
			colours.append(Color(clampf(p[i * 6 + 1] / 6.0, 0.0, 1.0), speed, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid vertex() { float y = COLOR.r * 6.0; VERTEX.y += mod(y - TIME * (6.0 + COLOR.g * 5.0), 5.0) - y; }\nvoid fragment() { ALBEDO = vec3(0.45, 0.52, 0.62); ALPHA = 0.35; }\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.extra_cull_margin = 5.0
	node.add_child(i)

# --- every frame

func _process(dt: float) -> void:
	_floors()
	_candlelight(dt)
	# the portrait
	open += ((1.0 if opening else 0.0) - open) * minf(1.0, dt * 1.6)
	room.nodes.n533.rotation.y = -smoothstep(0.0, 1.0, open) * SWING
	room.lights.n548.light_energy = open * 4.0 / PI * room.tune.light
	room.lights.n548.visible = open > 0.02
	room.enabled[PASSAGE] = open > 0.8
	if face_t > 0.0:
		face_t -= dt
		if face_t <= 0.0:
			_face(0, 0.0)
	idle -= dt
	if idle < 0.0:
		idle = randf_range(7.0, 19.0)
		if not opening and face_t <= 0.0:
			_face(1, 0.9)
			# heard only near the portrait, on the hall floor, and not for long
			if randf() < 0.3 and room.toast_t <= 0.0 and me.level == 0 and me.pos.distance_to(Vector2(4.0, 0.1)) < 4.5:
				room.say(MUMBLE, 2.4)
	# the lantern hangs on its chain, and its flames and light with it
	var y: float = room.nodes.n415.position.y * 2.0 - 9.2
	room.nodes.n407.position.y = y + sin(room.clock * 0.6) * 0.006
	room.nodes.n407.rotation = Vector3(cos(room.clock * 0.5) * 0.008, 0, sin(room.clock * 0.7) * 0.012 * (1.0 if y > 3.0 else 0.3))
	room.nodes.n417.position.y = y - 0.12
	room.nodes.n419.position.y = y - 0.11
	for n in ["n418", "n420"]:
		room.nodes[n].position.y = y - 0.1
	needle += (needle_to - needle) * minf(1.0, dt * 1.1)
	room.nodes.n3.rotation.y = needle + sin(room.clock * 0.8) * 0.01
	# signing the guest book
	if signing and not room.panel.visible and not room.busy(BOOK):
		signing = false
		var d := Time.get_date_dict_from_system()
		signed.append("%04d-%02d-%02d" % [d.year, d.month, d.day])
		_book()
		room.say("You write your name under the last entry and blot it with your sleeve.", 3.6)
		if not Slot.testing(self):
			var f := ConfigFile.new()
			f.set_value("book", "signed", signed)
			f.save(SAVE)
	# the rain outside, and the storm at the doors
	var ajar: float = absf(room.nodes.n310.rotation.y)
	room.nodes.n401.visible = ajar > 0.04
	if room.mood >= 0 and room.data.moods[room.mood].id == "storm" and not room.busy(DOORS) and ajar < 0.02:
		storm += dt
		var k := sin(storm * 29.0) * sin(storm * 3.1) * maxf(0.0, sin(storm * 0.4)) * 0.004
		room.nodes.n310.rotation.y = k
		room.nodes.n371.rotation.y = -k

# --- the room's own check, run by wing_check.gd

func check(c: Node) -> void:
	me.level = 0
	c.ok("founders can be looked at", c.find_spot(FOUNDERS), room.labels[FOUNDERS])
	await c.frames(2)
	await c.tap(KEY_E)
	c.ok("the founders ask for their names", ask_box.visible)
	await c.shot("ask")
	await c.tap(KEY_ESCAPE)
	c.ok("Esc leaves them dozing", not ask_box.visible and not opening)
	take(FOUNDERS)
	line.text_submitted.emit("Ansel")
	c.ok("one name is not enough", not opening and not ask_box.visible)
	c.ok("the passage is not offered yet", not room.enabled[PASSAGE])
	take(FOUNDERS)
	line.text_submitted.emit("Ansel, Ingrid and Corin")
	await c.wait(3.0)
	c.ok("all three names swing the portrait aside", open > 0.8 and room.enabled[PASSAGE], open)
	c.ok("the swung portrait is solid", not me.cell(3.15, 1.2, 0) and me.cell(4.0, 1.0, 0))
	c.ok("the passage can be looked at", c.find_spot(PASSAGE))
	await c.shot("passage")
	await _prompts(c)
	_check_middle(c)
	_check_tags(c)
	await _check_candelabra(c)
	await _check_lantern(c)
	# the stair, walked up and down
	me.level = 0
	me.pos = Vector2(12.8, 5.6)
	me._stand_height()
	me.yaw = 0.0
	me.pitch = 0.1
	var jump := 0.0
	var at := []
	await c.frames(3)
	var last: float = me.position.y
	var t := 0.0
	c.press(KEY_W, true)
	while t < 4.5:
		await c.frames(1)
		t += c.get_process_delta_time()
		var rate: float = absf(me.position.y - last) / clampf(c.get_process_delta_time(), 0.001, DebugFilm.max_step)
		if rate > jump:
			jump = rate
			at = [me.pos, me.level, me.floor_y]
		last = me.position.y
	c.press(KEY_W, false)
	await c.frames(2)
	c.ok("W walks up the oak stair to the gallery", me.level == 1 and absf(me.floor_y - GY) < 0.05, [me.pos, me.level, me.floor_y])
	c.ok("the climb is smooth (metres a second)", jump < 3.2, [jump, at])
	await c.shot("gallery")
	me.yaw = PI
	c.press(KEY_W, true)
	await c.wait(4.5)
	c.press(KEY_W, false)
	await c.frames(2)
	c.ok("and down again", me.level == 0 and absf(me.floor_y) < 0.05, [me.pos, me.level, me.floor_y])
	me.yaw = PI / 2.0
	me.pos = Vector2(12.8, 0.8)
	me.level = 1
	me._stand_height()
	var folk = room.get_node_or_null("Residents")      # someone in the hall below is not in your way up here
	if folk != null and not folk.people.is_empty():
		folk.people.values()[0].global_position = Vector3(6.0, 0.0, 0.8)
	c.press(KEY_W, true)
	for i in 30:      # twelve metres: nine and a half seconds, or longer on a busy computer
		await c.wait(0.5)
		if me.pos.x < 1.0:
			break
	c.press(KEY_W, false)
	c.ok("the gallery can be walked to its door", me.pos.x < 1.0 and me.level == 1, me.pos)
	c.ok("oak underfoot on the stair and the gallery, stone in the hall", step_sound(Vector2(12.8, 3.0), 0) == ["foley/footstep_fir_%d", 4] and step_sound(Vector2(7, 0.8), 1) == ["foley/footstep_fir_%d", 4] and step_sound(Vector2(7, 5.5), 0).is_empty() and step_sound(Vector2(13.2, 5.6), 0).is_empty())
	c.ok("the guest book was signed", not signed.is_empty(), signed)
	me.level = 0

## the middle of the floor: the furnishings stand where they block no door and no way through
func _check_middle(c: Node) -> void:
	var made: Node3D = room.get_node("furnishings")
	var drawn := made.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.visible and not m.has_meta("soft"))
	var triangles := 0
	for m in drawn:
		triangles += m.mesh.get_faces().size() / 3
	c.ok("the furnishings are merged, and within the budget", drawn.size() <= 12 and triangles > 3000 and triangles < 30000, "%d meshes, %d triangles" % [drawn.size(), triangles])
	c.ok("a flame on each of six candles, and two lights", flames_.size() == 12 and candle_light.size() == 2 and candle_light.all(func(l): return l.light_energy > 0.0), candle_light.map(func(l): return l.light_energy))
	c.ok("the rug reaches the compass rose and stops at it", RUG.position.y - 0.06 > 7.0 and RUG.position.y - 0.06 < 7.1 and me.cell(7.0, 7.5, 0) and me.cell(7.0, 9.6, 0))
	c.ok("wool underfoot on the rug", step_sound(Vector2(7, 8.5), 0) == ["../footstep_rug_%d", 4] and step_sound(Vector2(4.5, 5), 0).is_empty() and step_sound(Vector2(7, 8.5), 1) != step_sound(Vector2(7, 8.5), 0))
	var solid := CANDELABRA.all(func(at): return not me.cell(at.x, at.y, 0))
	for t in TRUNKS:
		solid = solid and not me.cell(t[0].x, t[0].y, 0)
	c.ok("you walk round the trunks and candelabra", solid)
	# 0.7 m clear along each way through: the middle of it and 35 cm to either side, less the body the floor already allows for
	for way in [["library to great doors", [Vector2(7, 1.7), Vector2(7, 10.4)]], ["dining arch to cloister", [Vector2(1.2, 5.5), Vector2(6.0, 6.9), Vector2(9.0, 7.2), Vector2(11.0, 7.4), Vector2(13.3, 7.5)]],
			["rose to the stair's foot", [Vector2(8.5, 5.5), Vector2(11.4, 5.66), Vector2(12.0, 5.66), Vector2(12.8, 5.55)]], ["rose to the settle", [Vector2(6.3, 6.5), Vector2(1.7, 8.3), Vector2(1.35, 9.2)]],
			["rose to the umbrella stand", [Vector2(7.6, 7.0), Vector2(7.6, 9.95), Vector2(8.0, 10.2)]]]:
		var shut := []
		var line_: Array = way[1]
		for k in line_.size() - 1:
			var a: Vector2 = line_[k]
			var b: Vector2 = line_[k + 1]
			var across := (b - a).orthogonal().normalized()
			for j in 21:
				for off in [-0.16, 0.0, 0.16]:
					var p: Vector2 = a.lerp(b, j / 20.0) + across * off
					if not me.cell(p.x, p.y, 0):
						shut.append(p)
		c.ok("the way is open: " + way[0], shut.is_empty(), shut.slice(0, 4))

## the luggage labels are lettered, big enough to read, and face somewhere you can stand
func _check_tags(c: Node) -> void:
	var words := tags.map(func(l): return l.text)
	c.ok("each trunk's label is lettered with a place and a note", words == TRUNKS.reduce(func(a, t): return a + t[5], []), words)
	var sizes := tags.map(func(l): return Vector2(l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 64.0) * l.pixel_size)
	c.ok("the lettering fits its card and is large enough to read", sizes.all(func(s): return s.x <= TAG.x - 0.025 and s.y >= 0.03), sizes)
	# from some place you can stand, within 2 m of your eye, the card is turned well towards you
	var unseen := []
	for k in range(0, tags.size(), 2):
		var l: Label3D = tags[k]
		var found := false
		for j in 600:
			var p := Vector2(l.global_position.x, l.global_position.z) + Vector2.from_angle(j * 0.7) * (0.4 + (j % 29) * 0.05)
			var to := Vector3(p.x, room.data.eye, p.y) - l.global_position
			found = found or me.cell(p.x, p.y, 0) and to.length() < 2.0 and l.global_basis.z.normalized().dot(to.normalized()) > 0.55
		if not found:
			unseen.append(l.text)
	c.ok("each can be faced from where you walk", unseen.is_empty(), unseen)

## the candelabra snuffed and lit with real key presses
func _check_candelabra(c: Node) -> void:
	var mood_was: int = room.mood
	for k in candelabra.size():
		var i: int = candelabra[k].thing
		var at: Vector2 = CANDELABRA[k]
		var other: int = 1 - k
		me.level = 0
		me.pos = at + [Vector2(-1.1, 0.0), Vector2(-0.75, -0.72)][k]
		me._stand_height()
		me.floor_y = 0.0
		me._place()
		c.aim_at(Vector3(at.x, 1.52, at.y))
		await c.frames(4)
		c.ok("E is offered to snuff candelabrum %d" % k, me.cell(me.pos.x, me.pos.y, 0) and me.target == i and room.hint.text == "E   snuff the candelabrum", [me.target, room.hint.text])
		var before: int = room.log_events.size()
		await c.tap(KEY_E)
		await c.wait(1.0)
		var heard: Array = room.log_events.slice(before).map(func(e): return str(e.get("name", "")))
		c.ok("snuffed: its flames and light are out, with the breath's sound", candelabra[k].level == 0.0 and range(k * 6, k * 6 + 6).all(func(f): return not flames_[f].visible) and not candle_light[k].visible and "candle/candle_blow_out" in heard, [candelabra[k], heard])
		c.ok("the other one burns on", candelabra[other].lit and flames_[other * 6].visible and candle_light[other].visible)
		c.ok("and the prompt now offers to light it", room.hint.text == "E   light the candelabrum", room.hint.text)
		await c.shot("candelabrum_out%d" % k)
		room.set_mood((mood_was + 1) % room.data.moods.size(), true)
		await c.frames(4)
		c.ok("a change of hour leaves it out", not candle_light[k].visible and not flames_[k * 6].visible)
		room.set_mood(mood_was, true)
		await c.frames(4)
		before = room.log_events.size()
		await c.tap(KEY_E)
		await c.wait(1.0)
		heard = room.log_events.slice(before).map(func(e): return str(e.get("name", "")))
		c.ok("lit again, with the wick's sound", candelabra[k].level == 1.0 and flames_[k * 6].visible and candle_light[k].light_energy > 0.0 and "candle/wick_catch" in heard and room.hint.text == "E   snuff the candelabrum", [candelabra[k], heard, room.hint.text])

## the hanging lantern snuffed and lit with real key presses, through every hour and weather
func _check_lantern(c: Node) -> void:
	var mood_was: int = room.mood
	var light: Light3D = room.lights.n418
	var flames: Array = [room.nodes.n417, room.nodes.n419]
	# one use from a place that offers it; true if E was taken
	var use := func() -> bool:
		me.level = 0
		if not c.find_spot(FLAME):
			return false
		await c.frames(4)
		var before: int = room.cursor[FLAME]
		await c.tap(KEY_E)
		var took: bool = room.cursor[FLAME] != before
		await c.settle()
		return took
	if str(room.labels[FLAME]).begins_with("light"):
		await use.call()
	var took: bool = await use.call()
	c.ok("snuffed: the lantern's light and flames are out", took and not light.visible and flames.all(func(f): return not f.visible) and room.labels[FLAME] == "light the lantern", [took, light.light_energy, room.labels[FLAME]])
	var relit := []
	for i in room.data.moods.size():
		room.set_mood(i, true)
		await c.frames(3)
		if light.visible or flames.any(func(f): return f.visible):
			relit.append([room.data.moods[i].id, snappedf(light.light_energy, 0.01)])
	c.ok("no hour or weather relights it", relit.is_empty() and room.labels[FLAME] == "light the lantern", [relit, room.labels[FLAME]])
	room.set_mood(mood_was, true)
	took = await use.call()
	var dark := []
	for i in room.data.moods.size():
		room.set_mood(i, true)
		await c.frames(3)
		# the hours belong to the castle's day and night now (rhythm.gd, checked by rhythm:entrance-hall): by day it puts
		# the lantern out as it does every light, so here only the weathers must leave it burning, and the hall must still
		# count it lit through every hour
		var hour: bool = str(room.data.moods[i].id).begins_with("time_")
		if not lantern_lit or (not hour and (not light.visible or light.light_energy < 1.0 or not flames.all(func(f): return f.visible))):
			dark.append([room.data.moods[i].id, snappedf(light.light_energy, 0.01)])
	c.ok("lit again, it burns through every weather and stays lit through every hour", took and dark.is_empty() and room.labels[FLAME] == "snuff the lantern", [took, dark, room.labels[FLAME]])
	room.set_mood(mood_was, true)
	await c.frames(3)

## what you face is what E does, where two things are close together: pressed for real
func _prompts(c: Node) -> void:
	for p in [["the East Hall door past the newel", 6, Vector2(12.0, 6.4), Vector3(13.9, 1.5, 7.5), "cloister door", "east-hall/"], ["the wren on the newel beside it", 10, Vector2(10.9, 5.6), Vector3(11.87, 1.42, 5.06), "foley/cloth_blanket_1"],
			["the wren, seen with the door behind it", 10, Vector2(11.4, 3.9), Vector3(11.87, 1.42, 5.06), "foley/cloth_blanket_1"], ["the hidden stair past the open portrait", PASSAGE, Vector2(4.4, 1.3), Vector3(4.0, 1.0, 0.0), "Fountain Court"],
			["the founders, swung open", FOUNDERS, Vector2(4.4, 1.3), Vector3(3.15, 1.6, 1.2), "Ingrid"]]:
		room.toast.text = ""
		me.level = 0
		me.pos = p[2]
		me._stand_height()
		me.floor_y = 0.0
		me._place()
		c.ok("stands for: " + p[0], me.cell(me.pos.x, me.pos.y, 0))
		var d: Vector3 = p[3] - me.position
		me.yaw = atan2(-d.x, -d.z)
		me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await c.frames(4)
		c.ok("E is offered for " + p[0], me.target == p[1], room.labels[me.target] if me.target >= 0 else "nothing")
		var through: Array = Castle.doors(room).filter(func(e): return e[0] == p[1])
		if not through.is_empty():      # a live door (the labyrinth, data/castle.json): E would take you out of the room, and this check with you
			c.ok("E takes you through " + p[0], str(through[0][1].get("to", "")).begins_with(p[5] if p.size() > 5 else ""), through[0][1].get("to", ""))
			continue
		var before: int = room.log_events.size()
		await c.tap(KEY_E)
		await c.wait(1.0)
		# its words, or (the wren, once rubbed, only has its sound) its own sound played
		var did: Array = room.log_events.slice(before).map(func(e): return str(e.get("name", "")))
		c.ok("E does " + p[0], p[4] in room.toast.text or p[4] in did, room.toast.text if room.toast.text != "" else did)
		await c.settle()
