extends Node
## Walks through every menu choice and the bed, choosing for itself: godot --path . -- --bedtest
## Pictures go to shots/together_*.png.

@onready var room = get_parent()
var t
var bad := 0
var queue := []          # the answers to give, in order
var watch_cam := false   # judge the camera every frame: in bed it stays in bed, and never jumps
var cam_last := Vector3()
var cam_step := 0.0      # the furthest it moved in one frame
var cam_away := 0.0      # the furthest it got from your head on the pillow
var cam_frames := 0
var cam_where := ""
var doing := ""
var look_last := Vector3()
var turn_step := 0.0     # the most the view turned in one frame

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/together_%s.png" % n)

func _process(dt: float) -> void:
	if watch_cam and dt > 0.0:      # judged as speeds, so they mean the same at any frame rate
		var at: Vector3 = room.player.position
		if cam_frames > 0 and at.distance_to(cam_last) / dt > cam_step:
			cam_step = at.distance_to(cam_last) / dt
			cam_where = doing
		var ahead: Vector3 = -room.player.global_basis.z
		if cam_frames > 0 and t.dim < 0.7:
			turn_step = maxf(turn_step, ahead.angle_to(look_last) / dt)
		look_last = ahead
		cam_away = maxf(cam_away, at.distance_to(t.bed_eye()))
		cam_last = at
		cam_frames += 1
	if t != null and t.menu_open and not queue.is_empty() and not (watch_cam and t.menu_items.size() >= 9):
		var want = queue.pop_front()
		for item in t.menu_items:
			if str(item[1]) == str(want):
				t.chosen.emit(item[1])
				return
		t.chosen.emit(t.menu_items[0][1])
	elif t != null and not t.menu_open and t.entry.visible:
		t.chosen.emit(queue.pop_front() if not queue.is_empty() else "")

# run one moment to its end, taking pictures along the way
func watch(name_: String, limit := 60.0, every := 1.0) -> void:
	var clock := 0.0
	var n := 0
	await wait(0.2)
	while t.busy and clock < limit:
		await wait(every / 2.0)
		clock += every / 2.0
		if n % 2 == 0:
			await shot("%s_%02d" % [name_, n / 2])
		n += 1
		if t.menu_open and queue.is_empty():
			break
	ok(name_ + " finishes", not t.busy, "%.1f s" % clock)

