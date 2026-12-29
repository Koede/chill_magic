extends "res://scripts/style_kit.gd"
## Cloud-soft attic nooks (style 13). The attics filled up with students who wanted somewhere small to read and nap,
## and a charm from those days made the floors soft as cloud.
##
##   shape   plaster eaves slope in from the two long walls. In a low room they come down to a knee wall at 1.5 m and
##           your eye ducks under them; in a tall room they start above the doors and run unbroken. The corners are
##           rounded off, round dormer windows sit in nooks cut up through the eaves, each with a little lamp, and
##           cushions lie in heaps under the slopes. A window, a picture or a shelf against an eaved wall gets a dormer
##           opening of its own; anything as tall as the room (a door, a chimney breast) keeps a full bay, with cheeks.
##   light   soft white and even, like an overcast day: the ambient is lifted and drifts as cloud passes over, daylight
##           falls in at the dormers and the room's own windows and turns to warm lamplight at dusk, the dormers show
##           the hour and the weather, the room's lamps are pulled off amber; lying down dims them.
##   play    the floor gives under each step; C sits you down anywhere, C again lies you back to look up at the eaves,
##           walking gets you up; cushions puff when you walk into them.

const Rhythm := preload("res://scripts/rhythm.gd")
const SLUG := "cloud-soft"
const PITCH := 0.625          # the eaves' rise per metre in from the wall (about 32 degrees)
const SIT := -0.85
const LIE := -1.25
const WOOL := [Color(0.86, 0.58, 0.57), Color(0.6, 0.76, 0.6), Color(0.92, 0.86, 0.72), Color(0.56, 0.7, 0.88), Color(0.92, 0.74, 0.42)]
const SOFT_WHITE := Color(1.0, 0.955, 0.89)
const LAMP_WARM := Color(1.0, 0.78, 0.5)
const DAYLIGHT := Color(0.93, 0.95, 1.0)
const FULL := 1000.0          # an opening's height that means "the whole bay stays up"

static var learned := false     # you have sat down once: the C hint is not given again this visit to the castle

var hinted := false             # the C hint has been given in this room

var _m := {}                    # this kit's own surfaces by name
var _walls := []                # the eaved walls: {p0, a, n, len}
var _segs := []                 # per wall: PackedFloat32Array of [from, to, ...] along it where the eave comes down
var _dorm := []                 # per wall: PackedFloat32Array of [from, to, its ceiling, ...] where an opening is cut up through the eave
var _day_spots := []            # where the room's own windows sit in an opening: daylight falls in there
var _day_lamps: Array[OmniLight3D] = []
var _nooks := []                # this style's own nooks: {w: wall, a: along it, cut: is it cut through the slope}
var _run := 0.0                 # how far in from the wall the eave reaches
var _knee := 1.5                # the eave's height at the wall
var _top := 3.0                 # the ceiling
var _hb := 2.2                  # a dormer nook's ceiling
var _amb_day := Color(0.84, 0.84, 0.825)
var _day_k := 1.0               # 1 in a room with lamps that burn by day, more where daylight is all there is
var _nook_e := 0.5              # the nook lamps' strength at this hour
var _nook_c := LAMP_WARM
var _day_e := 0.0               # the daylight at the room's own windows
var _heaps: Array[Node3D] = []
var _heap_p := PackedFloat32Array()      # each heap's squash, its speed, and whether you are in it
var _heap_v := PackedFloat32Array()
var _heap_in := PackedByteArray()
var _nook_lamps: Array[OmniLight3D] = []
var _lamps: Array[Light3D] = []
var _lamp_k := PackedFloat32Array()
var _glass: StandardMaterial3D
var _fluff: CPUParticles3D
var _snd := {}
var _amb := Color.WHITE
var _amb_warm := Color.WHITE
var _amb_e := 1.0
var _beds_db := 0.0
var _t := 0.0
var _pose := 0                  # 0 up, 1 sat, 2 lying
var _lie := 0.0                 # 0..1 how settled you are lying down
var _sat := 0.0
var _key := false
var _eye := 0.0                 # the eased part of the eye's offset (pose and duck)
var _sp := 0.0                  # the floor's give: a damped spring
var _sv := 0.0
var _stride := 0.0
var _tilt := 0.0                # seconds left of easing your look (up as you lie back, level as you rise)
var _tilt_to := 0.0
var _slow := 0.0
var _sky := Color(0.8, 0.86, 0.93)
var _night := 0.0
var _said_lie := false

# ------------------------------------------------------------------ surfaces

func _mat(key: String) -> Material:
	if _m.has(key):
		return _m[key]
	var sp: Dictionary = Style.spec(SLUG)
	var m: Material
	match key:
		"wall", "ceil", "floor", "trim":
			m = Style.surface(sp.get(key, {"rgb": [0.9, 0.88, 0.84], "rough": 0.95, "grain": "plaster"}))
		"eave":      # the sloping planes a shade deeper than the walls, so the shape reads in even light
			m = paint("plaster", Color(0.8, 0.745, 0.655), 0.95)
		"pine":
			m = paint("timber", Color(0.84, 0.74, 0.56), 0.75)
		"pad":       # the padded reveal of a dormer, a padded rail
			m = paint("quilt", Color(0.94, 0.91, 0.86), 1.0, {"scale": 0.3, "tint2": Color(0.9, 0.86, 0.8), "bump": 0.45})
		"glass":
			_glass = StandardMaterial3D.new()
			_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_glass.albedo_color = _sky
			m = _glass
		"globe":
			m = glowing(Color(1.0, 0.86, 0.62), 1.0)
		"fluff":
			m = plain(Color(0.98, 0.97, 0.94), 1.0)
		_:
			var i := int(key.trim_prefix("wool"))
			var c: Color = WOOL[i % WOOL.size()]
			m = paint("quilt", c, 1.0, {"scale": 0.36 if i % 2 == 0 else 0.22, "tint2": c * 0.88, "bump": 0.75})
	_m[key] = m
	return m

func light(c: Color) -> Color:
	return c.lerp(SOFT_WHITE, 0.72)

# ------------------------------------------------------------------ small builders (they take the parent, so the stair can use them)

