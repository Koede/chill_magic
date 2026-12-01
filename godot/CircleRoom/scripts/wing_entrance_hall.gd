extends Node
## The Entrance Hall's own moving parts (web/entrance-hall/room.js): the oak stair you walk up, the founders' portrait
## that wants their names and swings aside, the winched lantern, the compass needle, the guest book you sign, the rain
## at the great doors. Everything else plays back from the export.

const DOORS := 0
const FOUNDERS := 1
const PASSAGE := 2
const FLAME := 8
const ROSE := 9
const TUBE := 12
const BOOK := 13
const GLASS := 14
const RIDES := [16, 17]      # the exporter's filmed stair: here you walk it
const GY := 3.4              # the gallery floor
const STAIR := [8.15, 9.45, 5.0, 1.5]     # x from and to, foot z, head z
const ROWS := [[0, 1.44, 5.04], [1, 1.1, 1.6]]   # the stair's part of each floor: level, z from, z to
const SAVE := "user://entrance_hall.cfg"
const MUMBLE := "One of the founders shifts in the frame and mumbles something about tea."

var room: Node3D
var me: Camera3D
var was_floor := 0.0
var open := 0.0              # how far the portrait has swung
var opening := false
var faces := []              # the portrait asleep, eyes open, yawning
var canvas: MeshInstance3D
var face_t := 0.0
var idle := 6.0
var asked := false
var needle := 0.4
var needle_to := 0.4
var glass := 0
var signing := false
var signed := []
var storm := 0.0
var ask_box := PanelContainer.new()
var line := LineEdit.new()

func setup(r: Node3D) -> void:
	room = r
	me = r.player
	process_priority = 1      # after you have moved
	_stair()
	_words()
	_faces()
	_rain()
	_ask()
	# what moves with the lantern or sways in the web room was saved as swaying: it is worked out here instead
	for n in ["n352", "n362", "n363", "n364", "n365"]:
		room.sways.erase(n)
	room.spins = room.spins.filter(func(s): return s.id != "n3")
	var f := ConfigFile.new()
	if not Slot.testing(self) and f.load(SAVE) == OK:
		signed = f.get_value("book", "signed", [])
	_book()

# --- the oak stair: part of the floor, its height a ramp between the hall and the gallery

func _stair() -> void:
	var g: Dictionary = room.data.grid
	for r in ROWS:
		g.levels[r[0]].cells = _patched(g.levels[r[0]].cells, g, r)
	for t in room.data.ix:      # the floors the great doors bring have the stair as well
		for s in t.steps:
			if s.has("grid"):
				for r in ROWS:
					s.grid[r[0]] = _patched(s.grid[r[0]], g, r)
	var heights := []
	for j in int(ceil(g.nz / 2.0)):
		for i in int(ceil(g.nx / 2.0)):
			var x: float = i * g.cell * 2.0
			var z: float = j * g.cell * 2.0
			var on: bool = x > 7.9 and x < 9.8 and z > 1.5 and z < 5.2
			heights.append(GY * clampf((STAIR[2] - z) / (STAIR[2] - STAIR[3]), 0.0, 1.0) if on else 0.0)
	g.heights = heights
	for i in RIDES:
		room.enabled[i] = false
		room.data.enabled[i] = false

func _patched(cells: String, g: Dictionary, r: Array) -> String:
	for j in range(roundi(r[1] / g.cell), roundi(r[2] / g.cell) + 1):
		for i in range(roundi(STAIR[0] / g.cell), roundi(STAIR[1] / g.cell) + 1):
			cells[j * int(g.nx) + i] = "1"
	return cells

## at the stair's head the hall's floor hands you to the gallery's, and back
func _floors() -> void:
	var to: int = me.level
	if me.pos.x > STAIR[0] - 0.1:
		if me.level == 0 and me.pos.y < 1.52 and me.pos.y > 1.3:      # 1.52: where the saved heights change cell
			to = 1
		elif me.level == 1 and me.pos.y >= 1.52:
			to = 0
	if to != me.level and me.ride.is_empty():
		me.level = to
		me.floor_y = was_floor
		me._place(0.016)
	was_floor = me.floor_y

# --- words and sounds the export could not keep

