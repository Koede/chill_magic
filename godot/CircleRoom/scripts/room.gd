extends Node3D
## Puts the circle room together from the exported model and its JSON (scripts/unity/export_circle_room.js):
## lamps, flames, windows, folding furniture, sound and the player.

const LightLook := preload("res://scripts/light_look.gd")
const LAMP := 1.0      # overall lamp brightness
const EXPOSURE := 0.45 # against the web room's own, which its lens stops down further
const BOUNCE := 1.3    # stands in for light bouncing round the room
const TIMES := {"desk": 1.0, "tea": 2.8, "lamps": 2.6, "sky": 2.2, "shut": 1.4, "ladder": 2.6}
const WORDS := {
	"desk": ["fold the desk down", "fold the desk up"],
	"tea": ["call up the tea table", "send the tea table down"],
	"lamps": ["let the lanterns down", "haul the lanterns up"],
	"sky": ["wind the roof open and let the sky in", "wind the roof shut"],
	"shut": ["draw the curtains", "open the curtains"],
}
# Things the exporter's prompt list leaves out (it keeps only desk, tea and lanterns), with the web room's own spots worked out by hand:
# the roof wheel is W3((RAD - .4) cos 112.5, 1.3, (RAD - .4) sin 112.5); the curtains are recW('win', .55, 1.3, 2.15), the window at 135 degrees.
const EXTRA_PROMPTS := {
	"sky": {"pos": Vector3(3.069, 1.3, 1.908), "range": 1.5},
	"shut": {"pos": Vector3(3.269, 1.3, 2.331), "range": 1.7},
}

var data: Dictionary
var nodes := {}
var parts := {}
var lamps := []
var glow_cache := {}
var clock := 0.0
var player: Camera3D
var together
var folk
var wings              # scripts/wing_door.gd: the way to the other rooms
var album              # scripts/album.gd: the pictures you have taken, and the book on the desk
var photo              # scripts/photo_mode.gd: P
var lines: Dictionary
var said := {}
var speech := Label.new()
var speech_t := 0.0
const NAMES := {"elenwe": "Elenwë", "juniper": "Juniper"}
const PETS := {"elenwe": "dear", "juniper": "you"}

func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func colour(a: Array) -> Color:
	return Color(a[0], a[1], a[2]).linear_to_srgb()

