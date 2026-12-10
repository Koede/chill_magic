extends "res://scripts/check.gd"
const Subtitles := preload("res://scripts/subtitles.gd")
## A self-check of the room's other things, with simulated key presses: godot --path . -- --thingstest
## Matches, candles, stove and kettle, the desk's pages, the bench, the turning shelf and seashell, every seat, tea,
## the wash stand, the gallery's pocket room and the den. Pictures go to shots/things_*.png.

var h
var due := -1.0      # when the clock should reach this frame, in ms; below 0 the check runs flat out

# The mixer runs on the clock, and a check flat out at over ten times that: the matches, cloth and cups of two minutes'
# play then sound at once, some thirty-five players together, and the loudness judged at the end is one no player could
# hear. So this check holds each frame until the clock has caught up with the game (it takes as long as the play does).
func _process(dt: float) -> void:
	if due >= 0.0:
		due = maxf(due + dt * 1000.0, Time.get_ticks_msec())
		while Time.get_ticks_msec() < due:
			OS.delay_msec(4)
	super(dt)

func snap(n: String) -> void:
	await shot("things_" + n)

# stand at `from`, then look straight at `at`
func aim(from: Vector2, at: Vector3) -> void:
	me.pos = from
	me.floor_y = me.GALLERY if me.up else (0.0 if h.nook.inside else me.floor_at(from))
	me.position = Vector3(from.x, me.EYE + me.floor_y, from.y)
	await frames(3)
	var d: Vector3 = at - me.position
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(3)

func prompt(id: String, words := "") -> void:
	ok("prompt " + id, me.target == id and (words == "" or me.words(id) == words), [me.target, me.words(me.target) if me.target != "" else "", me.pos])

# a spot `far` from a thing, toward the middle of the tower
func near(p: Vector3, far := 0.8) -> Vector2:
	var q := Vector2(p.x, p.z)
	var middle := Vector2(1.36, 1.2)
	var B = me.bubble
	if B != null and q.distance_to(B.flat2(B.mid())) < B.R2 + 1.6 and q.distance_to(middle) > B.RAD + 0.3:
		middle = B.flat2(B.mid())      # in the kitchen, up the stair
	return q + (middle - q).normalized() * far

# look at it from `from`, or failing that from any clear spot round it, as a player would step about
func find_spot(id: String, from: Vector2) -> bool:
	var p: Vector3 = h.find(id).pos.call()
	await aim(from, p)
	for far in [0.75, 0.5, 1.0, 0.3]:
		for k in 8:
			if me.target == id:
				return true
			var spot: Vector2 = Vector2(p.x, p.z) + Vector2.from_angle(k * TAU / 8.0) * float(far)
			if me.clear_at(spot):
				await aim(spot, p)
	return me.target == id

# E only when the right line shows, so a miss never sets off something else
func use_thing(id: String, from: Vector2, words := "") -> void:
	await find_spot(id, from)
	prompt(id, words)
	if me.target == id:
		await tap(KEY_E)

