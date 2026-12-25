extends Node
## Who you meet in the forest (scripts/forest.gd): the graveyard's ghosts and the wisps (the art direction keeps animals
## to banana slugs; owls are a sound only).
##   Wynn: the castle's ghost archivist. By day she is in the Dungeon Archive; from dusk she is here. Her stone is cradled
##   up in the maple's fork (F4) and her glow sleeps there in the small hours; when she wakes she drifts down like a
##   falling leaf and roams the stones. Ask, and she walks with you, lighting the path ahead blue, with a word for each
##   place; she goes back to her maple at dawn or when you let her go.
##   Old Pell the sexton: by the Stump Chapel's door with his lantern from dusk, and in fog. Hints.
##   Tilly: a little ghost who has lost her stuffed rabbit, Mister Buttons. It is in the Elder Cedar's little door.
##   The wisps: ghost lights drifting among the stones, low and lifted, at night. One is caught in a lantern by the gate.

const Folk := preload("res://scripts/folk.gd")
const NpcFigure := preload("res://scripts/npc_figure.gd")
const Residents := preload("res://scripts/residents.gd")
const Journal := preload("res://scripts/journal.gd")
const Mesh_ := preload("res://scripts/forest_mesh.gd")
const World := preload("res://scripts/forest_world.gd")

var host: Node3D
var build
var world
var figs := {}            # id -> Node3D
var lights := {}          # id -> OmniLight3D
var state := {}           # id -> {"at": Vector3, "goal": Vector3, "wait": float, "yaw": float}
var talks := {}           # id -> how many times you have talked this visit
var following := false
var said_places := {}
var wisps: MultiMeshInstance3D
var wisp_lights := []
var jar_orb: MeshInstance3D
var wynn_glow: MeshInstance3D
var path_light: OmniLight3D     # the path ahead lights blue when Wynn walks with you
var descend := 0.0              # > 0 while Wynn drifts down from her fork
var was_present := false
var clock := 0.0
var rng := RandomNumberGenerator.new()
var headless := false

const WYNN_LINES := [
	"Oh! A living person, out here, at this hour. How wonderful. I'm Wynn. I keep the castle's books, and on nights like this I keep these.",
	"Everyone thinks a graveyard is sad. It's a library, really. Every stone is a title, and nobody ever returns anything late.",
	"I sleep up there, in the maple, when the Archive gets too quiet. The trees lifted my stone the year after I died. I've always liked a high shelf.",
	"Somebody leaves me flowers. Every week, for two hundred years. I've never caught them at it. I've decided not to try.",
	"The founders argued about everything, you know. Where the library went, what to call the cat. They're buried in the chapel, still arguing, I expect.",
	"If you're going into the wood, you could take me along. I don't weigh much.",
]
const WYNN_WALK := {
	"circle": "The Moon Circle. When I was alive we came here on midsummer and pretended not to be frightened. Touch the stone at night. Go on. I'll hold your coat.",
	"cedar": "The Elder Cedar. It was old when I was young, and I was young a very long time ago. Someone small lives in that door. Knock first.",
	"bench": "There. The sea, and Corvain's chimneys. You can tell the shops by their smoke: violet's the wand-maker. I used to come all this way just to see it, and then I'd go home and read about it. That's me in one sentence, really.",
	"root": "Mind the steps. A storm threw this old fir over the year I came to the castle. It made a window. I've always thought that was generous of it.",
	"leshen": "We should keep our voices down here. No, I'm not frightened. I'm being polite. It's different.",
	"nook": "Oh, somebody's made a nook! With cushions! I'm going to pretend I'm not jealous. I'm a little jealous.",
	"grave": "Home again. Thank you for the walk. I'll be among the stones if you want me, or up in my maple.",
}
const PELL_LINES := [
	"Evening. Pell, sexton. Was sexton. Still am, I suppose; nobody's told me to stop.",
	"Light a candle for anyone you like. They don't mind whose name's on it. It's the light that counts.",
	"Little Tilly's lost her rabbit again. Last time it was in the owl's tree. Owls are thieves, every one.",
	"That trail note past the Moon Circle is right, you know. Through the ferns. Someone's been reading out there for years.",
	"The trees took the stones, one by one. Nobody planted them that way. We used to tidy. Now we look up.",
	"Wynn's the best of us. Walks the stones every night making sure no one's lonely. She won't tell you that. I'm telling you.",
	"Stand in a mushroom ring at night. No, I won't say what happens. Some things you ought to be surprised by.",
]
const TILLY_ASK := "I've lost Mister Buttons! He's a rabbit. He's got one eye. I think the owl took him to the big old tree with the door in it. Owls are thieves. Mister Pell says so."
const TILLY_THANKS := "MISTER BUTTONS! You found him! Thank you thank you thank you. He says thank you too. He's shy. He's a rabbit."
const TILLY_AFTER := [
	"Mister Buttons says you can visit whenever you like. He's very generous.",
	"We're playing hide and seek. You be it. No, wait, you can't see us when we hide. That's not fair. You're still it.",
	"Do you think the angel is crying because she lost her rabbit too?",
]