func _ready() -> void:
	if preload("res://scripts/keep.gd").elsewhere(self):
		return      # you left from the bath, so that is where this visit starts
	data = JSON.parse_string(FileAccess.get_file_as_string("res://model/CircleRoom.json"))
	var room: Node3D = load("res://model/CircleRoom.glb").instantiate()
	add_child(room)
	_index(room)
	for n in data.hidden:
		if nodes.has(n):
			nodes[n].visible = false
	for n in data.get("godotHidden", []):   # the bubble den's cushions, the two on its wall too: taken out in Godot only
		if nodes.has(n):
			nodes[n].visible = false
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	_speech()
	_environment()
	_lights()
	_glows()
	_parts()
	_sounds()
	_motes()
	player = preload("res://scripts/walker.gd").new()
	player.room = self
	add_child(player)
	folk = load("res://scripts/circle_walk.gd").new()
	add_child(folk)
	folk.setup(self)
	var steam = preload("res://scripts/steam.gd").new()
	add_child(steam)
	steam.setup(self)
	print("circle room: %d nodes, %d lamps, %d glows" % [nodes.size(), lamps.size(), data.glows.size()])
	together = load("res://scripts/evening.gd").new()      # the companions, and their evening rituals
	add_child(together)
	together.setup(self)
	var hands = load("res://scripts/room_things.gd").new()
	add_child(hands)
	hands.setup(self)
	player.hands = hands
	album = load("res://scripts/album.gd").new()      # the book on the desk, and the pictures in it
	album.name = "Album"
	add_child(album)
	album.setup(self)
	album.attach(hands)
	photo = load("res://scripts/photo_mode.gd").new()      # P: the camera
	photo.name = "Photo"
	add_child(photo)
	photo.setup(self, album)
	together.music.bus = &"Music"
	if Slot.has(self, "--fpslog"):
		add_child(load("res://scripts/perf_log.gd").new())      # frame rate from the dearest places (dev tool)
	if Slot.has(self, "--viewshots"):
		add_child(load("res://scripts/view_shots.gd").new())      # pictures from your own eyes (dev tool)
	if Slot.has(self, "--phototest"):
		add_child(load("res://scripts/photo_check.gd").new())
	if Slot.has(self, "--closettest") and not get_viewport().has_meta("closet_check"):      # the walk-in closet: its clothes, the mirror's drawing and the hatch to the attic
		get_viewport().set_meta("closet_check", true)      # once: it follows you up the hatch and back down
		add_child(load("res://scripts/closet_check.gd").new())
	if Slot.has(self, "--thingstest"):
		add_child(load("res://scripts/things_check.gd").new())
	var sky = load("res://scripts/sky.gd").new()      # weather, the hour, the world outside, and the cracks closed up
	sky.name = "Sky"
	add_child(sky)
	sky.setup(self)
	if Slot.has(self, "--outsidetest"):
		add_child(load("res://scripts/outside_check.gd").new())
	wings = load("res://scripts/wing_door.gd").new()
	add_child(wings)
	wings.setup(self)
	add_child(load("res://scripts/mesh_fix.gd").new()); get_child(-1).setup(self, "room")      # rounded edges, cushions, books, reflections
	if not Slot.has(self, "--noseason"):      # what the castle puts out for the season (data/season_dress.json "main")
		var decor: Node = load("res://scripts/season_dress.gd").new()
		decor.name = "SeasonDress"
		add_child(decor)
		decor.dress(self, "main")
	load("res://scripts/dark_lamps.gd").watch(self, 0.1, ["n1413"])      # (by day its lamps burn on at a thousandth of the sun; n1413 is the library's books)
	var residents = load("res://scripts/residents.gd").new()   # castle residents placed here (data/residents.json)
	residents.name = "Residents"
	add_child(residents)
	residents.setup(self)
	var found: Node = load("res://scripts/discover_bake.gd" if Slot.has(self, "--discoverbake") else "res://scripts/discover.gd").new()
	found.name = "Discoveries"     # the small things to find, read and try (scripts/discover.gd)
	add_child(found)
	found.setup(self, "circle")
	if Slot.has(self, "--residentstest"):
		add_child(load("res://scripts/residents_check.gd").new())
	load("res://scripts/bubble_check.gd").start(self)      # the kitchen (scripts/bubble_kitchen.gd); -- --nobubble leaves it out
	var hallway = load("res://scripts/castle_run.gd").new()      # the library's top floor, beyond the blue door
	hallway.name = "Run"
	add_child(hallway)
	hallway.setup(self)
	# only now that the room is whole: the save puts back the sky's hour, and where you stood may be up in the kitchen
	add_child(load("res://scripts/extras.gd").new())   # saving, sound, controller, settings
	load("res://scripts/style.gd").dress_other(self, "circle")      # its building style's lamp tint, sound bed and echo (FWI-325)
	if not Slot.has(self, "--noshadowmerge"):
		var shadows = load("res://scripts/shadow_merge.gd").new()      # the still pieces cast their shadows together
		add_child(shadows)
		shadows.setup(self)
	if Slot.has(self, "--fuzztest") or Slot.has(self, "--bonestest") or Slot.has(self, "--triptest"):
		add_child(load("res://scripts/extra_check.gd").new())
	if Slot.has(self, "--finelook"):      # pictures of the hearth and the kitchen bookcase (fine_look.gd)
		add_child(load("res://scripts/fine_look.gd").new())
	if Slot.has(self, "--featuretest"):
		add_child(load("res://scripts/feature_check.gd").new())
	if Slot.has(self, "--tourtest"):
		add_child(load("res://scripts/tour_check.gd").new())
	if Slot.has(self, "--triggerstest"):
		add_child(load("res://scripts/triggers_check.gd").new())
	if Slot.has(self, "--dialoguetest"):
		add_child(load("res://scripts/dialogue_check.gd").new())
	if Slot.has(self, "--eveningtest"):
		add_child(load("res://scripts/evening_check.gd").new())
	if Slot.has(self, "--moretest"):
		add_child(load("res://scripts/more_check.gd").new())
	if Slot.has(self, "--bedtest"):
		add_child(load("res://scripts/bed_check.gd").new())
	if Slot.has(self, "--cliptest"):
		add_child(load("res://scripts/clip_check.gd").new())
	if Slot.has(self, "--sighttest"):
		add_child(load("res://scripts/sight_check.gd").new())
	if Slot.has(self, "--spintest"):
		add_child(load("res://scripts/spin_check.gd").new())
	for a in Slot.args(self):
		if a == "--girlskisstest" or a.begins_with("--girlskisstest="):
			add_child(load("res://scripts/girls_kiss_check.gd").new())
	if Slot.has(self, "--test"):
		add_child(load("res://scripts/check.gd").new())
	if Slot.has(self, "--sweeptest"):
		add_child(load("res://scripts/sweep_check.gd").new())

