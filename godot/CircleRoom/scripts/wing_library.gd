extends Node3D
## The library's things that remember (web/library/index.html): the match and the candles it lights, the nook's
## lanterns, the serpent globe, the mantel carving, the clock, the rune under the rug, the rolling ladder that things
## ride on, and the floating books that come to keep you company when you sit. The words are the web room's own.

const Castle := preload("res://scripts/castle.gd")
const PLACES := ["the Serpent Sea", "the Salt Isles", "the far shore of the Grey Ocean", "a sea serpent wearing spectacles", "Wren's Point"]
const CARVINGS := ["A.W., I.M., C.S. The founders, carved the day the library opened.", "Waves, and more waves, all the way along.",
	"The carving is finer toward one end, as if the carver lingered there."]
const WREN_Z := 6.25
const CHART := "[i]Rolled up inside the globe[/i]\n\nA star chart, hand-inked, with the summer sky over Wren's Point. Seven stars are joined in the shape of a small bird, and someone has written beside them: [i]for when the library roof is open[/i].\n\nThere is no way to open the library roof. As far as you know."

## the nine things to find (web/library/index.html SECRETS), known by how their line in the journal starts
const SECRETS := {"nook": "You pulled the book", "lid": "Inside the bench lid", "globe": "The globe opened", "rune": "By blue candlelight",
	"foxes": "You whispered a wish", "wren": "Hidden in the carved waves", "desk": "Carved into the cherry", "ribbon": "A blue hair ribbon",
	"key": "A little brass key"}
const FILE := "user://library.json"
## What you have found and how you left it: {"found": [[key, line], ...] in the order found, "nook_lit", "globe_open",
## "book_out"}. Kept for as long as the game runs and in user://library.json; a self-check starts with nothing found and
## neither reads nor writes the file. The gate of the restricted section asks has("key").
static var memory := {}

static func recall(n: Node) -> Dictionary:
	if memory.is_empty():
		memory = {"found": [], "nook_lit": false, "globe_open": false, "book_out": false}
		if not Slot.testing(n) and FileAccess.file_exists(FILE):
			var saved = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if saved is Dictionary and saved.get("found") is Array:
				memory.merge(saved, true)
				memory.found = memory.found.filter(func(f): return f is Array and f.size() == 2 and SECRETS.has(f[0]))
	return memory

static func has(n: Node, key: String) -> bool:
	return recall(n).found.any(func(f): return f[0] == key)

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
	# the recording was made with the blue candle burning: turning the rug alone must not announce the rune
	if rug_thing >= 0:
		for s in room.data.ix[rug_thing].steps:
			s.events = s.events.filter(func(e): return not str(e.get("text", "")).begins_with(SECRETS.rune))
	for i in room.data.ix.size():
		for key in ["nook:pull out A Lamp", "ribbon:untangle the blue", "flower:take down the book with a flower", "foxes:whisper a wish"]:
			if str(room.data.ix[i].label).begins_with(key.get_slice(":", 1)):
				thing[key.get_slice(":", 0)] = i
	thing.key = thing.flower + 1
	_as_you_left_it()
	_picture_lamps()
	_great_doors()
	_hall()
	_labels()

# --- what is remembered

var thing := {}       # secret -> its thing
var recalling := false

func _as_you_left_it() -> void:
	recalling = true
	var m := recall(self)
	for f in m.found:
		room.secrets[f[0]] = true
		room.keep(f[1])
	_count()
	for key in ["nook", "ribbon"]:
		if room.secrets.has(key):
			_done(thing[key])
	if m.book_out or room.secrets.has("key"):
		_done(thing.flower)
	if room.secrets.has("key"):
		_done(thing.key)
	if room.secrets.has("foxes"):
		room.cursor[thing.foxes] = 1
		room.labels[thing.foxes] = room.data.ix[thing.foxes].steps[0].labels[str(thing.foxes)]
	rune_found = room.secrets.has("rune")
	globe_open = m.globe_open
	chart_taken = room.secrets.has("globe")
	if globe_open:
		globe_i = 4
		var chart := _node("starChart")
		if chart != null:
			chart.visible = not chart_taken
	nook_lit = m.nook_lit
	if nook_lit:
		_light_nook(true)
	recalling = false

