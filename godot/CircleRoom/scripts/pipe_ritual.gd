extends Node3D
## The pipe, step by step, at the herb tray by the settee (ported from web/shared/pipe-ritual.js): pick a magical plant,
## grind it, take two pinches, pack the bowl, strike a match, light it, then lie back and smoke. Hold E to draw, let go
## to breathe out: a quick puff makes a ring, a deep breath the plant's shape, far too long a cough. Elenwë coughs
## every time; Wynn blows a neat ring. The herb is fictional and magical, both helpers are adults, and it stays cozy.
## Models, plants, lines and shape outlines: data/pipe.json and model/PipeSet.glb (scripts/godot/export_pipe_page.js).

const AT := Vector3(3.2, 0.5, 6.71)
const NAMES := {"elenwe": "Elenwë", "wynn": "Wynn"}
const WHO := {"elenwe": "elenwe", "wynn": "second"}
# where each helper sits: on the two poufs either side of the tray (kneeling beside them put her knees and hips inside
# the pouf). The same seats while you make up the bowl and while you lie back; only which way she faces changes.
const WORK := {"elenwe": Vector3(3.95, 0.42, 6.50), "wynn": Vector3(2.45, 0.42, 6.50)}
const KNEEL := WORK
const LIE_EYE := Vector3(3.2, 0.86, 5.42)      # far enough back that both heads sit well inside the view (FWI-89)
const LIE_FOV := 84.0       # lying back the view opens wider, so both of them are in it
const SIT_FOV := 68.0

var b: Node3D
var data: Dictionary
var set_node: Node3D
var grinder: Node3D
var lid: Node3D
var pipe: Node3D
var matchbox: Node3D
var ground: Node3D
var fill: Node3D
var ember: Node3D
var thumb: Node3D
var match_stick: Node3D
var flame: MeshInstance3D
var held: MeshInstance3D
var pipe_home: Transform3D
var smoke: PipePool
var glint: PipePool
var bubbles := []
var mood: OmniLight3D
var flame_light: OmniLight3D

var active := false
var step := ""
var herbs := []
var helped := ""
var amount := 0.0          # grind, light
var pinches := 0
var presses := 0
var burn := 0.0
var lit := false
var ember_k := 0.0
var inhaling := false
var breath := 0.0
var over := 0.0
var exhale := 0.0
var exhale_total := 1.0
var exhale_k := 0.0
var draws := 0
var level := 0.0
var holder := "elenwe"
var guest := {}
var share_armed := false       # your next full breath is for them: they draw the cloud in between them
var share := {}                # the cloud being shared: {t, centre, parts: [{i, gen, who, at, on}], got: {who: n}, said}
var shared_in := {}            # who -> how many wisps of your cloud she has drawn in (the self-check reads it)
const SHARE_LINES := {
	"elenwe": ["Oh. We are doing this, are we? ...Very well. Do not watch.", "Hold still, then. And do not look so pleased with yourself.", "It would be a waste to let it drift off. That is the only reason."],
	"wynn": ["Mine! ...I mean. May I?", "Don't watch, it's embarrassing. ...You can watch a little.", "It tickles! It tickles going in!"],
}
var gripped := ""            # whose hand is closed round the pipe, and how her fingers lay before
var loose := {}
var shapes := []
var time := 0.0
var busy := 0.0
var quick := 1.0
var options := []
var look_goal := Vector2()
var look_left := 0.0
var fake_hold := false       # the self-check holds E for you
var coughs := 0
var puffs := {}
var shapes_made := {}
var acting: PipeActing
var cough_chance := {"elenwe": 0.45, "wynn": 0.2}    # per puff of their own

var ui := CanvasLayer.new()
var hint := Label.new()
var list := VBoxContainer.new()
var meter := ProgressBar.new()
var tint := ColorRect.new()
var voices := {}

func setup(bath: Node3D) -> void:
	b = bath
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/pipe.json"))
	set_node = Node3D.new()
	set_node.position = AT
	set_node.rotation.y = PI
	b.add_child(set_node)
	var model: Node3D = load("res://model/PipeSet.glb").instantiate()
	set_node.add_child(model)
	grinder = model.find_child("grinder", true, false)
	lid = model.find_child("lid", true, false)
	pipe = model.find_child("pipe", true, false)
	matchbox = model.find_child("matchbox", true, false)
	ground = model.find_child("ground", true, false)
	fill = model.find_child("fill", true, false)
	ember = model.find_child("ember", true, false)
	thumb = model.find_child("thumb", true, false)
	pipe_home = pipe.global_transform
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.48, 0.16)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.45, 0.12)
	glow.emission_energy_multiplier = 3.0
	for n in ember.find_children("*", "MeshInstance3D", true, false) + [ember]:
		if n is MeshInstance3D:
			n.material_override = glow
	for n in [ground, fill, ember, thumb]:
		n.visible = false
	_match()
	held = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.012
	s.height = 0.02
	held.mesh = s
	held.visible = false
	add_child(held)
	smoke = PipePool.new()
	smoke.setup(700, "pipe_smoke")
	add_child(smoke)
	glint = PipePool.new()
	glint.setup(300, "pipe_glint")
	add_child(glint)
	for i in 14:
		var m := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 14
		ball.rings = 8
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/bubble.gdshader")
		ball.material = sm
		m.mesh = ball
		m.visible = false
		add_child(m)
		bubbles.append({"node": m, "t": 0.0, "ttl": 0.0, "v": Vector3.ZERO, "r": 0.03, "ph": 0.0})
	mood = OmniLight3D.new()
	mood.omni_range = 5.0
	mood.light_energy = 0.0
	add_child(mood)
	var lamp := OmniLight3D.new()      # a soft lamp over the tray, so the plants and the pipe can be seen
	lamp.omni_range = 1.3
	lamp.light_color = Color(1.0, 0.82, 0.6)
	lamp.light_energy = 0.35
	lamp.position = Vector3(0.0, 0.6, 0.15)
	set_node.add_child(lamp)
	flame_light = OmniLight3D.new()
	flame_light.omni_range = 1.4
	flame_light.light_color = Color(1.0, 0.69, 0.38)
	flame_light.light_energy = 0.0
	add_child(flame_light)
	_ui()
	acting = PipeActing.new()
	add_child(acting)
	acting.setup(self)
	_show(false)
	b.data.circles.append({"x": AT.x, "z": AT.z, "r": 0.28})      # it is always there, so you walk round it

