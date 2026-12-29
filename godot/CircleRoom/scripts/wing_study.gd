extends "res://scripts/small_dress.gd"
## The Study (web/study), by day and in dry weather. The export was recorded on one rainy night, so the sea window showed that
## night at noon, and the Rain Room's blue-green door stood there whatever the weather, its leaf hung beside its own hole.
## Now the window looks out on the castle's hour and weather, daylight comes in with it, and the door is what the design bible says: it
## appears beside the shelves when it rains and is plain wall when it is dry (it waits for you if you have just come
## through it). The chaise's own boxes were lost in the web room (they had slid into a comment), which left Elenwë's
## knitting and four little feet standing in the air: it is a chaise again, in the teal velvet of the window seat.

const Weather := preload("res://scripts/weather.gd")
const WINDOW := Vector3(3.2, 1.78, 7.12)      # the middle of the sea window's glass
const HOLE := [4.35, 5.1]                     # the rain door's hole in the west wall, from north to south
const RAIN_THING := "open the blue-green door"

var pane: ShaderMaterial
var sun: SpotLight3D
var casing: Node3D
var dry: Node3D
var bounce: OmniLight3D
var walnut: Material
var walnut_dark: Material
var rain_ix := -1
var out := true            # the rain door stands there
var wait := 0.0
var came_by := false       # you came in by it: it stays till you leave

func setup(r: Node3D) -> void:
	cfg = {"L": 6.4, "W": 7.0, "H": 3.6, "seed": 52}
	build_props_only(r)
	prop_materials()
	walnut = Kit.pbr("oak", Color("8a5a3c"), 0.8, 0.8, 0.0, 0.7).duplicate()
	walnut_dark = Kit.pbr("oak", Color("5d3a28"), 0.8, 0.8, 0.0, 0.7).duplicate()
	_sea()
	_rain_door()
	_gallery_door()
	_chaise()
	flush()
	wait = 0.0
	_show_door(_wet(), true)
	_arrived.call_deferred()

## (the castle writes down how you came in after this is set up)
func _arrived() -> void:
	came_by = str(room.get_viewport().get_meta("castle_arrived", "")) == "study/rain"
	if came_by and not out:
		_show_door(true, true)

func _wet() -> bool:
	if not Weather.live(room):      # a game that opens in here: nobody has said yet what the sky does
		return RainyDay.raining()
	return Weather.kind(room) in ["drizzle", "rain", "storm"]

# ---------------------------------------------------------------- the window

func _sea() -> void:
	for n in ["n389", "n390", "n391"]:      # the painted night and its two sheets of rain
		if room.nodes.get(n) != null:
			room.nodes[n].visible = false
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.9, 2.9)
	glass.mesh = q
	glass.name = "win_study_sea"
	glass.position = WINDOW
	glass.rotation.y = PI
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)
	pane = room._window(glass)
	for p in [["uMirror", 1.0], ["uSide", 0.0], ["uSea", 1.0], ["uForest", 0.0], ["uT", Vector3(0.45, 0.0, 0.0)]]:
		pane.set_shader_parameter(p[0], p[1])
	glass.material_override = pane
	sun = SpotLight3D.new()
	sun.name = "window_day"
	root.add_child(sun)
	sun.position = Vector3(WINDOW.x, 3.4, 8.4)
	sun.look_at(room.to_global(Vector3(3.1, 0.0, 3.6)), Vector3.UP)
	sun.spot_range = 10.0
	sun.spot_angle = 34.0
	sun.spot_attenuation = 0.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.light_energy = 0.0
	bounce = glow(Vector3(3.2, 2.3, 4.6), Color(0.86, 0.92, 1.0), 0.0, 6.5)      # what the floor and the white ceiling send back

# ---------------------------------------------------------------- the doors

## the leaf goes to its hole, in a painted frame, with the wall made good behind it for dry days
func _rain_door() -> void:
	var whole = room.nodes.get("n378")
	if whole != null:
		whole.position.z += HOLE[0] + 0.375 - 3.985      # the leaf's middle was at 3.985
	for i in room.data.ix.size():
		if str(room.data.ix[i].label) == RAIN_THING or str(room.data.ix[i].get("thing", "")) == RAIN_THING or str(room.labels[i]).contains("Rain Room"):
			rain_ix = i

	casing = own_node("rain_door_casing", func() -> void:
		var teal: Material = Kit.pbr("oak", Color("2c6f6b"), 0.8, 0.6, 0.0, 0.7).duplicate()
		var f := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.0, 0.0, HOLE[1]))      # +x north along the wall, +z into the room
		_casing(f, teal, HOLE[1] - HOLE[0], 2.13)
		var mist := StandardMaterial3D.new()      # what is behind it: dim and blue, not nothing
		mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist.albedo_color = Color("0f2c33")
		ospan(mist, f, Vector3(-0.02, 0.0, -0.3), Vector3(HOLE[1] - HOLE[0] + 0.02, 2.2, -0.27), 0.0))

	dry = own_node("rain_door_wall", func() -> void:      # the panelling runs on where there is no door
		var wood = room.nodes.get("n20")
		var cap = room.nodes.get("n21")
		if wood is MeshInstance3D and cap is MeshInstance3D:
			span(wood.get_active_material(0), Vector3(-0.05, 0.0, HOLE[0] - 0.01), Vector3(0.05, 1.1, HOLE[1] + 0.01), 0.0)
			span(cap.get_active_material(0), Vector3(-0.05, 1.1, HOLE[0] - 0.01), Vector3(0.08, 1.16, HOLE[1] + 0.01), 0.0))
	var plug = room.nodes.get("n388")
	if plug != null:
		plug.position.x -= 0.098      # flush with the wall it fills

