class_name Crowd
extends Node
## Headless crowd villagers (Corvain). Nobody opens VRoid Studio: a villager is a seeded roll over the VRoid bodies already
## in the repo (model/folk/*.glb), so the alley can be as busy as Diagon Alley without a single new model file.
##
##   spec   = Crowd.roll(seed)           a villager on paper: name, base model, height, build, colours, prop, temper, schedule, two lines
##   v      = crowd.spawn(spec, at)      the figure (Node3D, child of this node), with breathing/looking (npc_idle.gd) and the routine running
##   crowd.populate(n, seed)             n villagers, partnered for chat, placed at their first place of the hour
##   crowd.set_hour(h)                   each villager heads for what their schedule says at hour h
##   crowd.take_over(v) -> Dictionary    the interactables thread's hook: pauses v's routine and returns {name, prompt, options}
##   crowd.choose(v, option_id) -> String   the reply; the choice is kept on the villager (spec.made) and the routine resumes
##   crowd.release(v)                    hand the villager back to their routine without choosing
##   crowd.talk_lines(v) -> Array        their two overheard lines (what you hear when you linger)
##
## Sockets say where things happen; the alley thread owns them: {"browse": [{pos, face}], "chat": [...], "sit": [...], "carry": [...], "home": [...]}
## (pos: Vector3 on the floor, face: Vector3 point to look at, optional). Budgets: the 13 VRoid files are loaded once and shared; a
## re-colour is one shared material per (body, surface, colour); props are shared meshes. Only MAX_LIVE villagers exist at once and
## those more than FAR metres from the camera stop animating.

const IdleScript := preload("res://scripts/npc_idle.gd")
const Residents := preload("res://scripts/residents.gd")

const MAX_LIVE := 40
const FAR := 28.0
## The VRoid bodies of the villagers' size class (3.6 to 6.6 MB; the heavy ones with big hair meshes are left to named residents).
const BASES := ["park", "thorne", "abernathy", "lindqvist", "vane", "penhallow", "pike", "holm", "sandoval", "osei", "moreau", "crane", "vale"]
const HOURS_OPEN := 7          # the alley wakes at 7 and is home by 22
const HOURS_SHUT := 22
const FIRST := ["Wren", "Odo", "Marlow", "Isbel", "Tamsin", "Corwin", "Perrin", "Nell", "Gideon", "Ysolde", "Hob", "Linnea", "Bastian", "Maud", "Eddard", "Ilse", "Rook", "Petra", "Alder", "Sunniva", "Fennick", "Orla", "Dunstan", "Thea", "Cobb", "Mirela"]
const LAST := ["Tidewick", "Marrow", "Saltby", "Greycroft", "Pennywhistle", "Lanternhill", "Brack", "Harrowgate", "Kettle", "Thistledown", "Ravenscar", "Quill", "Murrow", "Fenwick", "Ashby", "Wick", "Corbin", "Dunmere"]
const HAIRS := ["#2b1b12", "#4a2e1c", "#6b4226", "#a86b32", "#d6a85c", "#e6d3a3", "#8a8a8a", "#d8d8d8", "#7a2a22", "#1a1a22", "#5c3a52", "#2f4a46"]
const CLOTHS := ["#2F6470", "#5A2F2A", "#B98A3C", "#7FA39A", "#A98857", "#C8998D", "#C9A86A", "#3B4046", "#8A6A4E", "#4F6238", "#E6DCC6", "#7A4B2E"]   # the art direction palette (2.2): wall, accent and timber families, all muted
const TROUSERS := ["#2E241D", "#4E3F35", "#2F3134", "#3B4046", "#5A2F2A", "#26372A"]
const SKINS := [Color(1.0, 0.93, 0.88), Color(0.95, 0.82, 0.7), Color(0.85, 0.68, 0.52), Color(0.68, 0.5, 0.36), Color(0.5, 0.35, 0.26)]
const TEMPERS := ["curious", "gossipy", "brisk", "dreamy", "grumpy", "cheerful"]
## What each temper says, two lines each (overheard by lingering) and what they offer when you take over.
const LINES := {
	"curious": ["Did you see the shop with the cloak that dances? It follows you down the whole street.", "I only came for ink. I have been here since the bell."],
	"gossipy": ["They say the harbour master has not slept since the fog came in. Not a wink.", "Between us, the baker's bread rises better when nobody is looking."],
	"brisk": ["Can't stop, the parcel is for the wandmaker and he bites if it is late.", "Left at the lantern, right at the cat. Never fails."],
	"dreamy": ["I counted the roof slates once. There are more than there ought to be.", "The rain sounds different on the chimney side. Listen. No, there."],
	"grumpy": ["Fourth time this week someone has left a broomstick across the path.", "In my day the cobbles stayed where they were put."],
	"cheerful": ["Isn't it grand? Everything smells of toast and rain.", "I love this street. I love that cat. I love my hat."],
}
const OPTIONS := {
	"curious": [["peek", "Peek through the shop window", "You press your nose to the glass. Something inside waves back."], ["ask", "Ask the next stranger what they are carrying", "A stranger shrugs, then shows you. It is warm, and ticking."], ["wander", "Follow the loudest noise", "It leads to a busker with a very small drum."]],
	"gossipy": [["spill", "Pass on the rumour", "It travels the length of the alley by supper. Several people say they heard it first."], ["hush", "Keep it to yourself", "You hum. A nearby cat is deeply impressed."], ["twist", "Improve it a little", "It comes back to you by evening, with a dragon in it."]],
	"brisk": [["hurry", "Take the short way", "You cut through a washing line and arrive with a sheet on your head. On time."], ["detour", "Stop for a bun", "The parcel can wait. The bun cannot."], ["help", "Carry something for someone", "Your arms are full and your heart is light."]],
	"dreamy": [["watch", "Watch the rain on the slates", "You count them. There really are more than there ought to be."], ["hum", "Hum along with the gutters", "The gutters know the second verse."], ["nap", "Sit down for a moment", "A moment turns out to be most of the afternoon."]],
	"grumpy": [["tut", "Tut loudly at the broomstick", "It rolls itself neatly against the wall. You feel strangely seen."], ["move", "Move it yourself", "Somebody nearby mutters a thank-you, then pretends they did not."], ["leave", "Step over it with dignity", "Nobody sees. You do it anyway."]],
	"cheerful": [["hat", "Praise the hat", "The hat, you swear, sits a little straighter."], ["wave", "Wave at everyone", "Eleven people wave back. One of them is a goose."], ["sing", "Start a song", "By the second chorus the whole alley is humming. Nobody knows who started it."]],
}

