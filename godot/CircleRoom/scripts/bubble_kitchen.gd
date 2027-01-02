extends Node3D
## BLOCKOUT, only with -- --bubble: the kitchen bubble, a big round alcove of the circle room, half a level up, built at
## load. It opens off the tower through one wide stone-dressed arch, where the old stove and nook alcoves were, with a
## low curved soffit over the top of a curved stair. The stove, the tavern nook, the Sea Bay, the wash stand and the rising
## tea table are the exported model's own nodes, moved here under holders (names and local transforms kept, so the moving
## parts still move). Walls, floor, stair, threshold and lights are made here; the shelves are Poly Haven models already in
## web/assets. walker.gd and circle_walk.gd walk it (their bubble parts); bubble_check.gd (--bubbletest) the pictures and walks.
## Bearings are the web plan's: 0 the desk, 90 the closet, 180 the old stove, 270 the bed.

## The kitchen is part of the room (the creator locked it in, 2026-11-30); -- --nobubble gives the old room, for a
## before picture.
static func on(n: Node) -> bool:
	return not Slot.has(n, "--nobubble")

const Fine := preload("res://scripts/hearth_dress.gd")
const Fittings := preload("res://scripts/kitchen_fittings.gd")
## the hearth, the bookcase and the books made properly (hearth_dress.gd, 11 Dec 2026); -- --nofine for the old ones
func fine() -> bool:
	return not Slot.has(self, "--nofine")

const C := Vector3(1.36, 0, 1.2)          # the middle of the tower
const RAD := 2.25
const TH := 200.0                         # the bubble's bearing from the tower: the middle of the wide arch
const D := 3.98                           # middle to middle
const R2 := 2.5                           # was 1.8 in the first blockout
const FLOOR := 1.6 / 3.0                  # four risers of 0.133
const RISER := FLOOR / 4.0
const TREAD := 0.28
const R_TOP := 1.15                       # the top riser, from the bubble's middle; the lowest is at 1.99. Under the
                                          # soffit the floor is then 0.267, which leaves Elenwë (1.83 m) room under the 2.28 crown
const R_FOOT := R_TOP + 3.0 * TREAD
const PHI := 26.0                         # half the stair, seen from the bubble's middle
const ARCH_HALF := 35.0                   # half the arch, seen from the tower: from 165 to 235
const SPRING := 1.95                      # where the arch springs, and its crown under the gallery (2.34)
const HEAD := 2.28
const SOFFIT := RAD + 0.3                 # the arch runs back as a low vault to here, then the bubble's ceiling rises
const CEIL := FLOOR + 3.0                 # the bubble's wall top, and its crown
const TOP := FLOOR + 3.9
const CUT := [163.2, 237.7]               # the tower wall taken out: the old stove and nook arches and the pier between
const ARCH := {                           # bearing in the bubble: half width, sill, spring, crown (above its floor), depth
	"win": [135.0, 0.8, 0.42, 1.86, 1.98, 0.5], "wash": [175.0, 0.42, 0.0, 1.5, 1.8, 0.36],
	"stove": [215.0, 0.65, 0.0, 1.3, 1.9, 0.95], "nook": [275.0, 0.72, 0.0, 1.42, 1.98, 1.4],
	"shelf": [88.0, 0.5, 0.0, 2.02, 2.02, 0.23], "books": [318.0, 0.5, 0.0, 2.02, 2.02, 0.23]}      # the two bookcases sit in recesses
const WINDOW := [0.2, 1.48, 1.63]          # the window over the hearth: half width, sill, where its round head springs (over the mantel's books)
const WINDOW_SHARE := 1.0                 # its sun, against the bay's
const WINDOW_FILL := 0.013                # and the soft daylight it spreads round it, which makes no shadows
const LEFT_ALONE := ["n1835", "n1614", "n1630", "n1646", "n1718"]
const INKS := ["8c3b3b", "3f5f8a", "c79a3e", "4f7a4f", "7a4a7a", "b5653a", "2f4a5a", "d8c39a"]

var room
var model: Node3D
var zones := {}                           # name -> {"g": the move, "inv": into the old alcove's own frame, "box": its box there}
var holders := {}
var moved := 0
var split := 0
var mats := {}
var book_xf := []
var stove_light: Light3D      # its shadow only while the stove burns (FWI-153)
var day: SpotLight3D          # the daylight through the bay (scripts/sky.gd sets it)
var window_fill: OmniLight3D
var window_sun: SpotLight3D   # and its share through the window over the hearth
var book_ink := []
var jar_xf := []
var jar_ink := []
const JARS := ["6a8a5a", "c79a3e", "8a4b3a", "b8c8c0", "5a6a8a", "d8b070"]

static func dir(th: float) -> Vector3:
	return Vector3(sin(deg_to_rad(th)), 0, -cos(deg_to_rad(th)))

static func across(th: float) -> Vector3:
	return Vector3(-cos(deg_to_rad(th)), 0, -sin(deg_to_rad(th)))

static func mid() -> Vector3:
	return C + dir(TH) * D

static func frame(th: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis(across(th), Vector3.UP, dir(th)), at)

# half the opening in the bubble's own wall, seen from its middle (where the two circles cross)
static func seam() -> float:
	var d1 := (D * D + RAD * RAD - R2 * R2) / (2.0 * D)
	return rad_to_deg(acos((D - d1) / R2))

# how far the Sea Bay has moved (sky.gd measures the sea view's parallax from the bay)
static func bay_shift() -> Vector3:
	return mid() + dir(135) * (R2 - RAD) + Vector3(0, FLOOR, 0) - C

# the arch's height over a point of the tower's plan bearing
static func arch_height(th: float) -> float:
	var off := wrapf(th - TH, -180.0, 180.0)
	if absf(off) > ARCH_HALF:
		return 0.0
	return arch_top(RAD * sin(deg_to_rad(off)), RAD * sin(deg_to_rad(ARCH_HALF)), SPRING, HEAD)

func _zone(title: String, old: Transform3D, new: Transform3D, box_: AABB) -> void:
	zones[title] = {"g": new * old.affine_inverse(), "inv": old.affine_inverse(), "box": box_}

func setup(r) -> void:
	room = r
	name = "BubbleKitchen"
	model = room.nodes["n0"]
	var up := Vector3(0, FLOOR, 0)
	_zone("stove", frame(180, C), frame(ARCH.stove[0], mid() + dir(ARCH.stove[0]) * (R2 - RAD) + up), AABB(Vector3(-0.76, -0.1, 1.95), Vector3(1.52, 2.16, 1.4)))
	_zone("nook", frame(219, C), frame(ARCH.nook[0], mid() + dir(ARCH.nook[0]) * (R2 - RAD) + up), AABB(Vector3(-0.92, -0.1, 1.95), Vector3(1.84, 2.16, 1.8)))
	_zone("win", frame(135, C), frame(135, mid() + dir(135) * (R2 - RAD) + up), AABB(Vector3(-1.08, -0.1, 1.9), Vector3(2.16, 2.2, 1.4)))
	# the wash stand stands sideways in the closet, its back to the right-hand wall
	var old := Transform3D(Basis(-dir(90), Vector3.UP, across(90)), C + dir(90) * 3.625)
	_zone("wash", old, frame(ARCH.wash[0], mid() + dir(ARCH.wash[0]) * (R2 - 0.5) + up), AABB(Vector3(-0.33, -0.05, 0.425), Vector3(0.6, 1.13, 0.49)))
	_zone("tea", frame(180, C + dir(180) * 0.9), frame(215, mid() + up), AABB(Vector3(-1.1, -0.1, -1.1), Vector3(2.2, 0.8, 2.2)))
	_materials()
	_move()
	_move_lights()
	_prompts()
	_solids()
	_close_tower()
	_threshold()
	_shell()
	_exterior()
	_stair()
	_dress()
	_downstairs()
	_lights()
	_shelve()
	if room.player.hands.fire.fire_lamp != null:
		stove_light = room.player.hands.fire.fire_lamp[0]
	_roof_sounds()
	print("bubble: moved %d pieces, split %d, middle %s, radius %.2f, seam %.1f" % [moved, split, mid(), R2, seam()])

# FWI-153: a cold stove gives no light, so its shadow (six views of everything within 12 m, the whole main room through
# the arch) is drawn only while it burns. The look is the same.
func _process(_dt: float) -> void:
	_remarks()
	if stove_light != null:
		stove_light.shadow_enabled = room.player.hands.fire.level > 0.02
	var sky = room.get_node_or_null("Sky")
	if sky != null:
		for s in rains:
			sky.adopt(s[0], s[0] != roof_rain)
	creak_in -= _dt
	if creak_in <= 0.0 and not creaks.is_empty():      # the kitchen's own rafters, now and then
		creak_in = randf_range(40.0, 110.0)
		rafter.stream = creaks.pick_random()
		rafter.pitch_scale = randf_range(0.92, 1.05)
		rafter.position = mid() + dir(randf() * 360.0) * 1.4 + Vector3(0, CEIL, 0)
		rafter.play()
	if day != null and window_sun != null:
		window_sun.light_color = day.light_color
		window_sun.light_energy = day.light_energy * WINDOW_SHARE
		window_fill.light_color = day.light_color
		window_fill.light_energy = day.light_energy * WINDOW_FILL

# FWI-179: the lines are in web/shared/companions (room.upstairs, room.kitchen, room.smallFire), said through the
# together hook noticed(). Once per visit (a run of the game): a line the first time you come up into the kitchen,
# Juniper's welcome after it (retried until it can be said, while you are up there), and once, when you first stop to look at the small fire downstairs.
var up_visit := false
var welcomed := false
var fire_seen := false
var fire_watch := 0.0

