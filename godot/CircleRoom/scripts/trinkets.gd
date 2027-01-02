extends Node
## Little things to find and keep: a slim book of poems on a desk, a brass token in a dish, a bell the size of a thimble.
## About one to a room in fourteen rooms, never more than the room can carry (data/trinkets.json, made by
## scripts/godot/make_trinkets.py). Each sits on a surface baked for discover.gd (data/discover_spots/<room>.json), small,
## with a faint warm glint so it can be seen. Look at it and press E: you read a few lines of lore and it goes in your
## pocket, and a line goes in your journal. Nothing marks or counts what is left to find.
##
## Where it shows: J in a castle room ends with "Things I have kept", a few to a page (Trinkets.pages).
## Kept in user://trinkets.json (never while a self-check runs; --notrinkets leaves them out). preload it, no class name.
##
## Hooks for the journal and the map (all static, safe to call from anywhere, with or without a node):
##   Trinkets.catalogue()        every item: {id, room, where, at, shape, title, label, pages, journal}
##   Trinkets.found_ids()        ids kept so far, in the order they were found
##   Trinkets.is_found(n, id)    / Trinkets.count_found(n) / Trinkets.total()
##   Trinkets.found_entry(n, id) {day, hour} when it was kept, or {}
##   Trinkets.pages(n)           the BBCode pages for the journal's collection list ([] while nothing is kept)
## and an event: a node in the group "trinket_listeners" with on_trinket(item: Dictionary) is called as each one is kept.

const Journal := preload("res://scripts/journal.gd")
const Subtitles := preload("res://scripts/subtitles.gd")
const DATA := "res://data/trinkets.json"
const SAVE := "user://trinkets.json"
const GROUP := "trinket_listeners"
const REACH := 1.9
const PER_PAGE := 5

static var memory := {}       # {"found": {id: {day, hour}}, "order": [id]}
static var loaded := false
static var file := SAVE       # trinkets_check.gd points it somewhere of its own
static var _cache: Array = []

var room
var room_id := ""
var entries: Array = []       # {item, node, off}
var target := -1
var holder: Node3D
var mats := {}
var log_lines: Array = []     # for the self-check

# ------------------------------------------------------------------ the catalogue and what is kept (static)

static func catalogue() -> Array:
	if _cache.is_empty() and FileAccess.file_exists(DATA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if d is Dictionary and d.get("items") is Array:
			_cache = d.items
	return _cache

static func total() -> int:
	return catalogue().size()

static func _testing(n: Node) -> bool:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.ends_with("test") or a.ends_with("grid.tscn"):
			return true
	return n != null and n.is_inside_tree() and n.get_viewport().has_meta("slot")

static func _load(n: Node) -> void:
	if loaded:
		return
	loaded = true
	memory = {"found": {}, "order": []}
	if _testing(n) or not FileAccess.file_exists(file):
		return
	var m = JSON.parse_string(FileAccess.get_file_as_string(file))
	if m is Dictionary and m.get("found") is Dictionary and m.get("order") is Array:
		memory = m

static func reset() -> void:
	loaded = true
	memory = {"found": {}, "order": []}

static func _save(n: Node) -> void:
	if _testing(n):
		return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(memory))

static func is_found(n: Node, id: String) -> bool:
	_load(n)
	return memory.found.has(id)

static func count_found(n: Node) -> int:
	_load(n)
	return memory.order.size()

static func found_ids(n: Node = null) -> Array:
	_load(n)
	return memory.order.duplicate()

static func found_entry(n: Node, id: String) -> Dictionary:
	_load(n)
	var e = memory.found.get(id, {})
	return e if e is Dictionary else {}

