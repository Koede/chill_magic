extends RefCounted
## The castle's one layout (data/castle.json) and everything that follows from it: which door leads where, where you
## stand when you come through, and the doors, signs and stonework built where a web room had only a dark recess.
## Used by wing.gd (the exported rooms), castle_hall.gd (corridors) and castle_run.gd (the library's top-floor
## hallway in Wren Tower). preload it; no class name, so a fresh checkout needs no re-import to know it.

const Door := preload("res://scripts/castle_door.gd")
const FILE := "res://data/castle.json"
const UvLay := preload("res://scripts/uv_lay.gd")
const SEG := 24          # sides to an arch: the art identity's rounded things
const FONT := "res://art/fonts/IMFellEnglish-Regular.ttf"

static var _data := {}
static var _mats := {}
static var _styles := {}      # data/styles.json, read once (arch_style)
const STYLES := "res://data/styles.json"

const SECRETS := "res://scripts/secret_doors.gd"      # (by name: it is built on this script)

static func layout() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _data

static func room(id: String) -> Dictionary:
	return layout().rooms.get(id, {})

## "room/door" -> that door
static func door(ref: String) -> Dictionary:
	return room(ref.get_slice("/", 0)).get("doors", {}).get(ref.get_slice("/", 1), {})

## through a door, behind the loading screen
static func travel(n: Node, ref: String) -> void:
	var r := room(ref.get_slice("/", 0))
	if r.is_empty():
		push_error("castle: no room for " + ref)
		return
	n.get_viewport().set_meta("castle_arrive", ref)
	if door(ref).get("kind", "door") != "door" and not Slot.grid(n):      # an open arch: no card (arch_way.gd)
		Loading.slip(r.scene)
	else:
		var leaf = Door.leading(n, ref)      # its leaves swing open first, and you go as they do
		if leaf == null:
			Slot.change_scene(n, r.scene)
		elif not leaf.has_meta("going"):
			leaf.set_meta("going", true)
			leaf.pass_through(func(): Slot.change_scene(n, r.scene))

## a door is live once both its sides are built: until then a room keeps what its web page says there
static func live(id: String, d: Dictionary) -> bool:
	return d.get("live", room(id).get("live", false))

## the live doors of a room as [thing number, door]: the things are found by their web words, before anything renames them
static func doors(r: Node3D) -> Array:
	var out := []
	for d in room(r.id).get("doors", {}).values():
		if d.has("thing") and live(r.id, d):
			# the thing whose words are exactly the door's, else those that contain them ("walk through to the Library" is also
			# inside "walk through to the library's top floor": a door must not take another door's thing)
			var found := []
			for i in r.data.ix.size():
				if str(r.data.ix[i].label).nocasecmp_to(d.thing) == 0:
					found.append(i)
			if found.is_empty():
				for i in r.data.ix.size():
					if str(r.data.ix[i].label).containsn(d.thing):
						found.append(i)
			for i in found:
				out.append([i, d])
	return out

## a door the room's web page never had (castle.json: "add": true): a new thing in the room, found by its words
static func add_doors(r: Node3D) -> void:
	for d in room(r.id).get("doors", {}).values():
		if not d.get("add", false) or not d.has("build"):
			continue
		var found := false
		for t in r.data.ix:
			found = found or str(t.label) == d.thing
		if found:
			continue
		var w: Array = d.build
		var pos := [w[0], float(w[1]) + 1.2, w[2]]      # a door up a stair (the Great Stair's landings) stands at its own height
		r.data.ix.append({"label": d.thing, "enabled": true, "kind": "point", "range": 3.0, "loop": 0, "cone": 0.6, "wide": false, "level": 0, "pos": pos,
			"steps": [{"dur": 0.6, "tracks": [], "lights": [], "events": [], "labels": {}, "enabled": {}, "mode": "walk", "level": 0, "label": d.thing}]})
		r.labels.append(d.thing)
		r.enabled.append(true)
		r.cursor.append(0)