# on the kitchen's own floor, judged across it (a figure's height is measured from its own root)
func in_kitchen(at: Vector2) -> bool:
	return at.distance_to(flat2(mid())) < R2

func _remarks() -> void:
	var t = room.together
	var me = room.player
	if t == null or me == null:
		return
	var up: bool = me.floor_y > FLOOR - 0.05 and in_kitchen(me.pos)      # once a visit: not again at every climb
	if not t.ambient or t.busy or t.menu_open or t.in_bed or t.duet_on or t.talking > 0.0 or me.up:
		fire_watch = 0.0
		return
	if up and not up_visit:
		up_visit = t.noticed("room.upstairs")
	elif up and not welcomed:
		var her: Vector3 = room.folk.position_of("juniper")
		if in_kitchen(Vector2(her.x, her.z)):
			welcomed = t.noticed("room.kitchen")
	if not fire_seen:
		var to: Vector3 = frame(135, C) * Vector3(0, 0.7, 2.5) - me.position
		var looking: bool = me.floor_y < 0.2 and to.length() < 2.0 and (-me.global_basis.z).dot(to.normalized()) > 0.9
		fire_watch = fire_watch + get_process_delta_time() if looking else 0.0
		if fire_watch > 1.2:
			fire_seen = t.noticed("room.smallFire")
	else:
		fire_watch = 0.0

# FWI-239: the rain on the kitchen's own low roof, over your head, and a creak from its rafters
var creaks := []
var rafter: AudioStreamPlayer3D
var creak_in := 25.0
var roof_rain: AudioStreamPlayer3D
var rains := []      # [player, its volume in steady rain]: sky.gd makes them follow the weather with the room's own
func _roof_sounds() -> void:
	for n in ["beam_creak_1", "beam_creak_2"]:
		creaks.append(load("res://audio/%s.ogg" % n))
	rafter = _speaker(null, -14.0, mid() + Vector3(0, CEIL, 0), 7.0)
	var rain: AudioStreamOggVorbis = load("res://audio/rain_roof_slate_steady.ogg").duplicate()      # its own copy, so the two never drum in step
	rain.loop = true
	roof_rain = _speaker(rain, -11.0, mid() + Vector3(0, TOP - 0.3, 0), 6.5)
	roof_rain.play(fmod(7.3, rain.get_length()))
	rains.append([roof_rain, roof_rain.volume_db])

