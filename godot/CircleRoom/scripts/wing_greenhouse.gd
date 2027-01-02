extends Node3D
## The greenhouse's living parts (web/towers/greenhouse.js and greenhouse-interior.js): herb beds that grow, drink and
## are gathered, the watering can in your hand, the brass mister, Gerald (who minds whether you wear gloves), and the
## storm flower whose light shows the way through the ivy. The words and the rules are the web room's own.

const KINDS := ["moonmint", "sunsage", "thornthyme", "snapdragon"]
const NAMES := {"moonmint": "moonmint", "sunsage": "sunsage", "thornthyme": "thornthyme", "snapdragon": "snapdragon petals"}
const AFTER := {"moonmint": "It smells like cold air and peppermint.", "sunsage": "Your fingers smell of summer afternoons.",
	"thornthyme": "It scratches politely through the gloves.", "snapdragon": "It grumbles in your fist, then goes quiet."}
const SNAPS := ["A snapdragon snaps at your fingers and misses by a whisker. Gloves, perhaps.", "Nip! A tiny set of petal teeth, a tiny huffy noise. Tobiah’s sign did say gloves."]
const GLOVED := ["Gerald leans into it and makes a sound like a happy bellows.", "Gerald burps a small cloud of pollen and looks very pleased with himself.", "Gerald gently takes your glove, considers it, and gives it back."]
const BARE := ["SNAP. Gerald shuts like a handbag a hair from your fingers. He seems to find this very funny.", "Gerald nibbles your sleeve. “Gloves,” says the label, in smaller print."]
const BED_AT := [245.0, 309.0, 90.0, 172.0]   # the middle of each bed, compass degrees

var room: Node3D
var named: Dictionary
var things := {}        # what -> thing index
var beds := []          # {kind, ripe, wet, nipped}
var bag := {"moonmint": 0, "sunsage": 0, "thornthyme": 0, "snapdragon": 0}
var gloves := false
var can := false
var held: Node3D
var pour := 0.0
var pour_bed := -1
var mist_t := 0.0
var snap := 0.0
var bloom := 0.0
var stormy := false
var rainy := false
var wet_k := 0.0
var revealed := 0.0
var found_flower := false
var way_shown := false      # the crawlway has been shown to you some other way than the weather (a self-check puts you in the room with no way in: castle_check.gd ungate)
var came_shown := false      # came in by the crawlway's door: its ivy was drawn back once, on arrival
var told := false
var clock := 0.0
var next_bolt := 6.0
var flash := 0.0
var rng := RandomNumberGenerator.new()
var drops: MultiMeshInstance3D
var mist: MultiMeshInstance3D
var streaks := MeshInstance3D.new()
var streak_mat := StandardMaterial3D.new()
var rain_seeds := []
var own_mats := {}

## the way out is shown (the room is entered from the Great Stair, so a visitor always has it; a check that starts in the room asks)
func show_way() -> void:
	way_shown = true

## found on an earlier visit: the crawlway stays shown, and nothing is told twice
func recalled() -> void:
	found_flower = room.secrets.keys().any(func(s): return "blooms only in thunder" in s)
	told = room.secrets.keys().any(func(s): return "twelve herbs" in s)

