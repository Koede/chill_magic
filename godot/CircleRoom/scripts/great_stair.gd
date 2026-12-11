extends Node3D
## The Great Stair (Linear FWI-319, milestone 1): one tall round shaft beyond the Entrance Hall's west wall, a wide spiral stair
## round an open well from the shaft's floor (-1.6 m, the Round Door) to the Crown (36 m), every landing a place of its own and
## the rooms of the upper floors off them. Built inside the Entrance Hall's own scene, so the whole climb has no loading card:
## only the rooms off the landings are behind doors that load.
##
## Everything it builds comes from castle.json rooms["entrance-hall"].stair, made by scripts/godot/great_stair_rooms.py: the
## landings' heights and bearings, their doors (the hall's own doors, each "add": true at its landing's height), windows, things
## and rooms. Bearings are degrees clockwise from north (-z) seen from above; u is the bearing unwound along the climb.
##
## You walk it with your feet (wing_walk.gd asks this node first, as the room's "floor_hook"): a floor worked out from where you
## are and the floor you stand on now, so the spiral can pass over itself. It feels endless because only the stair near you is
## built into view; mist closes in a few metres above and below; the lanterns down the well are brighter ahead than behind.
##
## For the other threads: band_at(y), current_band(), signal band_changed; window_frames(); landing_spots(); place(name).

const Castle := preload("res://scripts/castle.gd")
const M := preload("res://scripts/great_stair_mesh.gd")
const Style := preload("res://scripts/great_stair_style.gd")
const Dress := preload("res://scripts/entrance_dress.gd")
const HallDress := preload("res://scripts/hall_dress.gd")
const Kit := preload("res://scripts/fine_kit.gd")

signal band_changed(old: int, now: int)

const UP := 0.45          # the most you climb in one move onto a floor (a step is 0.17)
const DOWN := 0.7
const SEEN := [-14.0, 16.0]   # the bands built into view, below and above your feet
const MIST_UP := [5.0, 6.2, 7.4, 8.6, 9.8, 11.0, 12.4, 14.0, 16.0]
const MIST_DOWN := [-4.5, -5.6, -6.7, -7.8, -9.0, -10.3, -11.8, -13.5]
const THICK := 0.38       # the stair's stone, tread to soffit

var room: Node3D
var me: Camera3D
var S: Dictionary
var C: Vector2
var L: Array = []
var bands: Array = []
var band := -1
var walls: Array = []      # [{y0, y1, node}]
var lamps: Array = []      # [{light, glass, chain, y, phase}]
var mists: Array = []
var ways: Array = []       # floors beyond the stair proper: [{kind, b, half, r0, r1, y, key, to}] (arches, door sills, rooms)
var things: Array = []     # [{i, id, landing}]
var mixes: Array = []      # each landing's own sound
var wind: AudioStreamPlayer
var reverb: AudioEffectReverb
var blocks: Array = []     # the furniture on the landings, kept off: [{p: Vector2, r, y}]
var t := 0.0
var travelling := false
var hall_arch := {}
var hd      # hall_dress.gd's joinery and PBR, for the lanterns, seats and the landing rooms' fittings (freed once built)

func setup(r: Node3D) -> void:
	room = r
	me = r.player
	S = Castle.room("entrance-hall").get("stair", {})
	if S.is_empty():
		return
	name = "GreatStair"
	set_meta("sight_skip", true)      # your feet are kept by the floor below, not by the walls' triangles
	room.add_child(self)
	C = Vector2(S.centre[0], S.centre[1])
	L = S.landings
	_ways()
	_hall_arch()
	hd = HallDress.new()
	hd.room = room
	hd.base_materials()
	hd.glazing_materials()
	_build()
	_passages()
	_lamps()
	_mist()
	_sound()
	_things()
	hd.free()
	hd = null
	room.set_meta("floor_hook", self)
	process_priority = 2
	if CastleTime.has_signal("hour_changed"):
		CastleTime.hour_changed.connect(_hour)
	if Slot.has(room, "--stairwalk") or Slot.has(room, "--stairshots"):
		var c: Node = load("res://scripts/great_stair_check.gd").new()
		c.stair = self
		room.add_child.call_deferred(c)

# ---------------------------------------------------------------- where things are

func pt(b: float, r: float, y: float) -> Vector3:
	return M.pt(C, b, r, y)

func polar(p: Vector2) -> Vector2:
	var d := p - C
	return Vector2(d.length(), fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0))

## the stair's floor at unwound bearing u (a landing, or the ramp of a flight kept to its treads), NAN off its ends
func floor_u(u: float) -> float:
	for l in L:
		if u >= l.u0 and u <= l.u1:
			return l.y
		if l.has("flight"):
			var f: Dictionary = l.flight
			if u > f.u0 and u < f.u1:
				var k = (u - f.u0) / (f.u1 - f.u0)
				return clampf(f.y0 + f.rise * (k * f.steps + 0.5), f.y0, f.y1)
	return NAN

func _u_range() -> Vector2:
	return Vector2(L[0].u0, L[-1].u1)

## every floor there is at p, at any height
func floors(p: Vector2) -> Array:
	var out := []
	var q := polar(p)
	var r := q.x
	var b := q.y
	var walk: Array = S.walk
	if r >= walk[0] and r <= walk[1]:
		var lo := _u_range()
		var k := int(floor((lo.x - b) / 360.0))
		while b + 360.0 * k <= lo.y:
			var y := floor_u(b + 360.0 * k)
			if not is_nan(y):
				out.append(y)
			k += 1
	if r < walk[1] and _floor_free(b, r):
		out.append(float(S.bottom))
	if r >= walk[1] - 0.05 and r <= float(S.crown_r) - 0.4:      # the Crown's balcony goes all the way round, out past the wall
		out.append(float(S.top))
	for w in ways:
		if _in_way(w, p):
			out.append(w.y)
	return out

## the shaft's own floor is somewhere to stand where the stair is high enough over it (and all over the well)
func _floor_free(b: float, r: float) -> bool:
	if r < float(S.r_well) + 0.15:
		return true
	var lo := _u_range()
	var k := int(floor((lo.x - b) / 360.0))
	var least := INF
	while b + 360.0 * k <= lo.y:
		var y := floor_u(b + 360.0 * k)
		if not is_nan(y) and y > float(S.bottom) + 0.01:
			least = minf(least, y)
		k += 1
	return least >= float(S.bottom) + 2.3

func _in_way(w: Dictionary, p: Vector2) -> bool:
	if w.kind == "rect":
		return p.x >= w.x0 and p.x <= w.x1 and p.y >= w.z0 and p.y <= w.z1
	var d := Vector3(p.x - C.x, 0, p.y - C.y)
	var rr := d.dot(M.out_dir(w.b))
	var s := d.dot(M.along(w.b))
	return absf(s) <= w.half and rr >= w.r0 and rr <= w.r1

func _blocked(p: Vector2, y: float) -> bool:
	for k in blocks:
		if absf(float(k.y) - y) < 0.3 and p.distance_to(k.p) < float(k.r):
			return true
	return false

func _mine(p: Vector2) -> bool:
	if p.x < -0.02:
		return true
	return not hall_arch.is_empty() and _in_way(hall_arch, p)

## the floor you would be on at p, coming from height `near`: NAN if there is none within a step
func pick(p: Vector2, near: float) -> float:
	var best := NAN
	for y in floors(p):
		if y - near > UP or near - y > DOWN:
			continue
		if _blocked(p, y):
			continue
		if is_nan(best) or absf(y - near) < absf(best - near):
			best = y
	return best

# the floor hook (wing_walk.gd)
func open(x: float, z: float, lv: int) -> int:
	var p := Vector2(x, z)
	if not _mine(p):
		return -1
	if lv != 0:
		return 0
	return 0 if is_nan(pick(p, me.floor_y)) else 1

func floor_at(p: Vector2, lv: int) -> float:
	if lv != 0 or not _mine(p):
		return NAN
	return pick(p, me.floor_y)

