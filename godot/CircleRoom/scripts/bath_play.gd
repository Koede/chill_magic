extends Node
## The bath's smaller doings, from web/bathhouse/lb-scene.js: the one playful extra offered while a scrub is playing
## (blow the foam off your nose, splash her), washing your hands and face at the basin, talking, the duck and the shell.
## Hands, water, foam, faces and laughter; everyone stays dressed and the view stays where the wash has it.

# when each offer shows, in seconds from the press that started that part of the wash: [from, to]. The recording's hair
# part begins 6.57 s into the first press and its rinse 12.87 s into the second (read off data/bath_take.json);
# the plain wash (Maren) begins them at about 7.3 and 7.5 s.
const OFFERS := [
	{"id": "hair", "step": 0, "label": "blow the foam off your nose", "take": [8.57, 11.97], "plain": [9.3, 12.4]},
	{"id": "rinse", "step": 1, "label": "splash her, gently", "take": [17.47, 18.87], "plain": [11.5, 14.5]},
]
const DUCK_FROM := Vector3(4.59, 0.59, 4.69)
const DUCK_TO := Vector3(4.10, -0.08, 4.20)
const BASIN_AT := Vector2(0.95, 2.85)

var b
var wash_prompt: Callable
var offer = null           # the one showing now
var played := {}           # id -> true once pressed in this wash
var step_seen := -1
var clock := 0.0           # since the current press began
var talk_count := {}
var face := {}             # who -> {shape, left}
var duck := []             # [mesh, offset from the duck's middle]
var duck_in := false
var duck_t := 0.0
var basin_busy := false
var veil: ColorRect
var lines_said: Array = []

func setup(bath) -> void:
	b = bath
	wash_prompt = b.use.prompt
	b.use.prompt = _prompt
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	veil = ColorRect.new()
	veil.color = Color(0, 0, 0, 0)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(veil)
	for mi: MeshInstance3D in b.room_node.find_children("*", "MeshInstance3D", true, false):
		var at: Vector3 = mi.global_transform * mi.get_aabb().get_center()
		if at.distance_to(DUCK_FROM) < 0.16 and mi.get_aabb().get_longest_axis_size() < 0.25:
			duck.append([mi, mi.global_transform])
	for it in b.use.items:
		if it.has("who"):
			var who: String = it.who
			it.fn = func(): chat(who)
		elif it.label == "put the duck in the water":
			it.fn = float_duck
		elif it.label == "hold the shell to your ear":
			it.fn = hold_shell
		elif it.label == "wash your hands and face at the basin":
			it.fn = basin
			var was: Callable = it.enabled
			it.enabled = func(): return was.call() and not basin_busy and not b.wash.on

# ---------------------------------------------------------------- lines
func say(who: String, key: String, index := -1) -> void:
	var table: Dictionary = b.wash.lines.get("elenwe" if who == "elenwe" else b.second_name, {})
	var list: Array = table.get(key, [])
	if list.is_empty() or not b.folk.has(who):
		return
	var t: String = list[(index if index >= 0 else randi()) % list.size()]
	for cue in ["[soft laugh]", "[laughs]", "[laugh]", "[giggles]", "[giggle]", "[sighs]", "[sigh]", "[gasps]", "[hums]", "[brightens]", "[coughs]"]:
		t = t.replace(cue, "")
	var name_: String = "Elenwë" if who == "elenwe" else b.second_name.capitalize()
	b.use._note("%s: %s" % [name_, t.replace("  ", " ").strip_edges()], 6.0)
	lines_said.append([who, key])
	if b.actors != null:
		b.actors.talk(who)

func chat(who: String) -> void:
	say(who, "chat", talk_count.get(who, 0))
	talk_count[who] = talk_count.get(who, 0) + 1

func _show_face(who: String, shape: String, secs: float) -> void:
	if b.folk.has(who):
		face[who] = {"shape": shape, "left": secs}

func _flash(depth: float, hold: float) -> void:
	var tw := create_tween()
	tw.tween_property(veil, "color:a", depth, 0.12)
	tw.tween_interval(hold)
	tw.tween_property(veil, "color:a", 0.0, 0.25)

# a puff of bubbles from a point, blown a way
func puff(from: Vector3, dir: Vector3, amount: int) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir.normalized()
	pm.spread = 25.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.5
	pm.damping_min = 0.2
	pm.damping_max = 0.4
	pm.gravity = Vector3(0, 0.04, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.4
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = b.water._bubble_mesh(0.016)
	p.amount = amount
	p.lifetime = 2.2
	p.one_shot = true
	p.explosiveness = 0.85
	b.add_child(p)
	p.global_position = from
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)
	return p

# ---------------------------------------------------------------- the playful extras
func _since_press() -> float:
	if b.wash is BathTake:
		return b.wash.t if b.wash.playing else -1.0
	return clock

func _prompt():
	if offer != null:
		return [offer.label, use_offer]
	return wash_prompt.call() if wash_prompt.is_valid() else null

func _find_offer():
	if not b.wash.on or not b.wash.busy or b.wash.step < 0:
		return null
	if b.wash is BathTake and b.wash.take_name == "finish":
		return null
	var t := _since_press()
	var kind := "take" if b.wash is BathTake else "plain"
	for o in OFFERS:
		if o.step == b.wash.step and not played.get(o.id, false) and t >= o[kind][0] and t <= o[kind][1]:
			return o
	return null

