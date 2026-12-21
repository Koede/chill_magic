extends RefCounted
## The forest's land (docs/art_direction_forest_corvain.md, sections 1b, 3 and 4): where the ground is, where the path
## runs, where the clearings are. Pure numbers (no nodes), so the walker, the builder and the headless check ask the same
## questions. Metres; x east, z south. The castle's Forest Gate is at z = 0; 17 m of hemlock, then the Throat (a fallen
## giant cedar you walk through, z 17 to 45), the grown gate (z 47) on axis with the Stump Chapel 28 m on, the lifted
## graveyard, then three switchback legs (leg 2 climbs the root plate of a wind-thrown fir) to the view bench, and out
## through the shore pines at the forest's edge to the road for Corvain. It drops 30 m. Beyond the edge, the sea.

const X_MIN := -124.0
const X_MAX := 124.0
const Z_MIN := -30.0
const Z_MAX := 256.0
const WALK_X := 112.0
const WALK_Z0 := -3.0
const WALK_Z1 := 200.0
const SEA_Y := -64.0
const EDGE_Z := 184.0          # the forest's edge: shore pines from here, then the cliff
const CLIFF_Z := 212.0

## the main path, as the walk goes: gate, hemlock, the Throat, the grown gate, round the chapel, three switchback legs,
## the view bench, the edge
const PATH := [
	Vector2(0, -6), Vector2(0, 8), Vector2(0, 17), Vector2(0, 31), Vector2(0, 45), Vector2(0, 54), Vector2(3.5, 62), Vector2(7.0, 70),
	Vector2(8.6, 78), Vector2(7.0, 86),
	Vector2(-6, 92), Vector2(-20, 98), Vector2(-33, 104),
	Vector2(-34, 108), Vector2(-24, 113), Vector2(-15, 117.5), Vector2(-6, 121), Vector2(11, 128),
	Vector2(13, 132), Vector2(2, 140), Vector2(-14, 148), Vector2(-26, 154),
	Vector2(-27, 158), Vector2(-21, 170), Vector2(-15, 182), Vector2(-12, 196),
]
const THROAT_Z0 := 17.0        # the fallen giant's mouth (F1)
const THROAT_Z1 := 45.0        # 28 m on, its far end, a disc of daylight
const THROAT_R := 1.5          # its bore: 3 m
const GATE_Z := 47.0           # the grown gate (F3)
const CHAPEL := Vector2(-1.0, 79.5)       # the Stump Chapel (F3): its door 28 m on from the gate, on the axis
const CHAPEL_R := 4.5
const ROOT_PLATE := Vector2(-15.0, 117.5) # leg 2 climbs over the wind-thrown fir's root plate (F7)
const ROOT_RISE := 1.9
## [id, title, centre x, centre z, radius]
const CLEARINGS := [
	["grave", "the Graveyard", -1.0, 64.0, 17.0],
	["bench", "the View Bench", -26.0, 154.0, 4.5],
	["leshen", "the Antler Glade", -72.0, 90.0, 13.0],
	["circle", "the Moon Circle", -54.0, 170.0, 9.0],
	["cedar", "the Elder Cedar", -66.0, 194.0, 8.0],
	["nook", "the Reading Nook", -94.0, 180.0, 5.0],
]
## the two wet hollows (skunk cabbage, the forest's one yellow): switchback corner 2 and the leg-3 trail mouth
const HOLLOWS := [Vector3(15.5, 124.0, 4.0), Vector3(-9.0, 137.0, 3.0)]
## the sea views: [from, to, half width at the start]: corridors with no trees. The first is the hole the fallen fir tore in
## the canopy above the root plate (the brightest thing on screen), then leg 3's softer window, then the bench's framed view
const SLOTS := [[Vector2(-15, 119), Vector2(-24, 234), 4.2], [Vector2(-2, 143), Vector2(10, 234), 2.8], [Vector2(-26, 156), Vector2(-34, 234), 2.0]]
const GRAVE := Vector2(-1.0, 64.0)
const GRAVE_R := 17.0
const MAPLE := Vector2(-10.5, 55.5)       # front right of the grown gate (facing in, your right is west); Wynn's stone in its fork
const WYNN := Vector2(-8.2, 57.2)         # the foot of the root-step ladder, where she comes down to