var parent_node: Node3D
var sockets := {}
var no_spawn: Array = []           # Callables or Rect2 (x,z) areas where nobody stands (the courtyard view cone); sockets inside are skipped
var raining := false               # set_rain(): everyone out heads for "shelter" sockets (awnings)
var villagers: Array = []          # the figures, in spawn order
var hour := 9
var _rng := RandomNumberGenerator.new()
var _taken := {}                   # id -> true while a villager is paused for you
var _poll := 0.0
static var _mats := {}             # "body|surface|colour" -> shared Material
static var _prop_meshes := {}      # prop -> Array of [Mesh, Transform3D, Material]

## ---- paper villagers --------------------------------------------------------------------------------------------------

## Two uniform draws averaged: most results sit mid-range, the extremes still turn up (art direction 8).
static func _mid(r: RandomNumberGenerator, lo: float, hi: float) -> float:
	return lo + (hi - lo) * (r.randf() + r.randf()) * 0.5

const DYED := ["#7FA39A", "#C8998D", "#B98A3C", "#2F6470"]          # sea-glass, rose, mustard, teal
const NATURAL_HAIR := ["#1a1a22", "#2b1b12", "#4a2e1c", "#6b4226", "#7a2a22", "#a86b32", "#d6a85c", "#e6d3a3"]
const ELDER_HAIR := ["#8a8a8a", "#d8d8d8", "#e8e8e8"]
const HATS := ["wizard_hat", "cap", "sou_wester"]
const CARRIES := ["basket", "parcel", "lantern", "umbrella", "bread"]
const IDLES := ["lean", "sway", "look_around", "peer_at_stalls", "stretch", "fidget", "watch_sky", "tap_foot"]
const QUIRKS := ["talks to gulls", "reads while walking", "hums", "counts coins"]
const LAYERS := ["shirt", "vest", "coat", "apron", "shawl", "oilskin"]
const WILDCARDS := ["very_tall", "twin", "parrot", "giant_loaf"]

