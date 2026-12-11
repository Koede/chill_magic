extends Node3D
## The castle's landmarks seen from the open courts and gardens, above the roofline and in their true directions, so
## there is always something to walk toward (FWI-331: see the landmark, not the route). The great stair tower rising
## into a band of mist with only a warm glow where its Crown is (its shape stays a mystery), the Observatory's dome with
## a light in its slot, the Moonwell Pavilion's glass dome with a silver rim, the Owl Loft's dormer lantern, the Gull
## Turret's lit window and the Greenhouse's green glass.
##
## Each is a handful of plain shapes far beyond the room's walls (10-60 m), placed from the plan: room metres = plan
## metres - the room's castle.json "at". Where they come from: castle.json "landmarks" when it has them, the Entrance
## Hall's "stair" for the tower, else the numbers in FALLBACK. Nothing casts shadows, nothing is a light (glows are
## bright unshaded colour, which the room's bloom picks up), and every node is "sight_skip" so sight.gd never aims
## through them. They follow the room's sky (wing.gd sets it for every mood and the weather): pale stone hazed toward
## the horizon by day, dark against the night sky with their glows up.
##
## Added by wing.gd for any room with an open sky (its data has start.sky). Checks: scripts/landmarks_check.gd.

const Castle := preload("res://scripts/castle.gd")
const Shapes := preload("res://scripts/rooftop_mesh.gd")
const STYLES := "res://data/styles.json"
const BASE := -6.0          # plan height the bodies start from: always under a court's roofline, and under the cliff garden
const MARGIN := 0.8         # a room's walls stand 0.3 outside it: keep every landmark clear of them by at least this

## plan metres (x east, z south, y up), under what castle.json "landmarks" says (its "c" or "x"/"z", r, base, top and
## glow are laid over these, _merge). "box" is [x0, z0, x1, z1].
const FALLBACK := {
	"great-stair": {"kind": "tower", "c": [-5.8, 2.85], "r": 5.4, "top": 36.0, "mist": 26.0},
	"observatory": {"kind": "observatory", "c": [51.5, -10.5], "floor": 9.6, "top": 15.6, "r": 4.3},
	"moonwell-pavilion": {"kind": "moonwell", "box": [8.0, -44.0, 24.0, -32.0], "c": [16.0, -38.0], "floor": 14.0, "top": 22.2, "r": 5.2},
	"owl-loft": {"kind": "loft", "box": [-12.0, -26.0, -7.0, -22.0], "floor": 9.6, "top": 12.2},
	"gull-turret": {"kind": "turret", "box": [36.0, 2.0, 40.4, 6.4], "floor": 7.6, "top": 11.0},
	"greenhouse": {"kind": "greenhouse", "box": [-51.0, -21.0, -41.0, -11.0], "floor": 4.8, "top": 10.8},
}
## other names castle.json may give them
const ALIAS := {"tower": "great-stair", "great-tower": "great-stair", "stair": "great-stair", "stair-tower": "great-stair",
	"great-stair-tower": "great-stair", "crown": "great-stair", "moonwell": "moonwell-pavilion", "owls": "owl-loft",
	"gulls": "gull-turret", "turret": "gull-turret"}
## each one's glow when there is no era style for it (data/styles.json)
const GLOW := {"great-stair": Color(1.0, 0.72, 0.42), "observatory": Color(1.0, 0.86, 0.62),
	"moonwell-pavilion": Color(0.84, 0.88, 1.0), "owl-loft": Color(1.0, 0.7, 0.36), "gull-turret": Color(1.0, 0.78, 0.5),
	"greenhouse": Color(0.55, 1.0, 0.55)}

var room: Node3D
var id := ""
var at := Vector3.ZERO          # the room's corner on the plan
var size := Vector3.ZERO
var built := []                 # [landmark id, plan rect [x0, z0, x1, z1] it was given] (the checks)
var skipped := {}               # landmark id -> why not here
var mats := []                  # every material, for the sky to set
var night := -1.0
var _into: Node3D               # the landmark being built (its halos go in it)
var _t := 0.0

## wing.gd: give an open-sky room its landmarks
static func add_to(r: Node3D) -> void:
	if not r.data.get("start", {}).has("sky"):
		return
	var l: Node3D = load("res://scripts/landmarks.gd").new()
	l.name = "Landmarks"
	r.add_child(l)
	l.setup(r)

func setup(r: Node3D) -> void:
	room = r
	build(str(r.id))
	_follow_sky(1.0)

## build them for room `room_id` (also without a room, for the checks)
func build(room_id: String) -> void:
	id = room_id
	set_meta("sight_skip", true)
	var me: Dictionary = Castle.room(id)
	if me.is_empty() or not me.has("at"):
		return
	at = Vector3(me.at[0], me.at[1], me.at[2])
	size = Vector3(me.size[0], me.size[1], me.size[2])
	var marks := _landmarks()
	for k in marks:
		var lm: Dictionary = marks[k]
		var why := _place(k, lm)
		if why != "":
			skipped[k] = why
			continue
		if not str(lm.kind) in ["tower", "observatory", "moonwell", "loft", "turret", "greenhouse"]:
			skipped[k] = "no shape for kind %s" % lm.kind
			continue
		var m := Shapes.new()
		var glow := _style_glow(str(lm.get("room", k)), lm.get("glow", GLOW.get(k, Color(1.0, 0.8, 0.55))))      # an era style, castle.json, this table
		var holder := Node3D.new()
		holder.name = k
		holder.set_meta("sight_skip", true)
		add_child(holder)
		_into = holder
		call("_" + str(lm.kind), m, lm, glow)
		var own := {}
		for mi in m.commit(holder, func(key): return _mat(key, own, glow), false):
			mi.set_meta("sight_skip", true)
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for key in ["stone", "fade"]:
			if lm.has("melt") and own.has(key):
				own[key].set_shader_parameter("melt", lm.melt)
		built.append([k, lm.rect])

