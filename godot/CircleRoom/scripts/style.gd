extends Node3D
## The castle's fifteen building styles at work in a room (FWI-325, milestone 3; data/styles.json, written by
## scripts/godot/make_styles.py). Wrenhaven grew over a thousand years, one addition at a time, and a room is built in
## the magic of its day: its style gives it its shell's painted surfaces, the bones you can see (the style's own kit,
## scripts/styles/<slug>.gd), the colour and behaviour of its light, its sound bed, echo and footsteps, and one thing
## about how you move or what you can do there. wing.gd makes one of these per room and asks it at each point:
##
##   make(room)      before the lights: so set_light, _ambient and _ambient_sound can ask it from the start (the kit is
##                   made here too, so its light() colours the lamps from the first)
##   shape()         after the polish, before you are put in the room: the room's real size, surfaces, the skirting cut
##                   at the doors, then the kit's geometry (it may take floor); the lamps are coloured again after it
##   start()         after the doors and the sound: lamps, echo, walking, the kit's own play rule
## The circle room and the bath are not wing rooms: dress_other() gives them their style's lamp tint, bed and echo only.
##
## `-- --nostyle` gives the room as it was, to compare.

const Castle := preload("res://scripts/castle.gd")
const SURFACE := preload("res://shaders/style_surface.gdshader")
const Real := preload("res://scripts/real_surface.gd")

## the drawings style_surface.gdshader knows, by the names styles.json uses
const GRAINS := {"none": 0, "stone": 1, "flags": 2, "rock": 3, "ashlar": 4, "leaf": 5, "plaster": 6, "boards": 7, "planks": 7,
	"tile": 8, "grate": 9, "quilt": 10, "patch": 11, "raw": 12, "limestone": 13, "sandstone": 13, "panel": 14, "carved": 15,
	"carpet": 16, "starmap": 17, "stars": 18, "dome": 18, "polished": 19, "glass": 20, "moss": 21, "pebble": 22, "beams": 23,
	"coffer": 24, "timber": 26, "checker": 27, "brick": 28, "scales": 29, "needles": 0}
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

## a surface: part is a styles.json part {rgb, rough, metal?, grain}; more sets uniforms by name. A solid grain is a real
## scanned material (real_surface.gd, which takes the same names), a magic one is drawn (style_surface.gdshader), so the
## caller gets either and should ask both with set_shader_parameter(). `-- --drawn` gives the old drawing everywhere.
static func surface(part: Dictionary, more := {}):
	var scan: String = Real.scan_for(str(part.get("grain", "none")), col(part.get("rgb", [0.8, 0.8, 0.8])), float(part.get("metal", more.get("metal", 0.0))), float(part.get("rough", 0.85)))
	if scan != "" and not OS.get_cmdline_user_args().has("--drawn"):
		return Real.make(scan, col(part.get("rgb", [0.8, 0.8, 0.8])), float(part.get("rough", 0.85)), float(part.get("metal", 0.0)), more)
	var m := ShaderMaterial.new()
	m.shader = SURFACE
	m.set_shader_parameter("grain", GRAINS.get(str(part.get("grain", "none")), 0))
	m.set_shader_parameter("tint", col(part.get("rgb", [0.8, 0.8, 0.8])))
	m.set_shader_parameter("tint2", col(part.get("rgb", [0.8, 0.8, 0.8])) * 0.6)
	m.set_shader_parameter("rough", float(part.get("rough", 0.85)))
	m.set_shader_parameter("metal", float(part.get("metal", 0.0)))
	for k in more:
		m.set_shader_parameter(k, more[k])
	if not OS.get_cmdline_user_args().has("--drawn"):
		Real.under(m, str(part.get("grain", "none")))
	return m

## the room's style, or null (no style for the room, or --nostyle)
## rooms the style's colours did not suit, seen on film: paint multiplies the wall, floor and ceiling colours, energy and
## ambient the style's light; glow adds warm lamps [x, y, z, colour, energy, range] where the room's one lamp left it black
const ROOM_TONE := {
	"whispering-passage": {"paint": 0.68, "energy": 0.6, "ambient": 0.55},      # pale stone flattened it; let the candles work
	"owl-loft": {"paint": 0.45, "energy": 0.45, "ambient": 0.42},      # cream plaster under soft_even light was a white-out
	"attic": {"paint": 0.84, "floor": [0.76, 0.67, 0.56], "energy": 0.85, "ambient": 0.9},      # white on white on white by day: the quilts and the beams were lost in it
	"common-room": {"paint": 0.8, "floor": [0.74, 0.64, 0.53], "energy": 0.85, "ambient": 0.9},
	"infirmary": {"paint": 0.9, "floor": [0.86, 0.80, 0.72], "energy": 0.9, "ambient": 0.92},
	"trimmers-cell": {"paint": 1.2, "energy": 1.15, "ambient": 1.35,
		"glow": [[1.7, 1.75, 1.3, "#ffbe72", 0.8, 4.0], [2.6, 0.95, 0.7, "#ff9844", 0.45, 1.8]]},
}

