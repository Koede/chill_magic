extends "res://scripts/things_check.gd"
## Every prompt of the web circle room, found in the Godot room (FWI-77), and what you see when it shows (FWI-110):
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --interact-test
## The prompts are read out of the web page (data/web_parity.json). For each, the room is set as it must be, you look at
## the thing, and the line on screen must be the web's own words; what you are asked to press for must be in front of the
## camera, on screen, with nothing solid in the way and something there to see. The furniture is worked with E there and
## back. What the other checks already play through (seats, matches, tea: --thingstest; the bed: --bedtest) is not replayed.

var meter                      # clip_meter.gd: the room's real triangles, for what stands between your eyes and a thing
var judged := {}
## prompts where the thing pointed at is a place, not an object: a way through, or your own seat
const NO_OBJECT := ["get up"]

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	h = me.hands
	var t = room.together
	t.tidy()
	t.ambient = false
	t.hello_in = {"elenwe": 1e9, "juniper": 1e9}
	h.hint_next = 1e9
	meter = load("res://scripts/clip_meter.gd").new()
	add_child(meter)
	meter.setup(room)
	meter.set_process(false)
	known_missing = {
		"prompt: roll the ladder out and climb up": "FWI-77 wording differs: Godot says \"roll the ladder out\"",
		"prompt: roll the ladder back": "FWI-77 differs: a rolled-out ladder here only offers the climb",
		"prompt: climb the ladder to the gallery": "FWI-77 wording differs: Godot says \"climb the ladder\"",
		"prompt: climb down the ladder": "FWI-77 wording differs: Godot says \"climb down\"",
		"prompt: turn to them": "FWI-77 wording differs: in bed Godot says \"be with them\"",
		"prompt: spin the bottle": "FWI-77 differs: Godot offers it as a row of her menu, not as a thing to look at",
	}
	var on_purpose := {
		"go out through the blue door to the library balcony": "the blue door opens by itself into the tower hallway (design bible section 20, row 59)",
		"roll the bed out": "the web page never shows it either: its label is always \"get into bed\"",
		"fold the bedside tray away": "the web page's tray never swings up in play (README, not ported)",
		"swing the bedside tray up": "the web page's tray never swings up in play (README, not ported)",
		"put it down": "Godot writes it on the page itself, checked below",
	}

	var P: Dictionary = room.parts
	var cozy = h.cozy
	var nook = h.nook
	var fire = h.fire
	# ---- the furniture: both its lines, E there and back
	var pairs := {"desk": ["fold the desk down", "fold the desk up"], "tea": ["call up the tea table", "send the tea table down"], "lamps": ["let the lanterns down", "haul the lanterns up"],
		"sky": ["wind the roof open and let the sky in", "wind the roof shut"], "shut": ["draw the curtains", "open the curtains"]}
	for k in pairs:
		set_part(k, false)
		await frames(3)
		for turn in [[false, 0], [true, 1], [false, 0]]:
			var want: String = pairs[k][turn[1]]
			var got: bool = await find_prompt(k, P[k].pos, want)
			judge(want, got, k)
			if got:
				await tap(KEY_E)
				await wait(3.2)
				ok("E on \"%s\" works the %s" % [want, k], P[k].on != turn[0], [P[k].on, P[k].t])
		set_part(k, false)
	# ---- matches and the stove
	fire.match_left = 0.0
	judge("strike a match", await find_prompt("stove", fire.STOVE, "strike a match"), "stove")
	var sill: Dictionary = fire.candles.filter(func(x): return x.id == "sill")[0]
	fire.match_left = 30.0
	judge("light the stove", await find_prompt("stove", fire.STOVE, "light the stove"), "stove")
	fire.match_left = 30.0
	judge("touch the flame to the wick", await find_prompt("candle_sill", sill.pos, "touch the flame to the wick"), "candle_sill")
	fire.match_left = 0.0
	# ---- the bench, the turning shelf and the seashell
	set_toggle(cozy.bench, true)
	await frames(3)
	await by_id("sit on the bench", "bench_sit")
	if me.target == "bench_sit":
		await tap(KEY_E)
		await wait(1.5)
		judge("get up", me.hint.text.contains("get up"), "")
		await tap(KEY_E)
		await wait(1.5)
	set_toggle(cozy.box, false)
	await frames(3)
	await by_id("turn the shelf round", "box_part")
	set_toggle(cozy.box, true)
	await frames(3)
	await by_id("turn the shelf back", "box_part")
	await by_id("wind the music box", "musicbox")
	await by_id("open the seashell", "shell")
	set_toggle(cozy.bench, false)
	set_toggle(cozy.box, false)
	# ---- the desk's two things
	set_part("desk", true)
	await frames(3)
	await by_id("read the letter", "letter")
	if me.target == "letter":
		await tap(KEY_E)
		await frames(5)
		ok("an open page says how to put it down", h.reading == "letter" and h.page.visible and h.page_text.text.contains("puts it down"), h.page_text.text.right(40))
		await tap(KEY_E)
		await frames(5)
		ok("E puts the page down", h.reading == "" and not h.page.visible)
	await by_id("open the journal", "journal")
	# Elenwë is at the desk, and she comes before the stool (the web page weighs it the same way): she is moved aside for it
	var hers: Node3D = room.nodes[room.data.people.filter(func(p): return p.name == "elenwe")[0].node]
	var stood := hers.global_position
	hers.global_position = stood + Vector3(50, 0, 0)
	await by_id("sit on the stool", "stool")
	hers.global_position = stood
	# ---- the tea table: its cushion and the five steps
	set_part("tea", true)
	await frames(3)
	await by_id("sit down on the cushion", "tea_cushion")
	var steps := ["make a fresh pot of tea", "pour hot water into the pot", "add a pinch of leaves", "the tea is steeping…", "pour the tea", "take a sip"]
	for i in steps.size():
		cozy.brew = i
		cozy.steep = 1e9
		await by_id(steps[i], "brew")
	cozy.brew = 0
	await by_id("sit in the window seat", "bay")
	await by_id("rinse your hands in the basin", "wash")
	cozy.towel_step = 1
	await by_id("dry your hands on the towel", "wash")
	# ---- the bed, the two of them and the gifts
	t.memory.flags.pin = true      # the hairpin lies on the pillow and, looked at squarely, comes first
	judge("get into bed", await find_prompt("bed", Vector3(-1.9, 0.7, 1.2), "get into bed"), "bed")
	t.memory.flags.erase("pin")
	for who in room.NAMES:
		judge("talk to ", await find_prompt(who, t.eyes_of(who), "talk to " + room.NAMES[who]), who, "talk to " + who)
	for item in t.things():
		judge(item.label, await find_prompt(item.id, item.pos, item.label), item.id)
	# ---- the gallery and its pocket room
	set_part("ladder", true)
	me.up = true
	nook.open = false
	await frames(3)
	await by_id("tip the green book", "green_book")
	nook.open = true
	nook.swing = 1.0
	await frames(3)
	await by_id("push the green book back", "green_book")
	await by_id("step through", "step_through")
	nook.step_through()
	await wait(2.0)
	me.up = false
	await frames(3)
	for pair in [["go back out to the gallery", "step_back"], ["read the folded note", "nook_note"], ["open the little tin", "nook_tin"], ["wind the music box", "nook_box"], ["sit in the reading chair", "nook_chair"]]:
		await by_id(pair[0], pair[1])
	nook.tin = true
	await by_id("close the tin", "nook_tin")
	nook.tin = false
	# ---- the ladder, bed and bottle lines that differ: what Godot says in their place
	nook.step_back()
	await wait(2.0)
	var said := {}
	me.up = false
	set_part("ladder", false)
	await frames(3)
	said["roll the ladder out and climb up"] = me.words("ladder")
	set_part("ladder", true)
	await frames(3)
	said["climb the ladder to the gallery"] = me.words("ladder")
	said["roll the ladder back"] = me.words("ladder")
	me.up = true
	said["climb down the ladder"] = me.words("ladder")
	me.up = false
	said["climb up through the hatch to the attic"] = h.find("attic_hatch").label.call() if not h.find("attic_hatch").is_empty() else ""      # the closet's hatch (closet_dress.gd)
	said["turn to them"] = "be with them"
	said["spin the bottle"] = ""
	for want in said:
		known("prompt: " + want, said[want] == want, "Godot: \"%s\"" % said[want])
		judged[want] = true
	# ---- no prompt of the web page is left unjudged
	var web: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/web_parity.json")).prompts
	for p in web:
		if on_purpose.has(p.text):
			skip("prompt: " + p.text, "differs on purpose: " + on_purpose[p.text])
		elif not judged.has(p.text):
			ok("prompt: " + p.text, false, "the web page can show it (line %d) and this check never judged it" % p.line)
	done("INTERACT")