static func _put(parent: Node3D, mesh_: Mesh, m: Material, x: Transform3D, list = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh_
	i.material_override = m
	i.transform = x
	i.set_meta("sight_skip", true)
	parent.add_child(i)
	if list is Array:
		list.append(i)
	return i

static func _bar(parent: Node3D, a: Vector3, b: Vector3, wide: float, high: float, m: Material, list = null, up := Vector3.UP) -> void:
	if a.distance_to(b) < 0.02:
		return
	var mesh_ := BoxMesh.new()
	mesh_.size = Vector3(wide, high, a.distance_to(b))
	var d := (b - a).normalized()
	if absf(d.dot(up)) > 0.99:
		up = Vector3.RIGHT
	_put(parent, mesh_, m, Transform3D(Basis.looking_at(d, up), (a + b) * 0.5), list)

static func _hash(key) -> float:
	return float(hash(str(key)) % 10007) / 10007.0

## a round dormer window on a wall at `at`, facing n (into the room): a padded reveal, a pine ring, round glazing bars
func _window(parent: Node3D, at: Vector3, n: Vector3, r: float, list = null) -> void:
	var up := Vector3.UP
	var b := Basis(n.cross(up).normalized(), n, up).orthonormalized()      # y (a lathe's axis) points into the room
	if b.determinant() < 0.0:
		b = Basis(-b.x, b.y, b.z)
	var x := Transform3D(b, at + n * 0.045)      # (a hand's width proud: some walls wear panelling)
	var pad: Array = [Vector2(r + 0.17, -0.05), Vector2(r + 0.17, 0.025), Vector2(r + 0.16, 0.06), Vector2(r + 0.135, 0.085), Vector2(r + 0.1, 0.095),
		Vector2(r + 0.065, 0.088), Vector2(r + 0.04, 0.065), Vector2(r + 0.025, 0.035), Vector2(r + 0.02, -0.05)]
	_put(parent, Castle.lathe(pad, 32), _mat("pad"), x, list)
	var ring := TorusMesh.new()
	ring.inner_radius = r - 0.035
	ring.outer_radius = r + 0.03
	ring.rings = 32
	ring.ring_segments = 12
	_put(parent, ring, _mat("pine"), x.translated_local(Vector3(0, 0.03, 0)), list)
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.02
	disc.radial_segments = 32
	_put(parent, disc, _mat("glass"), x.translated_local(Vector3(0, 0.012, 0)), list)
	for k in 2:
		var bar := CylinderMesh.new()
		bar.top_radius = 0.014
		bar.bottom_radius = 0.014
		bar.height = r * 2.0
		bar.radial_segments = 10
		var t := x.translated_local(Vector3(0, 0.035, 0))
		t.basis = t.basis * Basis(Vector3.UP, PI * 0.5 * k) * Basis(Vector3.RIGHT, PI * 0.5)
		_put(parent, bar, _mat("pine"), t, list)

## a little lamp on a cord: a pine cap and a warm globe
func _nook_lamp(parent: Node3D, hang: Vector3, drop: float, list = null) -> OmniLight3D:
	var cord := CylinderMesh.new()
	cord.top_radius = 0.006
	cord.bottom_radius = 0.006
	cord.height = drop
	cord.radial_segments = 6
	_put(parent, cord, _mat("pine"), Transform3D(Basis.IDENTITY, hang - Vector3(0, drop * 0.5, 0)), list)
	_put(parent, Castle.lathe([Vector2(0.06, -0.012), Vector2(0.078, 0.0), Vector2(0.032, 0.05), Vector2(0.012, 0.07)], 24), _mat("pine"),
		Transform3D(Basis.IDENTITY, hang - Vector3(0, drop, 0)), list)
	var g := SphereMesh.new()
	g.radius = 0.062
	g.height = 0.124
	g.radial_segments = 24
	g.rings = 12
	_put(parent, g, _mat("globe"), Transform3D(Basis.IDENTITY, hang - Vector3(0, drop + 0.045, 0)), list)
	var l := OmniLight3D.new()
	l.position = hang - Vector3(0, drop + 0.12, 0)
	l.light_color = LAMP_WARM
	l.light_energy = 0.55
	l.omni_range = 3.2
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.light_specular = 0.2
	parent.add_child(l)      # (not a "lantern": the kit turns it down late itself, and by day it carries the window's light)
	return l

## a heap of floor cushions and a bolster at `at` (on the floor)
func _heap(parent: Node3D, at: Vector3, seed_) -> Node3D:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = _hash([seed_, "yaw"]) * TAU
	parent.add_child(h)
	var c0 := int(_hash([seed_, "c"]) * 5.0)
	var pouf := SphereMesh.new()
	pouf.radius = 0.33 + 0.06 * _hash([seed_, "r"])
	pouf.height = pouf.radius * 2.0
	pouf.radial_segments = 28
	pouf.rings = 14
	_put(h, pouf, _mat("wool%d" % c0), Transform3D(Basis.from_scale(Vector3(1.0, 0.4, 1.0)), Vector3(0, 0.13, 0)))
	var sq: MeshInstance3D = Castle.soft_box(h, Vector3(-0.24, -0.07, -0.24), Vector3(0.24, 0.07, 0.24), 0.065, _mat("wool%d" % ((c0 + 2) % 5)))
	sq.set_meta("sight_skip", true)
	sq.position = Vector3(0.12, 0.33, -0.08)
	sq.rotation = Vector3(0.22, 0.6, -0.16)
	var bol := CapsuleMesh.new()
	bol.radius = 0.105
	bol.height = 0.62
	bol.radial_segments = 24
	_put(h, bol, _mat("wool%d" % ((c0 + 3) % 5)), Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.36, 0.105, 0.2)))
	if _hash([seed_, "two"]) > 0.4:
		var p2 := SphereMesh.new()
		p2.radius = 0.24
		p2.height = 0.48
		p2.radial_segments = 24
		p2.rings = 12
		_put(h, p2, _mat("wool%d" % ((c0 + 1) % 5)), Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.0)), Vector3(0.3, 0.1, 0.36)))
	return h

func _merge(list: Array) -> void:
	if list.is_empty():
		return
	for i in Castle.merge(self, list, 8.0):
		i.set_meta("sight_skip", true)
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ shape

func shape() -> void:
	var still := []
	if not hero and not court and W > 1.6 and D > 1.6:
		_eaves(still)
		_fillets()
		_retrim()
		_soften()
	_cushions()
	_merge(still)
	for at: Vector3 in _day_spots:      # (no shadows; four lights at most with the nook lamps)
		if _day_lamps.size() + _nook_lamps.size() >= 4:
			break
		var l := OmniLight3D.new()
		l.position = at
		l.light_color = DAYLIGHT
		l.light_energy = 0.0
		l.omni_range = 5.5
		l.omni_attenuation = 1.1
		l.shadow_enabled = false
		l.light_specular = 0.0
		add_child(l)
		_day_lamps.append(l)

func _pt(w: Dictionary, a: float, d: float, y: float) -> Vector3:
	return w.p0 + w.a * a + w.n * d + Vector3(0, y, 0)