func _match() -> void:
	match_stick = Node3D.new()
	var stick := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.058, 0.0026, 0.0026)
	stick.mesh = box
	stick.position.x = -0.029
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.88, 0.79, 0.63)
	stick.material_override = wood
	match_stick.add_child(stick)
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.0045
	s.height = 0.007
	head.mesh = s
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.48, 0.12, 0.1)
	head.material_override = red
	match_stick.add_child(head)
	flame = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	flame.mesh = q
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/glow.gdshader")
	fm.set_shader_parameter("tint", Vector3(1.0, 0.6, 0.2))
	fm.set_shader_parameter("strength", 5.0)
	fm.set_shader_parameter("sharpness", 1.4)
	flame.material_override = fm
	flame.position = Vector3(0.002, 0.014, 0)
	flame.scale = Vector3(0.018, 0.038, 1)
	match_stick.add_child(flame)
	match_stick.visible = false
	add_child(match_stick)

func _ui() -> void:
	add_child(ui)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0, 0, 0, 0)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tint)
	hint.anchor_left = 0.1
	hint.anchor_right = 0.9
	hint.anchor_top = 0.83
	hint.anchor_bottom = 0.9
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 21)
	hint.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 6)
	ui.add_child(hint)
	BathUse.back_prompt(hint, 0.83)
	list.anchor_left = 0.74      # up in the corner, above their heads and clear of the matches
	list.anchor_right = 0.98
	list.anchor_top = 0.02
	list.anchor_bottom = 0.4
	ui.add_child(list)
	meter.anchor_left = 0.4
	meter.anchor_right = 0.6
	meter.anchor_top = 0.92
	meter.anchor_bottom = 0.935
	meter.show_percentage = false
	meter.max_value = 1.0
	ui.add_child(meter)
	ui.visible = false

# the tray, its pots and the pipe always stand by the settee; only the words come and go
func _show(on: bool) -> void:
	ui.visible = on

# ---------------------------------------------------------------- sitting down and getting up
func start() -> void:
	if active:
		return
	active = true
	_show(true)
	b.use.locked = true
	b.use.label.text = ""
	draws = 0
	level = 0.0
	_cloud(false)
	_kneel(WORK)
	_reset()
	_view(Vector3(AT.x, AT.y + 0.5, AT.z - 0.5), -0.74)
	_step("pick")

func _kneel(spots: Dictionary) -> void:
	for who in WHO:
		if not b.folk.has(WHO[who]):
			continue
		var at: Vector3 = spots[who]
		var to := Vector2(AT.x - at.x, 6.2 - at.z)      # toward the gap between the settee and the tray: her feet go there, not under either
		var role := "elenwe" if who == "elenwe" else "second"
		b.actors.anim.spots[role]["pipe"] = {"x": at.x, "y": at.y, "z": at.z, "yaw": atan2(-to.x, -to.y), "pose": "sitpouf"}
		b.actors.driven[WHO[who]] = true
		b.actors.go(WHO[who], "pipe", true)

# Wynn's cloud of bubbles rests while the pipe is out, so it never drifts over the tray or a face
func _cloud(on: bool) -> void:
	if b.water.wynn_bubbles != null:
		b.water.wynn_bubbles.visible = on

func _reset() -> void:
	share = {}
	share_armed = false
	herbs = []
	helped = ""
	amount = 0.0
	pinches = 0
	presses = 0
	lit = false
	ember_k = 0.0
	inhaling = false
	breath = 0.0
	exhale = 0.0
	draws = 0
	guest = {}
	_let_go()
	busy = 0.0
	pipe.global_transform = pipe_home
	for n in [ground, fill, ember, thumb]:
		n.visible = false
	match_stick.visible = false
	held.visible = false

func stop() -> void:
	if not active:
		return
	active = false
	_reset()
	acting.reset()
	_show(false)
	_cloud(true)
	for s in shapes:
		_release(s, false)
	shapes = []
	smoke.clear()
	glint.clear()
	for u in bubbles:
		u.ttl = 0.0
		u.node.visible = false
	mood.light_energy = 0.0
	flame_light.light_energy = 0.0
	b.use.locked = false
	b.eye = b.EYE
	create_tween().tween_property(b.cam, "fov", Settings.view_fov(SIT_FOV), 0.4)
	b.pos = Vector2(3.2, 5.1)
	b.pitch = 0.0
	for who in WHO.values():
		if b.folk.has(who):
			b.actors.go(who, "idle")

# where your eyes are
func _view(eye: Vector3, pitch: float) -> void:
	b.pos = Vector2(eye.x, eye.z)
	b.floor_y = 0.0
	b.eye = eye.y
	b.yaw = PI
	look_goal = Vector2(PI, pitch)
	look_left = 0.8
	var fov := Settings.view_fov(LIE_FOV if eye == LIE_EYE else SIT_FOV)      # your own field of view, and the wide-screen limit, still count
	create_tween().tween_property(b.cam, "fov", fov, 0.8 / quick)

func say(who: String, key: String) -> void:
	var pool: Array = data.lines.get(who, {}).get(key, [])
	if pool.is_empty():
		return
	var text := str(pool[randi() % pool.size()])
	b.use._note("%s: %s" % [NAMES[who], text], 5.5)
	if b.actors != null:
		b.actors.talk(WHO[who])

func _choices(rows: Array) -> void:
	options = rows
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	for i in rows.size():
		var btn := Button.new()
		btn.text = "%d   %s" % [i + 1, rows[i][0]]
		btn.flat = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 17)
		btn.add_theme_color_override("font_outline_color", Color.BLACK)
		btn.add_theme_constant_override("outline_size", 5)
		btn.pressed.connect(func(): choose_(i))
		list.add_child(btn)

func choose_(i: int) -> void:
	if i >= 0 and i < options.size():
		options[i][1].call()

func _sound(file: String, db := -6.0) -> void:
	var path := "res://audio/%s.ogg" % file
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()

