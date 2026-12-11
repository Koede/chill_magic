extends Node
## Pictures of the circle room's hearth and the kitchen's bookcase, for before and after (a dev tool):
##   xvfb-run godot --path . -- --finelook --out=<folder> [--tod=0|1|2] [--nofine to see them as they were]

const B := preload("res://scripts/bubble_kitchen.gd")
var room
var out := "res://shots/fine"

func _ready() -> void:
	room = get_parent()
	var tod := 0
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--tod="):
			tod = int(a.trim_prefix("--tod="))
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(4.0).timeout
	for i in 60:
		if not room.player.occupied():
			break
		await get_tree().create_timer(0.5).timeout
	for down in [true, false]:      # the name box at the start: Esc keeps your name to yourself
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ESCAPE
		e.keycode = KEY_ESCAPE
		e.pressed = down
		Slot.send(self, e)
		await get_tree().process_frame
	for n in get_tree().root.find_children("*", "", true, false):   # no name box (a save already had it): Esc opened Settings instead
		if n.get_script() == preload("res://scripts/settings_menu.gd") and n.open:
			n.close()
	var sky = room.get_node_or_null("Sky")
	if sky != null:
		sky.run = false
		sky.set_rain(0)
		sky.set_tod(tod)
		sky.snap()
	await get_tree().create_timer(1.0).timeout
	var t := B.frame(135, B.C)      # the hearth: x across, z out from the tower's middle to its back (2.72)
	var o := B.mid() + Vector3(0, B.FLOOR, 0)
	var c := B.frame(244, o)        # the kitchen's tall bookcase
	var views := [
		["hearth", t * Vector3(0.05, 1.5, 0.55), t * Vector3(0, 0.95, 2.4), 70.0],
		["mantel", t * Vector3(0.3, 1.45, 1.45), t * Vector3(0, 1.22, 2.5), 60.0],
		["firebox", t * Vector3(-0.15, 0.95, 1.5), t * Vector3(0, 0.62, 2.55), 55.0],
		["bookcase", c * Vector3(0.2, 1.45, 0.75), c * Vector3(0, 1.05, 2.35), 70.0],
		["books", c * Vector3(0.25, 1.4, 1.6), c * Vector3(0, 1.15, 2.4), 55.0],
		["room", B.C + Vector3(1.1, 1.62, -0.4), t * Vector3(0, 0.9, 2.2), 80.0],
	]
	if Slot.has(self, "--closet"):      # the walk-in closet (bearing 90): its rail of clothes, hat shelf, mirror and attic hatch
		var k := B.frame(90, B.C)
		views = [
			["closet", k * Vector3(0.05, 1.55, 1.45), k * Vector3(-0.05, 1.15, 3.5), 75.0],
			["rail", k * Vector3(0.35, 1.5, 2.35), k * Vector3(-0.6, 1.05, 3.05), 65.0],
			["hatch", k * Vector3(0.15, 1.45, 2.75), k * Vector3(0.2, 1.15, 3.85), 65.0],
			["shelf", k * Vector3(-0.3, 1.45, 2.6), k * Vector3(0.7, 1.3, 3.0), 65.0],
		]
		var inv := k.affine_inverse()
		for mi in room.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			var bx: AABB = mi.global_transform * mi.get_aabb()
			var c3: Vector3 = inv * bx.get_center()
			if c3.z > 2.15 and c3.z < 3.95 and absf(c3.x) < 0.9 and c3.y < 2.3:
				print("CLOSET %s %s at %.3v size %.3v" % [mi.name, mi.get_path(), c3, bx.size])
	for v in views:
		var cam := Camera3D.new()
		cam.fov = v[3]
		cam.near = 0.03
		room.add_child(cam)
		cam.global_position = v[1]
		cam.look_at(v[2], Vector3.UP)
		cam.make_current()
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
		cam.queue_free()
	print("FINELOOK DONE")
	get_tree().quit()
