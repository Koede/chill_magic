extends "res://scripts/together_chatter.gd"
## Evening rituals with Elenwë and Juniper: a bedtime story read from the library's own books, stargazing on the
## observatory balcony, bath night in the Lantern Bath and brewing tea with Juniper. Asked for on 4 December 2026.
## Lines and book pages: data/evening.json (python scripts/godot/make_evening.py). Fond and flirty at most, never
## more, and they care about the life you have outside the tower. Check: -- --eveningtest --ritual=story|tea|balcony|bath

const Balcony := preload("res://scripts/evening_balcony.gd")
const AFTER_BATH := "evening_after_bath"      # Engine meta: you are coming back up from bath night

var ev: Dictionary
var balcony: Node3D
var looking := false           # free to look round the balcony's sky
var look_ask := false          # E pressed while looking
var look_done := false         # Q pressed while looking
var gauge_on := false          # the tea game's bar is up and waiting for E
var gauge_hit := false
var autoplay := false          # the self-check plays the tea game itself, well
var tea_ui: Control
var tea_title: Label
var tea_bar: ColorRect
var tea_band: ColorRect
var tea_mark: ColorRect
var tea_value: Label
var kettle: Node3D
var pot_cup: Node3D
var tea_liquid: StandardMaterial3D
var steam_puffs: CPUParticles3D
var night_sound: AudioStreamPlayer
var ambience_db := 0.0

func setup(r) -> void:
	super.setup(r)
	ev = JSON.parse_string(FileAccess.get_file_as_string("res://data/evening.json"))
	balcony = Balcony.new()
	balcony.name = "EveningBalcony"
	room.add_child(balcony)
	balcony.build()
	_tea_ui()
	_tea_props()
	night_sound = AudioStreamPlayer.new()
	night_sound.stream = load("res://audio/sea_surf_distant.ogg")
	night_sound.bus = &"Effects"
	night_sound.volume_db = -8.0
	add_child(night_sound)
	if Engine.has_meta(AFTER_BATH):
		Engine.remove_meta(AFTER_BATH)
		_after_bath.call_deferred()

# what the rituals keep (bookmarks, best cups, how often each was done), made the first time one is played
func ev_mem() -> Dictionary:
	if not memory.flags.has("evening"):
		memory.flags.evening = {"marks": {}, "done": {}, "teaBest": {}}
	return memory.flags.evening

func done(what: String) -> void:
	var d: Dictionary = ev_mem().done
	d[what] = int(d.get(what, 0)) + 1
	noted(what)

func beats(list: Array) -> void:
	for b in list:
		await line(b[0], b[1])

# ---------------------------------------------------------------- where they are offered
func extra_options(who: String) -> Array:
	return [[ev.menu.title + "…", "evening"]] + super.extra_options(who)

func extra_choice(who: String, id) -> void:
	if str(id) == "evening":
		await evening(who)
	else:
		await super.extra_choice(who, id)

func evening(who: String) -> void:
	await line(who, pick(ev.menu.offer[who], who + "evo"))
	var c = await choose(ev.menu.title, ev.menu.options)
	match c:
		"story":
			await bedtime_story()
		"balcony":
			await balcony_night()
		"bath":
			await bath_night()
		"tea":
			await brew_with_juniper()
		_:
			await line(who, ev.menu.notTonight[who])

# after the menu, a moment that put you in bed leaves them lying beside you, not walking home
func talk_to(who: String) -> void:
	await super.talk_to(who)
	if in_bed:
		for n in NAMES:
			if folk.figures[n].mode != "scene_lie":
				folk.scene_take(n)
				folk.scene_lie(n, data.poses[n].lie)
				folk.figures[n].hands = caress(n)