## a castle room has been put together (wing.gd): its doors get their castle places, and you stand where you came in
static func enter(r: Node3D) -> void:
	if r.data.kit == "halls":
		paint(r)
	add_doors(r)
	for e in doors(r):
		var d: Dictionary = e[1]
		var leads: String = d.get("to", "").get_slice("/", 0)
		if d.has("build"):
			var w: Array = d.build
			var half := Vector3(d.get("wide", 1.4) / 2.0, d.get("high", 2.6) / 2.0, 0.06)
			var turn := deg_to_rad(float(w[3]))      # a door in a round wall faces any way: the box that holds its turned leaves
			var held := Vector3(absf(cos(turn)) * half.x + absf(sin(turn)) * half.z, half.y, absf(sin(turn)) * half.x + absf(cos(turn)) * half.z)
			r.data.ix[e[0]].box = [Vector3(w[0], float(w[1]) + half.y, w[2]), held]
			r.data.ix[e[0]].range = maxf(r.data.ix[e[0]].range, 3.0)
		var open := leads != "" and ResourceLoader.exists(room(leads).get("scene", ""))
		var kind: String = d.get("kind", "door")
		var events := [{"t": 0.0, "type": "sfx", "name": "foley/door_creak_open" if open else "castle/beam_creak_1", "db": -8.0, "rate": 1.0}]
		if kind in ["arch", "open"]:      # an open arch has no door to creak: you only walk on
			events = []
		if kind == "magic":      # a way back down inside the same scene: the room's own code moves you (great_stair.gd), no loading card
			events = [{"t": 0.0, "type": "sfx", "name": "../chime", "db": -10.0, "rate": 1.0}]
		elif open:
			events.append({"t": 0.1, "type": "go", "to": leads, "via": str(d.to)})      # "via": this very door (a room can have several to one other: the hall's stair doors to the Wren Tower's hallways)
		else:
			events.append({"t": 0.1, "type": "toast", "text": d.get("closed", "It is shut for tonight.")})
		for s in r.data.ix[e[0]].steps:
			s.events = events
		if open and d.has("label"):
			r.labels[e[0]] = d.label
			for s in r.data.ix[e[0]].steps:
				s.label = d.label
	if room(r.id).get("live", false):
		dress(r, r.id)
	var vp := r.get_viewport()
	var ref: String = vp.get_meta("castle_arrive", "")
	vp.remove_meta("castle_arrive")
	for a in Slot.args(r):      # --arrive=room/door: the way in by that door, for the dev tools (view_shots.gd)
		if ref == "" and a.begins_with("--arrive="):
			ref = a.trim_prefix("--arrive=")
	for leaf in Door.all(r):
		if leaf.ref == ref:
			leaf.close_behind()
	vp.set_meta("castle_arrived", ref)      # the way you came in, for whoever follows you in (companion_walk.gd)
	if ref.get_slice("/", 0) == r.id and door(ref).has("arrive"):
		var a: Array = door(ref).arrive
		r.player.pos = Vector2(a[0], a[1])
		r.player.yaw = a[2]
		r.player.level = int(a[3])
		if a.size() > 4:      # a way in up a stair (the Great Stair's landings): the floor at that height, not the one under it
			r.player.floor_y = float(a[4])
		r.player._step_clear()
		r.player._stand_height()
		r.player._place()
	if Slot.has(r, "--castletest") and not vp.has_meta("castle_check"):
		vp.set_meta("castle_check", true)
		vp.get_tree().root.add_child.call_deferred(load("res://scripts/castle_check.gd").new())

## What you are looking at in a hall: of the things near enough, the one nearest the middle of your view. A thing may have
## a "box" ([middle, half its size]): a door counts as looked at anywhere on its leaves.
static func pick(r: Node3D, me: Camera3D, boxed_only := false) -> int:
	var best := -1
	var least := 1e9
	var ahead := -me.global_basis.z
	for i in r.data.ix.size():
		var t: Dictionary = r.data.ix[i]
		if boxed_only and (not t.has("box") or me.meshes.has(i)):      # only the doors the castle drew itself (a tower room's own things are met by its ray)
			continue
		if not me.usable(i) or int(t.level) != me.level or not me.in_sight(i):
			continue
		if boxed_only and me.sight != null and me.sight.tri != null and not me.sight.clear_line(me.global_position, t.box[0], 0.35):
			continue      # (a tower room's in_sight takes no view of the wall: not through a bookcase)
		var b: Array = t.get("box", [me.thing_pos(i), Vector3(0.08, 0.08, 0.08)])
		var p: Vector3 = b[0]
		for k in 3:      # the point of it nearest your line of sight
			p = me.position + ahead * maxf(0.1, ahead.dot(p - me.position))
			p = p.clamp(b[0] - b[1], b[0] + b[1])
		var d := me.position.distance_to(p)
		if me.position.distance_to(me.position.clamp(b[0] - b[1], b[0] + b[1])) > float(t.range) or d < 0.001:
			continue
		var facing := ahead.dot((p - me.position) / d)
		if facing < float(t.get("cone", 0.62)):
			continue
		var score := acos(clampf(facing, -1.0, 1.0)) + d * 0.004     # two on the same line: the nearer
		if score < least:
			least = score
			best = i
	return best

## through the live door of this room that leads to room `to`
static func go(r: Node3D, to: String) -> bool:
	for e in doors(r):
		if e[1].get("to", "").get_slice("/", 0) == to:
			travel(r, e[1].to)
			return true
	return false

## the doors and signs the layout says a room still needs
static func dress(parent: Node3D, id: String) -> void:
	for key in room(id).get("doors", {}):
		var d: Dictionary = room(id).doors[key]
		if d.has("build"):      # its sign over it, unless the layout says where else to hang it
			var b: Array = d.build
			var secret: String = "" if Slot.has(parent, "--plaindoors") else load(SECRETS).look(id, key)
			if secret != "":      # a way in that is not a door to look at: no leaf, no sign
				load(SECRETS).new().hang(parent, secret, Vector3(b[0], b[1], b[2]), b[3])
				continue
			var kind: String = d.get("kind", "door")
			if kind == "door" or kind == "magic":
				var hung = door_at(parent, Vector3(b[0], b[1], b[2]), b[3], d.get("wide", 1.4), d.get("high", 2.6), "" if d.has("sign_at") else d.get("sign", ""), kind == "magic")
				hung.to = str(d.get("to", ""))
				hung.ref = id + "/" + key
			else:      # an arch or an open way: walked through, so no leaf, only its stone and its sign
				var g := arch_frame(parent, Vector3(b[0], b[1], b[2]), b[3], d.get("wide", 1.4), d.get("high", 2.6), arch_style(id, d.get("to", "").get_slice("/", 0)))
				g.name = "arch " + d.get("sign", "")
				if not d.has("sign_at") and d.get("sign", "") != "":
					plaque(g, d.sign, Vector3(0, d.get("high", 2.6) + 0.32, 0.1), 0.0)
		if d.has("sign_at"):
			var s: Array = d.sign_at
			plaque(parent, d.sign, Vector3(s[0], s[1], s[2]), s[3])

