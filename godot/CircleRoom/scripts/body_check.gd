extends Node3D
## The body motion check (scripts/body_motion.gd, npc_idle.gd): one figure on an empty floor walks a bent route, stops, turns, notices
## you, looks you in the eye, blinks and speaks. Measured on the finished skeleton, as it would be drawn.
##   godot --headless --path . res://scenes/body_check.tscn                         PASS / FAIL lines, then BODY
##   ... -- --who=Elenwe                                                            a figure from model/ or model/folk/
##   xvfb-run godot --path . --fixed-fps 30 --write-movie x.avi res://scenes/body_check.tscn -- --film[=close|feet|arms] --who=park
const Creature := preload("res://scripts/creature.gd")
const Residents := preload("res://scripts/residents.gd")
const POSES := "res://data/circle_poses.json"
var fig: Node3D
var idle
var cam: Camera3D
var bad := 0
var ran := 0
var film := ""
var who := "ambrose"

class Nobody extends Node:
	func route(_a: Vector3, _b: Vector3) -> Array:
		return []

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	bad += 0 if good else 1
	ran += 1

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="):
			who = a.substr(6)
		if a.begins_with("--film"):
			film = a.get_slice("=", 1) if a.contains("=") else "walk"
	seed(7)
	_stage()
	if Creature.KINDS.has(who):
		_creature()
		return
	_figure()
	await get_tree().process_frame
	if film != "":
		await _film()
	else:
		await _checks()
	print("BODY %s: %s" % [who, "%d of %d passed" % [ran - bad, ran]])
	get_tree().quit(1 if bad > 0 or (film == "" and ran < 15) else 0)

# Pip or Bartleby (creature.gd): bones in the mesh, and what it does with them
func _creature() -> void:
	var it: Node3D = load("res://model/folk/%s.glb" % who).instantiate()
	add_child(it)
	ok("it has no bones of its own, so it is given some", Creature.has(who, it))
	var c = Creature.new()
	it.add_child(c)
	c.start(who, it)
	c.set_process(false)
	var mi: MeshInstance3D = it.find_children("*", "MeshInstance3D", true, false)[0]
	var a := mi.mesh.surface_get_arrays(0)
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var off := 0
	for i in range(0, w.size(), 4):
		if absf(w[i] + w[i + 1] + w[i + 2] + w[i + 3] - 1.0) > 0.01:
			off += 1
	ok("every point of its skin belongs wholly to its bones", w.size() > 0 and off == 0, off)
	var far := Vector3(0, 0, 60)
	var chest := [9.0, 0.0]
	for i in 400:
		c.step(0.05, far)
		var s: float = c.skel.get_bone_pose_scale(c.b.ribs).x
		chest = [minf(chest[0], s), maxf(chest[1], s)]
	ok("it breathes", chest[1] - chest[0] > 0.01, chest)
	ok("left alone it dozes", c.awake < 0.05 and c.head.y < -0.05, [c.awake, c.head.y])
	var jump := 0.0
	for side in [-1.0, 1.0]:
		c.minding = true
		c.hold = 99.0
		var was: Vector2 = c.head
		for i in 200:
			c.step(1.0 / 60.0, Vector3(side * 1.2, 0.9, 1.2))
			jump = maxf(jump, (c.head as Vector2).distance_to(was))
			was = c.head
		ok("it wakes and looks at you on its %s" % ("right" if side < 0.0 else "left"), absf(c.head.x - side * PI / 4.0) < 0.12 and c.awake > 0.9, c.head)
	ok("its head turns fast and never jumps", jump > 0.02 and jump < 0.3, jump)
	print("BODY %s: %d of %d passed" % [who, ran - bad, ran])
	get_tree().quit(1 if bad > 0 or ran < 7 else 0)

func _stage() -> void:
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.6, 40)
	cam.fov = 40
	add_child(cam)
	cam.current = true
	if film == "":
		return
	var fl := MeshInstance3D.new()
	fl.mesh = PlaneMesh.new()
	fl.mesh.size = Vector2(14, 14)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec2 c=floor(w.xz*4.0); ALBEDO=mix(vec3(0.34,0.3,0.26),vec3(0.46,0.41,0.35),mod(c.x+c.y,2.0)); }"
	fl.material_override = m
	add_child(fl)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.57, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	add_child(env)

