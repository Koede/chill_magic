extends Node3D
## The castle's fifteen building styles at work in a room (FWI-325, milestone 3; data/styles.json, written by
## scripts/godot/make_styles.py). Wrenhaven grew over a thousand years, one addition at a time, and a room is built in
## the magic of its day: its style gives it its shell's painted surfaces, the bones you can see (the style's own kit,
## scripts/styles/<slug>.gd), the colour and behaviour of its light, its sound bed, echo and footsteps, and one thing
## about how you move or what you can do there. wing.gd makes one of these per room and asks it at each point:
##
##   make(room)      before the lights: so set_light, _ambient and _ambient_sound can ask it from the start
##   shape()         after the polish, before you are put in the room: surfaces and geometry (it may take floor)
##   start()         after the doors and the sound: lamps, echo, walking, the kit's own play rule
##
## `-- --nostyle` gives the room as it was, to compare.

const Castle := preload("res://scripts/castle.gd")
const SURFACE := preload("res://shaders/style_surface.gdshader")

## the drawings style_surface.gdshader knows, by the names styles.json uses
const GRAINS := {"none": 0, "stone": 1, "flags": 2, "rock": 3, "ashlar": 4, "leaf": 5, "plaster": 6, "boards": 7, "planks": 7,
	"tile": 8, "grate": 9, "quilt": 10, "patch": 11, "raw": 12, "limestone": 13, "sandstone": 13, "panel": 14, "carved": 15,
	"carpet": 16, "starmap": 17, "stars": 18, "dome": 18, "polished": 19, "glass": 20, "moss": 21, "pebble": 22, "beams": 23,
	"coffer": 24, "timber": 26, "checker": 27, "brick": 28}
## a generated room's shell, by the start of a mesh's name -> the style's part (make_maze_rooms.py names them)
const SHELL := [["n_floor", "floor"], ["n_wall", "wall"], ["n_ceiling", "ceil"], ["skirt", "trim"], ["cornice", "trim"],
	["winfr", "frame"], ["winsl", "frame"]]
## rooms carried over whole from the web game: their surfaces are their own, so a style gives them light, sound, play
## and what its kit adds, and leaves their walls alone
const HERO := ["library", "entrance-hall", "dining-hall", "observatory", "potion-lab", "greenhouse", "garden", "kitchen",
	"study", "elenwes-room"]
## the sound beds (room_air.gd plays "made:style_<bed>" through style_sound.gd): dB
const BED_DB := {"stones": -24.0, "drips": -20.0, "keep": -30.0, "leaves": -22.0, "glass_wind": -26.0, "whispers": -27.0,
	"hall": -28.0, "hush": -36.0, "kettle": -26.0, "greenhouse": -24.0, "ticking": -22.0, "shimmer": -28.0, "eaves": -24.0,
	"crackle": -28.0, "wild": -26.0}

static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/styles.json"))
	return _data

## a room's style slug ("" if it has none)
static func of(room_id: String) -> String:
	return str(data().rooms.get(room_id, ""))

static func spec(slug_: String) -> Dictionary:
	return data().styles.get(slug_, {})

## styles.json colours are plain 0-1 sRGB triples
static func col(a) -> Color:
	return Color(a[0], a[1], a[2]) if a is Array and a.size() >= 3 else Color.WHITE

## of two styles, the older (it owns the arch between them; the newer side shows the join)
static func older(a: String, b: String) -> String:
	return a if int(spec(a).get("era", 0)) <= int(spec(b).get("era", 0)) else b

