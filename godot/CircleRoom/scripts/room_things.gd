extends Node
## The circle room's look-at-and-press-E things beyond the folding furniture: the registry, the sounds, the pages you read,
## sitting down, and the quiet hints. Ported from `things`, findThing(), read() and LIFE in web/bedroom/playable.html.
## The things themselves are in room_fire.gd (matches, candles, stove, kettle), room_cozy.gd (bench, turning shelf, shell,
## seats, tea, wash stand) and room_nook.gd (the green book, the pocket room, the hidden panel in the den).

const CENTRE := Vector2(1.36, 1.2)    # the middle of the tower, in the world

var room
var me                  # walker.gd
var list: Array = []    # {id, pos: Callable, range, label: Callable ("" = nothing to do), act: Callable, wide, pri, flat}
var fire                # room_fire.gd
var cozy                # room_cozy.gd
var nook                # room_nook.gd
var reading := ""
var seat: Dictionary = {}      # {id, eye: Callable, look: Callable, out: Vector2, ok: Callable}
var page: PanelContainer
var page_text: RichTextLabel
var veil: ColorRect
var hint_t := 0.0
var hint_next := 240.0
var hint_seen := {}
var last_sound := ""

const WORDS := {
	"letter": "[i]Dear M.,[/i]\n\nYou asked what it is like here. It rains. I mean that as praise.\n\nMy room is the top of a tower, round as a teacup, with a ring of books above my head and a ladder that rolls along it. At night the ceiling shows stars whatever the weather is doing above it.\n\nThere is a maid here, an elf, who reads by the little window and pretends she has not noticed me come up. And a tea mage who keeps the stove, and reads the leaves, and will not say what she saw in mine.\n\nI meant to tell you about the",
	"journal": "[i]Top of the tower, under the cone of slates. Evening.[/i]\n\nRain since noon. The roof takes it the way a drum takes a brush.\n\nThe stove is laid but not lit. Matches in my pocket, two candles already going on the sills.\n\nFound on my pillow: one hairpin, silver, a small wren on the end of it. I have not asked whose.\n\nThe room keeps its furniture in the walls. The bed rolls out of one, the desk folds out of another, and up in the kitchen the tea table rises through the rug when it is asked nicely.\n\nFrom the big window: four sea stacks, one lighthouse, no horizon at all.",
	"nookNote": "[i]On a scrap of cream paper, folded twice.[/i]\n\nIf you are reading this you have been very patient with the shelves, or very nosy, and I approve of both.\n\nSit. The chair is better than it looks. The lantern has never needed oil and I have stopped asking why.\n\nTake a cup from the tin if you like. Leave the book open at your page. Leave the door as you found it, so the next person gets to be surprised.",
	"nookTin": "[i]A round tin, half full, a card tucked under the lid.[/i]\n\n[b]Fog and ginger.[/b] Black tea, dried ginger, a few lavender buds, one curl of orange peel.\n\nBrew on the third wet afternoon of the week. Steep until the window fogs, then a little longer.",
}

# vague nudges toward what has not been found yet, only after a long quiet spell (the web room's SECRETS)
const SECRETS := [
	{"id": "gallery", "elenwe": ["The books up on the gallery lean as they please. One of them seems to lean on purpose.", "Some shelves are only shelves. Up on the gallery, I am less certain."], "juniper": ["The gallery feels like it's holding its breath. Does it feel like that to you?", "Have you been all the way up the ladder yet? I'd look at the books. Just look."]},
	{"id": "den", "elenwe": ["The curved wall by the blue door sounds different from the others. Walls like to be asked politely.", "Rooms keep a little more of themselves than they show."], "juniper": ["Knock on the round wall sometime! Walls like attention. I knocked once and it knocked back. ...I think it was the pipes.", "There is a place by the blue door where the wall is shyer than the rest."]},
	{"id": "bench", "elenwe": ["There is a stretch of panelling near the desk that looks far too pleased with itself.", "I have long suspected that panelling of having something to say."], "juniper": ["The wall between the desk and the cushion cupboard looks like it has a drawer's worth of secrets.", "Press on things! Gently! Between the desk and the cushions, maybe."]},
	{"id": "box", "elenwe": ["The little shelf by the blue door hums sometimes when nobody is near it.", "Tunes tend to wait where they were last put away."], "juniper": ["Sometimes I hear a tune in here and nobody is playing anything. It's a very shy tune.", "The turning shelf by the blue door has a middle that likes to go round."]},
]

# the web room's plan coordinates (x, height, z) to the world: W3()
static func plan(px: float, y: float, pz: float) -> Vector3:
	return Vector3(CENTRE.x + pz, y, CENTRE.y - px)

# a point in an alcove or window recess whose bearing is th degrees: recW()
static func recess(th: float, x: float, y: float, z: float) -> Vector3:
	var a := PI / 2.0 - deg_to_rad(th)
	return plan(x * cos(a) + z * sin(a), y, -x * sin(a) + z * cos(a))