# ---------------------------------------------------------------- the bands

func band_at(y: float) -> int:
	for i in range(L.size() - 1, -1, -1):
		if y >= float(L[i].y) - 0.05:
			return i
	return 0

func current_band() -> Dictionary:
	return bands[band] if band >= 0 else {}

func _band(i: int) -> Dictionary:
	var l: Dictionary = L[i]
	var top: float = L[i + 1].y if i + 1 < L.size() else float(S.top) + 3.0
	var root := Node3D.new()
	root.name = "band %s" % l.id
	add_child(root)
	return {"id": l.id, "name": l.name, "style": l.style, "y0": float(l.y), "y1": top, "u0": float(l.u0),
		"u1": float(L[i + 1].u0) if i + 1 < L.size() else float(l.u1), "landing_arc": l.arc, "centre": C, "r_well": float(S.r_well),
		"r_stair_out": float(S.r_wall), "wall_r_in": float(S.r_wall), "wall_r_out": float(S.r_wall) + float(S.wall_t),
		"doors": l.get("doors", []), "windows": [l.window] if l.has("window") else [], "root": root, "parts": {}}

func _build() -> void:
	var c := C
	var rw: float = S.r_well
	var ro: float = S.r_wall
	for i in L.size():
		var l: Dictionary = L[i]
		var bd := _band(i)
		bands.append(bd)
		var floor_st := M.begin()
		var tread_st := M.begin()
		var rail_st := M.begin()
		if i == 0:      # the shaft's floor: one round of the founding stones, the Round Door's landing on it
			M.sector(floor_st, c, 0.0, ro + 0.05, 0.0, 360.0, float(S.bottom), float(S.bottom) - 0.4, false)
		elif l.get("crown", false):      # the Crown: its ring over the stair, open where the last flight comes up through it, and the balcony all round
			M.sector(floor_st, c, rw, ro, float(l.u0), float(l.u1), float(l.y), float(l.y) - THICK)
			M.sector(floor_st, c, ro, float(S.crown_r), 0.0, 360.0, float(l.y), float(l.y) - 0.5, false)
		else:
			M.sector(floor_st, c, rw, ro, float(l.u0), float(l.u1), float(l.y), float(l.y) - THICK)
		if l.has("flight"):
			var f: Dictionary = l.flight
			var n: int = f.steps
			for k in n:
				var a0 := lerpf(f.u0, f.u1, float(k) / n)
				var a1 := lerpf(f.u0, f.u1, float(k + 1) / n)
				var top: float = f.y0 + f.rise * (k + 1)
				var s0 := maxf(float(S.bottom), lerpf(f.y0, f.y1, float(k) / n) - THICK)
				var s1 := maxf(float(S.bottom), lerpf(f.y0, f.y1, float(k + 1) / n) - THICK)
				M.step(tread_st, c, rw, ro, a0, a1, top, s0, s1)
				# a baluster to each step, at the well
				var mid := (a0 + a1) * 0.5
				M.post(rail_st, pt(mid, rw + 0.1, top), pt(mid, rw + 0.1, top + 0.92), 0.045)
		# the handrail along the well, over this band's landing and flight
		if i > 0 and not l.get("crown", false):
			var to_u: float = L[i + 1].u0 if i + 1 < L.size() else float(l.u1)
			var pts := PackedVector3Array()
			var u: float = l.u0 - (0.0 if L[i - 1].has("flight") else 0.0)
			while u <= to_u + 0.01:
				var y := floor_u(u)
				if not is_nan(y):
					pts.append(pt(u, rw + 0.1, y + 0.95))
				u += 2.5
			if pts.size() > 1:
				var hr := Castle.part(bd.root, Castle.tube(pts, 0.035, 8), Style.mat(bd, "rail"))
				bd.parts["rail"] = hr
			# landing balusters
			var a: float = l.u0
			while a < float(l.u1):
				M.post(rail_st, pt(a, rw + 0.1, float(l.y)), pt(a, rw + 0.1, float(l.y) + 0.92), 0.045)
				a += rad_to_deg(0.3 / (rw + 0.1))
		elif l.get("crown", false):      # round the well at the top, and round the hole the stair comes up through, and the parapet
			for ring in [[rw + 0.1, 0.0, 360.0], [ro + float(S.crown_r) - ro - 0.15, 0.0, 360.0]]:
				var pts := PackedVector3Array()
				var a: float = ring[1]
				while a <= ring[2] + 0.01:
					pts.append(pt(a, ring[0], float(l.y) + 1.0))
					a += 3.0
				bd.parts["rail"] = Castle.part(bd.root, Castle.tube(pts, 0.04, 8), Style.mat(bd, "rail"))
				var b := ring[1] as float
				while b < ring[2]:
					M.post(rail_st, pt(b, ring[0], float(l.y)), pt(b, ring[0], float(l.y) + 1.0), 0.05)
					b += rad_to_deg(0.32 / ring[0])
			# the hole's edge: a rail across its two ends
			for u in [float(l.u1), float(l.u0) + 360.0]:
				M.post(rail_st, pt(u, rw + 0.1, float(l.y)), pt(u, rw + 0.1, float(l.y) + 1.0), 0.06)
			var edge := PackedVector3Array([pt(float(l.u1), rw + 0.1, float(l.y) + 1.0), pt(float(l.u1), ro - 0.05, float(l.y) + 1.0)])
			Castle.part(bd.root, Castle.tube(edge, 0.04, 8), Style.mat(bd, "rail"))
			# a low parapet wall round the balcony
			var pst := M.begin()
			M.wall(pst, c, float(S.crown_r) - 0.05, 0.3, 0.0, 360.0, float(l.y), float(l.y) + 1.0, [])
			bd.parts["ceiling"] = Castle.part(bd.root, M.done(pst), Castle.mat("stone"))
		bd.parts["floor"] = Castle.part(bd.root, M.done(floor_st), Style.mat(bd, "floor"))
		bd.parts["tread"] = Castle.part(bd.root, M.done(tread_st), Style.mat(bd, "tread"))
		bd.parts["string"] = Castle.part(bd.root, M.done(rail_st), Style.mat(bd, "rail"))
		_landing_sign(bd, l)
		_landing_room(bd, l)
	_walls()
	for bd in bands:
		Style.dress(self, bd)

func _landing_sign(bd: Dictionary, l: Dictionary) -> void:
	if l.id in ["hall"]:
		return
	var mid := (float(l.u0) + float(l.u1)) * 0.5
	if l.get("crown", false):
		mid = float(l.u0) + 30.0
	# on the wall, where you come up onto the landing and see it before the doors
	var b := float(l.u0) + minf(14.0, (float(l.u1) - float(l.u0)) * 0.2)
	var at := pt(b, float(S.r_wall) - 0.03, float(l.y) + 1.95)
	Castle.plaque(bd.root, l.name, at, -b)

