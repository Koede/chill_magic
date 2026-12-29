extends Node
## Hidden ways between the castle's far rooms: servants' passages behind the panelling and little lifts in the walls,
## so that the castle loops back on itself (data/passages.json). Nothing is marked: a panel that is a door has only a
## hairline round it and a carved rosette that is not quite like the others, a lift is a hatch that looks like a cupboard.
## A way is found from one side; once you have come through it, its other end stands open for good. What you have
## found is kept with the rest of what you have discovered (scripts/discover.gd, user://discoveries.json).
##
## A way is two "ends", one in each room, with the same trick in both: "jib" (a flush panel in the wall that swings in)
## or "hatch" (a lift's little door that slides up). Going through takes you behind the loading screen, as every other
## door does; the way is as long as it is, and a line of words tells you so.

const Castle := preload("res://scripts/castle.gd")
const Disc := preload("res://scripts/discover.gd")
const DATA := "res://data/passages.json"
const Faces := preload("res://scripts/passage_faces.gd")      # what each door is disguised as

static var _data := {}

var room
var disc: Node          # the room's discover.gd, which picks what you are looking at and prompts for it
var room_id := ""
var ends := {}          # link id -> {link, end, node, kind, open, moving}
var log_lines: Array = []

static func links() -> Array:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data.links

func setup(r, id: String) -> void:
	room = r
	room_id = id
	disc = r.get_node_or_null("Discoveries")
	if disc == null or Slot.has(self, "--nopassages"):
		return
	disc._recall()
	if not Disc.memory.get("passages") is Dictionary:
		Disc.memory["passages"] = {}
	var came: String = r.get_viewport().get_meta("passage_arrive", "")
	r.get_viewport().remove_meta("passage_arrive")
	for l in links():
		if l.ends.has(id):
			_build(l)
	if came != "":
		_arrive(came)
	if Slot.has(self, "--passagetest") or Slot.has(self, "--passagewalk"):
		add_child(load("res://scripts/passages_check.gd").new())

# ------------------------------------------------------------------ memory

static func key(link_id: String, rm: String) -> String:
	return link_id + "@" + rm

func is_open(link_id: String) -> bool:
	return Disc.memory.passages.has(key(link_id, room_id))

func _opened(link_id: String) -> void:
	Disc.memory.passages[key(link_id, room_id)] = true
	disc._remember()

# ------------------------------------------------------------------ building an end

func _build(l: Dictionary) -> void:
	var e: Dictionary = l.ends[room_id]
	var kind: String = e.get("kind", "jib")
	var g := Node3D.new()
	g.name = "Way " + l.id
	var at: Array = e.at
	g.position = Vector3(at[0], e.get("y", 0.0), at[1])
	g.rotation.y = deg_to_rad(float(e.face))
	room.add_child(g)
	var s := {"link": l, "end": e, "node": g, "kind": kind, "open": false, "moving": false}
	ends[l.id] = s
	if kind == "hatch":
		_hatch(g, e)
	else:
		_jib(g, e)
	var id: String = l.id
	var reach: float = float(e.get("sill", 0.92)) + 0.4 if kind == "hatch" else 1.05
	disc._entry("pass_" + id, g, Vector3(0, reach, 0.12), func(): return _label(id), func(): _use(id))
	if is_open(id):
		_swing(id, true)

## what the leaf is made of: the Entrance Hall kit's own wood ("mat") where the room is of it, otherwise a plain colour
## where you stand coming out of an end: a step and a half into the room, looking away from the wall
static func arrival(e: Dictionary) -> Array:
	if e.has("arrive"):
		return e.arrive
	var f := deg_to_rad(float(e.face))
	return [e.at[0] + sin(f) * 1.2, e.at[1] + cos(f) * 1.2, wrapf(f + PI, -PI, PI), int(e.get("level", 0))]

func _wood(e: Dictionary) -> Material:
	if e.has("color"):
		var c: Array = e.color
		return Castle.plain(Color(c[0], c[1], c[2]), 0.62)
	return Castle.mat(str(e.get("mat", "panel")))