# ---------------------------------------------------------------- what a recorded hall's room code needs

## a note and a discovery at the same moment: say both
static func one_note(r: Node3D) -> void:
	for t in r.data.ix:
		for s in t.steps:
			var found = null
			var note = null
			for e in s.events:
				if e.type == "secret":
					found = e
				elif e.type == "toast" and float(e.t) < 0.1:
					note = e
			if found != null and note != null:
				found.text = note.text + "\n" + found.text
				s.events.erase(note)

## a discovery is only one the first time; after that the thing says its plain words again
static func told(r: Node3D, text: String) -> void:
	for t in r.data.ix:
		for s in t.steps:
			var events := []
			for e in s.events:
				if e.type == "secret" and e.text == text:
					events.append({"t": e.t, "type": "toast", "text": text.get_slice("\n[font_size", 0)})
				else:
					events.append(e)
			s.events = events

## open or close every cell of one floor whose place `where` says yes to, in the floor as it is now and in every floor a
## use brings with it
static func set_floor(r: Node3D, level: int, open: bool, where: Callable) -> void:
	var g: Dictionary = r.data.grid
	var floors := [g.levels[level]]
	var to := "1" if open else "0"
	for j in int(g.nz):
		for i in int(g.nx):
			if not where.call(Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell)):
				continue
			var k := j * int(g.nx) + i
			floors[0].cells[k] = to
			for t in r.data.ix:
				for s in t.steps:
					if s.has("grid"):
						s.grid[level][k] = to

# ---------------------------------------------------------------- the painted families in place of the web's photographs

## material name -> [its painted picture, put there by export_rooms.py, palette colour, roughness, metallic] (design bible section 13, 'Art identity')
const PAINT := {
	"hall_plaster": ["plaster", Color("efdfc0"), 0.92, 0.0], "hall_slate": ["slate", Color("62676c"), 0.72, 0.0], "hall_stone": ["stone", Color("a89c88"), 0.9, 0.0],
	"hall_panel": ["panel", Color("7a4b2e"), 0.7, 0.0], "hall_door": ["boards", Color("7a4b2e"), 0.72, 0.0], "hall_leather": ["weave", Color("5a2f2a"), 0.8, 0.0],
	"hall_linen": ["weave", Color("e9e1cf"), 0.95, 0.0], "hall_iron": ["", Color("d8d4ce"), 0.58, 0.18], "hall_brass": ["", Color("c9a455"), 0.42, 0.8],
	"hall_floor": ["boards", Color("7a5537"), 0.55, 0.0], "hall_walnut": ["timber", Color("5c3d29"), 0.52, 0.0], "hall_velvet": ["weave", Color("6a2f30"), 0.95, 0.0],
	"hall_oak_7a5d3f": ["timber", Color("7a4b2e"), 0.74, 0.0],
	"hall_oak_59412f": ["timber", Color("5c3f2b"), 0.7, 0.0], "hall_oak_806042": ["timber", Color("7a4b2e"), 0.78, 0.0], "hall_oak": ["timber", Color("a98857"), 0.62, 0.0]}

## the painted picture -> the scan that stands for it now (data/surfaces.json)
const SCAN := {"plaster": "plaster", "stone": "ashlar", "slate": "limestone", "timber": "timber_turned", "boards": "boards_turned", "weave": "cloth",
	"panel": "panel_oak"}