func _speaker(stream: AudioStream, db: float, at: Vector3, reach: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 2.0
	p.max_db = 0.0
	p.max_distance = reach
	p.bus = &"Ambience"
	add_child(p)
	p.global_position = at
	return p

# ---------------------------------------------------------------- moving what exists
func _move() -> void:
	for part in ["n1558", "n1607", "n1608", "n1609", "n1610", "n1611", "n1612", "n1613", "n2967"]:
		if room.nodes.has(part):
			_carry(room.nodes[part], "tea")
	var whole := {"n184": "stove", "n355": "stove", "n267": "win", "n335": "nook"}
	for part in whole:
		if room.nodes.has(part):
			_carry(room.nodes[part], whole[part])
	_visit(model)
	# the two ferns stood under the arch and by the old bay; the picture beside the old stove would sit on the new arch's stones
	for p in [["n1614", 159.0, 1.96, 62.0, 2.15], ["n1630", 241.0, 1.96, 338.0, 2.15]]:
		if room.nodes.has(p[0]):
			_zone(p[0], frame(p[1], C + dir(p[1]) * p[2]), frame(p[3], mid() + dir(p[3]) * p[4] + Vector3(0, FLOOR, 0)), AABB())
			_carry(room.nodes[p[0]], p[0])
	if room.nodes.has("n1835"):
		_zone("frame", frame(160, C), frame(300, mid() + Vector3(0, FLOOR - 0.05, 0)) * Transform3D(Basis(), Vector3(0, 0, R2 - RAD)), AABB())
		_carry(room.nodes["n1835"], "frame")
	if room.nodes.has("n446"):
		room.nodes["n446"].visible = false      # the gallery bracket that stood on the pier between the two old arches

func _solids() -> void:
	# the hearth front, the tea table and Juniper's cushion are gone from the main floor; the raised hearth in the old bay is new
	var keep := []
	for b in room.data.solids:
		var at := Vector2(b.x0 + b.x1, b.z0 + b.z1) * 0.5
		if not (at.distance_to(Vector2(1.36, 2.1)) < 0.3 or at.distance_to(Vector2(1.46, 2.875)) < 0.2 or at.distance_to(Vector2(1.04, 2.79)) < 0.2):
			keep.append(b)
	for u in [-0.55, 0.0, 0.55]:
		var p := frame(135, C) * Vector3(u, 0, 2.08)
		keep.append({"x0": p.x - 0.17, "x1": p.x + 0.17, "z0": p.z - 0.17, "z1": p.z + 0.17})
	room.data.solids = keep

func _holder(zone: String, parent: Node3D) -> Node3D:
	var key := zone + str(parent.get_instance_id())
	if not holders.has(key):
		var h := Node3D.new()
		h.name = "Bubble_" + zone
		parent.add_child(h)
		h.transform = parent.global_transform.affine_inverse() * (zones[zone].g as Transform3D) * parent.global_transform
		holders[key] = h
	return holders[key]

func _carry(n: Node3D, zone: String) -> void:
	n.reparent(_holder(zone, n.get_parent()), false)      # its own transform stays as exported
	moved += 1

func _bounds(n: Node3D, inv: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D and mi.mesh != null:
			var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
			out = b if first else out.merge(b)
			first = false
	return AABB(Vector3(0, -99, 0), Vector3.ZERO) if first else out

func _visit(n: Node3D) -> void:
	for c in n.get_children():
		if not (c is Node3D) or str(c.name).begins_with("Bubble_") or str(c.name) in LEFT_ALONE:
			continue
		var found := ""
		var straddles := false
		for z in ["stove", "nook", "win", "wash"]:
			var b := _bounds(c, zones[z].inv)
			if zones[z].box.encloses(b):
				found = z
				break
			straddles = straddles or zones[z].box.intersects(b)
		if found != "":
			_carry(c, found)
		elif straddles:
			if c is MeshInstance3D and str(n.name) == "n1827":
				_split(c)      # leftovers the export merged by material across the whole room
			_visit(c)

func _split(mi: MeshInstance3D) -> void:
	for z in ["stove", "nook", "win", "wash"]:
		var inv: Transform3D = zones[z].inv * mi.global_transform
		var inside: AABB = zones[z].box
		if z in ["stove", "win"]:      # the wall frame between the two stays on its wall
			var m := 0.09 if z == "stove" else 0.2
			inside = AABB(inside.position + Vector3(m, 0, 0), inside.size - Vector3(2.0 * m, 0, 0))
		var take := func(a: Vector3, b: Vector3, c: Vector3) -> bool: return inside.has_point(inv * ((a + b + c) / 3.0))
		var both := divide(mi.mesh, take)
		if both[1].get_surface_count() == 0:
			continue
		var bit := MeshInstance3D.new()
		bit.mesh = both[1]
		bit.transform = mi.transform
		bit.cast_shadow = mi.cast_shadow
		mi.get_parent().add_child(bit)
		_carry(bit, z)
		mi.mesh = both[0]
		split += 1
		if both[0].get_surface_count() == 0:
			mi.visible = false
			return

# one mesh in two: [what stays, what take() takes]
static func divide(mesh: Mesh, take: Callable) -> Array:
	var out := [ArrayMesh.new(), ArrayMesh.new()]
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx = a[Mesh.ARRAY_INDEX]
		if idx == null or idx.is_empty():
			idx = PackedInt32Array(range(v.size()))
		var lists := [PackedInt32Array(), PackedInt32Array()]
		for i in range(0, idx.size() - 2, 3):
			var k := 1 if take.call(v[idx[i]], v[idx[i + 1]], v[idx[i + 2]]) else 0
			lists[k].append_array(PackedInt32Array([idx[i], idx[i + 1], idx[i + 2]]))
		for k in 2:
			if lists[k].is_empty():
				continue
			var b := a.duplicate()
			b[Mesh.ARRAY_INDEX] = lists[k]
			out[k].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			out[k].surface_set_material(out[k].get_surface_count() - 1, mesh.surface_get_material(s))
	return out

func zone_of(p: Vector3) -> String:
	for z in ["stove", "nook", "win", "wash", "tea"]:
		if zones[z].box.grow(0.06).has_point(zones[z].inv * p):
			return z
	return ""

func _under_holder(n: Node) -> bool:
	while n != null and n != room:
		if str(n.name).begins_with("Bubble_"):
			return true
		n = n.get_parent()
	return false

# lamps, flames, sounds and steam that the export left in the room's own frame
func _move_lights() -> void:
	var list: Array = room.find_children("*", "OmniLight3D", true, false)
	list += room.find_children("*", "AudioStreamPlayer3D", true, false)
	list += room.find_children("*", "GPUParticles3D", true, false)
	for m in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is QuadMesh and m.get_parent() in [room, model]:
			list.append(m)
	for n in list:
		if _under_holder(n) or not (n.get_parent() is Node3D) or n.get_viewport() != get_viewport():
			continue
		var z := zone_of(n.global_position)
		if z != "":
			_carry(n, z)
	for l in room.find_children("*", "SpotLight3D", true, false):      # the daylight through the bay, the first spot
		if not _under_holder(l):
			_carry(l, "win")
			break

# E-prompts follow what moved. Places you sit or play at are fixed in other scripts, so those are put away for now.
func _prompts() -> void:
	for k in ["tea", "shut"]:
		var p: Dictionary = room.parts[k]
		p.pos = zones["tea" if k == "tea" else "win"].g * p.pos
	var hands = room.player.hands
	for t in hands.list:
		var p: Vector3 = t.pos.call()
		var z := zone_of(p)
		if t.id.begins_with("tea") or t.id == "bay":      # the cushions and the window seat: you sit where they now are
			_follow_seat(t, zones["win" if t.id == "bay" else "tea"].g)
		elif z != "" and not t.id.begins_with("bench") and t.id != "seat_part":
			var to: Vector3 = zones[z].g * p
			t.pos = func(): return to
	for c in hands.fire.candles:
		var z := zone_of(c.pos)
		if z != "":
			c.pos = zones[z].g * c.pos
	# the places other scripts keep for the moved pieces
	var tea: Transform3D = zones.tea.g
	hands.cozy.TEA_AT = tea * hands.cozy.TEA_AT
	hands.fire.STOVE = zones.stove.g * hands.fire.STOVE
	hands.fire.KETTLE = zones.stove.g * hands.fire.KETTLE
	if room.together != null and room.together.get("TABLE") != null:
		room.together.TABLE = tea * room.together.TABLE
		room.together.TURN = 35.0      # the table turned with the room, from facing the old stove (180) to the new one (215)
		if room.together.get("bottle") != null:
			room.together.bottle.position = room.together.TABLE + Vector3(0, 0.03, 0)
	_nook_seat()

# a seat that moved: the prompt, where you sit and what you look at all follow it
func _follow_seat(t: Dictionary, g: Transform3D) -> void:
	var hands = room.player.hands
	var me = room.player
	var old_pos: Callable = t.pos
	t.pos = func(): return g * old_pos.call()
	if t.id.begins_with("tea"):      # low cushions: at the web's 1.6 m you had to stand on one before it was offered
		t.range = maxf(t.range, 1.75)
	var old_label: Callable = t.label
	t.label = func():
		if not hands.cozy._free(g * old_pos.call()):      # not where Juniper now kneels
			return ""
		# coming up the stair there is a cushion between you and the table: looked at squarely, the table is what you get
		if t.id.begins_with("tea") and hands.seat.is_empty():
			var ahead: Vector3 = -me.global_basis.z
			var to_table: Vector3 = (room.parts.tea.pos - me.position).normalized()
			if ahead.dot(to_table) > 0.985 and ahead.dot(to_table) > ahead.dot((t.pos.call() - me.position).normalized()):
				return ""
		return old_label.call()
	var old_act: Callable = t.act
	t.act = func():
		old_act.call()
		var s: Dictionary = hands.seat
		if s.is_empty():
			return
		var eye: Callable = s.eye
		var look: Callable = s.look
		s.eye = func(): return g * eye.call()
		s.look = func(): return g * look.call()
		if s.has("out"):
			var o3: Vector3 = g * Vector3(s.out.x, 0, s.out.y)
			s.out = Vector2(o3.x, o3.z)
		var e: Vector3 = s.eye.call()
		me.pos = Vector2(e.x, e.z)

# the tavern nook: sit on its bench at the table
func _nook_seat() -> void:
	var hands = room.player.hands
	var me = room.player
	var t := frame(ARCH.nook[0], mid() + Vector3(0, FLOOR, 0))
	var table := t * Vector3(0.0, 0.8, R2 + 0.6)
	var eye := t * Vector3(-0.42, 1.08, R2 + 0.6)
	var out3 := t * Vector3(0.0, 0.0, R2 - 0.45)
	hands.add("nook_sit", func(): return table, 1.9,
		func(): return "sit at the nook table" if hands.seat.is_empty() and not me.up else "",
		func(): hands.sit({"id": "nook_sit", "eye": func(): return eye, "look": func(): return table, "ok": func(): return true, "out": Vector2(out3.x, out3.z)}))

# ---------------------------------------------------------------- building
func _materials() -> void:
	var plain := {"plaster": "d9c49e", "wall": "d9c49e", "planks": "664024", "oak": "664024", "stone": "736b61", "slate": "4a4d52"}
	for p in [["plaster", "n336"], ["planks", "n354"], ["stone", "n338"], ["slate", "n355"], ["oak", "n1724"], ["wall", "n2"]]:
		var m: Material = null
		if room.nodes.has(p[1]) and room.nodes[p[1]] is MeshInstance3D:
			m = room.nodes[p[1]].get_active_material(0)
		if m is BaseMaterial3D:
			m = m.duplicate()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		else:
			print("bubble: no material from " + p[1])
			m = flat(Color(plain[p[0]]))
		mats[p[0]] = m
	for c in INKS:
		mats[c] = flat(Color(c).darkened(0.25))
	mats.dark = flat(Color(0.24, 0.13, 0.07))

func flat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

# quads gathered into one mesh: each corner is [place, uv]; the normal faces `to`
class Quads:
	var st := SurfaceTool.new()
	var used := false
	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	func quad(p: Array, to: Vector3) -> void:
		for tri in [[0, 1, 2], [0, 2, 3]]:
			var n: Vector3 = (p[tri[2]][0] - p[tri[0]][0]).cross(p[tri[1]][0] - p[tri[0]][0])
			if n.length() < 0.0000001:
				continue
			if n.dot(to) < 0.0:
				n = -n
				tri = [tri[0], tri[2], tri[1]]
			for i in tri:
				st.set_normal(n.normalized())
				st.set_uv(p[i][1])
				st.add_vertex(p[i][0])
			used = true
	func done(parent: Node3D, m: Material, title: String) -> void:
		if not used:
			return
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = title
		mi.mesh = st.commit()
		mi.material_override = m
		parent.add_child(mi)

func box(size: Vector3, m: Material, t: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
	mi.global_transform = t
	return mi

# a curved strip of wall round `at`: from lo at either edge up to hi
func _strip(q: Quads, at: Vector3, r: float, a0: float, a1: float, lo0: float, lo1: float, hi: float, outward := false) -> void:
	if minf(lo0, lo1) >= hi - 0.0005:
		return
	var p := func(a: float, y: float): return [at + dir(a) * r + Vector3(0, y, 0), Vector2(deg_to_rad(a) * RAD, y)]
	q.quad([p.call(a0, lo0), p.call(a1, lo1), p.call(a1, hi), p.call(a0, hi)], dir((a0 + a1) * 0.5) * (1.0 if outward else -1.0))

static func arch_top(u: float, hw: float, ys: float, yt: float) -> float:
	return ys + (yt - ys) * sqrt(maxf(0.0, 1.0 - u * u / (hw * hw)))

static func bearing(v: Vector3) -> float:
	return rad_to_deg(atan2(v.x, -v.z))

# a plain vaulted recess (for the wash stand and the small fireplace)
func _niche(t: Transform3D, w: Array, r: float, base: float, back: float, hole := []) -> void:
	var q := Quads.new()
	var prof := [[-w[1], base]]
	for k in 23:
		var a := PI - k * PI / 22.0
		prof.append([w[1] * cos(a), base + w[3] + (w[4] - w[3]) * sin(a)])
	prof.append([w[1], base])
	var heart := t * Vector3(0, base + w[3] * 0.6, back)
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		var za := sqrt(r * r - a[0] * a[0]) - 0.004
		var zb := sqrt(r * r - b[0] * b[0]) - 0.004
		q.quad([[t * Vector3(a[0], a[1], za), Vector2(a[1], za)], [t * Vector3(b[0], b[1], zb), Vector2(b[1], zb)], [t * Vector3(b[0], b[1], back), Vector2(b[1], back)], [t * Vector3(a[0], a[1], back), Vector2(a[1], back)]], heart - t * Vector3(a[0], a[1], back))
		if hole.is_empty():
			q.quad([[t * Vector3(a[0], a[1], back), Vector2(a[0], a[1])], [t * Vector3(b[0], b[1], back), Vector2(b[0], b[1])], [t * Vector3(b[0], base, back), Vector2(b[0], base)], [t * Vector3(a[0], base, back), Vector2(a[0], base)]], -t.basis.z)
	if not hole.is_empty():
		_back_with_hole(q, t, w, base, back, hole)
	q.done(self, mats.plaster, "Niche")

# the back of a niche in narrow upright strips, leaving out a round-topped hole: [half width, sill, where its arch springs]
func _back_with_hole(q: Quads, t: Transform3D, w: Array, base: float, back: float, hole: Array) -> void:
	var n := 80
	for i in n:
		var u0: float = lerpf(-w[1], w[1], float(i) / n)
		var u1: float = lerpf(-w[1], w[1], float(i + 1) / n)
		var top0: float = base + arch_top(u0, w[1], w[3], w[4]) + 0.03      # on past the vault, which hides it: its curve is cut finer than the vault's
		var top1: float = base + arch_top(u1, w[1], w[3], w[4]) + 0.03
		var um := (u0 + u1) * 0.5
		var spans := [[base, base, top0, top1]]
		if absf(um) < hole[0]:
			var low: float = hole[1]
			var high: float = hole[2] + sqrt(maxf(0.0, hole[0] * hole[0] - um * um))
			spans = [[base, base, low, low], [high, high, top0, top1]]
		for sp in spans:
			if sp[2] - sp[0] < 0.001:
				continue
			q.quad([[t * Vector3(u0, sp[0], back), Vector2(u0, sp[0])], [t * Vector3(u1, sp[1], back), Vector2(u1, sp[1])], [t * Vector3(u1, sp[3], back), Vector2(u1, sp[3])], [t * Vector3(u0, sp[2], back), Vector2(u0, sp[2])]], -t.basis.z)

func _model(path: String, at: Transform3D, size := Vector3.ONE) -> Node3D:
	# FWI-271: the models lie outside the project, where an exported game has nothing. What the kitchen needs of them, the
	# shapes in their flat colours, is kept in model/kitchen (made by -- --bakekitchen); the originals are only for making it
	var kept := "res://model/kitchen/%s.scn" % path.get_file().get_basename()
	if ResourceLoader.exists(kept) and not Slot.has(self, "--bakekitchen"):
		var ready_made: Node3D = load(kept).instantiate()
		add_child(ready_made)
		ready_made.global_transform = at * Transform3D(Basis.from_scale(size), Vector3.ZERO)
		loaded.append(kept)
		return ready_made
	var file := ProjectSettings.globalize_path("res://").path_join(path).simplify_path()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if not FileAccess.file_exists(file) or doc.append_from_file(file, state) != OK:
		print("bubble: no model " + path)
		return null
	var n: Node3D = doc.generate_scene(state)
	add_child(n)
	n.global_transform = at * Transform3D(Basis.from_scale(size), Vector3.ZERO)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			mi.set_surface_override_material(k, _tint(mi.mesh.surface_get_material(k)))
	if Slot.has(self, "--bakekitchen"):
		_keep(n, kept)
	return n

# the open shelves: cream paint, not the cold grey their pictures come down to
func _painted(path: String, at: Transform3D, size: Vector3) -> Node3D:
	var n := _model(path, at, size)
	if n != null and not Slot.has(self, "--nofittings"):
		var cream := flat(Color("e3d3b0"))
		cream.roughness = 0.7
		for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			mi.material_override = cream
	return n

var loaded := []
func _keep(n: Node3D, to: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://model/kitchen")
	var copy: Node3D = n.duplicate()
	copy.transform = Transform3D.IDENTITY
	for mi in copy.find_children("*", "MeshInstance3D", true, false) + ([copy] if copy is MeshInstance3D else []):
		var mesh: ArrayMesh = mi.mesh.duplicate()
		for k in mesh.get_surface_count():
			mesh.surface_set_material(k, null)      # the scanned pictures stay behind
		mi.mesh = mesh
	for c in copy.find_children("*", "", true, false):
		c.owner = copy
	var scene := PackedScene.new()
	scene.pack(copy)
	print("bake %s: %s" % [to, error_string(ResourceSaver.save(scene, to, ResourceSaver.FLAG_COMPRESS))])
	copy.free()

# the room's own surfaces are flat colours with a little roughness, not scanned detail: borrowed models are made to match
func _tint(m: Material) -> Material:
	var c := Color(0.55, 0.4, 0.28)
	if m is BaseMaterial3D:
		c = m.albedo_color
		var tex: Texture2D = m.albedo_texture
		if tex != null:
			var img := tex.get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
				c *= img.get_pixel(0, 0)
	var key := c.to_html(false)
	if not mats.has("tint" + key):
		var flat_m := flat(c.lightened(0.05))
		flat_m.roughness = 0.85
		mats["tint" + key] = flat_m
	return mats["tint" + key]

func _books(t: Transform3D, width: float, y: float, z: float, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var x := -width * 0.5
	while x < width * 0.5 - 0.05:
		var w := rng.randf_range(0.025, 0.05)
		var h := rng.randf_range(0.17, 0.25)
		book_xf.append(t * Transform3D(Basis.from_scale(Vector3(w, h, 0.16)), Vector3(x + w * 0.5, y + h * 0.5, z)))
		book_ink.append(Color(INKS[rng.randi() % INKS.size()]).darkened(0.25))
		x += w + 0.003

# every book is one instance of a single box: one draw for all of them
func _shelve() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Fine.book_mesh() if fine() else BoxMesh.new()      # covers, page block, bands and gilt, or the old plain box
	mm.instance_count = book_xf.size()
	for i in book_xf.size():
		mm.set_instance_transform(i, book_xf[i])
		mm.set_instance_color(i, book_ink[i])
	var m := flat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	var n := MultiMeshInstance3D.new()
	n.name = "Books"
	n.multimesh = mm
	if not fine():
		n.material_override = m
	add_child(n)
	var jm := MultiMesh.new()
	jm.transform_format = MultiMesh.TRANSFORM_3D
	jm.use_colors = true
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 24
	jm.mesh = cyl
	jm.instance_count = jar_xf.size()
	for i in jar_xf.size():
		jm.set_instance_transform(i, jar_xf[i])
		jm.set_instance_color(i, jar_ink[i])
	var glass := flat(Color.WHITE)
	glass.vertex_color_use_as_albedo = true
	glass.roughness = 0.25
	var jars := MultiMeshInstance3D.new()
	jars.name = "Jars"
	jars.multimesh = jm
	jars.material_override = glass
	add_child(jars)

func _lamp(at: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 2.0
	l.light_specular = 0.3
	add_child(l)
	l.global_position = at
	return l


# where a ray from `from` along `d` first meets a circle round C of radius r (INF if it never does)
static func ray_circle(from: Vector3, d: Vector3, r: float) -> float:
	var f := Vector2(from.x - C.x, from.z - C.z)
	var v := Vector2(d.x, d.z)
	var b := f.dot(v)
	var disc := b * b - (f.length_squared() - r * r)
	if disc < 0.0:
		return INF
	var t := -b - sqrt(disc)
	return t if t >= 0.0 else INF

# ---------------------------------------------------------------- the tower side: one wide arch
func _close_tower() -> void:
	var wall: MeshInstance3D = room.nodes["n2"]
	var gt := wall.global_transform
	var over := func(a: Vector3, b: Vector3, c: Vector3) -> bool:
		var v := gt * ((a + b + c) / 3.0) - C
		var th := fposmod(bearing(v), 360.0)
		return th > CUT[0] and th < CUT[1]
	wall.mesh = divide(wall.mesh, over)[0]
	var q := Quads.new()
	var n := 64
	for i in n:
		var a0: float = lerpf(CUT[0], CUT[1], float(i) / n)
		var a1: float = lerpf(CUT[0], CUT[1], float(i + 1) / n)
		_strip(q, C, RAD, a0, a1, arch_height(a0), arch_height(a1), 4.3)
	# the hole the Sea Bay left: closed below the sill (it stays), the arch above it kept for the raised hearth
	q.done(self, mats.wall, "TowerPatch")
	# collars that closed hairline cracks round the arches that are gone (room_fix.gd)
	for mi in room.find_children("ArchCollars", "MeshInstance3D", true, false):
		var at: Transform3D = mi.global_transform
		var gone := func(a: Vector3, b: Vector3, c: Vector3) -> bool:
			var v := at * ((a + b + c) / 3.0) - C
			var th := fposmod(bearing(v), 360.0)
			return v.y < 2.25 and th > CUT[0] - 2.0 and th < CUT[1] + 2.0
		mi.mesh = divide(mi.mesh, gone)[0]
	# the dressed stones round the arch, as round the other alcoves: a band standing a little proud of the plaster
	var hw := RAD * sin(deg_to_rad(ARCH_HALF))
	var pts := []      # [u, y, outward normal in (u, y)]
	for k in 9:
		pts.append([-hw, SPRING * k / 8.0, Vector2(-1, 0)])
	for k in range(1, 48):
		var a := PI - k * PI / 48.0
		var c := cos(a)
		var s := sin(a)
		var ey := HEAD - SPRING
		pts.append([hw * c, SPRING + ey * s, Vector2(c * ey, s * hw).normalized()])
	for k in range(8, -1, -1):
		pts.append([hw, SPRING * k / 8.0, Vector2(1, 0)])
	var band := Quads.new()
	var vw := 0.17
	var at_u := func(u: float, y: float, r: float): return _on_circle(u, r) + Vector3(0, y, 0)
	var run := 0.0
	for k in pts.size() - 1:
		var a: Array = pts[k]
		var b: Array = pts[k + 1]
		var l := Vector2(b[0] - a[0], b[1] - a[1]).length()
		var u0 := run / 0.62
		var u1 := (run + l) / 0.62
		run += l
		var ao: Vector2 = Vector2(a[0], a[1]) + a[2] * vw
		var bo: Vector2 = Vector2(b[0], b[1]) + b[2] * vw
		var face := -dir(TH)
		band.quad([[at_u.call(a[0], a[1], RAD - 0.028), Vector2(u0, 0)], [at_u.call(b[0], b[1], RAD - 0.028), Vector2(u1, 0)], [at_u.call(bo.x, bo.y, RAD - 0.028), Vector2(u1, 1)], [at_u.call(ao.x, ao.y, RAD - 0.028), Vector2(u0, 1)]], face)
		band.quad([[at_u.call(a[0], a[1], RAD - 0.028), Vector2(u0, 0.2)], [at_u.call(b[0], b[1], RAD - 0.028), Vector2(u1, 0.2)], [at_u.call(b[0], b[1], RAD + 0.01), Vector2(u1, 0.05)], [at_u.call(a[0], a[1], RAD + 0.01), Vector2(u0, 0.05)]], -(across(TH) * -a[2].x + Vector3.UP * a[2].y))
		band.quad([[at_u.call(ao.x, ao.y, RAD - 0.028), Vector2(u0, 0.8)], [at_u.call(bo.x, bo.y, RAD - 0.028), Vector2(u1, 0.8)], [at_u.call(bo.x, bo.y, RAD + 0.01), Vector2(u1, 0.95)], [at_u.call(ao.x, ao.y, RAD + 0.01), Vector2(u0, 0.95)]], across(TH) * -a[2].x + Vector3.UP * a[2].y)
	band.done(self, mats.stone, "ArchStones")

# a point on a circle round C, u across the arch's chord
func _on_circle(u: float, r: float) -> Vector3:
	return C + dir(TH + rad_to_deg(asin(clampf(u / r, -1.0, 1.0)))) * r

# the low vault under the arch, its two jambs, the ledge either side of the stair and its rail
func _threshold() -> void:
	var v := Quads.new()
	var n := 48
	for i in n:
		var a0: float = TH - ARCH_HALF + 2.0 * ARCH_HALF * i / n
		var a1: float = TH - ARCH_HALF + 2.0 * ARCH_HALF * (i + 1) / n
		var y0 := arch_height(a0)
		var y1 := arch_height(a1)
		var p := func(a: float, r: float, y: float): return [C + dir(a) * r + Vector3(0, y, 0), Vector2(deg_to_rad(a) * RAD, r)]
		v.quad([p.call(a0, RAD, y0), p.call(a1, RAD, y1), p.call(a1, SOFFIT, y1), p.call(a0, SOFFIT, y0)], Vector3.DOWN)
		_strip(v, C, SOFFIT, a0, a1, y0, y1, TOP + 0.2, true)
	for s in [-1.0, 1.0]:
		var a: float = TH + s * ARCH_HALF
		var p := func(r: float, y: float): return [C + dir(a) * r + Vector3(0, y, 0), Vector2(r, y)]
		v.quad([p.call(RAD, 0.0), p.call(SOFFIT + 0.02, 0.0), p.call(SOFFIT + 0.02, TOP + 0.2), p.call(RAD, TOP + 0.2)], across(a) * s)
	v.done(self, mats.plaster, "Soffit")
	# the ledge's face toward the main floor, and the rail along it, from the stair to each jamb
	var face := Quads.new()
	for s in [-1.0, 1.0]:
		# seen from the kitchen's middle the sides are the other way about: with the near one the ledge and its rail ran
		# right across the stair (FWI-156), and the floor behind them was open (FWI-188)
		var hit := _edge_bearing(-s)
		var far: float = TH + s * ARCH_HALF
		for k in 8:
			var f0: float = lerpf(hit, far, k / 8.0)
			var f1: float = lerpf(hit, far, (k + 1) / 8.0)
			_strip(face, C, RAD, minf(f0, f1), maxf(f0, f1), 0.0, 0.0, FLOOR)
		var pieces := 4
		for k in pieces:
			var a0: float = lerpf(hit, far, float(k) / pieces)
			var a1: float = lerpf(hit, far, float(k + 1) / pieces)
			var p0 := C + dir(a0) * (RAD + 0.07)
			var p1 := C + dir(a1) * (RAD + 0.07)
			var along := p1 - p0
			box(Vector3(0.14, 0.18, along.length() + 0.01), mats.stone, Transform3D(Basis.looking_at(along.normalized(), Vector3.UP), (p0 + p1) * 0.5 + Vector3(0, FLOOR + 0.09, 0)))
		# a short row of books on the lip, near the jamb, and a fern by the stair
		# by the stair, a small stack of books lying flat
		var at_stack := C + dir(lerpf(hit, far, 0.25)) * (RAD + 0.07) + Vector3(0, FLOOR + 0.18, 0)
		var y := 0.0
		for k in 4:
			var thick := 0.03 + 0.01 * (k % 2)
			var turn := Basis(Vector3.UP, deg_to_rad(lerpf(hit, far, 0.25) + 90.0 + (k * 23 % 17) - 8.0))
			book_xf.append(Transform3D(turn * Basis.from_scale(Vector3(0.2 - k * 0.015, thick, 0.14 - k * 0.01)), at_stack + Vector3(0, y + thick * 0.5, 0)))
			book_ink.append(Color(INKS[(k * 5 + 2) % INKS.size()]).darkened(0.25))
			y += thick
		for k in 3:
			var a := lerpf(hit, far, 0.58) + signf(far - hit) * rad_to_deg(k * 0.045 / RAD)
			var bw := 0.035 + 0.01 * (k % 3)
			var bh := 0.16 + 0.03 * ((k * 7) % 3)
			book_xf.append(Transform3D(Basis.looking_at(dir(a + 90.0), Vector3.UP) * Basis.from_scale(Vector3(0.14, bh, bw)), C + dir(a) * (RAD + 0.07) + Vector3(0, FLOOR + 0.18 + bh * 0.5, 0)))
			book_ink.append(Color(INKS[(k * 3 + int(s)) % INKS.size()]).darkened(0.25))
	face.done(self, mats.stone, "LedgeFace")

# the tower bearing where the stair's side meets the tower wall
func _edge_bearing(s: float) -> float:
	var d := dir(TH + 180.0 + s * PHI)
	var t := ray_circle(mid(), d, RAD)
	return fposmod(bearing(mid() + d * t - C), 360.0)

# ---------------------------------------------------------------- the bubble: wall with its alcoves, floor, ceiling
func _shell() -> void:
	var o := mid()
	var up := Vector3(0, FLOOR, 0)
	var q := Quads.new()
	var edges := []
	var half := seam()
	var first := TH + 180.0 + half
	for i in 241:
		edges.append(first + (360.0 - 2.0 * half) * i / 240.0)
	for k in ARCH:
		var w: Array = ARCH[k]
		var h := rad_to_deg(asin(w[1] / R2))
		for s in [-1.0, 1.0]:
			edges.append(first + fposmod(w[0] + s * h - first, 360.0))
	edges.sort()
	for i in edges.size() - 1:
		var a0: float = edges[i]
		var a1: float = edges[i + 1]
		if a1 - a0 < 0.0005:
			continue
		var lo0 := FLOOR
		var lo1 := FLOOR
		for k in ARCH:
			var w: Array = ARCH[k]
			if absf(wrapf((a0 + a1) * 0.5 - w[0], -180.0, 180.0)) < rad_to_deg(asin(w[1] / R2)):
				if w[2] > 0.0:
					_strip(q, o, R2, a0, a1, FLOOR, FLOOR, FLOOR + w[2])
				lo0 = FLOOR + arch_top(R2 * sin(deg_to_rad(wrapf(a0 - w[0], -180, 180))), w[1], w[3], w[4])
				lo1 = FLOOR + arch_top(R2 * sin(deg_to_rad(wrapf(a1 - w[0], -180, 180))), w[1], w[3], w[4])
		_strip(q, o, R2, a0, a1, lo0, lo1, CEIL)
	q.done(self, mats.wall, "BubbleWall")
	# a shallow cone of ceiling, stopping at the back of the vault
	var c := Quads.new()
	var f := Quads.new()
	# every 1.5 degrees, and exactly where the stair's sides, the vault and the tower cut across: between two whole steps
	# the floor and ceiling stopped short there and showed through (FWI-188, FWI-145)
	var turns := []
	for i in 240:
		turns.append(i * 1.5)
	for side in [-1.0, 1.0]:
		for off in [PHI - 0.08, PHI - 0.06]:      # a hair over the side, so no line shows between them
			turns.append(fposmod(TH + 180.0 + side * off, 360.0))
		for r in [RAD, SOFFIT]:
			var lo := 0.0
			var hi := 90.0
			for i in 40:      # where the ray that far round stops meeting the circle inside the bubble's wall
				var m := (lo + hi) * 0.5
				if ray_circle(o, dir(TH + 180.0 + side * m), r) < R2 + 0.01:
					lo = m
				else:
					hi = m
			turns.append(fposmod(TH + 180.0 + side * hi, 360.0))
	turns.sort()
	turns.append(turns[0] + 360.0)
	for i in turns.size() - 1:
		var a0: float = turns[i]
		var a1: float = turns[i + 1]
		if a1 - a0 < 0.0005:
			continue
		var rows := []
		for a in [a0, a1]:
			var lid := minf(R2 + 0.05, ray_circle(o, dir(a), SOFFIT) + 0.08)
			var ground := minf(R2 + 0.06, ray_circle(o, dir(a), RAD))
			if absf(wrapf(a - TH - 180.0, -180, 180)) < PHI - 0.07:
				ground = minf(ground, R_TOP)
			rows.append([lid, ground])
		for k in 4:
			var pt := func(a: float, r: float): return [o + dir(a) * r + Vector3(0, lerpf(TOP, CEIL, r / R2), 0), Vector2(dir(a).x, dir(a).z) * r]
			c.quad([pt.call(a0, rows[0][0] * k / 4.0), pt.call(a1, rows[1][0] * k / 4.0), pt.call(a1, rows[1][0] * (k + 1) / 4.0), pt.call(a0, rows[0][0] * (k + 1) / 4.0)], Vector3.DOWN)
		var fl := func(a: float, r: float): return [o + up + dir(a) * r, Vector2(o.x + dir(a).x * r, o.z + dir(a).z * r) * 0.5]
		f.quad([fl.call(a0, 0.0), fl.call(a0, rows[0][1]), fl.call(a1, rows[1][1]), fl.call(a1, 0.0)], Vector3.UP)
	c.done(self, mats.plaster, "BubbleCeiling")
	f.done(self, mats.planks, "BubbleFloor")
	for k in ["wash", "stove", "nook", "shelf", "books"]:
		var w: Array = ARCH[k]
		var t := frame(w[0], o)
		var n := Quads.new()
		var y := FLOOR - 0.001
		var pt := func(u: float, z: float): return [t * Vector3(u, y, z), Vector2(u, z) * 0.5]
		# a little wider and deeper than the alcove: it runs on under its walls, so no line shows through at their feet (FWI-145)
		var wide: float = w[1] + 0.06
		n.quad([pt.call(-wide, R2 - 0.2), pt.call(wide, R2 - 0.2), pt.call(wide, R2 + w[5] + 0.06), pt.call(-wide, R2 + w[5] + 0.06)], Vector3.UP)
		n.done(self, mats.slate if k == "stove" else mats.planks, "AlcoveFloor_" + k)
	for k in ARCH:
		_collar(frame(ARCH[k][0], o + up), R2, ARCH[k][1], ARCH[k][2], ARCH[k][3], ARCH[k][4])
	for k in ["wash", "shelf", "books"]:
		_niche(frame(ARCH[k][0], o), ARCH[k], R2, FLOOR, R2 + ARCH[k][5])

# FWI-144: the bubble seen from outside: a plastered wall a little out from its inner one, a box round each deep alcove (the
# Sea Bay, the wash stand, the stove and the nook), and a slate cone of roof over its ceiling. Nothing of it inside the
# tower's circle, so the main room never sees it, and it casts no shadow, so the daylight through the bay and the hearth
# window still comes in. The window panes draw the headland themselves; this is what a free eye outside or a gap sees.
const OUT_R := R2 + 0.3
const OUT_BOX := {"win": [1.15, 3.65, 2.3], "wash": [0.5, 3.0, 2.0], "stove": [0.85, 3.7, 2.25], "nook": [1.0, 4.1, 2.25]}      # half width, out to, top above the floor
const OUT_FOOT := -0.3
var outside_node: Node3D

func _exterior() -> void:
	var o := mid()
	outside_node = Node3D.new()
	outside_node.name = "BubbleOutside"
	add_child(outside_node)
	var tower := func(pts: Array) -> bool:      # any corner inside the tower's wall
		return pts.any(func(p): return Vector2(p[0].x - C.x, p[0].z - C.z).length() < RAD + 0.02)
	var walls := Quads.new()
	var roof := Quads.new()
	var put := func(q: Quads, pts: Array, to: Vector3):
		if not tower.call(pts):
			q.quad(pts, to)
	var low := func(a: float) -> float:      # where the round wall starts: over an alcove's box, above its flat top
		for k in OUT_BOX:
			var b: Array = OUT_BOX[k]
			var off := deg_to_rad(wrapf(a - ARCH[k][0], -180.0, 180.0))
			if cos(off) > 0.0 and absf(sin(off)) * OUT_R < b[0]:
				return FLOOR + b[2]
		return OUT_FOOT
	var eave := CEIL + 0.1
	for i in 360:
		var a0 := i * 1.0
		var a1 := a0 + 1.0
		var p := func(a: float, y: float): return [o + dir(a) * OUT_R + Vector3(0, y, 0), Vector2(deg_to_rad(a) * OUT_R, y)]
		var lo := maxf(low.call(a0), low.call(a1))
		put.call(walls, [p.call(a0, lo), p.call(a1, lo), p.call(a1, eave), p.call(a0, eave)], dir(a0 + 0.5))
		# the roof, from a little past the wall up to a point over the middle, everywhere above the ceiling inside
		for k in 8:
			var r0 := (OUT_R + 0.25) * k / 8.0
			var r1 := (OUT_R + 0.25) * (k + 1) / 8.0
			var rp := func(a: float, r: float): return [o + dir(a) * r + Vector3(0, lerpf(TOP + 0.45, eave, r / (OUT_R + 0.25)), 0), Vector2(o.x + dir(a).x * r, o.z + dir(a).z * r)]
			put.call(roof, [rp.call(a0, r0), rp.call(a1, r0), rp.call(a1, r1), rp.call(a0, r1)], Vector3.UP)
	for k in OUT_BOX:
		var b: Array = OUT_BOX[k]
		var t := frame(ARCH[k][0], o)
		var hw: float = b[0]
		var z0 := sqrt(OUT_R * OUT_R - hw * hw) - 0.05
		var z1: float = b[1]
		var top: float = FLOOR + b[2]
		var bp := func(x: float, y: float, z: float): return [t * Vector3(x, y, z), Vector2(x + z, y)]
		for s in [-1.0, 1.0]:
			put.call(walls, [bp.call(s * hw, OUT_FOOT, z0), bp.call(s * hw, OUT_FOOT, z1), bp.call(s * hw, top, z1), bp.call(s * hw, top, z0)], t.basis.x * s)
		put.call(walls, [bp.call(-hw, OUT_FOOT, z1), bp.call(hw, OUT_FOOT, z1), bp.call(hw, top, z1), bp.call(-hw, top, z1)], t.basis.z)
		var flat := func(x: float, z: float): return [t * Vector3(x, top, z), Vector2(x, z)]
		put.call(roof, [flat.call(-hw - 0.05, z0), flat.call(hw + 0.05, z0), flat.call(hw + 0.05, z1 + 0.08), flat.call(-hw - 0.05, z1 + 0.08)], Vector3.UP)
	walls.done(outside_node, mats.plaster, "OutsideWall")
	roof.done(outside_node, mats.slate, "OutsideRoof")
	for mi in outside_node.get_children():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# a thin band of plaster just behind a round wall, all along the edge of an arch in it: the moved alcoves were curved for
# the tower, so a hairline stayed open between their mouths and this wall (FWI-145)
func _collar(t: Transform3D, r: float, hw: float, low: float, spring: float, crown: float) -> void:
	var pts := []
	for k in 13:
		pts.append([Vector2(-hw, lerpf(low, spring, k / 12.0)), Vector2(-1, 0)])
	for k in range(1, 48):
		var a := PI - k * PI / 48.0
		pts.append([Vector2(hw * cos(a), spring + (crown - spring) * sin(a)), Vector2(cos(a) * (crown - spring), sin(a) * hw).normalized()])
	for k in range(12, -1, -1):
		pts.append([Vector2(hw, lerpf(low, spring, k / 12.0)), Vector2(1, 0)])
	var q := Quads.new()
	for k in pts.size() - 1:
		var c := []
		for pair in [[pts[k], -0.004], [pts[k + 1], -0.004], [pts[k + 1], 0.09], [pts[k], 0.09]]:
			var p: Vector2 = pair[0][0] + pair[0][1] * float(pair[1])
			c.append([t * Vector3(p.x, p.y, sqrt(r * r - p.x * p.x) + 0.014), p])
		q.quad(c, -t.basis.z)
	q.done(self, mats.plaster, "Collar")

# the curved stair: treads round the bubble's middle, its sides showing the ledge or the steps
func _stair() -> void:
	var o := mid()
	var back := TH + 180.0
	var tops := Quads.new()
	var sides := Quads.new()
	for k in 4:
		var y := FLOOR - RISER * k
		var r0 := R_TOP + TREAD * (k - 1)
		for i in 20:
			var a0 := back - PHI + 2.0 * PHI * i / 20
			var a1 := a0 + 2.0 * PHI / 20
			var p := func(a: float, r: float, yy: float): return [o + dir(a) * r + Vector3(0, yy, 0), Vector2(deg_to_rad(a) * (r0 + TREAD * 0.5) * 0.5, r - yy) / 1.2]      # the oak's picture goes twice across a unit
			if k > 0:
				tops.quad([p.call(a0, r0 - 0.02, y), p.call(a1, r0 - 0.02, y), p.call(a1, r0 + TREAD + 0.02, y), p.call(a0, r0 + TREAD + 0.02, y)], Vector3.UP)
			tops.quad([p.call(a0, r0 + TREAD - 0.04, y + 0.001), p.call(a1, r0 + TREAD - 0.04, y + 0.001), p.call(a1, r0 + TREAD + 0.02, y + 0.001), p.call(a0, r0 + TREAD + 0.02, y + 0.001)], Vector3.UP)
			sides.quad([p.call(a0, r0 + TREAD, y), p.call(a1, r0 + TREAD, y), p.call(a1, r0 + TREAD, y - RISER - 0.002), p.call(a0, r0 + TREAD, y - RISER - 0.002)], dir(back))
	for s in [-1.0, 1.0]:
		var a: float = back + s * PHI
		var r := R_TOP
		var end := maxf(R_FOOT, ray_circle(o, dir(a), RAD) + 0.005)      # past the lowest step, on to the ledge's corner
		while r < end - 0.001:
			var r1 := minf(r + 0.04, end)
			var at := o + dir(a) * ((r + r1) * 0.5)
			var top := FLOOR if Vector2(at.x - C.x, at.z - C.z).length() >= RAD else floor_at(Vector2(at.x, at.z))
			var p := func(rr: float, yy: float): return [o + dir(a) * rr + Vector3(0, yy, 0), Vector2(rr, yy)]
			sides.quad([p.call(r, top), p.call(r1, top), p.call(r1, -0.01), p.call(r, -0.01)], across(a) * s)
			r = r1
	tops.done(self, mats.oak, "StairTreads")
	# the last bit of main floor, between the lowest riser and where the tower's own boards end
	var apron := Quads.new()
	for i in 24:
		var a0 := back - PHI - 1.0 + (2.0 * PHI + 2.0) * i / 24
		var a1 := a0 + (2.0 * PHI + 2.0) / 24
		var p := func(a: float, r: float): return [o + dir(a) * r + Vector3(0, -0.006, 0), Vector2(o.x + dir(a).x * r, o.z + dir(a).z * r) * 0.5]
		apron.quad([p.call(a0, R_FOOT - 0.08), p.call(a1, R_FOOT - 0.08), p.call(a1, ray_circle(o, dir(a1), RAD) + 0.1), p.call(a0, ray_circle(o, dir(a0), RAD) + 0.1)], Vector3.UP)
	apron.done(self, mats.planks, "StairApron")
	sides.done(self, mats.dark, "StairRisers")

# ---------------------------------------------------------------- dressing the walls (FWI-139): Poly Haven shelves already in web/assets
func _dress() -> void:
	var o := mid() + Vector3(0, FLOOR, 0)
	# a tall open shelf in a recess on the pantry wall between the doorway and the bay (shelf_01, Gabriel Radić, CC0):
	# its back against the recess, its front a hair proud of the wall
	var a := frame(ARCH.shelf[0], o)
	_fill(_painted("../../web/assets/furniture/wall-shelf/shelf_01.glb", a * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, R2 + ARCH.shelf[5])), Vector3(0.95, 0.95, 0.95)), a, 3, true)
	# a dresser of display cubbies between the stove and the nook (wooden_display_shelves_01, James Ray Cock, CC0), every cubby filled
	var c := frame(244, o)
	if fine():      # a real bookcase in its place (hearth_dress.gd): carcass, cornice, its lamp, and books of every kind
		var back := sqrt(R2 * R2 - pow(Fine.CASE_W / 2.0, 2.0)) - 0.02
		var made: Dictionary = Fine.bookcase(self, c, back)
		Fine.fill(made.node, c, made.shelves, INKS + ["5a3a28", "2a3a2a", "6a2a2a", "3a2a3a", "a08050"], book_xf, book_ink, 5)
	else:
		_fill(_model("../../web/assets/furniture/wall-shelf/wooden_display_shelves_01.glb", c * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, R2 - 0.2)), Vector3(0.9, 0.95, 0.9)), c, 5, false)
	# a second open shelf in a recess between the nook and the doorway (shelf_01 again, 182 triangles: design bible row 54)
	var b := frame(ARCH.books[0], o)
	_fill(_painted("../../web/assets/furniture/wall-shelf/shelf_01.glb", b * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, R2 + ARCH.books[5])), Vector3(0.95, 0.95, 0.95)), b, 7, true)
	# a hanging shelf of the painted kind beside the wash stand (hanging_wall_shelf_painted_01, CC0, see web/assets/g1-furniture-arch-textiles)
	if not Slot.has(self, "--nofittings"):
		Fittings.wash_stand(self, frame(ARCH.wash[0], o))
		if room.nodes.has("n184"):
			Fittings.iron(room.nodes["n184"])
	var h := frame(160, o)
	_fill(_model("../../web/assets/g1-furniture-arch-textiles/hanging_wall_shelf_painted_01.glb", h * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.05, R2 - 0.01)), Vector3(0.55, 0.55, 0.55)), h, 11, false)

