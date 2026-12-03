extends "res://scripts/check_base.gd"
## The web circle room's furniture and objects, each found in the Godot room where the web room has it (FWI-76):
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --objects-test
## The web list and its places come from data/web_parity.json (the page's own sums, scripts/godot/extract_web_parity.mjs);
## both rooms use metres in the same world, so a place is compared as it stands. 0.3 m is allowed. What stood in the
## alcoves that went up into the bubble kitchen (design bible section 20 row 46) is expected where the same move puts it.

const NEAR := 0.3
## the web's wording for a thing -> what Godot calls the thing that offers it
const THINGS := {"fold the desk down": "desk", "call up the tea table": "tea", "let the lanterns down": "lamps", "draw the curtains": "shut",
	"strike a match": "stove", "read the letter": "letter", "open the journal": "journal", "sit in the window seat": "bay", "make a fresh pot of tea": "brew"}
## the web's moving parts -> Godot's ("" for the ones that are not a part there, with where they are checked instead)
const PARTS := {"desk": "desk", "ladder": "ladder", "tea": "tea", "lamps": "lamps", "sky": "sky", "shut": "shut", "bed": "", "trap": ""}

@onready var room = get_parent()

# a web place, where it should be now: carried up with its alcove if the bubble kitchen took that alcove (row 46)
func carried(at: Vector3) -> Array:
	var b: Node = room.find_children("*", "Node", true, false).filter(func(n): return n.get_script() == room.player.bubble)[0]
	var z: String = b.zone_of(at)
	return [at, ""] if z == "" else [b.zones[z].g * at, ", carried up with the %s alcove (row 46)" % z]

func _ready() -> void:
	await wait(2.0)
	known_missing = {"part: trap": "FWI-76: the web room's moving trapdoor is not a part in Godot (it leads nowhere on the web either)"}
	var web: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/web_parity.json"))
	var h = room.player.hands
	var meshes := []
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree():
			meshes.append([mi, mi.global_transform * mi.get_aabb()])
	# ---- the moving parts
	for k in web.parts:
		if k == "bed":
			ok("part: bed", room.together != null and room.together.has_method("get_into_bed"), "got into rather than rolled out, as the web room's own prompt does")
			continue
		var as_: String = PARTS.get(k, k)
		var p = room.parts.get(as_)
		var seen: bool = p != null and p.moves.any(func(m): return m.n.is_visible_in_tree())
		known("part: " + k, seen, "" if p == null else "%d moving pieces" % p.moves.size())
	# ---- the things the web room places
	for p in web.prompts:
		if p.pos == null or not THINGS.has(p.text):
			continue
		var id: String = THINGS[p.text]
		var moved := carried(Vector3(p.pos[0], p.pos[1], p.pos[2]))
		var at: Vector3 = moved[0]
		var here = null
		if room.parts.has(id):
			here = room.parts[id].pos
		elif not h.find(id).is_empty():
			here = h.find(id).pos.call()
		ok("%s is where the web room has it" % id, here != null and here.distance_to(at) <= NEAR, "expected %s%s, Godot %s%s" % [at, moved[1], here, "" if here == null else ", %.2f m apart" % here.distance_to(at)])
	# ---- every candle
	for i in web.candles.size():
		var c: Dictionary = web.candles[i]
		var moved := carried(Vector3(c.pos[0], c.pos[1], c.pos[2]))
		var at: Vector3 = moved[0]
		var best := 1e9
		var found = null
		for g in h.fire.candles:
			if g.pos.distance_to(at) < best:
				best = g.pos.distance_to(at)
				found = g
		ok("candle in the %s alcove (%d) is where the web room has it" % [c.rec, i], best <= NEAR and found.glows.size() > 0, "%.2f m; %s%s" % [best, found.id if found else "", moved[1]])
	# ---- every alcove and window recess has its furnishing
	var centre := Vector3(web.centre[0], 0, web.centre[2])
	for o in web.furniture:
		if o.id == "den":
			var d: Dictionary = room.data.den
			var den := Vector2(centre.x + d.z, centre.z - d.x)
			ok("alcove den: the bubble den is there, a step down", room.player.floor_at(den) < -0.3, [den, room.player.floor_at(den)])
			continue
		var a := PI - deg_to_rad(o.th)      # the alcove's own frame, as the web page turns it
		var out := Vector3(sin(a), 0, cos(a))
		var in_it := 0
		for m in meshes:
			var q: Vector3 = (m[1] as AABB).get_center() - centre
			var along := q.dot(out)
			if along > 2.15 and along < float(o.back) + 0.1 and absf(q.dot(Vector3(out.z, 0, -out.x))) < 1.1 and (m[1] as AABB).get_longest_axis_size() < 2.5:
				in_it += 1
		ok("alcove %s is furnished" % o.id, in_it >= 3, "%d pieces stand in it" % in_it)
	# ---- the gallery, the ladder and the seashell
	ok("the gallery is there, above the room", absf(room.player.GALLERY - web.gallery) < NEAR, [room.player.GALLERY, web.gallery])
	var shell: Dictionary = h.find("shell")
	ok("the seashell is on the turning shelf", not shell.is_empty() and h.cozy.shelf_nodes.shell.is_visible_in_tree(), shell.is_empty())
	# ---- nothing is lost: not at the world's corner, not under the floor, not hidden
	var lost := []
	for t in h.list:
		var at: Vector3 = t.pos.call()
		if not at.is_finite() or at.length() < 0.05 or at.y < -0.45 or at.y > 8.0:
			lost.append([t.id, at])
	for k in room.parts:
		var at = room.parts[k].pos
		if at != null and (at.length() < 0.05 or at.y < -0.45):
			lost.append([k, at])
	ok("no thing is at the world's corner or under the floor", lost.is_empty() and h.list.size() > 20, "%d things; %s" % [h.list.size(), lost])
	# ---- the bubble den's cushions stay out (FWI-36), and nothing offers to sit on what is not there
	var hidden: Array = room.data.get("godotHidden", [])
	ok("the bubble den's cushions stay removed", hidden.size() >= 3 and hidden.all(func(n): return room.nodes.has(n) and not room.nodes[n].is_visible_in_tree()), hidden)
	for t in h.list:
		if t.label == null or not (t.id.begins_with("den") or t.id.begins_with("tea") and t.id != "tea"):
			continue
		var at: Vector3 = t.pos.call()
		if t.id.begins_with("tea") and room.parts.tea.t < 0.95:
			continue
		if t.id in ["den0", "den1", "den2"]:      # their cushions stay out (FWI-36): the prompt promises none
			ok("seat %s offers a seat without naming a cushion" % t.id, t.label.call() == "sit down", t.label.call())
			continue
		var under := []
		for m in meshes:
			var box: AABB = m[1]
			if (m[0] as MeshInstance3D).is_visible_in_tree() and box.get_longest_axis_size() > 0.25 and box.get_longest_axis_size() < 0.8 and box.size.y < 0.3 \
					and Vector2(box.get_center().x - at.x, box.get_center().z - at.z).length() < 0.25 and absf(box.end.y - at.y) < 0.2:
				under.append(m[0].name)
		ok("seat %s has a cushion under it" % t.id, not under.is_empty(), "at %s" % at)
	done("OBJECTS")