## what stands in the room, as [box in the room's own space, name] (not its shell, not the soft glow cards)
func _props() -> Array:
	var out := []
	var inv: Transform3D = room.global_transform.affine_inverse()
	for c in room.get_children():
		if c == st or not (c is Node3D):
			continue
		for n in c.find_children("*", "MeshInstance3D", true, false):
			if n.mesh == null or not n.is_visible_in_tree() or n.mesh is QuadMesh or n.has_meta("soft") or n.has_meta("cloud_moved"):
				continue
			var nm := str(n.name)
			if nm.begins_with("n_") or nm.begins_with("skirt") or nm.begins_with("cornice") or nm.begins_with("glow") or nm.begins_with("rafter") \
					or nm.begins_with("tiebeam") or nm.begins_with("ridgebeam"):
				continue
			var b: AABB = inv * n.global_transform * n.get_aabb()
			if b.size.x > W * 0.9 and b.size.z > D * 0.9:
				continue
			out.append([b, nm])
	return out

## The owl loft's high perch and its white owl sat where the west eave now comes down. They move to the sill of the
## dormer nook, so the owl keeps a window of its own. (Moved in the world's space, so it does not matter how they were made.)
func _owl_to_nook() -> void:
	var perch := piece("prop_high_perch")
	if not (perch is MeshInstance3D) or perch.mesh == null:
		return
	var inv: Transform3D = room.global_transform.affine_inverse()
	var pb: AABB = inv * perch.global_transform * perch.get_aabb()
	if pb.position.x - o.x > 0.8 or pb.position.y < _knee:
		return      # not where it was when this was written: leave it be
	var down := Vector3(0, 0.98 - pb.end.y, 0)
	var mid := pb.get_center()
	for n in room.get_child(0).find_children("owl*", "MeshInstance3D", true, false):
		if n.mesh == null:
			continue
		var b: AABB = inv * n.global_transform * n.get_aabb()
		if b.get_center().x - o.x < 0.75 and b.position.y > pb.position.y - 0.05 and b.get_center().z > pb.position.z and b.get_center().z < pb.end.z:
			n.global_position += room.global_transform.basis * down
			n.set_meta("cloud_moved", true)
	# the perch itself: lower, and short enough to sit between the nook's cheeks
	var k := 1.0 / maxf(1.0, pb.size.z)
	var squeeze := Transform3D(Basis.from_scale(Vector3(1, 1, k)), Vector3.ZERO)
	var rt: Transform3D = room.global_transform
	perch.global_transform = Transform3D(Basis.IDENTITY, rt.basis * down) * rt * Transform3D(Basis.IDENTITY, mid) * squeeze * Transform3D(Basis.IDENTITY, -mid) * rt.affine_inverse() * perch.global_transform
	perch.set_meta("cloud_moved", true)
	for sgn in [-1.0, 1.0]:      # two little brackets to the wall
		var z: float = mid.z + sgn * 0.42
		_bar(self, Vector3(o.x + 0.02, 0.935, z), Vector3(pb.position.x + 0.02, 0.935, z), 0.05, 0.05, _mat("pine"))

