extends Node3D
const LightLook := preload("res://scripts/light_look.gd")
const Cloth := preload("res://scripts/bath_cloth.gd")   # by path: a new class name is unknown until the project is imported again
## The Lantern Bath (web/bathhouse) in Godot: model, lights, glows and the same floor and walls the web room uses.
## Walk with W A S D, look with the mouse, Esc opens the settings, Backspace goes back to the circle room.

const EYE := 1.62
const BODY := 0.28
const LAMP := 1.0
const EXPOSURE := 0.85       # times the web bath's own exposure
const AMBIENT := 1.45        # stands in for the web room's sky-and-floor light, which Godot has no lamp for
# soft warm light where the corners went black: [where, strength, reach] by the settee and poufs, the basins and the hatch
const FILLS := [[Vector3(3.2, 1.7, 5.7), 0.32, 3.0], [Vector3(5.2, 1.6, 5.6), 0.2, 2.6], [Vector3(1.25, 1.9, 3.5), 0.22, 2.8], [Vector3(1.5, 1.7, 0.9), 0.3, 2.8]]

var data: Dictionary
var yaw := 0.0
var pitch := 0.0
var pos := Vector2()
var floor_y := 0.0
var cam: Camera3D
var eye := EYE
var use: BathUse
var wash: BathWash
var water: BathWater
var sound: BathSound
var body: BathBody
var mirror: BathMirror
var play            # scripts/bath_play.gd: the splash offers, the basin, talk, the duck and the shell
var room_node: Node3D

