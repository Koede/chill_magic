extends Node
## The base of the hidden rooms (milestone 4, FWI-326: "fewer, better discoveries, mostly rooms"). Each hidden room is a
## small room made by scripts/godot/hidden_rooms.py, reached by a disguised way in data/passages.json, with one working
## thing in it that really does something. Its own script (wing_<id>.gd) extends this one and fills in:
##   KEYS: {"the start of a thing's label": "key"}   which of the room's own things it runs (wing.gd hands them over)
##   build()          make the moving parts (simple shapes, lights, particles) and show the saved state
##   press(key, i)    what pressing E on a thing does; then call labels()
##   labels()         set each thing's prompt from the state (label(key, text))
##   tick(dt)         optional, every frame
##   SEATS / seated(key)  optional: seats that sit you down as usual and then tell the room (a play starting, say)
## What a room remembers is kept with the rest of what you have discovered (discover.gd, user://discoveries.json), under
## "hidden" -> room id, so a tenth visit finds what you left.

const Disc := preload("res://scripts/discover.gd")
const Weather := preload("res://scripts/weather.gd")
const Kit := preload("res://scripts/fine_kit.gd")
const SAVE := "user://discoveries.json"

var room: Node3D
var id := ""
var state := {}            # this room's saved state
var things := {}           # ix index -> key
var index := {}            # key -> ix index
var root: Node3D
var mats := {}
var t := 0.0
var KEYS := {}
var SEATS := {}
var seats := {}            # ix index -> seat key

func setup(r: Node3D) -> void:
	room = r
	id = str(r.id)
	root = Node3D.new()
	root.name = "Machine"
	room.add_child(root)
	_recall()
	for i in room.data.ix.size():
		var l := str(room.data.ix[i].label)
		for k in KEYS:
			if l.begins_with(k):
				things[i] = KEYS[k]
				index[KEYS[k]] = i
		for k in SEATS:
			if l.begins_with(k):
				seats[i] = SEATS[k]
	build()
	labels()
	if Slot.has(room, "--hiddentest"):
		_selftest.call_deferred()

func owns(i: int) -> bool:
	return things.has(i)

func take(i: int) -> void:
	press(things[i], i)
	labels()

## a seat was sat on (wing.gd plays the sitting; the room hears of it)
func used(i: int, _step: Dictionary) -> void:
	if seats.has(i):
		seated(seats[i])

func _process(dt: float) -> void:
	t += dt
	tick(dt)

# ------------------------------------------------------------------ for the rooms to fill in

func build() -> void:
	pass

func press(_key: String, _i: int) -> void:
	pass

func labels() -> void:
	pass

func tick(_dt: float) -> void:
	pass

func seated(_key: String) -> void:
	pass

## --hiddentest: press every working thing of the room a few times, in order and then at random, and let it run
func _selftest() -> void:
	await get_tree().create_timer(0.5).timeout
	var order: Array = things.keys()
	order.sort()
	for round_ in 3:
		for i in order:
			take(i)
			await get_tree().create_timer(0.15).timeout
	for i in seats:
		seated(seats[i])
	for k in 40:
		take(order[randi() % order.size()])
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(14.0).timeout
	print("HIDDEN %s: %d things, %d seats, state %s" % [id, things.size(), seats.size(), JSON.stringify(state).left(300)])
	get_tree().quit()

# ------------------------------------------------------------------ memory

func _recall() -> void:
	if not Disc.loaded:               # discover.gd reads the save once for the whole game (it is static); it may not have yet
		Disc.loaded = true
		if not Slot.testing(room) and FileAccess.file_exists(SAVE):
			var m = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
			if m is Dictionary:
				Disc.memory = m
	for k in ["found", "steps", "dials", "trail_done"]:
		if not Disc.memory.get(k) is Dictionary:
			Disc.memory[k] = {}
	if not Disc.memory.get("keepsakes") is Array:
		Disc.memory["keepsakes"] = []
	if not Disc.memory.get("hidden") is Dictionary:
		Disc.memory["hidden"] = {}
	if not Disc.memory.hidden.get(id) is Dictionary:
		Disc.memory.hidden[id] = {}
	state = Disc.memory.hidden[id]

