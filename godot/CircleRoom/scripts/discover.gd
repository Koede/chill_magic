extends Node
const Subtitles := preload("res://scripts/subtitles.gd")
const Weather := preload("res://scripts/weather.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")
## The small things to find in a room: notes, letters and books you can read, signs and old carvings, jars and tins with
## their labels, odd little curios, the castle's small working magic (chimes, a quill that writes, a cup that fills itself,
## a paper bird, a lost cloud in a jar ...), and secrets: two or three things to do in order, after which a panel, a loose
## stone, a drawer or a puzzle box opens on a keepsake. Keepsakes go to the curio shelf in your own room.
##
## A quiet trail runs through them: when you take a keepsake, a small wren carving appears beside the place, its beak
## turned toward the nearest secret you have not found; a wren on the shelf at home starts the trail, and one near the way
## in picks it up in the next room. Nothing says what is there. Your keepsake shelf fills as you go, with a ledger on top.
##
## Nothing is marked and nothing is listed: you find what you find. data/discoveries.json (made by
## scripts/godot/make_discoveries.py) says what each room holds; data/discover_spots/<room>.json (made by
## scripts/discover_bake.gd) says where things can sit. What you have found is kept in user://discoveries.json.

const Journal := preload("res://scripts/journal.gd")
const DATA := "res://data/discoveries.json"
const SPOTS := "res://data/discover_spots/%s.json"
const SAVE := "user://discoveries.json"
const REACH := 1.9

static var memory := {}       # {"found": {id: true}, "steps": {secret id: steps done}, "dials": {id: [..]}, "keepsakes": [{id, name, room}]}
static var loaded := false

var room
var room_id := ""
var circle := false
var items: Array = []
var spots := {"surface": [], "wall": [], "floor": []}
var used := {}                 # spot kind -> how many taken
var entries: Array = []        # {id, node, at: Vector3, label: Callable, act: Callable}
var live: Array = []           # things that move by themselves: {node, kind, item, t, ...}
var mats := {}
var target := -1
var reading := false
var pages: Array = []
var page_i := 0
var rng := RandomNumberGenerator.new()
var clock := 0.0
var shimmer_t := 0.0           # the finding charm: unfound things glint for a while
var built := {}                # item id -> its root node
var secrets := {}              # secret id -> {item, steps: [nodes], mech, reward}
var log_lines: Array = []      # for the self-check
var world := {}                # every room's things, from the data file
var wrens := {}                # secret id -> the carved wren beside its opened place
var shelf_node: Node3D         # the keepsake shelf at home
var shelf_wren: Node3D
var shelf_count := 0           # keepsakes standing on it
var shelf_cap := 0
var arrival_wren: Node3D

const TRAIL := ["circle", "entrance-hall", "dining-hall", "library", "observatory", "potion-lab", "greenhouse", "garden",
	"kitchen", "laundry", "infirmary", "headmaster", "bell-gallery", "boathouse", "post-room", "cove-hut",
	"fountain-court", "tree-court", "apiary-court", "cloister-walk", "west-corridor", "lantern-alcoves", "herb-garth",
	"orchard-court", "founders-court", "washing-court", "sea-terrace", "cliff-garden", "moonwell-pavilion"]
const PLACE := {"circle": "your own room", "entrance-hall": "the Entrance Hall", "dining-hall": "the Dining Hall", "library": "the Library",
	"observatory": "the Observatory", "potion-lab": "the Glass Tower", "greenhouse": "the Greenhouse", "garden": "the Garden",
	"kitchen": "the Kitchen", "laundry": "the Laundry", "infirmary": "the Infirmary", "headmaster": "the Headmaster's Office",
	"bell-gallery": "the Bell Gallery", "boathouse": "the Boathouse", "post-room": "the Post Room", "cove-hut": "the Cove Hut",
	"fountain-court": "the Fountain Court", "tree-court": "the Tree Court", "apiary-court": "the Apiary Court", "cloister-walk": "the Cloister Walk",
	"west-corridor": "the West Corridor", "lantern-alcoves": "the Lantern Alcoves", "herb-garth": "the Herb Garth", "orchard-court": "the Orchard Court",
	"founders-court": "the Founders' Court", "washing-court": "the Washing Court", "sea-terrace": "the Sea Terrace", "cliff-garden": "the Cliff Garden",
	"moonwell-pavilion": "the Moonwell Pavilion"}
const SLOTS := 7

# ------------------------------------------------------------------ start

func setup(r, id: String) -> void:
	room = r
	room_id = id
	circle = id == "circle"
	rng.seed = hash(id + "discover")
	if Slot.has(self, "--nodiscover"):
		return          # the room as it was, for comparing a check with and without
	_recall()
	Journal.enter(room, id)
	Journal.backfill(room, memory.found)      # what you had found before the journal was kept
	var all = JSON.parse_string(FileAccess.get_file_as_string(DATA)) if FileAccess.file_exists(DATA) else null
	if all == null or not all.rooms.has(id):
		return
	world = all.rooms
	items = all.rooms[id]
	if FileAccess.file_exists(SPOTS % id):
		var s = JSON.parse_string(FileAccess.get_file_as_string(SPOTS % id))
		if s is Dictionary:
			spots = s
	if id == "library":
		# the second gallery's east wall, from the lamps to the chained book, is the Quiet Shelf's (library_quests.gd): no notes pinned there
		spots["wall"] = (spots.get("wall", []) as Array).filter(func(s): return not (s[0] > 8.9 and s[1] > 5.0 and s[2] > 0.1 and s[2] < 4.7))
		# nor in the galleries' side strips (x beyond 7.8, up on the second floor): they are one body wide, and a thing laid there shuts the
		# gallery in two, so the nook, the Charms door and the bookcase could not be reached (the library check, 5 Dec)
		spots["floor"] = (spots.get("floor", []) as Array).filter(func(s): return not (int(s[4] if s.size() > 4 else 0) == 1 and absf(float(s[0])) > 7.8))
	if id == "circle":      # nor on the sill right in front of the small fire (fire_check.gd): the puzzle chest stood there
		spots["surface"] = (spots.get("surface", []) as Array).filter(func(s): return not (s[1] < 0.6 and Vector2(s[0], s[2]).distance_to(Vector2(3.16, 3.0)) < 0.5))
		# nor on the mantel shelf, which has its own clock, candlesticks and books now (hearth_dress.gd, 11 Dec 2026)
		spots["surface"] = (spots.get("surface", []) as Array).filter(func(s): return not (s[1] > 1.1 and s[1] < 1.4 and Vector2(s[0], s[2]).distance_to(Vector2(3.06, 2.9)) < 0.75))
	# nor on the dressed stone round an open arch (fine_arch.gd): a note pinned there would sit on its quoins
	if spots.has("wall"):
		for d in load("res://scripts/castle.gd").room(id).get("doors", {}).values():
			if d is Dictionary and d.has("gap") and d.has("build") and str(d.get("kind", "door")) in ["arch", "open"]:
				var b: Array = d.build
				var reach := float(d.get("wide", 2.4)) / 2.0 + 0.6
				spots["wall"] = (spots["wall"] as Array).filter(func(s): return Vector2(s[0], s[2]).distance_to(Vector2(b[0], b[2])) > reach or float(s[1]) > float(b[1]) + float(d.get("high", 3.0)) + 0.6)
	if spots.has("wall"):
		spots["wall"] = _off_doors(spots["wall"])
	# nor within a stride of where a door sets you down: you would arrive facing a thing, or hemmed in (the Kitchen's garden door)
	if spots.has("floor"):
		var landings: Array = []
		for d in load("res://scripts/castle.gd").room(id).get("doors", {}).values():
			if d is Dictionary and (d.get("arrive", []) as Array).size() == 4:
				landings.append(d.arrive)
		spots["floor"] = (spots["floor"] as Array).filter(func(s): return not landings.any(func(a): return int(a[3]) == int(s[4] if s.size() > 4 else 0) and Vector2(s[0], s[2]).distance_to(Vector2(a[0], a[1])) < 1.3))
	# nothing is laid on a stair: a thing there shuts the cells round it, and you could not climb (Dining Hall oak stair)
	if spots.has("floor") and "data" in room and room.data is Dictionary and room.data.has("grid") and room.data.grid.get("heights", []).size() > 0:
		spots["floor"] = (spots["floor"] as Array).filter(func(s): return int(s[4] if s.size() > 4 else 0) != 0 or not _on_slope(Vector2(s[0], s[2])))
	for k in spots:
		used[k] = 0
	var holder := Node3D.new()
	holder.name = "DiscoverThings"
	room.add_child(holder)
	for it in items:
		_place(it, holder)
	_draw_together(holder)
	if circle:
		_shelf(holder)
	_trail(holder)
	if id == "library":
		var quests = load("res://scripts/library_quests.gd").new()
		quests.name = "LibraryQuests"
		add_child(quests)
		quests.setup(self)
	print("DISCOVER %s: %d things, %d secrets, %d spots left" % [id, entries.size(), secrets.size(), _left()])
	var hours: Node = load("res://scripts/hidden_hours.gd").new()      # the hidden rooms' reach: your tune on the bells, the patchwork sky
	hours.room = get_parent()
	add_child(hours)
	if Slot.has(self, "--discovertest"):
		add_child(load("res://scripts/discover_check.gd").new())
	if Slot.has(self, "--taletest"):
		add_child(load("res://scripts/tale_check.gd").new())

func _left() -> int:
	var n := 0
	for k in spots:
		n += spots[k].size() - used[k]
	return n

# ------------------------------------------------------------------ memory

func _recall() -> void:
	if loaded:
		return
	loaded = true
	if not Slot.testing(self) and FileAccess.file_exists(SAVE):
		var m = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if m is Dictionary:
			memory = m
	for k in ["found", "steps", "dials"]:
		if not memory.get(k) is Dictionary:
			memory[k] = {}
	if not memory.get("keepsakes") is Array:
		memory["keepsakes"] = []
	if not memory.get("trail_done") is Dictionary:
		memory["trail_done"] = {}

func _remember() -> void:
	if Slot.testing(self):
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(memory))

func is_found(id: String) -> bool:
	return memory.found.has(id)

func _found(it: Dictionary) -> void:
	if is_found(it.id):
		return
	memory.found[it.id] = true
	_remember()
	var j: String = it.get("journal", "")
	Journal.add(room, room_id, str(it.id), Journal.voice(it, room_id), str(it.get("kind", "")))      # your own journal at the desk, in your own words
	if j != "" and room.has_method("keep"):
		room.keep(j, true)

# ------------------------------------------------------------------ where things go

## nothing is pinned to a shut door (a loose stone there read as a blank card): spots on a door's leaf are dropped. A room
## with too few other walls (the Moonwell Pavilion, all doorways) has them moved along the wall to just past the frame.
func _off_doors(walls: Array) -> Array:
	var doors: Array = []      # [middle (x, z), half the width to keep clear, top]
	for d in load("res://scripts/castle.gd").room(room_id).get("doors", {}).values():
		if not d is Dictionary or str(d.get("kind", "door")) != "door":
			continue
		if d.has("build"):
			var b: Array = d.build
			doors.append([Vector2(b[0], b[2]), float(d.get("wide", 1.2)) / 2.0 + 0.15, float(b[1]) + float(d.get("high", 2.4))])
		elif "data" in room and room.data is Dictionary:
			for t in room.data.get("ix", []):
				if t.has("pos") and str(t.get("label", "")) == str(d.get("thing", "")):
					doors.append([Vector2(t.pos[0], t.pos[2]), 0.75, float(t.pos[1]) + 1.4])
	# the Moonwell's doors stand in gateway piers that come 0.4 m into the room: a thing moved off a door goes on a pier's face
	var out := 0.0
	if room_id == "moonwell-pavilion":
		var gate: float = load("res://scripts/wing_moonwell_pavilion.gd").GATE_HALF
		for d in doors:
			d[1] = gate - 0.05
		out = 0.42
	var clear: Array = []
	var moved: Array = []
	for s in walls:
		var at := Vector2(s[0], s[2])
		var hit := doors.filter(func(d): return at.distance_to(d[0]) < maxf(d[1], 0.9) and float(s[1]) < d[2])
		if hit.is_empty():
			clear.append(s)
			continue
		var along := Vector2(cos(float(s[3])), -sin(float(s[3])))
		var side := 1.0 if (at - hit[0][0]).dot(along) >= 0.0 else -1.0
		var to: Vector2 = hit[0][0] + along * side * float(hit[0][1]) + Vector2(sin(float(s[3])), cos(float(s[3]))) * out
		var n: Array = s.duplicate()
		n[0] = to.x
		n[2] = to.y
		if not moved.any(func(m): return Vector2(m[0], m[2]).distance_to(to) < 0.3):
			moved.append(n)
	return clear if clear.size() >= 8 else clear + moved

func _spot(kind: String) -> Array:
	var order: Array = {"surface": ["surface"], "floor": ["floor"], "wall": ["wall"], "surface_only": ["surface"], "pinned": ["wall", "surface"]}.get(kind, ["surface"])
	for k in order:
		if spots.has(k) and used[k] < spots[k].size():
			var s: Array = spots[k][used[k]]
			used[k] += 1
			return [k, s]
	return []

func _at(it: Dictionary, holder: Node3D, kind: String) -> Node3D:
	var n := Node3D.new()
	holder.add_child(n)
	if it.has("at"):
		var a: Array = it.at
		n.position = Vector3(a[0], a[1], a[2])
		n.rotation.y = a[3] if a.size() > 3 else 0.0
		n.set_meta("on", it.get("spot", "surface"))
		return n
	var s := _spot(kind)
	# a narrow way (the library gallery's side walks) and the floor in front of the room's own things are left free
	while not s.is_empty() and s[0] == "floor" and (_cuts(Vector2(s[1][0], s[1][2]), int(s[1][4]) if s[1].size() > 4 else 0) or _crowds(s[1])):
		s = _spot(kind)
	if s.is_empty():
		n.queue_free()
		return null
	var p: Array = s[1]
	n.position = Vector3(p[0], p[1], p[2])
	n.rotation.y = p[3]
	n.set_meta("on", s[0])
	if s[0] == "floor":
		_keep_clear(Vector2(p[0], p[2]), int(p[4]) if p.size() > 4 else 0)
	if s[0] != "wall":
		n.rotation.y += rng.randf_range(-0.35, 0.35)     # nothing lies square
	return n