func setup(h: Node3D) -> void:
	host = h
	build = h.build
	world = h.world
	rng.seed = 404
	headless = DisplayServer.get_name() == "headless"
	var w: Vector2 = World.WYNN
	_figure("wynn", Vector3(w.x, 0, w.y))
	var door: Vector3 = build.spots.chapel_door
	var out: Vector3 = (door - build.spots.chapel)
	out.y = 0
	_figure("pell", door + out.normalized() * 1.6)
	_figure("tilly", build.spots.angel + Vector3(2.0, 0, -1.0))
	_wisps()
	path_light = OmniLight3D.new()
	path_light.light_color = Color(0.5, 0.75, 1.0)
	path_light.omni_range = 7.0
	path_light.light_energy = 0.0
	host.add_child(path_light)

func _figure(id: String, at: Vector3) -> void:
	var fig: Node3D = null
	if not headless:
		match id:
			"wynn":
				fig = Folk.load_folk("wynn", 1.6, 1.0)
			"pell":
				fig = NpcFigure.build({"base": "man", "height": 1.74, "clothes": "#34343c", "trousers": "#2a2a30", "hair": "#c8c8c0", "beard": "#d0d0c8", "skin": "#c8d4dc", "coat_len": 1.0, "hat": "#2a2a30", "hatstyle": "brim"})
			"tilly":
				fig = NpcFigure.build({"base": "woman", "height": 1.12, "clothes": "#c8d0e8", "hair": "#e0c890", "skin": "#d8e0e8", "girth": 0.85})
		if fig != null:
			Residents.lower_arms(fig)
			if id != "wynn":
				_ghostify(fig)
	if fig == null:
		fig = Node3D.new()      # headless, or a model that is missing: the logic runs all the same
	fig.name = "Ghost_" + id
	host.add_child(fig)
	at.y = world.floor_at(at.x, at.z)
	fig.position = at
	if not headless and fig.get_child_count() > 0:
		var idle := Node.new()
		idle.set_script(preload("res://scripts/npc_idle.gd"))
		fig.add_child(idle)
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 0.8, 1.0)
	l.omni_range = 4.5
	l.light_energy = 0.0
	l.position = Vector3(0, 1.2, 0.3)
	fig.add_child(l)
	if id == "pell":       # his lantern
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.75, 0.45)
		lamp.omni_range = 6.0
		lamp.light_energy = 0.9
		lamp.position = Vector3(0.35, 0.9, 0.2)
		fig.add_child(lamp)
	figs[id] = fig
	lights[id] = l
	state[id] = {"at": at, "goal": at, "wait": rng.randf_range(2.0, 6.0), "home": at}

## the same look as Wynn's (folk.gd _style): never see-through, pale blue, with a faint light of their own
func _ghostify(n: Node) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if m is BaseMaterial3D:
				var bm: BaseMaterial3D = m.duplicate()
				var a := bm.albedo_color
				bm.albedo_color = Color(lerpf(a.r, 0.7, 0.5) * 0.8, lerpf(a.g, 0.85, 0.5) * 0.9, lerpf(a.b, 1.0, 0.5), a.a)
				bm.emission_enabled = true
				bm.emission = Color(0.17, 0.62, 0.82)
				bm.emission_energy_multiplier = 0.18
				mi.set_surface_override_material(s, bm)