# the bed's own menu: the story shelf in place of a single tale
func bed_menu() -> void:
	if busy or not in_bed:
		return
	_begin()
	say_label.text = ""
	var c = await choose("", [["Kiss Elenwë", "ke"], ["Kiss Juniper", "kj"], ["Ask them to stroke your chest", "chest"], ["Ask for slow circles on your tummy", "tummy"],
		["Ask them just to hold you", "rest"], ["Ask to be tucked in", "tuck"], ["A bedtime story from the shelf…", "story"], ["Whisper something…", "type"], ["Sleep until morning", "sleep"], ["Get up", "up"]])
	match c:
		"ke":
			await bed_kiss_from("elenwe", false)
		"kj":
			await bed_kiss_from("juniper", false)
		"tuck":
			await tuck_in()
		"story":
			await bedtime_story()
		"sleep":
			await sleep()
		"up":
			await get_up()
			return
		"type":
			var w = await choose("Whisper to", [["Elenwë", "elenwe"], ["Juniper", "juniper"]])
			if w != null:
				await type_to(w)
		"chest", "tummy", "rest":
			for who in NAMES:
				folk.figures[who].caress = c
			var g: String = ["elenwe", "juniper"][randi() % 2]
			await line(g, said(g, c))
	bed_rest()
	lids_to = 0.0
	glow_to = 0.0
	roll_to = 0.0
	busy = false

# into bed from inside a moment (get_into_bed itself will not start while one is playing)
func into_bed() -> void:
	if in_bed:
		return
	await _curtain(1.0)
	in_bed = true
	back_at = me.pos
	back_yaw = me.yaw
	linen.visible = true
	for c in covers:
		c.visible = false
	for who in NAMES:
		follow[who] = false
		folk.scene_take(who)
		folk.scene_lie(who, data.poses[who].lie)
		folk.figures[who].hands = caress(who)
	cam = {"pos": func(): return bed_eye(), "look": func(): return bed_look(), "k": 60.0}
	me.yaw = data.bed.yaw
	bed_clock = 0.0
	late_bed = false
	await wait(0.3)
	await _curtain(0.0)
	bed_rest()
	bed_say = 8.0
	bed_kiss = randf_range(120.0, 300.0)

# ---------------------------------------------------------------- 1. a bedtime story from the library
func bedtime_story(book_id := "") -> void:
	if not in_bed:
		await beats(ev.story.intoBed)
		await into_bed()
	var pickers := ["elenwe", "juniper"]
	var asker: String = pickers[randi() % 2]
	await line(asker, pick(ev.story.pick[asker], asker + "stp"))
	var marks: Dictionary = ev_mem().marks
	var b: Dictionary = {}
	if book_id == "":
		var options := []
		for bk in ev.books:
			var at := int(marks.get(bk.id, 0))
			var note := "" if at == 0 else ("   (page %d of %d)" % [at + 1, bk.pages.size()] if at < bk.pages.size() else "   (finished; again?)")
			options.append([str(bk.title) + note, bk.id])
		options.append(["One of Elenwë's own tales", "tale"])
		options.append(["Not tonight", null])
		var c = await choose("The bedtime shelf", options)
		if c == null:
			return
		if c == "tale":
			await read_aloud()
			return
		book_id = c
	for bk in ev.books:
		if bk.id == book_id:
			b = bk
	if b.is_empty():
		return
	var reader: String = b.reader
	var listener := other(reader)
	await beats(ev.story.open[b.id])
	var at := int(marks.get(b.id, 0))
	if at >= b.pages.size():
		await line(reader, pick(ev.story.done, "stdone"))
		at = 0
	var first := at
	glow_to = 0.25
	room.player.hands.turn_page()
	var pages_tonight := 1 if b.how == "chapter" else 2
	var read := 0
	var asleep := false
	while at < b.pages.size() and not leaving:
		var page: Dictionary = b.pages[at]
		if page.head != "":
			await line(reader, page.head, 1.6)
		var n: int = page.lines.size()
		for i in n:
			lids_to = minf(0.28, 0.05 + (read * 3 + i) * 0.02)
			if i == n / 2 and n > 2 and randf() < 0.55:
				await line(listener, pick(ev.story.aside[listener], listener + "aside"))
			var text: String = page.lines[i]
			await line(reader, text, 1.4 + text.length() * 0.042)
			await wait(0.25)
		at += 1
		read += 1
		marks[b.id] = at
		save()
		if b.id == "comforts" and page.head.begins_with("For Warm Feet"):
			await beats(ev.story.small)
			await fond("juniper", 1)
		if at >= b.pages.size():
			await line(reader, pick(ev.story.done, "stdone"))
			break
		if read < pages_tonight:
			await you(pick(ev.story.turn, "stturn"))
			room.player.hands.turn_page()
			continue
		var c = await choose("", ev.story.ask)
		if c == "more":
			await you("One more page?")
			pages_tonight += 1
			room.player.hands.turn_page()
			continue
		if c == "quiet":
			await beats(ev.story.quiet)
			await line(reader, pick(ev.story.end[reader], reader + "stend"))
		else:
			lids_to = 0.7
			await line(reader, pick(ev.story.asleep[reader], reader + "stz"))
			asleep = true
		break
	ev_mem().lastBook = b.id
	await fond(reader, 3 if read > 1 else 2)
	await fond(listener, 1)
	done("story")
	print("EVENING story: %s pages %d to %d" % [b.id, first + 1, at])
	glow_to = 0.0
	if asleep:
		await sleep()
	lids_to = 0.0

