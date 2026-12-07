extends Node
## Goes through the whole pipe ritual by itself: godot --path . res://scenes/bath.tscn -- --pipetest
## Pictures go to shots/pipe_*.png.

@onready var b = get_parent()
var p
var bad := 0
var n := 0

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

# the ritual runs slower than the clock when frames are long (the four-view grid), so wait for what should happen
func until(done: Callable, limit := 20.0) -> void:
	var waited := 0.0
	while not done.call() and waited < limit:
		await wait(0.2)
		waited += 0.2

func shot(name_: String) -> void:
	if DisplayServer.get_name() == "headless":
		return   # no renderer: the frame is never drawn (Godot 4.7 headless), and the wait would never end
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/pipe_%02d_%s.png" % [n, name_])
	n += 1

func press_until(step: String, limit := 12) -> void:
	for i in limit:
		if p.step != step:
			return
		p.press()
		await wait(0.7)

func draw_for(secs: float) -> void:
	p.fake_hold = true
	p.start_inhale()
	await wait(secs)
	p.fake_hold = false
	p.end_inhale()

func settle() -> void:
	var waited := 0.0
	while (p.exhale > 0.0 or not p.guest.is_empty() or not p.share.is_empty()) and waited < 25.0:
		await wait(0.3)
		waited += 0.3

# how far over the screen (0 to 1 each way) the outlines of the smoke shapes have reached, where they are being drawn to
var reach := Rect2()
func _process(_dt: float) -> void:
	if p == null or not p.active:
		return
	var screen: Vector2 = b.cam.get_viewport().get_visible_rect().size
	for sh in p.shapes:
		if sh.kind == "ring" or sh.t < 0.2:
			continue
		for it in sh.items:
			var pool: PipePool = it[0]
			if pool.gen[it[1]] != it[2] or b.cam.is_position_behind(pool.target[it[1]]):
				continue
			var at: Vector2 = b.cam.unproject_position(pool.target[it[1]]) / screen
			reach = Rect2(at, Vector2.ZERO) if reach.size == Vector2.ZERO and reach.position == Vector2.ZERO else reach.expand(at)

# a picture of one of them from close by, then the view goes back
func face(who: String, name_: String) -> void:
	var f = p.acting._figure(who)
	var head: Vector3 = p.acting._head(f)
	var extra := Camera3D.new()
	extra.fov = 38
	b.add_child(extra)
	var front: Vector3 = -(f.node.global_basis.z).normalized()
	extra.look_at_from_position(head + front * 0.75 + Vector3(0, 0.06, 0), head - Vector3(0, 0.06, 0))
	extra.current = true
	await get_tree().process_frame
	await shot(name_)
	extra.queue_free()
	b.cam.current = true

func _on_screen(at: Vector3) -> Vector2:
	return b.cam.unproject_position(at)