## the enterable rooms of the vista landings: the bell chamber, the star gallery, the observation room
func _landing_room(bd: Dictionary, l: Dictionary) -> void:
	if not l.has("room"):
		return
	var rm: Dictionary = l.room
	var g := Node3D.new()
	g.position = pt(float(rm.b), float(S.r_wall), float(l.y))
	g.rotation.y = deg_to_rad(-float(rm.b))
	bd.root.add_child(g)
	var w: float = rm.w
	var d: float = rm.d + float(S.wall_t)
	var h := 3.4
	var stone := Castle.mat("stone")
	Castle.box(g, Vector3(-w / 2.0 - 0.3, -0.4, -d - 0.3), Vector3(w / 2.0 + 0.3, 0.0, 0.0), Style.mat(bd, "floor"))
	for s in [-1.0, 1.0]:
		Castle.box(g, Vector3(s * w / 2.0, 0.0, -d), Vector3(s * (w / 2.0 + 0.3), h, -float(S.wall_t)), stone)
	if rm.kind == "lookout":      # its far wall open on the view: a sill and two posts
		Castle.box(g, Vector3(-w / 2.0, 0.0, -d - 0.3), Vector3(w / 2.0, 0.95, -d), stone)
		for s in [-1.0, 1.0]:
			Castle.box(g, Vector3(s * w / 2.0 - 0.15, 0.95, -d - 0.3), Vector3(s * w / 2.0 + 0.15, h, -d), stone)
		Castle.box(g, Vector3(-w / 2.0, h - 0.4, -d - 0.3), Vector3(w / 2.0, h, -d), stone)
		# the telescope on its oak tripod, looking out over the sill to sea
		var foot := Vector3(0.0, 0.0, -d + 1.0)
		hd.spyglass(foot, foot + Vector3(0.0, 1.17, 0.34), foot + Vector3(0.0, 1.36, -0.62), 0.34)
	else:
		Castle.box(g, Vector3(-w / 2.0 - 0.3, 0.0, -d - 0.3), Vector3(w / 2.0 + 0.3, h, -d), stone)
	if rm.kind == "star":      # a glass roof on iron ribs, under the real sky
		# panes in iron glazing bars: T-section ribs across, a bar down the middle, a stone kerb all round
		hd.box(hd.pane_glass, Vector3(w, 0.008, d - float(S.wall_t)), Vector3(0.0, h + 0.02, -(d + float(S.wall_t)) / 2.0), 0.0)
		for k in 5:
			var z := lerpf(-float(S.wall_t), -d, k / 4.0)
			hd.box(hd.iron, Vector3(w, 0.012, 0.07), Vector3(0.0, h + 0.03, z), 0.003)
			hd.box(hd.iron, Vector3(w, 0.07, 0.014), Vector3(0.0, h - 0.01, z), 0.002)
		hd.box(hd.iron, Vector3(0.05, 0.05, d - float(S.wall_t)), Vector3(0.0, h - 0.005, -(d + float(S.wall_t)) / 2.0), 0.003)
		for s2 in [-1.0, 1.0]:
			hd.box(hd.stone, Vector3(0.22, 0.14, d - float(S.wall_t) + 0.3), Vector3(s2 * (w / 2.0 + 0.02), h - 0.04, -(d + float(S.wall_t)) / 2.0 - 0.15), 0.012)
		for s in [-1.0, 1.0]:      # the brass names of the stars along the walls
			for k in 4:
				var at := Vector3(s * (w / 2.0 - 0.01), 1.9, -float(S.wall_t) - 0.6 - k * 0.9)
				Castle.plaque(g, ["Wren's Lantern", "The Kettle", "The Quiet Swan", "The Long Road", "The Lamplighter", "The Two Sisters", "The Moon's Door", "The Little Harp"][k + (4 if s > 0 else 0)], at, -90.0 * s)
	else:
		# boarded ceiling on oak joists, a wall plate along each side
		hd.box(hd.boards, Vector3(w + 0.6, 0.04, d - float(S.wall_t) + 0.3), Vector3(0.0, h - 0.02, -(d + float(S.wall_t)) / 2.0 - 0.15), 0.0)
		var nj := maxi(2, int((d - float(S.wall_t)) / 0.6))
		for k in nj + 1:
			var z := lerpf(-float(S.wall_t) - 0.12, -d + 0.12, float(k) / nj)
			hd.box(hd.oak_beam, Vector3(w, 0.18, 0.13), Vector3(0.0, h - 0.13, z), 0.008)
		for s2 in [-1.0, 1.0]:
			hd.box(hd.oak_beam, Vector3(0.14, 0.16, d - float(S.wall_t)), Vector3(s2 * (w / 2.0 - 0.07), h - 0.12, -(d + float(S.wall_t)) / 2.0), 0.008)
	if rm.kind == "bell":      # the great bell, hung from a beam
		_bell(g, w, h, -d * 0.55)
	# a lantern inside, hung from the ceiling (the glass roof's middle bar in the star gallery), and its light at the candle
	var lx := 0.0 if rm.kind != "bell" else w / 2.0 - 0.45
	var lz := -d * 0.5 if rm.kind != "bell" else -float(S.wall_t) - 0.45
	hd.root = g
	hd.glass = null
	hd.lantern(lx, lz, h - 0.55, h - (0.03 if rm.kind == "star" else 0.04), rm.kind != "star")
	hd.flush()
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 0.8
	lamp.omni_range = maxf(w, d) + 1.5
	lamp.position = Vector3(lx, h - 0.75, lz)
	g.add_child(lamp)
	ways.append({"kind": "room", "b": float(rm.b), "half": w / 2.0 - 0.3, "r0": float(S.walk[1]) - 0.1, "r1": float(S.r_wall) + d - 0.35, "y": float(l.y)})

## the great bell of the Bell Landing: cast bronze (a hollow shell, its sound bow thick at the lip), its crown's canons
## through an oak headstock bolted under a beam wall to wall, iron straps, the clapper inside and its rope down to hand
func _bell(g: Node3D, w: float, h: float, zc: float) -> void:
	var bronze: StandardMaterial3D = Kit.pbr("brass_aged", Color("8f6a44"), 0.4, 0.7, 0.8, 0.42).duplicate()
	bronze.cull_mode = BaseMaterial3D.CULL_DISABLED
	var top := h - 0.62      # the bell's crown
	var tall := 1.3
	var o := Vector3(0.0, top - tall, zc)
	# outside from the crown down to the lip, then inside back up
	hd.turned(bronze, PackedVector2Array([Vector2(0.0, 1.3), Vector2(0.17, 1.295), Vector2(0.29, 1.255), Vector2(0.35, 1.16), Vector2(0.385, 1.0),
		Vector2(0.43, 0.74), Vector2(0.5, 0.47), Vector2(0.6, 0.24), Vector2(0.68, 0.1), Vector2(0.725, 0.03), Vector2(0.73, 0.0),
		Vector2(0.67, 0.0), Vector2(0.63, 0.07), Vector2(0.55, 0.26), Vector2(0.45, 0.5), Vector2(0.38, 0.76), Vector2(0.335, 1.0),
		Vector2(0.3, 1.14), Vector2(0.2, 1.215), Vector2(0.0, 1.225)]), o, 40)
	# two raised lines round the waist and the sound bow, as the founder's pattern left them
	for e in [[0.4, 0.88], [0.62, 0.21]]:
		hd.ring(bronze, o + Vector3(0, e[1], 0), e[0] + 0.004, 0.008, Basis.IDENTITY, 40)
	# the canons: loops cast on the crown, through the headstock
	for k in 4:
		hd.ring(bronze, o + Vector3(0, tall + 0.07, 0), 0.07, 0.022, Basis(Vector3.UP, PI / 4.0 * k) * Basis(Vector3(1, 0, 0), PI / 2.0), 16)
	# the headstock, the beam across the room it hangs from, iron straps over the headstock
	var beam_y := h - 0.25
	hd.box(hd.oak_beam, Vector3(w + 0.1, 0.28, 0.26), Vector3(0.0, beam_y, zc), 0.012)
	hd.box(hd.oak_beam, Vector3(0.95, 0.2, 0.3), Vector3(0.0, top + 0.12, zc), 0.012)
	for sx in [-0.28, 0.28]:
		hd.box(hd.iron, Vector3(0.05, beam_y - top + 0.14, 0.32), Vector3(sx, (beam_y + top + 0.02) / 2.0, zc), 0.004)
		for sz in [-1.0, 1.0]:
			hd.turned(hd.iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.018, 0.012), Vector2(0.0, 0.014)]), Vector3(sx, top + 0.12, zc + sz * 0.161), 8, Basis(Vector3(1, 0, 0), sz * PI / 2.0))
	# the clapper: its iron shank from the crown staple, a ball at the sound bow, a flight below it
	var staple := o + Vector3(0, tall - 0.1, 0)
	hd.ring(hd.iron, staple, 0.03, 0.007, Basis(Vector3(1, 0, 0), PI / 2.0), 12)
	hd.rod(hd.iron, staple - Vector3(0, 0.03, 0), o + Vector3(0, 0.2, 0), 0.016, 8)
	hd.turned(hd.iron, PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.05, -0.065), Vector2(0.075, -0.02), Vector2(0.075, 0.02), Vector2(0.05, 0.065), Vector2(0.0, 0.08)]), o + Vector3(0, 0.2, 0), 14)
	hd.turned(hd.iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.02, 0.2), Vector2(0.0, 0.2)]), o + Vector3(0, -0.08, 0), 8)
	# its rope down to a woollen sally you can reach
	var rope: StandardMaterial3D = hd.undyed(hd.linen, Color("a8916c"))
	var sally: StandardMaterial3D = hd.undyed(Kit.pbr("wool_rug", Color.WHITE, 0.3, 0.8, 0.0, 1.0), Color("8c2f2f"))
	hd.rod(rope, o + Vector3(0, -0.08, 0), o + Vector3(0, -0.55, 0), 0.011, 8)
	hd.turned(sally, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.02), Vector2(0.035, 0.1), Vector2(0.035, 0.32), Vector2(0.026, 0.38), Vector2(0.0, 0.4)]), o + Vector3(0, -0.98, 0), 12)
	hd.rod(rope, o + Vector3(0, -0.98, 0), o + Vector3(0, -1.2, 0), 0.011, 8)

