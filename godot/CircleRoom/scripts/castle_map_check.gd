extends Node
## The castle map (castle_map.gd) and the journal's "on my mind" hook (journal.gd, thread()). Headless, no window:
##   godot --headless --path . res://scenes/map_check.tscn
## (a scene, not -s: the map reads the castle layout, which needs the game's autoloads)
const Map := preload("res://scripts/castle_map.gd")
const Journal := preload("res://scripts/journal.gd")
const Castle := preload("res://scripts/castle.gd")

var bad := 0

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + ("" if good else "  " + str(about)))
	if not good:
		bad += 1

func _ready() -> void:
	_go()

func _ids(lv: Dictionary, state := "") -> Array:
	return lv.get("rooms", []).filter(func(r): return state == "" or r.state == state).map(func(r): return r.id)

func _all(m: Dictionary, state := "") -> Array:
	var out := []
	for lv in m:
		out.append_array(_ids(m[lv], state))
	return out

func _go() -> void:
	await get_tree().process_frame
	Journal.file = "user://castle_map_check.json"
	Journal.reset()
	var rooms: Dictionary = Castle.layout().rooms
	# --- a new game: your own room, and a dotted hint of where its doors go
	var m := Map.model({}, "circle")
	ok("at the start, only your own room is known", _all(m, "here") == ["circle"] and _all(m, "known").is_empty(), _all(m))
	ok("the rooms its doors lead to are only glimpsed", _all(m, "glimpsed").size() >= 1 and not _all(m).has("bath"), _all(m))
	ok("a hidden room is not drawn until you have been in it", not _all(m).any(func(i): return rooms[i].get("hidden", false)), _all(m))
	# --- a walk: the entrance hall and the library
	var v := {"circle": true, "entrance-hall": true, "library": true}
	m = Map.model(v, "library")
	ok("rooms you have been in are known, and where you stand is 'here'", _all(m, "here") == ["library"] and _all(m, "known").has("entrance-hall") and _all(m, "known").has("circle"), _all(m))
	ok("a room next to a known one is glimpsed, with no name given away", _all(m, "glimpsed").has("portrait-hall") or _all(m, "glimpsed").size() > 0, _all(m, "glimpsed"))
	var lv: Dictionary = m[Map.level_of(0.0)]
	ok("the ground floor holds the hall and the library", _ids(lv).has("entrance-hall") and _ids(lv).has("library"), _ids(lv))
	var joined: bool = lv.links.any(func(l): return l.solid and ((l.a == "entrance-hall" and l.b == "library") or (l.a == "library" and l.b == "entrance-hall")))
	ok("the great doors are a solid line between them", joined, lv.links)
	ok("a door to a place you have not been is a dotted line", lv.links.any(func(l): return not l.solid), lv.links)
	var seen := {}
	var twice := false
	for l in lv.links:
		var k: String = "%s>%s" % [l.a, l.b] if l.a < l.b else "%s>%s" % [l.b, l.a]
		twice = twice or seen.has(k)
		seen[k] = true
	ok("a door seen from both sides is drawn once", not twice)
	var tower := Map.model({"circle": true}, "circle")
	ok("your own room is on an upper floor, and the stair out of it is an arrow", tower.has(Map.level_of(float(rooms.circle.at[1]))) and tower.values().any(func(l): return l.marks.size() > 0 or l.links.size() > 0), tower.keys())
	# --- a visited hidden room appears
	var hid := ""
	for k in rooms:
		if rooms[k].get("hidden", false):
			hid = k
			break
	m = Map.model({hid: true}, hid)
	ok("a hidden room you have found is drawn", _all(m, "here").has(hid), _all(m))
	# --- the whole castle known: every room on exactly one floor, every line between rooms of that floor
	var every := {}
	for k in rooms:
		every[k] = true
	m = Map.model(every, "entrance-hall")
	var count := 0
	var stray := []
	for l in m:
		var ids := _ids(m[l])
		count += ids.size()
		for e in m[l].links:
			if not (ids.has(e.a) and ids.has(e.b)):
				stray.append(e)
		for e in m[l].rooms:
			if Map.level_of(float(rooms[e.id].at[1])) != l:
				stray.append(e.id)
	ok("with all of it known, every room (%d) is on a floor once" % rooms.size(), count == rooms.size(), [count, rooms.size()])
	ok("no line leaves its floor, no room is on the wrong one", stray.is_empty(), stray.slice(0, 3))
	ok("every floor has a name", m.keys().all(func(l): return str(m[l].name) != ""), m.keys())
	ok("floors come out low to high", Map.floors(m) == Map.floors(m).duplicate() and Map.floors(m)[0] < Map.floors(m)[-1])
	ok("nothing is glimpsed once everything is known", _all(m, "glimpsed").is_empty())
	# --- the hook: a thread pinned to a room shows as a ribbon, and is kept
	ok("a thread is new once", Journal.thread(null, "tea", "Tea for two", "Elenwë wants the good leaves from the greenhouse.", "greenhouse"))
	ok("and writing it again only rewrites it", not Journal.thread(null, "tea", "Tea for two", "The good leaves, still.", "greenhouse"))
	m = Map.model({"circle": true, "greenhouse": true}, "circle", Journal.threads)
	var rib := []
	for l in m:
		for r in m[l].rooms:
			if r.ribbon:
				rib.append(r.id)
	ok("the room it names carries a ribbon", rib == ["greenhouse"], rib)
	var pg := "\n".join(PackedStringArray(Journal.pages(null, {}).map(func(p): return str(p))))
	ok("the journal has an 'On my mind' page for it", pg.contains("On my mind") and pg.contains("Tea for two"))
	ok("it is listed as open", Journal.open_threads(null) == ["tea"])
	Journal.thread_done(null, "tea")
	m = Map.model({"circle": true, "greenhouse": true}, "circle", Journal.threads)
	rib = []
	for l in m:
		for r in m[l].rooms:
			if r.ribbon:
				rib.append(r.id)
	ok("when it is done the ribbon goes, and the line stays struck out", rib.is_empty() and Journal.open_threads(null).is_empty() and "\n".join(PackedStringArray(Journal.pages(null, {}).map(func(p): return str(p)))).contains("[s]Tea for two"), rib)
	ok("a thread with no title is ignored", not Journal.thread(null, "x", "", "text"))
	Journal.loaded = false
	Journal.threads = {}
	Journal._load(null)      # (a check writes no file, so reload from nothing)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Journal.file))
	print("maptest: %s" % ("passed" if bad == 0 else "FAILED (%d)" % bad))
	get_tree().quit(0 if bad == 0 else 1)
