extends Node
## More checks, chosen by flag:
##   -- --fuzztest      (room) and --bathfuzztest (bath): mashes keys, walks and looks at random, and watches that you
##                      stay inside the walls, nothing becomes NaN, and Esc / a walk key always gives you the room back
##   -- --bonestest     (room) and --bathbonestest: watches every skeleton for broken or whirling bones
##   -- --dresstest     (bath): both attendants stay visible, upright and in opaque clothing
##   -- --triptest      (room): through the shell to the bath and back through the hatch, three times

var s                      # the room or the bath
var bad := 0
var rng := RandomNumberGenerator.new()

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout

func shot(name_: String) -> void:
	if DisplayServer.get_name() == "headless":
		return      # no window draws no frame: waiting for one would never end, and there is nothing to photograph
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/extra_%s.png" % name_.validate_filename().replace(" ", "_"))

func _ready() -> void:
	s = get_parent()
	rng.seed = 7
	DirAccess.make_dir_absolute("res://shots")
	await wait(3.0)
	if Slot.has(self, "--triptest"):
		await trip()
		return
	if Slot.has(self, "--fuzztest") or Slot.has(self, "--bathfuzztest"):
		await fuzz(Slot.has(self, "--bathfuzztest"))
	elif Slot.has(self, "--bonestest") or Slot.has(self, "--bathbonestest"):
		await bones()
	elif Slot.has(self, "--dresstest"):
		await dress()
	finish()

func finish() -> void:
	print("EXTRA CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

func fuzz(in_bath: bool) -> void:
	var me = s if in_bath else s.player
	var keys := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_E, KEY_E, KEY_E, KEY_1, KEY_2, KEY_3, KEY_4, KEY_F, KEY_G, KEY_Q, KEY_ESCAPE]
	if in_bath:
		keys = keys.filter(func(k): return k != KEY_Q)
	for round_ in 12:
		for step in 14:
			var k: Key = keys[rng.randi() % keys.size()]
			me.yaw = rng.randf() * TAU
			me.pitch = rng.randf_range(-0.9, 0.6)
			key(k, true)
			await wait(rng.randf_range(0.1, 0.7))
			key(k, false)
			await wait(0.1)
			if not is_inside_tree():
				return
		var p: Vector2 = me.pos
		var inside: bool
		if in_bath:
			inside = p.x > -0.3 and p.x < 6.7 and p.y > -0.5 and p.y < 7.3
		else:
			inside = p.distance_to(Vector2(s.data.centre[0], s.data.centre[2])) < s.data.radius + 4.0
		ok("round %d: you are still inside the walls" % round_, inside, p)
		ok("round %d: the camera is sound" % round_, get_viewport().get_camera_3d().global_transform.is_finite(), p)
		await shot("%s_fuzz_%02d" % ["bath" if in_bath else "room", round_])
	# whatever the mashing started, Esc and a walk key must give you control back (in the bath the guided scenes, the tub's
	# tea and the washing, are left early with Q (bath_take.gd, bath_wash.gd))
	var ways := [KEY_ESCAPE, KEY_ESCAPE, KEY_W] + ([KEY_Q] if in_bath else [])
	for i in 8:
		for k in ways:
			key(k, true)
			await wait(0.5)
			key(k, false)
		if get_viewport().has_meta("menu"):      # the settings screen, which Esc opens and shuts
			key(KEY_ESCAPE, true)
			await wait(0.2)
			key(KEY_ESCAPE, false)
		await wait(2.0)
	if not in_bath and s.together.in_bed:      # walk keys rightly do nothing in bed: get up, as the bed menu would
		await s.together.get_up()
		await wait(2.0)
	var before: Vector2 = me.pos
	var moved := false
	for yaw in [0.0, PI / 2, PI, -PI / 2]:
		me.yaw = yaw
		key(KEY_W, true)
		await wait(1.0)
		key(KEY_W, false)
		moved = moved or me.pos.distance_to(before) > 0.15
	await shot("%s_fuzz_end" % ["bath" if in_bath else "room"])
	ok("you can walk again afterwards", moved, [before, me.pos])

func skeletons(n: Node, out: Array) -> Array:
	if n is Skeleton3D and (n as Skeleton3D).find_bone("J_Bip_C_Head") >= 0 and (n as Skeleton3D).is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		skeletons(c, out)
	return out