var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var field := PackedFloat32Array()      # distance to the nearest path or trail, 1 m cells
var main_field := PackedFloat32Array() # distance to the main path only
const FX0 := -130
const FZ0 := -36
const FNX := 262
const FNZ := 300
var trails := []                       # {"id", "pts": PackedVector2Array, "w": half width}
var main_len := 0.0

func _init() -> void:
	noise.seed = 7712
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	detail.seed = 91
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	detail.frequency = 0.07
	var main := PackedVector2Array()
	for p in PATH:
		main.append(p)
	trails.append({"id": "main", "pts": _smooth(main), "w": 0.9})
	for i in trails[0].pts.size() - 1:
		main_len += trails[0].pts[i].distance_to(trails[0].pts[i + 1])
	# side trails: two mouths only (leg 1 and leg 3), each starting behind something
	trails.append({"id": "leshen", "pts": _wander(Vector2(-14, 95.5), Vector2(-61, 91), 3.0), "w": 0.5})
	trails.append({"id": "circle", "pts": _wander(Vector2(-6, 144), Vector2(-46, 166), 2.5), "w": 0.5})
	trails.append({"id": "cedar", "pts": _wander(Vector2(-56, 178), Vector2(-62, 187), 1.5), "w": 0.5})
	trails.append({"id": "nook", "pts": _wander(Vector2(-62, 171), Vector2(-89, 179), 2.0), "w": 0.32})
	field = _distance_field(trails)
	main_field = _distance_field([trails[0]])

## round the corners of a polyline (Chaikin, twice) so the path bends instead of kinking
func _smooth(pts: PackedVector2Array) -> PackedVector2Array:
	var p := pts
	for it in 2:
		var q := PackedVector2Array()
		q.append(p[0])
		for i in p.size() - 1:
			q.append(p[i].lerp(p[i + 1], 0.25))
			q.append(p[i].lerp(p[i + 1], 0.75))
		q.append(p[p.size() - 1])
		p = q
	return p

func _wander(a: Vector2, b: Vector2, amp: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := int(a.distance_to(b) / 2.0) + 2
	var side := (b - a).orthogonal().normalized()
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(b, t) + side * sin(t * PI * 2.0) * amp * sin(t * PI))
	return pts

func clearing(id: String) -> Array:
	for c in CLEARINGS:
		if c[0] == id:
			return c
	return []

func _distance_field(list: Array) -> PackedFloat32Array:
	var f := PackedFloat32Array()
	f.resize(FNX * FNZ)
	f.fill(99.0)
	for t in list:
		var pts: PackedVector2Array = t.pts
		for i in pts.size() - 1:
			_stamp(f, pts[i], pts[i + 1])
	return f

func _stamp(f: PackedFloat32Array, a: Vector2, b: Vector2) -> void:
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(9, 9)
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(9, 9)
	var ab := b - a
	var l2 := maxf(ab.length_squared(), 0.0001)
	for gz in range(maxi(int(lo.y) - FZ0, 0), mini(int(hi.y) - FZ0 + 1, FNZ)):
		for gx in range(maxi(int(lo.x) - FX0, 0), mini(int(hi.x) - FX0 + 1, FNX)):
			var p := Vector2(gx + FX0, gz + FZ0)
			var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
			var d := p.distance_to(a + ab * t)
			var i := gz * FNX + gx
			if d < f[i]:
				f[i] = d

func _sample(f: PackedFloat32Array, x: float, z: float) -> float:
	var fx := x - FX0
	var fz := z - FZ0
	if fx < 0.0 or fz < 0.0 or fx >= FNX - 1 or fz >= FNZ - 1:
		return 99.0
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * FNX + ix
	return lerpf(lerpf(f[i], f[i + 1], tx), lerpf(f[i + FNX], f[i + FNX + 1], tx), tz)

## distance to the nearest path or trail (metres, capped at 99)
func path_dist(x: float, z: float) -> float:
	return _sample(field, x, z)

func main_dist(x: float, z: float) -> float:
	return _sample(main_field, x, z)

## distance inside a clearing's rim: negative inside
func clearing_d(x: float, z: float) -> float:
	var best := 99.0
	for c in CLEARINGS:
		best = minf(best, Vector2(x - c[2], z - c[3]).length() - c[4])
	return best

