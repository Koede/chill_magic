extends Node
## Goes through the whole pipe ritual by itself: godot --path . res://scenes/bath.tscn -- --pipetest
## Pictures go to shots/pipe_*.png.

@onready var b = get_parent()
var p
var bad := 0
var n := 0

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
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
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/pipe_%02d_%s.png" % [n, name_])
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
	while (p.exhale > 0.0 or not p.guest.is_empty()) and waited < 12.0:
		await wait(0.3)
		waited += 0.3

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
	p.start()
	await wait(1.5)
	ok("you sit down to the tray", p.active and p.step == "pick" and b.use.locked)
	await shot("tray")
	await bowl("moth_orchid", true)
	await wait(1.5)
	await shot("lying")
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
	for who in ["elenwe", "wynn"]:
		p.offer(who)
		await wait(2.4)
		await shot(who + "_drawing")
		await wait(1.9)
		await shot(who + "_after")
		await settle()
		ok(who + " takes a puff", p.puffs.get(who, 0) == 1, p.puffs)
	ok("Elenwë coughs", p.coughs >= 2)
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
		await draw_for(2.2 * float(p.herb_of(plant).lung))
		await wait(4.0)
		await shot(plant + "_smoke")
		ok(plant + ": its shape appears", p.shapes_made.get(p.herb_of(plant).shape, 0) >= 1, p.shapes_made)
		p.stop()
		await wait(0.5)
	print("FPS ", Engine.get_frames_per_second())
	print("PIPE CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