func _words() -> void:
	for t in room.data.ix:
		for s in t.steps:
			s.events = s.events.filter(func(e): return e.get("text", "") != MUMBLE)
			# a note and a discovery at the same moment: say both
			var found = null
			var note = null
			for e in s.events:
				if e.type == "secret":
					found = e
				elif e.type == "toast" and float(e.t) < 0.1:
					note = e
			if found != null and note != null:
				found.text = note.text + "\n" + found.text
				s.events.erase(note)
			for e in s.events:
				if "boots" in e.get("text", ""):
					e.t = s.dur
	for i in [ROSE, TUBE, GLASS]:
		for s in room.data.ix[i].steps:
			s.events.push_front({"t": 0.0, "type": "sfx", "name": "../cup_clink_1", "db": -8.0, "rate": 1.8 if i == GLASS else 0.65})
	for s in room.data.ix[FLAME].steps:
		if str(s.label).begins_with("snuff"):
			s.events.push_front({"t": 0.0, "type": "sfx", "name": "candle/candle_blow_out", "db": -6.0, "rate": 1.0})

## a discovery is only one the first time; after that the thing says its plain words again
func secret(text: String) -> void:
	for t in room.data.ix:
		for s in t.steps:
			var events := []
			for e in s.events:
				if e.type == "secret" and e.text == text:
					events.append({"t": e.t, "type": "toast", "text": text.get_slice("\n[font_size", 0)})
				else:
					events.append(e)
			s.events = events

func used(i: int, _step: Dictionary) -> void:
	if i == ROSE:
		needle_to = -1.15 if needle_to > 0.0 else 0.4
	elif i == BOOK:
		signing = signed.is_empty()
	elif i == GLASS:
		glass += 1
		if glass == 2:      # from the third piece on
			for s in room.data.ix[GLASS].steps:
				s.events = [s.events[0], {"t": 0.0, "type": "toast", "text": "The bowl is still exactly as full. It never empties."}]

func _book() -> void:
	for s in room.data.ix[BOOK].steps:
		for e in s.events:
			if e.type == "read":
				if not e.has("plain"):
					e.plain = e.pages[0]
				var text: String = e.plain
				for d in signed:
					text += "\n• [i]You, %s[/i]\nHere, and glad of it.\n" % d
				e.pages = [text if not signed.is_empty() else text + "\n\n[i]E signs it and closes it.[/i]"]

# --- the founders

func owns(i: int) -> bool:
	return i == FOUNDERS

func take(_i: int) -> void:
	if opening:
		room.say("“Mind the steps,” murmurs Ingrid, without opening her eyes.", 3.8)
		return
	if not asked:
		asked = true
		_face(1, 2.4)
		room.say("One eye opens. “Names,” the portrait mumbles. “If you’re asking politely… all of them.”", 5.2)
	ask_box.visible = true
	line.text = ""
	Slot.hold(self, true)
	line.grab_focus.call_deferred()

func _ask() -> void:
	ask_box.add_theme_stylebox_override("panel", room._card(Color(0.85, 0.72, 0.47)))
	var rows := VBoxContainer.new()
	var title := Label.new()
	title.text = "Say the three founders’ names"
	room._label(title, 20)
	rows.add_child(title)
	line.custom_minimum_size = Vector2(420, 0)
	line.add_theme_font_size_override("font_size", 20)
	rows.add_child(line)
	var foot := Label.new()
	foot.text = "Enter to say them, Esc to leave them dozing"
	room._label(foot, 14)
	rows.add_child(foot)
	ask_box.add_child(rows)
	room.ui.add_child(ask_box)
	ask_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ask_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ask_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	ask_box.visible = false
	line.text_submitted.connect(speak)

func _shut_ask() -> void:
	ask_box.visible = false
	line.release_focus()
	Slot.hold(self, false)

func _input(e: InputEvent) -> void:
	if ask_box.visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_shut_ask()

func speak(text: String) -> void:
	_shut_ask()
	var t := text.to_lower()
	var right := false
	for names in [["ansel", "ingrid", "corin"], ["wren", "marrow", "sallow"]]:
		right = right or names.all(func(n): return n in t)
	if right:
		opening = true
		_face(1, 0.0)
		room.labels[FOUNDERS] = "look at the founders"
		room.sfx("foley/rocking_chair_creak_1", 0, -4.0, 1.0)
		room.sfx("foley/door_creak_open", 0, -8.0, 1.0)
		room._event({"type": "secret", "text": "The founders open their eyes and, with a sigh, swing aside on a hidden hinge. Behind them, a stair goes down.\n[font_size=15][i]noted in your journal[/i][/font_size]",
			"journal": "Portrait passage: say the founders' names (carved on the library hearth). A stair down to the courtyard."})
	elif t.strip_edges() != "":
		_face(2, 2.6)
		room.say("“Mmm?” The portrait yawns. “Not quite. Try… all three. Gently.”", 4.8)

