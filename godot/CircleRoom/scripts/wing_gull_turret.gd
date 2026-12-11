extends "res://scripts/hall_dress.gd"
## The Gull Turret, built properly (11 Dec 2026, the roof-audit pass). The generated room had three painted windows: a
## sky-blue box, a sea-blue box and three little white bars for gulls on each, in a frame of flat boxes, with flat cream
## walls, box window seats and a spyglass of sticks. Now the windows are real:
##   windows    holes through the wall with dressed-stone reveals and stone mullions and transoms, leaded quarry glazing
##              (real transparent glass in a diamond lattice of lead cames), an oak sill board
##   outside    the castle's own sky and sea (the rooftops' shaders, rooftop_sky/rooftop_sea), on the castle clock and its
##              weather: night, dawn, day, golden hour, rain and cloud; the sea far below
##   gulls      a few real gulls (white bodies, grey wings with black tips) riding the wind past the glass, their wings
##              beating now and then; by day only
##   room       the star-glass style's own round limestone corners, star-map floor and glass cone stay; the flat walls
##              are rebuilt in its limestone round the real openings; boxed oak window seats with panelled fronts and
##              velvet cushions, a brass spyglass on an oak tripod, a framed chart of the coast, an iron lantern hung
##              from the cone's boss; daylight comes in through the glass (shadowed spots on the castle clock)
## `--noturretdress` shows the generated room.

const Rooftops := preload("res://scripts/rooftops.gd")
const Weather := preload("res://scripts/weather.gd")
const SILL := 0.95
const HEAD := 2.8
## [wall, u0, u1]: the three windows, in each wall's own u (frame())
const WINDOWS := [["n", 1.05, 3.35], ["e", 0.74, 3.66], ["s", 0.54, 2.86]]
const DOOR := [1.24, 3.16]       # the west wall's door to the Bell Gallery (u in frame("w"))
const DOOR_TOP := 2.86
const SEA_Y := -38.0

var lead: StandardMaterial3D
var pane: StandardMaterial3D
var dressed: StandardMaterial3D
var stone_wall: Material
var claret: StandardMaterial3D
var gull_white: StandardMaterial3D
var gull_grey: StandardMaterial3D
var gull_black: StandardMaterial3D
var sky_m: ShaderMaterial
var sea_m: ShaderMaterial
var sea: MeshInstance3D
var gulls := []          # [node, left wing, right wing, centre, radius, height, speed, phase]
var _look_t := 0.0
var probe: ReflectionProbe
var _probe_n := 0

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--noturretdress"):
		return
	L = 4.4
	W = 4.4
	H = 3.4
	rng.seed = 5051
	root = Node3D.new()
	root.name = "TurretDress"
	room.add_child(root)
	hide_old(["n_wall_", "prop_window_seat", "prop_seat_cushion", "tripod", "spy", "sea", "gull", "lampchain",
		"lampcup", "lampfoot", "glow_p", "prop_map_of_the_coast"], [])
	base_materials()
	# the star-glass style (styles.json) keeps its round limestone corners, its star-map floor and its drum and glass cone:
	# the flat walls between the corners are built again here in its own limestone (a world-space surface, so the joints
	# run on), with real holes for the windows
	var kit = room.style.kit if room.style != null else null
	stone_wall = kit.mat("wall") if kit != null else plaster
	dressed = world(Kit.pbr("dressed_stone", Color("f2efe8"), 0.9, 0.9, 0.0, 0.85))
	lead = Kit.pbr("cast_iron", Color("6a6e72"), 0.3, 0.5, 0.6, 0.5)
	claret = world(Kit.pbr("velour_velvet", Color("8a4a50"), 0.35, 0.7, 0.0, 0.9))
	pane = StandardMaterial3D.new()
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.albedo_color = Color(0.0, 0.0, 0.0, 0.08)      # glass has no diffuse: only its reflection shows (a lit diffuse made a grey veil at night)
	pane.roughness = 0.04
	pane.metallic_specular = 0.6
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	no_shadow[pane] = true
	_walls()
	for w in WINDOWS:
		_window(w[0], w[1], w[2])
	_seats()
	_spyglass(Vector3(2.95, 0.0, 1.25), Vector3(3.62, 1.34, 1.25))
	_chart(Vector3(0.0, 1.62, 3.4))
	lantern(2.2, 2.2, 2.55, 7.12)
	flush()
	_daylight()
	_outside()
	_probe()
	_gulls()
	if Slot.has(room, "--turretdebug"):
		var e: Environment = room.get("env")
		print("TURRET env fog ", e.fog_enabled, " mode ", e.fog_mode, " dens ", e.fog_density, " col ", e.fog_light_color, " bg ", e.background_mode, " amb ", e.ambient_light_source, " exp ", e.tonemap_exposure, " look ", Rooftops.look_at_hour(hour()).zen)
		pane.albedo_color.a = 0.0
		pane.metallic_specular = 0.0
	print("gull turret: dressed, %d windows, %d gulls" % [WINDOWS.size(), gulls.size()])

