extends "res://scripts/hidden_room.gd"
## The Speaking-Tube Exchange (behind the Post Room's pigeonholes): twelve corked brass tubes, one to a room. Pull a
## cork: a puff of that room's air, and its sound comes thin and brassy down the tube, as it is at this hour and in
## this weather. Up to four may be open; a fifth pops the oldest back in. It is the quickest way to learn by ear who
## is still up.

const LINES := ["Kitchen", "Library", "Rain Room", "Hall of Hours", "Bell Gallery", "Owl Loft", "Boathouse", "Tide Cistern", "Common Room", "Headmaster", "Elenwë", "Greenhouse"]
const PUFF := [Color(1, 1, 1), Color(0.9, 0.8, 0.6), Color(0.6, 0.7, 0.9), Color(0.9, 0.75, 0.3), Color(0.8, 0.85, 0.9), Color(0.75, 0.65, 0.5),
	Color(0.5, 0.8, 0.8), Color(0.3, 0.6, 0.6), Color(1.0, 0.6, 0.3), Color(0.6, 0.5, 0.45), Color(0.8, 0.9, 0.75), Color(0.4, 0.8, 0.4)]

var corks := []
var open := []            # line numbers, oldest first
var beds := {}            # line -> AudioStreamPlayer
var next := {}            # line -> seconds until its next small sound

func _init() -> void:
	KEYS = {"cork them all": "all"}
	for k in LINES.size():
		KEYS["the tube marked %s" % LINES[k]] = "t%d" % k

## "a narrow vaulted slot ribbed with brass tubes like the inside of an organ": dark panelling, a steep vault, and
## every tube climbing it to the great pipe along the crown
func _vault(u: float) -> float:
	return 2.02 + 0.93 * sqrt(maxf(0.0, sin(clampf(u, 0.0, 1.0) * PI)))

func _dress(brass: Material) -> void:
	shell_light = 0.45
	paint(["n_wall_"], skin("dark_wood", Color("7a5a44"), 1.2, 0.7))
	paint(["n_floor"], skin("old_wood_floor", Color("c09a78"), 1.4, 0.75))
	put_away(["n_ceiling", "cornice_", "skirt_"])
	var vault := skin("dark_wood", Color("4a3830"), 1.2, 0.75)
	surf(root, vault, 28, 2, func(u: float, v: float) -> Vector3:
		return Vector3(u * 2.6, _vault(u), v * 5.0))
	for k in 9:      # brass ribs following the vault, between the tubes
		var pts := []
		for i in 21:
			var u := i / 20.0
			pts.append(Vector3(0.02 + u * 2.56, _vault(u) - 0.02, clampf(0.29 + k * 0.62, 0.0, 4.98)))
		bent(root, pts, 0.016, brass)
	rod(root, Vector3(1.3, 2.84, 0.0), Vector3(1.3, 2.84, 5.0), 0.1, brass)
	var red := mat(Color(0.5, 0.12, 0.09), 0.5, 0.3)
	for k in 4:      # flanges and a red hand-wheel or two on the great pipe
		ring(root, 0.13, 0.03, brass, Vector3(1.3, 2.84, 0.6 + k * 1.24), Vector3(PI / 2, 0, 0))
	for z in [1.22, 3.7]:
		rod(root, Vector3(1.3, 2.74, z), Vector3(1.3, 2.52, z), 0.012, brass)
		ring(root, 0.11, 0.018, red, Vector3(1.3, 2.52, z))
		for i in 3:
			box(root, Vector3(0.2, 0.01, 0.012), red, Vector3(1.3, 2.52, z), Vector3(0, i * PI / 3.0, 0))
	for z in [1.0, 2.55, 4.1]:
		ball(root, 0.035, mat(Color(1.0, 0.72, 0.38), 1.0, 0.0, 3.0), Vector3(1.3, 2.34, z))
		rod(root, Vector3(1.3, 2.74, z), Vector3(1.3, 2.36, z), 0.004, mat(Color(0.08, 0.07, 0.06), 0.8))
		lamp(root, Vector3(1.3, 2.2, z), Color(1.0, 0.7, 0.4), 0.55, 2.8)