# books and jars on every shelf of a model: its boards are the upward faces of its own mesh, its cubbies are split by
# the faces that look across it. Laid out in `t`'s frame: x across the shelf, z out from the bubble's middle.
func _fill(n: Node3D, t: Transform3D, seed_: int, mostly_books: bool) -> void:
	if n == null:
		return
	var inv := t.affine_inverse()
	var tops := {}
	var sides := {}
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	for mi in meshes:
		if mi.mesh == null:
			continue
		var g: Transform3D = inv * mi.global_transform
		for k in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(k)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or idx.is_empty():
				idx = PackedInt32Array(range(v.size()))
			for i in range(0, idx.size() - 2, 3):
				var pa: Vector3 = g * v[idx[i]]
				var pb: Vector3 = g * v[idx[i + 1]]
				var pc: Vector3 = g * v[idx[i + 2]]
				var cr := (pb - pa).cross(pc - pa)
				var area := cr.length() * 0.5
				if area < 0.000001:
					continue
				var nn := cr.normalized()
				var mc := (pa + pb + pc) / 3.0
				lo = lo.min(mc)
				hi = hi.max(mc)
				if absf(nn.y) > 0.95:
					var key := roundi(mc.y / 0.02)
					tops[key] = tops.get(key, 0.0) + area
				elif absf(nn.x) > 0.95:
					var key := roundi(mc.x / 0.02)
					sides[key] = sides.get(key, 0.0) + area
	var boards := _peaks(tops, 0.2)
	var walls := _peaks(sides, 0.25).filter(func(x): return x > lo.x + 0.04 and x < hi.x - 0.04)
	walls = [lo.x] + walls + [hi.x]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var z := (lo.z + hi.z) * 0.5
	var deep := minf(0.16, hi.z - lo.z - 0.04)
	for i in boards.size() - 1:
		var y: float = boards[i]
		var room_up: float = boards[i + 1] - y - 0.03
		if room_up < 0.1:
			continue
		for w in walls.size() - 1:
			var x0: float = walls[w] + 0.025
			var x1: float = walls[w + 1] - 0.025
			var x := x0
			while x < x1 - 0.03:
				if rng.randf() < (0.1 if mostly_books else 0.45):      # a jar of tea, herbs or preserves
					var r := minf(rng.randf_range(0.03, 0.05), (x1 - x) * 0.5)
					if r < 0.02:
						break
					var tall := minf(rng.randf_range(0.08, 0.16), room_up - 0.01)
					jar_xf.append(t * Transform3D(Basis.from_scale(Vector3(r * 2.0, tall, r * 2.0)), Vector3(x + r, y + tall * 0.5, z)))
					jar_ink.append(Color(JARS[rng.randi() % JARS.size()]))
					x += r * 2.0 + 0.01
				else:
					var bw := rng.randf_range(0.022, 0.045)
					if x + bw > x1:
						break
					var bh := minf(rng.randf_range(0.15, 0.25), room_up - 0.01)
					book_xf.append(t * Transform3D(Basis.from_scale(Vector3(bw, bh, deep)), Vector3(x + bw * 0.5, y + bh * 0.5, z)))
					book_ink.append(Color(INKS[rng.randi() % INKS.size()]).darkened(0.25))
					x += bw + 0.003
				if rng.randf() < 0.06:
					x += rng.randf_range(0.04, 0.1)      # a gap where something was taken down