func _process(dt: float) -> void:
	t += dt
	if sea == null:
		return
	var cam := room.get_viewport().get_camera_3d()
	if cam != null:
		sea.global_position = Vector3(cam.global_position.x, SEA_Y, cam.global_position.z)
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = 2.0
		_look()
		_probe_n += 1
		if probe != null and _probe_n % 3 == 0:      # moving it a hair asks the renderer to take it again
			probe.origin_offset.y = -0.6 + (0.001 if probe.origin_offset.y < -0.6 else -0.001)
	var day := clampf(WindowSky.at(hour()).day * 1.4, 0.0, 1.0)
	for g in gulls:
		var n: Node3D = g[0]
		n.visible = day > 0.25
		if not n.visible:
			continue
		var a: float = g[7] + t * g[6]
		var c: Vector3 = g[3]
		var rad: float = g[4]
		var p := c + Vector3(cos(a) * rad, g[5] + 0.6 * sin(t * 0.4 + g[7]), sin(a) * rad)
		var ahead := Vector3(-sin(a), 0.0, cos(a)) * signf(g[6])
		n.global_transform = Transform3D(Basis.looking_at(ahead, Vector3.UP).rotated(ahead, -0.35 * signf(g[6])), p)
		# mostly gliding; every few seconds a run of deep beats
		var beat := sin(t * 9.0 + g[7] * 3.0) * (0.55 if fposmod(t * 0.23 + g[7], 1.0) < 0.3 else 0.08)
		(g[1] as Node3D).rotation.z = 0.12 + beat
		(g[2] as Node3D).rotation.z = -0.12 - beat

# ---------------------------------------------------------------- the room

func _walls() -> void:
	for wall in ["n", "e", "s", "w"]:
		var f := frame(wall)
		var holes := []
		for w in WINDOWS:
			if w[0] == wall:
				holes.append([w[1], w[2], SILL, HEAD])
		if wall == "w":
			holes.append([DOOR[0], DOOR[1], 0.0, DOOR_TOP])
		var cuts := [0.0]
		for h in holes:
			cuts.append(h[0])
			cuts.append(h[1])
		cuts.append(L)
		for i in range(0, cuts.size(), 2):
			wspan(stone_wall, f, Vector3(cuts[i], 0.0, -0.32), Vector3(cuts[i + 1], H, 0.0), 0.0)
		for h in holes:
			if h[2] > 0.0:
				wspan(stone_wall, f, Vector3(h[0], 0.0, -0.32), Vector3(h[1], h[2], 0.0), 0.0)
			wspan(stone_wall, f, Vector3(h[0], h[3], -0.32), Vector3(h[1], H, 0.0), 0.0)