func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://model/LanternBath.json"))
	var room: Node3D = load("res://model/LanternBath.glb").instantiate()
	add_child(room)
	room_node = room
	load("res://scripts/dark_lamps.gd").watch(self)
	for n in data.hidden:
		var h := room.find_child(n, true, false)
		if h:
			h.visible = false
	_environment()
	_lights()
	_glows()
	_rules_sign()
	_hide_stray_figures(room)
	Cloth.dress_room(room)      # terry towels and the settee throw
	Cloth.soften_furniture(room)      # the settee, vanity and caddies lose their knife edges
	_people()
	water = BathWater.new()
	add_child(water)
	water.setup(room_node)
	sound = BathSound.new()
	add_child(sound)
	sound.setup(self)
	if folk.has("second") and second_name == "wynn":
		water.attach_wynn(folk["second"], 1.72)
		folk["second"].add_child(load("res://scripts/wynn_ghost.gd").new(self, folk["second"]))      # by path: a new class name is unknown until the project is imported again
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 80
	add_child(cam)
	Settings.home_view(cam, 68.0)
	cam.current = true
	water.use_rafts(self)
	water.use_hair_pour(cam)
	use = BathUse.new()
	add_child(use)
	use.setup(self)
	use.add_person("elenwe", "Elenwë", func(): use._note("Elenwë: The lanterns have been lit an hour. I was beginning to think you preferred being dusty."))
	if folk.has("second"):
		use.add_person("second", "Wynn" if second_name == "wynn" else "Maren", func(): use._note("..."))
	body = BathBody.new()
	add_child(body)
	body.setup(self)
	mirror = BathMirror.new()
	add_child(mirror)
	mirror.setup(self)
	if Slot.has(self, "--bath-test"):
		add_child(load("res://scripts/bath_body_check.gd").new())
	if Slot.has(self, "--viewshots"):
		add_child(load("res://scripts/view_shots.gd").new())      # a picture from your own eyes (dev tool)
	if Slot.has(self, "--fpslog"):
		add_child(load("res://scripts/perf_log.gd").new())        # frame rate at the way in (dev tool)
	pos = Vector2(data.spawn[0], data.spawn[2])
	yaw = data.yaw
	actors = preload("res://scripts/bath_folk.gd").new()
	add_child(actors)
	actors.setup_bath(self)
	reach = preload("res://scripts/bath_reach.gd").new()
	add_child(reach)
	reach.setup(self)
	wash = BathTake.new() if BathTake.available(self) else BathWash.new()
	add_child(wash)
	wash.setup(self)
	pipe_ritual = load("res://scripts/pipe_ritual.gd").new()
	add_child(pipe_ritual)
	pipe_ritual.setup(self)
	use.add_item([1.0, 0.4, 0.6, 3.2, 0.55, 6.71], "sit down to the herb tray", pipe_ritual.start, 2.4,
		func(): return use.seat == null and not wash.on and not pipe_ritual.active)
	play = load("res://scripts/bath_play.gd").new()
	add_child(play)
	play.setup(self)
	add_child(load("res://scripts/mesh_fix.gd").new()); get_child(-1).setup(self, "bath")      # rounded edges, window, candles, stove, reflections
	if Slot.has(self, "--bathplaytest"):
		add_child(load("res://scripts/bath_play_check.gd").new())
	if Slot.has(self, "--pipetest"):
		add_child(load("res://scripts/pipe_check.gd").new())
	Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	add_child(load("res://scripts/extras.gd").new())   # saving, sound, controller, settings
	load("res://scripts/style.gd").dress_other(self, "bath")      # its building style's lamp tint, sound bed and echo (FWI-325)
	for flag in ["--bathfuzztest", "--bathbonestest", "--dresstest", "--triptest"]:
		if Slot.has(self, flag):
			add_child(load("res://scripts/extra_check.gd").new())
			break
	if Slot.has(self, "--featuretest"):
		add_child(load("res://scripts/feature_check.gd").new())
	if Slot.has(self, "--bathcliptest"):
		add_child(load("res://scripts/bath_check.gd").new())
	if Slot.has(self, "--bathtourtest"):
		add_child(load("res://scripts/tour_check.gd").new())
	if Slot.has(self, "--bathtest"):
		add_child(load("res://scripts/bath_check.gd").new())
	if Slot.has(self, "--spintest"):
		add_child(load("res://scripts/spin_check.gd").new())
	# bath night, chosen as an evening ritual in the circle room (scripts/evening.gd)
	if Slot.has(self, "--eveningbathtest") and not Engine.has_meta("evening_bath"):
		Engine.set_meta("evening_bath", {"salts": "rose"})
	var filming := false
	for a in Slot.args(self):
		filming = filming or a.begins_with("--kissfilm=")
	if filming and not Engine.has_meta("evening_bath"):      # scripts/kiss_film.gd: pictures of the rose-salts kiss
		Engine.set_meta("evening_bath", {"salts": "rose"})
	if Engine.has_meta("evening_bath"):
		var night: Node = load("res://scripts/evening_bath.gd").new()
		night.name = "EveningBath"
		add_child.call_deferred(night)
		if filming:
			var film: Node = load("res://scripts/kiss_film.gd").new()
			film.name = "KissFilm"
			add_child.call_deferred(film)

# --- the people. Spots are LB.spots in web/bathhouse/lb-shell.js (same room coordinates). Idle only for now: no walking, poses or talk yet.
const FACE_FLIP := 0.0  # set to PI if the models turn out to face away from their yaw
var folk := {}
var juniper_fig: Node3D
var actors
var reach         # scripts/bath_reach.gd: the attendants' arm reaches in the plain wash
var pipe_ritual

# A fresh export holds the web page's own figures, frozen: two attendants (with a swimsuit shell that does not survive
# the export) and your own headless body. slim_glb.py --drop-figures takes them out of the model (row 69); this still
# hides them wherever they are left, as in a copy not imported again since, or an export that was not slimmed.
func _hide_stray_figures(room: Node3D) -> void:
	for c in room.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			var n := m.resource_name
			if not (n.begins_with("F00_") or n.begins_with("M00_")):
				continue
			var chain: Array = [mi]
			while chain[0].get_parent() != room:
				chain.push_front(chain[0].get_parent())
			# chain runs from the room's child down to the mesh; groups are named n<number>
			var first := 0
			while first < chain.size() - 1 and not str(chain[first].name).begins_with("n"):
				first += 1
			# your body is one group under the room; each attendant is a holder one level further down
			var depth := 0 if n.begins_with("M00_") else 1
			chain[mini(first + depth, chain.size() - 1)].visible = false
