extends Node3D
## The library's things that remember (web/library/index.html): the match and the candles it lights, the nook's
## lanterns, the serpent globe, the mantel carving, the clock, the rune under the rug, the rolling ladder that things
## ride on, and the floating books that come to keep you company when you sit. The words are the web room's own.

const PLACES := ["the Serpent Sea", "the Salt Isles", "the far shore of the Grey Ocean", "a sea serpent wearing spectacles", "Wren's Point"]
const CARVINGS := ["A.W., I.M., C.S. The founders, carved the day the library opened.", "Waves, and more waves, all the way along.",
	"The carving is finer toward one end, as if the carver lingered there."]
const WREN_Z := 6.25
const CHART := "[i]Rolled up inside the globe[/i]\n\nA star chart, hand-inked, with the summer sky over Wren's Point. Seven stars are joined in the shape of a small bird, and someone has written beside them: [i]for when the library roof is open[/i].\n\nThere is no way to open the library roof. As far as you know."

var room: Node3D
var named: Dictionary
var candles := {}     # thing -> index of its flame
var lit := {}         # thing -> true
var blue := -1
var nook_things := []
var nook_lit := false
var match_t := 0.0
var match_stick := Node3D.new()
var globe := -1
var spin := 0.0
var globe_i := -1
var globe_open := false
var chart_taken := false
var frieze := -1
var clock_thing := -1
var rug_thing := -1
var rune_found := false
var rune := 0.0
var follow := {}      # thing -> node it rides on, and the offset
var floaters := []
var sit_t := 0.0
var clock := 0.0
var rng := RandomNumberGenerator.new()

func _node(key: String, i := -1) -> Node3D:
	var v = named.get(key, "")
	if i >= 0:
		v = v[i] if v is Array and i < v.size() else ""
	return room.nodes.get(v)

func setup(r: Node3D) -> void:
	room = r
	named = room.data.named
	for i in room.data.ix.size():
		var t: Dictionary = room.data.ix[i]
		var label := str(t.label)
		var first := str(t.steps[0].label) if not t.steps.is_empty() else label
		if i < named.flames.size() and t.has("pos"):
			var flame := _node("flames", i)
			if flame != null and flame.global_position.distance_to(room.v3(t.pos)) < 0.05:
				candles[i] = i
				if "blue" in first:
					blue = i
				if not t.enabled:
					lit[i] = true
				continue
		if label.begins_with("spin the globe"):
			globe = i
		elif t.get("follow", "") == "frieze":
			frieze = i
		elif label == "look at the clock":
			clock_thing = i
		elif label.contains("corner of the rug"):
			rug_thing = i
		elif t.get("inNook", false) and (label.contains("match") or label.contains("light the lanterns")):
			nook_things.append(i)
		var rides: String = t.get("follow", "")
		if rides in ["ladder", "ribbon"]:
			var node := _node(rides)
			if node != null:
				var at: Vector3 = node.global_position
				follow[i] = [node, room.v3(t.pos) - at if rides == "ladder" else Vector3.ZERO]
	var books: Array = named.get("floaters", [])
	for i in books.size():
		var node := _node("floaters", i)
		if node == null:
			continue
		room.sways.erase(books[i])
		room.spins = room.spins.filter(func(s): return s.id != books[i])
		floaters.append({"n": node, "home": node.position, "ph": rng.randf() * 9.0, "sp": rng.randf_range(0.15, 0.3), "r": rng.randf_range(0.6, 1.6), "pull": 0.0})
	# the match in your hand
	var stick := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.003
	m.bottom_radius = 0.003
	m.height = 0.09
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.7, 0.55, 0.35)
	m.material = wood
	stick.mesh = m
	match_stick.add_child(stick)
	var flame := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.06)
	flame.mesh = q
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/glow.gdshader")
	fm.set_shader_parameter("strength", 3.0)
	flame.material_override = fm
	flame.scale = Vector3(0.03, 0.06, 1)
	q.size = Vector2.ONE
	flame.position.y = 0.065
	match_stick.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.3)
	light.light_energy = 0.5
	light.omni_range = 2.5
	light.position.y = 0.07
	match_stick.add_child(light)
	match_stick.position = Vector3(0.2, -0.16, -0.42)
	match_stick.visible = false
	room.player.add_child(match_stick)
	_labels()

func owns(i: int) -> bool:
	return candles.has(i) or i == globe or i == frieze or i == clock_thing or i in nook_things

func used(_i: int, _step: Dictionary) -> void:
	pass

func _labels() -> void:
	for i in candles:
		room.labels[i] = null if lit.has(i) else (("light the blue candle" if i == blue else "touch the flame to the wick") if match_t > 0.0 else "strike a match")
		room.enabled[i] = not lit.has(i)
	for i in nook_things:
		room.labels[i] = null if nook_lit else ("light the lanterns" if match_t > 0.0 else "strike a match")
	if globe >= 0:
		var l = "spin the globe"
		if globe_open:
			l = null if chart_taken else "take out what's inside"
		elif absf(spin) > 0.6:
			l = "stop it with a finger"
		elif globe_i == 4:
			l = "press on Wren's Point"
		room.labels[globe] = l
		room.enabled[globe] = l != null