## where they are: the fallback table, overlaid by castle.json (its "landmarks" and the Entrance Hall's "stair")
func _landmarks() -> Dictionary:
	var out := {}
	for k in FALLBACK:
		out[k] = FALLBACK[k].duplicate(true)
	var layout: Dictionary = Castle.layout()
	var given = layout.get("landmarks", null)
	var items := []
	if given is Dictionary:
		for k in given:
			if given[k] is Dictionary:
				var d: Dictionary = given[k].duplicate()
				d["id"] = d.get("id", k)
				items.append(d)
	elif given is Array:
		for d in given:
			if d is Dictionary:
				items.append(d)
	var hall: Dictionary = layout.get("rooms", {}).get("entrance-hall", {})
	if hall.get("stair", null) is Dictionary:
		var s: Dictionary = hall.stair.duplicate()
		s["id"] = "great-stair"
		items.push_front(s)      # the stair team's own numbers first; a "landmarks" entry may refine them
	for d in items:
		var k := str(d.get("id", d.get("name", ""))).to_lower().replace("_", "-").replace(" ", "-")
		k = ALIAS.get(k, k)
		if not out.has(k):
			continue      # a landmark this has no shape for yet: say so in the checks rather than guess one
		_merge(out[k], d)
	return out

## read the few things a landmark entry can say, whatever it calls them
func _merge(lm: Dictionary, d: Dictionary) -> void:
	var centred := false
	for key in ["centre", "center", "c", "plan", "xz", "at"]:
		if key == "at" and d.has("size"):
			continue      # then "at" is a corner (below)
		if d.get(key, null) is Array and d[key].size() >= 2:
			centred = true
			var a: Array = d[key]
			lm.c = [float(a[0]), float(a[2])] if a.size() >= 3 else [float(a[0]), float(a[1])]
			if a.size() >= 3 and not d.has("floor"):
				lm.floor = float(a[1])
			break
	if not centred and (d.get("x", null) is float or d.get("x", null) is int) and (d.get("z", null) is float or d.get("z", null) is int):
		centred = true      # castle.json (vistas.py): its middle as "x" and "z"
		lm.c = [float(d.x), float(d.z)]
	if centred and lm.has("box") and not d.has("box") and not d.has("size"):
		var ob: Array = lm.box      # a building known by its box, given a new middle: the box goes with it (a room moved)
		var dx: float = float(lm.c[0]) - (ob[0] + ob[2]) / 2.0
		var dz: float = float(lm.c[1]) - (ob[1] + ob[3]) / 2.0
		lm.box = [ob[0] + dx, ob[1] + dz, ob[2] + dx, ob[3] + dz]
	var g = d.get("glow", null)      # its glow at night: [r, g, b] (0-1 or 0-255) or "#hex"
	if g is Dictionary:
		g = g.get("rgb", g.get("color", null))
	if g is String and g.begins_with("#"):
		lm.glow = Color(g)
	elif g is Array and g.size() >= 3:
		var k := 255.0 if maxf(float(g[0]), maxf(float(g[1]), float(g[2]))) > 1.0 else 1.0
		lm.glow = Color(float(g[0]) / k, float(g[1]) / k, float(g[2]) / k)
	if d.get("box", null) is Array and d.box.size() == 4:
		lm.box = [float(d.box[0]), float(d.box[1]), float(d.box[2]), float(d.box[3])]
	elif d.get("at", null) is Array and d.get("size", null) is Array and d.at.size() >= 3 and d.size.size() >= 3:
		lm.box = [float(d.at[0]), float(d.at[2]), float(d.at[0]) + float(d.size[0]), float(d.at[2]) + float(d.size[2])]
		if not d.has("floor"):
			lm.floor = float(d.at[1])
	for pair in [["r", ["r", "radius", "outer", "outer_r", "outer_radius"]], ["top", ["top", "height", "crown", "crown_y", "h"]],
			["floor", ["floor", "floor_y", "base", "y"]], ["mist", ["mist", "mist_from", "cloud", "cloud_from"]]]:
		for key in pair[1]:
			if d.has(key) and (d[key] is float or d[key] is int):
				lm[pair[0]] = float(d[key])
				break
	if d.has("room"):
		lm.room = str(d.room)
	if lm.has("box") and (d.has("box") or d.has("size")):
		var b: Array = lm.box
		if not centred:
			lm.c = [(b[0] + b[2]) / 2.0, (b[1] + b[3]) / 2.0]
		if str(lm.kind) in ["tower", "observatory"]:      # round: a box given for one says only where and how wide
			if not (d.has("r") or d.has("radius") or d.has("outer") or d.has("outer_r") or d.has("outer_radius")):
				lm.r = minf(b[2] - b[0], b[3] - b[1]) / 2.0
			lm.erase("box")