func _wisps() -> void:
	# a soft breath of light with a small bright heart, never a hard white ball
	var sph := QuadMesh.new()
	sph.size = Vector2(0.55, 0.55)
	var halo := Gradient.new()
	halo.offsets = PackedFloat32Array([0.0, 0.14, 0.3, 1.0])
	halo.colors = PackedColorArray([Color(0.92, 0.98, 1.0, 1.0), Color(0.6, 0.86, 1.0, 0.75), Color(0.4, 0.75, 1.0, 0.2), Color(0.3, 0.6, 1.0, 0.0)])
	var disc := GradientTexture2D.new()
	disc.gradient = halo
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	var soft := StandardMaterial3D.new()
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	soft.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	soft.billboard_keep_scale = true
	soft.albedo_texture = disc
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sph
	mm.instance_count = build.wisp_homes.size()
	wisps = MultiMeshInstance3D.new()
	wisps.multimesh = mm
	wisps.material_override = soft
	wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(wisps)
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 0.8, 1.0)
		l.omni_range = 5.0
		l.light_energy = 0.0
		host.add_child(l)
		wisp_lights.append(l)
	jar_orb = MeshInstance3D.new()
	var s2 := SphereMesh.new()
	s2.radius = 0.05
	s2.height = 0.1
	jar_orb.mesh = s2
	jar_orb.material_override = build.ghost_mat
	jar_orb.position = build.spots.wisp_jar
	host.add_child(jar_orb)
	wynn_glow = MeshInstance3D.new()
	var s3 := SphereMesh.new()
	s3.radius = 0.14
	s3.height = 0.28
	wynn_glow.mesh = s3
	wynn_glow.material_override = build.ghost_mat
	wynn_glow.position = build.spots.wynn_fork
	wynn_glow.visible = false
	host.add_child(wynn_glow)

func things() -> void:
	host.add_thing({"id": "talk_wynn", "at": Vector3.ZERO, "half": Vector3(0.3, 0.8, 0.3), "range": 3.0, "only": func(): return awake("wynn"),
		"words": "talk to Wynn", "act": _talk_wynn,
		"alt_words": func(): return "let her go back to her stones" if following else "ask her to walk with you", "alt": _walk_wynn})
	host.add_thing({"id": "talk_pell", "at": Vector3.ZERO, "half": Vector3(0.3, 0.8, 0.3), "range": 3.0, "only": func(): return present("pell"),
		"words": "talk to the old sexton", "act": _talk_pell})
	host.add_thing({"id": "talk_tilly", "at": Vector3.ZERO, "half": Vector3(0.3, 0.6, 0.3), "range": 2.6, "only": func(): return present("tilly"),
		"words": func(): return "give Mister Buttons back" if host.carrying == "rabbit" else "talk to the little ghost", "act": _talk_tilly})
	host.add_thing({"id": "wynn_asleep", "at": build.spots.wynn_fork, "half": Vector3(0.4, 0.4, 0.4), "range": 5.0,
		"only": func(): return asleep("wynn"), "words": "leave her be", "act": func(): host.say("Up in the maple's fork, a soft blue glow beside the stone, rising and falling like breath. Someone is resting. You leave her to it."),
		"alt_words": "whisper goodnight", "alt": func():
			host.say("'Goodnight, Wynn.' The glow brightens, just for a moment, and settles.")
			Journal.add(host, "forest", "forest:goodnight", "Whispered goodnight to Wynn up in her maple. The light there brightened.", "kind")})

## the night: Wynn and the others walk from dusk to dawn (and in fog); Wynn rests up in her maple in the small hours
func is_night() -> bool:
	var h: float = host.hour_f
	return h >= 19.0 or h < 5.5

func present(id: String) -> bool:
	var h: float = host.hour_f
	var fog: bool = host.fog_k > 0.5
	match id:
		"wynn":
			return following or ((h >= 19.0 or h < 5.5) and not (h >= 2.0 and h < 4.5))
		"pell":
			return h >= 18.5 or h < 6.5 or fog
		"tilly":
			return h >= 17.5 or h < 6.0 or fog
	return false

func awake(id: String) -> bool:
	return present(id)

func asleep(id: String) -> bool:
	var h: float = host.hour_f
	return id == "wynn" and not following and h >= 2.0 and h < 4.5

func wants_rabbit() -> bool:
	return Journal.has(host, "forest:rabbit_asked") and not Journal.has(host, "forest:rabbit_returned")

func _talk_wynn() -> void:
	var n: int = talks.get("wynn", 0)
	talks["wynn"] = n + 1
	var line: String = WYNN_LINES[n % WYNN_LINES.size()]
	if following:
		line = ["Lead on. I've walked this path a thousand times and never with anyone.", "You walk like someone who reads at night. It's a compliment.",
			"If you hear a branch crack behind us, that's me. Probably.", "I like it out here. The castle's lovely, but it never moves."][n % 4]
	host.say("Wynn: " + line)
	Journal.add(host, "forest", "forest:met_wynn", "Met Wynn among the lifted graves in the forest. She calls it a library where nobody returns anything late.", "talk")

