extends "res://scripts/hidden_room.gd"
## The Hour Bay (behind the hanging garden in the Greenhouse): eight panes, each holding the light of one hour. Look
## through a pane and you see the Orchard Court's long table below as it is at that hour, in today's season and
## weather. Press the same pane again to unlatch it: that hour's light floods the bay, the castle's clock is set to
## that hour, and the brass star hops to the pane. It is the pleasantest way to choose your hour: by seeing it first.

const NAMES := ["midnight", "three in the morning", "dawn", "nine in the morning", "noon", "three in the afternoon", "dusk", "nine at night"]
const HOURS := [0.0, 3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0]
const TINT := [Color(0.12, 0.14, 0.4), Color(0.2, 0.16, 0.36), Color(0.95, 0.6, 0.55), Color(0.75, 0.9, 1.0), Color(1.0, 1.0, 0.92), Color(1.0, 0.88, 0.6), Color(1.0, 0.5, 0.25), Color(0.3, 0.25, 0.5)]
const WHO := ["Mother Hesketh", "the Headmaster", "Elenwë", "Juniper", "Tobiah", "Pip", "Wynn"]
const C := Vector3(1.5, 0.0, 1.6)

var panes := []
var star: Node3D
var flood: OmniLight3D
var looked := -1

func _init() -> void:
	KEYS = {"read the almanac": "almanac"}
	for k in 8:
		KEYS["the %s pane" % NAMES[k]] = "p%d" % k

var now_view: ShaderMaterial