func _eaves(still: Array) -> void:
	var inv: Transform3D = room.global_transform.affine_inverse()
	_top = H
	var cm := piece("n_ceiling")
	if cm is MeshInstance3D and cm.mesh != null:
		_top = clampf((inv * cm.global_transform * cm.get_aabb()).position.y, H - 0.3, H + 0.5)
	# a low room's eaves come down to a knee wall you duck under; a tall room's start above its doors and windows, so the
	# slope runs unbroken down both long walls
	_knee = 1.5 if _top <= 2.75 else _top - 0.85
	if _top - _knee < 0.5:
		return
	var along_x := W >= D
	if room.id == "owl-loft":      # its roof trusses are already there: the eaves follow them, down to the west and east
		along_x = false
	var span := D if along_x else W
	_run = minf((_top - _knee) / PITCH, span * 0.5)
	var top := _knee + _run * PITCH      # where the slope ends: the ceiling, or a ridge under it in a narrow room
	if along_x:
		_walls = [{"p0": o, "a": Vector3.RIGHT, "n": Vector3.BACK, "len": W}, {"p0": o + Vector3(0, 0, D), "a": Vector3.RIGHT, "n": Vector3.FORWARD, "len": W}]
	else:
		_walls = [{"p0": o, "a": Vector3.BACK, "n": Vector3.RIGHT, "len": D}, {"p0": o + Vector3(W, 0, 0), "a": Vector3.BACK, "n": Vector3.LEFT, "len": D}]
	if room.id == "owl-loft":
		_owl_to_nook()
	var cy := clampf(_knee - 0.05, 1.45, 1.7)      # a dormer window's centre
	var hbn := minf(cy + 0.75, top - 0.1)          # a nook's own little ceiling
	var cutn := hbn - _knee >= 0.19                # is it above the knee (so the nook is cut up through the slope)?
	_hb = hbn
	var props := _props()
	var rafters: Array = room.get_child(0).find_children("rafter*", "MeshInstance3D", true, false)
	var has_rafters := not rafters.is_empty()
	var st_ := SurfaceTool.new()
	st_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nd := 0
	var quads := 0
	for wi in _walls.size():
		var w: Dictionary = _walls[wi]
		var len_: float = w.len
		var gaps := []      # [from, to, height]: where something stands against this wall. FULL = the eave stays up (a bay)
		var busy := []      # [from, to]: where the wall is taken at window height
		for d in doors():
			if d.has("at"):
				var q: Vector3 = Vector3(d.at.x, 0, d.at.y) - w.p0
				if absf(q.dot(w.n)) < 0.35 and q.dot(w.a) > -0.5 and q.dot(w.a) < len_ + 0.5:
					busy.append([q.dot(w.a) - d.wide * 0.5 - 0.3, q.dot(w.a) + d.wide * 0.5 + 0.3])
					if float(d.high) + 0.45 > _knee:
						gaps.append([q.dot(w.a) - d.wide * 0.5 - 0.3, q.dot(w.a) + d.wide * 0.5 + 0.3, FULL])
		for t in room.data.ix:
			if t.has("pos"):
				var q: Vector3 = Vector3(t.pos[0], 0, t.pos[2]) - w.p0
				if absf(q.dot(w.n)) < 0.36 and q.dot(w.a) > 0.0 and q.dot(w.a) < len_:
					busy.append([q.dot(w.a) - 0.9, q.dot(w.a) + 0.9])
					if _knee < 2.2:
						gaps.append([q.dot(w.a) - 1.1, q.dot(w.a) + 1.1, FULL])
		for e in props:
			var b: AABB = e[0]
			var c0: Vector3 = b.position - w.p0
			var c1: Vector3 = b.end - w.p0
			var d0 := maxf(0.0, minf(c0.dot(w.n), c1.dot(w.n)))
			var d1 := maxf(c0.dot(w.n), c1.dot(w.n))
			var a0 := minf(c0.dot(w.a), c1.dot(w.a))
			var a1 := maxf(c0.dot(w.a), c1.dot(w.a))
			if d1 < 0.0 or a1 < 0.0 or a0 > len_:
				continue
			if d0 < 0.5 and b.end.y > cy - 0.45 and b.position.y < cy + 0.45:
				busy.append([a0 - 0.2, a1 + 0.2])
			if d0 >= _run - 0.05:
				continue
			var y0 := _knee + PITCH * d0                  # the slope over its edge nearest the wall
			if b.end.y <= y0 + 0.03:
				continue      # wholly under the slope
			if b.position.y >= y0 - 0.02:
				# it starts above the slope. A timber or a chain that comes out of it further in is fine as it is; a thing
				# that would be shut away in the roof altogether (a perch, a lamp) gets its own opening.
				if b.position.y < _knee + PITCH * minf(d1, _run) - 0.02 or a1 - a0 > len_ * 0.6:
					continue
			var h := b.end.y + 0.12
			var is_win := d1 < 0.3 and a1 - a0 >= 0.7 and b.size.y >= 0.9 and b.position.y >= 0.6      # glazed, most likely: daylight comes in here
			gaps.append([a0 - 0.14, a1 + 0.14, h if h <= top - 0.25 else FULL, is_win])
		# a low thing against the wall (a window, a picture, a shelf) gets a dormer cut up through the slope: its own
		# flat little ceiling. One right at the end of a run only makes the bay beside it wider.
		var segs := PackedFloat32Array()
		var cuts := []
		for pass_ in 6:
			gaps.sort_custom(func(x, y): return x[0] < y[0])
			segs = PackedFloat32Array()
			var u := 0.0
			for g in gaps:
				if g[2] >= FULL:
					if g[0] - u >= 1.3:
						segs.append_array([u, g[0]])
					u = maxf(u, g[1])
			if len_ - u >= 1.3:
				segs.append_array([u, len_])
			cuts = []
			var again := false
			for g in gaps:
				if g[2] >= FULL:
					continue
				for k in range(0, segs.size(), 2):
					if g[1] <= segs[k] or g[0] >= segs[k + 1]:
						continue
					if g[0] < segs[k] + 0.45 or g[1] > segs[k + 1] - 0.45:
						g[2] = FULL
						again = true
					elif not cuts.is_empty() and g[0] < cuts[-1][1] + 0.3:      # two side by side share one opening
						cuts[-1][1] = maxf(cuts[-1][1], g[1])
						cuts[-1][2] = maxf(cuts[-1][2], g[2])
						cuts[-1][4] = cuts[-1][4] or (g.size() > 3 and g[3])
					else:
						cuts.append([g[0], g[1], g[2], false, g.size() > 3 and g[3]])
			if not again:
				break
		# this style's own nooks, where the wall is free: at most two a wall, four a room
		var took := []
		for g in cuts:
			took.append([g[0] - 0.25, g[1] + 0.25])
		for g in busy:
			took.append(g)
		took.sort_custom(func(x, y): return x[0] < y[0])
		var mine := 0
		for k in range(0, segs.size(), 2):
			var u := segs[k] + 0.12
			var frees := []
			for g in took:
				if g[1] <= segs[k] or g[0] >= segs[k + 1]:
					continue
				if g[0] - u >= 1.6:
					frees.append([u, g[0]])
				u = maxf(u, g[1])
			if segs[k + 1] - 0.12 - u >= 1.6:
				frees.append([u, segs[k + 1] - 0.12])
			for f in frees:
				var l: float = f[1] - f[0]
				var n := 1 if l < 5.0 else 2
				for j in n:
					if nd >= 4 or mine >= 2:
						break
					var am: float = f[0] + l * (j + 1.0) / (n + 1.0)
					if cutn:
						cuts.append([am - 0.62, am + 0.62, hbn, true, false])
					_nooks.append({"w": wi, "a": am, "cut": cutn})
					nd += 1
					mine += 1
		cuts.sort_custom(func(x, y): return x[0] < y[0])
		var flat := PackedFloat32Array()
		for c in cuts:
			flat.append_array([c[0], c[1], c[2]])
		_segs.append(segs)
		_dorm.append(flat)
		# the planes
		var nrm: Vector3 = (w.n * PITCH - Vector3.UP).normalized()
		for k in range(0, segs.size(), 2):
			var s0 := segs[k]
			var s1 := segs[k + 1]
			quads += 1
			var runs := []      # the plain slope between the openings
			var u := s0
			for c in cuts:
				if c[0] >= s0 and c[1] <= s1:
					runs.append([u, c[0]])
					u = c[1]
			runs.append([u, s1])
			for r_ in runs:
				var a0: float = r_[0]
				var a1: float = r_[1]
				if a1 - a0 < 0.03:
					continue
				Castle._quad(st_, _pt(w, a0, 0, _knee), _pt(w, a1, 0, _knee), _pt(w, a1, _run, top), _pt(w, a0, _run, top), nrm)
				_bar(self, _pt(w, a0, 0.035, _knee - 0.03), _pt(w, a1, 0.035, _knee - 0.03), 0.07, 0.09, _mat("pine"), still)      # the knee rail
				if _run < span * 0.5 - 0.05:
					_bar(self, _pt(w, a0, _run - 0.04, top - 0.035), _pt(w, a1, _run - 0.04, top - 0.035), 0.09, 0.07, _mat("pine"), still)      # the purlin
				if not has_rafters and a1 - a0 > 0.3:
					var nr := maxi(1, int(ceil((a1 - a0 - 0.14) / 1.15)))
					for r in nr + 1:
						var ar := lerpf(a0 + 0.07, a1 - 0.07, float(r) / nr)
						_bar(self, _pt(w, ar, 0.05, _knee + 0.05 * PITCH) + nrm * 0.04, _pt(w, ar, _run - 0.02, top - 0.02 * PITCH) + nrm * 0.04, 0.07, 0.08, _mat("pine"), still, -nrm)
			for c in cuts:      # an opening: the slope above it, its flat little ceiling, two cheeks, a lip
				if c[0] < s0 or c[1] > s1:
					continue
				var a0: float = c[0]
				var a1: float = c[1]
				var hb: float = c[2]
				var dd := (hb - _knee) / PITCH
				if dd < _run - 0.02:
					Castle._quad(st_, _pt(w, a0, dd, hb), _pt(w, a1, dd, hb), _pt(w, a1, _run, top), _pt(w, a0, _run, top), nrm)
				Castle._quad(st_, _pt(w, a0, 0, hb), _pt(w, a1, 0, hb), _pt(w, a1, dd, hb), _pt(w, a0, dd, hb), Vector3.DOWN)
				Castle._tri(st_, _pt(w, a0, 0, _knee), _pt(w, a0, 0, hb), _pt(w, a0, dd, hb), w.a)
				Castle._tri(st_, _pt(w, a1, 0, _knee), _pt(w, a1, 0, hb), _pt(w, a1, dd, hb), -w.a)
				_bar(self, _pt(w, a0, dd, hb - 0.03), _pt(w, a1, dd, hb - 0.03), 0.06, 0.07, _mat("pine"), still)
				if c[4]:      # the room's own window in its dormer: daylight falls in from it
					_day_spots.append(_pt(w, (a0 + a1) * 0.5, minf(0.7, dd + 0.15), hb - 0.4))
				for r_ in rafters:      # a rafter that crossed the opening stops at its lip, as a trimmed one does
					if not (r_ is MeshInstance3D) or r_.mesh == null or not r_.visible:
						continue
					var b: AABB = inv * r_.global_transform * r_.get_aabb()
					var q0: Vector3 = b.position - w.p0
					var q1: Vector3 = b.end - w.p0
					var ra := (q0.dot(w.a) + q1.dot(w.a)) * 0.5
					var rd0 := minf(q0.dot(w.n), q1.dot(w.n))
					var rd1 := maxf(q0.dot(w.n), q1.dot(w.n))
					if ra < a0 - 0.02 or ra > a1 + 0.02 or rd0 > 0.4 or rd1 <= dd + 0.3:
						continue
					var t := clampf(absf(q1.dot(w.a) - q0.dot(w.a)), 0.06, 0.16)
					var ya := b.position.y + t * 0.5
					var yb := b.end.y - t * 0.5
					var d_from := dd + 0.03
					var y_from := lerpf(ya, yb, (d_from - maxf(rd0, 0.0)) / maxf(0.1, rd1 - maxf(rd0, 0.0)))
					r_.visible = false
					if y_from < hb + 0.12:
						_bar(self, _pt(w, ra, d_from, minf(y_from, hb - 0.03 - t * 0.5)), _pt(w, ra, rd1, yb), t, t, _mat("pine"), still)
		for nk in _nooks:      # a round window in a padded reveal and a little lamp for each of this style's nooks
			if nk.w != wi:
				continue
			var am: float = nk.a
			_window(self, _pt(w, am, 0.0, cy), w.n, 0.3, still)
			if nk.cut:
				_nook_lamps.append(_nook_lamp(self, _pt(w, am + 0.36, minf(0.42, (hbn - _knee) / PITCH * 0.6), hbn), 0.2, still))
			else:      # in a tall room it hangs down from the slope on a long cord
				var hang := _knee + PITCH * 0.5
				_nook_lamps.append(_nook_lamp(self, _pt(w, am + 0.5, 0.5, hang), maxf(0.2, hang - cy - 0.62), still))
		for k in range(0, segs.size(), 2):      # the cheeks at a bay: full height
			if segs[k] > 0.02:
				Castle._tri(st_, _pt(w, segs[k], 0, _knee), _pt(w, segs[k], 0, top), _pt(w, segs[k], _run, top), -w.a)
			if segs[k + 1] < len_ - 0.02:
				Castle._tri(st_, _pt(w, segs[k + 1], 0, _knee), _pt(w, segs[k + 1], 0, top), _pt(w, segs[k + 1], _run, top), w.a)
	if quads > 0:
		var i := mesh(st_.commit(), Vector3.ZERO, _mat("eave"), "eaves")
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _run >= span * 0.5 - 0.05 and not has_rafters and piece("prop_ridge_beam") == null:      # a ridge pole where the slopes meet
		var w0: Dictionary = _walls[0]
		_bar(self, _pt(w0, 0.0, _run, top - 0.05), _pt(w0, w0.len, _run, top - 0.05), 0.1, 0.1, _mat("pine"), still)

