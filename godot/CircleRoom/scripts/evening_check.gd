extends Node
## Plays one evening ritual through and photographs it (scripts/evening.gd):
##   godot --path . -- --eveningtest --ritual=story|tea|balcony|bath|afterbath [--book=lantern]
## Menus are answered for you (the first answer, or "more" once in a story); the tea game and the balcony's sky are
## played by the ritual itself (autoplay). Pictures go to shots/evening/<ritual>/.

var s
var t
var ritual := "story"
var book := "lantern"
var bad := 0
var n := 0
var filming := false
var answered := 0.0
var more_once := true

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + "evening " + ritual + ": " + what + "  " + str(note))
	Slot.result(self, "evening " + ritual + ": " + what, good)
	if not good:
		bad += 1

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func film(every := 0.5) -> void:
	filming = true
	while filming and is_inside_tree():
		await RenderingServer.frame_post_draw
		DebugFilm.photo(get_viewport(), "res://shots/evening/%s/%03d.jpg" % [ritual, n])
		n += 1
		await wait(every)

func _process(dt: float) -> void:
	if t == null:
		return
	answered -= dt
	if t.menu_open and answered <= 0.0:
		answered = 1.2
		var ids: Array = t.menu_items.map(func(i): return str(i[1]))
		if ids.has(book) and ritual == "story":
			t.chosen.emit(book)
		elif ids.has("more") and more_once:
			more_once = false
			t.chosen.emit("more")
		elif ids.has("quiet"):
			t.chosen.emit("quiet")
		else:
			t.chosen.emit(t.menu_items[0][1])

func _ready() -> void:
	s = get_parent()
	for a in Slot.args(self):
		if a.begins_with("--ritual="):
			ritual = a.trim_prefix("--ritual=")
		if a.begins_with("--book="):
			book = a.trim_prefix("--book=")
	DirAccess.make_dir_recursive_absolute("res://shots/evening/" + ritual)
	await wait(2.0)
	t = s.together
	t.autoplay = true
	film()
	var done := {"yes": false}
	var run := func():
		if ritual == "afterbath":      # coming back up from bath night: into bed, then a menu of its own
			await t._after_bath()
			done.yes = true
			return
		t._begin()
		match ritual:
			"story":
				await t.bedtime_story()
			"tea":
				await t.brew_with_juniper()
			"balcony":
				await t.balcony_night()
			"bath":
				await t.bath_night()
		for g in ["elenwe", "juniper"]:
			if t.folk.figures[g].mode.begins_with("scene") and t.folk.figures[g].mode != "scene_lie":
				t.folk.scene_release(g)
		t._end()
		done.yes = true
	run.call()
	var clock := 0.0
	while not done.yes and clock < 400.0:
		await wait(0.5)
		clock += 0.5
	ok("plays through", done.yes, "%.0f s" % clock)
	match ritual:
		"story":
			ok("a bookmark is kept", int(t.memory.flags.evening.marks.get(book, 0)) >= 1, t.memory.flags.evening.marks)
			ok("you are in bed with them", t.in_bed)
		"tea":
			ok("a cup was graded", t.memory.flags.evening.teaBest.size() > 0, t.memory.flags.evening.teaBest)
			ok("the kettle is put away", not t.kettle.visible)
		"afterbath":
			ok("you are in bed with them", t.in_bed and t.folk.figures.elenwe.mode == "scene_lie" and t.folk.figures.juniper.mode == "scene_lie")
			ok("the moment is over", not t.busy)
		"balcony":
			ok("every constellation found", t.balcony.cons.all(func(c): return c.found))
			ok("the balcony is put away", not t.balcony.visible)
			ok("the room's ambience is back", AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Ambience")) > -20.0)
	await wait(1.0)
	filming = false
	print("EVENING CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