# where much of a model's area lies flat, at one height (or one offset across): its boards
static func _peaks(buckets: Dictionary, share: float) -> Array:
	var most := 0.0
	for k in buckets:
		most = maxf(most, buckets[k])
	var out := []
	var keys := buckets.keys()
	keys.sort()
	for k in keys:
		var a: float = buckets[k]
		if a >= most * share and a >= buckets.get(k - 1, 0.0) and a >= buckets.get(k + 1, 0.0):
			out.append(k * 0.02)
	return out

func _downstairs() -> void:
	# the small fireplace, raised on the old bay's sill: stone round Poly Haven's stone_fire_pit (CC0, see web/assets/architecture)
	var t := frame(135, C)
	var sill := 0.42
	_niche(t, [135.0, 0.8, 0.0, 1.44, 1.56], RAD, sill, 2.72, WINDOW)
	_collar(t, RAD, 0.8, sill, sill + 1.44, sill + 1.56)
	if fine():      # the hearth made properly (hearth_dress.gd): its stone, firebox, irons and the things on the mantel
		Fine.hearth(self, t)
	var s := flat(Color(0.42, 0.39, 0.35))
	var sooty := flat(Color(0.05, 0.04, 0.035))
	for b in ([] if fine() else [[Vector3(1.6, 0.03, 0.6), Vector3(0, 0.015, 1.98), mats.slate], [Vector3(1.72, sill, 0.1), Vector3(0, sill * 0.5, 2.2), s],
			[Vector3(1.72, 0.02, 0.56), Vector3(0, sill + 0.01, 2.44), mats.slate],
			[Vector3(0.22, 0.6, 0.26), Vector3(-0.4, sill + 0.3, 2.5), s], [Vector3(0.22, 0.6, 0.26), Vector3(0.4, sill + 0.3, 2.5), s],
			[Vector3(1.04, 0.14, 0.28), Vector3(0, sill + 0.67, 2.5), s], [Vector3(1.12, 0.05, 0.36), Vector3(0, sill + 0.765, 2.46), mats.oak],
			[Vector3(0.6, 0.6, 0.02), Vector3(0, sill + 0.3, 2.66), sooty]]):
		box(b[0], b[2], t * Transform3D(Basis(), b[1]))
	if not fine():
		var pit := _model("../../web/assets/architecture/stone_fire_pit.glb", t * Transform3D(Basis(), Vector3(0, sill + 0.06, 2.52)), Vector3(0.3, 0.4, 0.18))
		if pit != null:      # the stones were the colour of cream, so the whole pit read as white lumps: grey, smoked river stones
			var stone := flat(Color(0.3, 0.28, 0.26))
			for mi in pit.find_children("*", "MeshInstance3D", true, false):
				for k in mi.mesh.get_surface_count():
					mi.set_surface_override_material(k, stone)
		_logs(t, sill + 0.06, 2.52)
	var flame := box(Vector3.ONE, null, t * Transform3D(Basis(), Vector3(0, sill + (0.29 if fine() else 0.24), 2.54)))      # over the fine hearth's logs, not behind them
	var quad := QuadMesh.new()
	quad.size = Vector2(0.36, 0.36)
	flame.mesh = quad
	flame.material_override = room._shader("fire")
	flame.rotate_object_local(Vector3.BACK, PI)      # the shader's flames rise from v 0, which on a QuadMesh is the top
	if not fine():
		_books(t, 0.4, sill + 0.79, 2.48, 4)
	_lamp(t * Vector3(0, sill + 0.35, 2.3), Color(1.0, 0.54, 0.23), 1.4, 5.0)
	_hearth_window(t, 2.72)

