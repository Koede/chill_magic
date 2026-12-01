extends Node
## The potion lab's brewing table (web/towers/potion-lab.js): measure up to three herbs into the dish, pour them into
## Old Bubbles, and the recipe book writes the new brew in. The words and the rules are the web room's own.

const HERBS := [["chamomile", "#f2e08a", "calm"], ["peppermint", "#7be3b8", "a clear head"], ["lavender", "#b79bff", "sleepiness"],
	["borage", "#7ab0ff", "courage"], ["elderflower", "#f3ecd0", "a spring brightness"], ["ginger", "#ffa05a", "warmth"]]
const KNOWN := {"chamomile+lavender": ["Sleep-Easy Draught", "#b9a6ff"], "ginger+peppermint": ["Clear-Head Morning Draught", "#8ee8c0"],
	"borage+elderflower": ["Courage Cordial", "#8fb8ff"], "elderflower": ["Spring Cordial", "#f3ecd0"], "chamomile": ["Calm Draught", "#f2e08a"]}
const STIRRING := ["Old Bubbles burbles contentedly.", "Old Bubbles blows a green bubble the size of your head. It pops with a small apologetic noise.", "Old Bubbles hums along. Slightly off key."]
const REST_COLOUR := "#5ed36a"

var room: Node3D
var jars := {}          # thing -> herb
var table_thing := -1
var pot_thing := -1
var book_thing := -1
var mix := []
var book := []
var bottles := []
var dish: MeshInstance3D
var liquid: StandardMaterial3D
var settle_at := 0.0
var clock := 0.0
var ladder_thing := -1
var drawers := {}       # thing -> its root node, for the drawers on the curved wall
var rolling := false    # the ladder is moving out of a drawer's way

func setup(r: Node3D) -> void:
	room = r
	for i in room.data.ix.size():
		var label: String = room.data.ix[i].label
		for h in HERBS:
			if label.begins_with("Measure some %s " % h[0]):
				jars[i] = h
		if label.begins_with("The brewing table"):
			table_thing = i
		elif label == "Stir Old Bubbles":
			pot_thing = i
		elif label == "Read the recipe book":
			book_thing = i
		elif label.begins_with("Roll the ladder"):
			ladder_thing = i
		elif label == "Open a drawer" and room.data.ix[i].has("root"):
			drawers[i] = room.nodes.get(room.data.ix[i].root)
	# what was brewed on earlier visits (not during a self-check)
	if not Slot.testing(room) and FileAccess.file_exists("user://potion_book.json"):
		var saved = JSON.parse_string(FileAccess.get_file_as_string("user://potion_book.json"))
		if saved is Array:
			book = saved
	var named: Dictionary = room.data.named
	var old = room.nodes.get(named.get("oldLiquid", ""))
	if old is MeshInstance3D and old.mesh.surface_get_material(0) is StandardMaterial3D:
		liquid = old.mesh.surface_get_material(0).duplicate()
		old.set_surface_override_material(0, liquid)
	var table: Node3D = _table()
	if table != null:
		for c in table.get_children():
			if c is MeshInstance3D and c.position.distance_to(Vector3(0, 0.915, 0.12)) < 0.02:
				dish = c
	_labels()

func _table() -> Node3D:
	return room.nodes.get(room.data.ix[table_thing].get("root", "")) if table_thing >= 0 else null

func owns(i: int) -> bool:
	return jars.has(i) or i == table_thing or i == pot_thing or (drawers.has(i) and not rolling and _behind_ladder(i))

## The rolling ladder leans on the drawer wall, and the web lets a drawer behind it slide out through its rungs.
## Here the ladder rolls along its rail out of the way first, then the drawer opens.
func _behind_ladder(i: int) -> bool:
	if ladder_thing < 0 or drawers[i] == null or room.busy(ladder_thing):
		return false
	var lad: Node3D = room.nodes.get(room.data.ix[ladder_thing].get("root", ""))
	if lad == null:
		return false
	var box := AABB()
	var first := true
	for m in lad.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var d: Vector3 = drawers[i].global_position - box.get_center()
	return Vector2(d.x, d.z).length() < 0.5