func _cough() -> void:
	coughs += 1
	acting.you_coughed()

func herb_of(id: String) -> Dictionary:
	return data.herbs[id]

func colour_of(n: int) -> Color:
	return Color.hex((int(n) << 8) | 0xff)

func _step(name_: String) -> void:
	step = name_
	meter.visible = name_ in ["grind", "light", "smoke"]
	var rows := []
	match name_:
		"pick":
			hint.text = "Pick a plant" if herbs.is_empty() else "Add another sprig, or close the grinder"
			for id in data.order:
				var h := herb_of(id)
				rows.append(["%s  (%s)" % [h.name, h.mood], func(): pick_plant(id)])
			if not herbs.is_empty():
				rows.push_front(["Close the grinder", func(): _step("grind")])
		"grind":
			hint.text = "Hold E to turn the grinder"
			if helped == "":
				rows.append(["Let Elenwë grind", help_grind])
		"pinch":
			hint.text = "Press E to take a pinch to the bowl  (%d of 2)" % pinches
		"pack":
			hint.text = "Press E to pack it with your thumb  (%d of 3)" % presses
		"strike":
			hint.text = "Press E to strike a match"
			if helped == "":
				rows.append(["Let Wynn strike it", help_match])
		"light":
			hint.text = "Hold E to draw until the ember catches"
		"smoke":
			_smoke_rows()
			return
	rows.append(["Set it all down", stop])
	_choices(rows)

func pick_plant(id: String) -> void:
	if herbs.size() >= 2:
		return
	herbs.append(id)
	var m := StandardMaterial3D.new()
	m.albedo_color = colour_of(herb_of(id).leaf)
	held.material_override = m
	ground.visible = true
	for n in ground.find_children("*", "MeshInstance3D", true, false) + [ground]:
		if n is MeshInstance3D:
			n.material_override = m
	_fly(_pot_top(id), grinder.global_position + Vector3.UP * 0.07)
	b.use._note("%s: %s" % [herb_of(id).name, herb_of(id).effect], 5.0)
	_step("grind" if herbs.size() >= 2 else "pick")

func _pot_top(id: String) -> Vector3:
	for p in data.pots:
		if p.id == id:
			return set_node.to_global(Vector3(p.top[0], p.top[1], p.top[2]))
	return set_node.global_position

func _fly(from: Vector3, to: Vector3, secs := 0.5) -> void:
	held.visible = true
	held.global_position = from
	var t := create_tween()
	t.tween_method(func(k: float): held.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 0.08, 0.0, 1.0, secs / quick)
	t.tween_callback(func(): held.visible = false)

func help_grind() -> void:
	if step != "grind" or helped != "":
		return
	helped = "elenwe"
	say("elenwe", "grind")
	busy = 1.0
	_step("grind")

func help_match() -> void:
	if step != "strike" or helped != "":
		return
	helped = "wynn"
	say("wynn", "match")
	_strike()

func _strike() -> void:
	lit = true
	burn = 0.0
	amount = 0.0
	match_stick.visible = true
	match_stick.global_position = matchbox.global_position + Vector3.UP * 0.05
	_sound("match_strike", -4.0)
	_step("light")
	_view(Vector3(AT.x, AT.y + 0.5, AT.z - 0.5), -0.42)

# one press of E
func press() -> void:
	if not active:
		return
	match step:
		"pinch":
			pinches += 1
			_fly(grinder.global_position + Vector3.UP * 0.07, _bowl())
			if pinches >= 2:
				fill.visible = true
				ground.visible = false
				_step("pack")
			else:
				_step("pinch")
		"pack":
			presses += 1
			thumb.visible = true
			var at := _bowl()
			var t := create_tween()
			t.tween_method(func(k: float): thumb.global_position = at + Vector3.UP * (0.07 - 0.055 * sin(k * PI)), 0.0, 1.0, 0.45 / quick)
			if presses >= 3:
				t.tween_callback(func():
					thumb.visible = false
					if step == "pack":
						_step("strike"))
			else:
				_step("pack")
		"strike":
			_strike()

func _bowl() -> Vector3:
	return pipe.global_transform * Vector3(0, 0.044, 0)

# ---------------------------------------------------------------- lying back
func _lie_back() -> void:
	_kneel(KNEEL)
	_view(LIE_EYE, 0.42)
	match_stick.visible = false
	lit = false
	step = "smoke"
	if b.folk.has(WHO[holder]):
		say(holder, "hold")
	_step("smoke")

func _smoke_rows() -> void:
	var rows := []
	meter.visible = true
	if draws >= max_draws():
		hint.text = "The bowl is spent"
		rows.append(["Pack another bowl", func():
			_reset()
			_kneel(WORK)
			_view(Vector3(AT.x, AT.y + 0.5, AT.z - 0.5), -0.74)
			_step("pick")])
		rows.append(["Set the pipe down", stop])
		_choices(rows)
		return
	hint.text = "Hold E to draw, let go to breathe out. F pops a shape you look at.  (%d of %d)" % [draws, max_draws()]
	var next_: String = "wynn" if holder == "elenwe" else "elenwe"
	rows.append(["Pass the holding to %s" % NAMES[next_] if holder != "" else "Let Elenwë hold it", func(): set_holder(next_ if holder != "" else "elenwe")])
	for who in ["elenwe", "wynn"]:
		if b.folk.has(WHO[who]):
			rows.append(["Offer %s a puff" % NAMES[who], func(): offer(who)])
	if holder != "":
		rows.append(["Hold it yourself", func(): set_holder("")])
	if b.folk.has(WHO["elenwe"]) or b.folk.has(WHO["wynn"]):
		rows.append(["Keep the next breath for yourself" if share_armed else "Breathe the next one out for them to share", func():
			share_armed = not share_armed
			if share_armed:
				b.use._note("Take a good long draw, and breathe it out between them.", 4.0)
			_smoke_rows()])
	rows.append(["Set the pipe down", stop])
	_choices(rows)

func max_draws() -> int:
	return int(herb_of(herbs[0]).draws) if herbs.size() else 10

func set_holder(who: String) -> void:
	holder = who
	if who != "":
		say(who, "hold")
	else:
		b.use._note("You take the pipe yourself.", 3.0)
	_smoke_rows()