func build() -> void:
	if not state.get("heard") is Dictionary:
		state.heard = {}
	var brass := mat(Color(0.8, 0.62, 0.26), 0.3, 0.8)
	var cork := mat(Color(0.6, 0.45, 0.3), 0.9)
	_dress(brass)
	for k in LINES.size():
		var west := k < 6
		var x := 0.12 if west else 2.48
		var z := 0.6 + (k % 6) * 0.62
		var dirx := 1.0 if west else -1.0
		rod(root, Vector3(x, 2.15, z), Vector3(x, 1.6, z), 0.035, brass)
		var up := []      # on up the curve of the vault to the great pipe at the crown
		for i in 8:
			var u := (i / 7.0) * 0.43
			var ux := 0.12 + (u / 0.43) * 1.08
			up.append(Vector3(ux if west else 2.6 - ux, _vault(ux / 2.6) - 0.07 if i > 0 else 2.15, z))
		bent(root, up, 0.035, brass)
		rod(root, Vector3(x, 1.6, z), Vector3(x + dirx * 0.14, 1.55, z), 0.035, brass)
		cyl(root, 0.06, 0.04, 0.06, brass, Vector3(x + dirx * 0.16, 1.55, z), Vector3(0, 0, PI / 2 * dirx))
		corks.append(cyl(root, 0.035, 0.03, 0.06, cork, Vector3(x + dirx * 0.2, 1.55, z), Vector3(0, 0, PI / 2)))
		var plate := Vector3(x + dirx * 0.03, 1.36, z)
		box(root, Vector3(0.01, 0.07, 0.3), mat(Color(0.95, 0.94, 0.9), 0.3), plate)
		text(root, LINES[k].to_upper(), 0.0016, Color(0.1, 0.1, 0.3), plate + Vector3(dirx * 0.008, 0, 0), Vector3(0, PI / 2 * dirx, 0))
	box(root, Vector3(0.01, 0.12, 0.3), mat(Color(0.95, 0.94, 0.9), 0.3), Vector3(2.44, 1.2, 2.46))
	text(root, "NOT AFTER TEN.\nHe snores in B flat.", 0.0012, Color(0.1, 0.1, 0.1), Vector3(2.43, 1.2, 2.46), Vector3(0, -PI / 2, 0))
	found("Found the Speaking-Tube Exchange behind the Post Room. Every room in the castle has a tube, and they all come out here.")

## what comes down a line now: [words, a sound that keeps going (or ""), a small sound now and then (or ""), its pitch]
func _line(k: int) -> Array:
	var h := hour()
	var night := h >= 22.0 or h < 6.0
	var w := weather()
	var wet := w in ["drizzle", "rain", "storm"]
	match k:
		0:
			if night:
				return ["The Kitchen, banked down for the night. Under the tick of the range cooling: a cat, purring, on something it is not allowed on.", "creatures/cat_purr", "", 1.0]
			if h < 10.0:
				return ["The Kitchen at breakfast. Spoons, a kettle, Mother Hesketh saying 'who has had the last of the marmalade', and nobody owning up.", "fire/fire_small", "tea/spoon_stir", 1.0]
			return ["The Kitchen. The fire, a spoon going round a pot, and somebody humming the same four bars over and over.", "fire/fire_small", "tea/spoon_stir", 0.9]
		1:
			return ["The Library. A page turns. A long time later, another. Somebody is reading with their whole attention." if not night else "The Library at night. The fire settling, and the books keeping very still, as if listening back.", "", "paper/page_turn_1" if not night else "fire/log_settle", 1.0]
		2:
			if w == "storm":
				return ["The Rain Room, in a storm: the whole roof drumming, and now and then the thunder comes down the tube like someone moving furniture.", "../rain_roof_slate_storm", "weather/thunder_far", 1.0]
			if wet:
				return ["The Rain Room. Rain on the slates, exactly as heavy as it is outside, and a gutter talking to itself.", "../rain_roof_slate_steady" if w == "rain" else "rain/rain_roof_slate_drizzle", "", 1.0]
			return ["The Rain Room, dry. A pigeon walking about on the slates in what sounds like boots." if w != "snow" else "The Rain Room under snow. No sound at all, the particular no-sound of a roof with a quilt on.", "", "foley/footstep_stone_1" if w != "snow" else "", 1.8]
		3:
			return ["The Hall of Hours. A hundred clocks, none agreeing, and under them the great one, which is the only one that is right: it is about %d o'clock." % (int(h) % 12 if int(h) % 12 != 0 else 12), "castle/clock_tick", "chime", 0.5]
		4:
			if w in ["storm", "rain"]:
				return ["The Bell Gallery. The wind is in the bells and they are muttering, all five, like people talking in their sleep.", "../wind_storm", "chime", 0.6]
			return ["The Bell Gallery. Nothing. The bells only talk in wind. A rope creaks once, to itself.", "", "castle/beam_creak_1", 1.0]
		5:
			if night:
				return ["The Owl Loft. They are awake. One asks the question; after a long think, another answers it.", "", "../owl_hoot_distant", 1.0]
			return ["The Owl Loft by day. Feathers settling. One long, offended sigh. A single feather comes down the tube and lands on your sleeve.", "", "foley/cloth_pillow_1", 1.6]
		6:
			return ["The Boathouse. The sea under the boards, and a rope working against a post." + (" Far off, the foghorn." if w == "fog" else ""), "../sea_surf_distant", "../foghorn_distant" if w == "fog" else "castle/beam_creak_2", 1.0]
		7:
			return ["The Tide Cistern. One drip. A long wait. Another, a different note. It is playing something, very slowly, and has been for centuries.", "", "chime", 0.35]
		8:
			if night:
				return ["The Common Room, late. The fire, and one armchair that creaks when its occupant turns a page. Somebody could not sleep either.", "fire/fire_hearth", "foley/rocking_chair_creak_1", 1.0]
			return ["The Common Room. The fire, cups, and three people all explaining the rules of the same game differently.", "fire/fire_hearth", "tea/cup_clink_1", 1.0]
		9:
			if h >= 22.0 or h < 6.0:
				return ["The Headmaster's Office, after ten. Two corks were jammed in this one, and now you know why. He snores. In B flat.", "", "pipe/pipe_puff", 0.45]
			return ["The Headmaster's Office. A pen. A pause. 'Hm.' A puff of the pipe. The pen again. He is writing somebody a very kind letter and enjoying it.", "", "pipe/pipe_puff", 1.0]
		10:
			if h >= 22.0 and h < 23.0:
				return ["Elenwë's room, between ten and eleven: her music box, the one she winds every night, thin and silver down the tube.", "music/music_box_lullaby", "", 1.0]
			if night:
				return ["Elenwë's room. Quiet. One candle's worth of quiet. She is asleep, or reading with it shaded.", "", "", 1.0]
			return ["Elenwë's room. A page, a pen, and now and then a line said aloud in Elvish to hear how it sounds.", "", "paper/page_turn_2", 1.0]
		_:
			if wet:
				return ["The Greenhouse. Rain on a thousand panes, and under it Gerald, rustling, enjoying every drop.", "rain/rain_greenhouse_glass", "", 1.0]
			return ["The Greenhouse. The brass mister hissing, something unfurling with a small wet sound, and Gerald rustling when he thinks nobody is listening.", "", "foley/cloth_sheets_1", 0.6]