## a thing used on an earlier visit: the end of its film, without the film
func _done(i: int) -> void:
	var step: Dictionary = room.data.ix[i].steps[0].duplicate()
	step.events = []
	step.lights = []
	step.erase("cam")
	room.cursor[i] = 1
	room._step_play({"i": i, "k": 0, "step": step, "t": 0.0, "e": 0, "was_labels": {}, "was_enabled": {}, "lights": {}}, step.dur + 0.01)

## a line has gone into the journal
func kept(line: String) -> void:
	if recalling:
		return
	for key in SECRETS:
		if line.begins_with(SECRETS[key]) and not has(self, key):
			recall(self).found.append([key, line])
			room.secrets[key] = true
			_count()
	_save()

func _count() -> void:
	var n: int = recall(self).found.size()
	room.found.text = "" if n == 0 else "✦"

func journal_foot() -> String:
	return ""

func _save() -> void:
	var m := recall(self)
	m.nook_lit = nook_lit
	m.globe_open = globe_open
	if thing.has("flower"):
		m.book_out = room.cursor[thing.flower] > 0
	if Slot.testing(self):
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(m))

func _exit_tree() -> void:
	_save()
	_drop_hall()

## the self-check has left the library and come back
func remembered(t: Node, was: Dictionary) -> void:
	t.ok("the journal keeps its secrets, in the order found", recall(self).found.map(func(f): return f[1]) == room.journal and room.journal == was.journal and not room.journal.is_empty(), [room.journal.size(), recall(self).found.map(func(f): return f[0])])
	t.ok("the bookcase is as you left it", room.nodes[named.caseDoor].position.distance_to(was.door) < 0.01 and room.labels[thing.nook] == null, room.nodes[named.caseDoor].position)
	t.ok("the nook can be walked into", room.player.cell(9.6, 7.0, 1) or room.player.cell(9.8, 6.4, 1))
	t.ok("the key and the ribbon are gone", room.labels[thing.key] == null and not room.enabled[thing.ribbon], [room.labels[thing.key], room.labels[thing.ribbon]])
	t.ok("the globe stays open and its chart taken", globe_open and chart_taken and room.labels[globe] == null)
	t.ok("the lanterns are as you left them", nook_lit == was.nook_lit, nook_lit)

func left() -> Dictionary:
	_save()
	memory = JSON.parse_string(JSON.stringify(memory))      # as it would come back from the file
	return {"journal": room.journal.duplicate(), "door": room.nodes[named.caseDoor].position, "nook_lit": nook_lit}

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
			_save()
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
	room.keep(line)
	room.say(line + "\n[i]noted in your journal[/i]", 5.6)

func _light_nook(at_once := false) -> void:
	var k := 0
	for i in named.get("nookFlames", []).size():
		if i == 4:
			continue      # one of them will not light: it is waiting for two people
		var flame := _node("nookFlames", i)
		var glow := _node("nookGlows", i)
		if not at_once:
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
		if not at_once:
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
		_save()
		var chart := _node("starChart")
		if chart != null:
			chart.visible = true
		room.sfx("castle/beam_creak_1", 0, -8.0, 0.8)
	else:
		spin = 7.0
		room.sfx("foley/drawer_open", 0, -8.0, 0.6)

# --- what you hear, and the weather and flames that never hold still