func offer(who: String) -> void:
	if step != "smoke" or inhaling or exhale > 0.0 or not guest.is_empty() or draws >= max_draws():
		return
	guest = {"who": who, "phase": "reach", "t": 0.0}
	acting.act(who, "reach", 1.6)
	hint.text = "%s takes a puff" % NAMES[who]
	_choices([])

func _guest_step(dt: float) -> void:
	guest.t += dt
	var who: String = guest.who
	var herb := herb_of(herbs[0])
	match guest.phase:
		"reach":
			if guest.t > 1.5:
				guest.phase = "draw"
				acting.act(who, "draw", 2.2)
		"draw":
			if guest.t > 3.6:
				guest.phase = "hold"
				acting.act(who, "hold", 1.1)
				puffs[who] = puffs.get(who, 0) + 1
		"hold":
			if guest.t > 4.6:
				guest.phase = "out"
				guest.cough = not herb.get("noCough", 0) and randf() < cough_chance.get(who, 0.0)
				guest.left = 0.0
				_sound("pipe_puff", -8.0)
				level = minf(1.0, level + 0.06)
				if guest.cough:      # it catches in her throat: a small cough, and the other one asks after her
					acting.cough(who)
					coughs += 1
					var from := _mouth_of(who)
					_puff(from, (_mouth() - from).normalized(), herb, 14, 0.4, true, 0.7)
				else:
					acting.act(who, "blow", 1.5)
		"out":
			if not guest.cough:
				var from := _mouth_of(who)
				var dir := (Vector3(LIE_EYE.x, 1.5, LIE_EYE.z + 0.9) - from).normalized()
				from += dir * 0.07
				guest.left += dt * 14.0
				while guest.left >= 1.0:
					guest.left -= 1.0
					_puff(from, dir, herb, 1, 0.38, false, 0.8)
				if guest.t > 6.0:
					guest.phase = "after"
					acting.act(who, "bliss", 2.4)
					say(who, "puff" if who == "wynn" else "hold")
					acting._later(2.4, func(): acting.afterglow(who))
					if who == "wynn":
						_shape("ring", herb, from + dir * 0.12, dir, 0.05, from)
			elif guest.t > 11.0:
				guest.phase = "after"
		"after":
			if guest.t > (11.4 if guest.cough else 7.6):
				guest = {}
				_smoke_rows()

# Your cloud hangs between them a moment. Then each purses her lips and draws it in: puff by puff the smoke leaves the
# cloud, thins to a wisp and streams to the nearer mouth, until the cloud is gone. They are a little coy about it.
func _share_step(dt: float) -> void:
	share.t += dt
	var t: float = share.t
	var folk := ["elenwe", "wynn"].filter(func(w): return b.folk.has(WHO[w]))
	if folk.is_empty():
		share = {}
		return
	if not share.said:
		share.said = true
		var first: String = folk[randi() % folk.size()]
		for who in folk:
			acting.act(who, "coy", 1.3)
		b.use._note("%s: %s" % [NAMES[first], SHARE_LINES[first][randi() % SHARE_LINES[first].size()]], 5.0)
		for part in share.parts:      # the nearest puffs go first: the cloud unravels from its edges
			var at: Vector3 = smoke.pos[part.i]
			part.who = folk[share.parts.find(part) % folk.size()]      # shared out evenly, one wisp to each in turn
			var best := at.distance_to(_mouth_of(part.who))
			part.at = 1.5 + best * 3.2 + randf_range(0.0, 1.6)
	if t > 1.2:
		for who in folk:
			if acting.doing(who) != "sip":
				acting.act(who, "sip", 9.0)
	var left := 0
	for part in share.parts:
		var i: int = part.i
		if smoke.gen[i] != part.gen or smoke.ttl[i] <= 0.0:
			continue
		left += 1
		if t < part.at:
			continue
		var m := _mouth_of(part.who)
		if not part.on:
			part.on = true
			smoke.pinned[i] = 1
			smoke.s1[i] = 0.035       # a wisp now, not a puff
			smoke.s0[i] = minf(smoke.s0[i], 0.035)
			smoke.vel[i] += Vector3(randf_range(-1, 1), randf_range(0.2, 1.0), randf_range(-1, 1)) * 0.12      # it curls on its way
		smoke.target[i] = m
		if smoke.pos[i].distance_to(m) < 0.07:
			smoke.release(i, 0.12)
			part.gen = -1
			share.got[part.who] = share.got.get(part.who, 0) + 1
			shared_in[part.who] = shared_in.get(part.who, 0) + 1
	if left == 0 or t > 12.0:
		for part in share.parts:
			if part.gen >= 0 and smoke.gen[part.i] == part.gen:
				smoke.release(part.i, 0.6)
		for who in folk:
			acting.act(who, "bliss", 2.4)
			acting._later(2.4, func(): acting.afterglow(who, who == folk[0]))
		level = minf(1.0, level + 0.08)
		share = {}

