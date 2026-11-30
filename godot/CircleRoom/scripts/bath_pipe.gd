class_name BathPipe
extends Node3D
## The pipe ritual after the tea (web/shared/pipe-ritual.js, hosted by lb-scene.js pipe()). Played with the keyboard:
## pick a plant (A D, E), grind (hold E), fill and press the bowl (E, E, E), strike a match (E, E), light it (hold E), then smoke
## (hold E to draw, let go to breathe out; a deep breath makes the plant's shape, a quick one a ring, too long a cough).
## T hands the pipe to Elenwë: she draws too hard, coughs and laughs it off (not on cloudmint). Q or Backspace sets it down.
## Everything is built in code (no scans, no sound yet). The herb is a fictional magical one. Owner: bath.gd, started from bath_wash.gd.

const TRAY := Vector3(3.20, 0.50, 6.71)
const HERBS := {
	"moth_orchid": {"name": "Moth orchid", "blend": "Lavender-moss", "mood": "Calm", "color": Color(0.71, 0.55, 1.0), "shape": "moth", "effect": "Violet moths. The smoke lingers and the room slows down.", "draws": 10, "leaf": Color(0.33, 0.44, 0.29)},
	"hearthroot": {"name": "Hearthroot", "blend": "Sage-and-ember", "mood": "Warmth", "color": Color(1.0, 0.75, 0.29), "shape": "flame", "effect": "Gold flames and stars. The bowl burns longer.", "draws": 14, "leaf": Color(0.44, 0.48, 0.23)},
	"cloudmint": {"name": "Cloudmint", "blend": "Cloudmint", "mood": "Refreshing", "color": Color(0.75, 0.9, 1.0), "shape": "cloud", "effect": "Little clouds, and bubbles. Deeper breaths, never a cough.", "draws": 10, "leaf": Color(0.5, 0.68, 0.55), "nocough": true},
	"firefly_fern": {"name": "Firefly fern", "blend": "Firefly", "mood": "Joy", "color": Color(1.0, 0.66, 0.24), "shape": "firefly", "effect": "Amber smoke full of fireflies.", "draws": 10, "leaf": Color(0.25, 0.42, 0.21)},
	"duskrose": {"name": "Duskrose", "blend": "Duskrose", "mood": "Romantic", "color": Color(1.0, 0.44, 0.61), "shape": "heart", "effect": "Rose smoke, hearts and falling petals.", "draws": 10, "leaf": Color(0.31, 0.37, 0.23)},
	"starthistle": {"name": "Starthistle", "blend": "Starthistle", "mood": "Wonder", "color": Color(0.31, 0.49, 1.0), "shape": "constellation", "effect": "Deep blue smoke that draws constellations.", "draws": 10, "leaf": Color(0.35, 0.44, 0.41)},
}
const ORDER := ["moth_orchid", "hearthroot", "cloudmint", "firefly_fern", "duskrose", "starthistle"]
const LINES := {
	"elenwe": {
		"grind": ["Give it here, dear. A small turning spell, and no one need know I cheated.", "Allow me. The mill and I have an understanding."],
		"match": ["Hold still. I have lit ten thousand candles in this house."],
		"hold": ["Lie back. I shall mind the pipe, and you may mind the ceiling.", "There. I have it. Breathe when you are ready."],
		"cough": ["[cough] It is stronger than it looks. It is always stronger than it looks.", "[cough] Every time. One would think two centuries taught a person something.", "[cough] Do not say a word."],
		"shape": ["Oh, look at that one. Let it stay a moment.", "That one I should like to keep."],
		"done": ["Spent, and well spent. I shall tap it out."],
	},
	"wynn": {
		"grind": ["May I? I ground ink for the archive for forty years. Herbs are kinder to the wrists."],
		"match": ["Allow me. I have not held a flame in two hundred years, and I do miss it."],
		"puff": ["I cannot truly draw on it, you know. But I may borrow a little of the smoke. There."],
		"tease": ["A hundred and twenty years, and not once without coughing.", "She did precisely that the first time, too. I was there."],
		"shape": ["Oh. How lovely. Let it drift.", "We had nothing like that in my day."],
		"done": ["All ash now. It was a good bowl."],
	},
}

