extends "res://scripts/hidden_room.gd"
## The Seal Slip (down the hatch in the Boathouse): a sea cave, and a seal called Bannock. Strike one of the three
## hanging stones to tell her where to dive (the long stone: the kelp bed; the middle: the wreck; the short: the deep).
## At high tide throw her a herring: she dives, and comes back with something laid on the ledge. Shelve it in a niche;
## a thing you already have she takes back, offended. One fetch a tide. At low tide she is asleep on the rock, and will
## have her chin scratched. Thirty gifts, ten a diving ground; some only in storms, some only at night.

const GROUNDS := ["the kelp bed", "the wreck", "the deep"]
const GIFTS := [
	["a left boot", "a mermaid's purse", "a crab claw, very clean", "a green glass float", "a razor shell", "a ribbon of kelp tied in a bow", "a sea-urchin's shell", "a cork with a face drawn on", "storm wrack: a tangle with a starfish in it", "a glowing sea-gooseberry in a shell of water"],
	["a brass button", "a spoon with the castle crest", "a bottle with a note that just says 'hello'", "a ship's biscuit, intact", "a pewter mug", "a key to nothing", "a porthole ring", "a clay pipe", "storm wrack: a length of gilded rail", "a lantern glass that still holds a little light"],
	["a perfectly round stone", "a white pebble with a hole", "a tooth the size of your thumb", "a blue marble", "a pearl, small and lopsided", "an anchor the length of a finger", "a black shell that hums", "a stone shaped like a seal", "storm wrack: a lump of sea-coal", "a jar of cold light from the bottom"]]

var water: MeshInstance3D
var seal: Node3D
var pup: Node3D
var gift: MeshInstance3D
var shelf: Node3D
var stones := []
var dive := -1.0
var sea: AudioStreamPlayer

func _init() -> void:
	KEYS = {"strike the long stone": "s0", "strike the middle stone": "s1", "strike the short stone": "s2", "throw her a herring": "fish",
		"shelve what she brought": "shelve", "scratch her chin": "chin", "look at the row of left boots": "boots"}

func build() -> void:
	if not state.get("have") is Array:
		state.have = []
	state.ground = int(state.get("ground", 0))
	state.fish = int(state.get("fish", 0))
	var rock := mat(Color(0.22, 0.25, 0.25), 0.95)
	water = box(root, Vector3(7.0, 0.05, 2.9), mat(Color(0.1, 0.45, 0.4), 0.05, 0.0, 0.35, 0.72), Vector3(3.5, -0.3, 4.6))
	box(root, Vector3(7.0, 1.0, 2.9), mat(Color(0.03, 0.1, 0.1), 0.9), Vector3(3.5, -1.0, 4.6))
	lamp(root, Vector3(3.5, 0.2, 4.8), Color(0.3, 0.9, 0.7), 1.2, 5.0)      # green light coming up through the water
	lamp(root, Vector3(3.5, 1.6, 5.8), Color(0.7, 0.85, 0.9), 0.7, 5.0)      # the cave mouth
	for k in 7:      # an irregular edge
		ball(root, 0.3 + (k % 3) * 0.1, rock, Vector3(0.4 + k * 1.05, 0.0, 3.25 + (k % 2) * 0.12), Vector3(1.4, 0.6, 1.0))
	ball(root, 0.55, rock, Vector3(6.3, -0.15, 3.75), Vector3(1.5, 0.6, 1.1))      # the hauling-out rock
	# three slates on ropes
	for k in 3:
		var len := 0.75 - k * 0.2
		var x := 2.3 + k * 0.7
		rod(root, Vector3(x, 3.0, 2.7), Vector3(x, 1.5 + len * 0.5 + k * 0.1, 2.7), 0.008, mat(Color(0.6, 0.5, 0.35), 0.9))
		stones.append(box(root, Vector3(0.16, len, 0.04), mat(Color(0.3, 0.33, 0.38), 0.6), Vector3(x, 1.5 + k * 0.1, 2.7)))
	# eleven left boots, each chalked with a year
	for k in 11:
		box(root, Vector3(0.1, 0.22, 0.24), mat(Color.from_hsv(0.08, 0.3, 0.2 + (k % 3) * 0.06), 0.8), Vector3(0.22, 0.11, 0.8 + k * 0.2))
	# the niches
	shelf = Node3D.new()
	root.add_child(shelf)
	for k in 30:
		box(root, Vector3(0.2, 0.2, 0.02), mat(Color(0.12, 0.13, 0.13), 0.9), _niche(k) + Vector3(0, 0, -0.06))
	gift = ball(root, 0.07, mat(Color(0.9, 0.8, 0.5), 0.4, 0.0, 0.8), Vector3(4.6, 0.08, 2.9))
	gift.visible = state.has("held")
	seal = _seal(1.0)
	pup = _seal(0.5)
	pup.visible = false
	sea = bed("../sea_surf_distant", -10.0)
	_shelves()
	found("Found the Seal Slip under the Boathouse. Something sleek in the water is watching you.")
	later(1.5, func(): say("High tide. A grey whiskered head comes up out in the green and looks at you, then at the herring bucket, then at you." if _high() else "Low tide. On the flat rock, a seal is asleep, upside down, with every sign of satisfaction.", 5.0))