func _walk_wynn() -> void:
	if following:
		following = false
		host.say("Wynn: Off you go, then. I'll be among the stones, or up my maple. Come and find me; it's the nicest thing anyone does.")
		state.wynn.goal = state.wynn.home
		return
	following = true
	descend = 0.0
	said_places.clear()
	host.say("Wynn: Really? Oh, I'd love to. Don't walk too fast; I float, but I'm easily distracted.")
	Journal.add(host, "forest", "forest:walked_wynn", "Walked through the forest at night with Wynn.", "talk")

func _talk_pell() -> void:
	var n: int = talks.get("pell", 0)
	talks["pell"] = n + 1
	var line: String = PELL_LINES[n % PELL_LINES.size()]
	if wants_rabbit() and n % 2 == 1:
		line = "Tilly's rabbit? Try the Elder Cedar. Take the trail by the mushroom ring on the last leg, follow the crossed antlers. There's a door in it. Owls."
	host.say("Pell: " + line)

func _talk_tilly() -> void:
	if host.carrying == "rabbit":
		host.carrying = ""
		Journal.add(host, "forest", "forest:rabbit_returned", "Gave Tilly back her rabbit, Mister Buttons. She was very loud about it.", "kind")
		host.say("Tilly: " + TILLY_THANKS)
		host.sound.chime(1.8)
		_rabbit_in_arms()
		return
	if Journal.has(host, "forest:rabbit_returned"):
		var n: int = talks.get("tilly", 0)
		talks["tilly"] = n + 1
		host.say("Tilly: " + TILLY_AFTER[n % TILLY_AFTER.size()])
		return
	host.say("Tilly: " + TILLY_ASK)
	Journal.add(host, "forest", "forest:rabbit_asked", "A little ghost called Tilly has lost her stuffed rabbit, Mister Buttons. She thinks the owl took him to the big tree (the Elder Cedar?).", "errand")

func _rabbit_in_arms() -> void:
	var fig: Node3D = figs.tilly
	if fig.get_node_or_null("Rabbit") != null:
		return
	var b = Mesh_.B.new()
	b.blob(Vector3(0, 0, 0), Vector3(0.07, 0.08, 0.06), Color(0.85, 0.8, 0.72, 0), Color(0.9, 0.86, 0.8, 0), rng, 0.05, 0.0, 3, 6)
	b.blob(Vector3(0, 0.1, 0.01), Vector3(0.05, 0.05, 0.05), Color(0.85, 0.8, 0.72, 0), Color(0.9, 0.86, 0.8, 0), rng, 0.05, 0.0, 3, 6)
	b.rod(Vector3(-0.02, 0.14, 0), Vector3(-0.03, 0.24, 0), 0.015, 0.008, Color(0.85, 0.8, 0.72, 0), 3)
	b.rod(Vector3(0.02, 0.14, 0), Vector3(0.04, 0.23, 0), 0.015, 0.008, Color(0.85, 0.8, 0.72, 0), 3)
	var r := MeshInstance3D.new()
	r.name = "Rabbit"
	r.mesh = b.mesh()
	r.material_override = build.foliage
	r.position = Vector3(0, 0.62, 0.14)
	fig.add_child(r)

func entered(place: String) -> void:
	if following and WYNN_WALK.has(place) and not said_places.has(place):
		said_places[place] = true
		host.say("Wynn: " + WYNN_WALK[place])
		if place == "grave":
			following = false
			state.wynn.goal = state.wynn.home

func leaving() -> void:
	following = false