# the wood in the small fireplace: split logs with bark and ringed sawn ends, two laid along, two across, one burnt black,
# on a bed of embers (before this the pit held only the flame, and its stones read as white lumps)
var _bark_m: StandardMaterial3D
var _end_m: StandardMaterial3D
var _burnt_m: StandardMaterial3D

func _log_materials() -> void:
	if _bark_m != null:
		return
	_bark_m = flat(Color(0.33, 0.22, 0.14))
	_burnt_m = flat(Color(0.07, 0.05, 0.04))
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.38, 0.23))
	g.set_color(1, Color(0.2, 0.13, 0.08))
	for i in range(1, 8):
		g.add_point(i / 9.0, Color(0.78, 0.58, 0.38) if i % 2 else Color(0.62, 0.43, 0.27))
	g.add_point(0.93, Color(0.4, 0.27, 0.17))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	_end_m = StandardMaterial3D.new()
	_end_m.albedo_texture = tex
	_end_m.roughness = 0.95

func _logs(t: Transform3D, y: float, z: float) -> void:
	_log_materials()
	var base := t * Transform3D(Basis(), Vector3(0, y, z))
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color(0.25, 0.04, 0.02)
	ember.emission_enabled = true
	ember.emission = Color(1.0, 0.34, 0.08)
	ember.emission_energy_multiplier = 1.6
	ember.roughness = 1.0
	for e in [Vector3(0, 0.07, 0), Vector3(-0.05, 0.07, 0.03), Vector3(0.06, 0.07, -0.02)]:
		var bed := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.05
		sm.radial_segments = 12
		sm.rings = 4
		bed.mesh = sm
		bed.material_override = ember
		add_child(bed)
		bed.global_transform = base * Transform3D(Basis(), e)
	# [where, turned about the upright, length, radius, burnt]
	for l in [[Vector3(0, 0.115, -0.06), 0.1, 0.27, 0.038, false], [Vector3(0.01, 0.115, 0.07), -0.08, 0.26, 0.04, false],
			[Vector3(-0.06, 0.19, 0.0), 1.62, 0.25, 0.034, false], [Vector3(0.07, 0.185, 0.01), 1.45, 0.24, 0.036, true]]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.height = l[2]
		c.top_radius = l[3] * 0.92
		c.bottom_radius = l[3]
		c.radial_segments = 10
		c.rings = 1
		mi.mesh = c
		mi.material_override = _burnt_m if l[4] else _bark_m
		for sgn in [-1.0, 1.0]:      # the sawn ends, a thin disc each (a cylinder mesh is one surface, so one material)
			var disc := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.height = 0.002
			dm.top_radius = l[3] * (0.92 if sgn > 0.0 else 1.0)
			dm.bottom_radius = dm.top_radius
			dm.radial_segments = 10
			dm.rings = 1
			disc.mesh = dm
			disc.material_override = _burnt_m if l[4] else _end_m
			disc.position = Vector3(0, sgn * (l[2] * 0.5 + 0.0008), 0)
			mi.add_child(disc)
		add_child(mi)
		mi.global_transform = base * Transform3D(Basis(Vector3.UP, l[1]) * Basis(Vector3.BACK, PI * 0.5), l[0])