func save() -> void:
	Disc.memory.hidden[id] = state
	if Slot.testing(room):
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(Disc.memory))

## the first time: a line in the journal and the room counted as found
func found(line: String) -> void:
	if not Disc.memory.found.has("hidden_" + id):
		Disc.memory.found["hidden_" + id] = true
		room.keep(line)
		if ResourceLoader.exists("res://scripts/journal.gd"):      # the desk journal (camera thread, PR #282): a dated entry for the place
			load("res://scripts/journal.gd").place(room, id, str(room.data.title))
		save()

## a keepsake for the curio shelf in your tower room, once
func keepsake(kid: String, name_: String, text: String, tint := [0.8, 0.7, 0.5]) -> bool:
	for k in Disc.memory.keepsakes:
		if k.get("id", "") == kid:
			return false
	Disc.memory.keepsakes.append({"id": kid, "name": name_, "room": id, "text": text, "tint": tint})
	save()
	return true

# ------------------------------------------------------------------ prompts, words, sound

func label(key: String, text: String) -> void:
	if index.has(key):
		room.labels[index[key]] = text

func say(text: String, secs := 4.5) -> void:
	room.say(text, secs)

func read(pages: Array) -> void:
	room.read(pages)

## a note: the castle's chime, tuned (0 is its own pitch, 12 an octave up)
func note(semi: float, db := -6.0) -> void:
	room.sfx("chime", 0, db, pow(2.0, semi / 12.0))

func sfx(file: String, db := -6.0, rate := 1.0) -> void:
	room.sfx(file, 0, db, rate)

# ------------------------------------------------------------------ the castle's hour, weather and season

func hour() -> float:
	return Weather.hour(room)

func weather() -> String:
	return Weather.kind(room)

func season() -> String:
	return Weather.season(room)

## the castle's day count (CastleTime), so that "three ties a day" means a castle day
func day() -> int:
	var c := room.get_node_or_null("/root/CastleTime")
	if c != null and c.has_method("at"):
		return int(c.at(room).get("day", 0))
	return 0

func set_hour(h: float) -> void:
	Weather.set_hour(room, h)

func set_weather(k: String) -> void:
	Weather.set_kind(room, k)
	if room.has_method("set_mood") and room.data.moods.size() > 0:
		var want := Weather.mood_for(room, id, room.data.moods.map(func(m): return str(m.id)))
		for i in room.data.moods.size():
			if str(room.data.moods[i].id) == want:
				room.set_mood(i, false)

## a sound that keeps going (rain on glass, the sea) until you stop it
func bed(file: String, db := -12.0, rate := 1.0) -> AudioStreamPlayer:
	var path: String = room.wing_sound(file)
	if not ResourceLoader.exists(path):
		return null
	var st = load(path).duplicate()
	if st is AudioStreamOggVorbis:
		st.loop = true
	var a := AudioStreamPlayer.new()
	a.stream = st
	a.volume_db = db
	a.pitch_scale = rate
	root.add_child(a)
	a.play()
	return a

func later(secs: float, f: Callable) -> void:
	get_tree().create_timer(secs).timeout.connect(f)

## what is moved by hand gathers and settles, unless the one who moves it says otherwise
func tw() -> Tween:
	return create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# ------------------------------------------------------------------ the generated shell, repainted (25 Dec 2026)
# The hidden rooms' shells are all the same cream plaster box. These give a room its own walls and roof.

var shell_light := 1.0      # how much of the generated hall lamps and fill the room keeps

func light_scale(n: String) -> float:
	return shell_light if n.begins_with("n_") else 1.0

## the generated meshes whose names begin with `prefix`
func shell(prefix: String) -> Array:
	return room.find_children(prefix + "*", "MeshInstance3D", true, false)

func paint(prefixes: Array, m: Material) -> void:
	for p in prefixes:
		for n in shell(p):
			n.material_override = m

func put_away(prefixes: Array) -> void:
	for p in prefixes:
		for n in shell(p):
			n.visible = false
			n.set_meta("aim_hidden", true)

