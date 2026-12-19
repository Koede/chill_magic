extends Node
## --trinkettest: the little collectibles (trinkets.gd). Run it in a room, one launch per room:
##   godot --headless --path . res://scenes/wings/library.tscn -- --trinkettest
## The catalogue is checked whole (every launch); then this room's own: they are there, in reach of a walkable floor,
## clear of each other and of what discover.gd laid, the prompt finds them, keeping one reads its lore, goes in the
## journal and the list, and is gone. Nothing is saved: a check leaves your real files alone.
const Trinkets := preload("res://scripts/trinkets.gd")
const SHAPES := ["book", "coin", "spoon", "vial", "mitten", "tin", "stamp", "float", "bell", "shell", "spectacles"]

var t       # trinkets.gd
var bad := 0
var heard := []

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + ("" if good else "  " + str(about)))
	if not good:
		bad += 1

func on_trinket(it: Dictionary) -> void:
	heard.append(it.id)

func _ready() -> void:
	t = get_parent()
	add_to_group(Trinkets.GROUP)
	await get_tree().create_timer(1.5).timeout
	_catalogue()
	_list()
	await _room()
	print("TRINKETS %s: %s" % [t.room_id, "all good" if bad == 0 else "%d failed" % bad])
	Slot.finish(self, bad)

func _catalogue() -> void:
	var all: Array = Trinkets.catalogue()
	var ids := {}
	var rooms := {}
	var weak := []
	var floaty := []
	var long := []
	for it in all:
		ids[it.id] = true
		rooms[it.room] = rooms.get(it.room, 0) + 1
		if str(it.title) == "" or str(it.label) == "" or str(it.where) == "" or str(it.journal) == "" or not it.pages is Array or it.pages.is_empty() or not it.shape in SHAPES:
			weak.append(it.id)
		var chars := 0
		for p in it.pages:
			chars += str(p).length()
		if chars > 700:
			long.append(it.id)
		# it sits on a surface baked for discover.gd: the same spot, to the millimetre
		var f := "res://data/discover_spots/%s.json" % it.room
		var found := false
		if FileAccess.file_exists(f):
			var s = JSON.parse_string(FileAccess.get_file_as_string(f))
			for sp in s.get("surface", []):
				if absf(sp[0] - it.at[0]) < 0.001 and absf(sp[1] - it.at[1]) < 0.001 and absf(sp[2] - it.at[2]) < 0.001:
					found = true
		if not found:
			floaty.append(it.id)
	ok("the catalogue has its things, each id once", all.size() >= 10 and ids.size() == all.size(), all.size())
	ok("each has a title, a label, a place, lore, a journal line and a known shape", weak.is_empty(), weak)
	ok("the lore stays short (700 characters or fewer)", long.is_empty(), long)
	ok("each sits on a baked surface spot, none floating", floaty.is_empty(), floaty)
	ok("sparing: at most two to a room", rooms.values().all(func(c): return c <= 2), rooms)

func _list() -> void:
	Trinkets.file = "user://trinkets_check.json"
	Trinkets.reset()
	var all: Array = Trinkets.catalogue()
	ok("nothing kept, nothing listed", Trinkets.count_found(null) == 0 and Trinkets.pages(null).is_empty())
	ok("keeping one works", Trinkets.mark(null, all[0].id) and Trinkets.count_found(null) == 1)
	ok("and only once; an unknown id is refused", not Trinkets.mark(null, all[0].id) and not Trinkets.mark(null, "no_such_thing"))
	ok("it is dated", Trinkets.found_entry(null, all[0].id).has("day") and Trinkets.found_entry(null, all[0].id).has("hour"))
	var p := Trinkets.pages(null)
	ok("the list names it and says where, and counts nothing it has not got", p.size() == 1 and str(p[0]).contains(all[0].where) and not str(p[0]).contains(all[1].journal), str(p).left(200))
	for it in all:
		Trinkets.mark(null, it.id)
	var every := Trinkets.pages(null)
	ok("a full list comes in pages of five", every.size() == ceili(all.size() / 5.0) and Trinkets.found_ids().size() == all.size(), every.size())
	Trinkets.reset()

func _room() -> void:
	var mine: Array = Trinkets.catalogue().filter(func(i): return i.room == t.room_id)
	ok("this room has exactly its own things laid", t.entries.size() == mine.size(), [t.entries.size(), mine.size()])
	if t.entries.is_empty():
		return
	var w = t.room.player
	var disc = t.room.get_node_or_null("Discoveries")
	for en in t.entries:
		var n: Node3D = en.node
		ok("%s is in the room and visible" % en.item.id, is_instance_valid(n) and n.is_visible_in_tree())
		# clear of the other things laid here, and of what discover.gd laid
		var near := []
		for o in t.entries:
			if o != en and o.node.global_position.distance_to(n.global_position) < 0.35:
				near.append(o.item.id)
		if disc != null:
			for d in disc.entries:
				if is_instance_valid(d.node) and d.node.is_visible_in_tree() and d.node.to_global(d.off).distance_to(n.global_position) < 0.3:
					near.append(str(d.id))
		ok("%s lies clear of other things" % en.item.id, near.is_empty(), near)
		# a floor you can stand on within reach of it
		var reach := false
		for r in [0.5, 0.8, 1.1, 1.4]:
			for k in 16:
				var a := TAU * k / 16.0
				if w.cell(n.global_position.x + cos(a) * r, n.global_position.z + sin(a) * r, int(en.item.at[4]) if en.item.at.size() > 4 else 0):
					reach = true
		ok("%s has floor to stand on within reach" % en.item.id, reach)
	# the prompt finds it from a short way off, looking at it
	var en0: Dictionary = t.entries[0]
	var at: Vector3 = en0.node.to_global(en0.off)
	w.target = -1
	w.global_position = at + Vector3(0.7, 0.8, 0.0)
	w.look_at(at)
	ok("looking at it, the prompt offers it", t._pick() == 0, t._pick())
	w.look_at(at + Vector3(0.0, 0.0, 5.0))
	ok("looking away, it does not", t._pick() == -1)
	# keep it
	var id: String = en0.item.id
	var before: int = t.entries.size()
	t._take(0)
	ok("kept: its lore is open to read", t.room.panel.visible and str(t.room.page.text).length() > 20)
	ok("and the last page says it is kept", str(t.room.pages[t.room.pages.size() - 1]).contains("Kept."))
	t.room.close_page()
	ok("it is gone from the room and in the list", t.entries.size() == before - 1 and Trinkets.is_found(null, id) and Trinkets.count_found(null) == 1)
	ok("the journal has a line for it", t.room.journal.has(str(en0.item.journal)))
	ok("a listener hears of it", heard == [id], heard)
	ok("a second E on the same place finds nothing", t._pick() != 0 or t.entries.is_empty())
	Trinkets.reset()