# FWI-146: a small arched window over the hearth gives the main room its daylight back. The glass is one of the room's own
# panes (scripts/sky.gd draws the headland, the weather and the hour on it); a second sun comes through it, following the
# first one's colour and strength, scaled to the size of the window.
func _hearth_window(t: Transform3D, back: float) -> void:
	var hw: float = WINDOW[0]
	var low: float = WINDOW[1]
	var spring: float = WINDOW[2]
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector2(-hw, low), Vector2(hw, low)]
	for k in 25:
		var a := k * PI / 24.0
		rim.append(Vector2(hw * cos(a), spring + hw * sin(a)))
	var middle := Vector2(0, (low + spring) * 0.5)
	for k in rim.size():
		var a2: Vector2 = rim[k]
		var b2: Vector2 = rim[(k + 1) % rim.size()]
		for v in [middle, a2, b2]:
			glass.set_normal(-t.basis.z)
			glass.set_uv(Vector2(v.x / (2.0 * hw) + 0.5, 1.0 - (v.y - low) / (spring + hw - low)))
			glass.add_vertex(t * Vector3(v.x, v.y, back - 0.004))
	var pane := MeshInstance3D.new()
	pane.name = "HearthWindow"
	pane.mesh = glass.commit()
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = room._shader("window")
	pane.material_override = m
	add_child(pane)
	var sky = room.get_node_or_null("Sky")
	if sky != null:
		m.set_shader_parameter("ext_tex", sky.outside.get_texture())
		m.set_shader_parameter("film_exposure", sky.env.tonemap_exposure)
		sky.panes.append([pane, m])
		day = sky.daylight
	# its oak frame: a sill, the two jambs, the round head in short pieces, a mullion and a transom
	var oak: Material = mats.oak
	box(Vector3(hw * 2.0 + 0.1, 0.03, 0.1), oak, t * Transform3D(Basis(), Vector3(0, low - 0.015, back - 0.04)))
	for sd in [-1.0, 1.0]:
		box(Vector3(0.035, spring - low, 0.05), oak, t * Transform3D(Basis(), Vector3(sd * (hw + 0.0175), (low + spring) * 0.5, back - 0.02)))
	for k in 12:
		var a0 := k * PI / 12.0
		var a1 := (k + 1) * PI / 12.0
		var p0 := Vector3((hw + 0.0175) * cos(a0), spring + (hw + 0.0175) * sin(a0), back - 0.02)
		var p1 := Vector3((hw + 0.0175) * cos(a1), spring + (hw + 0.0175) * sin(a1), back - 0.02)
		var along := p1 - p0
		box(Vector3(0.035, 0.05, along.length() + 0.01), oak, t * Transform3D(Basis.looking_at(along.normalized(), Vector3(0, 0, -1)), (p0 + p1) * 0.5))
	box(Vector3(0.02, spring + hw - low, 0.02), oak, t * Transform3D(Basis(), Vector3(0, (low + spring + hw) * 0.5, back - 0.012)))
	box(Vector3(hw * 2.0, 0.02, 0.02), oak, t * Transform3D(Basis(), Vector3(0, spring, back - 0.012)))
	# the second sun, from outside and above, through the glass and down onto the main floor
	window_sun = SpotLight3D.new()
	window_sun.name = "HearthWindowSun"
	add_child(window_sun)
	window_sun.global_position = t * Vector3(0, 3.55, 5.5)
	window_sun.look_at(t * Vector3(0, 0, 0.3), Vector3.UP)
	window_sun.spot_range = 9.0
	window_sun.spot_angle = 11.0
	window_sun.spot_attenuation = 1.2
	window_sun.shadow_enabled = true
	window_sun.shadow_bias = 0.03
	window_sun.shadow_blur = 2.0
	window_sun.light_specular = 0.4
	window_fill = _lamp(t * Vector3(0, 1.8, 1.3), Color.WHITE, 0.0, 5.5)
	window_fill.light_specular = 0.0
	window_fill.reparent(window_sun, true)
	# and the rain on its glass, as at the other windows
	if sky != null:
		var rain := AudioStreamPlayer3D.new()
		var stream: AudioStreamOggVorbis = load("res://audio/rain_window_steady.ogg")
		stream.loop = true
		rain.stream = stream
		rain.volume_db = -10.0
		rain.unit_size = 1.5
		rain.max_db = 0.0
		rain.max_distance = 5.0
		add_child(rain)
		rain.global_position = t * Vector3(0, spring, back)
		rain.play()
		rains.append([rain, rain.volume_db])