# ---------------------------------------------------------------- 2. brewing with Juniper
func _tea_ui() -> void:
	tea_ui = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.06, 0.04, 0.82)
	sb.border_color = Color(0.86, 0.66, 0.38, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	tea_ui.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	tea_ui.add_child(v)
	tea_title = Label.new()
	tea_title.add_theme_font_size_override("font_size", 19)
	tea_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.64))
	tea_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tea_title.custom_minimum_size = Vector2(460, 0)
	v.add_child(tea_title)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(460, 26)
	v.add_child(holder)
	tea_bar = ColorRect.new()
	tea_bar.color = Color(0.25, 0.19, 0.14)
	tea_bar.position = Vector2(0, 6)
	tea_bar.size = Vector2(460, 14)
	holder.add_child(tea_bar)
	tea_band = ColorRect.new()
	tea_band.color = Color(0.55, 0.75, 0.45, 0.85)
	tea_band.position = Vector2(0, 6)
	tea_band.size = Vector2(40, 14)
	holder.add_child(tea_band)
	tea_mark = ColorRect.new()
	tea_mark.color = Color(1.0, 0.93, 0.8)
	tea_mark.size = Vector2(4, 26)
	holder.add_child(tea_mark)
	tea_value = Label.new()
	tea_value.add_theme_font_size_override("font_size", 16)
	tea_value.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
	v.add_child(tea_value)
	tea_ui.visible = false
	ui.add_child(tea_ui)

func _tea_place() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	tea_ui.reset_size()
	tea_ui.position = Vector2((size.x - tea_ui.size.x) * 0.5, size.y * 0.62)

