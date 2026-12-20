extends "res://scripts/bath_check.gd"
## A self-check of the bath's smaller doings: godot --path . res://scenes/bath.tscn -- --bathplaytest
## Talk, basin, duck, shell, the seats, and the two playful offers during the wash. Pictures go to shots/bathplay_*.png.

var doings

func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Slot.send(self, e)
		await wait(0.1)

func item(label: String) -> Dictionary:
	for it in b.use.items:
		if it.label == label:
			return it
	return {}

# look at a thing from a spot, and wait for its line
func face_to(from: Vector2, label: String) -> bool:
	var it := item(label)
	var box: AABB = b.use._target_box(it)
	var at := box.get_center()
	b.pos = from
	await wait(0.4)
	var d: Vector3 = at - b.cam.global_position
	b.yaw = atan2(-d.x, -d.z)
	b.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.3)
	var good: bool = b.use.label.text == "[E] " + label
	ok("prompt: " + label, good, b.use.label.text)
	var card: Rect2 = b.use.label.get_global_rect()
	var wide: float = b.use.label.get_viewport_rect().size.x
	ok("on a dark card that hugs the words: " + label, b.use.label.is_visible_in_tree() and b.use.label.has_theme_stylebox_override("normal") and card.size.x < wide * 0.75 and absf(card.get_center().x - wide * 0.5) < 2.0 and card.position.x > 0.0, card)
	return good

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	doings = b.play
	for who in b.folk:
		var label := "talk to " + ("Elenwë" if who == "elenwe" else "Wynn")
		var p: Vector3 = b.folk[who].position
		# step back on the side away from the other one: in the tub the two stand barely half a metre apart, and from the
		# middle of the room the one behind the other is hidden by the one in front
		var other: Vector3 = b.folk["second" if who == "elenwe" else "elenwe"].position
		var from := Vector2(p.x, p.z) + (Vector2(p.x - other.x, p.z - other.z)).normalized() * 1.3
		if await face_to(from, label):
			await key(KEY_E)
			var first: String = b.use.note.text
			await key(KEY_E)
			ok(who + " talks, and says something else next", first.length() > 12 and b.use.note.text != first, [first, b.use.note.text])
	# the basin
	if await face_to(Vector2(1.2, 2.85), "wash your hands and face at the basin"):
		await key(KEY_E)
		await wait(1.2)
		ok("you stand at the basin with the tap running", doings.basin_busy and b.use.sinks_on[0] and b.use.locked)
		await shot("bathplay_basin")
		await wait(5.8)
		ok("done at the basin", not doings.basin_busy and not b.use.locked and not b.use.sinks_on[0] and doings.lines_said.has(["elenwe", "basin"]))
	# the duck
	if await face_to(Vector2(4.3, 4.2), "put the duck in the water"):
		await key(KEY_E)
		await wait(1.6)
		ok("the duck goes in", doings.duck_in and not doings.duck.is_empty() and doings.duck[0][0].global_position.distance_to(doings.duck[0][1].origin) > 0.5, doings.duck.size())
		view(Vector2(4.8, 4.9), Vector2(4.1, 4.2), -0.75)
		await wait(0.4)
		await shot("bathplay_duck")
	if await face_to(Vector2(2.0, 5.1), "hold the shell to your ear"):
		await key(KEY_E)
		ok("the shell is heard", doings.get_children().any(func(c): return c is AudioStreamPlayer and c.playing))
	# every seat
	var spots := {"sit on the settee": Vector2(3.2, 5.0), "sit on the edge of the bath": Vector2(4.6, 1.9)}
	for label in spots:
		if await face_to(spots[label], label):
			await key(KEY_E)
			await wait(0.3)
			ok("seated: " + label, b.use.seat != null, b.cam.global_position)
			await shot("bathplay_seat_" + label.get_slice(" ", label.get_slice_count(" ") - 1))
			await key(KEY_S)
			ok("a step stands you up: " + label, b.use.seat == null)
	# the two offers, each pressed while its part of the wash is playing
	view(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
	b.wash.enter()
	while b.wash.busy:
		await wait(0.25)
	for want in [["hair", "blow the foam off your nose", "playHair"], ["rinse", "splash her, gently", "playRinse"]]:
		await key(KEY_E)
		var seen := false
		var waited := 0.0
		while waited < 30.0 and b.wash.busy:
			if doings.offer != null and doings.offer.id == want[0]:
				await wait(0.15)
				seen = b.use.label.text == "[E] " + want[1]
				break
			await wait(0.1)
			waited += 0.1
		ok("the wash offers: " + want[1], seen, [waited, b.use.label.text])
		var step: int = b.wash.step
		await key(KEY_E)
		await wait(0.35)
		await shot("bathplay_%s" % want[0])
		ok("taking it does not move the wash on", b.wash.step == step and b.wash.busy and doings.offer == null)
		await wait(2.8)
		ok("both answer", doings.lines_said.has(["elenwe", want[2]]) and doings.lines_said.has(["second", want[2]]), doings.lines_said.slice(-3))
		await shot("bathplay_%s_after" % want[0])
		while b.wash.busy:
			await wait(0.25)
	b.wash.leave()
	await wait(5.0)
	ok("you can walk again", not b.use.locked and not b.wash.on)
	print("BATH PLAY CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