# ---------------------------------------------------------------- light to judge it by (FWI-138): the room's own lantern and candles, no bare bulbs
func _lights() -> void:
	var o := mid() + Vector3(0, FLOOR, 0)
	# a copy of the lantern that hangs by the bay, over the tea table, with its own light
	var lantern: Node3D = room.nodes.get("n1490")
	if lantern != null:
		var copy: Node3D = lantern.duplicate()
		add_child(copy)
		copy.global_transform = Transform3D(lantern.global_basis, o + Vector3(0, 2.15, 0))
	_lamp(o + Vector3(0, 2.0, 0), Color(1.0, 0.7, 0.42), 0.75, 6.0)      # no shadow: it would draw the whole main room again (FWI-138 speed)
	# candles on little brackets round the wall: copies of the nook's candle
	var candle: Node3D = room.nodes.get("n2468")
	for a in [62.0, 112.0, 192.0, 262.0, 300.0, 336.0]:
		var at := o + dir(a) * (R2 - 0.1) + Vector3(0, 1.55, 0)
		box(Vector3(0.16, 0.025, 0.12), mats.oak, frame(a, at) * Transform3D(Basis(), Vector3(0, -0.012, 0)))
		if candle != null:
			var c: Node3D = candle.duplicate()
			add_child(c)
			c.global_transform = Transform3D(candle.global_basis, at)
		_lamp(at + Vector3(0, 0.2, 0) - dir(a) * 0.15, Color(1.0, 0.62, 0.32), 0.28, 3.2)
	# the daylight through the moved bay: softer edged, so it does not cut a hard white stripe across the wall
	for l in room.find_children("*", "SpotLight3D", true, false):
		if _under_holder(l):
			l.shadow_blur = 3.0
			l.light_size = 0.4
			l.spot_angle_attenuation = 2.2

# ---------------------------------------------------------------- walking (used by walker.gd and circle_walk.gd)
static func flat2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

static func rel(p: Vector2) -> Vector2:
	return p - flat2(mid())

# the bearing from the bubble's middle, measured from straight back toward the tower
static func off_axis(v: Vector2) -> float:
	return wrapf(rad_to_deg(atan2(v.x, -v.y)) - TH - 180.0, -180.0, 180.0)

static func tower_r(p: Vector2) -> float:
	return p.distance_to(flat2(C))

# NAN where the bubble has no say
static func floor_at(p: Vector2) -> float:
	var v := rel(p)
	var r := v.length()
	if absf(off_axis(v)) < PHI + 0.5 and r < R_FOOT:
		if r < R_TOP:
			return FLOOR
		return FLOOR - RISER * (floori((r - R_TOP) / TREAD) + 1)
	if r < R2 + 0.02 and tower_r(p) >= RAD - 0.01:
		return FLOOR
	return NAN

# where Juniper kneels at the tea table, moved up with it
static func juniper_spot() -> Vector2:
	var g := frame(215, mid() + Vector3(0, FLOOR, 0)) * frame(180, C + dir(180) * 0.9).affine_inverse()
	return flat2(g * Vector3(1.039, 0, 2.789))