func _strike() -> void:
	match_t = 9.0
	room.sfx("candle/match_strike", 0, -4.0, 1.0)

func take(i: int) -> void:
	if candles.has(i):
		if match_t > 0.0:
			lit[i] = true
			get_tree().create_timer(0.4).timeout.connect(room.sfx.bind("candle/wick_catch", 0, -5.0, 1.0))
		else:
			_strike()
	elif i in nook_things:
		if match_t > 0.0:
			nook_lit = true
			_light_nook()
		else:
			_strike()
	elif i == globe:
		_globe()
	elif i == frieze:
		if absf(room.player.position.z - WREN_Z) < 0.4:
			room.sfx("foley/drawer_open", 0, -14.0, 2.0)
			_secret("wren", "Hidden in the carved waves, a tiny wren: Ansel Wren's signature.")
		else:
			room.say(CARVINGS[int(absf(room.player.position.z) * 2.0) % 3], 4.5)
	elif i == clock_thing:
		var now := Time.get_time_dict_from_system()
		var hour: int = (int(now.hour) + 11) % 12 + 1
		room.say("The tall clock says %d:%02d %s. It is always right, and nobody winds it." % [hour, now.minute, "AM" if now.hour < 12 else "PM"], 5.0)
	_labels()

func _secret(key: String, line: String) -> void:
	if room.secrets.has(key):
		return
	room.secrets[key] = true
	room.found.text = "✦ %d secret%s found" % [room.secrets.size(), "s" if room.secrets.size() > 1 else ""]
	room.keep(line)
	room.say(line + "\n[i]noted in your journal[/i]", 5.6)

func _light_nook() -> void:
	var k := 0
	for i in named.get("nookFlames", []).size():
		if i == 4:
			continue      # one of them will not light: it is waiting for two people
		var flame := _node("nookFlames", i)
		var glow := _node("nookGlows", i)
		await get_tree().create_timer(0.3 if k == 0 else 0.38).timeout
		k += 1
		for n in [flame, glow]:
			if n != null:
				n.visible = true
		if flame != null:
			flame.scale = Vector3(0.03, 0.07, 1)
		if glow != null:
			glow.scale = Vector3.ONE * 0.5
			room._look(named.nookGlows[i], 1.0, 0.0)
		room.sfx("candle/wick_catch", 0, -9.0, 1.0)

func _globe() -> void:
	if globe_open:
		chart_taken = true
		var chart := _node("starChart")
		if chart != null:
			chart.visible = false
		room.read([CHART])
		_secret("globe", "The globe opened at Wren's Point. There was a star chart inside.")
	elif absf(spin) > 0.6:
		spin = 0.0
		globe_i = (globe_i + 1) % PLACES.size()
		room.sfx("foley/drawer_open", 0, -14.0, 2.2)
		room.say("Your finger lands on %s." % PLACES[globe_i], 4.0)
	elif globe_i == 4:
		globe_open = true
		var chart := _node("starChart")
		if chart != null:
			chart.visible = true
		room.sfx("castle/beam_creak_1", 0, -8.0, 0.8)
	else:
		spin = 7.0
		room.sfx("foley/drawer_open", 0, -8.0, 0.6)