func setup(r) -> void:
	room = r
	me = room.player
	_ui()
	fire = load("res://scripts/room_fire.gd").new()
	add_child(fire)
	fire.setup(self)
	cozy = load("res://scripts/room_cozy.gd").new()
	add_child(cozy)
	cozy.setup(self)
	nook = load("res://scripts/room_nook.gd").new()
	add_child(nook)
	nook.setup(self)
	# the two things on the desk
	for t in [["letter", recess(0, -0.19, 0.8, 2.53), "read the letter"], ["journal", recess(0, 0.14, 0.8, 2.53), "open the journal"]]:
		var which: String = t[0]
		var words: String = t[2]
		add(which, at(t[1]), 1.6, func(): return words if room.parts.desk.t > 0.9 else "", func(): read(which))

static func at(p: Vector3) -> Callable:
	return func(): return p

func add(id: String, pos: Callable, reach: float, label: Callable, act: Callable, extra := {}) -> void:
	var t := {"id": id, "pos": pos, "range": reach, "label": label, "act": act, "wide": false, "pri": 0.0, "flat": false}
	t.merge(extra, true)
	list.append(t)

func find(id: String) -> Dictionary:
	for t in list:
		if t.id == id:
			return t
	return {}

# ---------------------------------------------------------------- the walker's hooks
# the web's score for a thing: looked at, near, and a little for its own weight; -INF when out of reach or out of sight
func score(p: Vector3, reach: float, wide: bool, pri: float, flat: bool) -> float:
	var d: Vector3 = p - me.position
	var ahead: Vector3 = -me.global_basis.z
	if flat:
		d.y = 0.0
		ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	if d.length() > reach:
		return -INF
	var dot := d.normalized().dot(ahead)
	if dot < (0.35 if wide else 0.6):
		return -INF
	return dot - d.length() * 0.15 - (0.25 if wide else 0.0) + pri

# `other` is what the walker itself would offer (furniture, ladder, bed, people, the hairpin): whichever scores higher wins
func pick(other: String) -> String:
	var best := ""
	var top := -INF
	for t in list:
		var s := score(t.pos.call(), t.range, t.wide, t.pri, t.flat)
		if s > top and t.label.call() != "":
			best = t.id
			top = s
	if best != "" and other != "" and _other_score(other) >= top:
		return other
	if not seat.is_empty() and best == "" and other == "":
		return "stand"
	return best if best != "" else other

func _other_score(k: String) -> float:
	var d := Vector3()
	var flat := false
	if room.NAMES.has(k):
		var head: Vector3 = room.person_pos(k) + Vector3(0, 1.0, 0)
		if room.folk != null and room.folk.figures.has(k):
			head = room.together.eyes_of(k)
		d = head - me.position
	elif k == "bed":
		d = Vector3(-1.9, 0.7, 1.2) - me.position
	elif k == "ladder":
		d = me.ladder_point() - me.position
		flat = true
	elif room.parts.has(k) and room.parts[k].pos != null:
		d = room.parts[k].pos - me.position
	else:
		return INF      # the hairpin and violet are picked only when looked at squarely
	var ahead: Vector3 = -me.global_basis.z
	if flat:
		d.y = 0.0
		ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	return d.normalized().dot(ahead) - d.length() * 0.15 - (0.25 if k in ["tea", "bed"] else 0.0) + (0.3 if k == "ladder" else 0.0)

func words(id: String) -> String:
	if id == "stand":
		return "get up"
	var t := find(id)
	return "" if t.is_empty() else t.label.call()

func use(id: String) -> bool:
	if id == "stand":
		stand()
		return true
	var t := find(id)
	if t.is_empty():
		return false
	if t.label.call() != "":
		t.act.call()
	return true

# true while something holds you still: a page, or a seat. The walker then leaves its own walking alone.
func holding() -> bool:
	return reading != "" or not seat.is_empty() or (nook != null and nook.fading)

# ---------------------------------------------------------------- sitting
func sit(s: Dictionary) -> void:
	if not seat.is_empty():
		return
	seat = s
	seat["settle"] = 1.4
	seat["was_yaw"] = me.yaw
	sound("cloth_blanket_1.ogg", -8.0)
	var p: Vector3 = s.eye.call()
	me.pos = Vector2(p.x, p.z)

func stand(quiet := false) -> void:
	if seat.is_empty():
		return
	var s := seat
	seat = {}
	if s.has("out"):
		me.pos = s.out
	me.pos = me.collide(me.pos)
	me.floor_y = me.floor_at(me.pos)
	if not quiet:
		sound("cloth_blanket_1.ogg", -8.0)

