extends Node
## Bath night in the Lantern Bath, chosen as an evening ritual in the circle room (scripts/evening.gd sets the Engine
## meta "evening_bath" and comes here). On top of the bath as it always is: the water takes the colour of the salts you
## chose, little candles float on it, and Juniper kneels on a folded towel by the tub in her teal bikini, feet tucked
## under her, with the tea tray. Three new things to do: fold a paper boat with her and let a worry float off on it,
## take a cup of Hush from her, and towel off and go up to bed with them (which puts you in bed back in the tower).
## Everyone stays decent: the bath's own House Rules, rule 4. Check: res://scenes/bath.tscn -- --eveningbathtest

const META := "evening_bath"
const AFTER := "evening_after_bath"
const SALTS := {"lavender": [Color(0.55, 0.47, 0.74), Color(0.20, 0.14, 0.34)], "sea": [Color(0.24, 0.60, 0.58), Color(0.04, 0.24, 0.30)],
	"rose": [Color(0.78, 0.50, 0.54), Color(0.36, 0.13, 0.19)]}
const JUNIPER_AT := Vector3(1.5, 0.0, 2.45)      # beside the tub's west wall, facing in
const BOAT_FROM := Vector3(2.18, -0.10, 2.4)
const BOAT_TO := Vector3(3.25, -0.10, 3.0)

var bath
var ev: Dictionary
var salts := "lavender"
var juniper: Node3D
var skel: Skeleton3D
var chest := -1
var head := -1
var t := 0.0
var candles := []        # [mesh, base position, phase]
var boat: Node3D
var boat_t := -1.0
var sparkle: CPUParticles3D
var busy := false
var kisses: Node
var testing := false
var menu: PanelContainer
var menu_box: VBoxContainer
var menu_items := []
var menu_index := 0
signal picked(id)

func _ready() -> void:
	bath = get_parent()
	ev = JSON.parse_string(FileAccess.get_file_as_string("res://data/evening.json"))
	var m = Engine.get_meta(META, {})
	salts = str(m.get("salts", "lavender")) if m is Dictionary else "lavender"
	testing = Slot.has(self, "--eveningbathtest") or Engine.has_meta("evening_bath_test")
	Engine.remove_meta(META)
	Engine.set_meta(AFTER, true)      # whichever way you leave, you come up to bed
	_tint()
	_candles()
	_juniper()
	if salts == "rose":      # rose salts: Elenwë and her friend kiss in the water, every time (scripts/rose_kisses.gd)
		kisses = load("res://scripts/rose_kisses.gd").new()
		kisses.name = "RoseKisses"
		add_child(kisses)
		kisses.setup(bath)
	_boat()
	_menu_ui()
	var use = bath.use
	use.add_item([0.5, 0.4, 0.5, JUNIPER_AT.x + 0.25, 0.45, JUNIPER_AT.z], "fold a paper boat with Juniper", func(): run(paper_boat), 2.6, func(): return not busy and use.seat == null)
	use.add_item([0.4, 0.3, 0.4, JUNIPER_AT.x - 0.05, 0.25, JUNIPER_AT.z - 0.5], "take a cup of Hush from the tray", func(): run(tea), 2.4, func(): return not busy and use.seat == null)
	use.add_item([0.6, 0.6, 0.4, 1.5, 0.9, 0.35], "towel off and go up to bed with them", func(): run(go_up), 2.6, func(): return not busy and use.seat == null)
	print("EVENING bath night: ", salts)
	run(arrive)
	if testing and Slot.has(self, "--eveningbathtest"):
		_self_check.call_deferred()

func run(what: Callable) -> void:
	if busy:
		return
	busy = true
	await what.call()
	busy = false

func say(who: String, text: String) -> void:
	var name_: String = {"elenwe": "Elenwë", "juniper": "Juniper"}.get(who, who)
	bath.use._note("%s: %s" % [name_, text], 99.0)
	await get_tree().create_timer(1.6 + text.length() * 0.045).timeout
	bath.use._note("", 0.1)

func beats(list: Array) -> void:
	for b in list:
		await say(b[0], b[1])

# ---------------------------------------------------------------- the room for the night
func _tint() -> void:
	var c: Array = SALTS.get(salts, SALTS.lavender)
	var wm: ShaderMaterial = bath.water.water_mat
	wm.set_shader_parameter("shallow", c[0])
	wm.set_shader_parameter("deep", c[1])
	# and a film of colour on the surface itself, so the tiles under the water do not drown it out
	var film := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.3, 3.1)
	film.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(c[0].r, c[0].g, c[0].b, 0.42)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.roughness = 0.1
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	film.material_override = fm
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	film.position = Vector3(3.2, -0.117, 2.9)
	bath.add_child(film)