func _seal(s: float) -> Node3D:
	var n := Node3D.new()
	n.scale = Vector3(s, s, s)
	root.add_child(n)
	var grey := mat(Color(0.42, 0.44, 0.47), 0.35)
	ball(n, 0.3, grey, Vector3(0, 0, 0), Vector3(1.0, 0.85, 1.9))
	ball(n, 0.2, grey, Vector3(0, 0.12, 0.5))
	for sx in [-0.08, 0.08]:
		ball(n, 0.03, mat(Color(0.03, 0.03, 0.04), 0.1), Vector3(sx, 0.2, 0.66))
	ball(n, 0.025, mat(Color(0.1, 0.08, 0.08), 0.3), Vector3(0, 0.12, 0.7))
	return n

func _niche(k: int) -> Vector3:
	return Vector3(3.35 + (k % 10) * 0.23, 0.55 + (k / 10) * 0.4, 0.42)

func _shelves() -> void:
	for c in shelf.get_children():
		c.queue_free()
	for h in state.have:
		var k := int(h)
		ball(shelf, 0.06, mat(Color.from_hsv(fposmod(k * 0.137, 1.0), 0.5, 0.85), 0.4, 0.0, 1.5 if k % 10 == 9 else 0.0), _niche(k))

## two high tides a castle day
func _high() -> bool:
	return fposmod(hour() - 3.0, 12.0) < 6.0

func _tide_no() -> int:
	return day() * 4 + int(fposmod(hour() - 3.0, 24.0) / 6.0)

func _bold() -> float:      # how near she comes: far out at first, at the ledge after five fish
	return clampf(int(state.fish) / 5.0, 0.0, 1.0)

