extends Node
## The album: the pictures photo mode (scripts/photo_mode.gd) takes, kept between visits, and the leather book they live in,
## which lies on the desk in the circle room (look at it and press E, with the desk folded down).
##
## Pictures go in user://album/ as JPEGs, with album.json beside them (when, the weather, who was in it, the caption, the
## frame you chose). Nothing is read or written there while a self-check runs (Slot.testing): the checks use
## user://album_test/ and clear it first. Turn with the arrows (or A and D, or the D-pad), Tab changes the frame,
## Delete (twice) takes one out, O shows the folder, E, Esc or a click puts the book down.

const DIR := "user://album"
const TEST_DIR := "user://album_test"
const VERSION := 1
const FRAMES := ["Polaroid", "Dark mat", "Bare"]
const FONT := "res://art/fonts/IMFellEnglish-Regular.ttf"
const FONT_ITALIC := "res://art/fonts/EBGaramond-Italic-Variable.ttf"
const STRIP := 9            # thumbnails along the bottom
const TOD := ["night", "dawn", "golden hour"]
const RAIN := ["drizzle", "steady rain", "storm"]
const OPENING := {
	"night": ["A drizzly night", "A rainy night", "A stormy night"],
	"dawn": ["Dawn, in a drizzle", "Dawn in the rain", "Dawn, with a storm outside"],
	"golden hour": ["Golden hour, a drizzle", "Golden hour in the rain", "Golden hour, a storm outside"],
}
const NAMES := {"elenwe": "Elenwë", "juniper": "Juniper"}
const AFTER := {
	"elenwe": ["You keep them so carefully. I like that.", "That one of the rain. I would have kept that one too."],
	"juniper": ["We should fill the whole book! Front to back!", "Can we do another one tomorrow? I'll be less blinky."],
}
const EMPTY_BOOK := "It is a very patient book. It will wait."
# where the book lies on the desk, in the world, with the desk folded down (the letter is at x 1.55, the journal at x 1.22)
const BOOK_AT := Vector3(1.32, 0.8, -0.95)
const BOOK_TURN := 14.0     # degrees about the vertical, so it does not lie square
const PRINT_AT := Vector3(0.98, 0.8, -1.0)

var room
var hands                   # room_things.gd: it holds you still while the book is open, and offers the prompt
var photos: Array = []      # oldest first: {file, taken, who, rain, tod, hour, look, place, caption, frame}
var prefs := {}
var open := false
var at := 0                 # the picture on show
var dir := DIR
var cache := {}             # file -> Texture2D, the pictures near the one on show
var thumbs := {}
var prop: Node3D
var pages: MeshInstance3D
var slips: Array = []
var print_mesh: MeshInstance3D
var print_mat: StandardMaterial3D
var sure_t := 0.0           # a Delete waiting for its second press

var layer := CanvasLayer.new()
var dim := ColorRect.new()
var book := PanelContainer.new()
var card := PanelContainer.new()
var pic := TextureRect.new()
var caption := Label.new()
var date := Label.new()
var counter := Label.new()
var strip := HBoxContainer.new()
var note := Label.new()
var hint := Label.new()
var empty := Label.new()
var font: Font
var font_italic: Font

func setup(r) -> void:
	room = r
	dir = TEST_DIR if Slot.testing(self) else DIR
	if Slot.testing(self):
		_clear(TEST_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	_read()
	at = maxi(0, photos.size() - 1)
	font = load(FONT)
	font_italic = load(FONT_ITALIC)
	_ui()

# called by the room once the things you look at and press E on exist
func attach(things) -> void:
	hands = things
	_prop()
	things.add("album", func(): return BOOK_AT + Vector3(0, 0.05, 0), 1.5,
		func(): return ("look through the album" if not photos.is_empty() else "open the album") if _looked_at() else "",
		func(): show_book())

# offered only when your eyes are on it (within about 13 degrees), so it never takes a prompt from the stool or the
# journal beside it
func _looked_at() -> bool:
	if open or room.parts.desk.t <= 0.9:
		return false
	var me: Camera3D = room.player
	var to: Vector3 = (BOOK_AT + Vector3(0, 0.03, 0)) - me.global_position
	return to.length() < 1.5 and (-me.global_basis.z).dot(to.normalized()) > 0.975


# ---------------------------------------------------------------- keeping them
func _read() -> void:
	photos = []
	prefs = {}
	var path := dir + "/album.json"
	if not FileAccess.file_exists(path):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary:
		return
	prefs = d.get("prefs", {})
	for p in d.get("photos", []):
		if p is Dictionary and p.has("file") and FileAccess.file_exists(dir + "/" + str(p.file)):
			photos.append(p)

func _write() -> void:
	var f := FileAccess.open(dir + "/album.json", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"version": VERSION, "prefs": prefs, "photos": photos}, "\t"))