func _tea_props() -> void:
	kettle = Node3D.new()
	var copper := _mat(Color(0.72, 0.40, 0.22), 0.35)
	copper.metallic = 0.85
	var body := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.075
	s.height = 0.12
	body.mesh = s
	body.material_override = copper
	body.position = Vector3(0, 0.07, 0)
	kettle.add_child(body)
	var spout := _cyl(kettle, 0.008, 0.016, 0.09, Vector3(0.075, 0.09, 0), copper)
	spout.rotation.z = -0.9
	var lid := _cyl(kettle, 0.02, 0.035, 0.02, Vector3(0, 0.135, 0), copper)
	lid.name = "lid"
	var handle := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.055
	t.outer_radius = 0.064
	handle.mesh = t
	handle.material_override = _mat(Color(0.12, 0.08, 0.06), 0.6)
	handle.rotation.x = PI / 2
	handle.position = Vector3(0, 0.14, 0)
	kettle.add_child(handle)
	# the little spirit burner under it
	_cyl(kettle, 0.04, 0.045, 0.02, Vector3(0, 0.0, 0), _mat(Color(0.3, 0.3, 0.32), 0.4))
	var flame := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	flame.mesh = q
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.albedo_texture = Balcony._dot()
	fm.albedo_color = Color(0.5, 0.7, 1.6)
	flame.material_override = fm
	flame.position = Vector3(0, 0.02, 0)
	flame.name = "flame"
	kettle.add_child(flame)
	steam_puffs = CPUParticles3D.new()
	steam_puffs.amount = 24
	steam_puffs.lifetime = 1.6
	steam_puffs.emitting = false
	steam_puffs.direction = Vector3(0.3, 1, 0)
	steam_puffs.spread = 14.0
	steam_puffs.initial_velocity_min = 0.08
	steam_puffs.initial_velocity_max = 0.16
	steam_puffs.gravity = Vector3(0, 0.05, 0)
	steam_puffs.scale_amount_min = 0.5
	steam_puffs.scale_amount_max = 1.4
	var puff := QuadMesh.new()
	puff.size = Vector2(0.05, 0.05)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.albedo_texture = Balcony._dot()
	pm.albedo_color = Color(1, 1, 1, 0.22)
	puff.material = pm
	steam_puffs.mesh = puff
	steam_puffs.position = Vector3(0.13, 0.13, 0)
	kettle.add_child(steam_puffs)
	kettle.visible = false
	room.add_child(kettle)
	# a glass cup, so the colour shows
	pot_cup = Node3D.new()
	var glass := _mat(Color(0.9, 0.95, 1.0, 0.25), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cyl(pot_cup, 0.04, 0.033, 0.075, Vector3(0, 0.0375, 0), glass)
	tea_liquid = _mat(Color(0.85, 0.8, 0.55, 0.9), 0.1)
	tea_liquid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var liq := _cyl(pot_cup, 0.036, 0.031, 0.055, Vector3(0, 0.03, 0), tea_liquid)
	liq.name = "tea"
	pot_cup.visible = false
	room.add_child(pot_cup)

# a value runs along the bar until you press E: [low, high] is the sweet spot. Returns where it stopped.
func gauge(title: String, from: float, to: float, secs: float, band: Array, unit: String, fmt := "%.0f", tick := Callable()) -> float:
	tea_title.text = title
	tea_ui.visible = true
	_tea_place()
	var w: float = tea_bar.size.x
	tea_band.position.x = w * (float(band[0]) - from) / (to - from)
	tea_band.size.x = w * (float(band[1]) - float(band[0])) / (to - from)
	var v := from
	var t := 0.0
	gauge_on = true
	gauge_hit = false
	var aim: float = (float(band[0]) + float(band[1])) * 0.5
	while not gauge_hit and not leaving and t < secs * 1.35:
		await get_tree().process_frame
		t += get_process_delta_time() * quick
		var k := clampf(t / secs, 0.0, 1.0)
		v = lerpf(from, to, 1.0 - pow(1.0 - k, 1.6))
		tea_mark.position.x = w * (v - from) / (to - from) - 2.0
		tea_value.text = (fmt % v) + " " + unit + "      E"
		if tick.is_valid():
			tick.call(v)
		if autoplay and v >= aim:
			gauge_hit = true
	gauge_on = false
	await wait(0.5)
	tea_ui.visible = false
	return v

static func grade(v: float, band: Array, slack: float) -> float:
	if v >= float(band[0]) and v <= float(band[1]):
		return 1.0
	var off := minf(absf(v - float(band[0])), absf(v - float(band[1])))
	return 0.5 if off <= slack else 0.0

func brew_with_juniper() -> void:
	var who := "juniper"
	var top: Vector3 = TABLE + Vector3(0, 0.03, 0)
	# you sit down on your cushion; she comes and kneels close beside you at the low table
	var table2 := Vector2(TABLE.x, TABLE.z)
	var mine := Vector2(my_seat().x, my_seat().z)
	var toward: Vector2 = (mine - table2).normalized()
	folk.scene_take(who)
	folk.scene_walk(who, seat(seat_deg.you + 46.0, 1.15), mine)
	var left := 8.0
	while not folk.figures[who].path.is_empty() and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	at_table.erase(who)
	cam_table(func(): return TABLE, 3.0)
	await scoot(who, "close")
	# the kettle and the glass cup on your side of the table
	var near := Vector3(toward.x, 0, toward.y) * 0.17
	var across := Vector3(-toward.y, 0, toward.x) * 0.1
	var view := func(): return top + near * 0.6 + Vector3(0, 0.03, 0)
	cam_table(view)
	kettle.position = top + near - across
	pot_cup.position = top + near + across
	tea_liquid.albedo_color = Color(0.9, 0.88, 0.78, 0.15)
	kettle.visible = true
	pot_cup.visible = true
	await beats([pick(ev.tea.start, "teast")])
	var blends: Array = ev.tea.blends
	var options := []
	for b in blends:
		var best = ev_mem().teaBest.get(b.id)
		options.append([str(b.name) + ("" if best == null else "   " + "★".repeat(int(best))), b.id])
	var bid = await choose("Pick the leaves", options)
	if bid == null:
		bid = blends[0].id
	var blend: Dictionary = blends[0]
	for b in blends:
		if b.id == bid:
			blend = b
	cam_her(who, 2.5)
	await line(who, blend.about)
	cam_table(view)
	kettle.get_node("flame").visible = true
	await line(who, ev.tea.kettle.how, 2.0)
	var warm := func(v: float) -> void:
		steam_puffs.emitting = v > 60.0
		steam_puffs.speed_scale = clampf((v - 40.0) / 50.0, 0.4, 1.4)
	var hot := await gauge(str(blend.name) + ": warm the water", 20.0, 100.0, 7.0, blend.hot, "°C", "%.0f", warm)
	kettle.get_node("flame").visible = false
	var g1 := grade(hot, blend.hot, 4.0)
	var says := "good" if g1 >= 1.0 else ("low" if hot < float(blend.hot[0]) else "high")
	cam_her(who, 2.5)
	await line(who, pick(ev.tea.kettle[says], "tk" + says))
	cam_table(view)
	await line(who, ev.tea.steep.how, 2.0)
	var steep_band: Array = blend.steep
	var colour := _tea_colour(blend.id)
	var darken := func(v: float) -> void:
		tea_liquid.albedo_color = Color(0.9, 0.88, 0.78, 0.15).lerp(colour, clampf(v / float(steep_band[1]), 0.0, 1.25) * 0.8)
	var steep := await gauge(str(blend.name) + ": steep", 0.0, 9.0, 9.0, steep_band, "minutes", "%.1f", darken)
	steam_puffs.emitting = false
	var g2 := grade(steep, steep_band, 0.75)
	says = "good" if g2 >= 1.0 else ("low" if steep < float(steep_band[0]) else "high")
	cam_her(who, 2.5)
	await line(who, pick(ev.tea.steep[says], "ts" + says))
	var add = await choose(ev.tea.add.title, ev.tea.add.options)
	if add == null:
		add = "none"
	var g3 := 1.0 if add == blend.likes else (0.6 if add == "none" else 0.3)
	await line(who, ev.tea.add.right if add == blend.likes else (ev.tea.add.none if add == "none" else ev.tea.add.fine))
	var stars := clampi(int(round(g1 + g2 + g3 - 0.2)), 0, 3)
	var adds := {"honey": "honey", "milk": "milk", "lemon": "lemon", "none": "nothing in it"}
	var card: String = ev.tea.card.format({"blend": blend.name, "stars": "★".repeat(stars) + "☆".repeat(3 - stars), "hot": "%.0f" % hot, "steep": "%.1f" % steep, "add": adds[add]})
	# she drinks it, holding it in both hands
	var f: Dictionary = folk.figures[who]
	pot_cup.visible = false
	cup.visible = true
	f.hands = in_hands(who, cup, {"wide": 0.06, "drop": 0.32, "out": 0.22})
	f.nod_to = 0.25
	await wait(1.4)
	f.nod_to = 0.0
	face(who, "shut", 1.0)
	await wait(0.8)
	face(who, "shut", 0.0)
	await choose(card, [["Hand her the card back", 1]])
	face(who, "blush" if stars >= 2 else "pout", 0.8)
	await line(who, pick(ev.tea.verdict[stars], "tv%d" % stars))
	var best := int(ev_mem().teaBest.get(blend.id, -1))
	if stars > best:
		ev_mem().teaBest[blend.id] = stars
	await fond(who, 1 + stars)
	face(who, "blush", 0.0)
	f.hands = null
	cup.visible = false
	kettle.visible = false
	# Elenwë comes for a taste, and Juniper sends you out into the world with it
	var e := "elenwe"
	folk.scene_take(e)
	folk.scene_walk(e, seat(seat_deg.you - 46.0, 1.15), mine)
	left = 8.0
	while not folk.figures[e].path.is_empty() and left > 0.0 and not leaving:
		await get_tree().process_frame
		left -= get_process_delta_time() * quick
	at_table.erase(e)
	await scoot(e, "beside")
	cam_her(e, 2.5)
	await line(e, pick(ev.tea.share, "tshare")[1])
	await fond(e, 1)
	cam_her(who, 2.5)
	await line(who, pick(ev.tea.outside, "tout")[1])
	at_table.clear()
	done("tea")
	print("EVENING tea: %s %.0f C %.1f min %s -> %d stars" % [blend.id, hot, steep, add, stars])

func _tea_colour(id: String) -> Color:
	return {"moonleaf": Color(0.62, 0.68, 0.25, 0.85), "harbour": Color(0.38, 0.16, 0.05, 0.95), "hush": Color(0.85, 0.7, 0.3, 0.8), "ember": Color(0.65, 0.2, 0.08, 0.92)}.get(id, Color(0.5, 0.3, 0.1, 0.9))

# ---------------------------------------------------------------- 3. the observatory balcony
func balcony_night() -> void:
	await beats(ev.balcony.go)
	await _curtain(1.0)
	await you(ev.balcony.climb)
	var was_bed := in_bed
	var bus := AudioServer.get_bus_index(&"Ambience")
	if bus >= 0:
		ambience_db = AudioServer.get_bus_volume_db(bus)
		AudioServer.set_bus_volume_db(bus, ambience_db - 30.0)
	night_sound.play()
	balcony.visible = true
	var B: Vector3 = Balcony.AT
	var eye := Balcony.eye()
	cam = {"pos": func(): return eye, "k": 60.0}
	me.yaw = 0.0
	me.pitch = 0.32
	# they stand at the rail either side of you, looking up
	var spots := {"elenwe": Vector2(B.x + 0.85, B.z + 0.05), "juniper": Vector2(B.x - 0.85, B.z + 0.05)}
	for n in NAMES:
		folk.scene_take(n)
		var at: Vector2 = spots[n]
		folk.scene_pose(n, "stand", at, -0.25 if n == "elenwe" else 0.25, 0.0, B.y - room.player.floor_at(at))
		folk.figures[n].hands = null
		folk.figures[n].nod_to = -0.25
		_look_up(n, B + Balcony.dir_of(-10.0, 40.0) * 20.0)
	await wait(0.4)
	await _curtain(0.0)
	await beats(ev.balcony.arrive)
	# look round the sky: what is in the middle of your view lights up; E to hear about it, Q to move on
	var heard := {}
	say_label.text = ""
	you_label.text = ev.balcony.how
	looking = true
	look_done = false
	var idle := 0.0
	while not look_done and not leaving and heard.size() < balcony.cons.size():
		await get_tree().process_frame
		idle += get_process_delta_time() * quick
		if idle > 6.0:
			you_label.text = ""
		var i: int = balcony.in_view(-me.global_basis.z)
		balcony.lit = i
		if i >= 0 and not heard.has(i):
			say_label.text = "%s   (E)" % balcony.cons[i].name
		elif i >= 0:
			say_label.text = balcony.cons[i].name
		else:
			say_label.text = ""
		if look_ask:
			look_ask = false
			if i >= 0 and not heard.has(i):
				heard[i] = true
				balcony.cons[i].found = true
				looking = false
				var pair: Array = ev.balcony.cons[balcony.cons[i].name]
				for n in NAMES:
					_look_up(n, balcony.cons[i].at + B)
				for b in pair:
					await line(b[0], b[1])
				looking = true
				idle = 0.0
		if autoplay and not looking_busy():
			look_at_con(heard.size())
			await wait(0.6)
			look_ask = true
	looking = false
	balcony.lit = -1
	you_label.text = ""
	say_label.text = ""
	if heard.size() == balcony.cons.size():
		await beats(ev.balcony.found_all)
	# the shawl and the cocoa: they come in close either side of you
	for n in NAMES:
		var at: Vector2 = Vector2(B.x + (0.36 if n == "elenwe" else -0.36), B.z + 0.25)
		folk.scene_pose(n, "stand", at, -0.12 if n == "elenwe" else 0.12, 0.8, B.y - room.player.floor_at(at))
		folk.figures[n].look_point = null
		folk.figures[n].nod_to = 0.0
	cam = {"pos": func(): return eye, "look": func(): return eyes_of("elenwe"), "k": 2.2}
	face("elenwe", "blush", 0.6)
	await beats(ev.balcony.shawl)
	await fond("elenwe", 2)
	cam = {"pos": func(): return eye, "look": func(): return eyes_of("juniper"), "k": 2.2}
	cup.visible = true
	folk.figures.juniper.hands = in_hands("juniper", cup, {"wide": 0.06, "drop": 0.34, "out": 0.26})
	await beats(ev.balcony.cocoa)
	await fond("juniper", 2)
	folk.figures.juniper.hands = null
	cup.visible = false
	# a shooting star
	cam = {"pos": func(): return eye, "look": func(): return balcony.shoot_point(), "k": 1.6}
	for n in NAMES:
		_look_up(n, balcony.shoot_point())
	await wait(1.4)
	balcony.shoot()
	await wait(0.4)
	await beats(ev.balcony.shooting)
	var w = await choose("Make a wish", ev.balcony.wishes)
	if w == null:
		w = "secret"
	await beats(ev.balcony.replies[w])
	for n in NAMES:
		folk.figures[n].look_point = null
	# and how your own day was, out there
	cam = {"pos": func(): return eye, "look": func(): return eyes_of("elenwe"), "k": 2.2}
	await beats(ev.balcony.day)
	var d = await choose("", ev.balcony.dayAnswers)
	if d == null:
		d = "here"
	await beats(ev.balcony.dayReplies[d])
	await fond("elenwe", 2)
	await fond("juniper", 2)
	await beats(ev.balcony.home)
	await _curtain(1.0)
	await you(ev.balcony.down)
	balcony.visible = false
	night_sound.stop()
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, ambience_db)
	for n in NAMES:
		folk.figures[n].look_point = null
		folk.scene_home(n)
	cam = {}
	if was_bed:
		in_bed = false
		await into_bed()
	await _curtain(0.0)
	done("balcony")
	print("EVENING balcony: %d constellations, wish %s, day %s" % [heard.size(), w, d])

