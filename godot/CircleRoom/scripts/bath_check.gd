extends Node
## Plays the whole wash and checks it: godot --path . res://scenes/bath.tscn -- --bathtest
## Pictures go to shots/ (one every two seconds of the wash, plus the clothing check with all bubbles removed),
## and the loudest sound heard in each part is printed.

@onready var b = get_parent()
var bad := 0
var peak := -200.0
var cued := []             # lines seen on screen with a [stage cue] still in them

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _process(_dt: float) -> void:
	if b.use.note.text.contains("[") and not b.use.note.text in cued:
		cued.append(b.use.note.text)
	peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(0, 0))

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/bath_%s.png" % n)

func view(p: Vector2, look: Vector2, pitch := -0.15) -> void:
	b.pos = p
	var d := look - p
	b.yaw = atan2(-d.x, -d.y)
	b.pitch = pitch

# stand back and look at one of them, with the water effects off, from in front
func inspect(who: String, name_: String, back := false, away := 1.6, height := 1.45) -> void:
	var node: Node3D = b.folk[who]
	var skel := Folk._find_skel(node)
	var hips: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
	var ahead := -node.global_basis.z.normalized() * (-1.0 if back else 1.0)
	var cam := Camera3D.new()
	cam.fov = 55
	b.add_child(cam)
	var at := hips + Vector3(ahead.x, 0, ahead.z).normalized() * away + Vector3(0, height - 0.9, 0)
	var r: Dictionary = b.data.bounds      # stay inside the walls
	at.x = clampf(at.x, r.x0 + 0.08, r.x1 - 0.08)
	at.z = clampf(at.z, r.z0 + 0.08, r.z1 - 0.08)
	cam.global_position = at
	cam.look_at(hips + Vector3(0, 0.12, 0))
	cam.current = true
	await wait(0.15)
	await shot(name_)
	cam.queue_free()
	b.cam.current = true

func clothing(name_: String) -> void:
	var shown: bool = b.water.visible
	b.water.visible = false
	var bubbles: GPUParticles3D = b.water.wynn_bubbles
	if bubbles != null:
		bubbles.visible = false
	for who in b.folk:
		await inspect(who, "dressed_%s_%s_front" % [name_, who])
		await inspect(who, "dressed_%s_%s_back" % [name_, who], true)
	b.water.visible = shown
	if bubbles != null:
		bubbles.visible = true

# your own body: your own look down, then from all round, with the water and without
func yourself(name_: String) -> void:
	var was: float = b.pitch
	for p in [-0.75, -1.35]:
		b.pitch = p
		await wait(0.4)
		await shot("you_%s_down_%d" % [name_, int(-p * 100)])
	b.pitch = was
	var you: Node3D = b.wash.you
	var skel := Folk._find_skel(you)
	var chest: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Chest")).origin
	var ahead := -skel.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var cam := Camera3D.new()
	cam.fov = 55
	b.add_child(cam)
	for who in b.folk:      # nobody standing in the way
		b.folk[who].visible = false
	for wet in [true, false]:
		b.water.visible = wet
		var views := {"front": ahead, "left": ahead.rotated(Vector3.UP, 1.5), "right": ahead.rotated(Vector3.UP, -1.5), "back": -ahead}
		for v in views:
			cam.look_at_from_position(chest + views[v] * 0.8 + Vector3(0, 0.75, 0), chest - Vector3(0, 0.15, 0))
			cam.current = true
			await wait(0.15)
			await shot("you_%s_%s_%s" % [name_, v, "water" if wet else "dry"])
	b.water.visible = true
	for who in b.folk:
		b.folk[who].visible = true
	cam.queue_free()
	b.cam.current = true

func play(name_: String) -> void:
	peak = -200.0
	var n := 0
	var before: Dictionary = {}
	for who in b.folk:
		before[who] = b.folk[who].global_position
	var travelled := 0.0
	var clock := 0.0
	while b.wash.busy:
		await wait(0.5)
		clock += 0.5
		for who in b.folk:
			travelled += before[who].distance_to(b.folk[who].global_position)
			before[who] = b.folk[who].global_position
		if int(clock * 2) % 4 == 0:
			await shot("%s_%02d" % [name_, n])
			n += 1
		if clock > 60.0:
			break
	ok(name_ + " finishes", not b.wash.busy, "%.1f s, they moved %.1f m" % [clock, travelled])
	ok(name_ + " is heard", peak > -50.0, "loudest %.1f dB" % peak)

# every line the bath can say, from its data files
func spoken(v, out: Array) -> void:
	if v is String:
		if v.contains("["):
			out.append(v)
	elif v is Array:
		for x in v:
			spoken(x, out)
	elif v is Dictionary:
		for x in v.values():
			spoken(x, out)

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	ok("recorded wash is in use", b.wash is BathTake)
	ok("Elenwe wears her swimsuit", b.folk["elenwe"].find_child("Swimsuit", true, false) != null)
	ok("Wynn wears shorts under her skirt", b.folk["second"].find_child("Shorts", true, false) != null)
	var wraps := [b.wash.you, b.body.root].map(func(n): return n.find_child("Wrap", true, false))
	ok("your own body wears a solid linen wrap", wraps.all(func(w): return w != null and w.visible and not "ALPHA =" in w.material_override.shader.code and w.get_parent().find_children("*", "MeshInstance3D", true, false).all(func(m): return m == w or not m.visible)), wraps)
	var with_cues := []
	for f in ["bath_lines", "pipe"]:
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f))
		spoken(d.lines if f == "pipe" else d, with_cues)
	for t in b.wash.data.takes.values():
		for e in t.events:
			if e[1] == "note":
				spoken(e[2][0], with_cues)
	var left := with_cues.filter(func(l): return "[" in BathUse.clean(l) or "]" in BathUse.clean(l))
	ok("cleaning takes every stage cue out", not with_cues.is_empty() and left.is_empty(), [with_cues.size(), left])
	view(Vector2(1.0, 6.3), Vector2(3.4, 2.5))
	await wait(0.5)
	await shot("room")
	await clothing("standing")
	view(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
	b.wash.enter()
	await play("sit")
	await clothing("rim")
	await yourself("rim")
	var i := 0
	while b.wash.step < b.wash.data.steps.size() - 1:
		b.wash.press()
		await play("step%d" % i)
		await clothing("after%d" % i)
		if b.wash.you.is_visible_in_tree():
			await yourself("after%d" % i)
		i += 1
	b.wash.leave()
	await play("finish")
	await wait(1.0)
	b.use.sinks_on[0] = true
	b.use.sinks_on[1] = true
	view(Vector2(1.9, 3.5), Vector2(0.3, 3.2), -0.2)
	await wait(5.0)
	await shot("basin_steam")
	ok("you can walk again", not b.use.locked and not b.wash.on)
	ok("no stage cue was printed", cued.is_empty(), cued)
	await shot("after")
	print("FPS ", Engine.get_frames_per_second())
	print("BATH CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