## the round wall, in chunks of four metres, each with its own arches and windows
func _walls() -> void:
	var holes := []
	var arch_b := 90.0 + rad_to_deg(asin((float(S.arch.z) - C.y) / float(S.r_wall)))
	holes.append({"b": arch_b, "w": float(S.arch.w), "sill": 0.0, "top": float(S.arch.top), "arch": true})      # the Entrance Hall's arch
	var hall_doors: Dictionary = Castle.room("entrance-hall").doors
	for k in hall_doors:
		var d: Dictionary = hall_doors[k]
		if d.has("landing") and d.has("build"):
			var o := {"b": float(d.bearing), "w": float(d.wide) + 0.1, "sill": float(d.build[1]), "top": float(d.build[1]) + float(d.high), "arch": true}
			holes.append(o)
	for l in L:
		var y: float = l.y
		if l.has("window"):
			var wd: Dictionary = l.window
			var u := _u_near(float(wd.deg), float(l.u0))
			var fl := floor_u(u)
			var sill := (fl if not is_nan(fl) else y) + (0.15 if wd.get("open", false) else 0.95)
			holes.append({"b": float(wd.deg), "w": float(wd.w), "sill": sill, "top": sill + float(wd.h), "arch": true, "window": l.id, "u": u})
		if l.has("room"):
			holes.append({"b": float(l.room.b), "w": float(l.room.w), "sill": y, "top": y + 3.0, "arch": true})
		if l.get("arcade", false):      # the Wind Landing: open arches on every side
			for k in 8:
				var b := fposmod(float(l.u0) + 22.5 + 45.0 * k, 360.0)
				holes.append({"b": b, "w": 1.9, "sill": y + 0.9, "top": y + 3.4, "arch": true})
	var y0: float = S.bottom
	var top: float = float(S.top) - THICK
	var st_mat := Style.mat({}, "wall")
	while y0 < top - 0.01:
		var y1 := minf(y0 + 4.0, top)
		var st := M.begin()
		M.wall(st, C, float(S.r_wall), float(S.wall_t), 0.0, 360.0, y0, y1, holes)
		var node := Castle.part(self, M.done(st), st_mat)
		node.name = "wall %.1f" % y0
		walls.append({"y0": y0, "y1": y1, "node": node})
		y0 = y1
	# glass in the windows that are not open to the air, and their frames for the vistas
	for h in holes:
		if h.has("window"):
			var l: Dictionary = L.filter(func(x): return x.id == h.window)[0]
			if l.window.get("open", false):
				continue
			var pane := Castle.plain(Color(0.78, 0.86, 0.95, 0.1), 0.05)
			pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var q := QuadMesh.new()
			q.size = Vector2(h.w, h.top - h.sill)
			var g := Castle.part(self, q, pane, pt(h.b, float(S.r_wall) + float(S.wall_t) * 0.5, (h.sill + h.top) * 0.5))
			g.rotation.y = deg_to_rad(-h.b)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.name = "window %s" % h.window
			# a stone sill to lean on
			var sg := Node3D.new()
			sg.position = pt(h.b, float(S.r_wall), h.sill)
			sg.rotation.y = deg_to_rad(-h.b)
			add_child(sg)
			Castle.box(sg, Vector3(-h.w / 2.0 - 0.1, -0.08, -0.05), Vector3(h.w / 2.0 + 0.1, 0.0, 0.14), Castle.mat("stone"))

func _u_near(b: float, u: float) -> float:
	return u + fposmod(b - u + 180.0, 360.0) - 180.0

# ---------------------------------------------------------------- the ways out: arches you walk through, doors' sills

func _ways() -> void:
	var hall_doors: Dictionary = Castle.room("entrance-hall").doors
	for k in hall_doors:
		var d: Dictionary = hall_doors[k]
		if not d.has("landing") or not d.has("build"):
			continue
		var kind: String = d.get("kind", "door")
		var reach := float(S.r_wall) + (0.45 if kind == "arch" else -0.12)
		ways.append({"kind": kind, "b": float(d.bearing), "half": float(d.wide) / 2.0 - 0.22, "r0": float(S.walk[1]) - 0.1, "r1": reach,
			"y": float(d.build[1]), "key": k, "to": d.get("to", "")})

## behind each arch to a room in another scene, a short vaulted passage with warm light at its end (the room beyond loads as you
## walk into it; the vistas work, FWI-331, opens these through later)
func _passages() -> void:
	var hall_doors: Dictionary = Castle.room("entrance-hall").doors
	for k in hall_doors:
		var d: Dictionary = hall_doors[k]
		if not d.has("landing") or d.get("kind", "door") != "arch":
			continue
		var b: float = d.bearing
		var y: float = d.build[1]
		var w: float = float(d.wide)
		var h: float = float(d.high)
		var g := Node3D.new()
		g.position = pt(b, float(S.r_wall), y)
		g.rotation.y = deg_to_rad(-b)
		g.name = "passage " + k
		add_child(g)
		var deep := float(S.wall_t) + 1.8
		var stone := Castle.mat("stone")
		Castle.box(g, Vector3(-w / 2.0 - 0.1, -0.3, -deep), Vector3(w / 2.0 + 0.1, 0.0, -0.05), stone)
		for s in [-1.0, 1.0]:
			Castle.box(g, Vector3(s * w / 2.0, 0.0, -deep), Vector3(s * (w / 2.0 + 0.3), h + 0.3, -float(S.wall_t)), stone)
		var vault := Castle.wall(w + 0.6, h + 0.6, [{"x": (w + 0.6) / 2.0, "w": w, "sill": -1.0, "top": h, "arch": true}], deep - float(S.wall_t))
		var vi := Castle.part(g, vault, stone, Vector3(-(w + 0.6) / 2.0, 0.0, -float(S.wall_t)))
		vi.name = "vault"
		var glow := Castle.plain(Color(1.0, 0.8, 0.55), 0.9, 0.9)
		var end := Castle.box(g, Vector3(-w / 2.0, 0.0, -deep - 0.05), Vector3(w / 2.0, h, -deep), glow)
		end.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.52)
		l.light_energy = 0.7
		l.omni_range = 3.2
		l.position = Vector3(0, h * 0.6, -deep + 0.4)
		g.add_child(l)