func _clear(d: String) -> void:
	if DirAccess.dir_exists_absolute(d):
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d + "/" + f)

func save_prefs(p: Dictionary) -> void:
	prefs.merge(p, true)
	_write()

# a picture taken: kept as a JPEG, written down, and shown on the desk
func add(img: Image, meta: Dictionary) -> Dictionary:
	var now := Time.get_unix_time_from_system()
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "").replace("-", "").replace("T", "_")
	var name_ := "photo_%s_%03d.jpg" % [stamp, photos.size() % 1000]
	while FileAccess.file_exists(dir + "/" + name_):
		name_ = name_.replace(".jpg", "x.jpg")
	meta = meta.duplicate()
	meta["file"] = name_
	meta["taken"] = int(now)
	meta["frame"] = 0
	meta["caption"] = make_caption(meta)
	img.save_jpg(dir + "/" + name_, 0.9)
	photos.append(meta)
	_write()
	at = photos.size() - 1
	cache[name_] = ImageTexture.create_from_image(img)
	_dress()
	return meta

func remove(i: int) -> void:
	if i < 0 or i >= photos.size():
		return
	var p: Dictionary = photos[i]
	DirAccess.remove_absolute(dir + "/" + str(p.file))
	cache.erase(p.file)
	thumbs.erase(p.file)
	photos.remove_at(i)
	_write()
	at = clampi(at, 0, maxi(0, photos.size() - 1))
	_dress()

static func make_caption(m: Dictionary) -> String:
	var tod: String = TOD[clampi(int(m.get("tod", 0)), 0, 2)]
	var s: String = OPENING[tod][clampi(int(m.get("rain", 1)), 0, 2)] + "."
	var who: Array = m.get("who", [])
	var names := who.map(func(w): return NAMES.get(w, str(w)))
	var place: String = str(m.get("place", ""))
	if not names.is_empty():
		s += " With " + " and ".join(names)
		s += (", " + place + "." if place != "" else ".")
	elif place != "":
		s += " " + place.substr(0, 1).to_upper() + place.substr(1) + "."
	return s

static func when(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var h: int = d.hour % 12
	return "%d %s %d, %d:%02d %s" % [d.day, months[d.month - 1], d.year, 12 if h == 0 else h, d.minute, "pm" if d.hour >= 12 else "am"]

func texture(i: int) -> Texture2D:
	var p: Dictionary = photos[i]
	if cache.has(p.file):
		return cache[p.file]
	var img := Image.load_from_file(dir + "/" + str(p.file))
	if img == null:
		return null
	var t := ImageTexture.create_from_image(img)
	cache[p.file] = t
	if cache.size() > 6:      # only the few near the one on show stay in memory
		for k in cache.keys():
			if k != p.file and cache.size() > 6:
				cache.erase(k)
	return t

func thumb(i: int) -> Texture2D:
	var p: Dictionary = photos[i]
	if thumbs.has(p.file):
		return thumbs[p.file]
	var img: Image = null
	if cache.has(p.file):
		img = (cache[p.file] as Texture2D).get_image()
	else:
		img = Image.load_from_file(dir + "/" + str(p.file))
	if img == null:
		return null
	img.resize(160, maxi(1, roundi(160.0 * img.get_height() / img.get_width())), Image.INTERPOLATE_BILINEAR)
	var t := ImageTexture.create_from_image(img)
	thumbs[p.file] = t
	return t

# ---------------------------------------------------------------- the book on the desk
func _leather() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.13, 0.09)
	m.roughness = 0.62
	m.metallic_specular = 0.6
	return m