func setup(r: Node3D) -> void:
	room = r
	named = room.data.named
	rng.seed = 11
	room.ready.connect(_iron, CONNECT_ONE_SHOT)      # once the castle has put its painted looks on (Castle.enter)
	for i in room.data.ix.size():
		var label: String = room.data.ix[i].label
		for k in 4:
			if label.contains("the %s bed" % KINDS[k]) or label.contains("The %s bed" % KINDS[k]):
				things[i] = k
		if label.contains("watering can"):
			things[i] = "can"
		elif label.contains("Gerald"):
			things[i] = "gerald"
		elif label.contains("mister"):
			things[i] = "mister"
		elif label.contains("thick gloves"):
			things[i] = "gloves"
		elif label.contains("planting notes"):
			things[i] = "notes"
		elif label.contains("grey bud") or label.contains("glowing flower"):
			things[i] = "flower"
		elif label.contains("Crawl through"):
			things["crawl"] = i
		elif label == "Stand up":
			room.data.ix[i].steps = []     # E or a step gets you up here
	for k in 4:
		var ripe := []
		for i in 5:
			ripe.append(0.9 if i < 3 else 0.3 + rng.randf() * 0.3)
		beds.append({"kind": KINDS[k], "ripe": ripe, "wet": 0.3 if k == 0 else 0.0, "nipped": 0})
	# these are moved from here now
	var mine := {}
	for key in ["plots", "upperJaw", "lowerJaw", "geraldHead", "gerald", "petalPivots", "petals", "trail"]:
		var v = named.get(key, [])
		for n in (v if v is Array else [v]):
			mine[n] = true
	for n in mine:
		room.sways.erase(n)
	room.spins = room.spins.filter(func(s): return not mine.has(s.id))
	# the can in your hand is a second copy of the one by the wall
	var rest := _can_rest()
	if rest != null:
		# the web page hides the spot with the can, so it could never be put back there: here its place still takes it
		for c in rest.find_children("*", "MeshInstance3D", true, false):
			c.set_meta("aim_hidden", true)
		held = rest.duplicate()
		held.visible = false
		room.player.add_child(held)
		held.transform = Transform3D(Basis.from_euler(Vector3(0.08, -0.6, 0)).scaled(Vector3.ONE * 0.9), Vector3(0.3, -0.3, -0.55))
		for c in held.find_children("*", "MeshInstance3D", true, false):
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops = room.dots(48, room.point_material(0.06, true, Vector3(0.75, 0.89, 1.0), 0.8))
	mist = room.dots(150, room.point_material(0.2, true, Vector3(0.87, 0.95, 0.94), 0.0))
	for d in [drops, mist]:
		for i in d.multimesh.instance_count:
			d.multimesh.set_instance_color(i, Color.WHITE)
		d.visible = false
		add_child(d)
	var seeds := RandomNumberGenerator.new()
	seeds.seed = 7
	for i in 420:
		var a := seeds.randf() * TAU
		var d := sqrt(seeds.randf()) * 9.0
		rain_seeds.append(Vector3(cos(a) * d, seeds.randf() * 11.0, sin(a) * d))
	streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streaks.mesh = ImmediateMesh.new()
	streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streaks)
	_labels()

func _node(key: String, i := -1) -> Node3D:
	var v = named.get(key, "")
	if i >= 0:
		v = v[i] if v is Array and i < v.size() else ""
	return room.nodes.get(v)

func _thing(what: String) -> int:
	for i in things:
		if i is int and str(things[i]) == what:
			return i
	return -1

func _can_rest() -> Node3D:
	var i := _thing("can")
	return room.nodes.get(room.data.ix[i].get("root", "")) if i >= 0 else null

func owns(i: int) -> bool:
	return things.has(i)

func mood(id: String) -> void:
	stormy = id == "storm"
	rainy = id == "rain"
	room.Mend.outside(room, id)

func used(_i: int, _step: Dictionary) -> void:
	pass

func _ripe(b: Dictionary) -> Array:
	return range(5).filter(func(i): return b.ripe[i] > 0.7)

func total() -> int:
	return bag.values().reduce(func(a, v): return a + v, 0)

func _labels() -> void:
	for i in things:
		if not i is int:
			continue
		var what = things[i]
		if what is int:
			var b: Dictionary = beds[what]
			var nm: String = b.kind + " bed"
			if can:
				room.labels[i] = "The %s is already soaked" % nm if b.wet > 0.8 else "Water the " + nm
			else:
				room.labels[i] = "The %s: nothing ripe yet (it wants water)" % nm if _ripe(b).is_empty() else "Gather %s from the %s" % [NAMES[b.kind], nm]
		elif what == "can":
			room.labels[i] = "Put the watering can back" if can else "Pick up the watering can"
		elif what == "gerald":
			room.labels[i] = "Scratch Gerald behind the lobes" if gloves else "Pet Gerald (bare-handed)"
		elif what == "mister":
			room.labels[i] = "The mister is running" if mist_t > 0.0 else "Turn the brass mister on"
		elif what == "gloves":
			room.labels[i] = "Hang the gloves back up" if gloves else "Put on the thick gloves"
		elif what == "flower":
			room.labels[i] = "Look closely at the glowing flower" if bloom > 0.6 else "A closed grey bud"