var second_name := "wynn"

func _people() -> void:
	var second := second_name
	for a in Slot.args(self):
		if a.begins_with("--second="):
			second = a.substr(9)
	second_name = second
	var spec := [
		["elenwe", 1.83, 0.0, Vector3(4.90, 0, 1.40), 1.42],
		[second, 1.72, 0.62 if second == "wynn" else 0.0, Vector3(1.15, 0, 3.95), PI / 2],
	]
	for s in spec:
		var f := Folk.load_folk(s[0], s[1], s[2], s[2] > 0.0)
		if f == null:
			continue
		add_child(f)
		f.position = s[3]
		f.rotation.y = s[4] + FACE_FLIP
		if s[0] == "elenwe":
			Folk.wear_swimsuit(f, false, Folk.HALTER, false, Folk.STYLE_HALTER_SET)      # her slate halter two-piece, cut to her body by SwimTailor
		elif s[0] == "wynn":
			Folk.wear_towel(f)      # white towel bandeau and wrap skirt, and a wrapped towel on her head
		else:
			Folk.tuck_under_dress(f)
		folk["elenwe" if s[0] == "elenwe" else "second"] = f
	_juniper()

## Juniper (20, design bible row 87) is in the bath too, in her teal bikini, standing in the water beside the others
## (Juniper.glb, posed with the standing pose from bath_anim.json). She is a quiet extra: no wash, no actors.
func _juniper() -> void:
	if not ResourceLoader.exists("res://model/Juniper.glb"):
		return
	var j: Node3D = load("res://model/Juniper.glb").instantiate()
	j.name = "juniper"
	add_child(j)
	if not Folk.wear_juniper_suit(j):
		j.queue_free()
		return
	var skel := Folk._find_skel(j)
	var anim: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/bath_anim.json"))
	var fig: Dictionary = anim.figures.elenwe
	var pose: Array = fig.poses.stand
	for i in skel.get_bone_count():
		var at: int = fig.bones.find(skel.get_bone_name(i))
		if at >= 0:
			var q: Array = pose[at]
			skel.set_bone_pose_rotation(i, Quaternion(q[0], q[1], q[2], q[3]).normalized())
	# she stands on the tub's floor, in the deep end: the old spot (3.1, 4.75) is on the rim, where the floor is at 0, so she
	# stood 0.92 m inside the stone and could not be seen at all
	var at := Vector2(3.35, 2.55)      # the deep end, a metre from where Elenwe and Wynn wait (3.6, 3.55) and (3.55, 4.1)
	j.position = Vector3(at.x, _floor(at), at.y)
	j.rotation.y = FACE_FLIP + PI      # facing back along the tub toward the room, so the way you come in meets her, and no rail stands between you
	juniper_fig = j      # kept out of `folk`, which the wash and the actors loop over

# hooks the wash scene calls
func pour(on: bool) -> void:
	water.pour(on)
	sound.pour(on)
func hair_pour(on: bool) -> void:      # a jug over you (hair wash, rinse), seen falling in front of you
	water.hair_pour(on)
func steam(level: float) -> void:
	water.steam(level)
func tea_pour() -> void:
	sound.tea_pour()
func foam(level: float) -> void:
	water.foam(level)
func splash(x: float, z: float) -> void:
	water.splash(x, z)
	sound.splash(Vector3(x, -0.12, z))

func _environment() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.04, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.42, 0.4)
	LightLook.film(e, 0.5)
	e.ambient_light_energy = AMBIENT
	e.tonemap_exposure = float(data.exposure) * EXPOSURE * LightLook.EV
	# brass and copper need something warm to shine back, or they come out black; the sky is only ever seen in them
	var glowing := ProceduralSkyMaterial.new()
	glowing.sky_top_color = Color(0.62, 0.48, 0.33)
	glowing.sky_horizon_color = Color(0.5, 0.36, 0.23)
	glowing.ground_horizon_color = Color(0.36, 0.26, 0.18)
	glowing.ground_bottom_color = Color(0.2, 0.15, 0.11)
	e.sky = Sky.new()
	e.sky.sky_material = glowing
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	LightLook.watch(self, e).fill = 0.85      # steam and white tile carry the lamplight into every corner
	LightLook.eye(w)