static func toned(spec_: Dictionary, room_id: String) -> Dictionary:
	if not ROOM_TONE.has(room_id):
		return spec_
	var t: Dictionary = ROOM_TONE[room_id]
	var out := spec_.duplicate(true)
	for part in ["wall", "floor", "ceil"]:
		var c: Array = out[part].rgb
		out[part].rgb = c.map(func(v): return minf(1.0, v * float(t.paint)))
	if t.has("floor"):
		out.floor.rgb = t.floor
	out.light.energy = float(out.light.energy) * float(t.energy)
	var a: Array = out.light.ambient
	out.light.ambient = a.map(func(v): return minf(1.0, v * float(t.ambient)))
	return out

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
	st.model = room_.get_child(0) if room_.get_child_count() > 0 else null      # (wing.gd later moves other nodes in front of it)
	st.slug = slug_
	st.s = toned(spec(slug_), room_.id)
	st.hero = room_.id in HERO
	st.court = str(room_.data.kit) == "court"
	st.tint = col(st.s.light.tint)
	room_.add_child(st)
	for g in ROOM_TONE.get(room_.id, {}).get("glow", []):
		var l := OmniLight3D.new()
		l.position = Vector3(g[0], g[1], g[2])
		l.light_color = Color(g[3])
		l.light_energy = g[4]
		l.omni_range = g[5]
		st.add_child(l)
	# the kit is made now, before the room's lamps, so that it is the kit's light() that colours them from the start
	var path := "res://scripts/styles/%s.gd" % slug_.replace("-", "_")
	st.kit = load(path).new() if ResourceLoader.exists(path) else load("res://scripts/style_kit.gd").new()
	st.kit.name = "Kit"
	st.kit.st = st
	st.add_child(st.kit)
	return st

## A room that is not a wing room (the circle room, the Lantern Bath): its own script, its own walker, no walk grid and
## no castle.json doors, so its style's kit cannot run there. It gets the smallest safe part of its style: the room's
## own lamps take the style's tint, the style's sound bed plays under the room's own, and the room's echo becomes the
## style's while you are in the room itself (the circle room's hallway keeps its own). Call it once the room is whole
## (after extras.gd, which makes the room's sound). Returns the node that keeps it, or null (no style, or --nostyle).
static func dress_other(room_: Node3D, id_: String) -> Node:
	var slug_ := of(id_)
	if slug_ == "" or Slot.has(room_, "--nostyle"):
		return null
	var sp := spec(slug_)
	var tint_ := col(sp.light.tint)
	var model_: Node = room_.get_child(0) if room_.get_child_count() > 0 else null
	for l in room_.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D or not (l.get_parent() == room_ or (model_ != null and model_.is_ancestor_of(l))):
			continue      # the sun, and what other scripts hang (the hallway's lamps, the companions')
		l.light_color = l.light_color * tint_
	var keep := Other.new()
	keep.name = "Style"
	keep.home = str(load("res://scripts/room_air.gd").ECHO_OF.get(id_, "room"))
	keep.reverb = sp.sound.reverb
	for c in room_.get_children():
		if c.get("air") != null:
			keep.air = c.air
	room_.add_child(keep)
	var bed := str(sp.sound.bed)
	if bed != "":
		var p := AudioStreamPlayer.new()
		p.stream = load("res://scripts/room_air.gd").stream("style_" + bed)
		p.bus = &"Ambience"
		p.volume_db = BED_DB.get(bed, -26.0)
		keep.add_child(p)
		if p.stream != null:
			p.play(Settings.clock_at(p.stream))
	return keep

## (dress_other's node) puts the style's echo back each time the room's own comes back
class Other extends Node:
	var air: Node
	var home := ""
	var reverb := {}
	var _on := false

	func _process(_dt: float) -> void:
		if air == null or not is_instance_valid(air) or not (air.get("echo") is AudioEffectReverb):
			return
		var here: bool = str(air.echo_name) == home
		if here and not _on:
			air.echo.room_size = float(reverb.room_size)
			air.echo.damping = float(reverb.damping)
			air.echo.wet = float(reverb.wet)
			air.echo.dry = 1.0 - float(reverb.wet)
		_on = here

var room: Node3D
var model: Node                 # the room's own model (its first child when the style was made)
var slug := ""
var s := {}
var kit: Node3D                 # scripts/styles/<slug>.gd (style_kit.gd)
var size := Vector3(6, 3, 6)    # the room: wide (x), high, deep (z)
var origin := Vector3.ZERO      # its north-west floor corner in the room's own space
var hero := false               # a web room: surfaces left alone
var court := false              # open to the sky
var mats := {}                  # part -> its material here
var walk := 1.0                 # x walking speed, on top of the style's own
var tint := Color.WHITE
var inner := false              # size and origin are the room's real inner walls (a generated room), not its walk grid
var _base_walk := 0.0
var _base_run := 0.0
var _lit := []                  # materials whose accents wake near you