## true where the room's floor is raised (a stair's treads), 0.6 m round
func _on_slope(c: Vector2) -> bool:
	var g: Dictionary = room.data.grid
	var per: int = int(ceil(g.nx / 2.0))
	for dx in [-0.6, 0.0, 0.6]:
		for dz in [-0.6, 0.0, 0.6]:
			var i := roundi((c.x + dx - g.x0) / (g.cell * 2.0))
			var j := roundi((c.y + dz - g.z0) / (g.cell * 2.0))
			var k := j * per + i
			if i >= 0 and i < per and k >= 0 and k < g.heights.size() and absf(float(g.heights[k])) > 0.05:
				return true
	return false

## something stood on the floor (a broom sweeps round it) is walked round, not through, in a wing room's grid
func _keep_clear(c: Vector2, level: int) -> void:
	if not ("data" in room) or not (room.data is Dictionary) or not room.data.has("grid") or level >= room.data.grid.levels.size():
		return
	load("res://scripts/castle.gd").set_floor(room, level, false, func(q: Vector2) -> bool: return q.distance_to(c) < 0.45)

## is this floor spot where you would stand to use one of the room's own things?
func _crowds(p: Array) -> bool:
	if not ("data" in room) or not (room.data is Dictionary) or not room.data.has("ix"):
		return false
	var lv := int(p[4]) if p.size() > 4 else 0
	return (room.data.ix as Array).any(func(t): return t.has("pos") and int(t.get("level", 0)) == lv and Vector2(t.pos[0], t.pos[2]).distance_to(Vector2(p[0], p[2])) < 1.1)

## would keeping clear round c cut that floor in two? The open cells just outside the circle must still reach each other
## round it, within a few metres
func _cuts(c: Vector2, level: int) -> bool:
	if not ("data" in room) or not (room.data is Dictionary) or not room.data.has("grid") or level >= room.data.grid.levels.size():
		return false
	var g: Dictionary = room.data.grid
	var cells: String = g.levels[level].cells
	var ci := roundi((c.x - g.x0) / g.cell)
	var cj := roundi((c.y - g.z0) / g.cell)
	var r := ceili(1.8 / g.cell)
	var open := func(i: int, j: int) -> bool:
		if i < 0 or j < 0 or i >= int(g.nx) or j >= int(g.nz) or absi(i - ci) > r or absi(j - cj) > r:
			return false
		return cells[j * int(g.nx) + i] == "1" and Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell).distance_to(c) >= 0.45
	var ring := []
	for j in range(cj - 9, cj + 10):
		for i in range(ci - 9, ci + 10):
			if open.call(i, j) and Vector2(g.x0 + i * g.cell, g.z0 + j * g.cell).distance_to(c) < 0.62:
				ring.append(Vector2i(i, j))
	if ring.is_empty():
		return false
	var seen := {ring[0]: true}
	var todo := [ring[0]]
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = q + d
			if not seen.has(n) and open.call(n.x, n.y):
				seen[n] = true
				todo.append(n)
	return ring.any(func(q): return not seen.has(q))

func _place(it: Dictionary, holder: Node3D) -> void:
	if it.kind == "shelf":
		return
	if it.kind == "secret":
		_secret(it, holder)
		return
	var n := _at(it, holder, it.get("spot", "surface"))
	if n == null:
		return
	_prop(n, it.prop, it)
	built[it.id] = n
	if it.kind == "magic":
		live.append({"node": n, "kind": it.prop, "item": it, "t": 0.0, "busy": 0.0})
	elif it.prop in ["fern", "candles", "compass", "key", "portrait", "orrery", "chime", "cloudjar"]:
		live.append({"node": n, "kind": it.prop, "item": it, "t": 0.0, "busy": 0.0})
	var label: String = it.label
	_entry(it.id, n, _pick_point(n), func(): return label, func(): _use(it, n))

## the notes, books and curios that never move are drawn a few at a time, by look and part of the room, not each piece
## on its own (the Dining Hall had 325 of them): their nodes stay, hidden, for whatever looks for them
func _draw_together(holder: Node3D) -> void:
	var moving := {}
	for l in live:
		moving[l.node] = true
	var still := []
	for id in built:
		var n: Node3D = built[id]
		if not is_instance_valid(n) or moving.has(n):
			continue
		var it: Dictionary = items[items.find_custom(func(x): return x.get("id", "") == id)]
		if not it.kind in ["read", "curio", "charm"]:
			continue
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or m.get_child_count() > 0:
				continue
			var opaque := true
			for k in m.mesh.get_surface_count():
				var look := m.get_active_material(k)
				opaque = opaque and look is BaseMaterial3D and look.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
			if opaque:
				still.append(m)
	# each thing was built with its own copy of every look, so the merge (which groups by look) drew them one by one:
	# one shared look per kind of surface lets them draw together (IC-17)
	var looks := {}
	for m: MeshInstance3D in still:
		for k in m.mesh.get_surface_count():
			var look: BaseMaterial3D = m.get_active_material(k)
			var key := [look.albedo_color, look.albedo_texture, look.roughness, look.metallic, look.emission_enabled, look.emission,
				look.emission_energy_multiplier, look.emission_texture, look.cull_mode, look.shading_mode, look.uv1_scale, look.uv1_offset,
				look.uv1_triplanar, look.vertex_color_use_as_albedo, look.normal_texture, look.rim_enabled]
			if not looks.has(key):
				looks[key] = look
			if m.material_override != null:
				m.material_override = looks[key]
			else:
				m.set_surface_override_material(k, looks[key])
	if still.size() > 8:
		load("res://scripts/castle.gd").merge(holder, still, 8.0)      # wide cells: with dozens of looks, 4 m cells split them into a hundred draws

func _pick_point(n: Node3D) -> Vector3:
	return Vector3(0, 0.06, 0) if n.get_meta("on", "surface") != "wall" else Vector3(0, 0, 0.02)

func _entry(id: String, n: Node3D, off: Vector3, label: Callable, act: Callable) -> void:
	var e := {"id": id, "node": n, "off": off, "label": label, "act": act}
	entries.append(e)
	if circle:
		var hands = room.player.hands
		hands.add("disc_" + id, func(): return n.to_global(off) if is_instance_valid(n) else Vector3(0, -99, 0), REACH,
			func(): return label.call() if is_instance_valid(n) and n.is_visible_in_tree() else "", act, {"pri": -0.5})   # the room's own things always come first

# ------------------------------------------------------------------ using things

func _use(it: Dictionary, n: Node3D) -> void:
	log_lines.append("use " + it.id)
	match it.kind:
		"read":
			_sound(n, it.get("sound", "wings/paper/paper_handle.ogg"), -8.0)
			_read(it.pages)
		"magic":
			_magic(it, n)
		"tale":
			_tale(it, n)
		"tarot":
			_tarot(it, n)
		"charm":
			_sound(n, "wings/chime.ogg", -6.0, 1.5)
			shimmer_t = 14.0
			_say(it.say)
		_:
			if it.has("pages") and not it.pages.is_empty():
				_read(it.pages)
			elif it.has("say"):
				_say(it.say)
	_found(it)

func _read(what: Array) -> void:
	if what.is_empty():
		return
	if not circle:
		room.read(what.duplicate())
		_sound(null, "wings/paper/page_turn_%d.ogg" % rng.randi_range(1, 3), -10.0)
		return
	pages = what
	page_i = 0
	reading = true
	var h = room.player.hands
	h.reading = "discover"
	h.page.visible = true
	_show_page()

func _show_page() -> void:
	var h = room.player.hands
	var foot := "[i]E, or a click, puts it down.[/i]" if pages.size() < 2 else "[i]← → page %d of %d. E puts it down.[/i]" % [page_i + 1, pages.size()]
	h.page_text.text = str(pages[page_i]) + "\n\n" + foot

var last_said := ""
var keepsake_probe := false
func _reset_say() -> void:
	last_said = ""

func _gift_now_for_test(it: Dictionary) -> void:
	var g = it.get("gift")
	if g is Dictionary and str(g.when) in _sky_keys():
		_gift(it, g)

func _say(text: String) -> void:
	last_said = text
	if text == "":
		return
	if circle:
		room.speech.text = text
		room.speech.modulate.a = 1.0
		room.speech_t = 6.0
	else:
		room.say(text, 6.0)

func _sound(n, file: String, db := 0.0, pitch := 1.0) -> void:
	var path := "res://audio/" + file
	if not ResourceLoader.exists(path):
		return
	var p: Node
	if n != null and is_instance_valid(n):
		p = AudioStreamPlayer3D.new()
		p.unit_size = 2.0
		n.add_child(p)
	else:
		p = AudioStreamPlayer.new()
		add_child(p)
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = false
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.finished.connect(p.queue_free)
	p.play()

# ------------------------------------------------------------------ picking (wings: the walker has no list to join)

func _input(e: InputEvent) -> void:
	if reading:
		if e is InputEventKey and e.pressed and not e.echo:
			var k: Key = e.physical_keycode
			if k in [KEY_RIGHT, KEY_D] or (k in [KEY_E, KEY_ENTER] and page_i + 1 < pages.size()):
				if page_i + 1 < pages.size():
					page_i += 1
					_show_page()
					_sound(null, "wings/paper/page_turn_%d.ogg" % rng.randi_range(1, 3), -12.0)
				else:
					_close()
			elif k in [KEY_LEFT, KEY_A]:
				page_i = maxi(0, page_i - 1)
				_show_page()
			elif k in [KEY_E, KEY_ENTER, KEY_ESCAPE]:
				_close()
			get_viewport().set_input_as_handled()
		elif e is InputEventMouseButton and e.pressed:
			if page_i + 1 < pages.size():
				page_i += 1
				_show_page()
			else:
				_close()
			get_viewport().set_input_as_handled()
		return
	if circle or target < 0:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_E, KEY_ENTER]:
		var en: Dictionary = entries[target]
		en.act.call()
		get_viewport().set_input_as_handled()

func _close() -> void:
	reading = false
	var h = room.player.hands
	h.reading = ""
	h.page.visible = false
	_sound(null, "wings/paper/paper_handle.ogg", -14.0)

func _score(p: Vector3, cam: Camera3D) -> float:
	var d: Vector3 = p - cam.global_position
	if d.length() > REACH:
		return -INF
	var dot := d.normalized().dot(-cam.global_basis.z)
	if dot < 0.8:
		return -INF
	return dot * 2.0 - d.length() * 0.3

func _pick() -> int:
	var w = room.player
	if w == null or w.target >= 0 or not w.seat.is_empty() or not w.ride.is_empty() or w.held or room.panel.visible:
		return -1
	var res = room.get_node_or_null("Residents")
	if res != null and res.own_key and res._near_in_front() != "":
		return -1
	var cam: Camera3D = w
	var best := -INF
	var out := -1
	for i in entries.size():
		var en: Dictionary = entries[i]
		var n: Node3D = en.node
		if not is_instance_valid(n) or not n.is_visible_in_tree():
			continue
		if str(en.label.call()) == "":
			continue
		var s := _score(n.to_global(en.off), cam)
		if s > best:
			best = s
			out = i
	return out

# ------------------------------------------------------------------ every frame

func _process(dt: float) -> void:
	if room == null:
		return
	clock += dt
	if not circle and not entries.is_empty():
		target = _pick()
		if target >= 0:
			Subtitles.say_prompt(room.hint, "E   " + str(entries[target].label.call()).capitalize().left(1) + str(entries[target].label.call()).substr(1))
			room.hint.visible = not room.panel.visible
			room.dot.color = Color(1.0, 0.82, 0.48)
	for l in live:
		_animate(l, dt)
	shimmer_t = maxf(0.0, shimmer_t - dt)
	_shimmer()

# ================================================================== the props