func _lights() -> void:
	for l in data.lights:
		var light: Light3D
		if l.type == "point":
			var o := OmniLight3D.new()
			o.omni_range = l.range if l.range > 0 else 10.0
			o.omni_attenuation = 2.0
			light = o
		elif l.type == "spot":
			var s := SpotLight3D.new()
			s.spot_range = l.range
			s.spot_angle = l.angle / 2.0
			light = s
		elif l.type == "directional":
			light = DirectionalLight3D.new()
			light.look_at_from_position(Vector3(l.pos[0], l.pos[1], l.pos[2]), Vector3.ZERO)
		else:
			continue
		add_child(light)
		if l.type != "directional":
			light.position = Vector3(l.pos[0], l.pos[1], l.pos[2])
		if l.type == "spot":
			light.look_at(Vector3(l.target[0], l.target[1], l.target[2]))
		var c: Array = l.color
		light.light_color = Color(c[0], c[1], c[2]).linear_to_srgb()
		light.light_energy = float(l.intensity) / PI * LAMP * 1.7
		LightLook.lamp(light)
		light.shadow_enabled = l.shadow and l.type != "point"
	for f in FILLS:
		var fill := OmniLight3D.new()
		fill.position = f[0]
		fill.light_color = Color(1.0, 0.74, 0.48)
		fill.light_energy = f[1] * 1.7
		fill.omni_range = f[2]
		fill.omni_attenuation = 1.4
		fill.light_specular = 0.2
		add_child(fill)

## The painted bath rules board on the north wall beside the hatch (same spot and size as the web room; design bible row 84).
func _rules_sign() -> void:
	var bytes := FileAccess.get_file_as_bytes("res://art/bath_rules_sign.png")      # raw bytes: no import step, no "loaded as image file" warning
	var img := Image.new()
	if bytes.is_empty() or img.load_png_from_buffer(bytes) != OK:
		return
	img.generate_mipmaps()
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.96, 0.6, 0.03)
	m.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.85
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = Vector3(2.65, 1.72, 0.025)

func _glows() -> void:
	for g in data.glows:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/glow.gdshader")
		var c: Array = g.color
		s.set_shader_parameter("tint", Vector3(c[0], c[1], c[2]))
		s.set_shader_parameter("strength", 4.0 if g.flame else float(g.alpha) * 0.3)
		s.set_shader_parameter("sharpness", 1.2 if g.flame else 2.5)
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = Vector3(g.pos[0], g.pos[1], g.pos[2])
		m.scale = Vector3(g.size[0], g.size[1], 1)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var by: Vector2 = Settings.look(e.relative)
		yaw -= by.x
		pitch = clampf(pitch - by.y, -1.4, 1.4)
	elif e is InputEventMouseButton and e.pressed:
		Slot.mouse(self, Input.MOUSE_MODE_CAPTURED)
	elif e is InputEventKey and e.pressed and not e.echo:
		# not in the middle of the wash, the pipe or the basin
		if e.physical_keycode == KEY_BACKSPACE and not (wash.on or pipe_ritual.active or use.locked):
			Slot.change_scene(self, "res://main.tscn")

func _process(dt: float) -> void:
	dt = minf(dt, DebugFilm.max_step)
	if use == null or (use.seat == null and not use.locked):
		var was := pos
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(cos(yaw), -sin(yaw))
		var move := Vector2(_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), _key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
		# W/S move along fwd, A/D along side
		var dir := side * move.x - fwd * move.y
		if dir.length() > 0.001:
			var step := (2.6 if Slot.down(self, KEY_SHIFT) else 1.55) * dt
			pos += dir.normalized() * step
		pos = _collide(_round_them(was, pos, dt))
		floor_y = lerpf(floor_y, _floor(pos), minf(1.0, dt * 8.0))
	cam.position = Vector3(pos.x, eye + floor_y, pos.y)
	_dry(dt)
	cam.rotation = Vector3(pitch, yaw, 0)

