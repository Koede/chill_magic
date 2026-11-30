extends Node
## Walks through every menu choice and the bed, choosing for itself: godot --path . -- --bedtest
## Pictures go to shots/together_*.png.

@onready var room = get_parent()
var t
var bad := 0
var queue := []          # the answers to give, in order

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/together_%s.png" % n)

func _process(_dt: float) -> void:
	if t != null and t.menu_open and not queue.is_empty():
		var want = queue.pop_front()
		for item in t.menu_items:
			if str(item[1]) == str(want):
				t.chosen.emit(item[1])
				return
		t.chosen.emit(t.menu_items[0][1])
	elif t != null and t.entry.visible:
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

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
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
	queue = ["read", "a"]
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
	print("FPS ", Engine.get_frames_per_second())
	print("BED CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