func _index(n: Node) -> void:
	nodes[str(n.name)] = n
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m == null:
				continue
			# the glTF importer leaves some vertex colours unused (ivy, herbs, slippers)
			if m is BaseMaterial3D and n.mesh is ArrayMesh and n.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				m.vertex_color_use_as_albedo = true
			var fx := ""
			if m.resource_name.begins_with("fx_window"):
				fx = "window"
			elif m.resource_name.begins_with("fx_fire"):
				fx = "fire"
			if fx != "":
				n.set_surface_override_material(i, _shader(fx))
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_index(c)

func _shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	return m

func _environment() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.04, 0.07)
	var sum := Vector3.ZERO
	for l in data.lights:
		if l.type == "ambient":
			sum += v3(l.color) * l.intensity
		elif l.type == "hemisphere":
			sum += (v3(l.color) + v3(l.ground)) * 0.5 * l.intensity
	sum *= BOUNCE / PI
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(sum.x, sum.y, sum.z).linear_to_srgb()
	LightLook.film(e)
	e.tonemap_exposure = data.exposure * EXPOSURE * LightLook.EV
	e.ssao_radius = 0.5
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	LightLook.watch(self, e).fill = 0.7
	LightLook.eye(w)

# three.js and Godot share the same inverse-square falloff; Godot leaves out the 1/pi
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
			s.spot_attenuation = 1.2
			light = s
		else:
			continue
		add_child(light)
		light.position = v3(l.pos)
		if l.type == "spot":
			light.look_at(v3(l.target))
		light.light_color = colour(l.color)
		light.light_energy = l.intensity / PI * LAMP
		light.light_specular = 0.5
		LightLook.lamp(light)
		light.shadow_enabled = l.shadow or l.intensity > 2.0
		light.shadow_bias = 0.03
		_ride(light, l.parent)
		if l.type == "point":
			lamps.append([light, light.light_energy, randf() * 50.0])

# a lamp or flame travels with the piece it belongs to
func _ride(n: Node3D, parent: String) -> void:
	if nodes.has(parent):
		n.reparent(nodes[parent], true)

func _glow_material(c: Array, strength: float, sharp: float) -> ShaderMaterial:
	var key := str([c, strength, sharp])
	if not glow_cache.has(key):
		var m := _shader("glow")
		m.set_shader_parameter("tint", v3(c))
		m.set_shader_parameter("strength", strength)
		m.set_shader_parameter("sharpness", sharp)
		glow_cache[key] = m
	return glow_cache[key]

func _glows() -> void:
	for g in data.glows:
		var m := MeshInstance3D.new()
		m.mesh = QuadMesh.new()
		m.material_override = Soft.flame(Vector3(1.0, 0.62, 0.24), 3.6) if g.flame else _glow_material(g.color, g.alpha * 0.3, 2.5)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = v3(g.pos)
		m.scale = Vector3(g.size[0], g.size[1], 1)
		_ride(m, g.parent)

# The rolling ladder (n1442 turns about the tower's middle) is kept parked beside the den and its blue door, stood almost
# upright against the gallery's edge and out of the way of the room; using it rolls it round and leans it out to where the
# web room climbed it (FWI-206, design bible row 58). Foot and lean are distances out from the middle.
const LADDER_PARK := 27.0      # bearing, parked
const LADDER_OUT := 62.0       # bearing, rolled out
const LADDER_FOOT := 1.115     # the foot's distance when parked (0.8 leaning out); its rails clear the gallery's edge
const LADDER_LEAN := 0.18      # how far the parked ladder's top is beyond its foot (0.6 leaning out)
const LADDER_LONG := 2.9027