# your wrap is soaked while you are down in the water and dries over a minute or two once you are out
var damp := 0.0
var _wraps := []
func _dry(dt: float) -> void:
	if _wraps.is_empty():
		for r in [body.root if body != null else null, wash.get("you") if wash != null else null]:
			if r != null:
				var w: Node = r.find_child("Wrap", true, false)
				if w != null:
					_wraps.append(w.material_override)
	var in_water := wash != null and wash.on and eye + floor_y < 0.95      # sitting down in the tub
	damp = 1.0 if in_water else maxf(0.0, damp - dt / 90.0)
	for m in _wraps:
		m.set_shader_parameter("damp", damp * 0.8)

# You walk round the two of them, never through (FWI-105): the web's 0.25 m ring and your own width, Wynn too. Only where
# her head is about as high as your eyes: one seated is low enough, and her seat is in your way already. Found inside the
# ring (she has just stood up beside you), you never get nearer and are eased out of it.
const ROOM_FOR_HER := 0.25 + BODY
func _round_them(was: Vector2, to: Vector2, dt: float) -> Vector2:
	if actors == null:
		return to
	var figs: Array = actors.folk_ids.values()
	if juniper_fig != null:
		figs.append({"node": juniper_fig, "skel": Folk._find_skel(juniper_fig)})      # she is not an actor, but she is no more to be walked through
	for f in figs:
		var head: Vector3 = f.skel.global_transform * f.skel.get_bone_global_pose(f.skel.find_bone("J_Bip_C_Head")).origin
		if not f.node.is_visible_in_tree() or absf(head.y - eye - floor_y) > 0.45:
			continue
		var her := Vector2(head.x, head.z)
		var off := to - her
		var least := minf(ROOM_FOR_HER, was.distance_to(her) + dt)
		if off.length() < least:
			to = her + (off if off.length() > 0.01 else was - her + Vector2(0.001, 0.0)).normalized() * least
	return to

func _key(a: Key, b: Key) -> float:
	return 1.0 if Slot.down(self, a) or Slot.down(self, b) else 0.0

func _collide(p: Vector2) -> Vector2:
	var b: Dictionary = data.bounds
	p.x = clampf(p.x, b.x0 + BODY, b.x1 - BODY)
	p.y = clampf(p.y, b.z0 + BODY, b.z1 - BODY)
	for box in data.boxes:
		var edge := Vector2(clampf(p.x, box.x0, box.x1), clampf(p.y, box.z0, box.z1))
		var v := p - edge
		if v.length() >= BODY:
			continue
		if v.length() > 0.0001:
			p = edge + v.normalized() * BODY
		else:
			# inside the box: leave by the nearest side
			var l: float = p.x - box.x0
			var r: float = box.x1 - p.x
			var t: float = p.y - box.z0
			var bt: float = box.z1 - p.y
			var m: float = minf(minf(l, r), minf(t, bt))
			if m == l: p.x = box.x0 - BODY
			elif m == r: p.x = box.x1 + BODY
			elif m == t: p.y = box.z0 - BODY
			else: p.y = box.z1 + BODY
	for c in data.circles:
		var o := Vector2(c.x, c.z)
		var d := p - o
		var min_d: float = c.r + BODY
		if d.length() < min_d and d.length() > 0.0001:
			p = o + d.normalized() * min_d
	return p

# height of the floor from the grid the exporter sampled (0.1 m cells), bilinear
func _floor(p: Vector2) -> float:
	var g: Dictionary = data.grid
	var fx := clampf((p.x - data.bounds.x0) / g.step, 0.0, g.nx - 1.001)
	var fz := clampf((p.y - data.bounds.z0) / g.step, 0.0, g.nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h: Array = g.heights
	var a: float = h[iz * g.nx + ix]
	var b: float = h[iz * g.nx + ix + 1]
	var c: float = h[(iz + 1) * g.nx + ix]
	var d: float = h[(iz + 1) * g.nx + ix + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)