func _mat(c: Color, rough := 0.7, metal := 0.0, glow := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var k := "%s|%.2f|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, glow, alpha]
	if mats.has(k):
		return mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats[k] = m
	return m

const PAPER := Color(0.9, 0.86, 0.74)
const INK := Color(0.16, 0.11, 0.08)
const BRASS := Color(0.78, 0.6, 0.3)
const WOOD := Color(0.42, 0.27, 0.15)
const DARKWOOD := Color(0.24, 0.15, 0.09)
const GLASS := Color(0.75, 0.86, 0.88)

# a folded paper crane, standing on its keel: pointed neck and tail swept up, and two wings hinged along its back
# (WingL and WingR, which the flap turns about x)
func _paper_bird(b: Node3D) -> void:
	var paper: StandardMaterial3D = _mat(Color(0.93, 0.9, 0.82), 0.9).duplicate()
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var front := Vector3(0.036, 0.03, 0)
	var back := Vector3(-0.036, 0.03, 0)
	var keel := Vector3(0, 0.0, 0)
	var head := Vector3(0.082, 0.082, 0)
	var body := []
	for z in [-0.016, 0.016]:
		var side := Vector3(0, 0.026, z)
		body.append_array([keel, front, side, keel, side, back,            # the two folds of the belly
			side, front, Vector3(0, 0.036, 0), back, side, Vector3(0, 0.036, 0),
			front, head, side.lerp(front, 0.6),                            # the neck
			back, Vector3(-0.098, 0.086, 0), side.lerp(back, 0.6)])        # the tail
	body.append_array([head, Vector3(0.102, 0.064, 0), head.lerp(front, 0.22)])      # the head folded down to a beak
	_folds(b, body, paper)
	for w in [["WingL", -1.0], ["WingR", 1.0]]:
		var tip := Vector3(-0.012, 0.004, 0.095 * w[1])
		var wing := _folds(b, [Vector3(0.028, 0, 0), tip, Vector3(0, 0.004, 0), Vector3(0, 0.004, 0), tip, Vector3(-0.03, 0, 0)], paper)
		wing.name = w[0]
		wing.position = Vector3(0, 0.032, 0)
		wing.rotation.x = -0.5 * w[1]

func _folds(p: Node3D, points: Array, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)      # creased, not rounded
	for v in points:
		st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	p.add_child(mi)
	return mi

func _box(p: Node3D, size: Vector3, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if size.y < 0.01 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(mi)
	return mi

func _cyl(p: Node3D, top: float, bottom: float, h: float, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO, sides := 18) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	mi.mesh = c
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi

func _ball(p: Node3D, r: float, m: Material, at := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	mi.mesh = s
	mi.material_override = m
	mi.position = at
	mi.scale = sc
	p.add_child(mi)
	return mi

func _ring(p: Node3D, r: float, w: float, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - w
	t.outer_radius = r
	t.rings = 24
	t.ring_segments = 8
	mi.mesh = t
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi

func _text(p: Node3D, s: String, px: float, c: Color, at: Vector3, width := 0.0, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.pixel_size = px
	l.font_size = 48
	l.outline_size = 0
	l.modulate = c
	l.position = at
	l.rotation = rot
	l.double_sided = false
	l.shaded = true
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = width / px
	p.add_child(l)
	return l

func _tint(it: Dictionary, fallback: Color) -> Color:
	if it.has("tint"):
		var t: Array = it.tint
		return Color(t[0], t[1], t[2])
	return fallback

## A small thing laid at n. Surface things stand on n's origin; wall things hang on it, their front facing +Z.
func _prop(n: Node3D, kind: String, it: Dictionary) -> void:
	var on_wall: bool = n.get_meta("on", "surface") == "wall"
	var words: String = it.get("text3d", "")
	match kind:
		"note":
			if on_wall:
				_box(n, Vector3(0.15, 0.2, 0.002), _mat(PAPER, 0.95), Vector3(0, 0, 0.001), Vector3(0, 0, rng.randf_range(-0.12, 0.12)))
				_ball(n, 0.007, _mat(Color(0.55, 0.12, 0.1), 0.4, 0.2), Vector3(0, 0.085, 0.004))
			else:
				_box(n, Vector3(0.14, 0.002, 0.19), _mat(PAPER, 0.95), Vector3(0, 0.001, 0))
				_box(n, Vector3(0.1, 0.0005, 0.004), _mat(INK, 0.9), Vector3(0, 0.0025, -0.05))
				_box(n, Vector3(0.11, 0.0005, 0.003), _mat(INK, 0.9), Vector3(0, 0.0025, -0.03))
				_box(n, Vector3(0.08, 0.0005, 0.003), _mat(INK, 0.9), Vector3(-0.01, 0.0025, -0.01))
		"tent":
			_box(n, Vector3(0.12, 0.002, 0.07), _mat(PAPER, 0.95), Vector3(0, 0.03, 0.022), Vector3(-1.0, 0, 0))
			_box(n, Vector3(0.12, 0.002, 0.07), _mat(PAPER, 0.95), Vector3(0, 0.03, -0.022), Vector3(1.0, 0, 0))
		"letter":
			if on_wall:
				_box(n, Vector3(0.16, 0.11, 0.003), _mat(Color(0.86, 0.8, 0.66), 0.95), Vector3(0, 0, 0.0015))
				_cyl(n, 0.012, 0.012, 0.004, _mat(Color(0.55, 0.1, 0.1), 0.4), Vector3(0, 0, 0.004), Vector3(PI / 2, 0, 0))
			else:
				_box(n, Vector3(0.16, 0.003, 0.11), _mat(Color(0.86, 0.8, 0.66), 0.95), Vector3(0, 0.0015, 0))
				_cyl(n, 0.012, 0.012, 0.004, _mat(_tint(it, Color(0.55, 0.1, 0.1)), 0.4), Vector3(0, 0.004, 0))
		"book":
			_book(n, _tint(it, _hue(str(it.get("id", it.get("name", ""))))), Vector3(0, 0, 0), 0.0)
		"books":
			var h := 0.0
			for i in rng.randi_range(2, 4):
				var t := 0.03 + rng.randf() * 0.02
				_book(n, _hue(str(it.get("id", "")) + str(i)), Vector3(rng.randf_range(-0.01, 0.01), h, 0), rng.randf_range(-0.25, 0.25), t)
				h += t
		"openbook":
			var c := _tint(it, _hue(str(it.get("id", it.get("name", "")))))
			_box(n, Vector3(0.15, 0.006, 0.22), _mat(c.darkened(0.2), 0.8), Vector3(-0.075, 0.003, 0), Vector3(0, 0, 0.06))
			_box(n, Vector3(0.15, 0.006, 0.22), _mat(c.darkened(0.2), 0.8), Vector3(0.075, 0.003, 0), Vector3(0, 0, -0.06))
			var l := _box(n, Vector3(0.14, 0.012, 0.205), _mat(PAPER, 0.95), Vector3(-0.07, 0.011, 0), Vector3(0, 0, 0.08))
			var r := _box(n, Vector3(0.14, 0.012, 0.205), _mat(PAPER, 0.95), Vector3(0.07, 0.011, 0), Vector3(0, 0, -0.08))
			l.name = "PageL"
			r.name = "PageR"
		"plaque":
			_box(n, Vector3(0.36, 0.13, 0.008), _mat(BRASS, 0.35, 0.85), Vector3(0, 0, 0.004))
			_text(n, words, 0.0006, Color(0.2, 0.13, 0.05), Vector3(0, 0, 0.0085), 0.33)
		"sign":
			_box(n, Vector3(0.42, 0.18, 0.02), _mat(WOOD, 0.75), Vector3(0, 0, 0.01))
			_text(n, words, 0.0007, Color(0.95, 0.88, 0.7), Vector3(0, 0, 0.0205), 0.38)
		"chalk":
			_text(n, words, 0.0005, Color(0.92, 0.92, 0.88, 0.8), Vector3(0, 0, 0.003), 0.4, Vector3(0, 0, rng.randf_range(-0.08, 0.08)))
		"carving":
			if on_wall:
				_text(n, words, 0.0005, Color(0.2, 0.13, 0.08, 0.85), Vector3(0, 0, 0.003), 0.36, Vector3(0, 0, rng.randf_range(-0.1, 0.1)))
			else:
				_text(n, words, 0.0004, Color(0.2, 0.13, 0.08, 0.85), Vector3(0, 0.003, 0), 0.3, Vector3(-PI / 2, 0, 0))
		"jar":
			var c := _tint(it, Color(0.5, 0.2, 0.6))
			_cyl(n, 0.035, 0.038, 0.11, _mat(GLASS, 0.05, 0.0, 0.0, 0.3), Vector3(0, 0.055, 0))
			_cyl(n, 0.033, 0.035, 0.07, _mat(c, 0.2, 0.0, 0.4, 0.85), Vector3(0, 0.037, 0))
			_cyl(n, 0.024, 0.022, 0.025, _mat(Color(0.6, 0.45, 0.3), 0.9), Vector3(0, 0.12, 0))
			_box(n, Vector3(0.05, 0.035, 0.001), _mat(PAPER, 0.95), Vector3(0, 0.06, 0.0385))
			if words != "":
				_text(n, words, 0.00018, INK, Vector3(0, 0.06, 0.04), 0.046)
		"tin":
			var c := _tint(it, _hue(str(it.get("id", it.get("name", "")))))
			_cyl(n, 0.04, 0.04, 0.09, _mat(c, 0.4, 0.6), Vector3(0, 0.045, 0))
			_cyl(n, 0.042, 0.042, 0.015, _mat(c.darkened(0.3), 0.35, 0.7), Vector3(0, 0.095, 0))
			_box(n, Vector3(0.06, 0.04, 0.001), _mat(PAPER, 0.95), Vector3(0, 0.045, 0.0405))
			if words != "":
				_text(n, words, 0.0002, INK, Vector3(0, 0.045, 0.0415), 0.055)
		"deck":
			for i in 6:
				_box(n, Vector3(0.07, 0.003, 0.115), _mat(Color(0.18, 0.12, 0.3), 0.7), Vector3(rng.randf_range(-0.002, 0.002), 0.002 + i * 0.003, 0), Vector3(0, rng.randf_range(-0.04, 0.04), 0))
			_ball(n, 0.008, _mat(BRASS, 0.3, 0.9, 0.6), Vector3(0, 0.021, 0), Vector3(1, 0.2, 1))
			var top := _box(n, Vector3(0.07, 0.003, 0.115), _mat(Color(0.82, 0.74, 0.55), 0.7), Vector3(0.09, 0.0015, 0.02), Vector3(0, 0.3, 0))
			top.name = "Card"
		"frame":
			_box(n, Vector3(0.28, 0.36, 0.02), _mat(DARKWOOD, 0.6), Vector3(0, 0, 0.01))
			_box(n, Vector3(0.24, 0.32, 0.003), _mat(PAPER, 0.95), Vector3(0, 0, 0.021))
			var leaf := _tint(it, Color(0.3, 0.45, 0.2))
			for i in 5:
				_ball(n, 0.025, _mat(leaf, 0.8), Vector3(0, -0.06 + i * 0.035, 0.024), Vector3(0.6 + 0.1 * (i % 2), 1.0, 0.15)).rotation.z = 0.5 * (1 if i % 2 == 0 else -1)
			_box(n, Vector3(0.003, 0.2, 0.002), _mat(leaf.darkened(0.3), 0.8), Vector3(0, -0.01, 0.024))
			if words != "":
				_text(n, words, 0.00025, INK, Vector3(0, -0.13, 0.0235), 0.2)
		"chart":
			_box(n, Vector3(0.42, 0.32, 0.003), _mat(Color(0.08, 0.1, 0.22), 0.9), Vector3(0, 0, 0.0015))
			for i in 14:
				_ball(n, 0.0035 + rng.randf() * 0.003, _mat(Color(1.0, 0.95, 0.75), 0.4, 0.0, 2.5), Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.12, 0.12), 0.004))
			if words != "":
				_text(n, words, 0.0003, Color(0.9, 0.82, 0.55), Vector3(0, -0.135, 0.0035), 0.38)
		"scroll":
			_cyl(n, 0.018, 0.018, 0.2, _mat(PAPER.darkened(0.05), 0.9), Vector3(0, 0.018, 0), Vector3(0, 0, PI / 2))
			_cyl(n, 0.019, 0.019, 0.012, _mat(_tint(it, Color(0.6, 0.15, 0.2)), 0.6), Vector3(0, 0.018, 0), Vector3(0, 0, PI / 2))
		"curio":
			_curio(n, it)
		"knob":
			_cyl(n, 0.03, 0.03, 0.01, _mat(BRASS, 0.35, 0.85), Vector3(0, 0, 0.005), Vector3(PI / 2, 0, 0))
			_ball(n, 0.018, _mat(BRASS, 0.3, 0.9), Vector3(0, 0, 0.022))
		"wren":
			var w := Node3D.new()
			n.add_child(w)
			if on_wall:
				w.position = Vector3(0, 0, 0.03)
				_box(n, Vector3(0.1, 0.012, 0.05), _mat(DARKWOOD, 0.7), Vector3(0, -0.035, 0.025))
			var m := _mat(Color(0.48, 0.32, 0.18), 0.75)
			_ball(w, 0.03, m, Vector3(0, 0.03, 0), Vector3(1.2, 0.9, 0.9))
			_ball(w, 0.018, m, Vector3(0.03, 0.05, 0))
			_box(w, Vector3(0.04, 0.008, 0.016), m, Vector3(-0.04, 0.05, 0), Vector3(0, 0, 0.8))
			_cyl(w, 0.0, 0.004, 0.012, _mat(INK, 0.6), Vector3(0.05, 0.05, 0), Vector3(0, 0, -PI / 2))
		"bell":
			_cyl(n, 0.004, 0.004, 0.05, _mat(DARKWOOD, 0.6), Vector3(0, 0.08, 0))
			var b := Node3D.new()
			b.name = "Swing"
			b.position = Vector3(0, 0.08, 0)
			n.add_child(b)
			_cyl(b, 0.012, 0.035, 0.05, _mat(BRASS, 0.25, 0.9), Vector3(0, -0.03, 0))
			_ball(b, 0.007, _mat(BRASS, 0.3, 0.9), Vector3(0, -0.058, 0))
			_cyl(n, 0.045, 0.05, 0.012, _mat(DARKWOOD, 0.6), Vector3(0, 0.006, 0))
		"chime":
			_magic_chime(n, on_wall)
		"quill":
			_box(n, Vector3(0.16, 0.002, 0.2), _mat(PAPER, 0.95), Vector3(0, 0.001, 0))
			_cyl(n, 0.022, 0.025, 0.035, _mat(Color(0.1, 0.1, 0.12), 0.2, 0.3), Vector3(0.1, 0.017, -0.06))
			var q := Node3D.new()
			q.name = "Quill"
			q.position = Vector3(0.02, 0.09, 0.0)
			n.add_child(q)
			_cyl(q, 0.002, 0.0015, 0.17, _mat(Color(0.95, 0.93, 0.88), 0.6), Vector3.ZERO, Vector3(0.5, 0, 0.3))
			_ball(q, 0.02, _mat(Color(0.95, 0.94, 0.9), 0.7), Vector3(0.022, 0.05, -0.022), Vector3(0.4, 2.2, 0.12)).rotation = Vector3(0.5, 0, 0.3)
			var t := _text(n, "", 0.00022, Color(0.12, 0.1, 0.2), Vector3(0, 0.0025, 0.01), 0.13, Vector3(-PI / 2, 0, 0))
			t.name = "Writing"
		"teacup":
			_cyl(n, 0.07, 0.065, 0.006, _mat(Color(0.93, 0.92, 0.88), 0.25), Vector3(0, 0.003, 0))
			_cyl(n, 0.045, 0.03, 0.055, _mat(_tint(it, Color(0.88, 0.9, 0.95)), 0.25), Vector3(0, 0.033, 0))
			_ring(n, 0.017, 0.005, _mat(_tint(it, Color(0.88, 0.9, 0.95)), 0.25), Vector3(0.05, 0.035, 0), Vector3(PI / 2, 0, 0))
			var tea := _cyl(n, 0.041, 0.041, 0.004, _mat(Color(0.45, 0.25, 0.1), 0.1), Vector3(0, 0.012, 0))
			tea.name = "Tea"
		"globe":
			_cyl(n, 0.05, 0.06, 0.035, _mat(DARKWOOD, 0.5), Vector3(0, 0.0175, 0))
			_ball(n, 0.055, _mat(GLASS, 0.02, 0.0, 0.0, 0.22), Vector3(0, 0.09, 0))
			_box(n, Vector3(0.03, 0.03, 0.03), _mat(Color(0.55, 0.52, 0.5), 0.8), Vector3(0, 0.052, 0))
			_cyl(n, 0.0, 0.02, 0.025, _mat(Color(0.3, 0.25, 0.3), 0.8), Vector3(0, 0.08, 0), Vector3.ZERO, 4)
			var flakes := Node3D.new()
			flakes.name = "Flakes"
			flakes.position = Vector3(0, 0.09, 0)
			n.add_child(flakes)
			for i in 30:
				_ball(flakes, 0.002, _mat(Color(1, 1, 1), 0.5, 0.0, 0.8), Vector3(rng.randf_range(-0.03, 0.03), -0.04 + rng.randf() * 0.01, rng.randf_range(-0.03, 0.03)))
		"orrery":
			_cyl(n, 0.04, 0.06, 0.02, _mat(DARKWOOD, 0.5), Vector3(0, 0.01, 0))
			_cyl(n, 0.004, 0.004, 0.14, _mat(BRASS, 0.3, 0.9), Vector3(0, 0.08, 0))
			_ball(n, 0.022, _mat(Color(1.0, 0.75, 0.3), 0.3, 0.2, 1.8), Vector3(0, 0.15, 0))
			var arms := Node3D.new()
			arms.name = "Spin"
			arms.position = Vector3(0, 0.15, 0)
			n.add_child(arms)
			var cols := [Color(0.5, 0.6, 0.9), Color(0.85, 0.4, 0.3), Color(0.5, 0.8, 0.6), Color(0.9, 0.85, 0.6)]
			for i in 4:
				var a := Node3D.new()
				a.rotation.y = i * 1.7
				arms.add_child(a)
				var r := 0.05 + i * 0.03
				_box(a, Vector3(r, 0.002, 0.002), _mat(BRASS, 0.3, 0.9), Vector3(r / 2.0, -0.01 * i, 0))
				_ball(a, 0.008 + 0.002 * (i % 2), _mat(cols[i], 0.4, 0.1, 0.3), Vector3(r, -0.01 * i, 0))
		"lamp":
			_cyl(n, 0.03, 0.04, 0.015, _mat(BRASS, 0.3, 0.85), Vector3(0, 0.0075, 0))
			_cyl(n, 0.008, 0.008, 0.06, _mat(BRASS, 0.3, 0.85), Vector3(0, 0.045, 0))
			_ball(n, 0.035, _mat(GLASS, 0.05, 0.0, 0.0, 0.25), Vector3(0, 0.1, 0), Vector3(1, 1.25, 1))
			var f := _ball(n, 0.012, _mat(Color(1.0, 0.7, 0.35), 0.5, 0.0, 4.0), Vector3(0, 0.095, 0), Vector3(1, 1.6, 1))
			f.name = "Flame"
			var lt := OmniLight3D.new()
			lt.name = "Light"
			lt.position = Vector3(0, 0.12, 0)
			lt.omni_range = 2.2
			lt.light_energy = 0.0
			lt.light_color = Color(1.0, 0.7, 0.4)
			lt.shadow_enabled = false
			n.add_child(lt)
			f.visible = false
		"bird":
			var b := Node3D.new()
			b.name = "Bird"
			n.add_child(b)
			_paper_bird(b)
		"hourglass":
			var g := Node3D.new()
			g.name = "Glass"
			g.position = Vector3(0, 0.075, 0)
			n.add_child(g)
			_cyl(g, 0.04, 0.04, 0.008, _mat(DARKWOOD, 0.5), Vector3(0, 0.07, 0))
			_cyl(g, 0.04, 0.04, 0.008, _mat(DARKWOOD, 0.5), Vector3(0, -0.07, 0))
			for k in 3:
				_cyl(g, 0.003, 0.003, 0.14, _mat(DARKWOOD, 0.5), Vector3(cos(k * TAU / 3) * 0.033, 0, sin(k * TAU / 3) * 0.033))
			_cyl(g, 0.004, 0.026, 0.065, _mat(GLASS, 0.02, 0.0, 0.0, 0.3), Vector3(0, 0.032, 0))
			_cyl(g, 0.026, 0.004, 0.065, _mat(GLASS, 0.02, 0.0, 0.0, 0.3), Vector3(0, -0.032, 0))
			var s := _cyl(g, 0.02, 0.003, 0.03, _mat(Color(0.85, 0.7, 0.45), 0.9), Vector3(0, -0.05, 0))
			s.name = "Sand"
		"fern":
			_cyl(n, 0.05, 0.04, 0.07, _mat(Color(0.6, 0.35, 0.22), 0.85), Vector3(0, 0.035, 0))
			var f := Node3D.new()
			f.name = "Fronds"
			f.position = Vector3(0, 0.07, 0)
			n.add_child(f)
			for i in 7:
				var a := Node3D.new()
				a.rotation = Vector3(0.6 + rng.randf() * 0.3, i * TAU / 7.0, 0)
				f.add_child(a)
				_ball(a, 0.05, _mat(Color(0.25, 0.5, 0.22), 0.8), Vector3(0, 0.06, 0), Vector3(0.25, 1.4, 0.06))
		"musicbox":
			_box(n, Vector3(0.12, 0.06, 0.08), _mat(Color(0.45, 0.2, 0.18), 0.4), Vector3(0, 0.03, 0))
			_box(n, Vector3(0.124, 0.004, 0.084), _mat(BRASS, 0.3, 0.85), Vector3(0, 0.061, 0))
			var d := Node3D.new()
			d.name = "Dancer"
			d.position = Vector3(0, 0.063, 0)
			n.add_child(d)
			_cyl(d, 0.0, 0.016, 0.03, _mat(Color(0.9, 0.75, 0.8), 0.6), Vector3(0, 0.015, 0))
			_ball(d, 0.007, _mat(Color(0.95, 0.85, 0.75), 0.6), Vector3(0, 0.036, 0))
			_cyl(n, 0.004, 0.004, 0.03, _mat(BRASS, 0.3, 0.85), Vector3(0.07, 0.03, 0), Vector3(0, 0, PI / 2))
		"key":
			var k := Node3D.new()
			k.name = "Key"
			k.position = Vector3(0, 0.12 if not on_wall else 0.0, 0.0 if not on_wall else 0.12)
			n.add_child(k)
			var m := _mat(Color(0.85, 0.7, 0.35), 0.25, 0.9, 0.4)
			_ring(k, 0.018, 0.005, m, Vector3(0, 0.035, 0), Vector3(0, 0, 0))
			_cyl(k, 0.0035, 0.0035, 0.07, m)
			_box(k, Vector3(0.016, 0.006, 0.004), m, Vector3(0.008, -0.03, 0))
			_box(k, Vector3(0.01, 0.005, 0.004), m, Vector3(0.006, -0.018, 0))
		"candles":
			for i in 3:
				var c := Node3D.new()
				c.name = "C%d" % i
				c.position = Vector3((i - 1) * 0.09, 0.22 + 0.04 * (i % 2), 0)
				n.add_child(c)
				_cyl(c, 0.011, 0.012, 0.08 + 0.02 * i, _mat(Color(0.95, 0.92, 0.84), 0.6))
				var f := _ball(c, 0.007, _mat(Color(1.0, 0.75, 0.35), 0.5, 0.0, 5.0), Vector3(0, 0.055 + 0.01 * i, 0), Vector3(1, 1.8, 1))
				f.name = "Flame"
				f.visible = false
			var lt := OmniLight3D.new()
			lt.name = "Light"
			lt.position = Vector3(0, 0.3, 0)
			lt.omni_range = 2.5
			lt.light_energy = 0.0
			lt.light_color = Color(1.0, 0.72, 0.42)
			n.add_child(lt)
		"broom":
			var b := Node3D.new()
			b.name = "Broom"
			n.add_child(b)
			b.rotation.z = 0.25
			_cyl(b, 0.012, 0.012, 1.0, _mat(WOOD, 0.7), Vector3(0, 0.6, 0))
			_cyl(b, 0.02, 0.075, 0.22, _mat(Color(0.75, 0.6, 0.3), 0.95), Vector3(0, 0.11, 0))
			_cyl(b, 0.024, 0.024, 0.02, _mat(Color(0.5, 0.15, 0.12), 0.7), Vector3(0, 0.2, 0))
		"inkwell":
			_cyl(n, 0.03, 0.035, 0.04, _mat(Color(0.12, 0.14, 0.2), 0.15, 0.1, 0.0, 0.9), Vector3(0, 0.02, 0))
			_cyl(n, 0.012, 0.014, 0.012, _mat(Color(0.12, 0.14, 0.2), 0.15), Vector3(0, 0.046, 0))
			var w := Node3D.new()
			w.name = "InkWren"
			w.position = Vector3(0, 0.03, 0)
			w.visible = false
			n.add_child(w)
			var m := _mat(Color(0.05, 0.05, 0.12), 0.1, 0.2)
			_ball(w, 0.014, m, Vector3(0, 0.0, 0), Vector3(1.2, 0.9, 0.9))
			_ball(w, 0.009, m, Vector3(0.014, 0.01, 0))
			_box(w, Vector3(0.02, 0.004, 0.008), m, Vector3(-0.02, 0.01, 0), Vector3(0, 0, 0.8))
		"compass":
			_cyl(n, 0.04, 0.042, 0.015, _mat(BRASS, 0.3, 0.85), Vector3(0, 0.0075, 0))
			_cyl(n, 0.035, 0.035, 0.002, _mat(PAPER, 0.8), Vector3(0, 0.0155, 0))
			_cyl(n, 0.036, 0.036, 0.004, _mat(GLASS, 0.02, 0.0, 0.0, 0.2), Vector3(0, 0.02, 0))
			var nd := Node3D.new()
			nd.name = "Needle"
			nd.position = Vector3(0, 0.017, 0)
			n.add_child(nd)
			_box(nd, Vector3(0.004, 0.002, 0.03), _mat(Color(0.7, 0.12, 0.1), 0.4), Vector3(0, 0, -0.015))
			_box(nd, Vector3(0.004, 0.002, 0.03), _mat(Color(0.2, 0.2, 0.25), 0.4), Vector3(0, 0, 0.015))
		"motejar":
			_cyl(n, 0.045, 0.045, 0.13, _mat(GLASS, 0.05, 0.0, 0.0, 0.22), Vector3(0, 0.065, 0))
			var lid := _cyl(n, 0.047, 0.047, 0.015, _mat(BRASS, 0.35, 0.85), Vector3(0, 0.137, 0))
			lid.name = "Lid"
			var ms := Node3D.new()
			ms.name = "Motes"
			n.add_child(ms)
			for i in 12:
				var m := _ball(ms, 0.006, _mat(Color(0.75, 1.0, 0.55), 0.5, 0.0, 6.0), Vector3(rng.randf_range(-0.025, 0.025), 0.03 + rng.randf() * 0.08, rng.randf_range(-0.025, 0.025)))
				m.set_meta("home", m.position)
				m.set_meta("seed", rng.randf() * 100.0)
		"cloudjar":
			_cyl(n, 0.055, 0.055, 0.16, _mat(GLASS, 0.05, 0.0, 0.0, 0.2), Vector3(0, 0.08, 0))
			_cyl(n, 0.05, 0.052, 0.02, _mat(Color(0.6, 0.45, 0.3), 0.9), Vector3(0, 0.17, 0))
			var cl := Node3D.new()
			cl.name = "Cloud"
			cl.position = Vector3(0, 0.12, 0)
			n.add_child(cl)
			for i in 5:
				_ball(cl, 0.018 + rng.randf() * 0.008, _mat(Color(0.75, 0.77, 0.82), 0.9), Vector3(rng.randf_range(-0.025, 0.025), rng.randf_range(-0.005, 0.008), rng.randf_range(-0.02, 0.02)))
			var rain := Node3D.new()
			rain.name = "Rain"
			n.add_child(rain)
			for i in 10:
				var d := _box(rain, Vector3(0.0012, 0.012, 0.0012), _mat(Color(0.7, 0.8, 0.95), 0.1, 0.0, 0.5, 0.7), Vector3(rng.randf_range(-0.03, 0.03), 0.1, rng.randf_range(-0.03, 0.03)))
				d.set_meta("seed", rng.randf())
			var lt := OmniLight3D.new()
			lt.name = "Flash"
			lt.position = Vector3(0, 0.12, 0)
			lt.omni_range = 1.2
			lt.light_energy = 0.0
			lt.light_color = Color(0.8, 0.85, 1.0)
			n.add_child(lt)
		"portrait":
			_box(n, Vector3(0.34, 0.42, 0.03), _mat(Color(0.55, 0.4, 0.15), 0.35, 0.6), Vector3(0, 0, 0.015))
			_box(n, Vector3(0.28, 0.36, 0.003), _mat(_tint(it, Color(0.2, 0.22, 0.18)), 0.85), Vector3(0, 0, 0.031))
			var face := _tint(it, Color(0.2, 0.22, 0.18)).lightened(0.55)
			_ball(n, 0.05, _mat(face, 0.9), Vector3(0, 0.04, 0.032), Vector3(1, 1.25, 0.05))
			_ball(n, 0.1, _mat(_tint(it, Color(0.2, 0.22, 0.18)).darkened(0.3), 0.9), Vector3(0, -0.12, 0.032), Vector3(1, 0.6, 0.05))
			_box(n, Vector3(0.12, 0.025, 0.004), _mat(BRASS, 0.3, 0.85), Vector3(0, -0.195, 0.032))
			if words != "":
				_text(n, words, 0.00018, Color(0.2, 0.12, 0.04), Vector3(0, -0.195, 0.0345), 0.115)
			var z := _text(n, "z", 0.001, Color(0.95, 0.92, 0.85, 0.8), Vector3(0.06, 0.1, 0.05))
			z.name = "Z"
			z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		"saucer":
			_cyl(n, 0.07, 0.045, 0.014, _mat(Color(0.92, 0.9, 0.84), 0.3), Vector3(0, 0.007, 0))
			_cyl(n, 0.056, 0.056, 0.002, _mat(Color(0.97, 0.96, 0.9), 0.15, 0.0, 0.25), Vector3(0, 0.0145, 0))
		"coins":
			_cyl(n, 0.09, 0.06, 0.025, _mat(BRASS, 0.35, 0.85), Vector3(0, 0.0125, 0))
			for i in 9:
				var a := rng.randf() * TAU
				var r := rng.randf() * 0.045
				_cyl(n, 0.017, 0.017, 0.003, _mat(Color(0.8, 0.66, 0.32).lerp(Color(0.7, 0.7, 0.72), rng.randf() * 0.5), 0.3, 0.85), Vector3(cos(a) * r, 0.027 + i * 0.0012, sin(a) * r), Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
		"shell":
			var sm := _mat(Color(0.92, 0.78, 0.7), 0.25, 0.0, 0.1)
			_ball(n, 0.05, sm, Vector3(0, 0.04, 0), Vector3(1.0, 0.75, 1.35))
			_ball(n, 0.03, sm, Vector3(0.01, 0.075, -0.02))
			_ball(n, 0.014, _mat(Color(0.98, 0.9, 0.84), 0.2), Vector3(0.015, 0.1, -0.025))
		"mousedoor":
			_box(n, Vector3(0.1, 0.14, 0.01), _mat(Color(0.3, 0.17, 0.09), 0.7), Vector3(0, 0.07, 0.005))
			_ball(n, 0.05, _mat(Color(0.3, 0.17, 0.09), 0.7), Vector3(0, 0.14, 0.005), Vector3(1, 0.7, 0.2))
			_box(n, Vector3(0.07, 0.11, 0.004), _mat(Color(0.48, 0.3, 0.16), 0.6), Vector3(0, 0.065, 0.011))
			_ball(n, 0.006, _mat(BRASS, 0.3, 0.85), Vector3(0.022, 0.065, 0.015))
			var gl := _box(n, Vector3(0.06, 0.003, 0.002), _mat(Color(1.0, 0.8, 0.45), 0.5, 0.0, 3.0), Vector3(0, 0.004, 0.011))
			gl.name = "Glow"
			gl.material_override = gl.material_override.duplicate()          # its own, so a knock lights this door only
			_box(n, Vector3(0.11, 0.004, 0.05), _mat(Color(0.55, 0.15, 0.15), 0.9), Vector3(0, 0.002, 0.03))
		"snail":
			_ball(n, 0.02, _mat(Color(0.58, 0.4, 0.22), 0.45), Vector3(0.0, 0.024, 0), Vector3(1.0, 1.0, 0.8))
			_ball(n, 0.011, _mat(Color(0.48, 0.3, 0.16), 0.45), Vector3(0.0, 0.026, 0.012), Vector3(1.0, 1.0, 0.5))
			_ball(n, 0.013, _mat(Color(0.78, 0.7, 0.58), 0.35), Vector3(-0.03, 0.009, 0), Vector3(2.4, 0.55, 0.8))
			_ball(n, 0.007, _mat(Color(0.78, 0.7, 0.58), 0.35), Vector3(-0.055, 0.016, 0))
			_cyl(n, 0.001, 0.001, 0.016, _mat(Color(0.7, 0.62, 0.5), 0.4), Vector3(-0.058, 0.026, 0.004), Vector3(0, 0, 0.3))
			_cyl(n, 0.001, 0.001, 0.016, _mat(Color(0.7, 0.62, 0.5), 0.4), Vector3(-0.058, 0.026, -0.004), Vector3(0, 0, 0.3))
			_box(n, Vector3(0.14, 0.0004, 0.009), _mat(Color(0.85, 0.9, 0.95), 0.05, 0.0, 0.2, 0.6), Vector3(0.0, 0.0003, 0))
		"puzzlebox", "riddlebox", "box":
			_chest(n, it, kind)
		"panel", "stone", "drawer":
			pass        # built by _secret, which knows what it hides
		"keepsake":
			_keepsake(n, it)
		_:
			_curio(n, it)

func _hue(s: String) -> Color:
	var h := float(hash(s) % 1000) / 1000.0
	return Color.from_hsv(h, 0.45, 0.42)

func _book(n: Node3D, c: Color, at: Vector3, yaw: float, t := 0.04) -> void:
	var b := Node3D.new()
	b.position = at
	b.rotation.y = yaw
	n.add_child(b)
	_box(b, Vector3(0.16, t, 0.22), _mat(c, 0.75), Vector3(0, t / 2.0, 0))
	_box(b, Vector3(0.152, t - 0.006, 0.214), _mat(PAPER, 0.95), Vector3(0.006, t / 2.0, 0))
	_box(b, Vector3(0.004, t + 0.001, 0.222), _mat(c.darkened(0.25), 0.6), Vector3(-0.079, t / 2.0, 0))

func _curio(n: Node3D, it: Dictionary) -> void:
	var name_: String = str(it.get("name", it.get("label", ""))).to_lower()
	var brass := _mat(BRASS, 0.3, 0.85)
	if "card" in name_:
		_box(n, Vector3(0.09, 0.003, 0.058), _mat(Color(0.93, 0.9, 0.8), 0.9), Vector3(0, 0.0015, 0), Vector3(0, 0.25, 0))
		_box(n, Vector3(0.09, 0.0032, 0.01), _mat(_tint(it, Color(0.35, 0.5, 0.75)), 0.8), Vector3(0, 0.002, 0.018), Vector3(0, 0.25, 0))
	elif "feather" in name_:
		_ball(n, 0.04, _mat(_tint(it, Color(0.35, 0.3, 0.25)), 0.8), Vector3(0, 0.004, 0), Vector3(0.25, 0.04, 1.5)).rotation.y = 0.4
	elif "shell" in name_:
		_ball(n, 0.03, _mat(Color(0.95, 0.85, 0.8), 0.5), Vector3(0, 0.012, 0), Vector3(1, 0.45, 0.8))
	elif "key" in name_:
		_ring(n, 0.012, 0.004, brass, Vector3(-0.03, 0.004, 0), Vector3(PI / 2, 0, 0))
		_cyl(n, 0.003, 0.003, 0.05, brass, Vector3(0.0, 0.004, 0), Vector3(0, 0, PI / 2))
	elif "marble" in name_ or "pearl" in name_ or "bead" in name_:
		_ball(n, 0.012, _mat(_tint(it, Color(0.4, 0.6, 0.9)), 0.05, 0.0, 0.2, 0.8), Vector3(0, 0.012, 0))
	elif "ring" in name_:
		_ring(n, 0.012, 0.003, brass, Vector3(0, 0.003, 0), Vector3(PI / 2, 0, 0))
	elif "thimble" in name_ or "cup" in name_:
		_cyl(n, 0.009, 0.011, 0.02, brass, Vector3(0, 0.01, 0))
	elif "spoon" in name_:
		_ball(n, 0.015, brass, Vector3(-0.04, 0.005, 0), Vector3(1.4, 0.3, 1))
		_box(n, Vector3(0.08, 0.003, 0.008), brass, Vector3(0.015, 0.006, 0))
	elif "acorn" in name_ or "seed" in name_ or "nut" in name_:
		_ball(n, 0.012, _mat(Color(0.5, 0.33, 0.15), 0.6), Vector3(0, 0.012, 0), Vector3(1, 1.3, 1))
		_ball(n, 0.012, _mat(Color(0.35, 0.25, 0.12), 0.9), Vector3(0, 0.022, 0), Vector3(1.05, 0.5, 1.05))
	elif "button" in name_ or "coin" in name_ or "token" in name_ or "medal" in name_:
		_cyl(n, 0.014, 0.014, 0.004, brass, Vector3(0, 0.002, 0))
	elif "glove" in name_ or "mitten" in name_ or "sock" in name_ or "ribbon" in name_ or "scarf" in name_ or "handkerchief" in name_:
		_box(n, Vector3(0.1, 0.008, 0.06), _mat(_tint(it, _hue(str(it.get("id", it.get("name", ""))))), 0.95), Vector3(0, 0.004, 0), Vector3(0, 0.3, 0.05))
	elif "stone" in name_ or "pebble" in name_ or "rock" in name_ or "crystal" in name_:
		_ball(n, 0.022, _mat(_tint(it, Color(0.45, 0.45, 0.5)), 0.6 if not "crystal" in name_ else 0.1, 0.0, 0.0 if not "crystal" in name_ else 0.6), Vector3(0, 0.012, 0), Vector3(1.2, 0.7, 0.9))
	elif "pencil" in name_ or "pen" in name_ or "quill" in name_ or "wand" in name_ or "stick" in name_ or "needle" in name_:
		_cyl(n, 0.004, 0.004, 0.16, _mat(_tint(it, Color(0.6, 0.45, 0.2)), 0.6), Vector3(0, 0.004, 0), Vector3(0, 0.5, PI / 2))
	elif "spectacles" in name_ or "glasses" in name_ or "lens" in name_ or "monocle" in name_:
		_ring(n, 0.018, 0.002, brass, Vector3(-0.022, 0.004, 0), Vector3(PI / 2, 0, 0))
		_ring(n, 0.018, 0.002, brass, Vector3(0.022, 0.004, 0), Vector3(PI / 2, 0, 0))
	elif "bottle" in name_ or "vial" in name_ or "flask" in name_:
		_cyl(n, 0.018, 0.018, 0.07, _mat(_tint(it, Color(0.3, 0.55, 0.4)), 0.05, 0.0, 0.2, 0.6), Vector3(0, 0.035, 0))
		_cyl(n, 0.006, 0.006, 0.02, _mat(Color(0.6, 0.45, 0.3), 0.9), Vector3(0, 0.078, 0))
	elif "candle" in name_:
		_cyl(n, 0.012, 0.013, 0.05, _mat(_tint(it, Color(0.92, 0.88, 0.78)), 0.6), Vector3(0, 0.025, 0))
	elif "flower" in name_ or "petal" in name_ or "leaf" in name_ or "sprig" in name_ or "blossom" in name_:
		_ball(n, 0.02, _mat(_tint(it, Color(0.75, 0.45, 0.65)), 0.8), Vector3(0, 0.006, 0), Vector3(1, 0.25, 1))
		_box(n, Vector3(0.07, 0.003, 0.003), _mat(Color(0.3, 0.45, 0.2), 0.8), Vector3(0.04, 0.003, 0))
	else:
		_box(n, Vector3(0.05, 0.03, 0.04), _mat(_tint(it, Color(0.5, 0.32, 0.2)), 0.6), Vector3(0, 0.015, 0))
		_box(n, Vector3(0.052, 0.004, 0.042), brass, Vector3(0, 0.031, 0))

func _chest(n: Node3D, it: Dictionary, kind: String) -> void:
	var on_wall: bool = n.get_meta("on", "surface") == "wall"
	var root := Node3D.new()
	root.name = "Chest"
	n.add_child(root)
	if on_wall:
		root.position = Vector3(0, -0.22, 0.1)      # a little shelf of its own under it
		_box(n, Vector3(0.28, 0.02, 0.2), _mat(DARKWOOD, 0.6), Vector3(0, -0.23, 0.1))
	var wood := _mat(_tint(it, Color(0.38, 0.22, 0.12)), 0.5)
	_box(root, Vector3(0.2, 0.1, 0.14), wood, Vector3(0, 0.05, 0))
	_box(root, Vector3(0.18, 0.004, 0.12), _mat(Color(0.25, 0.05, 0.08), 0.95), Vector3(0, 0.099, 0))
	var lid := Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, 0.1, -0.07)
	root.add_child(lid)
	_box(lid, Vector3(0.205, 0.03, 0.145), wood, Vector3(0, 0.015, 0.0725))
	_box(lid, Vector3(0.21, 0.006, 0.02), _mat(BRASS, 0.3, 0.85), Vector3(0, 0.03, 0.0725))
	if kind == "puzzlebox" or kind == "riddlebox":
		_box(root, Vector3(0.16, 0.05, 0.004), _mat(BRASS, 0.35, 0.8), Vector3(0, 0.05, 0.071))

func _keepsake(n: Node3D, it: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "Glint"
	n.add_child(g)
	_curio(g, it)
	var lt := OmniLight3D.new()
	lt.position = Vector3(0, 0.1, 0.05)
	lt.omni_range = 0.6
	lt.light_energy = 0.4
	lt.light_color = Color(1.0, 0.85, 0.55)
	n.add_child(lt)

func _magic_chime(n: Node3D, on_wall: bool) -> void:
	var top := Node3D.new()
	top.name = "Chime"
	top.position = Vector3(0, 0.45, 0.12) if on_wall else Vector3(0, 0.35, 0)
	n.add_child(top)
	if on_wall:
		_box(n, Vector3(0.012, 0.012, 0.14), _mat(DARKWOOD, 0.6), Vector3(0, 0.46, 0.06))
	else:
		_cyl(n, 0.05, 0.06, 0.015, _mat(DARKWOOD, 0.6), Vector3(0, 0.0075, 0))
		_cyl(n, 0.005, 0.005, 0.36, _mat(DARKWOOD, 0.6), Vector3(0, 0.18, 0))
		_box(n, Vector3(0.1, 0.008, 0.008), _mat(DARKWOOD, 0.6), Vector3(0.05, 0.36, 0))
		top.position = Vector3(0.1, 0.35, 0)
	_cyl(top, 0.035, 0.035, 0.008, _mat(BRASS, 0.3, 0.85))
	for i in 5:
		var rod := Node3D.new()
		rod.name = "Rod%d" % i
		rod.position = Vector3(cos(i * TAU / 5) * 0.025, -0.01, sin(i * TAU / 5) * 0.025)
		top.add_child(rod)
		var h := 0.06 + i * 0.015
		_cyl(rod, 0.0035, 0.0035, h, _mat(Color(0.75, 0.88, 0.95), 0.05, 0.3, 0.3, 0.75), Vector3(0, -h / 2.0, 0))

# ================================================================== small wonders (open wandering)

## the sky's words for a thing that answers to it: fog, snow or storm first, then any wet sky, then the hour's band
func _sky_keys() -> Array:
	var out: Array = []
	var k := Weather.kind(room) if Weather.live(room) else ""
	if k in ["fog", "snow", "storm"]:
		out.append(k)
	if k in ["drizzle", "rain", "storm"] or RainyDay.raining():
		out.append("rain")
	out.append(Weather.period(room))
	out.append("any")
	return out

var _tale_n := {}

func _tale(it: Dictionary, n: Node3D) -> void:
	var keys := _sky_keys()
	var c: int = int(_tale_n.get(it.id, 0))
	_tale_n[it.id] = c + 1
	var by: Dictionary = it.get("by", {})
	var say := ""
	for k in keys:
		if by.has(k):
			var l: Array = by[k]
			say = str(l[c % l.size()])
			break
	match str(it.prop):
		"shell":
			_sound(n, "wings/chime.ogg", -20.0, 0.6)
			var w := _whisper()
			if w != "":
				_read([w])
				return
		"mousedoor":
			_sound(n, "wings/chime.ogg", -16.0, 2.2)
			_knock(n)
		"coins":
			_sound(n, "wings/chime.ogg", -14.0, 1.7)
		"saucer":
			_sound(n, "cup_clink_1.ogg", -18.0)
		"snail":
			_sound(n, "wings/paper/paper_handle.ogg", -22.0, 0.7)
	_say(say)
	var g = it.get("gift")
	if g is Dictionary and str(g.when) in keys and not memory.found.has(str(it.id) + "_gift"):
		get_tree().create_timer(5.5).timeout.connect(func(): _gift(it, g))

## a keepsake that is simply there the first time you meet the thing in the right light
func _gift(it: Dictionary, g: Dictionary) -> void:
	var gid := str(it.id) + "_gift"
	if memory.found.has(gid):
		return
	memory.found[gid] = true
	memory.keepsakes.append({"id": gid, "name": g.name, "room": room_id, "text": g.text, "tint": g.get("tint", [])})
	_remember()
	_sound(null, "wings/chime.ogg", -10.0, 1.4)
	_say(str(g.say))
	if circle and shelf_node != null:
		var i: int = memory.keepsakes.size() - 1
		if i < shelf_cap:
			_shelf_put(memory.keepsakes[i], i)

## the tiny door answers: a hair of light under it flares
func _knock(n: Node3D) -> void:
	var gl := n.get_node_or_null("Glow") as MeshInstance3D
	if gl == null or not gl.material_override is StandardMaterial3D:
		return
	var m := gl.material_override as StandardMaterial3D
	var tw := create_tween()
	tw.tween_property(m, "emission_energy_multiplier", 9.0, 0.2)
	tw.tween_property(m, "emission_energy_multiplier", 3.0, 1.6)

## a snatch of the castle's talk from a room you are not in: the shell keeps what the walls have heard
func _whisper() -> String:
	var f := "res://data/overheard.json"
	if not FileAccess.file_exists(f):
		return ""
	var all = JSON.parse_string(FileAccess.get_file_as_string(f))
	if not all is Dictionary:
		return ""
	var names: Dictionary = all.get("names", {})
	var far: Array = (all.talks as Array).filter(func(t): return str(t.room) != room_id)
	if far.is_empty():
		return ""
	var t: Dictionary = far[randi() % far.size()]
	var out := "[i]The sea, first. Then, thin as paper, from some room far off in the castle:[/i]\n"
	var start := randi() % maxi(1, t.lines.size() - 1)
	for k in 2:
		var l: Array = t.lines[mini(start + k, t.lines.size() - 1)]
		out += "\n[b]%s[/b]  \"%s\"" % [names.get(l[0], str(l[0]).capitalize()), l[1]]
	out += "\n\n[i]...and the shell goes back to the sea.[/i]"
	return out


# ================================================================== the working magic

func _magic(it: Dictionary, n: Node3D) -> void:
	var l: Dictionary = {}
	for x in live:
		if x.node == n:
			l = x
	if l.is_empty() or l.busy > 0.0:
		return
	var lines: Array = it.get("lines", [])
	var say: String = lines[l.get("n", 0) % lines.size()] if not lines.is_empty() else it.get("say", "")
	l["n"] = l.get("n", 0) + 1
	l.t = 0.0
	match it.prop:
		"chime":
			l.busy = 3.0
			for i in 3:
				get_tree().create_timer(i * 0.35).timeout.connect(func(): _sound(n, "wings/chime.ogg", -6.0, [1.0, 1.26, 1.5, 1.12, 1.68][(l.n + i) % 5]))
		"quill":
			l.busy = 0.1 + say.length() * 0.06
			l["write"] = say
			n.get_node("Writing").text = ""
			_sound(n, "wings/paper/paper_handle.ogg", -12.0)
			say = ""
		"teacup":
			l.busy = 5.0
			_sound(n, "cup_clink_1.ogg", -10.0)
		"globe":
			l.busy = 6.0
		"orrery":
			l.busy = 6.0
			_sound(n, "wings/chime.ogg", -14.0, 0.8)
		"lamp":
			l["colour"] = (l.get("colour", -1) + 1) % 6
			_sound(n, "wings/candle/wick_catch.ogg", -10.0)
			_lamp(n, l.colour)
		"bird":
			l.busy = 9.0
			_sound(n, "wings/paper/paper_handle.ogg", -10.0, 1.3)
		"hourglass":
			l.busy = 2.0
			l["flip"] = l.get("flip", 0) + 1
		"fern":
			l.busy = 2.5
		"musicbox":
			l.busy = 16.0
			_sound(n, "music_box_lullaby.ogg", -10.0)
		"bell":
			l.busy = 1.5
			_sound(n, "wings/chime.ogg", -4.0, 2.0)
		"key":
			l.busy = 7.0
			l["to"] = _unsolved_near(n)
		"candles":
			l["lit"] = not l.get("lit", false)
			l.busy = 1.2
			_sound(n, "wings/candle/match_strike.ogg" if l.lit else "wings/candle/candle_blow_out.ogg", -10.0)
		"broom":
			l.busy = 7.0
		"inkwell":
			l.busy = 4.0
		"compass":
			l.busy = 2.0
		"motejar":
			l.busy = 12.0
			_sound(n, "wings/chime.ogg", -16.0, 1.8)
		"cloudjar":
			l.busy = 1.2
			_sound(n, "wings/weather/thunder_distant.ogg", -14.0)
		"portrait":
			l.busy = 4.0
	_say(say)

const LAMP := [Color(1.0, 0.7, 0.4), Color(1.0, 0.55, 0.65), Color(0.5, 0.65, 1.0), Color(0.55, 1.0, 0.6), Color(0.85, 0.6, 1.0)]
func _lamp(n: Node3D, c: int) -> void:
	var f: MeshInstance3D = n.get_node("Flame")
	var lt: OmniLight3D = n.get_node("Light")
	if c >= LAMP.size():
		f.visible = false
		lt.light_energy = 0.0
		return
	f.visible = true
	f.material_override = _mat(LAMP[c], 0.5, 0.0, 4.0)
	lt.light_color = LAMP[c]
	lt.light_energy = 0.7

## the nearest secret here not yet found, for the floating key to drift toward
func _unsolved_near(n: Node3D) -> Vector3:
	var best := Vector3.INF
	for sid in secrets:
		if is_found(sid):
			continue
		var s: Dictionary = secrets[sid]
		var k: int = memory.steps.get(sid, 0)
		var at: Node3D = s.steps[k] if k < s.steps.size() else s.mech
		if at == null:
			continue
		var p := at.global_position + Vector3(0, 0.15, 0)
		if best == Vector3.INF or p.distance_to(n.global_position) < best.distance_to(n.global_position):
			best = p
	return best

func _animate(l: Dictionary, dt: float) -> void:
	var n: Node3D = l.node
	if not is_instance_valid(n):
		return
	l.t += dt
	var busy: float = l.busy
	l.busy = maxf(0.0, busy - dt)
	var cam := get_viewport().get_camera_3d()
	match l.kind:
		"chime":
			var top: Node3D = n.get_node("Chime")
			var amp := 0.06 + (0.5 * busy / 3.0 if busy > 0.0 else 0.0)
			for i in 5:
				var rod: Node3D = top.get_node("Rod%d" % i)
				rod.rotation = Vector3(sin(clock * (1.7 + i * 0.3) + i) * amp, 0, cos(clock * (1.3 + i * 0.2) + i * 2.0) * amp)
		"quill":
			var q: Node3D = n.get_node("Quill")
			if busy > 0.0 and l.has("write"):
				var s: String = l.write
				var k := int((l.t) / 0.06)
				n.get_node("Writing").text = s.substr(0, mini(k, s.length()))
				q.position = Vector3(-0.05 + fmod(k * 0.004, 0.11), 0.03 + sin(clock * 30.0) * 0.004, 0.03 - (k / 28) * 0.012)
				q.rotation.z = sin(clock * 25.0) * 0.15
			else:
				q.position = q.position.lerp(Vector3(0.02, 0.09 + sin(clock * 1.5) * 0.01, 0.0), minf(1.0, dt * 2.0))
				q.rotation.z = sin(clock * 0.9) * 0.08
		"teacup":
			var tea: Node3D = n.get_node("Tea")
			var full := 1.0 - busy / 5.0 if busy > 0.0 else (1.0 if l.get("n", 0) > 0 else 0.0)
			tea.position.y = 0.012 + 0.04 * clampf(full * 1.5, 0.0, 1.0)
			tea.scale = Vector3.ONE * (0.75 + 0.25 * clampf(full * 1.5, 0.0, 1.0))
			if busy > 0.0 and fmod(l.t, 0.25) < dt:
				_wisp(n, Vector3(0, 0.06, 0))
		"globe":
			var f: Node3D = n.get_node("Flakes")
			for c in f.get_children():
				var p: Vector3 = c.position
				if busy > 0.0:
					var a := clock * 2.0 + c.get_index()
					var r := 0.02 + 0.012 * sin(c.get_index())
					c.position = p.lerp(Vector3(cos(a) * r, sin(a * 0.7 + c.get_index()) * 0.03, sin(a) * r), minf(1.0, dt * 3.0))
				else:
					c.position.y = maxf(-0.038, p.y - dt * 0.01)
		"orrery":
			n.get_node("Spin").rotation.y += dt * (0.15 + busy * 0.8)
			for i in n.get_node("Spin").get_child_count():
				n.get_node("Spin").get_child(i).rotation.y += dt * (0.3 / (i + 1)) * (1.0 + busy)
		"bird":
			var b: Node3D = n.get_node("Bird")
			var flap := sin(clock * (18.0 if busy > 0.0 else 0.0))
			b.get_node("WingL").rotation.x = 0.5 + flap * 0.7
			b.get_node("WingR").rotation.x = -0.5 - flap * 0.7
			if busy > 0.0:
				var k := (9.0 - busy) / 9.0
				var a := k * TAU * 1.5
				var lift := sin(k * PI) * 0.6
				b.position = Vector3(sin(a) * 0.7 * sin(k * PI), lift + sin(clock * 3.0) * 0.03, (cos(a) - 1.0) * 0.5 * sin(k * PI))
				b.rotation.y = -a + PI / 2.0
			else:
				b.position = b.position.lerp(Vector3.ZERO, minf(1.0, dt * 3.0))
				b.rotation.y = lerp_angle(b.rotation.y, 0.0, minf(1.0, dt * 3.0))
		"hourglass":
			var g: Node3D = n.get_node("Glass")
			var want: float = PI * (int(l.get("flip", 0)) % 2)
			g.rotation.z = lerp_angle(g.rotation.z, want, minf(1.0, dt * 3.0))
		"fern":
			var f: Node3D = n.get_node("Fronds")
			if cam != null and cam.global_position.distance_to(n.global_position) < 2.5:
				var to := n.to_local(cam.global_position)
				f.rotation.x = lerpf(f.rotation.x, clampf(-to.z * 0.12, -0.25, 0.25), minf(1.0, dt * 1.5))
				f.rotation.z = lerpf(f.rotation.z, clampf(to.x * 0.12, -0.25, 0.25), minf(1.0, dt * 1.5))
			var curl := 1.0 - 0.35 * sin(clampf(busy / 2.5, 0.0, 1.0) * PI)
			f.scale = Vector3(1.0, curl, 1.0)
			f.rotation.y += dt * 0.05
		"musicbox":
			if busy > 0.0:
				n.get_node("Dancer").rotation.y += dt * 2.5
		"bell":
			n.get_node("Swing").rotation.z = sin(clock * 22.0) * 0.4 * (busy / 1.5)
		"key":
			var k: Node3D = n.get_node("Key")
			k.rotation.y += dt * 0.8
			var home := Vector3(0, 0.12, 0) if n.get_meta("on", "surface") != "wall" else Vector3(0, 0, 0.12)
			if busy > 0.0 and l.get("to", Vector3.INF) != Vector3.INF:
				var there: Vector3 = n.to_local(l.to)
				var w := sin(clamp((7.0 - busy) / 7.0, 0.0, 1.0) * PI)
				k.position = home.lerp(there, w) + Vector3(0, sin(clock * 2.0) * 0.02, 0)
			else:
				k.position = home + Vector3(0, sin(clock * 1.6) * 0.015, 0)
		"candles":
			var lit: bool = l.get("lit", false)
			for i in 3:
				var c: Node3D = n.get_node("C%d" % i)
				c.position.y = 0.22 + 0.04 * (i % 2) + sin(clock * 0.8 + i * 2.0) * 0.012
				var f: Node3D = c.get_node("Flame")
				f.visible = lit and (1.2 - busy) > i * 0.35
				if f.visible:
					f.scale = Vector3(1, 1.8 + sin(clock * 13.0 + i) * 0.25, 1)
			var lt: OmniLight3D = n.get_node("Light")
			lt.light_energy = lerpf(lt.light_energy, 0.8 if lit else 0.0, minf(1.0, dt * 3.0))
		"broom":
			var b: Node3D = n.get_node("Broom")
			if busy > 0.0:
				var a := (7.0 - busy) * 1.2
				var w := sin(clampf((7.0 - busy) / 7.0, 0.0, 1.0) * PI)
				b.position = Vector3(sin(a) * 0.35, 0, (cos(a) - 1.0) * 0.35) * w
				b.rotation = Vector3(sin(clock * 9.0) * 0.25 * w, -a, 0.25 * (1.0 - w))
			else:
				b.position = b.position.lerp(Vector3.ZERO, minf(1.0, dt * 2.0))
				b.rotation = b.rotation.lerp(Vector3(0, 0, 0.25), minf(1.0, dt * 2.0))
		"inkwell":
			var w: Node3D = n.get_node("InkWren")
			w.visible = busy > 0.0
			if busy > 0.0:
				var k := (4.0 - busy) / 4.0
				w.position = Vector3(sin(k * 9.0) * 0.03 * k, 0.03 + sin(k * PI) * 0.06 + absf(sin(k * 18.0)) * 0.015, cos(k * 9.0) * 0.03 * k)
				w.rotation.y = k * 9.0
				w.scale = Vector3.ONE * sin(k * PI)
		"compass":
			var nd: Node3D = n.get_node("Needle")
			var home := _home_dir(n)
			nd.rotation.y = lerp_angle(nd.rotation.y, home + sin(clock * 2.3) * 0.08 + (sin(clock * 20.0) * 0.6 * busy / 2.0), minf(1.0, dt * 2.0))
		"motejar":
			var lid: Node3D = n.get_node("Lid")
			var open := busy > 1.0
			lid.position = lid.position.lerp(Vector3(0.06, 0.15, 0.0) if open else Vector3(0, 0.137, 0), minf(1.0, dt * 3.0))
			for m in n.get_node("Motes").get_children():
				var s: float = m.get_meta("seed")
				var home: Vector3 = m.get_meta("home")
				if busy > 0.0:
					var k := clampf((12.0 - busy) / 12.0, 0.0, 1.0)
					var w := sin(k * PI)
					var out := Vector3(sin(clock * 0.5 + s) * 0.6, 0.25 + sin(clock * 0.7 + s * 2.0) * 0.25, cos(clock * 0.4 + s) * 0.6)
					m.position = home.lerp(out, w)
				else:
					m.position = home + Vector3(sin(clock + s) * 0.006, sin(clock * 1.3 + s) * 0.008, 0)
		"cloudjar":
			var cl: Node3D = n.get_node("Cloud")
			cl.position.x = sin(clock * 0.4) * 0.01
			for d in n.get_node("Rain").get_children():
				var s: float = d.get_meta("seed")
				d.position.y = 0.1 - fmod(clock * 0.25 + s, 1.0) * 0.095
			var f: OmniLight3D = n.get_node("Flash")
			f.light_energy = (1.5 if fmod(busy, 0.3) > 0.15 else 0.0) if busy > 0.0 else 0.0
		"portrait":
			var z: Label3D = n.get_node("Z")
			z.visible = busy <= 0.0
			z.position = Vector3(0.06 + sin(clock) * 0.01, 0.1 + fmod(clock * 0.03, 0.06), 0.05)
			z.modulate.a = 0.8 - fmod(clock * 0.03, 0.06) * 10.0

func _wisp(n: Node3D, at: Vector3) -> void:
	var w := _ball(n, 0.012, _mat(Color(1, 1, 1), 1.0, 0.0, 0.0, 0.25), at)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(w, "position", at + Vector3(rng.randf_range(-0.02, 0.02), 0.18, rng.randf_range(-0.02, 0.02)), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(w, "scale", Vector3.ONE * 3.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.chain().tween_callback(w.queue_free)

## Wren Tower from here, as the compass in each room points: the castle's plan (data/castle.json) has every room's place
func _home_dir(n: Node3D) -> float:
	if circle:
		return clock * 0.05      # at home it turns slowly round, content
	var c = JSON.parse_string(FileAccess.get_file_as_string("res://data/castle.json"))
	if c == null or not c.rooms.has(room_id):
		return 0.0
	var here: Array = c.rooms[room_id].at
	var home: Array = c.rooms.circle.at
	var to := Vector3(home[0] - here[0], 0, home[2] - here[2])
	var local := n.global_basis.inverse() * to
	return atan2(-local.x, -local.z)

# ================================================================== the finding charm

var _glints: Array = []
func _shimmer() -> void:
	if shimmer_t <= 0.0:
		if not _glints.is_empty():
			for g in _glints:
				if is_instance_valid(g):
					g.queue_free()
			_glints.clear()
		return
	if _glints.is_empty():
		for en in entries:
			var id: String = en.id
			if is_found(id) or id.begins_with("step_") and false:
				continue
			var n: Node3D = en.node
			if not is_instance_valid(n) or not n.is_visible_in_tree():
				continue
			var g := OmniLight3D.new()
			g.omni_range = 0.5
			g.light_color = Color(0.75, 0.9, 1.0)
			g.position = en.off + Vector3(0, 0.08, 0)
			n.add_child(g)
			g.add_child(preload("res://scripts/spell_fx.gd").glint(Vector3.ZERO, Color(0.7, 0.88, 1.0), 0.11, 1.0))
			_glints.append(g)
	for g in _glints:
		if is_instance_valid(g):
			g.light_energy = 0.6 * (0.5 + 0.5 * sin(clock * 4.0 + g.get_instance_id() % 7)) * minf(1.0, shimmer_t / 3.0)

# ================================================================== tarot

func _tarot(it: Dictionary, n: Node3D) -> void:
	var cards: Array = it.cards
	var spread: Array = it.spreads.pick_random()
	var drawn := []
	var pool := range(cards.size())
	pool.shuffle()
	var text := "[b]%s[/b]\n[i]%s[/i]\n\n" % [spread[0], spread[1]]
	var positions: Array = spread[2]
	for i in positions.size():
		var c: Array = cards[pool[i]]
		var up := rng.randf() < 0.7
		text += "[b]%s:[/b] %s%s\n%s\n\n" % [positions[i], c[0], "" if up else " (reversed)", c[1] if up else c[2]]
		drawn.append(c[0])
	text += "[i]%s[/i]" % spread[3]
	_sound(n, "wings/paper/page_riffle.ogg", -8.0)
	var card: Node3D = n.get_node_or_null("Card")
	if card != null:
		var t := create_tween()
		t.tween_property(card, "rotation:z", PI, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_read([text])

# ================================================================== secrets

func _secret(it: Dictionary, holder: Node3D) -> void:
	var s := {"item": it, "steps": [], "mech": null, "reward": null}
	secrets[it.id] = s
	var mech_kind: String = it.mech
	var mech_spot := "wall" if mech_kind in ["panel", "stone"] else "surface"
	var m := _at({"id": it.id + "_m"}, holder, mech_spot)
	if m == null:
		secrets.erase(it.id)
		return
	if m.get_meta("on") == "wall" and mech_kind in ["box", "drawer", "puzzlebox", "riddlebox"]:
		pass
	elif m.get_meta("on") != "wall" and mech_kind in ["panel", "stone"]:
		mech_kind = "box"
	s.mech = m
	s["kind"] = mech_kind
	_mech(m, mech_kind, it)
	if m.get_node_or_null("Ledge") != null:
		m.get_node("Ledge").visible = false
	var steps: Array = it.steps
	for i in steps.size():
		var st: Dictionary = steps[i]
		var n: Node3D
		if st.get("on_mech", false):
			n = m
		else:
			n = _at(st, holder, st.get("spot", "surface"))
			if n == null:
				n = m
			else:
				_prop(n, st.prop, st)
		s.steps.append(n)
		var k := i
		var sid: String = it.id
		_entry("step_%s_%d" % [sid, i], n, _pick_point(n) if n != m else Vector3(0, 0.12, 0.05),
			func(): return _step_label(sid, k),
			func(): _step(sid, k))
	# the dials of a puzzle or riddle box: one press turns one dial
	if it.has("dials"):
		var dials: Array = it.dials
		var sid: String = it.id
		for d in dials.size():
			var k := d
			_entry("dial_%s_%d" % [sid, d], m, Vector3(-0.05 + d * 0.05, 0.05, 0.075) + (Vector3(0, -0.22, 0.1) if m.get_meta("on") == "wall" else Vector3.ZERO),
				func(): return _dial_label(sid, k),
				func(): _turn_dial(sid, k))
	# the keepsake inside, taken once
	var r := Node3D.new()
	r.name = "Keepsake"
	m.add_child(r)
	r.position = Vector3(0, 0.03, 0) if not s.kind in ["panel", "stone"] else Vector3(0, -0.07, 0.04)
	if m.get_meta("on") == "wall" and s.kind in ["box", "drawer", "puzzlebox", "riddlebox"]:
		r.position = Vector3(0, -0.19, 0.1)
	r.set_meta("on", "surface")
	_keepsake(r, it.reward)
	s.reward = r
	var sid2: String = it.id
	_entry("take_" + sid2, r, Vector3(0, 0.03, 0), func(): return _take_label(sid2), func(): _take(sid2))
	if is_found(it.id):
		_open(sid2, true)
	r.visible = false
	if memory.steps.get(it.id, 0) >= steps.size() and not is_found(it.id) and _dials_ok(sid2):
		_open(sid2, true)

func _mech(m: Node3D, kind: String, it: Dictionary) -> void:
	match kind:
		"panel":
			_box(m, Vector3(0.3, 0.015, 0.09), _mat(Color(0.3, 0.19, 0.1), 0.6), Vector3(0, -0.08, 0.045)).name = "Ledge"    # the little shelf inside, swung out when it opens
			var hinge := Node3D.new()
			hinge.name = "Door"
			hinge.position = Vector3(-0.2, 0, 0.012)
			m.add_child(hinge)
			_box(m, Vector3(0.38, 0.48, 0.004), _mat(Color(0.05, 0.04, 0.03), 0.95), Vector3(0, 0, 0.002))
			_box(hinge, Vector3(0.4, 0.5, 0.022), _mat(Color(0.4, 0.27, 0.15), 0.55), Vector3(0.2, 0, 0))
			_box(hinge, Vector3(0.34, 0.44, 0.006), _mat(Color(0.35, 0.23, 0.13), 0.55), Vector3(0.2, 0, 0.012))
			_box(hinge, Vector3(0.38, 0.03, 0.03), _mat(Color(0.32, 0.2, 0.11), 0.55), Vector3(0.2, 0.235, 0.004))
		"stone":
			_box(m, Vector3(0.22, 0.012, 0.08), _mat(Color(0.45, 0.43, 0.4), 0.9), Vector3(0, -0.08, 0.04)).name = "Ledge"
			var b := Node3D.new()
			b.name = "Door"
			m.add_child(b)
			_box(m, Vector3(0.26, 0.17, 0.004), _mat(Color(0.05, 0.04, 0.03), 0.95), Vector3(0, 0, 0.002))
			_box(b, Vector3(0.26, 0.17, 0.05), _mat(Color(0.52, 0.5, 0.47), 0.9), Vector3(0, 0, 0.0))
			_box(b, Vector3(0.27, 0.005, 0.052), _mat(Color(0.35, 0.33, 0.3), 0.95), Vector3(0, 0.087, 0.0))
		"drawer":
			_box(m, Vector3(0.24, 0.12, 0.18), _mat(Color(0.36, 0.22, 0.12), 0.55), Vector3(0, 0.06, -0.02))
			var d := Node3D.new()
			d.name = "Door"
			m.add_child(d)
			_box(d, Vector3(0.2, 0.08, 0.16), _mat(Color(0.42, 0.27, 0.15), 0.55), Vector3(0, 0.06, -0.01))
			_box(d, Vector3(0.21, 0.09, 0.01), _mat(Color(0.42, 0.27, 0.15), 0.5), Vector3(0, 0.06, 0.075))
			_ball(d, 0.01, _mat(BRASS, 0.3, 0.85), Vector3(0, 0.06, 0.085))
		_:
			_chest(m, it, kind)
	if it.has("dials"):
		var root: Node3D = m.get_node_or_null("Chest")
		if root == null:
			root = m
		for d in it.dials.size():
			var dl := Node3D.new()
			dl.name = "Dial%d" % d
			dl.position = Vector3(-0.05 + d * 0.05, 0.05, 0.074)
			root.add_child(dl)
			_cyl(dl, 0.019, 0.019, 0.008, _mat(BRASS, 0.3, 0.85), Vector3.ZERO, Vector3(PI / 2, 0, 0))
			var t := _text(dl, "", 0.00022, Color(0.15, 0.08, 0.02), Vector3(0, 0, 0.0045))
			t.name = "Face"
		_dial_faces(it.id, m)

func _dial_now(sid: String, d: int) -> int:
	var all: Array = memory.dials.get(sid, [])
	return int(all[d]) if d < all.size() else 0

func _dial_faces(sid: String, m: Node3D) -> void:
	var it: Dictionary = secrets[sid].item
	var root: Node3D = m.get_node_or_null("Chest")
	if root == null:
		root = m
	for d in it.dials.size():
		var faces: Array = it.dials[d]
		(root.get_node("Dial%d/Face" % d) as Label3D).text = str(faces[_dial_now(sid, d)])

func _dial_label(sid: String, d: int) -> String:
	if is_found(sid) or secrets[sid].get("open", false):
		return ""
	var it: Dictionary = secrets[sid].item
	if memory.steps.get(sid, 0) < it.get("dial_after", 0):
		return ""
	var faces: Array = it.dials[d]
	return "turn the %s dial (%s)" % [["left", "middle", "right", "fourth"][d], faces[_dial_now(sid, d)]] if it.dials.size() > 1 else "turn the dial (%s)" % faces[_dial_now(sid, 0)]

func _turn_dial(sid: String, d: int) -> void:
	var it: Dictionary = secrets[sid].item
	var all: Array = memory.dials.get(sid, [])
	while all.size() < it.dials.size():
		all.append(0)
	all[d] = (int(all[d]) + 1) % it.dials[d].size()
	memory.dials[sid] = all
	_remember()
	_dial_faces(sid, secrets[sid].mech)
	_sound(secrets[sid].mech, "wings/castle/clock_tick.ogg", -6.0, 1.6)
	var dl = secrets[sid].mech.find_child("Dial%d" % d, true, false)
	if dl != null:
		var t := create_tween()
		t.tween_property(dl, "rotation:z", dl.rotation.z - TAU / it.dials[d].size(), 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if memory.steps.get(sid, 0) >= it.steps.size() and _dials_ok(sid):
		_open(sid, false)

func _dials_ok(sid: String) -> bool:
	var it: Dictionary = secrets[sid].item
	if not it.has("dials"):
		return true
	var code: Array = it.code
	for d in code.size():
		if _dial_now(sid, d) != int(code[d]):
			return false
	return true

func _need_ok(it: Dictionary) -> bool:
	var need: String = it.get("needs", "")
	if need == "" or circle:
		return true
	var md = room.get("mood")
	if md == null or md < 0 or room.data.moods.is_empty():
		return true
	var now: String = str(room.data.moods[md].id)
	return now.contains(need)

func _step_label(sid: String, k: int) -> String:
	if is_found(sid) or secrets[sid].get("open", false):
		return ""
	var it: Dictionary = secrets[sid].item
	var done: int = memory.steps.get(sid, 0)
	var st: Dictionary = it.steps[k]
	if k < done:
		return st.get("again", "") if st.has("again") else ""
	if k > done:
		return st.get("idle", "")       # some step things say what they are before their turn comes
	return st.label

func _step(sid: String, k: int) -> void:
	var it: Dictionary = secrets[sid].item
	var done: int = memory.steps.get(sid, 0)
	var st: Dictionary = it.steps[k]
	if k < done:
		if st.has("pages"):
			_read(st.pages)
		return
	if k > done:
		_say(st.get("early", "Nothing happens. Not yet, anyway."))
		return
	if k == it.steps.size() - 1 and not _need_ok(it):
		_say(it.get("not_now", "Nothing happens. Perhaps another hour, or another weather."))
		return
	memory.steps[sid] = done + 1
	_remember()
	log_lines.append("step %s %d" % [sid, k])
	_sound(secrets[sid].steps[k], st.get("sound", "wings/castle/clock_tick.ogg"), -8.0, 0.8)
	if st.has("pages"):
		_read(st.pages)
	_say(st.say)
	if done + 1 >= it.steps.size() and _dials_ok(sid):
		get_tree().create_timer(1.2).timeout.connect(func(): _open(sid, false))
	elif done + 1 >= it.steps.size() and it.has("dials"):
		pass

func _open(sid: String, quiet: bool) -> void:
	var s: Dictionary = secrets[sid]
	if s.get("open", false):
		return
	s["open"] = true
	var m: Node3D = s.mech
	var door: Node3D = m.get_node_or_null("Door")
	var lid: Node3D = m.find_child("Lid", true, false)
	var t := create_tween() if not quiet else null
	match s.kind:
		"panel":
			if quiet:
				door.rotation.y = -1.9
			else:
				t.tween_property(door, "rotation:y", -1.9, 1.6).set_trans(Tween.TRANS_SINE)
		"stone":
			if quiet:
				door.position = Vector3(0, -0.4, 0.3)
				door.visible = false
			else:
				t.tween_property(door, "position:z", 0.18, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				t.tween_property(door, "position", Vector3(0, -0.45, 0.32), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				t.tween_callback(func(): door.visible = false)
		"drawer":
			if quiet:
				door.position.z = 0.14
			else:
				t.tween_property(door, "position:z", 0.14, 0.8).set_trans(Tween.TRANS_SINE)
		_:
			if lid != null:
				if quiet:
					lid.rotation.x = -1.9
				else:
					t.tween_property(lid, "rotation:x", -1.9, 1.0).set_trans(Tween.TRANS_BACK)
	if s.kind == "drawer":
		s.reward.position = Vector3(0, 0.075, 0.05)
		s.reward.reparent(door, false)
	s.reward.visible = not is_found(sid)
	var ledge: Node3D = m.get_node_or_null("Ledge")
	if ledge != null:
		ledge.visible = true
	if not quiet:
		var snd: String = {"panel": "door_creak_open.ogg", "stone": "door_stone.ogg", "drawer": "drawer_open.ogg"}.get(s.kind, "wings/foley/drawer_open.ogg")
		_sound(m, snd, -6.0)
		get_tree().create_timer(0.6).timeout.connect(func(): _sound(m, "wings/chime.ogg", -12.0, 1.5))
		_say(s.item.get("opens", "Something clicks, and opens."))
		log_lines.append("open " + sid)

func _take_label(sid: String) -> String:
	var s: Dictionary = secrets[sid]
	if not s.get("open", false) or is_found(sid):
		return ""
	return "take the %s" % s.item.reward.name

func _take(sid: String) -> void:
	var s: Dictionary = secrets[sid]
	s.reward.visible = false
	memory.keepsakes.append({"id": sid, "name": s.item.reward.name, "room": room_id, "text": s.item.reward.get("text", ""), "tint": s.item.reward.get("tint", [])})
	_found(s.item)
	_sound(s.mech, "wings/chime.ogg", -8.0, 1.25)
	log_lines.append("take " + sid)
	_after_take(sid)
	var p: Array = s.item.reward.get("pages", [])
	if not p.is_empty():
		_read(p)
	else:
		_say(s.item.reward.get("text", ""))

# ================================================================== the curio shelf at home

func _shelf(holder: Node3D) -> void:
	var at: Array = []
	for it in items:
		if it.get("shelf", false):
			at = it.at
	if at.is_empty():
		return
	var n := Node3D.new()
	n.name = "KeepsakeShelf"
	n.position = Vector3(at[0], at[1], at[2])
	n.rotation.y = at[3]
	holder.add_child(n)
	shelf_node = n
	var ks: Array = memory.keepsakes
	# one spare row always, so what you bring home tonight has somewhere to stand; the ledger covers any beyond the shelf
	var rows := clampi(ceili((ks.size() + 3) / float(SLOTS)), 2, 6)
	shelf_cap = rows * SLOTS
	var wood := _mat(Color(0.4, 0.25, 0.14), 0.55)
	for i in rows + 1:
		_box(n, Vector3(0.7, 0.018, 0.16), wood, Vector3(0, i * 0.24, 0.08))
	_box(n, Vector3(0.018, rows * 0.24 + 0.02, 0.16), wood, Vector3(-0.35, rows * 0.12, 0.08))
	_box(n, Vector3(0.018, rows * 0.24 + 0.02, 0.16), wood, Vector3(0.35, rows * 0.12, 0.08))
	_text(n, "found things", 0.0004, Color(0.95, 0.85, 0.6), Vector3(0, -0.03, 0.161))
	for i in mini(ks.size(), shelf_cap):
		_shelf_put(ks[i], i)
	_entry("shelf_empty", n, Vector3(0, 0.25, 0.1), func(): return "look at the empty shelf" if memory.keepsakes.is_empty() else "",
		func(): _say("An empty shelf, dusted and waiting. Whatever you find about the castle and keep, it will sit here."))
	# on the top plank: the ledger, and the wren that starts the trail
	var top := Node3D.new()
	top.position = Vector3(-0.22, rows * 0.24 + 0.01, 0.08)
	top.set_meta("on", "surface")
	n.add_child(top)
	_box(top, Vector3(0.1, 0.022, 0.075), _mat(Color(0.32, 0.12, 0.14), 0.8), Vector3(0, 0.011, 0), Vector3(0, 0.2, 0))
	_box(top, Vector3(0.094, 0.016, 0.07), _mat(PAPER, 0.9), Vector3(0.002, 0.011, 0.001), Vector3(0, 0.2, 0))
	_entry("shelf_ledger", top, Vector3(0, 0.03, 0), func(): return "open the ledger of keepsakes", func(): _ledger())
	shelf_wren = _wren_build(n, false)
	shelf_wren.position = Vector3(0.18, rows * 0.24 + 0.01, 0.08)
	shelf_wren.set_meta("sid", "")
	_aim(shelf_wren)
	_entry("wren_home", shelf_wren, Vector3(0, 0.04, 0), func(): return "look at the little wren", func(): _say(_wren_line(shelf_wren)))

func _shelf_put(k: Dictionary, i: int) -> void:
	var s := Node3D.new()
	s.position = Vector3(-0.255 + (i % SLOTS) * 0.085, 0.01 + (i / SLOTS) * 0.24, 0.08)
	s.set_meta("on", "surface")
	shelf_node.add_child(s)
	_curio(s, {"id": k.id, "name": k.name, "tint": k.get("tint", [])} if not (k.get("tint", []) as Array).is_empty() else {"id": k.id, "name": k.name})
	var txt: String = "[b]%s[/b]\n\n%s" % [str(k.name).capitalize(), k.get("text", "")]
	_entry("shelf_" + str(k.id), s, Vector3(0, 0.04, 0), func(): return "look at the %s" % k.name, func(): _read([txt]))
	shelf_count = maxi(shelf_count, i + 1)

## every keepsake you have brought home, by room, however many the shelf holds
func _ledger() -> void:
	var ks: Array = memory.keepsakes
	if ks.is_empty():
		_say("The ledger is blank, ruled in faint pencil. Its first line is waiting for the first thing you bring home.")
		return
	var by := {}
	for k in ks:
		var r: String = str(k.get("room", ""))
		if not by.has(r):
			by[r] = []
		by[r].append(str(k.name))
	var out: Array = []
	var page := "[b]Ledger of keepsakes[/b]\n\n[i]Whatever you have brought home, in the order the castle gave it.[/i]\n"
	for r in TRAIL:
		if not by.has(r):
			continue
		var line := "\n[b]%s[/b]\n%s\n" % [str(PLACE[r]).capitalize().left(1) + str(PLACE[r]).substr(1), ", ".join(by[r])]
		if page.length() + line.length() > 560:
			out.append(page)
			page = ""
		page += line
	out.append(page)
	_read(out)

# ================================================================== the wren trail

## a carved wren, nose along +x, its tail cocked as wrens do. Flat on a wall it is a small relief; on a plank it stands.
func _wren_build(parent: Node3D, wall: bool) -> Node3D:
	var w := Node3D.new()
	w.name = "Wren"
	parent.add_child(w)
	w.set_meta("wall", wall)
	var b := Node3D.new()
	b.scale = Vector3.ONE * 1.5
	b.position = Vector3(0, -0.05, 0.03) if wall else Vector3.ZERO
	w.add_child(b)
	var wood := _mat(Color(0.74, 0.5, 0.27), 0.45)
	var dark := _mat(Color(0.34, 0.21, 0.11), 0.55)
	_ball(b, 0.026, wood, Vector3(0, 0.034, 0), Vector3(1.35, 0.95, 0.8))
	_ball(b, 0.017, wood, Vector3(0.036, 0.058, 0))
	_box(b, Vector3(0.036, 0.007, 0.007), _mat(BRASS, 0.3, 0.85), Vector3(0.07, 0.056, 0), Vector3(0, 0, -0.12))
	_box(b, Vector3(0.042, 0.008, 0.022), dark, Vector3(-0.048, 0.06, 0), Vector3(0, 0, 0.9))
	for z in [-1.0, 1.0]:
		_ball(b, 0.013, dark, Vector3(-0.008, 0.038, z * 0.017), Vector3(1.7, 0.6, 0.5))
		_ball(b, 0.0035, _mat(Color(1.0, 0.85, 0.5), 0.3, 0.0, 1.6), Vector3(0.044, 0.064, z * 0.013))
	_cyl(b, 0.0025, 0.0025, 0.012, dark, Vector3(0.0, 0.006, 0.0))
	return w

## where the wren should look from where it is: the nearest secret not yet found in this room, else up
func _next_target(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	for sid in secrets:
		var s: Dictionary = secrets[sid]
		if is_found(sid) or s.steps.is_empty() or not is_instance_valid(s.steps[0]):
			continue
		var node: Node3D = s.steps[0]
		var p: Vector3 = node.to_global(Vector3(0, 0.1, 0) if node == s.mech else _pick_point(node))
		var d := p.distance_to(from)
		if d < bd:
			bd = d
			best = p
	return best

func _aim(w: Node3D) -> void:
	var par: Node3D = w.get_parent()
	var wall: bool = w.get_meta("wall", false)
	var t := _next_target(w.global_position)
	if t == Vector3.INF:
		w.rotation = Vector3(0, 0, PI * 0.5) if wall else Vector3(0, w.rotation.y, 0.8)     # nothing left here: it looks up
		return
	var d: Vector3 = par.to_local(t) - w.position
	w.rotation = Vector3(0, 0, atan2(d.y, d.x)) if wall else Vector3(0, atan2(-d.z, d.x), 0)

func _aim_all() -> void:
	for w in wrens.values():
		if is_instance_valid(w):
			_aim(w)
	if shelf_wren != null:
		_aim(shelf_wren)
	if arrival_wren != null:
		_aim(arrival_wren)

func _next_room_with_secrets() -> String:
	var at := TRAIL.find(room_id)
	for i in range(at + 1, TRAIL.size()):
		var r: String = TRAIL[i]
		if not world.has(r):
			continue
		for it in world[r]:
			if it.kind == "secret" and not is_found(it.id) and not memory.trail_done.has(r):
				return r
	return ""

func _wren_line(w: Node3D) -> String:
	var t := _next_target(w.global_position)
	if t != Vector3.INF:
		var lines := ["A little wren, no longer than your thumb, carved into the old wood. Its beak points across the room, as if there were more to be found that way.",
			"A wren, carved small and quiet. Someone, or something, wanted you to know which way to look.",
			"The carved wren has its head turned, and one bright eye on you. Follow its beak.",
			"A wren carving, still smelling faintly of fresh shavings. It is looking at something."]
		return lines[hash(str(w.get_meta("sid", "")) + room_id) % lines.size()]
	var nr := _next_room_with_secrets()
	if nr == "":
		return "The wren looks pleased with itself, and a little sleepy. There is nothing more it wants to show you. Not today."
	return "The wren has its beak lifted toward the door, as if somewhere else in the castle has a small surprise of its own. There is no hurry."

func _wren_entry(id: String, w: Node3D) -> void:
	_entry("wren_" + id, w, Vector3(0, 0.04, 0.02), func(): return "look at the little carved wren", func(): _say(_wren_line(w)))

## a wren beside the place of a secret you have found
func _wren_at(sid: String, fresh: bool) -> void:
	if wrens.has(sid) or not secrets.has(sid):
		return
	var m: Node3D = secrets[sid].mech
	var wall: bool = m.get_meta("on", "surface") == "wall"
	var w := _wren_build(m, wall)
	w.position = Vector3(0.26, 0.0, 0.0) if wall else Vector3(0.19, 0.0, 0.05)
	w.set_meta("sid", sid)
	wrens[sid] = w
	_aim(w)
	_wren_entry(sid, w)
	if fresh:
		w.scale = Vector3.ONE * 0.01
		create_tween().tween_property(w, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_delay(1.6)
		get_tree().create_timer(1.6).timeout.connect(func(): _sound(w, "wings/chime.ogg", -16.0, 1.9))

func _after_take(sid: String) -> void:
	_wren_at(sid, true)
	_aim_all()
	var left := false
	for k in secrets:
		if not is_found(k):
			left = true
	if not left:
		memory.trail_done[room_id] = true
		_remember()
	if circle and shelf_node != null:
		var i: int = memory.keepsakes.size() - 1
		if i < shelf_cap:
			_shelf_put(memory.keepsakes[i], i)

## on entering a room: wrens beside what you found before, and, if you are on the trail, one by the way in
func _trail(holder: Node3D) -> void:
	for sid in secrets:
		if is_found(sid):
			_wren_at(sid, false)
	_aim_all()
	if circle or secrets.is_empty() or memory.keepsakes.is_empty():
		return
	for sid in secrets:
		if is_found(sid):
			return
	var door := Vector2(INF, INF)
	var cd = JSON.parse_string(FileAccess.get_file_as_string("res://data/castle.json"))
	if cd is Dictionary and cd.rooms.has(room_id):
		for dk in cd.rooms[room_id].doors:
			var dd: Dictionary = cd.rooms[room_id].doors[dk]
			if dd.has("arrive") and (door.x == INF or str(dd.get("to", "")).begins_with(str(TRAIL[maxi(0, TRAIL.find(room_id) - 1)]))):
				door = Vector2(dd.arrive[0], dd.arrive[1])
	var list: Array = spots.get("wall", [])
	var best := -1
	var bd := INF
	for i in range(used.get("wall", 0), list.size()):
		var cand: Array = list[i]
		var d := 0.0 if door.x == INF else Vector2(cand[0], cand[2]).distance_to(door)
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return
	var sp: Array = list[best]
	list.remove_at(best)
	var n := Node3D.new()
	n.position = Vector3(sp[0], sp[1], sp[2])
	n.rotation.y = sp[3]
	n.set_meta("on", "wall")
	holder.add_child(n)
	arrival_wren = _wren_build(n, true)
	arrival_wren.set_meta("sid", "")
	_aim(arrival_wren)
	_wren_entry("arrival", arrival_wren)
