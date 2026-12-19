extends RefCounted
## Reads a drawn stroke as a sigil, forgivingly. A stroke is a list of Vector2 (screen pixels or any units). It is
## resampled, centred and scaled to a unit box, then compared with each sigil: the mean distance between matching
## points, taking the best of a small turn either way (a hand never draws it upright), either direction, and any
## starting point when the sigil is a closed shape. Close enough counts; the limit is `LIMIT`.
##   preload("res://scripts/spell_trace.gd").best(points, {id: {sigil, closed}}) -> {id, d}   (id "" when nothing is near)

const N := 40                    # points each stroke is reduced to
const LIMIT := 0.12              # mean distance (in a unit box) up to which a stroke is that sigil
const TURN := deg_to_rad(24.0)   # how far askew it may be drawn
const TURN_STEP := deg_to_rad(6.0)
const MIN_LENGTH := 0.5          # the stroke's own length, in the units of its own box: less is a tap, not a sigil

static func path_length(p: Array) -> float:
	var s := 0.0
	for i in range(1, p.size()):
		s += (p[i] as Vector2).distance_to(p[i - 1])
	return s

static func resample(p: Array, n: int = N) -> Array:
	var total := path_length(p)
	if p.size() < 2 or total <= 0.0:
		return p.duplicate()
	var step := total / (n - 1)
	var out: Array = [p[0]]
	var acc := 0.0
	var prev: Vector2 = p[0]
	var i := 1
	while i < p.size():
		var cur: Vector2 = p[i]
		var d := prev.distance_to(cur)
		if d > 0.0 and acc + d >= step:
			var q := prev.lerp(cur, (step - acc) / d)
			out.append(q)
			prev = q
			acc = 0.0
		else:
			acc += d
			prev = cur
			i += 1
	while out.size() < n:
		out.append(p[p.size() - 1])
	return out.slice(0, n)

## centred on the middle of its box and scaled so its longer side is 1 (the shape keeps its proportions)
static func normalise(p: Array) -> Array:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in p:
		lo = lo.min(q)
		hi = hi.max(q)
	var side := maxf(hi.x - lo.x, hi.y - lo.y)
	if side <= 0.0:
		return p.duplicate()
	var mid := (lo + hi) / 2.0
	return p.map(func(q): return (q - mid) / side)

static func prepare(raw: Array) -> Array:
	return normalise(resample(raw))

static func _turn(p: Array, a: float) -> Array:
	return p.map(func(q): return (q as Vector2).rotated(a))

static func _gap(a: Array, b: Array, shift: int, closed: bool) -> float:
	var s := 0.0
	var n := a.size()
	for i in n:
		var j := (i + shift) % n if closed else i
		s += (a[i] as Vector2).distance_to(b[j])
	return s / n

## mean distance between a prepared stroke and a prepared sigil, at the best turn, direction and start
static func distance(stroke: Array, sigil: Array, closed: bool) -> float:
	var best := INF
	var rev := sigil.duplicate()
	rev.reverse()
	var steps := int(round(TURN / TURN_STEP))
	for k in range(-steps, steps + 1):
		var turned := _turn(stroke, k * TURN_STEP)
		for target in [sigil, rev]:
			if closed:
				for shift in range(0, N, 2):
					best = minf(best, _gap(turned, target, shift, true))
			else:
				best = minf(best, _gap(turned, target, 0, false))
	return best

## `sigils` is {id: {sigil: [[x, y], ...], closed: bool}}; the nearest, if it is near enough
static func best(raw: Array, sigils: Dictionary) -> Dictionary:
	if raw.size() < 6:
		return {"id": "", "d": INF}
	var box_lo := Vector2(INF, INF)
	var box_hi := Vector2(-INF, -INF)
	for q in raw:
		box_lo = box_lo.min(q)
		box_hi = box_hi.max(q)
	var side := maxf(box_hi.x - box_lo.x, box_hi.y - box_lo.y)
	if side <= 0.0 or path_length(raw) < side * MIN_LENGTH:
		return {"id": "", "d": INF}
	var stroke := prepare(raw)
	var out := {"id": "", "d": INF}
	for id in sigils:
		var s: Dictionary = sigils[id]
		var pts: Array = []
		for q in s.sigil:
			pts.append(Vector2(q[0], q[1]))
		var d := distance(stroke, prepare(pts), bool(s.get("closed", false)))
		if d < out.d:
			out = {"id": id, "d": d}
	if out.d > LIMIT:
		out.id = ""
	return out