func _window(wall: String, u0: float, u1: float) -> void:
	var f := frame(wall)
	var depth := 0.32
	# the reveal: dressed-stone jambs, a stone head and an outer sill that sheds the rain
	for s in [0, 1]:
		var u: float = u0 if s == 0 else u1
		var du := 0.14 if s == 0 else -0.14
		wspan(dressed, f, Vector3(minf(u, u + du), SILL, -depth), Vector3(maxf(u, u + du), HEAD, 0.02), 0.01)
	wspan(dressed, f, Vector3(u0, HEAD - 0.16, -depth), Vector3(u1, HEAD, 0.02), 0.01)
	wspan(dressed, f, Vector3(u0 - 0.04, SILL - 0.08, -depth - 0.08), Vector3(u1 + 0.04, SILL, -0.12), 0.012)
	wspan(oak, f, Vector3(u0 - 0.06, SILL - 0.04, -0.14), Vector3(u1 + 0.06, SILL, 0.05), 0.008)      # the inner sill board
	var a := u0 + 0.14
	var b := u1 - 0.14
	# stone mullions into lights about 0.7 wide, and a transom
	var lights := maxi(1, roundi((b - a) / 0.72))
	var lw := (b - a) / lights
	var glass_w := -0.2
	for k in range(1, lights):
		var u := a + k * lw
		wspan(dressed, f, Vector3(u - 0.05, SILL, -0.27), Vector3(u + 0.05, HEAD - 0.16, -0.1), 0.008)
	var tr := 2.12
	wspan(dressed, f, Vector3(a, tr - 0.05, -0.27), Vector3(b, tr + 0.05, -0.1), 0.008)
	for k in lights:
		var l0 := a + k * lw + (0.05 if k > 0 else 0.0)
		var l1 := a + (k + 1) * lw - (0.05 if k < lights - 1 else 0.0)
		for band in [[SILL, tr - 0.05], [tr + 0.05, HEAD - 0.16]]:
			_light(f, l0, l1, band[0], band[1], glass_w)

## one light of leaded glass between u0..u1, v0..v1, in the plane w: the pane, its lead frame, and diamond quarries
func _light(f: Transform3D, u0: float, u1: float, v0: float, v1: float, w: float) -> void:
	wspan(pane, f, Vector3(u0, v0, w - 0.003), Vector3(u1, v1, w + 0.003), 0.0)
	for e in [[Vector3(u0, v0, w), Vector3(u1, v0, w)], [Vector3(u0, v1, w), Vector3(u1, v1, w)], [Vector3(u0, v0, w), Vector3(u0, v1, w)], [Vector3(u1, v0, w), Vector3(u1, v1, w)]]:
		rod(lead, f * e[0], f * e[1], 0.008, 6)
	# the diamond lattice: two families of lines at about 60 degrees, clipped to the light
	var step := 0.15
	var k := 1.7      # rise over run of the lattice lines
	for dir in [1.0, -1.0]:
		var c := -10.0
		while c < 10.0:
			# line v = v0 + dir * k * (u - (u0 + c)), clipped
			var pts := []
			for u in [u0, u1]:
				var v: float = v0 + dir * k * (u - (u0 + c))
				if v >= v0 - 0.0001 and v <= v1 + 0.0001:
					pts.append(Vector2(u, v))
			for v in [v0, v1]:
				var u: float = u0 + c + (v - v0) / (dir * k)
				if u >= u0 - 0.0001 and u <= u1 + 0.0001:
					pts.append(Vector2(u, v))
			if pts.size() >= 2:
				var p0: Vector2 = pts[0]
				var p1: Vector2 = pts[0]
				for p in pts:
					if p.distance_to(p0) > p1.distance_to(p0):
						p1 = p
				if p0.distance_to(p1) > 0.02:
					rod(lead, f * Vector3(p0.x, p0.y, w), f * Vector3(p1.x, p1.y, w), 0.0035, 4)
			c += step

# ---------------------------------------------------------------- seats, spyglass

## [x0, z0, x1, z1, the wall it backs on]
const SEATS := [[3.85, 0.4, 4.4, 4.0, "e"], [0.7, 0.0, 3.7, 0.55, "n"], [1.6, 3.85, 3.8, 4.4, "s"]]