## the four corners rounded off: a soft cove from the floor to the ceiling
func _fillets() -> void:
	var r := 0.3
	var st_ := SurfaceTool.new()
	st_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for c in [[0.0, 0.0, 1.0, 1.0], [W, 0.0, -1.0, 1.0], [0.0, D, 1.0, -1.0], [W, D, -1.0, -1.0]]:
		var at := o + Vector3(c[0], 0, c[1])
		if not clear(Vector2(at.x, at.z), 0.2):
			continue
		var dx := Vector3(c[2], 0, 0)
		var dz := Vector3(0, 0, c[3])
		var ctr := at + (dx + dz) * r
		var n := 10
		for k in n:
			var t0 := PI * 0.5 * k / n
			var t1 := PI * 0.5 * (k + 1) / n
			var n0 := dx * cos(t0) + dz * sin(t0)
			var n1 := dx * cos(t1) + dz * sin(t1)
			var p0 := ctr - n0 * r
			var p1 := ctr - n1 * r
			var up := Vector3(0, _top if _top > 0.0 else H, 0)
			var tri := [[p0, n0], [p1, n1], [p1 + up, n1], [p0, n0], [p1 + up, n1], [p0 + up, n0]]
			for q in [0, 3]:
				var a: Vector3 = tri[q][0]
				var b: Vector3 = tri[q + 1][0]
				var cc: Vector3 = tri[q + 2][0]
				var order := [q, q + 1, q + 2]
				if (b - a).cross(cc - a).dot(n0 + n1) > 0.0:      # Godot's front faces run clockwise
					order = [q, q + 2, q + 1]
				for v in order:
					st_.set_normal(tri[v][1])
					st_.add_vertex(tri[v][0])
		any = true
	if any:
		var i := mesh(st_.commit(), Vector3.ZERO, mat("wall"), "fillets")
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## the roof timbers a room already has, in light pine: the ones named as such, and any long beam up under the ceiling
func _retrim() -> void:
	for pat in ["rafter*", "tiebeam*", "ridgebeam*", "prop_ridge_beam*"]:
		for n in room.get_child(0).find_children(pat, "MeshInstance3D", true, false):
			n.material_override = _mat("pine")
	var inv: Transform3D = room.global_transform.affine_inverse()
	for c in room.get_children():
		if c == st or not (c is Node3D):
			continue
		for n in c.find_children("*", "MeshInstance3D", true, false):
			if n.mesh == null or n.mesh is QuadMesh or str(n.name).begins_with("n_") or str(n.name).begins_with("cornice"):
				continue
			var b: AABB = inv * n.global_transform * n.get_aabb()
			var long := maxf(b.size.x, b.size.z)
			var thin := minf(b.size.x, b.size.z)
			if b.end.y > _top - 0.12 and b.position.y > _top - 0.45 and thin < 0.4 and thin > 0.05 and long > minf(W, D) * 0.7:
				n.material_override = _mat("pine")

## the quilted floor drawn softer than the castle's stock quilt: bigger puffs, hardly any checker
func _soften() -> void:
	var c: Color = Style.col(s.get("floor", {}).get("rgb", [0.9, 0.87, 0.82]))
	var m := paint("quilt", c, 1.0, {"tint2": c * 0.9, "scale": 1.25, "bump": 1.7})
	for n in shell("floor"):
		if n is MeshInstance3D:
			n.material_override = m