## a flush panel in the wall: hairline gaps all round, one carved rosette a little different from its neighbours
func _jib(g: Node3D, e: Dictionary) -> void:
	var w: float = e.get("wide", 0.95)
	var h: float = e.get("high", 2.1)
	var seam := Castle.plain(Color(0.03, 0.025, 0.02), 0.95)
	# beyond the wall: a black recess with a stone step and a lantern's glow, only seen once it is open
	var inside := Node3D.new()
	inside.name = "Inside"
	inside.visible = false
	g.add_child(inside)
	Castle.box(inside, Vector3(-w / 2.0, 0.0, -1.3), Vector3(w / 2.0, h, -0.04), seam)
	Castle.box(inside, Vector3(-w / 2.0, 0.0, 0.004), Vector3(w / 2.0, h, 0.03), seam)      # the dark opening, laid on the wall so that it is seen
	Castle.box(inside, Vector3(-w / 2.0 + 0.04, 0.0, 0.03), Vector3(w / 2.0 - 0.04, 0.1, 0.5), Castle.mat("stone"))      # the first step
	var glow := OmniLight3D.new()
	var gc: Array = e.get("glow", [1.0, 0.72, 0.42])
	glow.light_color = Color(gc[0], gc[1], gc[2])
	glow.light_energy = 0.9
	glow.omni_range = 3.2
	glow.position = Vector3(0.0, 1.5, 0.3)
	inside.add_child(glow)
	var bulb := SphereMesh.new()
	bulb.radius = 0.05
	bulb.height = 0.1
	Castle.part(inside, bulb, Castle.plain(Color(1.0, 0.72, 0.38), 0.3, 2.4), Vector3(-w / 2.0 + 0.12, 1.75, 0.1))
	# the leaf, hinged on its left edge
	var hinge := Node3D.new()
	hinge.name = "Leaf"
	hinge.position = Vector3(-w / 2.0, 0.0, 0.02)
	g.add_child(hinge)
	if e.has("glazed"):
		_glazed(hinge, w, h, e.glazed, _wood(e))
		return
	if e.has("look"):
		var f := Faces.new()
		f.name = "Face"
		g.add_child(f)
		f.face(room, hinge, e, w, h)
		f.beside(room, g, e, w, h)
		return
	if e.has("upper"):      # panelling below, plaster above, as the wall is
		Castle.box(hinge, Vector3(0.0, 0.0, -0.02), Vector3(w, e.lower, 0.02), _wood(e))
		Castle.box(hinge, Vector3(0.0, e.lower, -0.02), Vector3(w, h, 0.02), Castle.mat(str(e.upper)))
		Castle.box(hinge, Vector3(0.0, e.lower - 0.006, -0.02), Vector3(w, e.lower + 0.006, 0.022), seam)
	else:
		Castle.box(hinge, Vector3(0.0, 0.0, -0.02), Vector3(w, h, 0.02), _wood(e))
	var gap := 0.012
	if e.has("upper"):      # on pale plaster a black outline is no secret: a hair's breadth, the colour of its own shadow
		gap = 0.004
		seam = Castle.plain(Color(0.42, 0.36, 0.28), 0.95)
	for x in [0.0, w - gap]:
		Castle.box(hinge, Vector3(x, 0.0, -0.02), Vector3(x + gap, h, 0.0205), seam)
	Castle.box(hinge, Vector3(0.0, h - gap, -0.02), Vector3(w, h, 0.0205), seam)
	Castle.box(hinge, Vector3(0.0, 0.0, -0.02), Vector3(w, gap, 0.0205), seam)
	if e.get("books", false):          # a bookcase door: shelf boards and a few dozen spines on its face
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for row in 6:
			var y0 := 0.12 + row * 0.34
			Castle.box(hinge, Vector3(0.0, y0 - 0.02, 0.0), Vector3(w, y0, 0.3), _wood(e))
			var x := 0.05
			while x < w - 0.08:
				var bw := rng.randf_range(0.025, 0.06)
				var bh := rng.randf_range(0.2, 0.3)
				var hue := rng.randf()
				Castle.box(hinge, Vector3(x, y0, 0.0), Vector3(x + bw, y0 + bh, 0.26), Castle.plain(Color.from_hsv(hue, rng.randf_range(0.3, 0.6), rng.randf_range(0.25, 0.5)), 0.7))
				x += bw + 0.004
	var rosette := CylinderMesh.new()
	rosette.top_radius = 0.034
	rosette.bottom_radius = 0.04
	rosette.height = 0.018
	rosette.radial_segments = 14
	var r := Castle.part(hinge, rosette, Castle.mat("brass"), Vector3(w - 0.14, 1.05, 0.026))
	r.rotation.x = PI / 2.0
	r.name = "Rosette"
	var wren := SphereMesh.new()      # a wren, small, on the middle of it
	wren.radius = 0.012
	wren.height = 0.024
	Castle.part(hinge, wren, Castle.mat("dark"), Vector3(w - 0.14, 1.05, 0.04))

