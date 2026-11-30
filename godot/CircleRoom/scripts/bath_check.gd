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

# Wynn the ghost on her own: godot --path . res://scenes/bath.tscn -- --bathtest --ghost
func ghost_view(name_: String, away: float, turn: float, height := 0.55, aim := 0.35, bubbles := false) -> void:
	var node: Node3D = b.folk["second"]
	var skel := Folk._find_skel(node)
	var hips: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
	var ahead := (-node.global_basis.z).rotated(Vector3.UP, turn)
	var r: Dictionary = b.data.bounds
	var at := hips + Vector3(ahead.x, 0, ahead.z).normalized() * away + Vector3(0, height, 0)
	at.x = clampf(at.x, r.x0 + 0.08, r.x1 - 0.08)
	at.z = clampf(at.z, r.z0 + 0.08, r.z1 - 0.08)
	var cam := Camera3D.new()
	cam.fov = 50
	b.add_child(cam)
	cam.global_position = at
	cam.look_at(hips + Vector3(0, aim, 0))
	cam.current = true
	b.water.wynn_bubbles.visible = bubbles
	await wait(0.2)
	await shot("ghost_" + name_)
	b.water.wynn_bubbles.visible = true
	cam.queue_free()
	b.cam.current = true

func frame_ms() -> float:
	await wait(0.5)
	var from := Time.get_ticks_usec()
	for i in 120:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - from) / 120000.0

# seated and kneeling: the skirt lies over her lap, her shorts read as cloth, the mist starts at the knee
func ghost_seated(g, skel: Skeleton3D) -> void:
	b.actors.anim.spots.second["kneeling"] = {"x": 1.9, "y": 0.06, "z": 5.5, "yaw": PI / 2, "pose": "kneel"}
	for spot in ["rim", "pouf", "feet", "kneeling"]:
		b.actors.go("second", spot, spot == "kneeling")
		for k in 40:      # until she has got there
			await wait(0.5)
			if b.actors.folk_ids["second"].move.is_empty():
				break
		await wait(4.0)
		ok(spot + ": her body sits where the pose puts it", g.float_k < 0.01 and absf(g.drop) < 0.01 and g.lean.length() < 0.03, [g.float_k, g.drop, g.lean])
		var over := []
		for side in ["L", "R"]:
			var hip: Vector3 = skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_UpperLeg" % side)).origin
			var along: Vector3 = skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_LowerLeg" % side)).origin - hip
			for n in ["2", "2_end"]:
				var at: Vector3 = skel.get_bone_global_pose(skel.find_bone("J_Sec_%s_SkirtFront%s" % [side, n])).origin - hip
				var off: Vector3 = at - along * (at.dot(along) / along.length_squared())
				over.append([snappedf(off.length(), 0.001), off.y > 0.0 or along.normalized().y < -0.5])
		ok(spot + ": the front of her skirt lies over her thighs", g.lap_k > 0.9 and over.all(func(o): return o[0] > 0.085 and o[0] < 0.19 and o[1]), [g.lap_k, over])
		for v in [["front", 0.15], ["quarter", 0.85], ["side", 1.55]]:
			await ghost_view("%s_%s" % [spot, v[0]], 1.25, v[1], 0.45, -0.02)
		await ghost_view(spot + "_back", 1.5, 2.7, 0.5, 0.0)

# her voice: a chime on her words, laughs and hums, her light peaking on the same beats, and silence when she stops
func listen(g, secs: float) -> Array:
	var seen := []
	var until: float = g._t + secs
	while g._t < until:
		await get_tree().process_frame
		seen.append([g._t, g.energy, g.chimes.filter(func(p): return p.playing).size(), g.speaking])
	return seen