func _cushions() -> void:
	var spots := []
	for nk in _nooks:      # in the nooks first, then under the slopes
		var w: Dictionary = _walls[nk.w]
		spots.append(_pt(w, nk.a - 0.1, 0.55, 0.0))
	for wi in _walls.size():
		var w: Dictionary = _walls[wi]
		var sg: PackedFloat32Array = _segs[wi] if wi < _segs.size() else PackedFloat32Array()
		for k in range(0, sg.size(), 2):
			var l := sg[k + 1] - sg[k]
			var n := int(l / 1.7) + 1
			for j in n:
				spots.append(_pt(w, sg[k] + l * (j + 0.5) / n + (rnd([wi, k, j]) - 0.5) * 0.3, 0.5 + 0.25 * rnd([wi, k, j, "d"]), 0.0))
	if _walls.is_empty():      # a room with no eaves (a hero room, a court): a few heaps where there is floor
		for k in 40:
			spots.append(o + Vector3(0.5 + (W - 1.0) * rnd([k, "x"]), 0.0, 0.5 + (D - 1.0) * rnd([k, "z"])))
	for p: Vector3 in spots:
		if _heaps.size() >= 7:
			break
		if not open(p.x, p.z) or not clear(Vector2(p.x, p.z), 0.3):
			continue
		var near := false
		for h in _heaps:
			near = near or h.position.distance_to(p) < 1.1
		if near:
			continue
		_heaps.append(_heap(self, p, [room.id, _heaps.size()]))
	if not _walls.is_empty() and _heaps.size() < 3:      # a room whose walls are all taken: a few out on the floor
		for k in 40:
			var p := o + Vector3(0.6 + (W - 1.2) * rnd([k, "x"]), 0.0, 0.6 + (D - 1.2) * rnd([k, "z"]))
			if _heaps.size() >= 3:
				break
			if not open(p.x, p.z) or not clear(Vector2(p.x, p.z), 0.45):
				continue
			var near := false
			for h in _heaps:
				near = near or h.position.distance_to(p) < 1.6
			if not near:
				_heaps.append(_heap(self, p, [room.id, _heaps.size()]))
	_heap_p.resize(_heaps.size())
	_heap_v.resize(_heaps.size())
	_heap_in.resize(_heaps.size())

# ------------------------------------------------------------------ light, sound, play

func start() -> void:
	var env: Environment = room.env if not hero and not court else null      # (a web room and a court keep their own sky)
	if env != null:      # an overcast day indoors: more of the light is everywhere, less of it is lamps
		_amb = env.ambient_light_color.lerp(Color(0.82, 0.795, 0.75), 0.85)
		_amb_warm = _amb.lerp(Color(0.86, 0.7, 0.54), 0.5)
		_amb_e = 1.2      # (above 1: in use; the hour sets how much, in _process)
		env.ambient_light_color = _amb_day
		env.ambient_light_energy = _amb_e
		env.adjustment_saturation = minf(env.adjustment_saturation, 0.98)
	for l in room.lights.values():
		if l is OmniLight3D or l is SpotLight3D:
			l.light_energy *= 0.62
			l.shadow_blur = 2.0
			_lamps.append(l)
	_lamp_k.resize(_lamps.size())
	_lamp_k.fill(1.0)
	# does anything here burn by day? (rhythm.gd puts the room's warm lamps out till dusk.) If not, the windows do more.
	var by_day := false
	for l in _lamps:
		var c: Color = l.light_color
		if l.light_energy > 0.05 and not Rhythm._warm(c):
			by_day = true
	_day_k = 1.0 if by_day else 1.6
	for kind in [["sit", "whoosh", 150.0], ["lie", "whoosh", 105.0], ["puff", "whoosh", 240.0], ["up", "creak", 190.0]]:
		_snd[kind[0]] = note(kind[1], kind[2])
	_fluff = CPUParticles3D.new()
	_fluff.emitting = false
	_fluff.one_shot = true
	_fluff.amount = 14
	_fluff.lifetime = 1.8
	_fluff.explosiveness = 0.92
	_fluff.direction = Vector3.UP
	_fluff.spread = 70.0
	_fluff.initial_velocity_min = 0.25
	_fluff.initial_velocity_max = 0.7
	_fluff.gravity = Vector3(0, -0.35, 0)
	_fluff.damping_min = 0.6
	_fluff.damping_max = 1.2
	_fluff.scale_amount_min = 0.5
	_fluff.scale_amount_max = 1.2
	var bit := SphereMesh.new()
	bit.radius = 0.016
	bit.height = 0.032
	bit.radial_segments = 8
	bit.rings = 4
	_fluff.mesh = bit
	_fluff.material_override = _mat("fluff")
	add_child(_fluff)
	if room.player != null:
		_stride = room.player.stride
	for a in Slot.args(self):      # (--cloudpose=1 sat, 2 lying: for pictures)
		if a.begins_with("--cloudpose="):
			_pose = clampi(int(a.trim_prefix("--cloudpose=")), 0, 2)
			hinted = true
	_sky_now()

## the ceiling over where you stand: the eave's slope, a nook's little ceiling, or the room's own
func _ceiling(p: Vector2) -> float:
	var y := 99.0
	for wi in _walls.size():
		var w: Dictionary = _walls[wi]
		var qx: float = p.x - w.p0.x
		var qz: float = p.y - w.p0.z
		var d: float = qx * w.n.x + qz * w.n.z
		if d >= _run:
			continue
		var a: float = qx * w.a.x + qz * w.a.z
		var sg: PackedFloat32Array = _segs[wi]
		for k in range(0, sg.size(), 2):
			if a >= sg[k] - 0.1 and a <= sg[k + 1] + 0.1:
				var h := _knee + PITCH * maxf(d, 0.0)
				var dm: PackedFloat32Array = _dorm[wi]
				for j in range(0, dm.size(), 3):
					if a > dm[j] + 0.12 and a < dm[j + 1] - 0.12:
						h = maxf(h, dm[j + 2])
				y = minf(y, h)
	return y

func _sky_now() -> void:
	_night = night()
	var wet := weather() in ["rain", "storm", "drizzle", "fog"]
	var day := Color(0.72, 0.76, 0.82) if wet else Color(0.86, 0.9, 0.95)
	_sky = day.lerp(Color(0.13, 0.17, 0.3), _night)
	var h := hour()
	_nook_e = lerpf(0.62 * _day_k * (1.0 if _nook_lamps.size() <= 2 else 0.55), 0.6, _night) * (0.5 if h >= 23.5 or h < 6.0 else 1.0)      # by day it is the window's light; turned down late
	_day_e = lerpf((0.8 if not wet else 0.6) * _day_k, 0.07, _night)
	_nook_c = DAYLIGHT.lerp(LAMP_WARM, clampf(_night * 1.6, 0.0, 1.0))
	if _m.has("globe"):
		var g: StandardMaterial3D = _m["globe"]
		g.albedo_color = Color(0.96, 0.93, 0.86).lerp(Color(1.0, 0.86, 0.62), clampf(_night * 1.6, 0.0, 1.0))
		g.emission = g.albedo_color