var b: Node3D
var on := false
var step := "off"          # pick grind fill match strike light smoke
var herbs: Array = []
var sel := 0
var grind := 0.0
var pinches := 0
var presses := 0
var lit := false
var burn := 0.0
var light_p := 0.0
var draws := 0
var max_draws := 10
var breath := 0.0
var inhaling := false
var guest := ""
var e_held := false
var busy := false
var gen := 0
var _bowls := 0
var _sway := 0.0
var _shake := 0.0

var set_root: Node3D
var pots: Array = []
var ring: MeshInstance3D          # highlight under the chosen pot
var crank: Node3D
var fill_m: MeshInstance3D
var pipe_n: Node3D
var match_n: Node3D
var flame: MeshInstance3D
var ember: MeshInstance3D
var smoke_root: Node3D
var hud: Label
var hint: Label
var glow_shader: Shader
var _shapes: Array = []

func setup(bath: Node3D) -> void:
	b = bath
	glow_shader = load("res://shaders/glow.gdshader")
	set_root = Node3D.new()
	set_root.position = TRAY
	set_root.visible = false
	add_child(set_root)
	smoke_root = Node3D.new()
	add_child(smoke_root)
	_build_set()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = b.use._mk_label(layer, 0.80, 22)
	hint = b.use._mk_label(layer, 0.88, 18)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))