## A villager, rolled from a seed: always the same person for the same seed. `avoid` is the neighbours' specs: when two of body, top colour,
## hair colour, hat or height class match one of them, that value is redrawn (up to 3 tries), so neighbours never share a look.
static func roll(seed_: int, avoid := []) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var spec := _draw(r, seed_)
	for n in avoid:
		for attempt in 3:
			var same := _same(spec, n)
			if same.size() < 2:
				break
			for k in same:
				_redraw(r, spec, k)
	_finish(r, spec)
	return spec

static func _hclass(h: float) -> int:
	return 0 if h < 1.65 else (1 if h < 1.78 else 2)

static func _same(a: Dictionary, b: Dictionary) -> Array:
	var out := []
	for k in ["base", "cloth", "hair", "hat"]:
		if a[k] == b[k] and str(a[k]) != "":
			out.append(k)
	if _hclass(a.height) == _hclass(b.height):
		out.append("height")
	return out

static func _redraw(r: RandomNumberGenerator, spec: Dictionary, k: String) -> void:
	match k:
		"base": spec.base = BASES[r.randi() % BASES.size()]
		"cloth": spec.cloth = CLOTHS[r.randi() % CLOTHS.size()]
		"hair": spec.hair = _hair(r, spec.elder)
		"hat": spec.hat = HATS[r.randi() % HATS.size()] if spec.hat == "" else ""
		"height": spec.height = snappedf(_mid(r, 1.52, 1.92), 0.01)

static func _hair(r: RandomNumberGenerator, elder: bool) -> String:
	if elder:
		return ELDER_HAIR[r.randi() % ELDER_HAIR.size()]
	if r.randf() < 0.2:
		return DYED[r.randi() % DYED.size()]
	return NATURAL_HAIR[r.randi() % NATURAL_HAIR.size()]

static func _draw(r: RandomNumberGenerator, seed_: int) -> Dictionary:
	var elder := r.randf() < 0.28                 # at least 1 in 4 visibly older
	var temper: String = TEMPERS[r.randi() % TEMPERS.size()]
	var layers := LAYERS.duplicate()
	for i in range(layers.size() - 1, 0, -1):          # seeded shuffle (Array.shuffle uses the global generator)
		var j := r.randi() % (i + 1)
		var tmp = layers[i]
		layers[i] = layers[j]
		layers[j] = tmp
	var spec := {
		"id": "crowd_%d" % seed_,
		"seed": seed_,
		"name": "%s %s" % [FIRST[r.randi() % FIRST.size()], LAST[r.randi() % LAST.size()]],
		"role": "villager of Corvain",
		"crowd": true,
		"elder": elder,
		"base": BASES[r.randi() % BASES.size()],
		"height": snappedf(_mid(r, 1.52, 1.92) - (0.04 if elder else 0.0), 0.01),
		"build": snappedf(_mid(r, 0.84, 1.22), 0.01),
		"stoop": 0.0,
		"cloth": CLOTHS[r.randi() % CLOTHS.size()],
		"accent": CLOTHS[r.randi() % CLOTHS.size()],
		"trousers": TROUSERS[r.randi() % TROUSERS.size()],
		"layers": layers.slice(0, 2 + r.randi() % 3),
		"skin": r.randi() % SKINS.size(),
		"temper": temper,
		"lines": LINES[temper].duplicate(),
		"speed": snappedf(r.randf_range(0.6, 1.1), 0.01),
		"idle": IDLES[r.randi() % IDLES.size()],
		"quirk": QUIRKS[r.randi() % QUIRKS.size()] if r.randf() < 0.1 else "",
		"wildcard": WILDCARDS[r.randi() % WILDCARDS.size()] if r.randf() < 0.05 else "",
		"made": [],
		"partner": "",
	}
	spec["hair"] = _hair(r, elder)
	spec["hat"] = HATS[r.randi() % HATS.size()] if r.randf() < 0.2 else ""
	spec["carry"] = CARRIES[r.randi() % CARRIES.size()] if r.randf() < 1.0 / 6.0 else ""
	return spec