## keep one; false when it is already kept or unknown
static func mark(n: Node, id: String) -> bool:
	_load(n)
	if memory.found.has(id) or not catalogue().any(func(i): return i.id == id):
		return false
	var c := {"hour": Journal.Clock.START, "day": 0}
	if n != null and n.is_inside_tree():
		var clock = n.get_tree().root.get_node_or_null("CastleTime")
		if clock != null:
			c = clock.at(n)
	memory.found[id] = {"day": int(c.get("day", 0)), "hour": snappedf(float(c.get("hour", 0.0)), 0.1)}
	memory.order.append(id)
	_save(n)
	return true

## the journal's collection list: only what is kept, newest last, a few to a page
static func pages(n: Node) -> Array:
	_load(n)
	if memory.order.is_empty():
		return []
	var by := {}
	for i in catalogue():
		by[i.id] = i
	var out: Array = []
	var page := ""
	var k := 0
	for id in memory.order:
		if not by.has(id):
			continue
		var it: Dictionary = by[id]
		if k % PER_PAGE == 0:
			page = "[font_size=26]Things I have kept[/font_size]\n\n"
		page += "[b]%s[/b]  [i]%s[/i]\n%s\n\n" % [str(it.title).capitalize().left(1) + str(it.title).substr(1), it.where, it.journal]
		k += 1
		if k % PER_PAGE == 0:
			out.append(page)
	if k % PER_PAGE != 0:
		out.append(page)
	return out

# ------------------------------------------------------------------ a room's own

func setup(r, id: String) -> void:
	room = r
	room_id = id
	if Slot.has(self, "--notrinkets"):
		return
	_load(room)
	var mine := catalogue().filter(func(i): return i.room == id and not memory.found.has(i.id))
	if not mine.is_empty():
		holder = Node3D.new()
		holder.name = "TrinketThings"
		room.add_child(holder)
	for it in mine:
		_place(it)
	if Slot.has(self, "--trinkettest"):
		add_child(load("res://scripts/trinkets_check.gd").new())

func _place(it: Dictionary) -> void:
	var a: Array = it.at
	var n := Node3D.new()
	n.name = "Trinket_" + str(it.id)
	n.position = Vector3(a[0], a[1], a[2])
	n.rotation.y = float(a[3]) + (float(hash(str(it.id)) % 100) / 100.0 - 0.5) * 0.7      # nothing lies square
	holder.add_child(n)
	_build(n, it)
	var lt := OmniLight3D.new()      # a faint warm glint, so a small thing can be seen across a room
	lt.position = Vector3(0, 0.12, 0)
	lt.omni_range = 0.55
	lt.light_energy = 0.22
	lt.light_color = Color(1.0, 0.86, 0.58)
	lt.shadow_enabled = false
	n.add_child(lt)
	n.add_child(preload("res://scripts/spell_fx.gd").glint(Vector3(0.008, 0.045, 0.008), Color(1.0, 0.86, 0.58), 0.055))      # and now and then a star crosses it
	entries.append({"item": it, "node": n, "off": Vector3(0, 0.04, 0)})

func _take(i: int) -> void:
	var en: Dictionary = entries[i]
	var it: Dictionary = en.item
	if not mark(room, it.id):
		return
	log_lines.append("take " + str(it.id))
	if is_instance_valid(en.node):
		en.node.queue_free()
	entries.remove_at(i)
	target = -1
	_sound("wings/paper/page_turn_1.ogg" if it.shape == "book" else "cup_clink_1.ogg", -12.0 if it.shape == "book" else -16.0)
	Journal.add(room, room_id, "trinket:" + str(it.id), str(it.journal), "curio")
	if room.has_method("keep"):
		room.keep(str(it.journal), true)
	var pages: Array = it.pages.duplicate()
	pages[pages.size() - 1] = str(pages[pages.size() - 1]) + "\n\n[i]Kept.[/i]"
	room.read(pages)
	get_tree().call_group(GROUP, "on_trinket", it)

func _sound(file_: String, db: float) -> void:
	var path := "res://audio/" + file_
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	add_child(p)
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = false
	p.stream = s
	p.volume_db = db
	p.finished.connect(p.queue_free)
	p.play()