## The room's own voices (web/shared/rooms.js "library" and "lanternnook"): each now and then, at a place in the room, so
## they are nearest by the hearth and the tables and thin out up on the galleries. [files, seconds between, web level]
const VOICES := {
	"page turn": [["paper/page_turn_1", "paper/page_turn_2", "paper/page_turn_3"], 6.0, 18.0, 0.2],
	"pages riffled": [["paper/page_riffle"], 50.0, 120.0, 0.12],
	"book closed": [["paper/book_close"], 35.0, 80.0, 0.16],
	"creak": [["castle/beam_creak_1", "../beam_creak_2"], 40.0, 90.0, 0.1],
	"distant steps": [["foley/footstep_fir_1", "foley/footstep_fir_2", "foley/footstep_fir_3", "foley/footstep_fir_4"], 45.0, 110.0, 0.07],
	"candle pop": [[], 10.0, 25.0, 0.08],
	"owl": [["../owl_hoot_distant"], 60.0, 140.0, 0.12],     # over the forest, in the drizzle
}
const NOOK := {"candle pop": [4.0, 12.0], "page turn": [30.0, 80.0]}      # the library heard through the round window
## where each is heard from: the tables and the hearth, the shelves, the ladders and balconies, the galleries
const PLACE := {"page turn": [Vector3(2.5, 0.9, 3.2), Vector3(2.5, 0.9, 7.4), Vector3(-4.3, 0.9, 5.2), Vector3(-1.2, 1.0, 9.2)],
	"pages riffled": [Vector3(2.5, 0.9, 7.4), Vector3(-2.4, 0.9, 5.2)], "book closed": [Vector3(3.6, 0.9, 3.0), Vector3(-7.8, 1.4, 2.0), Vector3(8.2, 1.4, 8.0)],
	"creak": [Vector3(8.4, 1.6, 6.0), Vector3(-8.3, 4.8, 4.0), Vector3(5.0, 4.8, 2.4), Vector3(8.3, 9.6, 5.0)],
	"distant steps": [Vector3(-8.3, 4.9, 2.0), Vector3(8.3, 9.7, 3.0), Vector3(-3.0, 9.7, -0.8)],
	"candle pop": [Vector3(2.5, 1.2, 3.2), Vector3(2.5, 1.2, 7.4), Vector3(-8.0, 1.8, 5.0)], "owl": [Vector3(6.0, 6.0, 30.0)]}
const HEARTH := Vector3(-8.7, 0.6, 5.0)
const CLOCK := Vector3(-2.4, 1.2, -0.8)
var due := {}
var heard := {}        # voice -> how often it has been heard (for the check)
var pop: AudioStreamWAV
var nook := false
var weather := ""
var next_flash := 4.0
var flash := 0.0
var flames := []       # [light, its phase, its node's name]
var rug := Rect2()

func _hall() -> void:
	# the four storeys' long soft echo, for this room's voices alone
	_drop_hall()
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Library")
	AudioServer.set_bus_send(bus, &"Ambience")
	var hall := AudioEffectReverb.new()
	hall.room_size = 0.86
	hall.damping = 0.58
	hall.predelay_msec = 45.0
	hall.wet = 0.42
	hall.dry = 0.8
	hall.hipass = 0.1
	AudioServer.add_bus_effect(bus, hall)
	# a candle's pop is a few milliseconds of crackle (sfx-synth.js candlePop): there is no recording of one
	var data := PackedByteArray()
	var low := 0.0
	for i in 2400:
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.45
		var v := int(clampf(low * (exp(-i / 160.0) + 0.5 * exp(-absf(i - 1700) / 70.0)), -1.0, 1.0) * 26000.0)
		data.append(v & 0xff)
		data.append((v >> 8) & 0xff)
	pop = AudioStreamWAV.new()
	pop.format = AudioStreamWAV.FORMAT_16_BITS
	pop.mix_rate = 44100
	pop.data = data
	for v in VOICES:
		due[v] = rng.randf_range(2.0, VOICES[v][2])
	# flames never hold still: the fire, the hanging lanterns and the far candles (web/library/index.html frame()).
	# The reading lamps under their shades do, and the candles you light have their own.
	var lamps := float(room.Mend.LAMP / PI * room.tune.light)
	for id in room.lights:
		var l: Light3D = room.lights[id]
		if l is OmniLight3D and not id in named.candleLights and absf(l.get_meta("energy", 0.0) - lamps) > 0.001:
			flames.append([l, rng.randf() * 9.0, id])
	# the wool rug lies round the corner you can turn back
	for n in room.nodes.values():
		if n is MeshInstance3D and n.mesh != null:
			var b: AABB = n.global_transform * n.mesh.get_aabb()
			if b.size.x > 2.5 and b.size.z > 2.5 and b.size.x < 8.0 and b.size.y < 0.06 and b.end.y < 0.06 and b.has_point(Vector3(-7.0, b.get_center().y, 6.0)):
				rug = Rect2(b.position.x, b.position.z, b.size.x, b.size.z)