func tap(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Slot.send(self, e)
		await get_tree().process_frame
		await get_tree().process_frame

# one bed action after another with hardly a breath between, photographed as each begins
func camera_run() -> void:
	var me = room.player
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	me.pos = c + Vector2(-1.5, 0.0)
	me.yaw = PI / 2
	t.get_into_bed()
	await watch("cam_in", 15.0, 0.8)
	await wait(1.5)
	watch_cam = true
	for step in [["ke"], ["kj"], ["chest"], ["ke"], ["tuck", 0], ["story", "tale", "a"], ["rest"], ["type", "elenwe", "you are lovely", ""], ["kj"], ["tummy"], ["sleep"], ["ke"]]:
		doing = step[0]
		# E opens the menu and a number key picks, as you would
		await tap(KEY_E)
		await wait(0.15)
		var index := -1
		for i in t.menu_items.size():
			if str(t.menu_items[i][1]) == step[0]:
				index = i
		ok("the bed menu offers " + doing, index >= 0, t.menu_items.map(func(x): return x[1]))
		queue = step.slice(1)
		await tap((KEY_1 + index) as Key if index < 9 else KEY_0)
		for i in 4:
			await wait(0.12)
			await shot("cam_%s_start%d" % [doing, i])
		await watch("cam_" + doing, 90.0, 3.0)
		await wait(0.3)
	# you look about between actions: the view stays where you put it, and the next starts from there
	doing = "look"
	await wait(2.5)
	t.cam.erase("look")
	me.yaw += 0.5
	me.pitch = -0.2
	me.rotation = Vector3(me.pitch, me.yaw, 0)
	look_last = -me.global_basis.z      # that turn was yours, not a snap
	await wait(0.1)
	var turned: Vector3 = -me.global_basis.z
	await wait(2.0)
	ok("the view stays where you turned it", (-me.global_basis.z).angle_to(turned) < 0.05 and me.position.distance_to(t.bed_eye()) < 0.05, (-me.global_basis.z).angle_to(turned))
	queue = []
	await tap(KEY_E)
	await wait(0.15)
	await tap(KEY_3)
	await watch("cam_look", 30.0, 1.0)
	watch_cam = false
	ok("the camera was watched", cam_frames > 600, cam_frames)
	ok("in bed the camera never jumps", cam_step < 4.0, "%.2f m/s at most, during %s" % [cam_step, cam_where])
	ok("in bed the view never snaps round", turn_step < 6.0, "%.2f rad/s at most" % turn_step)
	ok("in bed the camera stays with you in bed", cam_away < 0.9, "%.2f m from the pillow at most" % cam_away)
	queue = ["up"]
	t.bed_menu()
	await watch("cam_up", 15.0, 1.0)
	await wait(1.0)
	ok("getting up stands you where you were", not t.in_bed and me.position.distance_to(Vector3(c.x - 1.5, me.position.y, c.y)) < 0.5 and me.position.y > 1.4, me.position)

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	if Slot.has(self, "--camtest"):
		t = room.together
		t.quick = 1.6
		await camera_run()
		print("BED CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	t = room.together
	t.quick = 1.6
	var me = room.player
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	for who in ["elenwe", "juniper"]:
		var p: Vector3 = room.person_pos(who)
		me.pos = Vector2(p.x, p.z).lerp(c, 0.75)
		me.yaw = atan2(-(p.x - me.pos.x), -(p.z - me.pos.y))
		me.pitch = -0.2
		await wait(0.3)
		queue = ["bye"]
		t.talk_to(who)
		await wait(0.3)
		await shot("menu_" + who)
		await watch("menu_" + who, 20.0)
		for choice in ["hug", "kiss", "pat", "dance"]:
			if who == "juniper" and choice == "pat":
				continue
			t.memory.erase("today")      # a fresh day, so the daily cap on hearts is not in the way
			var before: int = t.memory[who].love
			queue = [choice, "bye"]
			me.pos = c + Vector2(0.1, 0.1)
			t.talk_to(who)
			await watch("%s_%s" % [choice, who], 50.0, 1.2)
			ok("%s warms %s to you" % [choice, who], t.memory[who].love > before, t.memory[who].love)
		var waited := 0.0
		while room.folk.figures[who].mode != "home" and waited < 20.0:
			await wait(0.5)
			waited += 0.5
		ok(who + " goes back to her corner", room.folk.figures[who].mode == "home", room.folk.figures[who].mode)
	queue = ["chat", 0, "flirt", "type", "you are lovely", "", "bye"]
	t.talk_to("elenwe")
	await watch("talk", 70.0, 3.0)
	await wait(8.0)
	me.pos = c + Vector2(-1.5, 0.0)
	me.yaw = PI / 2
	me.pitch = -0.4
	await wait(0.5)
	ok("bed prompt", me.target == "bed", [me.target, me.pos])
	t.get_into_bed()
	await watch("bed_in", 15.0, 0.8)
	ok("you are in bed", t.in_bed and t.linen.visible, [t.in_bed, t.covers.size()])
	await wait(2.0)
	await shot("bed_view")
	me.pitch = -0.5
	for who in ["elenwe", "juniper"]:
		var p: Vector3 = t.head_of(who)
		ok(who + " lies beside you", p.distance_to(t.bed_eye()) < 1.2 and p.y < 1.3, p)
	for choice in ["ke", "kj", "chest", "tummy", "tuck"]:
		queue = [choice, 0]
		t.bed_menu()
		await watch("bed_" + choice, 50.0, 1.2)
	queue = ["story", "tale", "a"]      # the bedtime shelf, then one of Elenwë's own tales
	t.bed_menu()
	await watch("bed_read", 90.0, 6.0)
	queue = ["sleep"]
	t.bed_menu()
	await watch("bed_sleep", 40.0, 2.0)
	queue = ["up"]
	t.bed_menu()
	await watch("bed_up", 15.0, 1.0)
	await wait(1.0)
	ok("you are up again", not t.in_bed and not t.busy and not t.linen.visible)
	for who in ["elenwe", "juniper"]:
		ok(who + " is back in her corner", room.folk.figures[who].mode == "home")
	await shot("after")
	await camera_run()
	print("FPS ", Engine.get_frames_per_second())
	print("BED CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
