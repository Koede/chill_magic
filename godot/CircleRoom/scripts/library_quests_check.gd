extends Node
## --questtest: the library's quests, played through in the order the game means them (book, page, lamps), then in the
## wrong orders, and every thing in the Quiet Shelf used. Run with the library:
##   godot --headless --path . res://scenes/wings/library.tscn -- --questtest
## With a window (xvfb-run is enough) and --out=<folder> it also takes pictures along the way.

const Lib := preload("res://scripts/wing_library.gd")

var q          # library_quests.gd
var d          # discover.gd
var room
var bad := 0
var out := ""

func ok(what: String, good: bool, detail = "") -> void:
	if good:
		print("PASS ", what)
	else:
		print("FAIL ", what, "   ", detail)
		bad += 1

func _ready() -> void:
	q = get_parent()
	d = q.d
	room = q.room
	await get_tree().create_timer(1.5).timeout
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	await _play()
	print("QUESTTEST %s: %d failed" % ["FAILED" if bad > 0 else "passed", bad])
	Slot.finish(self, bad)

func entry(id: String) -> Dictionary:
	for e in d.entries:
		if e.id == "step_lq_" + id:
			return e
	return {}

func label(id: String) -> String:
	var e := entry(id)
	return "" if e.is_empty() else str(e.label.call())

func use(id: String) -> void:
	var e := entry(id)
	if not e.is_empty():
		e.act.call()