func _park_ladder() -> void:
	if not nodes.has("n1442") or not nodes.has("n1443"):
		push_error("circle room: the rolling ladder is not in the model")
		return
	var rig: Dictionary = parts.ladder.moves[0]
	rig.a = {"p": rig.a.p, "q": _q(Quaternion(Vector3.UP, deg_to_rad(-LADDER_PARK))), "s": rig.a.s, "v": true}
	# its poles and rungs lean in a group of their own; the two wheels go with the foot, and the hooks reach over the rail
	var lean := Quaternion(Vector3.BACK, atan2(sqrt(LADDER_LONG * LADDER_LONG - LADDER_LEAN * LADDER_LEAN), LADDER_LEAN))
	for k in ["n1443", "n1456", "n1458", "n1457", "n1459"]:
		if not nodes.has(k):
			continue
		var n: Node3D = nodes[k]
		var turn := n.transform.basis.get_rotation_quaternion()
		var size := n.transform.basis.get_scale()
		var at := n.position
		var out := {"p": _a(at), "q": _q(turn), "s": _a(size), "v": true}
		if k == "n1443":
			at.x = LADDER_FOOT
			turn = lean
		elif k in ["n1456", "n1458"]:
			at.x += LADDER_FOOT - 0.8
		else:
			at.x = 1.36
		parts.ladder.moves.append({"n": n, "a": {"p": _a(at), "q": _q(turn), "s": _a(size), "v": true}, "b": out})
	# the exported room's one fixed block for its foot: the walker now keeps off the ladder wherever it is (FWI-273)
	data.solids = data.solids.filter(func(b): return Vector2((b.x0 + b.x1) * 0.5, (b.z0 + b.z1) * 0.5).distance_to(Vector2(1.736, 0.494)) > 0.05)

func _a(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _q(q: Quaternion) -> Array:
	return [q.x, q.y, q.z, q.w]

func _parts() -> void:
	for p in data.parts:
		var moves := []
		for m in p.moves:
			if not nodes.has(m.node):
				push_error("circle room: moving piece %s is not in the model" % m.node)
				continue
			moves.append({"n": nodes[m.node], "a": m.away, "b": m.out})
		parts[p.name] = {"t": float(p.start), "on": p.start > 0.5, "moves": moves, "pos": null, "range": 0.0}
	for q in data.prompts:
		parts[q.part].pos = v3(q.pos)
		parts[q.part].range = q.range
	for k in EXTRA_PROMPTS:
		if parts.has(k) and parts[k].pos == null:
			parts[k].pos = EXTRA_PROMPTS[k].pos
			parts[k].range = EXTRA_PROMPTS[k].range
	_park_ladder()
	for k in parts:
		_pose(parts[k])

func _quat(a: Array) -> Quaternion:
	return Quaternion(a[0], a[1], a[2], a[3]).normalized()

func _pose(p: Dictionary) -> void:
	var e: float = smoothstep(0.0, 1.0, p.t)
	if p.has("landed"):      # it meets its stop and gives back a little, twice
		var back: float = 0.014 * exp(-7.0 * p.landed) * absf(sin(p.landed * 15.0))
		e += back if p.t <= 0.0 else -back
	for m in p.moves:
		var basis := Basis(_quat(m.a.q).slerp(_quat(m.b.q), e)) * Basis.from_scale(v3(m.a.s).lerp(v3(m.b.s), e))
		m.n.transform = Transform3D(basis, v3(m.a.p).lerp(v3(m.b.p), e))
		if p.t <= 0.0:
			m.n.visible = m.a.v
		elif p.t >= 1.0:
			m.n.visible = m.b.v
		else:
			m.n.visible = m.a.v or m.b.v

func flip(k: String) -> void:
	parts[k].on = not parts[k].on
	if together != null:
		together.part_moved(k, parts[k].on)      # one of them may remark on it

# --- talk: lines come from web/bedroom/playable.html (scripts/godot/extract_circle_lines.js)
func person_pos(who: String) -> Vector3:
	if folk != null and folk.away(who):
		return folk.position_of(who)
	for p in data.people:
		if p.name == who and nodes.has(p.node):
			return nodes[p.node].global_position
	return Vector3.ZERO

func nearer(at: Vector3) -> String:
	return "elenwe" if person_pos("elenwe").distance_to(at) <= person_pos("juniper").distance_to(at) else "juniper"

func speak_line(who: String, text: String) -> void:   # a resident's line, in the room's own subtitle (residents.gd)
	speech.text = "%s   %s" % [who, text]
	speech.modulate.a = 1.0
	speech_t = 6.0

func say(who: String, kind: String) -> void:
	var list: Array = lines[who].get(kind, [])
	if list.is_empty():
		return
	var used: Array = said.get(who + kind, [])
	if used.size() >= list.size():
		used = []
	var i := randi() % list.size()
	while used.has(i):
		i = randi() % list.size()
	used.append(i)
	said[who + kind] = used
	var t: String = list[i].replace("{you}", PETS[who]).replace("{pet}", PETS[who])
	speech.text = "%s   %s" % [NAMES[who], t.substr(0, 1).to_upper() + t.substr(1)]
	speech.modulate.a = 1.0
	speech_t = 6.0
	if folk != null:
		folk.talk(who)

func _speech() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(speech)
	speech.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	speech.grow_horizontal = Control.GROW_DIRECTION_BOTH
	speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	speech.offset_bottom = -120
	speech.custom_minimum_size = Vector2(900, 0)
	speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_font_size_override("font_size", 22)
	speech.add_theme_color_override("font_shadow_color", Color.BLACK)
	speech.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))