## a door in a glass wall (the Greenhouse): stone below as the low wall is, two panes in a thin iron frame above, and a
## small brass sun for a latch. `low` is how high the stone comes
func _glazed(hinge: Node3D, w: float, h: float, low: float, stone: Material) -> void:
	var rib := Castle.plain(Color(0.2, 0.24, 0.21), 0.6)
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.78, 0.9, 0.84, 0.22)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.12
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	Castle.box(hinge, Vector3(0.02, 0.0, -0.02), Vector3(w - 0.02, low, 0.012), stone)
	Castle.box(hinge, Vector3(0.02, low, -0.004), Vector3(w - 0.02, h, 0.0), pane)
	for x in [0.0, w - 0.024]:
		Castle.box(hinge, Vector3(x, 0.0, -0.02), Vector3(x + 0.024, h, 0.02), rib)
	for y in [0.0, low - 0.012, low + (h - low) * 0.5 - 0.008, h - 0.024]:
		Castle.box(hinge, Vector3(0.0, y, -0.02), Vector3(w, y + (0.016 if y > low and y < h - 0.1 else 0.024), 0.02), rib)
	Castle.box(hinge, Vector3(w * 0.5 - 0.008, low, -0.016), Vector3(w * 0.5 + 0.008, h, 0.016), rib)
	var sun := Node3D.new()
	sun.name = "Rosette"
	sun.position = Vector3(w - 0.1, low + 0.07, 0.03)
	hinge.add_child(sun)
	var disc_ := CylinderMesh.new()
	disc_.top_radius = 0.024
	disc_.bottom_radius = 0.028
	disc_.height = 0.014
	disc_.radial_segments = 18
	Castle.part(sun, disc_, Castle.mat("brass"), Vector3.ZERO).rotation.x = PI / 2.0
	for k in 12:
		var a := TAU * k / 12.0
		var d := Vector3(cos(a), sin(a), 0.0)
		Castle.rod(sun, d * 0.024, d * (0.05 if k % 2 == 0 else 0.04), 0.0035, Castle.mat("brass"), 6)

## a lift's little door in a wall, with a brass ring: it slides up on its cords
func _hatch(g: Node3D, e: Dictionary) -> void:
	var w: float = e.get("wide", 0.78)
	var h: float = e.get("high", 0.82)
	var sill: float = e.get("sill", 0.92)
	var dark := Castle.mat("dark")
	var seam := Castle.plain(Color(0.03, 0.025, 0.02), 0.95)
	# the shaft behind: black, a rope and the car's plank
	var inside := Node3D.new()
	inside.name = "Inside"
	inside.visible = false          # seen only once the hatch is up
	g.add_child(inside)
	Castle.box(inside, Vector3(-w / 2.0, sill, -0.9), Vector3(w / 2.0, sill + h, -0.03), seam)
	Castle.box(inside, Vector3(-w / 2.0, sill, 0.004), Vector3(w / 2.0, sill + h, 0.03), seam)      # the dark shaft, laid on the wall so that it is seen
	Castle.box(inside, Vector3(-w / 2.0 + 0.03, sill, 0.0), Vector3(w / 2.0 - 0.03, sill + 0.03, 0.2), dark)      # the car's plank
	Castle.rod(inside, Vector3(0.0, sill + h, 0.06), Vector3(0.0, sill + 0.3, 0.06), 0.012, Castle.plain(Color(0.55, 0.45, 0.3), 0.95), 8)
	# the frame, round the opening
	for r in [[Vector3(-w / 2.0 - 0.07, sill - 0.07, 0.0), Vector3(-w / 2.0, sill + h + 0.07, 0.06)],
			[Vector3(w / 2.0, sill - 0.07, 0.0), Vector3(w / 2.0 + 0.07, sill + h + 0.07, 0.06)],
			[Vector3(-w / 2.0 - 0.07, sill + h, 0.0), Vector3(w / 2.0 + 0.07, sill + h + 0.07, 0.06)],
			[Vector3(-w / 2.0 - 0.07, sill - 0.07, 0.0), Vector3(w / 2.0 + 0.07, sill, 0.07)]]:
		Castle.box(g, r[0], r[1], dark)
	# the door
	var slide := Node3D.new()
	slide.name = "Leaf"
	slide.position = Vector3(0.0, sill, 0.0)
	g.add_child(slide)
	Castle.box(slide, Vector3(-w / 2.0, 0.0, 0.0), Vector3(w / 2.0, h, 0.03), _wood(e))
	for k in 3:
		Castle.box(slide, Vector3(-w / 2.0, h * (k + 1) / 4.0 - 0.004, 0.0), Vector3(w / 2.0, h * (k + 1) / 4.0 + 0.004, 0.032), seam)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.03
	ring.outer_radius = 0.045
	ring.rings = 18
	ring.ring_segments = 6
	var rg := Castle.part(slide, ring, Castle.mat("brass"), Vector3(0.0, 0.2, 0.05))
	rg.rotation.x = PI / 2.0
	var cup := CylinderMesh.new()
	cup.top_radius = 0.012
	cup.bottom_radius = 0.055
	cup.height = 0.07
	cup.radial_segments = 14
	Castle.part(g, cup, Castle.mat("brass"), Vector3(w / 2.0 + 0.2, sill + h + 0.05, 0.09))      # the little bell that rings when it arrives