func _seats() -> void:
	for s in SEATS:
		var x0: float = s[0]
		var z0: float = s[1]
		var x1: float = s[2]
		var z1: float = s[3]
		var c := Vector3((x0 + x1) / 2.0, 0.0, (z0 + z1) / 2.0)
		var size := Vector3(x1 - x0, 0.0, z1 - z0)
		box(oak, Vector3(size.x, 0.36, size.z), c + Vector3(0, 0.18, 0), 0.006)
		box(oak_dark, Vector3(size.x + 0.03, 0.035, size.z + 0.03), c + Vector3(0, 0.375, 0), 0.008)
		# the front's panels and the cushion
		var wall: String = s[4]
		var along_x := wall in ["n", "s"]
		var front := Vector3(0, 0, 1) if wall == "n" else (Vector3(0, 0, -1) if wall == "s" else Vector3(-1, 0, 0))
		var half_d := (size.z if along_x else size.x) / 2.0
		var length := size.x if along_x else size.z
		var n := maxi(1, roundi(length / 0.55))
		for k in n:
			var off := -length / 2.0 + (k + 0.5) * length / n
			var p := c + front * (half_d + 0.006) + (Vector3(off, 0.19, 0) if along_x else Vector3(0, 0.19, off))
			box(oak_dark, Vector3(length / n - 0.09, 0.22, 0.014) if along_x else Vector3(0.014, 0.22, length / n - 0.09), p, 0.004)
		var cush := Vector3(size.x - 0.06, 0.09, size.z - 0.08)
		add(claret, block_mesh(cush, 0.035), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.44, 0)))
		# a back cushion against the glass wall's plinth
		var back := c - front * (half_d - 0.08)
		add(claret, block_mesh(Vector3(length - 0.1, 0.34, 0.12) if along_x else Vector3(0.12, 0.34, length - 0.1), 0.05),
			Transform3D(Basis.IDENTITY, back + Vector3(0, 0.67, 0)))

func _spyglass(foot: Vector3, objective: Vector3) -> void:
	var head := Vector3(foot.x, 1.04, foot.z)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		beam(oak, head + Vector3(0, -0.02, 0), foot + Vector3(cos(a) * 0.3, 0.0, sin(a) * 0.3), 0.032, 0.006, 0.026)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.014, 0.03), Vector2(0.0, 0.035)]), foot + Vector3(cos(a) * 0.3, 0.0, sin(a) * 0.3), 10)
	turned(brass, PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.05, -0.05), Vector2(0.055, -0.02), Vector2(0.03, 0.0), Vector2(0.03, 0.06), Vector2(0.0, 0.08)]), head, 18)
	# the telescope: draw tubes stepping down to the eyepiece, a dewcap at the objective, brass bands
	var eye := Vector3(foot.x - 0.32, 1.17, foot.z + 0.03)
	var axis := (objective - eye).normalized()
	var bs := Basis(Vector3.UP.cross(axis).normalized(), Vector3.UP.angle_to(axis))
	var span_ := eye.distance_to(objective)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.016, 0.03), Vector2(0.018, 0.08), Vector2(0.024, 0.09),
		Vector2(0.024, 0.26), Vector2(0.031, 0.27), Vector2(0.031, 0.48), Vector2(0.038, 0.49), Vector2(0.038, span_ - 0.1), Vector2(0.044, span_ - 0.09),
		Vector2(0.044, span_), Vector2(0.04, span_), Vector2(0.0, span_ - 0.01)]), eye, 24, bs)
	for v in [0.09, 0.27, 0.49, span_ - 0.25]:
		turned(walnut_or_oak(), PackedVector2Array([Vector2(0.0, v), Vector2(0.043, v), Vector2(0.043, v + 0.05), Vector2(0.0, v + 0.05)]), eye, 20, bs)
	rod(brass, head + Vector3(0, 0.06, 0), eye + axis * 0.55, 0.012, 8)

func walnut_or_oak() -> StandardMaterial3D:
	return oak_dark