func _figure() -> void:
	var path := "res://model/folk/%s.glb" % who
	if not ResourceLoader.exists(path):
		path = "res://model/%s.glb" % who
	fig = load(path).instantiate()
	if path.contains("folk/"):
		Residents.lower_arms(fig)
	else:
		var sk: Skeleton3D = fig.find_children("*", "Skeleton3D", true, false)[0]
		var bones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POSES))[who.to_lower()].bones
		for n in bones:
			var q: Array = bones[n]
			if sk.find_bone(n) >= 0:
				sk.set_bone_pose_rotation(sk.find_bone(n), Quaternion(q[0], q[1], q[2], q[3]).normalized())
	Residents.light_up(fig)
	add_child(fig)
	idle = load("res://scripts/npc_idle.gd").new()
	fig.add_child(idle)
	idle.every_frame = true
	idle.wander = 1.0
	idle.wait = 1e9
	idle.host = Nobody.new()
	add_child(idle.host)

func at(bone: String) -> Vector3:
	var sk: Skeleton3D = idle.skel
	return sk.global_transform * sk.get_bone_global_pose(idle.body.b[bone]).origin

func dir(bone: String) -> Vector3:      # which way a head bone faces: -Z in the standing pose
	var sk: Skeleton3D = idle.skel
	var b = idle.body
	var q: Basis = sk.global_basis.orthonormalized() * sk.get_bone_global_pose(b.b[bone]).basis.orthonormalized() * (b.g[bone] as Transform3D).basis.orthonormalized().inverse()
	return q * b.fwd_s

func walk_to(points: Array) -> void:
	idle.queue = points.duplicate()
	idle.walking = true

func run(secs: float, each: Callable) -> void:
	var s := 0.0
	while s < secs:
		await get_tree().process_frame
		var dt := 1.0 / 60.0
		s += dt
		each.call(dt)