## metres added to your eye height (a duck under a beam, sitting on a soft floor, a floating step). A kit writes its own
## part here every frame; what you read back also holds the style's own play.eye (styles.json), which the core eases in,
## so a kit never adds that itself.
var eye_offset: float:
	get:
		return _kit_eye + _play_eye
	set(v):
		_kit_eye = v
var _kit_eye := 0.0
var _play_eye := 0.0

var _faces := {}                # "n", "s" -> the inner face's z; "w", "e" -> its x (room space); empty in a web room
var _doors := []                # doors(), made once
var _doors_made := false
var _things := []               # things(), made once: [{i, at: Vector2, y, label, out}]
var _things_n := -1             # room.data.ix.size() when they were gathered (a door the castle adds is a new thing)
var _keep := PackedVector3Array()      # what clear() keeps away from: (x, z, reach)
var _hung := []                 # wall_boxes(), made once
var _hung_made := false
var _scaled := {}               # Light3D -> [k, the room's own energy we last saw on it (meta "energy")]
var _duck := 0.0                # the sound beds' dip, dB (duck_beds()), and how fast it goes there
var _duck_to := 0.0
var _duck_rate := 12.0
var _bed_wrote := {}            # bed player -> [the level it had before the dip, what was written]
var _prompt := ""               # a key prompt asked for this frame (prompt())

func _ready() -> void:
	process_priority = 50      # after you have walked this frame

# ------------------------------------------------------------------ the three calls

func shape() -> void:
	_measure()
	if not hero:
		_shell()
	kit.shape()
	# the room's lamps were coloured when it was put together; ask again, now the kit has built what its light() reads
	for l in room.data.lights:
		if l is Dictionary and l.has("color") and room.lights.has(l.n) and not (room.lights[l.n] is DirectionalLight3D):
			room.set_light(l.n, {"color": l.color})

func start() -> void:
	for l in room.find_children("*", "Light3D", true, false):      # lamps the room's data did not make (the polish, the doors)
		if l is DirectionalLight3D or room.lights.values().has(l) or is_ancestor_of(l):
			continue
		l.light_color = light(l.light_color)
	if room.air != null and room.air.get("echo") != null:
		var e: Dictionary = s.sound.reverb
		# the style's own character, made bigger or smaller for how much air there is in the room (its real size)
		var big: Array = load("res://scripts/room_air.gd").sized([float(e.room_size), float(e.damping), float(e.wet), float(load("res://scripts/room_air.gd").ECHOES[room.air.echo_name][3])], room.air._size())
		room.air.echo.room_size = big[0]
		room.air.echo.damping = big[1]
		room.air.echo.wet = big[2]
		room.air.echo.dry = 1.0 - big[2]
		room.air.echo.predelay_msec = big[3]
	_base_walk = float(room.data.walk)
	_base_run = float(room.data.run)
	_play_eye = float(s.play.get("eye", 0.0))      # (eased to from here, should anything change it)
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
	_play_eye = lerpf(_play_eye, float(s.play.get("eye", 0.0)), 1.0 - exp(-dt * 3.0))
	var at: Vector3 = room.player.global_position
	for m in _lit:
		m.set_shader_parameter("near_at", at)
	_prompt = ""
	kit.tick(dt)
	_tend_lamps()
	_tend_beds(dt)
	_show_prompt()

# ------------------------------------------------------------------ surfaces

## the style's surface for a part ("wall", "floor", "ceil", "trim", "frame"), one per room so its uniforms can be set
func mat(part: String):
	if not mats.has(part):
		var p: Dictionary = s.get(part, s.trim)
		var more := {"centre": origin + Vector3(size.x * 0.5, 0.0, size.z * 0.5)}
		if s.accent != null:
			more["accent"] = col(s.accent)
		mats[part] = surface(p, more)
	return mats[part]

## this material's accent drawing (runes, seams, inlay) brightens within r metres of you
func wake(m: Material, glow: float, near := 1.0, r := 3.0) -> void:
	if not m is ShaderMaterial:
		return      # a real surface has nothing in it to wake
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("near_glow", near)
	m.set_shader_parameter("near_r", r)
	if not _lit.has(m):
		_lit.append(m)

## a part's material as this mesh should wear it (real_surface.gd on(): by the mesh's own metre UVs where it has them)
static func laid(m: Material, mesh: Mesh) -> Material:
	return m.on(mesh) if m != null and m.has_method("on") else m

func _shell() -> void:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var name_ := str(n.name)
		for e in SHELL:
			if name_.begins_with(e[0]):
				if n.material_override is ShaderMaterial and n.material_override.shader != SURFACE:
					break      # a window's glass, a fire: its own look
				n.material_override = laid(mat(e[1]), n.mesh)
				n.set_meta("style_part", e[1])
				break
	_skirts()