func _labels() -> void:
	for i in jars:
		room.labels[i] = "Measure some %s into the dish (%d/3)" % [jars[i][0], mix.size()]
	if table_thing >= 0:
		room.labels[table_thing] = "Tip out the mixing dish" if not mix.is_empty() else "The brewing table: jars of herbs and a mixing dish"
	if pot_thing >= 0:
		room.labels[pot_thing] = "Pour the dish into Old Bubbles and brew" if not mix.is_empty() else "Stir Old Bubbles"
	if book_thing >= 0:
		var steps: Array = room.data.ix[book_thing].steps
		for s in steps:
			for e in s.events:
				if e.type != "read":
					continue
				if not e.has("fixed"):
					e.fixed = (e.pages[0] as String).split("Brewed by you")[0]
				var text: String = e.fixed + "Brewed by you[/b]\n\n"
				if book.is_empty():
					text += "[i]Blank so far. Measure herbs from the jars on the brewing table, pour them into Old Bubbles, and the page fills itself.[/i]"
				for b in book:
					text += "[b][color=%s]%s[/color][/b]\nGives %s. [i]Written in automatically.[/i]\n\n" % [b.col, b.name, b.fx]
				e.pages = [text]

## for the clip check: what gets out of the way before thing i moves
func steps_aside(i: int) -> Array:
	if not drawers.has(i) or ladder_thing < 0:
		return []
	var lad: Node3D = room.nodes.get(room.data.ix[ladder_thing].get("root", ""))
	return [] if lad == null else [lad] + lad.find_children("*", "", true, false)

func take(i: int) -> void:
	if drawers.has(i):
		rolling = true
		room.use(ladder_thing)
		await get_tree().create_timer(1.7).timeout
		room.use(i)
		rolling = false
		return
	if jars.has(i):
		var h: Array = jars[i]
		if mix.size() >= 3:
			room.say("The dish is full. Pour it into Old Bubbles first.", 3.6)
		else:
			mix.append(h[0])
			room.sfx("paper/paper_handle", 0, -6.0, 0.7)
			_tint(dish, Color(h[1]))
			room.say("A pinch of %s in the dish (%d/3). Now add more, or pour it into Old Bubbles." % [h[0], mix.size()], 3.6)
	elif i == table_thing:
		if mix.is_empty():
			room.say("Measure up to three herbs into the dish, then pour them into Old Bubbles.", 3.6)
		else:
			mix = []
			room.say("You tip the dish back into its jars, more or less.", 3.6)
	elif mix.is_empty():
		room.sfx("tea/spoon_stir", 0, -2.0, 1.0)
		room.say(STIRRING.pick_random(), 3.6)
	else:
		_brew()
	_labels()

func _tint(node: MeshInstance3D, c: Color) -> void:
	if node == null:
		return
	var m := node.get_active_material(0).duplicate() as StandardMaterial3D
	if m == null:
		return
	m.albedo_color = c
	node.set_surface_override_material(0, m)

func _brew() -> void:
	var ids := mix.duplicate()
	ids.sort()
	var key := "+".join(PackedStringArray(ids))
	var picks := ids.map(func(id): return HERBS.filter(func(h): return h[0] == id)[0])
	mix = []
	room.sfx("tea/spoon_stir", 0, -2.0, 1.0)
	var col := Color(0, 0, 0)
	for p in picks:
		col += Color(p[1]) / float(picks.size())
	col.a = 1.0
	var same: bool = ids.size() == 3 and ids[0] == ids[2]
	var known = KNOWN.get(key)
	var target: Color = Color(known[1]) if known != null else col
	room.say("You pour the dish in and stir. Old Bubbles thinks it over…", 2.6)
	var tw := create_tween()
	if liquid != null:
		tw.tween_property(liquid, "albedo_color", target.darkened(0.15), 2.6)
		if liquid.emission_enabled:
			tw.parallel().tween_property(liquid, "emission", target.darkened(0.3), 2.6)
	else:
		tw.tween_interval(2.6)
	await tw.finished
	if same:
		room.sfx("foley/wardrobe_door", 0, -8.0, 1.6)
		room.say("Three of the same? Old Bubbles hiccups a cloud of pink smoke and your hair glows faintly for a moment. Harmless. Quite pretty.", 5.0)
		settle_at = clock + 6.0
		return
	var brew_name: String = known[0] if known != null else " and ".join(PackedStringArray(picks.map(func(p): return p[0]))) + " Brew"
	var effects := []
	for p in picks:
		if not p[2] in effects:
			effects.append(p[2])
	var fx := " and ".join(PackedStringArray(effects))
	var fresh := not book.any(func(b): return b.key == key)
	if fresh:
		book.append({"key": key, "name": brew_name, "fx": fx, "col": "#" + target.to_html(false)})
		if not Slot.testing(room):
			var f := FileAccess.open("user://potion_book.json", FileAccess.WRITE)
			f.store_string(JSON.stringify(book))
	_bottle(target)
	room.sfx("candle/wick_catch", 0, -6.0, 1.0)
	room.say("✦ Brewed: %s (%s). %s A bottle joins the row on the table." % [brew_name, fx, "Written into your recipe book." if fresh else "Already in your recipe book."], 6.0)
	settle_at = clock + 25.0
	_labels()