func _drop_hall() -> void:
	var i := AudioServer.get_bus_index(&"Library")
	if i >= 0:
		AudioServer.remove_bus(i)

# --- the great doors stand open (milestone 2): the arch to the Entrance Hall (castle.json library/great, kind "arch")

const Vistas := preload("res://scripts/hall_vistas.gd")
const LEAF_OPEN := 145.0     # degrees from shut each leaf stands: folded back to the cases, the west one clear of the clock
const LEAF_THICK := 0.07
const BAY := 1.45            # the doors' bay, between the uprights at x -1.5 and 1.5 ...
const BAY_TOP := 4.5         # ... up to the gallery's ledge (n49)
var great_leaves := []       # the two leaves, west then east

## The web room's great doors were painted on the wall behind the cases (n244: frame n245, leaves n246, the bands, seam
## and rings n247 to n251, and the upright n25 behind them). They are put away; the wall (n1) gets the arch's hole,
## the bay is filled flush with the cases' fronts round a reveal lined in the hall's stone (hall_vistas.gd), and two
## leaves of the same oak and iron stand folded back on their hinges. The floor under them is taken out of your way.
func _great_doors() -> void:
	var d: Dictionary = Castle.room("library").get("doors", {}).get("great", {})
	if d.get("kind", "door") == "door" or not d.has("build"):
		return
	var w := float(d.get("wide", 2.2))
	var h := float(d.get("high", 3.0))
	var arch: bool = d.kind == "arch"
	var x := float(d.build[0])
	var plane := float(d.build[2]) - 0.03      # the wall behind the cases: a door's build stands 3 cm in from it
	var front: float = CASES.south[0]
	var depth := front - plane
	var mats := {"wood": Castle.mat("door"), "iron": Castle.mat("iron"), "brass": Castle.mat("brass"), "wall": null}
	var layers := 1
	var to_room := room.global_transform.affine_inverse()
	for n in room.nodes.values():
		if not n is MeshInstance3D or n.mesh == null:
			continue
		var b: AABB = to_room * n.global_transform * n.mesh.get_aabb()
		if b.size.x > 10.0 and b.size.z < 0.02 and absf(b.position.z - plane) < 0.02 and b.position.y < 0.1:
			var at: Vector3 = n.global_transform.affine_inverse() * room.global_transform * Vector3(x, 0, plane)
			mats.wall = n.mesh.surface_get_material(0)
			n.mesh = Vistas.holed_plane(n, {"x": at.x, "w": w, "top": at.y + h, "arch": arch})
			layers = n.layers
		elif b.position.x > x - w / 2.0 - 0.2 and b.end.x < x + w / 2.0 + 0.2 and b.position.z > plane - 0.05 and b.end.z < front + 0.16 and b.position.y < h:
			n.visible = false
			var m: Material = n.mesh.surface_get_material(0)
			if b.size.x > 1.5 and b.size.x < 2.1 and b.size.y > 3.0:      # the leaves, not their frame
				mats.wood = m
			elif b.size.x > 1.5 and b.size.y < 0.1:
				mats.iron = m
			elif b.size.x < 0.15 and b.size.y < 0.15:
				mats.brass = m
	var g := Node3D.new()
	g.name = "great doors"
	g.position = Vector3(x, 0, front)
	room.add_child(g)
	var stone := Vistas.stone("library", "entrance-hall")
	var wall: Material = mats.wall
	if wall is BaseMaterial3D:      # the wall's map laid by the metre on the new faces, which carry none
		wall = wall.duplicate()
		wall.uv1_triplanar = true
		wall.uv1_scale = Vector3.ONE * 0.5
	var fill := Castle.part(g, Castle.wall(BAY * 2.0, BAY_TOP, [{"x": BAY, "w": w, "sill": 0.0, "top": h, "arch": arch}], depth), wall if wall != null else Castle.mat("plaster"), Vector3(-BAY, 0, 0))
	fill.name = "great doors bay"
	Castle.part(g, Castle.surround(w, h, Vistas.RING, Vistas.PROUD, arch), stone).name = "archring_great"
	Castle.part(g, Vistas.lining(w, h, depth, arch), stone).name = "archlining_great"
	var oak: Material = mats.wood
	if oak is BaseMaterial3D:
		oak = oak.duplicate()
		oak.uv1_triplanar = true
		oak.uv1_scale = Vector3.ONE * 0.45
	var long := w / 2.0 + 0.02
	var mesh := Vistas.leaf(w, h, long, LEAF_THICK, arch)
	var spring := h - minf(w / 2.0, h) if arch else h
	var segs := []
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "great door leaf " + ("west" if s < 0.0 else "east")
		hinge.position = Vector3(s * long, 0, Vistas.PROUD + LEAF_THICK / 2.0 + 0.01)      # hung in front of the ring
		hinge.rotation.y = -deg_to_rad(LEAF_OPEN) if s < 0.0 else deg_to_rad(LEAF_OPEN) - PI
		g.add_child(hinge)
		Castle.part(hinge, mesh, oak)
		for y in [0.3, spring - 0.32]:      # two iron straps, both faces
			Castle.box(hinge, Vector3(0.05, y, -LEAF_THICK / 2.0 - 0.008), Vector3(long - 0.05, y + 0.06, LEAF_THICK / 2.0 + 0.008), mats.iron)
		for f in [-1.0, 1.0]:      # its ring by the meeting edge, both faces
			var ring := TorusMesh.new()
			ring.inner_radius = 0.045
			ring.outer_radius = 0.062
			ring.rings = 20
			ring.ring_segments = 8
			Castle.part(hinge, ring, mats.brass, Vector3(long - 0.16, 1.1, f * (LEAF_THICK / 2.0 + 0.012))).rotation.x = PI / 2.0
		for m in hinge.find_children("*", "MeshInstance3D", true, false):
			m.layers = layers
		great_leaves.append(hinge)
		var foot := Vector2(hinge.global_position.x, hinge.global_position.z)
		var tip := hinge.global_transform * Vector3(long, 0, 0)
		segs.append([foot, Vector2(tip.x, tip.z)])
	fill.layers = layers
	# you walk round the leaves, not through them
	Castle.set_floor(room, 0, false, func(p: Vector2) -> bool:
		for sg in segs:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])) < 0.24:
				return true
		return false)