func take(i: int) -> void:
	var what = things[i]
	if what is int:
		_bed(what)
	elif what == "can":
		_toggle_can()
	elif what == "gerald":
		snap = 1.0
		room.sfx("foley/wardrobe_door", 0, -5.0, 1.7)
		room.say((GLOVED if gloves else BARE).pick_random(), 4.5)
	elif what == "gloves":
		gloves = not gloves
		room.sfx("foley/cloth_blanket_1", 2, -4.0, 1.0)
		room.say("You pull on the thick leather gloves. The plants seem to relax, a little." if gloves else "You hang the gloves back on their hook. Gerald’s head turns to watch.", 4.0)
	elif what == "mister":
		_mister(i)
	elif what == "notes":
		_notes(i)
	elif what == "flower":
		if bloom > 0.6:
			room.sfx("candle/wick_catch", 0, -6.0, 1.0)
			if not found_flower:
				found_flower = true
				room._event({"type": "secret", "text": "✦ Secret found: a flower that blooms only in thunder. Its light draws a path to a hidden crawlway."})
			else:
				room.say("The flower hums quietly. Its light leans toward the wall, where the ivy has parted.", 4.0)
		else:
			room.say("A tight grey bud on a thin stem. A tag in Juniper’s hand reads: “Waiting for weather.”", 4.0)
	_labels()

func _bed(k: int) -> void:
	var b: Dictionary = beds[k]
	if can:
		_water(k)
		return
	var ready_ := _ripe(b)
	if ready_.is_empty():
		room.say("The soil is pale and thirsty. A watering can would help." if b.wet < 0.55 else "Still growing. Give it a minute and some patience.", 3.6)
		return
	if b.kind == "snapdragon" and not gloves:
		b.nipped += 1
		room.say(SNAPS[b.nipped % 2], 4.0)
		room.sfx("foley/cloth_blanket_1", 2, -12.0, 2.0)
		return
	var count := mini(ready_.size(), 2 + rng.randi() % 2)
	for j in count:
		b.ripe[ready_[j]] = 0.12
	bag[b.kind] += count
	room.sfx("paper/paper_handle", 0, -6.0, 1.4)
	room.say("You gather %d %s of %s. %d in the satchel. %s" % [count, "sprig" if count == 1 else "sprigs", NAMES[b.kind], total(), AFTER[b.kind]], 4.5)
	if total() >= 12 and not told:
		told = true
		room._event({"type": "secret", "text": "✦ Secret found: twelve herbs gathered. Tobiah will notice the empty beds and pretend not to."})

func _toggle_can() -> void:
	if not room.player.seat.is_empty():
		return
	can = not can
	if held != null:
		held.visible = can
		_can_rest().visible = not can
	room.sfx("foley/drawer_open", 0, -10.0, 1.8)
	room.say("Copper, heavy with water, the rose a little green. Aim it at a bed." if can else "You set the can down, spout to the wall, as Tobiah likes it.", 3.6)

func _water(k: int) -> void:
	if pour > 0.0:
		return
	var b: Dictionary = beds[k]
	if b.wet > 0.8:
		room.say("It is already soaked. The soil is the colour of strong tea.", 3.6)
		return
	pour = 1.0
	pour_bed = k
	room.sfx("tea/tea_pour", 0, -5.0, 1.1)

func _mister(i: int) -> void:
	if mist_t > 0.0:
		room.say("The brass pipes hiss. Give it a moment; it was Tobiah’s grandmother’s idea of patience.", 4.0)
		return
	mist_t = 11.0
	for b in beds:
		b.wet = minf(1.0, b.wet + 0.7)
	room.mime(i, 0)      # the valve wheel turns as it did on the web
	room.sfx("foley/rocking_chair_creak_1", 3, -9.0, 1.5)
	get_tree().create_timer(0.5).timeout.connect(room.sfx.bind("tea/tea_pour", 0, -9.0, 2.2))
	room.say("The ring of brass nozzles coughs, then breathes out a fine mist. Every bed drinks it in.", 4.5)
	room._event({"type": "secret", "text": "✦ Secret found: the brass misting system, older than the dome it hangs from."})

func _notes(i: int) -> void:
	var step: Dictionary = room.data.ix[i].steps[0]
	for e in step.events:
		if e.type == "read":
			var text: String = e.pages[0]
			var from := text.find("Satchel:")
			var to := text.find("\n", from)
			if from >= 0:
				var line := "Satchel: moonmint %d, sunsage %d, thornthyme %d, snapdragon petals %d." % [bag.moonmint, bag.sunsage, bag.thornthyme, bag.snapdragon]
				text = text.left(from) + line + (text.substr(to) if to >= 0 else "")
			room.sfx("paper/paper_handle", 0, -6.0, 1.0)
			room.read([text])