func _mouth_of(who: String) -> Vector3:
	var node: Node3D = b.folk[WHO[who]]
	var skel := Folk._find_skel(node)
	return skel.global_transform * (skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")) * Vector3(0, 0.0, -0.1))

func _mouth() -> Vector3:
	return b.cam.global_transform * Vector3(0, -0.075, -0.04)

func start_inhale() -> void:
	if step != "smoke" or inhaling or exhale > 0.0 or not guest.is_empty() or draws >= max_draws():
		return
	inhaling = true
	over = 0.0

func end_inhale() -> void:
	if not inhaling:
		return
	inhaling = false
	if breath < 0.04:
		breath = 0.0
		return
	exhale_k = breath
	exhale = 0.45 + breath * 2.1
	exhale_total = exhale
	draws += 1
	level = minf(1.0, level + 0.1 + breath * 0.14)
	_sound("pipe_puff", -12.0 + 6.0 * breath)
	if share_armed and exhale_k >= 0.3 and guest.is_empty() and share.is_empty():
		share_armed = false
		var fwd: Vector3 = -b.cam.global_basis.z
		var mid := _mouth() + fwd * 0.5
		var n := 0
		for who in ["elenwe", "wynn"]:
			if b.folk.has(WHO[who]):
				mid = mid.lerp(_mouth_of(who), 0.28)
				n += 1
		share = {"t": 0.0, "centre": mid, "parts": [], "got": {}, "said": false, "out": true}
	if exhale_k < 0.3:
		var f: Vector3 = -b.cam.global_basis.z
		_shape("ring", herb_of(herbs[draws % herbs.size()]), _mouth() + f * 0.3, f, 0.045, _mouth())
		exhale = 0.3
	_smoke_rows()

# ---------------------------------------------------------------- smoke
func _puff(p: Vector3, dir: Vector3, herb: Dictionary, n: int, speed: float, messy: bool, thin := 1.0) -> void:
	var c := colour_of(herb.color).lerp(Color.WHITE, 0.3)
	var spread := 0.25 if messy else 0.1
	for i in n:
		var v := dir * speed * randf_range(0.5, 1.4) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * spread
		smoke.spawn({"p": p + dir * randf_range(0.0, 0.08), "v": v, "color": c, "ttl": randf_range(3.0, 6.0) * float(herb.linger), "size": 0.03, "grow": randf_range(0.14, 0.3) * lerpf(1.0, thin, 0.5), "alpha": 0.16 * thin, "rise": 0.03})

func _basis() -> Array:
	var f: Vector3 = -b.cam.global_basis.z
	var r := f.cross(Vector3.UP).normalized()
	return [f, r, r.cross(f)]

func _shape(kind: String, herb: Dictionary, centre: Vector3, fwd: Vector3, scale_: float, from: Vector3) -> void:
	shapes_made[kind] = shapes_made.get(kind, 0) + 1
	var bs := _basis()
	var c := colour_of(herb.color).lerp(Color.WHITE, 0.18)
	var gc := colour_of(herb.glow)
	var life: float = (5.0 if kind == "ring" else (16.0 if kind == "firefly" else 9.0)) * float(herb.linger)
	var sh := {"kind": kind, "herb": herb, "c": centre, "r": bs[1], "u": bs[2], "scale": scale_, "t": 0.0, "ttl": life, "items": [], "seed": randf() * 100.0, "acc": 0.0, "vel": fwd * 0.12}
	for q in data.shapes[kind]:
		if not (q.get("node", 0) or q.has("fly")):
			var size := 0.028 if q.get("line", 0) else (0.09 if q.get("fill", 0) else 0.045)
			var i := smoke.spawn({"p": from + Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), randf_range(-0.03, 0.03)), "target": true, "ttl": life + 3.0, "size": size, "color": c, "alpha": 0.07 if q.get("fill", 0) else 0.5})
			sh.items.append([smoke, i, smoke.gen[i], q])
		if q.get("b", 0):
			var big: bool = q.get("node", 0) or q.has("fly")
			var i := glint.spawn({"p": from, "target": true, "ttl": life + 3.0, "size": 0.05 if big else 0.028, "color": gc, "alpha": 0.95 if q.has("fly") else 0.8, "twinkle": randf_range(2.0, 5.0) if q.has("fly") else randf_range(5.0, 9.0)})
			sh.items.append([glint, i, glint.gen[i], q])
	shapes.append(sh)

# a deep breath makes the plant's own shape
func _shape_for(herb: Dictionary, from: Vector3, dir: Vector3, deep: float) -> void:
	var bs := _basis()
	var c: Vector3 = from + dir * randf_range(1.0, 1.25) + bs[2] * 0.16
	var off := func(x: float, y: float) -> Vector3: return c + bs[1] * x + bs[2] * y
	var k := 1.2 + deep * 0.6
	match str(herb.shape):
		"moth":
			_shape("moth", herb, off.call(-0.22, 0.02), dir, 0.1 * k, from)
			_shape("moth", herb, off.call(0.2, 0.14), dir, 0.075 * k, from)
			_shape("moth", herb, off.call(0.03, -0.14), dir, 0.06 * k, from)
		"flame":
			_shape("flame", herb, off.call(0.0, 0.0), dir, 0.16 * k, from)
			_shape("star", herb, off.call(-0.26, 0.16), dir, 0.06 * k, from)
			_shape("star", herb, off.call(0.27, 0.06), dir, 0.045 * k, from)
		"cloud":
			_shape("cloud", herb, off.call(0.0, 0.08), dir, 0.2 * k, from)
		"firefly":
			_shape("firefly", herb, off.call(0.0, 0.0), dir, 0.34 * k, from)
		"heart":
			_shape("heart", herb, off.call(-0.08, 0.0), dir, 0.15 * k, from)
			_shape("heart", herb, off.call(0.2, 0.14), dir, 0.07 * k, from)
		"constellation":
			_shape("constellation", herb, off.call(0.0, 0.05), dir, 0.3 * k, from)

func _release(sh: Dictionary, popped: bool) -> void:
	for it in sh.items:
		var pool: PipePool = it[0]
		var i: int = it[1]
		if pool.gen[i] != it[2]:
			continue
		if popped:
			pool.vel[i] = (pool.pos[i] - sh.c).normalized() * randf_range(0.2, 0.6)
		var stars: bool = sh.herb.get("dim", 0) and pool == glint and not popped
		if stars:
			pool.vel[i].y = randf_range(0.15, 0.35)
		pool.release(i, randf_range(0.5, 1.1) if popped else (randf_range(14.0, 22.0) if stars else randf_range(1.5, 3.0) * float(sh.herb.linger)))
	if popped:
		for i in 22:
			glint.spawn({"p": sh.c, "v": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(0.25, 0.8), "ttl": randf_range(0.6, 1.3), "size": 0.02, "color": colour_of(sh.herb.glow), "alpha": 0.9})
		_sound("pipe_puff", -18.0)

func pop() -> bool:
	var best = null
	var score := 0.96
	for sh in shapes:
		if sh.t < 0.8:
			continue
		var d: float = (-b.cam.global_basis.z).dot((sh.c - b.cam.global_position).normalized())
		if d > score:
			score = d
			best = sh
	if best == null:
		return false
	_release(best, true)
	shapes.erase(best)
	return true