func _prop() -> void:
	prop = Node3D.new()
	prop.name = "AlbumOnDesk"
	var cover := _box(Vector3(0.262, 0.036, 0.205), _leather())
	cover.position.y = 0.018
	prop.add_child(cover)
	pages = _box(Vector3(0.246, 0.024, 0.19), _cream())
	pages.position = Vector3(0.0, 0.019, 0.0)
	prop.add_child(pages)
	var top := _box(Vector3(0.262, 0.004, 0.205), _leather())      # the front board, a little proud of the pages
	top.position.y = 0.036
	prop.add_child(top)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.78, 0.6, 0.22)
	gold.metallic = 0.7
	gold.roughness = 0.35
	var rule := _box(Vector3(0.2, 0.0012, 0.15), gold)      # a gold line round the front, as on the old ledgers
	rule.position.y = 0.0385
	prop.add_child(rule)
	var inner := _box(Vector3(0.196, 0.0016, 0.146), _leather())
	inner.position.y = 0.0388
	prop.add_child(inner)
	var title := Label3D.new()
	title.text = "Wrenhaven"
	title.font = font
	title.font_size = 64
	title.pixel_size = 0.00028
	title.modulate = Color(0.85, 0.68, 0.3)
	title.rotation_degrees = Vector3(-90, 0, 0)
	title.position = Vector3(0, 0.0402, 0.01)
	title.outline_size = 0
	prop.add_child(title)
	var sub := Label3D.new()
	sub.text = "photographs"
	sub.font = font_italic
	sub.font_size = 48
	sub.pixel_size = 0.00022
	sub.modulate = Color(0.78, 0.62, 0.3)
	sub.rotation_degrees = Vector3(-90, 0, 0)
	sub.position = Vector3(0, 0.0402, 0.045)
	prop.add_child(sub)
	var ribbon := _box(Vector3(0.012, 0.0016, 0.07), _ribbon())
	ribbon.position = Vector3(0.05, 0.0014, 0.135)
	ribbon.rotation_degrees.y = -8.0
	prop.add_child(ribbon)
	for i in 3:      # prints sticking out of the pages once there are some
		var slip := _box(Vector3(0.05, 0.0012, 0.02), _cream(0.97))
		slip.position = Vector3(-0.09 + i * 0.07, 0.022 + i * 0.0015, 0.1)
		slip.rotation_degrees.y = (i - 1) * 7.0
		slip.visible = false
		prop.add_child(slip)
		slips.append(slip)
	# the latest print, loose on the desk beside it
	print_mat = StandardMaterial3D.new()
	print_mat.roughness = 0.55
	print_mat.emission_enabled = true
	print_mat.emission_energy_multiplier = 0.35
	var card_mesh := _box(Vector3(0.106, 0.0016, 0.126), _cream(0.96))
	card_mesh.name = "PrintCard"
	var q := QuadMesh.new()
	q.size = Vector2(0.092, 0.058)
	q.orientation = PlaneMesh.FACE_Y
	q.material = print_mat
	print_mesh = MeshInstance3D.new()
	print_mesh.mesh = q
	print_mesh.position = Vector3(0, 0.0012, -0.021)
	card_mesh.add_child(print_mesh)
	card_mesh.position = PRINT_AT - BOOK_AT
	card_mesh.rotation_degrees.y = -22.0 - BOOK_TURN
	prop.add_child(card_mesh)
	prop.set_meta("print_card", card_mesh)
	# it rides the desk: parented to the folding piece, placed as it stands when the desk is down
	var desk: Node3D = room.nodes.get("n156")
	var part: Dictionary = room.parts.desk
	if desk != null and not part.moves.is_empty():
		var m: Dictionary = part.moves[0]
		var down := Transform3D(Basis(room._quat(m.b.q)) * Basis.from_scale(room.v3(m.b.s)), room.v3(m.b.p))
		var world: Transform3D = desk.get_parent().global_transform * down
		var want := Transform3D(Basis(Vector3.UP, deg_to_rad(BOOK_TURN)), BOOK_AT)
		prop.transform = world.affine_inverse() * want
		desk.add_child(prop)
	else:
		prop.position = BOOK_AT
		prop.rotation_degrees.y = BOOK_TURN
		room.add_child(prop)
	_dress()

func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	var m := MeshInstance3D.new()
	m.mesh = b
	return m

func _cream(v := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93 * v, 0.89 * v, 0.78 * v)
	m.roughness = 0.9
	return m

func _ribbon() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.12, 0.14)
	m.roughness = 0.7
	return m