## the web's iron (greenhouse.js ironM: #23282b, metal .6) is lit there by its sky; Godot has no reflection probe here
## (bible row 45), so a metal that dark drew as a black hole: the crank's backplate, the plaques, the ribs (IC-7). Painted
## wrought iron instead: a little lighter, hardly metal, so the lamps and the grey sky catch its edges
const IRON := Color(0.40, 0.42, 0.43)
## the web's rain on the glass: one 256-pixel picture laid only 3 to 7 times round a dome 10 m across, so every drop
## drew a hand wide, as white blobs and squiggles over the view (IC-20). Laid four times finer and fainter: drops
## a few centimetres across, the forest still seen through them
const GLASS_RAIN := ["n1566", "n1567", "n1568"]
const RAIN_FINER := 4.0
const RAIN_FAINTER := 0.55

func _iron() -> void:
	for n in GLASS_RAIN:
		var g: MeshInstance3D = room.nodes.get(n)
		var look = g.get_active_material(0) if g != null else null
		if look is BaseMaterial3D:
			look.uv1_scale *= Vector3(RAIN_FINER, RAIN_FINER, 1.0)
			look.albedo_color = look.albedo_color * RAIN_FAINTER
	var done := {}
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			var look = m.get_active_material(s)
			if not look is StandardMaterial3D or done.has(look):
				continue
			var c: Color = look.albedo_color
			if look.metallic > 0.4 and c.r < 0.2 and c.g < 0.2 and c.b < 0.2 and look.albedo_texture == null:
				done[look] = true
				look.albedo_color = IRON
				look.metallic = 0.15
				look.roughness = 0.6

func _material(node: Node3D) -> StandardMaterial3D:
	if not node is MeshInstance3D:
		return null
	if not own_mats.has(node):
		var m = node.get_active_material(0)
		if not m is StandardMaterial3D:
			return null
		own_mats[node] = m.duplicate()
		node.set_surface_override_material(0, own_mats[node])
	return own_mats[node]

func _process(dt: float) -> void:
	clock += dt
	var t := clock
	wet_k += ((1.0 if stormy or rainy else 0.0) - wet_k) * minf(1.0, dt * 1.2)
	_beds(dt, t)
	_watering(dt, t)
	_misting(dt, t)
	_gerald(dt, t)
	_flower(dt, t)
	_rain(dt, t)
	_labels()

func _beds(dt: float, t: float) -> void:
	for bi in 4:
		var b: Dictionary = beds[bi]
		b.wet = maxf(0.0, b.wet - dt / 170.0)
		var soil := _material(_node("soils", bi))
		if soil != null:
			soil.albedo_color = Color("#6a4c2e").lerp(Color("#241811"), minf(1.0, b.wet))
		for i in 5:
			b.ripe[i] = minf(1.0, b.ripe[i] + dt * 0.016 * (0.15 + b.wet))
			var plant := _node("plots", bi * 5 + i)
			if plant == null:
				continue
			if not plant.has_meta("turn"):
				plant.set_meta("turn", plant.rotation.y)
			var r: float = b.ripe[i]
			plant.rotation = Vector3(0, plant.get_meta("turn"), sin(t * 1.3 + i + bi) * 0.02 * (1.0 + wet_k * 0.6))
			plant.scale = Vector3.ONE * (0.45 + 0.65 * r)
			var flowers := _node("flowers", bi * 5 + i)
			if flowers != null:
				flowers.visible = r > 0.62

func _watering(dt: float, t: float) -> void:
	drops.visible = pour > 0.0
	if pour <= 0.0 or held == null:
		return
	pour = maxf(0.0, pour - dt / 2.0)
	var k := 1.0 - pour
	var tip := -sin(minf(1.0, k * 4.0) * 1.2) * 0.7 * (1.0 if k < 0.85 else (1.0 - k) / 0.15)
	held.rotation = Vector3(0.08, -0.6, tip)
	var from := held.global_transform * Vector3(0.36, 0.3, 0)
	var a := deg_to_rad(BED_AT[pour_bed])
	var to := Vector3(sin(a) * 3.9, 0.55, -cos(a) * 3.9)
	for i in 48:
		var u := fmod(t * 1.7 + i / 48.0, 1.0)
		var at := Vector3(lerpf(from.x, to.x, u * 0.85) + sin(i * 7.0) * 0.02, lerpf(from.y, to.y, u * u), lerpf(from.z, to.z, u * 0.85) + cos(i * 5.0) * 0.02)
		drops.multimesh.set_instance_transform(i, Transform3D(Basis(), at))
	if pour == 0.0:
		beds[pour_bed].wet = 1.0
		room.say("You water the %s bed. The soil darkens and the leaves lift, grateful." % beds[pour_bed].kind, 4.0)