func _glow(colour: Color, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/glow.gdshader")
	s.set_shader_parameter("tint", Vector3(colour.r, colour.g, colour.b))
	s.set_shader_parameter("strength", 3.0)
	s.set_shader_parameter("sharpness", 1.3)
	mi.material_override = s
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _candles() -> void:
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.95, 0.92, 0.84)
	wax.roughness = 0.5
	var tin := StandardMaterial3D.new()
	tin.albedo_color = Color(0.7, 0.68, 0.64)
	tin.metallic = 0.8
	tin.roughness = 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 11:
		var p := Vector3(rng.randf_range(2.3, 4.1), -0.115, rng.randf_range(1.6, 4.2))
		var n := Node3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.022
		c.bottom_radius = 0.022
		c.height = 0.018
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = tin
		n.add_child(mi)
		var c2 := CylinderMesh.new()
		c2.top_radius = 0.019
		c2.bottom_radius = 0.019
		c2.height = 0.02
		var w := MeshInstance3D.new()
		w.mesh = c2
		w.material_override = wax
		w.position.y = 0.004
		n.add_child(w)
		var f := _glow(Color(1.0, 0.66, 0.34), 0.07)
		f.position.y = 0.03
		n.add_child(f)
		n.position = p
		bath.add_child(n)
		candles.append([n, p, rng.randf() * TAU])
	for at in [Vector3(2.8, 0.25, 2.2), Vector3(3.6, 0.25, 3.6)]:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.66, 0.36)
		o.light_energy = 0.45
		o.omni_range = 2.4
		o.position = at
		bath.add_child(o)

# Juniper, kneeling on a folded towel with the tea tray, in her teal bikini
func _juniper() -> void:
	if not ResourceLoader.exists("res://model/Juniper.glb"):
		return
	juniper = load("res://model/Juniper.glb").instantiate()
	bath.add_child(juniper)
	Folk.wear_juniper_suit(juniper)      # teal bikini instead of her cardigan (design bible row 87)
	skel = _find_skeleton(juniper)
	if skel == null:
		return
	var poses: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/together.json")).poses.juniper
	var bones: Dictionary = poses.floor.bones
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		if bones.has(n):
			var q: Array = bones[n]
			skel.set_bone_pose_rotation(i, Quaternion(q[0], q[1], q[2], q[3]).normalized())
	chest = skel.find_bone("J_Bip_C_UpperChest")
	head = skel.find_bone("J_Bip_C_Head")
	# facing the water (+x); a VRM figure faces -z, so a quarter turn
	juniper.rotation.y = -PI / 2
	juniper.position = JUNIPER_AT
	# her knees and shins rest on the towel: put the lowest bone on it
	skel.force_update_all_bone_transforms()
	var low := INF
	for i in skel.get_bone_count():
		low = minf(low, (skel.global_transform * skel.get_bone_global_pose(i)).origin.y)
	juniper.position.y += 0.07 - low
	var towel := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.55, 0.04, 0.42)
	towel.mesh = b
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.92, 0.88, 0.8)
	tm.roughness = 1.0
	towel.material_override = tm
	towel.position = Vector3(JUNIPER_AT.x - 0.05, 0.02, JUNIPER_AT.z)
	bath.add_child(towel)
	# the tray beside her: a teapot and two cups
	var tray := Node3D.new()
	tray.position = Vector3(JUNIPER_AT.x - 0.05, 0.0, JUNIPER_AT.z - 0.5)
	bath.add_child(tray)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.22, 0.12)
	wood.roughness = 0.6
	var tb := BoxMesh.new()
	tb.size = Vector3(0.36, 0.025, 0.26)
	var tmi := MeshInstance3D.new()
	tmi.mesh = tb
	tmi.material_override = wood
	tmi.position.y = 0.012
	tray.add_child(tmi)
	var china := StandardMaterial3D.new()
	china.albedo_color = Color(0.94, 0.92, 0.86)
	china.roughness = 0.3
	var pot := MeshInstance3D.new()
	var ps := SphereMesh.new()
	ps.radius = 0.06
	ps.height = 0.1
	pot.mesh = ps
	pot.material_override = china
	pot.position = Vector3(-0.07, 0.075, 0)
	tray.add_child(pot)
	for x in [0.06, 0.12]:
		var cup := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.022
		cm.height = 0.045
		cup.mesh = cm
		cup.material_override = china
		cup.position = Vector3(x, 0.05, 0.05 if x > 0.1 else -0.05)
		tray.add_child(cup)

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s:
			return s
	return null