func _scale_lamp(i: int, k: float) -> void:      # by ratio, so the hour's own dimming (rhythm.gd) keeps what it wrote
	var was := _lamp_k[i]
	if absf(k - was) < 0.002:
		return
	var l := _lamps[i]
	if is_instance_valid(l):
		l.light_energy *= k / was
	_lamp_k[i] = k

func _set_pose(p, to: int) -> void:
	if to == _pose:
		return
	var was := _pose
	_pose = to
	if to == 1 and was == 0:
		learned = true
		play(_snd.get("sit"), -18.0, 1.0)
		say("You sink into the floor like a sigh. C again to lie back; walk when you want to get up.", 4.5)
	elif to == 2:
		play(_snd.get("lie"), -18.0, 0.9)
		_tilt = 1.6
		_tilt_to = 0.8
		if not _said_lie:
			_said_lie = true
			say("The eaves lean over you, and the roof is just there. Stay as long as you like.", 5.0)
	elif to == 0:
		play(_snd.get("up"), -24.0, 1.0)
		if was == 2:
			_tilt = 0.7
			_tilt_to = minf(p.pitch, 0.1)

func tick(dt: float) -> void:
	var p = room.player
	if p == null:
		return
	_t += dt
	var free: bool = p.seat.is_empty() and p.ride.is_empty() and not p.held and not room.panel.visible
	# C: down to sitting, back to lying, up again; walking gets you up
	var key := Slot.down(self, KEY_C)
	if key and not _key and free:
		_set_pose(p, (_pose + 1) % 3)
	_key = key
	if _pose > 0 and (not free or moving()):
		_set_pose(p, 0)
	if not hinted and not learned and _t > 9.0 and free:
		hinted = true
		say("The floor here is soft as cloud. Press C to sit down anywhere, and again to lie back.", 6.0)
	_lie = move_toward(_lie, 1.0 if _pose == 2 else 0.0, dt * 0.6)
	_sat = move_toward(_sat, 1.0 if _pose > 0 else 0.0, dt * 0.8)
	if _tilt > 0.0:
		_tilt -= dt
		p.pitch = lerpf(p.pitch, _tilt_to, minf(1.0, dt * 2.2))
	# the floor gives under each step and springs back
	if p.stride < _stride - 0.2:
		_sv -= 0.55
	_stride = p.stride
	_sv += (-110.0 * _sp - 13.0 * _sv) * dt
	_sp = clampf(_sp + _sv * dt, -0.08, 0.05)
	# your eye: ducking under an eave, sat, lying
	var want := SIT if _pose == 1 else (LIE if _pose == 2 else 0.0)
	if not _walls.is_empty():
		want = minf(want, minf(0.0, _ceiling(p.pos) - 0.2 - float(room.data.eye)))
	_eye = lerpf(_eye, want, 1.0 - exp(-dt * (5.0 if _pose > 0 else 7.0)))
	st.eye_offset = _eye + _sp + 0.014 * _lie * sin(_t * 1.1)      # (the soft floor's own sink, styles.json play.eye, the core adds)
	# cushions puff when you walk into them
	for i in _heaps.size():
		var h := _heaps[i]
		var d := Vector2(h.position.x, h.position.z).distance_to(p.pos)
		if d < 0.52 and _heap_in[i] == 0:
			_heap_in[i] = 1
			_heap_v[i] = 3.6
			play(_snd.get("puff"), -20.0, 0.9 + 0.3 * _hash([i, int(_t)]), h.global_position)
			if _fluff != null:
				_fluff.position = h.position + Vector3(0, 0.3, 0)
				_fluff.restart()
				_fluff.emitting = true
		elif d > 0.7:
			_heap_in[i] = 0
		if _heap_v[i] != 0.0 or _heap_p[i] != 0.0:
			_heap_v[i] += (-70.0 * _heap_p[i] - 7.5 * _heap_v[i]) * dt
			_heap_p[i] = clampf(_heap_p[i] + _heap_v[i] * dt, -0.4, 0.8)
			if absf(_heap_p[i]) < 0.002 and absf(_heap_v[i]) < 0.02:
				_heap_p[i] = 0.0
				_heap_v[i] = 0.0
			h.scale = Vector3(1.0 + 0.16 * _heap_p[i], 1.0 - 0.42 * _heap_p[i], 1.0 + 0.16 * _heap_p[i])
	# the light: cloud passing over by day, the dormers showing the hour, quieter and warmer while you lie
	_slow -= dt
	if _slow <= 0.0:
		_slow = 0.7
		_sky_now()
		if room.air != null and room.air.get("beds") is Array:      # the room a little quieter while you lie
			var want_db := -4.0 * _lie
			if absf(want_db - _beds_db) > 0.05:
				for b in room.air.beds:
					if b is Array and not b.is_empty() and is_instance_valid(b[0]):
						b[0].volume_db += want_db - _beds_db
				_beds_db = want_db
	var drift := (0.6 * sin(_t * 0.21) + 0.4 * sin(_t * 0.53 + 1.7)) * (1.0 - _night)
	if _glass != null:
		_glass.albedo_color = _sky * (1.0 + 0.1 * drift)
	var env: Environment = room.env if _amb_e > 1.0 else null
	if env != null:
		env.ambient_light_energy = lerpf(0.7 if _day_k <= 1.0 else 0.82, 0.72, _night) * (1.0 + 0.055 * drift) * (1.0 - 0.14 * _lie)
		env.ambient_light_color = _amb_day.lerp(_amb_warm, maxf(0.75 * _lie, 0.65 * _night))
	for i in _lamps.size():
		_scale_lamp(i, 1.0 - 0.25 * _lie)
	for l in _nook_lamps:      # a nook's lamp leans in when you settle by it
		if is_instance_valid(l):
			var near := 1.0 - smoothstep(1.0, 2.6, Vector2(l.position.x, l.position.z).distance_to(p.pos))
			l.omni_range = lerpf(6.0, 3.2, _night) + 0.9 * near * _sat
			l.light_energy = _nook_e * (1.0 + 0.3 * near * _sat) * (1.0 + 0.08 * drift)
			l.light_color = _nook_c
	for l in _day_lamps:
		if is_instance_valid(l):
			l.light_energy = _day_e * (1.0 + 0.1 * drift)

# ------------------------------------------------------------------ the great stair

