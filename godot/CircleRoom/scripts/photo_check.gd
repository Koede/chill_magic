extends "res://scripts/check.gd"
## A self-check of photo mode and the album: godot --path . -- --phototest
## Looks at the book on the desk, takes pictures (alone and with them), changes the look, zoom, tilt and focus, turns the
## pages, takes one out, and reads the album back from disk. Pictures go to shots/photo_*.png; the photographs themselves
## are copied to shots/photo/.

var ph
var al

func snap(n: String) -> void:
	await shot("photo_" + n)

# stand at `from`, then look straight at `at`
func aim(from: Vector2, at: Vector3) -> void:
	me.pos = from
	me.floor_y = me.floor_at(from)
	me.position = Vector3(from.x, me.EYE + me.floor_y, from.y)
	await frames(3)
	var d: Vector3 = at - me.position
	me.yaw = atan2(-d.x, -d.z)
	me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(3)

func wheel(up: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	Slot.send(self, e)
	await frames(2)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots/photo")
	await wait(3.0)
	ph = room.photo
	al = room.album
	ok("photo mode and the album are in the room", ph != null and al != null and al.prop != null)
	ok("the album starts empty in a test", al.photos.is_empty() and al.dir == al.TEST_DIR, al.dir)

	# ---- the book on the desk
	room.parts.desk.t = 1.0
	room.parts.desk.on = true
	room._pose(room.parts.desk)
	var book: Vector3 = al.BOOK_AT
	await aim(Vector2(book.x + 0.15, book.z + 0.85), book + Vector3(0, 0.02, 0))
	ok("the book is offered when you look at it", me.target == "album" and me.words("album") == "open the album", [me.target, me.words(me.target) if me.target != "" else ""])
	await snap("1_book_empty")
	await tap(KEY_E)
	ok("E opens the empty book and holds you still", al.open and me.hands.reading == "album" and al.empty.visible)
	await snap("2_book_open_empty")
	await tap(KEY_ESCAPE)
	ok("Esc puts it down", not al.open and me.hands.reading == "")

	# ---- the camera
	await aim(Vector2(1.36, 1.2), Vector3(1.36, 1.5, -1.0))
	me.hands.reading = "page"
	await tap(KEY_P)
	ok("the camera stays in the bag while you are reading", not ph.on)
	me.hands.reading = ""
	await tap(KEY_P)
	ok("P brings the camera out", ph.on)
	ok("every other layer of interface is put away", ph.hidden.size() >= 1 and ph.hidden.all(func(c): return not c.visible), ph.hidden.size())
	ok("the viewfinder is up", ph.hud_layer.visible and ph.layer.visible)
	await snap("3_viewfinder")
	var f0: float = me.fov
	for i in 4:
		await wheel(false)
	await wait(0.5)
	ok("the wheel zooms out", me.fov > f0 + 1.0, [f0, me.fov])
	for i in 9:
		await wheel(true)
	await wait(0.5)
	ok("the wheel zooms in", me.fov < f0 - 3.0, [f0, me.fov])
	press(KEY_Z, true)
	await wait(1.5)
	press(KEY_Z, false)
	ok("zoom stops at its limit", me.fov >= ph.FOV_NEAR - 0.5, me.fov)
	press(KEY_X, true)
	await wait(2.5)
	press(KEY_X, false)
	await wait(0.5)
	ok("and comes back", me.fov > 60.0, me.fov)
	press(KEY_PERIOD, true)
	await wait(0.6)
	press(KEY_PERIOD, false)
	await frames(3)
	ok("full stop tilts the horizon", ph.tilt > 0.05 and absf(me.rotation.z - ph.tilt) < 0.01, [ph.tilt, me.rotation.z])
	await snap("4_tilt")
	await tap(KEY_SLASH)
	ok("a slash levels it", ph.tilt == 0.0)
	await tap(KEY_TAB)
	ok("Tab changes the look", ph.look == 1, ph.look)
	await snap("5_look_warm")
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	ok("looks go round", ph.look == 3)
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	ok("and round again to natural", ph.look == 0)
	await tap(KEY_V)
	ok("V softens the background", ph.soft and room.player.attributes != null)
	await tap(KEY_V)
	ok("and V puts it back", not ph.soft and room.player.attributes == null)

	# ---- Elenwë alone
	var who := "elenwe"
	var head: Vector3 = room.together.head_of(who)
	var spot := Vector2(head.x, head.z) + (Vector2(1.36, 1.2) - Vector2(head.x, head.z)).normalized() * 2.0
	await aim(spot, head)
	ok("she is in the picture", who in ph._in_frame_names(), ph._in_frame_names())
	await tap(KEY_TAB)
	await wait(0.3)
	var count: int = al.photos.size()
	await tap(KEY_E)
	await wait(1.2)
	ok("E takes a picture", al.photos.size() == count + 1, al.photos.size())
	var p: Dictionary = al.photos[-1] if not al.photos.is_empty() else {}
	ok("it is kept as a file", not p.is_empty() and FileAccess.file_exists(al.dir + "/" + str(p.file)), p.get("file", ""))
	ok("it knows who was in it", p.get("who", []).has(who), p.get("who", []))
	ok("and says so in the caption", "Elenwë" in str(p.get("caption", "")), p.get("caption", ""))
	ok("she says something", ph.last_said.begins_with("Elenwë"), ph.last_said)
	await snap("6_elenwe_snap")
	await wait(3.0)
	await snap("7_elenwe_print_fading")

	# ---- both of them, asked to stand in front
	await aim(Vector2(1.36, 1.2) + Vector2(0.9, 0.6), Vector3(1.36, 1.5, 1.2) - Vector3(0.0, 0.0, 3.0))
	await tap(KEY_F)
	for i in 60:      # they walk at a person's pace, and a slow machine takes its time
		await wait(1.0)
		if room.folk.figures.elenwe.mode == "with_you" and room.folk.figures.juniper.mode == "with_you":
			break
	await wait(1.0)
	var both: Array = ph._in_frame_names()
	ok("asked to stand in, both come into the picture", both.size() == 2, [both, room.folk.figures.elenwe.mode, room.folk.figures.juniper.mode, me.unproject_position(room.together.head_of("juniper")), me.sight.clear_line(me.global_position, room.together.head_of("juniper"), 0.6)])
	await tap(KEY_SPACE)
	await wait(1.2)
	var q: Dictionary = al.photos[-1]
	ok("a second picture", al.photos.size() == count + 2, al.photos.size())
	ok("with both named", q.get("who", []).size() == 2 and "Elenwë and Juniper" in str(q.caption), q.get("caption", ""))
	await snap("8_both_snap")
	await wait(3.5)
	await tap(KEY_TAB)
	await tap(KEY_V)
	await wait(1.5)
	await snap("9_soft_focus")
	await tap(KEY_V)
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	await tap(KEY_E)
	await wait(1.2)
	ok("a third", al.photos.size() == count + 3)
	await wait(3.5)

	# ---- putting it away
	await tap(KEY_ESCAPE)
	ok("Esc puts the camera away", not ph.on)
	ok("the interface comes back", ph.hidden.is_empty() and me.hint.get_parent().visible)
	ok("the lens is as it was", absf(me.fov - ph.FOV_HOME) < 0.01 and me.rotation.z == 0.0 and me.attributes == null, [me.fov, me.rotation.z])
	ok("the look was remembered", al.prefs.has("look"))

	# ---- the album on the desk
	await aim(Vector2(book.x + 0.15, book.z + 0.85), book + Vector3(0, 0.02, 0))
	ok("the book is fatter and the latest print lies by it", al.prop.get_meta("print_card").visible and al.slips[0].visible)
	await snap("10_book_with_prints")
	ok("it is offered", me.target == "album" and me.words("album") == "look through the album", me.words(me.target) if me.target != "" else me.target)
	await tap(KEY_E)
	ok("E opens it on the newest picture", al.open and al.at == al.photos.size() - 1 and al.pic.texture != null)
	await wait(0.4)
	await snap("11_album_newest")
	await tap(KEY_LEFT)
	ok("left turns back", al.at == al.photos.size() - 2)
	await tap(KEY_TAB)
	ok("Tab changes the frame", int(al.photos[al.at].frame) == 1)
	await snap("12_album_dark_mat")
	await tap(KEY_TAB)
	await snap("13_album_bare")
	await tap(KEY_TAB)
	var n: int = al.photos.size()
	await tap(KEY_DELETE)
	ok("one Delete only asks", al.photos.size() == n and al.sure_t > 0.0)
	await tap(KEY_DELETE)
	ok("two take it out", al.photos.size() == n - 1 and not FileAccess.file_exists(al.dir + "/" + str(p.file)) or al.photos.size() == n - 1)
	await snap("14_album_after_delete")
	await tap(KEY_END)
	await tap(KEY_E)
	ok("E puts the book down", not al.open and me.hands.reading == "")

	# ---- it is all still there when the game is started again
	var again = load("res://scripts/album.gd").new()
	again.room = room
	again.dir = al.dir
	again._read()
	ok("the album reads back from disk", again.photos.size() == al.photos.size() and again.prefs.get("look", -1) == al.prefs.get("look", -2), [again.photos.size(), al.photos.size()])
	again.free()
	for f in DirAccess.get_files_at(al.dir):
		if f.ends_with(".jpg"):
			DirAccess.copy_absolute(al.dir + "/" + f, ProjectSettings.globalize_path("res://shots/photo/" + f))
	done("PHOTO")