## inside the Throat's footprint (the fallen giant's bore, plus pad)
func in_throat(x: float, z: float, pad := 0.0) -> bool:
	return absf(x) < THROAT_R + 0.6 + pad and z > THROAT_Z0 - pad and z < THROAT_Z1 + pad

func in_yard(x: float, z: float, pad := 0.0) -> bool:
	return Vector2(x - GRAVE.x, z - GRAVE.y).length() < GRAVE_R + pad

func hollow_d(x: float, z: float) -> float:
	var best := 99.0
	for h in HOLLOWS:
		best = minf(best, Vector2(x - h.x, z - h.y).length() - h.z)
	return best

## the sea slots: how far inside one (negative is inside)
func slot_d(x: float, z: float) -> float:
	var best := 99.0
	for s in SLOTS:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var ab := b - a
		var t := clampf((Vector2(x, z) - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var w: float = s[2] + t * ab.length() * 0.045
		best = minf(best, Vector2(x, z).distance_to(a + ab * t) - w)
	return best

## the long slope: level to the end of the clearing, then down 30 m to the edge, then the cliff to the sea
func base(z: float) -> float:
	var drop := -30.0 * smoothstep(82.0, 196.0, z)
	var cliff := -36.0 * smoothstep(CLIFF_Z - 6.0, CLIFF_Z + 22.0, z)
	return drop + cliff

## the shape of the land with nothing cut into it: hills grow away from the gate, the valley rises to both sides
func land(x: float, z: float) -> float:
	var calm := smoothstep(32.0, 84.0, z) * (1.0 - smoothstep(CLIFF_Z - 10.0, CLIFF_Z + 5.0, z))
	var hill := (noise.get_noise_2d(x, z) * 8.0 + detail.get_noise_2d(x, z) * 1.0) * calm
	var side := 0.0012 * pow(maxf(absf(x + 10.0) - 45.0, 0.0), 2.0)
	return base(z) + hill + side

func height(x: float, z: float) -> float:
	var h := land(x, z)
	for c in CLEARINGS:
		var d: float = Vector2(x - c[2], z - c[3]).length() - c[4]
		if d < 7.0:
			var target := base(c[3]) + 0.1 + detail.get_noise_2d(x * 2.0, z * 2.0) * 0.15
			h = lerpf(h, target, smoothstep(7.0, -1.5, d))
	var pd := path_dist(x, z)
	if pd < 8.0:
		var hp := base(z) + detail.get_noise_2d(x * 0.6, z * 0.6) * 0.25
		h = lerpf(h, hp, smoothstep(8.0, 1.8, pd))
	var hd := hollow_d(x, z)
	if hd < 3.0:
		h -= 0.5 * smoothstep(3.0, -1.0, hd)
	# the root plate: the path climbs over the torn-up roots in worn steps, and down the far side
	var rp := Vector2(x, z).distance_to(ROOT_PLATE)
	if rp < 9.0:
		h += ROOT_RISE * smoothstep(9.0, 2.5, rp)
	return h

## the floor under a point you can stand on
func floor_at(x: float, z: float) -> float:
	return height(x, z)

func slope(x: float, z: float) -> float:
	var e := 0.6
	var dx := (height(x + e, z) - height(x - e, z)) / (2.0 * e)
	var dz := (height(x, z + e) - height(x, z - e)) / (2.0 * e)
	return Vector2(dx, dz).length()

## a point along the main path, s metres from the gate
func path_at(s: float) -> Vector3:
	var pts: PackedVector2Array = trails[0].pts
	var left := s
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1])
		if left <= l:
			var p := pts[i].lerp(pts[i + 1], left / maxf(l, 0.0001))
			return Vector3(p.x, height(p.x, p.y), p.y)
		left -= l
	var e := pts[pts.size() - 1]
	return Vector3(e.x, height(e.x, e.y), e.y)

## the path's direction at s (unit, on the ground plane)
func path_dir(s: float) -> Vector2:
	var a := path_at(s)
	var b := path_at(s + 1.0)
	return Vector2(b.x - a.x, b.z - a.z).normalized()

func trail(id: String) -> Dictionary:
	for t in trails:
		if t.id == id:
			return t
	return {}