func bones() -> void:
	var folk := skeletons(s, [])
	ok("there is somebody to watch", folk.size() >= 2, folk.size())
	var names := ["J_Bip_C_Spine", "J_Bip_C_Neck", "J_Bip_C_Head", "J_Bip_L_UpperArm", "J_Bip_R_UpperArm", "J_Bip_L_LowerArm",
		"J_Bip_R_LowerArm", "J_Bip_L_UpperLeg", "J_Bip_R_UpperLeg", "J_Bip_L_LowerLeg", "J_Bip_R_LowerLeg"]
	for round_ in 10:
		var last := {}
		var worst := {}
		var broken := {}
		var t := 0.0
		var stood := Time.get_ticks_msec()
		while t < 4.0:
			await get_tree().process_frame
			var dt := maxf(get_process_delta_time(), 0.001)
			t += dt
			for i in folk.size():
				var sk: Skeleton3D = folk[i]
				for n in names:
					var b := sk.find_bone(n)
					if b < 0:
						continue
					var q := sk.get_bone_pose_rotation(b)
					if not q.is_finite() or absf(q.length() - 1.0) > 0.02:
						broken[i] = n
					var id := "%d/%s" % [i, n]
					if last.has(id):
						var turn: float = last[id].angle_to(q)
						if turn > PI:
							turn = TAU - turn
						# a bone that jumps more than this in one frame, beyond what its speed allows, is whirling
						if turn > maxf(1.2, 14.0 * dt):
							worst[id] = maxf(worst.get(id, 0.0), turn)
					last[id] = q
		await shot("bones_%s_%02d" % [s.name, round_])
		ok("watch %d: every bone rotation is sound" % round_, broken.is_empty(), broken)
		ok("watch %d: no head or limb jumps or spins" % round_, worst.is_empty(), worst)

func dress() -> void:
	for round_ in 6:
		for who in s.folk:
			var f: Node3D = s.folk[who]
			s.pos = Vector2(f.position.x, f.position.z) - Vector2(-sin(f.rotation.y), -cos(f.rotation.y)) * -1.9
			s.pos = s.pos.clamp(Vector2(0.4, 0.4), Vector2(6.0, 6.5))
			var to: Vector2 = Vector2(f.position.x, f.position.z) - s.pos
			s.yaw = atan2(-to.x, -to.y)
			s.pitch = -0.35
			await wait(0.6)
			await shot("dress_%s_%d" % [who, round_])
			var opaque := []
			for m in f.find_children("*", "MeshInstance3D", true, false):
				if not m.visible or m.mesh == null:
					continue
				for i in m.mesh.get_surface_count():
					var base: Material = m.mesh.surface_get_material(i)
					var name_ := base.resource_name if base != null else str(m.name)
					if "CLOTH" in name_ and not "Bubble" in name_ or str(m.name) in ["Swimsuit", "Shorts", "Towel"]:
						var mat: Material = m.get_active_material(i)
						if mat != null and not mat.has_meta("gone") and (mat is ShaderMaterial or (mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA and mat.albedo_color.a > 0.99)):
							opaque.append(name_)
			ok("%s wears opaque clothing (look %d)" % [who, round_], not opaque.is_empty(), opaque)
			ok("%s is there to be seen (look %d)" % [who, round_], f.is_visible_in_tree() and f.global_transform.is_finite() and f.position.y > -1.2 and f.position.y < 1.5, f.position)
		await wait(2.0)

# each new scene brings a new copy of this check, so the count of trips lives on the viewport
func trip() -> void:
	var vp := get_viewport()
	var n: int = vp.get_meta("trips", 0)
	var in_bath: bool = "use" in s
	await shot("trip_%d" % n)
	var live := 0
	for sk in skeletons(s, []):
		live += 1
	ok("trip %d: %s is here with its people" % [n, "the bath" if in_bath else "the circle room"], live >= 2, live)
	ok("trip %d: the camera is up" % n, vp.get_camera_3d() != null)
	if n > 0 and not Slot.grid(self):
		ok("trip %d: the loading screen covered the change and went away" % n, Loading.shown_for == ("bath" if in_bath else "main") and not Loading.visible, [Loading.shown_for, Loading.visible])
	if n >= 6:
		vp.remove_meta("trips")
		finish()
		return
	vp.set_meta("trips", n + 1)
	if bad:
		vp.set_meta("trips_bad", vp.get_meta("trips_bad", 0) + bad)
	if in_bath:
		s.use._hatch()
	else:
		s.open_shell()
	# loading takes real time and a check's clock runs far faster than that, so this wait is by the wall clock
	var tree := get_tree()
	var until := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < until:
		await tree.process_frame
		if not is_inside_tree():
			return      # you went through: the next room has its own copy of this check
	ok("trip %d: the door takes you through" % n, false, "still in the same place")
	finish()