# points along a helper's arms and hands, as they show on screen
func _arms(who: String) -> Array:
	var skel := Folk._find_skel(b.folk[p.WHO[who]])
	var out := []
	for sd in ["L", "R"]:
		var chain := ["UpperArm", "LowerArm", "Hand", "Middle2"].map(func(n): return skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_%s" % [sd, n])).origin)
		for i in chain.size() - 1:
			for k in 5:
				var at: Vector3 = chain[i].lerp(chain[i + 1], k / 4.0)
				if (b.cam.global_transform.affine_inverse() * at).z < -0.05:
					out.append(_on_screen(at))
	return out

# where the words of the list are
func _menu() -> Rect2:
	var r := Rect2()
	for c in p.list.get_children():
		var one: Rect2 = c.get_global_rect()
		one.size.x = c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x + 8.0
		r = one if r.size == Vector2.ZERO else r.merge(one)
	return r

# FWI-102, making up the bowl: nothing of theirs lies over the plants, grinder, pipe, matches or the list
func tray_is_clear(name_: String) -> void:
	var things: Array = [p.matchbox.global_position, p.pipe.global_position, p.grinder.global_position]
	for q in p.data.pots:
		things.append(p.set_node.to_global(Vector3(q.top[0], q.top[1], q.top[2])))
	var tray := Rect2(_on_screen(things[0]), Vector2.ZERO)
	for at in things:
		tray = tray.expand(_on_screen(at))
	tray = tray.grow(b.cam.get_viewport().get_visible_rect().size.y * 0.04)
	var menu := _menu()
	for who in ["elenwe", "wynn"]:
		var over := _arms(who).filter(func(q): return tray.has_point(q) or menu.has_point(q))
		ok("%s: %s keeps clear of the tray and the list" % [name_, who], over.is_empty(), over.slice(0, 3))
	ok(name_ + ": Wynn's bubbles rest", not b.water.wynn_bubbles.visible)

# FWI-102, lying back: no hand or arm, and not the list, over either face
func faces_are_clear(name_: String) -> void:
	var menu := _menu()
	for who in ["elenwe", "wynn"]:
		var skel := Folk._find_skel(b.folk[p.WHO[who]])
		var head: Transform3D = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head"))
		var face_at: Vector3 = head * Vector3(0, 0.05, -0.08)
		var middle := _on_screen(face_at)
		var r := middle.distance_to(_on_screen(face_at + b.cam.global_basis.x * 0.07))
		var over := []
		for other in ["elenwe", "wynn"]:
			over.append_array(_arms(other).filter(func(q): return q.distance_to(middle) < r))
		ok("%s: %s's face is clear" % [name_, who], over.is_empty() and (menu.size == Vector2.ZERO or not menu.grow(r).has_point(middle)), [over.size(), middle, r])

func bowl(plant: String, help: bool) -> void:
	p.pick_plant(plant)
	await wait(0.8)
	await shot(plant + "_picked")
	p.choose_(0)      # close the grinder
	await wait(0.2)
	ok(plant + ": to the grinder", p.step == "grind", p.step)
	if help:
		p.help_grind()
	else:
		p.fake_hold = true
	await wait(1.2)
	await shot(plant + "_grinding")
	await until(func(): return p.step != "grind")
	p.fake_hold = false
	ok(plant + ": ground", p.step == "pinch", p.step)
	await press_until("pinch")
	ok(plant + ": two pinches", p.step == "pack", p.step)
	await shot(plant + "_packing")
	tray_is_clear(plant + " packing")
	await press_until("pack")
	await wait(0.8)
	ok(plant + ": packed", p.step == "strike", p.step)
	if help and p.helped == "":
		p.help_match()
	else:
		p.press()
	await wait(0.8)
	await shot(plant + "_match")
	p.fake_hold = true
	await until(func(): return p.step != "light")
	p.fake_hold = false
	ok(plant + ": lit, lying back", p.step == "smoke" and p.ember_k >= 1.0, [p.step, p.ember_k])

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(3.0)
	p = b.pipe_ritual
	b.pos = Vector2(3.2, 5.0)
	b.yaw = PI
	b.pitch = -0.5
	await wait(0.5)
	var seen: bool = p.matchbox.is_visible_in_tree() and p.pipe.is_visible_in_tree() and b.cam.is_position_in_frustum(p.pipe.global_position)
	ok("the herb tray is there to be seen before you sit", seen and not p.active)
	await shot("before_sitting")
	p.start()
	await wait(1.5)
	ok("you sit down to the tray", p.active and p.step == "pick" and b.use.locked)
	await shot("tray")
	tray_is_clear("picking")
	await bowl("moth_orchid", true)
	await wait(1.5)
	await shot("lying")
	faces_are_clear("lying back")
	var screen: Vector2 = b.cam.get_viewport().get_visible_rect().size
	for who in ["elenwe", "wynn"]:       # FWI-89: each head well inside the view
		var head: Vector3 = p.acting._head(p.acting._figure(who))
		var at: Vector2 = b.cam.unproject_position(head) / screen
		ok(who + " is in view while you lie back", not b.cam.is_position_behind(head) and at.x > 0.08 and at.x < 0.92 and at.y > 0.05 and at.y < 0.97, at)
	var towel = b.folk["second"].find_child("Towel", true, false)      # FWI-91: what Wynn wears is solid, never see-through (now her white towel set)
	ok("Wynn's towel set reads as clothing", towel != null and towel.visible and not "ALPHA" + " =" in towel.material_override.shader.code, towel)
	await draw_for(0.4)
	await wait(1.2)
	await shot("ring")
	ok("a quick puff makes a ring", p.shapes_made.get("ring", 0) >= 1, p.shapes_made)
	await settle()
	await draw_for(2.2)
	await wait(3.5)
	await shot("moths")
	ok("a deep breath makes the plant's shape", p.shapes_made.get("moth", 0) >= 1, p.shapes_made)
	await settle()
	await draw_for(4.2)
	await wait(0.5)
	ok("holding far too long makes you cough", p.coughs >= 1)
	await settle()
	# a breath out for them to share: the cloud hangs between them, then both purse their lips and draw it in as wisps
	p.share_armed = true
	p.fake_hold = true
	p.start_inhale()
	await wait(0.3)
	p.breath = 0.6      # a good long draw, however slowly the frames come
	p.fake_hold = false
	p.end_inhale()
	await until(func(): return not p.share.is_empty() and not p.share.out)
	ok("your shared breath gathers into a cloud between them", p.share.get("parts", []).size() > 20, p.share.get("parts", []).size())
	await until(func(): return p.acting.doing("elenwe") == "sip" and p.acting.doing("wynn") == "sip", 8.0)
	await wait(1.6)
	await shot("share_sipping")
	ok("both purse their lips to it", p.acting.shown["elenwe"].u > 0.7 and p.acting.shown["wynn"].u > 0.7, [p.acting.shown["elenwe"].u, p.acting.shown["wynn"].u])
	await face("elenwe", "share_elenwe")
	await face("wynn", "share_wynn")
	await until(func(): return p.share.is_empty(), 16.0)
	ok("each of them draws wisps of it in, and the cloud is gone", p.share.is_empty() and p.shared_in.get("elenwe", 0) > 5 and p.shared_in.get("wynn", 0) > 5, p.shared_in)
	await settle()
	var puffs := 0
	for who in ["elenwe", "wynn"]:
		for coughing in [false, true]:
			p.cough_chance = {"elenwe": 1.0 if coughing else 0.0, "wynn": 1.0 if coughing else 0.0}
			var asked: int = p.acting.asked
			p.offer(who)
			await until(func(): return p.guest.get("phase", "") == "hold")
			await shot(who + "_enjoying")
			faces_are_clear(who + " draws")
			var skel := Folk._find_skel(b.folk[p.WHO[who]])
			var knuckle := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_Middle1" % ("R" if who == "wynn" else "L"))).origin
			var gap: float = knuckle.distance_to(p.pipe.global_position)
			ok(who + " has the pipe in her fingers, not beside her hand (FWI-255, item 163)", gap < 0.06, gap)
			await face(who, who + "_face_draw")
			if coughing:
				await until(func(): return p.acting.doing(who) == "cough")
				await wait(0.45)
				await face(who, who + "_face_cough")
				await until(func(): return p.acting.asked > asked)
				await wait(0.7)
				await face("wynn" if who == "elenwe" else "elenwe", who + "_friend_asks")
				ok(who + " coughs and is asked after", p.acting.coughed.get(who, 0) == 1 and p.acting.asked > asked, [p.acting.coughed, p.acting.asked])
			else:
				await until(func(): return p.acting.doing(who) == "bliss")
				await wait(0.8)
				await face(who, who + "_face_bliss")
				ok(who + " enjoys it without a cough", p.acting.coughed.get(who, 0) == 0, p.acting.coughed)
			await settle()
		ok(who + " closes her eyes on the draw", p.acting.peak_close.get(who, 0.0) > 0.85, p.acting.peak_close)
		ok(who + " takes her puffs", p.puffs.get(who, 0) == 2, p.puffs)
	p.set_holder("wynn")
	await wait(1.5)
	await shot("wynn_holds")
	p.stop()
	await wait(0.5)
	ok("setting it down gives you the room back", not p.active and not b.use.locked)
	for plant in ["hearthroot", "cloudmint", "firefly_fern", "duskrose", "starthistle"]:
		p.start()
		await wait(1.0)
		await bowl(plant, false)
		await wait(1.0)
		b.pitch = 0.42      # lying back, looking where the ritual leaves you
		reach = Rect2()
		await draw_for(2.35 * float(p.herb_of(plant).lung))      # as full a breath as goes without a cough
		await wait(4.0)
		await shot(plant + "_smoke")
		ok(plant + ": its shape appears", p.shapes_made.get(p.herb_of(plant).shape, 0) >= 1, p.shapes_made)
		await until(func(): return p.shapes.is_empty())
		await shot(plant + "_gone")
		ok(plant + ": its shape stays whole in the view for as long as it lasts (FWI-104)", reach.size != Vector2.ZERO and reach.position.x > 0.02 and reach.position.y > 0.03 and reach.end.x < 0.98 and reach.end.y < 0.97, reach)
		p.stop()
		await wait(0.5)
	print("FPS ", Engine.get_frames_per_second())
	print("PIPE CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