# ------------------------------------------------------------------ using an end

func _label(id: String) -> String:
	var s: Dictionary = ends[id]
	if s.moving:
		return ""
	var e: Dictionary = s.end
	if not s.open:
		return str(e.get("find", "press the carved rosette" if s.kind == "jib" else "slide the little hatch up"))
	return str(e.get("go", "slip through the servants' door" if s.kind == "jib" else "climb into the lift"))

func _use(id: String) -> void:
	var s: Dictionary = ends[id]
	if s.moving:
		return
	log_lines.append("use " + id)
	if not s.open:
		_swing(id, false)
		_opened(id)
		disc._say(str(s.end.get("opens", "Something clicks, and the panel gives.")))
		var line: String = str(s.link.get("journal", ""))
		if line != "" and room.has_method("keep"):
			room.keep(line)
		return
	_go(id)

## open an end (quietly when it has been opened before)
func _swing(id: String, quiet: bool) -> void:
	var s: Dictionary = ends[id]
	s.open = true
	var g: Node3D = s.node
	var leaf: Node3D = g.get_node("Leaf")
	g.get_node("Inside").visible = true
	var hatch: bool = s.kind == "hatch"
	var goal: float = float(s.end.get("high", 0.82)) - 0.04 if hatch else -1.75
	if g.has_node("Face"):
		g.get_node("Face").opened(quiet)
	if quiet:
		if hatch:
			leaf.position.y += goal
		else:
			leaf.rotation.y = goal
		return
	s.moving = true
	var t := create_tween()
	if hatch:
		disc._sound(g, "wings/foley/drawer_open.ogg", -4.0, 0.7)
		t.tween_property(leaf, "position:y", leaf.position.y + goal, 1.1).set_trans(Tween.TRANS_SINE)
	else:
		disc._sound(g, "wings/foley/wardrobe_door.ogg", -4.0, 0.85)
		t.tween_property(leaf, "rotation:y", goal, 1.4).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func(): s.moving = false)

## through: the sound of the way, the words, then the other room behind the loading screen
func _go(id: String) -> void:
	var s: Dictionary = ends[id]
	var l: Dictionary = s.link
	var other := ""
	for rm in l.ends:
		if rm != room_id:
			other = rm
	var scene: String = Castle.room(other).get("scene", "")
	if scene == "" or not ResourceLoader.exists(scene):
		disc._say("The way beyond is dark and unfinished. Another evening.")
		return
	s.moving = true
	log_lines.append("go " + id)
	disc._say(str(s.end.get("through", l.get("through", ""))))
	disc._sound(s.node, str(s.end.get("sound", l.get("sound", "wings/castle/beam_creak_1.ogg"))), -4.0, 1.0)
	if Slot.has(self, "--passagetest"):
		return          # the check looks at what happens up to here, and does not leave the room
	await get_tree().create_timer(1.6).timeout
	room.get_viewport().set_meta("passage_arrive", id + "|" + other)
	Slot.change_scene(room, scene)

## you have come out of a way: stand where it lets out, facing into the room, with it standing open behind you
func _arrive(came: String) -> void:
	var id := came.get_slice("|", 0)
	if came.get_slice("|", 1) != room_id or not ends.has(id):
		return
	var s: Dictionary = ends[id]
	var a: Array = arrival(s.end)
	var p: Node = room.player
	p.pos = Vector2(a[0], a[1])
	p.yaw = a[2]
	p.level = int(a[3])
	p._step_clear()
	p._stand_height()
	p._place()
	if not s.open:
		_swing(id, true)
		_opened(id)
	var line: String = str(s.link.get("journal", ""))
	if line != "" and room.has_method("keep"):
		room.keep(line)
	disc._say(str(s.end.get("arrive_say", s.link.get("arrive_say", ""))))
	log_lines.append("arrived " + id)