## in this room's metres, clear of its walls; "" when it can be built here, else why not
func _place(k: String, lm: Dictionary) -> String:
	if k == id or str(lm.get("room", "")) == id:
		return "it is this room"
	var r: Array
	if lm.has("box"):
		r = lm.box.duplicate()
	else:
		var rad := float(lm.get("r", 3.0)) + 0.6
		r = [lm.c[0] - rad, lm.c[1] - rad, lm.c[0] + rad, lm.c[1] + rad]
	if not lm.has("c"):
		lm.c = [(r[0] + r[2]) / 2.0, (r[1] + r[3]) / 2.0]
	var mine := [at.x, at.z, at.x + size.x, at.z + size.z]
	if lm.c[0] > mine[0] and lm.c[0] < mine[2] and lm.c[1] > mine[1] and lm.c[1] < mine[3]:
		return "it stands over this room"
	var near := [mine[0] - MARGIN, mine[1] - MARGIN, mine[2] + MARGIN, mine[3] + MARGIN]
	if r[0] < near[2] and r[2] > near[0] and r[1] < near[3] and r[3] > near[1]:
		if not lm.has("box"):
			# a round one just behind the wall: make it a little slimmer rather than lose it
			var gap := Vector2(maxf(maxf(near[0] - lm.c[0], lm.c[0] - near[2]), 0.0), maxf(maxf(near[1] - lm.c[1], lm.c[1] - near[3]), 0.0)).length()
			if gap - 0.1 < float(lm.get("r", 3.0)) * 0.7:
				return "too close to this room's walls"
			lm.r = gap - 0.1
			lm.rect = [lm.c[0] - lm.r, lm.c[1] - lm.r, lm.c[0] + lm.r, lm.c[1] + lm.r]
			return ""
		# a building beside the court: give up the strip along its wall, keep the rest
		var best: Array = []
		var area := 0.0
		for cut in [[near[2], r[1], r[2], r[3]], [r[0], r[1], near[0], r[3]], [r[0], near[3], r[2], r[3]], [r[0], r[1], r[2], near[1]]]:
			var a: float = maxf(cut[2] - cut[0], 0.0) * maxf(cut[3] - cut[1], 0.0)
			if a > area:
				area = a
				best = cut
		if area < 0.3 * (r[2] - r[0]) * (r[3] - r[1]):
			return "too close to this room's walls"
		r = best
		lm.box = r
	lm.rect = r
	return ""

## plan to room metres
func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) - at

## the way from a landmark toward this room, flat (lit windows and slots face you)
func _toward(c: Array) -> Vector3:
	var d := Vector3(at.x + size.x / 2.0 - c[0], 0.0, at.z + size.z / 2.0 - c[1])
	return d.normalized() if d.length() > 0.01 else Vector3.BACK

# --- the shapes (all in this room's metres) ---

## the great stair tower: a round body to the mist, lit slits climbing round it, a soft band of cloud from about
## "mist" up, and only a warm glow where the Crown is. No hard shape above the mist.
func _tower(m: Shapes, lm: Dictionary, glow: Color) -> void:
	var c := _p(lm.c[0], BASE, lm.c[1])
	var r := float(lm.r)
	var top := float(lm.top)
	var mist := float(lm.get("mist", top - 10.0))
	var body_top := mist + 8.0 - at.y      # the body goes on up into the mist and is lost there
	var h := body_top - c.y
	var solid := mist - at.y - c.y      # solid to the mist, then fading out, so its top is never a hard edge
	m.cyl("stone", c, r, solid, 40, lerpf(r, r * 0.93, solid / h), false)
	m.cyl("fade", Vector3(c.x, mist - at.y, c.z), lerpf(r, r * 0.93, solid / h), h - solid, 40, r * 0.93, false)
	for y in [8.0, 17.0]:      # two string courses, so it reads as built and not a pipe
		var yy: float = y - at.y
		var rr := lerpf(r, r * 0.93, (yy - c.y) / h) + 0.12
		m.cyl("stone", Vector3(c.x, yy, c.z), rr, 0.45, 40)
	var step := 1.7
	var y := 2.0
	var a := 0.4
	while y < mist - 1.0:      # a stair winds up inside: its slit windows climb round the outside, a turn every 6.5 m
		var yy: float = y - at.y
		var rr := lerpf(r, r * 0.93, (yy - c.y) / h) + 0.06
		var d := Vector3(cos(a), 0.0, sin(a))
		var t := Vector3(-d.z, 0.0, d.x)
		var p := Vector3(c.x, yy, c.z) + d * rr
		m.quad("glow", p - t * 0.24 - Vector3.UP * 0.85, p + t * 0.24 - Vector3.UP * 0.85, p + t * 0.24 + Vector3.UP * 0.85, p - t * 0.24 + Vector3.UP * 0.85, d)
		y += step
		a += TAU * step / 6.5
	lm.melt = Vector2(mist - at.y, mist + 5.0 - at.y)      # the stone pales into the cloud as it climbs
	# the mist: soft puffs round the top and, always in front of it, over the top itself, so its end is never seen
	for k in 9:
		var ang := TAU * k / 9.0 + 0.3
		var py := mist + 0.8 + 2.4 * float(k % 3)
		_puff(Vector3(c.x, py - at.y, c.z), Vector3(cos(ang), 0.0, sin(ang)) * (r + 1.2), 13.0 + 2.0 * float(k % 2), r + 1.5, glow, lm)
	for k in 4:
		_puff(Vector3(c.x, mist + 2.5 + 3.0 * k - at.y, c.z), Vector3.ZERO, 17.0 - 1.5 * k, r + 3.5, glow, lm)
	_halo(Vector3(c.x, top - at.y, c.z), glow, 22.0, 0.0, 1.4, r + 3.0, "crown")      # by day nothing: warm on grey reads as soot
	_halo(Vector3(c.x, top - 3.0 - at.y, c.z), glow, 11.0, 0.0, 0.9, r + 2.0, "crown_low")