## the chart of the coast on the west wall (where the generated room had a flat card): an oak frame round a sheet of real
## paper (paper002's relief and roughness) with the coast drawn on it: the land in an ochre wash, the sea in a green-blue
## one, the shore inked, two dashed soundings off it, rhumb lines from a compass rose, and the castle marked in red
func _chart(at: Vector3) -> void:
	var w := 0.78
	var h := 0.6
	var img: Image = null
	var tex := load("res://model/polish/tex/paper002/albedo.jpg") as Texture2D
	if tex != null:
		img = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
	if img == null or img.is_empty():
		img = Image.create(8, 8, false, Image.FORMAT_RGB8)
		img.fill(Color(0.86, 0.8, 0.66))
	img.convert(Image.FORMAT_RGB8)
	var iw := 640
	var ih := roundi(iw * h / w)
	img.resize(iw, ih, Image.INTERPOLATE_BILINEAR)
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.006
	nz.fractal_octaves = 5
	var land := Color(0.72, 0.58, 0.36)
	var sea_c := Color(0.5, 0.66, 0.66)
	var ink := Color(0.16, 0.12, 0.09)
	var rose := Vector2(iw * 0.7, ih * 0.62)
	for y in ih:
		for x in iw:
			# the coast runs from the top right to the bottom left, ragged; the land lies west and north
			var f := 0.55 - (x / float(iw)) * 0.75 - (y / float(ih)) * 0.35 + nz.get_noise_2d(x, y) * 0.32
			var c := img.get_pixel(x, y)
			var paper := c
			if f > 0.0:
				c = c * land.lerp(Color.WHITE, clampf(f * 2.5, 0.0, 0.6))
			else:
				c = c * sea_c.lerp(Color.WHITE, clampf(-f * 3.0, 0.0, 0.55))
			# the shore line, and two dashed soundings off it
			var e := absf(f)
			if e < 0.006:
				c = c.lerp(ink, 0.9)
			for k in [0.035, 0.075]:
				if f < 0.0 and absf(-f - k) < 0.0028 and int((x + y) / 5) % 2 == 0:
					c = c.lerp(ink, 0.55)
			# rhumb lines from the rose
			var d := Vector2(x, y) - rose
			var ang := fposmod(atan2(d.y, d.x), TAU / 16.0)
			if d.length() > 10.0 and minf(ang, TAU / 16.0 - ang) * d.length() < 0.6:
				c = c.lerp(ink, 0.32)
			if absf(d.length() - 34.0) < 1.0 or absf(d.length() - 30.0) < 0.6:
				c = c.lerp(ink, 0.8)
			# the border: a double rule
			var edge := minf(minf(x, iw - 1 - x), minf(y, ih - 1 - y))
			if absf(edge - 14.0) < 1.0 or absf(edge - 19.0) < 0.6:
				c = c.lerp(ink, 0.85)
			if edge < 14.0:
				c = paper
			img.set_pixel(x, y, c)
	# the rose's points, and the castle in red on the shore
	for k in 4:
		var a := TAU * k / 4.0 - PI / 2.0
		for r in range(0, 46):
			var half := (46 - r) * 0.12
			for s_ in range(-int(half), int(half) + 1):
				var q := rose + Vector2(cos(a), sin(a)) * r + Vector2(-sin(a), cos(a)) * s_
				if q.x >= 0 and q.y >= 0 and q.x < iw and q.y < ih:
					img.set_pixelv(Vector2i(q), ink.lerp(Color(0.55, 0.12, 0.08), 0.5 if s_ < 0 else 0.0))
	var castle := Vector2(iw * 0.36, ih * 0.5)
	for y in range(-6, 7):
		for x in range(-6, 7):
			if x * x + y * y <= 36:
				img.set_pixelv(Vector2i(castle + Vector2(x, y)), Color(0.62, 0.1, 0.07))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	var base := "res://model/polish/tex/paper002/"
	if ResourceLoader.exists(base + "normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(base + "normal.jpg")
		m.normal_scale = 0.5
	if ResourceLoader.exists(base + "rough.jpg"):
		m.roughness_texture = load(base + "rough.jpg")
	m.roughness = 0.9
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.name = "coast_chart"
	mi.mesh = q
	mi.material_override = m
	mi.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), at + Vector3(0.032, 0.0, 0.0))
	root.add_child(mi)
	# the frame: a backing board and four moulded rails, mitred by overlapping
	box(oak_dark, Vector3(0.02, h + 0.02, w + 0.02), at + Vector3(0.012, 0.0, 0.0), 0.002)
	for sgn in [-1.0, 1.0]:
		box(oak, Vector3(0.045, 0.05, w + 0.1), at + Vector3(0.03, sgn * (h / 2.0 + 0.02), 0.0), 0.012)
		box(oak, Vector3(0.045, h + 0.1, 0.05), at + Vector3(0.03, 0.0, sgn * (w / 2.0 + 0.02)), 0.012)
	ring(brass, at + Vector3(0.03, h / 2.0 + 0.08, 0.0), 0.018, 0.003, Basis(Vector3.FORWARD, PI / 2.0), 12)

## daylight through each window: a shadowed spot outside the glass, aimed in and down, on the castle clock and its weather
## (the lead cames throw their diamonds on the seats and the floor)
var suns := []