func looking_busy() -> bool:
	return not looking or look_ask

# turn your view to the nth constellation (the self-check, and a gentle nudge)
func look_at_con(i: int) -> void:
	if i >= balcony.cons.size():
		return
	var d: Vector3 = balcony.cons[i].dir
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	me.rotation = Vector3(me.pitch, me.yaw, 0)

# ---------------------------------------------------------------- 4. bath night (scripts/evening_bath.gd plays it there)
func bath_night() -> void:
	await beats(ev.bath.go)
	var s = await choose(ev.bath.salts.title, ev.bath.salts.options)
	if s == null:
		s = "lavender"
	await beats(ev.bath.salts.lines[s])
	await fond("elenwe", 1)
	await _curtain(1.0)
	await you(ev.bath.down)
	done("bath")
	Engine.set_meta("evening_bath", {"salts": s})
	if Slot.has(self, "--eveningtest"):
		Engine.set_meta("evening_bath_test", true)
	save()
	Slot.change_scene(self, "res://scenes/bath.tscn")
	dim_to = 1.0

# back up from the bath: straight into bed, warm, with both of them
func _after_bath() -> void:
	await get_tree().create_timer(0.6).timeout
	while busy:
		await get_tree().process_frame
	_begin()
	dim = 1.0
	dim_to = 1.0
	await you(ev.bath.back)
	await into_bed()
	await beats(ev.bath.after)
	await fond("elenwe", 1)
	await fond("juniper", 1)
	var c = await choose("", [["Ask to be tucked in", "tuck"], ["A bedtime story from the shelf…", "story"], ["Just lie here with them", "stay"]])
	match c:
		"tuck":
			await tuck_in()
		"story":
			await bedtime_story()
	bed_rest()
	lids_to = 0.0
	glow_to = 0.0
	busy = false

# ---------------------------------------------------------------- keys while a ritual is playing
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and looking and not menu_open and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		me._turn(e.relative)
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and (gauge_on or looking) and not menu_open and not safety_open and not entry.visible and Slot.click_live(self):
		var press := InputEventKey.new()      # a click is E
		press.physical_keycode = KEY_E
		press.keycode = KEY_E
		press.pressed = true
		e = press
	if e is InputEventKey and e.pressed and not e.echo and not menu_open and not safety_open and not entry.visible:
		var k: int = e.physical_keycode
		if gauge_on and (k == KEY_E or k == KEY_ENTER or k == KEY_SPACE):
			gauge_hit = true
			get_viewport().set_input_as_handled()
			return
		if looking and (k == KEY_E or k == KEY_ENTER):
			look_ask = true
			get_viewport().set_input_as_handled()
			return
		if looking and k == KEY_Q:
			look_done = true
			get_viewport().set_input_as_handled()
			return
	super._input(e)