func set_part(k: String, on: bool) -> void:
	var p: Dictionary = room.parts[k]
	p.on = on
	p.t = 1.0 if on else 0.0
	room._pose(p)

func set_toggle(d: Dictionary, on: bool) -> void:
	d.on = on
	d.t = 1.0 if on else 0.0

func by_id(want: String, id: String) -> void:
	var thing: Dictionary = h.find(id)
	if thing.is_empty():
		judge(want, false, id)
		return
	judge(want, await find_prompt(id, thing.pos.call(), want), id)

# look at `at` from wherever round it a player could stand, until the walker offers `id` with these words; a place
# that also has a clear view of it is preferred, and you are left at one that only shows the line if there is no such
func find_prompt(id: String, at: Vector3, want: String) -> bool:
	var q := Vector2(at.x, at.z)
	var spots := [near(at, 0.9), near(at, 0.7), near(at, 1.2), near(at, 0.5)]
	for far in [0.8, 0.55, 1.1, 0.35]:
		for k in 8:
			spots.append(q + Vector2.from_angle(k * TAU / 8.0) * float(far))
	var n := 0
	var offered = null
	for spot in spots:
		if n > 0 and not me.clear_at(spot):
			continue
		n += 1
		var target: Vector3 = h.find(id).pos.call() if not h.find(id).is_empty() else at
		await aim(spot, target)
		if me.target == id and me.words(id) == want and me.hint.text.contains(want):
			offered = spot
			var eye: Vector3 = me.global_position
			var far := eye.distance_to(target)
			if far <= 0.4 or between(eye, eye.lerp(target, (far - 0.35) / far)) == "":
				return true
	if offered == null:
		return false
	await aim(offered, h.find(id).pos.call() if not h.find(id).is_empty() else at)
	return true