# one frame of being held still, called by the walker
func hold(dt: float) -> void:
	if reading != "" or seat.is_empty():
		return
	var s := seat
	if not s.ok.call():
		stand(true)
		return
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		if Slot.down(self, k):
			stand()
			return
	var eye: Vector3 = s.eye.call()
	me.position = me.position.lerp(eye, minf(1.0, dt * 4.0))
	me.floor_y = eye.y - me.EYE
	if s.settle > 0.0:
		s.settle -= dt
		var to: Vector3 = s.look.call() - me.position
		var k := 1.0 - exp(-4.0 * dt)
		me.yaw = lerp_angle(me.yaw, atan2(-to.x, -to.z), k)
		me.pitch = lerpf(me.pitch, atan2(to.y, Vector2(to.x, to.z).length()), k)
	me.rotation = Vector3(me.pitch, me.yaw, 0)

func _input(e: InputEvent) -> void:
	if reading != "":
		var key: bool = e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_E, KEY_ENTER, KEY_ESCAPE]
		if key or (e is InputEventMouseButton and e.pressed):
			close_page()
		if e is InputEventKey or e is InputEventMouseButton:
			get_viewport().set_input_as_handled()
	elif not seat.is_empty() and e is InputEventMouseMotion and e.relative.length() > 2.0:
		seat["settle"] = 0.0      # a look of your own ends the settling

# ---------------------------------------------------------------- pages, sounds, the fade
# one of them remarks on what you have just done, if they have a line for it
func noticed(what: String) -> void:
	if room.together != null and room.together.has_method("noticed"):
		room.together.noticed(what)

# a touch of something that is hers
func touched(who: String, what: String) -> void:
	if room.together != null and room.together.has_method("touched"):
		room.together.touched(who, what)

func _ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	page = PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.91, 0.87, 0.76)
	paper.set_content_margin_all(32)
	paper.set_corner_radius_all(4)
	page.add_theme_stylebox_override("panel", paper)
	page.anchor_left = 0.27
	page.anchor_right = 0.73
	page.anchor_top = 0.12
	page.anchor_bottom = 0.86
	page.visible = false
	layer.add_child(page)
	page_text = RichTextLabel.new()
	page_text.bbcode_enabled = true
	page_text.add_theme_color_override("default_color", Color(0.17, 0.12, 0.09))
	page_text.add_theme_font_size_override("normal_font_size", 19)
	page_text.add_theme_font_size_override("italics_font_size", 17)
	page_text.add_theme_font_size_override("bold_font_size", 19)
	page.add_child(page_text)

func read(which: String) -> void:
	reading = which
	page_text.text = WORDS[which] + "\n\n[i]E, or a click, puts it down.[/i]"
	page.visible = true
	if which == "journal":      # a book falls open; the rest are loose sheets
		turn_page()
	else:
		sound("wings/paper/paper_handle.ogg", -10.0)
	noticed(which)

func close_page() -> void:
	if reading != "":
		sound("book_close.ogg" if reading == "journal" else "wings/paper/paper_handle.ogg", -15.0)
	reading = ""
	page.visible = false

func turn_page() -> void:
	sound("wings/paper/page_turn_%d.ogg" % randi_range(1, 3), -10.0)

# a one-shot, at a place in the room or everywhere
func sound(file: String, db := 0.0, at_pos = null) -> void:
	last_sound = file
	var p: Node
	if at_pos == null:
		p = AudioStreamPlayer.new()
	else:
		p = AudioStreamPlayer3D.new()
		p.position = at_pos
		p.unit_size = 1.5
		p.max_db = 0.0
	var s: AudioStream = load("res://audio/" + file)
	if s is AudioStreamOggVorbis:
		s.loop = false
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# ---------------------------------------------------------------- hints
func found(id: String) -> bool:
	match id:
		"gallery": return nook.open or nook.inside
		"den": return nook.panel_open or nook.panel_found
		"bench": return cozy.bench.on
		"box": return cozy.box.on
	return false

func nudge() -> bool:
	var left := SECRETS.filter(func(s): return not found(s.id))
	if left.is_empty():
		return false
	left.sort_custom(func(a, b): return hint_seen.get(a.id, 0) < hint_seen.get(b.id, 0))
	var s: Dictionary = left[0]
	var who: String = ["elenwe", "juniper"].pick_random()
	var n: int = hint_seen.get(s.id, 0)
	hint_seen[s.id] = n + 1
	room.speech.text = "%s   %s" % [room.NAMES[who], s[who][n % s[who].size()]]
	room.speech.modulate.a = 1.0
	room.speech_t = 6.0
	if room.folk != null:
		room.folk.talk(who)
	return true

func _process(dt: float) -> void:
	if room == null or Slot.has(self, "--nohints") or reading != "" or not seat.is_empty() or me.occupied():
		return
	hint_t += dt
	if hint_t > hint_next:
		hint_t = 0.0
		hint_next = randf_range(300.0, 420.0)
		nudge()