# the book gets fatter as it fills, and the latest picture lies beside it
func _dress() -> void:
	if prop == null:
		return
	var n := photos.size()
	var thick := 0.024 + minf(n, 60) * 0.0004
	(pages.mesh as BoxMesh).size.y = thick
	pages.position.y = 0.002 + thick * 0.5
	for i in slips.size():
		slips[i].visible = n > i * 2 + 1
	var card_mesh: Node3D = prop.get_meta("print_card")
	card_mesh.visible = n > 0
	if n > 0:
		var t := texture(n - 1)
		print_mat.albedo_texture = t
		print_mat.emission_texture = t
		var s := Vector2(t.get_width(), t.get_height()) if t != null else Vector2(16, 10)
		(print_mesh.mesh as QuadMesh).size = Vector2(0.092, 0.092 * s.y / s.x)

# ---------------------------------------------------------------- looking through it
func _ui() -> void:
	layer.layer = 9
	layer.visible = false
	add_child(layer)
	dim.color = Color(0.02, 0.015, 0.02, 0.84)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var leather := StyleBoxFlat.new()
	leather.bg_color = Color(0.20, 0.09, 0.07)
	leather.set_corner_radius_all(14)
	leather.set_content_margin_all(26)
	leather.border_color = Color(0.62, 0.46, 0.2, 0.9)
	leather.set_border_width_all(2)
	leather.shadow_color = Color(0, 0, 0, 0.5)
	leather.shadow_size = 22
	book.add_theme_stylebox_override("panel", leather)
	book.set_anchors_preset(Control.PRESET_CENTER)
	book.grow_horizontal = Control.GROW_DIRECTION_BOTH
	book.grow_vertical = Control.GROW_DIRECTION_BOTH
	book.offset_top = -40
	book.offset_bottom = -40
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(book)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	book.add_child(box)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 6)
	card.add_child(inside)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(pic)
	caption.add_theme_font_override("font", font_italic)
	caption.add_theme_font_size_override("font_size", 24)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inside.add_child(caption)
	date.add_theme_font_override("font", font)
	date.add_theme_font_size_override("font_size", 15)
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(date)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 8)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(strip)
	counter.add_theme_font_override("font", font)
	counter.add_theme_font_size_override("font_size", 20)
	counter.add_theme_color_override("font_color", Color(0.92, 0.82, 0.62))
	counter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	counter.grow_horizontal = Control.GROW_DIRECTION_BOTH
	counter.offset_top = 22
	layer.add_child(counter)
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	note.offset_bottom = -64
	note.add_theme_font_size_override("font_size", 19)
	note.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	layer.add_child(note)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -24
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.78, 0.72, 0.62))
	layer.add_child(hint)
	empty.text = "Nothing in here yet.\nPress P to take a picture, and it will be kept in this book."
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.add_theme_font_override("font", font_italic)
	empty.add_theme_font_size_override("font_size", 28)
	empty.add_theme_color_override("font_color", Color(0.9, 0.82, 0.68))
	empty.set_anchors_preset(Control.PRESET_CENTER)
	empty.grow_horizontal = Control.GROW_DIRECTION_BOTH
	empty.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(empty)

func show_book() -> void:
	if open:
		return
	open = true
	if hands != null:
		hands.reading = "album"
		hands.sound("wings/paper/paper_handle.ogg", -9.0)
	sure_t = 0.0
	at = clampi(at, 0, maxi(0, photos.size() - 1))
	layer.visible = true
	_show()

func close() -> void:
	if not open:
		return
	open = false
	layer.visible = false
	if hands != null:
		hands.reading = ""
		hands.sound("book_close.ogg", -13.0)
	_remark()

func _remark() -> void:
	if room.folk == null or room.together == null:
		return
	var who := ""
	var d := 3.2
	for w in NAMES:
		var dist: float = room.person_pos(w).distance_to(room.player.position)
		if dist < d:
			d = dist
			who = w
	if who == "":
		return
	var text: String = EMPTY_BOOK if photos.is_empty() else AFTER[who].pick_random()
	if photos.is_empty() and who != "elenwe":
		return
	room.speak_line(NAMES[who], text)
	room.folk.talk(who)