func judge(want: String, got: bool, id: String, name_ := "") -> void:
	judged[want] = true
	var what := "prompt: " + (name_ if name_ != "" else want)
	known(what, got, "" if got else "looking at %s offers \"%s\"" % [id, me.hint.text])
	if got and id != "" and not want in NO_OBJECT:
		seen_there(what, h.find(id).pos.call() if not h.find(id).is_empty() else _point(id))

func _point(id: String) -> Vector3:
	if room.parts.has(id):
		return room.parts[id].pos
	if id == "bed":
		return Vector3(-1.9, 0.7, 1.2)
	if room.NAMES.has(id):
		return room.together.eyes_of(id)
	for item in room.together.things():
		if item.id == id:
			return item.pos
	return me.ladder_point()

# what the line is about reads on screen: in front of you and inside the picture, not behind something, and something is there
func seen_there(what: String, at: Vector3) -> void:
	var screen: Rect2 = me.get_viewport().get_visible_rect()
	var inside: bool = not me.is_position_behind(at) and screen.has_point(me.unproject_position(at))
	ok(what + ": the thing is in the picture", inside, [at, me.unproject_position(at), screen.size])
	var eye: Vector3 = me.global_position
	var far := eye.distance_to(at)
	# short of the thing itself, which may well be all round the point
	var hid := between(eye, eye.lerp(at, (far - 0.35) / far)) if far > 0.4 else ""
	ok(what + ": nothing solid stands between you and it", hid == "", [hid, eye, at])
	var there := 0
	for piece in meter.pieces:
		var mi: MeshInstance3D = piece.m
		if is_instance_valid(mi) and mi.is_visible_in_tree() and (mi.global_transform * piece.box).grow(0.2).has_point(at):
			there += 1
	ok(what + ": something is there to see", there > 0, at)

# the first solid piece the line from a to b goes through, with how far short of the thing ("" for none)
func between(a: Vector3, b: Vector3) -> String:
	for piece in meter.pieces:
		var mi: MeshInstance3D = piece.m
		if not is_instance_valid(mi) or not mi.is_visible_in_tree():
			continue
		var xf := mi.global_transform
		if not (xf * piece.box).grow(0.005).intersects_segment(a, b):
			continue
		var tri: TriangleMesh = meter._tri(piece)
		if tri != null and absf(xf.basis.determinant()) > 1e-12:
			var inv := xf.affine_inverse()
			var got := tri.intersect_segment(inv * a, inv * b)
			if not got.is_empty():
				return "%s, %.2f m short of it, %s" % [piece.name, (xf * (got.position as Vector3)).distance_to(b) + 0.35, (xf * piece.box).size]
	return ""