static func _finish(r: RandomNumberGenerator, spec: Dictionary) -> void:
	if spec.elder:
		spec.speed = minf(spec.speed, 0.8)
		spec.stoop = snappedf(r.randf_range(0.05, 0.2), 0.01)
	match spec.wildcard:
		"very_tall":
			spec.height = snappedf(r.randf_range(1.98, 2.08), 0.01)
			spec.lines = ["Yes, the doorframes and I have an understanding.", "The best view in Corvain is from up here. The worst is of everyone's hair partings."]
		"parrot":
			spec.elder = true
			spec.hair = ELDER_HAIR[r.randi() % ELDER_HAIR.size()]
			spec.carry = "parrot"
			spec.lines = ["Say hello, Admiral. He only swears at the harbour master.", "Admiral has opinions about the weather. Loud ones."]
		"giant_loaf":
			spec.height = snappedf(r.randf_range(1.2, 1.35), 0.01)      # a child: the one under-eighteen on the street
			spec.carry = "giant_loaf"
			spec.hat = ""
			spec.lines = ["It was this big when they gave it to me. I am going to eat all of it.", "Do not tell the baker. He said it was for the whole street."]
		"twin":
			spec["twin_of"] = ""                         # populate() copies the previous villager's look onto this one
	spec["props"] = _props(spec)
	spec["prop"] = spec.carry if spec.carry != "" else "none"      # the carried thing, for errands and the prompt
	spec["schedule"] = _schedule(r, spec.prop)

static func _props(spec: Dictionary) -> Array:
	var out := []
	if spec.carry != "":
		out.append(spec.carry)
	if spec.hat != "":
		out.append(spec.hat)
	if "shawl" in spec.layers or "oilskin" in spec.layers:
		out.append("scarf")
	return out

## Hours -> what they do. Every villager has a morning errand, a midday browse or sit, an afternoon chat and goes home at dusk.
static func _schedule(r: RandomNumberGenerator, prop: String) -> Array:
	var errand := "carry" if prop in ["basket", "parcel", "lantern"] else "browse"
	var noon := "sit" if r.randf() < 0.4 else "browse"
	var aft := "chat" if r.randf() < 0.7 else errand
	return [
		{"from": 0, "to": HOURS_OPEN, "act": "home"},
		{"from": HOURS_OPEN, "to": 11, "act": errand},
		{"from": 11, "to": 14, "act": noon},
		{"from": 14, "to": 19, "act": aft},
		{"from": 19, "to": HOURS_SHUT, "act": "sit" if r.randf() < 0.5 else "chat"},
		{"from": HOURS_SHUT, "to": 24, "act": "home"},
	]

static func act_at(spec: Dictionary, h: int) -> String:
	for s in spec.schedule:
		if h >= int(s.from) and h < int(s.to):
			return str(s.act)
	return "home"

## ---- shared materials and props ---------------------------------------------------------------------------------------

static func _recolour(inst: Node3D, spec: Dictionary) -> void:
	Residents.light_up(inst)
	var want := {"HAIR": Color.html(spec.hair), "Bottoms": Color.html(spec.trousers), "CLOTH": Color.html(spec.cloth), "Tops": Color.html(spec.cloth)}
	var skin: Color = SKINS[int(spec.skin)]
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src = mi.get_surface_override_material(s)
			if src == null:
				src = mi.mesh.surface_get_material(s)
			if not src is BaseMaterial3D:
				continue
			var nm := str(src.resource_name)
			var col = null
			if nm.contains("EyeHighlight") or nm.contains("EYE") or nm.contains("FACE") and not nm.contains("SKIN"):
				continue
			if nm.contains("SKIN"):
				col = skin
			else:
				for part in ["HAIR", "Bottoms", "Tops", "CLOTH"]:      # trousers are checked before the generic cloth
					if nm.contains(part):
						col = want[part]
						break
			if col == null:
				continue
			if not nm.contains("00_"):      # a photoreal resident's clothes, hair and skin already have their colour: the villager's is laid over it lightly
				if nm.begins_with("Lash") or nm.begins_with("Brow"):
					continue
				if not nm.contains("HAIR"):
					col = Color.WHITE.lerp(col * (1.0 if nm.contains("SKIN") else 1.7), 0.15 if nm.contains("SKIN") else 0.65)
					col.a = 1.0
			var key := "%s|%s|%s" % [spec.base, nm, col.to_html()]
			if not _mats.has(key):
				var mat: BaseMaterial3D = (src as BaseMaterial3D).duplicate()
				mat.albedo_color = col
				if nm == "Hair_HAIR" or nm == "Beard_HAIR":      # the same locks painted white, so the rolled colour is the one you see
					mat.albedo_texture = _white_hair()
				_mats[key] = mat
			mi.set_surface_override_material(s, _mats[key])

