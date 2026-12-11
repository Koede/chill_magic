extends SceneTree
## The desk journal (journal.gd): it fills as you find things, in your own voice, by room, dated from the castle clock, and
## what is not found stays blank. Headless, no window:
##   godot --headless --path . -s res://scripts/journal_check.gd -- --journaltest
const Journal := preload("res://scripts/journal.gd")

var bad := 0

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + ("" if good else "  " + str(about)))
	if not good:
		bad += 1

func _init() -> void:
	_go()

func _text(pages: Array) -> String:
	return "\n".join(PackedStringArray(pages.map(func(p): return str(p))))

func _go() -> void:
	await process_frame
	Journal.file = "user://journal_check.json"      # a file of its own: your real journal is never touched
	Journal.reset()
	var all = JSON.parse_string(FileAccess.get_file_as_string(Journal.DATA)).rooms
	# --- every discovery that should leave a line does, and in the first person
	var empty := []
	var cold := []
	var counted := {}
	for room in all:
		for it in all[room]:
			var k: String = it.kind
			if k in ["magic", "curio", "tale", "charm", "tarot", "secret"]:
				counted[k] = int(counted.get(k, 0)) + 1
				var line := Journal.voice(it, room)
				if line == "":
					empty.append(it.id)
				elif line.begins_with("In the ") or line.begins_with("In your ") or line.contains(" in the tower room"):
					cold.append([it.id, line])
	ok("every thing to find has a line of its own", empty.is_empty(), empty.slice(0, 5))
	ok("and none reads like a catalogue (\"In the tower room: ...\")", cold.is_empty(), cold.slice(0, 5))
	ok("the data has things of every kind to find", counted.size() >= 5, counted)
	# --- a voice of the data's own wins
	ok("a line the data writes itself wins", Journal.voice({"id": "x", "kind": "curio", "name": "a pebble", "voice": "A pebble, warm from my pocket."}, "library") == "A pebble, warm from my pocket.")
	# --- nothing found: a blank book, and a room you have not been in is not in it
	var none := Journal.pages(null, {})
	ok("a new journal is a title page only", none.size() == 1 and str(none[0]).contains("My journal"), none.size())
	# --- one find: it is written, dated, in its room, once
	var tea := {"id": "magic_circle_teacup", "kind": "magic", "name": "a teacup that fills itself", "journal": "In the tower room: a teacup that fills itself."}
	ok("a find is written down", Journal.add(null, "circle", tea.id, Journal.voice(tea, "circle"), "magic"))
	ok("and only once", not Journal.add(null, "circle", tea.id, "again", "magic") and Journal.entries.size() == 1)
	var e: Dictionary = Journal.entries[0]
	ok("it is dated from the castle clock", e.has("day") and e.has("hour") and Journal.when(e).begins_with("day "), Journal.when(e))
	var p := Journal.pages(null, {})
	var text := _text(p)
	ok("the page for that room has it, under the room's name", p.size() == 2 and text.contains("teacup") and text.contains("My own room"), text.left(200))
	ok("and it is in your voice, not the catalogue's", not text.contains("In the tower room"), text.left(200))
	# --- what is not found stays blank, and is not named
	var leak := []
	for it in all.get("circle", []):
		if it.id != tea.id and it.kind in ["secret", "magic", "curio", "tale"]:
			for key in ["title", "name"]:
				var t: String = str(it.get(key, ""))
				if t.length() > 6 and text.contains(t):
					leak.append(t)
	ok("nothing unfound is named", leak.is_empty(), leak.slice(0, 4))
	ok("it shows empty lines for the rest", text.contains("· · · ·"), "")
	ok("a room you have not been in has no page", not text.contains("The Library") and not text.contains("The Observatory"))
	# --- places: the first time in a room opens its page, once
	Journal.place(null, "library", "The Library")
	Journal.place(null, "library", "The Library")
	var lib: Array = Journal.entries.filter(func(x): return x.room == "library")
	ok("a new place gets one line", lib.size() == 1 and lib[0].text.contains("the Library"), lib)
	ok("and a page", _text(Journal.pages(null, {})).contains("The Library"))
	# --- many finds fill many pages, in the order of the castle; no page is crowded
	for i in 8:
		Journal.add(null, "library", "lib_%d" % i, "A thing I found in the stacks, number %d." % i, "curio")
	var many := Journal.pages(null, {})
	var worst := 0
	for pg in many:
		worst = maxi(worst, str(pg).count("•"))
	ok("a page never holds more than %d entries" % Journal.PER_PAGE, worst <= Journal.PER_PAGE, worst)
	var at := {}
	Journal.pages(null, {}, at)
	ok("the book says where each room's pages start, and my own room comes first", at.has("circle") and at.has("library") and at.circle < at.library, at)
	# --- fewer things in the world (the thinned discoveries): the blanks follow the data, nothing breaks
	var keep: Array = []
	for it in all.get("library", []):
		if keep.size() < 2 and it.kind in ["secret", "magic", "curio", "tale"]:
			keep.append(it)
	Journal._world = {"library": keep}
	var few := _text(Journal.pages(null, {}))
	ok("with a room cut down to %d things, no more than that many blank lines show" % keep.size(), few.count("· · · ·") <= keep.size() + Journal.MAX_BLANK * 2, few.count("· · · ·"))
	Journal._world = {}
	# --- older saves: what discover.gd already knew is written in, dated "some time ago"
	Journal.reset()
	var sample: Dictionary = {}
	for it in all.get("library", []):
		if it.kind in Journal.KINDS:      # any kind the journal keeps (the thinned library has no curios left)
			sample[it.id] = true
			break
	Journal.backfill(null, sample)
	ok("what you found before the journal was kept is written in", Journal.entries.size() == 1 and Journal.when(Journal.entries[0]) == "some time ago", Journal.entries)
	# --- kept on disk, and read back
	Journal.add(null, "circle", "k1", "Kept.", "curio")
	var before := Journal.entries.size()
	Journal.loaded = false
	Journal.entries = []
	Journal.visited = {}
	Journal._load(null)
	ok("it is kept in a file and read back", Journal.entries.size() == before and Journal.visited.has("circle"), [before, Journal.entries.size()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Journal.file))
	print("journaltest: %s" % ("passed" if bad == 0 else "FAILED (%d)" % bad))
	quit(0 if bad == 0 else 1)