## the Observatory: a drum on its tower, a dome, and the slot in it lit at night (turned your way, as domes turn)
func _observatory(m: Shapes, lm: Dictionary, glow: Color) -> void:
	var r := float(lm.get("r", 4.3))
	var top := float(lm.top) - at.y
	var dome_h := 3.3
	var spring := top - dome_h
	var c := _p(lm.c[0], BASE, lm.c[1])
	m.cyl("stone", c, r, spring - c.y, 32)
	m.cyl("stone", Vector3(c.x, spring - 0.45, c.z), r + 0.3, 0.45, 32)      # the cornice the dome rides on
	_dome(m, "lead", Vector3(c.x, spring, c.z), r - 0.1, dome_h, 7, 32)
	var d := _toward(lm.c)
	var t := Vector3(-d.z, 0.0, d.x)
	for i in 6:      # the slot, from the spring nearly to the top
		var a0 := PI / 2.0 * (0.04 + 0.13 * i)
		var a1 := PI / 2.0 * (0.04 + 0.13 * (i + 1))
		var p0 := Vector3(c.x, spring, c.z) + d * ((r - 0.1) * cos(a0) + 0.05) + Vector3.UP * dome_h * sin(a0)
		var p1 := Vector3(c.x, spring, c.z) + d * ((r - 0.1) * cos(a1) + 0.05) + Vector3.UP * dome_h * sin(a1)
		var n := (d * cos((a0 + a1) / 2.0) + Vector3.UP * sin((a0 + a1) / 2.0)).normalized()
		m.quad("glow", p0 - t * 0.38, p0 + t * 0.38, p1 + t * 0.38, p1 - t * 0.38, n)
	_halo(Vector3(c.x, spring + dome_h * 0.5, c.z) + d * r, glow, 4.5, 0.0, 0.8, 0.5, "slot")

## the Moonwell Pavilion on the roof: the range it stands on, its ring of columns and the glass ribbed dome
func _moonwell(m: Shapes, lm: Dictionary, glow: Color) -> void:
	var b: Array = lm.rect
	var fl := float(lm.floor) - at.y
	var top := float(lm.top) - at.y
	var rad := float(lm.get("r", 5.2))
	m.box("stone", Vector3((b[0] + b[2]) / 2.0 - at.x, (BASE - at.y + fl + 1.15) / 2.0, (b[1] + b[3]) / 2.0 - at.z),
		Vector3(b[2] - b[0], fl + 1.15 - (BASE - at.y), b[3] - b[1]))
	var mid := Vector3((b[0] + b[2]) / 2.0 - at.x, 0.0, (b[1] + b[3]) / 2.0 - at.z)
	m.box("lead", mid + Vector3.UP * (fl + 1.15 + 0.15), Vector3(b[2] - b[0] + 0.5, 0.3, b[3] - b[1] + 0.5))      # its coping
	m.box("stone", mid + Vector3.UP * (fl - 1.4), Vector3(b[2] - b[0] + 0.3, 0.3, b[3] - b[1] + 0.3))      # a string course
	var you := _toward(lm.c)
	for face in [Vector3(signf(you.x), 0, 0), Vector3(0, 0, signf(you.z))]:      # the range's upper windows, on the sides you see
		if face == Vector3.ZERO:
			continue
		var half_out: float = (b[2] - b[0]) / 2.0 if face.x != 0.0 else (b[3] - b[1]) / 2.0
		var half_len: float = (b[3] - b[1]) / 2.0 if face.x != 0.0 else (b[2] - b[0]) / 2.0
		var run := Vector3(0, 0, 1) if face.x != 0.0 else Vector3(1, 0, 0)
		var n := int(half_len * 2.0 / 2.6)
		for i in n:
			var along_at := -half_len + 1.3 + i * (half_len * 2.0 - 2.6) / maxf(n - 1, 1)
			var w: Vector3 = mid + face * (half_out + 0.03) + run * along_at + Vector3.UP * (fl - 0.4)
			m.quad("window", w - run * 0.4 - Vector3.UP * 0.75, w + run * 0.4 - Vector3.UP * 0.75, w + run * 0.4 + Vector3.UP * 0.75, w - run * 0.4 + Vector3.UP * 0.75, face)
			if i < n - 1:      # buttresses between the windows, so the long wall has a rhythm
				var bpos: Vector3 = mid + face * (half_out + 0.15) + run * (along_at + (half_len * 2.0 - 2.6) / maxf(n - 1, 1) / 2.0)
				m.box("stone", bpos + Vector3.UP * (BASE - at.y + fl + 1.0) / 2.0, _abs(run * 0.6 + face * 0.3) + Vector3.UP * (fl + 1.0 - (BASE - at.y)))
	var c := _p(lm.c[0], 0.0, lm.c[1])
	c.y = fl
	if absf(c.x - ((b[0] + b[2]) / 2.0 - at.x)) > (b[2] - b[0]) / 2.0 - rad:      # a clipped footprint: keep the ring on it
		c.x = (b[0] + b[2]) / 2.0 - at.x
	if absf(c.z - ((b[1] + b[3]) / 2.0 - at.z)) > (b[3] - b[1]) / 2.0 - rad:
		c.z = (b[1] + b[3]) / 2.0 - at.z
	var spring := fl + 4.76
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		m.cyl("pale", c + Vector3(rad * cos(a), 1.15, rad * sin(a)), 0.28, spring - fl - 1.15, 10, 0.24)
	m.cyl("pale", Vector3(c.x, spring - 0.34, c.z), rad + 0.45, 0.34, 40)
	var dome_h := top - spring
	_dome(m, "glass", Vector3(c.x, spring, c.z), rad, dome_h, 7, 40)
	for i in 12:      # the ribs, a little proud of the glass
		var a := TAU * (i + 0.5) / 12.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var last := Vector3(c.x, spring, c.z) + d * (rad + 0.06)
		for k in range(1, 7):
			var tt := PI / 2.0 * k / 6.0
			var p := Vector3(c.x, spring, c.z) + d * (rad * cos(tt) + 0.06) + Vector3.UP * (dome_h * sin(tt) + 0.04)
			m.beam("rib", last, p, 0.13, 0.13)
			last = p
	m.cyl("rib", Vector3(c.x, spring, c.z), rad + 0.12, 0.16, 40)      # the silver rim
	_halo(Vector3(c.x, top + 0.2, c.z), glow, 3.0, 0.15, 1.0, 0.3, "crown")
	_halo(Vector3(c.x, spring + dome_h * 0.4, c.z), glow, rad * 3.2, 0.0, 0.35, rad, "rim")