static var _white: Texture2D
static func _white_hair() -> Texture2D:
	if _white == null:
		var who: Node = load("res://model/folk/pike.glb").instantiate()      # Pike's hair is white, and every head of hair shares one layout
		for m in who.find_children("*", "MeshInstance3D", true, false):
			for s in (m as MeshInstance3D).mesh.get_surface_count():
				var src := (m as MeshInstance3D).mesh.surface_get_material(s) as BaseMaterial3D
				if src != null and src.resource_name == "Hair_HAIR":
					_white = src.albedo_texture
		who.free()
	return _white

static func _prop_parts(prop: String, accent := Color(0.7, 0.2, 0.25)) -> Array:
	var ck := prop + accent.to_html()
	if _prop_meshes.has(ck):
		return _prop_meshes[ck]
	var parts := []
	var mat := func(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		return m
	match prop:
		"basket":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.16
			cyl.bottom_radius = 0.12
			cyl.height = 0.18
			cyl.radial_segments = 10
			cyl.rings = 1
			parts.append([cyl, Transform3D(Basis(), Vector3(0, -0.12, -0.08)), mat.call(Color(0.62, 0.45, 0.24))])
		"parcel":
			var b := BoxMesh.new()
			b.size = Vector3(0.28, 0.16, 0.2)
			parts.append([b, Transform3D(Basis(), Vector3(0, -0.1, -0.08)), mat.call(Color(0.72, 0.6, 0.42))])
		"lantern":
			var c := CylinderMesh.new()
			c.top_radius = 0.06
			c.bottom_radius = 0.06
			c.height = 0.16
			c.radial_segments = 8
			c.rings = 1
			var glow: StandardMaterial3D = mat.call(Color(1.0, 0.8, 0.4))
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.7, 0.3)
			glow.emission_energy_multiplier = 1.4
			parts.append([c, Transform3D(Basis(), Vector3(0, -0.25, 0)), glow])
		"umbrella":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.5
			cone.height = 0.2
			cone.radial_segments = 12
			cone.rings = 1
			var pole := CylinderMesh.new()
			pole.top_radius = 0.01
			pole.bottom_radius = 0.01
			pole.height = 0.9
			pole.radial_segments = 5
			pole.rings = 1
			parts.append([cone, Transform3D(Basis(), Vector3(0, 0.5, 0)), mat.call(Color(0.3, 0.3, 0.5))])
			parts.append([pole, Transform3D(Basis(), Vector3(0, 0.05, 0)), mat.call(Color(0.2, 0.15, 0.1))])
		"wizard_hat":
			var h := CylinderMesh.new()
			h.top_radius = 0.0
			h.bottom_radius = 0.13
			h.height = 0.34
			h.radial_segments = 10
			h.rings = 1
			var brim := CylinderMesh.new()
			brim.top_radius = 0.24
			brim.bottom_radius = 0.24
			brim.height = 0.015
			brim.radial_segments = 12
			brim.rings = 1
			parts.append([h, Transform3D(Basis(), Vector3(0, 0.2, 0)), mat.call(accent.darkened(0.3))])
			parts.append([brim, Transform3D(Basis(), Vector3(0, 0.04, 0)), mat.call(accent.darkened(0.3))])
		"cap":
			var cp := SphereMesh.new()
			cp.radius = 0.1
			cp.height = 0.12
			cp.radial_segments = 10
			cp.rings = 4
			parts.append([cp, Transform3D(Basis(), Vector3(0, 0.1, 0)), mat.call(accent.darkened(0.15))])
		"sou_wester":
			var sw := CylinderMesh.new()
			sw.top_radius = 0.1
			sw.bottom_radius = 0.17
			sw.height = 0.14
			sw.radial_segments = 10
			sw.rings = 1
			parts.append([sw, Transform3D(Basis(), Vector3(0, 0.1, 0.0)), mat.call(Color(0.78, 0.62, 0.2))])
		"bread":
			var bl := CapsuleMesh.new()
			bl.radius = 0.06
			bl.height = 0.4
			bl.radial_segments = 8
			bl.rings = 2
			parts.append([bl, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0, -0.1, -0.1)), mat.call(Color(0.7, 0.5, 0.26))])
		"giant_loaf":
			var gl := CapsuleMesh.new()
			gl.radius = 0.13
			gl.height = 0.85
			gl.radial_segments = 10
			gl.rings = 3
			parts.append([gl, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0, -0.05, -0.15)), mat.call(Color(0.74, 0.52, 0.26))])
		"parrot":
			var pb := SphereMesh.new()
			pb.radius = 0.07
			pb.height = 0.15
			pb.radial_segments = 8
			pb.rings = 4
			var tl := CylinderMesh.new()
			tl.top_radius = 0.02
			tl.bottom_radius = 0.01
			tl.height = 0.22
			tl.radial_segments = 5
			tl.rings = 1
			parts.append([pb, Transform3D(Basis(), Vector3(0, 0.0, 0)), mat.call(Color(0.7, 0.12, 0.1))])
			parts.append([tl, Transform3D(Basis(Vector3(1, 0, 0), 2.6), Vector3(0, -0.12, 0.07)), mat.call(Color(0.1, 0.45, 0.5))])
		"scarf":
			var t := TorusMesh.new()
			t.inner_radius = 0.06
			t.outer_radius = 0.12
			t.rings = 10
			t.ring_segments = 6
			parts.append([t, Transform3D(Basis(), Vector3(0, 0, 0)), mat.call(accent)])
	_prop_meshes[ck] = parts
	return parts