func _process(dt: float) -> void:
	clock += dt
	speech_t = maxf(0.0, speech_t - dt)
	speech.modulate.a = clampf(speech_t, 0.0, 1.0)
	for k in parts:
		var p: Dictionary = parts[k]
		var goal := 1.0 if p.on else 0.0
		if p.t != goal:
			p.erase("landed")
			p.t = move_toward(p.t, goal, dt / TIMES[k])
			if p.t == goal and k in ["desk", "tea", "lamps", "ladder"]:
				p.landed = 0.0
			_pose(p)
		elif p.has("landed"):
			p.landed += dt
			if p.landed > 0.63:
				p.erase("landed")
			_pose(p)
	for l in lamps:
		l[0].light_energy = l[1] * (1.0 + 0.05 * sin(clock * 7.1 + l[2]) + 0.04 * sin(clock * 13.7 + l[2] * 2.0))

func _loop(file: String, db: float, at = null, reach := 5.0) -> Node:
	var s: AudioStreamOggVorbis = load("res://audio/" + file)
	s.loop = true
	var p: Node
	if at == null:
		p = AudioStreamPlayer.new()
	else:
		p = AudioStreamPlayer3D.new()
		p.position = at
		p.unit_size = 1.5
		p.max_db = 0.0      # close by, it must not swell past its own level and clip
		p.max_distance = reach
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.play(Settings.clock_at(s))
	return p

# (sky.gd turns the rain loops up and down with the weather)
func _sounds() -> void:
	_loop("rain_roof_slate_steady.ogg", -8.0)
	for l in data.lights:
		if l.type == "point" and l.shadow:
			_loop("fire_small.ogg", -9.0, v3(l.pos))
		if l.type == "spot":
			var c := v3(data.centre)
			var d := v3(l.pos) - c
			d.y = 0
			_loop("rain_window_steady.ogg", -6.0, c + d.normalized() * data.radius + Vector3.UP * 1.4).set_meta("bay", true)      # the curtains draw across it
	# the small window by the desk patters too, more softly: the main floor keeps its rain when the bay is up in the kitchen
	_loop("rain_window_steady.ogg", -9.0, preload("res://scripts/room_things.gd").recess(-40, 0.0, 1.39, 2.4), 4.5)
	_loop("clock_tick.ogg", -14.0, v3(data.centre) + Vector3.UP * 1.6, 4.0)

func _motes() -> void:
	var p := CPUParticles3D.new()
	p.amount = 160
	p.lifetime = 24.0
	p.preprocess = 24.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.8, 1.3, 1.8)
	p.gravity = Vector3.ZERO
	p.direction = Vector3(1, 0.3, 0.5)
	p.spread = 180.0
	p.initial_velocity_min = 0.004
	p.initial_velocity_max = 0.02
	var q := QuadMesh.new()
	q.size = Vector2(0.01, 0.01)
	q.material = Soft.mote(Color(1.0, 0.92, 0.8))
	p.mesh = q
	p.position = v3(data.centre) + Vector3.UP * 1.6
	add_child(p)

# the way to the Lantern Bath is the seashell on the turning shelf (room_cozy.gd)
func open_shell() -> void:
	player.hands.cozy.open_shell()