func _daylight() -> void:
	for w in WINDOWS:
		var f := frame(w[0])
		var mid := (float(w[1]) + float(w[2])) / 2.0
		var sp := SpotLight3D.new()
		sp.name = "daylight_" + str(w[0])
		var from: Vector3 = f * Vector3(mid, HEAD + 1.2, -2.6)
		var to: Vector3 = f * Vector3(mid, 0.0, 1.4)
		root.add_child(sp)
		sp.global_position = room.global_transform * from
		sp.look_at(room.global_transform * to, Vector3.UP)
		sp.spot_angle = 34.0
		sp.spot_range = 9.0
		sp.spot_attenuation = 0.4
		sp.shadow_enabled = true
		sp.light_energy = 0.0
		suns.append(sp)

# ---------------------------------------------------------------- outside: the sky, the sea, the gulls

func _outside() -> void:
	sky_m = ShaderMaterial.new()
	sky_m.shader = load("res://shaders/rooftop_sky.gdshader")
	var env: Environment = room.get("env")
	if env != null:
		var sky := Sky.new()
		sky.sky_material = sky_m
		env.sky = sky
		env.background_mode = Environment.BG_SKY
	sea_m = ShaderMaterial.new()
	sea_m.shader = load("res://shaders/rooftop_sea.gdshader")
	sea = MeshInstance3D.new()
	sea.name = "sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(6000, 6000)
	sea.mesh = pm
	sea.material_override = sea_m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position = Vector3(L / 2.0, SEA_Y, W / 2.0)
	root.add_child(sea)
	_look()

func _look() -> void:
	var h: Dictionary = Rooftops.look_at_hour(hour())
	var k := Weather.kind(room)
	var wet: float = {"drizzle": 0.4, "rain": 0.75, "storm": 1.0, "fog": 0.6}.get(k, 0.0)
	var grey := Color("5a6270")
	var zen := Color(h.zen).lerp(grey.darkened(0.3), wet * 0.6)
	var hor := Color(h.hor).lerp(grey, wet * 0.6)
	sky_m.set_shader_parameter("zen", zen)
	sky_m.set_shader_parameter("hor", hor)
	sky_m.set_shader_parameter("under", Color(h.under))
	sky_m.set_shader_parameter("sun_col", Color(h.sun_col))
	sky_m.set_shader_parameter("cloud_col", Color(h.cloud_col).lerp(grey, wet * 0.5))
	sky_m.set_shader_parameter("moon_dir", Rooftops.MOON_DIR.normalized())
	sky_m.set_shader_parameter("sun_dir", h.sun_dir)
	sky_m.set_shader_parameter("moon_i", h.moon * (1.0 - wet))
	sky_m.set_shader_parameter("sun_i", h.sun * (1.0 - wet * 0.8))
	sky_m.set_shader_parameter("stars", h.stars * (1.0 - wet))
	sky_m.set_shader_parameter("cloud", lerpf(h.cloud, 0.95, wet))
	sea_m.set_shader_parameter("deep", zen.darkened(0.35))
	sea_m.set_shader_parameter("hor", hor)
	sea_m.set_shader_parameter("moon_dir", Rooftops.MOON_DIR.normalized())
	sea_m.set_shader_parameter("sun_dir", h.sun_dir)
	sea_m.set_shader_parameter("moon_i", h.moon * (1.0 - wet))
	sea_m.set_shader_parameter("sun_i", h.sun * (1.0 - wet * 0.8))
	sea_m.set_shader_parameter("rough", 0.3 + 0.6 * wet)
	# the room's air thickens over the sea far below into the horizon's own colour (at night it was the room's pale fog
	# light, and the glass showed grey)
	var env: Environment = room.get("env")
	if env != null and env.fog_enabled:
		env.fog_light_color = hor.lerp(zen, 0.3)
	var ws := WindowSky.at(hour(), wet > 0.3)
	for sp in suns:
		(sp as SpotLight3D).light_energy = (2.4 * ws.day + 1.2 * ws.gold) * (1.0 - 0.55 * wet)
		(sp as SpotLight3D).light_color = Color(1.0, 0.97, 0.92).lerp(Color(1.0, 0.72, 0.45), ws.gold).lerp(Color(0.8, 0.85, 0.92), wet)
		(sp as SpotLight3D).visible = ws.day + ws.gold > 0.02