func _frame_style(i: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 14
	match i:
		0:      # polaroid
			s.bg_color = Color(0.96, 0.94, 0.89)
			s.content_margin_left = 22
			s.content_margin_right = 22
			s.content_margin_top = 22
			s.content_margin_bottom = 16
			s.set_corner_radius_all(3)
		1:      # dark mat with a gold hairline
			s.bg_color = Color(0.10, 0.075, 0.07)
			s.set_content_margin_all(26)
			s.border_color = Color(0.74, 0.58, 0.26)
			s.set_border_width_all(2)
		_:
			s.bg_color = Color(0, 0, 0, 0)
			s.set_content_margin_all(0)
			s.shadow_size = 18
	return s

func _show() -> void:
	empty.visible = photos.is_empty()
	book.visible = not photos.is_empty()
	counter.visible = not photos.is_empty()
	hint.text = "←  →  turn      Tab  frame      Delete  take one out      O  show the folder      E  put it down" if photos.size() > 1 else "Tab  frame      Delete  take it out      O  show the folder      E  put it down"
	if photos.is_empty():
		hint.text = "E  put it down"
		for c in strip.get_children():
			c.queue_free()
		return
	var p: Dictionary = photos[at]
	var size := get_viewport().get_visible_rect().size
	var frame: int = int(p.get("frame", 0))
	card.add_theme_stylebox_override("panel", _frame_style(frame))
	var t := texture(at)
	var ratio := 1.6 if t == null else float(t.get_width()) / t.get_height()
	var h := clampf(size.y * 0.56, 220.0, 640.0)
	var w := minf(h * ratio, size.x * 0.72)
	h = w / ratio
	pic.texture = t
	pic.custom_minimum_size = Vector2(w, h)
	var dark: bool = frame == 1
	var ink := Color(0.93, 0.86, 0.7) if dark else Color(0.22, 0.17, 0.13)
	caption.text = str(p.get("caption", ""))
	caption.add_theme_color_override("font_color", ink)
	caption.visible = frame != 2
	date.text = when(int(p.get("taken", 0)))
	date.add_theme_color_override("font_color", ink.lerp(Color(0.5, 0.45, 0.4), 0.45))
	date.visible = frame != 2
	counter.text = "%d  of  %d" % [at + 1, photos.size()]
	_strip()

func _strip() -> void:
	for c in strip.get_children():
		c.queue_free()
	var from := clampi(at - STRIP / 2, 0, maxi(0, photos.size() - STRIP))
	for i in range(from, mini(photos.size(), from + STRIP)):
		var s := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.3)
		sb.border_color = Color(0.95, 0.8, 0.45) if i == at else Color(0.5, 0.38, 0.22, 0.6)
		sb.set_border_width_all(3 if i == at else 1)
		s.add_theme_stylebox_override("panel", sb)
		s.custom_minimum_size = Vector2(84, 56)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tr := TextureRect.new()
		tr.texture = thumb(i)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 3
		tr.offset_top = 3
		tr.offset_right = -3
		tr.offset_bottom = -3
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.modulate = Color.WHITE if i == at else Color(1, 1, 1, 0.62)
		s.add_child(tr)
		strip.add_child(s)

func turn(by: int) -> void:
	if photos.size() < 2:
		return
	var was := at
	at = clampi(at + by, 0, photos.size() - 1)
	if at != was:
		sure_t = 0.0
		note.text = ""
		if hands != null:
			hands.turn_page()
		_show()

func _process(dt: float) -> void:
	if sure_t > 0.0:
		sure_t -= dt
		if sure_t <= 0.0:
			note.text = ""

func _input(e: InputEvent) -> void:
	if not open:
		return
	if e is InputEventMouseButton and e.pressed:
		close()
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	get_viewport().set_input_as_handled()
	match e.physical_keycode:
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE:
			close()
		KEY_LEFT, KEY_A:
			turn(-1)
		KEY_RIGHT, KEY_D:
			turn(1)
		KEY_HOME:
			turn(-photos.size())
		KEY_END:
			turn(photos.size())
		KEY_TAB:
			if not photos.is_empty():
				photos[at]["frame"] = (int(photos[at].get("frame", 0)) + 1) % FRAMES.size()
				_write()
				_show()
		KEY_DELETE, KEY_BACKSPACE:
			_delete()
		KEY_O:
			if not Slot.testing(self):
				OS.shell_open(ProjectSettings.globalize_path(dir))

func _delete() -> void:
	if photos.is_empty():
		return
	if sure_t > 0.0:
		sure_t = 0.0
		note.text = ""
		remove(at)
		if hands != null:
			hands.sound("wings/paper/paper_handle.ogg", -9.0)
		_show()
	else:
		sure_t = 3.0
		note.text = "Press Delete again to take this one out of the book."