# --- picture lamps over the bookcases (design bible row 69)

## Small shaded lamps over single bays of the north wall's bookcases and the galleries', so that by night the shelves
## have shape: wall -> [the bay's middle along it, the lamp's height]. Bays beside a door or the nook are left alone.
const LAMPS := {
	"north": [[-6.75, 3.2], [-2.25, 3.2], [2.25, 3.2], [6.75, 3.2], [-2.25, 8.0], [2.25, 8.0], [6.75, 8.0], [-6.75, 11.73], [-2.25, 11.73], [2.25, 11.73], [6.75, 11.73]],
	"east": [[2.3, 8.0], [8.3, 8.0], [3.8, 11.73], [8.3, 11.73]],
	"west": [[2.3, 8.0], [8.3, 8.0], [3.8, 11.73], [8.3, 11.73]],
	"south": [[-5.25, 8.0], [3.75, 8.0]],
}
## each wall's uprights: where their fronts stand, and the way a lamp on them faces
const CASES := {"north": [10.96, PI], "south": [-1.06, 0.0], "east": [8.66, -PI / 2.0], "west": [-8.66, PI / 2.0]}
const SHADE := "n371"       # a reading lamp's green shade and its brass stem: the picture lamps are made of the same
const STEM := "n370"
const LAMP_LIGHT := {"night": 3.2, "gold": 0.9}
var lamp_lights := []       # one soft light under each shade
var lamp_pieces := []       # the lamps themselves, drawn together
var lamp_bulb: StandardMaterial3D