func _hall_arch() -> void:
	var a: Dictionary = S.arch
	var z0: float = float(a.z) - float(a.w) / 2.0
	var z1: float = float(a.z) + float(a.w) / 2.0
	hall_arch = {"kind": "rect", "x0": -1.3, "x1": 0.35, "z0": z0 + 0.28, "z1": z1 - 0.28, "y": 0.0}
	ways.append(hall_arch)
	# the hall's west wall (n9, x -0.6 to 0): taken down and built again with the arch in it, beside the Portrait Hall's arch and
	# the little gallery door; whatever stood against it there (the wainscot, the sconce) goes, the console table moves along
	var hidden := []
	var moved := []
	for nm in room.nodes:
		var n = room.nodes[nm]
		if not n is MeshInstance3D or n.mesh == null or not n.visible:
			continue
		var bx: AABB = n.global_transform * n.mesh.get_aabb()
		if bx.position.x > -0.75 and bx.end.x < 0.85 and bx.end.z > z0 - 0.1 and bx.position.z < z1 + 0.1 and bx.position.y < 4.6:
			var num := int(str(nm).trim_prefix("n"))
			if num >= 476 and num <= 505:
				n.global_position += Vector3(0, 0, 5.6)
				moved.append(nm)
			else:
				n.visible = false
				hidden.append(nm)
	for nm in room.lights:
		var l: Light3D = room.lights[nm]
		var p := l.global_position
		if p.x < 0.9 and p.z > z0 - 0.2 and p.z < z1 + 0.2 and p.y < 4.6:
			l.visible = false
			l.light_energy = 0.0
	for i in [13, 14]:      # the guest book and the bowl of sea glass go with the console
		var t: Dictionary = room.data.ix[i]
		if t.has("pos"):
			t.pos[2] = float(t.pos[2]) + 5.6
	for c in room.find_children("wren banner", "", true, false):      # the banner over the arch hangs higher, clear of it
		if c is Node3D and absf(c.position.z - 2.9) < 0.3:
			c.position.y += 1.1
			c.position.z = float(a.z)
	var wall := Castle.part(room, Castle.wall(11.0, 7.2, [
		{"x": 11.0 - 5.5, "w": 1.8, "sill": 0.0, "top": 3.1, "arch": true},
		{"x": 11.0 - 0.8, "w": 0.9, "sill": 3.4, "top": 5.5, "arch": false},
		{"x": 11.0 - float(a.z), "w": float(a.w), "sill": 0.0, "top": float(a.top), "arch": true}], 0.6), Dress.plaster_mat(), Vector3(0, 0, 11.0))
	wall.rotation.y = PI / 2.0
	wall.name = "west wall"
	var sur := Castle.part(room, Castle.surround(float(a.w), float(a.top), 0.2, 0.1), Castle.mat("stone"), Vector3(0, 0, float(a.z)))
	sur.rotation.y = PI / 2.0
	# where the stair was cut in beside the older Portrait Hall door: one stone pier between the two, with its plinth and capital,
	# so they read as two openings of different times leaning on one pier (worked out with the vistas thread)
	var stone := Castle.mat("stone")
	var pz0 := float(a.z) + float(a.w) / 2.0 + 0.2
	var pz1 := 4.42
	Castle.box(room, Vector3(-0.02, 0.0, pz0), Vector3(0.15, 4.5, pz1), stone)
	Castle.box(room, Vector3(-0.02, 0.0, pz0 - 0.04), Vector3(0.21, 0.32, pz1 + 0.04), stone)
	Castle.box(room, Vector3(-0.02, 4.5, pz0 - 0.05), Vector3(0.23, 4.68, pz1 + 0.05), stone)
	# the passage through the two walls, floored and lined
	Castle.box(room, Vector3(-1.3, -0.3, z0), Vector3(0.02, 0.0, z1), Castle.mat("stone"))
	Castle.plaque(room, "The Great Stair", Vector3(0.11, float(a.top) + 0.5, float(a.z)), 90.0)
	# the hall's floor runs up to the arch
	var g: Dictionary = room.data.grid
	Castle.set_floor(room, 0, true, func(p: Vector2) -> bool: return p.x < 1.0 and p.y > z0 + 0.28 and p.y < z1 - 0.28)
	Castle.set_floor(room, 0, false, func(p: Vector2) -> bool:
		return p.x < 0.79 and p.y > 6.45 and p.y < 8.55)      # the console where it stands now
	if not hidden.is_empty() and OS.is_debug_build():
		print("great stair: the west wall's pieces taken down ", hidden, ", moved ", moved.size())

# ---------------------------------------------------------------- the lanterns down the well

func _lamps() -> void:
	# iron lanterns (hall_dress.gd's, as in the East Hall and the alcoves): a candle in four panes of glass under a
	# turned hat, hung on a real chain from the flight above
	for l in L:
		if l.id == "round" or l.get("crown", false):
			continue
		var mid := (float(l.u0) + float(l.u1)) * 0.5
		for k in 2:      # one over each landing, and one halfway up its flight
			var y: float = float(l.y) + 2.3
			var b := mid
			if k == 1:
				if not l.has("flight"):
					continue
				var f: Dictionary = l.flight
				b = (float(f.u0) + float(f.u1)) * 0.5
				y = floor_u(b) + 2.6
			var at := pt(b, 1.05 + 0.35 * k, y)
			var g := Node3D.new()
			g.position = at
			g.name = "stair_lantern"
			add_child(g)
			hd.root = g
			hd.glass = null      # each lantern its own glass, so each flickers on its own
			var flame: MeshInstance3D = hd.lantern(0.0, 0.0, 0.16, 5.5, false, 0.07)
			var pane: StandardMaterial3D = hd.glass
			hd.flush()
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.72, 0.42)
			light.omni_range = 7.5
			light.omni_attenuation = 1.2
			light.shadow_enabled = false
			light.position = Vector3(0, 0.02, 0)
			g.add_child(light)
			lamps.append({"node": g, "light": light, "glass": pane, "flame": flame, "y": y, "phase": randf() * TAU, "b": b})

# ---------------------------------------------------------------- the mist that closes above and below

func _mist() -> void:
	for k in MIST_UP.size() + MIST_DOWN.size():
		var up := k < MIST_UP.size()
		var off: float = MIST_UP[k] if up else MIST_DOWN[k - MIST_UP.size()]
		var disc := CylinderMesh.new()
		disc.top_radius = float(S.r_wall) + 0.05
		disc.bottom_radius = float(S.r_wall) + 0.05
		disc.height = 0.01
		disc.radial_segments = 48
		disc.rings = 1
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var last := (k == MIST_UP.size() - 1) or (k == MIST_UP.size() + MIST_DOWN.size() - 1)
		m.albedo_color = Color(0.74, 0.77, 0.82, 0.97 if last else 0.13) if up else Color(0.15, 0.14, 0.16, 0.98 if last else 0.15)
		var i := MeshInstance3D.new()
		i.mesh = disc
		i.material_override = m
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.position = Vector3(C.x, 0, C.y)
		i.set_meta("off", off)
		add_child(i)
		mists.append(i)

# ---------------------------------------------------------------- sound: echo, wind that rises with height, each landing's own

func _sound() -> void:
	wind = AudioStreamPlayer.new()
	var ws = load(room.wing_sound("../wind_storm"))
	if ws is AudioStreamOggVorbis:
		ws = ws.duplicate()
		ws.loop = true
	wind.stream = ws
	wind.volume_db = -60.0
	add_child(wind)
	wind.play()
	reverb = AudioEffectReverb.new()
	reverb.room_size = 0.85
	reverb.damping = 0.35
	reverb.wet = 0.0
	reverb.dry = 1.0
	reverb.predelay_msec = 70.0
	AudioServer.add_bus_effect(0, reverb)
	var mix := {"kettle": ["fire/fire_small", -10.0], "greenhouse": ["rain/rain_greenhouse_glass", -14.0], "coat": ["castle/clock_tick", -18.0],
		"bell": ["castle/clock_tick", -12.0], "wind": ["../sea_surf_distant", -6.0], "lighthouse": ["../foghorn_distant", -16.0],
		"crown": ["../sea_surf_distant", -10.0], "round": ["../rain_ambient_drizzle", -22.0]}
	for l in L:
		if not mix.has(l.id):
			continue
		var path: String = room.wing_sound(mix[l.id][0])
		if not ResourceLoader.exists(path):
			continue
		var s := AudioStreamPlayer3D.new()
		var st = load(path)
		if st is AudioStreamOggVorbis:
			st = st.duplicate()
			st.loop = true
		s.stream = st
		s.volume_db = mix[l.id][1]
		s.unit_size = 3.0
		s.max_distance = 11.0
		var mid := (float(l.u0) + float(l.u1)) * 0.5
		s.position = pt(mid, 4.0, float(l.y) + 1.4)
		add_child(s)
		s.play()
		mixes.append(s)

