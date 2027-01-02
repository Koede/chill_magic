extends Node3D
## Corvain's shops answer their bells (26 Dec 2026). The door swings open on a lit room, whoever keeps that shop comes
## out on the step, says their piece and does the thing only they would do. Ring again for another. They go back in when
## you walk off or after a while. Figures are the crowd's (crowd.gd), dressed for the trade; the doors and facing come
## from data/corvain_sockets.json (scripts/godot/make_village.py).

const Crowd := preload("res://scripts/crowd.gd")
const SOCKETS := "res://data/corvain_sockets.json"
const STAY := 16.0       # seconds after the last ring
const AWAY := 9.0        # metres

# keeper name, look (crowd spec overrides), what they do, lines in turn
const SHOPS := {
	"The Rising Loaf": ["Bram Oatwell", {"height": 1.86, "build": 1.25, "cloth": "#E6DCC6", "props": [], "carry": "bread", "hat": "cap"}, "bun", [
		"Catch! Careful, it's still got opinions.", "That's the second one. I'm counting. The cat is counting too.", "Come at dawn and you can punch the dough. It asks for it."]],
	"Saltwick Sweets": ["Midge Saltwick", {"height": 1.48, "elder": true, "stoop": 0.12, "cloth": "#C8998D", "props": [], "carry": "", "hat": ""}, "sweets", [
		"Humbugs! Have a fistful, they breed.", "If you see a sugar mouse, you saw nothing.", "Teeth? Overrated. I've got toffee."]],
	"Pettigrew & Fennick, Wands": ["Fennick", {"height": 1.8, "build": 0.88, "cloth": "#5A2F2A", "hat": "wizard_hat", "carry": "", "props": []}, "wand", [
		"Don't wave anything. I'll wave it. Watch.", "Pettigrew says hello. Pettigrew is the box on the counter now. Long story.", "That one likes you. Please don't like it back."]],
	"Thimble & Thread, Cloaks": ["Oda Thimble", {"height": 1.66, "cloth": "#2F6470", "hat": "", "carry": "parcel", "props": []}, "tape", [
		"Stand still. Shoulders. Oh, you'd carry a deep blue beautifully.", "Measured you already. You won't feel a thing until the invoice.", "The dress form asked about you. Don't encourage it."]],
	"Dog-Ear Books": ["Ambrose Quill", {"height": 1.74, "build": 0.95, "cloth": "#4F6238", "elder": true, "carry": "", "hat": "", "props": []}, "pages", [
		"Mm. We're shut. We're open. Which did you want?", "Shh. Chapter nineteen. Somebody is about to be unwise.", "If you fold a corner I'll know. The book will tell me."]],
	"Fennel & Frock, Outfitters": ["Lottie Fennel", {"height": 1.7, "cloth": "#B98A3C", "hat": "", "carry": "", "props": []}, "twirl", [
		"Twirling encouraged! Like so!", "Your turn. Nobody's looking. I'm looking. Twirl anyway.", "Velvet curtain at the back. It applauds."]],
	"Moonpenny Millinery": ["Perpetua Moonpenny", {"height": 1.62, "cloth": "#7FA39A", "hat": "wizard_hat", "carry": "", "props": []}, "hat", [
		"I've been wearing all three to see which one complains.", "That one's chosen you. Hold your head very still.", "The cat's hat isn't for sale. The cat is very firm."]],
	"Madame Tealeaf": ["Madame Tealeaf", {"height": 1.68, "elder": true, "cloth": "#3B4046", "hat": "", "carry": "lantern", "props": []}, "cup", [
		"Yes, yes, I heard you before you rang. You take it without sugar.", "You will meet a tall elf with tea. No refunds, it has happened already.", "Rain later. Or now. I don't do tenses."]],
	"Mortar, Pestle & Pigeon": ["Hester Mortar", {"height": 1.72, "cloth": "#8A6A4E", "hat": "", "carry": "", "props": []}, "pigeon", [
		"The pigeon will see you first. She triages.", "Two drops, never three. Three and you speak Gull for a week.", "She says you look peaky. I only translate."]],
	"Gull & Gunwale Chandlery": ["Jory Gunwale", {"height": 1.84, "build": 1.15, "cloth": "#3B4046", "hat": "sou_wester", "carry": "lantern", "props": []}, "lamp", [
		"Rope, tar, or advice? Advice is free. Don't tie your boat to a gull.", "Ship in the bottle's taking water again. Brave little thing.", "Fog's coming. Here, look how far my lamp throws."]],
	"The Wet Hat": ["Nan Haddock", {"height": 1.64, "build": 1.2, "cloth": "#2F6470", "hat": "sou_wester", "carry": "basket", "props": []}, "fish", [
		"Fresh today! That one's fresh this very minute, look at him go.", "What do you call a fish with no eye? Fsh. I've one in the bucket.", "The crab's made it to the door again. Don't look at him, he loves it."]],
	"The Drowsy Gull": ["Old Tamsin", {"height": 1.69, "build": 1.18, "elder": true, "cloth": "#A98857", "hat": "", "carry": "", "props": []}, "soup", [
		"Aaah... 'scuse me. Soup's on. Beds are on. I'm mostly off.", "No questions before breakfast. That was a question. Breakfast is Tuesday.", "Smell that? Three days it's been going. It's nearly soup."]],
}
const NIGHT := ["It is the middle of the night. This had better be an emergency. Or a biscuit.", "Mmf. Shop's asleep. So was I.", "Is it morning? No? Then you owe me a dream."]