func press(key: String, _i: int) -> void:
	match key:
		"s0", "s1", "s2":
			var k := int(key.right(1))
			state.ground = k
			note([-12.0, -7.0, -3.0][k], -4.0)
			var st: MeshInstance3D = stones[k]
			var sw := tw()
			sw.tween_property(st, "rotation:z", 0.25, 0.15)
			sw.tween_property(st, "rotation:z", -0.15, 0.3)
			sw.tween_property(st, "rotation:z", 0.0, 0.4)
			say("The slate rings, and the cave holds the note. %s" % ("Out in the water, Bannock turns her head: " + GROUNDS[k] + ", then." if _high() else "Bannock opens one eye, notes it for later (" + GROUNDS[k] + "), and shuts it again."), 4.0)
		"fish":
			if not _high():
				say("She is asleep on the rock. You do not throw herrings at a sleeping seal. Come back at high tide.", 4.0)
				return
			if dive >= 0.0:
				return
			if state.has("held"):
				say("She is waiting for you to shelve what she brought first. She has standards.", 3.5)
				return
			if int(state.get("tide", -1)) == _tide_no():
				say("She has had her herring this tide, and lies on her back in the swell, digesting. Next tide.", 4.0)
				return
			state.tide = _tide_no()
			state.fish = int(state.fish) + 1
			dive = 0.0
			sfx("tea/tea_pour", -4.0, 0.6)
			say("The herring turns over in the air. She has it before it lands, and goes down for %s without a ripple." % GROUNDS[int(state.ground)], 4.0)
		"shelve":
			if not state.has("held"):
				say("Thirty little niches cut in the rock. %d of them have something in. %s" % [state.have.size(), "Nothing on the ledge to shelve just now."], 3.5)
				return
			var g := int(state.held)
			state.erase("held")
			gift.visible = false
			if g in state.have:
				say("You have one of those. Bannock takes it back off the ledge, pointedly, and sinks with it. You have offended a seal.", 5.0)
			else:
				state.have.append(g)
				_shelves()
				sfx("tea/cup_clink_2", -10.0)
				say("Into a niche: %s. (%d of 30)" % [GIFTS[g / 10][g % 10], state.have.size()], 3.5)
				if state.have.size() == 30:
					if keepsake("seal_whisker", "a seal's whisker", "Thirty gifts in thirty niches. Bannock left the whisker on the ledge herself.", [0.8, 0.8, 0.82]):
						room.keep("Filled every niche in the Seal Slip. Bannock approves, as far as anyone can tell.")
		"chin":
			if _high():
				say("She is out in the water and keeps exactly one arm's length further than your arm. At low tide she sleeps on the rock.", 4.0)
				return
			sfx("creatures/cat_purr", -10.0, 0.6)
			say("You scratch her under the chin. She sighs like a bellows, rolls over, and presents the other side.", 4.5)
			tw().tween_property(seal, "rotation:z", seal.rotation.z + PI, 1.5)
		"boots":
			read(["Eleven left boots in a row along the ledge, each chalked with a year: 1702, 1760, 1811... the newest says 'MINE, and I want the other one. — T.R.'\n\nHer first gift to every keeper is always a single left boot. Nobody has ever been brought a right one."])
	save()

func labels() -> void:
	label("fish", "throw her a herring (for %s)" % GROUNDS[int(state.ground)] if _high() else "the herring bucket (she is asleep)")
	label("shelve", "shelve what she brought" if state.has("held") else "look at the niches (%d of 30)" % state.have.size())
	label("chin", "scratch her chin" if not _high() else "watch Bannock")

func _bring() -> void:
	var g := int(state.ground) * 10
	if int(state.fish) <= 1:
		g = 0      # always a left boot first
	else:
		var pick := randi() % 8
		if weather() == "storm":
			pick = 8 if randf() < 0.6 else pick
		elif (hour() >= 20.0 or hour() < 5.0) and randf() < 0.5:
			pick = 9
		g += pick
		for k in 4:      # she tries a little not to repeat herself
			if g in state.have and randf() < 0.7:
				g = int(state.ground) * 10 + randi() % 8
	state.held = g
	gift.visible = true
	sfx("tea/tea_pour", -6.0, 0.5)
	say("She surfaces at the ledge, blowing, and lays it at your boots with great care: %s." % GIFTS[g / 10][g % 10], 5.0)
	save()
	labels()

func tick(dt: float) -> void:
	var high := _high()
	water.position.y = lerpf(water.position.y, -0.12 if high else -0.5, 0.01)
	if dive >= 0.0:
		dive += dt
		seal.position.y = lerpf(seal.position.y, -1.2, 0.05)
		if dive > 6.0:
			dive = -1.0
			seal.position = Vector3(4.2, -0.6, 3.6)
			_bring()
		return
	if high:
		var far := lerpf(5.4, 3.7, _bold())
		seal.position = seal.position.lerp(Vector3(3.5 + sin(t * 0.3) * 1.5, water.position.y - 0.05 + sin(t * 1.2) * 0.04, far + cos(t * 0.23) * 0.2), 0.03)
		seal.rotation = Vector3(-0.5, PI + sin(t * 0.3) * 0.4, 0)
	else:
		seal.position = seal.position.lerp(Vector3(6.3, 0.32, 3.75), 0.03)
		seal.rotation.x = 0.0
		seal.rotation.y = lerp_angle(seal.rotation.y, PI / 2, 0.03)
		seal.scale.y = 1.0 + sin(t * 0.9) * 0.03      # breathing
	pup.visible = high and int(state.fish) >= 15 and season() == "spring"
	if pup.visible:
		pup.position = seal.position + Vector3(0.6, sin(t * 2.3) * 0.08, 0.3)      # copies her, badly
		pup.rotation = Vector3(-0.5, PI + sin(t * 0.9) * 0.9, 0)