## the Owl Loft: the top of its range under a slate roof, and a lantern in the dormer on the side toward you
func _loft(m: Shapes, lm: Dictionary, glow: Color) -> void:
	var b: Array = lm.rect
	var e := float(lm.top) - at.y      # the eaves
	var ctr := Vector3((b[0] + b[2]) / 2.0 - at.x, 0.0, (b[1] + b[3]) / 2.0 - at.z)
	var d := _toward(lm.c)
	var across_x := absf(d.x) > absf(d.z)      # the ridge runs across your view so one slope faces you
	var half_a: float = (b[2] - b[0]) / 2.0 if not across_x else (b[3] - b[1]) / 2.0      # along the ridge
	var half_b: float = (b[3] - b[1]) / 2.0 if not across_x else (b[2] - b[0]) / 2.0      # across it
	var face := Vector3(signf(d.x), 0, 0) if across_x else Vector3(0, 0, -1.0 if d.z < 0.0 else 1.0)
	var along := Vector3(0, 0, 1) if across_x else Vector3(1, 0, 0)
	var body_h := e - (BASE - at.y)
	m.box("stone", ctr + Vector3.UP * ((BASE - at.y) + body_h / 2.0), Vector3(b[2] - b[0], body_h, b[3] - b[1]))
	var ridge := e + 2.3
	_gable(m, ctr, along, face, half_a + 0.3, half_b + 0.35, e, ridge)
	# the dormer: a little gabled box out of the near slope, its window lit
	var k := (ridge - e) / (half_b + 0.35)
	var front := ctr + face * (half_b - 0.25)
	var dh := 1.3
	var depth := (dh + 0.2) / k + 0.3
	m.box("stone", front - face * depth / 2.0 + Vector3.UP * (e + dh / 2.0), _abs(along * 1.4 + face * depth + Vector3.UP * dh))
	_gable(m, front - face * depth / 2.0, face, along, depth / 2.0, 0.85, e + dh, e + dh + 0.7)
	var w := front + face * 0.02 + Vector3.UP * (e + 0.62)
	m.quad("glow", w - along * 0.38 - Vector3.UP * 0.42, w + along * 0.38 - Vector3.UP * 0.42, w + along * 0.38 + Vector3.UP * 0.42, w - along * 0.38 + Vector3.UP * 0.42, face)
	_halo(w + face * 0.3, glow, 2.6, 0.05, 1.1, 0.2, "lantern")

## the Gull Turret: a round turret with a cone roof and one lit window toward you
func _turret(m: Shapes, lm: Dictionary, glow: Color) -> void:
	var b: Array = lm.rect
	var r := minf(b[2] - b[0], b[3] - b[1]) / 2.0
	var c := Vector3((b[0] + b[2]) / 2.0 - at.x, BASE - at.y, (b[1] + b[3]) / 2.0 - at.z)
	var e := float(lm.top) - at.y
	m.cyl("stone", c, r, e - c.y, 28)
	m.cyl("stone", Vector3(c.x, e - 0.5, c.z), r + 0.25, 0.5, 28)
	m.cone("slate", Vector3(c.x, e, c.z), r + 0.45, 3.6, 28)
	var d := _toward(lm.c)
	var t := Vector3(-d.z, 0.0, d.x)
	var wy := float(lm.floor) - at.y + 1.7
	var p := Vector3(c.x, wy, c.z) + d * (r + 0.05)
	m.quad("glow", p - t * 0.36 - Vector3.UP * 0.6, p + t * 0.36 - Vector3.UP * 0.6, p + t * 0.36 + Vector3.UP * 0.6, p - t * 0.36 + Vector3.UP * 0.6, d)
	_halo(p + d * 0.3, glow, 2.4, 0.05, 1.0, 0.2, "window")