## Props hang on the figure's bones: baskets and lanterns in the right hand, umbrellas too, hats and scarves on the head and neck.
static func _attach_prop(fig: Node3D, prop: String, accent: Color) -> void:
	var sk: Skeleton3D = null
	for n in fig.find_children("*", "Skeleton3D", true, false):
		sk = n
		break
	if sk == null:
		return
	var bone := "J_Bip_R_Hand"
	if prop in ["wizard_hat", "cap", "sou_wester"]:
		bone = "J_Bip_C_Head"
	elif prop == "scarf":
		bone = "J_Bip_C_Neck"
	elif prop == "parrot":
		bone = "J_Bip_R_Shoulder"
	if sk.find_bone(bone) < 0:
		return
	var att := BoneAttachment3D.new()
	att.name = "Prop_" + prop
	att.bone_name = bone
	sk.add_child(att)
	for p in _prop_parts(prop, accent):
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.material_override = p[2]
		mi.transform = p[1]
		if bone == "J_Bip_C_Head":
			mi.position += Vector3(0, 0.1, 0)
		att.add_child(mi)

## ---- the live crowd ---------------------------------------------------------------------------------------------------

class NoRoute extends Node:
	## npc_idle's own wandering asks its host for a route; the crowd decides where villagers go, so it never gets one.
	func route(_a: Vector3, _b: Vector3) -> Array:
		return []

var _noroute: Node = NoRoute.new()

func setup(parent_: Node3D, sockets_ := {}, route_ := Callable()) -> void:
	parent_node = parent_
	if _noroute.get_parent() == null:
		add_child(_noroute)
	sockets = sockets_
	_route = route_
	if get_parent() == null:
		parent_.add_child(self)

var _route := Callable()

## One living villager from a spec, standing at `at`. Returns null when the model is missing or the live cap is reached.
func spawn(spec: Dictionary, at: Vector3) -> Node3D:
	if villagers.size() >= MAX_LIVE:
		return null
	var path := "res://model/folk/%s.glb" % spec.base
	if not ResourceLoader.exists(path):
		push_warning("crowd: no model " + path)
		return null
	var fig: Node3D = load(path).instantiate()                      # load() caches: every villager of a base shares one resource
	Residents.lower_arms(fig)
	preload("res://scripts/real_people.gd").finish(fig)
	_recolour(fig, spec)
	var top := 0.0
	for m in fig.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh != null:
			top = maxf(top, (mi.transform * mi.get_aabb()).end.y)
	var k: float = float(spec.height) / top if top > 0.5 else 1.0
	fig.scale = Vector3(k * float(spec.build), k, k * float(spec.build))
	fig.name = str(spec.id)
	fig.position = at
	fig.set_meta("resident", spec)           # residents.gd reads name/role/lines/tone from this
	fig.set_meta("crowd", true)
	fig.set_meta("sight_skip", true)
	spec["tone"] = str(spec.temper)
	for pr in spec.props:
		_attach_prop(fig, str(pr), Color.html(spec.accent))
	if spec.stoop > 0.0:
		_stoop(fig, float(spec.stoop))
	var idle := Node.new()
	idle.set_script(IdleScript)
	fig.add_child(idle)
	idle.host = _noroute
	idle.home = at
	idle.speed = float(spec.speed)
	idle.wander = 1.0                        # nonzero switches npc_idle's walker on; _pick() gets no route, so only the crowd sends it
	parent_node.add_child(fig)
	villagers.append(fig)
	return fig