func _exit_tree() -> void:
	if reverb != null:
		for k in AudioServer.get_bus_effect_count(0):
			if AudioServer.get_bus_effect(0, k) == reverb:
				AudioServer.remove_bus_effect(0, k)
				break

## the far bell strikes the hour
func _hour(h: int) -> void:
	var bell: Dictionary = {}
	for l in L:
		if l.id == "bell":
			bell = l
	if bell.is_empty() or not is_inside_tree():
		return
	var strikes := (h % 12) if h % 12 != 0 else 12
	var far := absf(me.position.y - float(bell.y))
	for k in strikes:
		await get_tree().create_timer(2.4).timeout
		room.sfx("../chime", 0, clampf(-4.0 - far * 0.8, -30.0, -4.0), 0.32)

func step_sound(at: Vector2) -> Array:
	return Style.step_sound(current_band(), at)

func inside(at: Vector2) -> bool:
	return _mine(at)

# ---------------------------------------------------------------- the landings' things

func _things() -> void:
	for l in L:
		for th in l.get("things", []):
			var y: float = float(l.y) + float(th.y)
			var at := pt(float(th.bearing), float(th.r), y) if float(th.r) > 0.0 else Vector3(C.x, y, C.y)
			var words: String = th.words
			var events := []
			if th.text != "":
				events.append({"t": 0.0, "type": "toast", "text": th.text})
			if th.secret != null:
				events.append({"t": 0.2, "type": "secret", "text": th.secret})
			_add_thing(words, at, events, 2.6)
			things.append({"i": room.data.ix.size() - 1, "id": th.id, "landing": l.id})
			_prop(l, th, at)
		if l.has("seat"):
			var b := float(l.seat[0])
			var seat_at := pt(b, float(S.r_wall) - 0.45, float(l.y))
			_add_thing(l.seat[1], seat_at + Vector3(0, 0.5, 0), [], 2.2, {"mode": "sit", "view": {"x": seat_at.x, "y": float(l.y) + 1.15, "z": seat_at.z}})
			var g := Node3D.new()
			g.position = seat_at
			g.rotation.y = deg_to_rad(-b)
			add_child(g)
			blocks.append({"p": Vector2(seat_at.x, seat_at.z), "r": 0.5, "y": float(l.y)})
			_seat(g, str(l.id))

## a landing's seat, at g (x along the wall, -z towards it). The Cloud has a nest of floor cushions on a wool rug; the
## others a stone bench (end cheeks with a cyma scroll, a moulded slab) with a velvet squab and cushions to lean on
func _seat(g: Node3D, id: String) -> void:
	hd.root = g
	if id == "cloud":
		var rug: StandardMaterial3D = hd.undyed(Kit.pbr("wool_rug", Color.WHITE, 0.4, 0.9, 0.0, 1.0), Color("d6cdbd"))
		hd.box(rug, Vector3(2.1, 0.014, 0.95), Vector3(0.0, 0.007, 0.0), 0.004)
		var dyes := [Color("b7a6cf"), Color("e6d6bb"), Color("a9c2cf"), Color("d9b6bd"), Color("c9c0dc")]
		var cloth := [hd.velvet, hd.linen, hd.velvet, hd.linen, hd.velvet]
		var lay := [[-0.72, 0.1, 0.62, 0.6, 0.2, 0.25, 0.0], [-0.1, 0.0, 0.66, 0.62, 0.21, -0.1, 0.0], [0.55, 0.08, 0.6, 0.58, 0.19, 0.18, 0.0],
			[-0.45, -0.28, 0.46, 0.44, 0.15, -0.3, 1.05], [0.3, -0.3, 0.44, 0.42, 0.14, 0.2, 1.1]]
		for k in lay.size():
			var c: Array = lay[k]
			var m: StandardMaterial3D = hd.undyed(cloth[k], dyes[k])
			var tilt: float = c[6]      # the two at the back leant up against the wall
			var y: float = 0.014 + (c[4] * 0.45 if tilt == 0.0 else c[3] * 0.5 * sin(tilt) + 0.02)
			var bs := Basis(Vector3.UP, c[5]) * Basis(Vector3(1, 0, 0), tilt)
			hd.add(m, hd.cushion_mesh(c[2], c[3], c[4]), Transform3D(bs, Vector3(c[0], y, c[1])))
		hd.flush()
		return
	var len_ := 1.6
	var deep := 0.46
	var open_ := id == "crown"
	# the end cheeks: a block with its front scrolled in a cyma, the slab resting on them
	for sx in [-1.0, 1.0]:
		var out := PackedVector2Array([Vector2(-deep / 2.0, 0.0), Vector2(deep / 2.0 - 0.02, 0.0), Vector2(deep / 2.0 - 0.02, 0.06)])
		for i in 9:
			var a := float(i) / 8.0
			out.append(Vector2(deep / 2.0 - 0.02 - 0.09 * (0.5 - 0.5 * cos(a * PI)), 0.06 + a * 0.28))
		out.append(Vector2(-deep / 2.0, 0.34))
		var plate: ArrayMesh = hd._plate(out, 0.16)
		hd.add(hd.stone, plate, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(sx * (len_ / 2.0 - 0.12) + 0.08, 0.0, -0.02)))
	hd.box(hd.stone, Vector3(len_ - 0.4, 0.3, 0.06), Vector3(0.0, 0.17, -deep / 2.0 + 0.02), 0.006)      # the back web between them
	hd.box(hd.stone, Vector3(len_, 0.07, deep + 0.04), Vector3(0.0, 0.375, -0.02), 0.014)      # the slab, its nosing rounded
	hd.box(hd.stone, Vector3(len_ - 0.03, 0.025, 0.03), Vector3(0.0, 0.33, deep / 2.0 - 0.01), 0.008)
	# the squab, piped, and two cushions leant against the wall behind
	var plush: StandardMaterial3D = hd.velvet
	hd.add(plush, hd.cushion_mesh(len_ - 0.12, deep - 0.04, 0.1, 0.18), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.445, -0.01)))
	for sx in [-0.42, 0.4]:
		var bs := Basis(Vector3.UP, sx * 0.25) * Basis(Vector3(1, 0, 0), 1.2 if not open_ else 1.32)
		hd.add(hd.undyed(hd.linen, Color("d9cbb0")) if sx > 0.0 else plush, hd.cushion_mesh(0.48, 0.46, 0.15), Transform3D(bs, Vector3(sx, 0.69, -0.31 if not open_ else -0.1)))
	if open_:      # out on the Crown there is no wall behind: a stone back on the cheeks to lean on, its top rounded
		hd.box(hd.stone, Vector3(len_, 0.5, 0.09), Vector3(0.0, 0.66, -deep / 2.0 + 0.005), 0.012)
		hd.box(hd.stone, Vector3(len_ + 0.04, 0.06, 0.13), Vector3(0.0, 0.93, -deep / 2.0 + 0.005), 0.025)
	hd.flush()

func _add_thing(words: String, at: Vector3, events: Array, reach: float, extra := {}) -> void:
	var step := {"dur": 0.6, "tracks": [], "lights": [], "events": events, "labels": {}, "enabled": {}, "mode": "walk", "level": 0, "label": words}
	step.merge(extra, true)
	room.data.ix.append({"label": words, "enabled": true, "kind": "point", "range": reach, "loop": 0, "cone": 0.86, "wide": false, "level": 0,
		"pos": [at.x, at.y, at.z], "steps": [step]})
	room.labels.append(words)
	room.enabled.append(true)
	room.cursor.append(0)