## the Greenhouse: on its stone range, walls and a pitched roof of glass that glows green from inside
func _greenhouse(m: Shapes, lm: Dictionary, glow: Color) -> void:
	var b: Array = lm.rect
	var fl := float(lm.floor) - at.y
	var top := float(lm.top) - at.y
	var ctr := Vector3((b[0] + b[2]) / 2.0 - at.x, 0.0, (b[1] + b[3]) / 2.0 - at.z)
	var wx: float = b[2] - b[0]
	var wz: float = b[3] - b[1]
	var lo := BASE - at.y
	m.box("stone", ctr + Vector3.UP * (lo + fl) / 2.0, Vector3(wx, fl - lo, wz))
	var eave := fl + (top - fl) * 0.6
	var g := Vector3(wx - 0.5, eave - fl, wz - 0.5)
	m.box("glass", ctr + Vector3.UP * (fl + g.y / 2.0), g)
	var along_x := wx >= wz
	var along := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var across := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var ha := (g.x if along_x else g.z) / 2.0
	var hb := (g.z if along_x else g.x) / 2.0
	_gable(m, ctr, along, across, ha, hb, eave, top, "glass")
	for i in 7:      # iron glazing bars over the glass
		var s := -ha + 2.0 * ha * i / 6.0
		for side in [-1.0, 1.0]:
			var foot: Vector3 = ctr + along * s + across * side * (hb + 0.04)
			m.beam("iron", foot + Vector3.UP * fl, foot + Vector3.UP * eave, 0.12, 0.12)
			m.beam("iron", foot + Vector3.UP * eave, ctr + along * s + Vector3.UP * (top + 0.05), 0.12, 0.12)
	_halo(ctr + Vector3.UP * (fl + eave) / 2.0, glow, maxf(wx, wz) * 1.3, 0.0, 0.45, 0.0, "glass")

## a dome of `bands` rings from its spring, `r` across and `h` high
func _dome(m: Shapes, key: String, c: Vector3, r: float, h: float, bands: int, seg: int) -> void:
	for i in bands:
		var a0 := PI / 2.0 * i / bands
		var a1 := PI / 2.0 * (i + 1) / bands
		var r1 := r * cos(a1) if i < bands - 1 else 0.0
		m.cyl(key, c + Vector3.UP * h * sin(a0), r * cos(a0), h * (sin(a1) - sin(a0)), seg, r1, false)

## a pitched roof over a centre: the ridge along `along`, the slopes falling toward +/-`across`
func _gable(m: Shapes, c: Vector3, along: Vector3, across: Vector3, half_a: float, half_b: float, eave: float, ridge: float, key := "slate") -> void:
	var up := Vector3.UP
	var rise := ridge - eave
	for s in [-1.0, 1.0]:
		var n: Vector3 = (across * s * rise + up * half_b).normalized()
		var e0: Vector3 = c + up * eave + across * s * half_b
		var r0: Vector3 = c + up * ridge
		m.quad(key, e0 - along * half_a, e0 + along * half_a, r0 + along * half_a, r0 - along * half_a, n)
	var end_key := "stone" if key == "slate" else key
	for s in [-1.0, 1.0]:
		var o: Vector3 = c + along * s * half_a
		m.tri(end_key, o + up * eave - across * half_b, o + up * eave + across * half_b, o + up * ridge, along * s)

static func _abs(v: Vector3) -> Vector3:
	return Vector3(absf(v.x), absf(v.y), absf(v.z))

## a soft round glow that always faces you, drawn a little toward you so it is never cut by its own walls
func _halo(p: Vector3, col: Color, across: float, day_e: float, night_e: float, pull: float, what: String) -> void:
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(across, across)
	q.mesh = quad
	q.name = "Halo_" + what
	q.position = p
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	q.extra_cull_margin = across + pull
	q.set_meta("sight_skip", true)
	var s := ShaderMaterial.new()
	s.shader = _shader("halo")
	s.render_priority = 2      # glows last, over cloud and glass
	s.set_shader_parameter("col", col)
	s.set_shader_parameter("day_e", day_e)
	s.set_shader_parameter("night_e", night_e)
	s.set_shader_parameter("pull", pull)
	q.material_override = s
	mats.append(s)
	(_into if _into != null else self).add_child(q)

## a soft cloud facing you (the tower's mist): `off` from the axis point `p`, but always drawn `front` metres before the
## axis on your side, so none is ever behind the body to show over its fading top
func _puff(p: Vector3, off: Vector3, across: float, front: float, glow: Color, lm: Dictionary) -> void:
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(across, across * 1.05)      # stood upright and seen from below: taller, to look round
	q.mesh = quad
	q.name = "Puff"
	q.position = p + off
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	q.extra_cull_margin = across + front + off.length()
	q.set_meta("sight_skip", true)
	var s := ShaderMaterial.new()
	s.shader = _shader("puff")
	s.render_priority = 1      # over the tower's fading top, whatever their distances
	s.set_shader_parameter("warm", glow)
	s.set_shader_parameter("front", front)
	s.set_shader_parameter("to_axis", -off)
	s.set_shader_parameter("glow_y", Vector2(float(lm.get("mist", 26.0)) - at.y, float(lm.top) - at.y))
	q.material_override = s
	mats.append(s)
	(_into if _into != null else self).add_child(q)