func dress_band(band: Dictionary) -> void:
	var root = band.get("root")
	if not (root is Node3D):
		return
	var parts = band.get("parts", {})
	if parts is Dictionary:
		var looks := {"tread": "floor", "riser": "pine", "soffit": "ceil", "string": "pine", "rail": "pad", "wall": "wall", "floor": "floor", "ceiling": "ceil"}
		for key in looks:
			var list = parts.get(key, [])
			if list is Array:
				for n in list:
					if n is MeshInstance3D and is_instance_valid(n):
						n.material_override = _mat(looks[key])
	var ctr: Vector3 = band.get("centre", Vector3.ZERO) if band.get("centre") is Vector3 else Vector3.ZERO
	var y0 := float(band.get("y0", 0.0))
	var y1 := float(band.get("y1", y0 + 3.0))
	var r_in := float(band.get("wall_r_in", 4.8))
	var r_well := float(band.get("r_well", 2.2))
	var taken := []      # bearings (degrees) with a door or a window on them, and how wide
	var doors_ = band.get("doors", [])
	if doors_ is Array:
		for d in doors_:
			if not (d is Dictionary):
				continue
			var wide := float(d.get("wide", 1.6))
			var high := minf(float(d.get("high", 2.4)), maxf(1.6, y1 - y0 - 0.2))
			taken.append([float(d.get("bearing", 0.0)), rad_to_deg((wide * 0.5 + 0.45) / maxf(1.0, r_in))])
			if d.get("transform") is Transform3D:      # the door's frame in this style's arch (a low ellipse, padded)
				_put(root, Style.arch_mesh(SLUG, wide, high, 0.2, 0.42), _mat("pad"), d.get("transform"))
	var wins = band.get("windows", [])
	if wins is Array:
		for w in wins:
			if w is Dictionary:
				taken.append([float(w.get("bearing", 0.0)), rad_to_deg(0.9 / maxf(1.0, r_in))])
	var arc = band.get("landing_arc", [])
	var b0 := float(band.get("u0", 0.0))
	var b1 := float(band.get("u1", b0 + 60.0))
	if arc is Array and arc.size() >= 2:
		b0 = float(arc[0])
		b1 = float(arc[1])
	if b1 < b0:
		b1 += 360.0
	var free := []      # bearings on the landing's wall with nothing on them
	var steps := maxi(3, int((b1 - b0) / 7.0))
	for k in steps:
		var b := lerpf(b0, b1, (k + 0.5) / steps)
		var ok := true
		for t in taken:
			if absf(wrapf(b - t[0], -180.0, 180.0)) < t[1] + 4.0:
				ok = false
		if ok:
			free.append(b)
	var on_landing := not free.is_empty()
	var u0 := float(band.get("u0", b0))
	var u1 := float(band.get("u1", b1))
	if u1 < u0:
		u1 += 360.0
	if free.is_empty() and u1 - b1 > 20.0:      # a full landing: the window goes on the flight's wall, at the height the stair has there
		for k in 12:
			var b := lerpf(b1, u1, (k + 0.5) / 12.0)
			var ok := true
			for t in taken:
				if absf(wrapf(b - t[0], -180.0, 180.0)) < t[1] + 4.0:
					ok = false
			if ok:
				free.append(b)
		if not free.is_empty():
			var bf: float = free[free.size() / 2]
			y0 = lerpf(y0, y1, clampf((bf - b1) / maxf(1.0, u1 - b1), 0.0, 1.0))
			y1 = y0 + (y1 - float(band.get("y0", 0.0)))
	if free.is_empty():
		return
	var still := []
	var used := []
	var id_ := str(band.get("id", ""))
	# a round dormer in a padded reveal with its little lamp, at the middle of the free wall
	var bw: float = free[free.size() / 2]
	var dir := Vector3(sin(deg_to_rad(bw)), 0, -cos(deg_to_rad(bw)))
	var cy := y0 + minf(1.55, (y1 - y0) * 0.5)
	_window(root, ctr + dir * (r_in - 0.01) + Vector3(0, cy, 0), -dir, 0.3, still)
	var side := Vector3(-dir.z, 0, dir.x)
	_nook_lamp(root, ctr + dir * (r_in - 0.4) + side * 0.45 + Vector3(0, minf(cy + 0.85, y1 - 0.1), 0), 0.22, still)
	used.append(bw)
	# a short soft eave over the window: a sloped plaster hood on two pine brackets
	var st_ := SurfaceTool.new()
	st_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := rad_to_deg(0.85 / maxf(1.0, r_in))
	var ey0 := minf(cy + 0.62, y1 - 0.5)
	var ey1 := minf(ey0 + 0.5, y1 - 0.05)
	var n := 8
	for k in n:
		var t0 := deg_to_rad(bw - half + 2.0 * half * k / n)
		var t1 := deg_to_rad(bw - half + 2.0 * half * (k + 1) / n)
		var d0 := Vector3(sin(t0), 0, -cos(t0))
		var d1 := Vector3(sin(t1), 0, -cos(t1))
		Castle._quad(st_, ctr + d0 * r_in + Vector3(0, ey0, 0), ctr + d1 * r_in + Vector3(0, ey0, 0),
			ctr + d1 * (r_in - 0.8) + Vector3(0, ey1, 0), ctr + d0 * (r_in - 0.8) + Vector3(0, ey1, 0), (-(d0 + d1).normalized() * PITCH - Vector3.UP).normalized())
		Castle._quad(st_, ctr + d0 * r_in + Vector3(0, ey1 + 0.02, 0), ctr + d1 * r_in + Vector3(0, ey1 + 0.02, 0),
			ctr + d1 * (r_in - 0.8) + Vector3(0, ey1 + 0.02, 0), ctr + d0 * (r_in - 0.8) + Vector3(0, ey1 + 0.02, 0), Vector3.UP)
	_put(root, st_.commit(), _mat("ceil"), Transform3D.IDENTITY)
	for sgn in [-1.0, 1.0]:
		var t := deg_to_rad(bw + sgn * half)
		var d := Vector3(sin(t), 0, -cos(t))
		_bar(root, ctr + d * (r_in - 0.04) + Vector3(0, ey0 - 0.04, 0), ctr + d * (r_in - 0.8) + Vector3(0, ey1 - 0.04, 0), 0.07, 0.08, _mat("pine"), still)
	# cushions in a heap or two on the landing, against the wall, away from the window's own spot
	var heaps := 0
	for b in [free[0], free[free.size() - 1]]:
		if not on_landing or heaps >= 2 or absf(wrapf(b - bw, -180.0, 180.0)) < rad_to_deg(1.2 / maxf(1.0, r_in)):
			continue
		var d := Vector3(sin(deg_to_rad(b)), 0, -cos(deg_to_rad(b)))
		_heap(root, ctr + d * maxf(r_well + 0.6, r_in - 0.6) + Vector3(0, y0, 0), [id_, b])
		heaps += 1
	if still.size() > 6 and root.is_inside_tree():      # (merging asks for places in the world)
		for i in Castle.merge(root, still, 0.0):
			i.set_meta("sight_skip", true)