func ghost_voice(g, skel: Skeleton3D) -> void:
	await wait(7.0)      # whatever was being said is over
	b.use._note("")
	await wait(1.0)
	var before: int = g.notes
	b.play.say("second", "chat", 0)
	var line: String = b.use.note.text.substr(5).strip_edges()
	var begun: float = g._t
	var seen: Array = await listen(g, 8.0)
	var heard: Array = g.rang.filter(func(r): return r.t >= begun)
	var long: float = clampf(line.length() / g.LETTERS, 0.6, 6.0)
	ok("voice: her line chimes", heard.size() >= 3 and g.notes - before == heard.size(), [heard.size(), line])
	var offs := []
	var rises := []
	for r in heard:
		var peak := [0.0, -1.0]
		var low := 9.0
		for s in seen:
			if s[0] >= r.t - 0.17 and s[0] <= r.t + 0.17 and s[1] > peak[1]:
				peak = [s[0], s[1]]
			if s[0] < r.t - 0.001 and s[0] >= r.t - 0.2:
				low = minf(low, s[1])
		offs.append(snappedf(peak[0] - r.t, 0.001))
		rises.append(snappedf(peak[1] - (low if low < 9.0 else 1.0), 0.01))
	var frame := 0.0
	for i in range(1, seen.size()):
		frame = maxf(frame, seen[i][0] - seen[i - 1][0])
	ok("voice: her light peaks on each note", not offs.is_empty() and offs.all(func(o): return absf(o) <= 0.02) and rises.all(func(r): return r > 0.15), {"off s": offs, "rise": rises, "longest frame": frame})
	var ends: float = begun + long
	ok("voice: nothing sounds after she stops", heard.all(func(r): return r.t <= ends + 0.2) and seen.filter(func(s): return s[0] > ends + 1.0).all(func(s): return s[2] == 0), [snappedf(long, 0.01), snappedf(heard[-1].t - begun if heard else -1.0, 0.01), b.use.note.text != ""])
	var near: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")).origin
	var voices: Array = g.chimes + [g.hummer]
	ok("voice: it comes from her, on the effects bus", voices.all(func(p): return p is AudioStreamPlayer3D and p.bus == &"Effects" and p.global_position.distance_to(near) < 0.4))
	var loudest := -200.0
	for p: AudioStreamPlayer3D in voices:
		var data: PackedByteArray = p.stream.data
		var high := 0
		for i in range(0, data.size(), 2):
			high = maxi(high, absi(data.decode_s16(i)))
		loudest = maxf(loudest, p.max_db + linear_to_db(high / 32767.0))
	var words := linear_to_db(0.04)      # the peak of their speaking notes (voice.gd)
	var tune: float = preload("res://scripts/music.gd").LEVEL + linear_to_db(0.2 * 0.8 * 0.75 * 26000.0 / 32767.0)      # a melody note
	ok("voice: never louder than their lines or the music", loudest <= words and loudest <= tune, "chime %.1f dB, lines %.1f, music %.1f" % [loudest, words, tune])
	b.play.say("second", "chat", 1)
	await listen(g, 0.9)
	b.play.say("elenwe", "chat", 0)
	var cut: float = g._t
	seen = await listen(g, 1.5)
	ok("voice: she falls silent when someone else speaks", g.rang.filter(func(r): return r.t > cut + 0.05).is_empty() and seen[-1][2] == 0 and g.speaking == 0.0)
	await wait(7.0)
	b.use._note("")
	var from: float = g._t
	g.laugh()
	await listen(g, 2.0)
	g.hum()
	seen = await listen(g, 2.6)
	var kinds: Array = g.rang.filter(func(r): return r.t >= from).map(func(r): return r.kind)
	var top := [0.0, -1.0]
	var hum_at: float = g.rang[-1].t
	for s in seen:
		if s[1] > top[1]:
			top = [s[0], s[1]]
	ok("voice: a laugh trills and a hum swells with her light", kinds.count("laugh") == 4 and kinds.count("hum") == 1 and absf(top[0] - hum_at - 1.0) < 0.25 and not g.hummer.playing, [kinds, snappedf(top[0] - hum_at, 0.01)])
	b.actors.go("second", "look", true) if b.actors.anim.spots.second.has("look") else null
	b.play.say("second", "chat", 2)
	var n: int = g.notes
	while g.notes < n + 2:
		await get_tree().process_frame
	await ghost_view("voice_beat", 1.2, 0.3, 0.6, 0.45)
	await wait(7.0)
	from = g._t
	b.wash.enter()
	while b.wash.busy:
		await wait(0.5)
	var wash_kinds: Array = g.rang.filter(func(r): return r.t >= from).map(func(r): return r.kind)
	ok("voice: in the recorded wash her giggle and her lines chime", wash_kinds.has("laugh") and wash_kinds.has("line"), wash_kinds)