## one material per kind of surface (a landmark's own glow colour on its glowing parts)
func _mat(key: String, own: Dictionary, glow: Color) -> Material:
	if own.has(key):
		return own[key]
	var s := ShaderMaterial.new()
	match key:
		"stone", "pale", "lead", "slate", "iron", "fade":
			s.shader = _shader("stone_fade" if key == "fade" else "stone")
			if key == "fade":
				s.render_priority = -1      # under the cloud: drawn over it, its top would show as a hard arch
			var tint := {"stone": Color("#a69884"), "fade": Color("#a69884"), "pale": Color("#cfcbdc"), "lead": Color("#8f97a0"), "slate": Color("#7d7f8c"), "iron": Color("#4c5a4e")}
			s.set_shader_parameter("stone", tint[key])
		"glow":
			s.shader = _shader("glow")
			s.set_shader_parameter("col", glow)
			s.set_shader_parameter("day_col", Color("#2e2a27"))      # by day a dark slot in the stone
		"window":      # the range under the Moonwell: lamplit rooms, dark glass by day
			s.shader = _shader("glow")
			s.set_shader_parameter("col", Color(1.0, 0.74, 0.45))
			s.set_shader_parameter("day_col", Color("#2a3240"))      # dark glass by day, like the courts' own
			s.set_shader_parameter("night_e", 1.6)
		"rib":
			s.shader = _shader("glow")
			s.set_shader_parameter("col", glow.lerp(Color(1, 1, 1), 0.3))
			s.set_shader_parameter("day_e", 0.85)
			s.set_shader_parameter("night_e", 1.6)
		"glass":
			s.shader = _shader("glass")
			s.set_shader_parameter("body", glow.darkened(0.35))
			s.set_shader_parameter("rim", glow.lightened(0.3))
			s.set_shader_parameter("a0", 0.55 if glow.g > glow.b * 1.3 else 0.22)
	own[key] = s
	mats.append(s)
	return s

# --- following the room's sky ---

func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 0.25
		_follow_sky(clampf(0.25 * 1.5, 0.0, 1.0))

## read the sky wing.gd painted for this mood and weather, and ease the stone and the glows toward it
func _follow_sky(rate: float) -> void:
	if room == null:
		return
	var sky: ShaderMaterial = room.get("sky_mat")
	if sky == null:
		return
	var hor = sky.get_shader_parameter("uHor")
	var top = sky.get_shader_parameter("uTop")
	if not hor is Vector3 or not top is Vector3:
		return
	var sun_dir = sky.get_shader_parameter("uSunDir")
	var sun_col = sky.get_shader_parameter("uSunCol")
	var lit = sky.get_shader_parameter("uCloudLit")
	var mist_amt = sky.get_shader_parameter("uMist")
	var bright: float = maxf(hor.x, maxf(hor.y, hor.z))
	var want := 1.0 - smoothstep(0.32, 0.55, bright)      # the moon's horizon is 0.3 at most, a storm's day 0.6
	night = want if night < 0.0 or rate >= 1.0 else lerpf(night, want, rate)
	var h := Color(hor.x, hor.y, hor.z)
	var cloud: Color = Color(lit.x, lit.y, lit.z) if lit is Vector3 else h
	var mist_col := h.lerp(cloud.clamp(), 0.45).lerp(Color(0.16, 0.18, 0.26), night * 0.6)
	for s in mats:
		s.set_shader_parameter("night", night)
		s.set_shader_parameter("haze", h)
		s.set_shader_parameter("mist_col", mist_col)
		s.set_shader_parameter("fogged", clampf(float(mist_amt) if mist_amt != null else 0.0, 0.0, 1.0))
		if sun_dir is Vector3:
			s.set_shader_parameter("sun_dir", sun_dir)
		if sun_col is Vector3:
			s.set_shader_parameter("sun_col", Color(sun_col.x, sun_col.y, sun_col.z))

# --- the look: era styles and shaders ---

## the glow colour of the room a landmark is, from its era style (data/styles.json "rooms" -> style -> accent) when
## there is one. The one place styles come in: swap this when the style helper lands.
static func _style_glow(room_id: String, fallback: Color) -> Color:
	if not FileAccess.file_exists(STYLES):
		return fallback
	var all = JSON.parse_string(FileAccess.get_file_as_string(STYLES))
	if not all is Dictionary:
		return fallback
	var slug = all.get("rooms", {}).get(room_id, null)
	var style = all.get(str(slug), null) if slug != null else null
	if not style is Dictionary:
		return fallback
	var a = style.get("accent", null)
	if a is Dictionary:
		a = a.get("rgb", a.get("color", null))
	if a is String and a.begins_with("#"):
		return Color(a)
	if a is Array and a.size() >= 3:
		var k := 255.0 if maxf(float(a[0]), maxf(float(a[1]), float(a[2]))) > 1.0 else 1.0
		return Color(float(a[0]) / k, float(a[1]) / k, float(a[2]) / k)      # (alpha stays 1)
	return fallback

static var _shaders := {}

static func _shader(kind: String) -> Shader:
	if _shaders.has(kind):
		return _shaders[kind]
	var s := Shader.new()
	if kind == "stone_fade":      # the same stone, thinning to nothing as it climbs into the cloud
		s.code = SHADERS.stone.replace("render_mode unshaded, cull_back, shadows_disabled;", "render_mode unshaded, cull_back, shadows_disabled, blend_mix, depth_draw_never;") \
			.replace("	ALBEDO = mix(c, mist_col,", "	ALPHA = (1.0 - smoothstep(melt.x, melt.y, ly)) * smoothstep(0.0, 0.45, abs(dot(NORMAL, VIEW)));\n	ALBEDO = mix(c, mist_col,")
	else:
		s.code = SHADERS[kind]
	_shaders[kind] = s
	return s