func _process(dt: float) -> void:
	clock += dt
	match_t = maxf(0.0, match_t - dt)
	match_stick.visible = match_t > 0.0
	for i in candles:
		if not lit.has(i):
			continue
		var k := 0.86 + 0.1 * sin(clock * 9.0 + i) + 0.06 * sin(clock * 17.3 + i * 2.0)
		var flame := _node("flames", i)
		var glow := _node("glows", i)
		if flame != null:
			flame.visible = true
			flame.scale = Vector3(0.034 * (0.6 + 0.4 * k), 0.085 * k, 1)
		if glow != null:
			glow.visible = true
			glow.scale = Vector3.ONE * 0.75 * k
			room._look(named.glows[i], 1.0, 0.0)
		var light: Light3D = room.lights.get(named.candleLights[i])
		if light != null:
			light.visible = true
			light.light_energy = (2.4 if i == blue else 1.8) * k / PI * room.tune.light
	var spinner := _node("spinner")
	var cap := _node("globeCap")
	spin *= exp(-dt * 0.35)
	if absf(spin) < 0.02:
		spin = 0.0
	if spinner != null:
		spinner.rotate_object_local(Vector3.UP, spin * dt)
		if spin == 0.0 and globe_i >= 0:
			spinner.rotation.y = lerp_angle(spinner.rotation.y, globe_i * 1.25, minf(1.0, dt * 3.0))
	if cap != null:
		cap.position.y = lerpf(cap.position.y, 0.28 if globe_open else 0.0, minf(1.0, dt * 2.5))
		cap.rotation.x = lerpf(cap.rotation.x, -0.7 if globe_open else 0.0, minf(1.0, dt * 2.5))
	# the founders' rune: the rug turned back and the blue candle burning
	var turned: bool = rug_thing >= 0 and str(room.labels[rug_thing]).begins_with("lay")
	rune = move_toward(rune, 0.75 if turned and lit.has(blue) else 0.0, dt * 0.6)
	var mark := _node("rune")
	if mark != null:
		room._look(named.rune, rune * (1.0 + 0.2 * sin(clock * 2.0)), 0.0)
	if rune > 0.6 and not rune_found:
		rune_found = true
		room.sfx("candle/wick_catch", 0, -5.0, 0.7)
		_secret("rune", "By blue candlelight, the founders' rune glows in the boards under the rug.")
	for i in follow:
		var at: Vector3 = follow[i][0].global_position + follow[i][1]
		room.data.ix[i].pos = [at.x, at.y, at.z]
	if frieze >= 0:
		var t: Dictionary = room.data.ix[frieze]
		t.pos[2] = clampf(room.player.position.z, 3.4, 6.6)
	# sit by the fire a while and the floating books come over
	var me = room.player
	sit_t = sit_t + dt if not me.seat.is_empty() and me.level == 0 else 0.0
	for i in floaters.size():
		var f: Dictionary = floaters[i]
		var a: float = clock * f.sp + f.ph
		f.pull += ((1.0 if sit_t > 5.0 + i * 1.5 else 0.0) - f.pull) * minf(1.0, dt * 0.35)
		var home: Vector3 = f.home
		var by := Vector3(me.position.x + cos(i * 0.8) * 1.2, 1.5 + (i % 3) * 0.3, me.position.z + sin(i * 0.8) * 1.2)
		var base := home.lerp(by, f.pull)
		f.n.position = base + Vector3(cos(a) * f.r * (1.0 - f.pull * 0.7), sin(a * 1.3) * 0.3, sin(a) * f.r * 0.6 * (1.0 - f.pull * 0.7))
		f.n.rotation = Vector3(sin(a) * 0.3, a * 0.5, cos(a * 0.7) * 0.2)
	_labels()

func check(t: Node) -> void:
	room.set_mood(1)
	var me = room.player
	me.level = 0
	var use := func(i: int):
		t.find_spot(i)
		await t.frames(2)
		await t.tap(KEY_E)
		await t.wait(0.4)
	var ground: Array = candles.keys().filter(func(i): return int(room.data.ix[i].get("level", 0)) == 0 and not lit.has(i) and i != blue)
	var done := 0
	for i in ground:
		if done >= 2 or not t.find_spot(i):
			continue
		match_t = 0.0
		await use.call(i)
		t.ok("a match is struck", match_t > 0.0 and not lit.has(i))
		await use.call(i)
		t.ok("the wick catches", lit.has(i), i)
		await t.shot("candle%d" % done)
		done += 1
	t.ok("candles can be lit", done > 0, [done, ground.size()])
	if rug_thing >= 0:
		match_t = 9.0
		if not str(room.labels[rug_thing]).begins_with("lay"):
			await use.call(rug_thing)
		await t.wait(1.2)
		match_t = 9.0
		if not lit.has(blue):
			await use.call(blue)
		await t.wait(2.0)
		t.ok("the blue candle and the turned rug wake the rune", rune_found, [rune, lit.has(blue), room.labels[rug_thing]])
		t.find_spot(rug_thing)
		me.pitch = -0.9
		await t.shot("rune")
	t.ok("the globe can be looked at", t.find_spot(globe))
	var guard := 0
	while not globe_open and guard < 14:
		await use.call(globe)
		guard += 1
	t.ok("stopping on Wren's Point opens the globe", globe_open, [globe_i, guard])
	await t.shot("globe")
	await use.call(globe)
	t.ok("there is a star chart inside", chart_taken and room.panel.visible and room.page.text.contains("star chart"))
	await t.shot("chart")
	await t.tap(KEY_E)
	await use.call(clock_thing)
	t.ok("the clock tells the time", room.toast.text.contains("tall clock says"))
	if t.find_spot(frieze):
		me.pos = Vector2(me.pos.x, WREN_Z)
		me._place()
		t.aim_at(Vector3(room.data.ix[frieze].pos[0], 1.6, WREN_Z))
		await t.frames(3)
		await t.tap(KEY_E)
		await t.wait(0.5)
		t.ok("the tiny wren is in the carving", room.secrets.has("wren"), [me.target, frieze, me.pos])
	else:
		t.ok("the carving can be looked at", false)
	await t.tap(KEY_J)
	await t.wait(0.3)
	t.ok("J opens the journal", room.panel.visible and room.page.text.contains("tiny wren"))
	await t.shot("journal")
	await t.tap(KEY_J)