func _misting(dt: float, t: float) -> void:
	mist_t = maxf(0.0, mist_t - dt)
	mist.visible = mist_t > 0.0
	if not mist.visible:
		return
	(mist.material_override as ShaderMaterial).set_shader_parameter("opacity", 0.5 * maxf(0.0, minf(1.0, minf(mist_t / 1.5, (11.0 - mist_t) / 0.8))))
	for i in 150:
		var n := deg_to_rad(i % 12 * 30.0 + 15.0)
		var ph := fmod(t * 0.55 + i * 0.6180339, 1.0)
		var nz := Vector2(sin(n), -cos(n)) * (5.0 - 0.16)
		var a := atan2(nz.y, nz.x)
		var rr := nz.length() - ph * 1.2 * (0.5 + (i * 7 % 10) / 10.0)
		mist.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * rr + sin(i * 3.7) * 0.12 * ph,
			3.05 - ph * ph * 2.6 + (i * 5 % 7) * 0.01, sin(a) * rr + cos(i * 2.9) * 0.12 * ph)))

func _gerald(dt: float, t: float) -> void:
	snap = maxf(0.0, snap - dt * 2.2)
	var open := 0.55 + sin(t * 1.3) * 0.09 - snap * 0.6
	var upper := _node("upperJaw")
	var lower := _node("lowerJaw")
	if upper != null and lower != null:
		upper.rotation = Vector3(-open * 0.9, 0, 0)
		lower.rotation = Vector3(PI + open * 0.35, 0, 0)
	var head := _node("geraldHead")
	if head != null:
		head.rotation = Vector3(0.2, 0, sin(t * 0.8) * 0.05)
	var body := _node("gerald")
	if body != null:
		body.rotation.y = sin(t * 0.35) * 0.08

func _flower(dt: float, t: float) -> void:
	bloom += ((1.0 if stormy else 0.0) - bloom) * minf(1.0, dt * 0.6)
	for i in 8:
		var pivot := _node("petalPivots", i)
		var petal := _node("petals", i)
		if pivot == null or petal == null:
			continue
		pivot.rotation.x = lerpf(0.0, 1.0, bloom)
		petal.scale = Vector3(lerpf(0.05, 0.09, bloom), 0.14, 0.03)
		var m := _material(petal)
		if m != null:
			m.albedo_color = Color(lerpf(0.55, 0.75, bloom), lerpf(0.56, 0.92, bloom), lerpf(0.6, 1.0, bloom))
			m.emission_enabled = true
			m.emission = Color("#7ae0ff")
			m.emission_energy_multiplier = bloom * (1.3 + sin(t * 3.0 + i) * 0.25)
	var core := _node("budCore")
	if core != null:
		core.visible = bloom > 0.5
	var light: Light3D = room.lights.get(named.get("budLight", ""))
	if light != null:
		light.light_energy = bloom * (1.1 + sin(t * 3.0) * 0.2 + flash * 2.0)
		light.visible = light.light_energy > 0.01
	# the crawlway is a secret of the storm flower, but if you came in by it (the Great Stair's arch walks you out of it)
	# it is the way you came, and stays shown: nobody is shut in a room whose only door hides behind the weather
	var came_by_it: bool = way_shown or str(room.get_viewport().get_meta("castle_arrived", "")) == "greenhouse/baths"
	if came_by_it and not came_shown:
		came_shown = true
		revealed = 1.0      # already open when you step in: the ivy does not slide back in front of you
	revealed += ((1.0 if bloom > 0.6 or found_flower or came_by_it else 0.0) - revealed) * minf(1.0, dt * 1.5)
	for n in named.get("reveal", []):
		if room.nodes.has(n):
			room.nodes[n].visible = revealed > 0.5
	var ivy := _node("ivy")
	if ivy != null:
		ivy.position.y = revealed * 0.85
		ivy.visible = revealed < 0.98
	if things.has("crawl"):
		room.enabled[things.crawl] = revealed >= 0.9
	for i in named.get("trail", []).size():
		var light_ := _node("trail", i)
		if light_ != null:
			light_.visible = bloom > 0.45
			light_.position.y = 0.06 + sin(t * 2.0 + i) * 0.025

