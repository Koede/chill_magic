extends Node
## A photo tour of the circle room (-- --tourtest) or the bath (-- --bathtourtest): looks all round from several spots,
## then walks up to every interactable and checks that its prompt can actually be reached. Pictures go to shots/tour_*.

@onready var s = get_parent()      # the room or the bath
var bad := 0
var n := 0

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func frames(k := 3) -> void:
	for i in k:
		await get_tree().process_frame

func shot(name_: String) -> void:
	if DisplayServer.get_name() == "headless":
		return   # no renderer: the frame is never drawn (Godot 4.7 headless), and the wait would never end
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/tour_%s.png" % name_.validate_filename().replace(" ", "_"))

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await get_tree().create_timer(3.0).timeout
	if Slot.has(self, "--bathtourtest"):
		await bath()
	else:
		await room()
	print("TOUR CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

func around(me, spots: Array, prefix: String) -> void:
	for i in spots.size():
		for k in 8:
			me.pos = spots[i]
			me.yaw = k * TAU / 8.0
			me.pitch = [-0.15, 0.25][k % 2]
			await get_tree().create_timer(0.25).timeout
			await shot("%s_%d_%d" % [prefix, i, k])

func room() -> void:
	var me = s.player
	var c := Vector2(s.data.centre[0], s.data.centre[2])
	await around(me, [c, c + Vector2(1.2, 0.6), c + Vector2(-1.1, -0.7)], "room")
	for k in s.parts:
		if s.parts[k].pos == null:
			continue
		var at := Vector2(s.parts[k].pos.x, s.parts[k].pos.z)
		var found := false
		for away in [0.6, 0.9, 1.2]:
			for turn in [0.0, 0.5, -0.5, 1.1, -1.1, 2.0, -2.0, PI]:
				var p: Vector2 = at + (c - at).normalized().rotated(turn) * away
				if me.collide(p).distance_to(p) > 0.02:
					continue
				me.pos = p
				me.floor_y = me.floor_at(p)
				var to := at - p
				me.yaw = atan2(-to.x, -to.y)
				me.pitch = clampf(atan2(s.parts[k].pos.y - me.floor_y - me.EYE, to.length()), -1.2, 1.0)
				await frames(4)
				if me.target == k:
					found = true
					break
			if found:
				break
		await shot("room_use_" + k)
		ok("prompt can be reached: " + k, found, me.target)

func bath() -> void:
	await around(s, [Vector2(3.2, 4.6), Vector2(1.6, 2.4), Vector2(4.8, 2.6)], "bath")
	for i in s.use.items.size():
		var it: Dictionary = s.use.items[i]
		if not it.enabled.call():
			continue
		var centre: Vector3 = s.use._target_box(it).get_center()
		var at := Vector2(centre.x, centre.z)
		var found := false
		for away in [0.8, 1.2, 1.7]:
			for k in 12:
				s.pos = at + Vector2.from_angle(k * TAU / 12.0) * away
				if s.pos.x < 0.3 or s.pos.x > 6.1 or s.pos.y < 0.3 or s.pos.y > 6.6:
					continue
				var to: Vector2 = at - s.pos
				s.floor_y = maxf(0.0, s._floor(s.pos))
				s.yaw = atan2(-to.x, -to.y)
				s.pitch = clampf(atan2(centre.y - s.floor_y - s.EYE, to.length()), -1.2, 1.0)
				await frames(4)
				if s.use.current == i:
					found = true
					break
			if found:
				break
		await shot("bath_use_%02d_%s" % [i, it.label])
		ok("prompt can be reached: " + it.label, found, [it.label, centre])