# ---- the parked ladder (FWI-206, FWI-273), her sword (FWI-207), the closet's glass (FWI-198), the prompts' card (FWI-125)
func _fixtures() -> void:
	var middle := Vector2(1.36, 1.2)
	var ladder: Dictionary = room.parts.ladder
	var bearing := func() -> float:
		var d: Vector3 = me.ladder_point()
		return rad_to_deg(atan2(d.x - middle.x, middle.y - d.z))
	ladder.on = false
	me.rolled = false
	await wait(3.0)
	ok("the ladder waits parked by the den", absf(bearing.call() - room.LADDER_PARK) < 0.5, bearing.call())
	var inside := Vector2(me.ladder_point().x, me.ladder_point().z)
	ok("you cannot put your eyes inside it", me.collide(inside).distance_to(inside) > me.BODY, [inside, me.collide(inside)])
	await aim(middle, me.ladder_point())
	prompt("ladder", "roll the ladder out")
	Settings.values.cozy_mode = true      # cozy mode: no keys on the prompt, a softer card
	Subtitles.say_prompt(me.hint, "E   light the stove      F   ask her over")
	ok("cozy prompt has no keys", me.hint.text == "·  light the stove  ·" and me.hint.modulate.a < 0.9, me.hint.text)
	Settings.values.cozy_mode = false
	Subtitles.say_prompt(me.hint, "E   light the stove")
	ok("normal prompt keeps its keys", me.hint.text == "E   light the stove" and me.hint.modulate.a == 1.0, me.hint.text)
	ok("the prompt sits on its card", me.hint.visible and me.hint.get_theme_stylebox("normal") is StyleBoxFlat and me.hint.get_theme_stylebox("normal").bg_color.a > 0.5, me.hint.text)
	await tap(KEY_E)
	await wait(3.0)
	ok("E rolls it out", ladder.on and absf(bearing.call() - room.LADDER_OUT) < 0.5, [ladder.on, bearing.call()])
	inside = Vector2(me.ladder_point().x, me.ladder_point().z)
	ok("and it is solid there too", me.collide(inside).distance_to(inside) > me.BODY, [inside, me.collide(inside)])
	await aim(middle, me.ladder_point())
	await tap(KEY_E)
	await wait(2.0)
	await wait(8.0)
	ok("up on the gallery it waits for you", me.up and ladder.on, [me.up, ladder.on])
	await aim(Vector2(me.ladder_point().x, me.ladder_point().z), Vector3(middle.x, 3.2, middle.y))
	await tap(KEY_E)
	await wait(5.0)
	ok("once you are down it rolls back", not me.up and not ladder.on, [me.up, ladder.on])
	await aim(middle, me.ladder_point())
	await tap(KEY_E)
	await wait(1.0)
	me.pos = Vector2(-0.4, 1.6)
	me.floor_y = me.floor_at(me.pos)
	# the walker's step is capped per frame (DebugFilm.max_step), so on a slow, shared machine 8 game seconds take longer
	# than 11 real ones: wait until it has gone back, for up to a minute
	var waited := 0.0
	while ladder.on and waited < 60.0:
		await wait(1.0)
		waited += 1.0
	ok("rolled out and left, it takes itself back", not ladder.on, [ladder.on, me.pos])
	await use_thing("sword", Vector2(0.7, 0.5), "look at her sword")
	await wait(0.3)
	ok("her sword can be read", room.speech.text == h.SWORD_LINE, room.speech.text)
	var cozy = h.cozy
	var z: Vector3 = cozy.glass.global_position
	await aim(Vector2(z.x, z.z + 1.1), z)
	await wait(0.5)
	ok("the closet's glass shows you standing before it", cozy.glass.visible and cozy.reflected.visible and cozy.glass_drawn >= 3, [cozy.glass.visible, cozy.reflected.visible, me.pos])
	me.pos = middle
	await wait(0.5)
	ok("and nobody there once you leave", not cozy.reflected.visible or me.position.distance_to(z) < 2.6, me.position.distance_to(z))

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	if not Slot.grid(self):      # four copies share one mixer, and their loudness is not judged
		due = 0.0
	await wait(2.0)
	h = me.hands
	var fire = h.fire
	var cozy = h.cozy
	var nook = h.nook
	h.hint_next = 1e9
	# ---- matches, candles, stove
	var lit: Array = fire.candles.filter(func(c): return c.level > 0.5).map(func(c): return c.id)
	ok("the room starts with four candles lit", lit == ["win", "little", "books", "closet"], lit)
	ok("every candle has its flame and lamp", fire.candles.all(func(c): return c.glows.size() == 2 and c.lamp != null), fire.candles.map(func(c): return c.glows.size()))
	ok("the stove starts cold", fire.level == 0.0 and not fire.flames.is_empty() and not fire.flames[0].visible and fire.fire_lamp != null, [fire.flames.size(), fire.embers.size()])
	var stove_light: OmniLight3D = fire.fire_lamp[0]
	var cold := stove_light.light_energy
	await aim(near(fire.STOVE, 1.05), fire.STOVE + Vector3(0, -0.05, 0))
	await snap("stove_cold")
	prompt("stove", "strike a match")
	await tap(KEY_E)
	ok("a match is struck", fire.match_left > 8.0 and fire.match_node.visible and h.last_sound == "match_strike.ogg")
	ok("the prompt offers the flame", me.words("stove") == "light the stove", me.words("stove"))
	await snap("match")
	await tap(KEY_E)
	await wait(7.0)
	ok("the stove catches", fire.level > 0.85 and fire.flames[0].visible and stove_light.light_energy > cold * 5.0, [fire.level, cold, stove_light.light_energy])
	ok("the fire is heard", fire.fire_sound != null and fire.fire_sound.playing and not fire.fire_sound.stream_paused)
	await aim(near(fire.STOVE, 1.05), fire.STOVE + Vector3(0, -0.05, 0))
	ok("nothing more to light there", me.target != "stove", me.target)
	await snap("stove_lit")
	fire.boil = 0.93
	fire.wren_next = 0.0
	await wait(2.2)
	ok("the kettle whistles and steams", fire.sang and h.last_sound == "kettle_boil_whistle.ogg" and fire.kettle.size() > 0 and fire.kettle[0].emitting, fire.kettle.size())
	ok("a steam wren rises", fire.wren.visible, fire.wren.position)
	await aim(near(fire.STOVE, 1.0), fire.wren.position)
	await snap("wren")
	for id in ["sill", "bed", "desk"]:
		var c: Dictionary = fire.candles.filter(func(x): return x.id == id)[0]
		fire.match_left = 0.0
		var from := near(c.pos, 0.7)
		if id == "bed":
			from = Vector2(-1.9, 0.4)
		await find_spot("candle_" + id, from)
		prompt("candle_" + id, "strike a match")
		await snap("candle_%s_out" % id)
		if me.target == "candle_" + id:
			await tap(KEY_E)
			await tap(KEY_E)
		await wait(3.5)
		ok("candle %s catches" % id, c.level > 0.85 and c.glows[0].visible and c.lamp[0][0].light_energy > 0.05, [c.level, c.lamp[0][0].light_energy, c.pos, h.find("candle_" + id).pos.call(), from])
		await snap("candle_%s_lit" % id)
	await wait(6.0)
	ok("the match burns out", fire.match_left <= 0.0 and not fire.match_node.visible)
	# ---- the desk's pages
	await use_thing("letter", Vector2(1.55, -0.2), "read the letter")
	ok("the letter is open", h.reading == "letter" and h.page.visible)
	await snap("letter")
	var was: Vector2 = me.pos
	press(KEY_W, true)
	await wait(0.4)
	press(KEY_W, false)
	ok("you stand still while reading", me.pos.distance_to(was) < 0.01)
	await tap(KEY_E)
	ok("E puts it down", h.reading == "" and not h.page.visible)
	await use_thing("journal", Vector2(1.45, -0.55), "open the journal")
	ok("the journal is open", h.reading in ["journal", "discover"] and h.page.visible, h.reading)      # a book of pages now (journal.gd)
	ok("its first page is the title page, then your rooms", h.page_text.text.contains("My journal"), h.page_text.text.left(60))
	for i in 40:      # E turns the pages and then puts it down
		if h.reading == "":
			break
		await tap(KEY_E)
	ok("the journal can be put down", h.reading == "" and not h.page.visible, h.reading)
	# ---- the reading bench
	var bench: Vector3 = cozy.bench_point(0, 0.46, 1.68)
	await use_thing("seat_part", near(bench, 1.0), "pull out the reading bench")
	var rig: Node3D = cozy.bench_nodes.rig
	await wait(2.3)
	ok("the bench rolls out", cozy.bench.t == 1.0 and rig.position.z < -0.35, [cozy.bench.t, rig.position])
	await aim(near(bench, 1.2), cozy.bench_point(0, 0.55, 1.6))
	await snap("bench_out")
	ok("the bench stops you", me.collide(Vector2(cozy.bench_point(0, 0, 1.6).x, cozy.bench_point(0, 0, 1.6).z)).distance_to(Vector2(cozy.bench_point(0, 0, 1.6).x, cozy.bench_point(0, 0, 1.6).z)) > 0.2)
	await use_thing("bench_sit", near(bench, 1.1), "sit on the bench")
	await wait(1.8)
	ok("you sit on the bench", h.seat.get("id") == "bench" and me.position.distance_to(cozy.bench_point(0.17, 1.25, 1.61)) < 0.05, me.position)
	await snap("bench_sitting")
	ok("E offers to get up", me.target == "stand", me.target)
	me.pitch = -0.1
	await frames(3)
	await tap(KEY_E)
	ok("you get up", h.seat.is_empty())
	await wait(0.5)
	await use_thing("seat_part", near(bench, 1.3), "push the bench back in")
	await wait(2.3)
	ok("the bench goes back", cozy.bench.t == 0.0 and absf(rig.position.z) < 0.001)
	await snap("bench_in")
	# ---- the turning shelf, the music box and the seashell
	var shelf: Vector3 = cozy.shelf_point(0, 1.24, 1.7)
	var den_side := Vector2(shelf.x, shelf.z) + Vector2(-1.0, 0.1)
	await aim(den_side, shelf)
	await snap("shelf_books")
	ok("no shell before the shelf turns", h.words("shell") == "")
	await use_thing("box_part", den_side, "turn the shelf round")
	await wait(2.4)
	var drum: Node3D = cozy.shelf_nodes.drum
	ok("the shelf turns round", cozy.box.t == 1.0 and absf(absf(drum.rotation.y) - PI) < 0.02, drum.rotation)
	await aim(den_side, shelf)
	await snap("shelf_turned")
	await use_thing("musicbox", den_side, "wind the music box")
	await wait(1.5)
	ok("the music box plays", cozy.tune_left > 10.0 and cozy.player.playing and cozy.shelf_nodes.mech.visible)
	await snap("music_box")
	var shell: Node3D = cozy.shelf_nodes.shell
	await aim(Vector2(shell.global_position.x - 0.75, shell.global_position.z), shell.global_position + Vector3(0, 0.03, 0))
	prompt("shell", "open the seashell")
	await snap("shell")
	# ---- every seat
	var seats := ["tea_cushion", "tea0", "tea1", "tea2", "tea3", "den0", "den1", "den2", "stool", "bay"] + (["nook_sit"] if h.find("nook_sit") else [])
	for id in seats:
		var t: Dictionary = h.find(id)
		var p: Vector3 = t.pos.call()
		var found := await find_spot(id, Vector2(2.2, 2.7) if id == "tea1" and me.bubble == null else near(p, 0.75))
		if not found and t.label.call() == "":
			ok("seat %s is taken by a companion" % id, not cozy._free(p), p)
			continue
		if not found and room.NAMES.has(me.target):
			ok("seat %s is behind %s" % [id, room.NAMES[me.target]], true)
			continue
		prompt(id, t.label.call())
		if not found:
			continue
		await tap(KEY_E)
		await wait(1.8)
		var eye: Vector3 = h.seat.eye.call() if not h.seat.is_empty() else Vector3.INF
		ok("sit: " + id, h.seat.get("id") == id and me.position.distance_to(eye) < 0.05, [h.seat.get("id"), me.position])
		await snap("seat_" + id)
		await tap(KEY_S)
		await wait(0.3)
		ok("a step stands you up: " + id, h.seat.is_empty())
	# ---- tea
	# the pot is out of reach standing up (as in the web room): you brew from a cushion
	await use_thing("tea_cushion", Vector2(0.72, 2.05) if me.bubble == null else near(h.find("tea_cushion").pos.call(), 0.75))
	await wait(1.8)
	var table: Vector3 = h.find("brew").pos.call()
	var names := []
	for i in 6:
		if i == 3:
			ok("the pot steeps", cozy.brew == 3 and h.words("brew") == "the tea is steeping…", cozy.brew)
			cozy.steep = 0.1
			await wait(0.5)
			continue
		var d: Vector3 = table - me.position
		me.yaw = atan2(-d.x, -d.z)
		me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await frames(3)
		if me.target != "brew":
			ok("the brewing line shows", false, [i, me.target])
			break
		names.append(me.words("brew"))
		await tap(KEY_E)
		if i == 0:
			ok("a fresh pot starts with empty cups", not cozy.tea_liquid[0][0].visible)
		if i == 4:
			await snap("tea_poured")
	await snap("tea")
	ok("a pot is brewed in five steps", names == ["make a fresh pot of tea", "pour hot water into the pot", "add a pinch of leaves", "pour the tea", "take a sip"] and cozy.brew == 0, [names, cozy.brew])
	ok("the cups hold tea", cozy.tea_liquid.size() == 3 and cozy.tea_liquid[0][0].visible, cozy.tea_liquid.size())
	await tap(KEY_S)
	await wait(0.3)
	# ---- the wash stand
	var towel: Vector3 = cozy.towel.global_position
	var wash_from: Vector2 = Vector2(4.35, 1.12) if me.bubble == null else near(h.find("wash").pos.call(), 0.9)
	await find_spot("wash", wash_from)
	prompt("wash", "rinse your hands in the basin")
	await snap("wash_stand")
	await tap(KEY_E)
	await wait(0.8)
	await aim(wash_from, towel)
	prompt("wash", "dry your hands on the towel")
	await tap(KEY_E)
	await wait(0.4)
	ok("the towel goes damp", cozy.damp > 0.4, cozy.damp)
	await snap("towel_damp")
	# ---- a hint
	ok("a quiet hint can be spoken", h.nudge() and room.speech.text.length() > 10, room.speech.text)
	# ---- the pocket room
	me.up = true
	var lever: Vector3 = nook.lever_point()
	await use_thing("green_book", near(lever, 0.3), "tip the green book")
	await wait(2.5)
	ok("the case swings aside", nook.open and nook.swing > 0.95, nook.swing)
	var door: Vector3 = nook.door_point()
	await find_spot("step_through", near(door, 0.5))
	await snap("gallery_door")
	prompt("step_through", "step through")
	await tap(KEY_E)
	await wait(1.8)
	ok("you are in the pocket room", nook.inside and not me.up and me.position.x > 60.0, me.position)
	await snap("nook")
	var o: Vector3 = nook.AT
	await use_thing("nook_note", Vector2(o.x, o.z + 0.1), "read the folded note")
	ok("the note is read", h.reading == "nookNote")
	await snap("nook_note")
	await tap(KEY_E)
	await use_thing("nook_tin", Vector2(o.x + 0.5, o.z - 0.4), "open the little tin")
	ok("the tin opens", nook.tin and h.reading == "nookTin")
	await tap(KEY_E)
	await wait(0.3)
	await snap("nook_tin")
	await use_thing("nook_box", Vector2(o.x - 0.5, o.z - 0.1), "wind the music box")
	await wait(0.6)
	ok("the little music box plays", nook.box_left > 5.0 and nook.music.playing)
	await snap("nook_box")
	await use_thing("nook_chair", Vector2(o.x + 0.4, o.z + 0.2), "sit in the reading chair")
	await wait(1.8)
	ok("you sit in the reading chair", h.seat.get("id") == "nook_chair")
	await snap("nook_chair")
	await tap(KEY_S)
	await wait(0.3)
	await use_thing("step_back", Vector2(o.x, o.z + 0.35), "go back out to the gallery")
	await wait(1.8)
	ok("back on the gallery", not nook.inside and me.up and me.position.y > 3.8 and me.position.x < 10.0, me.position)
	me.up = false
	me.pos = Vector2(1.36, 1.2)
	await _fixtures()
	# ---- the den: its wall panel and leaning cushions are gone, and three rounds of it do nothing
	var den := Vector2(1.36 + 2.27, 1.2 - 2.04)
	var wall: Node3D = room.nodes["n1498"]
	var shut := wall.global_transform
	for i in 100:
		var a := i * TAU / 30.0
		me.pos = den + Vector2(sin(a), -cos(a)) * 0.6
		await frames(1)
	await wait(1.6)
	ok("three rounds of the den leave its wall as it is", wall.global_transform.is_equal_approx(shut), wall.global_transform)
	ok("the two cushions that leaned on the den's wall are gone", not room.nodes["n1515"].is_visible_in_tree() and not room.nodes["n1516"].is_visible_in_tree())
	await aim(den, wall.global_position + Vector3(-0.25, 0.2, 0.0))
	await snap("den_wall")
	# ---- last: the seashell opens (the scene change itself is left to the end of the run)
	await aim(Vector2(shell.global_position.x - 0.75, shell.global_position.z), shell.global_position + Vector3(0, 0.03, 0))
	prompt("shell", "open the seashell")
	await tap(KEY_E)
	await wait(0.4)
	ok("the seashell opens onto the bath", cozy.leaving and cozy.shell_open > 0.5, cozy.shell_open)
	await snap("shell_open")
	ok("the room is heard without clipping", peak > -50.0 and (peak < 0.5 or Slot.grid(self)), "loudest %.1f dB" % peak)
	print("THINGS CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