# the web room repaints the portrait's eyes and mouths; the same three faces are painted here over the saved picture
func _faces() -> void:
	canvas = room.nodes.get("n479")
	if canvas == null:
		return
	var m: BaseMaterial3D = canvas.mesh.surface_get_material(0).duplicate()
	canvas.set_surface_override_material(0, m)
	var base: Image = m.albedo_texture.get_image()
	if base.is_compressed():
		base.decompress()
	base.convert(Image.FORMAT_RGBA8)
	var k := base.get_width() / 512.0
	for state in 3:
		var img: Image = base.duplicate()
		for f in [[0.5, 0.18], [0.2, 0.3], [0.8, 0.3]]:
			var c := Vector2(512.0 * f[0], 692.0 * f[1])
			if state == 1:
				var skin := img.get_pixelv(Vector2i(((c + Vector2(0, 52)) * k).round()))
				for dx in [-18.0, 18.0]:
					var at := c + Vector2(dx, 66)
					_oval(img, (at + Vector2(0, 1)) * k, Vector2(11, 9) * k, skin)
					_oval(img, at * k, Vector2(8, 5) * k, Color8(232, 224, 208))
					_oval(img, at * k, Vector2(3.2, 3.2) * k, Color8(42, 31, 20))
			elif state == 2:
				_oval(img, (c + Vector2(0, 94)) * k, Vector2(8, 11) * k, Color8(74, 26, 20))
		img.generate_mipmaps()
		faces.append(ImageTexture.create_from_image(img))

func _oval(img: Image, at: Vector2, r: Vector2, c: Color) -> void:
	for y in range(int(at.y - r.y), int(at.y + r.y) + 2):
		for x in range(int(at.x - r.x), int(at.x + r.x) + 2):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and pow((x - at.x) / r.x, 2) + pow((y - at.y) / r.y, 2) <= 1.0:
				img.set_pixel(x, y, c)

func _face(state: int, seconds: float) -> void:
	if not faces.is_empty():
		canvas.get_surface_override_material(0).albedo_texture = faces[state]
	face_t = seconds

# --- the rain past the great doors