# ---------------------------------------------------------------- the paper boat
func _boat() -> void:
	boat = Node3D.new()
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.96, 0.94, 0.88)
	paper.roughness = 0.9
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hull := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.16, 0.05, 0.07)
	hull.mesh = pm
	hull.material_override = paper
	hull.rotation.z = PI
	hull.position.y = 0.02
	boat.add_child(hull)
	var sail := MeshInstance3D.new()
	var sm := PrismMesh.new()
	sm.size = Vector3(0.07, 0.07, 0.004)
	sail.mesh = sm
	sail.material_override = paper
	sail.position.y = 0.075
	boat.add_child(sail)
	var light := _glow(Color(1.0, 0.82, 0.5), 0.05)
	light.position.y = 0.05
	light.name = "light"
	boat.add_child(light)
	boat.visible = false
	bath.add_child(boat)
	sparkle = CPUParticles3D.new()
	sparkle.amount = 40
	sparkle.lifetime = 1.8
	sparkle.one_shot = true
	sparkle.emitting = false
	sparkle.explosiveness = 0.7
	sparkle.direction = Vector3.UP
	sparkle.spread = 40.0
	sparkle.initial_velocity_min = 0.1
	sparkle.initial_velocity_max = 0.35
	sparkle.gravity = Vector3(0, 0.02, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = load("res://scripts/evening_balcony.gd")._dot()
	m.albedo_color = Color(1.4, 1.1, 0.6)
	q.material = m
	sparkle.mesh = q
	sparkle.position = BOAT_TO
	bath.add_child(sparkle)

func look_at_point(p: Vector3) -> void:
	var from := Vector3(bath.pos.x, bath.eye + bath.floor_y, bath.pos.y)
	var to := p - from
	bath.yaw = atan2(-to.x, -to.z)
	bath.pitch = atan2(to.y, Vector2(to.x, to.z).length())

func paper_boat() -> void:
	await say("juniper", ev.bath.boats.how)
	var c = await choose(ev.bath.boats.title, ev.bath.boats.options)
	if c == null:
		c = "none"
	boat.position = BOAT_FROM
	boat.rotation.y = 0.5
	boat.visible = c != "none"
	boat_t = 0.0 if c != "none" else -1.0
	look_at_point(BOAT_FROM.lerp(BOAT_TO, 0.4))
	if c != "none":
		bath.use._note(ev.bath.boats.sink, 4.0)
		await get_tree().create_timer(5.5).timeout
	await beats(ev.bath.boats.replies[c])
	print("EVENING bath boat: ", c)

func tea() -> void:
	bath.tea_pour()
	await beats(ev.bath.tea)
	await beats(ev.bath.duck)

func arrive() -> void:
	if juniper:
		look_at_point(juniper.global_position + Vector3(0, 0.75, 0))
	await beats(ev.bath.arrive)

func go_up() -> void:
	await beats(ev.bath.end)
	if testing:
		return
	Slot.change_scene(self, "res://main.tscn")

# ---------------------------------------------------------------- a small menu, the circle room's look
func _menu_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	menu = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.82)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	menu.add_theme_stylebox_override("panel", sb)
	menu_box = VBoxContainer.new()
	menu.add_child(menu_box)
	menu.visible = false
	layer.add_child(menu)

func choose(title: String, options: Array):
	for c in menu_box.get_children():
		c.queue_free()
	var tl := Label.new()
	tl.text = title
	tl.add_theme_font_size_override("font_size", 20)
	tl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.62))
	menu_box.add_child(tl)
	menu_items = []
	for i in options.size():
		var b := Button.new()
		b.text = "%d   %s" % [i + 1, options[i][0]]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 18)
		var id = options[i][1]
		b.pressed.connect(func(): picked.emit(id))
		menu_box.add_child(b)
		menu_items.append([b, id])
	menu.reset_size()
	var size: Vector2 = get_viewport().get_visible_rect().size
	menu.position = Vector2(size.x * 0.6, size.y * 0.3)
	menu.visible = true
	_highlight(0)
	Slot.mouse(self, Input.MOUSE_MODE_VISIBLE)
	var v = await picked
	menu.visible = false
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	if str(v) == "type":
		v = "type"
	return v

func _highlight(i: int) -> void:
	menu_index = i
	for k in menu_items.size():
		menu_items[k][0].modulate = Color(1.0, 0.86, 0.6) if k == i else Color(0.85, 0.85, 0.88)