## a photographed material laid over the walls by world position
func skin(key: String, tint: Color, metres := 1.5, rough := 0.9, normal := 0.9) -> StandardMaterial3D:
	var m := Kit.pbr(key, tint, metres, normal, 0.0, rough).duplicate() as StandardMaterial3D
	m.uv1_world_triplanar = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## a surface f(u, v) for u, v in 0..1, smooth unless `facet`
func surf(p: Node3D, m: Material, nu: int, nv: int, f: Callable, facet := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if facet:
		st.set_smooth_group(-1)
	for j in nv:
		for i in nu:
			for c in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				st.add_vertex(f.call(float(c[0]) / nu, float(c[1]) / nv))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

## a rod bent through `pts`
func bent(p: Node3D, pts: Array, r: float, m: Material) -> void:
	for i in pts.size() - 1:
		rod(p, pts[i], pts[i + 1], r, m)
		if i > 0:
			ball(p, r, m, pts[i])

## a view out to sea (shaders/cave_view.gdshader), for a window that looks toward `facing` (0 is +z); keep it with sea_tick
func sea_view(facing: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cave_view.gdshader")
	m.set_shader_parameter("facing", facing)
	return m

## give a view shader the castle's hour and weather; returns [day, dusk, rain]
func sea_tick(m: ShaderMaterial) -> Array:
	var h := hour()
	var day := clampf(minf(h - 5.0, 20.5 - h) / 2.5, 0.0, 1.0)
	var dusk := maxf(0.0, 1.0 - minf(absf(h - 6.3), absf(h - 19.2)) / 1.4)
	var kind := weather()
	var rain := 1.0 if kind == "storm" else (0.65 if kind == "rain" or kind == "drizzle" else 0.0)
	m.set_shader_parameter("day", day)
	m.set_shader_parameter("dusk", dusk * (1.0 - rain))
	m.set_shader_parameter("rain", rain)
	return [day, dusk, rain]

# ------------------------------------------------------------------ simple shapes

func mat(c: Color, rough := 0.7, metal := 0.0, glow := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var key := [c, rough, metal, glow, alpha]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[key] = m
	return m

func _put(p: Node3D, mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi

func box(p: Node3D, size: Vector3, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(p, b, m, at, rot)

func cyl(p: Node3D, top: float, bottom: float, h: float, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO, sides := 20) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	return _put(p, c, m, at, rot)

func ball(p: Node3D, r: float, m: Material, at := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	var mi := _put(p, s, m, at)
	mi.scale = sc
	return mi

func ring(p: Node3D, r: float, w: float, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = r - w
	tm.outer_radius = r
	tm.rings = 32
	tm.ring_segments = 8
	return _put(p, tm, m, at, rot)

func rod(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	p.add_child(mi)
	mi.position = (a + b) / 2.0
	var d := (b - a).normalized()
	if absf(d.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, d))
	return mi

func text(p: Node3D, s: String, px: float, c: Color, at: Vector3, rot := Vector3.ZERO, glow := false) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.pixel_size = px
	l.modulate = c
	l.position = at
	l.rotation = rot
	l.outline_size = 0
	l.shaded = not glow
	l.double_sided = false
	l.width = 600
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return l

func lamp(p: Node3D, at: Vector3, c: Color, energy := 1.0, reach := 4.0) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = c
	o.light_energy = energy
	o.omni_range = reach
	o.position = at
	o.shadow_enabled = false
	p.add_child(o)
	return o

## a small drift of glowing specks (motes, sparks, spray, snow): a soft cloud round `at`
func motes(p: Node3D, at: Vector3, c: Color, amount := 24, spread := Vector3(0.6, 0.4, 0.6), up := 0.08, size := 0.012, life := 4.0) -> CPUParticles3D:
	var q := CPUParticles3D.new()
	q.amount = amount
	q.lifetime = life
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	q.emission_box_extents = spread
	q.direction = Vector3.UP
	q.spread = 40.0
	q.gravity = Vector3(0, up, 0)
	q.initial_velocity_min = 0.0
	q.initial_velocity_max = 0.05
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	s.radial_segments = 6
	s.rings = 3
	q.mesh = s
	q.material_override = mat(c, 0.5, 0.0, 3.0)
	q.position = at
	p.add_child(q)
	return q