func _rain() -> void:
	var node = room.nodes.get("n346")
	if node == null or room.data.lines.is_empty():
		return
	for c in node.get_children():
		c.queue_free()
	var p: PackedFloat32Array = room.floats(room.data.lines[0].pos)
	var pts := PackedVector3Array()
	var colours := PackedColorArray()
	for i in p.size() / 6:
		var speed := randf()
		for e in 2:
			pts.append(Vector3(p[i * 6 + e * 3], p[i * 6 + e * 3 + 1], p[i * 6 + e * 3 + 2]))
			colours.append(Color(clampf(p[i * 6 + 1] / 6.0, 0.0, 1.0), speed, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid vertex() { float y = COLOR.r * 6.0; VERTEX.y += mod(y - TIME * (6.0 + COLOR.g * 5.0), 5.0) - y; }\nvoid fragment() { ALBEDO = vec3(0.45, 0.52, 0.62); ALPHA = 0.35; }\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.extra_cull_margin = 5.0
	node.add_child(i)

# --- every frame

func _process(dt: float) -> void:
	_floors()
	# the portrait
	open += ((1.0 if opening else 0.0) - open) * minf(1.0, dt * 1.6)
	room.nodes.n478.rotation.y = -smoothstep(0.0, 1.0, open) * 1.9
	room.lights.n493.light_energy = open * 4.0 / PI * room.tune.light
	room.lights.n493.visible = open > 0.02
	room.enabled[PASSAGE] = open > 0.8
	if face_t > 0.0:
		face_t -= dt
		if face_t <= 0.0:
			_face(0, 0.0)
	idle -= dt
	if idle < 0.0:
		idle = randf_range(7.0, 19.0)
		if not opening and face_t <= 0.0:
			_face(1, 0.9)
			if randf() < 0.3 and room.toast_t <= 0.0:
				room.say(MUMBLE, 3.0)
	# the lantern hangs on its chain, and its flames and light with it
	var y: float = room.nodes.n360.position.y * 2.0 - 7.6
	room.nodes.n352.position.y = y + sin(room.clock * 0.6) * 0.006
	room.nodes.n352.rotation = Vector3(cos(room.clock * 0.5) * 0.008, 0, sin(room.clock * 0.7) * 0.012 * (1.0 if y > 3.0 else 0.3))
	room.nodes.n362.position.y = y - 0.12
	room.nodes.n364.position.y = y - 0.11
	for n in ["n363", "n365"]:
		room.nodes[n].position.y = y - 0.1
	needle += (needle_to - needle) * minf(1.0, dt * 1.1)
	room.nodes.n3.rotation.y = needle + sin(room.clock * 0.8) * 0.01
	# signing the guest book
	if signing and not room.panel.visible and not room.busy(BOOK):
		signing = false
		var d := Time.get_date_dict_from_system()
		signed.append("%04d-%02d-%02d" % [d.year, d.month, d.day])
		_book()
		room.say("You write your name under the last entry and blot it with your sleeve.", 3.6)
		if not Slot.testing(self):
			var f := ConfigFile.new()
			f.set_value("book", "signed", signed)
			f.save(SAVE)
	# the rain outside, and the storm at the doors
	var ajar: float = absf(room.nodes.n255.rotation.y)
	room.nodes.n346.visible = ajar > 0.04
	if room.mood >= 0 and room.data.moods[room.mood].id == "storm" and not room.busy(DOORS) and ajar < 0.02:
		storm += dt
		var k := sin(storm * 29.0) * sin(storm * 3.1) * maxf(0.0, sin(storm * 0.4)) * 0.004
		room.nodes.n255.rotation.y = k
		room.nodes.n316.rotation.y = -k

# --- the room's own check, run by wing_check.gd

func check(c: Node) -> void:
	me.level = 0
	c.ok("founders can be looked at", c.find_spot(FOUNDERS), room.labels[FOUNDERS])
	await c.frames(2)
	await c.tap(KEY_E)
	c.ok("the founders ask for their names", ask_box.visible)
	await c.shot("ask")
	await c.tap(KEY_ESCAPE)
	c.ok("Esc leaves them dozing", not ask_box.visible and not opening)
	take(FOUNDERS)
	line.text_submitted.emit("Ansel")
	c.ok("one name is not enough", not opening and not ask_box.visible)
	c.ok("the passage is not offered yet", not room.enabled[PASSAGE])
	take(FOUNDERS)
	line.text_submitted.emit("Ansel, Ingrid and Corin")
	await c.wait(3.0)
	c.ok("all three names swing the portrait aside", open > 0.8 and room.enabled[PASSAGE], open)
	c.ok("the passage can be looked at", c.find_spot(PASSAGE))
	await c.shot("passage")
	# the stair, walked up and down
	me.level = 0
	me.pos = Vector2(8.8, 5.6)
	me._stand_height()
	me.yaw = 0.0
	me.pitch = 0.1
	var jump := 0.0
	var at := []
	await c.frames(3)
	var last: float = me.position.y
	var t := 0.0
	c.press(KEY_W, true)
	while t < 4.5:
		await c.frames(1)
		t += c.get_process_delta_time()
		var rate: float = absf(me.position.y - last) / clampf(c.get_process_delta_time(), 0.001, DebugFilm.max_step)
		if rate > jump:
			jump = rate
			at = [me.pos, me.level, me.floor_y]
		last = me.position.y
	c.press(KEY_W, false)
	await c.frames(2)
	c.ok("W walks up the oak stair to the gallery", me.level == 1 and absf(me.floor_y - GY) < 0.05, [me.pos, me.level, me.floor_y])
	c.ok("the climb is smooth (metres a second)", jump < 3.2, [jump, at])
	await c.shot("gallery")
	me.yaw = PI
	c.press(KEY_W, true)
	await c.wait(4.5)
	c.press(KEY_W, false)
	await c.frames(2)
	c.ok("and down again", me.level == 0 and absf(me.floor_y) < 0.05, [me.pos, me.level, me.floor_y])
	me.yaw = PI / 2.0
	me.pos = Vector2(8.8, 0.8)
	me.level = 1
	me._stand_height()
	c.press(KEY_W, true)
	await c.wait(7.0)
	c.press(KEY_W, false)
	c.ok("the gallery can be walked to its door", me.pos.x < 1.0 and me.level == 1, me.pos)
	c.ok("the guest book was signed", not signed.is_empty(), signed)
	me.level = 0
