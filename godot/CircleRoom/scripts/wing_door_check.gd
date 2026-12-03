extends Node
## godot --path . -- --doortest : climbs to the gallery, takes the door to the first room and comes back.

func _ready() -> void:
	var room = get_parent().room
	var door = get_parent()
	var tree := get_tree()
	var bad := 0
	await tree.create_timer(1.5).timeout
	var me = room.player
	me.up = true
	room.parts.ladder.on = true
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var d := Vector2(door.at.x, door.at.z) - c
	me.pos = c + d.normalized() * (d.length() - 0.9)
	me.floor_y = me.GALLERY
	me.yaw = atan2(-d.x, -d.y)
	me.pitch = atan2(door.at.y - me.EYE - me.GALLERY, 0.9)
	await tree.create_timer(1.0).timeout
	bad += _ok("the door offers itself", me.target == "wings", me.target)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_absolute("res://shots")
		get_viewport().get_texture().get_image().save_png("res://shots/door.png")
	_tap(KEY_E)
	await tree.create_timer(0.5).timeout
	bad += _ok("E opens the list of rooms", door.menu.visible)
	var want := "res://scenes/wings/%s.tscn" % door.rooms[0][0]
	var vp := get_viewport()
	reparent(tree.root)
	var there := func(path: String) -> bool: return tree.current_scene != null and tree.current_scene.scene_file_path == path
	_tap(KEY_1)
	await Loading.wait_for(there.bind(want))
	await tree.create_timer(2.0).timeout
	bad += _ok("1 takes you there", there.call(want), tree.current_scene.scene_file_path if tree.current_scene != null else "")
	_tap(KEY_BACKSPACE)
	await Loading.wait_for(there.bind("res://main.tscn"))
	await tree.create_timer(2.0).timeout
	bad += _ok("Backspace brings you back", there.call("res://main.tscn"))
	print("DOOR CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

func _ok(what: String, good: bool, note = "") -> int:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	return 0 if good else 1

func _tap(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Slot.send(self, e)
