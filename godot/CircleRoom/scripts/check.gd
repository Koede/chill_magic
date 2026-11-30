extends Node
## A self-check with simulated key presses: godot --path . -- --test   (pictures go to shots/)

var bad := 0
@onready var room = get_parent()
@onready var me = room.player

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	if not good:
		bad += 1

func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func tap(k: Key) -> void:
	press(k, true)
	await frames(3)
	press(k, false)
	await frames(3)

func shot(n: String) -> void:
	await frames(4)
	if DisplayServer.get_name() == "headless":
		return   # no renderer to take a picture from
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n)

func stand(p: Vector2, look: Vector2) -> void:
	me.pos = p
	me.floor_y = me.GALLERY if me.up else me.floor_at(p)   # a jump, so the eye doesn't glide down the steps first
	var d := look - p
	me.yaw = atan2(-d.x, -d.y)
	me.pitch = -0.1

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	await shot("start")
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var views := {"bed": Vector2(-1, 0), "closet": Vector2(1, 0), "desk": Vector2(0, -1), "stove": Vector2(0, 1)}
	for v in views:
		stand(c - views[v] * 0.5, c + views[v] * 3)
		await shot(v)
	stand(c + Vector2(0.4, -0.3), c + Vector2(-3, -0.3))
	await frames(3)
	var a: Vector2 = me.pos
	press(KEY_W, true)
	await wait(0.5)
	press(KEY_W, false)
	await frames(3)
	ok("W walks forward", me.pos.x < a.x - 0.4, a.distance_to(me.pos))
	stand(c, c + Vector2(-5, 0))
	press(KEY_W, true)
	press(KEY_SHIFT, true)
	await wait(4.0)
	press(KEY_W, false)
	press(KEY_SHIFT, false)
	ok("the bed side stops you", me.pos.distance_to(c) < 2.3, me.pos.distance_to(c))
	var den := Vector2(c.x + room.data.den.z, c.y - room.data.den.x)
	stand(c.lerp(den, 0.3), den)
	press(KEY_W, true)
	await wait(1.2)
	press(KEY_W, false)
	await wait(0.6)
	ok("the steps go down into the den", me.floor_y < -0.3, [me.floor_y, me.pos])
	await shot("den")
	stand(c, c + Vector2(0, 3))
	var names := {KEY_1: "desk", KEY_2: "tea", KEY_3: "lamps", KEY_4: "sky", KEY_5: "shut", KEY_6: "ladder"}
	for k in names:
		var p: Dictionary = room.parts[names[k]]
		var was: bool = p.on
		var n: Node3D = p.moves[0].n
		var t0 := n.transform
		var v0 := n.visible
		await tap(k)
		await wait(3.2)
		ok(names[k] + " moves", p.on != was and (n.transform != t0 or n.visible != v0))
		me.pitch = 0.6 if names[k] == "sky" else -0.1
		await shot("part_" + names[k])
	for k in names:
		await tap(k)
	await wait(3.2)
	for k in ["sky", "shut"]:
		var at: Vector3 = room.parts[k].pos
		var spot := Vector2(at.x, at.z)
		stand(spot + (c - spot).normalized() * 0.8, spot)
		me.pitch = atan2(at.y - me.EYE, 0.8)   # look straight at it, since the roof wheel and the curtains are near each other
		await frames(3)
		ok(k + " prompt", me.target == k and me.words(k) == room.WORDS[k][0], [me.target, me.pos])
		await tap(KEY_E)
		await wait(2.5)
		ok(k + " moves with E", room.parts[k].on, room.parts[k].t)
		await tap(KEY_E)
	await wait(2.5)
	var l: Vector3 = me.ladder_point()
	stand(c, Vector2(l.x, l.z))
	await frames(3)
	ok("ladder prompt", me.target == "ladder", [me.target, me.pos])
	await tap(KEY_E)
	await wait(3.0)
	l = me.ladder_point()
	stand(c, Vector2(l.x, l.z))
	await frames(3)
	await tap(KEY_E)
	await wait(2.0)
	ok("climb to the gallery", me.up and me.position.y > 3.8, me.position)
	await shot("gallery")
	stand(Vector2(l.x, l.z), c)
	await frames(3)
	await tap(KEY_E)
	await wait(2.0)
	ok("climb down", not me.up and me.position.y < 1.8, me.position)
	for who in room.NAMES:
		var q: Vector3 = room.person_pos(who)
		var from := Vector2(q.x, q.z) + Vector2(0.9, 0.0)
		stand(from, Vector2(q.x, q.z))
		me.pitch = 0.0
		await frames(3)
		ok("talk prompt: " + who, me.target == who, [me.target, me.pos, q])
		room.speech.text = ""
		await tap(KEY_E)
		ok("talk line: " + who, room.speech.text.begins_with(room.NAMES[who]), room.speech.text)
		await shot("talk_" + who)
	stand(c, c + Vector2(0, 3))
	await wait(2.0)
	print("FPS ", Engine.get_frames_per_second(), "  draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("CHECK DONE, failures: ", bad)
	get_tree().quit(1 if bad else 0)