## An older villager leans forward a little: the spine's rest pose is tipped (npc_idle adds its breathing on top of the rest pose).
static func _stoop(fig: Node3D, amount: float) -> void:
	for n in fig.find_children("*", "Skeleton3D", true, false):
		var sk: Skeleton3D = n
		var i := sk.find_bone("J_Bip_C_Spine")
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3(1, 0, 0), amount))
		return

func idle_of(v: Node3D) -> Node:
	for c in v.get_children():
		if c.get_script() == IdleScript:
			return c
	return null

## n villagers from `seed`, chat-partnered in pairs, standing at the first socket for what they do at the current hour.
func populate(n: int, seed_ := 2207) -> Array:
	_rng.seed = seed_
	var out := []
	var specs := []
	for i in n:
		var near := specs.slice(maxi(0, specs.size() - 2))      # the two before it stand next to it in the sockets
		var spec := roll(seed_ * 1000 + i, near)
		if spec.wildcard == "twin" and not specs.is_empty():
			var t: Dictionary = specs[-1].duplicate(true)       # twins dressed alike: same look, own name and seed
			for k in ["base", "height", "build", "cloth", "accent", "trousers", "hair", "hat", "carry", "props", "skin", "elder", "stoop", "layers"]:
				spec[k] = t[k]
			spec["twin_of"] = t.id
			spec.name = "%s %s" % [FIRST[spec.seed % FIRST.size()], t.name.get_slice(" ", 1)]
		var v := spawn(spec, _spot_for(act_at(spec, hour), i, spec))
		if v != null:
			out.append(v)
			specs.append(spec)
	for i in range(0, out.size() - 1, 2):
		var a: Dictionary = out[i].get_meta("resident")
		var b: Dictionary = out[i + 1].get_meta("resident")
		a.partner = b.id
		b.partner = a.id
	set_hour(hour)
	return out

func _blocked(p: Vector3) -> bool:
	for z in no_spawn:
		if z is Rect2 and (z as Rect2).has_point(Vector2(p.x, p.z)):
			return true
		if z is Callable and (z as Callable).call(p):
			return true
	return false

## The sockets usable for an act: none inside a no-spawn zone. Dusk (19 to 22) pulls the walkers to the "inn" sockets, rain to "shelter".
func _usable(act: String) -> Array:
	var kind := act
	if raining and act != "home" and sockets.has("shelter"):
		kind = "shelter"
	elif hour >= 19 and act != "home" and sockets.has("inn"):
		kind = "inn"
	var out := []
	for s in sockets.get(kind, []):
		if not _blocked(s.pos if s is Dictionary else s):
			out.append(s)
	return out

func set_rain(on: bool) -> void:
	raining = on
	set_hour(hour)

func _spot_for(act: String, i: int, spec: Dictionary) -> Vector3:
	var list: Array = _usable(act)
	if list.is_empty():
		list = sockets.get("home", [])
	if list.is_empty():
		return Vector3(float(i % 8) * 1.2, 0, float(i / 8) * 1.2)
	var s = list[(i + int(spec.seed)) % list.size()]
	return s.pos if s is Dictionary else s