const HEAD := """shader_type spatial;
uniform float night = 0.0;
uniform vec3 haze : source_color = vec3(0.8, 0.7, 0.6);
uniform vec3 mist_col : source_color = vec3(0.8, 0.75, 0.7);
uniform float fogged = 0.0;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_col : source_color = vec3(1.0);
"""
const SHADERS := {
	# stone far off: a little sun on the lit side, hazed toward the horizon by distance and weather; dark at night
	"stone": HEAD + """render_mode unshaded, cull_back, shadows_disabled;
uniform vec3 stone : source_color = vec3(0.77, 0.73, 0.66);
uniform vec2 melt = vec2(1000.0, 1001.0);      // room metres up where it is lost in the cloud
varying vec3 wn;
varying vec3 wp;
varying float ly;
void vertex() { wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; ly = VERTEX.y; }
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float sun = max(dot(wn, normalize(sun_dir + vec3(0.0, 0.001, 0.0))), 0.0);
	// sky from above, the sun on its side, a little weathering, darker low down where roofs crowd it
	float sky = 0.58 + 0.12 * wn.y + 0.06 * wn.x - 0.04 * wn.z;
	float wear = 0.92 + 0.14 * vn(wp * vec3(0.7, 1.6, 0.7)) - 0.05 * vn(wp * 0.15);
	// ashlar: courses and staggered joints, faint, so a far wall reads as built stone and not a plain box
	float row = floor(wp.y / 0.62);
	float run = (abs(wn.x) > abs(wn.z) ? wp.z : wp.x) + mod(row, 2.0) * 0.6;
	float joint = max(1.0 - smoothstep(0.0, 0.07, fract(wp.y / 0.62) * 0.62), 1.0 - smoothstep(0.0, 0.06, fract(run / 1.2) * 1.2));
	wear *= 1.0 - 0.1 * joint * (1.0 - abs(wn.y));
	float low = mix(0.78, 1.0, smoothstep(0.0, 14.0, wp.y));
	vec3 day = stone * (sky * 0.9 + 0.3 * sun * mix(vec3(1.0), sun_col, 0.5)) * wear * low;
	vec3 dark = mix(haze, vec3(0.02, 0.025, 0.045), 0.6) * (0.85 + 0.25 * max(wn.y, 0.0)) * wear;
	vec3 c = mix(day, dark, night);
	float far = length(wp - CAMERA_POSITION_WORLD);
	c = mix(c, haze, clamp(0.05 + far * 0.0025 + fogged * 0.35, 0.0, 0.7) * (1.0 - night * 0.7));
	ALBEDO = mix(c, mist_col, smoothstep(melt.x, melt.y, ly) * 0.9);
}
""",
	# a lit window or slot: dim by day, bright at night (the room's bloom does the rest)
	"glow": HEAD + """render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.8, 0.5);
uniform float day_e = 0.55;
uniform float night_e = 3.2;
uniform vec4 day_col : source_color = vec4(0.0);      // when its alpha is set: how it looks unlit by day instead
void fragment() { ALBEDO = mix(mix(col * day_e, day_col.rgb, day_col.a), col * night_e, night); }
""",
	# glass seen from far: thin in the middle, bright at the rim
	"glass": HEAD + """render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 body : source_color = vec3(0.5, 0.55, 0.7);
uniform vec3 rim : source_color = vec3(0.9, 0.92, 1.0);
uniform float a0 = 0.25;
void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 c = mix(mix(body, haze, 0.35 * (1.0 - night)), rim * mix(1.0, 1.8, night), f);
	ALBEDO = c * mix(0.95, 1.5, night);
	ALPHA = clamp(mix(a0, 0.9, f), 0.0, 1.0);
}
""",
	# a puff of the cloud round the tower's top: soft-edged, slowly turning over, warm from the Crown above at night
	"puff": HEAD + """render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 warm : source_color = vec3(1.0, 0.7, 0.4);
uniform vec2 glow_y = vec2(26.0, 36.0);
uniform float front = 0.0;
uniform vec3 to_axis = vec3(0.0);
varying float wy;
varying float seed;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	seed = fract(c.x * 0.37 + c.y * 0.71 + c.z * 0.13) * 40.0;
	// stood upright `front` metres out from the axis on your side, so all of it is always before the round body
	vec3 axis = c + (MODEL_MATRIX * vec4(to_axis, 0.0)).xyz;
	vec3 v = CAMERA_POSITION_WORLD - axis;
	v.y = 0.0;
	v = normalize(v);
	vec3 side = vec3(-v.z, 0.0, v.x);
	c = axis + side * dot(c - axis, side) + v * front + vec3(0.0, c.y - axis.y, 0.0);
	vec3 w = c + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	wy = w.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	vec2 uv = UV - 0.5;
	vec2 q = uv * 3.2 + vec2(seed, seed * 0.6) + vec2(TIME * 0.012, -TIME * 0.008);
	float n = vn(q) * 0.55 + vn(q * 2.2 + 3.7) * 0.3 + vn(q * 5.1 - 1.3) * 0.15;
	float d = length(uv * vec2(1.0, 1.15)) * 2.0;
	float a = smoothstep(1.0, 0.35, d + (n - 0.5) * 0.7);
	float lit = smoothstep(glow_y.x, glow_y.y, wy);
	ALBEDO = mist_col * (0.88 + 0.24 * n) + warm * lit * mix(0.1, 0.5, night);
	ALPHA = clamp(a * (0.55 + 0.45 * n), 0.0, 1.0);
}
""",
	# a soft round glow turned to face you, pulled toward you so its own walls never cut it
	"halo": HEAD + """render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.75, 0.45);
uniform float day_e = 0.2;
uniform float night_e = 1.2;
uniform float pull = 0.0;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	c += normalize(CAMERA_POSITION_WORLD - c) * pull;
	vec3 w = c + INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = col * mix(day_e, night_e, night);
	ALPHA = a;
}
""",
}