static func painted(m: Material) -> void:
	if not m is StandardMaterial3D or m.has_meta("painted"):
		return
	var key := ""
	for k in PAINT:
		if m.resource_name.begins_with(k) and k.length() > key.length():
			key = k
	if key == "":
		return
	var p: Array = PAINT[key]
	m.set_meta("painted", true)
	m.albedo_color = Color(p[1].r, p[1].g, p[1].b, m.albedo_color.a)
	m.roughness = p[2]
	m.metallic = p[3]
	if SCAN.has(p[0]):      # the real thing in the painted picture's place, at its true size (the halls' UVs are in metres)
		var was: Vector3 = m.uv1_scale.sign()
		load("res://scripts/real_dress.gd").wear(m, SCAN[p[0]], float(load("res://scripts/real_surface.gd").sets()[SCAN[p[0]]].metres), 1.0, Vector3.ONE, true)
		if p[0] in ["timber", "boards", "panel"]:      # oak is brown, not red: the grain brings its own warmth
			var c: Color = m.albedo_color
			m.albedo_color = Color.from_hsv(c.h + 0.012, c.s * 0.78, c.v, c.a)
		m.uv1_scale *= Vector3(was.x if was.x != 0.0 else 1.0, was.y if was.y != 0.0 else 1.0, 1.0)
	if key == "hall_iron":      # forged iron, photographed (model/polish/tex/cast_iron): at metal 0.5 with no sky to
		# reflect, every strap and stud drew flat black (the great doors' bars, every door's hinges)
		m.albedo_texture = load("res://model/polish/tex/cast_iron/albedo.jpg")
		m.normal_enabled = true
		m.normal_texture = load("res://model/polish/tex/cast_iron/normal.jpg")
		m.normal_scale = 0.8
		m.roughness_texture = load("res://model/polish/tex/cast_iron/rough.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 2.0

## every material of a room exported from the Halls kit
static func paint(n: Node) -> void:
	for i in n.find_children("*", "MeshInstance3D", true, false):
		if i.mesh != null:
			for k in i.mesh.get_surface_count():
				painted(i.mesh.surface_get_material(k))

# ---------------------------------------------------------------- materials: the Entrance Hall's own, laid by the metre

## "plaster", "panel", "oak" (mid), "dark", "stone", "slate", "iron", "brass", "door"
static func mat(key: String) -> StandardMaterial3D:
	if _mats.is_empty():
		var found := {}
		var hall: Node = load("res://model/wings/entrance-hall.glb").instantiate()
		for n in hall.find_children("*", "MeshInstance3D", true, false):
			for i in n.mesh.get_surface_count():
				var m: Material = n.mesh.surface_get_material(i)
				if m is StandardMaterial3D and m.resource_name.begins_with("hall_"):
					painted(m)
					found[m.resource_name] = m
		hall.free()
		var wanted := {"plaster": "hall_plaster_c4bcae", "panel": "hall_panel_b49b84", "oak": "hall_oak_806042", "dark": "hall_oak_59412f",
			"stone": "hall_stone_b7b0a6", "slate": "hall_slate_ffffff", "iron": "hall_iron_6f6a66", "brass": "hall_brass_e2c58a", "door": "hall_door_9a8670"}
		for k in wanted:
			var m: StandardMaterial3D = found[wanted[k]].duplicate() if found.has(wanted[k]) else StandardMaterial3D.new()
			m.uv1_triplanar = true
			m.uv1_world_triplanar = false
			m.uv1_scale = Vector3.ONE * (absf(m.uv1_scale.x) if found.has(wanted[k]) else 1.0)
			m.uv1_offset = Vector3.ZERO
			m.cull_mode = BaseMaterial3D.CULL_BACK
			_mats[k] = m
	return _mats[key]

static func plain(c: Color, rough := 0.6, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

# ---------------------------------------------------------------- stonework and joinery

static func part(parent: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = UvLay.wear(mesh, m, at)
	i.material_override = m
	i.position = at
	parent.add_child(i)
	return i

static func box(parent: Node3D, from: Vector3, to: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = (to - from).abs()
	return part(parent, b, m, (from + to) * 0.5)

static func rod(parent: Node3D, from: Vector3, to: Vector3, r: float, m: Material, sides := 12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = from.distance_to(to)
	c.radial_segments = sides
	c.rings = 1
	var i := part(parent, c, m, (from + to) * 0.5)
	var d := (to - from).normalized()
	if absf(d.y) < 0.999:
		i.quaternion = Quaternion(Vector3.UP, d)
	return i

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:      # Godot's front faces run clockwise
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_tri(st, a, b, c, n)
	_tri(st, a, c, d, n)

## turned work: `profile` is the outline as (radius, height) from the bottom up. Round the turn it is smooth; every step
## of the outline keeps its own edge
static func lathe(profile: Array, sides := 28) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in profile.size() - 1:
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[k + 1]
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		var first := v.size()
		for i in sides + 1:
			var t := TAU * i / sides
			for p in [a, b]:
				v.append(Vector3(cos(t) * p.x, p.y, sin(t) * p.x))
				n.append(Vector3(cos(t) * out.x, out.y, sin(t) * out.x))
				uv.append(Vector2(float(i) / sides, p.y))
		for i in sides:
			var j := first + i * 2
			# a point on the axis has no width: leave out the triangle that would have none
			if b.x > 0.0001:
				idx.append_array([j, j + 3, j + 1])
			if a.x > 0.0001:
				idx.append_array([j, j + 2, j + 3])
	return _surface(v, n, uv, idx)

## a round rod bent along `points`, closed at both ends
static func tube(points: PackedVector3Array, r: float, sides := 8) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var side := Vector3.ZERO
	for k in points.size():
		var along := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		side = (side - along * side.dot(along)).normalized()
		for i in sides + 1:
			var out := side.rotated(along, TAU * i / sides)
			v.append(points[k] + out * r)
			n.append(out)
			uv.append(Vector2(float(i) / sides, k * 0.05))
	var row := sides + 1
	for k in points.size() - 1:
		for i in sides:
			var j := k * row + i
			idx.append_array([j, j + row, j + 1, j + 1, j + row, j + row + 1])
	for end in [0, points.size() - 1]:
		var out := (points[end] - points[1 if end == 0 else end - 1]).normalized()
		var middle := v.size()
		v.append(points[end])
		n.append(out)
		uv.append(Vector2.ZERO)
		for i in sides + 1:
			v.append(v[end * row + i])
			n.append(out)
			uv.append(Vector2.ZERO)
		for i in sides:
			var a := middle + 1 + i
			if end == 0:
				idx.append_array([middle, a, a + 1])
			else:
				idx.append_array([middle, a + 1, a])
	return _surface(v, n, uv, idx)

## Many still pieces drawn as one: every surface in `list` (MeshInstance3Ds under `root`) that shares a look, whether
## it casts a shadow and, if `cell` is given, a part of the room that many metres across, becomes a single mesh under
## `root`. The pieces are hidden, not freed: whatever still looks for them finds them.
static func merge(root: Node3D, list: Array, cell := 0.0) -> Array:
	var groups := {}      # [material, shadow, cell] -> [[vertex, normal, uv, colour], index]
	var back := root.global_transform.affine_inverse()
	for m: MeshInstance3D in list:
		var t: Transform3D = back * m.global_transform
		var turn: Basis = t.basis.inverse().transposed()
		var flip := t.basis.determinant() < 0.0
		var at := (t * m.mesh.get_aabb()).get_center()
		for s in m.mesh.get_surface_count():
			var look: Material = m.get_active_material(s)
			var key := [look, m.cast_shadow, Vector3i((at / cell).floor()) if cell > 0.0 else Vector3i.ZERO]
			if not groups.has(key):
				groups[key] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array(), false]
			var g: Array = groups[key]
			var a: Array = m.mesh.surface_get_arrays(s)
			var first: int = g[0].size()
			var count: int = a[Mesh.ARRAY_VERTEX].size()
			for i in count:
				g[0].append(t * a[Mesh.ARRAY_VERTEX][i])
				g[1].append((turn * a[Mesh.ARRAY_NORMAL][i]).normalized())
				g[2].append(a[Mesh.ARRAY_TEX_UV][i] if a[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO)
				g[3].append(a[Mesh.ARRAY_COLOR][i] if a[Mesh.ARRAY_COLOR] != null else Color.WHITE)
			g[5] = g[5] or a[Mesh.ARRAY_COLOR] != null
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(count))
			if idx.is_empty():
				idx = PackedInt32Array(range(count))
			for i in range(0, idx.size() - 2, 3):
				g[4].append_array([first + idx[i], first + idx[i + (2 if flip else 1)], first + idx[i + (1 if flip else 2)]])
		m.visible = false
	var out := []
	for key in groups:
		var g: Array = groups[key]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = g[0]
		a[Mesh.ARRAY_NORMAL] = g[1]
		a[Mesh.ARRAY_TEX_UV] = g[2]
		if g[5]:
			a[Mesh.ARRAY_COLOR] = g[3]
		a[Mesh.ARRAY_INDEX] = g[4]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var i := part(root, mesh, key[0])
		i.cast_shadow = key[1]
		out.append(i)
	return out

static func _surface(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

# the outline of an arched opening w wide and h high, from the left foot over the top to the right foot
static func _outline(w: float, h: float, arch: bool) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-w / 2.0, 0)])
	if arch:
		var r := minf(w / 2.0, h)
		for k in SEG + 1:
			var a := PI - PI * k / SEG
			p.append(Vector2(cos(a) * w / 2.0, h - r + sin(a) * r))
	else:
		p.append(Vector2(-w / 2.0, h))
		p.append(Vector2(w / 2.0, h))
	p.append(Vector2(w / 2.0, 0))
	return p

## a door leaf or panel: the arched shape, d thick, standing on y 0 and centred on x and z
## (`half` -1 or 1: only its left or right leaf)
static func slab(w: float, h: float, d: float, arch := true, half := 0.0) -> ArrayMesh:
	var o := _outline(w, h, arch)
	if half != 0.0:
		var one := PackedVector2Array()
		if half > 0.0:
			one.append_array([Vector2.ZERO, Vector2(0, h)])
		for q in o:
			if q.x * half > 0.0001:
				one.append(q)
		if half < 0.0:
			one.append_array([Vector2(0, h), Vector2.ZERO])
		o = one
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := Vector2(half * w / 4.0, h * 0.45)
	for i in o.size():
		var a := o[i]
		var b := o[(i + 1) % o.size()]
		for z in [d / 2.0, -d / 2.0]:
			_tri(st, Vector3(mid.x, mid.y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(0, 0, signf(z)))
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		_quad(st, Vector3(a.x, a.y, d / 2.0), Vector3(b.x, b.y, d / 2.0), Vector3(b.x, b.y, -d / 2.0), Vector3(a.x, a.y, -d / 2.0), Vector3(out.x, out.y, 0))
	return st.commit()

## the stone surround of an opening: a band t wide standing d proud of z 0
static func surround(w: float, h: float, t: float, d: float, arch := true) -> ArrayMesh:
	var a := _outline(w, h, arch)
	var b := _outline(w + t * 2.0, h + t, arch)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in a.size() - 1:
		var i0 := Vector3(a[i].x, a[i].y, d)
		var i1 := Vector3(a[i + 1].x, a[i + 1].y, d)
		var o0 := Vector3(b[i].x, b[i].y, d)
		var o1 := Vector3(b[i + 1].x, b[i + 1].y, d)
		var back := Vector3(0, 0, -d)
		_quad(st, i0, i1, o1, o0, Vector3.BACK)
		var n := Vector3(a[i + 1].y - a[i].y, a[i].x - a[i + 1].x, 0).normalized()
		if n.dot(((o0 + o1) - (i0 + i1)) * 0.5) < 0.0:
			n = -n
		_quad(st, o0, o1, o1 + back, o0 + back, n)
		_quad(st, i0, i1, i1 + back, i0 + back, -n)
	return st.commit()

## a wall from x 0 to `length`, `high`, its face at z 0 looking to +z and `thick` behind, with openings
## [{x (middle), w, sill, top, arch}]
static func wall(length: float, high: float, openings: Array, thick := 0.3) -> ArrayMesh:
	var cuts := [0.0, length]
	for o in openings:
		for k in SEG + 1:
			cuts.append(clampf(o.x - o.w / 2.0 + o.w * (0.5 - 0.5 * cos(PI * k / SEG)), 0.0, length))
	cuts.sort()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curve := func(o: Dictionary, x: float) -> float:
		if not o.get("arch", true):
			return o.top
		var r: float = minf(o.w / 2.0, o.top - o.sill)
		var u := clampf((x - o.x) / (o.w / 2.0), -1.0, 1.0)
		return o.top - r + sqrt(maxf(0.0, 1.0 - u * u)) * r
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.0001:
			continue
		var hole = null
		for o in openings:
			if (a + b) / 2.0 > o.x - o.w / 2.0 and (a + b) / 2.0 < o.x + o.w / 2.0:
				hole = o
		for z in [0.0, -thick]:
			var n := Vector3.BACK if z == 0.0 else Vector3.FORWARD
			if hole == null:
				_quad(st, Vector3(a, 0, z), Vector3(b, 0, z), Vector3(b, high, z), Vector3(a, high, z), n)
				continue
			if hole.sill > 0.001:
				_quad(st, Vector3(a, 0, z), Vector3(b, 0, z), Vector3(b, hole.sill, z), Vector3(a, hole.sill, z), n)
			_quad(st, Vector3(a, curve.call(hole, a), z), Vector3(b, curve.call(hole, b), z), Vector3(b, high, z), Vector3(a, high, z), n)
		if hole != null:
			var ya: float = curve.call(hole, a)
			var yb: float = curve.call(hole, b)
			_quad(st, Vector3(a, ya, 0), Vector3(b, yb, 0), Vector3(b, yb, -thick), Vector3(a, ya, -thick), Vector3(yb - ya, a - b, 0).normalized())
			if hole.sill > 0.001:
				_quad(st, Vector3(a, hole.sill, 0), Vector3(b, hole.sill, 0), Vector3(b, hole.sill, -thick), Vector3(a, hole.sill, -thick), Vector3.UP)
	for o in openings:
		for s in [-1.0, 1.0]:
			var x: float = o.x + s * o.w / 2.0
			var y: float = curve.call(o, x)
			_quad(st, Vector3(x, o.sill, 0), Vector3(x, y, 0), Vector3(x, y, -thick), Vector3(x, o.sill, -thick), Vector3(-s, 0, 0))
	# the ends and the top
	for x in [0.0, length]:
		_quad(st, Vector3(x, 0, 0), Vector3(x, high, 0), Vector3(x, high, -thick), Vector3(x, 0, -thick), Vector3(-1.0 if x == 0.0 else 1.0, 0, 0))
	_quad(st, Vector3(0, high, 0), Vector3(length, high, 0), Vector3(length, high, -thick), Vector3(0, high, -thick), Vector3.UP)
	return st.commit()

## a soft glow turned to the camera, `size` metres, standing on its foot at `at`: a flame, or the bright heart of one
static func glow(parent: Node3D, size: Vector2, tint: Vector3, strength: float, sharpness: float, at := Vector3.ZERO, kind := "glow") -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	q.center_offset = Vector3(0, size.y * 0.4, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % ("candle_flame" if kind == "flame" else "glow"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("sharpness", sharpness)
	var i := part(parent, q, m, at)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.set_meta("soft", kind)
	return i

## painted leather: the weave's grain in a palette colour
static func hide(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://model/wings/tex/paint_weave.jpg")
	m.albedo_color = c
	m.roughness = 0.72
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.0
	return m

## a box with rounded edges between two corners (wing_mend.gd rounded_box)
static func soft_box(parent: Node3D, from: Vector3, to: Vector3, r: float, m: Material) -> MeshInstance3D:
	return part(parent, load("res://scripts/wing_mend.gd").rounded_box(AABB(from, to - from), r), m)

## a travelling trunk on two skids: its lid's seam, two straps over it, brass at the corners, a lock, a handle at each
## end and a luggage label (`paper`)
static func trunk(parent: Node3D, at: Vector3, yaw: float, size: Vector3, hide_: Material, strap: Material, paper: Material) -> Node3D:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = yaw
	parent.add_child(g)
	var brass := mat("brass")
	var w := size.x / 2.0
	var d := size.z / 2.0
	var h := size.y
	for s in [-1.0, 1.0]:
		soft_box(g, Vector3(s * w * 0.72 - 0.035, 0.0, -d + 0.02), Vector3(s * w * 0.72 + 0.035, 0.045, d - 0.02), 0.012, mat("dark"))
	soft_box(g, Vector3(-w, 0.035, -d), Vector3(w, h, d), 0.035, hide_)
	var seam := h * 0.68
	soft_box(g, Vector3(-w - 0.007, seam - 0.014, -d - 0.007), Vector3(w + 0.007, seam + 0.014, d + 0.007), 0.007, strap)
	for s in [-1.0, 1.0]:
		var x: float = s * w * 0.5
		soft_box(g, Vector3(x - 0.032, h - 0.012, -d - 0.012), Vector3(x + 0.032, h + 0.012, d + 0.012), 0.01, strap)
		for z in [-1.0, 1.0]:
			soft_box(g, Vector3(x - 0.032, 0.05, z * d - 0.011), Vector3(x + 0.032, h - 0.004, z * d + 0.011), 0.009, strap)
			for y in [0.075, h - 0.035]:      # the corners
				var c := Vector3(s * (w - 0.028), y, z * (d - 0.028))
				soft_box(g, c - Vector3(0.036, 0.04, 0.036), c + Vector3(0.036, 0.04, 0.036), 0.018, brass)
		# the end's handle
		var loop := PackedVector3Array()
		for k in 9:
			var t := PI * k / 8.0
			loop.append(Vector3(s * (w + 0.004 + 0.035 * sin(t)), seam - 0.07 - 0.045 * sin(t), -0.09 * cos(t)))
		part(g, tube(loop, 0.012), strap)
	soft_box(g, Vector3(-0.045, seam - 0.075, d - 0.002), Vector3(0.045, seam + 0.02, d + 0.016), 0.007, brass)
	box(g, Vector3(-0.006, seam - 0.055, d + 0.014), Vector3(0.006, seam - 0.028, d + 0.018), mat("iron"))
	var label := Node3D.new()
	label.position = Vector3(w * 0.2, seam - 0.12, d + 0.004)
	label.rotation.z = -0.28
	g.add_child(label)
	soft_box(label, Vector3(-0.05, -0.03, 0.0), Vector3(0.05, 0.03, 0.007), 0.003, paper)
	for y in [0.008, -0.01]:
		box(label, Vector3(-0.032, y - 0.002, 0.0069), Vector3(0.02 + y, y + 0.002, 0.0078), mat("iron"))
	return g

## a small brass-edged board with a room's name, facing `facing` degrees (0 looks to +z)
static func plaque(parent: Node3D, text: String, at: Vector3, facing: float) -> Node3D:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = deg_to_rad(facing)
	parent.add_child(g)
	var w := clampf(0.2 + text.length() * 0.047, 0.5, 1.5)
	box(g, Vector3(-w / 2.0 - 0.015, -0.115, 0.0), Vector3(w / 2.0 + 0.015, 0.115, 0.022), mat("brass"))
	box(g, Vector3(-w / 2.0, -0.1, 0.0), Vector3(w / 2.0, 0.1, 0.032), mat("dark"))
	var l := Label3D.new()
	l.text = text
	l.font = load(FONT)
	l.font_size = 64
	l.pixel_size = minf(0.0015, (w - 0.08) / maxf(1.0, text.length() * 27.0))
	l.modulate = Color(0.96, 0.86, 0.62)
	l.outline_size = 0
	l.position = Vector3(0, 0, 0.035)
	g.add_child(l)
	return g

## a closed oak door in its stone surround, with iron straps, a brass ring and its sign
static func door_at(parent: Node3D, at: Vector3, facing: float, w: float, h: float, sign_ := "", moon := false) -> Node3D:
	var g = Door.new()
	g.name = "door " + sign_
	g.position = at
	g.rotation.y = deg_to_rad(facing)
	parent.add_child(g)
	# two leaves, each on its hinge at the door's edge, in front of a dark you only see past them (castle_door.gd)
	g.beyond = part(g, slab(w + 0.06, h + 0.03, 0.006), plain(Color(0.035, 0.024, 0.016), 1.0), Vector3(0, 0, -0.03))
	g.beyond.visible = false
	part(g, surround(w, h, 0.16, 0.1), mat("stone"))
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "leaf"
		hinge.position = Vector3(s * w / 2.0, 0, 0.035)
		g.add_child(hinge)
		var leaf := Node3D.new()      # laid out as the whole door is, and hung from its edge
		leaf.position = -hinge.position
		hinge.add_child(leaf)
		part(leaf, slab(w, h, 0.07, true, s), mat("door"))
		box(leaf, Vector3(0.0, 0, 0.03), Vector3(s * 0.006, h - 0.02, 0.042), mat("dark"))      # where the two leaves meet
		for y in [0.32, h * 0.42, h - w / 2.0 - 0.08]:
			box(leaf, Vector3(s * (w / 2.0 - 0.01), y - 0.035, 0.035), Vector3(s * 0.12, y + 0.035, 0.048), mat("iron"))
			for k in 3:
				var stud := SphereMesh.new()
				stud.radius = 0.018
				stud.height = 0.026
				stud.radial_segments = 10
				stud.rings = 5
				part(leaf, stud, mat("iron"), Vector3(s * lerpf(0.17, w / 2.0 - 0.07, k / 2.0), y, 0.05))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.058
		ring.outer_radius = 0.08
		ring.rings = 24
		ring.ring_segments = 8
		var r := part(leaf, ring, mat("brass"), Vector3(s * 0.13, 1.08, 0.055))
		r.rotation.x = PI / 2.0
		rod(leaf, Vector3(s * 0.13, 1.155, 0.03), Vector3(s * 0.13, 1.155, 0.065), 0.022, mat("brass"))
		as_one(leaf)
		g.leaves.append([hinge, s])
	if moon:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.15
		disc.bottom_radius = 0.15
		disc.height = 0.012
		disc.radial_segments = 32
		var m := part(g, disc, plain(Color(0.72, 0.82, 1.0), 0.4, 1.1), Vector3(0, h - 0.5, 0.045))
		m.rotation.x = PI / 2.0
		var cool := OmniLight3D.new()
		cool.light_color = Color(0.62, 0.74, 1.0)
		cool.light_energy = 0.7
		cool.omni_range = 2.6
		cool.position = Vector3(0, h - 0.5, 0.35)
		g.add_child(cool)
	if sign_ != "":
		plaque(g, sign_, Vector3(0, h + 0.32, 0.1), 0.0)
	return g

## The still pieces under `g` drawn as one mesh to a material: a door is 28 pieces, and a court has four of them, each drawn
## again for the sun's shadow and every lamp's.
static func as_one(g: Node3D) -> void:
	var by := {}
	for n: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		if n.material_override == null or n.get_child_count() > 0:
			continue
		if not by.has(n.material_override):
			by[n.material_override] = []
		by[n.material_override].append(n)
	for m in by:
		if by[m].size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n: MeshInstance3D in by[m]:
			var x := n.transform
			var up := n.get_parent()
			while up != g:
				x = up.transform * x
				up = up.get_parent()
			st.append_from(n.mesh, 0, x)
			n.get_parent().remove_child(n)
			n.free()
		part(g, st.commit(), m)

## The look of the arch between rooms `id` and `other`: data/styles.json (scripts/godot/make_styles.py) by the pair, else by
## the room, else {} for the castle's plain stone. The one place an arch's era is read, so the styles can change under it.
static func arch_style(id: String, other: String) -> Dictionary:
	if not _styles.has("ok"):
		_styles = {"ok": true}
		if FileAccess.file_exists(STYLES):
			var all = JSON.parse_string(FileAccess.get_file_as_string(STYLES))
			if all is Dictionary:
				_styles.all = all
	var all: Dictionary = _styles.get("all", {})
	var links: Dictionary = all.get("links", {})
	var slug = links.get("%s|%s" % [id, other], links.get("%s|%s" % [other, id], all.get("rooms", {}).get(id, "")))
	var s = all.get(str(slug), {})
	return s if s is Dictionary else {}

## The stone round an open arch, `w` by `h`, facing like a door (0 faces +z): the same surround a door has, in the
## style's stone if it has one. A room whose own model already carries a moulding round this arch (make_maze_rooms.py
## "archring") gets none, or the two would fight.
static func arch_frame(parent: Node3D, at: Vector3, facing: float, w: float, h: float, style := {}) -> Node3D:
	var g := Node3D.new()
	g.name = "arch"
	g.position = at
	g.rotation.y = deg_to_rad(facing)
	parent.add_child(g)
	for n in parent.find_children("archring*", "MeshInstance3D", true, false):
		if str(n.get_path()).contains("Glimpse"):      # the room beyond's own, seen through it
			continue
		var box: AABB = parent.global_transform.affine_inverse() * n.global_transform * n.get_aabb()
		if box.grow(0.4).has_point(at + Vector3(0, h, 0)):
			return g
	var stone: Material = mat("stone")
	var frame: Dictionary = style.get("frame", {})
	var rgb = frame.get("rgb", null)      # "#rrggbb", or [r, g, b] in 0-1 or 0-255
	if rgb is String and Color.html_is_valid(rgb):
		stone = plain(Color.html(rgb), float(frame.get("rough", 0.8)))
	elif rgb is Array and rgb.size() >= 3:
		var k := 255.0 if maxf(rgb[0], maxf(rgb[1], rgb[2])) > 1.0 else 1.0
		stone = plain(Color(rgb[0] / k, rgb[1] / k, rgb[2] / k), float(frame.get("rough", 0.8)))
	var shape: String = str(style.get("arch", {}).get("shape", "round"))
	part(g, surround(w, h, 0.16, 0.1, shape != "flat"), stone)
	return g

## a wall lantern: bracket, glass, flame and its light. Returns the light, so the way can light itself as you walk
static func lantern(parent: Node3D, at: Vector3, facing: float) -> OmniLight3D:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = deg_to_rad(facing)
	parent.add_child(g)
	box(g, Vector3(-0.05, -0.09, 0.0), Vector3(0.05, 0.09, 0.015), mat("iron"))
	rod(g, Vector3(0, 0.0, 0.0), Vector3(0, 0.0, 0.17), 0.011, mat("iron"), 8)
	for y in [-0.12, 0.1]:
		var cap := CylinderMesh.new()
		cap.top_radius = 0.02 if y > 0 else 0.07
		cap.bottom_radius = 0.085 if y > 0 else 0.05
		cap.height = 0.05
		cap.radial_segments = 12
		part(g, cap, mat("iron"), Vector3(0, y, 0.19))
	var glass := CylinderMesh.new()
	glass.top_radius = 0.062
	glass.bottom_radius = 0.05
	glass.height = 0.17
	glass.radial_segments = 12
	var pane := plain(Color(1.0, 0.72, 0.38, 0.55), 0.2, 1.6)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	part(g, glass, pane, Vector3(0, -0.01, 0.19)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.omni_range = 4.2
	l.light_energy = 0.6
	l.position = Vector3(0, 0.0, 0.34)
	l.set_meta("lantern", true)      # the castle lights it at dusk and puts it out at night (rhythm.gd)
	g.add_child(l)
	return l