# K.bottle in web/towers/kit.js: glass, what is in it, and a cork
func _bottle(c: Color) -> void:
	var table := _table()
	if table == null:
		return
	var n := bottles.size() % 8
	var b := Node3D.new()
	b.position = Vector3(-0.85 + n * 0.24, 0.955, 0.1)
	for part in [[0.05, 0.13, 0.066, Color(0.81, 0.91, 0.88, 0.3), 0.0], [0.045, 0.095, 0.052, Color(c.r, c.g, c.b, 0.85), 0.4],
			[0.022, 0.06, 0.15, Color(0.81, 0.91, 0.88, 0.3), 0.0], [0.015, 0.026, 0.19, Color(0.54, 0.42, 0.27, 1.0), 0.0]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = part[0]
		mesh.bottom_radius = part[0]
		mesh.height = part[1]
		var m := StandardMaterial3D.new()
		m.albedo_color = part[3]
		m.roughness = 0.15
		if part[3].a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if part[4] > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = part[4]
		var i := MeshInstance3D.new()
		i.mesh = mesh
		i.material_override = m
		i.position.y = part[2]
		b.add_child(i)
	table.add_child(b)
	bottles.append(b)
	if bottles.size() > 8:
		bottles.pop_front().queue_free()

func _process(dt: float) -> void:
	clock += dt
	if settle_at > 0.0 and clock > settle_at:
		settle_at = 0.0
		if liquid != null:
			create_tween().tween_property(liquid, "albedo_color", Color(REST_COLOUR).darkened(0.2), 3.0)

func check(t: Node) -> void:
	room.set_mood(0)
	var first: Array = jars.keys()
	first.sort()
	t.ok("six herb jars", jars.size() == 6, jars.size())
	# every herb: aim at its jar, measure it with E, pour, and see it brewed
	for i in first:
		var herb: String = jars[i][0]
		var seen: bool = t.find_spot(i)
		t.ok("can be looked at: the %s jar" % herb, seen)
		t.ok("no jar answers for the table: " + herb, not room.player.meshes[table_thing].any(func(m): return m in room.player.meshes[i]))
		await t.frames(2)
		await t.tap(KEY_E)
		await t.wait(0.3)
		t.ok("E measures " + herb, mix == [herb], mix)
		var before := book.size()
		t.find_spot(pot_thing)
		await t.frames(2)
		await t.tap(KEY_E)
		await t.wait(3.5)
		t.ok("a %s brew completes" % herb, mix.is_empty() and book.size() == before + 1 and book[-1].key == herb, room.toast.text)
	t.ok("the brewing table can still be looked at", t.find_spot(table_thing))
	for b in bottles:
		b.queue_free()
	bottles.clear()
	book.clear()
	_labels()
	# lavender and chamomile make the sleeping draught
	for want in ["chamomile", "lavender"]:
		for i in jars:
			if jars[i][0] == want:
				t.find_spot(i)
				await t.frames(2)
				await t.tap(KEY_E)
				await t.wait(0.3)
	t.ok("two herbs go in the dish", mix.size() == 2, mix)
	t.ok("Old Bubbles asks to be poured into", str(room.labels[pot_thing]).begins_with("Pour"))
	var found_: bool = t.find_spot(pot_thing)
	t.ok("Old Bubbles can be looked at", found_)
	await t.frames(2)
	await t.shot("brew_pour")
	await t.tap(KEY_E)
	await t.wait(3.5)
	t.ok("the sleeping draught is brewed", book.size() >= 1 and book.any(func(b): return b.name == "Sleep-Easy Draught"), room.toast.text)
	t.ok("a bottle joins the row", bottles.size() == 1)
	await t.shot("brew_done")
	t.find_spot(book_thing)
	await t.frames(2)
	await t.tap(KEY_E)
	await t.wait(1.0)
	t.ok("the recipe book has it", room.panel.visible and room.page.text.contains("Sleep-Easy Draught"))
	await t.shot("brew_book")
	await t.tap(KEY_E)
	t.find_spot(first[0])
	await t.frames(2)
	await t.tap(KEY_E)
	await t.wait(0.3)
	t.find_spot(table_thing)
	await t.frames(2)
	await t.tap(KEY_E)
	await t.wait(0.3)
	t.ok("the dish tips out", mix.is_empty())
	for k in 3:
		take(first[0])
	t.find_spot(pot_thing)
	await t.frames(2)
	await t.tap(KEY_E)
	await t.wait(3.5)
	t.ok("three of a kind only makes pink smoke", room.toast.text.contains("Three of the same") and bottles.size() == 1)