## a simple form for each thing on a landing, so there is something there to look at
func _prop(l: Dictionary, th: Dictionary, at: Vector3) -> void:
	var g := Node3D.new()
	g.position = Vector3(at.x, float(l.y), at.z)
	g.rotation.y = deg_to_rad(-float(th.bearing))
	add_child(g)
	var oak := Castle.mat("oak")
	var iron := Castle.mat("iron")
	var keep := {"kettle": 0.5, "dresser": 0.55, "tea": 0.45, "herbs": 0.5, "lemon": 0.4, "cloaks": 0.35, "mirror": 0.25}
	if keep.has(str(th.id)):
		var c3: Vector3 = g.position + g.basis.z * (0.15 if str(th.id) in ["dresser", "cloaks", "mirror"] else 0.0)
		blocks.append({"p": Vector2(c3.x, c3.z), "r": keep[str(th.id)], "y": float(l.y)})
	match str(th.id):
		"kettle":      # a pot-belly stove with the kettle on it
			var stove := Castle.lathe([Vector2(0, 0), Vector2(0.28, 0), Vector2(0.34, 0.3), Vector2(0.32, 0.75), Vector2(0.22, 0.85), Vector2(0, 0.86)], 18)
			Castle.part(g, stove, iron)
			Castle.rod(g, Vector3(0, 0.85, 0), Vector3(0, 2.1, 0), 0.07, iron, 10)
			Castle.rod(g, Vector3(0, 2.1, 0), Vector3(0, 2.1, -0.75), 0.07, iron, 10)      # and into the wall
			var glow := Castle.plain(Color(1.0, 0.45, 0.15), 0.5, 2.5)
			Castle.box(g, Vector3(-0.1, 0.25, 0.27), Vector3(0.1, 0.42, 0.33), glow)
			var kt := Castle.lathe([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.13, 0.08), Vector2(0.1, 0.16), Vector2(0.03, 0.2), Vector2(0, 0.21)], 14)
			Castle.part(g, kt, Castle.mat("brass"), Vector3(0.12, 0.86, 0))
			var fire := OmniLight3D.new()
			fire.light_color = Color(1.0, 0.5, 0.2)
			fire.light_energy = 0.9
			fire.omni_range = 3.0
			fire.position = Vector3(0, 0.35, 0.5)
			g.add_child(fire)
		"cat":      # Pip, curled on a cushion
			Castle.soft_box(g, Vector3(-0.3, 0.0, -0.25), Vector3(0.3, 0.1, 0.25), 0.04, Castle.plain(Color("8a4a3a"), 0.9))
			var body := SphereMesh.new()
			body.radius = 0.17
			body.height = 0.2
			Castle.part(g, body, Castle.plain(Color("3a3330"), 0.9), Vector3(0, 0.18, 0))
			var head := SphereMesh.new()
			head.radius = 0.07
			head.height = 0.13
			Castle.part(g, head, Castle.plain(Color("3a3330"), 0.9), Vector3(0.15, 0.22, 0.05))
		"dresser":      # the pantry dresser, its shelves of tins
			Castle.box(g, Vector3(-0.55, 0.0, -0.05), Vector3(0.55, 0.85, 0.4), oak)
			Castle.box(g, Vector3(-0.55, 0.85, -0.05), Vector3(0.55, 1.9, 0.05), oak)
			for k in 3:
				Castle.box(g, Vector3(-0.5, 1.15 + k * 0.28, 0.05), Vector3(0.5, 1.18 + k * 0.28, 0.25), oak)
				for j in 4:
					Castle.box(g, Vector3(-0.42 + j * 0.24, 1.18 + k * 0.28, 0.08), Vector3(-0.3 + j * 0.24, 1.36 + k * 0.28, 0.2),
						Castle.plain([Color("2f5d73"), Color("b5533c"), Color("d9b45a"), Color("5c7a4a")][(j + k) % 4], 0.6))
		"tea":      # a little round tea table, its pot and cups
			Castle.rod(g, Vector3(0, 0, 0), Vector3(0, 0.62, 0), 0.04, oak, 8)
			var top := CylinderMesh.new()
			top.top_radius = 0.38
			top.bottom_radius = 0.38
			top.height = 0.04
			Castle.part(g, top, oak, Vector3(0, 0.64, 0))
			var pot := Castle.lathe([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.1, 0.07), Vector2(0.07, 0.13), Vector2(0, 0.14)], 14)
			Castle.part(g, pot, Castle.plain(Color("2a4f8a"), 0.3), Vector3(0, 0.66, 0))
		"herbs":      # pots of herbs along a shelf
			Castle.box(g, Vector3(-0.7, 0.0, -0.05), Vector3(0.7, 0.8, 0.3), oak)
			for k in 5:
				var pot := Castle.lathe([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.11, 0.16), Vector2(0, 0.16)], 12)
				Castle.part(g, pot, Castle.plain(Color("b5643c"), 0.8), Vector3(-0.56 + k * 0.28, 0.8, 0.12))
				var leaf := SphereMesh.new()
				leaf.radius = 0.12
				leaf.height = 0.2
				Castle.part(g, leaf, Castle.plain(Color(0.25 + 0.05 * k, 0.5, 0.25), 0.8), Vector3(-0.56 + k * 0.28, 1.02, 0.12))
		"lemon":      # the lemon tree in its tub
			var tub := Castle.lathe([Vector2(0, 0), Vector2(0.3, 0), Vector2(0.36, 0.45), Vector2(0, 0.45)], 16)
			Castle.part(g, tub, oak)
			Castle.rod(g, Vector3(0, 0.45, 0), Vector3(0, 1.4, 0), 0.04, Castle.mat("dark"), 8)
			var crown := SphereMesh.new()
			crown.radius = 0.55
			crown.height = 0.85
			Castle.part(g, crown, Castle.plain(Color("3f6b32"), 0.8), Vector3(0, 1.75, 0))
			for k in 4:
				var lemon := SphereMesh.new()
				lemon.radius = 0.05
				lemon.height = 0.09
				Castle.part(g, lemon, Castle.plain(Color("f2d33c"), 0.5), Vector3(cos(k * 1.7) * 0.42, 1.55 + 0.1 * (k % 2), sin(k * 1.7) * 0.42))
		"cloaks":      # a row of pegs and cloaks
			Castle.box(g, Vector3(-0.9, 1.65, -0.05), Vector3(0.9, 1.75, 0.0), oak)
			for k in 4:
				var cl := Castle.lathe([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.18, 0.6), Vector2(0.1, 1.05), Vector2(0, 1.08)], 10)
				var ci := Castle.part(g, cl, Castle.plain([Color("3d5a3a"), Color("3a3a48"), Color("7a4b2a"), Color("6a2f35")][k], 0.95), Vector3(-0.66 + k * 0.44, 0.62, 0.12))
				ci.scale = Vector3(1.0, 1.0, 0.45)
		"mirror":
			Castle.box(g, Vector3(-0.32, 0.9, -0.04), Vector3(0.32, 1.9, 0.0), Castle.mat("brass"))
			var glassm := Castle.plain(Color(0.8, 0.85, 0.9), 0.02)
			glassm.metallic = 1.0
			Castle.box(g, Vector3(-0.27, 0.95, 0.0), Vector3(0.27, 1.85, 0.01), glassm)
		"post":      # a mat by the round door, letters on it
			Castle.box(g, Vector3(-0.5, 0.0, -0.3), Vector3(0.5, 0.02, 0.3), Castle.plain(Color("6d5b3e"), 1.0))
			for k in 3:
				var env := Castle.box(g, Vector3(-0.12, 0.02, -0.08), Vector3(0.12, 0.025, 0.08), Castle.plain(Color("eadfc8"), 0.9))
				env.position += Vector3(-0.2 + k * 0.18, 0.003 * k, 0.05 * (k % 2))
				env.rotation.y = 0.3 * k - 0.2
		"gulls", "sill", "well", "bell", "stars", "scope":
			pass