func tick(dt: float) -> void:
	clock += dt
	var night: float = host.night
	var fog: float = host.fog_k
	if following and not is_night() and not (host.frozen_sky):
		following = false
		host.say("Wynn: The sun's coming. I'll go back to my stone now. Thank you for the walk. Truly.")
	for id in figs:
		var fig: Node3D = figs[id]
		var on := present(id)
		fig.visible = on
		lights[id].light_energy = 0.55 * (0.4 + 0.6 * night) if on else 0.0
		var t = host.things[host.thing("talk_" + id)] if host.thing("talk_" + id) >= 0 else null
		if t != null:
			t.at = fig.position + Vector3(0, 1.1 if id != "tilly" else 0.8, 0)
		if id == "wynn":
			if on and not was_present and not following:
				descend = 4.5        # she wakes: down from the fork like a falling leaf
				fig.position = build.spots.wynn_fork
			was_present = on
		if not on:
			continue
		var st: Dictionary = state[id]
		var speed := 0.45
		if id == "wynn" and following:
			var back := Vector3(-sin(host.yaw + 0.6), 0, -cos(host.yaw + 0.6)) * -1.6
			st.goal = Vector3(host.pos.x, 0, host.pos.y) + back
			var far := Vector2(st.goal.x - fig.position.x, st.goal.z - fig.position.z).length()
			speed = maxf(maxf(1.0, host.speed * 1.05), far * 0.9)      # left behind, she floats to catch up
		elif id == "wynn":
			st.wait -= dt
			if st.wait <= 0.0:      # roam among the stones, or rest by her own
				st.wait = rng.randf_range(6.0, 14.0)
				var a := rng.randf() * TAU
				var g: Vector3 = build.spots.grave_centre
				st.goal = st.home if rng.randf() < 0.3 else g + Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 10.0)
				if absf(st.goal.x - g.x) < 1.5:
					st.goal.x += 2.5
		elif id == "tilly":
			var c: Vector3 = build.spots.angel
			var a := clock * 0.25
			st.goal = c + Vector3(cos(a) * 2.6, 0, sin(a) * 2.6)
			speed = 0.7
		var p: Vector3 = fig.position
		var to: Vector3 = st.goal - Vector3(p.x, 0, p.z)
		to.y = 0
		var d := Vector2(st.goal.x - p.x, st.goal.z - p.z)
		if d.length() > 0.2:
			var stepv := d.normalized() * minf(d.length(), speed * dt)
			p.x += stepv.x
			p.z += stepv.y
			fig.rotation.y = lerp_angle(fig.rotation.y, atan2(-d.x, -d.y) + PI, minf(1.0, dt * 3.0))
		var hover := 0.06 + 0.04 * sin(clock * 1.6 + float(id.length()))
		p.y = world.floor_at(p.x, p.z) + (hover if id != "pell" else 0.0)
		if id == "wynn" and descend > 0.0:
			descend = maxf(0.0, descend - dt)
			var dk := descend / 4.5
			var fork: Vector3 = build.spots.wynn_fork
			var foot := Vector3(World.WYNN.x, world.floor_at(World.WYNN.x, World.WYNN.y), World.WYNN.y)
			p = foot.lerp(fork - Vector3(0, 1.2, 0), dk * dk) + Vector3(sin(dk * 9.0) * 0.6 * dk, 0, cos(dk * 7.0) * 0.3 * dk)
			p.y = maxf(p.y, foot.y + hover)
			fig.rotation.y += sin(dk * 6.0) * dt * 1.5
		if id == "tilly" and Journal.has(host, "forest:rabbit_returned"):
			p.y += absf(sin(clock * 3.2)) * 0.12      # she bounces now
		fig.position = p
	wynn_glow.visible = asleep("wynn")
	if wynn_glow.visible:
		wynn_glow.scale = Vector3.ONE * (0.8 + 0.25 * sin(clock * 0.9))
	# wisps over the graveyard
	var show := clampf(night * 1.3 - 0.2, 0.0, 1.0) + fog * 0.6
	wisps.visible = show > 0.05
	jar_orb.visible = not Journal.has(host, "forest:wisp_freed")
	if jar_orb.visible:
		jar_orb.scale = Vector3.ONE * (0.8 + 0.3 * sin(clock * 3.0))
	if wisps.visible:
		for i in build.wisp_homes.size():
			var h: Vector3 = build.wisp_homes[i]
			var o := Vector3(sin(clock * 0.31 + i) * 1.6, sin(clock * 0.7 + i * 2.0) * 0.4, cos(clock * 0.27 + i * 1.3) * 1.6)
			var s := (0.6 + 0.4 * sin(clock * 1.9 + i * 0.7)) * clampf(show, 0.0, 1.0)
			wisps.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), h + o))
			if i < wisp_lights.size():
				wisp_lights[i].position = h + o
				wisp_lights[i].light_energy = 0.6 * clampf(show, 0.0, 1.0)
	else:
		for l in wisp_lights:
			l.light_energy = 0.0
	if following and figs.has("wynn"):
		var ahead := Vector2(host.pos.x, host.pos.y) + Vector2(-sin(host.yaw), -cos(host.yaw)) * 4.0
		path_light.position = Vector3(ahead.x, world.floor_at(ahead.x, ahead.y) + 1.2, ahead.y)
		path_light.light_energy = lerpf(path_light.light_energy, 0.9 * (0.3 + 0.7 * night), minf(1.0, dt * 2.0))
	else:
		path_light.light_energy = lerpf(path_light.light_energy, 0.0, minf(1.0, dt * 2.0))