## a painted surface: part is a styles.json part {rgb, rough, metal?, grain}; more sets shader uniforms by name
static func surface(part: Dictionary, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	m.set_shader_parameter("grain", GRAINS.get(str(part.get("grain", "none")), 0))
	m.set_shader_parameter("tint", col(part.get("rgb", [0.8, 0.8, 0.8])))
	m.set_shader_parameter("tint2", col(part.get("rgb", [0.8, 0.8, 0.8])) * 0.6)
	m.set_shader_parameter("rough", float(part.get("rough", 0.85)))
	m.set_shader_parameter("metal", float(part.get("metal", 0.0)))
	for k in more:
		m.set_shader_parameter(k, more[k])
	return m

## the room's style, or null (no style for the room, or --nostyle)
static func make(room_: Node3D) -> Node3D:
	var slug_ := of(room_.id)
	if slug_ == "" or Slot.has(room_, "--nostyle"):
		return null
	for a in Slot.args(room_):      # (--style=clockwork: a room tried in another style, to look at)
		if a.begins_with("--style=") and data().styles.has(a.trim_prefix("--style=")):
			slug_ = a.trim_prefix("--style=")
	var st: Node3D = load("res://scripts/style.gd").new()
	st.name = "Style"
	st.room = room_
	st.slug = slug_
	st.s = spec(slug_)
	room_.add_child(st)
	return st

var room: Node3D
var slug := ""
var s := {}
var kit: Node3D                 # scripts/styles/<slug>.gd (style_kit.gd)
var size := Vector3(6, 3, 6)    # the room: wide (x), high, deep (z)
var origin := Vector3.ZERO      # its north-west floor corner in the room's own space
var hero := false               # a web room: surfaces left alone
var court := false              # open to the sky
var mats := {}                  # part -> its ShaderMaterial here
var eye_offset := 0.0           # metres added to your eye height (a duck under a beam, sitting on a soft floor, a floating step)
var walk := 1.0                 # x walking speed, on top of the style's own
var tint := Color.WHITE
var _base_walk := 0.0
var _base_run := 0.0
var _lit := []                  # materials whose accents wake near you

func _ready() -> void:
	process_priority = 50      # after you have walked this frame

# ------------------------------------------------------------------ the three calls

func shape() -> void:
	var r: Dictionary = Castle.room(room.id)
	var g: Dictionary = room.data.grid
	size = Vector3(float(g.nx) * float(g.cell), 3.0, float(g.nz) * float(g.cell))
	if r.has("size"):
		size.y = float(r.size[1])
	origin = Vector3(float(g.x0), 0.0, float(g.z0))
	hero = room.id in HERO
	court = str(room.data.kit) == "court"
	tint = col(s.light.tint)
	if not hero:
		_shell()
	var path := "res://scripts/styles/%s.gd" % slug.replace("-", "_")
	kit = load(path).new() if ResourceLoader.exists(path) else load("res://scripts/style_kit.gd").new()
	kit.name = "Kit"
	kit.st = self
	add_child(kit)
	kit.shape()

func start() -> void:
	for l in room.find_children("*", "Light3D", true, false):      # lamps the room's data did not make (the polish, the doors)
		if l is DirectionalLight3D or room.lights.values().has(l) or is_ancestor_of(l):
			continue
		l.light_color = light(l.light_color)
	if room.air != null and room.air.get("echo") != null:
		var e: Dictionary = s.sound.reverb
		room.air.echo.room_size = float(e.room_size)
		room.air.echo.damping = float(e.damping)
		room.air.echo.wet = float(e.wet)
		room.air.echo.dry = 1.0 - float(e.wet)
	_base_walk = float(room.data.walk)
	_base_run = float(room.data.run)
	kit.start()
	if Slot.has(room, "--styletest") and not room.checking:
		room.checking = true
		room.add_child(load("res://scripts/style_check.gd").new())

func _process(dt: float) -> void:
	if kit == null or room.player == null:
		return
	if _base_walk > 0.0:
		var k: float = float(s.play.walk) * walk
		room.data.walk = _base_walk * k
		room.data.run = _base_run * k
	var at: Vector3 = room.player.global_position
	for m in _lit:
		m.set_shader_parameter("near_at", at)
	kit.tick(dt)

# ------------------------------------------------------------------ surfaces

## the style's surface for a part ("wall", "floor", "ceil", "trim", "frame"), one per room so its uniforms can be set
func mat(part: String) -> ShaderMaterial:
	if not mats.has(part):
		var p: Dictionary = s.get(part, s.trim)
		var more := {"centre": origin + Vector3(size.x * 0.5, 0.0, size.z * 0.5)}
		if s.accent != null:
			more["accent"] = col(s.accent)
		mats[part] = surface(p, more)
	return mats[part]

## this material's accent drawing (runes, seams, inlay) brightens within r metres of you
func wake(m: ShaderMaterial, glow: float, near := 1.0, r := 3.0) -> void:
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("near_glow", near)
	m.set_shader_parameter("near_r", r)
	if not _lit.has(m):
		_lit.append(m)

func _shell() -> void:
	var model: Node = room.get_child(0)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var name_ := str(n.name)
		for e in SHELL:
			if name_.begins_with(e[0]):
				if n.material_override is ShaderMaterial and n.material_override.shader != SURFACE:
					break      # a window's glass, a fire: its own look
				n.material_override = mat(e[1])
				n.set_meta("style_part", e[1])
				break

## the shell's meshes of a part ("wall", "floor", "ceil", "trim", "frame")
func shell(part: String) -> Array:
	var out := []
	for n in room.get_child(0).find_children("*", "MeshInstance3D", true, false):
		if n.get_meta("style_part", "") == part:
			out.append(n)
	return out

# ------------------------------------------------------------------ what wing.gd asks

## a lamp's colour in this style
func light(c: Color) -> Color:
	return kit.light(c) if kit != null else c * col(s.light.tint)

func energy() -> float:
	return float(s.light.energy)

## the room's ambient light leans to the style's own
func ambient(c: Color) -> Color:
	var a := col(s.light.ambient)
	var k: float = c.get_luminance() / maxf(0.02, a.get_luminance())
	return c.lerp(Color(a.r * k, a.g * k, a.b * k), 0.55)

## the room's sound beds [[path, dB]...]: rain as loud as this style's roof lets it be, and the style's own bed
func beds(list: Array) -> Array:
	var out := []
	var rain: float = linear_to_db(maxf(0.01, float(s.sound.rain)))
	for e in list:
		out.append([e[0], e[1] + rain] if str(e[0]).get_file().begins_with("rain_") else e)
	var bed := str(s.sound.bed)
	if bed != "":
		out.append(["made:style_" + bed, BED_DB.get(bed, -26.0)])
	return out

## a footstep at pos in this style: true if it has been made here (wing_walk.gd plays the room's own otherwise)
func footstep(pos: Vector2, _level: int) -> bool:
	if kit != null and kit.footstep(pos):
		return true
	var vol: float = float(s.sound.step_vol)
	var rate := randf_range(0.92, 1.08)
	match str(s.sound.steps):
		"none":
			return true
		"flag", "stone_hard", "soft_stone", "tile":
			room.sfx("foley/footstep_stone_%d" % randi_range(1, 5), 0, -9.0 + vol, rate)
		"carpet":
			room.sfx("../footstep_rug_%d" % randi_range(1, 4), 0, -13.0 + vol, rate)
		"creak":
			room.sfx("foley/footstep_fir_%d" % randi_range(1, 4), 0, -13.0 + vol, rate * 0.94)
			if randf() < 0.3:
				room.sfx("foley/rocking_chair_creak_%d" % randi_range(1, 3), 0, -22.0 + vol, randf_range(0.9, 1.5))
		"wet_stone":
			room.sfx("foley/footstep_stone_%d" % randi_range(1, 5), 0, -10.0 + vol, rate * 0.88)
			_made(room.air.footstep("splash", randi() % 4), -20.0 + vol, rate)
		"moss", "earth":
			_made(room.air.footstep("moss" if str(s.sound.steps) == "moss" else "grass", randi() % 4), -12.0 + vol, rate)
		"grate":
			_made(room.air.footstep("metal", randi() % 4), -12.0 + vol, rate)
		"chime":
			room.sfx("foley/footstep_stone_%d" % randi_range(1, 5), 0, -16.0 + vol, rate)
			_made(load("res://scripts/style_sound.gd").note("glass", [523.3, 587.3, 659.3, 784.0, 880.0].pick_random()), -18.0 + vol, 1.0)
		"mixed":
			var board: bool = int(floor(pos.x / 1.6) + floor(pos.y / 1.6)) % 2 == 0
			room.sfx(("foley/footstep_fir_%d" % randi_range(1, 4)) if board else ("foley/footstep_stone_%d" % randi_range(1, 5)), 0, (-13.0 if board else -9.0) + vol, rate)
		_:
			return false
	return true

func _made(stream: AudioStream, db: float, rate: float) -> void:
	if stream == null or room.air == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = rate
	p.bus = &"Effects"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# ------------------------------------------------------------------ the arch every style has (styles.json "arch")

## the inside line of a style's arch, w wide and h high, from the left foot over the top to the right foot (x across the
## opening from -w/2 to w/2, y up from the floor). The same shapes as make_styles.py arch_profile().
static func arch_points(slug_: String, w: float, h: float, n := 24) -> PackedVector2Array:
	var a: Dictionary = spec(slug_).get("arch", {"shape": "round", "spring": 0.62})
	var shape_ := str(a.shape)
	var sh: float = h * float(a.get("spring", 0.62))
	var rise := h - sh
	var hw := w * 0.5
	var out := PackedVector2Array()
	match shape_:
		"trilithon", "timber":
			var lean: float = tan(deg_to_rad(float(a.get("lean", 0.0))))
			out.append(Vector2(-hw, 0.0))
			out.append(Vector2(-hw + lean * h, h))
			out.append(Vector2(hw + lean * h, h))
			out.append(Vector2(hw, 0.0))
			return out
		"moongate":
			var r := minf(hw, h * 0.5)
			var cy := r + 0.02
			var a0 := asin(clampf((0.14 - cy) / r, -1.0, 1.0))      # the sill: a low step over
			for i in n + 1:
				var t := lerpf(PI - a0, a0, float(i) / n)      # from the left of the sill, over the top, to the right
				out.append(Vector2(cos(t) * r, cy + sin(t) * r))
			return out
	out.append(Vector2(-hw, 0.0))
	for i in n + 1:
		var u := -1.0 + 2.0 * float(i) / n      # -1 the left spring .. 1 the right
		var y := 0.0
		match shape_:
			"lancet", "pointed", "patch":
				var k := 2.2 if shape_ == "lancet" else 1.0
				if shape_ == "patch" and u < 0.0:
					y = sqrt(maxf(0.0, 1.0 - u * u))
				else:
					var rr := 1.0 + k                     # an arc struck from beyond the far spring
					var top := sqrt(rr * rr - k * k)
					y = sqrt(maxf(0.0, rr * rr - pow(absf(u) + k, 2.0))) / top
			"tudor":
				y = 0.72 * pow(maxf(0.0, 1.0 - pow(absf(u), 2.6)), 0.5) + 0.28 * (1.0 - absf(u))
			"segmental":
				y = sqrt(maxf(0.0, 1.0 - u * u * 0.84)) - sqrt(0.16)
				y /= 1.0 - sqrt(0.16)
			"ellipse":
				y = pow(maxf(0.0, 1.0 - pow(absf(u), 2.8)), 1.0 / 2.8)
			"cave":
				y = sqrt(maxf(0.0, 1.0 - u * u)) * (1.0 + 0.07 * sin(u * 9.0 + 1.3) + 0.05 * sin(u * 23.0))
			_:
				y = sqrt(maxf(0.0, 1.0 - u * u))
		var x := u * hw
		if shape_ == "cave":
			x *= 1.0 + 0.04 * sin(u * 13.0 + 0.4)
		out.append(Vector2(x, sh + y * rise))
	out.append(Vector2(hw, 0.0))
	return out

## a frame round an opening in the style's arch: a band `thick` wide outside the arch's line and `deep` through the wall,
## standing on the floor at the origin, across x, facing +z
static func arch_mesh(slug_: String, w: float, h: float, thick := 0.22, deep := 0.4) -> ArrayMesh:
	var p := arch_points(slug_, w, h)
	var q := PackedVector2Array()      # the outer line
	for i in p.size():
		var a := p[maxi(0, i - 1)]
		var b := p[mini(p.size() - 1, i + 1)]
		var d := (b - a).normalized()
		var nrm := Vector2(-d.y, d.x)      # left of the way round = outward (the line runs left foot, over, right foot)
		var o := p[i] + nrm * thick
		if i == 0 or i == p.size() - 1:
			o.y = 0.0
			o.x = p[i].x + (-thick if i == 0 else thick)
		q.append(o)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := deep * 0.5
	for i in p.size() - 1:
		var a0 := Vector3(p[i].x, p[i].y, 0.0)
		var a1 := Vector3(p[i + 1].x, p[i + 1].y, 0.0)
		var b0 := Vector3(q[i].x, q[i].y, 0.0)
		var b1 := Vector3(q[i + 1].x, q[i + 1].y, 0.0)
		var zz := Vector3(0, 0, z)
		_quad(st, a0 + zz, a1 + zz, b1 + zz, b0 + zz)              # the face you see
		_quad(st, a1 - zz, a0 - zz, b0 - zz, b1 - zz)              # the back
		_quad(st, a0 - zz, a1 - zz, a1 + zz, a0 + zz)              # the reveal, inside the arch
		_quad(st, b1 - zz, b0 - zz, b0 + zz, b1 + zz)              # the outside edge
	st.generate_normals()
	return st.commit()

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, c, b, a, d, c]:
		st.add_vertex(v)