func _picture_lamps() -> void:
	var made := Node3D.new()
	made.name = "picture lamps"
	room.add_child(made)
	var pieces := Node3D.new()
	made.add_child(pieces)
	var shade: Material = room.nodes[SHADE].mesh.surface_get_material(0)
	var brass: Material = room.nodes[STEM].mesh.surface_get_material(0)
	lamp_bulb = Castle.plain(Color(1.0, 0.76, 0.44), 0.6, 3.0)
	# the table lamp's shade, drawn out sideways into a hood
	var hood := Castle.lathe([Vector2(0.16, 0.0), Vector2(0.163, 0.01), Vector2(0.15, 0.034), Vector2(0.064, 0.134), Vector2(0.032, 0.147), Vector2(0.0, 0.15)])
	var arm := PackedVector3Array()
	for k in 11:
		arm.append(Vector3(0, 0.0, 0.012).bezier_interpolate(Vector3(0, 0.12, 0.02), Vector3(0, 0.15, 0.15), Vector3(0, 0.06, 0.17), k / 10.0))
	var bow := Castle.tube(arm, 0.008)
	# a thin brass rod from upright to upright carries each one
	var rail := Castle.tube(PackedVector3Array([Vector3(-0.71, 0, 0.008), Vector3(0.71, 0, 0.008)]), 0.008)
	var plate := Castle.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.03, 0.012), Vector2(0.012, 0.018), Vector2(0, 0.019)])
	var knob := Castle.lathe([Vector2(0.008, 0.0), Vector2(0.015, 0.011), Vector2(0.012, 0.022), Vector2(0, 0.027)])
	var bar := Castle.tube(PackedVector3Array([Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0)]), 0.014)
	for wall in LAMPS:
		var face: Array = CASES[wall]
		for l in LAMPS[wall]:
			var g := Node3D.new()
			g.position = Vector3(l[0], l[1], face[0]) if wall in ["north", "south"] else Vector3(face[0], l[1], l[0])
			g.rotation.y = face[1]
			pieces.add_child(g)
			Castle.part(g, rail, brass)
			Castle.part(g, plate, brass, Vector3(0, 0, 0.002)).rotation.x = PI / 2.0
			Castle.part(g, bow, brass)
			Castle.part(g, hood, shade, Vector3(0, -0.02, 0.17)).scale = Vector3(1.5, 0.58, 0.68)
			Castle.part(g, knob, brass, Vector3(0, 0.064, 0.17))
			Castle.part(g, bar, lamp_bulb, Vector3(0, -0.024, 0.17))
			var light := SpotLight3D.new()
			made.add_child(light)
			light.global_position = g.to_global(Vector3(0, -0.03, 0.2))
			# down and back to the shelves, which stand 34 cm behind the uprights' fronts
			light.look_at(g.to_global(Vector3(0, -1.05, -0.34)), Vector3.UP)
			light.light_color = Color(1.0, 0.7, 0.42)
			light.light_specular = 0.2
			light.spot_range = 2.8
			light.spot_angle = 58.0
			light.spot_attenuation = 1.0
			light.spot_angle_attenuation = 1.2
			lamp_lights.append(light)
	var list := pieces.find_children("*", "MeshInstance3D", true, false)
	for m in list:      # small things up on the shelves: the room's lamps need not draw them into their shadows
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp_pieces = Castle.merge(made, list)
	pieces.free()

func _lamps_for(id: String) -> void:
	var at := "gold" if id == "gold" else "night"
	for l in lamp_lights:
		l.light_energy = LAMP_LIGHT[at] * room.tune.light
	if lamp_bulb != null:
		lamp_bulb.emission_energy_multiplier = 3.0 if at == "night" else 1.0

func mood(id: String) -> void:
	weather = id
	_lamps_for(id)
	# by night the fill carries the shelves: the white light that did (wing_mend.gd _window_light) now stops at the walls
	room.tune.ambient = room.TUNE.library.ambient * (1.0 if id == "gold" else 22.0)
	room._ambient()
	if id == "storm":
		next_flash = minf(next_flash, 4.0)

## the rug by the hearth is wool underfoot
func step_sound(p: Vector2, level: int) -> Array:
	return ["../footstep_rug_%d", 4] if level == 0 and rug.has_point(p) else []