func ghost() -> void:
	var her: Node3D = b.folk["second"]
	var g = her.get_node_or_null("Ghost")
	ok("Wynn is a ghost", g != null)
	var skel := Folk._find_skel(her)
	var knee: float = skel.get_bone_global_rest(skel.find_bone("J_Bip_L_LowerLeg")).origin.y
	var clothes := []
	var solid := true
	var misted := []
	for m: MeshInstance3D in her.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is ShaderMaterial:
				var top = mat.get_shader_parameter("mist_top")
				if top == null:      # everything but the legs below her knees: never writes alpha
					solid = solid and not "ALPHA" + " =" in mat.shader.code and not "blend_" in mat.shader.code
				else:
					misted.append(top)
					# a see-through surface may only be bare leg, all of it down by her knee or below
					var arrays := m.mesh.surface_get_arrays(i)
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var high := -10.0
					for n in arrays[Mesh.ARRAY_INDEX]:
						high = maxf(high, verts[n].y)
					solid = solid and "Body_00_SKIN" in mat.resource_name and high < knee + 0.08
			var base := m.mesh.surface_get_material(i)
			var name_ := base.resource_name if base != null else str(m.name)
			if ("CLOTH" in name_ and not "Bubble" in name_) or str(m.name) == "Shorts":
				clothes.append(name_)
				solid = solid and (mat is ShaderMaterial or (mat is BaseMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.albedo_color.a > 0.99))
	ok("her dress and shorts are solid, nothing of her is see-through", clothes.size() >= 2 and solid, clothes)
	ok("the mist starts only below her knees", not misted.is_empty() and misted.all(func(t): return t < knee), [misted, knee])
	if Slot.has(self, "--voice"):
		await ghost_voice(g, skel)
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	if Slot.has(self, "--seated"):
		await ghost_seated(g, skel)
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	var dressed := false
	for m: MeshInstance3D in her.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is ShaderMaterial and "Body_00_SKIN" in mat.resource_name:
				var d = mat.get_shader_parameter("dressed")
				dressed = d != null and d.y > 1.2 and d.x > 0.4 and m.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_CUSTOM0 != 0
	ok("under her dress her skin is drawn as cloth, so none can show through", dressed)
	# out on the open floor, where nothing stands between her and the camera
	b.actors.anim.spots.second["look"] = {"x": 1.9, "y": 0.0, "z": 5.5, "yaw": PI / 2, "pose": "stand"}
	b.actors.go("second", "look", true)
	await wait(2.0)
	for v in [["front", 2.0, 0.0], ["quarter", 2.2, 0.8], ["side", 2.0, 1.57], ["back", 2.0, 3.14]]:
		await ghost_view("idle_" + v[0], v[1], v[2])
	await ghost_view("idle_bubbles", 2.0, 0.4, 0.55, 0.35, true)
	await ghost_view("idle_face", 0.8, 0.25, 0.65, 0.62)
	await ghost_view("idle_legs", 1.35, 0.9, -0.05, -0.38)
	await ghost_view("idle_low", 1.0, -0.4, -0.5, 0.05)
	var low := 9.0
	for n in ["J_Bip_L_Foot", "J_Bip_R_Foot", "J_Bip_L_ToeBase", "J_Bip_R_ToeBase"]:
		var i := skel.find_bone(n)
		if i >= 0:
			low = minf(low, (skel.global_transform * skel.get_bone_global_pose(i).origin).y)
	ok("she floats, her toes clear of the floor", g.float_k > 0.95 and low > 0.1, [g.float_k, low])
	var cost := {"all": [], "drawn only": [], "neither": []}
	for round_ in 3:      # turn and turn about: other windows share the machine
		for how in cost:
			g.visible = how != "neither"
			g.process_mode = Node.PROCESS_MODE_INHERIT if how == "all" else Node.PROCESS_MODE_DISABLED
			cost[how].append(await frame_ms())
	g.visible = true
	g.process_mode = Node.PROCESS_MODE_INHERIT
	for how in cost:
		cost[how].sort()
		print("FRAME ms, her motion and effects %s: %.2f" % [how, cost[how][1]])
	var each: float = g.spent / 1000.0 / maxi(1, g.frames)
	ok("her own work is under 2 ms a frame", each < 2.0, "%.2f ms" % each)
	b.actors.go("second", "towel")
	var leaned := 0.0
	var trailed := 0.0
	for k in 16:
		await wait(0.15)
		leaned = maxf(leaned, absf(g.lean.x))
		for c in g.chains:
			if c.kind == "hair":
				trailed = maxf(trailed, c.swing.length())
		if k == 4:
			await ghost_view("glide_side", 2.3, 1.5)
		if k == 8:
			await ghost_view("glide_quarter", 2.3, 0.7)
	ok("she leans into her glide and her hair trails", leaned > 0.05 and trailed > 0.12, [leaned, trailed])
	await wait(4.0)
	ok("she settles when she stops", absf(g.lean.x) < 0.04 and g.velocity.length() < 0.05, [g.lean, g.velocity])
	b.actors.talk("second")
	var bright := 0.0
	for k in 12:
		await wait(0.15)
		bright = maxf(bright, g.energy)
		if k == 6:
			await ghost_view("talk", 1.3, 0.2, 0.6, 0.45)
	ok("her light answers her voice", bright > 1.2, bright)
	await ghost_seated(g, skel)
	b.actors.go("second", "idle")
	await wait(6.0)
	b.wash.enter()
	await wait(2.0)
	await ghost_view("wash_sit", 2.0, 0.6, 0.6, 0.2)
	while b.wash.busy:
		await wait(0.5)
	b.wash.press()
	for k in 3:
		await wait(2.0)
		await ghost_view("wash_%d" % k, 1.7, 0.5 - k * 0.6, 0.6, 0.2)
	var sane := true
	for i in skel.get_bone_count():
		sane = sane and skel.get_bone_global_pose(i).is_finite()
	ok("her bones stay sound", sane)
	print("BATH CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	if Slot.has(self, "--ghost"):
		await ghost()
		return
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