func use_offer() -> void:
	if offer == null:
		return
	var id: String = offer.id
	offer = null
	played[id] = true
	var at_step: int = b.wash.step
	var still := func(): return b.wash.on and b.wash.step == at_step
	if id == "hair":
		var cam: Camera3D = b.cam
		var from := cam.global_position + cam.global_basis * Vector3(0, -0.02, -0.25)
		puff(from, cam.global_basis * Vector3(0.55, 0.35, -0.1), 14)
		b.sound.pop()
		_show_face("elenwe", "Fcl_EYE_Surprised", 0.5)
		await get_tree().create_timer(0.4).timeout
		if still.call():
			say("elenwe", "playHair")
			_show_face("elenwe", "Fcl_MTH_Fun", 3.0)
		await get_tree().create_timer(2.0).timeout
		if still.call():
			say("second", "playHair")
			_show_face("second", "Fcl_MTH_Fun", 2.0)
	else:
		# you flick water at her; she gasps, laughs and flicks some back (the web's spots: x to your left, z ahead)
		b.splash(3.82, 1.66)
		_show_face("elenwe", "Fcl_EYE_Surprised", 0.5)
		await get_tree().create_timer(0.3).timeout
		if still.call():
			say("elenwe", "playRinse")
		await get_tree().create_timer(0.8).timeout
		if still.call():
			b.splash(3.30, 1.90)
			puff(Vector3(3.30, 0.25, 1.90), Vector3.UP, 8)
			_flash(0.12, 0.2)
			_show_face("elenwe", "Fcl_MTH_Fun", 3.0)
		await get_tree().create_timer(1.5).timeout
		if still.call():
			say("second", "playRinse")
			_show_face("second", "Fcl_MTH_Fun", 2.0)

# ---------------------------------------------------------------- hands and face at the basin
func basin() -> void:
	if basin_busy or b.wash.on or b.use.locked:
		return
	basin_busy = true
	b.use.locked = true
	var tw := create_tween().set_parallel()
	tw.tween_property(b, "pos", BASIN_AT, 0.8)
	tw.tween_property(b, "yaw", b.yaw + angle_difference(b.yaw, PI / 2.0), 0.8)
	tw.tween_property(b, "pitch", -0.75, 0.8)
	if b.folk.has("second") and b.actors != null:
		b.actors.go("second", "basin")
	await get_tree().create_timer(0.3).timeout
	say("elenwe", "basin")
	await get_tree().create_timer(0.2).timeout
	b.use.sinks_on[0] = true
	await get_tree().create_timer(2.3).timeout
	# the cupped water goes up to your face
	b.sound.splash(Vector3(0.36, 1.0, 2.85))
	_flash(0.35, 0.3)
	await get_tree().create_timer(0.6).timeout
	say("second", "basin")
	await get_tree().create_timer(0.2).timeout
	b.use.sinks_on[0] = false
	await get_tree().create_timer(2.4).timeout
	b.use.locked = false
	basin_busy = false
	if b.folk.has("second") and b.actors != null and not b.wash.on:
		b.actors.go("second", "idle")

# ---------------------------------------------------------------- the duck and the shell
func float_duck() -> void:
	if duck_in:
		return
	duck_in = true
	b.use.duck_in = true
	var tw := create_tween().set_parallel()
	for part in duck:
		var to: Transform3D = part[1]
		to.origin += DUCK_TO - DUCK_FROM
		tw.tween_property(part[0], "global_transform", to, 0.7).set_trans(Tween.TRANS_SINE)
	await tw.finished
	b.splash(DUCK_TO.x, DUCK_TO.z)
	say_plain("Elenwë: That is the Headmaster's. We do not speak of it.")
	await get_tree().create_timer(4.0).timeout
	b.use._note("The duck floats. It has clearly done this before.")

func say_plain(t: String) -> void:
	b.use._note(t, 5.0)
	if b.actors != null:
		b.actors.talk("elenwe")

func hold_shell() -> void:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://audio/sea_surf_distant.ogg")
	s.loop = false
	p.stream = s
	p.volume_db = -6.0
	add_child(p)
	p.play()
	b.use._note("The sea, or the plumbing. Both are older than you.")
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(p, "volume_db", -50.0, 2.0)
	tw.tween_callback(p.queue_free)

func _process(dt: float) -> void:
	if b == null:
		return
	var step: int = b.wash.step if b.wash.on else -1
	if step != step_seen:
		step_seen = step
		clock = 0.0
		if step < 0:
			played = {}
	clock += dt
	offer = _find_offer()
	for who in face.keys():
		var f: Dictionary = face[who]
		f.left -= dt
		if b.actors != null:
			b.actors._shape(b.actors.folk_ids[who], f.shape, 1.0 if f.left > 0.0 else 0.0)
		if f.left <= 0.0:
			face.erase(who)
	if duck_in:
		duck_t += dt
		if duck_t > 1.0:
			for part in duck:
				var at: Transform3D = part[1]
				at.origin += DUCK_TO - DUCK_FROM + Vector3(0, 0.012 * sin(duck_t * 2.1), 0)
				part[0].global_transform = at