## the skirting boards stop at each door's surround: the generated rooms run one board the length of a wall, which
## showed as a dark board across the foot of every door
func _skirts() -> void:
	if _faces.is_empty():
		return
	var back := room.global_transform.affine_inverse()
	for n in model.find_children("skirt*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		var to_room: Transform3D = back * n.global_transform
		var b: AABB = to_room * n.get_aabb()
		var wall := ""
		if b.size.x >= b.size.z:
			wall = "n" if absf(b.position.z - float(_faces.n)) < absf(b.end.z - float(_faces.s)) else "s"
		else:
			wall = "w" if absf(b.position.x - float(_faces.w)) < absf(b.end.x - float(_faces.e)) else "e"
		var along_x: bool = wall in ["n", "s"]
		var lo: float = b.position.x if along_x else b.position.z
		var hi: float = b.end.x if along_x else b.end.z
		var cuts := []
		for d in doors():
			if d.wall != wall or not d.has("at") or d.secret:      # (a secret way is no door to look at: the board runs on)
				continue
			var u: float = d.at.x if along_x else d.at.y
			var half: float = d.wide * 0.5 + 0.16      # the stone surround (castle.gd door_at)
			if u + half > lo and u - half < hi:
				cuts.append([u - half, u + half])
		if cuts.is_empty():
			continue
		cuts.sort_custom(func(a, c): return a[0] < c[0])
		var boxes: Array[AABB] = []
		var from := lo
		for c in cuts:
			if c[0] - from > 0.04:
				boxes.append(_along(b, along_x, from, c[0]))
			from = maxf(from, c[1])
		if hi - from > 0.04:
			boxes.append(_along(b, along_x, from, hi))
		var look: Material = n.material_override if n.material_override != null else n.get_active_material(0)
		n.mesh = load("res://scripts/uv_lay.gd").wear(_box_mesh(boxes, to_room.affine_inverse()), look)
		if n.has_meta("style_part"):
			n.material_override = laid(mat(n.get_meta("style_part")), n.mesh)
		if n.material_override == null:
			n.mesh.surface_set_material(0, look)

static func _along(b: AABB, along_x: bool, a: float, c: float) -> AABB:
	var out := b
	if along_x:
		out.position.x = a
		out.size.x = c - a
	else:
		out.position.z = a
		out.size.z = c - a
	return out

## boxes given in one space, as one mesh in another (xf takes the first to the second)
static func _box_mesh(boxes: Array[AABB], xf: Transform3D) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turn := xf.basis.inverse().transposed()
	for b in boxes:
		var p := b.position
		var e := b.end
		var faces := [[Vector3(1, 0, 0), [Vector3(e.x, p.y, p.z), Vector3(e.x, e.y, p.z), Vector3(e.x, e.y, e.z), Vector3(e.x, p.y, e.z)]],
			[Vector3(-1, 0, 0), [Vector3(p.x, p.y, e.z), Vector3(p.x, e.y, e.z), Vector3(p.x, e.y, p.z), Vector3(p.x, p.y, p.z)]],
			[Vector3(0, 1, 0), [Vector3(p.x, e.y, p.z), Vector3(p.x, e.y, e.z), Vector3(e.x, e.y, e.z), Vector3(e.x, e.y, p.z)]],
			[Vector3(0, -1, 0), [Vector3(p.x, p.y, e.z), Vector3(p.x, p.y, p.z), Vector3(e.x, p.y, p.z), Vector3(e.x, p.y, e.z)]],
			[Vector3(0, 0, 1), [Vector3(e.x, p.y, e.z), Vector3(e.x, e.y, e.z), Vector3(p.x, e.y, e.z), Vector3(p.x, p.y, e.z)]],
			[Vector3(0, 0, -1), [Vector3(p.x, p.y, p.z), Vector3(p.x, e.y, p.z), Vector3(e.x, e.y, p.z), Vector3(e.x, p.y, p.z)]]]
		for f in faces:
			var nrm: Vector3 = (turn * f[0]).normalized()
			var q: Array = f[1]
			for k in [0, 2, 1, 0, 3, 2]:
				t.set_normal(nrm)
				t.add_vertex(xf * q[k])
	return t.commit()

# ------------------------------------------------------------------ the room as it is built (style_kit.gd asks these)

## the room's real inner size: a generated room from its walls (n_wall_*) or its floor (n_floor); the walk grid, which
## runs a cell or so past them, only where neither is there (and always in a web room, whose walls are its own shape)
func _measure() -> void:
	var g: Dictionary = room.data.grid
	var r: Dictionary = Castle.room(room.id)
	size = Vector3(float(g.nx) * float(g.cell), 3.0, float(g.nz) * float(g.cell))
	if r.has("size"):
		size.y = float(r.size[1])
	origin = Vector3(float(g.x0), 0.0, float(g.z0))
	if hero or model == null:
		return
	var grid := {"n": origin.z, "s": origin.z + size.z, "w": origin.x, "e": origin.x + size.x}
	var back := room.global_transform.affine_inverse()
	var long_ := {}
	for n in model.find_children("n_wall_*", "MeshInstance3D", true, false):
		var side := str(n.name).substr(7, 1)
		if not grid.has(side) or n.mesh == null:
			continue
		var b: AABB = (back * n.global_transform) * n.get_aabb()
		var f: float = {"n": b.end.z, "s": b.position.z, "w": b.end.x, "e": b.position.x}[side]
		var length: float = b.size.x if side in ["n", "s"] else b.size.z
		if absf(f - float(grid[side])) < 0.6 and length > float(long_.get(side, 0.0)):      # the longest piece of a wall is its face
			long_[side] = length
			_faces[side] = f
	if _faces.size() < 4:
		for n in model.find_children("n_floor*", "MeshInstance3D", true, false):
			if n.mesh == null:
				continue
			var b: AABB = (back * n.global_transform) * n.get_aabb()
			var fl := {"n": b.position.z, "s": b.end.z, "w": b.position.x, "e": b.end.x}
			for side in fl:
				if not _faces.has(side) and absf(float(fl[side]) - float(grid[side])) < 0.6:
					_faces[side] = fl[side]
			break
	if _faces.size() < 4 and r.get("size") is Array and r.size.size() >= 3:      # castle.json's own size, from the grid's corner
		var cs := {"n": origin.z, "w": origin.x, "s": origin.z + minf(size.z, float(r.size[2])), "e": origin.x + minf(size.x, float(r.size[0]))}
		for side in cs:
			if not _faces.has(side):
				_faces[side] = cs[side]
	if _faces.size() < 4 or float(_faces.e) - float(_faces.w) < 0.5 or float(_faces.s) - float(_faces.n) < 0.5:
		_faces = {}
		return
	inner = true
	origin = Vector3(float(_faces.w), 0.0, float(_faces.n))
	size.x = float(_faces.e) - float(_faces.w)
	size.z = float(_faces.s) - float(_faces.n)

## a wall's inner face: z for "n" and "s", x for "w" and "e" (in a web room, the walk grid's edge)
func wall_face(side: String) -> float:
	if _faces.has(side):
		return _faces[side]
	match side:
		"n":
			return origin.z
		"s":
			return origin.z + size.z
		"w":
			return origin.x
	return origin.x + size.x

## which wall p (x, z) is on, within tol metres of its face; "" if none (or a web room)
func wall_of(p: Vector2, tol := 0.4) -> String:
	if _faces.is_empty():
		return ""
	var best := ""
	var near := tol
	for side in ["n", "s", "w", "e"]:
		var d := absf((p.y if side in ["n", "s"] else p.x) - float(_faces[side]))
		if d <= near:
			near = d
			best = side
	return best

## the room's doors and ways in, made once (style_kit.gd doors() says what is in each)
func doors() -> Array:
	if not _doors_made:
		_doors_made = true
		for key in Castle.room(room.id).get("doors", {}):
			var d: Dictionary = Castle.room(room.id).doors[key]
			var e := {"wide": float(d.get("wide", 1.6)), "high": float(d.get("high", 2.4)), "to": str(d.get("to", "")).get_slice("/", 0),
				"kind": str(d.get("kind", "door")), "built": d.has("build"), "wall": "",
				"secret": not Slot.has(self, "--plaindoors") and load(Castle.SECRETS).look(room.id, key) != ""}
			if d.has("build"):
				e["at"] = Vector2(d.build[0], d.build[2])
				e["facing"] = float(d.build[3])
			if d.has("arrive"):
				e["arrive"] = Vector2(d.arrive[0], d.arrive[1])
			if not e.has("at") and d.has("thing"):      # a door of the room's own model: where its thing is
				for t in things():
					if str(t.label).containsn(str(d.thing)):
						e["at"] = t.at
						break
			if not e.has("at") and e.has("arrive"):      # nothing to go by but where you come in: the wall nearest that
				e["at"] = e.arrive
				e["guess"] = true
			if e.has("at"):
				e.wall = wall_of(e.at, 0.4 if e.built else (1.6 if e.has("guess") else 1.0))
				if not e.built and e.wall != "":
					var f: float = _faces[e.wall]
					e.at = Vector2(e.at.x, f) if e.wall in ["n", "s"] else Vector2(f, e.at.y)
					e["facing"] = {"n": 0.0, "s": 180.0, "w": 90.0, "e": -90.0}[e.wall]
			_doors.append(e)
	return _doors

## the things you can use here, gathered once: [{i, at: Vector2 (x, z), y, label, out (it takes you elsewhere)}]. A thing
## with no "pos" (every thing in a web room) is where its meshes ("nodes", "root") are.
func things() -> Array:
	if _things_n == room.data.ix.size():
		return _things
	_things_n = room.data.ix.size()
	_things = []
	_keep = PackedVector3Array()
	var back := room.global_transform.affine_inverse()
	for i in room.data.ix.size():
		var t = room.data.ix[i]
		if not (t is Dictionary):
			continue
		var at := Vector3.INF
		if t.get("pos") is Array and t.pos.size() >= 3:
			at = Vector3(float(t.pos[0]), float(t.pos[1]), float(t.pos[2]))
		else:
			var box := AABB()
			var found := false
			var names: Array = (t.get("nodes", []) as Array).duplicate() if t.get("nodes") is Array else []
			names.append(t.get("root", ""))
			for name_ in names:
				var mi := room.nodes.get(str(name_)) as MeshInstance3D
				if mi == null or mi.mesh == null or not mi.is_inside_tree():
					continue
				var b: AABB = (back * mi.global_transform) * mi.get_aabb()
				box = b if not found else box.merge(b)
				found = true
			if found:
				at = box.get_center()
		if at == Vector3.INF:
			continue
		var out := false
		for step in t.get("steps", []):
			if step is Dictionary:
				for ev in step.get("events", []):
					out = out or (ev is Dictionary and str(ev.get("type", "")) == "go")
		_things.append({"i": i, "at": Vector2(at.x, at.z), "y": at.y, "label": str(t.get("label", "")), "out": out})
	return _things

## is p at least r metres from every door, arrival spot, the place you start and every thing you can use?
func clear(p: Vector2, r: float) -> bool:
	if _things_n != room.data.ix.size() or _keep.is_empty():
		things()
		var sp: Dictionary = room.data.spawn
		_keep.append(Vector3(float(sp.x), float(sp.z), 0.5))
		for d in doors():
			if d.has("at") and not d.has("guess"):
				_keep.append(Vector3(d.at.x, d.at.y, d.wide * 0.5 + 0.4))
			if d.has("arrive"):
				_keep.append(Vector3(d.arrive.x, d.arrive.y, 0.6))
		for t in _things:
			_keep.append(Vector3(t.at.x, t.at.y, 0.5))
	for k in _keep:
		if (p.x - k.x) * (p.x - k.x) + (p.y - k.y) * (p.y - k.y) < (r + k.z) * (r + k.z):
			return false
	return true

## what of the room's own model stands against a wall (windows, pictures, maps, shelves, panelling), gathered once:
## [{wall, box: AABB (room space), from, to (along the wall, metres from its west or north end), low, high, deep, lining,
## name, node}]. A lining (thin, along most of the wall: wainscot, a rail) is listed but leaves the wall's runs alone.
func wall_boxes() -> Array:
	if _hung_made:
		return _hung
	_hung_made = true
	if _faces.is_empty() or model == null:
		return _hung
	var back := room.global_transform.affine_inverse()
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.is_visible_in_tree() or n.has_meta("style_part"):
			continue
		var nm := str(n.name)
		var shell_ := false
		for pre in ["n_floor", "n_wall", "n_ceil", "skirt", "cornice"]:
			shell_ = shell_ or nm.begins_with(pre)
		if shell_:
			continue
		var b: AABB = (back * n.global_transform) * n.get_aabb()
		if b.end.y < 0.06 or (b.size.y < 0.05 and b.position.y < 0.1):      # a rug, a mark on the floor
			continue
		var best := ""      # of the walls it stands against, the one it is flattest to (a corner's piece is on one wall only)
		var best_deep := 99.0
		for side in ["n", "s", "w", "e"]:
			var f: float = _faces[side]
			var gap: float = {"n": b.position.z - f, "s": f - b.end.z, "w": b.position.x - f, "e": f - b.end.x}[side]
			var deep: float = (b.size.z if side in ["n", "s"] else b.size.x) + minf(gap, 0.0)
			if gap <= 0.15 and gap >= -0.35 and deep <= 1.2 and deep < best_deep:
				best = side
				best_deep = deep
		if best == "":
			continue
		var along_x: bool = best in ["n", "s"]
		var u0: float = (b.position.x - origin.x) if along_x else (b.position.z - origin.z)
		var u1: float = (b.end.x - origin.x) if along_x else (b.end.z - origin.z)
		var length: float = size.x if along_x else size.z
		# a lining: thin to the wall, and either a low band along it (wainscot, a dado rail) or most of the wall long
		var lining := best_deep <= 0.12 and (((u1 - u0) >= 0.5 and b.end.y <= 1.3) or (u1 - u0) >= 0.6 * length)
		_hung.append({"wall": best, "box": b, "from": u0, "to": u1, "low": b.position.y, "high": b.end.y, "deep": best_deep,
			"lining": lining, "name": nm, "node": n})
	return _hung

# ------------------------------------------------------------------ lamps, sound beds and the key prompt (style_kit.gd)

## k times the lamp's own energy, kept through the room's hours (set_light) and the castle's day (rhythm.gd)
func scale_lamp(l: Light3D, k: float) -> void:
	if not is_instance_valid(l):
		return
	k = maxf(k, 0.0001)
	var was: float = _scaled[l][0] if _scaled.has(l) else 1.0
	_scaled[l] = [k, l.get_meta("energy", -1.0)]
	if absf(k - was) < 0.00001:
		return
	var rh: Node = room.get_node_or_null("Rhythm")
	if rh != null:
		for c in rh.get("candles") + rh.get("hearths"):
			if c.l == l:      # rhythm.gd's record of it: its base goes with it, so the hour's dimming keeps working over it
				c.base = float(c.base) * k / was
				c.wrote = float(c.base) * float(c.f)
				l.light_energy = c.wrote
				return
	l.light_energy *= k / was

func _tend_lamps() -> void:
	for l in _scaled.keys():
		if not is_instance_valid(l):
			_scaled.erase(l)
			continue
		var e: Array = _scaled[l]
		var now: float = l.get_meta("energy", -1.0)
		if now != float(e[1]):      # the room set it afresh (a new hour, the weather): scale what it set
			e[1] = now
			l.light_energy = now * float(e[0])

## the room's sound beds dip by db (0 = as the room has them), over about `secs`
func duck_beds(db: float, secs := 0.5) -> void:
	_duck_to = minf(db, 0.0)
	_duck_rate = absf(_duck_to - _duck) / maxf(0.05, secs) + 0.01

func _tend_beds(dt: float) -> void:
	if room.air == null or not (room.air.get("beds") is Array):
		return
	if _duck == 0.0 and _duck_to == 0.0 and _bed_wrote.is_empty():
		return
	_duck = move_toward(_duck, _duck_to, _duck_rate * dt)
	var seen := {}
	for b in room.air.beds:
		if not (b is Array) or b.is_empty() or not is_instance_valid(b[0]):
			continue
		var p: AudioStreamPlayer = b[0]
		seen[p] = true
		var was: Array = _bed_wrote.get(p, [p.volume_db, INF])
		if absf(p.volume_db - float(was[1])) > 0.001:      # set afresh (a fade, a new hour): that is its own level now
			was[0] = p.volume_db
		was[1] = float(was[0]) + _duck
		p.volume_db = was[1]
		_bed_wrote[p] = was
	for p in _bed_wrote.keys():
		if not seen.has(p):
			_bed_wrote.erase(p)
	if _duck == 0.0 and _duck_to == 0.0:
		_bed_wrote.clear()

## a key prompt on the room's hint card ("C   sit down"), for this frame, when the room is not already offering one
func prompt(text: String) -> void:
	_prompt = text

func _show_prompt() -> void:
	if _prompt == "" or room.get("hint") == null or room.hint.text != "" or room.panel.visible:
		return
	var p = room.player
	if p.held or not p.seat.is_empty() or not p.ride.is_empty():
		return
	load("res://scripts/subtitles.gd").say_prompt(room.hint, _prompt)
	room.hint.visible = true

## the shell's meshes of a part ("wall", "floor", "ceil", "trim", "frame")
func shell(part: String) -> Array:
	var out := []
	for n in model.find_children("*", "MeshInstance3D", true, false):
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
			var r := maxf(hw, minf(h * 0.5, 1.25))      # a moon gate is as wide as it is tall: wider than the door it frames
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

# ------------------------------------------------------------------ where two styles meet (brief step 5)

## the line `out` metres outside an arch's inside line (feet stay on the floor)
static func _offset(p: PackedVector2Array, out: float) -> PackedVector2Array:
	var q := PackedVector2Array()
	for i in p.size():
		var a := p[maxi(0, i - 1)]
		var b := p[mini(p.size() - 1, i + 1)]
		var d := (b - a).normalized()
		var v := p[i] + Vector2(-d.y, d.x) * out
		if i == 0 or i == p.size() - 1:
			v = Vector2(p[i].x + (-out if i == 0 else out), 0.0)
		q.append(v)
	return q

## a flat band between two lines (inner, outer) from z0 to z1, with its two edges closed
static func _band(inner: PackedVector2Array, outer: PackedVector2Array, z0: float, z1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in inner.size() - 1:
		var a0 := Vector3(inner[i].x, inner[i].y, 0.0)
		var a1 := Vector3(inner[i + 1].x, inner[i + 1].y, 0.0)
		var b0 := Vector3(outer[i].x, outer[i].y, 0.0)
		var b1 := Vector3(outer[i + 1].x, outer[i + 1].y, 0.0)
		var f := Vector3(0, 0, z1)
		var k := Vector3(0, 0, z0)
		_quad(st, a0 + f, a1 + f, b1 + f, b0 + f)
		_quad(st, a1 + k, a0 + k, b0 + k, b1 + k)
		_quad(st, a0 + k, a1 + k, a1 + f, a0 + f)
		_quad(st, b1 + k, b0 + k, b0 + f, b1 + f)
	st.generate_normals()
	return st.commit()

static func _skip(i: MeshInstance3D) -> MeshInstance3D:
	i.set_meta("sight_skip", true)      # the join is only to look at: nobody snags on it, nor swaps rooms in it
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

## The join between an older room and a newer one built onto it, at the arch between them (the vistas thread's arches,
## FWI-331): the arch keeps the older style's shape, and the newer side shows how it was added. arch_node stands on the
## floor at the middle of the threshold, its local x across the opening and its local +z pointing into the NEWER room;
## w and h are the opening. Everything is built on the newer side only (0 <= z <= 0.2), with no collision.
## Returns the join's own node (a child of arch_node), or null when both sides are the same style.
static func join(arch_node: Node3D, older_: String, newer_: String, w := 1.6, h := 2.7) -> Node3D:
	if older_ == newer_ or not data().styles.has(older_) or not data().styles.has(newer_):
		return null
	var root := Node3D.new()
	root.name = "join_%s_%s" % [older_, newer_]
	arch_node.add_child(root)
	var ns: Dictionary = spec(newer_)
	var os: Dictionary = spec(older_)
	var line := arch_points(older_, w, h)
	var edge := _offset(line, 0.24)      # the older arch's own frame ends about here
	var wall: Dictionary = ns.wall
	var add := func(m: Mesh, mat: Material) -> MeshInstance3D:
		var i := MeshInstance3D.new()
		i.mesh = m
		i.material_override = mat
		root.add_child(i)
		return _skip(i)
	var accent: Color = col(ns.accent) if ns.accent != null else col(ns.trim.rgb)
	match newer_:
		"crooked-timber":      # a collar of rough stone cut into the timber wall, the boards stopping short of it
			add.call(_band(edge, _offset(line, 0.46), 0.0, 0.08), surface({"grain": "stone", "rgb": os.wall.rgb, "rough": 0.95}, {"bump": 1.6}))
			var beam = surface(ns.trim)
			for sx in [-1.0, 1.0]:
				var post := BoxMesh.new()
				post.size = Vector3(0.16, h + 0.5, 0.14)
				var p: MeshInstance3D = add.call(post, beam)
				p.position = Vector3(sx * (w * 0.5 + 0.62), (h + 0.5) * 0.5, 0.1)
				p.rotation.z = deg_to_rad(sx * 2.5)
		"patchwork", "wild-magic":      # a seam of light where the two were joined (and, for wild magic, stones still loose)
			var seam := StandardMaterial3D.new()
			seam.albedo_color = accent
			seam.emission_enabled = true
			seam.emission = accent
			seam.emission_energy_multiplier = 2.2
			seam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			add.call(_band(edge, _offset(line, 0.29), 0.0, 0.03), seam)
			if newer_ == "wild-magic":
				var stone = surface({"grain": "raw", "rgb": ns.wall.rgb, "rough": 0.6}, {"accent": accent, "glow": 0.8})
				for k in 5:
					var t := 0.15 + 0.7 * float(k) / 4.0
					var at := edge[int(t * (edge.size() - 1))]
					var b := BoxMesh.new()
					b.size = Vector3(0.22, 0.16, 0.14)
					var i: MeshInstance3D = add.call(b, stone)
					i.position = Vector3(at.x * 1.12, at.y + 0.12, 0.16)
					i.rotation = Vector3(0.3 * k, 0.5 * k, 0.2 * k)
		"vine-wall":      # the vines grow over the old frame and round its edge
			var vine = surface({"grain": "leaf", "rgb": ns.wall.rgb, "rough": 0.85}, {"tint2": col(ns.accent) if ns.accent != null else Color(0.8, 0.9, 0.5), "scale": 0.5})
			var pts := PackedVector3Array()
			for k in edge.size():
				pts.append(Vector3(edge[k].x, edge[k].y, 0.07 + 0.03 * sin(k * 1.7)))
			add.call(load("res://scripts/castle.gd").tube(pts, 0.07, 10), vine)
		"star-glass", "greenhouse-glass", "moon-silver":      # a slim new frame bolted into the older stone
			var metal := StandardMaterial3D.new()
			metal.albedo_color = col(ns.frame.rgb)
			metal.roughness = float(ns.frame.rough)
			metal.metallic = float(ns.frame.get("metal", 0.4))
			add.call(_band(edge, _offset(line, 0.31), 0.0, 0.05), metal)
		"clockwork":      # a brass plate and a line of rivets over the old masonry
			var brass := StandardMaterial3D.new()
			brass.albedo_color = col(ns.trim.rgb)
			brass.roughness = 0.38
			brass.metallic = 0.6
			var band: MeshInstance3D = add.call(_band(edge, _offset(line, 0.36), 0.0, 0.025), brass)
			var rivet := SphereMesh.new()
			rivet.radius = 0.018
			rivet.height = 0.03
			rivet.radial_segments = 12
			rivet.rings = 6
			var mid := _offset(line, 0.30)
			for k in range(1, mid.size() - 1, 2):
				var r: MeshInstance3D = add.call(rivet, brass)
				r.position = Vector3(mid[k].x, mid[k].y, 0.028)
		_:      # a stepped reveal: the newer wall is a hand's width thinner, so the older stone shows in section
			add.call(_band(edge, _offset(line, 0.4), 0.0, 0.1), surface({"grain": os.wall.grain, "rgb": os.wall.rgb, "rough": float(os.wall.rough)}))
			add.call(_band(_offset(line, 0.4), _offset(line, 0.56), 0.0, 0.04), surface(wall))
	return root