# ------------------------------------------------------------------ picking: as discover.gd does in a wing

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
	var disc = room.get_node_or_null("Discoveries")
	if disc != null and disc.get("target") != null and int(disc.target) >= 0:
		return -1
	var res = room.get_node_or_null("Residents")
	if res != null and res.own_key and res._near_in_front() != "":
		return -1
	var best := -INF
	var out := -1
	for i in entries.size():
		var n: Node3D = entries[i].node
		if not is_instance_valid(n) or not n.is_visible_in_tree():
			continue
		var s := _score(n.to_global(entries[i].off), w)
		if s > best:
			best = s
			out = i
	return out

func _process(_dt: float) -> void:
	if room == null or entries.is_empty():
		target = -1
		return
	target = _pick()
	if target >= 0:
		var l: String = str(entries[target].item.label)
		Subtitles.say_prompt(room.hint, "E   " + l.left(1).to_upper() + l.substr(1))
		room.hint.visible = not room.panel.visible
		room.dot.color = Color(1.0, 0.82, 0.48)

func _input(e: InputEvent) -> void:
	if target < 0 or room == null or room.panel.visible:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_E, KEY_ENTER]:
		_take(target)
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ the little props (origin on the surface they lie on)

func _mat(c: Color, rough := 0.7, metal := 0.0, alpha := 1.0, glow := 0.0) -> StandardMaterial3D:
	var k := "%s|%.2f|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, alpha, glow]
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
	mats[k] = m
	return m