func _shut(k: int) -> void:
	open.erase(k)
	if beds.has(k):
		if beds[k] != null:
			beds[k].queue_free()
		beds.erase(k)
	var c: MeshInstance3D = corks[k]
	c.visible = true
	if c.has_meta("home"):      # back from wherever it popped to
		if c.has_meta("pop"):
			(c.get_meta("pop") as Tween).kill()
		c.rotation = c.get_meta("turned")
		tw().tween_property(c, "position", c.get_meta("home"), 0.25).set_trans(Tween.TRANS_SINE)

func press(key: String, _i: int) -> void:
	if key == "all":
		for k in open.duplicate():
			_shut(k)
		sfx("foley/drawer_open", -10.0, 2.0)
		say("Every cork goes home. The slot is silent again, the particular silence of a great many rooms being elsewhere.", 3.5)
		return
	var k := int(key.trim_prefix("t"))
	if k in open:
		_shut(k)
		sfx("foley/drawer_open", -12.0, 2.2)
		say("You push the cork back in. %s goes quiet." % LINES[k], 2.0)
		return
	if open.size() >= 4:
		var old: int = open[0]
		_shut(old)
		sfx("foley/drawer_open", -12.0, 2.2)
	open.append(k)
	var cork: MeshInstance3D = corks[k]      # out with a pop, tumbling, to swing on its string below the mouth
	if not cork.has_meta("home"):
		cork.set_meta("home", cork.position)
		cork.set_meta("turned", cork.rotation)
	var home: Vector3 = cork.get_meta("home")
	var aisle: float = signf(room.player.position.x - home.x)
	var t := tw()
	cork.set_meta("pop", t)
	t.tween_property(cork, "position", home + Vector3(aisle * 0.22, 0.12, 0), 0.14).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(cork, "rotation:x", TAU * 2.0, 0.6)
	t.tween_property(cork, "position", home + Vector3(aisle * 0.05, -0.28, 0), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var l := _line(k)
	sfx("tea/cup_clink_2", -8.0, 0.7)      # the pop
	var c: MeshInstance3D = corks[k]
	var p := motes(root, c.position, PUFF[k], 12, Vector3(0.05, 0.05, 0.05), 0.2, 0.012, 1.5)
	p.one_shot = true
	if str(l[1]) != "":
		beds[k] = bed(str(l[1]), -20.0, float(l[3]) if str(l[2]) == "" else 1.0)
	next[k] = 0.6
	say(str(l[0]), 6.5)
	if not state.heard.has(str(k)):
		state.heard[str(k)] = true
		if state.heard.size() == LINES.size():
			if keepsake("tube_cork", "a spare cork", "From the Speaking-Tube Exchange. You have listened in on every room in the castle, and they none of them know.", [0.65, 0.5, 0.35]):
				room.keep("Listened down all twelve speaking tubes behind the Post Room.")
		save()

func labels() -> void:
	for k in LINES.size():
		label("t%d" % k, ("cork the %s tube" if k in open else "pull the cork marked %s") % LINES[k])

func tick(dt: float) -> void:
	for k in open:
		next[k] = float(next.get(k, 1.0)) - dt
		if next[k] <= 0.0:
			var l := _line(k)
			next[k] = 3.0 + randf() * 4.0
			if str(l[2]) == "chime":
				note(-14.0 + (randi() % 5) * 2.0 if k == 7 else -9.0, -16.0)
			elif str(l[2]) != "":
				sfx(str(l[2]), -16.0, float(l[3]))