# --- the set. It stands on the low table in front of the settee; local z toward the settee is -z, so the player sees it from -z.
func _mat(c: Color, rough := 0.8, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

func _mesh(parent: Node, mesh: Mesh, mat: Material, p := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _build_set() -> void:
	var tray := BoxMesh.new()
	tray.size = Vector3(0.62, 0.025, 0.30)
	_mesh(set_root, tray, _mat(Color(0.30, 0.19, 0.11)), Vector3(0, 0.0125, 0))
	# six pots along the back of the tray, each with a built sprig in its own colour
	for i in ORDER.size():
		var h: Dictionary = HERBS[ORDER[i]]
		var pot := Node3D.new()
		pot.position = Vector3(0.255 - i * 0.102, 0.025, 0.07)
		set_root.add_child(pot)
		var c := CylinderMesh.new()
		c.top_radius = 0.034
		c.bottom_radius = 0.026
		c.height = 0.05
		_mesh(pot, c, _mat(Color(0.62, 0.38, 0.26)), Vector3(0, 0.025, 0))
		var sprig := Node3D.new()
		sprig.name = "sprig"
		pot.add_child(sprig)
		_build_sprig(sprig, h, i)
		pots.append(pot)
	ring = _mesh(set_root, _ring_mesh(0.045), _mat(Color(1, 0.9, 0.6), 0.5, 2.0))
	ring.position = Vector3(0, 0.028, 0.07)
	# the grinder: a drum with a lid and a crank
	var g := Node3D.new()
	g.position = Vector3(0.17, 0.025, -0.07)
	set_root.add_child(g)
	var drum := CylinderMesh.new()
	drum.top_radius = 0.05
	drum.bottom_radius = 0.05
	drum.height = 0.07
	_mesh(g, drum, _mat(Color(0.7, 0.55, 0.28), 0.35), Vector3(0, 0.035, 0))
	var lid := CylinderMesh.new()
	lid.top_radius = 0.052
	lid.bottom_radius = 0.052
	lid.height = 0.012
	_mesh(g, lid, _mat(Color(0.78, 0.62, 0.32), 0.3), Vector3(0, 0.076, 0))
	crank = Node3D.new()
	crank.position = Vector3(0, 0.085, 0)
	g.add_child(crank)
	var arm := BoxMesh.new()
	arm.size = Vector3(0.07, 0.008, 0.008)
	_mesh(crank, arm, _mat(Color(0.8, 0.65, 0.3), 0.3), Vector3(0.035, 0, 0))
	var knob := SphereMesh.new()
	knob.radius = 0.011
	knob.height = 0.022
	_mesh(crank, knob, _mat(Color(0.2, 0.12, 0.08)), Vector3(0.07, 0.012, 0))
	# the pipe, lying on the tray: stem, bowl, a pinch of herb in it
	pipe_n = Node3D.new()
	pipe_n.position = Vector3(-0.06, 0.035, -0.07)
	set_root.add_child(pipe_n)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.006
	stem.bottom_radius = 0.008
	stem.height = 0.17
	var st := _mesh(pipe_n, stem, _mat(Color(0.18, 0.1, 0.06), 0.4), Vector3(0, 0, 0.0))
	st.rotation.x = PI / 2
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.02
	bowl.bottom_radius = 0.014
	bowl.height = 0.035
	_mesh(pipe_n, bowl, _mat(Color(0.22, 0.13, 0.08), 0.4), Vector3(0, 0.014, 0.085))
	var fl := CylinderMesh.new()
	fl.top_radius = 0.016
	fl.bottom_radius = 0.016
	fl.height = 0.006
	fill_m = _mesh(pipe_n, fl, _mat(Color(0.2, 0.28, 0.12)), Vector3(0, 0.03, 0.085))
	fill_m.visible = false
	ember = _glow(Color(1.0, 0.45, 0.12), 0.05, 2.0)
	ember.position = Vector3(0, 0.04, 0.085)
	pipe_n.add_child(ember)
	ember.visible = false
	# the matchbox, and a match that appears in your hand
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.022, 0.045)
	_mesh(set_root, box, _mat(Color(0.55, 0.1, 0.08)), Vector3(-0.20, 0.036, -0.07))
	match_n = Node3D.new()
	set_root.add_child(match_n)
	match_n.visible = false
	var ms := CylinderMesh.new()
	ms.top_radius = 0.0012
	ms.bottom_radius = 0.0012
	ms.height = 0.05
	_mesh(match_n, ms, _mat(Color(0.8, 0.65, 0.4)), Vector3(0, 0.025, 0))
	var head := SphereMesh.new()
	head.radius = 0.003
	head.height = 0.006
	_mesh(match_n, head, _mat(Color(0.7, 0.1, 0.05)), Vector3(0, 0.05, 0))
	flame = _glow(Color(1.0, 0.7, 0.25), 0.045, 3.0)
	flame.position = Vector3(0, 0.058, 0)
	match_n.add_child(flame)
	flame.visible = false

func _ring_mesh(r: float) -> Mesh:
	var t := TorusMesh.new()
	t.inner_radius = r - 0.003
	t.outer_radius = r
	return t

func _glow(c: Color, size: float, strength: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	var s := ShaderMaterial.new()
	s.shader = glow_shader
	s.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	s.set_shader_parameter("strength", strength)
	s.set_shader_parameter("sharpness", 1.6)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3(size, size, 1)
	return m

# each plant gets its own built shape so the six pots never look alike
func _build_sprig(sprig: Node3D, h: Dictionary, i: int) -> void:
	var leaf: Color = h.leaf
	var col: Color = h.color
	var lm := _mat(leaf, 0.9)
	match h.shape:
		"moth":
			for k in 3:
				var s := SphereMesh.new()
				s.radius = 0.012
				s.height = 0.006
				var m := _mesh(sprig, s, _mat(col, 0.6, 0.6), Vector3(0, 0.07 + k * 0.012, 0))
				m.rotation = Vector3(0.4, k * 2.1, 0.5)
				m.scale = Vector3(2.0, 1.0, 1.0)
		"flame":
			for k in 4:
				var c := CylinderMesh.new()
				c.top_radius = 0.0
				c.bottom_radius = 0.008
				c.height = 0.07
				var m := _mesh(sprig, c, _mat(col, 0.7, 0.5), Vector3(sin(k * 1.6) * 0.012, 0.085, cos(k * 1.6) * 0.012))
				m.rotation = Vector3(sin(k * 1.6) * 0.3, 0, cos(k * 1.6) * 0.3)
		"cloud":
			for k in 3:
				var s := SphereMesh.new()
				s.radius = 0.017 - k * 0.003
				s.height = (0.017 - k * 0.003) * 2
				_mesh(sprig, s, _mat(Color(0.8, 0.92, 0.88), 0.9), Vector3(k * 0.014 - 0.014, 0.075 + (k % 2) * 0.01, 0))
		"firefly":
			for k in 5:
				var c := CylinderMesh.new()
				c.top_radius = 0.0
				c.bottom_radius = 0.004
				c.height = 0.08
				var m := _mesh(sprig, c, lm, Vector3(0, 0.075, 0))
				m.rotation = Vector3(0.6 * cos(k * 1.26), k * 1.26, 0.6 * sin(k * 1.26))
		"heart":
			for k in 5:
				var s := SphereMesh.new()
				s.radius = 0.011
				s.height = 0.022
				_mesh(sprig, s, _mat(col, 0.8, 0.3), Vector3(cos(k * 1.26) * 0.02, 0.07 + (k % 2) * 0.012, sin(k * 1.26) * 0.02))
		_:
			for k in 4:
				var c := CylinderMesh.new()
				c.top_radius = 0.0015
				c.bottom_radius = 0.003
				c.height = 0.09
				var m := _mesh(sprig, c, lm, Vector3(cos(k * 1.57) * 0.01, 0.07, sin(k * 1.57) * 0.01))
				m.rotation = Vector3(sin(k * 1.57) * 0.15, 0, cos(k * 1.57) * 0.15)
				var s := SphereMesh.new()
				s.radius = 0.008
				s.height = 0.016
				_mesh(m, s, _mat(col, 0.6, 0.8), Vector3(0, 0.045, 0))

# --- text, lines
func _say(who: String, key: String) -> void:
	var who_key: String = "elenwe" if who == "elenwe" else b.second_name
	var tab: Dictionary = LINES.get(who_key, {})
	var list: Array = tab.get(key, [])
	if list.is_empty() or not b.folk.has(who):
		return
	var t: String = list[randi() % list.size()]
	t = t.replace("[soft laugh]", "").replace("[small laugh]", "").replace("[laugh]", "")
	t = t.replace("[cough]", "*cough*").strip_edges()
	var nm: String = "Elenwë" if who == "elenwe" else b.second_name.capitalize()
	b.use._note("%s: %s" % [nm, t], 6.0)

func _set_hud(a: String, h := "") -> void:
	hud.text = a
	hint.text = h

func _wait(t: float) -> bool:
	var g := gen
	await get_tree().create_timer(t).timeout
	return g == gen and on

# --- start and finish. wash.gd calls start() when you ask for the pipe; finish() hands the camera back.
func start() -> void:
	if on:
		return
	on = true
	busy = true
	gen += 1
	b.use.locked = true
	if b.wash != null:
		b.wash.busy = true
	_reset_bowl()
	set_root.visible = true
	_look(0.75)
	await _wait(0.8)
	busy = false
	_enter("pick")

func _look(secs: float) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(b, "yaw", PI, secs)
	tw.tween_property(b, "pitch", -0.78, secs)

func _reset_bowl() -> void:
	herbs.clear()
	sel = 0
	grind = 0.0
	pinches = 0
	presses = 0
	lit = false
	burn = 0.0
	light_p = 0.0
	draws = 0
	breath = 0.0
	inhaling = false
	guest = ""
	fill_m.visible = false
	ember.visible = false
	match_n.visible = false
	flame.visible = false
	crank.rotation.y = 0.0
	pipe_n.position = Vector3(-0.06, 0.035, -0.07)
	pipe_n.rotation = Vector3.ZERO
	for p in pots:
		p.get_node("sprig").visible = true

func finish() -> void:
	if not on:
		return
	gen += 1
	on = false
	busy = false
	inhaling = false
	set_root.visible = false
	for s in _shapes:
		if is_instance_valid(s):
			s.queue_free()
	_shapes.clear()
	_set_hud("")
	b.use.locked = false
	if b.wash != null:
		b.wash.busy = false

func _enter(s: String) -> void:
	step = s
	match s:
		"pick":
			_set_hud("Choose a plant", "[A D] choose   [E] take it to the grinder   [Q] put it all away")
			_show_sel()
		"grind":
			_set_hud("Grind the herb", "hold [E] to turn the crank")
		"fill":
			_set_hud("Fill the bowl", "[E] take a pinch   (%d of 2)" % pinches)
		"match":
			_set_hud("Take a match", "[E] take one from the box")
		"strike":
			_set_hud("Strike the match", "[E] strike it on the box")
		"light":
			_set_hud("Bring the flame to the bowl", "hold [E] and draw until the ember catches")
		"smoke":
			_set_hud("Lie back and smoke", "hold [E] to draw   let go to breathe out   [T] pass it to Elenwë   [Q] set it down")

func _show_sel() -> void:
	var h: Dictionary = HERBS[ORDER[sel]]
	ring.position = pots[sel].position + Vector3(0, 0.003, 0)
	var chosen := ""
	if herbs.size() > 0:
		chosen = "   (taken: %s)" % ", ".join(herbs.map(func(k): return HERBS[k].name))
	hud.text = "%s  ·  %s  ·  %s" % [h.name, h.blend, h.mood]
	hint.text = "%s%s\n[A D] choose   [E] take it   %s[Q] put it all away" % [h.effect, chosen, "[Space] grind now   " if herbs.size() > 0 else ""]

func _unhandled_input(e: InputEvent) -> void:
	if not on or not (e is InputEventKey):
		return
	var k: InputEventKey = e
	if k.echo:
		return
	if k.physical_keycode == KEY_E:
		e_held = k.pressed
		if k.pressed:
			_press_e()
		else:
			_release_e()
	elif k.pressed:
		match k.physical_keycode:
			KEY_Q, KEY_BACKSPACE:
				get_viewport().set_input_as_handled()
				_put_away()
			KEY_A, KEY_LEFT:
				if step == "pick":
					sel = (sel + ORDER.size() - 1) % ORDER.size()
					_show_sel()
			KEY_D, KEY_RIGHT:
				if step == "pick":
					sel = (sel + 1) % ORDER.size()
					_show_sel()
			KEY_SPACE:
				if step == "pick" and herbs.size() > 0:
					_close_grinder()
			KEY_T:
				if step == "smoke" and not busy and guest == "":
					_offer("elenwe")
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				if step == "pick":
					sel = int(k.physical_keycode - KEY_1)
					_show_sel()

func _press_e() -> void:
	if busy:
		return
	match step:
		"pick":
			var key: String = ORDER[sel]
			if herbs.size() >= 2:
				_close_grinder()
				return
			herbs.append(key)
			pots[sel].get_node("sprig").visible = false
			_note_pick(key)
			if herbs.size() >= 2:
				_close_grinder()
			else:
				_show_sel()
		"fill":
			pinches += 1
			fill_m.visible = true
			fill_m.position.y = 0.026 + pinches * 0.005
			if pinches >= 2:
				presses = 0
				step = "tamp"
				_set_hud("Press it down", "[E] press with your thumb   (%d of 3)" % (3 - presses))
			else:
				_set_hud("Fill the bowl", "[E] take another pinch   (%d of 2)" % pinches)
		"tamp":
			presses += 1
			fill_m.position.y = 0.04 - presses * 0.004
			fill_m.scale.y = 1.0 - presses * 0.2
			if presses >= 3:
				_enter("match")
			else:
				_set_hud("Press it down", "[E] press with your thumb   (%d of 3)" % (3 - presses))
		"match":
			match_n.position = Vector3(-0.18, 0.06, -0.10)
			match_n.visible = true
			_say("elenwe", "match")
			_enter("strike")
		"strike":
			lit = true
			burn = 0.0
			flame.visible = true
			create_tween().tween_property(match_n, "position", Vector3(-0.10, 0.075, -0.075), 0.6)
			_enter("light")
		"done":
			_enter("pick")
		"smoke":
			if draws < max_draws and guest == "" and not busy:
				inhaling = true
				breath = 0.0
				var tw := create_tween()
				tw.tween_property(b, "pitch", -0.95, 0.5)
				ember.visible = true

func _release_e() -> void:
	if step == "smoke" and inhaling:
		_end_inhale()

func _note_pick(key: String) -> void:
	b.use._note("%s: %s." % [HERBS[key].name, HERBS[key].blend], 3.0)

func _close_grinder() -> void:
	b.use._note("The lid closes on the herb.", 2.0)
	max_draws = 0
	for hk in herbs:
		max_draws = maxi(max_draws, int(HERBS[hk].draws))
	_enter("grind")
	if randf() < 0.6:
		_say("elenwe", "grind")
	elif b.folk.has("second"):
		_say("second", "grind")

func _blend() -> Color:
	var a: Color = HERBS[herbs[0]].color
	var c: Color = HERBS[herbs[herbs.size() - 1]].color
	return a.lerp(c, randf())

func _smoke_color() -> Color:
	return _blend().lerp(Color.WHITE, 0.25)

# --- per frame
func _process(dt: float) -> void:
	if not on:
		return
	_sway += dt
	match step:
		"grind":
			if e_held:
				grind = minf(1.0, grind + dt / 2.6)
				crank.rotation.y -= dt * 8.0
				b.use._note("", 0.0)
				hint.text = "hold [E] to turn the crank   %d%%" % int(grind * 100.0)
				if grind >= 1.0:
					b.use._note("Fine as dust. Smells of rain and something green.", 3.0)
					_enter("fill")
		"light":
			if e_held:
				light_p = minf(1.0, light_p + dt / 1.8)
				match_n.position = match_n.position.lerp(Vector3(-0.062, 0.08, -0.06), minf(1.0, dt * 3.0))
				if light_p >= 1.0:
					lit = false
					flame.visible = false
					match_n.visible = false
					ember.visible = true
					_spawn_smoke(pipe_n.to_global(Vector3(0, 0.05, 0.085)), 8, 0.4)
					_enter("smoke")
					b.use._note("The bowl catches. The room smells faintly of warm moss.", 4.0)
			if lit:
				burn += dt
				if burn > 14.0:
					lit = false
					flame.visible = false
					match_n.visible = false
					light_p = 0.0
					_enter("match")
		"smoke":
			if inhaling:
				breath += dt / 3.2
				(ember.material_override as ShaderMaterial).set_shader_parameter("strength", 2.0 + breath * 3.0)
				if breath > 1.35:
					_cough()
			else:
				(ember.material_override as ShaderMaterial).set_shader_parameter("strength", 1.2 + 0.4 * sin(_sway * 3.0))
			# little wisps off the bowl
			if randf() < dt * (6.0 if inhaling else 1.2):
				_spawn_smoke(pipe_n.to_global(Vector3(0, 0.05, 0.085)), 1, 0.15)
	# the view settles back up and gives a small cough shake
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt)
		b.pitch += sin(_shake * 50.0) * 0.004 * (_shake * 2.0)

func _end_inhale() -> void:
	inhaling = false
	var tw := create_tween()
	tw.tween_property(b, "pitch", -0.55, 0.6)
	if breath < 0.08:
		return
	draws += 1
	var herb: Dictionary = HERBS[herbs[randi() % herbs.size()]]
	var mouth: Vector3 = b.cam.global_position + _forward() * 0.25 + Vector3(0, -0.16, 0)
	if breath >= 0.55:
		_make_shape(herb, mouth + _forward() * 0.25)
		if randf() < 0.6:
			_say("elenwe", "shape")
		elif b.folk.has("second") and b.second_name == "wynn":
			_say("second", "shape")
	else:
		_make_ring(herb, mouth)
		if b.folk.has("second") and b.second_name == "wynn" and randf() < 0.3:
			_say("second", "tease")
	breath = 0.0
	if draws >= max_draws:
		_done_bowl()

func _forward() -> Vector3:
	return -b.cam.global_transform.basis.z

func _cough() -> void:
	inhaling = false
	breath = 0.0
	_shake = 0.6
	draws += 1
	_spawn_smoke(b.cam.global_position + _forward() * 0.3 + Vector3(0, -0.15, 0), 30, 0.6)
	b.use._note("A bit deep, that one. No harm done.", 3.0)
	create_tween().tween_property(b, "pitch", -0.55, 0.6)
	if draws >= max_draws:
		_done_bowl()

func _done_bowl() -> void:
	busy = true
	var g := gen
	await get_tree().create_timer(2.0).timeout
	if g != gen:
		return
	var who: String = "elenwe"
	_say(who, "done")
	ember.visible = false
	_bowls += 1
	_set_hud("The bowl is spent", "")
	await get_tree().create_timer(3.5).timeout
	if g != gen:
		return
	b.use._note("Spent, and well spent. Press E for another bowl, or Q to put it away.", 6.0)
	busy = false
	_reset_bowl()
	step = "done"
	_set_hud("Another bowl?", "[E] pack another   [Q] set everything down")

# Elenwë takes a turn: she draws too hard, coughs, laughs it off and passes it back (cloudmint never makes anyone cough)
func _offer(who: String) -> void:
	if not b.folk.has(who):
		return
	guest = who
	busy = true
	var g := gen
	_say(who, "hold")
	if not await _wait(2.0):
		return
	ember.visible = true
	_spawn_smoke(_mouth_of(who), 6, 0.3)
	if not await _wait(1.6):
		return
	var herb: Dictionary = HERBS[herbs[0]]
	if herb.get("nocough", false) or who != "elenwe":
		_say(who, "puff" if who != "elenwe" else "shape")
		_make_ring(herb, _mouth_of(who) + Vector3(0, 0, 0))
	else:
		_spawn_smoke(_mouth_of(who), 24, 0.5)
		_say(who, "cough")
	if not await _wait(3.5):
		return
	guest = ""
	busy = false
	draws += 1
	if draws >= max_draws:
		_done_bowl()

func _mouth_of(who: String) -> Vector3:
	var f: Node3D = b.folk[who]
	return f.global_position + Vector3(0, 1.62, 0) + (b.cam.global_position - f.global_position).normalized() * 0.12

# --- smoke: soft additive puffs that drift up and fade. Shapes are the same puffs laid out on a pattern.
func _puff(at: Vector3, col: Color, size: float, life: float, vel: Vector3, strength := 0.35) -> void:
	var m := _glow(col, size, strength)
	smoke_root.add_child(m)
	m.global_position = at
	var tw := create_tween().set_parallel(true)
	tw.tween_property(m, "position", m.position + vel * life, life)
	tw.tween_property(m, "scale", Vector3(size * 2.2, size * 2.2, 1), life)
	var mat: ShaderMaterial = m.material_override
	tw.tween_method(func(v): mat.set_shader_parameter("strength", v), strength, 0.0, life)
	tw.chain().tween_callback(m.queue_free)

func _spawn_smoke(at: Vector3, n: int, spread: float) -> void:
	for i in n:
		var c := _smoke_color() if herbs.size() > 0 else Color(0.85, 0.85, 0.85)
		var v := Vector3(randf_range(-1, 1), randf_range(0.4, 1.2), randf_range(-1, 1)) * 0.05 * (1.0 + spread * 2.0)
		_puff(at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.01 * spread * 4.0, c, randf_range(0.03, 0.06), randf_range(2.0, 3.6), v)

func _make_ring(herb: Dictionary, at: Vector3) -> void:
	var col: Color = (herb.color as Color).lerp(Color.WHITE, 0.3)
	var fwd := _forward()
	var right: Vector3 = b.cam.global_transform.basis.x
	var up: Vector3 = b.cam.global_transform.basis.y
	for i in 18:
		var a := float(i) / 18.0 * TAU
		var p := at + right * cos(a) * 0.05 + up * sin(a) * 0.05
		_puff(p, col, 0.035, 3.2, fwd * 0.12 + Vector3(0, 0.05, 0), 0.5)

func _shape_points(kind: String) -> Array:
	var pts: Array = []
	match kind:
		"heart":
			for i in 28:
				var a := float(i) / 28.0 * TAU
				pts.append(Vector2(16.0 * pow(sin(a), 3), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) * 0.0085)
		"flame":
			for i in 22:
				var f := float(i) / 21.0
				var w := sin(f * PI) * (1.0 - f * 0.5) * 0.09
				pts.append(Vector2(w * (1 if i % 2 == 0 else -1), f * 0.28 - 0.12))
		"cloud":
			for c in [Vector2(-0.07, 0), Vector2(0.0, 0.04), Vector2(0.07, 0)]:
				for i in 7:
					var a := float(i) / 7.0 * TAU
					pts.append(c + Vector2(cos(a), sin(a)) * 0.05)
		"moth":
			for s in [-1.0, 1.0]:
				for i in 10:
					var a := float(i) / 10.0 * TAU
					pts.append(Vector2(s * (0.07 + cos(a) * 0.06), sin(a) * 0.08 + 0.02))
		"firefly":
			var r := RandomNumberGenerator.new()
			r.randomize()
			for i in 14:
				pts.append(Vector2(r.randf_range(-0.14, 0.14), r.randf_range(-0.1, 0.16)))
		"constellation":
			var stars := [Vector2(-0.14, -0.04), Vector2(-0.07, 0.08), Vector2(0.0, 0.02), Vector2(0.06, 0.12), Vector2(0.12, 0.02), Vector2(0.08, -0.08), Vector2(0.0, -0.1)]
			for i in stars.size() - 1:
				for t in 4:
					pts.append(stars[i].lerp(stars[i + 1], float(t) / 4.0))
			pts.append(stars[-1])
		_:
			for i in 20:
				var a := float(i) / 20.0 * TAU
				pts.append(Vector2(cos(a), sin(a)) * 0.08)
	return pts

func _make_shape(herb: Dictionary, at: Vector3) -> void:
	var col: Color = (herb.color as Color).lerp(Color.WHITE, 0.2)
	var right: Vector3 = b.cam.global_transform.basis.x
	var up: Vector3 = b.cam.global_transform.basis.y
	var fwd := _forward()
	for p: Vector2 in _shape_points(herb.shape):
		_puff(at + right * p.x + up * p.y, col, 0.035, 5.5, fwd * 0.04 + Vector3(0, 0.03, 0), 0.7)
	_spawn_smoke(at, 10, 0.5)

func _put_away() -> void:
	if not on:
		return
	b.use._note("You set the pipe down on the tray.", 3.0)
	finish()