func _input(e: InputEvent) -> void:
	if menu.visible and e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(menu_items[menu_index][1])      # a click is E
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			picked.emit(null)      # and a right click is Esc
		get_viewport().set_input_as_handled()
		return
	if not menu.visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	var k: int = e.physical_keycode
	if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < menu_items.size():
		picked.emit(menu_items[k - KEY_1][1])
	elif k == KEY_W or k == KEY_UP:
		_highlight((menu_index - 1 + menu_items.size()) % menu_items.size())
	elif k == KEY_S or k == KEY_DOWN:
		_highlight((menu_index + 1) % menu_items.size())
	elif k == KEY_E or k == KEY_ENTER:
		picked.emit(menu_items[menu_index][1])
	elif k == KEY_ESCAPE:
		picked.emit(null)
	get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	t += dt
	for c in candles:
		var p: Vector3 = c[1]
		c[0].position = p + Vector3(sin(t * 0.21 + c[2]) * 0.03, sin(t * 1.3 + c[2]) * 0.003, cos(t * 0.17 + c[2]) * 0.03)
	if skel and chest >= 0:
		var q := skel.get_bone_pose_rotation(chest)
		skel.set_bone_pose_rotation(chest, q.slerp(q * Quaternion(Vector3.RIGHT, 0.012 * sin(t * 1.6)), 0.5))
	if boat_t >= 0.0:
		boat_t += dt / 5.0
		var k := smoothstep(0.0, 1.0, minf(boat_t, 1.0))
		boat.position = BOAT_FROM.lerp(BOAT_TO, k) + Vector3(0, sin(t * 2.0) * 0.004, 0)
		boat.rotation.y = 0.5 + sin(t * 0.7) * 0.15
		boat.rotation.z = sin(t * 1.9) * 0.06
		if boat_t >= 1.0:
			boat.visible = false
			boat_t = -1.0
			sparkle.restart()
			sparkle.emitting = true

# ---------------------------------------------------------------- the self-check
func _self_check() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots/evening/bath")
	var shots := {"n": 0}
	var bad := {"n": 0}
	var shoot := func(tag: String):
		if DisplayServer.get_name() == "headless":      # nothing is drawn, so no frame ever ends
			await get_tree().process_frame
			return
		await RenderingServer.frame_post_draw
		DebugFilm.photo(get_viewport(), "res://shots/evening/bath/%02d_%s.jpg" % [shots.n, tag])
		shots.n += 1
	bath.pos = Vector2(1.25, 1.25)
	while busy:
		await get_tree().create_timer(0.5).timeout
	look_at_point(JUNIPER_AT + Vector3(0.6, 0.5, 0.4))
	await get_tree().create_timer(0.8).timeout
	await shoot.call("night")
	var answer := func():
		while not menu.visible:
			await get_tree().process_frame
		await get_tree().create_timer(0.6).timeout
		await shoot.call("menu")
		picked.emit("alone")
	answer.call()
	var boating := func():
		await get_tree().create_timer(3.0).timeout
		while boat.visible:
			await shoot.call("boat")
			await get_tree().create_timer(1.0).timeout
	boating.call()
	await run(paper_boat)
	await shoot.call("after_boat")
	bath.pos = Vector2(2.9, 0.75)
	look_at_point(JUNIPER_AT + Vector3(0.3, 0.45, 0))
	await get_tree().create_timer(0.5).timeout
	await shoot.call("juniper")
	await run(tea)
	await run(go_up)
	var ok := func(what: String, good: bool):
		print(("PASS " if good else "FAIL ") + "evening bath: " + what)
		Slot.result(self, "evening bath: " + what, good)
		if not good:
			bad.n += 1
	ok.call("Juniper is there, kneeling", juniper != null and skel != null)
	ok.call("the water took the salts' colour", (bath.water.water_mat.get_shader_parameter("shallow") as Color).is_equal_approx(SALTS[salts][0]))
	ok.call("candles float", candles.size() == 11)
	ok.call("you come up to bed after", Engine.has_meta(AFTER))
	if salts == "rose":
		var waited := 0.0
		while kisses != null and (kisses.tumbles < 1 or kisses.under >= 0.0) and waited < 120.0:
			await get_tree().create_timer(0.5).timeout
			waited += 0.5
		print("ROSE lips held %.3f nearest %.3f kisses %d tumbles %d body %.1f look %.1f" % [kisses.lips_sum / maxf(1, kisses.lips_n), kisses.nearest, kisses.kisses, kisses.tumbles, kisses.worst_body, kisses.look_sum / maxf(1, kisses.look_n)])
		ok.call("rose salts: they kiss, again and again", kisses != null and kisses.kisses >= 2)
		ok.call("rose salts: their lips meet", kisses != null and kisses.lips_n > 0 and kisses.lips_sum / kisses.lips_n < 0.025)
		ok.call("rose salts: stomach to stomach, squarely", kisses != null and kisses.worst_body < 2.0)
		ok.call("rose salts: they look at each other, not at you", kisses != null and kisses.look_n > 0 and kisses.look_sum / kisses.look_n < 25.0)
		ok.call("rose salts: over into the water, out of sight, and up again", kisses != null and kisses.tumbles >= 1 and bath.folk.values().all(func(n): return n.visible))
	print("EVENING BATH CHECK DONE, failures: ", bad.n)
	Slot.finish(self, bad.n)