# rain outside the dome, and lightning in a storm
func _rain(dt: float, t: float) -> void:
	var heavy := 1.0 if stormy else (0.5 if rainy else 0.0)
	streaks.visible = heavy > 0.0
	var im: ImmediateMesh = streaks.mesh
	im.clear_surfaces()
	if streaks.visible:
		streak_mat.albedo_color = Color(0.72, 0.83, 0.93, 0.5 * maxf(heavy, 0.8 if rainy else 0.0))
		im.surface_begin(Mesh.PRIMITIVE_LINES, streak_mat)
		for s in rain_seeds:
			var y := fposmod(s.y - t * 14.0, 11.0) - 0.5
			im.surface_add_vertex(Vector3(s.x, y, s.z))
			im.surface_add_vertex(Vector3(s.x - 0.1, y + 0.55, s.z))
		im.surface_end()
	if stormy:
		next_bolt -= dt
		if next_bolt < 0.0:
			next_bolt = 9.0 + randf() * 14.0
			flash = (0.7 + randf() * 0.3) * Settings.strike()
			var after := randf_range(3.0, 10.0)      # the nearer, the sooner (design bible section 10)
			get_tree().create_timer(after).timeout.connect(room.sfx.bind("weather/thunder_" + ("near" if after < 5.0 else ("mid" if after < 8.0 else "far")), 0, -8.0, 1.0))
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 2.6)
		room.env.ambient_light_energy = 1.0 + (flash if flash > 0.55 else flash * flash * 0.6) * 3.0
		room.get_meta("outside").set_shader_parameter("uFlash", flash)

func check(t: Node) -> void:
	room.set_mood(0)
	var looked := {}
	for i in things:
		if i is int:
			looked[str(things[i])] = i
			t.ok("can be looked at: " + str(room.labels[i]), t.find_spot(i))
	var use := func(i: int):
		t.find_spot(i)
		await t.frames(2)
		await t.tap(KEY_E)
		await t.wait(0.5)
	await use.call(looked["gerald"])
	t.ok("Gerald snaps at a bare hand", room.toast.text.contains("Gerald"), room.toast.text)
	await use.call(looked["3"])
	t.ok("snapdragons bite bare hands", total() == 0 and room.toast.text.contains("snap") or room.toast.text.contains("Nip"), room.toast.text)
	await use.call(looked["gloves"])
	t.ok("gloves go on", gloves and str(room.labels[looked["gerald"]]).begins_with("Scratch"))
	await use.call(looked["3"])
	t.ok("with gloves the petals are yours", bag.snapdragon > 0, bag)
	for k in 3:
		await use.call(looked[str(k)])
	t.ok("the beds fill the satchel", total() >= 8, bag)
	await use.call(looked["notes"])
	t.ok("the notes count the satchel", room.panel.visible and room.page.text.contains("snapdragon petals %d" % bag.snapdragon))
	await t.shot("notes")
	await t.tap(KEY_E)
	await use.call(looked["can"])
	t.ok("the can is in your hand", can and held.visible)
	var dry: float = beds[1].wet
	await use.call(looked["1"])
	await t.shot("watering")
	await t.wait(2.4)
	t.ok("watering wets the bed", beds[1].wet > 0.8 and beds[1].wet > dry, beds[1].wet)
	await use.call(looked["can"])
	t.ok("the can goes back", not can and not held.visible)
	await use.call(looked["mister"])
	await t.wait(1.0)
	t.ok("the mister runs", mist_t > 0.0 and beds[3].wet > 0.6)
	await t.shot("mist")
	await use.call(looked["flower"])
	t.ok("the bud is closed in fine weather", room.toast.text.contains("grey bud") and not room.enabled[things.crawl])
	room.set_mood(1)
	await t.wait(5.0)
	t.ok("thunder opens the flower and the crawlway", bloom > 0.8 and room.enabled[things.crawl], [bloom, revealed])
	await use.call(looked["flower"])
	t.ok("the storm flower is a secret", found_flower)
	await t.shot("bloom")
	t.ok("the crawlway can be looked at", t.find_spot(things.crawl))
	await t.shot("crawlway")
	room.set_mood(0)