## The hour changes: everyone who is not paused for you heads for their place. Home means out of sight (hidden, not freed).
func set_hour(h: int) -> void:
	hour = h
	var idx := 0
	for v in villagers:
		idx += 1
		var spec: Dictionary = v.get_meta("resident")
		if _taken.has(spec.id):
			continue
		var act := act_at(spec, h)
		if act == "home":
			v.visible = false
			spec["doing"] = "home"
			continue
		v.visible = true
		spec["doing"] = act
		var list: Array = _usable(act)
		if list.is_empty():
			continue
		var s = list[(idx + int(spec.seed)) % list.size()]
		var pos: Vector3 = s.pos if s is Dictionary else s
		var face = s.get("face", null) if s is Dictionary else null
		if act == "chat" and spec.partner != "":
			var p := _by_id(spec.partner)
			if p != null and idx % 2 == 1:        # the odd one of a pair walks to the even one's socket and faces them
				pos = p.position + Vector3(0.7, 0, 0)
				face = p.position
		_go(v, pos, face)

func _by_id(id: String) -> Node3D:
	for v in villagers:
		if v.get_meta("resident").id == id:
			return v
	return null

func _go(v: Node3D, pos: Vector3, face = null) -> void:
	var idle := idle_of(v)
	if idle == null:
		return
	var route: Array = [pos]
	if _route.is_valid():
		var r: Array = _route.call(v.position, pos)
		if r.size() >= 2:
			route = r.slice(1)
	idle.queue = route
	idle.walking = true
	v.set_meta("face", face)

func _process(delta: float) -> void:
	_poll += delta
	if _poll < 0.5:
		return
	_poll = 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for v in villagers:
		var idle := idle_of(v)
		if idle == null:
			continue
		if cam != null:
			idle.set_process(v.visible and cam.global_position.distance_to(v.global_position) < FAR)
		var face = v.get_meta("face") if v.has_meta("face") else null
		if face != null and not idle.walking and not _taken.has(v.get_meta("resident").id):
			var d: Vector3 = (face as Vector3) - v.position
			if Vector2(d.x, d.z).length() > 0.05:
				idle.base_yaw = atan2(-d.x, -d.z)
			v.set_meta("face", null)

## ---- the hooks for the interactables thread ---------------------------------------------------------------------------

func talk_lines(v: Node3D) -> Array:
	return v.get_meta("resident").lines

## Take over a villager's decision: they stop where they are and you choose for them. Returns {} if v is not a crowd villager.
func take_over(v: Node3D, situation := "overheard") -> Dictionary:
	if v == null or not v.has_meta("crowd"):
		return {}
	var spec: Dictionary = v.get_meta("resident")
	_taken[spec.id] = true
	var idle := idle_of(v)
	if idle != null:
		idle.queue.clear()
		idle.walking = false
	var opts := []
	for o in OPTIONS[spec.temper]:
		opts.append({"id": o[0], "label": o[1]})
	return {"id": spec.id, "name": spec.name, "situation": situation, "prompt": "%s is %s. %s" % [spec.name, _doing_text(spec), spec.lines[0]], "options": opts}

func _doing_text(spec: Dictionary) -> String:
	match str(spec.get("doing", "")):
		"browse": return "browsing the stalls"
		"chat": return "chatting"
		"carry": return "on an errand with a %s" % spec.prop.replace("_", " ")
		"sit": return "resting on a bench"
	return "about"

## The reply to one of take_over()'s options; it is remembered on the villager and they carry on with their day.
func choose(v: Node3D, option_id: String) -> String:
	var spec: Dictionary = v.get_meta("resident")
	var reply := ""
	for o in OPTIONS[spec.temper]:
		if o[0] == option_id:
			reply = o[2]
	if reply == "":
		return ""
	spec.made.append({"option": option_id, "at_hour": hour})
	release(v)
	return reply

func release(v: Node3D) -> void:
	var spec: Dictionary = v.get_meta("resident")
	_taken.erase(spec.id)
	set_hour(hour)

func is_taken(v: Node3D) -> bool:
	return _taken.has(v.get_meta("resident").id)

## The villager nearest `p` within r metres (the one under a cursor or at a stall), or null.
func villager_at(p: Vector3, r := 1.5) -> Node3D:
	var best: Node3D = null
	var bd := r
	for v in villagers:
		if not v.visible:
			continue
		var d: float = v.global_position.distance_to(p)
		if d < bd:
			bd = d
			best = v
	return best

## A budget line for the check and for whoever sizes a block: live count, distinct bodies loaded, shared materials.
func report() -> Dictionary:
	var bases := {}
	for v in villagers:
		bases[v.get_meta("resident").base] = true
	return {"live": villagers.size(), "bases": bases.size(), "materials": _mats.size(), "cap": MAX_LIVE}