func _shapes_step(dt: float) -> void:
	for sh in shapes.duplicate():
		var slow: float = sh.herb.drift
		sh.t += dt
		sh.vel *= exp(-1.1 * dt)
		sh.c += sh.vel * dt + Vector3(0, 0.035 * dt * slow, 0) + sh.r * sin(time * 0.6 + sh.seed) * 0.03 * dt * slow
		var sx: float = sh.scale
		var sy: float = sh.scale
		match sh.kind:
			"ring":
				sx = sh.scale * (1.0 + minf(sh.t, 3.0) * 1.3)
				sy = sx
			"moth":
				sx *= 0.35 + 0.65 * absf(sin(time * 5.0 * slow + sh.seed))
			"flame":
				sy *= 1.0 + 0.12 * sin(time * 9.0 + sh.seed)
			"heart":
				var beat: float = 1.0 + 0.07 * maxf(0.0, sin(time * 4.2 + sh.seed))
				sx *= beat
				sy *= beat
		for it in sh.items:
			var pool: PipePool = it[0]
			var i: int = it[1]
			if pool.gen[i] != it[2]:
				continue
			var q: Dictionary = it[3]
			var x: float = q.get("x", 0.0)
			var y: float = q.get("y", 0.0)
			if q.has("fly"):
				x = sin(time * q.fly[0] + q.fly[2]) * q.fly[4]
				y = cos(time * q.fly[1] + q.fly[3]) * q.fly[4] * 0.7
			if q.get("lick", 0):
				x += sin(time * 7.0 + y * 4.0 + sh.seed) * 0.08 * (y + 1.0)
			pool.target[i] = sh.c + sh.r * x * sx + sh.u * y * sy
		sh.acc += dt
		if sh.kind == "cloud" and sh.acc > 0.09 and sh.t > 1.2:
			sh.acc = 0.0
			glint.spawn({"p": sh.c + sh.r * randf_range(-0.6, 0.6) * sx - sh.u * 0.3 * sy, "v": Vector3(0, -0.45, 0), "ttl": 0.8, "size": 0.012, "color": Color(0.75, 0.9, 1.0), "alpha": 0.8, "drag": 0.1})
		if sh.kind == "heart" and sh.acc > 0.5 and sh.t > 1.0:
			sh.acc = 0.0
			glint.spawn({"p": sh.c + sh.r * randf_range(-1, 1) * sx + sh.u * randf_range(-0.5, 0.8) * sy, "v": Vector3(randf_range(-0.05, 0.05), -0.12, 0), "ttl": 3.0, "size": 0.022, "color": Color(1.0, 0.55, 0.66), "alpha": 0.85, "drag": 0.2})
		if sh.t > sh.ttl:
			_release(sh, false)
			shapes.erase(sh)

# ---------------------------------------------------------------- hands
# a helper's hand to a place: shoulder, elbow, wrist (her pipe hand unless another is asked for)
func _reach(who: String, goal_world: Vector3, arm := "") -> void:
	if not b.folk.has(WHO[who]):
		return
	var skel := Folk._find_skel(b.folk[WHO[who]])
	var inv := skel.global_transform.affine_inverse()
	var sd := arm if arm != "" else ("R" if who == "wynn" else "L")
	var up_ := skel.find_bone("J_Bip_%s_UpperArm" % sd)
	var low := skel.find_bone("J_Bip_%s_LowerArm" % sd)
	var hand := skel.find_bone("J_Bip_%s_Hand" % sd)
	var a := skel.get_bone_global_pose(up_).origin
	var l1 := a.distance_to(skel.get_bone_global_pose(low).origin)
	var l2 := skel.get_bone_global_pose(low).origin.distance_to(skel.get_bone_global_pose(hand).origin)
	var d := inv * goal_world - a
	var length := clampf(d.length(), 0.06, (l1 + l2) * 0.985)
	d = d.normalized()
	var along := (l1 * l1 - l2 * l2 + length * length) / (2.0 * length)
	var pole := Vector3(0.7 if sd == "R" else -0.7, -0.8, 0.3)
	var side := (pole - d * pole.dot(d)).normalized()
	var elbow := a + d * along + side * sqrt(maxf(0.0, l1 * l1 - along * along))
	_aim(skel, up_, low, elbow - a)
	_aim(skel, low, hand, a + d * length - skel.get_bone_global_pose(low).origin)