func close() -> void:
	if d.reading:
		d._close()
	if room.panel.visible:
		room.close_page()

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func photo(n: String, from: Vector3, at: Vector3) -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	var c := Camera3D.new()
	c.fov = room.data.fov
	c.near = 0.04
	c.far = 200.0
	add_child(c)
	c.global_position = from
	var dir := (at - from).normalized()
	c.look_at(at, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	c.make_current()
	room.ui.visible = false
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(960, int(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.save_jpg("%s/%s.jpg" % [out, n], 0.88)
	room.player.make_current()
	c.queue_free()
	room.ui.visible = true

func _play() -> void:
	ok("the wall was cut and the room stands", q.ok)
	if not q.ok:
		return
	ok("the room is shut: no floor behind the wall", not room.player.cell(10.4, 2.4, 1))
	ok("no lamp, book or leaf answers wrongly", label("lamp_0") != "" and label("book") != "" and label("page") != "")
	ok("nothing inside answers before the door opens", label("ledger") == "" and label("tome_0") == "" and label("note") == "")
	await photo("1-wall-closed", Vector3(7.5, 6.4, 0.9), Vector3(9.0, 6.0, 2.3))
	await photo("2-lamps", Vector3(8.25, 6.35, 0.8), Vector3(9.0, 6.1, 0.8))
	await photo("3-book", Vector3(8.3, 6.3, 3.5), Vector3(8.85, 5.75, 3.8))
	await photo("4-page-on-the-mantel", Vector3(-7.0, 2.15, 4.7), Vector3(-8.3, 2.05, 4.82))

	# the book, before and after the key
	ok("without the key, the book is only looked at", label("book") == q.q.book.label_look, label("book"))
	use("book")
	ok("looking opens a page, and nothing is unlocked", room.panel.visible and not q.has_state("book"))
	close()
	Lib.recall(self).found.append(["key", "A little brass key"])
	ok("with the key, the clasp can be opened", label("book") == q.q.book.label_unlock, label("book"))
	use("book")
	ok("the clasp opens, and the journal says so", q.has_state("book") and room.journal.any(func(l): return str(l).contains("chained")), room.journal)
	ok("then the book can be read", label("book") == q.q.book.label_read, label("book"))
	use("book")
	ok("it has four pages, the last one torn", room.panel.visible and room.pages.size() == 4 and str(room.pages[3]).contains("great fire"), room.pages.size())
	close()

	# the page
	ok("the page can be taken from the mantel", label("page") == q.q.page.label)
	use("page")
	ok("taking it shows it, and it is gone from the mantel", room.panel.visible and q.has_state("page") and label("page") == "" and not q.page_node.visible)
	close()
	ok("with the page in hand, the book offers to mend", label("book") == q.q.book.label_mend, label("book"))
	use("book")
	ok("the book is whole", q.has_state("whole") and label("book") == q.q.book.label_read)
	use("book")
	ok("a whole book has five pages, with the way in on the fourth", room.pages.size() == 5 and str(room.pages[3]).contains("founders' lamps"), room.pages.size())
	close()

	# the lamps: the carved order, then a wrong one, then the right one
	for k in [0, 1, 2]:
		q._lamp(k)
	await wait(1.4)
	ok("the carved order does not open it, and is teased", not q.door_open and str(room.toast.text).contains("Ha"), room.toast.text)
	await wait(1.5)
	ok("the lamps go out again", q.lit.is_empty() and not q.lamps[0].flame.visible and not q.judging)
	for k in [2, 1, 0]:
		q._lamp(k)
	await wait(1.4)
	ok("another wrong order does not open it", not q.door_open and str(room.toast.text).contains("embarrassed"), room.toast.text)
	await wait(1.5)
	q._lamp(1)
	ok("a lit lamp can be snuffed to begin again", label("lamp_1") == q.q.lamps.label_snuff)
	use("lamp_1")
	ok("snuffing puts out all of them", q.lit.is_empty())
	await photo("5-one-lamp-lit", Vector3(8.25, 6.35, 0.8), Vector3(9.0, 6.1, 0.8))
	q._lamp(1)
	q._lamp(0)
	q._lamp(2)
	await photo("6-three-lamps-lit", Vector3(8.25, 6.35, 0.8), Vector3(9.0, 6.1, 0.8))
	await wait(1.4)
	await wait(1.6)     # the three notes, then the latch
	await photo("7-door-opening", Vector3(7.7, 6.4, 1.6), Vector3(9.4, 6.0, 2.4))
	await wait(2.6)
	ok("I.M., A.W., C.S. opens the bookcase", q.door_open and q.has_state("door"))
	ok("the Quiet Shelf's floor is there to walk on", room.player.cell(10.4, 2.4, 1) and room.player.cell(8.8, 2.3, 1), [room.player.cell(10.4, 2.4, 1), room.player.cell(8.8, 2.3, 1)])
	ok("lamps and the book are left as they are", label("lamp_0") == "")

	# walk in through the door
	room.player.pos = Vector2(8.4, 2.3)
	room.player.level = 1
	var steps := 0
	while room.player.pos.x < 10.8 and steps < 200:
		room.player.walk_to(room.player.pos + Vector2(0.05, 0.0))
		steps += 1
	ok("you can walk through the door and into the room", room.player.pos.x > 10.5, room.player.pos)
	var out_of_wall := Vector2(8.4, 4.0)
	room.player.pos = out_of_wall
	steps = 0
	while steps < 40:
		room.player.walk_to(room.player.pos + Vector2(0.05, 0.0))
		steps += 1
	ok("but not through the bookcase beside it", room.player.pos.x < 8.7, room.player.pos)
	room.player.pos = Vector2(9.6, 2.3)
	await wait(0.3)
	ok("arriving is remembered with a line", q.entered)
	await photo("8-door-open-from-gallery", Vector3(7.9, 6.45, 2.3), Vector3(10.2, 5.8, 2.4))
	await photo("9-inside-from-door", Vector3(9.35, 6.4, 2.3), Vector3(11.4, 5.7, 2.5))
	await photo("10-inside-south", Vector3(9.5, 6.3, 3.3), Vector3(10.7, 5.7, 1.3))
	await photo("11-inside-north", Vector3(11.3, 6.3, 1.5), Vector3(10.0, 5.6, 3.5))
	await photo("12-lectern-and-chair", Vector3(10.6, 6.3, 1.7), Vector3(10.9, 5.4, 3.0))

	# everything inside
	for e in d.entries:
		if not str(e.id).begins_with("step_lq_"):
			continue
		var id := str(e.id).trim_prefix("step_lq_")
		if id.begins_with("lamp_") or id in ["book", "page"]:
			continue
		var l := str(e.label.call())
		ok("%s answers now" % id, l != "", l)
		if id == "ledger":
			continue
		e.act.call()
		await wait(0.1)
		ok("%s opens something to read or says something" % id, room.panel.visible or str(room.toast.text) != "", id)
		close()
	ok("the readers' book first lets you read", label("ledger") == q.q.room.ledger.label)
	use("ledger")
	ok("reading it shows three pages", room.panel.visible and room.pages.size() == 3, room.pages.size())
	close()
	ok("then it asks to be signed", label("ledger") == q.q.room.ledger.label_sign, label("ledger"))
	var before: int = d.memory.keepsakes.size()
	use("ledger")
	ok("signing gives a reader's card for the curio shelf", d.memory.keepsakes.size() == before + 1 and d.memory.keepsakes[-1].name == "reader's card" and q.has_state("sign"))
	ok("afterwards it only reads", label("ledger") == q.q.room.ledger.label)
	await photo("13-after-signing", Vector3(10.0, 6.3, 2.6), Vector3(10.15, 5.5, 3.4))
	for k in ["book", "page", "whole", "door", "sign"]:
		ok("kept: " + k, q.has_state(k))
	ok("the journal has the library's quest lines", room.journal.size() >= 5, room.journal)