# ---------------------------------------------------------------- each frame

func _process(dt: float) -> void:
	if S.is_empty():
		return
	t += dt
	var y: float = me.floor_y
	var b := band_at(y)
	var here := _mine(me.pos)
	if b != band:
		var was := band
		band = b
		band_changed.emit(was, b)
	# only the stair near you is built into view
	for bd in bands:
		bd.root.visible = bd.y1 > y + SEEN[0] and bd.y0 < y + SEEN[1]
	for w in walls:
		w.node.visible = w.y1 > y + SEEN[0] and w.y0 < y + SEEN[1]
	# the mist, a few metres above and below you, inside the shaft only
	var thick := 0.55 if (band >= 0 and str(L[band].id) == "cloud") else 1.0      # in the Cloud the mist comes close
	for m in mists:
		var my: float = y + float(m.get_meta("off")) * thick + 1.6
		m.position.y = my
		m.visible = my < float(S.top) - 0.5 and my > float(S.bottom) + 0.2
	# the lanterns: the ones near you lit, brighter ahead (above) than behind; candles at night
	var night := CastleTime.hour >= 19 or CastleTime.hour < 7
	var lit := 0
	for lp in lamps:
		var dy: float = float(lp.y) - (y + 1.6)
		var on := dy > -6.0 and dy < 9.0
		var f := clampf(1.0 + dy * 0.07, 0.45, 1.5)
		var flick := 1.0 + 0.06 * sin(t * 7.3 + lp.phase) + 0.04 * sin(t * 13.1 + lp.phase * 2.0)
		lp.light.visible = on
		lp.node.visible = dy > SEEN[0] and dy < SEEN[1]
		lp.light.light_energy = (1.6 if night else 0.9) * f * flick
		lp.glass.emission_energy_multiplier = (1.1 if night else 0.6) * flick
		if lp.flame != null:
			lp.flame.scale = Vector3(1.0, flick * (1.0 + 0.08 * sin(t * 11.0 + lp.phase * 9.0)), 1.0)
		lp.node.rotation.z = sin(t * 0.7 + lp.phase) * 0.03      # a gentle sway on the chain
		lp.node.rotation.x = cos(t * 0.53 + lp.phase) * 0.025
		lit += 1 if on else 0
	# the sound: wind rises with height, the stair echoes while you are on it
	var hgt := clampf((y - float(S.bottom)) / (float(S.top) - float(S.bottom)), 0.0, 1.0)
	var target := lerpf(-34.0, -9.0, hgt) if here else -60.0
	if not L.is_empty() and band >= 0 and str(L[band].id) == "cloud":
		target -= 8.0      # the cloud muffles everything
	wind.volume_db = lerpf(wind.volume_db, target, minf(1.0, dt * 2.0))
	if reverb != null:
		var w := 0.32 if here else 0.0
		reverb.wet = lerpf(reverb.wet, w, minf(1.0, dt * 3.0))
		reverb.dry = 1.0 - reverb.wet * 0.4
	_walk_through()

## an arch is walked through, not opened: step into one and you are through it
func _walk_through() -> void:
	if travelling or not me.ride.is_empty() or not me.seat.is_empty():
		return
	for w in ways:
		if w.kind != "arch" or w.get("to", "") == "":
			continue
		if absf(me.floor_y - float(w.y)) > 0.3:
			continue
		var d := Vector3(me.pos.x - C.x, 0, me.pos.y - C.y)
		var rr := d.dot(M.out_dir(w.b))
		var s := d.dot(M.along(w.b))
		if absf(s) <= w.half and rr > float(S.r_wall) + 0.05:
			travelling = true
			room.sfx("castle/beam_creak_1", 0, -22.0, 1.0)
			Castle.travel(room, w.to)
			return

## the wren doors: down to the Entrance Hall's floor by magic, inside the same scene (wing_entrance_hall.used calls this)
func used(i: int) -> bool:
	if i < 0 or i >= room.data.ix.size() or not str(room.data.ix[i].label).begins_with("step through the magic door"):
		return false
	var a: Array = Castle.door("entrance-hall/shortcut").get("arrive", [2.4, float(S.arch.z), -PI / 2.0, 0, 0.0])
	var fade := ColorRect.new()
	fade.color = Color(0.85, 0.9, 1.0, 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(fade)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.45)
	tw.tween_callback(func():
		me.pos = Vector2(a[0], a[1])
		me.yaw = a[2]
		me.level = 0
		me.floor_y = float(a[4]) if a.size() > 4 else 0.0
		me._step_clear()
		me._stand_height()
		me._place())
	tw.tween_property(fade, "color:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
	return true

# ---------------------------------------------------------------- for the other threads

## every window of the stair: its landing, where it is (its -Z looks out), its size and what it shows
func window_frames() -> Array:
	var out := []
	for l in L:
		if not l.has("window"):
			continue
		var wd: Dictionary = l.window
		var u := _u_near(float(wd.deg), float(l.u0))
		var fl := floor_u(u)
		var sill := (fl if not is_nan(fl) else float(l.y)) + (0.15 if wd.get("open", false) else 0.95)
		var at := pt(float(wd.deg), float(S.r_wall) + float(S.wall_t), sill + float(wd.h) * 0.5)
		var look := M.out_dir(float(wd.deg))
		var z := -look
		var x := Vector3.UP.cross(z).normalized()
		out.append({"landing": l.id, "transform": Transform3D(Basis(x, Vector3.UP, z), at), "size": Vector2(float(wd.w), float(wd.h)), "shows": wd.shows})
	return out

## where things may be set down on each landing: surfaces (sills, the bench), against the wall, on the floor
func landing_spots() -> Dictionary:
	var out := {}
	for l in L:
		var mid := (float(l.u0) + float(l.u1)) * 0.5
		var e := {"surface": [], "wall": [], "floor": []}
		if l.id == "coat":
			out[l.id] = e
			continue
		for k in 3:
			var b: float = lerpf(float(l.u0) + 8.0, float(l.u1) - 8.0, (k + 0.5) / 3.0)
			var p := pt(b, float(S.r_wall) - 0.05, float(l.y) + 1.4)
			e.wall.append([p.x, p.y, p.z, deg_to_rad(180.0 - b)])
			var f := pt(b, float(S.r_line) + 0.3, float(l.y))
			e.floor.append([f.x, f.y, f.z, deg_to_rad(180.0 - b)])
		if l.has("seat"):
			var s := pt(float(l.seat[0]), float(S.r_wall) - 0.45, float(l.y) + 0.5)
			e.surface.append([s.x, s.y, s.z, deg_to_rad(180.0 - float(l.seat[0]))])
		if l.has("window") and not l.window.get("open", false):
			for fr in window_frames():
				if fr.landing == l.id:
					var o: Vector3 = fr.transform.origin
					var sill_y: float = o.y - fr.size.y * 0.5
					var p := pt(float(l.window.deg), float(S.r_wall) + 0.05, sill_y)
					e.surface.append([p.x, p.y, p.z, deg_to_rad(180.0 - float(l.window.deg))])
		out[l.id] = e
	return out

## stand at one of the table's named views (shots: stair_bottom, stair_mid, stair_crown, landing_<id>)
func place(name_: String) -> bool:
	for s in S.shots:
		if s.name == name_:
			place_eye(Vector3(s.eye[0], s.eye[1], s.eye[2]), Vector3(s.look[0], s.look[1], s.look[2]))
			return true
	return false

## stand with your eyes at `eye` looking at `look` (world), on whatever floor is under you
func place_eye(eye: Vector3, look: Vector3) -> void:
	if true:
		if true:
			me.level = 0
			me.pos = Vector2(eye.x, eye.z)
			me.floor_y = eye.y - float(room.data.eye)
			var fl := pick(me.pos, me.floor_y)
			if not is_nan(fl):
				me.floor_y = fl
			var d := look - eye
			me.yaw = atan2(-d.x, -d.z)
			me.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			me._place()
			_process(0.0)