func _voice(v: String) -> void:
	heard[v] = heard.get(v, 0) + 1
	if Slot.testing(self):
		print("VOICE %s at %.1f s" % [v, clock])
	var spot: Vector3 = PLACE[v][rng.randi() % PLACE[v].size()]
	if nook and v == "candle pop":
		spot = Vector3(10.5, 6.5, 6.8)
	var count := rng.randi_range(4, 9) if v == "distant steps" else 1
	for i in count:
		var files: Array = VOICES[v][0]
		var s := AudioStreamPlayer3D.new()
		s.bus = &"Library"
		s.stream = pop if files.is_empty() else load(room.wing_sound(files[rng.randi() % files.size()]))
		s.volume_db = linear_to_db(VOICES[v][3]) + 10.0 - (6.0 if nook else 0.0)
		s.unit_size = 7.0
		s.max_db = -6.0
		s.pitch_scale = rng.randf_range(0.93, 1.07) * (1.15 if v == "creak" else 1.0)
		s.position = spot + Vector3(i * 0.7, 0, 0)
		add_child(s)
		s.finished.connect(s.queue_free)
		s.play()
		if count > 1:
			await get_tree().create_timer(rng.randf_range(0.48, 0.6)).timeout

func _air(dt: float) -> void:
	var me: Camera3D = room.player
	nook = me.level == 1 and me.position.x > 9.0
	for v in due:
		due[v] -= dt
		if due[v] > 0.0:
			continue
		var gap: Array = NOOK.get(v, []) if nook else [VOICES[v][1], VOICES[v][2]]
		if gap.is_empty():
			due[v] = 5.0         # not in the nook: ask again later
			continue
		due[v] = rng.randf_range(gap[0], gap[1])
		if v != "owl" or weather == "drizzle":
			_voice(v)
	# the fire, the clock and the rain by how far you are from the hearth, the clock and the windows
	for b in room.air.beds if room.air != null else []:
		var l = b[0]
		if not is_instance_valid(l) or l.stream == null:
			continue
		if not l.has_meta("db"):
			for e in room.AMBIENT.library.values().reduce(func(a, x): return a + x, []):
				if room.wing_sound(e[0]) == b[1]:
					l.set_meta("db", e[1])
		var file: String = l.stream.resource_path.get_file()
		var k := 1.0
		if file.begins_with("fire"):
			k = 2.35 / (1.0 + me.position.distance_to(HEARTH) * 0.45) * (0.3 if nook else 1.0)
		elif file.begins_with("clock"):
			k = 2.8 / (1.0 + me.position.distance_to(CLOCK) * 0.6) * (0.3 if nook else 1.0)
		elif file.begins_with("rain"):
			k = 1.6 / (1.0 + maxf(0.0, 11.3 - me.position.z) * 0.12) * (0.25 if nook else 1.0)
		l.volume_db = lerpf(l.volume_db, l.get_meta("db", -12.0) + linear_to_db(maxf(k, 0.02)), minf(1.0, dt * 3.0))
	# a storm's lightning through the tall windows, and its thunder after
	if weather == "storm":
		next_flash -= dt
		if next_flash < 0.0:
			next_flash = rng.randf_range(9.0, 24.0)
			flash = Settings.strike()
			var far_ := rng.randf()
			get_tree().create_timer(1.5 + far_ * 6.0).timeout.connect(_thunder.bind(far_))
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * (7.0 if flash > 0.5 else 2.2))
		for w in room.windows:
			w.set_shader_parameter("uFlash", flash)
	for f in flames:
		var l: Light3D = f[0]
		if not l.visible or room.plays.any(func(p): return p.lights.has(f[2])):
			continue
		var k := 1.0 + 0.07 * sin(clock * 6.0 + f[1]) + 0.04 * sin(clock * 13.0 + f[1])
		if l.omni_range > 20.0:
			k = 1.0 + 0.1 * sin(clock * 11.3) + 0.07 * sin(clock * 23.7 + 1.0)
		l.light_energy = l.get_meta("energy", l.light_energy) * k

func _thunder(far_: float) -> void:
	heard["thunder"] = heard.get("thunder", 0) + 1
	room.sfx("weather/thunder_far" if far_ > 0.66 else ("weather/thunder_mid" if far_ > 0.3 else "weather/thunder_near"), 0, -4.0 - far_ * 5.0, 1.0 - far_ * 0.15)

func _process(dt: float) -> void:
	clock += dt
	_air(dt)
	var where := "the second gallery" if room.player.level == 1 else "the library floor"
	if not room.player.ride.is_empty() and room.player.seat.is_empty():
		where = "on the spiral stair"
	elif nook:
		where = "the Lantern Nook"
	room.title_label.text = room.data.title + "