func _view_mat(h: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/orchard_view.gdshader")
	m.set_shader_parameter("hour", h)
	return m

## "a glass lantern you stand inside, sticking out over the Orchard Court": the walls and roof are sky and orchard at
## the hour the castle is in, held in iron glazing bars, and each pane shows the same view at its own hour
func _dress(brass: Material) -> void:
	shell_light = 0.35
	now_view = _view_mat(hour())
	paint(["n_wall_", "n_ceiling"], now_view)
	put_away(["cornice_", "skirt_"])
	var iron := mat(Color(0.14, 0.17, 0.16), 0.5, 0.5)
	for k in 8:      # posts between the panes, and ribs from them to a brass crown
		var a := k * TAU / 8.0
		var foot := C + Vector3(sin(a) * 1.38, 0, cos(a) * 1.38)
		if k != 4:      # (the way back is behind this one)
			rod(root, foot, foot + Vector3(0, 2.75, 0), 0.03, iron)
		var pts := []
		for i in 7:
			var u := i / 6.0 * PI / 2.0
			pts.append(C + Vector3(sin(a) * 1.38 * cos(u), 2.75 + 0.42 * sin(u), cos(a) * 1.38 * cos(u)))
		bent(root, pts, 0.022, iron)
		for y in [0.12, 2.75]:
			var b := a + TAU / 8.0
			if y > 1.0 or (k != 3 and k != 4):
				rod(root, C + Vector3(sin(a) * 1.38, y, cos(a) * 1.38), C + Vector3(sin(b) * 1.38, y, cos(b) * 1.38), 0.025, iron)
	ball(root, 0.09, brass, C + Vector3(0, 3.14, 0))

func build() -> void:
	var brass := mat(Color(0.8, 0.62, 0.26), 0.3, 0.8)
	_dress(brass)
	for k in 8:
		var a := PI / 8 + k * TAU / 8.0
		var n := Node3D.new()
		n.position = C + Vector3(sin(a) * 1.3, 0, cos(a) * 1.3)
		n.rotation.y = a
		root.add_child(n)
		panes.append(n)
		box(n, Vector3(0.85, 2.6, 0.03), _view_mat(HOURS[k]), Vector3(0, 1.45, 0))
		for sx in [-0.45, 0.45]:
			box(n, Vector3(0.04, 2.7, 0.05), brass, Vector3(sx, 1.45, 0))
		text(n, ["XII", "III", "VI", "IX", "XII", "III", "VI", "IX"][k], 0.003, Color(0.95, 0.85, 0.55), Vector3(0, 2.55, -0.03), Vector3(0, PI, 0), true)
		# the pane's colour lying on the floor: a wedge of the wheel
		var from := a - TAU / 16.0 + 0.012
		surf(root, mat(TINT[k].darkened(0.25), 0.35, 0.0, 0.22), 6, 1, func(u: float, v: float) -> Vector3:
			var q := from + (1.0 - u) * (TAU / 8.0 - 0.024)
			return C + Vector3(sin(q), 0, cos(q)) * (0.22 + 1.04 * v) + Vector3(0, 0.014, 0))
	cyl(root, 0.2, 0.2, 0.014, brass, C + Vector3(0, 0.014, 0), Vector3.ZERO, 32)
	star = Node3D.new()
	root.add_child(star)
	for k in 4:
		box(star, Vector3(0.16, 0.025, 0.01), mat(Color(1.0, 0.85, 0.4), 0.3, 0.8, 1.5), Vector3.ZERO, Vector3(0, 0, k * PI / 4))
	flood = lamp(root, C + Vector3(0, 1.6, 0), Color(1, 1, 1), 1.2, 4.0)
	text(root, "I SAW who took the last tart.\nNine o'clock, third chair.\n— H.", 0.0011, Color(0.2, 0.2, 0.2), panes[4].position + Vector3(-sin(PI / 8 + 4 * TAU / 8.0) * 0.03, 1.2, -cos(PI / 8 + 4 * TAU / 8.0) * 0.03), Vector3(0, PI / 8 + 4 * TAU / 8.0 + PI, 0))
	_now()
	found("Found the Hour Bay behind the Greenhouse's hanging garden: eight panes of eight hours, and a latch on each.")

func _pane_now() -> int:
	return int(fposmod(hour() + 1.5, 24.0) / 3.0) % 8

func _now() -> void:
	var k := _pane_now()
	var a := PI / 8 + k * TAU / 8.0
	star.position = C + Vector3(sin(a) * 1.24, 2.1, cos(a) * 1.24)
	star.rotation.y = a
	flood.light_color = TINT[k].lerp(Color.WHITE, 0.3)

## the long table in the Orchard Court below, at that pane's hour, today
func _view(k: int) -> String:
	var s := season()
	var w := weather()
	var d := day()
	var sky := {"clear": "", "drizzle": " A fine drizzle silvers everything.", "rain": " It is raining on the table, steadily.", "storm": " The storm has the cloth by one corner.",
		"fog": " Fog has come up from the sea and the far end of the table is a rumour.", "snow": " Snow lies along the table like a second cloth."}[w] as String
	var fruit := {"spring": "blossom on the cloth", "summer": "a bowl of cherries", "autumn": "windfall apples in a row", "winter": "a lantern in a ring of holly"}[s] as String
	var rare := (d * 7 + k * 3) % 5 == 0
	var a: String = WHO[(d + 1) % 7]
	var b: String = WHO[(d + 4) % 7]
	var line := ""
	match k:
		0: line = "Midnight. Two candles left burning at the long table, at the places of %s and %s, who are still talking." % [a, b] + (" A third, very faint and blue, has joined them." if rare else "")
		1: line = "Three in the morning. Nobody. A fox is on the cloth, walking down the middle of the table as if inspecting it." + (" It has found the butter." if rare else "")
		2: line = "Dawn. Dew on every chair, mist lying in the orchard, and a wren on the back of the Headmaster's chair, singing at the whole castle." + (" Juniper is out already, barefoot, with a cup." if rare else "")
		3: line = "Nine in the morning. Tobiah's ladder is against the nearest tree, and Tobiah's boots are at the top of it. On the table: %s." % fruit + (" Pip is under the table, holding the ladder, sort of." if rare else "")
		4: line = "Noon. The table blazes white. Pip is asleep in the sun in the middle of it, exactly where the pie will go." + (" Someone has put a napkin over his face, kindly." if rare else "")
		5: line = "Three in the afternoon. The cloth is flapping, one corner pinned by a teapot. %s is reading in the end chair with their feet up." % a + (" The teapot is winning." if rare else "")
		6: line = "Dusk. The table is being laid: %s is putting out plates, and %s is following behind moving every fork a quarter inch." % [b, a] + (" Lanterns are going up in the trees one by one, by themselves." if rare else "")
		7: line = "Nine at night. Supper: a candle at every place, each a different colour, %s in the middle. %s sits by %s tonight. The candle at the third chair is the Headmaster's, and there is one tart left." % [fruit, a, b] + (" It has just gone." if rare else "")
	return line + sky

func press(key: String, _i: int) -> void:
	if key == "almanac":
		read(["[font_size=24]A Cracked Almanac[/font_size]\n\n[i]Hung on a nail, much thumbed[/i]",
			"Eight panes, eight hours. Look through one and it shows you the long table in the Orchard Court at its own hour, today, in today's weather. Nobody remembers who glazed it. The glass simply keeps the hour the way a greenhouse keeps warmth.",
			"Unlatch a pane and the castle takes its hour. The brass star hangs on the pane we are living in.\n\n[i]In pencil:[/i] 'Do not unlatch three in the morning to see the fox and then complain that it is three in the morning. — T.R.'"])
		return
	var k := int(key.trim_prefix("p"))
	if looked != k:
		looked = k
		sfx("tea/cup_clink_1", -16.0, 0.6)
		say(_view(k), 8.0)
		var t := tw()
		t.tween_property(flood, "light_color", TINT[k].lerp(Color.WHITE, 0.2), 0.6)
		return
	looked = -1
	set_hour(HOURS[k])
	_now()
	sfx("foley/wardrobe_door", -8.0, 1.5)
	note([-5.0, -3.0, 0.0, 4.0, 7.0, 4.0, 0.0, -3.0][k], -8.0)
	var n: Node3D = panes[k]
	var sw := tw()
	sw.tween_property(n, "rotation:x", -0.3, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sw.tween_property(n, "rotation:x", 0.0, 1.5).set_delay(1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var fl := tw()
	fl.tween_property(flood, "light_energy", 4.0, 0.4)
	fl.tween_property(flood, "light_energy", 1.2, 2.5)
	say("The pane swings out. The light of %s floods the bay, and all through the castle the clocks agree with it. The brass star hops across to hang here." % NAMES[k], 6.0)
	state.set_count = int(state.get("set_count", 0)) + 1
	if not state.get("seen") is Dictionary:
		state.seen = {}
	state.seen[str(k)] = true
	if state.seen.size() == 8:
		if keepsake("hour_bay_star", "a small brass star", "From the Hour Bay. You have lived in all eight panes.", [1.0, 0.85, 0.4]):
			room.keep("Unlatched all eight panes of the Hour Bay.")
	save()

func labels() -> void:
	var now := _pane_now()
	for k in 8:
		if looked == k:
			label("p%d" % k, "unlatch the %s pane (set the castle to this hour)" % NAMES[k])
		else:
			label("p%d" % k, "look through the %s pane%s" % [NAMES[k], " (the star hangs here)" if k == now else ""])

func tick(_dt: float) -> void:
	star.rotation.z = sin(t * 0.8) * 0.3
	now_view.set_shader_parameter("hour", hour())
	var wet := weather() in ["drizzle", "rain", "storm"]
	now_view.set_shader_parameter("rain", 1.0 if wet else 0.0)
	if int(t * 2.0) % 20 == 0:
		_now()