# her pipe hand, palm up under the bowl with the fingers closed round it. It comes from her own side (aside), so it never
# covers her face
func _grip(who: String, aside: Vector3) -> void:
	if not b.folk.has(WHO[who]):
		return
	if gripped != "" and gripped != who:
		_let_go()
	var skel := Folk._find_skel(b.folk[WHO[who]])
	var sd := "R" if who == "wynn" else "L"
	var hand := skel.find_bone("J_Bip_%s_Hand" % sd)
	var base := skel.find_bone("J_Bip_%s_Middle1" % sd)
	if hand < 0 or base < 0:
		_reach(who, pipe.global_position - Vector3(0, 0.11, 0) + aside * 0.05)
		return
	var shoulder := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_UpperArm" % sd)).origin
	# the stem leaves the bowl toward her mouth (the pipe's own -x). Fingers that lay along it would have it run through the
	# palm, so the hand comes in across it from her own side, and the fingers curl up round the bowl from below, the stem
	# leaving between thumb and forefinger
	var stem := -pipe.global_basis.x
	stem.y = 0.0
	stem = stem.normalized() if stem.length() > 0.01 else Vector3.FORWARD
	var along := Vector3(-stem.z, 0.0, stem.x)
	if along.dot(pipe.global_position - shoulder) < 0.0:
		along = -along
	along = (along + Vector3.UP * 0.1).normalized()
	var palm := (Vector3.UP - along * along.y).normalized()
	var low := skel.find_bone("J_Bip_%s_LowerArm" % sd)
	if gripped == "":
		gripped = who
		for finger in ["LowerArm", "Hand", "Thumb1", "Thumb2", "Thumb3", "Index1", "Index2", "Index3", "Middle1", "Middle2", "Middle3",
				"Ring1", "Ring2", "Ring3", "Little1", "Little2", "Little3"]:
			var i := skel.find_bone("J_Bip_%s_%s" % [sd, finger])
			if i >= 0:
				loose[i] = skel.get_bone_pose_rotation(i)
	skel.set_bone_pose_rotation(low, skel.get_bone_rest(low).basis.get_rotation_quaternion())     # so no twist builds up
	_reach(who, pipe.global_position - along * 0.07 - palm * 0.03)
	var into := skel.global_basis.orthonormalized().inverse()
	var f := into * along
	var n := into * palm
	var fr := (skel.get_bone_global_rest(base).origin - skel.get_bone_global_rest(hand).origin).normalized()
	var nr := into * Vector3.DOWN                                   # her model rests with the palms down
	nr = (nr - fr * nr.dot(fr)).normalized()
	var turn := Basis(f, n, f.cross(n)) * Basis(fr, nr, fr.cross(nr)).transposed()
	var want := (turn * skel.get_bone_global_rest(hand).basis.orthonormalized()).orthonormalized()
	# the forearm takes half of the turn about its own length, so the wrist is not wrung
	var fore := skel.get_bone_global_pose(low).basis.orthonormalized()
	var axis := (skel.get_bone_global_pose(hand).origin - skel.get_bone_global_pose(low).origin).normalized()
	var off := (want * (fore * skel.get_bone_rest(hand).basis.orthonormalized()).inverse()).get_rotation_quaternion()
	var part := axis * axis.dot(Vector3(off.x, off.y, off.z))
	var twist := Quaternion(part.x, part.y, part.z, off.w)
	if twist.length_squared() > 0.0001:
		twist = twist.normalized()
		if twist.w < 0.0:
			twist = -twist
		fore = Basis(Quaternion.IDENTITY.slerp(twist, 0.5)) * fore
		var elbow := skel.get_bone_global_pose(skel.get_bone_parent(low)).basis.orthonormalized()
		skel.set_bone_pose_rotation(low, (elbow.inverse() * fore).get_rotation_quaternion())
	skel.set_bone_pose_rotation(hand, (fore.inverse() * want).get_rotation_quaternion())
	for finger in ["Index", "Middle", "Ring", "Little", "Thumb"]:
		var bends: Array = [f * 0.5 + n * 0.8, f * 0.2 + n, n] if finger == "Thumb" else [f + n * 0.25, f * 0.6 + n * 0.8, n - f * 0.2]
		var chain: Array[int] = []
		for k in [1, 2, 3]:
			var i := skel.find_bone("J_Bip_%s_%s%d" % [sd, finger, k])
			if i >= 0:
				skel.set_bone_pose_rotation(i, skel.get_bone_rest(i).basis.get_rotation_quaternion())
				chain.append(i)
		for k in chain.size():
			var tips := skel.get_bone_children(chain[k])
			if not tips.is_empty():
				_aim(skel, chain[k], tips[0], (bends[k] as Vector3).normalized())

# her fingers go back to how they lay before she took the pipe
func _let_go() -> void:
	if gripped != "" and b.folk.has(WHO[gripped]):
		var skel := Folk._find_skel(b.folk[WHO[gripped]])
		for i in loose:
			skel.set_bone_pose_rotation(i, loose[i])
	gripped = ""
	loose = {}

func _aim(skel: Skeleton3D, i: int, j: int, dir: Vector3) -> void:
	var a := skel.get_bone_global_pose(i).origin
	var now := (skel.get_bone_global_pose(j).origin - a).normalized()
	var parent := skel.get_bone_parent(i)
	var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	var mine := skel.get_bone_global_pose(i).basis.orthonormalized()
	skel.set_bone_pose_rotation(i, (above.inverse() * Basis(Quaternion(now, dir.normalized())) * mine).get_rotation_quaternion())

# ---------------------------------------------------------------- input and every frame
func _input(e: InputEvent) -> void:
	if not active or not (e is InputEventKey):
		return
	var k: int = e.physical_keycode
	if e.pressed and not e.echo:
		if k == KEY_ESCAPE:
			stop()
		elif k >= KEY_1 and k <= KEY_9:
			choose_(k - KEY_1)
		elif k == KEY_E or k == KEY_SPACE:
			press()
			start_inhale()
		elif k == KEY_F:
			pop()
	elif not e.pressed and (k == KEY_E or k == KEY_SPACE):
		end_inhale()
	if k != KEY_F11:
		get_viewport().set_input_as_handled()

func holding() -> bool:
	return fake_hold or Slot.down(self, KEY_E) or Slot.down(self, KEY_SPACE)