func _mesh(p: Node3D, mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

func _box(p: Node3D, size: Vector3, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(p, b, m, at, rot)

func _cyl(p: Node3D, top: float, bottom: float, h: float, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	return _mesh(p, c, m, at, rot)

func _ball(p: Node3D, r: float, m: Material, at := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 20
	s.rings = 10
	var mi := _mesh(p, s, m, at)
	mi.scale = sc
	return mi

func _ring(p: Node3D, r: float, w: float, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r - w
	t.outer_radius = r + w
	t.rings = 20
	t.ring_segments = 8
	return _mesh(p, t, m, at, rot)

func _build(n: Node3D, it: Dictionary) -> void:
	var c := Color(str(it.color))
	var brass := _mat(Color(0.78, 0.6, 0.3), 0.3, 0.85)
	match str(it.shape):
		"book":
			var paper := _mat(Color(0.9, 0.86, 0.74), 0.95)
			_box(n, Vector3(0.17, 0.034, 0.23), _mat(c, 0.75), Vector3(0, 0.017, 0))
			_box(n, Vector3(0.15, 0.026, 0.222), paper, Vector3(0.006, 0.017, 0))
			_box(n, Vector3(0.006, 0.036, 0.232), _mat(c.darkened(0.3), 0.6), Vector3(-0.082, 0.018, 0))
			_box(n, Vector3(0.1, 0.0015, 0.024), brass, Vector3(0.0, 0.0355, -0.04))
		"coin":
			_cyl(n, 0.03, 0.03, 0.006, brass, Vector3(0, 0.003, 0))
			_cyl(n, 0.019, 0.019, 0.002, _mat(c.darkened(0.3), 0.4, 0.8), Vector3(0, 0.0065, 0))
		"spoon":
			var silver := _mat(c, 0.25, 0.9)
			_ball(n, 0.022, silver, Vector3(-0.07, 0.004, 0), Vector3(1.0, 0.22, 0.7))
			_box(n, Vector3(0.1, 0.004, 0.009), silver, Vector3(0.012, 0.004, 0))
			_ball(n, 0.01, silver, Vector3(0.068, 0.009, 0), Vector3(1.3, 0.9, 0.8))
		"vial":
			_cyl(n, 0.017, 0.017, 0.08, _mat(c, 0.05, 0.0, 0.5), Vector3(0, 0.04, 0))
			_ball(n, 0.013, _mat(Color(0.85, 0.92, 0.96), 0.9, 0.0, 0.85, 0.5), Vector3(0, 0.032, 0), Vector3(1.0, 1.5, 1.0))
			_cyl(n, 0.009, 0.01, 0.02, _mat(Color(0.6, 0.45, 0.3), 0.9), Vector3(0, 0.09, 0))
		"mitten":
			var wool := _mat(c, 0.95)
			_box(n, Vector3(0.075, 0.02, 0.1), wool, Vector3(0, 0.01, 0.01))
			_ball(n, 0.04, wool, Vector3(0, 0.012, -0.045), Vector3(0.95, 0.35, 0.9))
			_box(n, Vector3(0.03, 0.017, 0.05), wool, Vector3(0.05, 0.01, -0.01), Vector3(0, -0.5, 0))
			_box(n, Vector3(0.08, 0.022, 0.025), _mat(Color(0.9, 0.86, 0.8), 0.95), Vector3(0, 0.011, 0.07))
		"tin":
			_cyl(n, 0.047, 0.045, 0.02, _mat(c, 0.3, 0.7), Vector3(0, 0.01, 0))
			_cyl(n, 0.048, 0.048, 0.006, _mat(c.lightened(0.1), 0.3, 0.7), Vector3(0, 0.023, 0))
			_cyl(n, 0.03, 0.03, 0.0012, _mat(Color(0.25, 0.4, 0.6), 0.6), Vector3(0, 0.0266, 0))
		"stamp":
			_cyl(n, 0.03, 0.03, 0.014, brass, Vector3(0, 0.007, 0))
			_cyl(n, 0.011, 0.014, 0.034, brass, Vector3(0, 0.031, 0))
			_ball(n, 0.02, _mat(c, 0.6), Vector3(0, 0.062, 0), Vector3(1.0, 0.85, 1.0))
		"float":
			_ball(n, 0.055, _mat(c, 0.05, 0.0, 0.62), Vector3(0, 0.055, 0))
			var rope := _mat(Color(0.62, 0.5, 0.34), 0.95)
			_ring(n, 0.057, 0.0025, rope, Vector3(0, 0.055, 0), Vector3(PI / 2.0, 0, 0))
			_ring(n, 0.057, 0.0025, rope, Vector3(0, 0.055, 0), Vector3(0, 0, 0.0))
		"bell":
			_cyl(n, 0.009, 0.024, 0.036, brass, Vector3(0, 0.018, 0))
			_ring(n, 0.006, 0.0018, brass, Vector3(0, 0.04, 0), Vector3(PI / 2.0, 0, 0))
			_ball(n, 0.006, _mat(Color(0.5, 0.35, 0.18), 0.5, 0.6), Vector3(0, 0.002, 0))
		"shell":
			_model(n, "res://model/shells/clam.glb", 0.08, c)
		"spectacles":
			_model(n, "res://model/polish/props/round_spectacles.glb", 0.13, c)
		_:
			_box(n, Vector3(0.05, 0.03, 0.04), _mat(c, 0.6), Vector3(0, 0.015, 0))

## an existing model of the castle, scaled so its longest side is `size` and set down on its base; a plain stand-in if it is missing
func _model(n: Node3D, path: String, size: float, tint: Color) -> void:
	if not ResourceLoader.exists(path):
		_ball(n, size / 2.0, _mat(tint, 0.5), Vector3(0, size / 4.0, 0), Vector3(1, 0.4, 0.8))
		return
	var root: Node3D = load(path).instantiate()
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D()
		var k: Node = mi
		while k != root and k != null:
			t = (k as Node3D).transform * t
			k = k.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	if first or longest <= 0.0001:
		root.queue_free()
		return
	var s := size / longest
	root.scale = Vector3.ONE * s
	var mid := box.get_center()
	root.position = Vector3(-mid.x * s, -box.position.y * s, -mid.z * s)
	n.add_child(root)
