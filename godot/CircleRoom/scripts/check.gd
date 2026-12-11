extends "res://scripts/check_base.gd"
## A self-check with simulated key presses: godot --path . -- --test   (pictures go to shots/)

var peak := -200.0

func _process(_dt: float) -> void:
	peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(0, 0))
@onready var room = get_parent()
@onready var me = room.player

func shot(n: String) -> void:
	await frames(4)
	if DisplayServer.get_name() == "headless":
		return   # no renderer to take a picture from
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/%s.png" % n)

func stand(p: Vector2, look: Vector2) -> void:
	me.pos = p
	me.floor_y = me.GALLERY if me.up else me.floor_at(p)   # a jump, so the eye doesn't glide down the steps first
	var d := look - p
	me.yaw = atan2(-d.x, -d.y)
	me.pitch = -0.1

func _ready() -> void:
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	await shot("start")
	var c := Vector2(room.data.centre[0], room.data.centre[2])
	var views := {"bed": Vector2(-1, 0), "closet": Vector2(1, 0), "desk": Vector2(0, -1), "stove": Vector2(0, 1)}
	for v in views:
		stand(c - views[v] * 0.5, c + views[v] * 3)
		await shot(v)
	stand(c + Vector2(0.4, -0.3), c + Vector2(-3, -0.3))
	await frames(3)
	var a: Vector2 = me.pos
	press(KEY_W, true)
	await wait(0.5)
	press(KEY_W, false)
	await frames(3)
	ok("W walks forward", me.pos.x < a.x - 0.4, a.distance_to(me.pos))
	stand(c, c + Vector2(-5, 0))
	press(KEY_W, true)
	press(KEY_SHIFT, true)
	await wait(4.0)
	press(KEY_W, false)
	press(KEY_SHIFT, false)
	ok("the bed side stops you", me.pos.distance_to(c) < 2.3, me.pos.distance_to(c))
	var den := Vector2(c.x + room.data.den.z, c.y - room.data.den.x)
	stand(c.lerp(den, 0.3), den)
	press(KEY_W, true)
	await wait(1.2)
	press(KEY_W, false)
	await wait(0.6)
	ok("the steps go down into the den", me.floor_y < -0.3, [me.floor_y, me.pos])
	await shot("den")
	stand(c, c + Vector2(0, 3))
	var desk: bool = room.parts.desk.on
	await tap(KEY_1)
	ok("number keys leave the furniture alone", room.parts.desk.on == desk)
	me.debug_keys = true
	var names := {KEY_1: "desk", KEY_2: "tea", KEY_3: "lamps", KEY_4: "sky", KEY_5: "shut", KEY_6: "ladder"}
	for k in names:
		var p: Dictionary = room.parts[names[k]]
		var was: bool = p.on
		var n: Node3D = p.moves[0].n
		var t0 := n.transform
		var v0 := n.visible
		await tap(k)
		await wait(3.2)
		ok(names[k] + " moves", p.on != was and (n.transform != t0 or n.visible != v0))
		me.pitch = 0.6 if names[k] == "sky" else -0.1
		await shot("part_" + names[k])
	for k in names:
		await tap(k)
	await wait(3.2)
	for k in ["sky", "shut"]:
		var at: Vector3 = room.parts[k].pos
		var spot := Vector2(at.x, at.z)
		stand(spot + (c - spot).normalized() * 0.8, spot)
		me.pitch = atan2(at.y - me.EYE - me.floor_y, 0.8)   # look straight at it, since the roof wheel and the curtains are near each other; from the floor you stand on
		await frames(3)
		ok(k + " prompt", me.target == k and me.words(k) == room.WORDS[k][0], [me.target, me.pos])
		await tap(KEY_E)
		await wait(2.5)
		ok(k + " moves with E", room.parts[k].on, room.parts[k].t)
		await tap(KEY_E)
	await wait(2.5)
	var l: Vector3 = me.ladder_point()
	stand(c, Vector2(l.x, l.z))
	await frames(3)
	ok("ladder prompt", me.target == "ladder", [me.target, me.pos])
	await tap(KEY_E)
	await wait(3.0)
	l = me.ladder_point()
	stand(c, Vector2(l.x, l.z))
	await frames(3)
	await tap(KEY_E)
	await wait(2.0)
	ok("climb to the gallery", me.up and me.position.y > 3.8, me.position)
	await shot("gallery")
	stand(Vector2(l.x, l.z), c)
	await frames(3)
	await tap(KEY_E)
	await wait(2.0)
	ok("climb down", not me.up and me.position.y < 1.8, me.position)
	for who in room.NAMES:
		var q: Vector3 = room.person_pos(who)
		var from := Vector2(q.x, q.z) + Vector2(0.9, 0.0)
		stand(from, Vector2(q.x, q.z))
		# look at her as a player would: she may sit low in the den, below your eye (prompts need her on screen, FWI-77)
		var her: Vector3 = me._point_of(who)
		me.pitch = atan2(her.y - me.EYE - me.floor_y, from.distance_to(Vector2(q.x, q.z)))
		await frames(3)
		ok("talk prompt: " + who, me.target == who, [me.target, me.pos, q])
		await tap(KEY_E)
		await wait(0.8)
		ok("E opens her menu: " + who, room.together.menu_open or room.together.say_label.text.begins_with(room.NAMES[who]), room.together.say_label.text)
		var waited := 0.0
		while not room.together.menu_open and waited < 12.0:
			await tap(KEY_E)
			await wait(0.5)
			waited += 0.5
		await shot("talk_" + who)
		await tap(KEY_ESCAPE)
		await wait(1.0)
		ok("Esc ends the moment: " + who, not room.together.busy and not room.together.menu_open)
	stand(c, c + Vector2(0, 3))
	await wait(2.0)
	var steams = room.get_children().filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("steam.gd"))
	# the five wisps are under it: the kitchen gathers them into its own groups there, with what they rise from
	var wisps: Array = [] if steams.is_empty() else steams[0].find_children("*", "GPUParticles3D", true, false)
	ok("steam is there", steams.size() == 1 and wisps.size() == 5, "%d wisps" % wisps.size())
	if not room.parts.tea.on:
		await tap(KEY_2)
		await wait(3.2)
	for who in room.NAMES:
		ok("live figure: " + who, room.folk.figures.has(who))
	# ask each of them over, then send her home
	for who in room.NAMES:
		var f: Dictionary = room.folk.figures[who]
		var home: Vector3 = f.node.global_position
		var q: Vector3 = room.person_pos(who)
		stand(Vector2(q.x, q.z) + (c - Vector2(q.x, q.z)).normalized() * 1.3, Vector2(q.x, q.z))
		await frames(3)
		stand(c, Vector2(q.x, q.z))
		room.folk.call_over(who)
		await wait(1.4)
		await shot("come_%s_walking" % who)
		var waited := 1.4
		while f.mode == "coming" and waited < 14.0:
			await wait(0.5)
			waited += 0.5
		await wait(0.2)
		ok(who + " comes to say hello", room.together.busy and f.mode.begins_with("scene"), f.mode)
		# asked over is not asked for a hug (Forest, 11 Dec 2026): a wave and a hello, her hands kept to herself
		var close := 10.0
		var hand := 10.0
		var waved := false
		while room.together.busy and waited < 30.0:
			await wait(0.1)
			waited += 0.1
			close = minf(close, Vector2(room.together.head_of(who).x - me.position.x, room.together.head_of(who).z - me.position.z).length())
			for b in ["J_Bip_L_Hand", "J_Bip_R_Hand"]:
				hand = minf(hand, (f.skel.global_transform * f.skel.get_bone_global_pose(f.skel.find_bone(b)).origin).distance_to(me.global_position))
			if not waved and f.hand_w.R > 0.95:
				waved = true
				await shot("come_%s_wave" % who)
		ok(who + " waves hello from a comfortable distance, and does not hug you", waved and close > 0.6 and hand > 0.6, [waved, close, hand])
		await wait(0.8)
		var gap: float = f.at.distance_to(me.pos)
		ok(who + " comes over", f.mode == "with_you" and gap > 0.6 and gap < 1.5, [f.mode, gap, waited])
		stand(me.pos, f.at)
		await wait(1.2)
		await shot("come_%s_beside" % who)
		room.folk.call_over(who)
		waited = 0.0
		while f.mode != "home" and waited < 18.0:
			await wait(0.5)
			waited += 0.5
		await wait(0.3)
		ok(who + " goes home and settles", f.mode == "home" and f.node.global_position.distance_to(home) < 0.05, [f.mode, f.node.global_position.distance_to(home)])
		await shot("come_%s_home" % who)
	# She kneels on one of the floor cushions: it travels with the tea table and she goes with it. Her own figure goes
	# less far than the cushion does (she kneels a little back on it, and it turns her about as it goes), so the cushion
	# is what must travel, and she must be on it at both ends.
	var jn: Node3D = room.folk.figures.juniper.node
	var off := func(n: Node3D) -> float: return Vector2(n.global_position.x - jn.global_position.x, n.global_position.z - jn.global_position.z).length()
	var seats: Array = room.folk.cushions()
	seats.sort_custom(func(a, b): return off.call(a) < off.call(b))
	var seat: Node3D = seats[0]
	var was: Vector3 = seat.global_position
	var near: float = off.call(seat)
	var up: float = jn.global_position.y - was.y
	await tap(KEY_2)
	await wait(3.2)
	var rode: float = seat.global_position.distance_to(was)
	var rose: float = jn.global_position.y - seat.global_position.y
	ok("Juniper rides the tea cushion", rode > 0.3 and near < 0.15 and off.call(seat) < 0.15 and absf(rose - up) < 0.02,
		"%s went %.2f m; she is %.2f then %.2f m from its middle; her height against it %.3f then %.3f" % [seat.name, rode, near, off.call(seat), up, rose])
	await tap(KEY_2)
	await wait(6.0)
	stand(Vector2(c.x - 0.1, c.y + 0.2), Vector2(c.x - 0.1, c.y + 2.7))
	await shot("steam_stove")
	stand(Vector2(c.x + 0.1, c.y + 0.1), Vector2(c.x, c.y + 1.0))
	me.pitch = -0.7
	await shot("steam_tea")
	print("FPS ", Engine.get_frames_per_second(), "  draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	ok("the room is heard without clipping", peak > -50.0 and (peak < 0.5 or Slot.grid(self)), "loudest %.1f dB" % peak)   # four copies share one mixer
	print("CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)