func _process(dt: float) -> void:
	hint.visible = hint.text != ""
	var k := minf(dt, DebugFilm.max_step) * quick
	time += k
	if shapes.size() or smoke.live or glint.live or active:
		_shapes_step(k)
		var slow := 1.0
		for h in herbs:
			slow = minf(slow, float(herb_of(h).drift))
		smoke.step(k, time, slow)
		glint.step(k, time, 1.0)
	if not active:
		return
	if look_left > 0.0:
		look_left -= k
		b.yaw = lerp_angle(b.yaw, look_goal.x, 1.0 - exp(-6.0 * k))
		b.pitch = lerpf(b.pitch, look_goal.y, 1.0 - exp(-6.0 * k))
	if step == "grind":
		if holding() or busy > 0.0:
			amount += k / 2.5
			lid.rotation.y += k * 7.0
			meter.value = amount
			if amount >= 1.0:
				amount = 0.0
				busy = 0.0
				_step("pinch")
	elif step == "light":
		burn += k
		var at_mouth: Vector3 = b.cam.global_transform * Vector3(0, -0.12, -0.24)
		var f: Vector3 = -b.cam.global_basis.z
		pipe.global_transform = pipe.global_transform.interpolate_with(Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z) - PI / 2), at_mouth), 1.0 - exp(-6.0 * k))
		match_stick.global_position = match_stick.global_position.lerp(_bowl() + Vector3(0.0, 0.012, 0), 1.0 - exp(-8.0 * k))
		if holding():
			amount += k / 2.0
		else:
			amount = maxf(0.0, amount - k * 0.4)
		meter.value = amount
		ember_k = amount
		if amount >= 1.0:
			ember_k = 1.0
			_lie_back()
		elif burn > 14.0:
			lit = false
			match_stick.visible = false
			b.use._note("The match burns down. There is always another.", 3.0)
			_step("strike")
	elif step == "smoke":
		if not guest.is_empty():
			_guest_step(k)
		if not share.is_empty() and not share.out:
			_share_step(k)
		var lung: float = herb_of(herbs[0]).lung
		if inhaling:
			if holding():
				breath = minf(1.0, breath + k / (2.4 * lung))
				if breath >= 1.0:
					over += k
					if over > 0.9 and not herb_of(herbs[0]).get("noCough", 0):
						inhaling = false
						breath = 0.0
						draws += 1
						_cough()
						_puff(_mouth(), -b.cam.global_basis.z, herb_of(herbs[0]), 30, 0.6, true)
						b.use._note("You cough.", 1.5)
						_smoke_rows()
			else:
				end_inhale()
		if exhale > 0.0:
			exhale -= k
			var herb := herb_of(herbs[draws % herbs.size()])
			var from := _mouth()
			var f: Vector3 = -b.cam.global_basis.z
			if share.get("out", false):
				# the breath gathers into one soft cloud between them, each puff remembered so it can be drawn in
				var c := colour_of(herb.color).lerp(Color.WHITE, 0.3)
				share.left = share.get("left", 0.0) + k * 34.0
				while share.left >= 1.0:
					share.left -= 1.0
					var to: Vector3 = share.centre + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 0.14
					var p0 := from + f * 0.2
					var i := smoke.spawn({"p": p0, "v": (to - p0) * 1.9, "color": c, "ttl": 14.0, "size": 0.03, "grow": randf_range(0.12, 0.2), "alpha": 0.2, "rise": 0.0, "drag": 1.9})
					share.parts.append({"i": i, "gen": smoke.gen[i], "who": "", "at": 0.0, "on": false})
			elif exhale_k >= 0.3 and randf() < k * 18.0:
				_puff(from + f * 0.25 - Vector3.UP * 0.05, (f + Vector3.DOWN * 0.18).normalized(), herb, 1, 1.15, false, 0.28)
			if herb.get("bubbles", 0) and randf() < k * 5.0:
				_bubble(from + f * 0.25, f * 0.35)
			if exhale <= 0.0 and share.get("out", false):
				share.out = false
				breath = 0.0
				_smoke_rows()
			elif exhale <= 0.0:
				if exhale_k >= 0.7:
					_shape_for(herb, from, f, (exhale_k - 0.7) / 0.3)
					if randf() < 0.5:
						say(["elenwe", "wynn"][randi() % 2], "shape")
				breath = 0.0
				if draws >= max_draws():
					say(holder if holder != "" else "elenwe", "done")
				_smoke_rows()
		meter.value = breath
		# where the pipe is: at your mouth, or at hers while she takes a puff
		var f2: Vector3 = -b.cam.global_basis.z
		var yaw2 := atan2(-f2.x, -f2.z)
		var mine := Transform3D(Basis(Vector3.UP, yaw2 - PI / 2), b.cam.global_transform * Vector3(0.0, -0.13, -0.24))
		var want := mine
		var aside := Vector3.ZERO
		if not guest.is_empty() and guest.phase in ["reach", "draw", "hold"]:
			# the pipe comes to her lips from the side of the hand that holds it, so the hand never covers her face
			var m := _mouth_of(guest.who)
			var toward := (_mouth() - m).normalized()
			aside = b.folk[WHO[guest.who]].global_basis.x.normalized() * (1.0 if guest.who == "wynn" else -1.0)
			var out := (aside * 0.85 + toward * 0.5).normalized()
			want = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z) - PI / 2), m + out * 0.13 - Vector3(0, 0.05, 0))
		pipe.global_transform = pipe.global_transform.interpolate_with(want, 1.0 - exp(-4.0 * k))
		var hand_to := guest.get("who", holder) as String
		if hand_to != "":
			_grip(hand_to, aside)
		if gripped != "" and gripped != hand_to:
			_let_go()
		acting.step(k)
	flame.visible = lit
	flame_light.light_energy = 0.5 * (0.9 + 0.1 * sin(time * 23.0)) if lit else 0.0
	flame_light.global_position = match_stick.global_position + Vector3.UP * 0.02
	# the ember, and the thread of smoke it gives off
	ember.visible = ember_k > 0.05
	if ember_k > 0.05 and randf() < k * (5.0 if inhaling else 0.8):
		smoke.spawn({"p": _bowl(), "v": Vector3(randf_range(-0.02, 0.02), 0.08, randf_range(-0.02, 0.02)), "color": Color(0.8, 0.8, 0.85), "ttl": 3.0, "size": 0.012, "grow": 0.07, "alpha": 0.14, "rise": 0.05})
	for u in bubbles:
		if u.ttl <= 0.0:
			continue
		u.t += k
		u.v *= exp(-1.2 * k)
		u.node.global_position += (u.v + Vector3(sin(time * 1.9 + u.ph) * 0.03, 0.09, 0)) * k
		u.node.scale = Vector3.ONE * u.r * minf(1.0, u.t * 4.0)
		if u.t > u.ttl:
			u.ttl = 0.0
			u.node.visible = false
	# the mood: it fades when you stop, and colours the light and the edge of the view
	level = maxf(0.0, level - k * (0.012 if step == "smoke" else 0.05))
	if herbs.size():
		var h := herb_of(herbs[0])
		mood.light_color = colour_of(h.color)
		mood.light_energy = level * (1.3 if h.get("warm", 0) else 0.7)
		mood.global_position = b.cam.global_position - b.cam.global_basis.z * 0.9
		var dim := level * 0.35 if h.get("dim", 0) else 0.0
		tint.color = Color(0, 0, 0, dim) if dim > 0.0 else Color(mood.light_color, level * 0.06)
	else:
		mood.light_energy = 0.0
		tint.color.a = 0.0

func _bubble(p: Vector3, v: Vector3) -> void:
	for u in bubbles:
		if u.ttl > 0.0:
			continue
		u.ttl = randf_range(5.0, 9.0)
		u.t = 0.0
		u.v = v + Vector3(randf_range(-0.1, 0.1), 0.05, randf_range(-0.1, 0.1))
		u.r = randf_range(0.025, 0.06)
		u.ph = randf() * TAU
		u.node.global_position = p
		u.node.visible = true
		return