## a moulded frame round a hole `w` wide and `h` high whose near corner is the frame's origin
func _casing(f: Transform3D, m: Material, w: float, h: float) -> void:
	for x in [-0.09, w]:
		ospan(m, f, Vector3(x, 0.0, -0.3), Vector3(x + 0.09, h + 0.02, 0.035), 0.008)
		ospan(m, f, Vector3(x - 0.012, 0.0, 0.0), Vector3(x + 0.102, 0.2, 0.05), 0.006)      # the plinth blocks
	ospan(m, f, Vector3(-0.09, h, -0.3), Vector3(w + 0.09, h + 0.1, 0.035), 0.008)
	ospan(m, f, Vector3(-0.13, h + 0.1, -0.02), Vector3(w + 0.13, h + 0.135, 0.06), 0.008)      # the cap

## the way out to the gallery: a frame, and a leaf you can tell from the dark
func _gallery_door() -> void:
	_casing(spot(0.5, 0.0), walnut, 0.9, 2.15)
	for n in ["n43", "n44", "n45", "n46"]:
		var part = room.nodes.get(n)
		if part is MeshInstance3D:
			part.material_override = walnut if n == "n43" else walnut_dark

# ---------------------------------------------------------------- the chaise

func _chaise() -> void:
	var xf := spot(0.95, 5.95)
	var teal := velvet_of(Color("2f6d6c"), true)
	osoft(teal, xf, Vector3(0.0, 0.21, 0.02), Vector3(0.68, 0.18, 1.3), 0.05)
	osoft(teal, xf, Vector3(0.0, 0.365, 0.06), Vector3(0.66, 0.15, 1.2), 0.06, 0.02)
	var up := xf * Transform3D(Basis(Vector3(1, 0, 0), -0.38), Vector3(0.0, 0.5, -0.6))      # the raised head, and its roll
	osoft(teal, up, Vector3(0.0, 0.04, 0.0), Vector3(0.68, 0.5, 0.17), 0.08, 0.02)
	add(teal, soft_mesh(Vector3(0.7, 0.15, 0.17), 0.07, 0.0), up * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, -0.035)))
	ospan(walnut, xf, Vector3(-0.35, 0.1, -0.64), Vector3(0.35, 0.14, 0.68), 0.01)
	for x in [-0.3, 0.3]:
		for z in [-0.58, 0.62]:
			oturn(walnut, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.034, 0.03), Vector2(0.024, 0.07), Vector2(0.034, 0.1), Vector2(0.0, 0.1)]), Vector3(x, 0.0, z), 12)
	osoft(velvet_of(Color("a9583f")), Transform3D(up.basis * Basis(Vector3(0, 0, 1), 0.12), up * Vector3(-0.06, -0.02, 0.15)), Vector3.ZERO, Vector3(0.4, 0.34, 0.13), 0.06, 0.03)      # a cushion

func check(c) -> void:
	var was: String = Weather.kind(room)
	came_by = false
	for k in [["clear", false], ["rain", true], ["fog", false], ["drizzle", true]]:
		Weather.set_kind(room, k[0])
		await c.wait(1.4)
		c.ok("the blue-green door %s when it is %s" % ["stands by the shelves" if k[1] else "is plain wall", k[0]],
			rain_ix >= 0 and room.enabled[rain_ix] == k[1] and room.nodes["n378"].visible == k[1] and room.nodes["n388"].visible != k[1])
	var leaf: AABB = room.nodes["n380"].global_transform * room.nodes["n380"].get_aabb()
	c.ok("and it hangs in its own hole", leaf.position.z > HOLE[0] - 0.02 and leaf.end.z < HOLE[1] + 0.02, leaf)
	Weather.set_kind(room, "clear")
	await c.wait(1.4)
	var vp := room.get_viewport()
	var ref = vp.get_meta("castle_arrived", "")
	vp.set_meta("castle_arrived", "study/rain")
	_arrived()
	await c.wait(1.2)
	c.ok("come in by it on a dry day, and it waits for you", out and room.enabled[rain_ix])
	vp.set_meta("castle_arrived", ref)
	_arrived()
	Weather.set_kind(room, "storm")
	room.weather_turned()
	c.ok("and when the weather turns, the window streams and people stay in", RainyDay.raining() and float(pane.get_shader_parameter("uRain")) > 0.9)
	Weather.set_kind(room, was)
	room.weather_turned()

func _show_door(on: bool, at_once := false) -> void:
	out = on
	if room.nodes.get("n378") != null:
		room.nodes["n378"].visible = on
	if room.nodes.get("n388") != null:
		room.nodes["n388"].visible = not on
	if casing != null:
		casing.visible = on
	if dry != null:
		dry.visible = not on
	if rain_ix >= 0:
		room.enabled[rain_ix] = on
	if not at_once and on:
		room.say("A blue-green door has appeared beside the shelves.", 4.0)

func _process(delta: float) -> void:
	super(delta)
	if pane == null:
		return
	var day := float(pane.get_shader_parameter("uDay"))
	var gold := float(pane.get_shader_parameter("uGold"))
	sun.light_energy = 8.0 * clampf(day + gold * 0.6, 0.0, 1.0) * (0.4 if _wet() else 1.0)
	sun.light_color = Color(1.0, 0.82, 0.6).lerp(Color(0.92, 0.95, 1.0), clampf(day * 1.4 - 0.2, 0.0, 1.0))
	bounce.light_energy = 0.17 * sun.light_energy
	bounce.light_color = sun.light_color
	bounce.visible = sun.light_energy > 0.01
	sun.visible = sun.light_energy > 0.01
	wait -= delta
	if wait <= 0.0:
		wait = 1.0
		var want := _wet() or came_by
		if want != out:
			_show_door(want)
	if room.lights.has("n387"):
		room.lights["n387"].visible = out