" + where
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
	# every voice within 130 seconds, and a storm's lightning with its thunder
	room.set_mood(0)
	heard = {}
	due.owl = 1.0
	var from := clock
	while clock - from < 130.0 and VOICES.keys().any(func(v): return not heard.has(v)):
		await t.wait(1.0)
	for v in VOICES:
		t.ok("heard within 130 s: " + v, heard.has(v), heard.get(v, 0))
	room.set_mood(2)
	from = clock
	var lit_up := false
	while clock - from < 20.0 and not (lit_up and heard.has("thunder")):
		await t.frames(1)
		if not lit_up and flash > 0.1:
			lit_up = true
			heard.erase("thunder")      # an earlier storm's may still have been on its way
	t.ok("lightning, and thunder after it", lit_up and heard.has("thunder"), heard)
	room.set_mood(1)
	await _check_lamps(t)
	t.ok("the rug is soft underfoot", not step_sound(Vector2(-5.0, 5.0), 0).is_empty() and step_sound(Vector2(0, 0.8), 0).is_empty(), rug)
	await t.tap(KEY_J)
	await t.wait(0.3)
	t.ok("J opens the journal", room.panel.visible and room.page.text.contains("tiny wren"))
	await t.shot("journal")
	await t.tap(KEY_J)

func _check_lamps(t: Node) -> void:
	var places := []
	for wall in LAMPS:
		for l in LAMPS[wall]:
			places.append([wall, l[0], l[1]])
	t.ok("a picture lamp and its light over each chosen bay", lamp_lights.size() == places.size() and places.size() >= 16 and places.size() <= 24, [lamp_lights.size(), places.size()])
	# the uprights stand 1.5 m apart, from -7.5 along the long walls and from 0.05 along the sides
	var off := places.filter(func(p): return absf(fposmod(p[1] - (-6.75 if p[0] in ["north", "south"] else 0.8) + 0.75, 1.5) - 0.75) > 0.01)
	t.ok("each hangs over the middle of a bay", off.is_empty(), off)
	# [wall, the door's middle, the floor it is on]: Elenwë's, the Study's, Charms, the nook's bookcase
	var barred := places.filter(func(p): return [["north", -7.3, 4.8], ["south", -2.2, 4.8], ["west", 6.2, 4.8], ["east", 6.8, 4.8]].any(
		func(d): return p[0] == d[0] and absf(p[1] - d[1]) < 1.2 and p[2] > d[2] and p[2] < d[2] + 4.8))
	t.ok("none hangs over a door", barred.is_empty(), barred)
	t.ok("they are well above your head", places.all(func(p): return p[2] - 4.8 * floorf(p[2] / 4.8) > 2.0), places.map(func(p): return p[2]))
	var triangles := 0
	for m in lamp_pieces:
		triangles += m.mesh.get_faces().size() / 3
	t.ok("they are drawn together, rounded and within the budget", lamp_pieces.size() <= 4 and triangles > 300 * places.size() and triangles <= 2500 * places.size(), "%d meshes, %d triangles" % [lamp_pieces.size(), triangles])
	t.ok("they wear the reading lamps' shade and brass", lamp_pieces.any(func(m): return m.material_override == room.nodes[SHADE].mesh.surface_get_material(0)) and lamp_pieces.any(func(m): return m.material_override == room.nodes[STEM].mesh.surface_get_material(0)))
	t.ok("they cast and draw no shadows", lamp_pieces.all(func(m): return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) and lamp_lights.all(func(l): return not l.shadow_enabled))
	var night: float = lamp_lights[0].light_energy
	room.set_mood(3, true)
	await t.frames(3)
	var gold: float = lamp_lights[0].light_energy
	room.set_mood(1, true)
	await t.frames(3)
	t.ok("they burn warm by night, and low in the golden hour", night > 0.5 and gold > 0.05 and gold < night * 0.5 and lamp_lights.all(func(l): return is_equal_approx(l.light_energy, night) and l.light_color.r > l.light_color.b * 1.5), [night, gold])