func _checks() -> void:
	Engine.max_fps = 0
	idle.set_process(false)                 # stepped by hand, sixty times a second whatever the machine does
	var b = idle.body
	ok("has legs, eyes and a face to move", b.legs and b.b.has("eye_L") and not b.faces.is_empty(), [b.legs, b.faces.size()])
	var m := {"slide": 0.0, "under": 0.0, "over": 0.0, "jump": 0.0, "acc": 0.0, "high": 0.0, "hips": [9.0, -9.0], "knee": 0.0, "was": {}, "v": 0.0, "wasb": {}}
	var watch := func(dt: float):
		idle._process(dt)
		for s in ["L", "R"]:
			var f: Dictionary = b.feet[s]
			var ball := at("toe_" + s)
			var rest_y: float = (b.g["toe_" + s].origin as Vector3).dot(b.up_s) * b.unit
			if f.s < 0.0 and m.was.has(s) and m.was[s][1] and f.roll >= 0.0:
				m.slide = maxf(m.slide, Vector2(ball.x - m.was[s][0].x, ball.z - m.was[s][0].z).length())
			m.was[s] = [ball, f.s < 0.0 and f.roll >= 0.0]
			m.under = minf(m.under, ball.y - rest_y)
			if f.s < 0.0 and f.roll >= 0.0:      # a heel strike has the toes up
				m.over = maxf(m.over, ball.y - rest_y)
			m.high = maxf(m.high, ball.y - rest_y)
		for k in ["head", "hips", "hand_L", "hand_R", "shin_L", "shin_R"]:
			var p := at(k)
			if m.wasb.has(k):
				var fast: float = p.distance_to(m.wasb[k]) / dt
				if fast > m.jump:
					m.jump = fast
					m.jumper = [k, b.phase, idle.v, b.walk, b.hip_drop, b.feet.L.s, b.feet.R.s]
			m.wasb[k] = p
		m.acc = maxf(m.acc, absf(idle.v - m.v) / dt)
		m.v = idle.v
		if idle.v > 0.7:
			m.hips[0] = minf(m.hips[0], at("hips").y)
			m.hips[1] = maxf(m.hips[1], at("hips").y)
	for i in 120:
		watch.call(1.0 / 60.0)
	var before: int = b.steps
	walk_to([Vector3(0, 0, -2), Vector3(1.5, 0, -3), Vector3(1.5, 0, -6)])
	var n := 0
	while (idle.walking or idle.v > 0.0) and n < 1500:
		n += 1
		watch.call(1.0 / 60.0)
	ok("walks the route and arrives", fig.position.distance_to(Vector3(1.5, 0, -6)) < 0.05, [fig.position, n / 60.0])
	var took: int = b.steps - before
	ok("takes a sensible number of steps for 6.8 m", took >= 9 and took <= 18, took)
	ok("a foot on the ground does not slide (mm in a frame)", m.slide * 1000.0 < 1.5, m.slide * 1000.0)
	ok("feet neither sink nor hover (mm)", m.under > -0.012 and m.over < 0.02, [m.under * 1000.0, m.over * 1000.0])
	ok("feet lift to clear the floor (mm)", m.high > 0.03, m.high * 1000.0)
	ok("the hips rise and fall with the walk (mm)", m.hips[1] - m.hips[0] > 0.012 and m.hips[1] - m.hips[0] < 0.07, (m.hips[1] - m.hips[0]) * 1000.0)
	ok("gathers speed and slows, never snaps", m.acc < 3.5, m.acc)
	ok("nothing jumps (fastest joint, m/s)", m.jump < 4.5, [m.jump, m.get("jumper")])
	for i in 90:
		watch.call(1.0 / 60.0)
	var apart := 0.0
	for s in ["L", "R"]:
		apart = maxf(apart, Vector2(b.feet[s].at.x - b._home(s).x, b.feet[s].at.z - b._home(s).z).length())
	ok("comes to rest with both feet under it (mm off)", apart < 0.06, apart * 1000.0)
	# a turn on the spot is stepped round
	m.slide = 0.0
	m.jump = 0.0
	before = b.steps
	idle.base_yaw += 2.2
	for i in 150:
		watch.call(1.0 / 60.0)
	ok("turns on the spot by stepping", b.steps - before >= 3 and absf(wrapf(idle.base_yaw - fig.rotation.y, -PI, PI)) < 0.05, b.steps - before)
	ok("and its standing foot holds", m.slide * 1000.0 < 1.5 and m.jump < 4.5, [m.slide * 1000.0, m.jump])
	# you come near, off to one side
	var f := -fig.global_basis.z
	cam.global_position = fig.global_position + f * 2.2 + fig.global_basis.x * 1.1 + Vector3(0, 1.62, 0)
	var met := 0
	var away := 0
	var shut := 0
	var wide := 0.0
	var was_shut := false
	for i in 1500:
		watch.call(1.0 / 60.0)
		if i > 150:
			var eye: Vector3 = (at("eye_L") + at("eye_R")) * 0.5
			var look: Vector3 = dir("eye_L")
			var off := rad_to_deg(look.angle_to((cam.global_position - eye).normalized()))
			if off < 6.0:
				met += 1
			elif off > 9.0:
				away += 1
			wide = maxf(wide, rad_to_deg(dir("head").angle_to(dir("eye_L"))))
		var s_: bool = b.shut > 0.8
		if s_ and not was_shut:
			shut += 1
		was_shut = s_
	ok("meets your eye most of the time, and looks away too (share of frames)", met > 600 and away > 60, [met / 1350.0, away / 1350.0])
	ok("blinks about as often as people do (in 25 s)", shut >= 4 and shut <= 20, shut)
	ok("the eyes move in the head, and not too far (degrees)", wide > 3.0 and wide < 16.0, wide)
	idle.speak("Oh, you are up early. The kettle has only just boiled.")
	var open := 0.0
	var shapes := {}
	for i in 240:
		watch.call(1.0 / 60.0)
		for s in b.mouth:
			if b.mouth[s] > 0.25:
				shapes[s] = true
			open = maxf(open, b.mouth[s])
	ok("its mouth takes the shapes of the words, then shuts", shapes.size() >= 4 and open > 0.4 and b.mouth.a < 0.02, [shapes.keys(), open])
	var t0 := Time.get_ticks_usec()
	for i in 300:
		idle._process(1.0 / 60.0)
	print("NOTE each figure costs %.3f ms a frame" % ((Time.get_ticks_usec() - t0) / 300000.0))

func _film() -> void:
	if film in ["walk", "feet"]:
		walk_to([Vector3(0, 0, -2), Vector3(1.2, 0, -2.8), Vector3(1.2, 0, -5)])
		var low := film == "feet"
		await run(0.1, func(_d): pass)
		for i in 210:
			cam.fov = 30 if low else 38
			cam.global_position = fig.global_position + (Vector3(2.0, 0.35, -0.3) if low else Vector3(3.3, 1.2, -1.2))
			cam.look_at(fig.global_position + Vector3(0, 0.2 if low else 0.85, 0))
			await get_tree().process_frame
		return
	var head := at("head")
	cam.fov = 24 if film == "close" else 36
	cam.global_position = head + (Vector3(0.35, 0.08, -1.35) if film == "close" else Vector3(0.9, -0.1, -2.6))
	cam.look_at(head + Vector3(0, 0.04 if film == "close" else -0.55, 0))
	if film == "arms":
		for g in ["clasp", "cuff", "belt", "talk_both"]:
			if g == "talk_both":
				idle.speak("Well, I did say to leave it on the shelf by the window, did I not?")
			else:
				idle.body.take(g)
			for i in 40:
				idle._next_gesture = 99.0
				idle.body.gest_left = 9.0
				await get_tree().process_frame
		return
	for i in 240:
		if i == 90:
			idle.speak("Oh, you are up early. The kettle has only just boiled.")
		await get_tree().process_frame