var room: Node3D
var doors := {}        # shop -> [door point, outward normal]
var open := {}         # shop -> {root, keeper, leaf, light, left, rings}
var rung := {}         # shop -> how many times
var crowd: Node

func setup(r: Node3D) -> void:
	room = r
	var d = JSON.parse_string(FileAccess.get_file_as_string(SOCKETS))
	for h in d.houses:
		if str(h.shop) != "" and h.has("yaw"):
			var yaw := float(h.yaw)
			doors[str(h.shop)] = [Vector3(h.door[0], h.door[1], h.door[2]), Vector3(sin(yaw), 0, cos(yaw))]
	crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(self)

## a bell has been rung: `label` is "ring the bell at <shop>". False when there is nobody to answer.
func answer(label: String) -> bool:
	var shop := label.trim_prefix("ring the bell at ")
	if not SHOPS.has(shop) or not doors.has(shop):
		return false
	rung[shop] = int(rung.get(shop, -1)) + 1
	if open.has(shop):
		open[shop].left = STAY
		_piece(shop, 0.4)
		return true
	var door: Vector3 = doors[shop][0]
	var out: Vector3 = doors[shop][1]
	var yaw := atan2(out.x, out.z)
	var o := Node3D.new()      # the doorway, +z out into the alley
	o.position = door - out * 0.77
	o.rotation.y = yaw
	add_child(o)
	_quad(o, Vector2(0.9, 2.05), Vector3(0, 1.04, 0))
	var hinge := Node3D.new()
	hinge.position = Vector3(-0.45, 0, 0.03)
	o.add_child(hinge)
	_slab(hinge, Vector3(0.9, 2.04, 0.05), Vector3(0.45, 1.03, 0), Color("5a3a24"))
	_slab(hinge, Vector3(0.05, 0.05, 0.05), Vector3(0.76, 1.0, 0.05), Color("d8b060"))
	var light := OmniLight3D.new()
	light.light_color = Color("ffb860")
	light.light_energy = 0.0
	light.omni_range = 4.0
	light.position = Vector3(0, 1.9, 0.45)
	o.add_child(light)
	var keeper := _keeper(shop, door - out * 0.66, atan2(-out.x, -out.z))
	var e := {"root": o, "leaf": hinge, "light": light, "keeper": keeper, "left": STAY, "out": out, "door": door}
	open[shop] = e
	var t := o.create_tween()
	t.tween_interval(0.9)
	t.tween_callback(func(): room.sfx("foley/wardrobe_door", 0, -8.0, 0.8))
	t.tween_property(hinge, "rotation:y", deg_to_rad(-112), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(light, "light_energy", 1.5, 0.8)
	if keeper != null:
		t.tween_callback(keeper.show)
		t.tween_property(keeper, "position", door - out * 0.2, 0.7).set_trans(Tween.TRANS_SINE)
	_piece(shop, 3.0)
	return true

func _keeper(shop: String, at: Vector3, yaw: float) -> Node3D:
	var spec: Dictionary = Crowd.roll(hash(shop) % 100000)
	spec.id = "keeper_" + shop.to_snake_case()
	spec.name = SHOPS[shop][0]
	spec.elder = false
	spec.stoop = 0.0
	spec.build = 1.0
	spec.merge(SHOPS[shop][1], true)
	if spec.elder:
		spec.hair = "#d8d8d8"
	var props: Array = []
	if str(spec.hat) != "":
		props.append(spec.hat)
	if str(spec.carry) != "":
		props.append(spec.carry)
	if CastleTime.hour >= 22 or CastleTime.hour < 7:
		props = ["cap"]
	spec.props = props
	var fig: Node3D = crowd.spawn(spec, at)
	if fig == null:
		return null
	crowd.villagers.erase(fig)      # a keeper has no day's routine
	fig.rotation.y = yaw
	var idle = crowd.idle_of(fig)
	if idle != null:
		idle.base_yaw = yaw
		idle.wander = 0.0
	fig.visible = false
	return fig

func _process(delta: float) -> void:
	for shop in open.keys():
		var e: Dictionary = open[shop]
		e.left -= delta
		var far: bool = room.player != null and room.player.position.distance_to(e.door) > AWAY
		if e.left <= 0.0 or far:
			_shut(shop)

func _shut(shop: String) -> void:
	var e: Dictionary = open[shop]
	open.erase(shop)
	var o: Node3D = e.root
	var keeper: Node3D = e.keeper
	var t := o.create_tween()
	if keeper != null:
		t.tween_property(keeper, "position", e.door - e.out * 0.68, 0.7)
		t.tween_callback(keeper.queue_free)
	t.tween_property(e.leaf, "rotation:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(e.light, "light_energy", 0.0, 0.6)
	t.tween_callback(func(): room.sfx("foley/drawer_open", 0, -12.0, 0.6))
	t.tween_callback(o.queue_free)

## the line, and then the business
func _piece(shop: String, wait: float) -> void:
	var e: Dictionary = open[shop]
	var t := (e.root as Node3D).create_tween()
	t.tween_interval(wait)
	t.tween_callback(func():
		var keeper = e.keeper
		if not is_instance_valid(keeper):
			return
		_hush_talk()
		var n: int = rung[shop]
		var night: bool = CastleTime.hour >= 22 or CastleTime.hour < 7
		var lines: Array = NIGHT if night and n == 0 else SHOPS[shop][3]
		room.speak_line(SHOPS[shop][0], lines[n % lines.size()])
		crowd.IdleScript.speak_as(keeper, str(lines[n % lines.size()]))
		_business(str(SHOPS[shop][2]), keeper))

## the alley's overheard talks share the subtitle: they stop for someone who is speaking to you
func _hush_talk() -> void:
	var village = room.extra
	if village != null and village.get("folk") != null and village.folk.play != null:
		village.folk.play._hush()
		village.folk.play.queue.clear()
		village.folk.play.quiet = 10.0

# ------------------------------------------------------------------ what only they would do

func _business(kind: String, k: Node3D) -> void:
	var head := k.position + Vector3(0, 1.62, 0)
	var hand := k.position + Vector3(0, 1.05, 0) + _toward_you(k.position) * 0.3
	var you: Vector3 = room.player.position + Vector3(0, -0.25, 0) - _toward_you(k.position) * 0.35
	var fx: Node3D = room.touches
	match kind:
		"bun":
			var bun: MeshInstance3D = fx._bit(0.07, fx._mat(Color("c98a3e")), Vector3(1.15, 0.75, 1.0))
			fx._fly(bun, hand, you, 0.6, 1.1, 0.0)
			for j in 10:
				fx._fly(fx._bit(0.02, fx._mat(Color(1, 1, 1, 0.18))), hand, hand + Vector3(randf_range(-0.2, 0.2), 0.6, randf_range(-0.2, 0.2)), 0.0, 1.6, j * 0.1, 2.5)
		"sweets":
			for j in 40:
				var c := Color.from_hsv(randf(), 0.65, 0.95)
				fx._fly(fx._bit(0.018, fx._mat(c, 0.3)), hand, you + Vector3(randf_range(-0.6, 0.6), randf_range(-1.2, 0.0), randf_range(-0.6, 0.6)), randf_range(0.3, 0.8), randf_range(0.8, 1.6), j * 0.015)
		"wand":
			var tip := hand + Vector3(0, 0.45, 0)
			for j in 90:
				var c: Color = [Color("c9a0ff"), Color("8fd0ff"), Color("ffd27a")][j % 3]
				var dir := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
				fx._fly(fx._bit(0.01, fx._mat(c, 3.0)), tip, tip + dir * randf_range(0.4, 1.2), 0.2, randf_range(0.6, 1.4), j * 0.008)
			fx._flash(tip, Color("c9a0ff"), 3.0, 1.0)
		"tape":
			var gold: Material = fx._mat(Color("e8c860"), 0.5)
			var you_feet: Vector3 = room.player.position
			for j in 110:      # round and round you, shoulder to knee
				var a := j * 0.28
				var at := you_feet + Vector3(cos(a) * 0.75, -0.15 - j * 0.008, sin(a) * 0.75)
				fx._fly(fx._bit(0.016, gold, Vector3(1.0, 1.8, 1.0)), at, at, 0.0, 1.4, j * 0.018)
		"pages":
			var page: Material = fx._mat(Color("efe4c8"), 0.25)
			for j in 16:
				fx._fly(fx._bit(0.06, page, Vector3(1.0, 0.06, 1.35)), hand, hand + Vector3(randf_range(-0.9, 0.9), randf_range(-0.8, 0.9), randf_range(-0.9, 0.9)), 0.5, randf_range(1.6, 2.6), j * 0.09)
		"twirl":
			var from := k.rotation.y
			var idle = crowd.idle_of(k)
			var t := k.create_tween()
			t.tween_method(func(w: float):
				if idle != null:
					idle.base_yaw = from + w * TAU * 2.0
				k.rotation.y = from + w * TAU * 2.0, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE)
			for j in 30:
				var a := j * 0.45
				fx._fly(fx._bit(0.012, fx._mat(Color("ffd8e8"), 1.5)), k.position + Vector3(cos(a) * 0.5, 0.4 + j * 0.03, sin(a) * 0.5), k.position + Vector3(cos(a) * 0.9, 0.6 + j * 0.035, sin(a) * 0.9), 0.0, 0.9, j * 0.05)
		"hat":
			var hat: MeshInstance3D = fx._bit(0.13, fx._mat(Color("6a3f8a")), Vector3(1.6, 0.18, 1.6))
			var crown: MeshInstance3D = fx._bit(0.08, fx._mat(Color("6a3f8a")), Vector3(1.0, 1.6, 1.0))
			crown.reparent(hat, false)
			crown.position = Vector3(0, 0.05, 0)
			crown.scale = Vector3(0.62, 5.5, 0.62)
			var over: Vector3 = room.player.position + Vector3(0, 0.16, 0) - room.player.global_transform.basis.z * 0.55
			fx._fly(hat, head + Vector3(0, 0.2, 0), over, 0.7, 2.6, 0.0)      # off their head, to try yours
		"cup":
			var cup: MeshInstance3D = fx._bit(0.06, fx._mat(Color("e8e0d0")), Vector3(1.0, 0.8, 1.0))
			fx._fly(cup, hand, hand + Vector3(0, 0.55, 0), 0.0, 2.8, 0.0)
			for j in 24:
				var a := j * 0.5
				fx._fly(fx._bit(0.009, fx._mat(Color("9fd8c0"), 2.0)), hand + Vector3(0, 0.35, 0), hand + Vector3(cos(a) * 0.45, 0.35 + j * 0.02, sin(a) * 0.45), 0.0, 1.4, j * 0.07)
		"pigeon":
			var bird := Node3D.new()
			add_child(bird)
			_ball(bird, 0.09, Vector3.ZERO, Color("b8c0d0"), Vector3(1.0, 0.85, 1.4))
			_ball(bird, 0.05, Vector3(0, 0.09, 0.1), Color("8a9ab4"))
			_ball(bird, 0.015, Vector3(0, 0.085, 0.16), Color("d8a050"), Vector3(1, 1, 2))
			var wings := []
			for s in [-1.0, 1.0]:
				var w := _ball(bird, 0.07, Vector3(s * 0.1, 0.02, -0.01), Color("a0a8bc"), Vector3(1.3, 0.15, 1.0))
				wings.append([w, s])
			var peak: Vector3 = room.player.position.lerp(head, 0.45) + Vector3(0, 0.15, 0)
			var home := head + Vector3(0.22, -0.12, 0)
			var t := bird.create_tween()
			t.tween_method(func(w: float):      # out to look you over, and back to the shoulder
				var u := sin(w * PI)
				bird.position = home.lerp(peak, u) + Vector3(sin(w * TAU) * 0.3, u * 0.15, 0)
				for p in wings:
					p[0].rotation.z = p[1] * sin(w * 90.0) * 0.9, 0.0, 1.0, 3.2)
			t.tween_interval(3.0)
			t.tween_callback(bird.queue_free)
			room.sfx("../owl_hoot_distant", 0, -10.0, 2.4)
		"lamp":
			fx._flash(hand, Color("ffe0a0"), 5.0, 3.0)
			for j in 26:      # the beam, out over your shoulder
				var far := hand + _toward_you(k.position).rotated(Vector3.UP, 0.5) * (1.0 + j * 0.22)
				fx._fly(fx._bit(0.015 + j * 0.003, fx._mat(Color(1.0, 0.9, 0.6, 0.35), 2.0)), hand, far, 0.0, 1.4, j * 0.02)
		"fish":
			var fish := Node3D.new()
			add_child(fish)
			_ball(fish, 0.07, Vector3.ZERO, Color("9fb8c8"), Vector3(0.7, 0.8, 2.0))
			_ball(fish, 0.05, Vector3(0, 0, -0.17), Color("7f98a8"), Vector3(0.2, 1.3, 0.9))
			_ball(fish, 0.012, Vector3(0.04, 0.02, 0.09), Color("101010"))
			var step := k.position + _toward_you(k.position) * 0.55
			var t := fish.create_tween()
			t.tween_method(func(w: float):      # out of the basket, and flopping along the step
				var drop := clampf(w * 4.0, 0.0, 1.0)
				fish.position = hand.lerp(step, drop) + Vector3(0, sin(drop * PI) * 0.6 + (absf(sin(w * 40.0)) * 0.16 if drop >= 1.0 else 0.0) + 0.06, 0)
				fish.rotation.z = sin(w * 40.0) * 1.2 if drop >= 1.0 else 0.0, 0.0, 1.0, 3.5)
			t.tween_callback(fish.queue_free)
			room.sfx("tea/tea_pour", 0, -16.0, 0.6)
		"soup":
			for j in 30:
				var from := hand + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
				fx._fly(fx._bit(0.03, fx._mat(Color(1, 0.96, 0.9, 0.14))), from, from + Vector3(randf_range(-0.2, 0.2), randf_range(0.5, 0.9), randf_range(-0.2, 0.2)), 0.0, 2.4, j * 0.12, 3.0)
			var t := k.create_tween()      # and the yawn takes all of them with it
			t.tween_property(k, "rotation:x", 0.16, 0.9).set_trans(Tween.TRANS_SINE)
			t.tween_interval(0.5)
			t.tween_property(k, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_SINE)

func _toward_you(from: Vector3) -> Vector3:
	var to: Vector3 = room.player.position - from
	to.y = 0.0
	return to.normalized()

# ------------------------------------------------------------------ the small parts

func _ball(parent: Node3D, r: float, at: Vector3, c: Color, s := Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = room.touches._bit(r, room.touches._mat(c), s)
	mi.reparent(parent, false)
	mi.position = at
	return mi

func _slab(parent: Node3D, size: Vector3, at: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = room.touches._mat(c)
	mi.position = at
	mi.set_meta("aim_hidden", true)
	mi.set_meta("sight_skip", true)
	parent.add_child(mi)

## the lit room behind the door: dark at the lintel, firelight low down
func _quad(parent: Node3D, size: Vector2, at: Vector3) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color("150c07"), Color("5c3416"), Color("c9863c")])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.position = at
	mi.set_meta("aim_hidden", true)
	mi.set_meta("sight_skip", true)
	parent.add_child(mi)