## the glass, the brass and the seats' sheen reflect the room as it is (a box-projected probe, re-taken every 6 s as the
## clock turns); without it the panes caught only a flat grey of ambient light at night
func _probe() -> void:
	probe = ReflectionProbe.new()
	probe.name = "turret_probe"
	probe.position = Vector3(L / 2.0, 1.4, W / 2.0)
	probe.size = Vector3(L + 0.7, 7.5, W + 0.7)
	probe.origin_offset = Vector3(0, -0.6, 0)
	probe.box_projection = true
	probe.max_distance = 400.0
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	root.add_child(probe)

func _gull_mesh_parts() -> Dictionary:
	var body := surf(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var x := lerpf(-0.22, 0.2, v)
		var r := 0.065 * sqrt(maxf(0.0, sin(PI * v))) * (1.0 - 0.35 * v)
		if v > 0.82:
			r *= 0.8      # the head, then the beak's root
		return Vector3(x, sin(a) * r * 0.9, cos(a) * r), 18, 14, Vector3.ZERO)
	var wing := PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.0, 0.07), Vector2(0.2, 0.06), Vector2(0.42, 0.02), Vector2(0.52, -0.04), Vector2(0.4, -0.06), Vector2(0.2, -0.08)])
	var tip := PackedVector2Array([Vector2(0.4, -0.055), Vector2(0.42, 0.02), Vector2(0.52, -0.04)])
	var tail := PackedVector2Array([Vector2(-0.18, -0.035), Vector2(-0.3, -0.05), Vector2(-0.3, 0.05), Vector2(-0.18, 0.035)])
	return {"body": body, "wing": _plate(wing, 0.008), "tip": _plate(tip, 0.009), "tail": _plate(tail, 0.006)}

func _gulls() -> void:
	gull_white = Kit.flat(Color(0.94, 0.94, 0.92), 0.7)
	gull_grey = Kit.flat(Color(0.62, 0.66, 0.7), 0.7)
	gull_black = Kit.flat(Color(0.08, 0.08, 0.09), 0.6)
	var beak := Kit.flat(Color(0.95, 0.78, 0.2), 0.5)
	var parts := _gull_mesh_parts()
	# where they ride the wind: off each window, out over the sea
	# [centre, radius, phase, speed]: every circle stays 4 m or more clear of the turret (0..4.4 each way)
	var spots := [[Vector3(2.2, 0.0, -13.0), 5.0, 0.8, 0.35], [Vector3(17.0, 0.0, 2.2), 6.0, -1.6, -0.28], [Vector3(2.6, 0.0, 17.0), 6.0, 2.4, 0.3],
		[Vector3(16.0, 0.0, -11.0), 6.5, -0.5, -0.22], [Vector3(13.0, 0.0, 15.0), 5.0, 3.4, 0.33]]
	for s in spots:
		var g := Node3D.new()
		g.name = "gull"
		g.scale = Vector3.ONE * 1.3
		root.add_child(g)
		# Basis.looking_at faces -z: the bird's x (head) is turned onto -z
		var turn := Node3D.new()
		turn.rotation.y = PI / 2.0
		g.add_child(turn)
		_mi(turn, parts.body, gull_white, Vector3.ZERO)
		_mi(turn, parts.tail, gull_white, Vector3(0, 0, -0.003)).rotation.x = PI / 2.0
		var hb := _mi(turn, SphereMesh.new(), beak, Vector3(0.235, 0.0, 0.0))
		hb.scale = Vector3(0.05, 0.012, 0.012)
		var wings := []
		for side in [1.0, -1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(0.02, 0.02, 0.0)
			turn.add_child(pivot)
			# the wing plate lies in x (along the body) / y (out); laid flat so it reaches out sideways
			var holder := Node3D.new()
			holder.rotation = Vector3(-PI / 2.0 * side, 0.0, 0.0)
			pivot.add_child(holder)
			var wi := _mi(holder, parts.wing, gull_grey, Vector3.ZERO)
			wi.rotation.z = PI / 2.0
			var ti := _mi(holder, parts.tip, gull_black, Vector3(0, 0, 0.0005))
			ti.rotation.z = PI / 2.0
			wings.append(pivot)
		gulls.append([g, wings[0], wings[1], s[0] + Vector3(0, 0, 0), s[1], rng.randf_range(-2.0, 3.0), s[3], s[2]])

func _mi(parent: Node3D, mesh: Mesh, m: Material, at: Vector3) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i)
	return i
